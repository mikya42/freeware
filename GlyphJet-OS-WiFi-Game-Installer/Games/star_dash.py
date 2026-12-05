"""Sample add-on. Catch ten stars before missing three."""
from glyphjet import LEFT, RIGHT, A, MINT, GOLD, WHITE, EDGE, RED, BG, center
from random import getrandbits


class Game:
    def __init__(self, sound):
        self.sound = sound
        self.reset()

    def reset(self):
        self.player = 80
        self.score = self.missed = 0
        self.drop()

    def drop(self):
        self.x, self.y = 9 + getrandbits(8) % 143, 25

    def step(self, held, pressed):
        if self.score == 10 or self.missed == 3:
            if pressed & A:
                self.reset()
            return
        self.player = max(8, min(152, self.player + 3 * (bool(held & RIGHT) - bool(held & LEFT))))
        self.y += 2
        if self.y >= 106:
            if abs(self.player - self.x) <= 10:
                self.score += 1
                self.sound.play(850)
            else:
                self.missed += 1
            self.drop()

    def draw(self, screen):
        center(screen, "STAR DASH", 4, MINT)
        center(screen, "STARS %d  MISS %d" % (self.score, self.missed), 16, WHITE)
        screen.text("*", self.x - 4, self.y - 3, GOLD)
        screen.fill_rect(self.player - 8, 106, 17, 4, MINT)
        screen.hline(0, 113, 160, EDGE)
        center(screen, "LEFT/RIGHT  B MENU", 119, WHITE)
        if self.score == 10 or self.missed == 3:
            screen.fill_rect(0, 48, 160, 33, BG)
            center(screen, "YOU WIN" if self.score == 10 else "ROUND OVER", 49,
                   MINT if self.score == 10 else RED)
            center(screen, "A REPLAY   B MENU", 66, WHITE)
