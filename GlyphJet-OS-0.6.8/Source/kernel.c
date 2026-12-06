typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

enum { WIDTH = 80, HEIGHT = 25, COM1 = 0x3f8 };
static volatile u16 *const screen = (volatile u16 *)0xb8000;
static unsigned row, col;

static inline u8 inb(u16 port)
{
    u8 value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static inline void outb(u16 port, u8 value)
{
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static void serial_init(void)
{
    outb(COM1 + 1, 0);
    outb(COM1 + 3, 0x80);
    outb(COM1, 1);
    outb(COM1 + 1, 0);
    outb(COM1 + 3, 3);
    outb(COM1 + 2, 7);
    outb(COM1 + 4, 3);
}

static void serial_put(char c)
{
    for (unsigned tries = 0; tries < 100000; ++tries) {
        if (inb(COM1 + 5) & 0x20) {
            outb(COM1, c);
            return;
        }
    }
}

static void clear_screen(void)
{
    for (unsigned i = 0; i < WIDTH * HEIGHT; ++i)
        screen[i] = 0x0720;
    row = col = 0;
}

static void put(char c)
{
    if (c == '\n') {
        serial_put('\r');
        col = 0;
        ++row;
    } else if (c == '\b') {
        if (col == 0)
            return;
        --col;
        screen[row * WIDTH + col] = 0x0720;
        serial_put('\b');
        serial_put(' ');
    } else {
        screen[row * WIDTH + col++] = 0x0700 | (u8)c;
        if (col == WIDTH) {
            col = 0;
            ++row;
        }
    }
    serial_put(c);
    if (row == HEIGHT) {
        for (unsigned i = 0; i < WIDTH * (HEIGHT - 1); ++i)
            screen[i] = screen[i + WIDTH];
        for (unsigned i = WIDTH * (HEIGHT - 1); i < WIDTH * HEIGHT; ++i)
            screen[i] = 0x0720;
        --row;
    }
}

static void print(const char *message)
{
    while (*message)
        put(*message++);
}

#include "platform.h"
#include "ahci.h"
#include "usb.h"
#include "storage.h"
#include "install.h"
#include "checkpoint.h"

static char decode_key(u8 code)
{
    static const char keys[128] = {
        [0x01] = 27, [0x34] = '.', [0x0e] = '\b', [0x1c] = '\n', [0x39] = ' ',
        [0x10] = 'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p',
        [0x1e] = 'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l',
        [0x2c] = 'z', 'x', 'c', 'v', 'b', 'n', 'm',
        [0x02] = '1', '2', '3', '4', '5', '6', '7', '8', '9', '0'
    };
    static unsigned extended_bytes;
    static u8 prefix;
    if (extended_bytes) {
        --extended_bytes;
        if (prefix == 0xe0) {
            switch (code) {
            case 0x4b: return 0x80;
            case 0x4d: return 0x81;
            case 0x48: return 0x82;
            case 0x50: return 0x83;
            }
        }
        return 0;
    }
    if (code == 0xe0 || code == 0xe1) {
        prefix = code;
        extended_bytes = code == 0xe0 ? 1 : 5;
        return 0;
    }
    return code < 128 ? keys[code] : 0;
}

static char read_key(void)
{
    if (inb(COM1 + 5) & 1) {
        char c = inb(COM1);
        if (c == '\r') return '\n';
        if (c == 127) return '\b';
        return c;
    }
    unsigned tail = key_tail;
    if (tail == key_head)
        return 0;
    char key = key_queue[tail];
    key_tail = (tail + 1) % sizeof key_queue;
    return key;
}

static void serial_text(const char *message)
{
    while (*message)
        serial_put(*message++);
}

static void serial_number(unsigned number)
{
    if (number >= 10)
        serial_number(number / 10);
    serial_put('0' + number % 10);
}

static void clear_console(void)
{
    clear_screen();
    serial_text("\033[2J\033[H");
}

enum { COURT_WIDTH = 36, COURT_HEIGHT = 13, PADDLE = 3, WIN_SCORE = 5 };

struct rally {
    int player, cpu;
    int x, y, dx, dy;
    int points, cpu_points;
    unsigned tick;
};

static void serve(struct rally *game, int direction)
{
    game->x = COURT_WIDTH / 2;
    game->y = COURT_HEIGHT / 2;
    game->dx = direction;
    game->dy = (game->points + game->cpu_points) % 2 ? 1 : -1;
}

static void move_paddle(int *position, int direction)
{
    int next = *position + direction;
    if (next >= 1 && next <= COURT_HEIGHT - PADDLE - 1)
        *position = next;
}

static int covers(int paddle, int y)
{
    return y >= paddle && y < paddle + PADDLE;
}

static void advance(struct rally *game)
{
    /* Give the player time to respond by moving the CPU every third tick. */
    if (game->tick % 3 == 0) {
        const int center = game->cpu + PADDLE / 2;
        if (game->y != center)
            move_paddle(&game->cpu, game->y > center ? 1 : -1);
    }
    if (game->tick++ % 2)
        return;

    if (game->y + game->dy == 0 || game->y + game->dy == COURT_HEIGHT - 1)
        game->dy = -game->dy;
    game->y += game->dy;
    game->x += game->dx;
    if (game->x == 1 && covers(game->player, game->y)) {
        game->dx = 1;
        game->dy = game->y - game->player - 1;
    } else if (game->x == COURT_WIDTH - 2 && covers(game->cpu, game->y)) {
        game->dx = -1;
        game->dy = game->y - game->cpu - 1;
    } else if (game->x == 0) {
        ++game->cpu_points;
        serve(game, -1);
    } else if (game->x == COURT_WIDTH - 1) {
        ++game->points;
        serve(game, 1);
    }
}

static void draw_court(const struct rally *game)
{
    row = col = 0;
    serial_text("\033[H");
    print("GlyphJet OS PADDLE RALLY   You ");
    put('0' + game->points);
    print(" / CPU ");
    put('0' + game->cpu_points);
    put('\n');
    for (int y = 0; y < COURT_HEIGHT; ++y) {
        for (int x = 0; x < COURT_WIDTH; ++x) {
            char tile = ' ';
            if (x == game->x && y == game->y)
                tile = 'o';
            else if (y == 0 || y == COURT_HEIGHT - 1)
                tile = x == 0 || x == COURT_WIDTH - 1 ? '+' : '-';
            else if ((x == 1 && covers(game->player, y)) ||
                     (x == COURT_WIDTH - 2 && covers(game->cpu, y)))
                tile = '|';
            else if (x == COURT_WIDTH / 2 && y % 2 == 0)
                tile = ':';
            put(tile);
        }
        put('\n');
    }
    print("W/S move   Q quit   First to 5\n");
}

static void start_frame_clock(void)
{
    /* PIT channel 2, mode 0. 59,659 ticks are about 50 ms. */
    u8 gate = inb(0x61) & 0xfc;
    outb(0x61, gate);
    outb(0x43, 0xb0);
    outb(0x42, 59659 & 0xff);
    outb(0x42, 59659 >> 8);
    outb(0x61, gate | 1);
}

static void play_pong(void)
{
    struct rally game = {.player = 5, .cpu = 5};
    const u8 saved_gate = inb(0x61) & 3;
    serve(&game, -1);
    clear_console();
    serial_text("\033[?25l");
    draw_court(&game);
    start_frame_clock();

    while (game.points < WIN_SCORE && game.cpu_points < WIN_SCORE) {
        char key = read_key();
        if (key == 'q' || key == 'Q' || key == 27)
            break;
        if (key == 'w' || key == 'W')
            move_paddle(&game.player, -1);
        if (key == 's' || key == 'S')
            move_paddle(&game.player, 1);
        /* OUT2 goes high at the end of each frame interval. */
        if (inb(0x61) & 0x20) {
            start_frame_clock();
            advance(&game);
            draw_court(&game);
        } else {
            __asm__ volatile ("pause");
        }
    }
    outb(0x61, (inb(0x61) & 0xfc) | saved_gate);
    clear_console();
    serial_text("\033[?25h");
    if (game.points == WIN_SCORE)
        print("You win!\n");
    else if (game.cpu_points == WIN_SCORE)
        print("CPU wins!\n");
    else
        print("Match ended.\n");
    print("Final score: you ");
    put('0' + game.points);
    print(", CPU ");
    put('0' + game.cpu_points);
    put('\n');
}

static int equal(const char *a, const char *b)
{
    while (*a && *a == *b) {
        ++a;
        ++b;
    }
    return *a == *b;
}

static void run_app_once(u32 directory, const char *file)
{
    if (!kernel_directory) {
        print("Paging unavailable.\n");
        return;
    }
    user_code_pages = USER_CODE_PAGES;
    user_code = pages_alloc(user_code_pages);
    if (!user_code) {
        print("Out of memory.\n");
        return;
    }
    u8 *image = (u8 *)user_code;
    u32 size;
    if (same_name(file, "@output")) {
        size = assembled_size;
        if (size <= 8) {
            print("No complete FEX1 image in the output slot.\n");
            size = 0;
        }
        for (u32 i = 0; i < size; ++i)
            image[i] = assembled_image[i];
    } else {
        size = fat_command(directory, file, image);
    }
    if (size) {
        u32 entry = le32(image + 4);
        if (le32(image) != 0x31584546 || entry < 8 || entry >= size) {
            print("Invalid FEX1 executable.\n");
        } else if (!create_task(0, entry, 0)) {
            print("Out of memory.\n");
        } else {
            dungeon_app = same_name(file, "ZDUNGEON.FEX");
            __asm__ volatile ("int $0x81" : : : "memory", "cc");
            dungeon_app = 0;
            if (app_display) {
                serial_text("\033[0m\033[?25h");
                clear_console();
                app_display = 0;
            }
            if (!next_executable[0] && !next_pong) {
                print(tasks[0].fault ? "\nProgram fault " : "\nProgram exit ");
                print_number(tasks[0].fault ? tasks[0].fault - 1 : tasks[0].result);
                put('\n');
            }
            pages_free(tasks[0].directory, 2 + USER_STACK_PAGES);
        }
    }
    pages_free(user_code, user_code_pages);
}

static void run_app(const char *file)
{
    char selected[NAME_BYTES];
    u32 directory = 0;
    for (;;) {
        next_executable[0] = 0;
        next_pong = 0;
        run_app_once(directory, file);
        if (next_pong) {
            play_pong();
            return;
        }
        if (!next_executable[0])
            return;
        unsigned i = 0;
        do {
            selected[i] = next_executable[i];
        } while (selected[i++]);
        file = selected;
        directory = next_directory;
    }
}

static void command(const char *line)
{
    if (equal(line, "help"))
        print("help  about  clear  pong  ticks  mem  tasks  guard  alphabet  files  ls  cat FILE  run FILE  fault  halt\n");
    else if (equal(line, "about"))
        print("GlyphJet OS 0.6.8 | 32-bit x86 | Assembly + freestanding C\n");
    else if (equal(line, "clear"))
        clear_console();
    else if (equal(line, "pong"))
        play_pong();
    else if (equal(line, "ticks")) {
        print("Timer ticks "); print_number(ticks);
        print(" | Keyboard IRQs "); print_number(keyboard_irqs); put('\n');
    } else if (equal(line, "mem")) {
        print("E820 entries "); print_number(*(volatile u16 *)0x5000);
        print(" | Free pages "); print_number(free_pages); put('\n');
        void *test = heap_alloc(6000);
        if (test) {
            volatile u8 *bytes = test;
            bytes[0] = 0x5a; bytes[5999] = 0xa5;
            if (bytes[0] == 0x5a && bytes[5999] == 0xa5)
                print("Heap read/write OK.\n");
            heap_free(test);
        } else {
            print("Heap allocation unavailable.\n");
        }
    } else if (equal(line, "tasks"))
        task_demo(0);
    else if (equal(line, "guard"))
        task_demo(1);
    else if (equal(line, "alphabet"))
        run_app("ALPHABET.FEX");
    else if (equal(line, "files"))
        run_app("FILES.FEX");
    else if (equal(line, "ls"))
        fat_command(0, 0, 0);
    else if (line[0] == 'c' && line[1] == 'a' && line[2] == 't' && line[3] == ' ')
        fat_command(0, line + 4, 0);
    else if (line[0] == 'r' && line[1] == 'u' && line[2] == 'n' && line[3] == ' ')
        run_app(line + 4);
    else if (equal(line, "fault"))
        __asm__ volatile ("ud2");
    else if (equal(line, "halt")) {
        print("CPU halted. Close the emulator to exit.\n");
        for (;;)
            __asm__ volatile ("cli; hlt");
    } else if (*line)
        print("Unknown command. Type help.\n");
}

void kernel_main(void)
{
    char line[64];
    unsigned length = 0;
    serial_init();
    memory_init();
    if (!paging_init()) {
        print("Unable to initialize paging. GlyphJet OS halted.\n");
        for (;;)
            __asm__ volatile ("cli; hlt");
    }
    ahci_probe();
    usb_init();
    interrupts_init();
    clear_screen();
    /* Disable the hardware cursor. The shell controls its own text position. */
    outb(0x3d4, 0x0a);
    outb(0x3d5, 0x20);
    print("GlyphJet OS 0.6.8\nType help for commands.\nglyph> ");
    for (;;) {
        char c = read_key();
        if (c == '\n') {
            put(c);
            line[length] = 0;
            command(line);
            length = 0;
            print("glyph> ");
        } else if (c == '\b' && length) {
            --length;
            put(c);
        } else if (c >= ' ' && c <= '~' && length < sizeof line - 1) {
            line[length++] = c;
            put(c);
        } else if (!c) {
            __asm__ volatile ("hlt");
        }
    }
}
