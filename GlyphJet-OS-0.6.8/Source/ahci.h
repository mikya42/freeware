/* PCI AHCI SATA backend. Polling, one DMA command, read-only. */
enum {
    AHCI_MAP = 0xffc00000u,
    HBA_GHC = 1, HBA_PI = 3, HBA_CAP2 = 9, HBA_BOHC = 10,
    P_CLB = 0, P_CLBU, P_FB, P_FBU, P_IS, P_IE, P_CMD,
    P_TFD = 8, P_SIG, P_SSTS, P_SCTL, P_SERR, P_SACT, P_CI,
    CMD_ST = 1, CMD_FRE = 1 << 4, CMD_FR = 1 << 14, CMD_CR = 1 << 15,
    PORT_ERROR = 0x7d000000
};
static u32 ahci_table[1024] __attribute__((aligned(PAGE)));
static volatile u32 ahci_commands[256] __attribute__((aligned(1024)));
static volatile u8 ahci_fis[256] __attribute__((aligned(256)));
static volatile u32 ahci_request[36] __attribute__((aligned(128)));
static volatile u8 ahci_data[512] __attribute__((aligned(512)));
static volatile u32 *ahci_hba, *ahci_port;
static unsigned ahci_disabled, ahci_probed;
static u64 ahci_sectors;

static void pci_select(u32 device, u32 offset)
{
    u32 address = 0x80000000u | device | offset;
    __asm__ volatile ("outl %0, %1" : : "a"(address), "Nd"((u16)0xcf8));
}

static u32 pci_read(u32 device, u32 offset)
{
    u32 value;
    pci_select(device, offset);
    __asm__ volatile ("inl %1, %0" : "=a"(value) : "Nd"((u16)0xcfc));
    return value;
}

static int wait_clear(volatile u32 *reg, u32 mask)
{
    for (unsigned i = 0; i < 1000000; ++i) {
        if (!(*reg & mask))
            return 1;
        __asm__ volatile ("pause");
    }
    return 0;
}

static void ahci_probe(void)
{
    if (ahci_probed++)
        return;
    for (u32 device = 0; device < 0x1000000; device += 0x100) {
        if (pci_read(device, 0) == (u32)-1 ||
            pci_read(device, 8) >> 8 != 0x010601)
            continue;
        u32 bar = pci_read(device, 0x24);
        u32 base = bar & ~15u;
        if ((bar & 7) || base < LIMIT || base > 0xffffe000u)
            continue;
        u32 physical = base & ~(PAGE - 1);
        for (unsigned i = 0; i < 2; ++i)
            ahci_table[i] = (physical + i * PAGE) | 0x1b;
        ((u32 *)kernel_directory)[AHCI_MAP >> 22] = (u32)ahci_table | 3;
        activate(kernel_directory);
        ahci_hba = (volatile u32 *)(AHCI_MAP + (base & (PAGE - 1)));
        u16 command = pci_read(device, 4) | 2;
        pci_select(device, 4);
        __asm__ volatile ("outw %0, %1" : : "a"(command), "Nd"((u16)0xcfc));
        if (ahci_hba[HBA_CAP2] & 1) {
            ahci_hba[HBA_BOHC] = (ahci_hba[HBA_BOHC] & ~(1u << 3)) | 2;
            if (!wait_clear(&ahci_hba[HBA_BOHC], 0x11)) {
                ahci_hba = 0;
                return;
            }
        }
        ahci_hba[HBA_GHC] = (ahci_hba[HBA_GHC] | (1u << 31)) & ~3u;
        command |= 4;
        pci_select(device, 4);
        __asm__ volatile ("outw %0, %1" : : "a"(command), "Nd"((u16)0xcfc));
        return;
    }
}

static int ahci_stop(volatile u32 *port)
{
    port[P_CMD] &= ~CMD_ST;
    if (wait_clear(&port[P_CMD], CMD_CR)) {
        port[P_CMD] &= ~CMD_FRE;
        if (wait_clear(&port[P_CMD], CMD_FR))
            return 1;
    }
    /* Never recycle the static DMA buffers after an engine fails to stop. */
    ahci_disabled = 1;
    return 0;
}

static int ahci_transfer(u8 command, u32 lba)
{
    volatile u32 *port = ahci_port;
    if (!wait_clear(&port[P_TFD], 0x88) || port[P_CI] || port[P_SACT])
        return 0;
    ahci_commands[0] = (1 << 16) | 5; /* One PRD, five DWORDs in the FIS. */
    ahci_commands[1] = 0;
    ahci_commands[2] = (u32)ahci_request;
    ahci_request[0] = 0x8027 | (u32)command << 16;
    ahci_request[1] = (lba & 0xffffff) | (command == 0x25 ? 1u << 30 : 0);
    ahci_request[2] = lba >> 24;
    ahci_request[3] = command == 0x25 ? 1 : 0;
    ahci_request[32] = (u32)ahci_data;
    ahci_request[35] = sizeof ahci_data - 1;
    port[P_IS] = (u32)-1;
    port[P_CI] = 1;
    for (unsigned i = 0; i < 1000000; ++i) {
        if (port[P_IS] & PORT_ERROR)
            return 0;
        if (!(port[P_CI] & 1))
            return !(port[P_TFD] & 1) && ahci_commands[1] == sizeof ahci_data;
        __asm__ volatile ("pause");
    }
    return 0;
}

static int ahci_start(unsigned index)
{
    volatile u32 *port = ahci_hba + 64 + index * 32;
    ahci_port = 0;
    if (!(ahci_hba[HBA_PI] & (1u << index)) ||
        (port[P_SSTS] & 0xf0f) != 0x103 || port[P_SIG] != 0x101 ||
        !ahci_stop(port))
        return 0;
    port[P_CLB] = (u32)ahci_commands;
    port[P_CLBU] = 0;
    port[P_FB] = (u32)ahci_fis;
    port[P_FBU] = 0;
    port[P_IE] = 0;
    port[P_IS] = (u32)-1;
    port[P_SERR] = (u32)-1;
    port[P_CMD] |= CMD_FRE;
    if (!wait_clear(&port[P_TFD], 0x88)) {
        ahci_stop(port);
        return 0;
    }
    port[P_CMD] |= CMD_ST;
    ahci_port = port;
    if (ahci_transfer(0xec, 0)) {
        const volatile u16 *id = (const volatile u16 *)ahci_data;
        u16 geometry = id[106];
        if ((id[83] & 0xc400) == 0x4400 &&
            ((geometry & 0xd000) != 0x5000 || (id[117] == 256 && !id[118]))) {
            ahci_sectors = id[100] | ((u64)id[101] << 16) |
                           ((u64)id[102] << 32) | ((u64)id[103] << 48);
            if (ahci_sectors)
                return 1;
        }
    }
    ahci_stop(port);
    ahci_port = 0;
    return 0;
}

static int ahci_read(u32 lba, u8 *buffer)
{
    if (lba >= ahci_sectors)
        return 0;
    if (!ahci_transfer(0x25, lba)) {
        ahci_stop(ahci_port);
        ahci_port = 0;
        return 0;
    }
    for (unsigned i = 0; i < 512; ++i)
        buffer[i] = ahci_data[i];
    return 1;
}
