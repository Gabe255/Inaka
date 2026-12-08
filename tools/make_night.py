"""Makes day and night versions of a sunset scene.
python3 -I tools/make_night.py NAME  (reads assets/scenes/src/NAME.jpg)"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

def sky_mask(a):
    """Sky = smooth region connected to the top edge."""
    h, w, _ = a.shape
    sm = np.array(Image.fromarray(a).filter(ImageFilter.GaussianBlur(2))).astype(float)
    grad = np.abs(np.diff(sm.sum(2), axis=0, prepend=0)) + np.abs(np.diff(sm.sum(2), axis=1, prepend=0))
    # sky is bright-ish, pink/purple/orange and fairly smooth; stop at dark wires/buildings
    lum = sm.mean(2)
    cand = (grad < 40) & (lum > 120) & (sm[..., 2] > 110)
    cand[: int(h * 0.62)] |= False
    lab, n = ndimage.label(cand)
    top = set(np.unique(lab[0])) - {0}
    m = np.isin(lab, list(top))
    m = ndimage.binary_closing(m, iterations=4)
    m = ndimage.binary_fill_holes(m) & (np.arange(h)[:, None] < h * 0.75)
    return ndimage.gaussian_filter(m.astype(float), 1.2)

def lights(a, sky):
    f = a.astype(float); r, g, b = f[..., 0], f[..., 1], f[..., 2]
    lum = f.mean(2)
    warm = (r > 200) & (g > 150) & (r > b + 30) & (lum > 175)
    neon = (np.maximum(np.maximum(r, g), b) > 200) & ((np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) > 90)
    m = (warm | neon).astype(float) * (1 - sky)
    m = ndimage.binary_opening(m > 0.5, iterations=1).astype(float)
    return m

def night_sky(h, w, seed=1):
    y = np.linspace(0, 1, h)[:, None, None]
    top = np.array([16, 18, 48]); bot = np.array([70, 52, 110])
    s = np.broadcast_to(top * (1 - y) + bot * y, (h, w, 3)).copy()
    rnd = np.random.default_rng(seed)
    for _ in range(int(w * h / 5000)):
        sx, sy = rnd.integers(0, w), rnd.integers(0, int(h * 0.55))
        k = rnd.uniform(0.5, 1); s[sy:sy + 2, sx:sx + 2] = 255 * k
    return s

SCENES = {  # name: (boxes where sunset glow must NOT count as a light, indoor, lowest sky line)
    "home_street": ([(700, 200, 910, 450), (880, 150, 1250, 330)], False, 0.27),
    "neon_street": ([(560, 260, 760, 470)], False, 0.30),
    "ramen_street": ([(570, 260, 750, 430)], False, 0.44),
    "shrine": ([(570, 260, 760, 430)], False, 0.45),
    "station": ([(560, 280, 760, 420)], False, 0.52),
    "cafe": ([(900, 130, 1344, 560), (470, 200, 900, 520)], True, 0.2),
    "room_sunset": ([(380, 150, 960, 440)], True, 0.2),
}

def make(name):
    boxes, indoor, sky_line = SCENES.get(name, ([], False, 0.3))
    src = Image.open(f"{ROOT}/assets/scenes/src/{name}.jpg").convert("RGB")
    a = np.array(src); h, w, _ = a.shape
    f = a.astype(float); r, g, b = f[..., 0], f[..., 1], f[..., 2]
    yy = np.arange(h)[:, None] / h
    mx = f.max(2); mn = f.min(2)
    warm = (r > 205) & (g > 165) & (b < 185) & (r - b > 55)
    neon = (mx > 210) & (mx - mn > 110) & (b > 150) & (g < 150)  # pink/blue/purple neon
    li = ((warm | neon) & (yy > sky_line))
    for (x0, y0, x1, y1) in boxes:
        li[y0:y1, x0:x1] = False
    li = li.astype(float)
    li = ndimage.binary_opening(li > 0.5, iterations=1).astype(float)
    li = ndimage.gaussian_filter(li, 0.8)[..., None]
    # night: whole picture darker and bluer; sky becomes a dusky night sky
    top = np.clip(1 - yy / 0.6, 0, 1)[..., None]
    k = np.array([0.55, 0.52, 0.70]) if indoor else np.array([0.32, 0.31, 0.52])
    n = f * k + np.array([8, 6, 22])
    for (x0, y0, x1, y1) in (boxes[:1] if indoor else []):  # windows go night-blue
        n[y0:y1, x0:x1] = f[y0:y1, x0:x1] * np.array([0.22, 0.22, 0.42]) + np.array([6, 6, 24])
    if not indoor:
        n = n * (1 - 0.35 * top) + np.array([14, 14, 40]) * 0.35 * top
    glow = ndimage.gaussian_filter(li[..., 0], 8)[..., None]
    glow2 = ndimage.gaussian_filter(li[..., 0], 30)[..., None]
    n = n * (1 - li) + f * 1.08 * li
    n += glow * np.array([255, 200, 140]) * 0.55 + glow2 * np.array([255, 170, 150]) * 0.45
    rnd = np.random.default_rng(3)
    dark = n.mean(2)
    for _ in range(int(w * h / 3500)):
        sx, sy = rnd.integers(0, w - 2), rnd.integers(0, int(h * 0.3))
        if not indoor and dark[sy, sx] < 70 and abs(f[sy, sx].mean() - f[min(h-1, sy + 6), sx].mean()) < 12:
            n[sy:sy + 2, sx:sx + 2] = 235 * rnd.uniform(0.6, 1)
    night = Image.fromarray(n.clip(0, 255).astype("uint8"))
    # day: cooler, brighter, less pink
    t = np.clip(1 - yy / 0.5, 0, 1)[..., None] ** 0.8
    dd = f * np.array([0.93, 1.0, 1.04]) + np.array([2, 10, 16])
    blue = np.array([150, 190, 240]) * (0.55 + 0.45 * f.mean(2, keepdims=True) / 255)
    dd = dd * (1 - 0.72 * t) + blue * 0.72 * t
    day = Image.fromarray(dd.clip(0, 255).astype("uint8"))
    os.makedirs(f"{ROOT}/assets/scenes/{name}", exist_ok=True)
    src.save(f"{ROOT}/assets/scenes/{name}/sunset.jpg", quality=92)
    night.save(f"{ROOT}/assets/scenes/{name}/night.jpg", quality=92)
    day.save(f"{ROOT}/assets/scenes/{name}/day.jpg", quality=92)
    Image.fromarray((li[..., 0] * 255).astype("uint8")).save(f"{ROOT}/assets/scenes/{name}/lights_mask.png")

if __name__ == "__main__":
    for n in sys.argv[1:]:
        make(n); print("done", n)
