"""Rebuild a reference painting on a true pixel grid: box-average to native size, limit the palette,
then clean isolated pixels so colour clusters read as hand-placed. Usage: ref_to_pixel.py SRC OUT [factor] [colours]"""
import sys
from PIL import Image
from collections import Counter

src, out = sys.argv[1], sys.argv[2]
f = int(sys.argv[3]) if len(sys.argv) > 3 else 4
n = int(sys.argv[4]) if len(sys.argv) > 4 else 40
im = Image.open(src).convert("RGB")
small = im.resize((im.width // f, im.height // f), Image.BOX)
q = small.quantize(colors=n, method=Image.Quantize.MEDIANCUT, kmeans=4, dither=Image.Dither.NONE).convert("RGB")
px = q.load(); W, H = q.size
for _ in range(2):  # a pixel unlike all 4 neighbours takes the most common neighbour colour
    src_px = q.copy().load()
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            nb = [src_px[x + 1, y], src_px[x - 1, y], src_px[x, y + 1], src_px[x, y - 1]]
            if src_px[x, y] not in nb:
                c, k = Counter(nb).most_common(1)[0]
                if k >= 3: px[x, y] = c
q.save(out.replace(".png", "_native.png"))
q.resize((W * f, H * f), Image.NEAREST).save(out)
