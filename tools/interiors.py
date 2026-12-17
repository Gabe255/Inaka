"""Back walls for INAKA's shop interiors (café, mart, ramen, arcade, furniture, library).
Drawn at full resolution with 1-pixel outlines, then put on the 2x2 map grid (tools/chunky.py),
so they match the Sakura Heights buildings. Each wall has a _lit overlay (lamps, neon, windows)
that World3Q fades in at night. Writes assets/world3q/iwall_*.png and merges world3q.json.
Run from repo root: python3 -I tools/interiors.py"""
import json
import sys
from pathlib import Path
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
from chunky import chunky

OUT = Path("assets/world3q")
INK = "#38343e"
W, H = 704, 160          # 16 px cut-wall caps on each side of a 672 px room
X0, X1 = 16, 688
MAN = {}


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shade(h, k):
    r, g, b, _ = rgb(h)
    return (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)), 255)


class C:
    def __init__(s): s.im = Image.new("RGBA", (W, H)); s.d = ImageDraw.Draw(s.im)
    def r(s, x, y, w, h, c, o=INK): s.d.rectangle((x, y, x + w - 1, y + h - 1), c, o)
    def f(s, x, y, w, h, c): s.d.rectangle((x, y, x + w - 1, y + h - 1), c)
    def e(s, x, y, w, h, c, o=INK): s.d.ellipse((x, y, x + w - 1, y + h - 1), c, o)
    def p(s, pts, c, o=INK): s.d.polygon(pts, c, o)
    def l(s, pts, c, w=1): s.d.line(pts, c, w)


def plaster(c, col, top=0, bottom=H):
    c.f(X0, top, X1 - X0, bottom - top, col)
    for y in range(top + 3, bottom, 7):            # faint trowel streaks
        for x in range(X0 + (y * 13) % 23, X1, 37):
            c.f(x, y, 9, 1, shade(col, 0.965))


def wainscot(c, col, y0, y1=H - 12):
    c.f(X0, y0, X1 - X0, y1 - y0, col)
    c.f(X0, y0, X1 - X0, 3, shade(col, 1.18)); c.f(X0, y0 + 3, X1 - X0, 1, shade(col, 0.6))
    for x in range(X0 + 6, X1, 24):
        c.f(x, y0 + 8, 1, y1 - y0 - 12, shade(col, 0.78)); c.f(x + 1, y0 + 8, 1, y1 - y0 - 12, shade(col, 1.1))


def skirting(c, col):
    c.f(X0, H - 12, X1 - X0, 12, col); c.f(X0, H - 12, X1 - X0, 1, shade(col, 1.25)); c.f(X0, H - 1, X1 - X0, 1, INK)


def caps(c):
    c.f(0, 0, X0, H, "#3b3446"); c.f(X1, 0, W - X1, H, "#3b3446")
    c.f(X0, 0, X1 - X0, 2, "#3b3446")
    c.f(X0, 2, 2, H - 2, shade("#3b3446", 1.5)); c.f(X1 - 2, 2, 2, H - 2, shade("#3b3446", 1.5))


def window(c, lit, x, y, w, h, frame="#f2ead8", sky="#8fb6dc", curtain=None, cross=True):
    c.r(x - 4, y - 4, w + 8, h + 8, frame)
    c.f(x, y, w, h, sky)
    c.f(x, y + h * 2 // 3, w, h - h * 2 // 3, shade(sky, 0.85))            # far rooftops band
    for i in range(0, w, 18):
        c.f(x + i, y + h * 2 // 3 - 4 - (i * 7) % 9, 14, 6 + (i * 7) % 9, shade(sky, 0.78))
    c.l([(x + 3, y + h - 4), (x + w // 3, y + 3)], shade(sky, 1.15), 2)    # glint
    if cross:
        c.f(x + w // 2 - 1, y, 3, h, frame); c.f(x, y + h // 2 - 1, w, 3, frame)
    c.f(x - 6, y + h + 4, w + 12, 4, shade(frame, 0.9)); c.l([(x - 6, y + h + 8), (x + w + 5, y + h + 8)], INK)
    if curtain:
        for side in (x - 8, x + w - 6):
            c.p([(side, y - 6), (side + 14, y - 6), (side + 10, y + h + 2), (side + 2, y + h + 2)], curtain)
            c.l([(side + 6, y - 4), (side + 6, y + h)], shade(curtain, 0.82))
        c.f(x - 10, y - 9, w + 20, 3, "#7a5a44")
    lit.f(x, y, w, h, (255, 214, 150, 120))                               # warm room light on glass at night


def pendant(c, lit, x, top, drop, shade_col="#2f2b36", glow=(255, 204, 128)):
    c.l([(x, top), (x, top + drop)], INK)
    c.p([(x - 9, top + drop + 10), (x + 9, top + drop + 10), (x + 5, top + drop), (x - 5, top + drop)], shade_col)
    c.f(x - 3, top + drop + 10, 6, 2, "#fff1cb")
    for rr, a in ((34, 40), (22, 70), (12, 120)):
        lit.d.ellipse((x - rr, top + drop + 10 - rr // 2, x + rr, top + drop + 10 + rr), (*glow, a))


def frame_pic(c, x, y, w, h, inner, accent):
    c.r(x, y, w, h, "#8a5a3c"); c.f(x + 3, y + 3, w - 6, h - 6, inner)
    c.e(x + w // 2 - 6, y + h // 2 - 8, 12, 12, accent, None)
    c.p([(x + 3, y + h - 4), (x + w // 3, y + h // 2), (x + w - 4, y + h - 4)], shade(inner, 0.7), None)


def clock(c, x, y):
    c.e(x, y, 26, 26, "#f6f1e6"); c.l([(x + 13, y + 13), (x + 13, y + 5)], INK, 2); c.l([(x + 13, y + 13), (x + 19, y + 15)], INK)


def plant_hang(c, x, y):
    c.l([(x, 0), (x, y)], INK)
    c.p([(x - 8, y), (x + 8, y), (x + 6, y + 10), (x - 6, y + 10)], "#c5714f")
    for dx, dy in ((-10, 12), (-4, 18), (3, 15), (9, 21), (-12, 22)):
        c.e(x + dx - 4, y + dy - 3, 8, 7, "#6f9a55")


def save(name, c, lit, label):
    caps(c)
    chunky(c.im).save(OUT / f"{name}.png")
    chunky(lit.im).save(OUT / f"{name}_lit.png")
    MAN[name] = {"size": [W, H], "foot": [0, 0, 0, 0], "interact": None, "lit": True, "label": label,
                 "occluder": False, "license": "Original INAKA artwork (tools/interiors.py)"}


def cafe():
    c, lit = C(), C()
    plaster(c, "#efe0c4"); wainscot(c, "#a8724e", 96); skirting(c, "#6e4632")
    window(c, lit, 70, 26, 96, 56, curtain="#e9b4a0"); window(c, lit, 214, 26, 96, 56, curtain="#e9b4a0")
    c.r(360, 22, 92, 66, "#3e4a44"); c.f(364, 26, 84, 58, "#34403a")                         # chalk menu
    for i, w in enumerate((60, 44, 52, 38)): c.f(372, 34 + i * 12, w, 2, "#e8e2d0"); c.f(372 + w + 6, 34 + i * 12, 6, 2, "#f2c48a")
    c.e(420, 70, 10, 10, "#f2a7c6", None)
    clock(c, 486, 34); frame_pic(c, 540, 28, 44, 36, "#a9cfe0", "#f6d36b"); frame_pic(c, 596, 40, 36, 30, "#cfe3b8", "#e98a7a")
    for x in (120, 262, 520, 640): pendant(c, lit, x, 0, 6)
    plant_hang(c, 30 + X0, 14); plant_hang(c, 660, 18)
    save("iwall_cafe", c, lit, "Café wall")


def mart():
    c, lit = C(), C()
    c.f(X0, 0, X1 - X0, H, "#eef0ee")
    for y in range(0, H, 16): c.f(X0, y, X1 - X0, 1, "#d9ddda")
    for x in range(X0, X1, 16): c.f(x, 0, 1, H, "#d9ddda")
    c.f(X0, 14, X1 - X0, 10, "#5aa58a"); c.f(X0, 24, X1 - X0, 4, "#f2c14e")                   # house colour stripe
    for i, x in enumerate(range(60, 420, 72)):                                                 # glass drink coolers
        c.r(x, 36, 64, 112, "#9aa3ad"); c.f(x + 4, 40, 56, 104, "#cfe6f0")
        for sy in range(52, 140, 22):
            c.f(x + 4, sy, 56, 2, "#9aa3ad")
            for bx in range(x + 7, x + 58, 8):
                col = ("#e46b5a", "#5c9fd6", "#f2c14e", "#7cc08a", "#f0f0f0")[(bx // 8 + sy + i) % 5]
                c.r(bx, sy - 14, 6, 14, col)
        c.f(x + 30, 40, 2, 104, "#9aa3ad")
        lit.f(x + 4, 40, 56, 104, (210, 240, 255, 90))
    c.r(470, 40, 150, 40, "#f6f1e6"); c.f(476, 46, 64, 28, "#e46b5a"); c.f(548, 50, 64, 4, INK); c.f(548, 60, 48, 4, INK)
    for x in (120, 300, 480, 620):
        c.r(x - 30, 2, 60, 6, "#f6f9f8"); lit.f(x - 60, 0, 120, 14, (235, 250, 255, 70))
    skirting(c, "#9aa3ad")
    save("iwall_mart", c, lit, "Mart wall")


def ramen():
    c, lit = C(), C()
    c.f(X0, 0, X1 - X0, H, "#6b4433")
    for x in range(X0, X1, 12): c.f(x, 0, 1, H, "#5a3729"); c.f(x + 1, 0, 1, H, "#7d5240")
    c.f(X0, 60, X1 - X0, 6, "#3f2a22")
    for i, x in enumerate(range(48, 330, 26)):                                                 # wooden menu tags
        c.r(x, 72, 20, 54, "#e9d6aa"); c.f(x + 8, 78, 4, 30 + (i * 5) % 12, "#3a2c28"); c.f(x + 6, 114, 8, 4, "#c4473c")
    c.f(380, 16, 300, 6, "#3f2a22")                                                            # noren at the kitchen pass
    for i in range(5):
        x = 392 + i * 56
        c.p([(x, 22), (x + 50, 22), (x + 50, 92), (x, 92)], "#3d4d73")
        c.f(x + 18, 40, 14, 14, "#f2ead8")
    for x in (90, 250, 360):
        c.l([(x, 0), (x, 18)], INK)
        c.e(x - 13, 18, 26, 34, "#d9503f"); c.f(x - 13, 33, 26, 2, "#a33a2e"); c.f(x - 5, 52, 10, 4, INK)
        for rr, a in ((40, 45), (26, 80), (14, 130)): lit.d.ellipse((x - rr, 35 - rr, x + rr, 35 + rr), (255, 150, 90, a))
    skirting(c, "#3f2a22")
    save("iwall_ramen", c, lit, "Ramen wall")


def arcade():
    c, lit = C(), C()
    c.f(X0, 0, X1 - X0, H, "#2e2a45")
    for y in range(6, H, 10):
        for x in range(X0 + (y * 3) % 20, X1, 20): c.f(x, y, 2, 2, "#3a3558")
    for y, col in ((30, (255, 92, 200)), (118, (90, 220, 255))):                               # neon strips
        c.f(X0, y, X1 - X0, 3, (*col, 255)); lit.f(X0, y - 6, X1 - X0, 15, (*col, 70)); lit.f(X0, y - 1, X1 - X0, 5, (*col, 140))
    for i, x in enumerate((60, 180, 300, 520)):                                                # original game posters
        bg = ("#f2c14e", "#5c9fd6", "#e46b5a", "#7cc08a")[i]
        c.r(x, 44, 70, 64, bg); c.e(x + 20, 54, 30, 30, "#2e2a45", None); c.f(x + 10, 94, 50, 6, "#f6f1e6")
    c.r(410, 44, 80, 64, "#14121f"); c.f(418, 54, 64, 10, "#ff5cc8"); c.f(426, 72, 48, 8, "#5adcff"); c.f(430, 88, 40, 6, "#f2c14e")
    lit.f(410, 44, 80, 64, (255, 120, 220, 70))
    skirting(c, "#1c1a2b")
    save("iwall_arcade", c, lit, "Arcade wall")


def furniture():
    c, lit = C(), C()
    plaster(c, "#ece4d6"); skirting(c, "#b88b5e")
    window(c, lit, 270, 22, 132, 64, frame="#f6f1e6", curtain="#c9d8c0")
    for x, y, w, h, a, b in ((60, 30, 50, 40, "#e8c9a0", "#c46a4e"), (120, 44, 34, 28, "#b9d3de", "#f6d36b"),
                             (470, 28, 60, 44, "#d4e3c6", "#7a9a5a"), (544, 40, 40, 32, "#f0d5df", "#9c5c7a")):
        frame_pic(c, x, y, w, h, a, b)
    for sx in (60, 470):                                                                       # floating shelves with vases
        c.r(sx, 98, 120, 6, "#a8724e")
        for i, col in enumerate(("#5c9fd6", "#f2f0ea", "#c5714f", "#7cc08a")):
            c.r(sx + 8 + i * 28, 80 - (i % 2) * 6, 14, 18 + (i % 2) * 6, col)
    for x in (200, 470 + 150): pendant(c, lit, x, 0, 10, "#e9d6aa")
    save("iwall_furniture", c, lit, "Showroom wall")


def library():
    c, lit = C(), C()
    plaster(c, "#e6dcc6"); wainscot(c, "#4f6e5c", 92); skirting(c, "#2f4438")
    for x in (40, 236, 432):
        window(c, lit, x + 36, 16, 70, 64, frame="#efe6d2", sky="#9cc0dc")
        c.p([(x + 32, 14), (x + 110, 14), (x + 71, 0)], "#efe6d2")                              # arched top
    c.r(600, 24, 64, 50, "#efe6d2"); c.f(604, 28, 56, 42, "#cfe0c0")                          # framed town map
    c.l([(608, 60), (624, 40), (640, 52), (656, 34)], "#5c9fd6", 2); c.e(628, 44, 6, 6, "#e46b5a", None)
    clock(c, 168, 30); clock(c, 364, 30)
    for x in (140, 336, 532): pendant(c, lit, x, 0, 4, "#4f6e5c", (255, 226, 160))
    save("iwall_library", c, lit, "Library wall")


if __name__ == "__main__":
    for fn in (cafe, mart, ramen, arcade, furniture, library): fn()
    mf = OUT / "world3q.json"
    m = json.load(open(mf))
    m["props"].update(MAN)
    json.dump(m, open(mf, "w"), indent=1)
    print("walls:", ", ".join(MAN))
