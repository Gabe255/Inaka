"""Small cozy details for INAKA, drawn at full resolution with 1-pixel outlines to match
the Sakura Heights art (tools/heights.py) and the character sprites.
Writes assets/world3q/detail_*.png and adds their entries to world3q.json (other entries untouched).
Animated details are horizontal strips (frames listed in the manifest).
Run from repo root: python3 -I tools/details.py"""
import json
import sys
from pathlib import Path
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
from chunky import chunky

OUT = Path("assets/world3q")
INK = "#38343e"
MAN = {}

class C:
    def __init__(s, w, h): s.im = Image.new("RGBA", (w, h)); s.d = ImageDraw.Draw(s.im)
    def r(s, x, y, w, h, c, o=INK): s.d.rectangle((x, y, x + w - 1, y + h - 1), c, o)
    def f(s, x, y, w, h, c): s.d.rectangle((x, y, x + w - 1, y + h - 1), c)
    def e(s, x, y, w, h, c, o=INK): s.d.ellipse((x, y, x + w - 1, y + h - 1), c, o)
    def p(s, pts, c, o=INK): s.d.polygon(pts, c, o)
    def l(s, pts, c, w=1): s.d.line(pts, c, w)
    def px(s, x, y, c): s.d.point((x, y), c)

def save(name, c, foot=(0, 0, 0, 0), label="", frames=1, occluder=False):
    chunky(c.im).save(OUT / f"{name}.png")   # map grid: 2x2 pixels
    w, h = c.im.size
    MAN[name] = {"size": [w // frames, h], "foot": list(foot), "interact": None, "lit": False, "label": label,
                 "occluder": occluder, "frames": frames, "license": "Original INAKA artwork (tools/details.py)"}

def flower_pot(name, petal, centre, leaf="#6f9a55"):
    c = C(26, 34)
    c.p([(5, 20), (21, 20), (19, 33), (7, 33)], "#c5714f"); c.f(8, 22, 3, 10, "#d98a62"); c.r(4, 18, 18, 4, "#d98a62")
    for x, y in [(6, 12), (13, 8), (19, 12), (10, 15), (16, 15)]:
        c.e(x - 3, y - 3, 7, 7, leaf); c.px(x - 1, y - 1, "#9cc06f")
    for x, y in [(8, 6), (16, 4), (20, 9), (12, 11)]:
        c.e(x - 3, y - 3, 6, 6, petal); c.px(x - 1, y - 1, centre)
    save(name, c, (-8, -4, 16, 4), "Flower pot")

def build():
    flower_pot("detail_pot_pink", "#f2a3b4", "#ffe3a0")
    flower_pot("detail_pot_yellow", "#f5cf63", "#c8763c")
    flower_pot("detail_pot_blue", "#8fb3e0", "#fff4cf")
    # watering can
    c = C(30, 22); c.r(6, 6, 16, 14, "#6f9fa3"); c.f(8, 8, 4, 10, "#8fbfc0"); c.l([(21, 10), (29, 4)], INK, 3); c.l([(21, 10), (28, 5)], "#6f9fa3", 1)
    c.d.arc((7, 0, 21, 12), 180, 360, INK, 2); save("detail_watering_can", c, (-8, -3, 16, 3), "Watering can")
    # cardboard boxes
    c = C(40, 34); c.r(2, 14, 22, 19, "#c79a63"); c.f(3, 15, 20, 3, "#ddb37a"); c.l([(12, 14), (12, 32)], "#a77b4a")
    c.r(18, 2, 20, 16, "#b98c58"); c.f(19, 3, 18, 3, "#d3a872"); c.f(24, 8, 8, 2, "#efe3c8")
    save("detail_boxes", c, (-18, -6, 36, 6), "Moving boxes")
    # mailbox on a post
    c = C(22, 46); c.r(9, 18, 4, 28, "#7a5a4a"); c.r(2, 4, 18, 16, "#c9473f"); c.f(4, 6, 14, 3, "#e26a5b"); c.f(6, 11, 10, 2, INK)
    save("detail_mailbox", c, (-4, -3, 8, 3), "Mailbox")
    # umbrella stand with two umbrellas
    c = C(22, 40); c.l([(8, 22), (5, 2)], "#4a6fa5", 3); c.l([(13, 22), (17, 4)], "#d9a441", 3); c.l([(5, 2), (2, 4)], INK, 2)
    c.r(3, 20, 16, 19, "#5d6470"); c.f(5, 22, 3, 15, "#7d8592"); save("detail_umbrella_stand", c, (-8, -3, 16, 3), "Umbrella stand")
    # stone lantern
    c = C(30, 52); c.r(9, 40, 12, 11, "#9b978e"); c.r(12, 26, 6, 15, "#aaa69c"); c.r(5, 18, 20, 9, "#b6b2a7")
    c.f(10, 20, 10, 5, "#f0c977"); c.p([(2, 18), (15, 6), (28, 18)], "#8e8a81"); c.r(13, 2, 4, 5, "#9b978e")
    save("detail_stone_lantern", c, (-8, -4, 16, 4), "Stone lantern")
    # traffic cone
    c = C(18, 26); c.p([(5, 22), (9, 2), (13, 22)], "#ec7b3c"); c.f(7, 10, 5, 3, "#f3efe4"); c.r(1, 21, 16, 4, "#555a63")
    save("detail_cone", c, (-6, -3, 12, 3), "Cone")
    # tin bucket
    c = C(20, 20); c.p([(2, 4), (17, 4), (15, 19), (4, 19)], "#a7adb5"); c.f(5, 6, 3, 11, "#c9ced4"); c.e(2, 1, 16, 6, "#6f7680")
    save("detail_bucket", c, (-6, -3, 12, 3), "Bucket")
    # ground decals (no outline, flat on the ground)
    c = C(48, 24)
    import random; r = random.Random(5)
    for _ in range(14):
        x, y = r.randrange(2, 45), r.randrange(2, 21); col = r.choice(["#f6b9c8", "#fbd3dc", "#e893a8"])
        c.f(x, y, 2, 1, col); c.px(x + 1, y + 1, col)
    save("detail_petals", c)
    c = C(40, 22)
    for _ in range(9):
        x, y = r.randrange(2, 36), r.randrange(2, 19); col = r.choice(["#c98a3f", "#a9663a", "#d9a54f"])
        c.f(x, y, 3, 2, col); c.px(x + 3, y, "#6d4a32")
    save("detail_leaves", c)
    # sleeping cat: 2 frames (breathing)
    c = C(64, 20)
    for i, rise in enumerate((0, 1)):
        ox = i * 32
        c.e(ox + 3, 7 - rise, 24, 12 + rise, "#e6a25c"); c.f(ox + 8, 10 - rise, 12, 2, "#c9813f"); c.f(ox + 9, 14, 10, 1, "#c9813f")
        c.e(ox + 18, 4 - rise, 11, 10, "#e6a25c"); c.p([(ox + 19, 6 - rise), (ox + 20, 1 - rise), (ox + 23, 5 - rise)], "#e6a25c")
        c.p([(ox + 24, 5 - rise), (ox + 27, 1 - rise), (ox + 28, 7 - rise)], "#e6a25c")
        c.l([(ox + 21, 9 - rise), (ox + 23, 9 - rise)], INK); c.l([(ox + 25, 9 - rise), (ox + 27, 9 - rise)], INK)
        c.l([(ox + 3, 15), (ox + 1, 11), (ox + 3, 8)], "#e6a25c", 2)
    save("detail_cat", c, (-10, -3, 20, 3), "Sleeping cat", frames=2)
    # sparrow: stand, peck, fly
    c = C(48, 14)
    def body(ox, dy=0): c.e(ox + 3, 4 + dy, 10, 8, "#9a7155"); c.e(ox + 9, 2 + dy, 6, 6, "#9a7155"); c.f(ox + 5, 9 + dy, 6, 2, "#e8dccb"); c.px(ox + 12, 4 + dy, INK)
    body(0); c.px(15, 5, "#e0a23a"); c.l([(6, 12), (6, 13)], "#6b4a3a"); c.l([(9, 12), (9, 13)], "#6b4a3a")
    body(16, 2); c.px(31, 9, "#e0a23a"); c.l([(22, 13), (22, 13)], "#6b4a3a")
    body(32, -1); c.p([(36, 5), (40, 0), (44, 5)], "#7a5640"); c.px(47, 4, "#e0a23a")
    save("detail_sparrow", c, label="Sparrow", frames=3)
    # butterfly: wings open / closed
    c = C(20, 10)
    c.e(0, 0, 6, 6, "#fbe8a0", None); c.e(5, 0, 6, 6, "#fbe8a0", None); c.e(1, 4, 5, 5, "#f2c35a", None); c.e(5, 4, 5, 5, "#f2c35a", None); c.l([(5, 1), (5, 8)], "#6b4a3a")
    c.e(12, 0, 4, 8, "#fbe8a0", None); c.e(15, 1, 3, 7, "#f2c35a", None); c.l([(15, 1), (15, 8)], "#6b4a3a")
    save("detail_butterfly", c, frames=2)

if __name__ == "__main__":
    build()
    mf = OUT / "world3q.json"
    m = json.load(open(mf)); m["props"].update(MAN)
    json.dump(m, open(mf, "w"), indent=1)
    print("details:", len(MAN))
