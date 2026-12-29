"""interface-16-exact -> assets/ui/hud_i5/vat-*.png: half size (3 px per pt, like the other parts), whole canvas 670 x 620 inside the 16 px clear border every hud_i5 part has (HudI5.tex takes it off).
  python tools/vat_window_install.py <interface-16-exact folder>"""
import os, sys
import numpy as np
from PIL import Image
S = sys.argv[1]; PAD = lambda im: (lambda o: (o.paste(im, (16, 16)), o)[1])(Image.new(im.mode, (im.width + 32, im.height + 32))); O = "assets/ui/hud_i5/"; N = {"back-wall": "vat-wall", "glass": "vat-glass", "frame": "vat-frame", "name-plate": "vat-plate"}
for a in ["vex", "null", "bloom", "ember", "aegis"]: N["goo-back-" + a] = "vat-back-" + a; N["goo-front-" + a] = "vat-front-" + a
for n, t in N.items():
    v = np.asarray(Image.open(os.path.join(S, n + ".png")).convert("RGBA")).astype(float); a = v[..., 3:] / 255; h = lambda q: q.reshape(620, 2, 670, 2, -1).mean((1, 3))
    c, k = h(v[..., :3] * a), h(a); rgb = np.where(k > 0, c / np.maximum(k, 1e-6), 0); PAD(Image.fromarray(np.dstack([rgb, k * 255]).round().clip(0, 255).astype(np.uint8), "RGBA")).save(O + t + ".png", optimize=True)
for a in ["vex", "null", "bloom", "ember", "aegis"]: PAD(Image.open(os.path.join(S, "flow-%s.png" % a)).resize((64, 192), Image.LANCZOS)).save(O + "vat-flow-%s.png" % a, optimize=True)
PAD(Image.open(os.path.join(S, "flow-streaks.png"))).save(O + "vat-streaks.png", optimize=True)
