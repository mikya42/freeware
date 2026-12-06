/* Two fixed save records on the dedicated app disk. Alternate records so a
 * torn write can be rejected without losing the last completed checkpoint. */
enum { CHECKPOINT_SIZE = DUNGEON_STATE_BYTES, CHECKPOINT_MAGIC = 0x3153445a };
struct checkpoint {
    u32 magic, sequence;
    u8 data[CHECKPOINT_SIZE];
    u32 checksum;
    u8 padding[512 - CHECKPOINT_SIZE - 12];
};
_Static_assert(sizeof(struct checkpoint) == 512, "checkpoint sector size");
static struct checkpoint checkpoints[2];

static u32 checkpoint_checksum(const struct checkpoint *record)
{
    const u8 *bytes = (const u8 *)record;
    u32 hash = 2166136261u;
    for (unsigned i = 0; i < 8 + CHECKPOINT_SIZE; ++i)
        hash = (hash ^ bytes[i]) * 16777619u;
    return hash;
}

static int valid_checkpoint(const struct checkpoint *record)
{
    return record->magic == CHECKPOINT_MAGIC &&
           record->checksum == checkpoint_checksum(record);
}

static u32 dungeon_checkpoint(u32 address, int save)
{
    struct fat_volume volume;
    if (!fat_mount(&volume, 0) || using_ahci || volume.start ||
        !ata_read(0, sector) || le16(sector + 14) != 3 ||
        le32(sector + 39) != 0x46554e03 || le32(sector + 62) != CHECKPOINT_MAGIC)
        return (u32)-1;
    if (!ata_read(1, (u8 *)&checkpoints[0]) || !ata_read(2, (u8 *)&checkpoints[1]))
        return (u32)-1;

    int newest = -1;
    for (int i = 0; i < 2; ++i)
        if (valid_checkpoint(&checkpoints[i]) &&
            (newest < 0 || (int)(checkpoints[i].sequence - checkpoints[newest].sequence) > 0))
            newest = i;
    if (!save) {
        if (newest < 0)
            return 1;
        for (unsigned i = 0; i < CHECKPOINT_SIZE; ++i)
            ((u8 *)address)[i] = checkpoints[newest].data[i];
        return 0;
    }

    unsigned slot = newest == 0 ? 1 : 0;
    struct checkpoint *record = &checkpoints[slot];
    record->magic = CHECKPOINT_MAGIC;
    record->sequence = newest < 0 ? 1 : checkpoints[newest].sequence + 1;
    for (unsigned i = 0; i < CHECKPOINT_SIZE; ++i)
        record->data[i] = ((const u8 *)address)[i];
    record->checksum = checkpoint_checksum(record);
    return ata_write(1 + slot, (const u8 *)record) && ata_flush() ? 0 : (u32)-1;
}
