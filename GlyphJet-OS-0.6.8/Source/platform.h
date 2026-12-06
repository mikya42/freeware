/* x86 hardware, memory, and task support for the kernel. */
enum { PAGE = 4096, LIMIT = 64 * 1024 * 1024, FIRST_PAGE = 256,
       USER_BASE = 0x40000000, USER_CODE_PAGES = 8, USER_STACK_PAGES = 24,
       USER_STACK = USER_BASE + (USER_CODE_PAGES + 1) * PAGE, KERNEL_PDE = LIMIT / (PAGE * 1024) };
typedef unsigned long long u64;

static void zero_page(u32 address)
{
    for (unsigned i = 0; i < PAGE / 4; ++i)
        ((u32 *)address)[i] = 0;
}

static u8 available[LIMIT / PAGE];
static unsigned free_pages;

struct e820_region {
    u64 base, length;
    u32 type, attributes;
} __attribute__((packed));

static void memory_init(void)
{
    unsigned count = *(volatile u16 *)0x5000;
    const struct e820_region *map = (const void *)0x5004;
    /* Mark usable ranges first, then let overlapping reservations win. */
    for (unsigned pass = 0; pass < 2; ++pass) {
        for (unsigned i = 0; i < count; ++i) {
            const struct e820_region *r = &map[i];
            int usable = r->type == 1;
            if (usable != (pass == 0) || !(r->attributes & 1) ||
                !r->length || r->base >= LIMIT)
                continue;
            u32 start = r->base;
            u32 end = r->length >= LIMIT - start ? LIMIT : start + (u32)r->length;
            unsigned first = (start + (usable ? PAGE - 1 : 0)) / PAGE;
            unsigned last = (end + (usable ? 0 : PAGE - 1)) / PAGE;
            if (first < FIRST_PAGE)
                first = FIRST_PAGE;
            for (unsigned page = first; page < last; ++page)
                available[page] = usable;
        }
    }
    for (unsigned i = FIRST_PAGE; i < LIMIT / PAGE; ++i)
        free_pages += available[i];
}

static u32 pages_alloc(unsigned count)
{
    unsigned run = 0;
    for (unsigned i = FIRST_PAGE; i < LIMIT / PAGE; ++i) {
        run = available[i] ? run + 1 : 0;
        if (run == count) {
            unsigned first = i + 1 - count;
            for (unsigned page = first; page <= i; ++page) {
                available[page] = 0;
                zero_page(page * PAGE);
            }
            free_pages -= count;
            return first * PAGE;
        }
    }
    return 0;
}

static void pages_free(u32 base, unsigned count)
{
    if (!base)
        return;
    for (unsigned i = 0; i < count; ++i)
        available[base / PAGE + i] = 1;
    free_pages += count;
}

static void *heap_alloc(unsigned bytes)
{
    if (!bytes || bytes > LIMIT - PAGE)
        return 0;
    unsigned pages = (bytes + 16 + PAGE - 1) / PAGE;
    u32 base = pages_alloc(pages);
    if (!base)
        return 0;
    *(u32 *)base = pages;
    return (void *)(base + 16);
}

static void heap_free(void *allocation)
{
    if (allocation) {
        u32 base = (u32)allocation - 16;
        pages_free(base, *(u32 *)base);
    }
}

struct idt_gate {
    u16 offset_low, selector;
    u8 zero, flags;
    u16 offset_high;
} __attribute__((packed));

struct table_pointer { u16 limit; u32 base; } __attribute__((packed));
static struct idt_gate idt[256];
static u64 gdt[6] = {0, 0x00cf9a000000ffffULL, 0x00cf92000000ffffULL,
                      0x00cffa000000ffffULL, 0x00cff2000000ffffULL, 0};
static u32 tss[26];
static u8 interrupt_stack[4096] __attribute__((aligned(16)));
extern void (*vector_table[32])(void);
extern void irq_timer(void), irq_keyboard(void), syscall_entry(void), launch_entry(void);
extern void load_tables(const struct table_pointer *);
extern const u8 user_start[], user_end[];

static void set_gate(unsigned vector, void (*handler)(void), u8 flags)
{
    u32 address = (u32)handler;
    idt[vector] = (struct idt_gate){address, 8, 0, flags, address >> 16};
}

static void pic_out(u16 port, u8 value)
{
    outb(port, value);
    outb(0x80, 0);
}

static void interrupts_init(void)
{
    u32 base = (u32)tss;
    tss[1] = (u32)(interrupt_stack + sizeof interrupt_stack);
    tss[2] = 0x10;
    tss[25] = sizeof tss << 16;  /* I/O bitmap beyond the TSS limit. */
    gdt[5] = (sizeof tss - 1) | ((u64)(base & 0xffffff) << 16) |
             (0x89ULL << 40) | ((u64)(base >> 24) << 56);
    const struct table_pointer gdtr = {sizeof gdt - 1, (u32)gdt};
    load_tables(&gdtr);
    for (unsigned i = 0; i < 32; ++i)
        set_gate(i, vector_table[i], 0x8e);
    set_gate(32, irq_timer, 0x8e);
    set_gate(33, irq_keyboard, 0x8e);
    set_gate(128, syscall_entry, 0xee);
    set_gate(129, launch_entry, 0x8e);
    const struct table_pointer idtr = {sizeof idt - 1, (u32)idt};
    __asm__ volatile ("lidt %0" : : "m"(idtr) : "memory");
    pic_out(0x20, 0x11); pic_out(0xa0, 0x11);
    pic_out(0x21, 0x20); pic_out(0xa1, 0x28);
    pic_out(0x21, 4);    pic_out(0xa1, 2);
    pic_out(0x21, 1);    pic_out(0xa1, 1);
    pic_out(0x21, 0xfc); pic_out(0xa1, 0xff);
    outb(0x43, 0x34);
    outb(0x40, 11932 & 255);
    outb(0x40, 11932 >> 8);
    __asm__ volatile ("sti" : : : "memory");
}

static volatile u32 ticks, keyboard_irqs;
static volatile unsigned key_head, key_tail;
static volatile char key_queue[64];
static char decode_key(u8 code);
static void keyboard_interrupt(void)
{
    ++keyboard_irqs;
    u8 status = inb(0x64);
    if (!(status & 1))
        return;
    u8 code = inb(0x60);
    if (status & 0xe0)
        return;
    char key = decode_key(code);
    unsigned head = key_head, next = (head + 1) % sizeof key_queue;
    if (key && next != key_tail) {
        key_queue[head] = key;
        key_head = next;
    }
}

struct frame {
    u32 edi, esi, ebp, unused, ebx, edx, ecx, eax;
    u32 vector, error, eip, cs, flags, esp, ss;
};
struct task {
    struct frame frame;
    u32 directory;
    unsigned runnable, slices, result, fault;
};

static u32 kernel_directory, user_code, user_code_pages;
static struct task tasks[2];
static struct frame *shell_frame;
static unsigned current, running;

static void activate(u32 directory)
{
    __asm__ volatile ("mov %0, %%cr3" : : "r"(directory) : "memory");
}

static int paging_init(void)
{
    kernel_directory = pages_alloc(1 + KERNEL_PDE);
    if (!kernel_directory)
        return 0;
    u32 *directory = (u32 *)kernel_directory;
    u32 *tables = (u32 *)(kernel_directory + PAGE);
    for (unsigned i = 0; i < KERNEL_PDE; ++i)
        directory[i] = (u32)(tables + i * 1024) | 3;
    for (unsigned i = 1; i < LIMIT / PAGE; ++i)
        tables[i] = i * PAGE | 3;
    activate(kernel_directory);
    u32 cr0;
    __asm__ volatile ("mov %%cr0, %0" : "=r"(cr0));
    cr0 |= 0x80010000; /* Paging and supervisor write protection. */
    __asm__ volatile ("mov %0, %%cr0" : : "r"(cr0) : "memory");
    return 1;
}

static struct frame *switch_task(unsigned next)
{
    current = next;
    ++tasks[next].slices;
    activate(tasks[next].directory);
    return &tasks[next].frame;
}

static struct frame *finish_task(void)
{
    tasks[current].runnable = 0;
    if (tasks[current ^ 1].runnable)
        return switch_task(current ^ 1);
    running = 0;
    activate(kernel_directory);
    return shell_frame;
}

static char read_key(void);
static void serial_text(const char *);
static void serial_number(unsigned);
static void clear_console(void);
static unsigned app_display;
static u8 assembled_image[USER_CODE_PAGES * PAGE];
static u32 assembled_size;
enum { NAME_BYTES = 13, FILE_BATCH = 11 };
struct user_file_entry {
    char name[NAME_BYTES];
    u8 attributes;
    u16 cluster;
    u32 size;
};
_Static_assert(sizeof(struct user_file_entry) == 20, "File entry ABI");
static char next_executable[NAME_BYTES];
static u32 next_directory;
static int next_pong;
static unsigned usb_connection(void);
static unsigned install_app(u32, const char *);
static u32 user_file_read(u32, const char *, u8 *, u32, u32, int);
static u32 user_file_list(u32, u32, struct user_file_entry *, u32);

static int user_range(u32 address, u32 length, u32 base, u32 span)
{
    return address >= base && address - base < span &&
           length <= span - (address - base);
}

static int copy_user_name(u32 address, char *name)
{
    for (unsigned i = 0; i < NAME_BYTES; ++i) {
        if (!user_range(address + i, 1, USER_BASE, user_code_pages * PAGE) &&
            !user_range(address + i, 1, USER_STACK, USER_STACK_PAGES * PAGE))
            return 0;
        name[i] = *(const char *)(address + i);
        if (!name[i])
            return i;
    }
    return 0;
}

static u32 read_user_file(u32 directory, u32 name, u32 buffer, u32 capacity, u32 offset, int partial)
{
    char filename[NAME_BYTES];
    if (!capacity || !user_range(buffer, capacity, USER_STACK, USER_STACK_PAGES * PAGE) ||
        !copy_user_name(name, filename))
        return (u32)-1;
    return user_file_read(directory, filename, (u8 *)buffer, capacity, offset, partial);
}

static int request_executable(u32 address)
{
    char filename[NAME_BYTES];
    int length = copy_user_name(address, filename);
    if (length < 5 || filename[length - 4] != '.' ||
        (filename[length - 3] | 32) != 'f' ||
        (filename[length - 2] | 32) != 'e' ||
        (filename[length - 1] | 32) != 'x')
        return 0;
    for (int i = 0; i <= length; ++i)
        next_executable[i] = filename[i];
    return 1;
}

enum { DUNGEON_STATE_BYTES = 280 };
static int dungeon_app;
static u32 dungeon_checkpoint(u32 address, int save);

struct frame *interrupt_dispatch(struct frame *frame)
{
    unsigned user = frame->cs & 3;
    switch (frame->vector) {
    case 32:
        ++ticks;
        outb(0x20, 0x20);
        if (user && running && ticks % 5 == 0 && tasks[current ^ 1].runnable) {
            tasks[current].frame = *frame;
            return switch_task(current ^ 1);
        }
        break;
    case 33:
        keyboard_interrupt();
        outb(0x20, 0x20);
        break;
    case 128:
        if (!user || !running)
            break;
        switch (frame->eax) {
        case 0: frame->eax = ticks; break;
        case 1: tasks[current].result = frame->ebx; return finish_task();
        case 2: frame->eax = current + 1; break;
        case 3: {
            u32 c = frame->ebx;
            if (c == '\n' || c == '\b' || (c >= 32 && c <= 126)) {
                put(c);
                frame->eax = 0;
            } else {
                frame->eax = (u32)-1;
            }
            break;
        }
        case 4: frame->eax = (u8)read_key(); break;
        case 5: /* Cursor, 1-based column in EBX and row in ECX. */
            if (!frame->ebx || frame->ebx > WIDTH || !frame->ecx || frame->ecx > HEIGHT) {
                frame->eax = (u32)-1;
                break;
            }
            row = frame->ecx - 1;
            col = frame->ebx - 1;
            serial_text("\033[");
            serial_number(frame->ecx);
            serial_put(';');
            serial_number(frame->ebx);
            serial_put('H');
            frame->eax = 0;
            app_display = 1;
            break;
        case 6: /* ANSI indexed foreground color. */
            if (frame->ebx > 255) {
                frame->eax = (u32)-1;
                break;
            }
            serial_text("\033[38;5;");
            serial_number(frame->ebx);
            serial_put('m');
            frame->eax = 0;
            app_display = 1;
            break;
        case 7:
            clear_console();
            serial_text("\033[?25l");
            frame->eax = 0;
            app_display = 1;
            break;
        case 8:
            frame->eax = read_user_file(0, frame->ebx, frame->ecx, frame->edx, 0, 0);
            break;
        case 9: {
            u32 address = frame->ebx, size = frame->ecx;
            frame->eax = (u32)-1;
            if (!size || size > sizeof assembled_image || !user_range(address, size, USER_STACK, USER_STACK_PAGES * PAGE))
                break;
            for (u32 i = 0; i < size; ++i)
                assembled_image[i] = ((const u8 *)address)[i];
            assembled_size = size;
            frame->eax = size;
            break;
        }
        case 10: {
            u32 address = frame->ebx, size = frame->ecx;
            frame->eax = (u32)-1;
            if (!size || size > sizeof assembled_image ||
                !user_range(address, size, USER_STACK, USER_STACK_PAGES * PAGE))
                break;
            u32 i = 0;
            if (size == assembled_size)
                while (i < size && ((const u8 *)address)[i] == assembled_image[i])
                    ++i;
            frame->eax = i == size;
            break;
        }
        case 11:
        case 15: {
            u32 directory = frame->eax == 15 ? frame->edi : 0;
            u32 buffer = frame->ecx, count = frame->edx;
            frame->eax = (u32)-1;
            if (count && count <= FILE_BATCH &&
                user_range(buffer, count * sizeof(struct user_file_entry),
                           USER_STACK, USER_STACK_PAGES * PAGE))
                frame->eax = user_file_list(directory, frame->ebx, (struct user_file_entry *)buffer, count);
            break;
        }
        case 12:
        case 16:
            frame->eax = read_user_file(frame->eax == 16 ? frame->edi : 0,
                                        frame->ebx, frame->ecx, frame->edx, frame->esi, 1);
            break;
        case 14:
            next_pong = 1;
            tasks[current].result = 0;
            return finish_task();
        case 13:
        case 17:
            if (request_executable(frame->ebx)) {
                next_directory = frame->eax == 17 ? frame->edi : 0;
                tasks[current].result = 0;
                return finish_task();
            }
            frame->eax = (u32)-1;
            break;
        case 18:
            frame->eax = usb_connection();
            break;
        case 19: {
            char filename[NAME_BYTES];
            frame->eax = 1;
            if ((frame->edi & 0x80000000u) && copy_user_name(frame->ebx, filename))
                frame->eax = install_app(frame->edi, filename);
            break;
        }
        case 20:
        case 21:
            frame->eax = dungeon_app &&
                user_range(frame->ebx, DUNGEON_STATE_BYTES, USER_STACK, USER_STACK_PAGES * PAGE)
                ? dungeon_checkpoint(frame->ebx, frame->eax == 20) : (u32)-1;
            break;
        default: frame->eax = (u32)-1; break;
        }
        break;
    case 129:
        shell_frame = frame;
        running = 1;
        return switch_task(0);
    default:
        if (user && running) {
            tasks[current].fault = frame->vector + 1;
            return finish_task();
        }
        print("\nCPU exception. GlyphJet OS halted.\n");
        for (;;)
            __asm__ volatile ("cli; hlt");
    }
    return frame;
}

static void print_number(unsigned number)
{
    if (number >= 10)
        print_number(number / 10);
    put('0' + number % 10);
}

static int create_task(unsigned made, u32 offset, u32 argument)
{
    u32 base = pages_alloc(2 + USER_STACK_PAGES);
    if (!base)
        return 0;
    tasks[made] = (struct task){.directory = base, .runnable = 1,
        .frame = {.ecx = argument, .eip = USER_BASE + offset, .cs = 0x1b, .flags = 0x202,
                  .esp = USER_STACK + USER_STACK_PAGES * PAGE, .ss = 0x23}};
    u32 *directory = (u32 *)base;
    u32 *table = (u32 *)(base + PAGE);
    for (unsigned i = 0; i < KERNEL_PDE; ++i)
        directory[i] = ((u32 *)kernel_directory)[i];
    directory[1023] = ((u32 *)kernel_directory)[1023];
    directory[USER_BASE >> 22] = (u32)table | 7;
    for (unsigned i = 0; i < user_code_pages; ++i)
        table[i] = (user_code + i * PAGE) | 5;
    for (unsigned i = 0; i < USER_STACK_PAGES; ++i)
        table[USER_CODE_PAGES + 1 + i] = (base + (2 + i) * PAGE) | 7;
    return 1;
}

static void task_demo(unsigned guard)
{
    if (!kernel_directory) {
        print("Paging unavailable.\n");
        return;
    }
    user_code_pages = 1;
    user_code = pages_alloc(user_code_pages);
    if (!user_code) {
        print("Out of memory.\n");
        return;
    }
    for (unsigned i = 0; i < (u32)user_end - (u32)user_start; ++i)
        ((u8 *)user_code)[i] = user_start[i];
    unsigned made = 0;
    for (; made < 2; ++made) {
        if (!create_task(made, 0, guard && made == 0))
            break;
    }
    if (made == 2) {
        __asm__ volatile ("int $0x81" : : : "memory", "cc");
        for (unsigned i = 0; i < made; ++i) {
            print("Ring-3 task "); print_number(i + 1);
            print(" slices "); print_number(tasks[i].slices);
            print(tasks[i].fault ? " fault " : " exit ");
            print_number(tasks[i].fault ? tasks[i].fault - 1 : tasks[i].result);
            put('\n');
        }
    } else {
        print("Out of memory.\n");
    }
    for (unsigned i = 0; i < made; ++i)
        pages_free(tasks[i].directory, 2 + USER_STACK_PAGES);
    pages_free(user_code, user_code_pages);
}
