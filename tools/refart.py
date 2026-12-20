"""Street art in the style of the reference paintings (assets/scenes/*): muted lavender concrete suburb,
soft blue-grey ink, 3-4 tone hue-shifted ramps, light from the top left. Hand-placed shapes, no filters.
Run: python3 tools/refart.py  -> writes assets/world3q/<name>.png (+ _lit.png) at the sizes the world expects."""
from PIL import Image
import random

OUT = "assets/world3q/"
INK = (50, 54, 71)
# ramps: highlight, light, base, shadow, deep (shadows lean blue/violet)
WALL = [(214, 208, 214), (196, 190, 200), (174, 170, 184), (148, 146, 166), (122, 120, 144)]
ROOF = [(140, 146, 174), (112, 118, 150), (92, 98, 128), (74, 78, 106), (58, 60, 84)]
DOOR = [(186, 170, 168), (160, 146, 148), (138, 124, 130), (112, 100, 112), (90, 82, 98)]
GLASS = [(214, 222, 240), (172, 186, 220), (138, 154, 196), (106, 118, 160), (82, 90, 130)]
METAL = [(150, 154, 176), (124, 128, 152), (100, 104, 130), (80, 84, 110), (62, 64, 88)]
CONC = [(190, 186, 198), (170, 166, 182), (152, 148, 168), (130, 128, 150), (110, 108, 132)]
WHITE = [(244, 242, 246), (226, 224, 232), (204, 202, 214), (178, 176, 194), (150, 148, 170)]
LEAF = [(170, 190, 150), (138, 164, 128), (112, 140, 112), (86, 112, 96), (64, 86, 80)]
WARM = (252, 226, 170)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c if len(c) == 4 else c + (255,)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(max(0, y0), min(self.h, y1)):
            for x in range(max(0, x0), min(self.w, x1)):
                self.px[x, y] = c + (255,)

    def hline(self, x0, x1, y, c): self.rect(x0, y, x1, y + 1, c)
    def vline(self, x, y0, y1, c): self.rect(x, y0, x + 1, y1, c)

    def box(self, x0, y0, x1, y1, ramp, ink=INK):
        """Lit panel: light top/left edge, shadow bottom/right, ink outline."""
        self.rect(x0, y0, x1, y1, ramp[2])
        self.hline(x0, x1, y0, ramp[1]); self.vline(x0, y0, y1, ramp[1])
        self.hline(x0, x1, y1 - 1, ramp[3]); self.vline(x1 - 1, y0, y1, ramp[3])
        if ink:
            self.hline(x0 - 1, x1 + 1, y0 - 1, ink); self.hline(x0 - 1, x1 + 1, y1, ink)
            self.vline(x0 - 1, y0, y1, ink); self.vline(x1, y0, y1, ink)

    def speckle(self, x0, y0, x1, y1, ramp, n, seed):
        """Sparse 2px concrete pits/stains: intentional clusters, not noise."""
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.randrange(x0, x1 - 1), r.randrange(y0, y1 - 1)
            c = ramp[3] if r.random() < 0.6 else ramp[1]
            self.put(x, y, c); self.put(x + 1, y, c)

    def outline(self):
        """Ink around the outer silhouette only."""
        src = self.im.copy(); sp = src.load()
        for y in range(self.h):
            for x in range(self.w):
                if sp[x, y][3] == 0 and any(0 <= x + dx < self.w and 0 <= y + dy < self.h and sp[x + dx, y + dy][3]
                                            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    self.px[x, y] = INK + (255,)

    def save(self, name): self.im.save(OUT + name + ".png")


# ------------------------------------------------------------------ parts
def tiled_roof(c, x0, y0, x1, y1):
    """Kawara roof seen from above at 3/4: rows of curved tiles, ridge at top, eave lip at the bottom."""
    c.rect(x0, y0, x1, y1, ROOF[2])
    for y in range(y0 + 4, y1 - 4, 6):
        c.hline(x0, x1, y, ROOF[4])
        c.hline(x0, x1, y + 1, ROOF[1])
        for x in range(x0 + (y // 6 % 2) * 5, x1, 10):
            c.vline(x, y + 1, y + 6, ROOF[3])
            c.put(x + 2, y + 2, ROOF[0]); c.put(x + 3, y + 2, ROOF[0])
    c.rect(x0, y0, x1, y0 + 4, ROOF[3]); c.hline(x0, x1, y0 + 1, ROOF[1])       # ridge cap
    c.rect(x0 - 4, y1 - 4, x1 + 4, y1, ROOF[4]); c.hline(x0 - 4, x1 + 4, y1 - 4, ROOF[1])  # eave lip
    c.hline(x0 - 4, x1 + 4, y1, INK)


def sliding_window(c, x0, y0, x1, y1, curtain=None, lit=None):
    """Aluminium sliding window: frame, two panes, sky reflection streak, optional curtain."""
    c.box(x0, y0, x1, y1, METAL)
    mid = (x0 + x1) // 2
    for a, b in ((x0 + 2, mid - 1), (mid + 1, x1 - 2)):
        g = GLASS if lit is None else [lit] * 5
        c.rect(a, y0 + 2, b, y1 - 2, g[3])
        c.rect(a, y0 + 2, b, y0 + (y1 - y0) // 2, g[2])
        if lit is None:
            n = min(b - a, (y1 - y0) // 2)                    # one clean diagonal sky glint
            for i in range(n - 2):
                c.put(a + 3 + i, y0 + n - i, GLASS[1]); c.put(a + 4 + i, y0 + n - i, GLASS[1])
        if curtain and lit is None:
            c.rect(a, y0 + 2, a + 5, y1 - 2, curtain[2]); c.vline(a + 4, y0 + 2, y1 - 2, curtain[3])
    c.vline(mid - 1, y0 + 1, y1 - 1, METAL[3]); c.vline(mid, y0 + 1, y1 - 1, METAL[1])
    c.hline(x0 - 2, x1 + 2, y1 + 1, CONC[1]); c.hline(x0 - 2, x1 + 2, y1 + 2, CONC[4])  # sill + shadow


def steel_door(c, cx, y1, w=40, h=72, num=None):
    x0, y0 = cx - w // 2, y1 - h
    c.box(x0 - 3, y0 - 3, x0 + w + 3, y1, CONC)          # concrete surround
    c.box(x0, y0, x0 + w, y1, DOOR)
    c.rect(x0 + 6, y0 + 8, x0 + w - 6, y0 + 22, DOOR[1]); c.hline(x0 + 6, x0 + w - 6, y0 + 22, DOOR[4])  # recessed panel
    c.rect(x0 + w - 9, y0 + 38, x0 + w - 5, y0 + 42, METAL[1]); c.put(x0 + w - 9, y0 + 41, METAL[4])     # handle
    c.rect(x0 + 13, y0 + 26, x0 + w - 13, y0 + 30, METAL[2])                                            # mail slot
    if num:
        c.box(x0 + w + 6, y0 + 6, x0 + w + 18, y0 + 14, WHITE)          # number plate
        for i in range(3): c.put(x0 + w + 9 + i * 3, y0 + 10, INK)
    c.rect(x0 - 6, y1, x0 + w + 6, y1 + 4, CONC[1]); c.hline(x0 - 6, x0 + w + 6, y1 + 3, CONC[4])     # step


def ac_unit(c, x0, y0):
    c.box(x0, y0, x0 + 34, y0 + 22, WHITE)
    for y in range(y0 + 4, y0 + 19, 3): c.hline(x0 + 4, x0 + 20, y, WHITE[3])        # grille
    c.rect(x0 + 23, y0 + 5, x0 + 31, y0 + 17, WHITE[3]); c.rect(x0 + 25, y0 + 7, x0 + 29, y0 + 15, WHITE[4])  # fan
    c.vline(x0 + 34, y0 + 6, y0 + 30, METAL[3])                                           # pipe


def railing(c, x0, x1, y0, y1):
    c.rect(x0, y0, x1, y0 + 3, METAL[1]); c.hline(x0, x1, y0, METAL[0]); c.hline(x0, x1, y0 + 3, INK)
    for x in range(x0 + 2, x1, 6):
        c.vline(x, y0 + 4, y1, METAL[3]); c.vline(x + 1, y0 + 4, y1, METAL[1])
    c.hline(x0, x1, y1, METAL[3])


def potted_plant(c, cx, y1):
    c.box(cx - 6, y1 - 9, cx + 6, y1, [(196, 150, 128), (178, 132, 116), (154, 112, 104), (124, 90, 92), (100, 74, 82)])
    r = random.Random(cx)
    for _ in range(40):
        dx, dy = r.randint(-8, 8), r.randint(-14, 0)
        if dx * dx + (dy + 7) ** 2 < 70:
            c.put(cx + dx, y1 - 10 + dy, LEAF[1] if dy < -8 and dx < 2 else LEAF[2] if r.random() < .6 else LEAF[3])


# ------------------------------------------------------------------ assets
def residence():
    """Sakura Heights: two-storey concrete apartment, upper walkway with railing, outside steel stairs.
    Doors at x 63/203/343 and window panes where WindowLights expects them (480x360)."""
    W, H = 480, 360
    c = Canvas(W, H)
    tiled_roof(c, 12, 0, 468, 44)
    # upper storey wall
    c.rect(16, 45, 464, 196, WALL[2])
    c.rect(16, 45, 464, 52, WALL[4]); c.hline(16, 464, 52, WALL[3])          # eave shadow
    c.vline(16, 45, 340, WALL[1]); c.vline(463, 45, 340, WALL[3])
    c.speckle(18, 56, 462, 196, WALL, 260, 1)
    for x in range(156, 464, 140): c.vline(x, 54, 196, WALL[3])               # panel joints
    for i in range(3):
        x = 48 + 140 * i
        sliding_window(c, x, 96, x + 88, 174, curtain=[(230, 220, 214), (214, 204, 200), (196, 186, 186), (170, 160, 164), (150, 140, 150)] if i != 1 else None)
        c.box(x + 96, 66, x + 106, 74, METAL); c.hline(x + 96, x + 106, 75, WALL[4])   # vent hood
        for d in range(6): c.put(x + 20 + d * 11, 176 + (d % 3), WALL[3])            # sill stains
    # walkway slab + railing
    c.rect(12, 196, 468, 206, CONC[2]); c.hline(12, 468, 196, CONC[0]); c.hline(12, 468, 205, CONC[4])
    c.hline(12, 468, 206, INK)
    railing(c, 14, 420, 176, 196)
    for x, (a, b) in ((150, (214, 220)), (300, (198, 216))):                    # laundry on the rail
        c.box(x, 170, x + 14, 192, [(a + 20, b + 14, 246), (a, b, 236), (a - 14, b - 14, 226), (a - 40, b - 40, 206), (a - 60, b - 60, 190)])
        c.hline(x + 1, x + 13, 186, (a - 40, b - 40, 206))
    # ground storey wall
    c.rect(16, 207, 464, 336, WALL[2])
    c.rect(16, 207, 464, 213, WALL[4])                                        # slab shadow
    c.speckle(18, 214, 462, 334, WALL, 220, 2)
    c.rect(16, 322, 464, 336, CONC[3]); c.hline(16, 464, 322, CONC[1])       # plinth
    for i, cx in enumerate((63, 203, 343)):
        steel_door(c, cx, 334, num=True)
        x = 108 + 140 * i
        sliding_window(c, x, 242, x + 38, 288)
        for gx in range(x + 3, x + 36, 5): c.vline(gx, 242, 288, METAL[3])   # window grille
        ac_unit(c, x - 2, 294)
    # mailboxes + meter by door 101
    c.box(22, 238, 38, 270, METAL)
    for y in range(242, 268, 8): c.hline(24, 36, y, METAL[4])
    potted_plant(c, 30, 334); potted_plant(c, 294, 334)
    # outside steel stairs at the right end, rising to the walkway (kept clear of window 103)
    for s_ in range(14):
        y = 334 - s_ * 10; x = 476 - s_ * 3
        c.rect(x - 20, y - 3, x, y, METAL[2]); c.hline(x - 20, x, y - 3, METAL[0]); c.hline(x - 20, x, y, INK)
    for t in range(132):                                           # stringers and handrail
        y = 334 - t; x = 477 - t * 3 // 10
        c.put(x, y, INK); c.put(x - 1, y, METAL[3])
        c.put(x - 21, y, METAL[3]); c.put(x - 22, y, INK)
        c.put(x, y - 22, METAL[1]); c.put(x + 1, y - 22, INK)
    # downpipe
    c.rect(20, 46, 24, 336, METAL[2]); c.vline(20, 46, 336, METAL[0]); c.vline(23, 46, 336, METAL[4])
    # foundation strip / stoop the feet stand on
    c.rect(4, 336, 476, 360, CONC[2]); c.hline(4, 476, 336, CONC[0]); c.hline(4, 476, 359, CONC[4])
    for x in range(40, 476, 48): c.vline(x, 337, 359, CONC[3])
    c.outline()
    c.save("residence")
    # lit windows for night: same shapes, warm glass only
    lit = Canvas(W, H)
    for i in range(3):
        x = 48 + 140 * i
        lit.rect(x + 2, 98, x + 86, 172, WARM)
        x = 108 + 140 * i
        lit.rect(x + 2, 244, x + 36, 286, WARM)
    lit.save("residence_lit")


# ------------------------------------------------------------------ more ramps
RED = [(222, 150, 150), (196, 116, 122), (170, 92, 104), (138, 72, 90), (108, 58, 78)]
SAKURA = [(250, 230, 236), (240, 206, 220), (222, 178, 200), (194, 148, 178), (160, 120, 156)]
BARK = [(150, 128, 128), (122, 104, 110), (100, 84, 96), (80, 66, 82), (62, 52, 68)]
WOOD = [(206, 170, 140), (180, 144, 120), (156, 120, 104), (126, 96, 90), (100, 76, 78)]
SIDING = [(230, 222, 214), (212, 204, 200), (192, 184, 186), (164, 158, 166), (138, 134, 148)]
BRICK = [(196, 150, 140), (174, 128, 122), (150, 108, 108), (124, 88, 94), (100, 72, 82)]
SOIL = [(140, 116, 112), (118, 96, 96), (98, 80, 84), (80, 64, 72), (62, 50, 60)]
FLOWER = [(236, 200, 120), (230, 160, 170), (240, 236, 236), (190, 170, 220)]

FONT = {  # 5x7 caps for signs
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    " ": ["00000"] * 7,
}


def text(c, cx, y, word, col, scale=1):
    w = len(word) * 6 * scale - scale
    x = cx - w // 2
    for ch in word:
        for j, row in enumerate(FONT[ch]):
            for i, b in enumerate(row):
                if b == "1": c.rect(x + i * scale, y + j * scale, x + (i + 1) * scale, y + (j + 1) * scale, col)
        x += 6 * scale


def blob_canopy(c, circles, ramp, seed, edge_bumps=True):
    """Clustered foliage. Shade = half the puff's own normal + half the whole crown's, light top-left;
    a per-4x3-cell offset breaks the tone bands into leaf clusters. Puff rims wobble smoothly, not per pixel."""
    import math
    r = random.Random(seed)
    xs = [x for x, _, _ in circles]; ys = [y for _, y, _ in circles]
    gx, gy = sum(xs) / len(xs), sum(ys) / len(ys)
    gr = max(max(abs(x - gx) + rad, abs(y - gy) + rad) for x, y, rad in circles)
    cell = {}
    for (cx, cy, rad) in sorted(circles, key=lambda t: t[1]):
        k, ph = r.choice((5, 6, 7)), r.random() * 6.3
        for y in range(cy - rad - 3, cy + rad + 3):
            for x in range(cx - rad - 3, cx + rad + 3):
                dx, dy = x - cx, y - cy
                rr = rad + (2 * math.sin(math.atan2(dy, dx) * k + ph) if edge_bumps else 0)
                if dx * dx + dy * dy > rr * rr: continue
                local = -(dx * 0.7 + dy * 0.9) / rad
                glob = -((x - gx) * 0.7 + (y - gy) * 0.9) / gr
                key = (x // 4, y // 3)
                if key not in cell: cell[key] = r.uniform(-.22, .22)
                lit = .45 * local + .55 * glob * 1.6 + cell[key]
                i = 0 if lit > .8 else 1 if lit > .3 else 2 if lit > -.3 else 3 if lit > -.8 else 4
                c.put(x, y, ramp[i])


def ground_shadow(c, cx, cy, rx, ry):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1 and c.px[x, y][3] == 0 if 0 <= x < c.w and 0 <= y < c.h else False:
                c.put(x, y, (60, 58, 80, 90))


# ------------------------------------------------------------------ props
def cooler():
    """Vending machine like the reference: muted red cabinet, white display window of drinks, coin panel."""
    W, H = 76, 136
    c = Canvas(W, H)
    c.box(6, 6, 70, 132, RED)
    c.rect(6, 6, 70, 12, RED[1]); c.hline(6, 70, 12, RED[3])                     # top cap
    c.box(12, 16, 64, 84, WHITE)                                                 # display window
    drinks = [(120, 150, 196), (206, 150, 120), (150, 176, 140), (220, 200, 140), (196, 120, 132), (150, 140, 190)]
    for row in range(4):
        y = 20 + row * 16
        c.hline(13, 63, y + 13, WHITE[3])                                        # shelf
        for k in range(6):
            x = 15 + k * 8; d = drinks[(k + row * 2) % 6]
            c.rect(x, y + 3, x + 5, y + 12, d); c.vline(x, y + 3, y + 12, tuple(min(255, v + 30) for v in d))
            c.rect(x + 1, y + 1, x + 4, y + 3, WHITE[3])                         # cap
            c.put(x + 1, y + 14, RED[2]); c.put(x + 3, y + 14, (90, 92, 120))    # price lamps
    c.vline(13, 17, 83, (255, 255, 255)); c.vline(14, 17, 50, (255, 255, 255))   # glass glare
    c.box(12, 90, 46, 102, WHITE)                                                # buttons strip
    for k in range(4): c.rect(15 + k * 8, 94, 20 + k * 8, 98, METAL[2])
    c.box(50, 90, 64, 110, METAL)                                                # coin panel
    c.rect(55, 94, 59, 96, INK); c.rect(54, 102, 60, 106, METAL[4])
    c.box(14, 112, 62, 124, METAL[1:] + [INK]); c.rect(16, 115, 60, 121, METAL[4])  # take-out slot
    c.rect(4, 130, 72, 134, CONC[3]); c.hline(4, 72, 130, CONC[1])               # plinth
    c.outline()
    c.save("lane_cooler")
    lit = Canvas(W, H); lit.rect(13, 17, 63, 83, (255, 248, 230)); lit.rect(13, 91, 45, 101, WARM); lit.save("lane_cooler_lit")


def tree(name, ramp, seed):
    """Street tree: grey-brown forked trunk, clustered canopy, light top-left. 252x280, trunk base at centre bottom."""
    W, H = 252, 280
    c = Canvas(W, H)
    r = random.Random(seed)
    cx = 126
    for y in range(150, 272):                                                    # trunk, slight lean, flare at the base
        t = (y - 150) / 122
        w = int(7 + 4 * t + (6 if y > 262 else 0))
        x0 = cx - w + int(6 * (1 - t))
        c.rect(x0, y, x0 + 2 * w, y + 1, BARK[2])
        c.put(x0, y, BARK[1]); c.put(x0 + 1, y, BARK[1]); c.put(x0 + 2 * w - 1, y, BARK[3]); c.put(x0 + 2 * w - 2, y, BARK[3])
        if y % 9 == 0: c.hline(x0 + 3, x0 + 7, y, BARK[3])                       # bark furrows
    for (bx, by, ex, ey) in ((126, 170, 80, 110), (128, 165, 178, 104), (124, 180, 120, 90)):  # limbs
        for k in range(40):
            x = bx + (ex - bx) * k // 40; y = by + (ey - by) * k // 40
            c.rect(x - 3, y, x + 3, y + 2, BARK[2]); c.put(x - 3, y, BARK[1]); c.put(x + 2, y, BARK[3])
    puffs = [(126, 64, 44), (74, 92, 38), (178, 90, 40), (40, 128, 30), (212, 126, 30), (126, 112, 42),
             (96, 40, 30), (158, 38, 32), (84, 140, 30), (168, 140, 30), (126, 150, 26), (36, 100, 22), (216, 96, 22)]
    blob_canopy(c, [(x + r.randint(-3, 3), y + r.randint(-3, 3), rad) for x, y, rad in puffs], ramp, seed)
    c.outline()
    ground_shadow(c, cx, 272, 60, 8)
    c.save(name)


def street_lamp():
    """Slim grey utility street light: tapered pole, curved arm, small hooded head. 60x186."""
    W, H = 60, 186
    c = Canvas(W, H)
    c.rect(26, 24, 32, 180, METAL[2]); c.vline(26, 24, 180, METAL[0]); c.vline(27, 24, 180, METAL[1]); c.vline(31, 24, 180, METAL[3])
    for y in range(40, 176, 34): c.hline(26, 32, y, METAL[4])                    # pole joints
    c.box(22, 166, 36, 182, CONC)                                                # base collar
    for k in range(14):                                                          # arm curving left
        x = 29 - k; y = 26 - int(8 * (k / 14) ** .5)
        c.rect(x, y, x + 1, y + 3, METAL[1]); c.put(x, y + 3, METAL[3])
    c.box(6, 14, 22, 20, METAL)                                                  # hood
    c.rect(8, 20, 20, 23, WHITE[1]); c.hline(8, 20, 22, WHITE[3])                # diffuser
    c.box(34, 70, 44, 90, WHITE); c.rect(36, 74, 42, 76, RED[2])                 # address plate
    c.outline()
    c.save("lane_lamp")
    lit = Canvas(W, H); lit.rect(7, 20, 21, 24, (255, 250, 224)); lit.save("lane_lamp_lit")


def shrub(c, x0, x1, ytop, ybot, seed, flowers=0):
    r = random.Random(seed)
    puffs = []
    for x in range(x0 + 8, x1 - 6, 12):
        puffs.append((x + r.randint(-2, 2), ytop + 10 + r.randint(-3, 3), 10 + r.randint(0, 3)))
        puffs.append((x + 6 + r.randint(-2, 2), ytop + 18 + r.randint(-2, 2), 9))
    blob_canopy(c, puffs, LEAF, seed)
    for _ in range(flowers):
        x, y = r.randint(x0 + 4, x1 - 4), r.randint(ytop + 2, ybot - 6)
        if c.px[x, y][3]:
            col = r.choice(FLOWER); c.put(x, y, col); c.put(x + 1, y, col); c.put(x, y + 1, tuple(v - 30 for v in col))


def planter(name, W, H, seed, flowers, rounded=False):
    """Low concrete planter with clipped shrubs, like the block planters along the reference street."""
    c = Canvas(W, H)
    top = H - 30
    shrub(c, 6, W - 6, top - 26, top + 4, seed, flowers)
    c.box(4, top, W - 4, H - 4, CONC)
    c.rect(4, top, W - 4, top + 4, CONC[0]); c.hline(4, W - 4, top + 4, CONC[3])  # cap stone
    for x in range(4 + 30, W - 4, 30): c.vline(x, top + 5, H - 5, CONC[3])       # block joints
    c.speckle(6, top + 6, W - 6, H - 6, CONC, W // 4, seed)
    if rounded:
        for y in range(top, H - 3):
            for k in range(6 - min(6, (y - top) // 2) if y < top + 12 else 0): c.px[4 + k, y] = (0, 0, 0, 0); c.px[W - 5 - k, y] = (0, 0, 0, 0)
    c.outline()
    c.save(name)


def plant_stand():
    """Neighbour's potted plants on a two-step wooden stand (replaces the flower crates). 108x112."""
    W, H = 108, 112
    c = Canvas(W, H)
    c.box(10, 78, 98, 86, WOOD); c.box(18, 50, 90, 58, WOOD)                     # two shelves
    for x in (12, 94): c.box(x, 58, x + 4, 108, WOOD)
    for x in (20, 86): c.box(x, 30, x + 3, 86, WOOD)
    pots = [(26, 50, 0), (46, 50, 1), (68, 50, 2), (22, 78, 3), (44, 78, 4), (64, 78, 5), (84, 78, 6)]
    TERRA = [(206, 160, 140), (186, 140, 124), (162, 118, 108), (134, 96, 94), (108, 78, 84)]
    for cx, y1, k in pots:
        c.box(cx - 7, y1 - 12, cx + 7, y1, TERRA if k % 3 else CONC)
        r = random.Random(k)
        blob_canopy(c, [(cx + r.randint(-3, 3), y1 - 18 - r.randint(0, 4), 7 + r.randint(0, 3))], LEAF, k)
        if k % 2:
            col = FLOWER[k % 4]; c.put(cx, y1 - 22, col); c.put(cx + 1, y1 - 22, col); c.put(cx - 3, y1 - 18, col)
    c.box(70, 96, 86, 108, METAL)                                                 # watering can
    c.vline(87, 98, 104, METAL[2]); c.put(88, 97, METAL[1])
    c.outline()
    c.save("lane_cuttings")


# ------------------------------------------------------------------ buildings
def shopfront_base(c, W, H, roof_h=40):
    tiled_roof(c, 8, 0, W - 8, roof_h)
    c.rect(10, roof_h + 1, W - 10, H - 18, WALL[2])
    c.rect(10, roof_h + 1, W - 10, roof_h + 7, WALL[4])
    c.vline(10, roof_h, H - 18, WALL[1]); c.vline(W - 11, roof_h, H - 18, WALL[3])
    c.rect(0, H - 18, W, H, CONC[2]); c.hline(0, W, H - 18, CONC[0]); c.hline(0, W, H - 1, CONC[4])
    for x in range(30, W, 44): c.vline(x, H - 17, H - 1, CONC[3])


def glass_front(c, x0, y0, x1, y1, ramp=METAL, mullion=34, lit=None):
    c.box(x0, y0, x1, y1, ramp)
    for a in range(x0 + 3, x1 - 3, mullion):
        b = min(a + mullion - 3, x1 - 3)
        c.rect(a, y0 + 3, b, y1 - 3, GLASS[3] if lit is None else lit)
        if lit is None:
            c.rect(a, y0 + 3, b, y0 + (y1 - y0) // 3, GLASS[2])
            for i in range(min(b - a, 14)): c.put(a + 2 + i, y0 + 16 - i, GLASS[1])
        c.vline(b, y0 + 2, y1 - 2, ramp[3]); c.vline(b + 1, y0 + 2, y1 - 2, ramp[1])


def cafe():
    """Café Komorebi: warm wood shopfront, big windows with shelves inside, cloth awning, chalk board. Door cx 267."""
    W, H = 336, 288
    c = Canvas(W, H)
    shopfront_base(c, W, H)
    c.speckle(12, 50, W - 12, H - 20, WALL, 200, 11)
    # upper floor: small windows + AC
    for x in (40, 150): sliding_window(c, x, 60, x + 70, 110, curtain=SIDING)
    ac_unit(c, 240, 76)
    # wooden fascia + sign
    c.box(14, 124, W - 14, 146, WOOD)
    c.box(70, 128, 210, 142, [(250, 244, 230), (240, 232, 216), (226, 216, 200), (200, 190, 180), (170, 160, 160)])
    text(c, 140, 132, "KOMOREBI", WOOD[4])
    # awning: muted green/cream stripes, scalloped edge
    for x in range(14, W - 14):
        col = [(150, 170, 150), (230, 224, 206)][(x - 14) // 12 % 2]
        for y in range(148, 162): c.put(x, y, col if y < 160 else tuple(v - 30 for v in col))
        if (x - 14) % 12 < 8: c.put(x, 162, tuple(v - 40 for v in col))
    c.hline(14, W - 14, 148, (250, 250, 240))
    # wooden frame + windows + door
    c.box(16, 166, W - 16, H - 18, WOOD)
    glass_front(c, 24, 172, 230, 262, ramp=WOOD, mullion=52)
    for y in (200, 232): c.hline(26, 228, y, WOOD[3])                            # interior shelves
    for k in range(10):
        x = 32 + k * 20; c.rect(x, 192, x + 6, 200, (170, 150, 140)); c.rect(x + 8, 224, x + 13, 232, (150, 170, 150))
    c.box(247, 176, 287, H - 20, WOOD)                                            # door cx 267
    glass_front(c, 251, 180, 283, 236, ramp=WOOD, mullion=40)
    c.rect(279, 240, 282, 246, METAL[0])
    c.box(296, 184, 316, 206, [(240, 236, 224), (226, 220, 210), (210, 200, 190), (180, 170, 170), (150, 140, 150)])  # opening-hours card
    for y in range(189, 204, 4): c.hline(299, 313, y, WOOD[3])
    c.box(300, 236, 322, H - 22, WOOD); c.rect(303, 240, 319, 260, (70, 80, 76))   # chalk board
    for y in range(244, 258, 4): c.hline(305, 317, y, (220, 220, 210))
    potted_plant(c, 30, H - 20); potted_plant(c, 236, H - 20)
    c.rect(20, 32, 24, H - 18, METAL[2]); c.vline(20, 32, H - 18, METAL[0])        # downpipe
    c.outline()
    c.save("heights_tea")
    lit = Canvas(W, H)
    lit.rect(27, 175, 227, 259, WARM); lit.rect(254, 183, 280, 233, WARM); lit.rect(72, 130, 208, 140, (255, 240, 210))
    lit.rect(43, 63, 107, 107, WARM)
    lit.save("heights_tea_lit")


def mart():
    """Dan-Bini: white convenience store with the red/cream stripe band and wide glass front. Door cx 336."""
    W, H = 400, 288
    c = Canvas(W, H)
    tiled_roof(c, 8, 0, W - 8, 30)
    c.rect(10, 31, W - 10, H - 18, WHITE[2]); c.vline(10, 31, H - 18, WHITE[1]); c.vline(W - 11, 31, H - 18, WHITE[3])
    c.rect(10, 31, W - 10, 36, WHITE[4])
    ac_unit(c, 40, 50); ac_unit(c, 90, 50)
    c.box(260, 48, 300, 72, METAL)                                                # roof vent box
    # stripe band + sign
    c.rect(12, 86, W - 12, 128, WHITE[0])
    for y, col in ((90, RED[2]), (96, (236, 220, 190)), (102, RED[2])):
        c.rect(12, y, W - 12, y + 4, col)
    for y, col in ((112, RED[2]), (118, (236, 220, 190)), (124, RED[2])):
        c.rect(12, y, W - 12, y + 3, col)
    c.box(120, 92, 280, 124, WHITE)
    text(c, 200, 101, "DAN-BINI", RED[3], 2)
    c.hline(12, W - 12, 128, WHITE[4])
    # glass front
    c.box(14, 132, W - 14, H - 18, METAL)
    glass_front(c, 18, 136, 310, H - 22, mullion=48)
    for y in (176, 210, 244):                                                     # shelves seen through glass
        c.hline(20, 308, y, METAL[3])
        r = random.Random(y)
        for x in range(22, 306, 7):
            col = r.choice([(206, 170, 150), (170, 186, 210), (220, 208, 170), (190, 160, 190), (170, 196, 170)])
            c.rect(x, y - 8, x + 5, y, col); c.put(x, y - 8, tuple(min(255, v + 25) for v in col))
    c.box(316, 140, 356, H - 20, METAL)                                           # auto door cx 336
    glass_front(c, 318, 142, 354, H - 22, mullion=18)
    c.box(362, 150, 384, 176, WHITE); text(c, 373, 159, "OPEN"[:1], RED[2])        # small notice
    c.box(362, 236, 386, H - 22, METAL); c.rect(364, 240, 384, 250, (170, 186, 210))  # umbrella stand / bin
    for x in range(366, 384, 4): c.vline(x, 226, 240, [(170, 186, 210), (206, 150, 150), (150, 170, 150)][x % 3])
    c.outline()
    c.save("heights_mart")
    lit = Canvas(W, H)
    lit.rect(21, 139, 307, H - 25, (255, 250, 236)); lit.rect(320, 144, 352, H - 24, (255, 250, 236))
    lit.rect(122, 94, 278, 122, (255, 244, 230))
    lit.save("heights_mart_lit")


def house(name, W, H, siding, roof_cut, seed, door_cx=None):
    """Two-storey suburban house: kawara roof, light siding, sliding windows, small entrance canopy, block wall."""
    c = Canvas(W, H)
    r = random.Random(seed)
    tiled_roof(c, 10, 0, W - 10, roof_cut)
    c.rect(14, roof_cut + 1, W - 14, H - 22, siding[2])
    c.rect(14, roof_cut + 1, W - 14, roof_cut + 7, siding[4])
    for y in range(roof_cut + 12, H - 22, 6): c.hline(14, W - 14, y, siding[3])  # lap siding
    c.vline(14, roof_cut, H - 22, siding[1]); c.vline(W - 15, roof_cut, H - 22, siding[3])
    # mid eave (pent roof) between floors
    my = roof_cut + 96
    c.rect(10, my, W - 10, my + 10, ROOF[2]); c.hline(10, W - 10, my, ROOF[0]); c.hline(10, W - 10, my + 9, ROOF[4]); c.hline(10, W - 10, my + 10, INK)
    # upper windows + small balcony
    sliding_window(c, 34, roof_cut + 26, 110, roof_cut + 80, curtain=WHITE if seed % 2 else None)
    sliding_window(c, W - 126, roof_cut + 26, W - 40, roof_cut + 80, curtain=None if seed % 2 else WHITE)
    railing(c, W - 132, W - 34, roof_cut + 60, roof_cut + 86)
    if seed % 2 == 0:
        c.box(W - 120, roof_cut + 52, W - 108, roof_cut + 76, [(236, 220, 210), (220, 200, 196), (200, 180, 180), (170, 150, 160), (140, 124, 140)])  # futon airing
    # ground floor
    dc = door_cx if door_cx is not None else W // 2 + 20
    c.box(dc - 22, my + 26, dc + 22, H - 24, DOOR)                                # entrance door
    c.vline(dc, my + 28, H - 26, DOOR[3]); c.rect(dc + 4, my + 66, dc + 7, my + 74, METAL[0])
    c.rect(dc - 30, my + 14, dc + 30, my + 22, ROOF[2]); c.hline(dc - 30, dc + 30, my + 22, ROOF[4]); c.hline(dc - 30, dc + 30, my + 23, INK)  # canopy
    c.box(dc + 28, my + 32, dc + 40, my + 40, WHITE)                              # name plate
    sliding_window(c, 30, my + 32, 30 + (dc - 70), my + 88)
    for gx in range(33, 30 + (dc - 70) - 2, 5): c.vline(gx, my + 32, my + 88, METAL[3])  # grille
    ac_unit(c, W - 70, my + 60)
    c.rect(26, roof_cut, 30, H - 22, METAL[2]); c.vline(26, roof_cut, H - 22, METAL[0])  # downpipe
    # concrete-block front wall with gap at the door
    for x0, x1 in ((4, dc - 34), (dc + 34, W - 4)):
        c.box(x0, H - 46, x1, H - 4, CONC)
        for y in range(H - 46 + 10, H - 4, 10): c.hline(x0, x1, y, CONC[3])
        for y in range(H - 46, H - 4, 10):
            for x in range(x0 + (y // 10 % 2) * 12, x1, 24): c.vline(x, y + 1, y + 10, CONC[3])
        c.rect(x0, H - 46, x1, H - 42, CONC[0])
    shrub(c, 8, dc - 40, H - 76, H - 46, seed, 4)
    c.rect(dc - 34, H - 22, dc + 34, H - 4, CONC[1]); c.hline(dc - 34, dc + 34, H - 22, CONC[0])  # approach
    potted_plant(c, dc + 44, H - 46)
    c.outline()
    c.save(name)
    lit = Canvas(W, H)
    lit.rect(36, roof_cut + 28, 108, roof_cut + 78, WARM); lit.rect(W - 124, roof_cut + 28, W - 42, roof_cut + 78, WARM)
    lit.rect(32, my + 34, 28 + (dc - 70), my + 86, WARM)
    lit.save(name + "_lit")


if __name__ == "__main__":
    residence()
    cooler()
    tree("lane_blossom", SAKURA, 3)
    tree("lane_camphor", LEAF, 5)
    street_lamp()
    plant_stand()
    for i in range(3): planter(f"lane_bed{i}", 128, 72, 20 + i, 6 * i)
    planter("lane_island", 150, 80, 30, 8, rounded=True)
    cafe()
    mart()
    house("heights_mori", 300, 296, SIDING, 64, 2, door_cx=170)
    house("lane_home0", 356, 296, WALL, 60, 3)
    house("lane_home1", 356, 296, [(222, 214, 200), (206, 196, 184), (186, 176, 166), (160, 150, 146), (134, 126, 128)], 66, 4)
