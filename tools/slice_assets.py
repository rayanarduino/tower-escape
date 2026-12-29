#!/usr/bin/env python3
"""Fetches the realistic street's assets from Poly Haven (CC0) and draws its decals.
  python3 tools/slice_assets.py decals          draw assets/slice/decals (original work, numpy + Pillow)
  python3 tools/slice_assets.py fetch           download what SCANS, SKY and MODELS name, checked against Poly Haven's md5
  python3 tools/slice_assets.py measure         average colour of each scan (StreetKit.SCAN) and where the sun is in the sky (SliceStreet.SKY_SUN)
"""
import hashlib, json, os, sys, urllib.request
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "slice")
# role in the kit -> Poly Haven id
SCANS = {"plaster": "painted_plaster_wall", "timber": "rough_wood", "plank": "fine_grained_wood", "stone": "white_sandstone_blocks_02", "slab": "rough_concrete", "roof": "clay_roof_tiles_03", "cobble": "cobblestone_floor_08"}
SKY = "kloofendal_48d_partly_cloudy_puresky"
MODELS = ["wine_barrel_01", "wooden_crate_01", "wicker_basket_02", "planter_pot_clay", "planter_box_01", "street_lamp_01"]

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()
def files(i): return json.loads(get("https://api.polyhaven.com/files/" + i))
def save(f, path):
    path = os.path.normpath(path)
    if not path.startswith(os.path.normpath(OUT)): raise SystemExit("refusing to write outside assets/slice: " + path)
    if os.path.exists(path) and hashlib.md5(open(path, "rb").read()).hexdigest() == f["md5"]: return
    b = get(f["url"])
    if hashlib.md5(b).hexdigest() != f["md5"]: raise SystemExit("bad checksum: " + f["url"])
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, "wb").write(b); print(len(b) // 1024, "KB", os.path.relpath(path, OUT))
def fetch():
    for role, i in SCANS.items():
        f = files(i)
        for src, dst in (("Diffuse", "diff"), ("nor_gl", "nor"), ("arm", "arm")): save(f[src]["2k"]["jpg"], f"{OUT}/tex/{role}_{dst}.jpg")
    if SKY: save(files(SKY)["hdri"]["2k"]["hdr"], f"{OUT}/hdri/sky_day_2k.hdr")
    for m in MODELS:
        g = files(m)["gltf"]["2k"]["gltf"]; save(g, f"{OUT}/props/{m}/{m}.gltf")
        for rel, f in g["include"].items(): save(f, f"{OUT}/props/{m}/{rel}")

# ---- decals: grey-brown marks with soft alpha, drawn from layered noise
def noise(n, cells, rng, sx=1, sy=1):
    o = np.zeros((n, n)); amp = 1.0; tot = 0
    for k in range(5):
        c = cells * 2 ** k; g = (rng.random((max(2, int(c * sy)), max(2, int(c * sx)))) * 255).astype(np.uint8); g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
        o += np.asarray(Image.fromarray(g).resize((n, n), Image.BICUBIC), float) / 255 * amp; tot += amp; amp *= .55
    return o / tot
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def out(name, rgb, a, n=512):
    y, x = np.mgrid[0:n, 0:n] / (n - 1); edge = step(0, .16, np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))); im = np.dstack([np.clip(rgb, 0, 1), np.clip(a * edge, 0, 1)]); os.makedirs(OUT + "/decals", exist_ok=True); Image.fromarray((im * 255).astype(np.uint8)).save(f"{OUT}/decals/{name}.png", optimize=True)
def decals():
    n = 512; rng = np.random.default_rng(7); y, x = np.mgrid[0:n, 0:n] / (n - 1); col = lambda c, k: np.array(c)[None, None, :] * (.75 + .5 * k[..., None])
    s = noise(n, 6, rng, 5, .35); out("stain", col((.42, .37, .30), noise(n, 8, rng)), step(.46, .72, s) * (1 - y) ** 1.2 * step(0, .08, y) * .85)
    m = noise(n, 5, rng); out("moss", col((.30, .36, .16), noise(n, 24, rng)), step(.50, .62, m + .22 * (y - .5) + .10 * noise(n, 40, rng) - .05))
    p = noise(n, 3, rng); d = np.hypot(x - .5, y - .5); out("patch", col((.70, .66, .58), noise(n, 20, rng)), step(.36, .30, d + (p - .5) * .5) * .75)
    im = Image.new("L", (n * 2, n * 2)); dr = ImageDraw.Draw(im)
    def crack(px, py, a, w, L):
        for _ in range(L):
            a += rng.normal(0, .33); qx = px + np.cos(a) * 16; qy = py + np.sin(a) * 16; dr.line((px, py, qx, qy), fill=255, width=max(1, int(w))); px, py = qx, qy; w *= .985
            if w > 2 and rng.random() < .11: crack(px, py, a + rng.choice([-1, 1]) * rng.uniform(.5, 1.1), w * .6, L // 2)
    crack(n * .8, n * .2, 1.5, 6, 85); c = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)).resize((n, n), Image.LANCZOS), float) / 255; out("crack", col((.24, .21, .18), noise(n, 20, rng)), c * .9)
def measure():
    for f in sorted(os.listdir(OUT + "/tex")):
        if f.endswith("_diff.jpg"):
            a = (np.asarray(Image.open(f"{OUT}/tex/{f}").convert("RGB"), float) / 255) ** 2.2; m = a.reshape(-1, 3).mean(0) ** (1 / 2.2); print(f, "#%02x%02x%02x" % tuple(int(round(v * 255)) for v in m), "spread %.3f" % (a.mean(2).std() / a.mean()))
    d = open(OUT + "/hdri/sky_day_2k.hdr", "rb").read(); i = d.index(b"\n\n") + 2; j = d.index(b"\n", i); q = d[i:j].split(); h, w = int(q[1]), int(q[3]); p = j + 1; E = np.zeros((h, w)); G = np.zeros((h, w))
    for r in range(h):      # run-length coded RGBE rows
        p += 4; row = np.zeros((4, w), np.uint8)
        for c in range(4):
            k = 0
            while k < w:
                t = d[p]; p += 1
                if t > 128: row[c, k:k + t - 128] = d[p]; p += 1; k += t - 128
                else: row[c, k:k + t] = np.frombuffer(d, np.uint8, t, p); p += t; k += t
        E[r] = row[3]; G[r] = row[1]
    L = G * np.exp2(E - 136); a, b = np.unravel_index(L.argmax(), L.shape); lit = L > L.max() * .5; ys, xs = np.nonzero(lit); print("sun: column %.4f of the width, height %.1f degrees, peak %.0f, %d pixels; mean %.3f" % (xs.mean() / w, 90 - 180 * (ys.mean() + .5) / h, L.max(), lit.sum(), L.mean()))
if __name__ == "__main__":
    for a in sys.argv[1:]: {"decals": decals, "fetch": fetch, "measure": measure}[a]()
