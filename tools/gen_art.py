"""Draws the game's pixel art: skyline layers, the first street, the apartment room,
placeholder characters and small effects. Run: python3 -I tools/gen_art.py
Everything is drawn at 1x (the game shows it at 4x with nearest filtering)."""
import json, math, os, random
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
A = lambda *p: os.path.join(ROOT, "assets", *p)

# ---- palette (lo-fi pinks and purples) ----
INK = (36, 30, 58)
LIT = (255, 214, 140)
LIT2 = (255, 190, 120)
PINK = (255, 112, 178)
CYAN = (110, 232, 255)
DKWIN = (58, 56, 96)

# ---- tiny 3x5 pixel font for signs ----
FONT = {
    "A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110",
    "E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
    "I": "111010010010111", "K": "101101110101101", "L": "100100100100111", "M": "101111111101101",
    "N": "110101101101101", "O": "010101101101010", "P": "110101110100100", "R": "110101110101101",
    "S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "Y": "101101010010010",
    "Z": "111001010100111", "2": "110001010100111", "4": "101101111001001", "0": "111101101101111",
    "1": "010110010010111", "H2": "", " ": "000000000000000", "<": "001010100010001", ">": "100010001010100",
    "-": "000000111000000", ".": "000000000000010", "'": "010010000000000",
}

def text(d, x, y, s, c, scale=1):
    for ch in s:
        g = FONT.get(ch, FONT[" "])
        for i, b in enumerate(g):
            if b == "1":
                px, py = x + (i % 3) * scale, y + (i // 3) * scale
                d.rectangle([px, py, px + scale - 1, py + scale - 1], fill=c)
        x += 4 * scale
    return x

def tw(s, scale=1):
    return len(s) * 4 * scale - scale

def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])

def save(im, *p):
    os.makedirs(os.path.dirname(A(*p)), exist_ok=True)
    im.save(A(*p))

# =====================================================================
# Skyline layers (tile horizontally). Day colours; the game tints them.
# =====================================================================
def skyline(w, h, seed, base, minh, maxh, bw, win_step, lit_chance, antenna=True):
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    lights = Image.new("RGBA", (w, h), (0, 0, 0, 0)); dl = ImageDraw.Draw(lights)
    x = 0
    while x < w:
        bwid = rnd.randint(bw[0], bw[1]); bh = rnd.randint(minh, maxh)
        top = h - bh; col = shade(base, rnd.uniform(0.9, 1.1))
        for xx in (x, x + w, x - w):  # wrap so the strip tiles
            d.rectangle([xx, top, xx + bwid - 1, h], fill=col)
            d.line([xx, top, xx + bwid - 1, top], fill=shade(col, 1.15))
        if antenna and rnd.random() < 0.35:
            ax = x + rnd.randint(2, max(2, bwid - 3))
            for xx in (ax, ax + w, ax - w):
                d.line([xx, top - rnd.randint(4, 10), xx, top], fill=col)
                if 0 <= xx < w: lights.putpixel((xx, max(0, top - 10)), (255, 80, 90, 255))
        wr = random.Random(seed * 7 + x)
        for wy in range(top + 3, h - 2, win_step[1]):
            for wx in range(x + 2, x + bwid - 2, win_step[0]):
                if wr.random() < 0.55:
                    for xx in (wx, wx + w, wx - w):
                        if 0 <= xx < w:
                            d.point((xx, wy), fill=shade(col, 0.8))
                            if wr.random() < lit_chance:
                                lc = LIT if wr.random() < 0.8 else (190, 220, 255)
                                dl.point((xx, wy), fill=lc + (255,))
        x += bwid + rnd.randint(0, 3)
    return im, lights

def gen_skylines():
    im, li = skyline(640, 120, 3, (150, 132, 190), 30, 105, (14, 34), (3, 4), 0.35)
    save(im, "bg", "skyline_far.png"); save(li, "bg", "skyline_far_lights.png")
    im, li = skyline(640, 130, 11, (112, 92, 150), 40, 110, (26, 52), (4, 5), 0.45)
    save(im, "bg", "skyline_mid.png"); save(li, "bg", "skyline_mid_lights.png")

# =====================================================================
# The first street. 1280 x 180. Ground (feet) at y = 146.
# =====================================================================
W, H = 1280, 180
GROUND = 146

def window(d, dl, x, y, w, h, lit, frame=INK, curtain=None):
    d.rectangle([x - 1, y - 1, x + w, y + h], fill=frame)
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=DKWIN)
    d.line([x, y, x + w - 1, y], fill=(80, 82, 130))
    if lit:
        dl.rectangle([x, y, x + w - 1, y + h - 1], fill=(lit if isinstance(lit, tuple) else LIT) + (255,))
        if curtain:
            dl.rectangle([x, y, x + w // 3, y + h - 1], fill=curtain + (255,))

def pole(d, x, top):
    d.rectangle([x, top, x + 2, GROUND], fill=(78, 70, 92))
    d.line([x - 6, top + 6, x + 8, top + 6], fill=(78, 70, 92))
    d.line([x - 4, top + 12, x + 6, top + 12], fill=(78, 70, 92))
    d.rectangle([x + 3, top + 18, x + 6, top + 24], fill=(98, 92, 110))  # transformer

def wires(d, xs, tops):
    for k, dy in enumerate((6, 12)):
        for i in range(len(xs) - 1):
            x0, x1 = xs[i] + 1, xs[i + 1] + 1
            y0, y1 = tops[i] + dy, tops[i + 1] + dy
            for t in range(0, 101):
                u = t / 100
                x = x0 + (x1 - x0) * u
                y = y0 + (y1 - y0) * u + math.sin(u * math.pi) * (9 + k * 3)
                d.point((round(x), round(y)), fill=(52, 46, 70))

def lamp(d, dl, glows, x):
    d.rectangle([x, 92, x + 1, GROUND], fill=(70, 66, 88))
    d.line([x + 1, 92, x + 8, 92], fill=(70, 66, 88))
    d.rectangle([x + 6, 92, x + 10, 94], fill=(70, 66, 88))
    dl.rectangle([x + 7, 95, x + 9, 95], fill=(255, 236, 190, 255))
    glows.append({"x": x + 8, "y": 97, "r": 34, "c": [1.0, 0.85, 0.6], "a": 0.55})

def vending(d, dl, glows, x, body, accent):
    d.rectangle([x, GROUND - 30, x + 13, GROUND], fill=INK)
    d.rectangle([x + 1, GROUND - 29, x + 12, GROUND], fill=body)
    d.rectangle([x + 2, GROUND - 27, x + 11, GROUND - 14], fill=(210, 230, 240))
    for r in range(3):
        for c in range(4):
            col = [(240, 90, 90), (90, 160, 240), (250, 210, 90), (120, 220, 140)][(r + c) % 4]
            d.point((x + 3 + c * 2, GROUND - 25 + r * 4), fill=col)
    d.rectangle([x + 2, GROUND - 8, x + 11, GROUND - 5], fill=INK)
    d.rectangle([x + 2, GROUND - 12, x + 11, GROUND - 11], fill=accent)
    dl.rectangle([x + 2, GROUND - 27, x + 11, GROUND - 14], fill=(235, 250, 255, 255))
    for r in range(3):
        for c in range(4):
            col = [(255, 120, 120), (120, 190, 255), (255, 230, 120), (150, 240, 170)][(r + c) % 4]
            dl.point((x + 3 + c * 2, GROUND - 25 + r * 4), fill=col + (255,))
    dl.rectangle([x + 2, GROUND - 12, x + 11, GROUND - 11], fill=accent + (255,))
    glows.append({"x": x + 7, "y": GROUND - 18, "r": 22, "c": [0.75, 0.9, 1.0], "a": 0.5})

def neon(dl, glows, x, y, s, c, scale=1, a=0.6, flicker=False):
    text(dl, x, y, s, c + (255,), scale)
    glows.append({"x": x + tw(s, scale) / 2, "y": y + 2.5 * scale, "r": max(16, tw(s, scale)),
                  "c": [c[0] / 255, c[1] / 255, c[2] / 255], "a": a, "flicker": flicker})

def gen_street():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    li = Image.new("RGBA", (W, H), (0, 0, 0, 0)); dl = ImageDraw.Draw(li)
    glows, spots = [], {}
    rnd = random.Random(5)

    # back wall / fence line behind everything
    d.rectangle([0, GROUND - 22, W, GROUND], fill=(150, 130, 150))
    for x in range(0, W, 8):
        d.line([x, GROUND - 22, x, GROUND], fill=(132, 114, 136))
    d.line([0, GROUND - 22, W, GROUND - 22], fill=(170, 152, 170))

    # ---------- left alley: way to the station ----------
    d.rectangle([0, 40, 70, GROUND], fill=(120, 100, 132))
    for y in range(48, GROUND - 20, 12):
        window(d, dl, 10, y, 8, 6, rnd.random() < 0.5)
        window(d, dl, 40, y, 8, 6, rnd.random() < 0.5)
    d.rectangle([24, GROUND - 26, 34, GROUND - 16], fill=(60, 120, 150))  # sign board
    text(d, 25, GROUND - 24, "<", (255, 255, 255))
    text(d, 4, GROUND - 34, "STATION", (255, 245, 230))
    spots["station"] = 20

    # ---------- apartment block "SAKURA HEIGHTS" (2 floors, outside walkway) ----------
    ax0, ax1 = 86, 320
    d.rectangle([ax0, 52, ax1, GROUND], fill=(222, 200, 190))
    d.rectangle([ax0 - 3, 48, ax1 + 3, 53], fill=(120, 92, 120))  # roof edge
    for floor, fy in enumerate((60, 100)):
        # walkway slab + railing
        d.rectangle([ax0, fy + 30, ax1, fy + 33], fill=(150, 140, 150))
        if floor == 0:
            d.rectangle([ax0, fy + 22, ax1, fy + 30], fill=(200, 190, 196))
            for x in range(ax0, ax1, 4):
                d.line([x, fy + 22, x, fy + 30], fill=(170, 160, 170))
            d.line([ax0, fy + 22, ax1, fy + 22], fill=(120, 110, 130))
        for i in range(4):
            dx = ax0 + 14 + i * 56
            # door
            d.rectangle([dx, fy + 4, dx + 12, fy + 30 - (8 if floor == 0 else 0) + (0 if floor == 1 else 0)], fill=(110, 130, 160))
            d.rectangle([dx + 1, fy + 5, dx + 11, fy + 29 - (8 if floor == 0 else 0)], fill=(130, 152, 182))
            d.point((dx + 10, fy + 16), fill=(230, 220, 180))
            # number plate + little light
            d.rectangle([dx + 3, fy, dx + 9, fy + 2], fill=(250, 245, 235))
            dl.rectangle([dx + 5, fy - 3, dx + 7, fy - 2], fill=(255, 230, 170, 255))
            glows.append({"x": dx + 6, "y": fy - 2, "r": 12, "c": [1, 0.85, 0.6], "a": 0.35})
            # window beside door
            window(d, dl, dx + 22, fy + 6, 16, 10, rnd.random() < 0.6,
                   curtain=rnd.choice([(255, 170, 190), (170, 200, 255), None]))
            if floor == 1 and i == 0:
                spots["home_door"] = dx + 6
    # outside metal stairs on the right side
    for s in range(10):
        sx = ax1 - 6 - s * 4; sy = GROUND - 2 - s * 4
        d.rectangle([sx - 6, sy, sx, sy + 1], fill=(120, 110, 140))
    d.line([ax1 - 48, GROUND - 42, ax1 - 4, GROUND], fill=(100, 90, 120))
    # nameplate
    d.rectangle([ax0 + 70, 40, ax0 + 166, 50], fill=(120, 92, 120))
    text(d, ax0 + 74, 43, "SAKURA HEIGHTS", (255, 220, 230))
    # mailboxes + bikes
    d.rectangle([ax0 + 2, GROUND - 16, ax0 + 10, GROUND - 6], fill=(170, 170, 185))
    for k in range(3):
        d.line([ax0 + 3, GROUND - 13 + k * 3, ax0 + 9, GROUND - 13 + k * 3], fill=(120, 120, 140))
    for bx in (ax0 + 178, ax0 + 196):
        for wx in (bx, bx + 10):
            d.ellipse([wx - 4, GROUND - 8, wx + 4, GROUND], outline=(60, 60, 80))
        d.line([bx, GROUND - 4, bx + 5, GROUND - 9, bx + 10, GROUND - 4], fill=(200, 90, 110))
        d.line([bx + 5, GROUND - 9, bx + 4, GROUND - 12], fill=(60, 60, 80))

    # cherry tree in front of the apartments
    tx = 68
    d.rectangle([tx, GROUND - 40, tx + 3, GROUND], fill=(96, 66, 76))
    d.line([tx + 2, GROUND - 30, tx + 12, GROUND - 46], fill=(96, 66, 76), width=2)
    d.line([tx + 1, GROUND - 34, tx - 10, GROUND - 48], fill=(96, 66, 76), width=2)
    for _ in range(260):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 1) ** 0.5
        px = tx + 2 + math.cos(a) * r * 26; py = GROUND - 56 + math.sin(a) * r * 15
        c = rnd.choice([(255, 186, 210), (250, 160, 196), (255, 214, 228), (236, 140, 180)])
        d.point((round(px), round(py)), fill=c)
        d.point((round(px) + 1, round(py)), fill=c)
    spots["tree"] = tx + 2

    # ---------- vending machines ----------
    vending(d, dl, glows, 330, (230, 80, 100), (255, 120, 140))
    vending(d, dl, glows, 346, (80, 140, 220), (120, 200, 255))
    spots["vending"] = 346

    # ---------- garden wall with a cat spot ----------
    d.rectangle([366, GROUND - 26, 470, GROUND], fill=(186, 170, 168))
    for y in range(GROUND - 26, GROUND, 6):
        off = 0 if (y // 6) % 2 else 6
        for x in range(366 + off, 470, 12):
            d.rectangle([x, y, x + 11, y + 5], outline=(160, 146, 146))
    d.rectangle([364, GROUND - 28, 472, GROUND - 26], fill=(150, 136, 140))
    for _ in range(90):  # bushes peeking over
        px = rnd.randint(368, 468); py = GROUND - 28 - int(abs(math.sin(px / 9)) * 8) - rnd.randint(0, 4)
        d.point((px, py), fill=rnd.choice([(96, 150, 110), (120, 176, 120), (80, 128, 100)]))
    spots["cat"] = 430

    # ---------- corner store "MOON MART 24H" ----------
    sx0, sx1 = 484, 700
    d.rectangle([sx0, 30, sx1, GROUND], fill=(200, 196, 214))
    for y in (40, 62):  # flats above
        for i in range(6):
            window(d, dl, sx0 + 10 + i * 35, y, 18, 12, rnd.random() < 0.55,
                   curtain=rnd.choice([(255, 180, 200), None, (180, 210, 255)]))
            d.rectangle([sx0 + 8 + i * 35, y + 13, sx0 + 30 + i * 35, y + 14], fill=(150, 146, 170))
    d.rectangle([sx0 - 2, 26, sx1 + 2, 30], fill=(110, 100, 140))
    # sign band
    d.rectangle([sx0, 82, sx1, 94], fill=(250, 248, 250))
    d.rectangle([sx0, 94, sx1, 96], fill=(120, 210, 200))
    d.rectangle([sx0, 96, sx1, 98], fill=(255, 140, 180))
    text(d, sx0 + 70, 85, "MOON MART", (90, 80, 150), 1)
    text(d, sx0 + 112, 85, "24H", (255, 120, 170), 1)
    dl.rectangle([sx0, 82, sx1, 94], fill=(255, 255, 255, 120))
    neon(dl, glows, sx0 + 70, 85, "MOON MART", (140, 120, 255), 1, 0.35)
    glows.append({"x": sx0 + 114, "y": 88, "r": 18, "c": [1, 0.45, 0.7], "a": 0.4})
    # glass front with shelves
    d.rectangle([sx0 + 6, 100, sx1 - 6, GROUND], fill=INK)
    d.rectangle([sx0 + 8, 102, sx1 - 8, GROUND], fill=(170, 200, 214))
    for x in range(sx0 + 8, sx1 - 8, 30):
        d.line([x, 102, x, GROUND], fill=(120, 130, 150))
    for y in (114, 126):
        d.line([sx0 + 12, y, sx1 - 12, y], fill=(140, 150, 170))
    for i in range(80):
        px = rnd.randint(sx0 + 12, sx1 - 12); py = rnd.choice([111, 123, 135])
        d.rectangle([px, py, px + 1, py + 2], fill=rnd.choice([(240, 100, 110), (250, 210, 90), (110, 180, 240), (130, 210, 140), (240, 240, 240)]))
    # store interior light (night)
    dl.rectangle([sx0 + 8, 102, sx1 - 8, GROUND], fill=(240, 250, 255, 150))
    for i in range(80):
        px = rnd.randint(sx0 + 12, sx1 - 12); py = rnd.choice([111, 123, 135])
        dl.rectangle([px, py, px + 1, py + 2], fill=rnd.choice([(255, 130, 140), (255, 230, 120), (140, 200, 255), (160, 240, 170)]) + (255,))
    glows.append({"x": (sx0 + sx1) / 2, "y": 124, "r": 90, "c": [0.85, 0.95, 1.0], "a": 0.45})
    # door
    d.rectangle([sx0 + 96, 104, sx0 + 120, GROUND], outline=(110, 120, 140))
    d.rectangle([sx0 + 92, GROUND - 1, sx0 + 124, GROUND], fill=(120, 210, 200))
    spots["store"] = sx0 + 108
    # little A-board
    d.polygon([(sx1 + 4, GROUND), (sx1 + 8, GROUND - 12), (sx1 + 12, GROUND)], fill=(60, 50, 70))
    d.rectangle([sx1 + 6, GROUND - 9, sx1 + 10, GROUND - 4], fill=(240, 240, 230))

    # ---------- alley gap with AC units ----------
    d.rectangle([712, 70, 756, GROUND], fill=(98, 82, 116))
    for y in (80, 104):
        d.rectangle([716, y, 734, y + 10], fill=(200, 200, 210))
        d.ellipse([719, y + 2, 727, y + 9], outline=(150, 150, 165))
    d.rectangle([738, GROUND - 14, 754, GROUND], fill=(130, 110, 90))
    d.rectangle([740, GROUND - 24, 752, GROUND - 14], fill=(150, 128, 100))
    for y in range(74, GROUND - 20, 6):  # drain pipe
        d.point((753, y), fill=(140, 130, 150))
    d.rectangle([752, 70, 754, GROUND - 26], fill=(140, 130, 150))

    # ---------- ramen stall ----------
    rx0, rx1 = 770, 950
    d.rectangle([rx0, 64, rx1, GROUND], fill=(140, 96, 86))
    for x in range(rx0, rx1, 6):
        d.line([x, 64, x, GROUND], fill=(126, 84, 76))
    d.polygon([(rx0 - 8, 66), (rx1 + 8, 66), (rx1, 54), (rx0, 54)], fill=(70, 60, 84))
    for x in range(rx0 - 6, rx1 + 7, 3):
        d.line([x, 56, x + 1, 66], fill=(86, 74, 100))
    # noren curtain
    for i in range(6):
        nx = rx0 + 40 + i * 17
        d.rectangle([nx, 72, nx + 15, 92], fill=(60, 70, 120))
        d.line([nx + 15, 72, nx + 15, 92], fill=(40, 48, 90))
    text(d, rx0 + 70, 78, "RAMEN", (250, 245, 235), 2)
    # counter + stools + steam pot
    d.rectangle([rx0 + 30, 112, rx1 - 30, 118], fill=(196, 150, 110))
    d.rectangle([rx0 + 32, 118, rx1 - 32, GROUND], fill=(120, 80, 70))
    dl.rectangle([rx0 + 36, 96, rx1 - 36, 111], fill=(255, 200, 140, 180))
    for k in range(4):
        st = rx0 + 46 + k * 28
        d.rectangle([st, 128, st + 10, 130], fill=(200, 70, 80))
        d.rectangle([st + 4, 131, st + 6, GROUND], fill=(70, 60, 80))
    # red lanterns
    for lx in (rx0 + 14, rx1 - 20):
        d.line([lx + 3, 66, lx + 3, 70], fill=INK)
        d.ellipse([lx, 70, lx + 7, 82], fill=(220, 60, 60))
        d.line([lx, 76, lx + 7, 76], fill=(150, 30, 40))
        dl.ellipse([lx + 1, 71, lx + 6, 81], fill=(255, 120, 90, 255))
        glows.append({"x": lx + 4, "y": 76, "r": 26, "c": [1, 0.45, 0.3], "a": 0.6})
    glows.append({"x": (rx0 + rx1) / 2, "y": 104, "r": 60, "c": [1, 0.75, 0.45], "a": 0.4})
    spots["ramen"] = (rx0 + rx1) // 2

    # ---------- bathhouse ----------
    bx0, bx1 = 972, 1190
    d.rectangle([bx0 + 150, 6, bx0 + 162, 60], fill=(170, 120, 110))  # chimney
    d.rectangle([bx0 + 149, 6, bx0 + 163, 9], fill=(130, 90, 90))
    text(d, bx0 + 153, 14, "Y", (250, 240, 230))
    d.rectangle([bx0, 70, bx1, GROUND], fill=(236, 226, 206))
    d.polygon([(bx0 - 10, 72), (bx1 + 10, 72), (bx1 - 6, 50), (bx0 + 6, 50)], fill=(80, 90, 120))
    for y in range(52, 72, 3):
        d.line([bx0 - 4, y, bx1 + 4, y], fill=(96, 106, 140))
    for x in range(bx0 + 6, bx1, 26):
        d.rectangle([x, 80, x + 3, GROUND], fill=(150, 104, 84))
    d.rectangle([bx0 + 70, 96, bx0 + 148, GROUND], fill=(110, 70, 60))
    for i in range(4):  # split curtain
        cx = bx0 + 74 + i * 18
        d.rectangle([cx, 98, cx + 16, 118], fill=(70, 110, 170) if i < 2 else (200, 90, 110))
    text(d, bx0 + 89, 86, "BATH", (110, 70, 60), 1)
    dl.rectangle([bx0 + 74, 98, bx0 + 145, 118], fill=(255, 220, 170, 90))
    window(d, dl, bx0 + 16, 88, 30, 14, True, frame=(150, 104, 84), curtain=None)
    window(d, dl, bx1 - 46, 88, 30, 14, True, frame=(150, 104, 84))
    glows.append({"x": bx0 + 110, "y": 110, "r": 50, "c": [1, 0.8, 0.55], "a": 0.35})
    spots["bath"] = bx0 + 110

    # ---------- right edge: crossing toward the park ----------
    d.rectangle([1200, 90, 1280, GROUND], fill=(130, 150, 140))
    for _ in range(200):
        px = rnd.randint(1200, 1280); py = rnd.randint(70, 120)
        if (px - 1240) ** 2 / 1600 + (py - 96) ** 2 / 500 < 1:
            d.point((px, py), fill=rnd.choice([(96, 150, 110), (120, 176, 120), (80, 128, 100)]))
    d.rectangle([1250, GROUND - 26, 1262, GROUND - 16], fill=(60, 120, 150))
    text(d, 1253, GROUND - 24, ">", (255, 255, 255))
    text(d, 1240, GROUND - 34, "PARK", (255, 245, 230))
    spots["park"] = 1262

    # ---------- poles, wires, lamps ----------
    pxs = [40, 330, 600, 880, 1160]; tops = [16, 22, 14, 20, 18]
    for x, t in zip(pxs, tops):
        pole(d, x, t)
    wires(d, [-260] + pxs + [1540], [20] + tops + [20])
    for x in (200, 470, 740, 1010, 1220):
        lamp(d, dl, glows, x)

    # ---------- sidewalk, curb, road ----------
    d.rectangle([0, GROUND, W, GROUND + 6], fill=(176, 166, 186))
    for x in range(0, W, 12):
        d.line([x, GROUND, x, GROUND + 6], fill=(156, 146, 168))
    d.rectangle([0, GROUND + 6, W, GROUND + 8], fill=(210, 200, 214))
    d.rectangle([0, GROUND + 9, W, H], fill=(82, 76, 104))
    for x in range(0, W, 40):
        d.rectangle([x, GROUND + 22, x + 18, GROUND + 23], fill=(220, 214, 230))
    for _ in range(500):
        d.point((rnd.randint(0, W - 1), rnd.randint(GROUND + 9, H - 1)), fill=(92, 86, 116))
    # crosswalk near the park
    for k in range(6):
        d.rectangle([1196 + k * 8, GROUND + 10, 1200 + k * 8, H], fill=(214, 210, 226))

    save(im, "street", "street.png"); save(li, "street", "street_lights.png")
    json.dump({"glows": glows, "spots": spots, "ground": GROUND, "width": W},
              open(A("street", "street.json"), "w"), indent=1)

# =====================================================================
# Apartment room: 320 x 180, window glass is transparent (sky shows through)
# =====================================================================
def gen_room():
    w, h = 320, 180; floor = 146
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    li = Image.new("RGBA", (w, h), (0, 0, 0, 0)); dl = ImageDraw.Draw(li)
    glows, spots = [], {}
    rnd = random.Random(9)
    d.rectangle([0, 0, w, floor], fill=(200, 178, 214))
    for x in range(0, w, 16):
        d.line([x, 0, x, floor - 30], fill=(192, 170, 208))
    d.rectangle([0, floor - 30, w, floor], fill=(176, 150, 186))
    d.line([0, floor - 30, w, floor - 30], fill=(150, 124, 160))
    d.rectangle([0, 0, w, 8], fill=(170, 148, 186))
    # window (glass left transparent)
    wx0, wy0, wx1, wy1 = 120, 22, 250, 100
    d.rectangle([wx0 - 4, wy0 - 4, wx1 + 4, wy1 + 4], fill=(240, 236, 240))
    d.rectangle([wx0, wy0, wx1, wy1], fill=(0, 0, 0, 0))
    d.rectangle([(wx0 + wx1) // 2 - 1, wy0, (wx0 + wx1) // 2 + 1, wy1], fill=(240, 236, 240))
    d.rectangle([wx0 - 8, wy1 + 4, wx1 + 8, wy1 + 8], fill=(226, 214, 226))  # sill
    for cx, flip in ((wx0 - 22, 0), (wx1 + 4, 1)):  # curtains
        d.rectangle([cx, wy0 - 10, cx + 18, wy1 + 20], fill=(250, 170, 190))
        for x in range(cx, cx + 18, 4):
            d.line([x, wy0 - 10, x, wy1 + 20], fill=(236, 150, 174))
    d.rectangle([wx0 - 26, wy0 - 12, wx1 + 26, wy0 - 10], fill=(140, 120, 150))
    # plants on the sill
    for px in (wx0 + 6, wx1 - 18):
        d.rectangle([px, wy1 - 4, px + 10, wy1 + 4], fill=(200, 120, 100))
        for _ in range(40):
            a = rnd.uniform(math.pi, math.tau); r = rnd.uniform(2, 9)
            d.point((round(px + 5 + math.cos(a) * r), round(wy1 - 4 + math.sin(a) * r)),
                    fill=rnd.choice([(90, 150, 100), (120, 180, 110), (70, 120, 90)]))
    # bed (left)
    d.rectangle([8, floor - 26, 104, floor - 6], fill=(140, 100, 90))
    d.rectangle([8, floor - 40, 14, floor], fill=(120, 84, 78))
    d.rectangle([10, floor - 32, 102, floor - 22], fill=(244, 240, 246))
    d.rectangle([40, floor - 34, 104, floor - 16], fill=(120, 160, 210))
    for x in range(44, 104, 8):
        d.line([x, floor - 34, x - 4, floor - 16], fill=(108, 146, 196))
    d.rectangle([16, floor - 36, 38, floor - 28], fill=(255, 250, 252))
    d.rectangle([12, floor - 6, 16, floor], fill=(100, 70, 66))
    d.rectangle([98, floor - 6, 102, floor], fill=(100, 70, 66))
    spots["bed"] = 56
    # shelf + posters
    d.rectangle([20, 40, 90, 42], fill=(140, 100, 90))
    for i in range(14):
        bh = rnd.randint(7, 11)
        d.rectangle([22 + i * 4, 40 - bh, 24 + i * 4, 39], fill=rnd.choice([(240, 120, 140), (120, 160, 220), (250, 210, 120), (150, 200, 160), (200, 180, 230)]))
    d.rectangle([30, 56, 56, 90], fill=(80, 70, 120))
    d.ellipse([36, 62, 50, 76], fill=(255, 150, 170))
    d.rectangle([62, 60, 84, 84], fill=(250, 240, 220))
    d.polygon([(64, 82), (72, 66), (82, 82)], fill=(130, 170, 210))
    # desk (right) with laptop and lamp
    dx0 = 262
    d.rectangle([dx0, floor - 32, 316, floor - 28], fill=(190, 140, 110))
    d.rectangle([dx0 + 2, floor - 28, dx0 + 5, floor], fill=(160, 116, 92))
    d.rectangle([312, floor - 28, 315, floor], fill=(160, 116, 92))
    d.rectangle([dx0 + 14, floor - 46, dx0 + 34, floor - 33], fill=(60, 60, 80))
    d.rectangle([dx0 + 16, floor - 44, dx0 + 32, floor - 35], fill=(70, 90, 140))
    d.rectangle([dx0 + 10, floor - 33, dx0 + 38, floor - 32], fill=(150, 150, 170))
    dl.rectangle([dx0 + 16, floor - 44, dx0 + 32, floor - 35], fill=(150, 200, 255, 255))
    glows.append({"x": dx0 + 24, "y": floor - 40, "r": 26, "c": [0.6, 0.8, 1], "a": 0.45})
    d.line([dx0 + 46, floor - 33, dx0 + 46, floor - 50], fill=(60, 60, 80))
    d.polygon([(dx0 + 40, floor - 50), (dx0 + 52, floor - 50), (dx0 + 49, floor - 56), (dx0 + 43, floor - 56)], fill=(250, 220, 170))
    dl.polygon([(dx0 + 40, floor - 50), (dx0 + 52, floor - 50), (dx0 + 49, floor - 56), (dx0 + 43, floor - 56)], fill=(255, 236, 180, 255))
    glows.append({"x": dx0 + 46, "y": floor - 46, "r": 46, "c": [1, 0.8, 0.55], "a": 0.55})
    d.rectangle([dx0 + 2, floor - 36, dx0 + 8, floor - 33], fill=(240, 240, 240))  # mug
    spots["desk"] = dx0 + 24
    # floor + rug
    d.rectangle([0, floor, w, h], fill=(170, 120, 104))
    for y in range(floor, h, 6):
        d.line([0, y, w, y], fill=(156, 108, 94))
        for x in range((y * 7) % 40, w, 40):
            d.line([x, y, x, y + 5], fill=(156, 108, 94))
    d.ellipse([110, floor + 2, 230, floor + 18], fill=(230, 200, 214))
    d.ellipse([118, floor + 5, 222, floor + 15], outline=(210, 170, 196))
    # floor cushion + low table
    d.rectangle([150, floor - 14, 200, floor - 11], fill=(200, 150, 110))
    d.rectangle([154, floor - 11, 157, floor], fill=(170, 124, 94))
    d.rectangle([193, floor - 11, 196, floor], fill=(170, 124, 94))
    d.rectangle([168, floor - 17, 174, floor - 14], fill=(240, 240, 244))
    spots["window"] = (wx0 + wx1) // 2
    # front door (far right edge, open area) - we exit by walking right
    d.rectangle([w - 6, floor - 60, w, floor], fill=(130, 152, 182))
    spots["door"] = w - 8
    save(im, "room", "room.png"); save(li, "room", "room_lights.png")
    json.dump({"glows": glows, "spots": spots, "ground": floor, "window": [wx0, wy0, wx1, wy1]},
              open(A("room", "room.json"), "w"), indent=1)

# =====================================================================
# Placeholder characters: 16x32 frames, facing right.
# Sheet: 8 frames = idle0, idle1, walk0..walk5
# =====================================================================
SKIN = (248, 214, 190); SKIN_S = (226, 184, 164)

def person(d, ox, phase, bob, look):
    L = look
    def r(x0, y0, x1, y1, c):
        d.rectangle([ox + x0, y0 + bob, ox + x1, y1 + bob], fill=c)
    def rl(x0, y0, x1, y1, c):  # legs don't bob
        d.rectangle([ox + x0, y0, ox + x1, y1], fill=c)
    sw = round(math.sin(phase) * 2) if phase is not None else 0
    # back leg, front leg
    for k, off in ((0, -sw), (1, sw)):
        c = shade(L["legs"], 0.8 if k == 0 else 1)
        rl(7 + off, 23, 9 + off, 29, c)
        rl(7 + off, 30, 10 + off, 31, shade(L["shoes"], 0.85 if k == 0 else 1))
    if L.get("backpack"):
        r(3, 13, 5, 21, L["backpack"])
    # torso
    r(6, 13, 10, 22 + L.get("coat_len", 0), L["top"])
    if L.get("inner"):
        r(9, 13, 10, 20, L["inner"])
    if L.get("skirt"):
        r(5, 21, 11, 23, L["skirt"])
    # arm
    r(7 - sw // 2, 14, 8 - sw // 2, 20, shade(L["top"], 0.85))
    r(7 - sw // 2, 21, 8 - sw // 2, 21, SKIN)
    # neck + head
    r(8, 12, 9, 12, SKIN_S)
    r(6, 4, 11, 11, SKIN)
    r(11, 8, 11, 9, SKIN)
    d.point((ox + 10, 7 + bob), fill=INK)
    d.point((ox + 10, 8 + bob), fill=INK)
    d.point((ox + 11, 10 + bob), fill=(220, 150, 150))
    for (x0, y0, x1, y1) in L["hair"]:
        r(x0, y0, x1, y1, L["hair_c"])
    if L.get("phones"):
        r(6, 2, 9, 2, (170, 170, 190))
        r(6, 6, 7, 9, (130, 130, 150))
    if L.get("scarf"):
        r(5, 11, 11, 13, L["scarf"])
        r(5, 13, 6, 18, L["scarf"])

LOOKS = {
    "boy": {"hair_c": (32, 30, 44), "hair": [(5, 2, 11, 4), (4, 3, 7, 9), (11, 3, 12, 6), (3, 5, 5, 7), (8, 1, 9, 1), (5, 1, 6, 1), (12, 4, 12, 4)],
            "top": (44, 42, 60), "inner": (240, 240, 244), "legs": (34, 32, 48), "shoes": (240, 240, 244),
            "backpack": (70, 110, 120), "phones": True},
    "girl": {"hair_c": (96, 98, 112), "hair": [(5, 2, 11, 4), (4, 3, 6, 12), (11, 3, 12, 5), (10, 4, 11, 5), (3, 6, 5, 11)],
             "top": (88, 104, 140), "inner": (200, 176, 150), "legs": (60, 56, 76), "shoes": (130, 90, 70),
             "skirt": (60, 64, 90), "scarf": (170, 200, 236), "coat_len": 2},
}

def gen_chars():
    for name, look in LOOKS.items():
        sheet = Image.new("RGBA", (16 * 8, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(sheet)
        frames = [(None, 0), (None, 1)] + [(i / 6 * math.tau, 1 if i in (1, 4) else 0) for i in range(6)]
        for i, (ph, bob) in enumerate(frames):
            person(d, i * 16, ph, bob, look)
        save(sheet, "chars", name + ".png")
    # cat: 2 frames 12x9 (sit, tail flick)
    cat = Image.new("RGBA", (24, 9), (0, 0, 0, 0)); d = ImageDraw.Draw(cat)
    for f in range(2):
        o = f * 12; c = (60, 54, 70)
        d.rectangle([o + 2, 3, o + 8, 8], fill=c)
        d.rectangle([o + 6, 0, o + 10, 4], fill=c)
        d.point((o + 7, 0), fill=(0, 0, 0, 0)); d.point((o + 9, 0), fill=c)
        d.point((o + 6, 0), fill=c); d.point((o + 8, 0), fill=(0, 0, 0, 0))
        d.point((o + 9, 2), fill=(250, 220, 120))
        if f == 0:
            d.line([o + 1, 8, o + 0, 4], fill=c)
        else:
            d.line([o + 1, 8, o + 1, 3], fill=c); d.point((o + 2, 2), fill=c)
    save(cat, "chars", "cat.png")

# =====================================================================
# FX + UI
# =====================================================================
def gen_fx():
    g = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    for y in range(64):
        for x in range(64):
            r = math.hypot(x - 31.5, y - 31.5) / 32
            a = max(0.0, 1 - r) ** 2
            g.putpixel((x, y), (255, 255, 255, int(a * 255)))
    save(g, "fx", "glow.png")
    p = Image.new("RGBA", (3, 2), (0, 0, 0, 0))
    p.putpixel((0, 0), (255, 196, 216, 255)); p.putpixel((1, 0), (255, 214, 228, 255)); p.putpixel((1, 1), (250, 170, 200, 255))
    save(p, "fx", "petal.png")
    r = Image.new("RGBA", (1, 6), (190, 210, 255, 150)); save(r, "fx", "rain.png")
    # touch buttons
    for name, ch in (("left", "<"), ("right", ">"), ("act", "A")):
        b = Image.new("RGBA", (40, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(b)
        d.ellipse([1, 1, 38, 38], fill=(255, 255, 255, 60), outline=(255, 255, 255, 140), width=2)
        text(d, 14, 13, ch, (255, 255, 255, 220), 4) if ch != "A" else text(d, 14, 11, "A", (255, 230, 240, 230), 4)
        save(b, "ui", "btn_" + name + ".png")

if __name__ == "__main__":
    gen_skylines(); gen_street(); gen_room(); gen_chars(); gen_fx()
    print("art done")
