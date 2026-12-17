"""Put art on the map's chunky grid (2x2 screen pixels per art pixel).
Each 2x2 block keeps its darkest pixel when it holds a strong dark feature (outline,
grout line, eye), else the block's average; then it is doubled with nearest-neighbour."""
from PIL import Image

def chunky(im):
    im = im.convert("RGBA")
    w, h = im.size
    src = im.load()
    small = Image.new("RGBA", (w // 2, h // 2)); o = small.load()
    for y in range(h // 2):
        for x in range(w // 2):
            b = [src[2 * x + i, 2 * y + j] for j in (0, 1) for i in (0, 1)]
            op = [c for c in b if c[3] >= 110]
            if len(op) < 2: o[x, y] = (0, 0, 0, 0); continue
            lum = [c[0] * .3 + c[1] * .59 + c[2] * .11 for c in op]
            mean = sum(lum) / len(lum)
            k = min(range(len(op)), key=lambda i: lum[i])
            if mean - lum[k] > 30: o[x, y] = op[k][:3] + (255,)
            else: o[x, y] = tuple(sum(c[i] for c in op) // len(op) for i in range(3)) + (max(c[3] for c in op),)
    out = small.resize((w // 2 * 2, h // 2 * 2), Image.NEAREST)
    if out.size != (w, h):
        full = Image.new("RGBA", (w, h)); full.paste(out, (0, 0)); out = full
    return out
