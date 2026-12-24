"""ARENA A, Astra's cartoon rock and platform sheets: small game copies (originals never touched).
python tools/arena_a/shrink_toon.py <.../arena A production/batch-1>  ->  assets/arena_a/rock-tile-c.png, platform-colour-c.png
The old rock mask draws the OLD cracks, so where wet collects (alpha) is derived from the new colour: the painted seams and the dark
hollows, matched to the old mask's mean and spread."""
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as nd
B, O = sys.argv[1], os.path.join(os.path.dirname(__file__), "..", "..", "assets", "arena_a")
c = Image.open(B + "/style-cartoon/rock-tile-colour-1024.png").convert("RGB"); L = np.asarray(c).astype(float) @ [.2126, .7152, .0722]
old = np.asarray(Image.open(B + "/style/rock-tile-mask-1024.png").getchannel("G")).astype(float)
g = lambda s: nd.gaussian_filter(L, s, mode=("nearest", "wrap"))
seam = np.clip((g(12) - g(1.2)) / (g(12) + 6), -.2, 1); flat = -(g(40) - g(110)) / (g(110) + 6); w = seam + .35 * flat
w = (w - w[:717].mean()) / w[:717].std() * min(old[:717].std(), 45) + old[:717].mean(); w = np.clip(w, 0, 255)
r = lambda a: round(float(np.corrcoef(a[:717].ravel(), L[:717].ravel())[0, 1]), 2)
print("wet mask: old mean %.0f std %.0f, new mean %.0f std %.0f; correlation with the new colour old %s new %s" % (old[:717].mean(), old[:717].std(), w[:717].mean(), w[:717].std(), r(old), r(w)))
c.putalpha(Image.fromarray((64 + w * .75).astype('u1'))); c.crop((0, 0, 1024, 717)).resize((1024, 512), Image.Resampling.LANCZOS).save(O + "/rock-tile-c.png")
Image.open(B + "/style-cartoon/platform-colour-2048x1024.png").convert("RGB").resize((1024, 512), Image.Resampling.BOX).save(O + "/platform-colour-c.png")
