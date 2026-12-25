"""Cuts Astra's versus layers (approved, never edited) into the game's pieces.
  python tools/prep_versus_room.py <"Art direction 2026-12 - menus units first" folder>
OUT assets/ui/versus/: room (0.75 size), screen (with the overlord clipped into its glass), left / right platform, their lights (white, tinted in
the game), goo (the mask as alpha), unit_<faction> and keep_<faction> (what is never recoloured). Prints the RECTS / UNITS tables of scripts/versus_room.gd."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
S = sys.argv[1]; V = os.path.join(S, "versus-layers"); O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "versus"); os.makedirs(O, exist_ok=True)
op = lambda n: Image.open(os.path.join(V, n + ".png"))
def bbox(im, t=4):
    b = im.getchannel("A").point(lambda v: 255 * (v >= t)).getbbox(); return (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
def save(im, n, q=90): im.save(os.path.join(O, n + ".webp"), quality=q, method=6, alpha_quality=95); print("  %-12s %s %d kB" % (n, im.size, os.path.getsize(os.path.join(O, n + ".webp")) // 1024))
def cut(im, n):
    b = bbox(im); print('\t"%s": Rect2(%d, %d, %d, %d),' % (n, b[0], b[1], b[2] - b[0], b[3] - b[1])); save(im.crop(b), n)
save(op("01-room").convert("RGB").resize((2160, 1215), Image.LANCZOS), "room", 88)
scr = op("03-screen").convert("RGBA"); ov = op("09-overlord").convert("RGBA").resize((512, 256), Image.BOX); lay = Image.new("RGBA", scr.size); lay.paste(ov, (1186, 262))
a = np.asarray(lay).copy(); a[..., 3] = (a[..., 3].astype(int) * np.asarray(op("04-glass-mask").convert("L")).astype(int) // 255).astype("uint8"); scr.alpha_composite(Image.fromarray(a, "RGBA")); cut(scr, "screen")
for n, f in (("left", "05-platform-left"), ("right", "06-platform-right")):
    im = op(f).convert("RGBA"); a = np.asarray(im).copy(); a[:, 1440:] *= (n == "right"); a[:, :1440] *= (n == "left"); cut(Image.fromarray(a, "RGBA"), n)   # (stray alpha on the other half)
for n, f in (("light_left", "07-light-left"), ("light_right", "08-light-right")): cut(op(f).convert("RGBA"), n)
m = op("02-goo-mask").convert("L"); g = Image.new("RGBA", m.size, (255, 255, 255, 0)); g.putalpha(m); cut(g, "goo")

# The units: tight cut with their soft shadow, 556 px from head to feet. keep_<faction>: what the player's colour must NOT touch (white):
# eyes, glass and the copper crest by hand (shapes in px of the cut at 560 px high), the grey gear by its low saturation.
from scipy import ndimage as nd
E = lambda x, y, rx, ry: ("e", x, y, rx, ry)
A = lambda x, t, rx, h: [(x - rx, t), (x + rx, t)] + [(x + rx * np.cos(q), t + 3 + (h - 3) * np.sin(q)) for q in np.linspace(0, np.pi, 20)]   # a half-lidded eye
KEEP = {"vex": [E(172, 307, 101, 101), [(245, 270), (330, 271), (403, 276), (403, 342), (245, 346)]],
        "null": [[(98, 302), (214, 336), (206, 353), (124, 353)], [(248, 336), (354, 302), (337, 351), (260, 353)], E(409, 270, 35, 39)],
        "bloom": [E(206, 268, 27, 31), E(144, 350, 36, 37), E(275, 350, 34, 37)],
        "ember": [[(176, 292), (400, 292), (383, 333), (203, 333)], E(274, 232, 37, 46)],
        "solar": [A(152, 74, 35, 26), A(104, 132, 32, 25), A(194, 132, 32, 25), E(148, 299, 31, 36)]}
for f in ("vex", "null", "bloom", "ember", "solar"):
    h = Image.open(os.path.join(S, "source", "hero_%s.png" % f)).convert("RGBA"); al = h.getchannel("A")
    b = al.point(lambda v: 255 * (v > 20)).getbbox(); vis = al.point(lambda v: 255 * (v > 127)).getbbox(); k = 556.0 / (vis[3] - vis[1]); h = h.crop(b); old = 560.0 / h.height
    m = Image.new("L", (h.width * 2, h.height * 2)); d = ImageDraw.Draw(m); g = 2 / old
    for q in KEEP[f]:
        if q[0] == "e": d.ellipse([(q[1] - q[3]) * g, (q[2] - q[4]) * g, (q[1] + q[3]) * g, (q[2] + q[4]) * g], fill=255)
        else: d.polygon([(x * g, y * g) for x, y in q], fill=255)
    a = np.asarray(h).astype(float); mx = a[..., :3].max(-1); sat = (mx - a[..., :3].min(-1)) / np.maximum(mx, 1)
    gear = nd.binary_opening((sat < 0.42) & (mx < 190) & (a[..., 3] > 200), iterations=3); lab, n = nd.label(gear); sz = np.bincount(lab.ravel()); gear = nd.binary_closing(np.isin(lab, [j for j in range(1, n + 1) if sz[j] > 700]), iterations=4)
    keep = np.maximum(nd.gaussian_filter(nd.binary_dilation(gear, iterations=2).astype(float), 1.0), nd.gaussian_filter(np.asarray(m.resize(h.size, Image.BOX), float) / 255, 0.8))
    size = (round(h.width * k), round(h.height * k)); out = h.resize(size, Image.LANCZOS)
    y = round((vis[3] - b[1]) * k); xs = np.where((np.asarray(out.getchannel("A"))[y - 85:y] > 127).any(0))[0]
    print('\t"%s": Vector2(%.3f, %.3f),' % (f, (xs.min() + xs.max()) / 2 / out.width, y / out.height)); save(out, "unit_" + f, 92)
    save(Image.fromarray((keep * 255).astype("uint8")).resize((size[0] // 2, size[1] // 2), Image.BOX).convert("RGB"), "keep_" + f, 90)
