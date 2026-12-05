"""GlyphJet OS handheld games for the XiaoMiao ESP32."""
from machine import Pin, SPI, PWM
from time import ticks_ms, ticks_diff, sleep_ms
from framebuf import FrameBuffer, RGB565
from random import getrandbits
from struct import pack

WIDTH, HEIGHT = 160, 128
UP, DOWN, LEFT, RIGHT, A, B = (1 << i for i in range(6))
WORDS = ("ROCKET", "PLANET", "GARDEN", "COMET", "PUZZLE", "ORANGE",
         "FOREST", "BUTTON", "CASTLE", "LETTER", "PAPER", "RABBIT",
         "MONKEY", "WINTER", "SUMMER", "BRIDGE", "PICKLE", "BOTTLE",
         "CAMERA", "FLOWER", "WINDOW", "PUFFIN", "BALLOON", "BUBBLE",
         "SUNSHINE", "CUPCAKE", "POPCORN", "RAINBOW")


def rgb(hex_color):
    r, g, b = hex_color >> 16, (hex_color >> 8) & 255, hex_color & 255
    word = (r >> 3) << 11 | (g >> 2) << 5 | b >> 3
    return ((word & 255) << 8) | (word >> 8)


BG, PANEL, EDGE, WHITE, MUTED, MINT, GOLD, RED = map(rgb, (
    0x0e1824, 0x18293b, 0x486782, 0xf3f7ff,
    0xa9b8cb, 0x64f4d2, 0xffd46c, 0xff5364))


class Screen:
    def __init__(self):
        # GPIO19 is shared by TFT reset and SD MISO. Use software reset.
        self.sd_cs = Pin(22, Pin.OUT, value=1)
        self.cs = Pin(5, Pin.OUT, value=1)
        self.dc = Pin(4, Pin.OUT, value=1)
        self.spi = SPI(2, baudrate=26_000_000, polarity=0, phase=0,
                       sck=Pin(18), mosi=Pin(23))
        self.buffer = bytearray(WIDTH * HEIGHT * 2)
        self.canvas = FrameBuffer(self.buffer, WIDTH, HEIGHT, RGB565)
        for command, parameters, delay in (
            (0x01, b"", 150), (0x11, b"", 150), (0x3a, b"\x05", 0),
            (0x36, b"\x68", 0), (0x20, b"", 0), (0x13, b"", 10),
            (0x29, b"", 100)
        ):
            self.command(command, parameters)
            if delay:
                sleep_ms(delay)
        self.command(0x2a, pack(">HH", 0, WIDTH - 1))
        self.command(0x2b, pack(">HH", 0, HEIGHT - 1))

    def command(self, command, parameters=b""):
        self.cs(0)
        self.dc(0)
        self.spi.write(bytes((command,)))
        if parameters:
            self.dc(1)
            self.spi.write(parameters)
        self.cs(1)

    def show(self):
        self.command(0x2c, self.buffer)


class Controls:
    def __init__(self):
        self.pins = tuple(Pin(n, Pin.IN, Pin.PULL_UP) if n < 34
                          else Pin(n, Pin.IN) for n in (2, 13, 27, 35, 34, 12))
        self.raw = self.stable = 0
        self.changed = ticks_ms()

    def read(self):
        now = ticks_ms()
        raw = sum(1 << i for i, pin in enumerate(self.pins) if not pin())
        if raw != self.raw:
            self.raw, self.changed = raw, now
        elif raw != self.stable and ticks_diff(now, self.changed) >= 20:
            previous, self.stable = self.stable, raw
            return self.stable, self.stable & ~previous
        return self.stable, 0


class Sound:
    def __init__(self):
        self.pwm = PWM(Pin(14), freq=440, duty_u16=0)
        self.started = 0

    def play(self, frequency):
        self.pwm.freq(frequency)
        self.pwm.duty_u16(5400)
        self.started = ticks_ms()

    def update(self):
        if ticks_diff(ticks_ms(), self.started) >= 45:
            self.pwm.duty_u16(0)


def center(canvas, label, y, color=WHITE):
    canvas.text(label, (WIDTH - len(label) * 8) // 2, y, color)


def outcome(canvas, title, subtitle, color):
    canvas.fill_rect(4, 41, 152, 64, BG)
    canvas.rect(4, 41, 152, 64, color)
    center(canvas, title, 51, color)
    center(canvas, subtitle, 67)
    center(canvas, "A AGAIN  B MENU", 88, MUTED)


class AlphabetBox:
    def __init__(self, sound):
        self.sound = sound
        self.start()

    def start(self):
        self.word = WORDS[getrandbits(8) % len(WORDS)]
        self.mask = 0
        self.x = 80
        self.drops = []
        self.delay = 8
        self.result = 0

    def catch(self, letter):
        if letter == "*":
            self.result = -1
            self.sound.play(140)
            return
        for i, expected in enumerate(self.word):
            if expected == letter and not self.mask & (1 << i):
                self.mask |= 1 << i
                self.sound.play(720 + 55 * i)
                break
        if self.mask == (1 << len(self.word)) - 1:
            self.result = 1

    def step(self, held, pressed):
        if self.result:
            if pressed & A:
                self.start()
            return
        self.x = min(151, max(9, self.x + 3 * (bool(held & RIGHT) - bool(held & LEFT))))
        pending = []
        for target, age, letter in self.drops:
            age += 1
            if age < 49:
                pending.append((target, age, letter))
            elif abs(target - self.x) <= 9:
                self.catch(letter)
                if self.result:
                    return
        self.drops = pending
        self.delay -= 1
        if not self.delay:
            self.delay = 15
            draw = getrandbits(3)
            if draw < 2:
                letter = "*"
            elif draw < 4:
                letter = chr(65 + getrandbits(8) % 26)
            else:
                missing = [c for i, c in enumerate(self.word) if not self.mask & (1 << i)]
                letter = missing[getrandbits(8) % len(missing)]
            self.drops.append((9 + getrandbits(8) % 143, 0, letter))

    def draw(self, canvas):
        canvas.text("ALPHABET BOX", 7, 4, WHITE)
        canvas.text("WORD", 7, 18, MUTED)
        shown = "".join(c if self.mask & (1 << i) else "_" for i, c in enumerate(self.word))
        canvas.text(shown, 48, 18, MINT)
        canvas.fill_rect(58, 31, 44, 10, PANEL)
        canvas.rect(58, 31, 44, 10, EDGE)
        canvas.text("BOX", 68, 32, GOLD)
        canvas.hline(0, 115, WIDTH, EDGE)
        for target, age, letter in self.drops:
            x = 80 + (target - 80) * age // 49
            y = 44 + 61 * age // 49
            if letter == "*":
                canvas.fill_rect(x - 2, y - 3, 5, 7, RED)
                canvas.fill_rect(x - 3, y - 2, 7, 5, RED)
                canvas.pixel(x - 1, y - 1, WHITE)
            else:
                canvas.text(letter, x - 4, y - 3, GOLD)
        canvas.fill_rect(self.x - 2, 103, 5, 4, MINT)
        canvas.hline(self.x - 6, 107, 13, MINT)
        canvas.vline(self.x, 107, 5, MINT)
        canvas.line(self.x, 110, self.x - 3, 114, MINT)
        canvas.line(self.x, 110, self.x + 3, 114, MINT)
        canvas.text("B MENU  A REPLAY", 8, 119, MUTED)
        if self.result:
            outcome(canvas, "WORD COMPLETE" if self.result > 0 else "BOMB HIT",
                    self.word, MINT if self.result > 0 else RED)


class Pong:
    def __init__(self, sound):
        self.sound = sound
        self.start()

    def start(self):
        self.you = self.cpu = 0
        self.player_y = self.cpu_y = 66
        self.result = 0
        self.serve(1)

    def serve(self, direction):
        self.x, self.y = 80, 66
        self.dx, self.dy = 3 * direction, 2 if getrandbits(1) else -2
        self.delay = 20

    def step(self, held, pressed):
        if self.result:
            if pressed & A:
                self.start()
            return
        up, down = bool(held & UP), bool(held & DOWN)
        self.player_y = min(103, max(32, self.player_y + 3 * (down - up)))
        error = self.y - self.cpu_y
        self.cpu_y = min(103, max(32, self.cpu_y + (1 if error > 3 else -1 if error < -3 else 0)))
        if self.delay:
            self.delay -= 1
            return
        previous_x = self.x
        self.x += self.dx
        self.y += self.dy
        if self.y <= 23 or self.y >= 112:
            self.y = min(112, max(23, self.y))
            self.dy = -self.dy
        for wall, paddle, direction in ((11, self.player_y, 1), (149, self.cpu_y, -1)):
            crosses_wall = (previous_x - wall) * direction > 0 and (self.x - wall) * direction <= 0
            if crosses_wall and abs(self.y - paddle) <= 11:
                self.x = wall
                self.dx = 3 * direction
                self.dy = min(3, max(-3, (self.y - paddle) // 4)) or 1
                self.sound.play(490)
        if self.x < 0:
            self.cpu += 1
            self.result = -1 if self.cpu == 5 else 0
            self.serve(-1)
        elif self.x >= WIDTH:
            self.you += 1
            self.result = 1 if self.you == 5 else 0
            self.serve(1)

    def draw(self, canvas):
        center(canvas, "YOU %d  CPU %d" % (self.you, self.cpu), 5)
        canvas.rect(0, 20, WIDTH, 96, EDGE)
        for y in range(23, 113, 7):
            canvas.vline(79, y, 3, EDGE)
        canvas.fill_rect(6, self.player_y - 9, 3, 19, MINT)
        canvas.fill_rect(151, self.cpu_y - 9, 3, 19, GOLD)
        canvas.fill_rect(self.x - 1, self.y - 1, 3, 3, WHITE)
        center(canvas, "UP/DOWN  B MENU", 119, MUTED)
        if self.result:
            outcome(canvas, "YOU WIN" if self.result > 0 else "CPU WINS", "FIRST TO FIVE",
                    MINT if self.result > 0 else GOLD)


def menu(canvas, choice, entries, note):
    center(canvas, "GlyphJet OS HANDHELD", 8, MINT)
    first = max(0, min(choice - 1, len(entries) - 3))
    for yindex, label in enumerate(entries[first:first+3]):
        y = 25 + 24 * yindex
        active = first + yindex == choice
        canvas.fill_rect(6, y, 148, 20, PANEL)
        canvas.rect(6, y, 148, 20, MINT if active else EDGE)
        center(canvas, label[:17], y + 6, WHITE if active else MUTED)
    center(canvas, note[:19] if note else "UP/DOWN  A OPEN", 106, MUTED)


def draw_installer(canvas, installer):
    center(canvas, "WI-FI INSTALL", 8, MINT)
    center(canvas, installer.name, 28, WHITE)
    center(canvas, "KEY: " + installer.code, 44, GOLD)
    center(canvas, installer.ip, 60, WHITE)
    center(canvas, installer.message[:19], 82, MINT)
    center(canvas, "B CLOSE WI-FI", 108, MUTED)


def run():
    from game_transfer import Installer, installed
    screen, controls, sound = Screen(), Controls(), Sound()
    canvas = screen.canvas
    choice, game, installer = 0, None, None
    names, note = installed(), ""
    while True:
        start = ticks_ms()
        held, pressed = controls.read()
        sound.update()
        entries = ["PONG", "ALPHABET BOX", "WI-FI INSTALL"]
        entries.extend(name.replace("_", " ").upper() for name in names)
        if installer is not None:
            if pressed & B:
                installer.close()
                installer = None
                names = installed()
            else:
                installer.poll()
        elif game is not None:
            if pressed & B:
                game = None
            else:
                try:
                    game.step(held, pressed)
                except Exception:
                    game, note = None, "GAME ERROR"
        else:
            if pressed & UP:
                choice, note = (choice - 1) % len(entries), ""
            elif pressed & DOWN:
                choice, note = (choice + 1) % len(entries), ""
            elif pressed & A:
                note = ""
                try:
                    if choice < 2:
                        game = (Pong, AlphabetBox)[choice](sound)
                    elif choice == 2:
                        installer = Installer()
                    else:
                        name = names[choice - 3]
                        # Import via the package path, so names matching a
                        # built-in module cannot resolve to the wrong module.
                        game = __import__("games." + name, None, None, ("Game",)).Game(sound)
                except Exception:
                    game = None
                    note = "WI-FI FAILED" if choice == 2 else "GAME LOAD ERROR"
        canvas.fill(BG)
        if installer is not None:
            draw_installer(canvas, installer)
        elif game is None:
            menu(canvas, choice, entries, note)
        else:
            try:
                game.draw(canvas)
            except Exception:
                game, note = None, "GAME DRAW ERROR"
        screen.show()
        sleep_ms(max(0, 33 - ticks_diff(ticks_ms(), start)))
