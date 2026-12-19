"""Builds the main cast from the protagonist's Denim sheet so everyone shares one style:
same chunky proportions, outline, shading and every animation frame. Each person gets new
inks, hair shape and outfit. python3 tools/cast_from_denim.py
Writes assets/characters/cast/<id>.png (1280x384, 64x96 cells, Denim layout) and <id>.tres."""
from PIL import Image
import os, re
ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "assets/characters/denim/denim.png")
OUT = os.path.join(ROOT, "assets/characters/cast")
CW, CH, COLS = 64, 96, 20
def h(s): s = s.lstrip("#"); return tuple(int(s[i:i+2], 16) for i in (0, 2, 4)) + (255,)
OUTLINE = h("14121d")
HAIR = [h("25232c"), h("38363e"), h("494652")]           # dark, mid, light
WHITE = [h("a9b1c0"), h("d9e0e8"), h("fffaf0")]
HOOD = [h("19233e"), h("243459"), h("354764")]
JEAN = [h("35496c"), h("536d89"), h("7995af")]
YELLOW = [h("edae20"), h("ffdf52")]
SEATED, PHONE, WAVE, INTERACT = 16, 17, 18, 19

CAST = {
	"daichi": dict(hair=["9b98ab", "cfcddc", "f6f5fb"], top=["9a3d18", "d2601f", "f29440"], shirt=["c89620", "f0c23a", "ffe27a"],
		bottom=["24242c", "34343e", "4c4c58"], shoes=["8a8f9c", "c9ced8", "f7f7f7"], bag=["1f1f27", "2e2e38", "44444f"], accent=["d2601f", "f29440"]),
	"fumi": dict(hair=["7f7c8b", "aeabba", "dedce6"], top=["9a7c5c", "c2a481", "e4d1b2"], shirt=["5a3e2e", "74523e", "8f6a52"],
		bottom=["434c34", "5b6747", "7b8964"], shoes=["4f3526", "6f4d39", "8f684f"], bag=["6b4630", "8c5f40", "ad7c57"], accent=["c9a24a", "e8c66e"],
		bun=True),
	"hana": dict(hair=["a35a6e", "d48a9d", "f3b9c6"], top=["38251f", "523831", "6d4b41"], shirt=["c9c3c9", "e8e3e8", "fffafc"],
		bottom=["3c2621", "553730", "6e4a41"], shoes=["452c22", "634034", "80574a"], bag=["8c5a4a", "b27a66", "d39c86"], accent=["e46b8a", "ff9fb6"],
		long=16, beret=["7b5446", "9f725f", "c0947f"]),
	"mika": dict(hair=["7d7f99", "aeb0c8", "dcdeee"], top=["17171e", "24242d", "373743"], shirt=["c9ccd6", "e8eaf0", "fdfdff"],
		bottom=["1e1e26", "2b2b35", "40404c"], shoes=["8a8f9c", "c9ced8", "f7f7f7"], bag=["24242d", "373743", "4d4d5b"], accent=["d94a4a", "f07a7a"],
		long=7),
	"ren": dict(hair=["161b33", "222a4c", "323d69"], top=["a89870", "d2c398", "eee2bf"], shirt=["262833", "343744", "474b5c"],
		bottom=["1b2442", "28345f", "3a4a80"], shoes=["8a8f9c", "c9ced8", "f7f7f7"], bag=["262833", "343744", "474b5c"], accent=["3fa7a2", "7fd8d2"],
		phones=["24242c", "3a3a44", "565663"]),
}

def cell_row(y): return y // CH
def ramp(spec, i): return h(spec[i])

def head_bottom(img, cx, cy):
	"""Lowest row (inside the cell) that still holds hair inks above the shoulders."""
	px = img.load(); last = 30
	for y in range(8, 50):
		for x in range(CW):
			if px[cx + x, cy + y] in HAIR: last = max(last, y)
	return min(last, 46)

def recolour(src, spec):
	img = src.copy(); px = img.load(); W, H = img.size
	for cy in range(0, H, CH):
		row = cy // CH
		for cx in range(0, W, CW):
			col = cx // CW
			hb = head_bottom(src, cx, cy)
			for y in range(CH):
				for x in range(CW):
					c = px[cx + x, cy + y]
					if c[3] == 0 or c == OUTLINE: continue
					yy = y
					head = yy <= hb + 1
					new = None
					if c in HAIR:
						if head: new = ramp(spec["hair"], HAIR.index(c))
					elif c in WHITE:
						i = WHITE.index(c)
						if head and yy < 50:
							new = ramp(spec["phones"], i) if "phones" in spec else ramp(spec["hair"], [0, 1, 1][i])
						elif yy >= 82: new = ramp(spec["shoes"], i)
						elif row == 0 and col not in (SEATED,): new = ramp(spec["shirt"], i)
						else: new = ramp(spec["bag"], i) if row != 0 else ramp(spec["shirt"], i)
					elif c in HOOD:
						i = HOOD.index(c)
						new = ramp(spec["bottom"], 0) if (yy >= 68 and i == 2) else ramp(spec["top"], i)
					elif c in JEAN:
						i = JEAN.index(c)
						if head: new = ramp(spec["phones"], i) if "phones" in spec else ramp(spec["hair"], [0, 1, 1][i])
						else: new = ramp(spec["bottom"], i)
					elif c in YELLOW:
						new = ramp(spec["accent"], YELLOW.index(c))
					if new: px[cx + x, cy + y] = new
	if "phones" not in spec: _merge_band(img, src, spec)
	return img

def _merge_band(img, src, spec):
	"""Without headphones, the old band's inner outline would read as a line through the hair."""
	px = img.load(); spx = src.load(); W, H = img.size
	dark = ramp(spec["hair"], 0)
	for cy in range(0, H, CH):
		for cx in range(0, W, CW):
			hb = head_bottom(src, cx, cy)
			for y in range(1, min(hb + 2, CH - 1)):
				for x in range(1, CW - 1):
					if spx[cx + x, cy + y] != OUTLINE: continue
					n = [spx[cx + x + dx, cy + y + dy] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
					if all(c[3] > 0 for c in n) and any(c in WHITE or c in JEAN for c in n) and not any(c in (h("ffd09d"), h("e9a977"), h("b97759")) for c in n):
						px[cx + x, cy + y] = dark

def outline_new(px, cx, cy, added):
	for (x, y) in list(added):
		for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			nx, ny = x + dx, y + dy
			if 0 <= nx < CW and 0 <= ny < CH and (nx, ny) not in added and px[cx + nx, cy + ny][3] == 0:
				px[cx + nx, cy + ny] = OUTLINE

def hair_box(spx, cx, cy):
	"""Hair extent from the source sheet's hair inks: (x0, x1, top, bottom, x0_face, x1_face)."""
	xs, ys = [], []
	for y in range(4, 50):
		for x in range(CW):
			if spx[cx + x, cy + y] in HAIR: xs.append(x); ys.append(y)
	if not xs: return None
	y0, y1 = min(ys), max(ys)
	fy = max(y0, y1 - 6)
	row = [x for x in range(CW) if spx[cx + x, cy + fy] in HAIR or spx[cx + x, cy + fy] == OUTLINE]
	fx0, fx1 = (min(row), max(row)) if row else (min(xs), max(xs))
	return min(xs), max(xs), y0, y1, fx0, fx1

def add_shapes(img, spec, src):
	px = img.load(); spx = src.load(); W, H = img.size
	dark, mid, light = (ramp(spec["hair"], i) for i in range(3))
	for cy in range(0, H, CH):
		row = cy // CH
		for cx in range(0, W, CW):
			col = cx // CW
			box = hair_box(spx, cx, cy)
			if not box: continue
			x0, x1, y0, y1, fx0, fx1 = box
			added = set()
			def put(x, y, c):
				if 0 <= x < CW and 0 <= y < CH:
					px[cx + x, cy + y] = c; added.add((x, y))
			# long hair / bob: strands down the sides (front), behind (sides), a panel (back)
			L = spec.get("long", 0)
			if L and col != SEATED:
				top = y1 - 10
				if row == 0:
					for y in range(top, y1 + L):
						for k in range(3):
							put(fx0 + k, y, dark if k == 0 else mid)
							put(fx1 - k, y, dark if k == 0 else mid)
				elif row in (1, 2):
					edge = fx1 if row == 1 else fx0
					step = -1 if row == 1 else 1
					for y in range(top, y1 + L):
						for k in range(6):
							put(edge + step * k, y, dark if k == 0 or (k == 3 and y % 4 == 0) else mid)
				else:
					for y in range(top, y1 + L):
						for x in range(fx0 + 1, fx1):
							put(x, y, light if (y < top + 2 and (x - fx0) % 4 == 1) else dark if (x - fx0) % 5 == 0 and y > top + 3 else mid)
			if spec.get("bun"):
				mx = (x0 + x1) // 2 + (3 if row == 1 else -3 if row == 2 else 0)
				for y in range(y0 - 7, y0 + 1):
					for x in range(mx - 4, mx + 5):
						if (x - mx) ** 2 + (y - (y0 - 3)) ** 2 <= 17:
							put(x, y, light if x < mx and y < y0 - 3 else mid)
			if spec.get("beret"):
				b = [ramp(spec["beret"], i) for i in range(3)]
				cxm = (fx0 + fx1) / 2 + (2 if row == 1 else -2 if row == 2 else 1)
				rx, ry = (fx1 - fx0) * 0.42, 5.0
				for y in range(int(y0 - 4), int(y0 + 6)):
					for x in range(int(cxm - rx - 1), int(cxm + rx + 2)):
						if ((x - cxm) / rx) ** 2 + ((y - (y0 + 5)) / (ry + 4)) ** 2 <= 1 and y <= y0 + 5:
							put(x, y, b[2] if y < y0 - 1 else b[1] if y < y0 + 4 else b[0])
				put(int(cxm), int(y0 - 5), b[0])
			outline_new(px, cx, cy, added)
			# skirt: fill between the legs from the hips to above the knee, with a hem
			if spec.get("skirt") and col not in (SEATED,):
				bot = [ramp(spec["bottom"], i) for i in range(3)]
				hip = None
				for y in range(56, 74):
					if any(px[cx + x, cy + y] in bot for x in range(CW)): hip = y; break
				if hip is None: continue
				hem = hip + 13
				sk = set()
				for y in range(hip, hem):
					xs = [x for x in range(CW) if px[cx + x, cy + y] in bot or px[cx + x, cy + y] in [ramp(spec["top"], i) for i in range(3)]]
					if len(xs) < 2: continue
					a, z = min(xs) - (y - hip) // 4, max(xs) + (y - hip) // 4
					for x in range(a, z + 1):
						if 0 <= x < CW:
							px[cx + x, cy + y] = bot[2] if x == a + 1 else bot[0] if (y == hem - 1 or x == z - 1) else bot[1]
							sk.add((x, y))
				for (x, y) in list(sk):
					for dx, dy in ((1, 0), (-1, 0), (0, 1)):
						nx, ny = x + dx, y + dy
						if (nx, ny) not in sk and 0 <= nx < CW and ny < CH and (px[cx + nx, cy + ny][3] == 0 or ny == hem):
							if px[cx + nx, cy + ny] not in (OUTLINE,) and (px[cx + nx, cy + ny][3] == 0 or ny == hem):
								px[cx + nx, cy + ny] = OUTLINE
	return img

def main():
	src = Image.open(SRC).convert("RGBA")
	tres = open(os.path.join(ROOT, "assets/characters/denim/denim.tres")).read()
	for name, spec in CAST.items():
		img = add_shapes(recolour(src, spec), spec, src)
		img.save(os.path.join(OUT, name + ".png"))
		t = tres.replace("res://assets/characters/denim/denim.png", "res://assets/characters/cast/%s.png" % name)
		t = re.sub(r'uid="uid://[^"]+"', "", t)
		open(os.path.join(OUT, name + ".tres"), "w").write(t)
	print("ok")
main()
