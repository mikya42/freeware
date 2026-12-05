/* Legacy IDE channels, 28-bit LBA. PIO sector access. */
static u16 ata_io, ata_control;
static u8 ata_device;
static int ata_ready(u8 required)
{
    for (unsigned tries = 0; tries < 100000; ++tries) {
        u8 status = inb(ata_io + 7);
        if (!status || status == 255)
            return 0;
        if (status & 0x80)
            continue;
        if (!required)
            return !(status & 8);
        if (status & 0x21)
            return 0;
        if (status & required)
            return 1;
    }
    return 0;
}

static int ata_read(u32 lba, u8 *sector)
{
    if (lba >= (1u << 28))
        return 0;
    outb(ata_io + 6, ata_device | (lba >> 24));
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    if (!ata_ready(0))
        return 0;
    outb(ata_control, 2); /* Poll the controller with ATA interrupts masked. */
    outb(ata_io + 2, 1);
    outb(ata_io + 3, lba);
    outb(ata_io + 4, lba >> 8);
    outb(ata_io + 5, lba >> 16);
    outb(ata_io + 7, 0x20);
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    if (!ata_ready(8))
        return 0;
    for (unsigned i = 0; i < 512; i += 2) {
        u16 word;
        __asm__ volatile ("inw %%dx, %%ax" : "=a"(word) : "d"(ata_io));
        sector[i] = word;
        sector[i+1] = word >> 8;
    }
    return 1;
}

static int ata_write(u32 lba, const u8 *buffer)
{
    if (lba >= (1u << 28))
        return 0;
    outb(ata_io + 6, ata_device | (lba >> 24));
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    if (!ata_ready(0))
        return 0;
    outb(ata_control, 2);
    outb(ata_io + 2, 1);
    outb(ata_io + 3, lba);
    outb(ata_io + 4, lba >> 8);
    outb(ata_io + 5, lba >> 16);
    outb(ata_io + 7, 0x30);
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    if (!ata_ready(8))
        return 0;
    for (unsigned i = 0; i < 512; i += 2) {
        u16 word = buffer[i] | (u16)buffer[i+1] << 8;
        __asm__ volatile ("outw %%ax, %%dx" : : "a"(word), "d"(ata_io));
    }
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    return ata_ready(0) && !(inb(ata_io + 7) & 0x21);
}

static int ata_flush(void)
{
    outb(ata_io + 7, 0xe7);
    for (unsigned i = 0; i < 4; ++i)
        inb(ata_control);
    return ata_ready(0) && !(inb(ata_io + 7) & 0x21);
}

static int using_ahci, using_usb;
static int read_sector(u32 lba, u8 *sector)
{
    if (using_usb)
        return usb_read(lba, sector);
    if (using_ahci)
        return ahci_port && ahci_read(lba, sector);
    return ata_read(lba, sector);
}

static u32 le16(const u8 *p)
{
    return p[0] | (u32)p[1] << 8;
}

static u32 le32(const u8 *p)
{
    return le16(p) | le16(p + 2) << 16;
}

static u8 sector[512];
struct fat_volume {
    u32 fat, root, data, entries, clusters, per_cluster, fat_sectors, fats, start;
};

static int fat_probe(struct fat_volume *volume, u32 first_sector)
{
    if (first_sector >= (1u << 28) || !read_sector(first_sector, sector) || le16(sector + 510) != 0xaa55 ||
        le16(sector + 11) != 512)
        return 0;
    u32 spc = sector[13], reserved = le16(sector + 14);
    u32 fats = sector[16], entries = le16(sector + 17), spf = le16(sector + 22);
    u32 total = le16(sector + 19);
    if (!total)
        total = le32(sector + 32);
    if (!spc || (spc & (spc - 1)) || !reserved || !fats || !spf || !entries ||
        total >= (1u << 28) - first_sector ||
        (using_usb && total > usb_blocks - first_sector))
        return 0;
    u32 root = reserved + fats * spf;
    u32 data = root + (entries + 15) / 16;
    if (data >= total)
        return 0;
    u32 clusters = (total - data) / spc;
    if (clusters < 4085 || clusters >= 65525 || clusters + 2 > spf * 256)
        return 0;
    *volume = (struct fat_volume){first_sector + reserved, first_sector + root, first_sector + data,
                                  entries, clusters, spc, spf, fats, first_sector};
    return 1;
}

static int fat_mount(struct fat_volume *volume, u32 location)
{
    using_usb = (location >> 31) != 0;
    if (using_usb) {
        if (!usb_mount_device())
            return 0;
        if (fat_probe(volume, 0))
            return 1;
        if (!usb_read(0, sector) || le16(sector + 510) != 0xaa55)
            return 0;
        u32 partitions[4];
        for (unsigned i = 0; i < 4; ++i) {
            const u8 *part = sector + 446 + i * 16;
            partitions[i] = (part[4] == 4 || part[4] == 6 || part[4] == 14) ?
                            le32(part + 8) : 0;
        }
        for (unsigned i = 0; i < 4; ++i)
            if (partitions[i] && partitions[i] < usb_blocks && fat_probe(volume, partitions[i]))
                return 1;
        return 0;
    }

    /* Prefer a separate app disk. Older VM layouts use the secondary channel. */
    static const struct { u16 io, control; u8 device; u32 lba; } locations[] = {
        {0x1f0, 0x3f6, 0xf0, 0},
        {0x170, 0x376, 0xe0, 0},
        {0x170, 0x376, 0xf0, 0},
        {0x1f0, 0x3f6, 0xe0, 2048},
    };
    using_ahci = 0;
    for (unsigned i = 0; i < sizeof locations / sizeof locations[0]; ++i) {
        ata_io = locations[i].io;
        ata_control = locations[i].control;
        ata_device = locations[i].device;
        if (fat_probe(volume, locations[i].lba))
            return 1;
    }
    if (ahci_hba && !ahci_disabled) {
        using_ahci = 1;
        if (ahci_port && (fat_probe(volume, 0) || fat_probe(volume, 2048)))
            return 1;
        if (ahci_port)
            ahci_stop(ahci_port);
        for (unsigned i = 0; i < 32 && !ahci_disabled; ++i) {
            if (!ahci_start(i))
                continue;
            if (fat_probe(volume, 0) || fat_probe(volume, 2048))
                return 1;
            if (ahci_port)
                ahci_stop(ahci_port);
            ahci_port = 0;
        }
    }
    return 0;
}

static void short_name(char *name, const u8 *entry)
{
    unsigned n = 0;
    for (unsigned i = 0; i < 8 && entry[i] != ' '; ++i)
        name[n++] = entry[i];
    if (entry[8] != ' ') {
        name[n++] = '.';
        for (unsigned i = 8; i < 11 && entry[i] != ' '; ++i)
            name[n++] = entry[i];
    }
    name[n] = 0;
}

static char uppercase(char c)
{
    return c >= 'a' && c <= 'z' ? c - 'a' + 'A' : c;
}

static int same_name(const char *a, const char *b)
{
    while (*a && uppercase(*a) == uppercase(*b)) {
        ++a;
        ++b;
    }
    return uppercase(*a) == uppercase(*b);
}

static int fat_read(const struct fat_volume *vol, u32 cluster, u32 offset, u32 size, u8 *dest)
{
    for (unsigned visited = 0; size && visited < vol->clusters; ++visited) {
        if (cluster < 2 || cluster >= vol->clusters + 2 || cluster >= 0xfff0)
            return 0;
        u32 data = vol->data + (cluster - 2) * vol->per_cluster;
        u32 cluster_bytes = vol->per_cluster * 512;
        if (offset >= cluster_bytes) {
            offset -= cluster_bytes;
        } else {
            unsigned start = offset & 511;
            for (unsigned s = offset / 512; size && s < vol->per_cluster; ++s) {
                if (!read_sector(data + s, sector))
                    return 0;
                for (unsigned i = start; size && i < 512; ++i, --size) {
                    u8 c = sector[i];
                    if (dest)
                        *dest++ = c;
                    else if (c != '\r')
                        put(c == '\n' || (c >= 32 && c <= 126) ? c : '.');
                }
                start = 0;
            }
            offset = 0;
        }
        if (size) {
            if (!read_sector(vol->fat + cluster / 256, sector))
                return 0;
            cluster = le16(sector + (cluster % 256) * 2);
        }
    }
    return size == 0;
}

struct fat_file {
    u32 cluster, size;
    u8 attributes;
};

struct directory_cursor {
    u32 cluster, index, visited;
};

static int directory_entry(const struct fat_volume *vol, struct directory_cursor *cursor,
                           const u8 **entry)
{
    if (!cursor->cluster) {
        if (cursor->index >= vol->entries)
            return 0;
        if (cursor->index % 16 == 0 && !read_sector(vol->root + cursor->index / 16, sector))
            return -1;
    } else {
        if (cursor->cluster >= 0xfff8)
            return 0;
        if (cursor->cluster < 2 || cursor->cluster >= vol->clusters + 2 ||
            cursor->cluster >= 0xfff0 || cursor->visited >= vol->clusters)
            return -1;
        if (cursor->index == vol->per_cluster * 16) {
            if (!read_sector(vol->fat + cursor->cluster / 256, sector))
                return -1;
            cursor->cluster = le16(sector + (cursor->cluster % 256) * 2);
            if (cursor->cluster < 2)
                return -1;
            cursor->index = 0;
            ++cursor->visited;
            return directory_entry(vol, cursor, entry);
        }
        u32 data = vol->data + (cursor->cluster - 2) * vol->per_cluster;
        if (cursor->index % 16 == 0 && !read_sector(data + cursor->index / 16, sector))
            return -1;
    }
    *entry = sector + (cursor->index++ % 16) * 32;
    return (*entry)[0] != 0;
}

static int visible_entry(const u8 *entry)
{
    return entry[0] != 0xe5 && entry[0] != '.' && !(entry[11] & 8);
}

static int fat_lookup(const struct fat_volume *volume, u32 directory, const char *file,
                      struct fat_file *result)
{
    struct directory_cursor cursor = {directory & 0x7fffffff, 0, 0};
    const u8 *entry;
    int status;
    while ((status = directory_entry(volume, &cursor, &entry)) > 0) {
        if (!visible_entry(entry))
            continue;
        char name[13];
        short_name(name, entry);
        u32 size = le32(entry + 28);
        if (!file) {
            print(name);
            if (entry[11] & 16)
                print("/\n");
            else {
                print("  "); print_number(size); print(" bytes\n");
            }
        } else if (same_name(name, file)) {
            *result = (struct fat_file){le16(entry + 26), size, entry[11]};
            return 1;
        }
    }
    return status;
}

static u32 user_file_list(u32 directory, u32 first, struct user_file_entry *records, u32 count)
{
    struct fat_volume volume;
    if (!fat_mount(&volume, directory))
        return (u32)-1;
    struct directory_cursor cursor = {directory & 0x7fffffff, 0, 0};
    const u8 *entry;
    u32 written = 0;
    int status = 0;
    while (written < count && (status = directory_entry(&volume, &cursor, &entry)) > 0) {
        if (!visible_entry(entry))
            continue;
        if (first) {
            --first;
            continue;
        }
        struct user_file_entry *record = &records[written++];
        *record = (struct user_file_entry){0};
        short_name(record->name, entry);
        record->attributes = entry[11];
        record->cluster = le16(entry + 26);
        record->size = le32(entry + 28);
    }
    return status < 0 ? (u32)-1 : written;
}

static u32 user_file_read(u32 directory, const char *name, u8 *buffer, u32 capacity, u32 offset, int partial)
{
    struct fat_volume volume;
    struct fat_file file;
    if (!fat_mount(&volume, directory) || fat_lookup(&volume, directory, name, &file) != 1 ||
        (file.attributes & 16))
        return (u32)-1;
    if (offset >= file.size)
        return 0;
    u32 size = file.size - offset;
    if (size > capacity) {
        if (!partial)
            return (u32)-1;
        size = capacity;
    }
    return fat_read(&volume, file.cluster, offset, size, buffer) ? size : (u32)-1;
}

static u32 fat_command(u32 directory, const char *name, u8 *dest)
{
    struct fat_volume volume;
    struct fat_file file;
    if (!fat_mount(&volume, directory)) {
        print("No readable GlyphJet OS FAT16 volume.\n");
        return 0;
    }
    int found = fat_lookup(&volume, directory, name, &file);
    if (found < 0)
        print("Directory read failed.\n");
    else if (name && !found)
        print("File not found.\n");
    if (found != 1)
        return 0;
    if (file.attributes & 16) {
        print("This entry is a directory.\n");
        return 0;
    }
    if (dest && (file.size <= 8 || file.size > USER_CODE_PAGES * PAGE)) {
        print("Executable file size must be 9 to 32768 bytes.\n");
        return 0;
    }
    if (!fat_read(&volume, file.cluster, 0, file.size, dest)) {
        print("\nFile read failed.\n");
        return 0;
    }
    if (!dest)
        put('\n');
    return file.size;
}
