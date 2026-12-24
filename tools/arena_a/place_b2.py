"""ARENA A batch 2: where the roots and bed shelves lie, per map -> assets/arena_a/b2/places.json (key -> list of 12 floats: basis x y z, origin).
python place_b2.py <dump root> <code> [<code> ...]     dump = --pt-dump of the running match WITHOUT --aa-b2 (folders b2-<code>)
Random search with a fixed seed. A root run is one stiff chain (joints exact), tilted down to the lake. Hard rules, on every corner of every
piece: 1.5 m clear of every deck, road and moving bridge's path seen from above; nothing above -0.7 m within 12 m of a deck; no corner between
the camera and a deck or the 9 m of machine on it; no pierced last pool. Then: ends in the rock, few hanging metres, much of it in sight."""
import sys, os, json, struct, math
import numpy as np
from scipy.ndimage import minimum_filter
HERE = os.path.dirname(os.path.abspath(__file__)); A = os.path.join(HERE, '..', '..', 'assets', 'arena_a')
def glb(f):
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); b = d[28 + n:]; out = {}
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        k = j['meshes'][nd['mesh']]['primitives'][0]['attributes']['POSITION']; a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]
        out[nd['name']] = np.frombuffer(b, 'f4', a['count'] * 3, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 3).astype(float)
    return out
R = glb(os.path.join(A, 'b2', 'root-kit.glb')); S = glb(os.path.join(A, 'b2', 'bed-shelves.glb'))
R = {k: np.unique(v.round(4), axis=0) for k, v in R.items()}; S = {k: np.unique(v.round(4), axis=0) for k, v in S.items()}
for D in (R, S):
    for k in list(D): D[k + '_M'] = D[k] * (1, 1, -1)
def out_of(k):                                       # outlets of a piece: (point, heading)
    m = -1 if k.endswith('_M') else 1; b = k.replace('_M', '')
    o = {'RT1_straight': [((18, 1.5, 0), 0)], 'RT2_bend_60deg': [((13.8564, 1.5, -8), 60)], 'RT3_fork': [((18, 1.5, -5), 21.8), ((18, 1.5, 5), -21.8)], 'RT4_tip': []}[b]
    return [((p[0], p[1], p[2] * m), h * m) for p, h in o]
def yaw(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])      # +a turns +X towards -Z
def roll(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def pitch(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
J = np.array([0, 1.5, 0])
def chain(kind, rng):
    """[(piece, basis, origin)] in the chain's own frame: first inlet centre at 0"""
    out = []
    def add(k, B, at, rest):
        B2 = B @ roll(math.radians(30 * rng.integers(-1, 2)))            # 12 corners: any 30 degrees fits
        out.append((k, B2, at - B2 @ J))
        for i, (p, h) in enumerate(out_of(k)):
            q = at + B2 @ (np.array(p) - J); nx = rest[min(i, len(rest) - 1)] if rest else None
            if nx: add(nx[0], B2 @ yaw(math.radians(h)), q, nx[1:])
    add(kind[0], np.eye(3), np.zeros(3), kind[1:]); return out
T, B = 'RT4_tip', 'RT2_bend_60deg'
KINDS = [('RT1_straight', (T,)), (B, (T,)), (B + '_M', (T,)), ('RT1_straight', (B, (T,))), ('RT1_straight', (B + '_M', (T,))), ('RT3_fork', (T,), (T + '_M',)), ('RT3_fork', (T,), (T + '_M',)), (B, (B + '_M', (T,))), (B + '_M', (B, (T,)))]
def raster(H, tri, x0, z0, c):
    for t in tri:
        lo = np.floor((t[:, [0, 2]].min(0) - (x0, z0)) / c).astype(int); hi = np.ceil((t[:, [0, 2]].max(0) - (x0, z0)) / c).astype(int)
        lo = np.maximum(lo, 0); hi = np.minimum(hi, np.array(H.shape[::-1]) - 1)
        if (hi < lo).any(): continue
        X, Z = np.meshgrid(x0 + c * np.arange(lo[0], hi[0] + 1), z0 + c * np.arange(lo[1], hi[1] + 1))
        a, b, d = t; q = (b[2] - d[2]) * (a[0] - d[0]) + (d[0] - b[0]) * (a[2] - d[2])
        if abs(q) < 1e-9: continue
        u = ((b[2] - d[2]) * (X - d[0]) + (d[0] - b[0]) * (Z - d[2])) / q; v = ((d[2] - a[2]) * (X - d[0]) + (a[0] - d[0]) * (Z - d[2])) / q; w = 1 - u - v
        ok = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6); y = u * a[1] + v * b[1] + w * d[1]
        s = H[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]; np.maximum(s, np.where(ok, y, -99), out=s)
res = json.load(open(os.path.join(A, 'b2', 'places.json')))
for code in sys.argv[2:]:
    dr = os.path.join(sys.argv[1], 'b2-' + code); bd = json.load(open(dr + '/board.json')); decks = np.array(json.load(open(dr + '/decks.json')))
    def tris(i):
        d = open('%s/mesh_%04d.bin' % (dr, i), 'rb').read(); o = 0; out = []
        while o < len(d): n = struct.unpack('<II', d[o:o + 8])[1]; out.append(np.frombuffer(d, 'f4', n * 5, o + 8).reshape(-1, 5)[:, :3]); o += 8 + n * 20
        return np.concatenate(out).reshape(-1, 3, 3).astype(float)
    C = .5; X0, Z0 = -90., -70.; H = np.full((240, 360), -99.); BH = H.copy()
    for i, r in enumerate(bd['rows']):
        if 'ArenaBed' in r['path']: BT = tris(i); raster(BH, BT, X0, Z0, C)
        elif 'ArenaRock' in r['path']: raster(H, tris(i), X0, Z0, C)
    rock = H.copy(); H = np.maximum(H, BH)
    LV = json.load(open(os.path.join(A, 'lake-bed.json')))['pools']; LV0 = max(LV.values())
    eye = np.array(bd['camera']['pos']); f = .5 / math.tan(math.radians(21))
    def scr(P):                                           # screen place, 0-1 (fitted on the 2532 x 1170 picture of Y-06)
        d = P - eye; s = math.sqrt(.5); up = d[..., 1] * s - d[..., 2] * s; z = -(d[..., 1] * s + d[..., 2] * s)
        return np.stack([CX + f * d[..., 0] / z * 1170 / 2532, CY - f * up / z], -1)
    CX = CY = 0; p = scr(np.array([[-52.3, 0, -21.7]]))[0]; CX, CY = 155 / 1569 - p[0], 221 / 725 - p[1]
    at = lambda h, P: h[np.clip(((P[..., 2] - Z0) / C + .5).astype(int), 0, 239), np.clip(((P[..., 0] - X0) / C + .5).astype(int), 0, 359)]
    gap = lambda P: (np.hypot(P[..., None, 0] - decks[:, 0], P[..., None, 1] - decks[:, 1]) - decks[:, 2]).min(-1)
    def covers(P):
        hi = P[P[:, 1] > -1.2]
        for h in (0, 3, 6, 9):
            q = eye + (hi - eye) * ((h - eye[1]) / (hi[:, 1] - eye[1]))[:, None]; q = q[hi[:, 1] >= h - 1.2]
            if len(q) and gap(q[:, [0, 2]]).min() < 1.2: return True
        return False
    def seen(P):                                          # corners with free sight over the rock, inside the picture and clear of the HUD
        s = scr(P); ok = (s[:, 0] > .01) & (s[:, 0] < .885) & (s[:, 1] > .03) & (s[:, 1] < .98) & ~((s[:, 1] < .2) & (s[:, 0] > .14) & (s[:, 0] < .86))
        for t in np.linspace(.02, .45, 36):
            q = P + (eye - P) * t; ok &= at(H, q) < q[:, 1] + .3
        return ok
    rng = np.random.default_rng(20261224); fp = {}
    # ---- roots: one run per side of the picture
    zones = [('back left', (.02, .42), (.17, .34)), ('back right', (.55, .88), (.17, .36)), ('front left', (.0, .33), (.68, .97)), ('front right', (.6, .88), (.68, .97)), ('left', (.0, .2), (.45, .75)), ('right', (.75, .88), (.5, .8))]
    roots = {}; used = []; W = []
    gx, gz = np.meshgrid(np.arange(-80, 80, 1.), np.arange(-60, 44, 1.)); G = np.stack([gx.ravel(), 0 * gx.ravel(), gz.ravel()], 1); G[:, 1] = at(H, G); G = G[G[:, 1] > -50]; GS = scr(G); GG = gap(G[:, [0, 2]])
    for name, zx, zy in zones:
        best = (0, None); near = G[(GS[:, 0] > zx[0] - .14) & (GS[:, 0] < zx[1] + .12) & (GS[:, 1] > zy[0] - .10) & (GS[:, 1] < zy[1] + .16) & (GG > 3)]
        if not len(near): continue
        for it in range(30000):
            k = KINDS[rng.integers(len(KINDS))]; ch = chain(k, rng); o = near[rng.integers(len(near))] + (0, rng.uniform(-2.2, 1.5), 0); K = rng.choice((1.2, 1.4, 1.6))
            M = K * yaw(rng.uniform(0, 2 * math.pi)) @ pitch(-math.radians(rng.uniform(-4, 48 if 'back' in name else 24)))
            V = [(R[c] @ (M @ b).T) + M @ a + o for c, b, a in ch]; P = np.concatenate(V)
            if (abs(P[:, 0]) > 85).any() or (P[:, 2] > 45).any() or (P[:, 2] < -62).any(): continue
            g = gap(P[:, [0, 2]])
            if g.min() < 1.5 or (P[g < 12, 1] > -.7).any(): continue
            c = P.mean(0); s = scr(c[None])[0]
            if not (zx[0] < s[0] < zx[1] and zy[0] < s[1] < zy[1]): continue
            if any(np.hypot(*(c - u)[[0, 2]]) < 15 for u in used) or covers(P): continue
            under = P[:, 1] - at(H, P); vs = seen(P); fr = vs.mean()
            if fr < .25: continue
            ends = [o] + [((R[T] @ (M @ b).T) + M @ a + o)[R[T][:, 0] > 12.5] for c, b, a in ch if c.startswith(T)]
            e0 = at(H, o[None])[0] - o[1]                                   # the thick end must be inside rock: its circle's top too
            so = scr(o[None])[0]; off = so[0] < -.03 or so[1] > 1.05
            if e0 < .5 * K and not (off and e0 > -6): continue
            path = np.concatenate([(np.stack([np.arange(0, 14 if c.startswith(T) else 18, 1.5), 0 * np.arange(0, 14 if c.startswith(T) else 18, 1.5) + 2.6, 0 * np.arange(0, 14 if c.startswith(T) else 18, 1.5)], 1) @ (M @ b).T) + M @ a + o for c, b, a in (ch[:2] if len(k) == 3 else ch)])
            sp = scr(path); ins = (sp[:, 0] > 0) & (sp[:, 0] < 1) & (sp[:, 1] < 1); up = (path[:, 1] > -3) & ins
            if up.any() and ((np.diff(np.concatenate([[0], up[ins].astype(int)])) == 1).sum() > 1 or not up[ins][0]): continue      # out of the goo once, from the thick end
            float_end = max(0, max((e[:, 1] - at(H, e)).min() for e in ends[1:]))
            hang = np.clip(np.sort(under)[:len(under)], 0, 9); low = np.concatenate([v[v[:, 1] < np.median(v[:, 1])] for v in V]); lift = np.clip(low[:, 1] - at(H, low), 0, 9).mean()
            if float_end > .3 or lift > 3.6 * K: continue
            wet = (vs & (P[:, 1] > -2.6)).mean()
            sc = K * len(P) ** .5 * (1 - .12 * lift / K) * (wet * (1 if 'back' in name else 3) + .15 * fr)
            if sc > best[0]: best = (sc, ch, M, o, fr, lift, wet, float(g.min()), P)
        if best[1] is None: print(code, name, 'no place'); continue
        _, ch, M, o, fr, lift, wet, g, P = best; used.append(P.mean(0)); W.append(P)
        for c, b, a in ch:
            key, bb = c, M @ b
            roots.setdefault(key, []).append([round(float(x), 4) for x in np.concatenate([bb[:, 0], bb[:, 1], bb[:, 2], M @ a + o])])
        print(code, 'root', name, 'x%.1f' % np.linalg.norm(M[:, 0]), [c[:3] + ('m' if c.endswith('M') else '') for c, _, _ in ch], 'seen %.2f lift %.2f above goo at full %.2f gap %.1f top %.1f' % (fr, lift, wet, g, P[:, 1].max()))
    W = np.concatenate(W) if W else np.zeros((0, 3))
    # ---- shelves, on the open bed
    LAKE = -9.0; shelves = {}; mid = []; nodes = decks[decks[:, 2] > 5]
    order = ['BD1_long_shelf', 'BD1_long_shelf_M', 'BD2_curved_ledge', 'BD1_long_shelf', 'BD3_stump_group', 'BD2_curved_ledge_M', 'BD1_long_shelf', 'BD2_curved_ledge', 'BD3_stump_group_M', 'BD1_long_shelf_M', 'BD2_curved_ledge_M', 'BD1_long_shelf', 'BD3_stump_group']
    openb = G[(rock.max() > -99) & (at(rock, G) < G[:, 1] + .1) & (GS[:, 0] > .02) & (GS[:, 0] < .88) & (GS[:, 1] > .24) & (GS[:, 1] < .97) & (GG > 2)]
    for n, k in enumerate(order):
        best = (0, None); KS = np.array((1.9, 1.35, 1.7) if n < 4 else (1.5, 1.2, 1.5)) if 'BD3' not in k else np.full(3, 1.25); v0 = S[k] * KS;
        foot = v0[v0[:, 1] < .05]; hgt = v0[:, 1].max()
        for it in range(4000):
            c = openb[rng.integers(len(openb))].copy(); Y = yaw(rng.uniform(-.45, .45))    if 'BD3' not in k else yaw(rng.uniform(0, 6.28)); F = foot @ Y.T + c; F = np.concatenate([F, F * .5 + c * .5]); h = at(BH, F)
            if (h < -50).any() or any(np.hypot(*(c - m)[[0, 2]]) < 15 for m in mid): continue
            cap = -8.8 if gap(c[None, [0, 2]])[0] < 14 else -5.0; c[1] = np.clip(np.median(h), -13.4, max(cap - hgt, -13.4)); P = v0 @ Y.T + c; g = gap(P[:, [0, 2]])
            if g.min() < -6 or c[1] + hgt > cap + .8: continue
            if c[1] + hgt < -12: continue
            dn = np.hypot(P[:, None, 0] - nodes[:, 0], P[:, None, 2] - nodes[:, 1]).min(1)
            if (P[dn < 7, 1] > -10.2).any(): continue
            if len(W) and (np.hypot(W[:, None, 0] - P[None, ::4, 0], W[:, None, 2] - P[None, ::4, 2]).min() < 1): continue
            free = (P[:, 1] > at(rock, P) - .05) & (P[:, 1] > c[1] + .3); fr = (free & seen(P) & (g > 1)).sum() / (P[:, 1] > c[1] + .3).sum()
            sc = fr * (1 + .5 * (s_y := scr(c[None])[0, 1])) * (1.5 if 'BD1' in k else 1)
            if sc > best[0]: best = (sc, c.copy(), Y, fr, float(np.median(h) - c[1]))
        if best[1] is None or best[3] < .3: print(code, 'shelf', k, 'no place', round(best[0], 2)); continue
        _, c, Y, fr, bury = best; mid.append(c)
        q = (BT.reshape(-1, 3) - c) @ Y; hx, hz = abs(v0[:, 0]).max(), abs(v0[:, 2]).max()     # the bed makes room (same sum in ArenaA._carve)
        d = np.hypot(np.maximum(abs(q[:, 0]) - hx, 0), np.maximum(abs(q[:, 2]) - hz, 0)); t = np.clip((d - 1) / 4, 0, 1); t = t * t * (3 - 2 * t)
        BT = BT.reshape(-1, 3).copy(); BT[:, 1] = c[1] + .15 + (BT[:, 1] - c[1] - .15) * t; BT = BT.reshape(-1, 3, 3); BH[:] = -99; raster(BH, BT, X0, Z0, C); H = np.maximum(rock, BH)
        shelves.setdefault(k, []).append([round(float(x), 4) for x in np.concatenate([Y[:, 0] * KS[0], Y[:, 1] * KS[1], Y[:, 2] * KS[2], c])])
        print(code, 'shelf', k, 'at', c.round(1), 'seen %.2f buried %.1f m' % (fr, bury))
    res[code] = {'roots': roots, 'shelves': shelves}
o = os.environ.get('OUT')                               # OUT=<file>: only these maps, to run several side by side; join with place_join.py
json.dump({c: res[c] for c in sys.argv[2:]} if o else res, open(o or os.path.join(A, 'b2', 'places.json'), 'w'), indent=0)
