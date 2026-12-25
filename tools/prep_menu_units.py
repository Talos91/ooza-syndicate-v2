"""The five whole units of the menus (HomeUnit: lobby, VICTORY / DEFEAT) from the approved full-body heroes -> assets/ui/rooms/unit_<f>.webp.
  python tools/prep_menu_units.py "<References root>/Art direction 2026-12 - menus units first" [debug.png]
IN   source/hero_<f>.png (768 x 768), never changed
OUT  unit_<f>.webp  1024 x 784: the body without eyes and mouth at (0, 16) (tinted), eyes and emblem from x 768 on (never tinted),
                    white patches in the top row, a soft glow at (960, 712)
It prints the crops' places (art px): the numbers in home_unit.gd."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "rooms")
os.makedirs(OUT, exist_ok=True)
N, TW, TH, TOP = 768, 1024, 784, 16
place = {}


def save(im, name, q=88):
    p = os.path.join(OUT, name + ".webp")
    im.save(p, quality=q, alpha_quality=92, method=6, exact=True)
    print("%-12s %-12s %7d B" % (name, im.size, os.path.getsize(p)))


def pm_resize(im, size):
    a = np.asarray(im.convert("RGBA"), float)
    a = np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
    s = np.dstack([np.asarray(Image.fromarray(a[..., c].astype("float32")).resize(size, Image.LANCZOS)) for c in range(4)])
    s = np.dstack([s[..., :3] / np.maximum(s[..., 3:] / 255, 1e-3), s[..., 3]])
    return Image.fromarray(np.clip(s, 0, 255).round().astype("uint8"), "RGBA")


def crop(im, name, pad=4):
    x0, y0, x1, y1 = im.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    b = (max(0, x0 - pad) // 4 * 4, max(0, y0 - pad) // 4 * 4, -(-(x1 + pad) // 4) * 4, -(-(y1 + pad) // 4) * 4)
    place[name] = [b[0], b[1], b[2] - b[0], b[3] - b[1]]
    return im.crop(b)


def bleed(im):
    """Colour under the transparent pixels = the nearest solid one (no dark or white fringe when filtered)."""
    a = np.asarray(im).copy()
    idx = ndi.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][idx[0], idx[1]]
    return Image.fromarray(a, "RGBA")


# --- the units
def E(cx, cy, rx, ry):
    return ("e", cx, cy, rx, ry)


def Q(*pts):
    return ("p", pts)


BLACK = (30, 6, 18)
F = {   # cut = painted away (colour, None = from the skin round it); eyes = [shape, atlas place in the right strip]; mark = the bronze emblem
    "vex": {"cut": [(E(351, 411, 54, 54), (125, 250, 246), E(333, 428, 67, 67)), (Q((348, 585), (400, 578), (434, 553), (452, 560), (440, 582), (400, 604), (350, 604)), None)],
            "eyes": [(E(351, 411, 52, 53), (0, 0))], "mark": (456, 376, 72, 80), "lens": E(327, 417, 113, 113)},
    "null": {"cut": [(Q((226, 506), (352, 544), (323, 562), (256, 558)), BLACK), (Q((396, 544), (524, 504), (493, 554), (424, 565)), BLACK),
                     (Q((308, 600), (442, 600), (442, 648), (308, 648)), None)],
             "eyes": [(Q((226, 506), (352, 544), (323, 562), (256, 558)), (0, 0)), (Q((396, 544), (524, 504), (493, 554), (424, 565)), (0, 64))], "mark": (514, 440, 72, 76)},
    "bloom": {"cut": [(E(316, 507, 50, 50), None), (E(473, 508, 46, 50), None), (Q((345, 552), (446, 552), (446, 596), (345, 596)), None)],
              "eyes": [(E(316, 507, 45, 46), (0, 0)), (E(473, 508, 41, 45), (0, 100))], "mark": (352, 370, 76, 76)},
    "ember": {"cut": [(Q((308, 459), (506, 459), (490, 490), (326, 490)), (62, 22, 6)), (Q((300, 540), (506, 548), (506, 584), (300, 572)), None)],
              "eyes": [(Q((309, 460), (505, 460), (489, 489), (328, 489)), (0, 0))], "mark": (356, 346, 76, 76)},
    "solar": {"cut": [(E(377, 146, 56, 30), None), (E(317, 218, 52, 29), None), (E(434, 218, 53, 29), None), (Q((314, 280), (438, 280), (438, 304), (314, 304)), None)],
              "eyes": [(E(377, 146, 53, 27), (0, 0)), (E(317, 218, 48, 26), (0, 60)), (E(434, 218, 49, 26), (0, 120))], "skin": True, "mark": (338, 382, 76, 74)},
}


def shape(s):
    k = 4
    im = Image.new("L", (N * k, N * k), 0)
    dr = ImageDraw.Draw(im)
    if s[0] == "e":
        dr.ellipse([(s[1] - s[3]) * k, (s[2] - s[4]) * k, (s[1] + s[3]) * k, (s[2] + s[4]) * k], fill=255)
    else:
        dr.polygon([(x * k, y * k) for x, y in s[1]], fill=255)
    return np.asarray(im.resize((N, N), Image.BOX), float) / 255.0


def away(a, m):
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


sheet = Image.new("RGB", (5 * 512, 392), (22, 30, 34))
rig = {}
for i, (f, d) in enumerate(F.items()):
    src = np.asarray(bleed(Image.open(os.path.join(ROOT, "source", "hero_%s.png" % f)).convert("RGBA")), float)
    body = src.copy()
    for c in d["cut"]:
        m = shape(c[0])
        if c[1] is None:
            away(body[..., :3], m)
        else:
            mm = ndi.gaussian_filter(m, 1.2)
            if len(c) > 2:
                mm = mm * ndi.gaussian_filter(shape(c[2]), 1.0)
            body[..., :3] = body[..., :3] * (1 - mm[..., None]) + np.array(c[1], float) * mm[..., None]
    atlas = np.zeros((TH, TW, 4))
    atlas[TOP:TOP + N, :N] = body
    rig[f] = {"eyes": []}
    for s, (ax, ay) in d["eyes"]:
        m = shape(s)
        if d.get("skin"):                                # yellow skin round the lashes is no eye
            hi, lo = src[..., :3].max(2), src[..., :3].min(2)
            sk = (hi > 175) & (hi - lo > 0.72 * hi)
            m = m * ndi.binary_opening(ndi.binary_fill_holes((m > 0.5) & ~sk), iterations=1)
        m = ndi.gaussian_filter(m, 0.8)
        ys, xs = np.where(m > 0.01)
        x0, y0, x1, y1 = [int(q) for q in (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)]
        atlas[TOP + ay + 2:TOP + ay + 2 + y1 - y0, N + ax + 2:N + ax + 2 + x1 - x0] = np.dstack([src[..., :3], m * 255])[y0:y1, x0:x1]
        rig[f]["eyes"].append([[x0, y0, x1 - x0, y1 - y0], [N + ax + 2, TOP + ay + 2, x1 - x0, y1 - y0]])
    rig[f]["fix"] = []
    if "lens" in d:                                      # the goggle's glass and the ball in it keep their colours
        _, cx, cy, rx, ry = d["lens"]
        x, y, w, h = cx - rx - 3, cy - ry - 3, 2 * rx + 6, 2 * ry + 6
        atlas[TOP + 320:TOP + 320 + h, N + 2:N + 2 + w] = np.dstack([body[..., :3], ndi.gaussian_filter(shape(d["lens"]), 1.0) * 255])[y:y + h, x:x + w]
        rig[f]["fix"].append([[x, y, w, h], [N + 2, TOP + 320, w, h]])
    x, y, w, h = d["mark"]
    e = np.pad(np.ones((h - 12, w - 12)), 6)
    atlas[TOP + 220:TOP + 220 + h, N + 2:N + 2 + w] = np.dstack([src[y:y + h, x:x + w, :3], ndi.gaussian_filter(e, 2.0) * 255])
    rig[f]["fix"].append([[x, y, w, h], [N + 2, TOP + 220, w, h]])
    yy, xx = np.mgrid[0:112, 0:112]
    gl = np.clip(1 - np.hypot(xx - 55.5, yy - 55.5) / 55, 0, 1) ** 1.8
    atlas[656:768, 904:1016] = np.dstack([np.full_like(gl, 255)] * 3 + [gl * 255])
    atlas[0:12, 0:12] = 255
    atlas[0:12, 1012:1024] = 255
    im = Image.fromarray(np.clip(atlas, 0, 255).round().astype("uint8"), "RGBA")
    save(im, "unit_" + f, 90)
    t = pm_resize(im, (512, 392))
    sheet.paste(t, (i * 512, 0), t)
place["units"] = rig
print(json.dumps(place))
if len(sys.argv) > 2:
    sheet.save(sys.argv[2])
