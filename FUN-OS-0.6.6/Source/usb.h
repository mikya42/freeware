/* Polling UHCI driver for one directly attached full-speed USB BOT disk. */
static u16 usb_io;
static unsigned usb_port, usb_address, usb_packet, usb_in, usb_out;
static unsigned usb_in_packet, usb_out_packet, usb_in_toggle, usb_out_toggle;
static u32 usb_blocks, usb_tag;
static volatile u32 usb_frames[1024] __attribute__((aligned(4096)));
static volatile u32 usb_qh[2] __attribute__((aligned(16)));
static volatile u32 usb_td[4] __attribute__((aligned(16)));
static u8 usb_data[512];
static volatile u8 uhci_packet[64] __attribute__((aligned(64)));

static u16 inw(u16 port)
{
    u16 value;
    __asm__ volatile ("inw %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static void outw(u16 port, u16 value)
{
    __asm__ volatile ("outw %0, %1" : : "a"(value), "Nd"(port));
}

static void usb_progress(unsigned frames)
{
    u16 start = inw(usb_io + 6);
    for (unsigned tries = 0; tries < 2000000; ++tries)
        if (((inw(usb_io + 6) - start) & 2047) >= frames)
            break;
}

static void usb_init(void)
{
    for (u32 dev = 0; dev < 0x1000000; dev += 0x100) {
        if (pci_read(dev, 8) >> 8 != 0x0c0300)
            continue;
        u32 bar = pci_read(dev, 0x20);
        if (!(bar & 1) || !(bar & 0xffe0) || bar > 0xffff)
            continue;
        usb_io = bar & 0xffe0;
        u16 command = pci_read(dev, 4);
        pci_select(dev, 4);
        outw(0xcfc, command | 5);
        pci_select(dev, 0xc0);
        outw(0xcfc, 0x2000);
        outw(usb_io, 2);
        unsigned tries = 100000;
        while ((inw(usb_io) & 2) && --tries) {}
        if (!tries) {
            usb_io = 0;
            return;
        }
        outw(usb_io + 4, 0);
        usb_qh[0] = usb_qh[1] = 1;
        for (unsigned i = 0; i < 1024; ++i)
            usb_frames[i] = (u32)usb_qh | 2;
        u32 base = (u32)usb_frames;
        __asm__ volatile ("outl %0, %1" : : "a"(base), "Nd"((u16)(usb_io + 8)));
        outw(usb_io + 6, 0);
        outw(usb_io, 0xc1);
        return;
    }
}

static int usb_packet_io(unsigned pid, unsigned ep, unsigned toggle, u8 *data, unsigned count)
{
    if (count > sizeof uhci_packet)
        return -1;
    if (pid != 0x69)
        for (unsigned i = 0; i < count; ++i)
            uhci_packet[i] = data[i];
    usb_td[0] = 1;
    usb_td[1] = 0x18800000; /* Active, three error retries. */
    usb_td[2] = pid | usb_address << 8 | ep << 15 | toggle << 19 |
                ((count - 1) & 2047) << 21;
    usb_td[3] = (u32)uhci_packet;
    usb_qh[1] = (u32)usb_td;
    u16 start = inw(usb_io + 6);
    for (unsigned tries = 0; tries < 2000000; ++tries) {
        u32 status = usb_td[1];
        if (!(status & 0x800000)) {
            usb_qh[1] = 1;
            usb_progress(2);
            if (status & 0x760000)
                return -1;
            unsigned actual = (status + 1) & 2047;
            if (actual > count)
                return -1;
            if (pid == 0x69)
                for (unsigned i = 0; i < actual; ++i)
                    data[i] = uhci_packet[i];
            return actual;
        }
        if (((inw(usb_io + 6) - start) & 2047) >= 250)
            break;
    }
    usb_qh[1] = 1;
    usb_progress(2);
    return -1;
}

static int usb_control(u8 type, u8 request, u16 value, u8 *buffer, unsigned size)
{
    u8 setup[8] = {type, request, value, value >> 8, 0, 0, size, size >> 8};
    if (usb_packet_io(0x2d, 0, 0, setup, 8) != 8)
        return 0;
    unsigned received = 0, toggle = 1;
    while (received < size) {
        unsigned count = size - received;
        if (count > usb_packet)
            count = usb_packet;
        int got = usb_packet_io(0x69, 0, toggle, buffer + received, count);
        if (got < 0 || (unsigned)got > count)
            return 0;
        received += got;
        toggle ^= 1;
        if ((unsigned)got != count)
            break;
    }
    if (usb_packet_io((type & 128) ? 0xe1 : 0x69, 0, 1, 0, 0) != 0)
        return 0;
    return received == size;
}

static int usb_bulk(int input, u8 *buffer, unsigned size)
{
    unsigned *toggle = input ? &usb_in_toggle : &usb_out_toggle;
    unsigned packet = input ? usb_in_packet : usb_out_packet;
    unsigned endpoint = input ? usb_in : usb_out;
    while (size) {
        unsigned count = size < packet ? size : packet;
        int got = usb_packet_io(input ? 0x69 : 0xe1, endpoint, *toggle, buffer, count);
        if (got != (int)count)
            return 0;
        *toggle ^= 1;
        buffer += count;
        size -= count;
    }
    return 1;
}

static u32 usb_le32(const u8 *p)
{
    return (u32)p[0] | (u32)p[1] << 8 | (u32)p[2] << 16 | (u32)p[3] << 24;
}

static u32 usb_be32(const u8 *p)
{
    return (u32)p[3] | (u32)p[2] << 8 | (u32)p[1] << 16 | (u32)p[0] << 24;
}

static int usb_scsi(const u8 *command, unsigned length, u8 *buffer, unsigned count)
{
    u8 cbw[31] = {'U','S','B','C'};
    u8 csw[13];
    ++usb_tag;
    for (unsigned i = 0; i < 4; ++i) {
        cbw[4+i] = usb_tag >> (i * 8);
        cbw[8+i] = count >> (i * 8);
    }
    cbw[12] = 128;
    cbw[14] = length;
    for (unsigned i = 0; i < length; ++i)
        cbw[15+i] = command[i];
    return usb_bulk(0, cbw, sizeof cbw) && usb_bulk(1, buffer, count) &&
           usb_bulk(1, csw, sizeof csw) && usb_le32(csw) == 0x53425355 &&
           usb_le32(csw + 4) == usb_tag && !usb_le32(csw + 8) && !csw[12];
}

static int usb_enumerate(unsigned port)
{
    u16 reg = usb_io + 0x10 + port * 2;
    outw(reg, 0x200);
    usb_progress(55);
    outw(reg, 0);
    usb_progress(12);
    outw(reg, 4);
    usb_progress(12);
    if ((inw(reg) & 0x105) != 5)
        return 0;
    usb_address = 0;
    usb_packet = 8;
    if (!usb_control(0x80, 6, 0x100, usb_data, 8))
        return 0;
    usb_packet = usb_data[7];
    if ((usb_packet != 8 && usb_packet != 16 && usb_packet != 32 && usb_packet != 64) ||
        !usb_control(0, 5, 1, 0, 0))
        return 0;
    usb_progress(4);
    usb_address = 1;
    if (!usb_control(0x80, 6, 0x200, usb_data, 9))
        return 0;
    unsigned length = usb_data[2] | usb_data[3] << 8;
    if (length < 9 || length > sizeof usb_data ||
        !usb_control(0x80, 6, 0x200, usb_data, length))
        return 0;
    unsigned configuration = usb_data[5];
    unsigned storage = 0;
    usb_in = usb_out = 0;
    for (unsigned i = 0; i + 2 <= length;) {
        const u8 *d = usb_data + i;
        if (d[0] < 2 || d[0] > length - i)
            return 0;
        if (d[1] == 4 && d[0] >= 9) {
            if (usb_in && usb_out)
                break;
            usb_in = usb_out = 0;
            storage = d[3] == 0 && d[5] == 8 && d[6] == 6 && d[7] == 0x50;
        } else if (storage && d[1] == 5 && d[0] >= 7 && (d[3] & 3) == 2) {
            unsigned packet = d[4] | d[5] << 8;
            if (!packet || packet > 64 || !(d[2] & 15))
                return 0;
            if (d[2] & 128) {
                usb_in = d[2] & 15;
                usb_in_packet = packet;
            } else {
                usb_out = d[2] & 15;
                usb_out_packet = packet;
            }
        }
        i += d[0];
    }
    if (!usb_in || !usb_out || !usb_control(0, 9, configuration, 0, 0))
        return 0;
    usb_in_toggle = usb_out_toggle = 0;
    const u8 capacity[10] = {0x25};
    if (!usb_scsi(capacity, sizeof capacity, usb_data, 8)) {
        const u8 sense[6] = {3, 0, 0, 0, 18, 0};
        if (!usb_scsi(sense, sizeof sense, usb_data, 18) ||
            !usb_scsi(capacity, sizeof capacity, usb_data, 8))
            return 0;
    }
    if (usb_be32(usb_data + 4) != 512)
        return 0;
    usb_blocks = usb_be32(usb_data) + 1;
    return usb_blocks != 0;
}

static unsigned usb_connection(void)
{
    if (!usb_io)
        return 0;
    return (inw(usb_io + 0x10) & 3) | ((inw(usb_io + 0x12) & 3) << 2);
}

static int usb_mount_device(void)
{
    if (!usb_io)
        return 0;
    if (usb_blocks && (inw(usb_io + 0x10 + usb_port * 2) & 7) == 5)
        return 1;
    usb_blocks = 0;
    for (unsigned port = 0; port < 2; ++port) {
        u16 reg = usb_io + 0x10 + port * 2;
        if (!(inw(reg) & 1))
            continue;
        outw(reg, 10); /* Clear connection and enable-change flags. */
        if (usb_enumerate(port)) {
            usb_port = port;
            return 1;
        }
        outw(reg, 0); /* Leave unclaimed devices disabled at address zero. */
    }
    return 0;
}

static int usb_read(u32 lba, u8 *buffer)
{
    if (lba >= usb_blocks || (inw(usb_io + 0x10 + usb_port * 2) & 7) != 5)
        return 0;
    u8 command[10] = {0x28, 0, lba >> 24, lba >> 16, lba >> 8, lba, 0, 0, 1, 0};
    if (usb_scsi(command, sizeof command, usb_data, 512)) {
        for (unsigned i = 0; i < 512; ++i)
            buffer[i] = usb_data[i];
        return 1;
    }
    usb_blocks = 0;
    return 0;
}
