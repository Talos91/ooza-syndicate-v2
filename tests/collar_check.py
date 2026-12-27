"""Is there ONE connector in the match? Finds the painted tube-collar at every place the game drew one (hud_i5_shots) and measures it: the size at which
the part itself fits the picture best. Parts lie 1-2 px over its ends, so its middle 10 px are compared.
  python tests/collar_check.py <dir> <sheet.png>      Rule: Daniele 2026-12-28. Exit 0 = seen everywhere, one size per picture (+- 1 px)."""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw
d, sheet = sys.argv[1], sys.argv[2]; bad = 0; tiles = []
part = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/ui/hud_i5/tube-collar.png")).convert("RGB").crop((16, 16, 32, 58))
TP = {}
for h in range(20, 48):
    w = max(round(16 * h / 42), 4); t = np.asarray(part.resize((w, h), Image.LANCZOS)).astype(float); c = max(round(3 * h / 42), 1); t = t[2:-2, c:-c]; TP[h] = (w, (t - t.mean()) / (t.std() + 1e-6))
def best(b, only=0):                                                # b: 80 x 80 round the place, the connector lying (its bands upright)
    r = (-1, 0, 0)
    for h, (w, t) in TP.items():
        if only and h != only: continue
        H, W = t.shape[:2]
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                y, x = 40 - H // 2 + dy, 40 - W // 2 + dx; q = b[y:y + H, x:x + W]; r = max(r, (float((t * (q - q.mean()) / (q.std() + 1e-6)).mean()), h, w))
    return r
for f in sorted(glob.glob(d + "/[1348]-*.collars.json")):
    name = os.path.basename(f)[:-13]; im = Image.open(f[:-13] + ".png").convert("RGB"); L = json.load(open(f)); hs = []; low = 1.0; seen = []
    for i, (x, y, deg) in enumerate(L):
        big = im.crop((round(x) - 70, round(y) - 70, round(x) + 70, round(y) + 70)).rotate(-90 if deg == 90 else deg, Image.BICUBIC)
        c, h, w = best(np.asarray(big.crop((30, 30, 110, 110))).astype(float)); low = min(low, c); hs.append(h); seen.append((c, big))
        if c < 0.75: print("FAIL", name, i, "no connector seen at", round(x), round(y), "fit %.2f" % c); bad += 1
        if name.startswith(("4-", "8-")): tiles.append((name, im.crop((int(x) - 60, int(y) - 60, int(x) + 60, int(y) + 60)), w, h))
    size = sorted(hs)[len(hs) // 2]                          # the slanted ones are read through a turned picture: the common size counts when it fits as well (0.01)
    hs = [size if c - best(np.asarray(b.crop((30, 30, 110, 110))).astype(float), size)[0] <= 0.01 else h for h, (c, b) in zip(hs, seen)]
    ok = max(hs) - min(hs) <= 2; bad += not ok
    print("PASS" if ok else "FAIL", name, "%d connectors" % len(L), "height %d..%d px" % (min(hs), max(hs)), "worst fit %.2f" % low)
n = 16; W = Image.new("RGB", (n * 160 + 10, ((len(tiles) + n - 1) // n) * 190 + 10), (20, 24, 30)); dr = ImageDraw.Draw(W)
for i, (nm, t, w, h) in enumerate(tiles):
    X, Y = 10 + i % n * 160, 10 + i // n * 190; W.paste(t.resize((150, 150), Image.LANCZOS), (X, Y)); dr.text((X, Y + 153), "%s\n%d x %d px" % (nm, w, h), fill=(230, 225, 210))
W.save(sheet); print("collar_check:", "PASS" if not bad else "%d FAILED" % bad); sys.exit(bad > 0)
