"""Cuts Astra's whole painted sheets (interface round 12) into the interface parts, exact to the pixel.
  python tools/sheet_parts.py "<.../Art direction 2026-12 - menus units first>" <out folder>
Every symmetric part = one half of the painting + its mirror; round parts are pulled onto true circles with bolts at equal angles; screws are put back
unmirrored (their places go into screws.json, for tests/parts_check.py). Out: painted/*.png + parts.json, ready for tools/hud_i5_parts.py."""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as N
REF, OUT = sys.argv[1], sys.argv[2]; P = 16
os.makedirs(OUT + "/painted", exist_ok=True)
SH = {1: "1-porthole", 2: "2-bar", 3: "3-keys", 4: "4-containers", 5: "5-match", 6: "6-machine"}; _s = {}
MENU = (29.5, 0.66); MATCH = (24.5, 0.58)                   # the one brass: hue in degrees, saturation (menu B6-1, match B5-1)

def sheet(i):                                               # RGBA float, colour pulled out over the edge so that no grey can come along
    if i not in _s:
        a = np.asarray(Image.open("%s/interface-12/sheet-%s.png" % (REF, SH[i])).convert("RGB")).astype(float) / 255
        g = a.mean(2); bg = (abs(g - np.median(g[:8])) < 0.075) & (a.max(2) - a.min(2) < 0.04)
        lab, k = N.label(bg); big = np.where(N.sum(bg, lab, range(1, k + 1)) > (60000 if i in (3, 5) else 20000))[0] + 1
        m = ~np.isin(lab, big); m = N.binary_opening(m, iterations=2)
        core = N.binary_erosion(m, iterations=2); idx = N.distance_transform_edt(~core, return_distances=False, return_indices=True)
        rgb = a[idx[0], idx[1]]; al = np.clip((N.gaussian_filter(m.astype(float), 0.9) - 0.5) * 2.2, 0, 1)
        _s[i] = np.dstack([rgb, al])
    return _s[i]

def cut(i, x0, y0, x1, y1): return sheet(i)[y0:y1, x0:x1].copy()
def rs(a, w, h):                                            # Lanczos; the colour under a clear edge comes along (else the edge gets black pixels), the alpha apart
    w, h = int(round(w)), int(round(h)); k = np.maximum(a[..., 3], 0.02); q = np.dstack([a[..., 0] * k, a[..., 1] * k, a[..., 2] * k, k, a[..., 3]])
    r = np.dstack([np.asarray(Image.fromarray(q[..., c].astype(np.float32)).resize((w, h), Image.LANCZOS)) for c in range(5)]).astype(float)
    return np.dstack([r[..., :3] / np.maximum(r[..., 3:4], 0.01), r[..., 4]]).clip(0, 1)
def at(a, y, x, order=1):                                   # sample at float places, the same way
    k = np.maximum(a[..., 3], 0.02); r = [N.map_coordinates(c, [y, x], order=order, mode="nearest") for c in (a[..., 0] * k, a[..., 1] * k, a[..., 2] * k, k, a[..., 3])]
    return np.dstack([r[0] / np.maximum(r[3], 0.01), r[1] / np.maximum(r[3], 0.01), r[2] / np.maximum(r[3], 0.01), r[4]]).clip(0, 1)
def flip(a): return a[:, ::-1]
def over(b, t, x, y):                                       # t onto b at whole px
    h, w = t.shape[:2]; X0, Y0 = max(x, 0), max(y, 0); X1, Y1 = min(x + w, b.shape[1]), min(y + h, b.shape[0]); t = t[Y0 - y:Y1 - y, X0 - x:X1 - x]; d = b[Y0:Y1, X0:X1]
    ta, da = t[..., 3:], d[..., 3:]; oa = ta + da * (1 - ta); d[..., :3] = np.where(oa > 0, (t[..., :3] * ta + d[..., :3] * da * (1 - ta)) / np.maximum(oa, 1e-6), 0); d[..., 3:] = oa; return b
def line(n, lo, hi, L):                                     # n target px -> places in a source of L px: the ends lo / hi 1:1, the middle stretched
    t = np.arange(n) + 0.5; return np.interp(t, [0, lo, n - hi, n], [0, lo, L - hi, L]) - 0.5
def frame(a, s, W, H, cx, ct, cb, half="L", order=1):       # painted frame a at scale s -> W x H, corners kept, left half + its mirror
    r = rs(a, a.shape[1] * s, a.shape[0] * s); h, w = r.shape[:2]
    y = line(H, ct, cb, h); w2 = W // 2; x = np.interp(np.arange(w2) + 0.5, [0, cx, w2], [0, cx, w / 2]) - 0.5
    Y, X = np.meshgrid(y, x, indexing="ij"); l, rt = at(r, Y, X, order), at(flip(r), Y, X, order)
    if half == "L": o = l
    elif half == "R": o = rt
    else:                                                  # the lamp lies top left and bottom right: upper half from the left, lower from the right
        k = np.clip((np.arange(H) - H / 2) / (H * 0.18) + 0.5, 0, 1)[:, None, None]; o = l * (1 - k) + rt * k
    o = np.concatenate([o, flip(o)], 1); m = o[..., 3].copy()
    rad = min(range(4, min(o.shape[1], H) // 2 + 1), key=lambda r: abs(rr(o.shape[1], H, r, 2) - m).sum()); o[..., 3] = rr(o.shape[1], H, rad)   # the edge: the rounded rectangle that fits
    return o
def grid(n, c): t = np.arange(n) + 0.5 - c; return t
def disc(a, cx, cy, n, rad, s0, knots=None, half="L", ky=1.0):      # round thing: n x n px, rad = [(target r, source r)...]; knots = [(target angle, source angle, factor)...]
    k = s0 if s0 < 1 else 1.0; r = rs(a, a.shape[1] * k, a.shape[0] * k); fx, fy = r.shape[1] / a.shape[1], r.shape[0] / a.shape[0]
    X, Y = np.meshgrid(grid(n, n / 2), grid(n, n / 2)); w2 = n // 2; X, Y = X[:, :w2], Y[:, :w2]
    if half == "R": X = -X
    R = np.hypot(X, Y); T = np.degrees(np.arctan2(Y, X)) % 360; q = np.interp(R, [p[0] for p in rad], [p[1] for p in rad]); f = 1.0
    if knots: T, f = np.interp(T, [p[0] for p in knots], [p[1] for p in knots]), np.interp(T, [p[0] for p in knots], [p[2] for p in knots])
    t = np.radians(T); o = at(r, (cy + np.sin(t) * q * f * ky) * fy - 0.5, (cx + np.cos(t) * q * f) * fx - 0.5)
    o[..., 3] = np.clip(rad[-1][0] - R + 0.5, 0, 1)         # (the colour is pulled out over the painted edge)
    return np.concatenate([o, flip(o)], 1)
def solid(a, m): a[..., 3] = m; return a
def fit(i, x, y, r, a0=0, a1=360, tol=9, sat=0.13):          # a painted ring near (x, y): its outer brass edge at every angle, as centre, radius and a slow factor f(angle)
    a = N.gaussian_filter(sheet(i)[..., :3], (0.6, 0.6, 0)); br = ((a.max(2) - a.min(2) > sat) & (a.max(2) > 0.2) & (sheet(i)[..., 3] > 0.3)).astype(float); D = np.arange(a0, a1, 1.5); q = np.arange(r - tol, r + tol, 0.25); cx, cy = x, y
    for _ in range(6):
        T = np.radians(D); v = N.map_coordinates(br, [cy + np.outer(np.sin(T), q), cx + np.outer(np.cos(T), q)], order=1) > 0.5; ok = v.any(1); e = np.array([q[np.where(l)[0][-1]] if l.any() else 0 for l in v])
        B = np.stack([np.ones_like(T), np.cos(T), np.sin(T), np.cos(2 * T), np.sin(2 * T), np.cos(3 * T), np.sin(3 * T)][:7 if a1 - a0 == 360 else 4], 1)
        for _ in range(8):
            c = np.linalg.lstsq(B[ok], e[ok], rcond=None)[0]; d = abs(B @ c - e); ok = ok & (d < max(1.2, 2.2 * np.median(d[ok])))
        if a1 - a0 == 360: cx, cy = cx + c[1] * 0.9, cy + c[2] * 0.9
    A = np.radians(np.arange(0, 361, 3)); F = np.stack([np.ones_like(A), np.cos(A), np.sin(A), np.cos(2 * A), np.sin(2 * A), np.cos(3 * A), np.sin(3 * A)][:B.shape[1]], 1) @ c / c[0]
    return cx, cy, c[0], [(3.0 * k, 3.0 * k, F[k]) for k in range(len(A))], ok.mean(), d[ok].max()
def oval(cx, cy, rx, ry): A = np.arange(0, 361, 3); T = np.radians(A); return cx, cy, rx, [(float(a), float(a), f) for a, f in zip(A, 1 / np.hypot(np.cos(T), np.sin(T) * rx / ry))], 1, 0   # a free-standing ring, from its measured box
def ticks(i, fc, q, half=(180, 270), top=False):                       # the gauge's marks pulled onto equal steps (mirrored left / right and up / down they stay equal)
    g = sheet(i)[..., :3].mean(2); D = np.arange(half[0] - 6, half[1] + 6, 0.2); T = np.radians(D); f = np.interp(D, [k[0] for k in fc[3]], [k[2] for k in fc[3]])
    p = np.mean([N.map_coordinates(g, [fc[1] + np.sin(T) * fc[2] * f * (q + o), fc[0] + np.cos(T) * fc[2] * f * (q + o)], order=1) for o in (-0.02, 0, 0.02)], 0); p = N.gaussian_filter(p, 2)
    k = [D[n] for n in range(12, len(D) - 12) if p[n] == p[n - 12:n + 13].max() and p[n] > np.median(p) + 0.04 and half[0] <= D[n] <= half[1]]; k = [z for z in k if z < 265] if top else k; n = len(k); s = 90.0 / (n + 0.5 * top); print("  marks", n, np.round(k, 1))
    K = [(half[0], 1.5 * k[0] - 0.5 * k[1])] + [(half[0] + s * (m + 0.5), k[m]) for m in range(n)] + [(half[1], 270.0 if top else 1.5 * k[-1] - 0.5 * k[-2])]; D = np.arange(half[0], half[1] + 1, 1.0); S = np.interp(D, [a for a, _ in K], [b for _, b in K])
    return [(d, a, np.interp(a, [k[0] for k in fc[3]], [k[2] for k in fc[3]])) for d, a in zip(D, S)]
def patch(a, deg, hw, by):                                  # a nick in a ring: the same ring, `by` degrees on, laid over it softly
    n = a.shape[0]; X, Y = np.meshgrid(grid(n, n / 2), grid(n, n / 2)); T = np.degrees(np.arctan2(Y, X)); d = abs((T - deg + 180) % 360 - 180); w = np.clip((hw - d) / 2.5, 0, 1)[..., None]; q = np.radians(T + by); R = np.hypot(X, Y)
    b = at(a, n / 2 + np.sin(q) * R - 0.5, n / 2 + np.cos(q) * R - 0.5); o = a.copy(); o[..., :3] = a[..., :3] * (1 - w) + b[..., :3] * w; return o
def unscrew(a, at_, r):                                     # a painted screw taken out: plate from beside it, softly
    for x, y in at_:
        s = 1 if x < a.shape[1] / 2 else -1; Y, X = np.mgrid[int(y - r - 4):int(y + r + 5), int(x - r - 4):int(x + r + 5)]; w = np.clip((r + 3 - np.hypot(X - x, Y - y)) / 4, 0, 1)[..., None]; ys, xs = Y, X + s * int(2 * r + 8); a[Y, X, :3] = a[Y, X, :3] * (1 - w) + a[ys, xs, :3] * w
    return a
def ringcut(a, r0): n = a.shape[0]; R = np.hypot(*np.meshgrid(grid(n, n / 2), grid(n, n / 2))); a[..., 3] *= np.clip(R - r0 + 0.5, 0, 1); return a   # hole of radius r0
def rr(W, H, r, ss=4):                                      # rounded rectangle, 1 inside, soft edge
    X, Y = np.meshgrid((np.arange(W * ss) + 0.5) / ss, (np.arange(H * ss) + 0.5) / ss); dx, dy = np.maximum(abs(X - W / 2) - W / 2 + r, 0), np.maximum(abs(Y - H / 2) - H / 2 + r, 0)
    return (np.hypot(dx, dy) <= r).reshape(H, ss, W, ss).mean((1, 3)).astype(float)
def stamp(i, x, y, r, s=1.0):                               # one screw with a soft border
    R = int(r + 5); a = cut(i, x - R, y - R, x + R + 1, y + R + 1); X, Y = np.meshgrid(np.arange(-R, R + 1), np.arange(-R, R + 1)); a[..., 3] = np.clip((r + 2.5 - np.hypot(X, Y)) / 2.5, 0, 1)
    n = int(round((2 * R + 1) * s)) | 1; return rs(a, n, n)
def tone(a, target, keep=None):                             # brass onto one hue and strength; dark iron and glass stay
    c = a[..., :3]; mx, mn = c.max(2), c.min(2); d = np.maximum(mx - mn, 1e-6); s = d / np.maximum(mx, 1e-6); r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.where(mx == r, (g - b) / d, np.where(mx == g, 2 + (b - r) / d, 4 + (r - g) / d)) * 60 % 360
    w = np.clip((s - 0.18) / 0.15, 0, 1) * np.clip((mx - 0.10) / 0.10, 0, 1) * ((h > 5) & (h < 62)) * (a[..., 3] > 0.05)
    if keep is not None: w = w * (1 - keep)
    if w.sum() < 20: return a
    W = w * mx; dh = target[0] - (h * W).sum() / W.sum(); ks = target[1] / ((s * W).sum() / W.sum()); dh, ks = round(dh, 5), round(ks, 5); s2 = np.clip(s * ks, 0, 0.92); h2 = np.clip(h + dh, 8, 55) / 60
    q = mx * (1 - s2); n = np.dstack([mx, q + (mx - q) * np.clip(h2, 0, 1), q]); a[..., :3] = c * (1 - w[..., None]) + n * w[..., None]; return a
parts, screws, meta = {}, {}, {}
def put(n, a, kind, scr=(), keep=None, **k):                # scr = [(stamp, x, y)...] in the part's own px; k = changes for parts.json
    a = a.copy()
    for st, x, y in scr:
        h = st.shape[0] // 2; over(a, st.copy(), int(round(x)) - h, int(round(y)) - h); screws.setdefault(n, []).append([x + P, y + P, h + 1])
    if kind: a = tone(a, MENU if kind == "menu" else MATCH, keep)
    parts[n] = a; meta[n] = k

# ---------------------------------------------------------------------------------------------- menu
sc = stamp(4, 43, 209, 10.5); sc_s = stamp(4, 43, 209, 10.5, 0.85); sc_p = stamp(2, 930, 368, 9.5, 1.05)
kov, kov_lit = cut(3, 8, 770, 540, 1020), cut(3, 545, 770, 1078, 1020); s = 132 / 246
def trim(a, e=2):                                           # tight box of the paint, read across its middle, e px inside the painted edge
    m = a[..., 3] > 0.5; h, w = m.shape; y, x = np.where(m[:, int(w * .4):int(w * .6)].mean(1) > 0.8)[0], np.where(m[int(h * .4):int(h * .6)].mean(0) > 0.8)[0]; return a[y[0] + e:y[-1] + 1 - e, x[0] + e:x[-1] + 1 - e]
kov, kov_lit = trim(kov), trim(kov_lit)
def glass(a, i=10, hole=None):                              # a lit state = only its glass, neutral: the game lays it in a player's colour over the dark key (the brass stays brass)
    H, W = a.shape[:2]; m = np.pad(rr(W - 2 * i, H - 2 * i, min(H, W) // 2 - i if W > 240 else 66 - i), i)
    if hole: X, Y = np.meshgrid(grid(W, hole[0]), grid(H, hole[1])); m = m * np.clip(np.hypot(X, Y) - hole[2] + 0.5, 0, 1)
    a = a.copy(); g = a[..., :3].mean(2, keepdims=True); a[..., :3] = g; a[..., 3] *= N.gaussian_filter(m, 0.7); return a
def key(W, H=132, lit=False): a = kov_lit if lit else kov; return frame(a, H / a.shape[0], W, H, 70, 64, 64, "LR" if not lit else "L")
for lit in ("", "-lit"):
    gl_ = glass if lit else (lambda a, *k: a)
    put("key-oval" + lit, gl_(key(522, lit=bool(lit))), "menu" if not lit else None); put("key-bottom" + lit, gl_(key(330, lit=bool(lit))), "menu" if not lit else None)
    a = key(258, lit=bool(lit)); fc = fit(3, 121, 215, 88, tol=6); print("picture", fc[:3], fc[4:]); d = disc(sheet(3), fc[0], fc[1], 96, [(0, 0), (41, fc[2] - 12), (47.5, fc[2])], 0.54, fc[3]); d = tone(d, MENU); X, Y = np.meshgrid(grid(258, 57), grid(132, 66)); R = np.hypot(X, Y)
    a[..., :3] *= (1 - 0.45 * np.clip(1 - (R - 47) / 7, 0, 1) * (R > 40))[..., None]; a = tone(a, MENU); over(a, ringcut(d, 41), 57 - 48, 66 - 48); a[..., 3] *= np.clip(R - 41 + 0.5, 0, 1); put("key-picture" + lit, gl_(a, 10, (57, 66, 48.5)), None)
    b = trim(cut(3, 12 if not lit else 545, 384, 540 if not lit else 1073, 736)); a = tone(frame(b, 153 / b.shape[0], 234, 153, 76, 74, 74, "L"), MENU)
    fc = fit(3, 276 if not lit else 808, 508, 84, tol=6); print("choice", fc[:3], fc[4:]); d = disc(sheet(3), fc[0], fc[1], 92, [(0, 0), (38, fc[2] - 13), (45.5, fc[2])], 0.53, fc[3]); over(a, tone(d, MENU), 117 - 46, 54 - 46); put("key-skill-choice" + lit, gl_(a, 10, (117, 54, 46)), None)
a = tone(key(522, 135), MENU); w = tone(frame(trim(np.dstack([cut(3, 58, 1116, 337, 1303)[..., :3], rr(279, 187, 34)])), 0.5, 130, 97, 24, 24, 24, "L"), MENU); w[..., 3] = rr(130, 97, 23); over(a, w, 25, 19); put("key-map", a, None)
g = trim(cut(4, 20, 966, 1066, 1246)); gk = lambda W, H, i: np.pad(rr(W - 2 * i, H - 2 * i, 40), i)
a = frame(g, 204 / g.shape[0], 678, 204, 90, 90, 90, "L"); gs = stamp(4, 93, 1107, 14, 0.74)   # one screw a side (Daniele 2026-12-28: the painted pair "looks like a hallucination")
def plate_clean(a, x0, x1, y0, y1, dx):                          # the painted screws out: the plate's own paint from dx px beside them, its light matched above and below
    b = a[..., :3].copy(); n = 8; xs = slice(x0 + dx, x1 + dx); ys = slice(y0, y1); sm = lambda q: N.gaussian_filter1d(q.mean(0), 2.0, axis=0)
    up = sm(b[y0 - n:y0, x0:x1]) / sm(b[y0 - n:y0, xs]); lo = sm(b[y1:y1 + n, x0:x1]) / sm(b[y1:y1 + n, xs]); t = np.linspace(0, 1, y1 - y0)[:, None, None]
    m = np.zeros(a.shape[:2]); m[y0 + 3:y1 - 3, x0 + 2:x1 - 2] = 1; m = N.gaussian_filter(m, 1.2)[ys, x0:x1, None]
    a[ys, x0:x1, :3] = b[ys, x0:x1] * (1 - m) + b[ys, xs] * (up[None] * (1 - t) + lo[None] * t) * m
plate_clean(a, 11, 68, 84, 122, 57); a[:, 339:] = flip(a[:, :339])
put("key-gold", a, "menu", [(gs, 40, 102), (flip(gs), 638, 102)], gk(678, 204, 13), margins=[92, 90, 92, 90])
g = trim(cut(2, 878, 265, 1295, 470)); a = frame(g, 204 / g.shape[0], 474, 204, 84, 90, 90, "L"); a[..., 3] = rr(474, 204, 74); put("play-raised", a, "menu", [(sc_p, 51, 103), (sc_p, 422, 103)], gk(474, 204, 22))
# the bottom bar: the left end with its rivet, a middle that repeats (its mirror on itself), the pipe, the two bent sleeves
bar = sheet(2)[305:453].copy(); yy = np.where(bar[:, 700, 3] > 0.5)[0]; bar = bar[yy[0]:yy[-1] + 1]; hb = bar.shape[0]; k = 153 / hb
col = np.median(bar[:, 595:601], 1); rim = rs(bar[:, 400:530], 130 * k, 153); mid = np.repeat(rs(np.repeat(col[:, None], 8, 1), 8, 153)[:, 4:5], 90, 1)
yb = np.arange(153); wr = np.clip((13.5 - np.minimum(yb, 152 - yb)) / 2, 0, 1)[:, None, None]; mid = rim[:, 20:110] * wr + mid * (1 - wr); mid[..., 3] = 1; hm = np.concatenate([mid, flip(mid)], 1)
X, Y = np.meshgrid(np.arange(108) + 0.5, np.arange(153) + 0.5); dx = np.maximum(76.5 - X, 0); R = np.hypot(dx, Y - 76.5); th_ = np.arctan2(dx, 76.5 - Y); D = np.clip(76.5 - R, 0, 76) - 0.5   # depth from the edge; angle from the top
hx = np.tile(hm, (1, 3, 1)); s_ = 180 + np.where(dx > 0, -th_ * 70, X - 76.5); s2_ = 180 + np.where(dx > 0, -(np.pi - th_) * 70, X - 76.5)
up_, lo_ = at(hx, D, s_), at(hx, 152 - D, s2_); w = np.clip((th_ - 1.1) / (np.pi - 2.2), 0, 1)[..., None]; e = up_ * (1 - w) + lo_ * w; e[..., 3] = rr(216, 153, 76.5)[:, :108]
rv = stamp(2, 304, 380, 10, 1.05); put("housing-left", e, "menu", [(rv, 29, 77)]); put("housing-right", flip(e), "menu", [(rv, 78, 77)])
put("housing-middle", hm, "menu", repeat=180, margins=[0, 9, 0, 9])
pp = trim(cut(2, 30, 328, 160, 428)); k = 93 / pp.shape[0]; L = 72; q = rs(pp, L * pp.shape[1] / 65.0, 93); t0 = 12; tile = q[:, t0:t0 + L].copy(); ov = 10; w = ((np.arange(ov) + 0.5) / ov)[None, :, None]
tile[:, -ov:] = tile[:, -ov:] * (1 - w) + q[:, t0 - ov:t0] * w; tile[..., 3] = tile[:, 20:21, 3]; put("menu-tube-straight", np.concatenate([tile] * 3, 1), "menu", repeat=72, margins=[0, 0, 0, 0])
def outline(pts, x0, y0, w, h, soft=0.45, ss=8):            # a hand-traced outline (sheet px, closed curve through the points) as a soft mask
    from PIL import ImageDraw
    q = np.array(pts, float); q = np.vstack([q, q[:1]]); t = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; u = np.linspace(0, t[-1], 1600); x, y = [N.gaussian_filter1d(np.interp(u, t, q[:, c]), 5, mode="wrap") for c in (0, 1)]
    im = Image.new("L", (w * ss, h * ss)); ImageDraw.Draw(im).polygon([((a - x0) * ss, (b - y0) * ss) for a, b in zip(x, y)], fill=255); return N.gaussian_filter(np.asarray(im) / 255.0, soft * ss).reshape(h, ss, w, ss).mean((1, 3))
# one brass band, whole: rounded top and bottom, the bright rim on both sides and the dark inside of its open end (traced on the sheet at 14x)
BAND = [(184, 325.6), (211, 325.6), (214.5, 326.8), (217.6, 329.6), (219.6, 332.8), (215, 333.3), (210.5, 335.2), (206.5, 339.5), (203.4, 345), (201.2, 352), (199.8, 360), (199, 370), (198.7, 380), (199, 390), (199.9, 398), (201.4, 405), (203.5, 412), (206, 417.8), (209.2, 421.6), (218.3, 422.3),
        (216.8, 425.6), (214, 428.6), (211, 430.8), (208, 431.6), (185, 431.6), (181, 430.4), (176, 427), (172.2, 422), (168.9, 415.5), (166.2, 407.5), (164.2, 398.5), (163, 389), (162.6, 379), (163, 369), (164.2, 358.5), (166.1, 348.5), (168.7, 340.5), (172.2, 333.6), (175.8, 329.3), (180, 326.6)]
bx, by, bw, bh = 162, 325, 58, 107; sl = np.dstack([np.asarray(Image.open("%s/interface-12/sheet-2-bar.png" % REF).convert("RGB"))[by:by + bh, bx:bx + bw] / 255.0, outline(BAND, bx, by, bw, bh)])
core = sl[..., 3] > 0.97; ix = N.distance_transform_edt(~core, return_distances=False, return_indices=True); sl[..., :3] = sl[ix[0], ix[1], :3]; sl = rs(sl, 60, 111)
put("menu-sleeve", sl, "menu", margins="fixed")
# plates: header, panel, tab + panel and quote box as ONE frame
def findscrews(a, k): g = a[..., :3].max(2); return [(x, y) for x, y in k]
def swept(a, R, d=13):                                      # the four corners of a frame: its own straight rims swept round them (the painted corner has a torn dark edge); left half, then its mirror
    H, W = a.shape[:2]; o = a.copy()
    for top in (True, False):
        q = a if top else a[::-1]; n = R + 10; gx, gy = np.meshgrid(np.arange(n) + 0.5, np.arange(n) + 0.5); X, Y = np.maximum(R - gx, 0), np.maximum(R - gy, 0); th = np.arctan2(X, np.maximum(Y, 1e-6)); th = np.where((X == 0) & (Y == 0), np.pi / 4, th); dep = np.where((X == 0) & (Y == 0), 99, np.minimum(R - np.hypot(X, Y), 99)); k = np.clip(dep, 0, 40) - 0.5
        A = at(q, k, 2 * n - R + R * th - np.maximum(gx - R, 0)); B = at(q, 2 * n - R + R * (np.pi / 2 - th) - np.maximum(gy - R, 0), k)   # (sampled 10 px further on, where the rim is straight)
        w = np.clip((th - np.pi / 4) / 0.9 + 0.5, 0, 1)[..., None]; E = A * (1 - w) + B * w
        m = np.clip((d - dep) / 3, 0, 1)[..., None]; c = q[:n, :n] * (1 - m) + E * m; c[..., 3] = np.clip(dep + 0.5, 0, 1)
        if top: o[:n, :n] = c
        else: o[H - n:, :n] = c[::-1]
    o[:, W - W // 2:] = flip(o[:, :W // 2]); return o
hd = trim(cut(4, 12, 24, 1074, 144)); hh = hd.shape[0]; y0, y1 = 18 * 1.2, 153 - (hh - 92) * 1.2; put("header", swept(frame(hd, 1.2, 946, 153, 44, 44, 44, "L"), 22), "menu", [(sc, x, y) for x in (21, 924) for y in (y0, y1)], margins=[44, 44, 44, 44])
pn = trim(cut(4, 13, 177, 540, 697)); pn = unscrew(pn, [(27, 28), (27, pn.shape[0] - 30)], 14); panel = lambda W, H: swept(frame(pn, 1.0, W, H, 48, 48, 48, "L"), 36)
put("panel", panel(570, 594), "menu", [(sc, 30, 31), (sc, 539, 31), (sc, 30, 562), (sc, 539, 562)], margins=[48, 48, 48, 48])
def tabbed(W, H, tw, th, drop):                             # one frame: the left rim runs from the tab's corner to the foot; the tab's lower rim meets it from the side
    w = W + W % 2; full = np.zeros((H, w, 4)); full[drop:] = panel(w, H - drop)
    tab = frame(trim(cut(4, 552, 171, 940, 271)), 1.0, tw * 2, th, 60, 44, 44, "R")[:, tw:]          # its right end (the left one is the painted fault)
    top = panel(tw * 2, 400)[:th, :tw]                      # upper left corner and upper rim: the panel's own
    k = np.clip((np.arange(tw) - (tw - 90)) / 24, 0, 1)[None, :, None]; T = top * (1 - k) + tab * k; kk = np.clip((np.arange(th) - (th - 17)) / 2, 0, 1)[:, None, None]; T = T * (1 - kk) + tab * kk
    out = rr(tw * 2, th, 44)[:, tw:]; T[..., 3] = np.where(np.arange(tw)[None] < tw - 80, top[..., 3], np.minimum(tab[..., 3], out))
    R = min(44, th / 2); x0 = int(tw - R); X, Y = np.meshgrid(np.arange(x0, tw) + 0.5 - (tw - R), np.arange(th) + 0.5)   # the round end: the straight rims swept round it, so one thickness and no kink
    cy = np.clip(Y, R, th - R); dep = R - np.hypot(X, Y - cy); arc = R * np.arctan2(X, np.maximum(np.abs(Y - cy), 1e-6)) + np.minimum(np.abs(Y - R), np.abs(Y - (th - R))) * (cy == Y)
    cx = np.clip(x0 - 1 - arc, 0, None); E = at(T, np.clip(dep, 0, 40) - 0.5, cx); B = at(T, th - 0.5 - np.clip(dep, 0, 40), cx); kb = np.clip((Y - th / 2) / 14 + 0.5, 0, 1)[..., None]
    E = E * (1 - kb) + B * kb; kd = np.clip((19 - dep) / 4, 0, 1)[..., None]; al = np.clip(dep + 0.5, 0, 1); T[:, x0:] = T[:, x0:] * (1 - kd) + E * kd; T[:, x0:, 3] = al
    sh = np.zeros((H, w)); sh[:th, :tw] = T[..., 3]; sh = N.gaussian_filter(sh, 4); full[..., :3] *= (1 - 0.6 * sh)[..., None]   # its soft shadow on the plate
    over(full, T, 0, 0); n = 11; left = panel(w, H + 200)[100:100 + H]
    x = np.clip((n - np.arange(60)) / 2, 0, 1)[None, :, None] * np.clip(np.minimum(np.arange(H - 80), H - 81 - np.arange(H - 80)) / 26, 0, 1)[:, None, None]; full[40:H - 40, :60] = full[40:H - 40, :60] * (1 - x) + left[40:H - 40, :60] * x   # the left rim: one line from the corner to the foot
    return full[:, :W]
put("panel-tab", tabbed(568, 636, 512, 120, 54), "menu", [(sc, 32, 88), (sc, 537, 86), (sc, 30, 604), (sc, 537, 604)], margins=[516, 132, 48, 48])
put("quote-box", tabbed(570, 171, 320, 78, 38), "menu", [(sc_s, 31, 48), (sc_s, 540, 67), (sc_s, 30, 141), (sc_s, 539, 141)], margins=[324, 86, 48, 46])
pg = trim(cut(4, 25, 1314, 516, 1380)); put("progress", frame(pg, 24 / pg.shape[0], 360, 24, 20, 11, 11, "L"), "menu", margins=[20, 10, 20, 10])
cf = trim(cut(4, 540, 1276, 1066, 1421), 0); put("chat-field", frame(cf, 132 / cf.shape[0], 502, 132, 24, 24, 24, "L"), None, margins=[22, 22, 22, 22])
# the round window: 16 bolts pulled to exact 22.5 degree steps, the glass apart (it lies over the unit)
B = [(1168, 615), (1127, 820), (1011, 987), (840, 1110), (626, 1152), (419, 1110), (243, 987), (127, 820), (83, 614), (125, 415), (239, 229), (419, 107), (626, 66), (840, 107), (1011, 229), (1128, 414)]
cx, cy = 626.0, 611.0; kn = []
for i, (x, y) in enumerate(B): kn.append((22.5 * i, np.degrees(np.arctan2(y - cy, x - cx)) % 360 if i else np.degrees(np.arctan2(y - cy, x - cx)), np.hypot(x - cx, y - cy) / (549.0 if i % 2 == 0 else 546.0)))
kn.append((360, kn[0][1] + 360, kn[0][2])); kn.append((382.5, kn[1][1] + 360, kn[1][2])); po = disc(sheet(1), cx, cy, 576, [(0, 0), (225, 463), (288, 598)], 0.5, kn, "L")
gl = disc(sheet(1), cx, cy, 456, [(0, 0), (228, 469)], 0.5); 
def bolts(n, R, big, small): return [((big if i % 2 == 0 else small), n / 2 - 0.5 + R[i % 2] * np.cos(np.radians(22.5 * i)), n / 2 - 0.5 + R[i % 2] * np.sin(np.radians(22.5 * i))) for i in range(16)]
po = ringcut(po, 225); po = np.concatenate([po[:, :288], po[:, :288][:, ::-1]], 1); put("porthole", po, "menu", bolts(576, (549 * 288 / 598.0, 546 * 288 / 598.0), stamp(1, 239, 229, 28, 0.4816), stamp(1, 419, 107, 19, 0.4816)))
Xg = np.hypot(*np.meshgrid(grid(456, 228), grid(456, 228))); gc = rs(cut(1, 157, 142, 1095, 1080), 456, 456)[..., :3]; lum = gc.max(2); al = np.clip((lum - 0.13) / 0.55, 0, 0.85); vg = np.clip((Xg - 190) / 38, 0, 1) ** 2 * 0.55
A = al + vg * (1 - al); gg = np.where(A[..., None] > 0, gc * al[..., None] * 1.15 / np.maximum(A[..., None], 1e-4), 0).clip(0, 1); parts["porthole-glass"] = np.dstack([gg, A * np.clip(228 - Xg, 0, 1)]); meta["porthole-glass"] = {}
# ---------------------------------------------------------------------------------------------- match
ms = stamp(5, 77, 169, 5.6, 0.97)
tb = trim(cut(5, 240, 14, 490, 206)); k = 165 / tb.shape[0]; t = rs(tb, tb.shape[1] * k, 165); w = t.shape[1]; h = np.concatenate([flip(t), t, flip(t), t], 1)[:, :636]; put("top-bar", np.concatenate([flip(h), h], 1), "match", margins=[4, 34, 4, 34])
def screwed(x, y, R, src, n, st, ang=45):                   # four screws at equal angles, away from the painted ones (which are covered)
    return [(st, n / 2 - 0.5 + R * c, n / 2 - 0.5 + R * d) for c, d in [(-0.7071, -0.7071), (0.7071, -0.7071), (-0.7071, 0.7071), (0.7071, 0.7071)]]
fc = oval(138, 110.5, 95.8, 98.6); print("portrait", [round(float(v), 2) for v in fc[:3] + fc[4:]]); a = patch(patch(disc(sheet(5), fc[0], fc[1], 188, [(0, 0), (81, fc[2] - 18), (94, fc[2])], 0.97, fc[3]), 180, 11, -20), 0, 11, 20)
for q_, b_ in ((45, 16), (135, -16), (-45, -16), (-135, 16)): a = patch(a, q_, 11, b_)
put("portrait", ringcut(a, 81), "match", screwed(0, 0, 86.5, 0, 188, ms))
st5 = trim(cut(5, 498, 96, 951, 145)); put("share-tube", frame(st5, 42 / st5.shape[0], 432, 42, 56, 20, 20, "L"), "match")
fc = oval(1012, 386.5, 122.5, 123); print("round", [round(float(v), 2) for v in fc[:3] + fc[4:]]); a = patch(patch(disc(sheet(5), fc[0], fc[1], 132, [(0, 0), (52, fc[2] - 26), (66, fc[2])], 0.54, fc[3]), 180, 13, -22), 0, 13, 22); put("key-round", a, "match", screwed(0, 0, 57.8, 0, 132, stamp(5, 934, 309, 8, 0.62)))
fc = fit(5, 1260, 393, 76); put("chat-counter", disc(sheet(5), fc[0], fc[1], 60, [(0, 0), (30, fc[2])], 0.4, fc[3]), "match")
for lit, x0 in (("skill", 0), ("skill-armed", 383)):
    fc = fit(5, 273 + x0, 354, 134, 185, 355); fc = fc[:3] + (ticks(5, fc, 0.795, top=True),) + fc[4:]; print(lit, [round(float(v), 2) for v in fc[:3] + fc[4:]]); top = disc(sheet(5), fc[0], fc[1], 176, [(0, 0), (56, fc[2] * 0.63), (72, fc[2] * 0.79), (88, fc[2])], 0.65, fc[3]); a = np.zeros((255, 216, 4)); up = top[:88]; lowr = top[:88][::-1]   # (its foot is hidden: the upper half serves for the lower)
    X, Y = np.meshgrid(grid(176, 88), np.arange(88) + 0.5); R = np.hypot(X, Y); w = (np.clip((62 - R) / 6, 0, 1) * np.clip(Y / 2, 0, 1))[..., None]; lowr = lowr.copy(); lowr[..., :3] = lowr[..., :3] * (1 - w) + N.gaussian_filter1d(up[84:88, :, :3].mean(0), 5, axis=0)[None] * w
    dial = np.concatenate([up, lowr], 0); over(a, dial, 20, 2); a[146:] = 0
    pl = trim(cut(5, 99 + x0, 387, 446 + x0, 556)); c = pl.shape[1] // 2; b = pl.shape[0] - 30; u = ((np.arange(76) + 0.5) / 76)[None, :, None]; z = pl[b:, c - 64:c - 38].mean(1)[:, None] * (1 - u) + pl[b:, c + 38:c + 64].mean(1)[:, None] * u; w = np.clip((np.arange(30) + 1) / 10, 0, 1)[:, None, None]; pl[b:, c - 38:c + 38] = pl[b:, c - 38:c + 38] * (1 - w) + z * w; pill = frame(np.dstack([pl[..., :3], rr(pl.shape[1], pl.shape[0], pl.shape[0] * 0.485)]), 216 / pl.shape[1], 216, 115, 60, 50, 50, "L")
    sh = N.gaussian_filter(np.pad(pill[..., 3], ((140, 0), (0, 0))), 4); a[..., :3] *= (1 - 0.6 * sh)[..., None]; over(a, pill, 0, 140); put(lit, a, "match")
hb = trim(cut(5, 35, 577, 1414, 661)); put("hint-bar", frame(hb, 1.16, 1290, 93, 34, 34, 34, "L"), "match", margins=[34, 34, 34, 34])
mc = trim(cut(5, 227, 675, 1222, 888)); c = frame(mc, 0.86, 568, 180, 24, 24, 24, "L"); inn = rs(cut(5, 440, 700, 1010, 812), 568, 180); h = np.concatenate([inn[:, :284], flip(inn[:, :284])], 1); m = np.pad(N.gaussian_filter(rr(568 - 40, 180 - 40, 8), 2), 20)[..., None]
topr = rs(mc[:24, 300:584], 284, 24 * 0.86 + 0.5); c[..., :3] = c[..., :3] * (1 - m) + h[..., :3] * m; put("machine-card", c, "match")
tp = trim(cut(5, 216, 964, 510, 1023)); q = rs(tp, 72 * tp.shape[1] / 110.0, 36)[:, 20:92]; put("tube-straight", np.concatenate([q, flip(q)], 1), "match", repeat=144, margins=[0, 0, 0, 0]); parts["tube-straight"][..., 3] = parts["tube-straight"][:, 30:31, 3]
bd = rs(cut(5, 633, 944, 747, 1062), 76.0, 78.67); lift = lambda a: np.dstack([np.clip(a[..., :3] * 0.92 + np.array([22., 23., 26.]) / (255. if a[..., :3].max() <= 1.5 else 1.) * np.clip(a[..., :3].mean(-1) / (0.07 * (1. if a[..., :3].max() <= 1.5 else 255.)), 0, 1)[..., None], 0, None), a[..., 3]])   # the pipe as light as in B5-1; its outline stays dark
parts["tube-straight"] = lift(parts["tube-straight"])
Cb = (746.0, 946.0); X, Y = np.meshgrid(np.arange(75) + 0.5 - 75, np.arange(75) + 0.5); R = np.hypot(X, Y); T = np.arctan2(Y, -X); m5 = sheet(5)[..., 3]   # a true quarter ring, 39 to 75 px, over the painted one's own edges at every angle
A_ = np.linspace(0.02, np.pi / 2 - 0.02, 60); q = np.arange(40, 130, 0.25); ed = []
for t_ in A_: v = np.where(N.map_coordinates(m5, [Cb[1] + np.sin(t_) * q, Cb[0] - np.cos(t_) * q], order=1) > 0.5)[0]; ed.append((q[v[0]], q[v[-1]]))
ed = np.array(ed); ed = np.stack([N.gaussian_filter1d(N.median_filter(ed[:, c], 9), 3) for c in (0, 1)], 1); print("bend", ed.min(0), ed.max(0)); r0, r1 = np.interp(T, A_, ed[:, 0]), np.interp(T, A_, ed[:, 1]); q = r0 + 0.6 + (R - 39) / 36 * (r1 - r0 - 1.2)
bd = at(sheet(5), Cb[1] + np.sin(T) * q - 0.5, Cb[0] - np.cos(T) * q - 0.5); bd[..., 3] = np.clip(75 - R + 0.5, 0, 1) * np.clip(R - 39 + 0.5, 0, 1)
put("tube-bend-90", lift(bd), "match")
# an upright tube = the straight one with the light of the bend's upper end (it is lit from the middle, the level tube from above), so both sides of the joint are one tube
ps = N.gaussian_filter1d(parts["tube-straight"][..., :3].mean(1), 0.8, axis=0); pb = N.gaussian_filter1d(parts["tube-bend-90"][1:9, :36, :3].mean(0), 0.8, axis=0)
put("tube-upright", np.dstack([np.clip(parts["tube-straight"][..., :3] * (pb / np.maximum(ps, 1e-3))[:, None], 0, 1), parts["tube-straight"][..., 3]]), None, repeat=144, margins=[0, 0, 0, 0])
te = cut(5, 1009, 918, 1163, 1020); q = rs(te, 102.67, 68)[1:67, :102]; q[:36, :, 3] = 1; q[44:, 33:69, 3] = 1; q[40:, :30, 3] = 0; q = np.concatenate([q[:, :51], flip(q[:, :51])], 1); put("tube-tee", lift(q), "match")
co = trim(cut(5, 172, 960, 214, 1027), 0); q = rs(co, co.shape[1] * 42.0 / co.shape[0], 42); q = q[:, :8]; v0, v1 = q[11], q[31]; u = ((np.arange(19) + 0.5) / 19)[:, None, None]; w = np.clip((np.arange(8) - 2) / 2.0, 0, 1)[None, :, None]
q[12:31] = q[12:31] * (1 - w) + (v0[None] * (1 - u) + v1[None] * u) * w; q = np.concatenate([q, flip(q)], 1); q[..., 3] = rr(16, 42, 3.2); cs = stamp(5, 192, 992, 7, 0.62); put("tube-collar", q, "match", [(cs, 7.5, 20.5)])
fc = oval(263, 210, 172.8, 176.8); print("ring", [round(float(v), 2) for v in fc[:3] + fc[4:]]); put("machine-ring", ringcut(patch(patch(disc(sheet(6), fc[0], fc[1], 392, [(0, 0), (178, fc[2] - 20), (196, fc[2] - 0.5)], 1.0, fc[3]), 180, 5, -9), 0, 5, 9), 180), "match")
fc = fit(6, 261, 594, 163, 185, 355); fc = (fc[0], fc[1], fc[2] - 2) + (ticks(6, fc, 0.835),) + fc[4:]; print("dial", [round(float(v), 2) for v in fc[:3] + fc[4:]]); dl = disc(sheet(6), fc[0], fc[1], 200, [(0, 0), (86, fc[2] * 0.84), (100, fc[2])], 0.62, fc[3]); up = dl[:100]; dl = np.concatenate([up, up[::-1]], 0); a = np.zeros((201, 234, 4)); over(a, dl, 17, 0)
nm = trim(cut(6, 88, 613, 435, 708)); nm = np.dstack([nm[..., :3], rr(nm.shape[1], nm.shape[0], nm.shape[0] * 0.49)]); pr = trim(cut(6, 160, 706, 364, 797)); pr = np.dstack([pr[..., :3], rr(pr.shape[1], pr.shape[0], pr.shape[0] * 0.48)])
for im, W, H, x, y in ((pr, 104, 54, 65, 147), (nm, 234, 62, 0, 87)):
    t = frame(im, 0.62, W, H, H // 2 - 2, H // 2 - 4, H // 2 - 4, "L"); sh = np.zeros((201, 234)); sh[y:y + H, x:x + W] = t[..., 3][:201 - y]; a[..., :3] *= (1 - 0.6 * N.gaussian_filter(sh, 3))[..., None]; over(a, t, x, y)
put("action-key", a, "match")
pp = trim(cut(6, 47, 848, 497, 982)); put("price-plate", frame(np.dstack([pp[..., :3], rr(pp.shape[1], pp.shape[0], pp.shape[0] * 0.48)]), 52 / pp.shape[0], 238, 52, 28, 24, 24, "L"), "match", margins=[28, 24, 28, 24])
# the send ring: quarters of one true ring; the narrow sectors take the same quarter's marks one by one (whole marks at equal angles)
E0 = [(0, 1.0), (90, 488 / 478.0), (180, 1.0), (270, 488 / 478.0), (360, 1.0)]; fb = fit(6, 985.5, 498.5, 478, tol=14); print("send", [round(float(v), 2) for v in fb[:3] + fb[4:]]); kn = fb[3]
RAD = [(0, 0), (171, 172), (187, 197), (300, 390), (340, 451), (360, fb[2])]; rg = tone(disc(sheet(6), fb[0], fb[1], 720, RAD, 0.75, kn, "R"), MATCH); rg = ringcut(rg, 172)
for n, x, y in (("send-25", 0, 0), ("send-50", 360, 0), ("send-75", 360, 360), ("send-all", 0, 360)): put(n, rg[y:y + 360, x:x + 360], None)
fc = fit(6, 985.5, 495, 196); print("centre", [round(float(v), 2) for v in fc[:3] + fc[4:]]); put("send-centre", disc(sheet(6), fc[0], fc[1], 162, [(0, 0), (69, fc[2] * 0.87), (81, fc[2])], 0.42, fc[3]), "match")
big = sheet(6)
q = np.arange(3, 88, 0.1); an = np.radians(q); pr_ = np.mean([N.map_coordinates(rg[..., :3].mean(2), [360 - np.cos(an) * R - 0.5, 360 + np.sin(an) * R - 0.5], order=1) for R in range(320, 327)], 0); pk = [q[i] for i in range(20, len(q) - 20) if pr_[i] == pr_[i - 20:i + 21].max() and pr_[i] > np.median(pr_) + 0.12]; print("marks", np.round(pk, 1)); MK = np.array(pk)
def sector(W, H, span, marks):
    X, Y = np.meshgrid(grid(W, W / 2), np.arange(H) + 0.5 - 360); R = np.hypot(X, Y); T = np.degrees(np.arctan2(X, -Y)); hw = span / 2; dist = (hw - abs(T)) * np.pi / 180 * R   # px from the side
    w2 = W // 2; u = (abs(T) / hw).clip(0, 1); per = 2.0 * hw / marks; pos = (-abs(T) + hw) / per; i = np.floor(pos); ph = pos - i     # mark i of the half, place in its period
    ts = MK[np.clip(i, 0, 6).astype(int) + 1] + np.clip((ph - 0.5) * per, -2.6, 2.6); ts = np.where(dist < 9, np.degrees(np.minimum(dist, 40) / np.maximum(R, 1)), ts)
    ang = np.radians(-90 + ts); kk = np.interp(np.degrees(ang) % 360, [p[0] for p in kn], [p[2] for p in kn]); q = np.interp(R, [p[0] for p in RAD], [p[1] for p in RAD]) * kk
    o = at(big, fb[1] + np.sin(ang) * q - 0.5, fb[0] + 7 + np.cos(ang) * q - 0.5); o[..., 3] = np.clip(360 - R + 0.5, 0, 1) * np.clip(R - 172 + 0.5, 0, 1) * np.clip(dist + 0.5, 0, 1); o[:, w2:] = flip(o)[:, w2:]; return o
for n, W, H, sp, mk in (("send-sector-67", 400, 217, 67.5, 8), ("send-sector-45", 276, 201, 45, 6), ("send-sector-34", 208, 195, 33.75, 4)): put(n, sector(W, H, sp, mk), "match")
# ---------------------------------------------------------------------------------------------- out
d = json.load(open(REF + "/interface-11/parts.json", encoding="utf8")); J = {p["name"]: p for p in d["parts"]}; new = []
for n, a in parts.items():
    a = np.pad(a, ((P, P), (P, P), (0, 0))); a = np.floor(a.clip(0, 1) * 255 + 0.5 + 2e-3).astype(np.uint8); a[a[..., 3] == 0] = 0; Image.fromarray(a).save("%s/painted/%s.png" % (OUT, n), optimize=True)
    b = n if n in J else (n.rsplit("-", 1)[0] if n.rsplit("-", 1)[0] in J and n.endswith(("lit", "armed")) else n)
    if b != n: continue
    p = {k: v for k, v in J.get(n, {"name": n, "margins": "fixed"}).items() if k not in ("repeat", "repeat_length", "mode") or (k == "repeat" and "count" in v)}; p["canvas_size"] = [a.shape[1], a.shape[0]]; m = dict(meta[n]); L = m.pop("repeat", 0); p.update(m)
    if L: p.update(mode="repeat", repeat_length=L, repeat={"axis": "x", "length": L})
    new.append(p)
d["parts"] = new; json.dump(d, open(OUT + "/parts.json", "w", encoding="utf8"), indent=1); json.dump(screws, open(OUT + "/screws.json", "w")); print(len(parts), "parts")
