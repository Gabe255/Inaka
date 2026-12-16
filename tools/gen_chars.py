#!/usr/bin/env python3
"""INAKA modular character sprites (original, procedural, benchmark v0).

Every layer (body, face, hair, clothes, accessories) is drawn from ONE shared skeleton per frame, so all layers
line up by construction. Layers are drawn in grayscale ramps and tinted at runtime (Sprite2D.modulate), which gives
palette variants without extra textures; a few items add an untinted "detail" sheet for fixed colors.

Sheet: 64x96 frames, 10 columns x 4 rows.
  columns: 0 idle0, 1 idle1 (breath), 2 blink, 3-6 walk0..3, 7 sit, 8-9 interact0..1
  rows:    0 down (front), 1 left, 2 right (= mirrored left), 3 up (back)
  pivot:   (32, 92) = between the feet
Front pass: limbs nearest the camera go in "<id>_f.png" and are drawn after all main layers (see catalog "order").
Run: python3 tools/gen_chars.py  ->  assets/characters/<slot>/<id>.png (+ _f / _d) and catalog.json
"""
import json, math, os
from PIL import Image, ImageDraw

FW, FH, COLS, ROWS = 64, 96, 10, 4
PIV = (32, 92)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "characters")
BASE, FAR, DET, LINE = 222, 178, 150, 70

# ----------------------------------------------------------------------------------------------- skeleton
def skel(d, col):
    """Joint positions for direction d ('down','left','up') and column."""
    kind = "idle" if col <= 2 else "walk" if col <= 6 else "sit" if col == 7 else "act"
    wf = col - 3
    j = {}
    side = d == "left"
    bob = 0
    if kind == "idle": bob = 1 if col == 1 else 0
    if kind == "walk": bob = -1 if wf in (1, 3) else 0
    sit = 8 if kind == "sit" else 0
    up = bob + sit
    if not side:
        j.update(head=(32, 23 + up), neck=(32, 34 + up),
                 shL=(22, 39 + up), shR=(42, 39 + up), elL=(19.5, 50 + up), elR=(44.5, 50 + up),
                 haL=(19.5, 60 + up), haR=(44.5, 60 + up),
                 hiL=(27, 60 + up), hiR=(37, 60 + up), knL=(27, 75), knR=(37, 75), anL=(27, 88), anR=(37, 88))
        j["torso"] = [(21.5, 38 + up), (42.5, 38 + up), (39.5, 54 + up), (40.5, 62 + up), (23.5, 62 + up), (24.5, 54 + up)]
        if kind == "walk":
            lift = {1: "L", 3: "R"}.get(wf)
            if lift:
                j["an" + lift] = (j["an" + lift][0], 85); j["kn" + lift] = (j["kn" + lift][0], 73)
            sw = 2 if wf == 0 else -2 if wf == 2 else 0
            j["haL"] = (19.5, 60 + up - sw); j["haR"] = (44.5, 60 + up + sw)
            j["elL"] = (19.5, 50 + up - sw / 2); j["elR"] = (44.5, 50 + up + sw / 2)
        if kind == "sit":
            j.update(knL=(26, 77), knR=(38, 77), anL=(26, 88), anR=(38, 88), hiL=(27, 70), hiR=(37, 70))
            j["haL"] = (24, 66); j["haR"] = (40, 66); j["elL"] = (20.5, 57); j["elR"] = (43.5, 57)
        if kind == "act":
            r = 0 if col == 8 else 3
            j["elR"] = (43, 46 - r / 2); j["haR"] = (39, 44 - r)
    else:
        # profile facing left; 'n' = near (camera side), 'f' = far
        j.update(head=(31, 23 + up), neck=(32, 34 + up),
                 shN=(32, 39 + up), shF=(33, 39 + up), elN=(32, 50 + up), elF=(33, 50 + up),
                 haN=(32, 60 + up), haF=(33, 60 + up),
                 hiN=(32, 60 + up), hiF=(33, 60 + up), knN=(31, 75), knF=(33, 75), anN=(32, 88), anF=(33, 88))
        j["torso"] = [(26, 38 + up), (38, 38 + up), (37, 54 + up), (38, 62 + up), (26, 62 + up), (27, 54 + up)]
        if kind == "walk":
            fw = {0: (-6, 6), 1: (0, 0), 2: (6, -6), 3: (0, 0)}[wf]
            j["anN"] = (32 + fw[0], 88 if wf != 1 else 85); j["anF"] = (33 + fw[1], 88 if wf != 3 else 85)
            j["knN"] = (31 + fw[0] * 0.55, 75 if wf != 1 else 72); j["knF"] = (33 + fw[1] * 0.55, 75 if wf != 3 else 72)
            j["haN"] = (32 - fw[0] * 0.8, 59 + up); j["haF"] = (33 - fw[1] * 0.8, 59 + up)
            j["elN"] = (32 - fw[0] * 0.35, 50 + up); j["elF"] = (33 - fw[1] * 0.35, 50 + up)
        if kind == "sit":
            j.update(hiN=(34, 70), hiF=(35, 70), knN=(23, 71), knF=(24, 71), anN=(23, 87), anF=(25, 87))
            j["haN"] = (27, 66); j["elN"] = (31, 58); j["haF"] = (28, 66); j["elF"] = (32, 58)
        if kind == "act":
            r = 0 if col == 8 else 3
            j["elN"] = (26, 46); j["haN"] = (19 - r, 45 - r / 2)
    j["kind"] = kind; j["side"] = side; j["dir"] = d; j["col"] = col; j["up"] = up
    return j

# ----------------------------------------------------------------------------------------------- drawing kit
class F:
    """One frame of one layer: gray + alpha canvas with helpers."""
    def __init__(self):
        self.im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
    def cap(self, a, b, r, g=BASE):
        c = (g, g, g, 255)
        self.d.line([a, b], fill=c, width=max(1, int(round(r * 2))))
        for p in (a, b):
            self.d.ellipse([p[0] - r + 0.5, p[1] - r + 0.5, p[0] + r - 0.5, p[1] + r - 0.5], fill=c)
    def poly(self, pts, g=BASE):
        self.d.polygon(pts, fill=(g, g, g, 255))
    def ell(self, box, g=BASE):
        self.d.ellipse(box, fill=(g, g, g, 255))
    def rect(self, box, g=BASE):
        self.d.rectangle(box, fill=(g, g, g, 255))
    def line(self, pts, g=DET, w=1):
        self.d.line(pts, fill=(g, g, g, 255), width=w)
    def px(self, x, y, c):
        if 0 <= x < FW and 0 <= y < FH:
            self.im.putpixel((int(x), int(y)), c)
    def erase_poly(self, pts):
        m = Image.new("L", (FW, FH), 0); ImageDraw.Draw(m).polygon(pts, fill=255)
        a = self.im.getchannel("A"); a.paste(0, mask=m); self.im.putalpha(a)
    def finish(self, shade=True, outline=True):
        """Auto-shade from a top-left light, then a 1px darker rim on the silhouette."""
        im = self.im; w, h = im.size; p = im.load()
        src = im.copy().load()
        def solid(x, y): return 0 <= x < w and 0 <= y < h and src[x, y][3] > 0
        for y in range(h):
            for x in range(w):
                r, g, b, a = src[x, y]
                if a == 0: continue
                v = r
                if shade and v > DET + 5:
                    if not solid(x + 2, y + 1) or not solid(x + 1, y + 2): v = int(v * 0.8)
                    elif not solid(x - 1, y - 1): v = min(255, int(v * 1.08))
                if outline and (not solid(x - 1, y) or not solid(x + 1, y) or not solid(x, y - 1) or not solid(x, y + 1)):
                    v = LINE
                p[x, y] = (v, v, v, a)
        return self

def P(j, k):
    return j[k]

def limbs(j):
    """(name, a, b, near?) for arms and legs in draw order (far first)."""
    if j["side"]:
        return {"arm_far": [("shF", "elF"), ("elF", "haF")], "arm_near": [("shN", "elN"), ("elN", "haN")],
                "leg_far": [("hiF", "knF"), ("knF", "anF")], "leg_near": [("hiN", "knN"), ("knN", "anN")]}
    return {"arm_far": [], "arm_near": [("shL", "elL"), ("elL", "haL"), ("shR", "elR"), ("elR", "haR")],
            "leg_far": [], "leg_near": [("hiL", "knL"), ("knL", "anL"), ("hiR", "knR"), ("knR", "anR")]}

def lerp(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
def inflate(pts, k):
    cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
    return [(cx + (x - cx) * (1 + k / 10.0) , cy + (y - cy) * (1 + k / 14.0)) for x, y in pts]

# ----------------------------------------------------------------------------------------------- items
# each item: fn(j, F main, F front, F detail) -> draws; returns nothing
def body(j, m, f, dt):
    L = limbs(j)
    g_far = FAR
    for a, b in L["leg_far"]: m.cap(P(j, a), P(j, b), 2.6, g_far)
    for a, b in L["leg_near"]: m.cap(P(j, a), P(j, b), 2.8)
    m.poly(j["torso"])
    hx, hy = j["head"]
    m.rect([30, j["neck"][1] - 3, 34, j["neck"][1] + 3])
    if j["side"]:
        m.ell([hx - 8, hy - 10, hx + 9, hy + 10])
        m.px(hx + 5, hy + 1, (BASE, BASE, BASE, 255))   # ear
        m.ell([hx + 3, hy - 1, hx + 6, hy + 3])
    else:
        m.ell([hx - 10, hy - 10, hx + 10, hy + 9])
        m.poly([(hx - 7, hy + 4), (hx + 7, hy + 4), (hx + 3, hy + 10), (hx - 3, hy + 10)])   # jaw
        if j["dir"] == "down":
            m.ell([hx - 12, hy - 1, hx - 9, hy + 4]); m.ell([hx + 9, hy - 1, hx + 12, hy + 4])
    for a, b in L["arm_far"]: f.cap(P(j, a), P(j, b), 2.3, g_far)
    for a, b in L["arm_near"]: f.cap(P(j, a), P(j, b), 2.4)
    for k in (("haN",) if j["side"] else ("haL", "haR")):
        x, y = P(j, k); f.ell([x - 2.5, y - 2, x + 2.5, y + 3])

def face(j, m, f, dt, style="soft"):
    if j["dir"] == "up": return
    hx, hy = j["head"]
    blink = j["col"] == 2
    lash = (40, 30, 40, 255); white = (250, 248, 244, 255); mouth = (150, 80, 85, 255); blush = (240, 150, 150, 120)
    eyes = [hx - 5, hx + 4] if not j["side"] else [hx - 6]
    ey = hy + 3
    for ex in eyes:
        if blink:
            for x in range(3): dt.px(ex + x, ey + 2, lash)
            continue
        for x in range(-1, 4): dt.px(ex + x, ey - 1, lash)          # upper lash, a little wider
        if style == "sharp": dt.px(ex + 3, ey - 2, lash)
        for y in range(0, 4):
            for x in range(0, 3): dt.px(ex + x, ey + y, white)
    if not j["side"]:
        for x in range(2): dt.px(hx - 1 + x, ey + 6, mouth)
        dt.px(hx - 6, ey + 4, blush); dt.px(hx - 5, ey + 4, blush); dt.px(hx + 5, ey + 4, blush); dt.px(hx + 6, ey + 4, blush)
    else:
        dt.px(hx - 7, ey + 7, mouth); dt.px(hx - 8, ey + 3, (200, 160, 150, 255))   # mouth, nose tip
        dt.px(hx - 2, ey + 5, blush)

def eyes(j, m, f, dt):
    """Iris only (tinted)."""
    if j["dir"] == "up" or j["col"] == 2: return
    hx, hy = j["head"]; ey = hy + 3
    for ex in ([hx - 5, hx + 4] if not j["side"] else [hx - 6]):
        for y in range(1, 4):
            for x in range(0, 2 if j["side"] else 2):
                m.px(ex + x + (0 if j["side"] else 1), ey + y, (200, 200, 200, 255) if y < 3 else (120, 120, 120, 255))
        m.px(ex + (0 if j["side"] else 1), ey + 1, (255, 255, 255, 255))

# ---- hair
def hair(style):
    def fn(j, m, f, dt):
        hx, hy = j["head"]; s = j["side"]; d = j["dir"]
        # back mass (behind body)
        if style == "long":        # Hana: very long straight
            if not s: m.poly([(hx - 12, hy - 4), (hx + 12, hy - 4), (hx + 14, hy + 50), (hx - 14, hy + 50)])
            else: m.poly([(hx - 2, hy - 8), (hx + 11, hy - 4), (hx + 12, hy + 50), (hx + 1, hy + 48)])
        elif style == "wavy":      # Fumi: long wavy
            pts = [(hx - 12, hy - 4), (hx + 12, hy - 4)] + [(hx + 13 + (2 if k % 2 else 0), hy + 6 * k) for k in range(1, 7)] + \
                  [(hx - 13 - (2 if k % 2 else 0), hy + 6 * k) for k in range(6, 0, -1)]
            if s: pts = [(hx - 1, hy - 8), (hx + 11, hy - 4)] + [(hx + 12 + (2 if k % 2 else 0), hy + 6 * k) for k in range(1, 7)] + [(hx + 2, hy + 34)]
            m.poly(pts)
        elif style == "bob":
            if not s: m.poly([(hx - 12, hy - 4), (hx + 12, hy - 4), (hx + 12, hy + 9), (hx - 12, hy + 9)])
            else: m.poly([(hx - 3, hy - 8), (hx + 10, hy - 6), (hx + 11, hy + 9), (hx + 1, hy + 10)])
        # top cap (in front of the face)
        if d == "up":
            m2 = f  # whole head from behind: drawn as front so it covers the head
            if style in ("long", "wavy"): m2.ell([hx - 12, hy - 13, hx + 12, hy + 10])
            elif style == "bob": m2.ell([hx - 12, hy - 13, hx + 12, hy + 10]); m2.rect([hx - 12, hy, hx + 12, hy + 9])
            elif style == "spiky":
                m2.ell([hx - 11, hy - 11, hx + 11, hy + 8])
                for k in range(-2, 3): m2.poly([(hx + k * 5 - 3, hy - 8), (hx + k * 5 + 3, hy - 8), (hx + k * 6, hy - 17)])
            else: m2.ell([hx - 11, hy - 12, hx + 11, hy + 8]); m2.poly([(hx - 10, hy), (hx + 10, hy), (hx + 7, hy + 10), (hx - 7, hy + 10)])
            m2.line([(hx, hy - 10), (hx, hy + 6)], DET)
            return
        if not s:
            if style == "spiky":   # Daichi
                f.ell([hx - 11, hy - 12, hx + 11, hy - 1])
                for k in range(-3, 4): f.poly([(hx + k * 4 - 3, hy - 9), (hx + k * 4 + 3, hy - 9), (hx + k * 5, hy - 19 + abs(k))])
                for k in range(-2, 3): f.poly([(hx + k * 4 - 2, hy - 3), (hx + k * 4 + 2, hy - 3), (hx + k * 4 + 1, hy + 3)])
            else:
                f.ell([hx - 11, hy - 12, hx + 11, hy - 1])
                if style in ("bob",):          # straight bangs + side panels
                    f.rect([hx - 9, hy - 6, hx + 9, hy - 1]); f.rect([hx - 12, hy - 4, hx - 9, hy + 9]); f.rect([hx + 9, hy - 4, hx + 12, hy + 9])
                elif style in ("long", "wavy"):
                    f.poly([(hx - 9, hy - 6), (hx + 9, hy - 6), (hx + 6, hy + 1), (hx - 6, hy - 1)])
                    f.rect([hx - 12, hy - 4, hx - 9, hy + 16]); f.rect([hx + 9, hy - 4, hx + 12, hy + 16])
                elif style == "messy":         # protagonist / Ren
                    for k in range(-2, 3): f.poly([(hx + k * 4 - 3, hy - 7), (hx + k * 4 + 3, hy - 7), (hx + k * 4 + (1 if k % 2 else -1), hy + 1)])
                    f.poly([(hx - 12, hy - 5), (hx - 9, hy - 6), (hx - 10, hy + 5)]); f.poly([(hx + 12, hy - 5), (hx + 9, hy - 6), (hx + 10, hy + 5)])
                    f.poly([(hx - 2, hy - 13), (hx + 3, hy - 12), (hx + 1, hy - 16)])
                elif style == "medium":        # Ren: messy, longer at the sides
                    for k in range(-2, 3): f.poly([(hx + k * 4 - 3, hy - 7), (hx + k * 4 + 3, hy - 7), (hx + k * 4, hy + 2)])
                    f.rect([hx - 12, hy - 5, hx - 9, hy + 8]); f.rect([hx + 9, hy - 5, hx + 12, hy + 8])
                f.line([(hx - 5, hy - 10), (hx - 2, hy - 5)], DET); f.line([(hx + 4, hy - 10), (hx + 2, hy - 6)], DET)
        else:
            if style == "spiky":
                f.ell([hx - 9, hy - 12, hx + 10, hy + 1])
                for k in range(0, 5): f.poly([(hx - 4 + k * 4, hy - 9), (hx + 2 + k * 4, hy - 9), (hx + 3 + k * 5, hy - 18 + k)])
                f.poly([(hx - 10, hy - 7), (hx - 5, hy - 8), (hx - 14, hy - 4)])
            else:
                f.ell([hx - 9, hy - 12, hx + 10, hy + 2]); f.rect([hx + 1, hy - 8, hx + 10, hy + 6])
                f.poly([(hx - 10, hy - 7), (hx - 3, hy - 9), (hx - 9, hy + (1 if style in ("bob", "long") else -2))])
                if style == "bob": f.rect([hx + 1, hy - 4, hx + 11, hy + 9])
                if style == "medium": f.rect([hx + 2, hy - 4, hx + 11, hy + 8])
            f.line([(hx - 2, hy - 10), (hx + 5, hy - 4)], DET)
            f.erase_poly([(hx - 11, hy - 1), (hx + 1, hy - 3), (hx + 1, hy + 12), (hx - 11, hy + 12)])
            f.erase_poly([(hx + 3, hy - 1), (hx + 7, hy - 1), (hx + 7, hy + 3), (hx + 3, hy + 3)]) if style in ("messy", "spiky") else None
    return fn

# ---- clothes
def torso_cover(j, m, down=0, inflate_k=1, g=BASE):
    t = inflate(j["torso"], inflate_k)
    if down:
        t = t[:3] + [(t[3][0] + 1, t[3][1] + down), (t[4][0] - 1, t[4][1] + down)] + t[5:]
    m.poly(t, g)
    return t

def sleeves(j, f, length=1.0, r=3.4):
    L = limbs(j)
    for group, g in (("arm_far", FAR), ("arm_near", BASE)):
        segs = L[group]
        for i in range(0, len(segs), 2):
            (a, b), (c, e) = segs[i], segs[i + 1]
            sh, el, ha = P(j, a), P(j, b), P(j, e)
            if length <= 0.5:
                f.cap(sh, lerp(sh, el, length * 2), r, g)
            else:
                f.cap(sh, el, r, g); f.cap(el, lerp(el, ha, (length - 0.5) * 2 * 0.85), r, g)

def legs_cover(j, m, r=3.6, to=1.0, g_near=BASE):
    L = limbs(j)
    for group, g in (("leg_far", FAR), ("leg_near", g_near)):
        segs = L[group]
        for i in range(0, len(segs), 2):
            (a, b), (c, e) = segs[i], segs[i + 1]
            hi, kn, an = P(j, a), P(j, b), P(j, e)
            m.cap(hi, kn, r, g); m.cap(kn, lerp(kn, an, to), r - 0.3, g)
    t = j["torso"]
    m.poly([(t[5][0] - 0.5, t[5][1] + 2), (t[2][0] + 0.5, t[2][1] + 2), (t[3][0] + 0.5, t[3][1] + 3), (t[4][0] - 0.5, t[4][1] + 3)])

def tee(j, m, f, dt):
    t = torso_cover(j, m, down=2)
    sleeves(j, f, 0.42, 3.6)
    if not j["side"] and j["dir"] == "down":
        x = j["neck"][0]; y = t[0][1]
        m.line([(x - 3, y), (x, y + 2), (x + 3, y)], DET)

def longsleeve(neck="crew", hood=False, knit=False):
    def fn(j, m, f, dt):
        t = torso_cover(j, m, down=4)
        sleeves(j, f, 1.0, 3.5)
        x = j["neck"][0]; y = t[0][1]
        if j["dir"] == "down":
            if neck == "collar": m.poly([(x - 5, y - 1), (x, y + 4), (x + 5, y - 1)], 245); m.line([(x, y + 4), (x, t[3][1])], DET)
            else: m.line([(x - 3, y), (x, y + 2), (x + 3, y)], DET)
        if knit:
            for yy in range(int(y) + 6, int(t[3][1]) + 3, 3): m.line([(t[5][0] + 1, yy), (t[2][0] - 1, yy)], 196)
        if hood and j["dir"] in ("down", "left"):
            m.ell([x - 8, y - 4, x + 8, y + 3], 205)
        if hood and j["dir"] == "up":
            f.poly([(x - 8, y - 3), (x + 8, y - 3), (x + 6, y + 9), (x - 6, y + 9)], 205)
    return fn

def crop_hoodie(j, m, f, dt):
    t = torso_cover(j, m, down=-4)
    sleeves(j, f, 1.0, 3.7)
    x = j["neck"][0]; y = t[0][1]
    if j["dir"] == "down":
        m.line([(x - 2, y + 2), (x - 2, y + 9)], DET); m.line([(x + 2, y + 2), (x + 2, y + 9)], DET)
    if j["dir"] == "up": f.poly([(x - 8, y - 3), (x + 8, y - 3), (x + 6, y + 9), (x - 6, y + 9)], 205)

def jacket(length=4, open_front=True, coat=False, cardigan=False):
    def fn(j, m, f, dt):
        t = torso_cover(j, m, down=length, inflate_k=2)
        if coat or cardigan:
            hi = max(j["torso"][3][1], j["torso"][4][1])
            bot = hi + (20 if coat else 16)
            x0 = t[4][0] - (2 if not j["side"] else 1); x1 = t[3][0] + (2 if not j["side"] else 1)
            m.poly([(t[4][0], hi - 2), (t[3][0], hi - 2), (x1 + 3, bot), (x0 - 3, bot)])
        sleeves(j, f, 1.0, 4.0)
        x = j["neck"][0]; y = t[0][1]
        if j["dir"] == "down":
            bot = int(t[3][1]) + (20 if coat else 16 if cardigan else 0)
            if open_front:   # show what's underneath down the middle
                m.erase_poly([(x - 2, y + 1), (x + 2, y + 1), (x + 3, bot), (x - 3, bot)])
                m.line([(x - 3, y + 1), (x - 4, bot)], DET); m.line([(x + 3, y + 1), (x + 4, bot)], DET)
            else:
                m.line([(x, y + 2), (x, bot)], DET)
            m.poly([(x - 6, y - 1), (x - 2, y + 4), (x - 1, y - 1)], 240); m.poly([(x + 6, y - 1), (x + 2, y + 4), (x + 1, y - 1)], 240)
            if not coat and not cardigan:
                m.line([(t[5][0] + 2, t[3][1] - 4), (t[5][0] + 5, t[3][1] - 4)], DET)
    return fn

def pinafore(j, m, f, dt):
    """Black pinafore dress: bib + skirt to the knee (worn over a blouse)."""
    t = j["torso"]; x = j["neck"][0]
    hi = max(t[3][1], t[4][1])
    if j["dir"] == "down":
        m.poly([(x - 6, t[0][1] + 6), (x + 6, t[0][1] + 6), (t[2][0] + 1, t[2][1]), (t[5][0] - 1, t[5][1])])
        m.line([(x - 6, t[0][1] + 6), (t[0][0] + 3, t[0][1])], BASE, 2); m.line([(x + 6, t[0][1] + 6), (t[1][0] - 3, t[1][1])], BASE, 2)
    elif j["dir"] == "up":
        m.poly([(t[5][0], t[5][1] - 2), (t[2][0], t[2][1] - 2), (t[3][0], t[3][1]), (t[4][0], t[4][1])])
    else:
        m.poly([(t[0][0] + 1, t[0][1] + 7), (t[1][0] - 2, t[0][1] + 7), (t[2][0], t[2][1]), (t[5][0], t[5][1])])
    m.poly([(t[5][0] - 1, t[5][1]), (t[2][0] + 1, t[2][1]), (t[3][0] + 5, hi + 15), (t[4][0] - 5, hi + 15)])
    for k in (-4, 0, 4): m.line([(x + k, hi), (x + k * 1.5, hi + 14)], DET)

def pants(r=3.6, baggy=False, cargo=False):
    def fn(j, m, f, dt):
        legs_cover(j, m, r + (0.9 if baggy else 0))
        if cargo:
            for k in (("knL", "hiL"), ("knR", "hiR")) if not j["side"] else (("knN", "hiN"),):
                a, b = P(j, k[0]), P(j, k[1]); c = lerp(b, a, 0.55)
                m.rect([c[0] - 2, c[1] - 2, c[0] + 2, c[1] + 2], 200)
    return fn

def skirt(length=14, pleats=True, long_=False):
    def fn(j, m, f, dt):
        t = j["torso"]; hi = max(t[3][1], t[4][1])
        if j["kind"] == "sit" and not j["side"]: length2 = length - 4
        else: length2 = length
        bot = hi + length2 + (14 if long_ else 0)
        flare = 4 if not j["side"] else 3
        m.poly([(t[5][0] - 0.5, t[5][1] + 1), (t[2][0] + 0.5, t[2][1] + 1), (t[3][0] + flare, bot), (t[4][0] - flare, bot)])
        if pleats:
            x = j["neck"][0]
            for k in (-6, -2, 2, 6): m.line([(x + k * 0.7, t[2][1] + 3), (x + k, bot - 1)], DET)
    return fn

def shoes(kind="sneaker"):
    def fn(j, m, f, dt):
        feet = [("anF", FAR), ("anN", BASE)] if j["side"] else [("anL", BASE), ("anR", BASE)]
        for k, g in feet:
            x, y = P(j, k)
            if j["side"]:
                m.poly([(x - 6, y + 1), (x + 3, y - 2), (x + 3, y + 4), (x - 6, y + 4)], g)
                if kind == "sneaker": m.line([(x - 6, y + 4), (x + 3, y + 4)], 250)
            elif j["dir"] == "up":
                m.rect([x - 3, y - 1, x + 3, y + 4], g)
            else:
                m.ell([x - 3.5, y - 1, x + 3.5, y + 5], g)
                if kind == "sneaker": m.line([(x - 3, y + 4), (x + 3, y + 4)], 250)
            if kind == "boot":
                m.rect([x - 3, y - 6, x + 3, y + 1] if not j["side"] else [x - 2, y - 6, x + 3, y + 1], g)
    return fn

# ---- accessories
def headphones(j, m, f, dt):
    hx, hy = j["head"]
    if j["side"]:
        f.line([(hx - 4, hy - 12), (hx + 2, hy - 13), (hx + 5, hy - 9)], BASE, 2)
        f.ell([hx + 1, hy - 4, hx + 8, hy + 5])
        dt.px(hx + 4, hy, (240, 200, 60, 255)); dt.px(hx + 5, hy, (240, 200, 60, 255)); dt.px(hx + 4, hy + 1, (240, 200, 60, 255))
    else:
        f.d.arc([hx - 12, hy - 15, hx + 12, hy + 6], 180, 360, fill=(BASE, BASE, BASE, 255), width=2)
        for sx in (-1, 1):
            f.ell([hx + sx * 11 - 3, hy - 3, hx + sx * 11 + 3, hy + 6])
            if j["dir"] == "down":
                dt.px(hx + sx * 11, hy + 1, (240, 200, 60, 255)); dt.px(hx + sx * 11, hy + 2, (240, 200, 60, 255))

def beret(j, m, f, dt):
    hx, hy = j["head"]
    if j["side"]: f.ell([hx - 7, hy - 16, hx + 12, hy - 7]); f.px(hx + 2, hy - 17, (BASE, BASE, BASE, 255))
    else: f.ell([hx - 11, hy - 17, hx + 9, hy - 8]); f.px(hx - 1, hy - 18, (BASE, BASE, BASE, 255))

def bows(j, m, f, dt):
    hx, hy = j["head"]
    pts = [(hx - 9, hy - 7)] if j["side"] else [(hx - 10, hy - 6), (hx + 10, hy - 6)]
    if j["dir"] == "up": pts = [(hx - 10, hy - 4), (hx + 10, hy - 4)]
    for x, y in pts:
        f.poly([(x - 3, y - 2), (x, y), (x - 3, y + 2)]); f.poly([(x + 3, y - 2), (x, y), (x + 3, y + 2)])

def heart_clip(j, m, f, dt):
    if j["dir"] == "up": return
    hx, hy = j["head"]
    x, y = (hx + 7, hy - 6) if not j["side"] else (hx - 3, hy - 9)
    for dx, dy in ((0, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (2, 1), (3, 1), (0, 2), (1, 2), (2, 2), (1, 3)):
        dt.px(x + dx - 1, y + dy, (255, 120, 170, 255))

def headband(j, m, f, dt):
    hx, hy = j["head"]
    if j["side"]: f.line([(hx - 9, hy - 6), (hx + 10, hy - 8)], BASE, 3)
    else: f.line([(hx - 11, hy - 6), (hx + 11, hy - 6)], BASE, 3)
    if j["dir"] == "down": dt.px(hx, hy - 6, (60, 200, 220, 255)); dt.px(hx + 1, hy - 6, (60, 200, 220, 255))

def glasses(tinted=False):
    def fn(j, m, f, dt):
        if j["dir"] == "up": return
        hx, hy = j["head"]; ey = hy + 3
        frame = (30, 28, 30, 255); lens = (250, 210, 60, 110) if tinted else (210, 230, 255, 70)
        boxes = [(hx - 7, ey - 2), (hx + 2, ey - 2)] if not j["side"] else [(hx - 8, ey - 2)]
        for bx, by in boxes:
            for x in range(6):
                dt.px(bx + x, by, frame); dt.px(bx + x, by + 5, frame)
            for y in range(6):
                dt.px(bx, by + y, frame); dt.px(bx + 5, by + y, frame)
            for y in range(1, 5):
                for x in range(1, 5): dt.px(bx + x, by + y, lens)
        if not j["side"]:
            dt.px(hx - 1, ey, frame); dt.px(hx + 1, ey, frame)
        else:
            for x in range(-2, 6): dt.px(hx + x, ey - 1, frame)
    return fn

def scarf(long_=True):
    def fn(j, m, f, dt):
        x, y = j["neck"]
        if j["side"]:
            f.ell([x - 7, y - 2, x + 7, y + 5])
            if long_: f.poly([(x + 2, y + 2), (x + 7, y + 2), (x + 9, y + 26), (x + 4, y + 26)])
        else:
            f.ell([x - 8, y - 2, x + 8, y + 5])
            if long_ and j["dir"] == "down":
                f.poly([(x + 1, y + 2), (x + 6, y + 2), (x + 5, y + 30), (x, y + 30)])
                for k in range(3): f.line([(x + 1 + k * 2, y + 30), (x + 1 + k * 2, y + 32)], BASE)
            if long_ and j["dir"] == "up":
                f.poly([(x - 4, y + 2), (x + 1, y + 2), (x, y + 24), (x - 5, y + 24)])
    return fn

def backpack(j, m, f, dt):
    t = j["torso"]; x = j["neck"][0]
    if j["dir"] == "up":
        f.rect([x - 9, t[0][1] + 3, x + 9, t[0][1] + 22]); f.rect([x - 6, t[0][1] + 12, x + 6, t[0][1] + 19], 200)
    elif j["side"]:
        m.rect([t[1][0] - 1, t[0][1] + 3, t[1][0] + 6, t[0][1] + 21])
        f.line([(t[1][0] - 1, t[0][1] + 1), (t[0][0] + 6, t[0][1] + 12)], 120, 2)
    else:
        f.line([(x - 7, t[0][1]), (x - 7, t[0][1] + 13)], 120, 2); f.line([(x + 7, t[0][1]), (x + 7, t[0][1] + 13)], 120, 2)
        m.rect([x - 9, t[0][1] - 1, x + 9, t[0][1] + 3])

def bag_side(kind="tote"):
    def fn(j, m, f, dt):
        t = j["torso"]
        if j["side"]:
            hx, hy = P(j, "haN")
            target = f
        else:
            hx, hy = P(j, "haR")
            target = f
        if kind == "tote":
            target.line([(hx, hy - 12), (hx + 2, hy)], 160, 1)
            target.rect([hx - 3, hy - 2, hx + 7, hy + 11])
        else:   # satchel across the body
            target.line([(t[0][0] + 3, t[0][1]), (t[3][0], t[3][1] - 2)], 150, 2)
            target.rect([t[3][0] - 3, t[3][1] - 4, t[3][0] + 5, t[3][1] + 4])
    return fn

def apron(j, m, f, dt):
    t = j["torso"]; x = j["neck"][0]
    if j["dir"] == "up":
        m.line([(t[5][0], t[5][1] + 2), (t[2][0], t[2][1] + 2)], BASE, 2); return
    hi = max(t[3][1], t[4][1])
    if j["side"]:
        m.poly([(t[0][0] - 1, t[0][1] + 6), (t[0][0] + 3, t[0][1] + 6), (t[4][0] + 1, hi + 12), (t[4][0] - 3, hi + 12)])
    else:
        m.poly([(x - 5, t[0][1] + 5), (x + 5, t[0][1] + 5), (x + 9, hi + 12), (x - 9, hi + 12)])
        m.line([(t[5][0], t[5][1] + 1), (t[2][0], t[2][1] + 1)], BASE, 2)

def can_coffee(j, m, f, dt):
    hx, hy = P(j, "haN" if j["side"] else "haL")
    if j["dir"] == "up": return
    for y in range(-4, 2):
        for x in range(-1, 3):
            dt.px(hx + x, hy + y, (180, 120, 80, 255) if -3 < y < 1 else (200, 200, 205, 255))

def cat_keychain(j, m, f, dt):
    if j["dir"] == "up": return
    hx, hy = P(j, "haN" if j["side"] else "haR")
    w = (250, 250, 250, 255); k = (40, 40, 40, 255)
    for dx, dy in ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, -1), (2, -1)): dt.px(hx + dx, hy + 4 + dy, w)
    dt.px(hx, hy + 4, k); dt.px(hx + 2, hy + 4, k)

def guitar_case(j, m, f, dt):
    t = j["torso"]
    if j["dir"] == "up":
        f.poly([(t[0][0] + 6, t[0][1] - 6), (t[0][0] + 12, t[0][1] - 6), (t[3][0] + 2, t[3][1] + 14), (t[3][0] - 8, t[3][1] + 14)])
    elif j["side"]:
        m.poly([(t[1][0], t[0][1] - 8), (t[1][0] + 6, t[0][1] - 8), (t[1][0] + 8, t[3][1] + 12), (t[1][0] - 1, t[3][1] + 12)])
    else:
        m.poly([(t[1][0] - 2, t[0][1] - 9), (t[1][0] + 3, t[0][1] - 9), (t[1][0] + 4, t[3][1] + 10), (t[1][0] - 4, t[3][1] + 10)])

def piercings(j, m, f, dt):
    if j["dir"] != "down": return
    hx, hy = j["head"]
    for x in (hx - 11, hx + 11): dt.px(x, hy + 4, (220, 220, 230, 255))

# ----------------------------------------------------------------------------------------------- catalog
# id: (slot, fn, label, default tint, palettes)
SKIN = ["#f6dcc6", "#eec7a6", "#d9a47e", "#b67b58", "#8a5a3e", "#5e3c2b"]
HAIRC = ["#1d1b22", "#3b2f2a", "#6b4a33", "#c49a62", "#e9e3da", "#c8ccd6", "#f2a7c6", "#2a3566", "#a04040"]
CLOTH = ["#f4f2ee", "#2a2a30", "#5a6f8a", "#9fb7d6", "#e8dcc2", "#d0563a", "#f2b632", "#6f7a4c", "#7d5aa6", "#9a9aa4", "#463024", "#6c8f6a"]
EYEC = ["#3a2a22", "#4a6fa8", "#7a4fa8", "#3f7a52", "#7a5a2a"]
ITEMS = {
    "body_a": ("body", body, "Body", "#eec7a6", SKIN),
    "face_soft": ("face", lambda j, m, f, dt: face(j, m, f, dt, "soft"), "Soft eyes", "#ffffff", []),
    "face_sharp": ("face", lambda j, m, f, dt: face(j, m, f, dt, "sharp"), "Sharp eyes", "#ffffff", []),
    "eyes_iris": ("eyes", eyes, "Eye color", "#3a2a22", EYEC),
    "hair_messy": ("hair", hair("messy"), "Messy short", "#1d1b22", HAIRC),
    "hair_bob": ("hair", hair("bob"), "Bob with bangs", "#c8ccd6", HAIRC),
    "hair_long": ("hair", hair("long"), "Very long", "#f2a7c6", HAIRC),
    "hair_spiky": ("hair", hair("spiky"), "Spiky", "#e9e3da", HAIRC),
    "hair_wavy": ("hair", hair("wavy"), "Long wavy", "#d6d6dc", HAIRC),
    "hair_medium": ("hair", hair("medium"), "Messy medium", "#2a3566", HAIRC),
    "top_tee": ("top", tee, "T-shirt", "#f4f2ee", CLOTH),
    "top_blouse": ("top", longsleeve("collar"), "Blouse", "#f4f2ee", CLOTH),
    "top_sweater": ("top", longsleeve(knit=True), "Knit sweater", "#e8dcc2", CLOTH),
    "top_hoodie": ("top", longsleeve(hood=True), "Hoodie", "#f2b632", CLOTH),
    "top_crop_hoodie": ("top", crop_hoodie, "Cropped hoodie", "#9a9aa4", CLOTH),
    "top_longsleeve": ("top", longsleeve(), "Long-sleeve top", "#7d5aa6", CLOTH),
    "outer_zip_hoodie": ("outer", jacket(4, True), "Zip hoodie (open)", "#2a2a30", CLOTH),
    "outer_jacket": ("outer", jacket(2, True), "Jacket", "#d0563a", CLOTH),
    "outer_coat": ("outer", jacket(4, True, coat=True), "Long coat", "#9fb7d6", CLOTH),
    "outer_cardigan": ("outer", jacket(4, True, cardigan=True), "Long cardigan", "#efe2c8", CLOTH),
    "outer_pinafore": ("outer", pinafore, "Pinafore dress", "#2a2a30", CLOTH),
    "bottom_cargo": ("bottom", pants(cargo=True), "Cargo pants", "#6f7a4c", CLOTH),
    "bottom_slim": ("bottom", pants(3.3), "Slim pants", "#2a3044", CLOTH),
    "bottom_baggy": ("bottom", pants(baggy=True), "Baggy pants", "#2a2a30", CLOTH),
    "bottom_pleated": ("bottom", skirt(14), "Pleated skirt", "#2a2a36", CLOTH),
    "bottom_long_skirt": ("bottom", skirt(12, pleats=False, long_=True), "Long skirt", "#6c8f6a", CLOTH),
    "shoes_sneakers": ("shoes", shoes("sneaker"), "Sneakers", "#e8e8ec", CLOTH),
    "shoes_boots": ("shoes", shoes("boot"), "Boots", "#463024", CLOTH),
    "shoes_loafers": ("shoes", shoes("loafer"), "Loafers", "#3a2a22", CLOTH),
    "head_headphones": ("head", headphones, "Headphones", "#26262c", CLOTH),
    "head_beret": ("head", beret, "Beret", "#7a4e32", CLOTH),
    "head_bows": ("head", bows, "Bow clips", "#1d1b22", CLOTH),
    "head_headband": ("head", headband, "Headband", "#f4f2ee", CLOTH),
    "clip_heart": ("clip", heart_clip, "Heart clip", "#ffffff", []),
    "face_glasses_round": ("face_acc", glasses(False), "Round glasses", "#ffffff", []),
    "face_glasses_tinted": ("face_acc", glasses(True), "Tinted glasses", "#ffffff", []),
    "ear_piercings": ("ears", piercings, "Piercings", "#ffffff", []),
    "neck_scarf": ("neck", scarf(True), "Long scarf", "#bcd8ec", CLOTH),
    "back_backpack": ("back_item", backpack, "Backpack", "#3a3a44", CLOTH),
    "back_guitar": ("back_item", guitar_case, "Guitar case", "#26262c", CLOTH),
    "bag_tote": ("bag", bag_side("tote"), "Tote bag", "#e8dcc2", CLOTH),
    "bag_satchel": ("bag", bag_side("satchel"), "Satchel", "#7a4e32", CLOTH),
    "apron_work": ("apron", apron, "Work apron", "#2a3566", CLOTH),
    "hand_can": ("hand", can_coffee, "Canned coffee", "#ffffff", []),
    "hand_keychain": ("hand", cat_keychain, "Cat keychain", "#ffffff", []),
}

ORDER = {
    "down": ["back_item", "hair_back", "body", "face", "eyes", "shoes", "bottom", "top", "outer", "apron", "neck",
             "body_f", "top_f", "outer_f", "back_item_f", "bag", "hand", "hair_front", "ears", "head", "clip", "face_acc"],
    "side": ["back_item", "hair_back", "body", "face", "eyes", "shoes", "bottom", "top", "outer", "apron", "neck",
             "body_f", "top_f", "outer_f", "back_item_f", "bag", "hand", "hair_front", "ears", "head", "clip", "face_acc"],
    "up": ["body", "shoes", "bottom", "top", "outer", "apron", "body_f", "top_f", "outer_f", "bag", "hand",
           "hair_back", "neck", "back_item", "back_item_f", "hair_front", "ears", "head", "clip", "face_acc"],
}

EXCLUDES = {"outer_pinafore": ["bottom"], "bottom_long_skirt": [], "apron_work": []}
REQUIRED = ["body", "face", "eyes", "hair", "top", "shoes"]

def render(item_id):
    slot, fn, label, tint, pals = ITEMS[item_id]
    sheets = {k: Image.new("RGBA", (FW * COLS, FH * ROWS), (0, 0, 0, 0)) for k in ("m", "f", "d")}
    for row, d in enumerate(["down", "left", None, "up"]):
        for col in range(COLS):
            if d is None:      # right = mirror of left
                for k in sheets:
                    fr = sheets[k].crop((col * FW, FH, col * FW + FW, 2 * FH)).transpose(Image.FLIP_LEFT_RIGHT)
                    sheets[k].paste(fr, (col * FW, 2 * FH))
                continue
            j = skel(d, col)
            m, f, dt = F(), F(), F()
            fn(j, m, f, dt)
            if slot == "hair":
                # hair: main = back mass, front = cap/bangs; both shaded + outlined
                pass
            for k, fr in (("m", m), ("f", f)):
                fr.finish()
                sheets[k].paste(fr.im, (col * FW, row * FH), fr.im)
            sheets["d"].paste(dt.im, (col * FW, row * FH), dt.im)
    os.makedirs(os.path.join(OUT, slot), exist_ok=True)
    files = {}
    for k, sh in sheets.items():
        if sh.getbbox() is None: continue
        name = item_id + {"m": "", "f": "_f", "d": "_d"}[k] + ".png"
        sh.save(os.path.join(OUT, slot, name))
        files[{"m": "main", "f": "front", "d": "detail"}[k]] = "res://assets/characters/%s/%s" % (slot, name)
    return {"id": item_id, "slot": slot, "label": label, "files": files, "tint": tint, "palettes": pals,
            "excludes": EXCLUDES.get(item_id, []), "license": "original, procedural (tools/gen_chars.py), INAKA project", "status": "benchmark-v0"}

if __name__ == "__main__":
    import sys
    only = sys.argv[1:]
    items = []
    for iid in ITEMS:
        if only and iid not in only: continue
        items.append(render(iid))
        print("drew", iid)
    cat = {
        "schema": 1, "frame": [FW, FH], "cols": COLS, "rows": ROWS, "pivot": list(PIV),
        "directions": {"down": 0, "left": 1, "right": 2, "up": 3},
        "direction_notes": "right is the mirrored left; 8-way movement maps diagonals to the nearest of the 4",
        "anims": {"idle": [0, 1], "blink": [2], "walk": [3, 4, 5, 6], "sit": [7], "interact": [8, 9]},
        "fps": {"idle": 2.0, "walk": 8.0, "jog": 12.0, "sit": 1.0, "interact": 4.0},
        "order": ORDER, "required": REQUIRED,
        "slots": ["body", "face", "eyes", "hair", "top", "bottom", "outer", "shoes", "apron", "neck", "head", "clip",
                  "face_acc", "ears", "back_item", "bag", "hand"],
        "items": items,
    }
    with open(os.path.join(OUT, "catalog.json"), "w") as fh:
        json.dump(cat, fh, indent=1)
    print("catalog:", len(items), "items")
