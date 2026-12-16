#!/usr/bin/env python3
"""Fit separately drawn clothing layers (art_src/layers/*.png) onto the base body, frame by frame.

The supplied layer sheets share the 3x9 pose grid but each was drawn at its own size and offset, so they
don't stack. For every cell this finds body landmarks (head box, neck, torso, feet) and places each layer by
its anchor, using ONE scale per layer (measured on the front idle pose) so nothing wobbles between frames.
Output: assets/characters/hd/<id>.png, 96x96 frames, 9 x 4 (down, left, right, up) like the cast sheets,
and assets/characters/hd/hd.json (catalog items, family "hd").
"""
import json, os
from collections import deque
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "art_src", "layers")
OUT = os.path.join(ROOT, "assets", "characters", "hd")
FW, FH, COLS, STAND_H = 96, 96, 9, 86
# id -> (slot, anchor, label, source file, extra width factor)
LAYERS = {
    "hd_body_m": ("body", "body", "Body (masc)", "body_m", 1.0),
    "hd_shoes_sneakers": ("shoes", "feet", "Sneakers", "shoes_sneakers", 1.0),
    "hd_bottom_baggy": ("bottom", "legs", "Black baggy pants", "bottom_baggy", 1.22),
    "hd_top_tee": ("top", "torso", "White tee", "top_tee", 1.0),
    "hd_outer_zip_hoodie": ("outer", "torso", "Black zip hoodie", "outer_zip_hoodie", 1.08),
    "hd_hair_messy": ("hair", "head", "Messy black hair", "hair_messy_b", 1.10),
    "hd_head_headphones": ("head", "ears", "Headphones", "head_headphones", 1.12),
}

DROP = {"hd_top_tee": 0.50, "hd_outer_zip_hoodie": 0.57}   # garment hem as a fraction of neck-to-feet

def bad(r, g, b):
    return (r > 150 and g < 80 and b < 80) or (r > 170 and g > 150 and b < 90) or (r > 150 and b > 150 and g < 90)

def clean(im):
    px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 150 or bad(r, g, b): px[x, y] = (0, 0, 0, 0)
    # drop specks: keep components >= 60 px
    a = im.getchannel("A").load(); seen = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            if a[x, y] and not seen[y * w + x]:
                q = deque([(x, y)]); seen[y * w + x] = 1; pts = [(x, y)]
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and a[nx, ny] and not seen[ny * w + nx]:
                            seen[ny * w + nx] = 1; q.append((nx, ny)); pts.append((nx, ny))
                if len(pts) < 60:
                    for p in pts: px[p[0], p[1]] = (0, 0, 0, 0)
    return im

def cells(im, name=""):
    """Find the 9 poses in each of the 3 rows by column coverage (poses are not evenly spaced)."""
    w, h = im.size; ch = h / 3; a = im.getchannel("A").load()
    out = []
    for r in range(3):
        y0, y1 = round(r * ch), round((r + 1) * ch)
        cov = [any(a[x, y] for y in range(y0, y1, 2)) for x in range(w)]
        spans = []; x = 0
        while x < w:
            if cov[x]:
                s0 = x
                while x < w and cov[x]: x += 1
                spans.append([s0, x])
            x += 1
        # merge spans separated by small gaps until 9 remain
        while len(spans) > COLS:
            gaps = [spans[i + 1][0] - spans[i][1] for i in range(len(spans) - 1)]
            i = gaps.index(min(gaps)); spans[i] = [spans[i][0], spans[i + 1][1]]; del spans[i + 1]
        if len(spans) != COLS:
            raise SystemExit("%s row %d: found %d poses" % (name, r, len(spans)))
        out.append([im.crop((max(0, s0 - 30), y0, min(w, s1 + 30), y1)) for s0, s1 in spans])
    return out

def bbox(im):
    return im.getchannel("A").getbbox()

def landmarks(cell):
    b = bbox(cell); a = cell.getchannel("A").load()
    x0, y0, x1, y1 = b; h = y1 - y0
    widths = []
    for y in range(y0, y1):
        xs = [x for x in range(x0, x1) if a[x, y]]
        widths.append((min(xs), max(xs)) if xs else (0, -1))
    lo, hi = int(h * 0.22), int(h * 0.55)
    neck = min(range(lo, hi), key=lambda i: widths[i][1] - widths[i][0]) + y0
    hx0 = min(widths[i][0] for i in range(0, neck - y0)); hx1 = max(widths[i][1] for i in range(0, neck - y0))
    crotch = y1
    for i in range(h - 1, int(h * 0.4), -1):        # from the feet up: first row where the legs join
        xs = [x for x in range(x0, x1) if a[x, y0 + i]]
        runs = sum(1 for k in range(1, len(xs)) if xs[k] - xs[k - 1] > 1) + (1 if xs else 0)
        if runs == 1 and (xs[-1] - xs[0]) < (x1 - x0) * 0.75:
            crotch = y0 + i; break
    feet = [widths[i] for i in range(int(h * 0.9), h)]
    fx0 = min(f[0] for f in feet); fx1 = max(f[1] for f in feet)
    return {"box": b, "head": (hx0, y0, hx1, neck), "neck": neck, "crotch": crotch, "feet": (fx0, fx1, y1), "torso_w": x1 - x0}

def fit_cell(layer, anchor, L, s, drop=0.0):
    """Return (canvas same size as body cell, with the layer scaled by s and placed by anchor)."""
    canvas = Image.new("RGBA", L["size"], (0, 0, 0, 0))
    b = bbox(layer)
    if not b: return canvas
    crop = layer.crop(b)
    crop = crop.resize((max(1, round(crop.width * s)), max(1, round(crop.height * s))), Image.LANCZOS)
    hx0, hy0, hx1, hy1 = L["head"]; hcx = (hx0 + hx1) / 2; hh = hy1 - hy0
    if anchor == "head":
        x = hcx - crop.width / 2; y = hy0 - hh * 0.16
    elif anchor == "ears":
        x = hcx - crop.width / 2; y = hy0 + hh * 0.50 - crop.height * 0.62
    elif anchor == "torso":
        bx0, by0, bx1, by1 = L["box"]
        x = (bx0 + bx1) / 2 - crop.width / 2; y = L["neck"] + (L["feet"][2] - L["neck"]) * drop - crop.height
    elif anchor in ("feet", "legs"):
        fx0, fx1, fy = L["feet"]
        x = (fx0 + fx1) / 2 - crop.width / 2; y = fy - crop.height + 2
    else:
        x, y = b[0], b[1]
    canvas.alpha_composite(crop, (round(x), round(y)))
    if anchor == "torso":
        # the garment never covers the face: clear it above the neck (back view: the hood may rise a little)
        cut = L["neck"] - (hh * 0.12 if L.get("row") == 2 else hh * 0.02)
        a = canvas.getchannel("A"); a.paste(0, (0, 0, canvas.width, max(0, round(cut)))); canvas.putalpha(a)
    return canvas

def downsample(cell, s):
    w, h = cell.size
    small = cell.resize((max(1, round(w * s)), max(1, round(h * s))), Image.BOX)
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 110 else (0, 0, 0, 0)
    return small

def main():
    os.makedirs(OUT, exist_ok=True)
    body = cells(clean(Image.open(os.path.join(SRC, "body_m.png")).convert("RGBA")), "body")
    marks = [[landmarks(body[r][c]) | {"size": body[r][c].size, "row": r} for c in range(COLS)] for r in range(3)]
    ref = marks[0][0]
    s_out = STAND_H / (ref["box"][3] - ref["box"][1])
    items = []
    for iid, (slot, anchor, label, fname, kw) in LAYERS.items():
        src = cells(clean(Image.open(os.path.join(SRC, fname + ".png")).convert("RGBA")), fname)
        # one scale per layer from the front idle pose
        lb = bbox(src[0][0])
        if anchor in ("head", "ears"):
            target = (ref["head"][2] - ref["head"][0]) * kw
        elif anchor == "torso":
            target = ref["torso_w"] * kw
        elif anchor == "feet":
            target = (ref["feet"][1] - ref["feet"][0]) * kw
        elif anchor == "legs":   # scale by height: waist (45% neck->feet) to the soles
            th = (ref["feet"][2] - ref["neck"]) * 0.57 * kw
            target = th * (lb[2] - lb[0]) / (lb[3] - lb[1])
        else:
            target = lb[2] - lb[0]
        s = target / (lb[2] - lb[0])
        sheet = Image.new("RGBA", (FW * COLS, FH * 4), (0, 0, 0, 0))
        for r in range(3):
            for c in range(COLS):
                L = marks[r][c]
                fitted = body[r][c] if anchor == "body" else fit_cell(src[r][c], anchor, L, s, DROP.get(iid, 0.0))
                sm = downsample(fitted, s_out)
                bx0, by0, bx1, by1 = L["box"]
                ox = round(FW / 2 - (bx0 + bx1) / 2 * s_out); oy = round(FH - 4 - by1 * s_out)
                fr = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
                fr.alpha_composite(sm, (max(0, ox), max(0, oy)), (max(0, -ox), max(0, -oy)))
                for orow in {0: [0], 1: [2, 1], 2: [3]}[r]:
                    sheet.alpha_composite(fr.transpose(Image.FLIP_LEFT_RIGHT) if orow == 1 else fr, (c * FW, orow * FH))
        sheet.save(os.path.join(OUT, iid + ".png"))
        if anchor == "body":   # variant without legs, used under pants so bare legs never poke out
            nl = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
            for r in range(3):
                for c in range(COLS):
                    L = marks[r][c]; bx0, by0, bx1, by1 = L["box"]
                    waist = L["neck"] + (L["feet"][2] - L["neck"]) * 0.40
                    cut = round(FH - 4 - (by1 - waist) * s_out)
                    for orow in {0: [0], 1: [2, 1], 2: [3]}[r]:
                        fr = sheet.crop((c * FW, orow * FH, c * FW + FW, orow * FH + FH))
                        a = fr.getchannel("A"); a.paste(0, (0, max(0, cut), FW, FH)); fr.putalpha(a)
                        nl.alpha_composite(fr, (c * FW, orow * FH))
            nl.save(os.path.join(OUT, iid + "_nolegs.png"))
        part = "front" if slot in ("hair", "head") else "main"
        files = {part: "res://assets/characters/hd/%s.png" % iid}
        if anchor == "body": files["nolegs"] = "res://assets/characters/hd/%s_nolegs.png" % iid
        items.append({"id": iid, "slot": slot, "label": label, "family": "hd", "hides_legs": slot == "bottom",
                      "files": files, "tint": "#ffffff", "palettes": [], "excludes": [],
                      "license": "director-supplied layer art (art_src/layers/%s.png), fitted by tools/fit_layers.py" % fname})
        print(iid, "scale %.2f" % s)
    with open(os.path.join(OUT, "hd.json"), "w") as f:
        json.dump({"schema": 1, "items": items}, f, indent=1)

if __name__ == "__main__":
    main()
