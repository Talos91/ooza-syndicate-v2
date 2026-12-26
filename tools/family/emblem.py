"""The emblem = the UNITS' OWN emblem (left half of style-lock/family/EMBLEM.png): its outline measured pipe by pipe, its paint rectified from that picture. A flat cut-out
that faces the camera (45 degrees), a thin black outline round every pipe and no plate behind (a plate made it read as a shell; EMBLEM_PLATE=.07 brings one back). One mesh, the same on all nine machines (rocket T3: 80 %, or its rack covers the tips), in place of Astra's fan.
Also: base plates cut back to the tank feet (vat T3, T4, rocket T3), so no corner shows beside the front tanks."""
import os, numpy as np; from famlib import *; import classes
F, U = np.array([0, .70710678, .70710678]), np.array([0, .70710678, -.70710678])
ART = os.environ.get('EMBLEM_ART', 'C:/Users/itisf/projects/Ooze Syndicate/References/Art direction 2026-12 - arena A production/batch-3-look/style-lock/family/EMBLEM.png')
WIDE = float(os.environ.get('EMBLEM_W', '1.5')); K = WIDE / 408; SLIM = float(os.environ.get('EMBLEM_SLIM', '.78')); LINE = float(os.environ.get('EMBLEM_LINE', '.040')); PLATE = float(os.environ.get('EMBLEM_PLATE', '0'))   # metres; SLIM opens the gaps for game size
# measured in the picture (px): middle of the pipe's top, its width there, middle of its bottom, width there
PIPES = [((144, 329), 74, (226, 556), 40), ((215, 254), 84, (265, 556), 44), ((313, 177), 97, (313, 556), 52), ((411, 254), 84, (361, 556), 44), ((482, 329), 74, (400, 556), 40)]
FOOT = [(203, 595), (417, 595), (409, 562), (366, 554), (313, 551), (260, 554), (211, 562)]
SW = dict(pipe=(664, 1924, 160, 120), foot=(832, 1924, 220, 76), black=(832, 2004, 80, 40), plate=(920, 2004, 80, 40))    # x, y, w, h in her sheet's empty strip
PAD = dict(pipe=(32, 16), foot=(32, 20), black=(20, 10), plate=(20, 10))         # painted margin all round: small mip levels must not mix in what lies beside a swatch
SIZE = float(os.environ.get('EMBLEM_SIZE', '.6'))         # Daniele 2026-12-26: 40 % smaller
def shell_rule(T, M, node='body'): q = T.reshape(-1, 3); return classes.rule(dict(lo=q.min(0), hi=q.max(0), M=M, node=node, T=T))
def old(T, M):
    """is this shell a piece of the fan?"""
    s = np.ptp(T.reshape(-1, 3), axis=0); m = abs(T[..., 0].min() + T[..., 0].max()) / 2; return (len(T) == 24 and shell_rule(T, M) == 'emblem') or (len(T) == 28 and abs(s[0] - .5) < .03 and s[1] < .2 and m < .05)
def mesh(foot, back, size=1):
    """triangles and UVs (0..1 of the sheet), standing on the old fan's foot; size = its scale; back = how far the machine comes forward behind it"""
    o = np.array([0, *foot[1:]]); d0 = back - foot @ F; T, V = [], []; m = lambda p: np.array([(p[0] - 313) * K, (595 - p[1]) * K - .085])
    at = lambda p, d: o + np.array([p[0], 0, 0]) + U * p[1] + F * d
    sw = lambda n, a, b: tuple((SW[n][i] + PAD[n][i] + v * (SW[n][i + 2] - 2 * PAD[n][i])) / 2048 for i, v in ((0, a), (1, b)))
    def poly(P, uv, d):
        for i in range(1, len(P) - 1):
            k = (0, i, i + 1); t = np.array([at(P[j], d) for j in k])
            if np.cross(t[1] - t[0], t[2] - t[0]) @ F < 0: k = k[::-1]; t = t[::-1]
            T.append(t); V.append([uv[j] for j in k])
    def pipe(p, grow):
        e, a = m(p[0]), m(p[2]); l = (e - a) / np.linalg.norm(e - a); n = np.array([l[1], -l[0]]); w = np.array([p[3], p[1]]) * K * SLIM / 2 + grow; return a - l * grow, e + l * grow, n, w
    foot2 = np.array([m(p) for p in FOOT])
    def grown(P, g):                                                             # a convex outline, g metres wider all round
        P = np.array(P); P = P if np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]) > 0 else P[::-1]; q = []
        for i in range(len(P)):
            u, v = P[i] - P[i - 1], P[(i + 1) % len(P)] - P[i]; a, b = [np.array([x[1], -x[0]]) / np.linalg.norm(x) for x in (u, v)]; q.append(P[i] + g * (a + b) / (1 + a @ b))
        return q
    if PLATE > 0:
        q = []
        for p in PIPES: a, e, n, w = pipe(p, 0); q += [e - n * w[1], e + n * w[1]]
        h = [np.array(x) for x in hull([*foot2[:2], *q])]; poly(grown(h, PLATE + LINE), [sw('black', .5, .5)] * len(h), .010); poly(grown(h, PLATE), [sw('plate', .5, .5)] * len(h), .018)
    for p in PIPES:
        a, e, n, w = pipe(p, LINE); poly([a - n * w[0], a + n * w[0], e + n * w[1], e - n * w[1]], [sw('black', .5, .5)] * 4, .026)
    poly(grown(foot2, LINE), [sw('black', .5, .5)] * len(FOOT), .038)
    for p in PIPES:
        a, e, n, w = pipe(p, 0); N = 4
        for i in range(N): x = np.array([i, i + 1]) / N * 2 - 1; poly([a + n * w[0] * x[0], a + n * w[0] * x[1], e + n * w[1] * x[1], e + n * w[1] * x[0]], [sw('pipe', (x[0] + 1) / 2, 1), sw('pipe', (x[1] + 1) / 2, 1), sw('pipe', (x[1] + 1) / 2, 0), sw('pipe', (x[0] + 1) / 2, 0)], .034)
    lo, hi = foot2.min(0), foot2.max(0); poly(foot2, [sw('foot', *((p - lo) / (hi - lo) * [1, -1] + [0, 1])) for p in foot2], .042)
    T, V = np.array(T), np.array(V); return o + (T - o) * size - U * .085 * (1 - size) + F * d0, V       # its foot stays on the screen's top edge
def hull(P):
    P = sorted(map(tuple, P)); r = []
    for S in (P, P[::-1]):
        k = []
        for p in S:
            while len(k) > 1 and (k[-1][0] - k[-2][0]) * (p[1] - k[-2][1]) - (k[-1][1] - k[-2][1]) * (p[0] - k[-2][0]) <= 1e-9: k.pop()
            k.append(p)
        r += k[:-1]
    return r
def paint(a, lighter=lambda c: c):
    """the emblem's swatches into the sheet (float array): the middle pipe and the foot of the units' emblem, each made straight; left and right half averaged"""
    from PIL import Image; from scipy.ndimage import map_coordinates, gaussian_filter
    I = np.asarray(Image.open(ART).convert('RGB')).astype(float); I = np.stack([gaussian_filter(I[..., k], .8) for k in range(3)], -1)
    take = lambda x, y: np.stack([map_coordinates(I[..., k], [y, x], order=1) for k in range(3)], -1)
    def fill(n, f, bright):
        x, y, w, h = SW[n]; px, py = PAD[n]; t, s = np.mgrid[0:h, 0:w]; t = np.clip((t - py) / (h - 2 * py - 1), 0, 1); s = np.clip((s - px) / (w - 2 * px - 1), 0, 1) * 2 - 1; q = f(t, s); a[y:y + h, x:x + w] = lighter((q + q[:, ::-1]) / 2 * bright)
    e, W1, b, W0 = PIPES[2]; G = float(os.environ.get('EMBLEM_GAIN', '1.18'))         # a touch brighter than the rings, as it is small
    fill('pipe', lambda t, s: take(313 + s * (W1 + (W0 - W1) * t) / 2 * .80, 180 + t * 366), G)
    fill('foot', lambda t, s: take(310 + s * (98 + 7 * t) * .95, 556 + 8 * s * s + (589 - 556 - 8 * s * s) * t), G)
    for n, c in (('black', (6, 6, 8)), ('plate', (38, 40, 45))): x, y, w, h = SW[n]; a[y:y + h, x:x + w] = c
def trim(P, M):
    """P = the machine's painted shells: the base plate's eight corners go inside the feet of the tanks that stand on them"""
    if M not in ('Vat_T3', 'Vat_T4', 'Rocket_T3'): return
    feet = [x['T'].reshape(-1, 3) for x in P if x['node'] == 'body' and shell_rule(x['T'], M) == 'foot']; feet = [((q.min(0) + q.max(0)) / 2, np.ptp(q[:, 0]) / 2) for q in feet]; feet = [(c, r) for c, r in feet if abs(c[0]) > 1]
    front = max(feet, key=lambda f: f[0][2] + (f[0][0] > 0) * .01); rear = min(feet, key=lambda f: f[0][2] - (f[0][0] > 0) * .01); n = 0
    for x in P:
        if x['node'] != 'body' or shell_rule(x['T'], M) != 'plate': continue
        q = x['T'].copy(); mid = (q[..., 2].min() + q[..., 2].max()) / 2; wide = np.abs(q[..., 0]) > np.abs(q[..., 0]).max() - .01
        for (c, r), k, s in ((front, q[..., 2] > mid, 1), (rear, q[..., 2] < mid, -1)):
            e = (.55 if M in ('Vat_T3', 'Vat_T4') else .9) * r; new = np.where(wide, abs(c[0]) + e, abs(c[0])); nz = np.where(wide, c[2], c[2] + s * e); q[..., 0] = np.where(k, np.sign(q[..., 0]) * new, q[..., 0]); q[..., 2] = np.where(k, nz, q[..., 2])
        x['T'] = q; n += 1
    print('TRIM', M, n, 'plate, front feet', front[0].round(2), round(front[1], 2), 'rear', rear[0].round(2), round(rear[1], 2))
