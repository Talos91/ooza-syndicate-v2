"""python compose.py <game root> <work dir>: baked data -> the stand-in paint files (display values, sRGB as painted)."""
import sys, numpy as np
from PIL import Image, ImageFilter
R, W = sys.argv[1:3]
srgb = lambda x: np.where(x <= .0031308, 12.92 * x, 1.055 * np.clip(x, 1e-9, None) ** (1 / 2.4) - .055)
def structure(M):
    b = np.load(f"{W}/{M}_bake.npy"); c = srgb(np.clip(b, 0, None)); c = np.where(c < .42, .42 * (np.clip(c, 0, 1) / .42) ** 1.45, .42 + (c - .42) * 1.18)      # cartoon contrast: darker darks, lighter lights
    c = np.where(c > .72, .72 + .28 * np.tanh((c - .72) / .28), c)
    c = np.clip(c, 14 / 255, 1); Image.fromarray((c * 255).round().astype('u1')).save(W + f"/{M}_paint.png")
# painted hue today (Mats.V4_BODY_HUE), and the five goo steps: dark underside -> light top
HUE = {"vex": (.537, [[6, 66, 122], [12, 128, 190], [34, 182, 232], [110, 224, 252], [196, 246, 255]]), "null": (.912, [[84, 4, 62], [160, 14, 112], [226, 40, 160], [252, 118, 204], [255, 206, 238]]),
       "bloom": (.203, [[44, 74, 4], [92, 140, 10], [150, 208, 30], [204, 244, 96], [240, 255, 190]]), "ember": (.070, [[110, 28, 4], [184, 66, 8], [242, 116, 24], [255, 172, 88], [255, 226, 186]]),
       "solar": (.131, [[116, 66, 4], [188, 120, 8], [244, 180, 24], [255, 216, 92], [255, 242, 190]])}
def rs(a, n): return np.asarray(a.resize((n, n), Image.LANCZOS)).astype(float) / 255
def unit(f, n=512):
    d = rs(Image.open(f"{R}/assets/units/{f}_texture_diffuse.png").convert("RGB"), n); t = rs(Image.open(f"{R}/assets/units/{f}_tint.png").convert("RGB"), n)[..., 0]
    b = np.load(f"{W}/{f}_bake.npy"); ao, up, h = b[..., 0], b[..., 1], np.clip(b[..., 2], 0, 1)
    mx, mn = d.max(-1), d.min(-1); s = (mx - mn) / np.maximum(mx, 1e-3); r, g, bl = d[..., 0], d[..., 1], d[..., 2]; k = np.maximum(mx - mn, 1e-3)
    hue = np.where(mx == r, (g - bl) / k % 6, np.where(mx == g, (bl - r) / k + 2, (r - g) / k + 4)) / 6
    base = HUE[f][0]; dh = np.abs((hue - base + .5) % 1 - .5)
    goo = np.clip((.048 - dh) / .012, 0, 1) * np.clip((s - .4) / .15, 0, 1) * np.clip((mx - .3) / .15, 0, 1); goo = np.maximum(goo, t)
    if f != "vex": goo = np.where((np.abs(hue - .52) < .07) & (s > .45) & (mx > .35), 1, goo)      # rests of the old cyan glow strip: goo like the strip round them
    if f == "bloom": goo = np.where((mx > .5) & (np.abs(hue - .19) < .09) & (bl < .88 * mx) & (g >= r * .97), 1, goo)      # highlights baked into the old picture: the game adds its own
    # goo: light top, dark underside (from above only, so it holds for every heading), crevices darker in the same colour
    lit = np.clip(-.04 + .56 * up ** 1.7 + .26 * h, 0, 1) * (.45 + .55 * np.clip(ao, 0, 1) ** 1.2)
    stops = np.array(HUE[f][1]) / 255; x = np.clip(lit, 0, 1) * 4; i = np.minimum(x.astype(int), 3); fr = (x - i)[..., None]
    g3 = stops[i] * (1 - fr) + stops[i + 1] * fr
    gear = np.clip((d - .5) * 1.25 + .5, 0, 1) * (.62 + .5 * up)[..., None] * (.5 + .5 * np.clip(ao, 0, 1))[..., None]
    eye = (mx > .75) & (s < .3); gear = np.where(eye[..., None], np.clip(d * 1.08, 0, 1), gear)
    out = gear * (1 - goo[..., None]) + g3 * goo[..., None]; Image.fromarray((np.dstack([np.clip(out, 0, 1), .25 + .75 * goo]) * 255).round().astype('u1')).save(f"{W}/{f}_paint.png")
    print(f, "goo share", goo.mean().round(2))
for m in sys.argv[3:] or ["VatT1", "vex"]: unit(m) if m in HUE else structure(m)
