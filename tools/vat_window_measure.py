"""The vat window's shapes in numbers: python tools/vat_window_measure.py <interface-16> <interface-16-exact>   (canvas px)"""
import sys, os
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates as mc, gaussian_filter1d as g1, label, binary_fill_holes
def run(D):
    L = lambda n: np.asarray(Image.open(os.path.join(D, n + ".png")).convert("RGBA")).astype(float); f, p, o = L("frame"), L("name-plate"), []
    sub = lambda v, i, up: i + (128 - v[i - 1]) / max(v[i] - v[i - 1], 1e-6) if up else i + 1 - (128 - v[i + 1]) / max(v[i] - v[i + 1], 1e-6) if i + 1 < len(v) else i + 1.0
    def span(v): i = np.where(v > 128)[0]; return sub(v, i[0], True), sub(v, i[-1], False)
    r = np.arange(440, 545, 0.1); ro, ri, wi, wo = [], [], [], []
    band = lambda c, lo, hi: max([(b - a) * .1 for a, b in np.where(np.diff(np.r_[0, c.astype(int), 0]))[0].reshape(-1, 2) if lo <= r[a] < hi] + [0])
    for d in list(range(5, 12)) + list(range(200, 265)) + list(range(275, 355)):      # (without the screws)
        t = np.radians(d); x, y = 750 + r * np.cos(t) - .5, 600 + r * np.sin(t) - .5; a = mc(f[..., 3], [y, x], order=1); i = np.where(a > 128)[0]; ro.append(r[i[-1]]); ri.append(r[i[0]])
        c = (mc(f[..., 0], [y, x], order=1) - mc(f[..., 2], [y, x], order=1) > 18) & (a > 128); wi.append(band(c, 448, 462)); wo.append(band(c, 499, 516))
    lo = []
    for d in list(range(12, 24)) + list(range(60, 120)): t = np.radians(d); x, y = 750 + r * np.cos(t) - .5, 600 + r * np.sin(t) - .5; c = (mc(f[..., 0], [y, x], order=1) - mc(f[..., 2], [y, x], order=1) > 18) & (r >= 450); lo.append(band(c, 448, 462))
    mm = lambda v: "%.1f to %.1f" % (min(v), max(v)); o += [("opening, radius", mm(ri)), ("ring outer edge, radius (upper half)", mm(ro)), ("inner copper, width (all round)", mm(wi + lo)), ("outer copper, width (upper half)", mm(wo))]
    s = [span(p[y, :, 3]) for y in range(1112, 1231)]; o.append(("name plate, middle x", "%.1f" % np.mean([(a + b) / 2 for a, b in s]))); ys = span(p[:, 750, 3]); h = (ys[1] - ys[0]) / 2; m = (ys[0] + ys[1]) / 2; e = []
    w = max(b for a, b in s) - h
    for y, (a, b) in zip(range(1112, 1231), s): e.append(abs(np.hypot(b - w, y + .5 - m) - h))
    o.append(("plate end, off a true half circle, max", "%.1f" % max(e)))
    def scr(im, x0, y0, x1, y1): c = im[y0:y1, x0:x1, 0] - im[y0:y1, x0:x1, 2] > 34; l, n = label(binary_fill_holes(c)); k = np.argmax(np.bincount(l.ravel())[1:]) + 1; q = np.where(l == k); return "%d x %d" % (np.ptp(q[1]) + 1, np.ptp(q[0]) + 1)
    dx = 0 if "exact" in D else -15; o += [("ring screws top / left / right", " / ".join([scr(f, 730, 96, 772, 133), scr(f, 250, 580, 281, 618), scr(f, 1220, 580, 1250, 618)])), ("plate screws left / right", scr(p, 246 + dx, 1150, 288 + dx, 1192) + " / " + scr(p, 1213 + dx, 1150, 1255 + dx, 1192))]
    k = f[985:1104]; q = [span(v[:, 3]) for v in k]; o.append(("wings and neck, left against right, max", "%.1f" % max(abs(a + b - 1500) for a, b in [span(v[:, 3]) for v in f[800:1104]]))); nl = np.array([a for a, b in q]); o.append(("neck edge, off a smooth line, max", "%.1f" % np.abs(nl - g1(nl, 3))[5:-3].max()))
    c = [span(f[y, :300, 3])[0] for y in range(540, 660)]; o.append(("collar, outer edge leans", "%.1f" % (max(c) - min(c)))); yy = [y for y in range(440, 760) if (f[y, 200:215, 3] > 128).all()]; o.append(("collar, middle y (tube 600)", "%.1f" % ((yy[0] + yy[-1] + 1) / 2)))
    g = np.maximum(L("goo-back-vex")[..., 3], L("goo-front-vex")[..., 3]); cols = [int(np.argmax(g[:, x] > 128)) for x in (352, 1147)]; o.append(("pool height left / right", "%d / %d" % tuple(cols)))
    gap = [abs(np.hypot((span(g[y])[j] - 750), y + .5 - 600)) for y in range(830, 1040, 5) for j in (0, 1)]; o.append(("goo reaches radius, min (opening 450)", "%.1f" % min(gap)))
    s = L("stream-vex")[..., 3]; rt = np.array([span(s[y])[1] for y in range(545, 770)]); o.append(("stream's free edge, off a smooth line, max", "%.1f" % np.abs(rt - g1(rt, 4))[8:-8].max())); a = s.max(1); i = np.where(a > 8)[0][-1]; o.append(("stream's foot fades over", "%d px" % (i - np.where(a > 247)[0][-1])))
    return o
a, b = run(sys.argv[1]), run(sys.argv[2]); print("| measure (px of the drawing) | before | after |\n|---|---|---|")
for (n, x), (_, y) in zip(a, b): print("| %s | %s | %s |" % (n, x, y))
