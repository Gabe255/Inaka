"""Style sample: Japanese countryside in summer, pixel art (384x216 native, saved x4).
Bright sky, layered mountains, rice paddy, dirt lane, wooden farmhouse with engawa, pole + wires, persimmon tree."""
from PIL import Image
import math, random

W, H = 384, 216
im = Image.new("RGB", (W, H)); px = im.load()
INK = (46, 42, 56)
R = random.Random(7)

def put(x, y, c):
    if 0 <= x < W and 0 <= y < H: px[x, y] = c
def rect(x0, y0, x1, y1, c):
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)): px[x, y] = c
def blob(cx, cy, rx, ry, ramp, seed, light=(-.7, -.9)):
    r = random.Random(seed); cell = {}
    for y in range(cy - ry - 2, cy + ry + 2):
        for x in range(cx - rx - 2, cx + rx + 2):
            a = math.atan2(y - cy, x - cx)
            k = 1 + .08 * math.sin(a * 7 + seed)
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d > k * k: continue
            key = (x // 3, y // 2)
            cell.setdefault(key, r.uniform(-.25, .25))
            lit = -((x - cx) / rx * light[0] * -1 + (y - cy) / ry * light[1] * -1) + cell[key]
            i = 0 if lit > .6 else 1 if lit > .1 else 2 if lit > -.45 else 3
            put(x, y, ramp[i])

# sky: hard pixel bands, no gradient smear
SKY = [(104, 172, 232), (120, 184, 238), (138, 196, 242), (160, 208, 244), (184, 220, 246)]
for y in range(0, 110):
    rect(0, y, W, y + 1, SKY[min(4, y // 22)])
# clouds: big summer cumulus, flat bottoms, lit tops
def cloud(cx, cy, s, seed):
    r = random.Random(seed)
    for i in range(6):
        bx = cx + r.randint(-s * 2, s * 2); by = cy - r.randint(0, s)
        blob(bx, by, s + r.randint(0, s // 2), s * 2 // 3 + r.randint(0, s // 3), [(255, 255, 255), (246, 248, 252), (222, 232, 244), (196, 212, 234)], seed + i)
    rect(cx - s * 3, cy + s // 2, cx + s * 3, cy + s, SKY[2])          # flatten base
cloud(80, 34, 12, 1); cloud(290, 26, 15, 2); cloud(200, 60, 7, 3)

# mountains: far (hazy) and near (green), stepped silhouettes
def ridge(base, amp, freq, ph, c_top, c, c_sh, seed):
    for x in range(W):
        h = base - int(amp * (math.sin(x * freq + ph) * .6 + math.sin(x * freq * 2.3 + ph * 2) * .3 + math.sin(x * freq * 5.1) * .1))
        for y in range(h, 130):
            shade = c_sh if math.cos(x * freq + ph) > .35 else c
            put(x, y, c_top if y < h + 2 else shade)
ridge(92, 26, .018, 1.0, (156, 194, 214), (138, 180, 204), (124, 166, 194), 1)
ridge(108, 18, .027, 3.0, (110, 176, 132), (86, 156, 116), (70, 136, 106), 2)
# tree line along the hill foot
for x in range(0, W, 6):
    blob(x + R.randint(-2, 2), 116 + R.randint(-2, 2), 6, 5, [(118, 182, 104), (88, 160, 92), (66, 136, 84), (52, 112, 76)], x)

# rice paddy (right half), rows of young rice with water glints
rect(0, 122, W, 216, (132, 190, 84))
for y in range(122, 178):
    for x in range(200, W):
        if (y - 122) % 4 == 0: put(x, y, (106, 168, 74))
        elif (x + (y // 4) * 3) % 9 == 0: put(x, y, (156, 206, 98))
        if (y - 122) % 4 == 2 and (x * 7 + y) % 23 == 0: put(x, y, (186, 222, 232))
rect(196, 122, 200, 178, (178, 152, 110)); rect(196, 178, W, 182, (178, 152, 110))   # paddy ridges (aze)
for x in range(196, W): put(x, 182, (140, 118, 92))
# irrigation ditch with water
rect(196, 183, W, 190, (98, 150, 184)); rect(196, 183, W, 184, (150, 196, 222))
for x in range(200, W, 11): put(x, 186, (196, 226, 240)); put(x + 1, 186, (196, 226, 240))

# dirt lane winding across the front
LANE = [(222, 200, 160), (204, 180, 140), (182, 158, 122), (156, 134, 108)]
for y in range(150, 216):
    t = (y - 150) / 66
    cx = int(150 - 60 * t + 10 * math.sin(t * 3)); hw = int(14 + 40 * t)
    for x in range(cx - hw, cx + hw):
        e = min(x - (cx - hw), cx + hw - 1 - x)
        put(x, y, LANE[3] if e < 1 else LANE[2] if e < 3 else LANE[0] if (x * 13 + y * 7) % 41 == 0 else LANE[1])
    if y % 5 == 0: put(cx + R.randint(-hw // 2, hw // 2), y, LANE[3])          # pebbles
# grass tufts along the verges
for _ in range(220):
    x, y = R.randrange(0, 200), R.randrange(124, 216)
    if px[x, y] == (132, 190, 84):
        put(x, y, (98, 160, 72)); put(x, y - 1, (160, 210, 104))

# farmhouse (left): dark kawara roof, plaster gable, wooden walls, engawa, shoji
ROOF = [(112, 120, 146), (84, 92, 120), (64, 70, 98), (48, 52, 76)]
WOOD = [(176, 124, 90), (150, 102, 74), (122, 82, 62), (94, 62, 52)]
hx0, hx1, eave, base = 18, 156, 98, 150
for y in range(70, eave):                                                     # hip roof
    inset = (eave - y) * 2 // 3
    for x in range(hx0 - 6 + inset, hx1 + 6 - inset):
        c = ROOF[2]
        if (y - 70) % 4 == 0: c = ROOF[3]
        elif (y - 70) % 4 == 1: c = ROOF[0] if x < (hx0 + hx1) // 2 else ROOF[1]
        elif (x + (y // 4) * 4) % 8 == 0: c = ROOF[3]
        put(x, y, c)
rect(hx0 + 40, 66, hx1 - 40, 71, ROOF[3]); rect(hx0 + 40, 66, hx1 - 40, 67, ROOF[0])  # ridge
rect(hx0 - 8, eave, hx1 + 8, eave + 3, ROOF[3]); rect(hx0 - 8, eave, hx1 + 8, eave + 1, ROOF[1])
rect(hx0, eave + 3, hx1, eave + 7, (70, 60, 62))                              # deep eave shadow
rect(hx0, eave + 7, hx1, base - 8, WOOD[2])
for x in range(hx0, hx1, 2): put(x, eave + 7 + (x % 6 == 0), WOOD[3])
for x in range(hx0, hx1 + 1, 23): rect(x, eave + 7, x + 3, base - 6, WOOD[3]); rect(x, eave + 7, x + 1, base - 6, WOOD[1])  # posts
for i, x in enumerate(range(hx0 + 4, hx1 - 20, 23)):                          # shoji panels, one slid open
    if i == 2:
        rect(x, eave + 10, x + 19, base - 10, (60, 50, 54)); rect(x + 2, eave + 26, x + 17, base - 10, (196, 178, 120))  # dark room, tatami
        continue
    rect(x, eave + 10, x + 19, base - 10, (244, 238, 222))
    for gx in range(x, x + 19, 5): rect(gx, eave + 10, gx + 1, base - 10, (196, 170, 136))
    for gy in range(eave + 10, base - 10, 6): rect(x, gy, x + 19, gy + 1, (196, 170, 136))
rect(hx0 - 2, base - 8, hx1 + 2, base - 4, WOOD[1]); rect(hx0 - 2, base - 8, hx1 + 2, base - 7, WOOD[0])  # engawa
for x in range(hx0, hx1, 6): put(x, base - 6, WOOD[2])
rect(hx0, base - 4, hx1, base, (90, 84, 88))                                  # foundation shadow
for x in range(hx0 + 4, hx1, 23): rect(x, base - 4, x + 5, base, (176, 170, 172))  # stone footings
# summer details: wind chime, sandals, watermelon, mosquito coil
rect(70, eave + 7, 71, eave + 13, (210, 210, 220)); rect(68, eave + 13, 73, eave + 16, (168, 210, 230))
rect(98, base - 3, 101, base - 1, (200, 90, 90)); rect(103, base - 3, 106, base - 1, (90, 110, 170))
blob(40, base - 11, 4, 3, [(120, 190, 100), (80, 150, 80), (60, 120, 70), (40, 90, 60)], 5)
rect(38, base - 12, 39, base - 9, (40, 70, 40))
put(122, base - 10, (120, 150, 90)); put(123, base - 10, (120, 150, 90)); put(123, base - 11, (220, 220, 220))

# persimmon tree by the house
for y in range(104, 156): rect(166 + (y < 120), y, 171, y + 1, WOOD[2]); put(166, y, WOOD[1])
for i, (bx, by, rx, ry) in enumerate(((168, 92, 18, 13), (154, 100, 12, 9), (182, 100, 12, 9), (168, 80, 12, 9))):
    blob(bx, by, rx, ry, [(140, 200, 110), (100, 170, 90), (72, 140, 80), (54, 112, 72)], 20 + i)
for k in range(12):
    x, y = 152 + R.randint(0, 32), 82 + R.randint(0, 24)
    put(x, y, (236, 140, 60)); put(x + 1, y, (220, 120, 50)); put(x, y + 1, (200, 100, 44))

# wooden utility pole + sagging wires
rect(240, 60, 244, 186, (132, 104, 84)); rect(240, 60, 241, 186, (164, 132, 108)); rect(243, 60, 244, 186, (98, 76, 64))
rect(232, 70, 252, 73, (110, 86, 70)); rect(234, 84, 250, 86, (110, 86, 70))
for (x0, y0) in ((232, 72), (251, 72), (236, 85)):
    for x in range(W):
        if x == x0: continue
        span = (x - x0)
        y = y0 + int(abs(span) * .02 + (span * span) * .00012)
        if 0 <= y < 120 and (x < 240 or x > 244): put(x, y, (64, 62, 76))
# vending machine at the lane, bus-stop bench
rect(270, 140, 286, 170, (236, 236, 240)); rect(272, 143, 284, 158, (180, 210, 236))
for k in range(4): rect(273 + k * 3, 146, 275 + k * 3, 152, [(230, 90, 90), (90, 140, 210), (240, 200, 90), (120, 190, 120)][k])
rect(270, 170, 286, 172, (120, 120, 130)); rect(269, 140, 270, 172, INK); rect(286, 140, 287, 172, INK); rect(270, 139, 286, 140, INK)
rect(296, 160, 330, 163, WOOD[1]); rect(298, 163, 300, 172, WOOD[3]); rect(326, 163, 328, 172, WOOD[3])
rect(318, 132, 320, 172, (150, 150, 160)); rect(312, 126, 326, 134, (230, 230, 236)); rect(314, 128, 324, 132, (90, 140, 200))  # bus stop sign
# sunflowers along the front
for x in (12, 20, 28, 176, 186):
    rect(x, 160, x + 1, 186, (80, 140, 70))
    put(x - 2, 170, (100, 170, 80)); put(x + 2, 175, (100, 170, 80))
    for dx in range(-3, 4):
        for dy in range(-3, 4):
            if dx * dx + dy * dy <= 9: put(x + dx, 158 + dy, (250, 200, 60) if dx * dx + dy * dy > 2 else (120, 80, 50))
# soft shadows under objects (a darker green, same hue)
for (x0, x1, y) in ((hx0 - 4, hx1 + 8, 150), (156, 186, 156), (266, 292, 172)):
    for x in range(x0, x1):
        for yy in (y, y + 1):
            if px[x, yy] in ((132, 190, 84), (98, 160, 72), (160, 210, 104)): put(x, yy, (104, 160, 76))

im.save("/home/user/inaka/docs/cast_review/rural_sample_native.png")
im.resize((W * 4, H * 4), Image.NEAREST).save("/home/user/inaka/docs/cast_review/rural_sample.png")
