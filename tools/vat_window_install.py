"""interface-16-exact -> assets/ui/hud_i5/vat-*.png: half size (3 px per pt, like the other parts), whole canvas 670 x 620 inside the 16 px clear border every hud_i5 part has (HudI5.tex takes it off).
  python tools/vat_window_install.py <interface-16-exact folder>"""
import os, sys
import numpy as np
from PIL import Image
S = sys.argv[1]; PAD = lambda im: (lambda o: (o.paste(im, (16, 16)), o)[1])(Image.new(im.mode, (im.width + 32, im.height + 32))); O = "assets/ui/hud_i5/"; N = {"back-wall": "vat-wall", "glass": "vat-glass", "frame": "vat-frame", "name-plate": "vat-plate"}
for a in ["vex", "null", "bloom", "ember", "aegis"]: N["goo-back-" + a] = "vat-back-" + a; N["goo-front-" + a] = "vat-front-" + a
# AEGIS (2026-12-29): the drawn goo is an olive yellow beside its unit. Same picture, light for light (r+g+b), in the unit's own measured golds.
GOLD = np.array([[0, 0, 0, 0], [120, 104, 50, 1], [230, 196, 106, 3], [290, 219, 133, 3], [325, 236, 152, 4], [375, 249, 170, 8], [460, 253, 194, 34], [560, 255, 219, 96], [765, 255, 252, 235]], float)
def gold(im, top=765):
    v = np.asarray(im.convert("RGBA")).astype(float); l = np.minimum(v[..., :3].sum(-1), top)   # top: the stream's base stays full gold, its shader adds the lights
    for i in range(3): v[..., i] = np.interp(l, GOLD[:, 0], GOLD[:, i + 1])
    return Image.fromarray(v.round().astype(np.uint8), "RGBA")
for n, t in N.items():
    im = Image.open(os.path.join(S, n + ".png")).convert("RGBA"); v = np.asarray(gold(im) if n.endswith("aegis") else im).astype(float); a = v[..., 3:] / 255; h = lambda q: q.reshape(620, 2, 670, 2, -1).mean((1, 3))
    c, k = h(v[..., :3] * a), h(a); rgb = np.where(k > 0, c / np.maximum(k, 1e-6), 0); PAD(Image.fromarray(np.dstack([rgb, k * 255]).round().clip(0, 255).astype(np.uint8), "RGBA")).save(O + t + ".png", optimize=True)
for a in ["vex", "null", "bloom", "ember", "aegis"]: PAD((lambda q: gold(q, 420) if a == "aegis" else q)(Image.open(os.path.join(S, "flow-%s.png" % a))).resize((64, 192), Image.LANCZOS)).save(O + "vat-flow-%s.png" % a, optimize=True)
PAD(Image.open(os.path.join(S, "flow-streaks.png"))).save(O + "vat-streaks.png", optimize=True)
