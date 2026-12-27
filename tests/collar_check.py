"""Is there ONE connector in the match? Measures each tube-collar in the pictures of hud_i5_shots (colour of the flat shape) and that no other one is there.
  python tests/collar_check.py <dir> <sheet.png>      Rule: Daniele 2026-12-28. Exit 0 = all the same size in each picture size, none loose."""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
d, sheet = sys.argv[1], sys.argv[2]; bad = 0; tiles = []
for f in sorted(glob.glob(d + "/[1348]-*.collars.json")):
    name = os.path.basename(f)[:-13]; im = Image.open(f[:-13] + ".png").convert("RGB"); a = np.asarray(im).astype(int); L = json.load(open(f)); sizes = []
    m = np.abs(a - [245, 139, 48]).sum(2) < 60; lab, _ = nd.label(m)
    for i, (x, y, deg) in enumerate(L):
        big = im.rotate(deg, Image.BICUBIC, center=(x, y)) if deg % 90 else im       # (a turned one: the picture turned back)
        b = np.asarray(big.crop((int(x) - 40, int(y) - 40, int(x) + 40, int(y) + 40))).astype(int); mm = np.abs(b - [245, 139, 48]).sum(2) < 110; l, n = nd.label(mm)
        k = l[34:47, 34:47]; k = np.bincount(k[k > 0]).argmax() if (k > 0).any() else 0
        if not k: print("FAIL", name, i, "no connector at", round(x), round(y)); bad += 1; continue
        z = nd.find_objects(l)[k - 1]; h, w = z[0].stop - z[0].start, z[1].stop - z[1].start
        if deg == 90: w, h = h, w
        sizes.append((w, h, deg % 90 != 0))
        if name.startswith(("4-", "8-")): tiles.append((name, im.crop((int(x) - 60, int(y) - 60, int(x) + 60, int(y) + 60)), w, h))
    flat = [s[:2] for s in sizes if not s[2]]; turned = [s[:2] for s in sizes if s[2]]
    ok = len(set(flat)) == 1 and all(abs(w - flat[0][0]) <= 2 and abs(h - flat[0][1]) <= 2 for w, h in turned)
    # any other piece of that colour and about that size = a loose one
    loose = 0; H, W = m.shape
    for z in nd.find_objects(lab):
        h, w = z[0].stop - z[0].start, z[1].stop - z[1].start; cx, cy = (z[1].start + z[1].stop) / 2, (z[0].start + z[0].stop) / 2
        if sorted((w, h)) == sorted(flat[0]) and min(np.hypot(cx - x, cy - y) for x, y, _ in L) > 6: loose += 1
    print("PASS" if ok and not loose else "FAIL", name, "%d connectors" % len(L), "upright and lying:", sorted(set(flat)), "turned:", turned, "loose: %d" % loose); bad += not ok or loose > 0
n = 16; W = Image.new("RGB", (n * 160 + 10, ((len(tiles) + n - 1) // n) * 190 + 10), (20, 24, 30)); dr = ImageDraw.Draw(W)
for i, (nm, t, w, h) in enumerate(tiles):
    X, Y = 10 + i % n * 160, 10 + i // n * 190; W.paste(t.resize((150, 150), Image.LANCZOS), (X, Y)); dr.text((X, Y + 153), "%s\n%d x %d px" % (nm, w, h), fill=(230, 225, 210))
W.save(sheet); print("collar_check:", "PASS" if not bad else "%d FAILED" % bad); sys.exit(bad > 0)
