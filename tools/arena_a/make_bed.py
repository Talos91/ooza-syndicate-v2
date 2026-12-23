"""ARENA A lake bed (stand-in for / companion of the artist's kit): broken basalt after A-drained-2532x1170.png, one mesh for all maps.
Voronoi cells = column stumps and plates with tilted tops; every cell's wall reaches below its neighbour's top, so there is no hole at
any lake level. Follows the old bed's heights (basins stay basins), never above -5.6 pit m in the middle (under every map's decks).
UVs use the artist's G3 tile: tops in rows 512-716, sides 85.3 px/m in rows 0-511. COLOR_0: R = light and shade in corners, G = light
from a last pool. Pools = flat polygons at their own level, named pool_<n>; levels in the .json.
python make_bed.py <old pit glb> <out.glb>"""
import sys, json, struct, numpy as np
from scipy.spatial import Voronoi, cKDTree
from scipy.interpolate import LinearNDInterpolator
OLD, OUT = sys.argv[1:3]
rng = np.random.default_rng(20261225)
d = open(OLD, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); b = d[28 + n:]
nd = [x for x in j['nodes'] if 'FLOOR' in x['name']][0]; a = j['accessors'][j['meshes'][nd['mesh']]['primitives'][0]['attributes']['POSITION']]; v = j['bufferViews'][a['bufferView']]
P = np.frombuffer(b, 'f4', a['count'] * 3, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 3) + np.array(nd['translation'])
near = cKDTree(P[:, [0, 2]]); lin = LinearNDInterpolator(P[:, [0, 2]], P[:, 1])
def old(q):
    q = np.atleast_2d(q); w = np.clip(q, [-59, -34], [59, 34.5]); h = lin(w); m = np.isnan(h); h[m] = P[near.query(w[m])[1], 1]; return h
ST = 1.55                                            # plates lie long across the view, as painted
W = np.array([[-84., 84.], [-52., 54.]])
ph = rng.uniform(0, 6.28, (8, 2)); fr = rng.uniform(-1, 1, (8, 2))
def noise(q, f): return sum(np.sin(q @ (fr[i] * f) + ph[i, 0]) for i in range(8)) / 2.8
def inner(q): return np.minimum(1 - np.abs(q[..., 0]) / 50, 1 - np.abs(q[..., 1]) / 25)      # > 0: the middle, under decks
def size(q):      # least distance between cell centres, m: stump fields and big plates; coarse outside
    k = np.clip(0.5 + 0.75 * noise(q, 0.16), 0, 1); s = 3.0 + 5.4 * k ** 1.25
    return np.where(inner(q) < -0.25, np.maximum(s, 6.0), s)
pts = []; cand = rng.uniform(W[:, 0], W[:, 1], (60000, 2)); S = size(cand); grid = {}
for q, s in zip(cand, S):
    g = (int(q[0] // 9), int(q[1] // 9)); ok = True
    for x in range(-2, 3):
        for y in range(-1, 2):
            for p, t in grid.get((g[0] + x, g[1] + y), ()):
                if ((q[0] - p[0]) / ST) ** 2 + ((q[1] - p[1]) * 1.12) ** 2 < (0.5 * (s + t)) ** 2: ok = False; break
            if not ok: break
        if not ok: break
    if ok: grid.setdefault(g, []).append((q, s)); pts.append(q)
pts = np.array(pts); N = len(pts)
box = [pts * m + o for m, o in (((-1, 1), (2 * W[0, 0], 0)), ((-1, 1), (2 * W[0, 1], 0)), ((1, -1), (0, 2 * W[1, 0])), ((1, -1), (0, 2 * W[1, 1])))]
V = Voronoi(np.vstack([pts] + box) / (ST, 1)); V.vertices = V.vertices * (ST, 1); cell = []; nb = [dict() for _ in range(N)]
for i in range(N):
    r = np.array(V.regions[V.point_region[i]]); p = V.vertices[r]; o = np.argsort(np.arctan2(*(p - pts[i]).T[::-1])); cell.append(r[o])
for (p, q), rv in zip(V.ridge_points, V.ridge_vertices):
    if p < N: nb[p][tuple(sorted(rv))] = q if q < N else -1
    if q < N: nb[q][tuple(sorted(rv))] = p if p < N else -1
R = np.array([np.linalg.norm(V.vertices[cell[i]] - pts[i], axis=1).max() for i in range(N)]); sz = size(pts); inn = inner(pts)
# heights: the old bed's shape, broken into steps; stumps vary more, plates tilt more
h = old(pts); print('old bed under the middle', np.percentile(h[inn > 0], [0, 10, 50, 90, 100]).round(1))
h = -14.3 + (h + 14.8) * 0.60 + rng.normal(0, 1, N) * np.where(sz < 4.2, 1.7, 0.9) + 0.9 * noise(pts, 0.35)
h = np.clip(np.round(h / 0.7) * 0.7 + rng.uniform(-.2, .2, N), -14.3, None)
edge = np.clip(-inn / 0.45, 0, 1); h = np.minimum(h + 5.0 * edge, np.where(inn > 0, -6.2, -6.2 + 8.9 * edge))
tilt = np.tan(np.radians(np.where(sz > 4.8, rng.uniform(6, 20, N), rng.uniform(2, 13, N)))); ang = rng.uniform(0, 6.283, N); G = np.stack([np.cos(ang), np.sin(ang)], 1) * tilt[:, None]
def top(i, q): return h[i] + (q - pts[i]) @ G[i]
# last pools: basins of a few cells, their rim higher than their level
pools = []; own = -np.ones(N, int); rim = np.zeros(N, bool); lev = np.full(N, np.nan)
for i in np.argsort(h + rng.uniform(0, 3.0, N)):
    if len(pools) >= 7: break
    if inn[i] < 0.03 or own[i] >= 0 or rim[i] or any(np.hypot(*(pts[i] - pts[k[0]])) < 23 for k in pools): continue
    want = rng.uniform(110, 230); S = [i]; area = sz[i] ** 2
    while area < want:
        F = [k for c in S for k in nb[c].values() if k >= 0 and k not in S and own[k] < 0 and not rim[k] and inner(pts[k]) > -.1]
        if not F: break
        k = min(F, key=lambda k: h[k] + 0.12 * np.hypot(*((pts[k] - pts[i]) * (1, 1.6)))); S.append(k); area += sz[k] ** 2
    L = float(np.clip(np.median(h[S]) + 0.4, -13.6, -10.2)); num = len(pools); pools.append((i, S, L)); own[S] = num
    for c in S: G[c] *= 0.25; h[c] = L - 0.45 - R[c] * np.hypot(*G[c]) - rng.uniform(0, .5)
    for c in S:
        for k in nb[c].values():
            if k >= 0 and own[k] < 0: rim[k] = True; lev[k] = np.nanmax([lev[k], L])
for k in np.nonzero(rim)[0]:
    G[k] *= 0.6; lo = min(top(k, V.vertices[c]) for c in cell[k]); h[k] += max(0, lev[k] + rng.uniform(.25, .9) - lo)
for k in np.nonzero(inn > 0)[0]:
    hi = max(top(k, V.vertices[c]) for c in cell[k]); h[k] -= max(0, hi + 5.6)
# mesh
pos, uv, col, pool_at = [], [], [], [pts[p[1]] for p in pools]
def glow(p):
    g = 0
    for (i, S, L), at in zip(pools, pool_at):
        dist = max(0, np.hypot(*(at - p[[0, 2]]).T).min() - 2.2); g = max(g, np.exp(-dist / 1.8) * np.exp(-max(0, p[1] - L) / 1.6))
    return g
def tri(ps, us, cs):
    A = np.array(ps); 
    if np.linalg.norm(np.cross(A[1] - A[0], A[2] - A[0])) < 1e-5: return
    pos.extend(ps); uv.extend(us); col.extend(cs)
for i in range(N):
    c = cell[i]; Q = V.vertices[c]; H = np.array([top(i, q) for q in Q]); m = len(c)
    th = rng.uniform(0, 3.14); rot = np.array([[np.cos(th), -np.sin(th)], [np.sin(th), np.cos(th)]]); T = (Q - pts[i]) @ rot.T; ext = max(T[:, 1].max(), -T[:, 1].min()) * 2
    k = min(66.0, 196.0 / ext); u0 = rng.uniform(); f = lambda t: (u0 + t[0] * k / 1024, (614.5 + t[1] * k) / 1024)
    tone = rng.uniform(.72, 1.0); occ = np.zeros(m); E = []
    for e in range(m):
        key = tuple(sorted((c[e], c[(e + 1) % m]))); w = nb[i].get(key, -1); other = np.array([-17., -17.]) if w < 0 else np.array([top(w, Q[e]), top(w, Q[(e + 1) % m])]); E.append((w, other))
        for s, o in ((e, other[0]), ((e + 1) % m, other[1])): occ[s] = max(occ[s], np.clip((o - H[s]) / 4.0, 0, 1))
    C = np.array([pts[i][0], h[i], pts[i][1]]); gc = glow(C)
    for e in range(m):
        e2 = (e + 1) % m; A = np.array([Q[e][0], H[e], Q[e][1]]); B = np.array([Q[e2][0], H[e2], Q[e2][1]]); ca = (tone * (1 - .55 * occ[e]), glow(A)); cb = (tone * (1 - .55 * occ[e2]), glow(B))
        w, o = E[e]; dr = float(np.clip((max(H[e] - o[0], H[e2] - o[1]) - .25) / .8, 0, 1))
        tri([C, B, A], [f((0, 0)), f(T[e2]), f(T[e])], [(tone, gc, 0, dr), cb + (1, dr), ca + (1, dr)])       # up
        if H[e] <= o[0] and H[e2] <= o[1]: continue
        foot = min(o.min(), H[e], H[e2]) - 0.25; ln = np.hypot(*(Q[e2] - Q[e])); ua = rng.uniform(); du = ln * 85.3 / 1024; drop = max(H[e], H[e2]) - foot; n6 = int(np.ceil(drop / 5.9))
        for s in range(n6):                                                  # one 6 m tile row each
            t0, t1 = s / n6, (s + 1) / n6; v0 = rng.uniform(0, max(0, .498 - drop / n6 * 85.3 / 1024)) + .001
            y = lambda t, top_: top_ + (foot - top_) * t
            pa = [np.array([Q[e][0], y(t0, H[e]), Q[e][1]]), np.array([Q[e2][0], y(t0, H[e2]), Q[e2][1]]), np.array([Q[e2][0], y(t1, H[e2]), Q[e2][1]]), np.array([Q[e][0], y(t1, H[e]), Q[e][1]])]
            ut = [(ua, v0), (ua + du, v0), (ua + du, v0 + (pa[1][1] - pa[2][1]) * 85.3 / 1024), (ua, v0 + (pa[0][1] - pa[3][1]) * 85.3 / 1024)]
            sh = lambda t: tone * (.92 - .5 * min(1, t * drop / 5.0)); ct = [(sh(t0), glow(pa[0])), (sh(t0), glow(pa[1])), (sh(t1), glow(pa[2])), (sh(t1), glow(pa[3]))]
            for q in ((0, 1, 2), (0, 2, 3)): tri([pa[x] for x in q], [ut[x] for x in q], [ct[x] + (0, 0) for x in q])
pos = np.array(pos, 'f4'); uv = np.array(uv, 'f4'); col = np.array(col); T = pos.reshape(-1, 3, 3)
fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fn /= np.linalg.norm(fn, axis=1)[:, None]; nor = np.repeat(fn, 3, 0).astype('f4')
up = fn[:, 1] > .5; print('cells', N, 'in the middle', int((inn > 0).sum()), 'tris', len(T), 'tops facing down', int((fn[:, 1] < -.05).sum()))
# walls must face away from their cell: check with the top winding rule
meshes = [('bed', pos, nor, uv, np.clip(col, 0, 1))]
info = {}
for num, (i, S, L) in enumerate(pools):
    f = []; 
    for c in list(S) + [k for k in {k for c in S for k in nb[c].values()} if k >= 0 and own[k] != num]:
        Q = V.vertices[cell[c]]
        for e in range(1, len(Q) - 1): f += [(Q[0][0], L, Q[0][1]), (Q[e + 1][0], L, Q[e + 1][1]), (Q[e][0], L, Q[e][1])]
    f = np.array(f, 'f4'); meshes.append(('pool_%d' % num, f, np.tile(np.array([[0, 1, 0]], 'f4'), (len(f), 1)), f[:, [0, 2]].copy(), None)); info['pool_%d' % num] = round(L, 3)
print('pools', info, 'tris', sum(len(m[1]) // 3 for m in meshes[1:])); mh = np.array([max(top(k, V.vertices[c]) for c in cell[k]) for k in np.nonzero(inn > 0)[0]]); print('highest in the middle', mh.max().round(2), 'height deciles', np.percentile(h[inn > 0], [0, 10, 30, 50, 70, 90, 100]).round(1))
bin_ = b''; J = dict(asset=dict(version='2.0', generator='make_bed.py'), scene=0, scenes=[dict(nodes=list(range(len(meshes))))], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[dict(name='ARENA_A_bed')], buffers=[])
def put(x, typ, ct, norm=False, tgt=34962):
    global bin_
    bin_ += b'\0' * (-len(bin_) % 4); J['bufferViews'].append(dict(buffer=0, byteOffset=len(bin_), byteLength=x.nbytes, target=tgt)); bin_ += x.tobytes(); k = dict(bufferView=len(J['bufferViews']) - 1, componentType=ct, count=len(x), type=typ)
    if norm: k['normalized'] = True
    if typ == 'VEC3': k['min'] = x.min(0).tolist(); k['max'] = x.max(0).tolist()
    J['accessors'].append(k); return len(J['accessors']) - 1
for name, p, no, u, c in meshes:
    c8 = None if c is None else np.round(c * 255).astype('u1'); key = np.concatenate([p.round(4), no.round(3), u.round(5)] + ([] if c8 is None else [c8.astype('f4')]), 1); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    at = dict(POSITION=put(p[first], 'VEC3', 5126), NORMAL=put(no[first], 'VEC3', 5126), TEXCOORD_0=put(u[first], 'VEC2', 5126))
    if c8 is not None: at['COLOR_0'] = put(c8[first], 'VEC4', 5121, True)
    J['meshes'].append(dict(name=name, primitives=[dict(attributes=at, indices=put(inv.reshape(-1).astype('u4').reshape(-1, 1), 'SCALAR', 5125, False, 34963), material=0)])); J['nodes'].append(dict(name=name, mesh=len(J['meshes']) - 1))
J['buffers'] = [dict(byteLength=len(bin_))]; js = json.dumps(J).encode(); js += b' ' * (-len(js) % 4); bin_ += b'\0' * (-len(bin_) % 4)
open(OUT, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(js) + len(bin_)) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(bin_)) + b'BIN\0' + bin_); json.dump(dict(pools=info), open(OUT.replace('.glb', '.json'), 'w'), indent=1); print('bytes', len(bin_))
