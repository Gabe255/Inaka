"""Colour grade that pulls the game's palette toward the director's reference paintings
(docs/VISUAL_REFERENCES.md). Per-channel histogram match from an in-game render to the
reference at the same time of day, softened. python3 tools/reference_grade.py RENDER_DIR
Writes assets/fx/grade_curves.png: 256 x 4, rows = day, sunset, night, indoor (RGB curves)."""
import sys, os, numpy as np
from PIL import Image
ROOT = os.path.join(os.path.dirname(__file__), "..")
RENDERS = sys.argv[1]
PAIRS = [("day.png", "assets/scenes/home_street/day.jpg"), ("sunset.png", "assets/scenes/home_street/sunset.jpg"),
         ("night.png", "assets/scenes/home_street/night.jpg"), ("cafe.png", "assets/scenes/cafe/day.jpg")]
STRENGTH = [0.65, 0.6, 0.55, 0.5]
rows = []
for (render, ref), k in zip(PAIRS, STRENGTH):
	s = np.asarray(Image.open(os.path.join(RENDERS, render)).convert("RGB"))[120:, :].astype(np.float32)  # skip the HUD strip
	r = np.asarray(Image.open(os.path.join(ROOT, ref)).convert("RGB")).astype(np.float32)
	row = []
	for c in range(3):
		sh = np.histogram(s[..., c], 256, (0, 256))[0].cumsum(); sh = sh / sh[-1]
		rh = np.histogram(r[..., c], 256, (0, 256))[0].cumsum(); rh = rh / rh[-1]
		m = np.interp(sh, rh, np.arange(256))
		m = np.arange(256) + (m - np.arange(256)) * k
		m = np.maximum.accumulate(np.clip(m, 0, 255))
		row.append(m)
	rows.append(np.stack(row, -1))
img = np.stack(rows, 0).astype(np.uint8)        # 4 x 256 x 3
Image.fromarray(img, "RGB").save(os.path.join(ROOT, "assets/fx/grade_curves.png"))
print("ok", img.shape)
