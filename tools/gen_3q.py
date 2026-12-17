#!/usr/bin/env python3
"""INAKA three-quarter world art, benchmark v0 (original, procedural).

Outputs assets/world3q/:
  tiles.png        32x32 ground/floor tiles, 8 per row (ids documented in TILES)
  <prop>.png       one sprite per building/prop; origin = bottom-center of the sprite = its feet line (y-sort point)
  <prop>_lit.png   optional additive night-light layer (windows, signs, lamps), same size
  world3q.json     manifest: per prop size, collision footprint (relative to origin), interaction point, license
Signage uses Unifont-JP glyphs rendered into pixels (fictional names only).
"""
import json, os, random, sys
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "world3q")
T = 32
FONT_JP = "/usr/share/fonts/opentype/unifont/unifont_jp.otf"
R = random.Random(7)

def hx(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)
def mul(c, k):
    return (max(0, min(255, int(c[0] * k))), max(0, min(255, int(c[1] * k))), max(0, min(255, int(c[2] * k))), c[3])
def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))

class Canvas:
    def __init__(s, w, h):
        s.im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im); s.w, s.h = w, h
    def rect(s, x0, y0, x1, y1, c, line=None):
        s.d.rectangle([x0, y0, x1, y1], fill=c)
        if line: s.d.rectangle([x0, y0, x1, y1], outline=line)
    def box(s, x0, y0, x1, y1, c, light=1.12, dark=0.78, line=0.55):
        """Filled block with top/left highlight, bottom/right shade and a darker (not black) outline."""
        s.d.rectangle([x0, y0, x1, y1], fill=c)
        s.d.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=mul(c, light))
        s.d.line([(x0 + 1, y0 + 1), (x0 + 1, y1 - 1)], fill=mul(c, light * 0.98))
        s.d.line([(x0 + 1, y1 - 1), (x1 - 1, y1 - 1)], fill=mul(c, dark))
        s.d.line([(x1 - 1, y0 + 1), (x1 - 1, y1 - 1)], fill=mul(c, dark))
        s.d.rectangle([x0, y0, x1, y1], outline=mul(c, line))
    def poly(s, pts, c, line=None):
        s.d.polygon(pts, fill=c, outline=line)
    def line(s, pts, c, w=1):
        s.d.line(pts, fill=c, width=w)
    def ell(s, b, c, line=None):
        s.d.ellipse(b, fill=c, outline=line)
    def px(s, x, y, c):
        if 0 <= x < s.w and 0 <= y < s.h: s.im.putpixel((int(x), int(y)), c)
    def text(s, x, y, t, c, size=16, shadow=None):
        f = ImageFont.truetype(FONT_JP, size)
        if shadow: s.d.text((x + 1, y + 1), t, font=f, fill=shadow)
        s.d.text((x, y), t, font=f, fill=c)
    def text_w(s, t, size=16):
        return int(ImageFont.truetype(FONT_JP, size).getlength(t))
    def save(s, name):
        s.im.save(os.path.join(OUT, name + ".png"))

def window(c, x0, y0, w, h, frame, glass="#2c3550", curtain=None, lit=None, mullion=True):
    c.box(x0 - 2, y0 - 2, x0 + w + 1, y0 + h + 1, hx(frame))
    c.rect(x0, y0, x0 + w - 1, y0 + h - 1, hx(glass))
    for k in range(0, w + h, 6):  # glass sheen
        c.line([(x0 + k, y0), (x0 + k - h, y0 + h)], mul(hx(glass), 1.18)) if k % 18 == 0 else None
    if curtain:
        c.rect(x0, y0, x0 + w // 4, y0 + h - 1, hx(curtain)); c.rect(x0 + w - w // 4, y0, x0 + w - 1, y0 + h - 1, hx(curtain))
    if mullion:
        c.line([(x0 + w // 2, y0), (x0 + w // 2, y0 + h - 1)], hx(frame))
    c.rect(x0 - 3, y0 + h + 1, x0 + w + 2, y0 + h + 3, mul(hx(frame), 1.1))   # sill
    if lit is not None:
        lit.rect(x0, y0, x0 + w - 1, y0 + h - 1, (255, 196, 120, 200))
        lit.rect(x0 - 6, y0 + h + 3, x0 + w + 5, y0 + h + 14, (255, 170, 90, 50))

def siding(c, x0, y0, x1, y1, base, step=6):
    c.rect(x0, y0, x1, y1, base)
    for y in range(y0 + step, y1, step):
        c.line([(x0, y), (x1, y)], mul(base, 0.9))
        c.line([(x0, y + 1), (x1, y + 1)], mul(base, 1.05))

def shadow_band(c, x0, x1, y, h=6, a=70):
    for k in range(h):
        c.line([(x0, y + k), (x1, y + k)], (20, 18, 40, int(a * (1 - k / h))))

# ------------------------------------------------------------------------------------------ tiles
TILES = ["asphalt", "asphalt_crack", "road_line", "crosswalk", "paver_a", "paver_b", "curb_top", "curb_bottom",
         "grass", "grass_flowers", "manhole", "drain", "wood_a", "wood_b", "kitchen_tile", "tatami",
         "gravel", "puddle_paver", "petals_paver", "doorstep"]

def tiles():
    cols = 8; rows = (len(TILES) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * T, rows * T), (0, 0, 0, 0))
    for i, name in enumerate(TILES):
        c = Canvas(T, T); r = random.Random(i * 31)
        asph = hx("#4b4e59")
        def asphalt():
            # fine aggregate grain in three tones, slightly lighter wear band
            c.rect(0, 0, T - 1, T - 1, asph)
            for _ in range(150):
                x, y = r.randrange(T), r.randrange(T)
                c.px(x, y, mul(asph, r.choice([0.86, 0.92, 1.08, 1.14, 1.22])))
            for _ in range(10):
                x, y = r.randrange(T - 1), r.randrange(T)
                c.px(x, y, mul(asph, 0.78)); c.px(x + 1, y, mul(asph, 1.25))
        def paver(base="#bdb5a6", alt="#b0a898"):
            # Japanese interlocking sidewalk bricks: 16x8, rows offset, lit top edge, shaded bottom edge
            grout = hx("#7f776c")
            c.rect(0, 0, T - 1, T - 1, grout)
            for row in range(4):
                y0 = row * 8; off = 0 if row % 2 == 0 else 8
                for bx in range(-1, 3):
                    x0 = bx * 16 + off
                    col = hx(base) if (bx + row) % 3 else hx(alt)
                    col = mul(col, r.choice([0.97, 1.0, 1.03]))
                    xa, xb = max(0, x0 + 1), min(T - 1, x0 + 15)
                    if xb <= xa: continue
                    c.rect(xa, y0 + 1, xb, y0 + 7, col)
                    c.line([(xa, y0 + 1), (xb, y0 + 1)], mul(col, 1.1))
                    c.line([(xa, y0 + 7), (xb, y0 + 7)], mul(col, 0.86))
                    for _ in range(3):
                        c.px(r.randrange(xa, xb + 1), r.randrange(y0 + 2, y0 + 7), mul(col, r.choice([0.9, 1.07])))
        if name in ("asphalt", "asphalt_crack", "road_line", "crosswalk", "manhole", "drain"):
            asphalt()
            if name == "asphalt_crack":
                x, y = 6, 10
                for _ in range(12):
                    c.px(x, y, mul(asph, 0.7)); x += r.choice([1, 1, 2]); y += r.choice([0, 1, -1])
            if name == "road_line": c.rect(4, 14, 27, 17, hx("#e9e4d6"))
            if name == "crosswalk": c.rect(0, 3, T - 1, 13, hx("#e9e4d6")); c.rect(0, 19, T - 1, 29, hx("#e9e4d6"))
            if name == "manhole":
                c.ell([4, 6, 27, 25], hx("#5a5c63"), mul(hx("#5a5c63"), 0.6))
                for k in range(8, 26, 3): c.line([(6, k), (25, k)], hx("#4a4c52"))
            if name == "drain":
                c.rect(4, 10, 27, 21, hx("#2d2f35"))
                for k in range(6, 27, 3): c.line([(k, 11), (k, 20)], hx("#64666e"))
        elif name in ("paver_a", "paver_b", "puddle_paver", "petals_paver", "doorstep"):
            paver() if name != "paver_b" else paver("#c2bcaf", "#b5afa2")
            if name == "puddle_paver":
                c.ell([3, 9, 28, 24], (96, 116, 150, 170)); c.line([(8, 14), (16, 14)], (200, 215, 240, 160))
            if name == "petals_paver":
                for _ in range(9):
                    x, y = r.randrange(2, 30), r.randrange(2, 30); c.px(x, y, hx("#f6c1d2")); c.px(x + 1, y, hx("#ffd9e4"))
            if name == "doorstep": c.box(2, 4, 29, 27, hx("#9c9488"), 1.08, 0.85)
        elif name == "curb_top":      # sidewalk above, road below: visible curb face at the bottom
            paver(); c.rect(0, 20, T - 1, 25, hx("#d2cdc1")); c.rect(0, 26, T - 1, T - 1, hx("#8c877d"))
            c.line([(0, 20), (T, 20)], hx("#e6e1d6"))
            for x in range(0, T, 16): c.line([(x, 20), (x, 31)], hx("#7c776d"))
        elif name == "curb_bottom":   # road above, sidewalk below: only the curb top shows
            paver(); asphalt_strip = (0, 0, T - 1, 3)
            c.rect(*asphalt_strip, asph); c.rect(0, 4, T - 1, 9, hx("#d2cdc1")); c.line([(0, 10), (T, 10)], hx("#8c877d"))
        elif name in ("grass", "grass_flowers"):
            g = hx("#7aa364"); c.rect(0, 0, T - 1, T - 1, g)
            for _ in range(40):          # soft clumps of light and shade
                x, y = r.randrange(T), r.randrange(T)
                for dx in range(-1, 2): c.px(x + dx, y, mul(g, 0.9))
            for _ in range(70):          # blades: dark base, lit tip
                x, y = r.randrange(T), r.randrange(1, T)
                c.px(x, y, mul(g, 0.8)); c.px(x, y - 1, mul(g, 1.16))
            for _ in range(8): c.px(r.randrange(T), r.randrange(T), hx("#a9c97c"))
            if name == "grass_flowers":
                for _ in range(5):
                    x, y = r.randrange(2, 30), r.randrange(2, 30); col = r.choice([hx("#fff6d8"), hx("#f7b6c8"), hx("#ffe17a")])
                    for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)): c.px(x + dx, y + dy, col)
                    c.px(x, y, hx("#f2a33a"))
        elif name in ("wood_a", "wood_b"):
            b = hx("#b88b5e") if name == "wood_a" else hx("#b08257")
            c.rect(0, 0, T - 1, T - 1, b)
            for y in range(0, T, 8):
                c.line([(0, y), (T, y)], mul(b, 0.78)); c.line([(0, y + 1), (T, y + 1)], mul(b, 1.08))
                off = (y * 7 + (0 if name == "wood_a" else 13)) % 29
                c.line([(off, y), (off, y + 7)], mul(b, 0.8))
                for _ in range(3): c.px(r.randrange(T), y + r.randrange(2, 7), mul(b, 0.92))
        elif name == "kitchen_tile":
            c.rect(0, 0, T - 1, T - 1, hx("#c9c2b4"))
            for (x0, y0) in ((0, 0), (16, 0), (0, 16), (16, 16)):
                c.box(x0 + 1, y0 + 1, x0 + 14, y0 + 14, hx("#ece6d8") if (x0 + y0) % 32 == 0 else hx("#dcd5c6"), 1.04, 0.94, 0.9)
        elif name == "tatami":
            b = hx("#c6c48a"); c.rect(0, 0, T - 1, T - 1, b)
            for y in range(1, T, 2): c.line([(0, y), (T, y)], mul(b, 0.95))
            c.rect(0, 0, T - 1, 2, hx("#3c5a46"))
        elif name == "gravel":
            c.rect(0, 0, T - 1, T - 1, hx("#a39b8e"))
            for _ in range(55):          # pebbles: lit top-left, shaded bottom-right
                x, y = r.randrange(T - 1), r.randrange(T - 1)
                col = r.choice([hx("#bdb6a9"), hx("#cfc8bb"), hx("#b3a99a")])
                c.px(x, y, col); c.px(x + 1, y + 1, mul(col, 0.72))
        sheet.paste(c.im, ((i % cols) * T, (i // cols) * T))
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from chunky import chunky
    chunky(sheet).save(os.path.join(OUT, "tiles.png"))   # map grid: 2x2 pixels

# ------------------------------------------------------------------------------------------ props
MAN = {}
def reg(name, c, foot, interact=None, lit=None, label="", occluder=False):
    """foot = (x, y, w, h) collision rect relative to the sprite origin (bottom-center)."""
    c.save(name)
    if lit is not None: lit.save(name + "_lit")
    MAN[name] = {"size": [c.w, c.h], "foot": list(foot), "interact": interact, "lit": lit is not None,
                 "label": label, "occluder": occluder, "license": "original, procedural (tools/gen_3q.py)"}

def roof_flat(c, x0, x1, y, depth, col):
    c.box(x0, y - depth, x1, y, hx(col), 1.05, 0.85)
    c.rect(x0 + 6, y - depth + 6, x1 - 6, y - 6, mul(hx(col), 0.92))   # parapet inset
    c.rect(x0, y + 1, x1, y + 4, mul(hx(col), 0.6))                      # parapet shadow lip

def apartment():
    W, H, ROOF = 480, 248, 40
    c = Canvas(W, H + ROOF + 4); lit = Canvas(W, H + ROOF + 4)
    top = ROOF
    roof_flat(c, 0, W - 1, top, ROOF, "#8f8a94")
    for k in (60, 300): c.box(k, 8, k + 40, 26, hx("#cfd3d8"))   # water tank / AC units on the roof
    siding(c, 0, top + 4, W - 1, H + ROOF, hx("#e8dcc6"))
    c.rect(0, top + 4, W - 1, top + 10, hx("#cbbfa9"))
    floor_y = top + 4 + (H - 4) // 2
    c.box(0, floor_y - 4, W - 1, floor_y + 4, hx("#bfb3a0"))            # floor slab
    for i in range(3):                                                   # upper: balconies
        x = 24 + i * 140
        window(c, x + 14, top + 28, 72, 58, "#6d6a72", curtain=["#f3d7a8", "#b9d6e8", "#e7b8c6"][i], lit=lit if i != 1 else None)
        c.box(x, top + 70, x + 110, top + 76, hx("#b8b2ab"))
        for k in range(x + 2, x + 110, 6): c.line([(k, top + 76), (k, floor_y - 6)], hx("#6f6b70"))
        c.line([(x, top + 76), (x + 110, top + 76)], hx("#5a575c")); c.line([(x, floor_y - 6), (x + 110, floor_y - 6)], hx("#5a575c"))
        c.box(x + 86, floor_y - 30, x + 106, floor_y - 8, hx("#d7d9dc"))  # AC unit
        c.ell([x + 88, floor_y - 27, x + 100, floor_y - 13], hx("#9fa3a8"))
        if i == 0:
            for k in range(3): c.rect(x + 20 + k * 14, top + 80, x + 28 + k * 14, top + 96, hx(["#f2f0ea", "#9fc1de", "#f4c2c9"][k]))  # laundry
    for i in range(3):                                                   # ground: doors 101..103
        x = 40 + i * 140
        c.box(x, floor_y + 28, x + 46, H + ROOF - 1, hx("#7a5a43"))
        c.rect(x + 6, floor_y + 34, x + 40, floor_y + 60, hx("#6a4c38"))
        c.px(x + 38, floor_y + 80, hx("#e8d27a")); c.px(x + 38, floor_y + 81, hx("#e8d27a"))
        c.box(x + 12, floor_y + 12, x + 34, floor_y + 22, hx("#f1ece0"))
        c.text(x + 13, floor_y + 9, "10%d" % (i + 1), hx("#40384a"), 12)
        window(c, x + 64, floor_y + 34, 50, 40, "#6d6a72", curtain="#efe3c8", lit=lit if i != 2 else None)
        c.box(x + 2, floor_y + 18, x + 8, floor_y + 26, hx("#ffe9b0")); lit.ell([x - 6, floor_y + 12, x + 16, floor_y + 32], (255, 210, 140, 120))  # door lamp
    # sign plate + external stairs on the right edge
    c.box(W - 150, top + 14, W - 34, top + 36, hx("#3f4f6e"))
    c.text(W - 144, top + 17, "さくらハイツ", hx("#f7efe2"), 16)
    lit.rect(W - 148, top + 16, W - 36, top + 34, (255, 230, 190, 70))
    for k in range(10):
        y = H + ROOF - 8 - k * 12; x = W - 30 + (0 if k < 10 else 0)
        c.box(W - 30, y - 3, W - 4, y + 1, hx("#8a8f99"))
    c.line([(W - 32, H + ROOF), (W - 32, top + 60)], hx("#5d6270"), 2); c.line([(W - 2, H + ROOF), (W - 2, top + 60)], hx("#5d6270"), 2)
    # mail boxes
    for k in range(3): c.box(10 + k * 9, floor_y + 44, 17 + k * 9, floor_y + 56, hx("#9aa3ad"))
    shadow_band(c, 0, W - 1, H + ROOF - 6, 6, 40)
    reg("apartment", c, (-W // 2, -26, W, 26), None, lit, "Sakura Heights")
    MAN["apartment"]["doors"] = [[-W // 2 + 63 + i * 140, 0] for i in range(3)]

def cafe():
    W, H, ROOF = 336, 210, 34
    c = Canvas(W, H + ROOF + 4); lit = Canvas(W, H + ROOF + 4)
    top = ROOF
    c.poly([(0, top), (14, 0), (W - 15, 0), (W - 1, top)], hx("#5b4636"), hx("#3c2d23"))   # low sloped roof, front visible
    for y in range(4, top, 5): c.line([(14 - y * 14 // top, y), (W - 15 + y * 14 // top, y)], hx("#4c3a2d"))
    c.rect(0, top, W - 1, H + ROOF, hx("#9a6f4d"))
    for x in range(0, W, 12):                                         # vertical boards
        c.line([(x, top), (x, H + ROOF)], hx("#86603f")); c.line([(x + 1, top), (x + 1, H + ROOF)], hx("#a87b57"))
    # awning stripes (teal / cream) with scalloped edge
    ay = top + 62
    for k, x in enumerate(range(10, W - 10, 20)):
        c.poly([(x, ay), (x + 20, ay), (x + 22, ay + 24), (x - 2, ay + 24)], hx("#3f9c94") if k % 2 == 0 else hx("#f1e8d4"))
        c.ell([x - 2, ay + 18, x + 22, ay + 30], hx("#3f9c94") if k % 2 == 0 else hx("#f1e8d4"))
    shadow_band(c, 10, W - 10, ay + 30, 8, 80)
    # big window with warm interior silhouettes
    wx, wy, ww, wh = 24, ay + 40, 190, 84
    c.box(wx - 4, wy - 4, wx + ww + 3, wy + wh + 3, hx("#4a3426"))
    c.rect(wx, wy, wx + ww - 1, wy + wh - 1, hx("#f0c98e"))
    for k in range(3):   # interior: pendant lamps, counter, a seated silhouette
        c.line([(wx + 30 + k * 60, wy), (wx + 30 + k * 60, wy + 16)], hx("#5b4030")); c.ell([wx + 24 + k * 60, wy + 14, wx + 36 + k * 60, wy + 22], hx("#ffe2a6"))
    c.rect(wx, wy + 56, wx + ww - 1, wy + wh - 1, hx("#a46e47"))
    c.ell([wx + 120, wy + 30, wx + 136, wy + 46], hx("#7b5a4a")); c.rect(wx + 116, wy + 44, wx + 140, wy + 60, hx("#7b5a4a"))
    for k in range(0, ww, 47): c.line([(wx + k, wy), (wx + k, wy + wh)], hx("#4a3426"), 2)
    lit.rect(wx, wy, wx + ww - 1, wy + wh - 1, (255, 190, 110, 210)); lit.rect(wx - 10, wy + wh + 4, wx + ww + 10, wy + wh + 30, (255, 170, 90, 60))
    # door
    dx = W - 96
    c.box(dx, ay + 34, dx + 54, H + ROOF - 1, hx("#4a3426")); c.rect(dx + 8, ay + 42, dx + 46, ay + 92, hx("#f0c98e"))
    lit.rect(dx + 8, ay + 42, dx + 46, ay + 92, (255, 190, 110, 190))
    c.px(dx + 47, ay + 110, hx("#e8d27a"))
    # sign board: 喫茶こもれび
    c.box(40, top + 10, W - 40, top + 44, hx("#2e3b36"))
    t = "喫茶 こもれび"; tw = c.text_w(t, 16)
    c.text((W - tw) // 2, top + 18, t, hx("#f6e7c8"), 16, shadow=hx("#18201d"))
    lit.rect(42, top + 12, W - 42, top + 42, (255, 225, 170, 90))
    # hanging cup sign
    c.line([(W - 18, top + 50), (W - 18, top + 58)], hx("#3c2d23")); c.ell([W - 30, top + 58, W - 6, top + 78], hx("#f1e8d4"), hx("#3c2d23"))
    c.text(W - 26, top + 60, "珈", hx("#5b4636"), 16)
    shadow_band(c, 0, W - 1, H + ROOF - 6, 6, 40)
    reg("cafe", c, (-W // 2, -24, W, 24), None, lit, "Café Komorebi")
    MAN["cafe"]["doors"] = [[-W // 2 + dx + 27, 0]]

def danbini():
    W, H, ROOF = 400, 200, 28
    c = Canvas(W, H + ROOF + 4); lit = Canvas(W, H + ROOF + 4)
    top = ROOF
    roof_flat(c, 0, W - 1, top, ROOF, "#d9dade")
    c.rect(0, top + 4, W - 1, H + ROOF, hx("#f4f3ef"))
    c.rect(0, top + 4, W - 1, top + 14, hx("#f08a3c")); c.rect(0, top + 15, W - 1, top + 22, hx("#45a86b")); c.rect(0, top + 23, W - 1, top + 28, hx("#3f78c4"))
    c.box(20, top + 36, 210, top + 70, hx("#ffffff"))
    c.text(30, top + 45, "DAN-BINI", hx("#f08a3c"), 16); c.text(118, top + 45, "ダンビニ", hx("#45a86b"), 16)
    lit.rect(0, top + 4, W - 1, top + 28, (255, 245, 220, 90)); lit.rect(22, top + 38, 208, top + 68, (255, 250, 235, 130))
    # glass front with shelves
    gx, gy, gw, gh = 16, top + 84, 270, H - 90
    c.rect(gx, gy, gx + gw, gy + gh, hx("#dfeaf2"))
    for row in range(3):
        y = gy + 18 + row * 32
        c.rect(gx + 6, y + 18, gx + gw - 6, y + 21, hx("#b8c2cc"))
        for k in range(gx + 10, gx + gw - 10, 7):
            c.rect(k, y + 6 + (k * 7) % 6, k + 4, y + 17, hx(R.choice(["#e86b5f", "#5f9be8", "#f0c34a", "#6cc28a", "#f29bc0", "#ffffff"])))
    for k in range(gx, gx + gw + 1, 90): c.line([(k, gy), (k, gy + gh)], hx("#9aa4ae"), 3)
    c.rect(gx, gy, gx + gw, gy + 2, hx("#9aa4ae"))
    lit.rect(gx, gy, gx + gw, gy + gh, (240, 250, 255, 150)); lit.rect(gx - 10, gy + gh + 2, gx + gw + 10, gy + gh + 26, (220, 240, 255, 70))
    # posters (fictional)
    c.box(gx + 8, gy + 6, gx + 40, gy + 30, hx("#ffd84a")); c.text(gx + 10, gy + 8, "おでん", hx("#c2402e"), 12)
    c.box(gx + 200, gy + 6, gx + 262, gy + 22, hx("#ff8fb1")); c.text(gx + 204, gy + 6, "新発売!", hx("#ffffff"), 12)
    # automatic door
    dx = W - 100
    c.box(dx, gy - 4, dx + 72, H + ROOF - 1, hx("#9aa4ae")); c.rect(dx + 4, gy, dx + 35, H + ROOF - 2, hx("#cfe0ec")); c.rect(dx + 37, gy, dx + 68, H + ROOF - 2, hx("#cfe0ec"))
    lit.rect(dx + 4, gy, dx + 68, H + ROOF - 2, (240, 250, 255, 140))
    c.text(dx + 10, gy - 22, "OPEN 24h", hx("#3f78c4"), 12)
    shadow_band(c, 0, W - 1, H + ROOF - 6, 6, 40)
    reg("danbini", c, (-W // 2, -24, W, 24), None, lit, "Dan-Bini")
    MAN["danbini"]["doors"] = [[-W // 2 + dx + 36, 0]]

def house():
    W, H = 300, 250
    c = Canvas(W, H); lit = Canvas(W, H)
    rt = 86
    c.poly([(-10, rt), (40, 8), (W - 41, 8), (W + 9, rt)], hx("#3f4a6a"))     # tiled roof front slope
    for y in range(12, rt, 7):
        x0 = 40 - (y - 8) * 50 // (rt - 8); x1 = W - 41 + (y - 8) * 50 // (rt - 8)
        c.line([(x0, y), (x1, y)], hx("#323b56"))
        for x in range(x0 + (y % 14), x1, 14): c.px(x, y - 3, hx("#55618a"))
    c.rect(36, 4, W - 37, 10, hx("#2a3248"))
    c.rect(6, rt, W - 7, H - 1, hx("#e9e2d3"))
    for x in range(6, W - 7, 40): c.rect(x, rt, x + 3, H - 1, hx("#7d5d44"))       # timber posts
    c.rect(6, rt, W - 7, rt + 6, hx("#7d5d44"))
    window(c, 30, rt + 30, 74, 52, "#7d5d44", glass="#30384f", curtain="#f2e2c0", lit=lit)
    for k in range(4): c.line([(30, rt + 30 + k * 13), (103, rt + 30 + k * 13)], hx("#7d5d44"))  # lattice
    window(c, W - 110, rt + 30, 74, 52, "#7d5d44", glass="#30384f", lit=None)
    c.box(W // 2 - 26, rt + 40, W // 2 + 26, H - 1, hx("#8a6a4f"))
    for k in range(4): c.line([(W // 2 - 26 + k * 17, rt + 40), (W // 2 - 26 + k * 17, H - 1)], hx("#6e5240"))
    c.box(W // 2 - 40, rt + 20, W // 2 + 40, rt + 30, hx("#5b4636"))                   # small door canopy
    c.box(W // 2 + 32, rt + 46, W // 2 + 46, rt + 58, hx("#f4f0e6")); c.text(W // 2 + 33, rt + 44, "森", hx("#40384a"), 12)
    shadow_band(c, 6, W - 7, H - 6, 6, 40)
    reg("house", c, (-W // 2, -24, W, 24), None, lit, "Mori house")

def vending():
    c = Canvas(44, 92); lit = Canvas(44, 92)
    c.box(1, 2, 42, 91, hx("#d9483b"))
    c.rect(5, 8, 38, 50, hx("#f2f6f8"))
    for row in range(3):
        for k in range(5):
            x, y = 7 + k * 6, 11 + row * 13
            c.rect(x, y, x + 3, y + 8, hx(["#4a8fe0", "#f0c34a", "#6cc28a", "#e86b5f", "#f29bc0"][(k + row) % 5])); c.px(x + 1, y + 1, hx("#ffffff"))
            c.rect(x, y + 10, x + 3, y + 11, hx("#3a3d44"))
    c.box(8, 56, 35, 66, hx("#2d2f35")); c.text(10, 54, "¥120", hx("#9ff08a"), 12)
    c.box(8, 72, 35, 84, hx("#2a2a30"))
    lit.rect(5, 8, 38, 50, (230, 245, 255, 190)); lit.ell([-10, 40, 54, 104], (200, 230, 255, 60))
    reg("vending", c, (-22, -14, 44, 14), [0, 6], lit, "Vending machine")

def pole():
    c = Canvas(40, 300)
    c.box(16, 10, 23, 299, hx("#9b9a96"), 1.1, 0.8)
    for y in range(40, 290, 22): c.line([(17, y), (22, y)], hx("#8a8985"))
    c.box(2, 26, 37, 31, hx("#6e6c68")); c.box(6, 50, 33, 54, hx("#6e6c68"))
    c.box(24, 60, 36, 84, hx("#7b7d80")); c.ell([24, 56, 36, 64], hx("#8f9194"))   # transformer
    for x in (4, 14, 26, 35): c.rect(x, 22, x + 1, 26, hx("#dcdcd2"))
    c.box(14, 170, 25, 200, hx("#f2d23a")); c.line([(14, 176), (25, 176)], hx("#2a2a2a")); c.line([(14, 186), (25, 186)], hx("#2a2a2a"))
    reg("pole", c, (-5, -6, 10, 6), None, None, "", occluder=True)

def lamp():
    c = Canvas(40, 200); lit = Canvas(40, 200)
    c.box(18, 30, 22, 199, hx("#5d6270")); c.line([(20, 30), (34, 22)], hx("#5d6270"), 3)
    c.box(26, 18, 38, 26, hx("#3c404a")); c.rect(28, 26, 36, 28, hx("#fff3c4"))
    lit.ell([12, 20, 52, 60], (255, 230, 170, 160)); lit.poly([(28, 28), (36, 28), (60, 200), (4, 200)], (255, 225, 160, 28))
    reg("lamp", c, (-4, -4, 8, 4), None, lit, "", occluder=True)

def tree():
    W, H = 200, 236
    c = Canvas(W, H)
    c.box(92, 130, 108, H - 1, hx("#6a4a3a")); c.line([(100, 150), (70, 110)], hx("#6a4a3a"), 5); c.line([(102, 140), (136, 104)], hx("#6a4a3a"), 5)
    blobs = [(100, 70, 70), (50, 96, 46), (150, 92, 48), (70, 40, 44), (134, 44, 44), (100, 112, 50)]
    for (x, y, r) in blobs:
        c.ell([x - r, y - r * 0.8, x + r, y + r * 0.8], hx("#e9a6bc"))
    for (x, y, r) in blobs:
        c.ell([x - r + 8, y - r * 0.8 + 6, x + r - 14, y + r * 0.8 - 18], hx("#f6c3d3"))
        c.ell([x - r * 0.4, y - r * 0.6, x + r * 0.1, y - r * 0.2], hx("#ffe0ea"))
    rr = random.Random(3)
    for _ in range(260):
        x, y = rr.randrange(10, W - 10), rr.randrange(4, 150)
        if c.im.getpixel((x, y))[3]: c.px(x, y, rr.choice([hx("#d88aa3"), hx("#ffeef3"), hx("#c97693")]))
    for _ in range(26):
        x, y = rr.randrange(30, W - 30), rr.randrange(H - 20, H); c.px(x, y, hx("#f6c1d2"))
    reg("tree_sakura", c, (-10, -8, 20, 8), [0, 10], None, "Cherry tree", occluder=True)

def bench():
    c = Canvas(96, 44)
    c.box(4, 6, 91, 16, hx("#a2724e")); c.box(4, 20, 91, 28, hx("#b07e58"))
    for x in (10, 82): c.box(x - 3, 28, x + 3, 43, hx("#4a4d57"))
    reg("bench", c, (-46, -10, 92, 10), [0, 4], None, "Bench")

def bikes():
    c = Canvas(110, 56)
    c.box(2, 40, 107, 44, hx("#8a8f99"))
    for k, col in enumerate(["#3f78c4", "#e8e2d4", "#d9483b"]):
        x = 10 + k * 34
        for wx in (x, x + 22): c.ell([wx - 8, 28, wx + 8, 46], None, hx("#2a2a30")); c.ell([wx - 1, 36, wx + 1, 38], hx("#8a8f99"))
        c.line([(x, 37), (x + 10, 26), (x + 22, 37)], hx(col), 2); c.line([(x + 10, 26), (x + 18, 26)], hx(col), 2)
        c.line([(x + 20, 22), (x + 22, 37)], hx(col), 2); c.line([(x + 17, 21), (x + 24, 21)], hx("#2a2a30"), 2)
        c.box(x + 4, 20, x + 12, 24, hx("#3a3a40"))
        if k == 1: c.box(x + 19, 22, x + 29, 30, hx("#c2c6cc"))   # basket
    reg("bikes", c, (-54, -12, 108, 12), None, None, "")

def planter(name="planter"):
    c = Canvas(64, 58)
    c.box(4, 30, 59, 57, hx("#b9a48e"))
    rr = random.Random(len(name))
    for _ in range(18):
        x, y = rr.randrange(10, 54), rr.randrange(8, 34); r = rr.randrange(5, 10)
        c.ell([x - r, y - r, x + r, y + r], rr.choice([hx("#5f8f55"), hx("#6fa060"), hx("#4f7d49")]))
    for _ in range(7):
        x, y = rr.randrange(10, 54), rr.randrange(8, 30); c.px(x, y, hx("#f7b6c8")); c.px(x + 1, y, hx("#ffd2df"))
    reg(name, c, (-30, -12, 60, 12), None, None, "")

def low_wall():
    W = 256; c = Canvas(W, 58)
    for x in range(0, W, 32):
        c.box(x, 20, x + 31, 57, hx("#b7b2a7"), 1.08, 0.82)
        c.line([(x + 2, 38), (x + 30, 38)], hx("#a39e93"))
    c.box(0, 16, W - 1, 22, hx("#cbc6bb"))
    rr = random.Random(9)
    for _ in range(30):
        x = rr.randrange(4, W - 4); r = rr.randrange(5, 11); c.ell([x - r, 16 - r, x + r, 16 + r // 2], rr.choice([hx("#5f8f55"), hx("#6fa060")]))
    reg("low_wall", c, (-W // 2, -14, W, 14), None, None, "")

def mirror():
    c = Canvas(40, 150)
    c.box(18, 40, 22, 149, hx("#f08a3c"))
    c.ell([4, 4, 36, 40], hx("#f08a3c")); c.ell([8, 8, 32, 36], hx("#b9d1e6")); c.line([(12, 14), (18, 10)], hx("#ffffff"))
    reg("mirror", c, (-4, -4, 8, 4), None, None, "", occluder=True)

def bins():
    c = Canvas(76, 48)
    for k, (col, t) in enumerate([("#3f78c4", "缶"), ("#45a86b", "PET"), ("#d9a43a", "燃")]):
        x = 4 + k * 24; c.box(x, 10, x + 20, 47, hx(col)); c.box(x - 1, 6, x + 21, 12, mul(hx(col), 0.85)); c.text(x + 2, 20, t, hx("#ffffff"), 12)
    reg("bins", c, (-38, -10, 76, 10), None, None, "")

def aframe():
    c = Canvas(36, 48)
    c.poly([(4, 47), (12, 2), (24, 2), (32, 47)], hx("#5b4636")); c.rect(9, 8, 27, 38, hx("#2e3b36"))
    c.text(11, 10, "本日", hx("#f6e7c8"), 12); c.line([(12, 30), (24, 30)], hx("#f6c3d3"))
    reg("aframe", c, (-14, -6, 28, 6), None, None, "")

def puddle():
    c = Canvas(96, 30)
    c.ell([0, 4, 95, 27], (90, 108, 146, 150)); c.ell([14, 8, 70, 18], (140, 160, 200, 120))
    c.line([(20, 12), (44, 12)], (230, 236, 255, 170))
    reg("puddle", c, (0, 0, 0, 0), None, None, "")

# ------------------------------------------------------------------------------------------ room 102
def room():
    """Room 102: cutaway back wall + side wall caps as one backdrop; furniture as separate y-sorted props."""
    W, FLOOR_H, WALL = 448, 288, 150
    c = Canvas(W + 32, WALL + FLOOR_H + 24); lit = Canvas(c.w, c.h)
    x0 = 16
    siding(c, x0, 0, x0 + W - 1, WALL, hx("#efe6d6"), 10)
    c.rect(x0, WALL - 14, x0 + W - 1, WALL, hx("#b88b5e"))            # skirting
    window(c, x0 + 150, 24, 120, 74, "#e9e1d0", glass="#5b7bb0", curtain="#f3d7a8", lit=lit)
    c.rect(x0 + 152, 26, x0 + 267, 40, hx("#8fb3df")); c.ell([x0 + 236, 30, x0 + 250, 44], hx("#fff6d2"))
    c.box(x0 + 320, 30, x0 + 380, 72, hx("#f6f1e6")); c.rect(x0 + 326, 36, x0 + 374, 66, hx("#9cc7b2")); c.ell([x0 + 340, 44, x0 + 362, 62], hx("#f2a7c6"))  # poster
    c.ell([x0 + 60, 26, x0 + 92, 58], hx("#f6f1e6"), hx("#8a7f70")); c.line([(x0 + 76, 42), (x0 + 76, 32)], hx("#40384a")); c.line([(x0 + 76, 42), (x0 + 84, 44)], hx("#40384a"))
    c.rect(0, 0, x0 - 1, c.h - 1, hx("#3b3446")); c.rect(x0 + W, 0, c.w - 1, c.h - 1, hx("#3b3446"))  # cut wall caps
    c.rect(0, c.h - 24, c.w - 1, c.h - 1, hx("#3b3446"))
    c.rect(x0 + W // 2 - 40, c.h - 24, x0 + W // 2 + 40, c.h - 1, hx("#9c9488"))   # entrance gap (genkan step)
    reg("room102_back", c, (0, 0, 0, 0), None, lit, "Room 102")

def furniture():
    c = Canvas(136, 84)   # bed: low frame + futon
    c.box(2, 30, 133, 83, hx("#9a7353")); c.box(6, 22, 129, 70, hx("#f4efe6")); c.box(6, 22, 40, 70, hx("#ffffff"))
    c.box(44, 26, 129, 70, hx("#9fbfe0")); c.line([(44, 40), (129, 40)], hx("#8aaed4"))
    reg("bed", c, (-68, -40, 136, 40), [0, 10], None, "Bed")
    c = Canvas(110, 96)   # desk with laptop and lamp
    c.box(2, 40, 107, 52, hx("#b88b5e")); c.box(6, 52, 12, 95, hx("#8a6a4f")); c.box(98, 52, 104, 95, hx("#8a6a4f"))
    c.box(30, 20, 74, 42, hx("#3a3d44")); c.rect(33, 23, 71, 39, hx("#7fb3e6")); c.box(26, 40, 78, 44, hx("#a2a7ae"))
    c.line([(92, 40), (92, 14), (84, 6)], hx("#40384a"), 2); c.ell([76, 2, 90, 12], hx("#f2d23a"))
    reg("desk", c, (-54, -16, 108, 16), [0, 6], None, "Desk")
    c = Canvas(96, 52)    # kotatsu
    c.box(2, 18, 93, 40, hx("#d27a6a")); c.box(10, 10, 85, 22, hx("#c99a6a")); c.ell([40, 6, 56, 14], hx("#f08a3c"))
    reg("kotatsu", c, (-46, -18, 92, 18), [0, 8], None, "Kotatsu")
    c = Canvas(150, 104)  # kitchenette + fridge
    c.box(2, 30, 105, 103, hx("#e9e4da")); c.box(2, 24, 105, 34, hx("#bfc4cb")); c.box(12, 26, 44, 32, hx("#9aa3ad"))
    c.ell([62, 26, 74, 32], hx("#40384a")); c.ell([80, 26, 92, 32], hx("#40384a"))
    for x in (8, 56): c.box(x, 44, x + 42, 96, hx("#d6d0c4"))
    c.box(108, 4, 147, 103, hx("#f4f6f8")); c.line([(108, 40), (147, 40)], hx("#c9cdd2")); c.rect(140, 14, 142, 30, hx("#9aa3ad"))
    reg("kitchen", c, (-75, -24, 150, 24), [-20, 6], None, "Kitchen")
    c = Canvas(64, 120)   # bookshelf
    c.box(2, 2, 61, 119, hx("#8a6a4f"))
    rr = random.Random(5)
    for row in range(4):
        y = 8 + row * 28; c.rect(6, y + 22, 57, y + 25, hx("#6e5240"))
        x = 7
        while x < 54:
            w = rr.randrange(3, 7); c.rect(x, y + 4 + rr.randrange(0, 5), x + w, y + 21, hx(rr.choice(["#d9483b", "#3f78c4", "#f0c34a", "#45a86b", "#f2f0ea", "#7d5aa6"]))); x += w + 1
    reg("bookshelf", c, (-30, -12, 60, 12), [0, 6], None, "Bookshelf")
    c = Canvas(40, 70)    # plant
    c.box(10, 46, 29, 69, hx("#c97b55"))
    for (x, y, r) in ((20, 30, 14), (10, 22, 9), (30, 20, 9), (20, 12, 9)): c.ell([x - r, y - r, x + r, y + r], hx("#5f8f55"))
    reg("plant", c, (-10, -8, 20, 8), None, None, "")
    c = Canvas(160, 70)   # rug (floor decal)
    c.ell([0, 0, 159, 69], hx("#e3b5a5")); c.ell([14, 8, 145, 61], hx("#ecc7b9")); c.ell([40, 20, 120, 50], hx("#e3b5a5"))
    reg("rug", c, (0, 0, 0, 0), None, None, "")

def skyline():
    W, H = 2560, 220
    c = Canvas(W, H); lit = Canvas(W, H)
    rr = random.Random(11)
    x = 0
    while x < W:
        bw = rr.randrange(60, 140); bh = rr.randrange(70, 200)
        col = rr.choice([hx("#8a93ad"), hx("#97a0b8"), hx("#7d87a3")])
        c.rect(x, H - bh, x + bw, H - 1, col)
        for wy in range(H - bh + 10, H - 10, 14):
            for wx in range(x + 6, x + bw - 6, 12):
                if rr.random() < 0.5:
                    c.rect(wx, wy, wx + 4, wy + 6, mul(col, 1.1))
                    if rr.random() < 0.55: lit.rect(wx, wy, wx + 4, wy + 6, (255, 214, 150, 200))
        x += bw + rr.randrange(-10, 10)
    MAN["skyline"] = {"size": [W, H], "foot": [0, 0, 0, 0], "interact": None, "lit": True, "label": "", "occluder": False, "license": "original"}
    c.save("skyline"); lit.save("skyline_lit")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tiles()
    if "--tiles-only" in sys.argv: sys.exit(0)
    for fn in (apartment, cafe, danbini, house, vending, pole, lamp, tree, bench, bikes, planter, low_wall, mirror, bins,
               aframe, puddle, room, furniture, skyline):
        fn()
    with open(os.path.join(OUT, "world3q.json"), "w") as f:
        json.dump({"schema": 1, "tile": T, "tiles": TILES, "tiles_per_row": 8, "props": MAN,
                   "origin": "bottom-center of each sprite = feet line used for y-sorting"}, f, indent=1)
    print("props:", len(MAN))
