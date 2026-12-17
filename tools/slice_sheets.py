#!/usr/bin/env python3
"""Turn the director-supplied cast sheets (art_src/cast/<id>.png) into clean runtime spritesheets.

Source layout: 3 rows (front, side facing right, back) x 9 poses
  (idle, idle2/blink, walk x4, sit, interact x2). Backgrounds were removed by a tool that left red halos
  and specks; this script removes them, finds each pose by connected components, lines feet up on one
  baseline, and downsamples to real pixel size.
Output assets/characters/sheets/<id>.png: FW x FH frames, 9 columns x 4 rows (down, left, right, up);
left = mirrored side. Pivot (FW/2, FH-4). Run: python3 -I tools/slice_sheets.py
"""
import json, os, sys
from collections import deque
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "art_src", "cast")
OUT = os.path.join(ROOT, "assets", "characters", "sheets")
FW, FH = 96, 112
STAND_H = 86            # standing height in output pixels (feet at FH-4)
# Pixel-art sheets: size of one drawn art pixel in the source image. Sampling on that grid
# keeps the drawing intact instead of squeezing it to STAND_H.
ART_PIXEL = {"player_m": 4.75}
COLS = 9

def is_halo(r, g, b, a):
    return a > 0 and r > 140 and g < 70 and b < 70 and r > 2.2 * max(g, b, 1)

def is_magenta(r, g, b):
    return r > 170 and b > 170 and g < 110 and abs(r - b) < 80

def clean(im):
    px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if is_magenta(r, g, b): px[x, y] = (0, 0, 0, 0)
    for _ in range(2):   # magenta-tinted fringe next to the cut-out
        kill = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a and r - g > 35 and b - g > 35 and any(0 <= x+dx < w and 0 <= y+dy < h and px[x+dx, y+dy][3] == 0 for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))):
                    kill.append((x, y))
        for x, y in kill: px[x, y] = (0, 0, 0, 0)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 140 or is_halo(r, g, b, a):
                px[x, y] = (0, 0, 0, 0)
            elif r > 120 and g < 90 and b < 90 and r > 1.8 * max(g, b, 1):
                # red-tinted edge pixel next to transparency: neutralize the tint
                n = sum(1 for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)) if 0 <= x+dx < w and 0 <= y+dy < h and px[x+dx, y+dy][3] == 0)
                if n: px[x, y] = (0, 0, 0, 0)
    return im

def components(im):
    w, h = im.size; a = im.getchannel("A").load()
    seen = bytearray(w * h); comps = []
    for y in range(h):
        for x in range(w):
            if a[x, y] and not seen[y * w + x]:
                q = deque([(x, y)]); seen[y * w + x] = 1; pts = 0; x0 = x1 = x; y0 = y1 = y
                while q:
                    cx, cy = q.popleft(); pts += 1
                    x0 = min(x0, cx); x1 = max(x1, cx); y0 = min(y0, cy); y1 = max(y1, cy)
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and a[nx, ny] and not seen[ny * w + nx]:
                                seen[ny * w + nx] = 1; q.append((nx, ny))
                comps.append({"n": pts, "box": [x0, y0, x1, y1]})
    return comps

def erase(im, box):
    px = im.load()
    for y in range(box[1], box[3] + 1):
        for x in range(box[0], box[2] + 1):
            px[x, y] = (0, 0, 0, 0)

def slice_row(row):
    comps = components(row)
    big = [c for c in comps if c["n"] > 2500]
    small = [c for c in comps if c not in big]
    big.sort(key=lambda c: c["box"][0])
    # merge big blobs that overlap horizontally (a pose split into pieces)
    groups = []
    for c in big:
        if groups and c["box"][0] <= groups[-1]["box"][2] + 6:
            g = groups[-1]; g["box"] = [min(g["box"][0], c["box"][0]), min(g["box"][1], c["box"][1]), max(g["box"][2], c["box"][2]), max(g["box"][3], c["box"][3])]; g["n"] += c["n"]
        else:
            groups.append({"n": c["n"], "box": list(c["box"]), "main": list(c["box"])})
    # small bits: keep if they sit close to a pose (emote marks, notes); drop loose specks
    for c in small:
        cx = (c["box"][0] + c["box"][2]) / 2; cy = (c["box"][1] + c["box"][3]) / 2
        near = [g for g in groups if g["box"][0] - 40 <= cx <= g["box"][2] + 40 and g["box"][1] - 40 <= cy <= g["box"][3] + 10]
        if c["n"] >= 25 and near:
            g = near[0]; g["box"] = [min(g["box"][0], c["box"][0]), min(g["box"][1], c["box"][1]), max(g["box"][2], c["box"][2]), max(g["box"][3], c["box"][3])]
        else:
            erase(row, c["box"]) if c["n"] < 25 or not near else None
    return groups

def downsample(crop, s):
    w, h = crop.size
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    # premultiplied box filter, then hard alpha: crisp edges without dark fringes
    pm = Image.new("RGBA", crop.size); pm.paste(crop, (0, 0))
    small = pm.resize((nw, nh), Image.BOX)
    px = small.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 110 else (0, 0, 0, 0)
    return small

PAL = None   # palette image for pixel-art sheets (set per character)

def downsample_pixel(crop, s):
    """Pixel-art sheets: snap every source pixel to the character's palette, then give each
    target pixel the most common colour of its source block. No blending, so no blur."""
    w, h = crop.size
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    a = crop.getchannel("A")
    q = crop.convert("RGB").quantize(palette=PAL, dither=Image.NONE).convert("RGB").load()
    ap = a.load()
    out = Image.new("RGBA", (nw, nh)); o = out.load()
    for y in range(nh):
        y0, y1 = int(y / s), max(int(y / s) + 1, int((y + 1) / s))
        for x in range(nw):
            x0, x1 = int(x / s), max(int(x / s) + 1, int((x + 1) / s))
            counts = {}; clear = 0
            for yy in range(y0, min(y1, h)):
                for xx in range(x0, min(x1, w)):
                    if ap[xx, yy] < 110: clear += 1; continue
                    c = q[xx, yy]; counts[c] = counts.get(c, 0) + 1
            n = sum(counts.values())
            if n == 0 or clear > n * 1.2: continue
            # dark outline/eye pixels win ties so thin features survive
            best = max(counts, key=lambda c: (counts[c] + (0.35 * n if sum(c) < 150 and counts[c] > n * 0.25 else 0)))
            o[x, y] = best + (255,)
    return out

# Sheets drawn as chunky pixel art (2x2 world pixels, like the map): sliced at half size, then doubled.
CHUNKY = {"player_m"}

def build(cid):
    global FW, FH, STAND_H
    full = (FW, FH, STAND_H)
    if cid in CHUNKY:
        FW, FH, STAND_H = FW // 2, FH // 2, STAND_H // 2
    try:
        _build(cid, cid in CHUNKY)
    finally:
        FW, FH, STAND_H = full

def _build(cid, chunky):
    global PAL
    src = Image.open(os.path.join(SRC, cid + ".png")).convert("RGBA")
    src = clean(src)
    if chunky:
        opaque = Image.new("RGB", src.size, (0, 0, 0)); opaque.paste(src.convert("RGB"), mask=src.getchannel("A"))
        PAL = opaque.quantize(colors=64, method=Image.FASTOCTREE, dither=Image.NONE)
    w, h = src.size; rh = h // 3
    rows = []
    for r in range(3):
        row = src.crop((0, r * rh, w, (r + 1) * rh))
        g = slice_row(row)
        if len(g) == COLS - 1:
            g = g + [g[-1]]      # one interact pose drawn: reuse it for both interact frames
        if len(g) != COLS:
            print("  %s row %d: found %d poses (expected %d)" % (cid, r, len(g), COLS))
        rows.append((row, g))
    # one scale per character: front idle height -> STAND_H
    idle = rows[0][1][0]["main"]
    s = 1.0 / ART_PIXEL[cid] if chunky and cid in ART_PIXEL else STAND_H / (idle[3] - idle[1] + 1)
    sheet = Image.new("RGBA", (FW * COLS, FH * 4), (0, 0, 0, 0))
    report = []
    for r, (row, groups) in enumerate(rows):
        for col, g in enumerate(groups[:COLS]):
            b = g["box"]; m = g["main"]
            crop = row.crop((b[0], b[1], b[2] + 1, b[3] + 1))
            sm = downsample_pixel(crop, s) if chunky else downsample(crop, s)
            # anchor: horizontal centre of the body blob, bottom of the body blob on the baseline
            ax = ((m[0] + m[2]) / 2 - b[0]) * s
            ay = (m[3] - b[1] + 1) * s
            x = round(FW / 2 - ax); y = round(FH - (2 if chunky else 4) - ay)
            if x < 0 or y < 0 or x + sm.width > FW or y + sm.height > FH:
                report.append("r%dc%d clipped (%dx%d)" % (r, col, sm.width, sm.height))
            out_rows = {0: [0], 1: [2, 1], 2: [3]}[r]       # side row -> right (2) and mirrored left (1)
            for orow in out_rows:
                fr = Image.new("RGBA", (FW, FH), (0, 0, 0, 0)); fr.alpha_composite(sm, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
                if orow == 1: fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
                sheet.alpha_composite(fr, (col * FW, orow * FH))
    os.makedirs(OUT, exist_ok=True)
    if chunky:
        sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
    sheet.save(os.path.join(OUT, cid + ".png"))
    print("%s: scale %.3f %s" % (cid, s, "; ".join(report)))

NAMES = {"player_m": "You (he)", "player_f": "You (she)", "hana": "Hana", "mika": "Mika", "ren": "Ren", "daichi": "Daichi", "fumi": "Fumi"}

if __name__ == "__main__":
    ids = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
    for cid in ids: build(cid)
    allids = sorted(f[:-4] for f in os.listdir(OUT) if f.endswith(".png"))
    man = {"schema": 1, "frame": [FW, FH], "cols": COLS, "rows": 4, "pivot": [FW // 2, FH - 4],
           "directions": {"down": 0, "left": 1, "right": 2, "up": 3},
           "anims": {"idle": [0], "blink": [1], "walk": [2, 3, 4, 5], "sit": [6], "interact": [7, 8]},
           "items": [{"id": "sheet_" + i, "slot": "sheet", "label": NAMES.get(i, i.capitalize()), "files": {"main": "res://assets/characters/sheets/%s.png" % i},
                      "tint": "#ffffff", "palettes": [], "excludes": [],
                      "license": "director-supplied art (art_src/cast/%s.png), cleaned and resampled by tools/slice_sheets.py" % i} for i in allids]}
    with open(os.path.join(OUT, "sheets.json"), "w") as f: json.dump(man, f, indent=1)
