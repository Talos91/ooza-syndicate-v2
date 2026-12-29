"""Astra's round 16 vat window (ARMIES) with exact shapes: the paint stays, the outlines become geometry. Sources are only read.
  python tools/vat_window_exact.py <interface-16 folder> <out folder>
Same 1340 x 1240 canvas. Ring centre C, opening 450, inner copper 450-460, outer copper 511-525; plate 1056 x 132 round 750; left = right except the collar.
Also writes for the game: flow-<army>.png (the stream unrolled along its fall: across = x, along = y) and flow-streaks.png (its moving light, seamless)."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter, gaussian_filter1d, distance_transform_edt, label, binary_fill_holes, median_filter, zoom
SRC, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True)
W, H = 1340, 1240; CX, CY = 750.0, 600.0
R0, R1, R2, R3 = 450.0, 460.0, 511.0, 525.0
PW, PT, PR = 1056.0, 1105.0, 66.0                       # name plate: width, top, half height
CK = 272.0 / 204.0                                      # the collar as tall as the page's other pipe collars (136 page px), one scale both ways
ARMIES = ["vex", "null", "bloom", "ember", "aegis"]
Y, X = np.mgrid[0:H, 0:W].astype(float); X += 0.5; Y += 0.5   # pixel middles: the canvas' own measure


def load(n): return np.asarray(Image.open(os.path.join(SRC, n + ".png")).convert("RGBA")).astype(float)
def save(n, rgb, a): Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).round().astype(np.uint8), "RGBA").save(os.path.join(OUT, n + ".png"))
def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)

def aa(sd): return np.clip(0.5 - sd, 0, 1)              # signed distance (px, < 0 inside) -> cover


def solid(im, level=250):
    """Colour past the painted edge = the nearest whole pixel's (no fringe when an edge moves)."""
    i = distance_transform_edt(im[..., 3] < level, return_distances=False, return_indices=True); c = im[..., :3][i[0], i[1]]
    d = distance_transform_edt(im[..., 3] < level); w = np.clip(d / 2.0, 0, 1)[..., None]; return c * (1 - w) + gaussian_filter(c, (3, 3, 0)) * w      # (outside: no streaks)


def take(rgb, x, y, order=1):                           # x, y in canvas measure
    return np.dstack([map_coordinates(rgb[..., k], [y - 0.5, x - 0.5], order=order, mode="nearest") for k in range(rgb.shape[2])])


def over(rgb, a, top, ta):
    na = ta + a * (1 - ta); s = np.maximum(na, 1e-6)[..., None]
    return (top * ta[..., None] + rgb * (a * (1 - ta))[..., None]) / s, na


frame, plate = load("frame"), load("name-plate"); F = solid(frame)
RR = np.hypot(X - CX, Y - CY); TH = np.degrees(np.arctan2(Y - CY, X - CX)) % 360


# ---------------------------------------------------------------- one screw, round, from the ring's three; and its removal
def screw_from(rgb, cx, cy, w, h, r=13.5, pad=17):
    """The painted screw (w x h, an oval) made round: radius r. Returns rgb, alpha of a (2 pad) square."""
    y, x = np.mgrid[0:2 * pad, 0:2 * pad] + 0.5 - pad
    im = take(rgb, cx + x * (w / 2.0) / r, cy + y * (h / 2.0) / r); d = np.hypot(x, y)
    shade = 0.55 * np.exp(-np.maximum(np.hypot(x, y - 1.0) - r, 0) ** 2 / 5.0)          # its own soft contact shadow
    im = np.where((d <= r + 0.5)[..., None], im, 6.0); return im, np.maximum(aa(d - r), shade * (d > r - 0.5))


def stamp(rgb, a, part, cx, cy):
    im, pa = part; n = im.shape[0]; x0, y0 = int(round(cx - n / 2)), int(round(cy - n / 2)); s = (slice(y0, y0 + n), slice(x0, x0 + n))
    r2, a2 = over(rgb[s], a[s], im, pa * (a[s] > 0.5)); rgb[s], a[s] = r2, a2


def screw_box(rgb, x0, y0, x1, y1):
    c = (rgb[y0:y1, x0:x1, 0] - rgb[y0:y1, x0:x1, 2]) > 20; l, n = label(binary_fill_holes(c)); k = np.argmax(np.bincount(l.ravel())[1:]) + 1
    ys, xs = np.where(l == k); return (x0 + (xs.min() + xs.max() + 1) / 2, y0 + (ys.min() + ys.max() + 1) / 2, xs.max() - xs.min() + 1, ys.max() - ys.min() + 1)


def r_axis(im, w, h):
    return screw_from(F, *im[:2], w, h)


SB = {"top": screw_box(F, 730, 96, 772, 128), "left": screw_box(F, 252, 582, 280, 616), "right": screw_box(F, 1221, 582, 1249, 616)}
S_TOP, S_LEFT, S_RIGHT = (screw_from(F, *SB[k]) for k in ("top", "left", "right"))


# ---------------------------------------------------------------- the ring, unrolled
def edges():
    """Per angle (0.25 deg): the painted radii of the inner copper (from, to) and the outer copper (from, to); nan where covered."""
    n = 1440; out = np.full((n, 4), np.nan); r = np.arange(446, 542, 0.25)
    for i in range(n):
        t = np.radians(i / 4.0); x = CX + r * np.cos(t); y = CY + r * np.sin(t); c = take(F, x[None], y[None])[0]; al = map_coordinates(frame[..., 3], [y - .5, x - .5], order=1)
        cop = (c[:, 0] - c[:, 2] > 24) & (al > 128); k = np.where(np.diff(np.r_[0, cop.astype(int), 0]))[0].reshape(-1, 2); runs = [(r[a], r[b - 1]) for a, b in k if r[b - 1] - r[a] > 3]
        q = [z for z in runs if z[0] < 464]; d = i / 4.0
        if q: out[i, :2] = q[0][0], q[0][1]
        if not 16 < d < 164:
            q = [z for z in runs if z[1] > 503 and z[0] > 498 and z[0] < 516]
            if q: out[i, 2:] = q[0][0], min(q[0][1], 530)
    return out


def even(v, lo, hi, width=81):                            # gaps bridged, single wild angles out, soft along the ring
    i = np.arange(len(v)); ok = ~np.isnan(v); v = np.interp(i, i[ok], v[ok], period=len(v)); v = median_filter(v, 61, mode="wrap"); return np.clip(gaussian_filter1d(v, width / 4, mode="wrap"), lo, hi)


ED = edges(); A, B, C, D = (even(ED[:, k], *z) for k, z in enumerate([(449, 461), (454, 472), (496, 516), (506, 531)]))
RS = np.arange(R0 - 8, R3 + 6, 0.5); TS = np.arange(0, 360, 0.05)   # the straight strip: rows = angle, columns = true radius


def strip(theta, fix_body=True):
    i = theta * 4.0; a, b, c, d = (np.interp(i % 1440, np.arange(1441), np.r_[v, v[0]]) for v in (A, B, C, D)); rs = np.zeros((len(theta), len(RS)))
    for j in range(len(theta)): rs[j] = np.interp(RS, [R0 - 8, R0, R1, R2, R3, R3 + 6], [a[j] - 2, a[j] + 0.6, b[j], c[j], d[j] - 0.9, d[j] - 0.9])
    t = np.radians(theta)[:, None]; return take(F, CX + rs * np.cos(t), CY + rs * np.sin(t))


U = strip(TS); n = len(TS); col = lambda r: int(round((r - RS[0]) * 2)); deg = lambda d: int(round(d * 20))
body = slice(col(R1) + 1, col(R2) - 1); BX = np.arange(U.shape[1])
wb = (smooth(col(R1) - 2, col(R1) + 4, BX) * (1 - smooth(col(R2) - 6, col(R2), BX)))[None, :, None]   # body zone only
for d in (0, 180, 270):                                    # the old screws: the body beside them, mirrored in
    j = np.arange(deg(d - 4), deg(d + 4)); w = np.exp(-(np.abs(np.linspace(-4, 4, len(j))) / 2.9) ** 8)[:, None, None]; src = (2 * deg(d + 4.5) - j) % n; U[j % n] = U[j % n] * (1 - w * wb) + U[src] * (w * wb)
# below the wings and behind the plate nothing outer was painted: the body from the upper half, mirrored; the copper from the clean stretches just above the wings
lo = np.arange(deg(15), deg(165)); up = (n - lo) % n; wl = (smooth(15, 21, TS[lo]) * (1 - smooth(159, 165, TS[lo])))[:, None, None]
low_b = U[up].copy(); dark = (np.median(U[deg(75):deg(105), body], axis=(0, 1)) / np.maximum(np.median(low_b[deg(60):deg(90), body], axis=(0, 1)), 1)); low_b *= np.clip(dark, 0.7, 1.15)
seg = deg(9); base = deg(6); tri = lambda k: base + (seg - 1 - np.abs((k % (2 * seg - 2)) - (seg - 1)))     # back and forth over 9 clean degrees
low_c = np.where((TS[lo] < 90)[:, None, None], U[tri(lo - lo[0])], U[(n // 2 - tri(lo[-1] - lo)) % n])
wc = smooth(col(R2) - 6, col(R2), BX)[None, :, None]; wo = smooth(col(R1), col(R1) + 5, BX)[None, :, None]
U[lo] = U[lo] * (1 - wl * wo) + (low_b * (1 - wc) + low_c * wc) * (wl * wo)
u8 = np.concatenate([U, U[:4]], 0)
P = np.dstack([map_coordinates(u8[..., k], [TH * 20.0, (RR - RS[0]) * 2], order=1, mode="nearest") for k in range(3)])
# where the wings lie, the outer copper runs out into the first feather and comes back under the last; the body between them goes to the edge
T2 = np.where(X < CX, TH, (180 - TH) % 360); hide = np.where((T2 > 120) & (T2 < 162), np.minimum(smooth(159.5, 153, T2), smooth(123.5, 129, T2)), 0)
bodyfill = np.dstack([map_coordinates(u8[..., k], [TH * 20.0, (np.minimum(RR, 2 * (R2 - 5) - RR) - RS[0]) * 2], order=1, mode="nearest") for k in range(3)])
lim = R2 + hide * (R3 + 1 - R2); m = np.where(RR > R2 - 5, 1 - smooth(-1.2, 1.2, RR - lim), 0) * (hide > 0); P = P * (1 - m[..., None]) + bodyfill * m[..., None]
ring_a = aa(RR - R3) * aa(R0 - RR)


# ---------------------------------------------------------------- the wings: the left ones, seated on the new edge, mirrored
def wings():
    z = 4; bx = (268, 780, 500, 1056); c = F[bx[1]:bx[3], bx[0]:bx[2]]; al = frame[bx[1]:bx[3], bx[0]:bx[2], 3]
    m = ((c[..., 0] - c[..., 2]) > 13) & (al > 100) & (RR[bx[1]:bx[3], bx[0]:bx[2]] > 470)
    y, x = np.mgrid[bx[1]:bx[3], bx[0]:bx[2]]; m &= ~((x > 484) & (y > 1036)) & ~((y < 797) & (x < 279.5)) & ~((y < 822) & (x > 281.5 + (y - 790) * 0.58))
    l, k = label(m); size = np.bincount(l.ravel()); keep = np.argsort(size[1:])[::-1][:3] + 1; out = np.zeros(m.shape)
    big = np.zeros((m.shape[0] * z, m.shape[1] * z))
    for q in keep:
        g = gaussian_filter(np.kron(binary_fill_holes(l == q).astype(float), np.ones((z, z))), 1.5 * z); big = np.maximum(big, np.clip((g - 0.46) * 6, 0, 1))
    out = big.reshape(m.shape[0], z, m.shape[1], z).mean((1, 3)); inner = np.dstack([c, np.where(m & (distance_transform_edt(m) > 1.5), 255, 0)]); rgb = solid(inner)
    full = np.zeros((H, W)); fr = np.zeros((H, W, 3)); full[bx[1]:bx[3], bx[0]:bx[2]] = out; fr[bx[1]:bx[3], bx[0]:bx[2]] = rgb; dx, dy = -11, 6
    return np.roll(fr, (dy, dx), (0, 1)), np.roll(full, (dy, dx), (0, 1)), [int(size[q]) for q in keep]


WR, WA, WN = wings(); fl = lambda v: (np.roll(v[:, ::-1], 160, 1))    # mirror about x = 750 (the canvas' own mirror is 670)
for v in (WA, WR): v[:, 750:] = 0
WA2 = fl(WA); WR2 = fl(WR); WA, WR = np.maximum(WA, WA2), np.where((X < CX)[..., None], WR, WR2)


# ---------------------------------------------------------------- the neck: one smooth line from under the wings into the plate
def bez(p, k=200): t = np.linspace(0, 1, k)[:, None]; p = np.array(p, float); return (1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3]


ne = np.vstack([bez([(372, 985), (396, 1003), (411, 1022), (411, 1044)]), bez([(411, 1044), (411, 1080), (352, 1105.5), (290, 1105.5)])])
from PIL import ImageDraw
Z = 4; im = Image.new("L", (W * Z, H * Z), 0); L = [(x * Z, y * Z) for x, y in ne]; R = [((2 * CX - x) * Z, y * Z) for x, y in ne[::-1]]
ImageDraw.Draw(im).polygon(L + [(290 * Z, 1120 * Z), (1210 * Z, 1120 * Z)] + R, fill=255); nm = np.asarray(im).astype(float).reshape(H, Z, W, Z).mean((1, 3)) / 255
nd = distance_transform_edt(nm > 0.5)
PL = solid(plate); tex = PL[1125:1217, 330:1150]; tex = np.concatenate([tex, tex[::-1]], 0); tex = tex - gaussian_filter(tex, (12, 12, 0))
tex = np.tile(tex, (8, 3, 1))[:H, :W]; tone = np.median(F[1050:1092, 420:480], axis=(0, 1))
sh = 1.0 - 0.45 * np.exp(-(nd / 2.5) ** 2) + 0.75 * np.exp(-((nd - 9.0) / 3.6) ** 2) * smooth(1000, 1040, Y) * (1 - 0.6 * smooth(1085, 1105, Y))
sh = sh * (1 - 0.5 * np.exp(-np.maximum(RR - R3, 0) / 7.0)) * (1 - 0.35 * smooth(1092, 1106, Y))
NK = tone * sh[..., None] + tex


# ---------------------------------------------------------------- the collar: straight, its middle on the pipe's middle
def collar():
    ys = np.arange(498, 702); xl = np.array([np.where(frame[y, :300, 3] > 200)[0][0] for y in ys], float); xl = gaussian_filter1d(xl, 6); xr = 231.0; wide = 46.0   # painted width kept
    g = np.zeros((len(ys), int(wide), 3)); xs = np.arange(int(wide)) + 0.5
    for j, y in enumerate(ys): e = min(xl[j], 187.5); g[j] = take(F, (e + 0.8 + (xr - e - 0.8) * xs / wide)[None], np.full((1, len(xs)), y + 0.5))[0]
    riv = [(24.5, 523.5), (23.5, 590.5), (25, 664.5)]; yy, xx = np.mgrid[0:24, 0:24] + 0.5 - 12; best = take(F, 208.3 + xx, 590.3 + yy); rd = np.hypot(xx, yy)
    lum = best.mean(2); ra = smooth(11.5, 8.5, rd)
    clean = g.copy()
    for cx, cy in riv:
        j = np.clip(np.arange(-15, 16) + int(cy) - 498, 0, len(ys) - 1); t = np.linspace(0, 1, len(j))[:, None, None]; a, b = clean[max(j[0] - 1, 0)], clean[min(j[-1] + 1, len(ys) - 1)]
        noise = clean[np.clip(j + (32 if cy < 640 else -32), 0, len(ys) - 1)]; noise = noise - gaussian_filter(noise, (5, 5, 0)); fill = a * (1 - t) + b * t + noise; w = (smooth(15, 11, np.abs(np.linspace(-15, 15, len(j))))[:, None] * smooth(16, 12, np.abs(xs - cx))[None])[..., None]; g[j] = g[j] * (1 - w) + fill * w
    for off in (-70, 0, 70):                              # one rivet, three times, the middle one on the middle line
        s = (slice(102 + off - 12, 102 + off + 12), slice(11, 35)); under = gaussian_filter(g[s], (3, 3, 0)).mean(2, keepdims=True); k = np.clip(under / np.median(lum[rd > 10.5]), 0.7, 1.35); g[s] = g[s] * (1 - ra[..., None]) + best * k * ra[..., None]
    return g


G = collar(); gh, gw = G.shape[0] * CK, G.shape[1] * CK; gx1 = CX - R3 + 1.0; gx0 = gx1 - 41.0 * CK     # it shows as far as the painted one did, in its scale
qx, qy = X - gx0, Y - (CY - gh / 2); CR = np.dstack([map_coordinates(G[..., k], [np.clip(qy / CK - 0.5, 0, G.shape[0] - 1), np.clip(qx / CK - 0.5, 0, G.shape[1] - 1)], order=1, mode="nearest") for k in range(3)])
r = 12.0; ddx = np.maximum(r - qx, 0); ddy = np.maximum(np.abs(Y - CY) - (gh / 2 - r), 0)
sd = np.where((ddx > 0) & (ddy > 0), np.hypot(ddx, ddy) - r, np.maximum(-qx, np.abs(Y - CY) - gh / 2)); CA = aa(sd) * (X < gx1 + 60) * (RR > R3 - 3)
CR = CR * (1 - 0.55 * np.exp(-np.maximum(RR - R3, 0) / 4.0))[..., None]

rgb, a = np.zeros((H, W, 3)), np.zeros((H, W))
rgb, a = over(rgb, a, CR, CA); rgb, a = over(rgb, a, NK, np.where(RR > 480, nm, 0)); rgb, a = over(rgb, a, P, ring_a)
hull = Image.new("L", (W, H), 0); wy = [y for y in range(800, 1012, 2) if (WA[y, :750] > 0.5).any()]; wx = np.array([np.where(WA[y, :750] > 0.5)[0][0] for y in wy], float)
from scipy.ndimage import maximum_filter1d
wx = gaussian_filter1d(maximum_filter1d(wx, 21), 5) + 5; po = [(x, y) for x, y in zip(wx, wy)]; ImageDraw.Draw(hull).polygon(po + [(430, 1012), (430, 800)], fill=255); ImageDraw.Draw(hull).polygon([(2 * CX - x, y) for x, y in po] + [(1070, 1012), (1070, 800)], fill=255)
hm = gaussian_filter(np.asarray(hull) / 255.0, 0.8) * (RR > R2 - 1); rgb, a = over(rgb, a, tone * 0.42 + tex * 0.5, hm * (1 - smooth(R2 + 1, R2 - 1, RR)))
shw = gaussian_filter(np.roll(WA, 2, 0), 2.6) * 0.75 * (a > 0.5); rgb, a = over(rgb, a, np.full((H, W, 3), 3.0), shw); rgb, a = over(rgb, a, WR, WA)
RM = (R1 + R2) / 2
for part, d in ((S_TOP, 270), (S_LEFT, 180), (S_RIGHT, 0)): stamp(rgb, a, part, CX + RM * np.cos(np.radians(d)), CY + RM * np.sin(np.radians(d)))
save("frame", rgb, a)

# ---------------------------------------------------------------- the name plate
x0, x1 = CX - PW / 2, CX + PW / 2; sL, sR = 205.0, 1262.0; oval = 79.0
sx = np.interp(X, [x0, x0 + PR, x1 - PR, x1], [sL, sL + oval, sR - oval, sR]); sy = np.clip(Y, PT + 0.8, PT + 2 * PR - 0.8)
pc = PL.copy()
for b in ((228, 1155, 272, 1187), (1196, 1155, 1240, 1187)):                              # the old screws out: the plate beside them
    s = (slice(b[1], b[3]), slice(b[0], b[2])); d = 46 if b[0] < 700 else -46; w = np.minimum(np.minimum(smooth(0, 6, Y[s] - b[1]), smooth(0, 6, b[3] - Y[s])), np.minimum(smooth(0, 6, X[s] - b[0]), smooth(0, 6, b[2] - X[s])))[..., None]; pc[s] = pc[s] * (1 - w) + pc[b[1]:b[3], b[0] + d:b[2] + d] * w
sdp = np.hypot(np.maximum(np.abs(X - CX) - (PW / 2 - PR), 0), Y - (PT + PR)) - PR
PP = take(pc, sx, sy)
# along the round ends the copper is taken from its own depth: edge distance in = edge distance painted
ya = Y - (PT + PR); ex = np.abs(X - CX) - (PW / 2 - PR); q = ex > 0; ang = np.arctan2(ya, np.maximum(ex, 1e-6)); rad = np.hypot(ex, ya); side = np.sign(X - CX)
el = 1.0 / np.sqrt((np.cos(ang) / oval) ** 2 + (np.sin(ang) / PR) ** 2); thick = np.interp(np.abs(ang), [0, np.pi / 2], [15.0, 9.0])            # painted band: 15 at the tips, 9 above
dep = PR - rad; src_r = el - np.where(dep < 9, np.clip(dep, 0.9, 9) * thick / 9.0, thick + (dep - 9) * (el - thick) / (PR - 9)); base = np.where(side < 0, sL + oval, sR - oval)
PE = take(pc, base + side * src_r * np.cos(ang), PT + PR + src_r * np.sin(ang)); 
ga = np.linspace(-90, 90, 721); gd = np.arange(0, 12, 0.5)                                     # copper of the ends: soft along the arc (the painted edge there is stair-stepped)
for sd_, bx in ((-1, sL + oval), (1, sR - oval)):
    t = np.radians(ga)[:, None]; e = 1.0 / np.sqrt((np.cos(t) / oval) ** 2 + (np.sin(t) / PR) ** 2); th = np.interp(np.abs(t), [0, np.pi / 2], [15.0, 9.0]); rr = e - np.where(gd < 9, np.maximum(gd, 1.8) * th / 9.0, th + (gd - 9) * (e - th) / (PR - 9))
    st = gaussian_filter1d(take(pc, bx + sd_ * rr * np.cos(t), PT + PR + rr * np.sin(t)), 14, axis=0, mode="nearest"); soft = np.dstack([map_coordinates(st[..., k], [(np.degrees(ang) + 90) * 4, np.clip(dep, 0, 11.5) * 2], order=1, mode="nearest") for k in range(3)])
    w = ((1 - smooth(7.5, 10.5, dep)) * (side == sd_))[..., None]; PE = PE * (1 - w) + soft * w
PP = np.where(q[..., None], PE, PP); pa = aa(sdp)
stamp(PP, pa, S_LEFT, x0 + 44, PT + PR); stamp(PP, pa, S_RIGHT, x1 - 44, PT + PR); save("name-plate", PP, pa)

# ---------------------------------------------------------------- wall and glass: the wall one circle under the copper, the lights as painted
bw = load("back-wall"); save("back-wall", solid(bw), aa(RR - 456)); gl = load("glass"); save("glass", gl[..., :3], gl[..., 3] / 255 * aa(RR - 451))

# ---------------------------------------------------------------- the goo: one ellipse on the middle, both ends on the glass
EY, EB = 801.0, 53.0; EA = float(np.sqrt(456.0 ** 2 - (EY - CY) ** 2)); ry = EB * np.sqrt(np.clip(1 - ((X - CX) / EA) ** 2, 0, 1)); xs = np.arange(W)
circle = aa(RR - 456)


def arc(m, last=False):
    """The painted edge as the half ellipse that fits it best (its own edge is a staircase)."""
    c = [x for x in xs if m[:, x].any()]; c = np.array(c[14:-14], float); v = np.array([np.where(m[:, int(x)])[0][-1 if last else 0] + (1 if last else 0) for x in c], float); mid, best = (c[0] + c[-1]) / 2, None
    for ax in np.arange((c[-1] - c[0]) / 2 + 2, (c[-1] - c[0]) / 2 + 60, 1.0):
        q = np.sqrt(1 - ((c - mid) / ax) ** 2); M = np.c_[np.ones_like(q), q]; k = np.linalg.lstsq(M, v, rcond=None)[0]; e = np.abs(M @ k - v).mean()
        if best is None or e < best[0]: best = (e, ax, k)
    e, ax, k = best; return k[0] + k[1] * np.sqrt(np.clip(1 - ((xs + 0.5 - mid) / ax) ** 2, 0, 1))


for f in ARMIES:
    g = load("goo-back-" + f); m = g[..., 3] > 128; t, b = arc(m), arc(m, True); lo_, hi_ = np.where(m.any(0))[0][[0, -1]]; sxx = np.interp(X, [CX - EA, CX, CX + EA], [lo_ + 1, (lo_ + hi_) / 2, hi_])
    k = np.clip((Y - (EY - ry)) / np.maximum(2 * ry, 1e-3), 0, 1); tt, bb = np.interp(sxx, xs + .5, t), np.interp(sxx, xs + .5, b); rgb = take(solid(g, 200), sxx, tt + 1.5 + k * (bb - tt - 4.0))
    low = Y > EY; e = np.where(low, Y - (EY + ry) - 3.0, (EY - ry) - Y); e = np.where(np.abs(X - CX) > EA, 9.0, e); save("goo-back-" + f, rgb, aa(e) * circle)     # (3 px on under the front goo: no seam)
    g = load("goo-front-" + f); m = g[..., 3] > 128; t = arc(m); top = EY + ry; src = np.interp(X, xs + .5, t) + 1.5; sy = Y + (src - top) * np.exp(-np.maximum(Y - top, 0) / 40.0)
    hs, ht = np.sqrt(np.clip(453.0 ** 2 - (sy - CY) ** 2, 1, None)), np.sqrt(np.clip(456.0 ** 2 - (Y - CY) ** 2, 1, None)); save("goo-front-" + f, take(solid(g, 200), CX + (X - CX) * np.minimum(hs / ht, 1), sy), g[..., 3].max() / 255 * aa(top - Y) * circle)

# ---------------------------------------------------------------- the stream: a band between two smooth lines, its foot fading into the pool
OUTER = np.vstack([bez([(262, 520), (300, 517), (330, 516), (356, 521)]), bez([(356, 521), (412, 532), (437, 590), (437, 660)])[1:], bez([(437, 660), (437, 706), (411, 738), (411, 806)])[1:]])
ri = np.radians(np.linspace(168.5, 152.7, 200)); INNER = np.c_[CX + 458 * np.cos(ri), CY + 458 * np.sin(ri)]; INNER = np.vstack([bez([(262, 682), (280, 682), (296, 682), tuple(INNER[0])]), INNER[1:]])      # down along the rim, under its copper


def even_line(p, k): s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; q = np.linspace(0, s[-1], k); return np.c_[np.interp(q, s, p[:, 0]), np.interp(q, s, p[:, 1])]


NS, NT = 384, 128; O2, I2 = even_line(OUTER, NS), even_line(INNER, NS); t = ((np.arange(NT) + .5) / NT)[None, :, None]; pos = O2[:, None] * (1 - t) + I2[:, None] * t
np.savetxt(os.path.join(OUT, "stream-lines.csv"), np.c_[even_line(OUTER, 33), even_line(INNER, 33)], "%.2f", ",", header="outer x, outer y, inner x, inner y (canvas px, 33 steps along the fall)")
yo = np.r_[OUTER, INNER[::-1]]; im = Image.new("L", (W * Z, H * Z), 0); ImageDraw.Draw(im).polygon([(x * Z, y * Z) for x, y in yo], fill=255); sm = np.asarray(im).astype(float).reshape(H, Z, W, Z).mean((1, 3)) / 255
foot = 1 - smooth(772, 806, Y)
for f in ARMIES:
    s = load("stream-" + f); c = solid(s, 235); save("stream-" + f, c, sm * foot); un = take(c, pos[..., 0], pos[..., 1]); lowf = gaussian_filter(un, (26, 5, 0), mode="nearest")
    if f == "vex": det = un.mean(2) / np.maximum(lowf.mean(2), 1); det = gaussian_filter(det, (3, 0.6))
    v = (np.arange(NS) + .5) / NS; ea = np.minimum(1, np.minimum(np.arange(NT) + .5, NT - .5 - np.arange(NT)) / 1.6)[None] * (1 - smooth(0.90, 1.0, v))[:, None]; Image.fromarray(np.dstack([np.clip(lowf, 0, 255), ea * 255]).round().astype(np.uint8), "RGBA").save(os.path.join(OUT, "flow-%s.png" % f))
k = NS // 4; w = smooth(0, 1, np.linspace(0, 1, k))[:, None]; tile = det[: NS - k].copy(); tile[:k] = det[:k] * w + det[NS - k:] * (1 - w)       # seamless along the fall
Image.fromarray(np.clip(tile * 100, 0, 255).round().astype(np.uint8), "L").save(os.path.join(OUT, "flow-streaks.png"))
print("screws", {k: tuple(round(float(q), 1) for q in v) for k, v in SB.items()}, "wings px", WN, "ring paint", [(round(float(v.min()), 1), round(float(v.max()), 1)) for v in (A, B, C, D)], "goo ends y", EY, "x", round(CX - EA, 1), round(CX + EA, 1))
