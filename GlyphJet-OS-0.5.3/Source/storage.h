/* Legacy IDE channels, 28-bit LBA. The driver only reads sectors. */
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

static int read_sector(u32 lba, u8 *sector)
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
    u32 fat, root, data, entries, clusters, per_cluster;
};

static int fat_probe(struct fat_volume *volume, u32 first_sector)
{
    if (!read_sector(first_sector, sector) || le16(sector + 510) != 0xaa55 ||
        le16(sector + 11) != 512)
        return 0;
    u32 spc = sector[13], reserved = le16(sector + 14);
    u32 fats = sector[16], entries = le16(sector + 17), spf = le16(sector + 22);
    u32 total = le16(sector + 19);
    if (!total)
        total = le32(sector + 32);
    if (!spc || (spc & (spc - 1)) || !reserved || !fats || !spf || !entries ||
        total >= (1u << 28) - first_sector)
        return 0;
    u32 root = reserved + fats * spf;
    u32 data = root + (entries + 15) / 16;
    if (data >= total)
        return 0;
    u32 clusters = (total - data) / spc;
    if (clusters < 4085 || clusters >= 65525 || clusters + 2 > spf * 256)
        return 0;
    *volume = (struct fat_volume){first_sector + reserved, first_sector + root, first_sector + data,
                                  entries, clusters, spc};
    return 1;
}

static int fat_mount(struct fat_volume *volume)
{
    /* Prefer a separate app disk. Older VM layouts use the secondary channel. */
    static const struct { u16 io, control; u8 device; u32 lba; } locations[] = {
        {0x1f0, 0x3f6, 0xf0, 0},
        {0x170, 0x376, 0xe0, 0},
        {0x170, 0x376, 0xf0, 0},
        {0x1f0, 0x3f6, 0xe0, 2048},
    };
    for (unsigned i = 0; i < sizeof locations / sizeof locations[0]; ++i) {
        ata_io = locations[i].io;
        ata_control = locations[i].control;
        ata_device = locations[i].device;
        if (fat_probe(volume, locations[i].lba))
            return 1;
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

static int fat_read(const struct fat_volume *vol, u32 cluster, u32 size, u8 *dest)
{
    for (unsigned visited = 0; size && visited < vol->clusters; ++visited) {
        if (cluster < 2 || cluster >= vol->clusters + 2 || cluster >= 0xfff0)
            return 0;
        u32 data = vol->data + (cluster - 2) * vol->per_cluster;
        for (unsigned s = 0; size && s < vol->per_cluster; ++s) {
            if (!read_sector(data + s, sector))
                return 0;
            for (unsigned i = 0; size && i < 512; ++i, --size) {
                u8 c = sector[i];
                if (dest)
                    *dest++ = c;
                else if (c != '\r')
                    put(c == '\n' || (c >= 32 && c <= 126) ? c : '.');
            }
        }
        if (size) {
            if (!read_sector(vol->fat + cluster / 256, sector))
                return 0;
            cluster = le16(sector + (cluster % 256) * 2);
        }
    }
    return size == 0;
}

static u32 fat_command(const char *file, u8 *dest)
{
    struct fat_volume volume;
    if (!fat_mount(&volume)) {
        print("No readable GlyphJet OS FAT16 volume.\n");
        return 0;
    }
    for (unsigned i = 0; i < volume.entries; ++i) {
        if (i % 16 == 0 && !read_sector(volume.root + i / 16, sector)) {
            print("Directory read failed.\n");
            return 0;
        }
        const u8 *entry = sector + i % 16 * 32;
        if (!entry[0])
            break;
        if (entry[0] == 0xe5 || (entry[11] & 0x18))
            continue;
        char name[13];
        short_name(name, entry);
        u32 size = le32(entry + 28);
        if (file) {
            if (same_name(name, file)) {
                if (dest && (size <= 8 || size > PAGE)) {
                    print("Executable file size must be 9 to 4096 bytes.\n");
                    return 0;
                }
                if (!fat_read(&volume, le16(entry + 26), size, dest)) {
                    print("\nFile read failed.\n");
                    return 0;
                }
                if (!dest)
                    put('\n');
                return size;
            }
        } else {
            print(name); print("  "); print_number(size); print(" bytes\n");
        }
    }
    if (file)
        print("File not found.\n");
    return 0;
}
