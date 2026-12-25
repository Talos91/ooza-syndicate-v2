"""LIVING UNIT PORTRAITS (match top bar, 2026-12-25): one 512 x 256 atlas per faction from the approved hero pictures.
  python tools/prep_unit_faces.py <References root> [debug.png]
IN   UI direction 2026-12 - 3.0 remake/round-03-life/delivery/H1/HERO-<F>.png (1200 x 1500, never changed)
OUT  assets/ui/unit_faces/<faction>.webp:
     left  256 x 256  the unit cut out of its room, its eyes and mouth painted away (the game tints this half to the player's colour)
     right 256 x 256  its eyes (never tinted), packed at the places UnitFace.RIG names, and a soft round glow at (448, 192);
     a solid white patch in the top outer corner of each half
Art space = px of the hero picture from (250, 230): 720 x 720, drawn at 256 / 720. All numbers here and in unit_face.gd are art px."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = sys.argv[1]
SRC = os.path.join(ROOT, "UI direction 2026-12 - 3.0 remake", "round-03-life", "delivery", "H1", "HERO-%s.png")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "unit_faces")
X0, Y0, N, B = 250, 230, 720, 256
EK = 0.5                                             # eyes are packed at half size


def E(cx, cy, rx, ry):
    return ("e", cx, cy, rx, ry)


def P(*pts):
    return ("p", pts)


def A(cx, top, rx, h):
    """A half-lidded eye: flat top, round under."""
    return P((cx - rx, top), (cx + rx, top), *[(cx + rx * np.cos(t), top + 5 + (h - 5) * np.sin(t)) for t in np.linspace(0, np.pi, 24)])


# the ball behind VEX's iris, from light at the top to deeper at the foot, as painted
BALL = np.stack([np.interp(np.arange(N), [400, 495], c) for c in ((150, 97), (238, 227), (251, 247))], 1)[:, None, :]


# face = what is painted away (fill: a colour, None = from the skin round it); eyes = [cut shape, centre, atlas place]
F = {
    "vex": {"file": "VEX", "thr": 60, "cut": [(E(314, 440, 51, 51), BALL, E(296, 455, 65, 65)), (P((310, 596), (400, 566), (422, 580), (408, 604), (340, 628), (310, 622)), None)],
            "eyes": [(E(314, 440, 48.5, 48.5), (256, 0))]},      # (the ball stays on the body: it takes the player's colour)
    "null": {"file": "NULL", "thr": 66, "cut": [(P((113, 462), (217, 508), (200, 547), (140, 549)), (30, 6, 18)), (P((251, 521), (468, 452), (418, 536), (299, 553)), (30, 6, 18)),
            (P((180, 596), (330, 596), (330, 662), (180, 662)), None)],
            "eyes": [(P((113, 462), (217, 508), (200, 547), (140, 549)), (256, 0)), (P((251, 521), (468, 452), (418, 536), (299, 553)), (256, 60))]},
    "bloom": {"file": "BLOOM", "thr": 52, "cut": [(E(160, 511, 33, 54), None), (E(291, 524, 60, 62), None), (P((165, 560), (248, 566), (246, 612), (170, 612)), None)],
              "eyes": [(E(160, 511, 25, 45), (256, 0)), (E(291, 524, 51, 52), (256, 60))]},
    "ember": {"file": "EMBER", "thr": 44, "cut": [(P((142, 463), (345, 463), (328, 503), (158, 503)), (38, 14, 4)), (P((124, 556), (340, 572), (340, 610), (124, 588)), None)],
              "eyes": [(P((142, 463), (345, 463), (328, 503), (158, 503)), (256, 0))]},
    "solar": {"file": "AEGIS", "thr": 44, "cut": [(E(307, 163, 57, 31), None), (E(250, 237, 46, 31), None), (E(362, 237, 60, 32), None), (P((243, 296), (362, 296), (362, 326), (243, 326)), None)],
              "eyes": [(A(306, 147, 48, 39), (256, 0)), (A(250, 218, 37, 41), (256, 60)), (A(362, 218, 51, 41), (256, 120))]},
}


def shape(s, grow=0.0):
    k = 4
    im = Image.new("L", (N * k, N * k), 0)
    d = ImageDraw.Draw(im)
    if s[0] == "e":
        d.ellipse([(s[1] - s[3]) * k, (s[2] - s[4]) * k, (s[1] + s[3]) * k, (s[2] + s[4]) * k], fill=255)
    else:
        d.polygon([(x * k, y * k) for x, y in s[1]], fill=255)
    return np.asarray(im.resize((N, N), Image.BOX), float) / 255.0


def away(a, m):
    """Fill the mask from the skin round it (a smooth membrane)."""
    hole = m > 0.02
    ys, xs = np.where(ndi.binary_dilation(hole, iterations=6))
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    w, h = a[y0:y1, x0:x1].copy(), hole[y0:y1, x0:x1]
    idx = ndi.distance_transform_edt(h, return_distances=False, return_indices=True)
    w = w[idx[0], idx[1]]
    for _ in range(900):
        b = (np.roll(w, 1, 0) + np.roll(w, -1, 0) + np.roll(w, 1, 1) + np.roll(w, -1, 1)) / 4
        w[h] = b[h]
    a[y0:y1, x0:x1] = w


os.makedirs(OUT, exist_ok=True)
sheet = Image.new("RGB", (5 * 512, 2 * 256), (22, 30, 34))
for i, (f, d) in enumerate(F.items()):
    src = np.asarray(Image.open(SRC % d["file"]).convert("RGB").crop((X0, Y0, X0 + N, Y0 + N)), float)
    v = ndi.gaussian_filter(src.max(2), 1.0)
    fg = ndi.binary_opening(v > d["thr"], iterations=2)
    lab, n = ndi.label(fg)
    fg = lab == np.bincount(lab[380:, 150:450].ravel())[1:].argmax() + 1
    fg = ndi.binary_closing(np.pad(fg, 12), iterations=9)[12:-12, 12:-12]
    holes = ndi.binary_fill_holes(fg) & ~fg
    hl, hn = ndi.label(holes)
    for k in range(1, hn + 1):                       # small dark spots belong to the unit; big gaps (between antennae) stay open
        if (hl == k).sum() < 2500 or np.where(hl == k)[0].mean() > 330:
            fg |= hl == k
    alpha = np.clip(ndi.gaussian_filter(ndi.binary_erosion(fg, iterations=2).astype(float), 1.6) * 1.25 - 0.1, 0, 1)
    body = src.copy()
    atlas = np.zeros((B, 2 * B, 4))
    for s, fill, *within in d["cut"]:
        m = shape(s) * (shape(within[0]) if within else 1.0)
        if fill is None:
            away(body, m)
        else:
            mm = ndi.gaussian_filter(m, 2.0)[..., None]
            body = body * (1 - mm) + np.array(fill, float) * mm
    im = Image.fromarray(np.dstack([body, alpha * 255]).round().astype("uint8"), "RGBA")
    pm = np.asarray(im, float); pm = np.dstack([pm[..., :3] * pm[..., 3:] / 255, pm[..., 3]])
    small = np.dstack([np.asarray(Image.fromarray(pm[..., c].astype("float32")).resize((B, B), Image.LANCZOS)) for c in range(4)])
    atlas[:, :B] = np.dstack([small[..., :3] / np.maximum(small[..., 3:] / 255, 1e-3), small[..., 3]])
    for s, (ax, ay) in d["eyes"]:
        m = ndi.gaussian_filter(shape(s), 1.0)
        ys, xs = np.where(m > 0.01)
        cx, cy = (s[1], s[2]) if s[0] == "e" else (xs.mean(), ys.mean())
        x0, y0, x1, y1 = [int(q) for q in (xs.min() // 2 * 2, ys.min() // 2 * 2, xs.max() // 2 * 2 + 2, ys.max() // 2 * 2 + 2)]
        e = Image.fromarray(np.dstack([src, m * 255])[y0:y1, x0:x1].round().astype("uint8"), "RGBA")
        w, h = int((x1 - x0) * EK), int((y1 - y0) * EK)
        atlas[ay + 2:ay + 2 + h, ax + 2:ax + 2 + w] = np.asarray(e.resize((w, h), Image.BOX))
        print(f, "eye art rect", (x0, y0, x1 - x0, y1 - y0), "atlas", (ax + 2, ay + 2, w, h))
    yy, xx = np.mgrid[0:112, 0:112]
    g = np.clip(1 - np.hypot(xx - 55.5, yy - 55.5) / 55, 0, 1) ** 1.8
    atlas[136:248, 392:504] = np.dstack([np.full_like(g, 255)] * 3 + [g * 255])
    atlas[0:12, 0:12] = 255                          # solid white: tinted (left half) and not (right half), for the lids, mouth, sweat
    atlas[0:12, 500:512] = 255
    skin = src[fg & (src.max(2) > 100) & (src.max(2) - src.min(2) > 0.45 * src.max(2))] / 255.0
    import colorsys
    hs = np.array([colorsys.rgb_to_hsv(*c) for c in skin[::37]])
    w = hs[:, 1] * hs[:, 2]
    hue = (np.angle((np.exp(2j * np.pi * hs[:, 0]) * w).sum()) / (2 * np.pi)) % 1
    print(f, "skin hue %.3f sat %.2f val %.2f" % (hue, hs[:, 1].mean(), hs[:, 2].mean()))
    A = Image.fromarray(np.clip(atlas, 0, 255).round().astype("uint8"), "RGBA")
    A.save(os.path.join(OUT, f + ".webp"), quality=92, alpha_quality=95, method=6, exact=True)
    print(f, os.path.getsize(os.path.join(OUT, f + ".webp")), "B")
    sheet.paste(A, ((i % 3) * 512, (i // 3) * 256), A)
if len(sys.argv) > 2:
    sheet.crop((0, 0, 1536, 512)).save(sys.argv[2])
