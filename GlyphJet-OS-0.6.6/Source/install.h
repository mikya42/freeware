/* Install a validated USB FEX1 image into the dedicated GlyphJet OS IDE volume.
 * The root entry is published only after data and both FATs are flushed. */
enum {
    INSTALL_OK, INSTALL_INVALID, INSTALL_USB, INSTALL_DISK,
    INSTALL_EXISTS, INSTALL_FULL, INSTALL_IO
};

static int install_short_name(const char *filename, u8 *name)
{
    unsigned n = 0;
    while (*filename && *filename != '.' && n < 8) {
        char c = uppercase(*filename++);
        if (!((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-'))
            return 0;
        name[n++] = c;
    }
    if (!n || !same_name(filename, ".FEX"))
        return 0;
    while (n < 8)
        name[n++] = ' ';
    name[8] = 'F'; name[9] = 'E'; name[10] = 'X';
    return 1;
}

static int update_install_fat(const struct fat_volume *vol, u32 cluster, u32 link)
{
    unsigned offset = (cluster % 256) * 2;
    for (unsigned copy = 0; copy < 2; ++copy) {
        u32 lba = vol->fat + copy * vol->fat_sectors + cluster / 256;
        if (!ata_read(lba, sector))
            return 0;
        sector[offset] = link;
        sector[offset + 1] = link >> 8;
        if (!ata_write(lba, sector))
            return 0;
    }
    return 1;
}

static unsigned write_install(const u8 *name, const char *filename, const u8 *image, u32 size)
{
    struct fat_volume vol;
    if (!fat_mount(&vol, 0) || using_ahci || vol.start || vol.fats != 2 ||
        !ata_read(0, sector) || le32(sector + 39) != 0x46554e03 ||
        le32(sector + 3) != 0x4f4e5546)
        return INSTALL_DISK;

    struct fat_file existing;
    int match = fat_lookup(&vol, 0, filename, &existing);
    if (match)
        return match > 0 ? INSTALL_EXISTS : INSTALL_IO;
    unsigned slot = 0;
    int at_end = 0;
    for (; slot < vol.entries; ++slot) {
        if (slot % 16 == 0 && !ata_read(vol.root + slot / 16, sector))
            return INSTALL_IO;
        u8 first = sector[(slot % 16) * 32];
        if (!first || first == 0xe5) {
            at_end = !first;
            break;
        }
    }
    if (slot == vol.entries)
        return INSTALL_FULL;

    u16 chain[USER_CODE_PAGES * PAGE / 512];
    u32 sectors = (size + 511) / 512;
    u32 needed = (sectors + vol.per_cluster - 1) / vol.per_cluster;
    u32 found = 0;
    u8 mirror[512];
    for (u32 cluster = 2; cluster < vol.clusters + 2 && cluster < 0xfff0 && found < needed; ++cluster) {
        if (cluster == 2 || cluster % 256 == 0) {
            if (!ata_read(vol.fat + cluster / 256, sector) ||
                !ata_read(vol.fat + vol.fat_sectors + cluster / 256, mirror))
                return INSTALL_IO;
        }
        unsigned offset = (cluster % 256) * 2;
        if (!le16(sector + offset) && !le16(mirror + offset))
            chain[found++] = cluster;
    }
    if (found < needed)
        return INSTALL_FULL;

    u32 remaining = size;
    for (u32 i = 0; i < needed; ++i) {
        u32 lba = vol.data + (chain[i] - 2) * vol.per_cluster;
        for (unsigned s = 0; s < vol.per_cluster && remaining; ++s) {
            unsigned bytes = remaining < 512 ? remaining : 512;
            for (unsigned j = 0; j < 512; ++j)
                sector[j] = j < bytes ? image[j] : 0;
            if (!ata_write(lba + s, sector))
                return INSTALL_IO;
            image += bytes;
            remaining -= bytes;
        }
    }

    /* Preserve the end marker before publishing a file in its old slot. */
    if (at_end && slot % 16 == 15 && slot + 1 < vol.entries) {
        u32 next = vol.root + slot / 16 + 1;
        if (!ata_read(next, sector))
            return INSTALL_IO;
        sector[0] = 0;
        if (!ata_write(next, sector))
            return INSTALL_IO;
    }
    u32 root_sector = vol.root + slot / 16;
    unsigned made = 0;
    for (; made < needed; ++made) {
        u32 link = made + 1 == needed ? 0xffff : chain[made + 1];
        if (!update_install_fat(&vol, chain[made], link))
            goto rollback;
    }
    if (!ata_flush() || !ata_read(root_sector, sector))
        goto rollback;

    u8 *entry = sector + (slot % 16) * 32;
    for (unsigned i = 0; i < 32; ++i)
        entry[i] = i < 11 ? name[i] : 0;
    entry[11] = 0x20;
    entry[26] = chain[0];
    entry[27] = chain[0] >> 8;
    for (unsigned i = 0; i < 4; ++i)
        entry[28+i] = size >> (i * 8);
    if (at_end && slot % 16 != 15 && slot + 1 < vol.entries)
        entry[32] = 0;
    /* If publication fails, the directory write may have reached the disk.
     * Retain its allocated chain so a visible entry never points to free space. */
    return ata_write(root_sector, sector) && ata_flush() ? INSTALL_OK : INSTALL_IO;

rollback:
    if (made < needed)
        ++made;
    while (made)
        update_install_fat(&vol, chain[--made], 0);
    ata_flush();
    return INSTALL_IO;
}

static unsigned install_app(u32 location, const char *filename)
{
    u8 name[11];
    if (!install_short_name(filename, name))
        return INSTALL_INVALID;
    struct fat_volume vol;
    struct fat_file file;
    if (!fat_mount(&vol, location) ||
        fat_lookup(&vol, location, filename, &file) != 1)
        return INSTALL_USB;
    if ((file.attributes & 16) || file.size <= 8 || file.size > USER_CODE_PAGES * PAGE)
        return INSTALL_INVALID;
    u8 *image = heap_alloc(file.size);
    if (!image)
        return INSTALL_IO;
    unsigned status;
    if (!fat_read(&vol, file.cluster, 0, file.size, image)) {
        status = INSTALL_USB;
    } else if (le32(image) != 0x31584546 || le32(image + 4) < 8 || le32(image + 4) >= file.size) {
        status = INSTALL_INVALID;
    } else {
        status = write_install(name, filename, image, file.size);
    }
    heap_free(image);
    return status;
}
