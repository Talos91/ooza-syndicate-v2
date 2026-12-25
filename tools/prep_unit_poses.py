"""Astra's painted unit poses (never edited) -> the game's pictures for HomeUnit. Run it again whenever new poses arrive; missing ones stay hero + code.
  python tools/prep_unit_poses.py "<References root>/Art direction 2026-12 - menus units first" [--from=<folder>] [--out=<folder>] [--sheet=<debug.png>]
IN   unit-poses/round-2/<unit>-<pose>.png, else unit-poses/<unit>-lose.png (1024 x 1024, foot at 512, 940, hero scale), -blink.png, -props.png
OUT  assets/ui/poses/<f>_<pose>.webp   the pose cut tight, under it: the closed eyes, a soft glow, a white patch
     assets/ui/poses/<f>_<pose>_k.webp half size, white = keeps its painted colours (metal, crest, eyes, props)
     scripts/unit_poses.gd (with --out: poses.json there): where everything sits. Units are never scaled one against the other."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ARG = {a[2:].split("=")[0]: a.split("=", 1)[1] for a in sys.argv[2:]}
HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.join(sys.argv[1], "unit-poses")
TEST = "out" in ARG
OUT = ARG.get("out", os.path.join(HERE, "..", "assets", "ui", "poses"))
os.makedirs(OUT, exist_ok=True)
K = 0.8                                                 # game px per art px
UNITS = {"vex": 0.540, "null": 0.915, "bloom": 0.217, "ember": 0.061, "aegis": 0.120}   # the goo's hue
POSES = ["main", "versus", "win1", "win2", "lose"]
OLD = {"main": "picked", "versus": "ready"}             # round 1's names (stand-ins for tests)


def find(u, p, tail=""):
    names = [os.path.join(ARG["from"], "%s-%s%s.png" % (u, q, tail)) for q in (p, OLD.get(p, p))] if "from" in ARG else \
            [os.path.join(P, "round-2", "%s-%s%s.png" % (u, p, tail))] + ([os.path.join(P, "%s-lose%s.png" % (u, tail))] if p == "lose" else [])
    return next((n for n in names if os.path.exists(n)), None)


def hsv(a):
    c = a[..., :3] / 255.0
    mx, mn = c.max(2), c.min(2)
    d = mx - mn + 1e-9
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.where(mx == r, (g - b) / d % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return h, d / (mx + 1e-9), mx


def big(m, least):
    lab, n = nd.label(m)
    sz = np.bincount(lab.ravel(), minlength=n + 1)
    sz[0] = 0
    return (sz >= least)[lab]


def keep_of(a, hue, props=None):
    """What the player's colour must not touch."""
    h, s, v = hsv(a)
    solid = a[..., 3] > 128
    gear = nd.binary_closing(big(nd.binary_opening((s < 0.42) & (v < 0.75) & solid, iterations=2), 700), iterations=4)
    keep = nd.binary_dilation(gear, iterations=1)
    holes = nd.binary_fill_holes(gear) & ~gear          # the crest, a lens, eyes in a mask
    lab, n = nd.label(holes)
    sz = np.bincount(lab.ravel(), minlength=n + 1)
    sz[0] = 0
    keep |= ((sz > 0) & (sz < 34000))[lab]
    if abs(hue - UNITS["ember"]) < 0.01:                 # EMBER's eye: the glow inside its dark brown slit
        frame = nd.binary_closing(big((v < 0.50) & solid, 200), iterations=3)
        lab, n = nd.label(nd.binary_opening(nd.binary_fill_holes(frame) & ~frame, iterations=2))
        for j, sl in enumerate(nd.find_objects(lab), 1):
            wide, m = sl[1].stop - sl[1].start, lab == j
            if wide > 90 and m.sum() < 16000 and np.median(h[m]) > 0.045:
                keep |= nd.binary_dilation(m, iterations=5)
    off = np.abs((h - hue + 0.5) % 1.0 - 0.5)
    other = big(nd.binary_opening((off > 0.115) & (s > 0.25) & (v > 0.2) & solid, iterations=2), 60)      # copper, tongue, brown lids
    pale = big((s < 0.30) & (v < 0.93) & solid & nd.binary_erosion(solid, iterations=12), 90)            # the whites of eyes (goo's highlights are brighter)
    ink = big((v < 0.24) & solid, 60)
    keep |= nd.binary_dilation(nd.binary_closing(other | pale | ink, iterations=3), iterations=1)
    keep = nd.gaussian_filter(keep.astype(float), 1.0)
    return keep if props is None else np.maximum(keep, props)


# VEX's lens in each pose: [the glass, a little generous; the iris] = centre x, y, radii. Glass, light ring and eyelid take the player's colour.
LENS = {"main": [(495, 618, 104, 99), (510, 605, 56, 56)], "versus": [(576, 620, 92, 99), (638, 610, 56, 56)], "win1": [(457, 616, 99, 97), (495, 598, 56, 56)],
        "win2": [(456, 602, 102, 98), (505, 593, 56, 56)], "lose": [(445, 770, 103, 90), (479, 780, 52, 52)]}


def disc(e):
    yy, xx = np.mgrid[0:1024, 0:1024]
    return ((xx - e[0]) / e[2]) ** 2 + ((yy - e[1]) / e[3]) ** 2 <= 1


def lens(keep, a, p, shut):
    """In the lens only the dark blue iris, its pupil and glint keep their colours."""
    glass, iris = [disc(e) for e in LENS[p]]
    m = np.zeros_like(glass)
    if not shut:
        h, s, v = hsv(a)
        m = nd.binary_opening(iris & (v < 0.78) & ((s > 0.5) | (v < 0.3)), iterations=2)
        lab, n = nd.label(m)
        m = nd.binary_fill_holes(nd.binary_closing(lab == np.bincount(lab.ravel())[1:].argmax() + 1, iterations=8))
        if p == "versus":                               # its lid hangs over the iris in nearly the same blue
            yy, xx = np.mgrid[0:1024, 0:1024]
            m &= yy > 603 - ((xx - 580) / 80.0) ** 2 * 22
    return np.where(glass, nd.gaussian_filter(m.astype(float), 0.8), keep)


def tongue(keep, a):
    """EMBER's open mouth: its red tongue is close to the goo's orange, so it is looked for by its own hue."""
    h, s, v = hsv(a)
    m = nd.binary_opening((np.abs((h + 0.485) % 1.0 - 0.5) < 0.022) & (s > 0.5) & (v > 0.12) & (a[..., 3] > 128), iterations=4)
    lab, n = nd.label(m)
    m = nd.binary_fill_holes(nd.binary_closing(lab == np.bincount(lab.ravel())[1:].argmax() + 1, iterations=4))
    return np.maximum(keep, nd.gaussian_filter(nd.binary_dilation(m, iterations=1).astype(float), 0.8))


def pm(a):
    return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])


def small(a, size):
    s = np.dstack([np.asarray(Image.fromarray(pm(a)[..., c].astype("float32")).resize(size, Image.LANCZOS)) for c in range(4)])
    return np.clip(np.dstack([s[..., :3] / np.maximum(s[..., 3:] / 255, 1e-3), s[..., 3]]), 0, 255)


def bleed(a):
    idx = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][idx[0], idx[1]]
    return a


def settings(path):
    """Godot's import settings as in assets/ui/rooms (mipmaps on, packed as webp), kept if the file has some."""
    if TEST or os.path.exists(path + ".import"):
        return
    like = open(os.path.join(HERE, "..", "assets", "ui", "rooms", "lord_angry.webp.import"), encoding="utf-8").read()
    open(path + ".import", "w", newline="\n").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + like[like.index("[params]"):])


table, total, sheet = {}, 0, []
for u, hue in UNITS.items():
    f = "solar" if u == "aegis" else u
    for p in POSES:
        src = find(u, p)
        if src is None:
            continue
        a = np.asarray(Image.open(src).convert("RGBA"), float)
        if a.shape[:2] != (1024, 1024):
            sys.exit("%s is %s, not 1024 x 1024" % (src, a.shape[1::-1]))
        pr = find(u, p, "-props")
        keep = keep_of(a, hue, np.asarray(Image.open(pr).convert("L"), float) / 255 if pr else None)
        if u == "vex":
            keep = lens(keep, a, p, False)
        if u == "ember" and p.startswith("win"):
            keep = tongue(keep, a)
        x0, y0, x1, y1 = Image.fromarray(((a[..., 3] > 3) * 255).astype("uint8")).getbbox()
        x0, y0 = max(0, x0 - 5) // 5 * 5, max(0, y0 - 5) // 5 * 5
        x1, y1 = min(1024, -(-(x1 + 3) // 5) * 5), min(1024, -(-(y1 + 3) // 5) * 5)
        w, h = round((x1 - x0) * K), round((y1 - y0) * K)
        bl, bx = find(u, p, "-blink"), None
        if bl:
            b = np.asarray(Image.open(bl).convert("RGBA"), float)
            ys, xs = np.where(np.abs(a - b).max(2) > 0)
            bx = [int(xs.min()) - 5, int(ys.min()) - 5, int(xs.max()) + 6, int(ys.max()) + 6]
            bx = [bx[0] // 5 * 5, bx[1] // 5 * 5, -(-bx[2] // 5) * 5, -(-bx[3] // 5) * 5]
        bw, bh = (round((bx[2] - bx[0]) * K), round((bx[3] - bx[1]) * K)) if bx else (0, 0)
        W, H = -(-max(w, bw + 100) // 4) * 4, -(-(h + 4 + max(bh, 64)) // 4) * 4
        at = np.zeros((H, W, 4))
        kp = np.ones((H, W))
        at[:h, :w] = small(bleed(a.copy())[y0:y1, x0:x1], (w, h))
        ks = lambda m, size: np.asarray(Image.fromarray(m.astype("float32")).resize(size, Image.BOX))
        kp[:h, :w] = ks(keep[y0:y1, x0:x1], (w, h))
        row = {"art": [x0, y0, x1 - x0, y1 - y0], "src": [0, 0, w, h], "ts": [W, H], "glow": [W - 64, h + 4, 64, 64], "white": [W - 80, h + 14]}
        if bx:
            at[h + 4:h + 4 + bh, :bw] = small(b[bx[1]:bx[3], bx[0]:bx[2]], (bw, bh))
            kb = np.maximum(keep_of(b, hue), keep) if u == "ember" else lens(keep_of(b, hue), b, p, True) if u == "vex" else keep_of(b, hue)
            kp[h + 4:h + 4 + bh, :bw] = ks(kb[bx[1]:bx[3], bx[0]:bx[2]], (bw, bh))
            row["blink"] = [[bx[0], bx[1], bx[2] - bx[0], bx[3] - bx[1]], [0, h + 4, bw, bh]]
        yy, xx = np.mgrid[0:64, 0:64]
        g = np.clip(1 - np.hypot(xx - 31.5, yy - 31.5) / 31, 0, 1) ** 1.8
        at[h + 4:h + 68, W - 64:W] = np.dstack([np.full_like(g, 255)] * 3 + [g * 255])
        at[h + 6:h + 22, W - 88:W - 72] = 255
        n = os.path.join(OUT, "%s_%s" % (f, p))
        Image.fromarray(at.round().astype("uint8"), "RGBA").save(n + ".webp", quality=88, alpha_quality=92, method=6, exact=True)
        Image.fromarray((kp * 255).round().astype("uint8")).resize((W // 2, H // 2), Image.BOX).convert("RGB").save(n + "_k.webp", quality=88, method=6)
        settings(n + ".webp")
        settings(n + "_k.webp")
        by = os.path.getsize(n + ".webp") + os.path.getsize(n + "_k.webp")
        total += by
        table["%s_%s" % (f, p)] = row
        print("%-14s %4d x %4d  %3d kB%s" % (f + " " + p, W, H, by // 1024, "" if bl else "  no blink"))
        sheet.append((f + " " + p, at, kp, hue))
print("%d poses, %d kB" % (len(table), total // 1024))
if TEST:
    json.dump(table, open(os.path.join(OUT, "poses.json"), "w"))
else:
    lines = "".join('\t"%s": %s,\n' % (k, json.dumps(v)) for k, v in table.items())
    open(os.path.join(HERE, "..", "scripts", "unit_poses.gd"), "w", newline="\n").write(
        "class_name UnitPoses\n## Written by tools/prep_unit_poses.py: the painted poses there are (art px, 1024 canvas, foot at 512, 940) and their place in the picture.\n"
        "const FOOT := Vector2(512, 940)\nconst AT := {\n" + lines + "}\n")
if "sheet" in ARG:                                       # as painted, and with the player's colour far from the goo's own
    cols = 5
    o = Image.new("RGB", (cols * 400, -(-len(sheet) // cols) * 2 * 400), (40, 46, 52))
    for i, (n, at, kp, hue) in enumerate(sheet):
        for j in range(2):
            c = at.copy()
            if j:
                h, s, v = hsv(c)
                d = np.clip((h - hue + 0.5) % 1.0 - 0.5, -0.09, 0.09) * 0.55
                h2 = (hue + 0.40 + d) % 1.0
                t = np.abs((h2[..., None] + np.array([1, 2 / 3, 1 / 3])) % 1.0 * 6 - 3)
                rgb = v[..., None] * (1 + (np.clip(t - 1, 0, 1) - 1) * np.minimum(s, 0.97)[..., None]) * 255
                c[..., :3] = rgb * (1 - kp[..., None]) + c[..., :3] * kp[..., None]
            im = Image.fromarray(c.round().astype("uint8"), "RGBA")
            im.thumbnail((396, 396), Image.LANCZOS)
            o.paste(im, (i % cols * 400, (i // cols * 2 + j) * 400), im)
            ImageDraw.Draw(o).text((i % cols * 400 + 6, (i // cols * 2 + j) * 400 + 380), n, fill=(255, 255, 255))
    o.save(ARG["sheet"])
