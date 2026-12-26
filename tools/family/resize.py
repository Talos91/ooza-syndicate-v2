"""resize.py: Daniele's sizes (2026-12-26), applied to our copy while it is built; Astra's files are only read. A tank is always a whole tank of one of Astra's machines, moved.
Vat T3: back tanks = T1's tanks, front as they were. Vat T4: back = T1's, front = T3's front tanks, the middle vat 15 % thicker and taller. Rocket T3: all four = rocket T2's.
Laser: the tower 10 % taller, a cut diamond on top (gem())."""
import numpy as np; from famlib import *; import classes
SRC = dict(T1=('Vat_T1', 2.18, -.865), T3=('Vat_T3', 2.383, -.59), R2=('Rocket_T2', 2.522, -1.19))          # machine, middle of its right tank
PLAN = dict(Vat_T3=[('T3', 2.383, -.59), ('T1', 1.40, -2.75)], Vat_T4=[('T3', 3.50, .95), ('T1', 3.26, -1.45)], Rocket_T3=[('R2', 3.60, .65), ('R2', 2.70, -1.62)])   # pairs, in the order of the mouths
MID = (0, -1.49, 5.92, 1.15, 0, -1.18, 6.55)                                   # T4's middle vat: old x, z, ring bottom; growth; new x, z, ring bottom
LOW = dict(Rocket_T3=.05)                                                      # a thinner base plate: the feet reach down to it
STAND, GEM_Y, GEM_H = 1.10, 6.60, 2.60                                         # laser: the tower's stretch, the gem's lowest point and height
# The platform's floor portals: middle (3.44, 3.44) m, radius .74. No foot stands on one (tests/portal_sight.gd): that is why the back tanks stand beside the middle, not behind it.
NODES = ('vat_glass', 'vat_goo', 'vat_neon')
def kind(M, node, T): q = T.reshape(-1, 3); return classes.rule(dict(lo=q.min(0), hi=q.max(0), M=M, node=node, T=T))
def mid(T): q = T.reshape(-1, 3); return (q.min(0) + q.max(0)) / 2
def tanky(M, node, T): return node in NODES or (node == 'body' and kind(M, node, T) in ('foot', 'ring', 'rib'))
def middle(T): c = mid(T); return np.hypot(c[0], c[2] + 1.49) < 1.6 and abs(c[0]) < 1.3
def grow(p):
    x0, z0, h0, g, x1, z1, h1 = MID; y = p[..., 1]; o = p.copy(); o[..., 0] = x1 + (p[..., 0] - x0) * g; o[..., 2] = z1 + (p[..., 2] - z0) * g
    o[..., 1] = np.where(y >= h0 - .001, h1 + (y - h0) * g, np.where(y <= .39, y, .39 + (y - .39) * (h1 - .39) / (h0 - .39))); return o
def of(src, s, T): M, x, z = SRC[src]; c = mid(T); return np.hypot(c[0] - s * x, c[2] - z) < 1.15
def put(M, src, s, x, z, T):
    T = T + np.array([s * (x - SRC[src][1]), 0, z - SRC[src][2]])
    if M in LOW: T[..., 1] = np.where(T[..., 1] < .12, LOW[M], T[..., 1])
    return T
def ramp(v, a, b): return np.clip((v - a) / (b - a), 0, 1)
def other(M, T):
    """hoses, links and the laser's tower"""
    n = len(T); s = np.sign(mid(T)[0]) or 1; o = T.copy(); x = np.abs(T[..., 0]); y, z = T[..., 1], T[..., 2]
    if M == 'Laser':
        q = T.reshape(-1, 3)
        if n == 1556 or q[:, 1].min() > 5: o[..., 1] = .11 + (y - .11) * STAND
        return o
    if kind(M, 'body', T) != 'rubber' or (n == 28 and abs(mid(T)[0]) < 1): return T
    if M == 'Vat_T3' and n == 220: k = ramp(-z, .95, 1.94); x = x - .37 * k; o[..., 2] = z - .16 * k; o[..., 1] = y + .30 * k
    if M == 'Vat_T4' and n == 136: k = ramp(x, .8, 1.76); x = .61 + (x - .61) * 1.52; o[..., 2] = z - .62 * k
    if M == 'Vat_T4' and n == 28: x = x + .87; o[..., 2] = z + 1.24
    if M == 'Rocket_T3' and n == 94: k = ramp(x, .8, 1.93); x = .61 + (x - .61) * 1.12; o[..., 2] = z - .45 * k
    if M == 'Rocket_T3' and n == 28: x = x + .43; o[..., 2] = z + 1.40
    o[..., 0] = s * x; return o
def body(L):
    """layout.gather's list -> the same list with Daniele's sizes"""
    out = []
    for x in L:
        M, n, T = x['M'], x['node'], x['T']
        if n != 'body' or M not in (*PLAN, 'Laser'): out.append(x); continue
        if M == 'Vat_T4' and len(T) == 172: continue                              # its two short hoses from the middle vat to the corner rings: no gap left for them
        if M in PLAN and tanky(M, n, T):
            if M == 'Vat_T4' and middle(T): out.append(dict(x, T=grow(T)))
            continue
        out.append(dict(x, T=other(M, T)))
    for M, P in PLAN.items():
        for src, px, pz in P:
            for s in (-1, 1):
                l = [x for x in L if x['M'] == SRC[src][0] and x['node'] == 'body' and tanky(x['M'], 'body', x['T']) and of(src, s, x['T'])]; assert len(l) == 6, (M, src, s, len(l))
                out += [dict(x, M=M, T=put(M, src, s, px, pz, x['T'])) for x in l]
    return out
def model(M, m, read):
    """a famlib.Model: its glass, goo, light rings, mouths, emitter"""
    if M == 'Laser': m.nodes['emitter']['world'][:3, 3] = [0, GEM_Y + .42 * GEM_H, -1.02]
    if M not in PLAN: return
    src = {k: read(v[0]) for k, v in SRC.items()}; sh = lambda T: [T[shells(T) == i] for i in range(shells(T).max() + 1)]
    for n in NODES:
        T = [grow(t) for t in sh(m.nodes[n]['tri']) if M == 'Vat_T4' and middle(t)]
        for k, px, pz in PLAN[M]:
            for s in (-1, 1): l = [t for t in sh(src[k].nodes[n]['tri']) if of(k, s, t)]; assert len(l) == 1, (M, n, k, s, len(l)); T.append(put(M, k, s, px, pz, l[0]))
        m.nodes[n]['tri'] = np.concatenate(T)
    i = 0
    for k, px, pz in PLAN[M]:
        for s in (-1, 1):
            i += 1; a = [d['world'] for n, d in src[k].nodes.items() if n.startswith('mouth_') and np.hypot(d['world'][0, 3] - s * SRC[k][1], d['world'][2, 3] - SRC[k][2]) < .1]; assert len(a) == 1; w = a[0].copy(); w[:3, 3] += [s * (px - SRC[k][1]), 0, pz - SRC[k][2]]; m.nodes[f'mouth_{i}']['world'] = w
    if M == 'Vat_T4': w = m.nodes['mouth_5']['world'] = m.nodes['mouth_5']['world'].copy(); w[:3, 3] = grow(w[:3, 3]); w[:3, :3] *= MID[3]
def gem():
    """the laser's diamond: six sides, a pointed crown, star facets, a pointed foot in the tower. Every facet = a bright edge round a flat face, brightest near the core.
    -> triangles, UV with UV.y = UV.x - 10 - brightness (family_vat_liquid's mark for a cut gem)"""
    ring = lambda r, t, o: np.array([[r * np.cos(a), t * GEM_H, r * np.sin(a)] for a in (np.arange(6) + o) * np.pi / 3]); A, B, C = ring(.42, 0, .5), ring(.92, .30, .5), ring(.60, .53, 1); D = ring(0, 1, 0)[0]; F = []
    for i in range(6): j = (i + 1) % 6; F += [[A[j], A[i], B[i], B[j]], [B[j], B[i], C[i]], [B[j], C[i], C[j]], [C[j], C[i], D]]
    T, V = [], []; core = np.array([0, .42 * GEM_H, 0]); E = np.array([0, .7071, .7071]); sun = np.array([-.50, .62, .60]); mid_ = np.array([0, .45 * GEM_H, 0])
    def tri(a, b, c, f, n):
        if np.cross(b - a, c - a) @ n < 0: b, c = c, b
        T.append([a, b, c]); V.append([[7.2, 7.2 - 10 - f(p)] for p in (a, b, c)])
    for P0 in F:
        P = np.array(P0); c = P.mean(0); n = np.cross(P[1] - P[0], P[2] - P[0]); n /= np.linalg.norm(n); n = n * np.sign(n @ (c - mid_)); face = .06 + .52 * max(0, n @ sun) ** 1.6 + (.14 if next(i for i, f in enumerate(F) if f is P0) % 2 else 0)
        glow = lambda p: min(1, face + .55 * np.exp(-(np.linalg.norm((p - core) - ((p - core) @ E) * E) / .36) ** 2)); edge = lambda p: .90
        e = .018; m = len(P); Q = []
        for k in range(m): u = P[k - 1] - P[k]; v = P[(k + 1) % m] - P[k]; u /= np.linalg.norm(u); v /= np.linalg.norm(v); Q.append(P[k] + (u + v) * e / np.sqrt(max(1 - (u @ v) ** 2, .05)))
        for k in range(m): l = (k + 1) % m; tri(P[k], P[l], Q[l], edge, n); tri(P[k], Q[l], Q[k], edge, n)
        todo = [(Q[0], Q[k], Q[k + 1]) for k in range(1, m - 1)]
        for _ in range(2): todo = [t for a, b, c in todo for ab, bc, ca in [((a + b) / 2, (b + c) / 2, (c + a) / 2)] for t in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))]
        for a, b, c in todo: tri(a, b, c, glow, n)
    return np.array(T) + np.array([0, GEM_Y, -1.02]), np.array(V)
