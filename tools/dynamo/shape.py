"""shape.py <game root> <work dir>: THE DYNAMO FAMILY (Astra's round 7, Daniele 2026-12-28 "Yes, Dynamo", then "all structures in the same style"; trial). Every part is a closed or floor-standing shell of its own, in metres, y up, front = +z.
Every part is made once and lies in a set; machines.py says which sets a machine is made of. One tank serves all nine; screen, legs and crown are today's, turrets, bowl and rotor are today's shapes in the new paint. -> <work>/shape.npz"""
import sys, os, json, struct, numpy as np; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'family')); from famlib import *
import machines; TANKS = machines.F + machines.B
G = float(os.environ.get('GROW', .24))                                                                          # how much wider than the first Dynamo a tank is, all round (Daniele 2026-12-28: wider; .27 = front and back tank touch); goo radius also in dynamo_goo.gdshader
R = .98 + G; MOUTH = 1.45 + 2 * G; IRIS_Y = 5.20; GLASS = (.84 + G, .96, 4.76); GOO = (.775 + G, 1.0, 3.62); N = 24               # collar radius, opening inside, glass and goo: radius, from, to
FINS = [(1.02, 1.13, 2.36, 60, 26), (1.172, 1.282, 1.88, 51, 18), (1.324, 1.43, 1.40, 42, 12)]; FINS = [(a + G, b + G, *q) for a, b, *q in FINS]                  # inner and outer radius, top, how far round to the front and to the back (degrees)
HINGE = (round(.99 + G, 3), .16); WING_OPEN = 8.0                                                                           # a wing leans out round its foot
SILO = (0., .90, .60); DIAL = (np.array([0, 4.93, .86]), .45); TILT = np.radians(45); PIPE = .15; BOSS = (.225, 100)
PAINT = ['copper', 'bright', 'steel', 'dark', 'dial', 'needle', 'blade', 'old', 'aged', 'lit', 'ivory']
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
add('collar', 'steel', lathe([(.81 + G, 4.76), (.88 + G, 4.74), (R, 4.82), (R, 5.18), (.86 + G, 5.186)]))
add('rim', 'copper', lathe([(.90 + G, 5.192), (.965 + G, 5.21), (.95 + G, 5.29), (.86 + G, 5.34), (.77 + G, 5.32), (MOUTH / 2 + .002, 5.23)], 32))
def strip(y0, y1, half=45):                                                   # (front, top and bottom; its back lies on the collar)
    a = np.radians(np.arange(90 - half, 90 + half + 1, 15)); lo = [(R + .008, y0), (R + .05, y0 + .02), (R + .05, y1 - .02), (R + .008, y1)]; rows = [[pol(r, x, y) for x in a] for r, y in lo]; T = np.array([t for A, B in zip(rows, rows[1:]) for t in quads(A, B)]); q = T.mean(1); return T if (fnormal(T)[:, [0, 2]] * q[:, [0, 2]]).sum() > 0 else T[:, ::-1]
NEON_TOP, NEON_LOW = strip(4.90, 5.08), strip(.24, .41, 30)
for y in (4.99,):
    for a in (90 - 54, 90 + 54): x = np.radians(np.floor(a / 15) * 15 + 7.5); add('collar', 'bright', rivet(pol(R * np.cos(np.radians(7.5)), x, y), pol(1, x, 0)))
for s in (0, np.pi):                                                          # clamps over the lid's ring
    C = [(.995, 4.74), (1.115, 4.84), (1.115, 5.33), (1.05, 5.41), (.85, 5.41), (.85, 5.352), (.995, 5.352)]; C = [(a + G, b) for a, b in C]; ex = pol(1, s, 0); tz = np.array([0, 0, 1.])
    add('rim', 'dark', slab(C, lambda p: ex * p[0] + [0, p[1], 0] - tz * .15, lambda p: ex * p[0] + [0, p[1], 0] + tz * .15)); add('rim', 'bright', rivet(ex * (.95 + G) + [0, 5.41, 0], [0, 1, 0], .085, .05, .004))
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
G0, W = sys.argv[1:3]; os.makedirs(W, exist_ok=True); b = open(f'{G0}/assets/family/Vat_T4.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bb = b[28 + n:]; me = j['meshes'][0]['primitives'][0]
g = lambda k: acc(j, bb, me['attributes'][k]).astype(float); I = acc(j, bb, me['indices']).ravel().astype(int); P = g('POSITION')[I].reshape(-1, 3, 3); U = g('TEXCOORD_0')[I].reshape(-1, 3, 2); U2 = g('TEXCOORD_1')[I].reshape(-1, 3, 2); S = shells(P); kept = 0
for i in range(S.max() + 1):
    k = S == i; q = P[k].reshape(-1, 3); lo, hi = q.min(0), q.max(0); l = k.sum()
    if U2[k].max() > 0: continue
    if l == 92 or (l in (60, 28) and hi[2] > 3 and lo[2] > 2.5) or (l in (156, 2, 8, 5) and lo[1] > 3.8 and lo[2] > 2): add('socket' if l == 156 else 'crown' if l in (2, 8, 5) else 'screen', 'old', P[k], old=U[k]); kept += l
mo = Model(f'{G0}/assets/family/Vat_T4.glb'); c = mo.at('mouth_1'); dia = np.linalg.norm(mo.nodes['mouth_1']['world'][:3, 0]); k = U2[:, 0, 0].round() == 1
for f in range(6): q = k & (U2[:, 0, 1].round() == f); add('iris', 'blade', (P[q] - c) / dia * MOUTH + [0, IRIS_Y, 0], (1, f), old=U[q])
# ---------------------------------------------------------------- the middle: silo, gauge, pipes, the crown's arm
sx, sz, sr = SILO; add('silo', 'copper', lathe([(sr + .10, 0), (sr + .10, .33), (sr - .06, .36)], 20, (sx, sz)))
add('silo', 'steel', lathe([(sr - .06, .372), (sr, .372), (sr, 3.36), (sr - .05, 3.36)], 20, (sx, sz)))
add('silo', 'dark', lathe([(sr - .05, 3.372), (sr + .055, 3.372), (sr + .055, 3.60), (sr - .05, 3.60)], 20, (sx, sz)))
add('gauge', 'copper', lathe([(sr - .05, 3.612), (sr + .02, 3.612), (sr + .01, 3.74), (.50, 3.93), (.33, 4.05), (.17, 4.10), (0, 4.10)], 20, (sx, sz)))
for a in range(20, 171, 30): x = np.radians(np.floor(a / 18) * 18 + 9); add('silo', 'bright', rivet(np.array([sx, 0, sz]) + pol((sr + .055) * np.cos(np.radians(9)), x, 3.486), pol(1, x, 0), .06, .045))
NR = np.array([0, np.sin(TILT), np.cos(TILT)]); UP = np.array([0, np.cos(TILT), -np.sin(TILT)]); EX = np.array([1., 0, 0]); dc, dr = DIAL
onto = lambda T: turn(T, EX, NR, -UP, dc)                                     # the dial's own lathe stands on its face
add('gauge', 'bright', onto(lathe([(0, -.17), (dr * .7, -.17), (dr + .07, -.10), (dr + .11, 0), (dr + .07, .09), (dr - .02, .10), (dr - .05, .035)], 28)))
add('gauge', 'dial', onto(lathe([(dr - .052, .032), (0, .032)], 28)))
for s in (-1, 1): q = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1.]]); add('gauge', 'bright', out(onto(turn(lathe([(0, 0), (.10, 0), (.10, .09), (.06, .13), (0, .13)], 6), np.array([0, 1., 0]), np.array([s * 1., 0, 0]), np.array([0, 0, 1.]), np.array([s * (dr + .125), -.0, 0])))))
arrow = [(-.035, -.11), (.035, -.11), (.045, .05), (.075, .08), (0, dr * .80), (-.075, .08), (-.045, .05)]
add('gauge', 'needle', out(slab(arrow, lambda p: dc + EX * p[0] + UP * p[1] + NR * .045, lambda p: dc + EX * p[0] + UP * p[1] + NR * .075)), (9, 0)); add('gauge', 'bright', onto(lathe([(.07, .080), (.07, .11), (.04, .13), (0, .13)], 8)))
st = lathe([(.13, 4.112), (.18, 4.13), (.18, 4.23), (.13, 4.25), (.13, 4.31), (.18, 4.33), (.18, 4.43), (.13, 4.45), (.13, 9)], 10, (sx, sz)); hit = lambda p: dc[1] - .185 * np.sqrt(2) - (p[2] - dc[2]) ; m = st[..., 1] > 8; st[m, 1] = [hit(p) for p in st[m]]; add('gauge', 'bright', st)
def pipe(path, wa, wb, n=8, p=PIPE, bend=0):
    """a pipe with elbows and a nut at each end; an end on an upright wall (middle x, z, radius) follows its curve, None = flat on top of something"""
    Q = [np.array(q, float) for q in path]; D = [(b - a) / np.linalg.norm(b - a) for a, b in zip(Q, Q[1:])]; u = np.cross(D[0], [0, 1, 0] if abs(D[0][1]) < .99 else [1, 0, 0]); u /= np.linalg.norm(u); an = np.arange(n) * 2 * np.pi / n; nut = p + .075
    ring = lambda c, d, u, r: [c + r * (np.cos(x) * u + np.sin(x) * np.cross(u, d)) for x in an]; rows = []
    def wall(R3, d, w, at):
        if w is None: return R3
        o = []
        for q in R3: c = np.array(w[:2]); m = q[[0, 2]] - c; e = d[[0, 2]]; A, B, C = e @ e, 2 * m @ e, m @ m - (w[2] + .007) ** 2; q0 = np.sqrt(B * B - 4 * A * C); o.append(q + d * ((-B + q0) / (2 * A) if at == 0 else (-B - q0) / (2 * A)))
        return o
    rows.append(wall(ring(Q[0], D[0], u, nut), D[0], wa, 0)); rows += [ring(Q[0] + D[0] * t, D[0], u, r) for r, t in ((nut, .24), (p, .29))]
    for k in range(1, len(D)):                                                # elbow: two rings, each square to its own leg, a little before and after the corner
        ax = np.cross(D[k - 1], D[k]); sn = np.linalg.norm(ax); ax /= sn; w = np.arctan2(sn, D[k - 1] @ D[k]); cut = min(p * np.tan(w / 2) + .03, .2)
        if bend:                                                              # a round elbow
            m = np.cross(ax, D[k - 1]); c = Q[k] - D[k - 1] * bend * np.tan(w / 2) + m * bend; u0 = u
            for t in range(4): a = w * t / 3; dd = D[k - 1] * np.cos(a) + m * np.sin(a); u = u0 * np.cos(a) + np.cross(ax, u0) * np.sin(a) + ax * (ax @ u0) * (1 - np.cos(a)); rows.append(ring(c - bend * (m * np.cos(a) - D[k - 1] * np.sin(a)), dd, u, p))
            continue
        rows.append(ring(Q[k] - D[k - 1] * cut, D[k - 1], u, p)); u = u * np.cos(w) + np.cross(ax, u) * np.sin(w) + ax * (ax @ u) * (1 - np.cos(w)); rows.append(ring(Q[k] + D[k] * cut, D[k], u, p))
    rows += [ring(Q[-1] - D[-1] * t, D[-1], u, r) for r, t in ((p, .29), (nut, .24))]; rows.append(wall(ring(Q[-1], D[-1], u, nut), D[-1], wb, 1)); rows = [q + q[:1] for q in rows]
    o, c = [], []
    for i, (A, B) in enumerate(zip(rows, rows[1:])): q = quads(A, B); o += q; c += [i < 2 or i > len(rows) - 4] * len(q)
    return out(np.array(o)), np.where(c, PAINT.index('bright'), PAINT.index('dark'))
cs = np.array([sx, sz]); RB = R * np.cos(np.radians(7.5)) + .006
for s in (-1, 1):
    f, r = np.array(TANKS[1]) * [s, 1], np.array(TANKS[3]) * [s, 1]
    q = np.radians(BOSS[1]); bc = f + (R + .010 + BOSS[0]) * np.array([s * np.cos(q), np.sin(q)])                # the boss on the front collar, upright beside it: a pipe along the collar's side finds no wall there
    add(f'front_{"LR"[s > 0]}', 'steel', lathe([(0, .50), (BOSS[0], .50), (BOSS[0], 1.0), (BOSS[0] - .05, 1.06), (0, 1.06)], 10, bc))
    port = lambda az, k: cs + k * np.array([s * np.cos(np.radians(az)), np.sin(np.radians(az))]); P3 = lambda q, y: [q[0], y, q[1]]
    add(f'front_{"LR"[s > 0]}', None, pipe([P3(port(42, sr), 2.95), P3(port(42, sr + .40), 2.95), P3(bc, 1.95), P3(bc, 1.068)], (*cs, sr), None))
    k = lambda x: r + x * np.array([s * np.cos(np.radians(105)), np.sin(np.radians(105))])
    add(f'back_{"LR"[s > 0]}', None, pipe([P3(port(-54, sr), 2.55), P3(port(-54, sr + .40), 2.55), P3(k(R + .50), .67), P3(k(R), .67)], (*cs, sr), (*r, R)))
for name, M in (('back_M', 'Dynamo_T3'),):
    m = np.array(machines.SPEC[M]['tanks'][2][:2]); port = lambda az, k: cs + k * np.array([np.cos(np.radians(az)), np.sin(np.radians(az))]); P3 = lambda q, y: [q[0], y, q[1]]; k = lambda x: m + x * np.array([np.cos(np.radians(72)), np.sin(np.radians(72))])
    add(name, None, pipe([P3(port(-38, sr), 2.95), P3(port(-38, sr + .40), 2.95), P3(k(R + .46), .67), P3(k(R), .67)], (*cs, sr), (*m, R)))
wall = lambda x: sz + np.sqrt((sr + .008) ** 2 - x * x)
def arm(yz):
    """a plate from the round wall (z = 0) to a flat back: four corners (y, z), lower wall, upper wall, upper end, lower end"""
    X = np.linspace(-.20, .20, 3); rows = [[np.array([x, y, z if z else wall(x)]) for x in X] for y, z in yz]
    sides = [[rows[0][k], rows[a][k], rows[b][k]] for k in (0, -1) for a, b in ((1, 2), (2, 3))]; sides = [t if k < 2 else t[::-1] for k, t in enumerate(sides)]
    return np.array(quads(rows[0], rows[3]) + quads(rows[3], rows[2]) + quads(rows[2], rows[1]) + sides)
add('arm', 'dark', arm(((2.50, 0), (3.06, 0), (4.36, 2.083), (3.90, 2.083)))); add('armlow', 'dark', arm(((2.60, 0), (2.90, 0), (3.22, 2.083 + machines.LOW[2]), (3.06, 2.083 + machines.LOW[2]))))
# ---------------------------------------------------------------- the other machines' own parts
add('cap', 'copper', lathe([(sr - .05, 3.612), (sr + .02, 3.612), (sr + .02, 3.66), (sr - .02, 3.685), (0, 3.685)], 20, (sx, sz)))                                # the turret turns on it
add('laser', 'dark', lathe([(sr - .05, 3.612), (.80, 3.64), (.80, 3.72), (.66, 3.78), (.66, 6.44), (.90, 6.50), (.90, 6.72), (.62, 6.72), (.46, 6.57), (0, 6.55)], 20, (sx, sz)))
for i, r in enumerate((.98, 1.01, .99, .97)): y = 4.12 + .59 * i; add('laser', 'bright', lathe([(.67, y), (r - .08, y), (r, y + .07), (r, y + .14), (r - .07, y + .20), (.67, y + .20)], 20, (sx, sz), close=True))
for s in (-1, 1): add('laser', 'dark', slab([(.905, 6.50), (1.15, 6.32), (1.34, 6.40), (1.96, 7.72), (1.70, 7.84), (1.14, 6.68), (.905, 6.71)], lambda p: np.array([s * p[0], p[1], sz - .24]), lambda p: np.array([s * p[0], p[1], sz + .24])))
# the wide vat's laser (orchestrator's list, approved by Daniele 2026-12-28): five thin coils with light in the gaps between them, two claws with bronze tips, a tall crystal floating between
LC = [4.10 + .53 * i for i in range(5)]; add('claser', 'dark', lathe([(sr - .05, 3.612), (.80, 3.64), (.80, 3.72), (.66, 3.78), (.66, 6.44), (.90, 6.50), (.90, 6.72), (.66, 6.76), (.46, 6.60), (0, 6.57)], 20, (sx, sz)))
for y in LC: add('claser', 'bright', lathe([(.67, y), (.93, y), (.99, y + .05), (.99, y + .11), (.93, y + .16), (.67, y + .16)], 24, (sx, sz), close=True))
CL = np.array([(.915, 6.60), (1.22, 6.66), (1.43, 6.93), (1.48, 7.28), (1.36, 7.66), (1.12, 7.94), (.84, 8.13), (.56, 8.22)]); CW = np.array([.10, .15, .16, .145, .125, .10, .075, .012])      # a claw's middle line and half its width
CN = np.gradient(CL, axis=0); CN = np.stack([CN[:, 1], -CN[:, 0]], 1) / np.linalg.norm(CN, axis=1)[:, None]; CN[0] = (0, -1); LSTRIP = []
def claw(s, i0, i1, w, z0, z1, a=0., b=0.):
    P = CL.copy(); P[i0] += (P[i0 + 1] - P[i0]) * a; P[i1] -= (P[i1] - P[i1 - 1]) * b; K = range(i0, i1 + 1); Q = [P[k] + CN[k] * w[k] for k in K] + [P[k] - CN[k] * w[k] for k in reversed(K)]
    th = lambda p: .12 + .88 * np.clip((p[0] - .56) / .40, 0, 1) if i1 == 7 else 1; return slab(Q, lambda p: np.array([s * p[0], p[1], sz + z0 * th(p)]), lambda p: np.array([s * p[0], p[1], sz + z1 * th(p)]))
for s in (-1, 1):
    add('claser', 'dark', claw(s, 0, 5, CW, -.17, .17, 0, .03)); add('claser', 'bright', claw(s, 5, 7, CW * 1.12, -.15, .15, .02)); add('claser', 'bright', rivet(np.array([s * CL[1][0], CL[1][1], sz + .17]), [0, 0, 1], .075, .04))
    LSTRIP.append(claw(s, 2, 4, np.full(8, .05), .176, .215))
to_vat = lambda T: (T - [sx, 0, sz]) * [1.3, 1, 1.3] + [0, -.65, -1.02]        # where machines.py puts the tower
LGLOW = [to_vat(lathe([(.70, a + .175), (.90, a + .20), (.90, a + .50), (.70, a + .515)], 24, (sx, sz))) for a in LC[:4]]
ga = np.radians(np.arange(7) * 60 + 30); gr_ = lambda r, y: [np.array([r * np.cos(a), y, -1.02 + r * np.sin(a)]) for a in ga]
LGEM = np.array([t for A, B in ((gr_(.0001, 5.98), gr_(.60, 6.50)), (gr_(.60, 6.50), gr_(.67, 6.84)), (gr_(.67, 6.84), gr_(.0001, 7.76))) for t in quads(A, B)])
# the juicer and the laser's foot: one very large vat, open on top
JN = 36; half = np.cos(np.pi / JN); NEON_DRUM = {}
def drum(name, M, wings):
    """a: how much wider than the juicer, d: how much higher its rim (the glass is as much longer)"""
    K = machines.DRUMS[M]; b = K.get('slim', 0); (jx, jz), a, d = K['at'], K['wider'], K['higher']; c = (jx, jz); at = np.array([jx, 0, jz]); r = 2.55 + a; P = lambda *q: [(x + a, y + (d if y > 3 else 0)) for x, y in q]; up = np.array([0, d, 0])
    add(name, 'steel', lathe(P((2.78, 0), (2.78, .12), (2.62, .19), (2.62, .86), (2.46, .96), (2.33, .96)), JN, c))
    add(name, 'steel', lathe(P((2.33, 4.55), (2.42, 4.53), (2.55, 4.62), (2.55, 5.00), (2.40, 5.006)), JN, c)); engine = 'engine' in K
    if not engine:
        add(name, 'dark', lathe(P((2.33, 4.552), (2.215 + b, 4.60), (2.215 + b, 5.0)), JN, c)[:, ::-1])
        add(name, 'copper', lathe(P((2.44, 5.012), (2.56, 5.03), (2.54, 5.17), (2.42, 5.30), (2.29 + b / 2, 5.30), (2.205 - .04 * a + b, 5.16), (2.205 - .04 * a + b, 4.90)), 48, c))
    else:                                                                     # an engine's intake: a thick round lip, a dark wall down past the fan
        q = np.radians(np.linspace(0, 180, 10)); lip = [(2.97, 3.862), (3.09, 3.885)] + [(2.835 + .255 * np.cos(x), 3.885 + .262 * np.sin(x)) for x in q[1:-1]] + [(2.58, 3.885), (2.585, 3.862)]
        add(name, 'copper', out(lathe(lip, 56, c, close=True))); add(name, 'dark', out(lathe([(2.62, 2.92), (2.80, 2.92), (2.80, 3.852), (2.62, 3.852)], 56, c, close=True)))
    for x in (62, 118, 28, 152, 208, 332): x = np.radians(np.floor(x / 10) * 10 + 5); add(name, 'bright', rivet(at + up + pol(r * half, x, 4.81), pol(1, x, 0), .085, .055))
    for s in (0, np.pi):                                                      # clamps over the rim, as on every lid
        ex = pol(1, s, 0); tz = np.array([0, 0, 1.]); C = P((2.575, 4.56), (2.71, 4.68), (2.71, 5.30), (2.63, 5.40), (2.33, 5.40), (2.33, 5.315), (2.575, 5.315))
        add(name, 'dark', slab(C, lambda p: at + ex * p[0] + [0, p[1], 0] - tz * .24, lambda p: at + ex * p[0] + [0, p[1], 0] + tz * .24)); add(name, 'bright', rivet(at + up + ex * (2.49 + a) + [0, 5.40, 0], [0, 1, 0], .12, .06, .004))
    for s in (np.pi, 0.):
        for (r0, r1, fwd, bwd), top, y0 in zip([(2.66, 2.80, 47, 26), (2.86, 3.00, 40, 19), (3.06, 3.19, 33, 12)], wings, (.46, .30, .16)): T, col = fin(r0 + a, r1 + a, top, fwd, bwd, y0, s); add(name, None, (T + at, col))
    f = jz + r * half + .012; lo, hi = K['strap']; e = K['crown']                # the strap that carries the crown, on the collar's front; a plain bracket up to the fan's back, no plugs (no tubes here; Daniele 2026-12-28)
    add(name, 'dark', slab([(f, lo), (f + .067, lo), (f + .067, hi), (f, hi)], lambda p: np.array([-.24, p[1], p[0]]), lambda p: np.array([.24, p[1], p[0]])))
    back = min((p['T'][..., 1] + p['T'][..., 2]).min() for p in parts if p['g'] == 'crown') + e[1] + e[2] - .02; y = 4.02 + e[1]; g = f + .079      # (the fan leans at 45 degrees)
    add(name, 'dark', slab(([(g, K['arm']), (g + .11, K['arm']), (g + .11, y + .06)] if K['arm'] < y - .1 else [(g, y)]) + [(back - y, y)] + ([(back - y - .22, y + .22), (g, y + .18)] if K['arm'] < y - .1 else [(back - y - .40, y + .40), (g, y + .40)]), lambda p: np.array([-.12, p[1], p[0]]), lambda p: np.array([.12, p[1], p[0]])))
    for x in (-.13, .13): add(name, 'bright', rivet(np.array([x, hi - .27, f + .067]), [0, 0, 1], .05, .035))
    def band(y0, y1, mid, w, r, n=5):
        x = np.radians(np.linspace(mid - w, mid + w, n)); rows = [[at + pol(q, v, y) for v in x] for q, y in ((r + .008, y0), (r + .06, y0 + .02), (r + .06, y1 - .02), (r + .008, y1))]; T = np.array([t for A, B in zip(rows, rows[1:]) for t in quads(A, B)]); q = T.mean(1) - at; return T if (fnormal(T)[:, [0, 2]] * q[:, [0, 2]]).sum() > 0 else T[:, ::-1]
    NEON_DRUM[M] = np.concatenate([band(4.72 + d, 4.92 + d, m, 15, r) for m in (45, 135)] + [band(.30, .52, m, 12, 2.62 + a) for m in (60, 120)])
drum('drum', 'Dynamo_Juicer', (2.97, 2.38, 1.78)); drum('basin', 'Dynamo_Laser_Vat', (2.24, 1.80, 1.36))
NEON_DRUM['Dynamo_Laser_Vat'] = np.concatenate([NEON_DRUM['Dynamo_Laser_Vat']] + [to_vat(q) for q in LSTRIP])
add('mast', 'steel', lathe([(1.40, .65), (1.40, 3.42), (1.33, 3.52), (1.08, 3.535), (.70, 3.60)], 24, (sx, sz)))
for a in range(6):                                                            # its foot stands out of the goo, braced up to the first coil
    x = np.radians(30 + 60 * a); ex = pol(1, x, 0); tz = np.array([-ex[2], 0, ex[0]]); m = np.array([sx, 0, sz]); add('mast', 'dark', slab([(1.315, 3.545), (1.315, 3.66), (1.22, 4.05), (.90, 4.05), (.90, 3.80), (1.08, 3.74), (1.08, 3.555)], lambda p: m + ex * p[0] + [0, p[1], 0] - tz * .13, lambda p: m + ex * p[0] + [0, p[1], 0] + tz * .13))                                                          # what the laser's tower stands on, down through the goo
from PIL import Image; FP = np.asarray(Image.open(f'{G0}/assets/family/family_paint.png').convert('RGB')).astype(float)
def today(set_, file, node, pick=lambda n, lo, hi: True, off=0):
    """a part of today's machine in the new paint: what was copper becomes bronze, the rest dark steel"""
    mo = Model(f'{G0}/assets/family/{file}.glb'); T = mo.nodes[node]['tri']; nd = next(x for x in mo.json['nodes'] if x['name'] == node); b = open(mo.path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; at = mo.json['meshes'][nd['mesh']]['primitives'][0]; I = acc(mo.json, b[28 + n:], at['indices']).ravel().astype(int); uv = acc(mo.json, b[28 + n:], at['attributes']['TEXCOORD_0']).astype(float)[I].reshape(-1, 3, 2); S = shells(T)
    for i in range(S.max() + 1):
        k = S == i; q = T[k].reshape(-1, 3)
        if not pick(k.sum(), q.min(0), q.max(0)): continue
        w = [np.array([i + .33, j + .33, 7 - i - j + .34]) / 8. for i in range(8) for j in range(8 - i)]; c = np.array([FP[tuple((np.einsum('c,tcx->tx', a, uv[k])[:, ::-1] * FP.shape[0]).astype(int).clip(0, FP.shape[0] - 1).T)] for a in w]); warm = ((c[..., 0] - c[..., 2]) / np.maximum(c[..., 0], 8) > .28).mean(0) > .3      # (the rims' painted bolts do not make them steel)
        add(set_, None, (T[k], np.where(warm, PAINT.index('copper'), PAINT.index('dark'))), old=uv[k])
for t in (1, 2, 3): today(f'yaw{t}', f'Rocket_T{t}', 'turret_yaw'); today(f'rack{t}', f'Rocket_T{t}', 'rack')
# the juicer's jet engine (Daniele 2026-12-28: "resembles a jet engine"): one twisted, swept blade per version (machines.py stands it round the hub), the pointed spinner with its light spiral, a still ring of guide blades below
JC = np.array([0, 0, -1.02]); FANS = {'fanA': dict(n=16, pitch=(60, 31), cover=(1.0, .84), sweep=15, th=(.06, .03), edge=.13), 'fanB': dict(n=9, pitch=(50, 22), cover=(.92, .80), sweep=22, th=(.08, .04), edge=.10)}; FY, FR = 3.46, (.675, 2.54)
def blade(n, pitch, cover, sweep, th, edge, y=FY, R=FR, rows=8, camber=.07):
    S = np.array([-.5, -.25, .05, .5 - edge, .5]); up, lo = [], []                 # along the chord, back edge to front edge; the front edge stands up and leads the turn
    for q in np.linspace(0, 1, rows):
        r = R[0] + (R[1] - R[0]) * q; p = np.radians(pitch[0] + (pitch[1] - pitch[0]) * q ** .8); c = 2 * np.pi * r / n * (cover[0] + (cover[1] - cover[0]) * q) / np.cos(p); t = th[0] + (th[1] - th[0]) * q; m = np.radians(sweep) * q ** 1.7
        for row, k in ((up, 1), (lo, -1)):
            row.append([])
            for s in S:
                h = camber * c * (1 - 4 * s * s) + k * t / 2 * (.25 + .75 * (1 - 4 * s * s)); x = s * c * np.cos(p) - h * np.sin(p); row[-1].append(pol(r, m - x / r, y + s * c * np.sin(p) + h * np.cos(p)) + JC)
    T, col = [], []; D_, E_ = PAINT.index('steel'), PAINT.index('bright')
    for i in range(rows - 1):
        for j in range(4):
            for row, f in ((up, False), (lo, True)): q = quads([row[i][j], row[i][j + 1]], [row[i + 1][j], row[i + 1][j + 1]], f); T += q; col += [E_ if j == 3 else D_] * len(q)
        for j, f in ((0, True), (4, False)): q = quads([up[i][j], lo[i][j]], [up[i + 1][j], lo[i + 1][j]], f); T += q; col += [E_ if j else D_] * len(q)
    for i, f in ((0, True), (rows - 1, False)): q = quads(up[i], lo[i], f); T += q; col += [D_] * len(q)
    T = np.array(T); return (T if volume(T - T.reshape(-1, 3).mean(0)) > 0 else T[:, ::-1]), np.array(col)
for f, K in FANS.items(): T, col = blade(**K); add(f, 'steel', T); parts[-1]['mv'][col != PAINT.index('steel')] = (0, 20)      # 20 = the worn bronze front edge, coloured by the shader: a sharp line at any size
cone = [(.66, 3.12), (.66, 3.70), (.645, 3.80), (.60, 3.91), (.52, 4.03), (.41, 4.15), (.28, 4.26), (.14, 4.345), (.05, 4.385), (0, 4.395)]      # a pointed cone, a quarter of the opening
add('spin', 'dark', out(lathe([(0, 3.12)] + cone, 28, JC[[0, 2]])))
def on_cone(l):                                                                 # a spot on the cone, l metres down from its tip
    P = cone[::-1]
    for (r0, y0), (r1, y1) in zip(P, P[1:]):
        k = np.hypot(r1 - r0, y1 - y0)
        if l <= k: return np.array([r0 + (r1 - r0) * l / k, y0 + (y1 - y0) * l / k]), np.array([y0 - y1, r1 - r0]) / k
        l -= k
rows = []
for q in np.linspace(0, 1, 30):                                                 # the spiral: 1.2 turns, a light band that grows as it runs down
    w = .035 + .05 * min(1, q * 2) * min(1, (1 - q) * 6 + .3); rows.append([on_cone(.14 + .66 * q + k * w)[0] + .011 * on_cone(.14 + .66 * q + k * w)[1] for k in (-1, 1)]); rows[-1] = [pol(r, -q * 2.4 * np.pi, y) + JC for r, y in rows[-1]]
T = np.array([t for A, B in zip(rows, rows[1:]) for t in quads(A, B)]); add('spin', 'ivory', T if ((fnormal(T) * [0, 1, 0]).sum() > 0) else T[:, ::-1])
add('stator', 'dark', out(lathe([(0, 2.90), (.58, 2.90), (.58, 3.08), (0, 3.08)], 20, JC[[0, 2]])))
for k in range(11):
    x = 2 * np.pi * (k + .5) / 11; e = pol(1, x, 0); tz = np.array([-e[2], 0, e[0]]); add('stator', 'dark', out(slab([(-.09, 2.92), (-.05, 2.90), (.11, 3.03), (.07, 3.05)], lambda p: JC + e * .60 + tz * p[0] + [0, p[1], 0], lambda p: JC + e * 2.60 + tz * p[0] + [0, p[1], 0])))
# the big launcher with six barrels, two wide and three high (Daniele 2026-12-28): the block of four is cut between its rows and a third row stands between the halves.
# The lower row stays at the pivot, the rest moves up the block (its own -z), away from the tanks and the number
CELL, ROW = .88, -.1816                                                       # half a barrel's cell; the plane between the two rows, in the block's own space
def cut(T, U, at, side):
    """the part of the triangles on one side of the plane z = at, with their place on the sheet"""
    o, w = [], []
    for t, u in zip(T, U):
        P = []
        for i in range(3):
            a, b, p, q = t[i], t[(i + 1) % 3], u[i], u[(i + 1) % 3]; da, db = side * (a[2] - at), side * (b[2] - at)
            if da >= -1e-7: P.append((a, p))
            if (da > 1e-7 and db < -1e-7) or (da < -1e-7 and db > 1e-7): k = da / (da - db); P.append((a + k * (b - a), p + k * (q - p)))
        for i in range(1, len(P) - 1):
            f = [P[0], P[i], P[i + 1]]; v = np.array([x[0] for x in f])
            if np.linalg.norm(np.cross(v[1] - v[0], v[2] - v[0])) > 1e-9: o.append(v); w.append([x[1] for x in f])
    return np.array(o), np.array(w)
RW = Model(f'{G0}/assets/family/Rocket_T3.glb').nodes['rack']['world']; RO, RR = RW[:3, 3], RW[:3, :3]
q = [p for p in parts if p['g'] == 'rack3']; T, U, C = (np.concatenate([p[k] for p in q]) for k in ('T', 'old', 'p')); T = (T - RO) @ RR; six = []
for c in np.unique(C):
    k = C == c; low, top = cut(T[k], U[k], ROW, 1), cut(T[k], U[k], ROW, -1); M_ = cut(*top, ROW - CELL, 1); m = M_[0].copy(); m[..., 2] = 2 * (ROW - CELL) - m[..., 2]
    six += [(*low, c), (*M_, c), (m[:, ::-1], M_[1][:, ::-1], c), (top[0] - [0, 0, 2 * CELL], top[1], c)]
add('rack4', None, (np.concatenate([a for a, _, _ in six]) @ RR.T + RO, np.concatenate([np.full(len(a), c) for a, _, c in six])), old=np.concatenate([b for _, b, _ in six]))
# ---------------------------------------------------------------- the goo cannon (Daniele 2026-12-28, "more love, futuristic, ooze"): turntable, two stepped cheeks, a sack of ooze in bronze ribs that tilts,
# a barrel that slides back in it: goo between coils, and three claws round the ball of goo it throws next. It looks along +x
def bow(P, a0, a1, n):
    """a flat outline (r, y) swept from one angle to another round the upright, closed at both ends"""
    an = np.radians(np.linspace(a0, a1, n + 1)); R = [[pol(r, a, y) for a in an] for r, y in P]; o = [t for A, B in zip(R, R[1:] + R[:1]) for t in quads(A, B)]
    for j, w in ((0, -1), (-1, 1)): o += [[R[a][j], R[b][j], R[c][j]][::w] for a, b, c in ears(P)]
    o = np.array(o); return o if volume(o - o.reshape(-1, 3).mean(0)) > 0 else o[:, ::-1]
AX, AU = np.array([np.cos(machines.TILT), np.sin(machines.TILT), 0]), np.array([np.sin(machines.TILT), -np.cos(machines.TILT), 0]); EZ = np.array([0, 0, 1.]); Y1 = np.array([0, 1., 0]); CGOO = {}
for t, C in machines.CANNON.items():
    r, M, PY = C['r'], C['muzzle'], C['pivot']; J, B = r + .16, r + .71; g1, g2, g3 = f'cyaw{t}', f'chead{t}', f'cbarrel{t}'; at = np.array([0, PY, sz]); al = lambda T: turn(T, AU, AX, EZ, at); c0 = (0, sz)
    add(g1, 'steel', lathe([(.80, 3.73), (.80, 3.98), (.92, 4.12), (B - .22, 4.22), (B - .14, 4.24), (B - .14, 4.33), (B, 4.35), (B, 4.60), (B - .06, 4.66), (B - .46, 4.66), (B - .50, 4.62), (0, 4.62)], 32, c0)); add(g1, 'copper', lathe([(B + .01, 4.36), (B + .09, 4.38), (B + .09, 4.47), (B + .01, 4.49)], 32, c0))
    o0 = np.array([0, 0, sz]); lamp = []
    for x in range(0, 360, 15): add(g1, 'bright', bow([(B + .012, 4.505), (B + .10, 4.505), (B + .08, 4.60), (B + .012, 4.62)], x - 3.6, x + 3.6, 1) + o0)      # the turning mount's teeth
    for x in (0, 180):                                                        # raised armour before and behind, a light along it
        add(g1, 'steel', bow([(B - .42, 4.672), (B - .03, 4.672), (B - .03, 4.77), (B - .15, 4.90), (B - .32, 4.90), (B - .42, 4.80)], x - 44, x + 44, 8) + o0)
        for k in (-34, 0, 34): k = np.radians(x + k); add(g1, 'bright', rivet(o0 + pol(B - .235, k, 4.90), [0, 1, 0], .055, .04))
        for k in (-17, 17): lamp.append(bow([(B - .022, 4.792), (B - .118, 4.896), (B - .098, 4.914), (B - .002, 4.81)], x + k - 12, x + k + 12, 4) + o0)
    for s in (-1, 1):
        zc = lambda k: (lambda p: np.array([p[0], p[1], sz + s * k])); a = np.radians(np.arange(0, 181, 30)); add(g1, 'dark', slab([(-.78, 4.692), (.78, 4.692), (.74, 4.95)] + [(.48 * np.cos(x), PY + .48 * np.sin(x)) for x in a] + [(-.74, 4.95)], zc(J + .10), zc(J + .36)))
        for k, (w, h) in enumerate(((.62, .40), (.45, .52), (.28, .64))): add(g1, ('aged', 'copper', 'bright')[k], slab([(-w, 4.76), (w, 4.76), (w * .86, PY - h - .10), (w * .55, PY - h), (-w * .55, PY - h), (-w * .86, PY - h - .10)], zc(J + .372 + .082 * k), zc(J + .442 + .082 * k)))
        stub = lambda q: turn(q, np.array([1., 0, 0]), np.array([0, 0, 1. * s]), np.array([0, 1., 0]), np.array([0, PY, sz])); add(g1, 'bright', out(stub(lathe([(0, J + .372), (.31, J + .372), (.31, J + .44), (.22, J + .50), (0, J + .50)], 12)))); add(g2, 'bright', out(stub(lathe([(0, J + .012), (.26, J + .012), (.26, J + .09), (0, J + .09)], 10))))
    # the part that tilts
    add(g2, 'steel', al(lathe([(J - .06, -.29), (J, -.29), (J, .58), (J - .06, .58)], N)))
    add(g2, 'copper', al(lathe([(J - .06, .592), (J + .07, .592), (J + .09, .64), (J + .09, .76), (J + .04, .84), (r + .035, .84), (r + .035, .40)], N)))
    for x in range(0, 360, 45): x = np.radians(x + 7.5); add(g2, 'bright', al(rivet(pol((J + .09) * np.cos(np.radians(7.5)), x, .70), pol(1, x, 0), .06, .045)))
    for x in (0, 148, 212):                                                   # armour plates round the breech, vents in the upper two
        w = 26 if x else 46; add(g2, 'steel', al(bow([(J + .008, -.24), (J + .045, -.22), (J + .075, -.15), (J + .075, .42), (J + .045, .50), (J + .008, .52)], x - w, x + w, 4 if x else 8)))
        for y in ((-.07, .11, .29) if x else ()): add(g2, 'copper', al(bow([(J + .083, y - .045), (J + .125, y - .03), (J + .125, y + .02), (J + .083, y + .045)], x - 15, x + 15, 3)))
    arc = lambda a, b, l: [(a * np.cos(np.radians(q)), -.305 - b * np.sin(np.radians(q))) for q in l]
    for x in (0, 45, 135, 180, 225, 315):                                     # ribs over the sack
        x = np.radians(x); ex, tz = pol(1, x, 0), pol(1, x + np.pi / 2, 0); add(g2, 'copper', al(slab(arc(J + .03, J - .32, (0, 16, 32, 48, 64)) + arc(J - .055, J - .395, (64, 48, 32, 16, 0)), lambda p: ex * p[0] + Y1 * p[1] - tz * .085, lambda p: ex * p[0] + Y1 * p[1] + tz * .085)))
    add(g2, 'bright', al(lathe([(0, -J), (.20, -J), (.31, -J + .06), (.27, -J + .085), (0, -J + .085)], 16)))
    # the part that slides back
    add(g3, 'steel', al(lathe([(0, .20), (r, .20), (r, 1.10), (r - .17, 1.10)], N)))
    for y in np.linspace(1.66, M - .80 + .02 - C['gap'], C['coils']): add(g3, 'copper', al(lathe([(r - .11, y - .08), (r + .05, y - .08), (r + .12, y - .04), (r + .12, y + .04), (r + .05, y + .08), (r - .11, y + .08)], N, close=True)))
    add(g3, 'copper', al(lathe([(r - .16, M - .80), (r + .04, M - .80), (r + .11, M - .74), (r + .11, M - .62), (r + .02, M - .54), (r - .10, M - .54), (r - .16, M - .60)], 32, close=True)))
    strips = []
    for x in (0, 120, 240):                                                   # the claws: rails along the chamber, closing round the ball
        x = np.radians(x); ex, tz = pol(1, x, 0), pol(1, x + np.pi / 2, 0); put_ = lambda w: (lambda p: ex * p[0] + Y1 * p[1] + tz * w)
        add(g3, 'dark', al(slab([(r + .13, 1.38), (r + .30, 1.50), (r + .32, M - .50), (r + .14, M - .14), (r * .62, M + .05), (r * .57, M - .05), (r + .0, M - .30), (r + .13, M - .56)], put_(-.13), put_(.13))))
        if x: strips.append(slab([(r + .312, 1.62), (r + .345, 1.66), (r + .36, M - .64), (r + .328, M - .60)], put_(-.055), put_(.055)))
    q = .60 * r; e = np.radians(np.linspace(-90, 90, 9)); CGOO[t] = dict(chamber=lathe([(r - .13, 1.08), (r - .13, M - .66), (0, M - .66)], N), ball=lathe([(q * np.cos(x) * (abs(x) < 1.57), M - .42 + q * np.sin(x)) for x in e], 24),
        sack=al(lathe([(p[0] * (k < 6), p[1]) for k, p in enumerate(arc(J - .07, J - .42, (0, 15, 30, 45, 60, 75, 90)))][::-1], N)), light=np.concatenate(strips), lamp=np.concatenate(lamp), low=1.08, high=M - .66, r=r - .13)
SETS = list(dict.fromkeys(p['g'] for p in parts)); ZONES = [('tank', 'collar', 'rim', 'iris'), ('silo', 'gauge', 'arm', 'front_L', 'front_R', 'back_L', 'back_R'), ('screen', 'crown', 'socket')]; ZONES += [(g,) for g in SETS if not any(g in z for z in ZONES)]; zone = {g: i for i, z in enumerate(ZONES) for g in z}      # a zone is baked in one place
cat = lambda f: np.concatenate([f(p) for p in parts])
np.savez(f'{W}/shape.npz', sets=np.array(SETS), hinge=HINGE[0], T=cat(lambda p: p['T']), paint=cat(lambda p: p['p']), group=cat(lambda p: np.full(len(p['T']), SETS.index(p['g']))), zone=cat(lambda p: np.full(len(p['T']), zone[p['g']])), part=np.concatenate([np.full(len(p['T']), i) for i, p in enumerate(parts)]), move=cat(lambda p: p['mv']), old=cat(lambda p: p['old']), neon_top=NEON_TOP, neon_low=NEON_LOW, lglow=np.concatenate(LGLOW), lgem=LGEM, **{'neon_' + k: v for k, v in NEON_DRUM.items()}, **{f'c{k}{t}': v for t, g in CGOO.items() for k, v in g.items()})
if __name__ == '__main__':
    from paint import corner_normals; np.save(f'{W}/normals.npy', np.concatenate([corner_normals(p['T'], 178) if p['p'][0] == PAINT.index('blade') else corner_normals(p['T'], 38) for p in parts])); d = np.load(f'{W}/shape.npz')
    print('SHAPE', sum(len(p['T']) for p in parts), 'triangles in the library;', {M[7:]: sum(len(a[1]) for a in machines.assemble(d, M)) for M in machines.SPEC})
    for i, p in enumerate(parts):
        e = open_edges(p['T'])
        if p['g'] not in ('screen', 'crown') and e[1] + e[2]: print('  part', i, p['g'], PAINT[p['p'][0]], len(p['T']), 'edges', e)
