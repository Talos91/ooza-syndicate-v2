"""python standin.py <out dir>: simple stand-ins with the names, places and sizes of ASTRA-PROMPT-family-08, to try the tools and the game before her models are in."""
import sys, numpy as np; from famlib import *
A = lambda *p: np.array(p, float)
def lathe(prof, n=20, c=(0, 0, 0)):
    a = np.arange(n) * 2 * np.pi / n; ca, sa = np.cos(a), np.sin(a); T = []
    R = [np.stack([r * ca, np.full(n, y), r * sa], 1) for r, y in prof]
    for p, q in zip(R[:-1], R[1:]):
        for i in range(n):
            k = (i + 1) % n; T += [[p[i], q[i], q[k]], [p[i], q[k], p[k]]]
    T = np.array(T); T = T[np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-9]; return T + A(*c)
def box(lo, hi, rot=0, c=(0, 0, 0)):
    x = [lo[0], hi[0]]; y = [lo[1], hi[1]]; z = [lo[2], hi[2]]; v = np.array([[a, b, d] for a in x for b in y for d in z], float); f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    T = np.array([[v[a], v[b], v[d]] for q in f for a, b, d in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]); s, k = np.sin(rot), np.cos(rot); return T @ np.array([[1, 0, 0], [0, k, -s], [0, s, k]]).T + A(*c)
def tube(P, r, n=8):
    P = np.array(P, float); T = []; rings = []
    for i in range(len(P)):
        d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, A(0, .3, 1)); u /= np.linalg.norm(u); w = np.cross(d, u); a = np.arange(n) * 2 * np.pi / n; rings.append(P[i] + r * (np.cos(a)[:, None] * u + np.sin(a)[:, None] * w))
    for p, q in zip(rings[:-1], rings[1:]):
        for i in range(n): k = (i + 1) % n; T += [[p[i], p[k], q[k]], [p[i], q[k], q[i]]]
    for ring, c, f in ((rings[0], P[0], 1), (rings[-1], P[-1], -1)):
        for i in range(n): k = (i + 1) % n; T.append([c, ring[k], ring[i]] if f > 0 else [c, ring[i], ring[k]])
    return np.array(T)
def fan():
    T = []
    for i in range(5): a = np.radians((i - 2) * 24); d = A(np.sin(a), np.cos(a) * .8, np.cos(a) * .45); T.append(tube([A(0, 0, 0) + d * .35, d * (1.05 - .13 * abs(i - 2))], .12, 8))
    return np.concatenate(T + [tube([A(-.85, .3, -.25), A(.85, .3, -.25)], .3, 10)])
def sm(T, crease=40):
    """corner normals, smooth under `crease` degrees"""
    F = weld(T); fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); u = fnormal(T); N = np.zeros_like(T); by = {}
    for t, f in enumerate(F):
        for k in f: by.setdefault(k, []).append(t)
    for t, f in enumerate(F):
        for i, k in enumerate(f): o = by[k]; o = [x for x in o if u[x] @ u[t] > np.cos(np.radians(crease))]; s = fn[o].sum(0); N[t, i] = s / max(np.linalg.norm(s), 1e-9)
    return N
LEAN = np.radians(-35)
def screen():
    w = [box((-2.35, -1.7, -.3), (2.35, 1.7, -.02), LEAN, (0, 2.0, 0))]; face = box((-2.15, -1.5, -.02), (2.15, 1.5, .03), LEAN, (0, 2.0, 0)); legs = [box((x - .35, 0, -.4), (x + .35, .7, .35), 0, (0, 0, .9)) for x in (-1.7, 1.7)]; al = np.concatenate(w + legs + [face]); dz = 3.3 - al[..., 2].max()
    return np.concatenate(w + legs) + A(0, 0, dz), face + A(0, 0, dz)
def tank(x, z, D, h, base=.45, opening=True):
    r = D / 2; ri = r * .72; f = lathe([(0, 0), (r, 0), (r, base), (0, base)], 20, (x, 0, z)); g = lathe([(0, base + .02), (r * .84, base + .02), (r * .95, base + (h - base) * .3), (r * .95, base + (h - base) * .7), (r * .8, h - .3), (0, h - .3)], 20, (x, 0, z))
    q = lathe([(0, base + .08), (r * .78, base + .08), (r * .89, base + (h - base) * .3), (r * .89, base + (h - base) * .7), (r * .74, h - .55), (0, h - .55)], 20, (x, 0, z)); n = lathe([(r * .9, base), (r * .97, base), (r * .97, base + .1), (r * .9, base + .1), (r * .9, base)], 20, (x, 0, z))
    R = lathe([(ri, h - .28), (r * .98, h - .28), (r, h - .15), (r * .98, h), (ri, h), (ri, h - .28)], 20, (x, 0, z)) if opening else lathe([(0, h - .28), (r * .98, h - .28), (r * .98, h - .1), (r * .6, h + .45), (.25, h + .6), (.25, h + .85), (0, h + .85)], 20, (x, 0, z))
    return [f, R], g, q, n, (A(x, h - .12, z), 2 * ri)
def silo(x, z): return lathe([(0, 0), (.7, 0), (.7, .2), (.55, .35), (.55, 2.3), (.8, 2.5), (.8, 3.3), (.6, 3.9), (.33, 4.1), (.33, 4.6), (0, 4.6)], 20, (x, 0, z))
def build(M):
    fr, face = screen(); B = [fr]; G, Q, N, mouths, ex, sub = [], [], [], [], [], {}
    def T(*a, **k):
        b, g, q, n, m = tank(*a, **k); B.extend(b); G.append(g); Q.append(q); N.append(n); mouths.append(m)
    z0 = -.6
    if M.startswith('Vat'):
        t = int(M[-1]); B.append(box((-3.45, 0, -3.3 if t > 1 else -2.0), (3.45, .15, .9)))
        if t == 1: T(-2.2, z0, 2.5, 4.0); T(2.2, z0, 2.5, 4.0); B.append(silo(0, -1.0))
        if t == 2: T(-2.2, z0, 2.5, 4.0); T(2.2, z0, 2.5, 4.0); T(0, -2.3, 2.3, 5.8); B.append(silo(0, -.2))
        if t == 3: T(-2.4, -.3, 2.1, 3.3); T(2.4, -.3, 2.1, 3.3); T(-1.8, -2.3, 2.1, 5.2); T(1.8, -2.3, 2.1, 5.2); B.append(silo(0, -.8)); B += [tube([(0, 4.4, -.8), (s * .3, 5.2, -.9), (s * .8, 5.3, -1.3), (s * .9, 4.6, -1.7)], .16) for s in (-1, 1)]
        if t == 4: T(-2.5, 0, 1.9, 3.4); T(2.5, 0, 1.9, 3.4); T(-2.5, -2.1, 1.9, 4.0); T(2.5, -2.1, 1.9, 4.0); T(0, -1.2, 3.3, 6.2)
        B.append(fan() + A(0, 3.25, .75))
    elif M.startswith('Rocket'):
        t = int(M[-1]); n = TUBES[M]; P = {1: [(2.2, -1)], 2: [(-2.5, -1.), (2.5, -1.)], 3: [(-2.6, 0), (2.6, 0), (-2.6, -2.3), (2.6, -2.3)]}[t]
        for x, z in P: T(x, z, 2.2, 3.7)
        ax = A(0, 5.0, -1.2); B.append(lathe([(0, 0), (.7, 0), (.6, 3.6), (0, 3.6)], 20, (0, 0, -1.2))); B.append(fan() + A(0, 3.25, .5)); s = 1.0; at = {1: [(0, 0)], 2: [(-s, 0), (s, 0)], 3: [(-s, s), (s, s), (-s, -s), (s, -s)]}[t]
        W, H = max(abs(x) for x, z in at) + .95, max(abs(z) for x, z in at) + .95; k = np.radians(15); X = np.eye(4); X[:3, :3] = [[1, 0, 0], [0, np.cos(k), -np.sin(k)], [0, np.sin(k), np.cos(k)]]; X[:3, 3] = ax
        rk = [lathe([(.78, -.7), (.95, -.7), (.95, .8), (.78, .8), (.78, -.7)], 8, (x, 0, z)) for x, z in at] + [box((x - .8, -.8, z - .8), (x + .8, -.68, z + .8)) for x, z in at]
        sub = dict(yaw=(ax * A(1, 0, 1), np.concatenate([box((sx * W + min(0, sx) * .3, 3.7, -1.5), (sx * W + max(0, sx) * .3, 5.3, -.9)) for sx in (-1, 1)] + [box((-W, 3.65, -1.5), (W, 3.95, -.9))])), rack=(X, np.concatenate(rk)), tubes=[A(x, .8, z) for x, z in at], floors=[A(x, -.65, z) for x, z in at])
    elif M == 'Laser': T(-2.65, -1, 2.1, 3.4); T(2.65, -1, 2.1, 3.4); B += [lathe([(0, 0), (1.1, 0), (1., 6.2), (0, 6.2)], 20, (0, 0, -.9)), fan() + A(0, 3.25, .6)]; Q.append(lathe([(0, 6.4), (.55, 6.7), (.55, 7.0), (0, 7.2)], 8, (0, 0, -.9))); ex.append(('emitter', A(0, 6.9, -.9), None))
    else:
        T(-3.5, -2.4, 2.2, 4.2, opening=False); T(3.5, -2.4, 2.2, 4.2, opening=False); mouths.clear(); c = A(0, 0, -.9); B += [lathe([(0, 0), (1.2, 0), (1.4, 2.6), (2.4, 3.9), (2.4, 4.15), (2.05, 4.15), (1.9, 3.4), (0, 3.4)], 24, c), fan() * .8 + A(0, 3.4, 1.2)]; Q.append(lathe([(0, 3.42), (1.9, 3.42), (2.0, 3.7), (0, 3.7)], 24, c)); ex.append(('bowl', A(0, 3.7, -.9), 4.0)); sub = dict(rotor=(A(0, 3.85, -.9), np.concatenate([box((-.15, -.08, .1), (.15, .15, 1.9)) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]).T for a in (0, 2.094, 4.189)])))
    w = Writer([]); r = w.node(M); ms = lambda T: w.mesh(T, sm(T))
    for nm, L in (('body', B), ('vat_glass', G), ('vat_goo', Q), ('vat_neon', N), ('screen_face', [face])): w.node(nm, r, mesh=ms(np.concatenate(L)))
    for i, (p, d) in enumerate(mouths): w.node(f'mouth_{i + 1}', r, translation=p, scale=[d] * 3)
    for nm, p, d in ex: w.node(nm, r, translation=p, scale=[d] * 3 if d else None)
    if 'rotor' in sub: p, t = sub['rotor']; w.node('rotor', r, mesh=ms(t), translation=p)
    if 'yaw' in sub:
        p, t = sub['yaw']; y = w.node('turret_yaw', r, mesh=ms(t - p), translation=p); X, t = sub['rack']; k = np.radians(15) / 2; q = w.node('rack', y, mesh=ms(t), translation=X[:3, 3] - p, rotation=[np.sin(k), 0, 0, np.cos(k)])
        for i, (a, b) in enumerate(zip(sub['tubes'], sub['floors'])): w.node(f'tube_{i + 1}', q, translation=a); w.node(f'floor_{i + 1}', q, translation=b)
    return w
if __name__ == '__main__':
    O = sys.argv[1]
    for M in MACHINES: build(M).save(f'{O}/{M}.glb')
    w = Writer([]); r = w.node('Iris')
    for i in range(6):
        a = i * np.pi / 3; h = A(.5 * np.cos(a), 0, .5 * np.sin(a)); n = .5 * A(np.cos(a + np.pi / 3), 0, np.sin(a + np.pi / 3)); up = A(0, .02 + .002 * i, 0); p = [h, A(0, 0, 0), n]; F = [[p[0] + up, p[1] + up, p[2] + up], [p[0], p[2], p[1]]]
        for a1, b1 in ((0, 1), (1, 2), (2, 0)): F += [[p[a1], p[b1], p[b1] + up], [p[a1], p[b1] + up, p[a1] + up]]
        T = np.array(F) - h; T = T if volume(T) > 0 else T[:, ::-1]; w.node(f'blade_{i + 1}', r, mesh=w.mesh(T, np.repeat(fnormal(T)[:, None], 3, 1)), translation=h)
    w.save(f'{O}/Iris.glb'); w = Writer([]); r = w.node('Rocket_missile')
    for nm, pr in (('missile_body', [(0, -1.2), (.35, -1.2), (.6, -.7), (.6, -.45), (0, -.45)]), ('missile_goo', [(0, -.42), (.5, -.42), (.5, .1), (.3, .4), (0, .5)]), ('missile_glass', [(0, -.44), (.58, -.44), (.58, .12), (.36, .48), (0, .6)])): t = lathe(pr, 12); w.node(nm, r, mesh=w.mesh(t, sm(t)))
    w.save(f'{O}/Rocket_missile.glb'); print('stand-ins in', O)
