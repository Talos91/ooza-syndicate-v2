"""shape.py <game root> <work dir>: THE DYNAMO VAT T4 (Astra's round 7, Daniele 2026-12-28 "Yes, Dynamo"; trial). Every part is a closed or floor-standing shell of its own, in metres, y up, front = +z.
One tank is made once and stands four times; screen, legs and crown are today's T4's. -> <work>/shape.npz (one tank, the middle, the kept parts: triangles, paint, what moves)"""
import sys, os, json, struct, numpy as np; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'family')); from famlib import *
FX, FZ, BX, BZ = map(float, os.environ.get('AT', '2.56 .8 1.92 -1.85').split()); TANKS = [(-FX, FZ), (FX, FZ), (-BX, BZ), (BX, BZ)]            # x, z; the game counts front left first
G = float(os.environ.get('GROW', .24))                                                                          # how much wider than the first Dynamo a tank is, all round (Daniele 2026-12-28: wider; .27 = front and back tank touch); goo radius also in dynamo_goo.gdshader
R = .98 + G; MOUTH = 1.45 + 2 * G; IRIS_Y = 5.20; GLASS = (.84 + G, .96, 4.76); GOO = (.775 + G, 1.0, 3.62); N = 24               # collar radius, opening inside, glass and goo: radius, from, to
FINS = [(1.02, 1.13, 2.36, 60, 26), (1.172, 1.282, 1.88, 51, 18), (1.324, 1.43, 1.40, 42, 12)]; FINS = [(a + G, b + G, *q) for a, b, *q in FINS]                  # inner and outer radius, top, how far round to the front and to the back (degrees)
HINGE = (round(.99 + G, 3), .16); WING_OPEN = 8.0                                                                           # a wing leans out round its foot
SILO = (0., .90, .60); DIAL = (np.array([0, 4.93, .86]), .45); TILT = np.radians(45); PIPE = .15; BOSS = (.225, 100)
PAINT = ['copper', 'bright', 'steel', 'dark', 'dial', 'needle', 'blade', 'old', 'aged', 'lit']
parts = []
def add(group, paint, T, move=(0, 0), old=None): T, pt = T if paint is None else (T, None); T = np.asarray(T, float); parts.append(dict(g=group, p=np.full(len(T), PAINT.index(paint)) if pt is None else pt, T=T, mv=np.tile(np.array(move, float), (len(T), 1)), old=np.zeros((len(T), 3, 2)) if old is None else old))
def quads(A, B, flip=False):
    """strip between two closed or open rows of points"""
    o = []
    for i in range(len(A) - 1): a, b, c, d = A[i], A[i + 1], B[i + 1], B[i]; o += [[a, d, c], [a, c, b]] if not flip else [[a, c, d], [a, b, c]]
    return [t for t in o if np.linalg.norm(np.cross(np.subtract(t[1], t[0]), np.subtract(t[2], t[0]))) > 1e-9]
def lathe(prof, n=N, c=(0, 0), a0=0., close=False):
    """profile (r, y) from below outwards to the top, turned round the upright"""
    an = np.radians(a0) + np.arange(n + 1) * 2 * np.pi / n; an[-1] = an[0]; rows = [[np.array([c[0] + r * np.cos(a), y, c[1] + r * np.sin(a)]) for a in an] for r, y in prof]; rows += [rows[0]] if close else []
    return np.array([t for A, B in zip(rows, rows[1:]) for t in quads(A, B)])
def turn(T, U, V, W, o): return np.asarray(T)[..., :1] * U + np.asarray(T)[..., 1:2] * V + np.asarray(T)[..., 2:] * W + o
def out(T):
    """faces outwards whatever way it was written"""
    T = np.asarray(T, float); return T if volume(T - T.reshape(-1, 3).mean(0)) > 0 else T[:, ::-1]
def ears(P):
    """a flat polygon (2D, any shape) -> triangles"""
    I = list(range(len(P))); P = np.asarray(P, float); cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); s = np.sign(sum(cr(np.zeros(2), P[i], P[(i + 1) % len(P)]) for i in I)); o = []
    while len(I) > 3:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if s * cr(P[a], P[b], P[c]) > 1e-9 and not any(all(s * cr(P[u], P[v], P[q]) >= -1e-9 for u, v in ((a, b), (b, c), (c, a))) for q in I if q not in (a, b, c)): o.append((a, b, c)); I.pop(k); break
        else: raise ValueError('ears')
    return o + [tuple(I)]
def slab(P2, lo, hi):
    """a flat outline put between two placements (functions: outline point -> 3D)"""
    A = [lo(p) for p in P2]; B = [hi(p) for p in P2]; o = [[A[a], A[b], A[c]] for a, b, c in ears(P2)] + [[B[a], B[c], B[b]] for a, b, c in ears(P2)]; A, B = A + [A[0]], B + [B[0]]; return out(np.array(o + quads(A, B, False)))
def rivet(c, n, r=.06, h=.045, gap=.012):
    n = np.asarray(n, float) / np.linalg.norm(n); u = np.cross(n, [0, 1, 0] if abs(n[1]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(n, u); a = np.arange(6) * np.pi / 3; A = [c + n * gap + r * (np.cos(x) * u + np.sin(x) * v) for x in a]; B = [c + n * (gap + h) + .55 * r * (np.cos(x) * u + np.sin(x) * v) for x in a]
    o = np.array(quads(A + A[:1], B + B[:1]) + [[B[0], B[i + 1], B[i]] for i in range(1, 5)]); return o if ((np.cross(o[:, 1] - o[:, 0], o[:, 2] - o[:, 0]) * (o.mean(1) - c)).sum(1).sum() > 0) else o[:, ::-1]
pol = lambda r, a, y: np.array([r * np.cos(a), y, r * np.sin(a)])
# ---------------------------------------------------------------- one tank (middle at 0, 0)
add('tank', 'steel', lathe([(1.07 + G, 0), (1.07 + G, .12), (R, .19), (R, .86), (.91 + G, .96), (.81 + G, .96)]))
add('tank', 'steel', lathe([(.81 + G, 4.76), (.88 + G, 4.74), (R, 4.82), (R, 5.18), (.86 + G, 5.186)]))
add('tank', 'copper', lathe([(.90 + G, 5.192), (.965 + G, 5.21), (.95 + G, 5.29), (.86 + G, 5.34), (.77 + G, 5.32), (MOUTH / 2 + .002, 5.23)], 32))
def strip(y0, y1, half=45):                                                   # (front, top and bottom; its back lies on the collar)
    a = np.radians(np.arange(90 - half, 90 + half + 1, 15)); lo = [(R + .008, y0), (R + .05, y0 + .02), (R + .05, y1 - .02), (R + .008, y1)]; rows = [[pol(r, x, y) for x in a] for r, y in lo]; T = np.array([t for A, B in zip(rows, rows[1:]) for t in quads(A, B)]); q = T.mean(1); return T if (fnormal(T)[:, [0, 2]] * q[:, [0, 2]]).sum() > 0 else T[:, ::-1]
NEON = np.concatenate([strip(4.90, 5.08), strip(.24, .41, 30)])
for y in (4.99,):
    for a in (90 - 54, 90 + 54): x = np.radians(np.floor(a / 15) * 15 + 7.5); add('tank', 'bright', rivet(pol(R * np.cos(np.radians(7.5)), x, y), pol(1, x, 0)))
for s in (0, np.pi):                                                          # clamps over the lid's ring
    C = [(.995, 4.74), (1.115, 4.84), (1.115, 5.33), (1.05, 5.41), (.85, 5.41), (.85, 5.352), (.995, 5.352)]; C = [(a + G, b) for a, b in C]; ex = pol(1, s, 0); tz = np.array([0, 0, 1.])
    add('tank', 'dark', slab(C, lambda p: ex * p[0] + [0, p[1], 0] - tz * .15, lambda p: ex * p[0] + [0, p[1], 0] + tz * .15)); add('tank', 'bright', rivet(ex * (.95 + G) + [0, 5.41, 0], [0, 1, 0], .085, .05, .004))
def fin(r0, r1, top, fwd, bwd, y0, s):
    """one step of a wing: a thick piece of a ring that turns its broad side to the front; the front edge stands, then sweeps back up to the glass; the edge you see is painted light"""
    ys = y0 + .74 * (top - y0); b = .22 * fwd; d = 1 if abs(s) < 1 else -1; col = [(-bwd, top), ((b - bwd) / 2, top), (b, top), (b + (fwd - b) * .36, top - (top - ys) * .30), (b + (fwd - b) * .70, top - (top - ys) * .72), (fwd, ys)]
    P = [(r0, y0), (r1, y0), (r1, ys - .07), (r1 - .05, ys), (r0, ys)]; row = lambda r, h: [pol(r, s + d * np.radians(u), h(y)) for u, y in col]; rows = [row(r0, lambda y: y0), row(r1, lambda y: y0), row(r1, lambda y: y - .07), row(r1 - .05, lambda y: y), row(r0, lambda y: y)]; o, c = [], []
    for i, (A, B) in enumerate(zip(rows, rows[1:] + rows[:1])): q = quads(A, B); o += q; c += [i in (2, 3)] * len(q)
    for j, w in ((0, -1), (-1, 1)): E = [q[j] for q in rows]; q = [[E[a], E[b], E[e]][::w] for a, b, e in ears([(p[0], p[1]) for p in P])]; o += q; c += [j == -1] * len(q)
    T = np.array(o); T = T if volume(T - T.reshape(-1, 3).mean(0)) > 0 else T[:, ::-1]; return T, np.where(c, PAINT.index('lit'), PAINT.index('aged'))
for w, s in ((6, np.pi), (7, 0.)):
    for (r0, r1, top, fwd, bwd), y0 in zip(FINS, (.46, .30, .16)): add('tank', None, fin(r0, r1, top, fwd, bwd, y0, s), (1, w))
# ---------------------------------------------------------------- today's parts: screen, legs, crown and its socket; the iris
G, W = sys.argv[1:3]; os.makedirs(W, exist_ok=True); b = open(f'{G}/assets/family/Vat_T4.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bb = b[28 + n:]; me = j['meshes'][0]['primitives'][0]
g = lambda k: acc(j, bb, me['attributes'][k]).astype(float); I = acc(j, bb, me['indices']).ravel().astype(int); P = g('POSITION')[I].reshape(-1, 3, 3); U = g('TEXCOORD_0')[I].reshape(-1, 3, 2); U2 = g('TEXCOORD_1')[I].reshape(-1, 3, 2); S = shells(P); kept = 0
for i in range(S.max() + 1):
    k = S == i; q = P[k].reshape(-1, 3); lo, hi = q.min(0), q.max(0); l = k.sum()
    if U2[k].max() > 0: continue
    if l == 92 or (l in (60, 28) and hi[2] > 3 and lo[2] > 2.5) or (l in (156, 2, 8, 5) and lo[1] > 3.8 and lo[2] > 2): add('kept', 'old', P[k], old=U[k]); kept += l
mo = Model(f'{G}/assets/family/Vat_T4.glb'); c = mo.at('mouth_1'); dia = np.linalg.norm(mo.nodes['mouth_1']['world'][:3, 0]); k = U2[:, 0, 0].round() == 1
for f in range(6): q = k & (U2[:, 0, 1].round() == f); add('tank', 'blade', (P[q] - c) / dia * MOUTH + [0, IRIS_Y, 0], (1, f), old=U[q])
# ---------------------------------------------------------------- the middle: silo, gauge, pipes, the crown's arm
sx, sz, sr = SILO; add('mid', 'copper', lathe([(sr + .10, 0), (sr + .10, .33), (sr - .06, .36)], 20, (sx, sz)))
add('mid', 'steel', lathe([(sr - .06, .372), (sr, .372), (sr, 3.36), (sr - .05, 3.36)], 20, (sx, sz)))
add('mid', 'dark', lathe([(sr - .05, 3.372), (sr + .055, 3.372), (sr + .055, 3.60), (sr - .05, 3.60)], 20, (sx, sz)))
add('mid', 'copper', lathe([(sr - .05, 3.612), (sr + .02, 3.612), (sr + .01, 3.74), (.50, 3.93), (.33, 4.05), (.17, 4.10), (0, 4.10)], 20, (sx, sz)))
for a in range(20, 171, 30): x = np.radians(np.floor(a / 18) * 18 + 9); add('mid', 'bright', rivet(np.array([sx, 0, sz]) + pol((sr + .055) * np.cos(np.radians(9)), x, 3.486), pol(1, x, 0), .06, .045))
NR = np.array([0, np.sin(TILT), np.cos(TILT)]); UP = np.array([0, np.cos(TILT), -np.sin(TILT)]); EX = np.array([1., 0, 0]); dc, dr = DIAL
onto = lambda T: turn(T, EX, NR, -UP, dc)                                     # the dial's own lathe stands on its face
add('mid', 'bright', onto(lathe([(0, -.17), (dr * .7, -.17), (dr + .07, -.10), (dr + .11, 0), (dr + .07, .09), (dr - .02, .10), (dr - .05, .035)], 28)))
add('mid', 'dial', onto(lathe([(dr - .052, .032), (0, .032)], 28)))
for s in (-1, 1): q = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1.]]); add('mid', 'bright', out(onto(turn(lathe([(0, 0), (.10, 0), (.10, .09), (.06, .13), (0, .13)], 6), np.array([0, 1., 0]), np.array([s * 1., 0, 0]), np.array([0, 0, 1.]), np.array([s * (dr + .125), -.0, 0])))))
arrow = [(-.035, -.11), (.035, -.11), (.045, .05), (.075, .08), (0, dr * .80), (-.075, .08), (-.045, .05)]
add('mid', 'needle', out(slab(arrow, lambda p: dc + EX * p[0] + UP * p[1] + NR * .045, lambda p: dc + EX * p[0] + UP * p[1] + NR * .075)), (9, 0)); add('mid', 'bright', onto(lathe([(.07, .080), (.07, .11), (.04, .13), (0, .13)], 8)))
st = lathe([(.13, 4.112), (.18, 4.13), (.18, 4.23), (.13, 4.25), (.13, 4.31), (.18, 4.33), (.18, 4.43), (.13, 4.45), (.13, 9)], 10, (sx, sz)); hit = lambda p: dc[1] - .185 * np.sqrt(2) - (p[2] - dc[2]) ; m = st[..., 1] > 8; st[m, 1] = [hit(p) for p in st[m]]; add('mid', 'bright', st)
def pipe(path, wa, wb, n=8):
    """a pipe with elbows and a nut at each end; an end on an upright wall (middle x, z, radius) follows its curve, None = flat on top of something"""
    Q = [np.array(q, float) for q in path]; p = PIPE; D = [(b - a) / np.linalg.norm(b - a) for a, b in zip(Q, Q[1:])]; u = np.cross(D[0], [0, 1, 0]); u /= np.linalg.norm(u); an = np.arange(n) * 2 * np.pi / n; nut = p + .075
    ring = lambda c, d, u, r: [c + r * (np.cos(x) * u + np.sin(x) * np.cross(u, d)) for x in an]; rows = []
    def wall(R3, d, w, at):
        if w is None: return R3
        o = []
        for q in R3: c = np.array(w[:2]); m = q[[0, 2]] - c; e = d[[0, 2]]; A, B, C = e @ e, 2 * m @ e, m @ m - (w[2] + .007) ** 2; q0 = np.sqrt(B * B - 4 * A * C); o.append(q + d * ((-B + q0) / (2 * A) if at == 0 else (-B - q0) / (2 * A)))
        return o
    rows.append(wall(ring(Q[0], D[0], u, nut), D[0], wa, 0)); rows += [ring(Q[0] + D[0] * t, D[0], u, r) for r, t in ((nut, .24), (p, .29))]
    for k in range(1, len(D)):                                                # elbow: two rings, each square to its own leg, a little before and after the corner
        ax = np.cross(D[k - 1], D[k]); sn = np.linalg.norm(ax); ax /= sn; w = np.arctan2(sn, D[k - 1] @ D[k]); cut = min(p * np.tan(w / 2) + .03, .2)
        rows.append(ring(Q[k] - D[k - 1] * cut, D[k - 1], u, p)); u = u * np.cos(w) + np.cross(ax, u) * np.sin(w) + ax * (ax @ u) * (1 - np.cos(w)); rows.append(ring(Q[k] + D[k] * cut, D[k], u, p))
    rows += [ring(Q[-1] - D[-1] * t, D[-1], u, r) for r, t in ((p, .29), (nut, .24))]; rows.append(wall(ring(Q[-1], D[-1], u, nut), D[-1], wb, 1)); rows = [q + q[:1] for q in rows]
    o, c = [], []
    for i, (A, B) in enumerate(zip(rows, rows[1:])): q = quads(A, B); o += q; c += [i < 2 or i > len(rows) - 4] * len(q)
    return out(np.array(o)), np.where(c, PAINT.index('bright'), PAINT.index('dark'))
cs = np.array([sx, sz]); RB = R * np.cos(np.radians(7.5)) + .006
for s in (-1, 1):
    f, r = np.array(TANKS[1]) * [s, 1], np.array(TANKS[3]) * [s, 1]
    q = np.radians(BOSS[1]); bc = f + (R + .010 + BOSS[0]) * np.array([s * np.cos(q), np.sin(q)])                # the boss on the front collar, upright beside it: a pipe along the collar's side finds no wall there
    add('mid', 'steel', lathe([(0, .50), (BOSS[0], .50), (BOSS[0], 1.0), (BOSS[0] - .05, 1.06), (0, 1.06)], 10, bc))
    port = lambda az, k: cs + k * np.array([s * np.cos(np.radians(az)), np.sin(np.radians(az))]); P3 = lambda q, y: [q[0], y, q[1]]
    add('mid', None, pipe([P3(port(42, sr), 2.95), P3(port(42, sr + .40), 2.95), P3(bc, 1.95), P3(bc, 1.068)], (*cs, sr), None))
    k = lambda x: r + x * np.array([s * np.cos(np.radians(105)), np.sin(np.radians(105))])
    add('mid', None, pipe([P3(port(-54, sr), 2.55), P3(port(-54, sr + .40), 2.55), P3(k(R + .50), .67), P3(k(R), .67)], (*cs, sr), (*r, R)))
wall = lambda x: sz + np.sqrt((sr + .008) ** 2 - x * x)
X = np.linspace(-.20, .20, 3); rows = [[np.array([x, y, z if z else wall(x)]) for x in X] for y, z in ((2.50, 0), (3.06, 0), (4.36, 2.083), (3.90, 2.083))]
sides = [[rows[0][k], rows[a][k], rows[b][k]] for k in (0, -1) for a, b in ((1, 2), (2, 3))]; sides = [t if k < 2 else t[::-1] for k, t in enumerate(sides)]
arm = np.array(quads(rows[0], rows[3]) + quads(rows[3], rows[2]) + quads(rows[2], rows[1]) + sides); add('mid', 'dark', arm)
np.savez(f'{W}/shape.npz', tanks=np.array(TANKS), hinge=HINGE[0], T=np.concatenate([p['T'] for p in parts]), paint=np.concatenate([p['p'] for p in parts]), group=np.concatenate([np.full(len(p['T']), ['tank', 'mid', 'kept'].index(p['g'])) for p in parts]), part=np.concatenate([np.full(len(p['T']), i) for i, p in enumerate(parts)]), move=np.concatenate([p['mv'] for p in parts]), old=np.concatenate([p['old'] for p in parts]), neon=NEON)
for p in parts:
    if '-v' in sys.argv and p['g'] != 'kept': print('  ', p['g'], PAINT[p['p'][0]], len(p['T']), p['mv'][0])
if __name__ == '__main__':
    from paint import corner_normals; np.save(f'{W}/normals.npy', np.concatenate([corner_normals(p['T'], 178) if p['p'][0] == PAINT.index('blade') else corner_normals(p['T'], 38) for p in parts]))
c = {g: sum(len(p['T']) for p in parts if p['g'] == g) for g in ('tank', 'mid', 'kept')}; print('SHAPE', c, 'kept', kept, 'neon a tank', len(NEON), 'body', 4 * c['tank'] + c['mid'] + c['kept'])
for i, p in enumerate(parts):
    e = open_edges(p['T'])
    if p['g'] != 'kept' and e[1] + e[2]: print('  part', i, p['g'], PAINT[p['p'][0]], len(p['T']), 'edges', e)
