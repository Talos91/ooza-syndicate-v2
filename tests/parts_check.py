"""python tests/parts_check.py <folder of tools/sheet_parts.py> [sheet prefix]: mirrors every symmetric part, reports the pixel difference (0, screws excepted),
round parts: the outline's distance from a true circle; no grey at the edges. With a prefix: all parts at 200 % on mid-grey, with their names."""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
D = sys.argv[1]; S = json.load(open(D + "/screws.json")); bad = 0; I = {os.path.basename(f)[:-4]: Image.open(f).convert("RGBA") for f in sorted(glob.glob(D + "/painted/*.png"))}
FREE = {"panel-tab", "quote-box", "key-map", "key-picture", "key-picture-lit", "tube-bend-90", "menu-tube-straight", "menu-tube-collar", "menu-sleeve", "porthole-glass"}   # not symmetric by their nature
def arr(n):
    a = np.asarray(I[n]).astype(int).copy(); a[..., :3] = a[..., :3] * a[..., 3:] // 255
    for x, y, r in S.get(n, []):
        Y, X = np.ogrid[:a.shape[0], :a.shape[1]]
        for cx in (x, a.shape[1] - 1 - x): a[(X - cx) ** 2 + (Y - y) ** 2 <= (r + 1.5) ** 2] = 0
    return a
PAIR = {"housing-left": "housing-right", "send-25": "send-50", "send-all": "send-75"}; back = {v: k for k, v in PAIR.items()}
for n in I:
    if n in FREE: print("free ", n); continue
    a = arr(n); b = arr(PAIR.get(n, back.get(n, n)))[:, ::-1]; e = int(abs(a - b).max()); bad += e > 0; print("PASS " if e == 0 else "FAIL ", n, "mirror difference", e, "(= mirror of %s)" % PAIR.get(n, back.get(n)) if n in PAIR or n in back else "")
for n in ("porthole", "portrait", "key-round", "chat-counter", "machine-ring", "send-centre"):
    a = np.asarray(I[n])[..., 3] / 255.0; c = a.shape[0] / 2; r = []
    for t in np.arange(0, 360, 3):
        q = np.arange(0, c, 0.25); v = a[np.clip((c + np.sin(np.radians(t)) * q).astype(int), 0, a.shape[0] - 1), np.clip((c + np.cos(np.radians(t)) * q).astype(int), 0, a.shape[0] - 1)]; r.append(q[v > 0.5].max())
    ok = max(r) - min(r) <= 1.5; bad += not ok; print("PASS " if ok else "FAIL ", n, "outline a circle within %.2f px" % (max(r) - min(r)))
print("parts_check:", "PASS" if not bad else "%d FAILED" % bad)
if len(sys.argv) > 2:
    f = ImageFont.truetype("arial.ttf", 26); W = 2700; x = y = 30; rowh = 0; im = Image.new("RGB", (W, 2700), (126, 126, 126)); dr = ImageDraw.Draw(im); k = 1
    for n in sorted(I, key=lambda n: (-I[n].height, n)):
        t = I[n].resize((I[n].width * 2, I[n].height * 2), Image.LANCZOS)
        if x + t.width > W: x = 30; y += rowh + 44; rowh = 0
        if y + t.height + 40 > 2700: im.save("%s-%d.png" % (sys.argv[2], k)); k += 1; im = Image.new("RGB", (W, 2700), (126, 126, 126)); dr = ImageDraw.Draw(im); x = y = 30; rowh = 0
        im.paste(t, (x, y), t); dr.text((x + 32, y + t.height - 14), n, fill=(255, 255, 255), font=f); x += t.width + 10; rowh = max(rowh, t.height)
    im.save("%s-%d.png" % (sys.argv[2], k)); print(k, "sheets")
sys.exit(bad > 0)
