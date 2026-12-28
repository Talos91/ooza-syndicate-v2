"""resize.py: Daniele's sizes and places (2026-12-26), applied to our copy while it is built; Astra's files are only read. A tank is always a whole tank of one of Astra's machines, moved.
Vat T2 and T3: every tank = T1's tank (Daniele 2026-12-28). Vat T4: back = T1's, front = T3's front tanks, the middle vat 15 % thicker and taller. Rocket T3: all four = rocket T2's.
Laser: the tower 10 % taller, a cut diamond on top (gem())."""
import numpy as np; from famlib import *; import classes
SRC = dict(T1=('Vat_T1', 2.18, -.865), T3=('Vat_T3', 2.383, -.59), R2=('Rocket_T2', 2.522, -1.19))          # machine, middle of its right tank
PLAN = dict(Vat_T3=[('T1', 2.18, 1.14), ('T1', 1.32, -.99)], Vat_T4=[('T3', 2.74, 1.58), ('T1', 2.30, -1.66)], Rocket_T3=[('R2', 2.88, 1.05), ('R2', 2.66, -1.66)])   # pairs, in the order of the mouths
# Vat T3, Daniele 2026-12-28 ("the central silo is much more apart from the vats than T2 and T1"): its four tanks stand round the silo nearly as closely as on T1 and T2 (before: 1.03 m clear at the front, 1.41 at the back); "make all vat of T3 the taller type": all four are T1's
TURN = {}                                                                      # degrees a pair of tanks is turned on its own axis
MID = (0, -1.49, 5.92, 1.15, 0, .42, 6.55)                                   # T4's middle vat: old x, z, ring bottom; growth; new x, z, ring bottom
# Daniele 2026-12-26: every base stands inside the platform's inner circle (4.37 m) and off the floor portals. Vat T4 after his drawing daniele-T4-FINAL-drawing.png: the whole machine forward,
# the back tanks out. daniele-MASTER-LAYOUT.png: ONE screen place on all nine machines, the rest of the circle is the structure's
SCREEN = 1.50; LEG = (.30, 3.90)                                               # the screen's place: so much further forward than in Astra's files; its two feet: x inward, front edge z (inside the circle, under the leaning screen)
OUT = dict(Rocket_T2=.26)                                                      # tanks further out, from under the launcher
PLATE = dict(Vat_T4=(3.2, -2.30, 2.45))   # PLATE = base plate: half width, back, front
JUICE = (3.423, -2.55, -1.017, 2.80, -1.61, 1.64)                              # juicer: its right tank's old x, z, the bowl's old z, the tank's new x, z (no longer on the back portals), how far the bowl goes forward
LINK = (.96, .96)                                                              # vat T3: how far from the middle of the front and the back tank their link starts
LOW = dict(Rocket_T3=.05)                                                      # a thinner base plate: the feet reach down to it
SILO = -.845                                                                   # vat T1 and T2 get T3's centre silo, collar, coupling and side pipes, standing where T3's stand (Daniele 2026-12-26)
BACK = -.46                                                                    # vat T2's back hose goes with the silo
REAR = -2.776                                                                  # vat T2's back tank, z before ahead(): one of T1's tanks (Daniele 2026-12-28: "T2 has the back vat different from the others")
STAND, GEM_Y, GEM_H = 1.10, 6.60, 2.60                                         # laser: the tower's stretch, the gem's lowest point and height
# Daniele 2026-12-26, two drawings: the corner tanks go inward, the room behind is used. The limits: the floor portals' middle is (3.44, 3.44) m, radius .74, no foot stands on one
# (tests/portal_sight.gd); a front tank stays behind the screen's back; no tank cuts another (tests: ooze-wt/family-work/fix/opt.py searched the places, cut.py checks the built models).
NODES = ('vat_glass', 'vat_goo', 'vat_neon')
def kind(M, node, T): q = T.reshape(-1, 3); return classes.rule(dict(lo=q.min(0), hi=q.max(0), M=M, node=node, T=T))
def mid(T): q = T.reshape(-1, 3); return (q.min(0) + q.max(0)) / 2
def tanky(M, node, T): return node in NODES or (node == 'body' and kind(M, node, T) in ('foot', 'ring', 'rib'))
def middle(T): c = mid(T); return np.hypot(c[0], c[2] + 1.49) < 1.6 and abs(c[0]) < 1.3
def grow(p):
    x0, z0, h0, g, x1, z1, h1 = MID; y = p[..., 1]; o = p.copy(); o[..., 0] = x1 + (p[..., 0] - x0) * g; o[..., 2] = z1 + (p[..., 2] - z0) * g
    o[..., 1] = np.where(y >= h0 - .001, h1 + (y - h0) * g, np.where(y <= .39, y, .39 + (y - .39) * (h1 - .39) / (h0 - .39))); return o
def of(src, s, T): M, x, z = SRC[src]; c = mid(T); return np.hypot(c[0] - s * x, c[2] - z) < 1.15
def spin(M, src, s, V): a = np.radians(s * TURN.get((M, src), 0)); c, n = np.cos(a), np.sin(a); o = V.copy(); o[..., 0] = c * V[..., 0] - n * V[..., 2]; o[..., 2] = n * V[..., 0] + c * V[..., 2]; return o
def put(M, src, s, x, z, T):
    if (M, src) in TURN: c = np.array([s * SRC[src][1], 0, SRC[src][2]]); T = spin(M, src, s, T - c) + c
    T = T + np.array([s * (x - SRC[src][1]), 0, z - SRC[src][2]])
    if M in LOW: T[..., 1] = np.where(T[..., 1] < .12, LOW[M], T[..., 1])
    return T
def ramp(v, a, b): return np.clip((v - a) / (b - a), 0, 1)
def bend(T, D, a=0., b=1.):
    """a hose (rings of seven to nine corners, a flat cap at both ends): every ring moves as a whole, from nothing at the end nearest the machine's middle axis to D at its other end; a, b = the share of its length on which it bends"""
    q, F = np.unique(T.reshape(-1, 3).round(4), axis=0, return_inverse=True); F = F.reshape(-1, 3); near = [set() for _ in q]
    for f in F: [near[i].update(f) for i in f]
    def rings(first):
        R = [set(first)]; seen = set(first)
        while len(seen) < len(q):
            nx = set().union(*[near[i] for i in R[-1]]) - seen
            if len(nx) != len(first): return None
            R.append(nx); seen |= nx
        return R
    N = fnormal(q[F]); caps = {tuple(sorted(set(F[(N @ m > w) & (np.abs((q[F] - q[f[0]]) @ m).max(1) < .002)].ravel()))) for m, f in zip(N, F) for w in (.999, .9999)}; ends = [r for r in (rings(c) for c in caps if len(c) in (7, 8, 9)) if r]; assert ends, 'no end cap'
    R = min(ends, key=lambda r: abs(q[list(r[0]), 0].mean()))
    c = np.array([q[list(r)].mean(0) for r in R]); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); k = ramp(l / l[-1], a, b); k = k * k * (3 - 2 * k); o = q.copy()
    for r, w in zip(R, k): o[list(r)] += np.array(D) * w
    return o[F]
def t3_hose(T, n, s, fx, fz, bx, bz):
    """vat T3: the hoses to the four tanks and the links between them, in Astra's places before ahead(); the front hose fitted to T1's tank as in silo(), back tank from Astra's smaller one at (1.675, -2.51)"""
    V = T * [s, 1, 1]
    if n == 136: V = bend(V, (fx - 2.18 - .24, 0, fz + .865 - .12))
    elif n == 220: V = bend(V, (bx - 1.675 - .13, .30, bz + 2.51 + .09), .25, 1)
    elif n == 28:                                                               # the link: from glass to glass, along the line between the two tanks
        lo, hi = V.reshape(-1, 3).min(0), V.reshape(-1, 3).max(0); d = np.array([bx - fx, bz - fz]); l = np.hypot(*d); d /= l; t = LINK[0] + (hi[2] - V[..., 2]) / (hi[2] - lo[2]) * (l - LINK[1] - LINK[0]); w = V[..., 0] - (lo[0] + hi[0]) / 2
        V = np.stack([fx + d[0] * t - d[1] * w, V[..., 1], fz + d[1] * t + d[0] * w], -1)
    return V * [s, 1, 1]
def other(M, T):
    """hoses, links and the laser's tower"""
    n = len(T); s = np.sign(mid(T)[0]) or 1; o = T.copy(); x = np.abs(T[..., 0]); y, z = T[..., 1], T[..., 2]
    if M == 'Laser':
        q = T.reshape(-1, 3)
        if n == 1556 or q[:, 1].min() > 5: o[..., 1] = .11 + (y - .11) * STAND
        return o
    if kind(M, 'body', T) != 'rubber' or (n == 28 and abs(mid(T)[0]) < 1): return T
    (fx, fz), (bx, bz) = [(q[1], q[2] - SCREEN) for q in PLAN[M]] if M in ('Vat_T3', 'Rocket_T3') else ((0, 0), (0, 0))   # ahead() adds SCREEN
    if M == 'Vat_T3': return t3_hose(T, n, s, fx, fz, bx, bz)
    if M == 'Vat_T4' and n == 136: k = ramp(x, .61, 1.76); x = x + (PLAN[M][0][1] - 2.65) * k; o[..., 2] = z + SCREEN * (1 - k) + (PLAN[M][0][2] + .38) * k
    if M == 'Rocket_T3' and n == 94: k = ramp(x, .61, 1.94); x = x + (fx - 2.76) * k; o[..., 2] = z + (fz + .54) * k
    o[..., 0] = s * x; return o
def ahead(M, T, k):
    """the screen, its frame, feet, link and emblem forward"""
    a = SCREEN; c = mid(T); o = T.copy()
    if k == 'plate' and M in PLATE:
        w, z0, z1 = PLATE[M]; q = T.reshape(-1, 3); lo, hi = q.min(0), q.max(0); o[..., 0] = T[..., 0] * w / hi[0]; o[..., 2] = z0 + (T[..., 2] - lo[2]) / (hi[2] - lo[2]) * (z1 - z0); return o
    if len(T) in (60, 28) and abs(c[0]) > 1 and c[2] > 2.5 and T[..., 1].min() < .7:
        dx, zf = LEG; o[..., 0] -= np.sign(c[0]) * dx; o[..., 2] += zf - 3.29
        if len(T) == 28: t = T[..., 1].max(); new = t + (a - (zf - 3.29)); o[..., 1] = .63 + (T[..., 1] - .63) * (new - .63) / (t - .63)
        return o
    if M == 'Vat_T4':                                                           # its vat, tanks and hoses have places of their own (PLAN, MID)
        if k in ('frame', 'coupling', 'emblem') or c[2] > .6 and k != 'rubber': o[..., 2] += a
        return o
    o[..., 2] += a
    if M in OUT and k in ('foot', 'rib', 'ring', 'plate', 'rubber') and abs(c[0]) > .3: x = np.abs(T[..., 0]); o[..., 0] = np.sign(c[0]) * (x + OUT[M] * (ramp(x, .96, 1.3) if k == 'rubber' or len(T) == 28 else 1))
    return o
def juice(T):
    """juicer: bowl and screen forward, the tanks swung in round the bowl, their pipes and floor links with them"""
    c = mid(T); n = len(T); s = np.sign(c[0]) or 1; x0, z0, b0, x1, z1, a = JUICE; b1 = b0 + a; o = T.copy()
    if c[2] > 1.9 and T[..., 1].min() < 1: return ahead('Juicer', T, 'steel')
    if np.hypot(abs(c[0]) - x0, c[2] - z0) < 1.15 and n not in (172, 28): return T + np.array([s * (x1 - x0), 0, z1 - z0])
    if n == 172 or (n == 28 and T[..., 1].max() < .2):                          # turned round the bowl, a little shorter
        x, z = np.abs(T[..., 0]) if s * c[0] > 0 else T[..., 0], T[..., 2] - b0; r = np.hypot(x, z); d0, d1 = np.hypot(x0, z0 - b0), np.hypot(x1, z1 - b1); t = np.arctan2(z, x) + np.arctan2(z1 - b1, x1) - np.arctan2(z0 - b0, x0)
        r = r + (d1 - d0) * ramp(r, 2.0, 3.6); o[..., 0] = s * r * np.cos(t); o[..., 2] = b1 + r * np.sin(t); return o
    return T + np.array([0, 0, a])
def rear(T): c = mid(T); return np.hypot(c[0], c[2] + 2.256) < 1.25 or len(T) == 230   # vat T2: the back tank, its plate and its hose
def silo(M, L):
    """vat T1 / T2: own silo parts out, T3's in"""
    out = []
    for x in (x for x in L if x['M'] == M):
        T, n = x['T'], len(x['T']); c = mid(T); k = kind(M, 'body', T) if x['node'] == 'body' else ''
        if x['node'] != 'body': out.append(x); continue
        if k in ('silo', 'coupling') or (k == 'rubber' and n == 136) or (M == 'Vat_T1' and n == 28 and k == 'steel' and abs(c[0]) < .1): continue
        T = T.copy(); z0 = -1.69 if M == 'Vat_T1' else -.395
        if M == 'Vat_T1' and k == 'copper' and n == 116: T[..., [0, 2]] = T[..., [0, 2]] * .80 - np.array([0, z0]) * .80 + np.array([0, SILO]); T[..., 1] = 4.70 + (T[..., 1] - T[..., 1].min()) * .45     # the flat cap on the closed collar
        elif M == 'Vat_T2' and n == 230: T = bend(T + np.array([0, 0, BACK]), (0, -.70, REAR + 2.256 - BACK + .10))
        elif M == 'Vat_T2' and rear(T):
            if tanky(M, 'body', T): continue                                    # its own back tank out, T1's in (below)
            T[..., 2] += REAR + 2.256
        elif k == 'plate' and n == 76 and abs(c[0]) < .1 or k == 'plate' and n == 28: T[..., 2] += SILO - z0
        out.append(dict(x, T=T))
    if M == 'Vat_T2': l = [x for x in L if x['M'] == 'Vat_T1' and x['node'] == 'body' and tanky('Vat_T1', 'body', x['T']) and of('T1', 1, x['T'])]; assert len(l) == 6, len(l); out += [dict(x, M=M, T=put(M, 'T1', 1, 0, REAR, x['T'])) for x in l]
    for x in L:
        if x['M'] != 'Vat_T3' or x['node'] != 'body': continue
        T, n = x['T'], len(x['T']); k = kind('Vat_T3', 'body', T)
        if k in ('silo', 'coupling'): out.append(dict(x, M=M))
        elif k == 'rubber' and n == 136: q = np.abs(T[..., 0]); u = ramp(q, .61, 1.48); o = T.copy(); o[..., 0] = np.sign(mid(T)[0]) * (q - .24 * u); o[..., 2] -= .12 * u; out.append(dict(x, M=M, T=o))
    return out
def body(L):
    """layout.gather's list -> the same list with Daniele's sizes"""
    out = [dict(x, T=ahead(x['M'], x['T'], kind(x['M'], 'body', x['T']) if x['node'] == 'body' else '')) for x in silo('Vat_T1', L) + silo('Vat_T2', L)]
    for x in L:
        M, n, T = x['M'], x['node'], x['T']
        if M in ('Vat_T1', 'Vat_T2'): continue
        if M in ('Rocket_T1', 'Rocket_T2') or n in ('turret_yaw', 'rack'): out.append(dict(x, T=ahead(M, T, kind(M, n, T) if n == 'body' else ''))); continue
        if M == 'Juicer': out.append(dict(x, T=juice(T))); continue
        if n != 'body' or M not in (*PLAN, 'Laser'): out.append(x); continue
        if (M == 'Vat_T4' and len(T) == 172) or (M in ('Vat_T4', 'Rocket_T3') and len(T) == 28 and kind(M, n, T) == 'rubber' and abs(mid(T)[0]) > 1): continue   # short hoses and links between tanks that no longer stand side by side
        if M == 'Vat_T3' and kind(M, n, T) == 'plate': continue                 # its one big base out (Daniele 2026-12-28), T1's small plates in (below)
        if M in PLAN and tanky(M, n, T):
            if M == 'Vat_T4' and middle(T): out.append(dict(x, T=grow(T)))
            continue
        out.append(dict(x, T=ahead(M, other(M, T), kind(M, n, T))))
    flat = [x for x in L if x['M'] == 'Vat_T1' and x['node'] == 'body' and len(x['T']) == 76 and kind('Vat_T1', 'body', x['T']) == 'plate']; assert len(flat) == 3, len(flat)
    for x in flat:
        c = mid(x['T']); s = np.sign(c[0])
        if abs(c[0]) < .1: out.append(dict(x, M='Vat_T3', T=x['T'] + np.array([0, 0, SILO + 1.69 + SCREEN])))       # under the silo, as silo() has it on T1
        else: out += [dict(x, M='Vat_T3', T=put('Vat_T3', 'T1', s, px, pz, x['T'])) for _, px, pz in PLAN['Vat_T3']]
    for M, P in PLAN.items():
        for src, px, pz in P:
            for s in (-1, 1):
                l = [x for x in L if x['M'] == SRC[src][0] and x['node'] == 'body' and tanky(x['M'], 'body', x['T']) and of(src, s, x['T'])]; assert len(l) == 6, (M, src, s, len(l))
                out += [dict(x, M=M, T=put(M, src, s, px, pz, x['T']), cn=spin(M, src, s, x['cn'])) for x in l]
    return out
def model(M, m, read):
    """a famlib.Model: its glass, goo, light rings, mouths, emitter"""
    if M == 'Laser': m.nodes['emitter']['world'][:3, 3] = [0, GEM_Y + .42 * GEM_H, -1.02]
    if M == 'Vat_T2':
        t1 = read('Vat_T1')
        for n in NODES: T = m.nodes[n]['tri'].copy(); S = shells(T); k = np.array([rear(T[S == i]) for i in range(S.max() + 1)]); assert k.sum() == 1, (n, k); t = t1.nodes[n]['tri']; Q = shells(t); l = [t[Q == i] for i in range(Q.max() + 1) if of('T1', 1, t[Q == i])]; assert len(l) == 1; m.nodes[n]['tri'] = np.concatenate([T[~k[S]], put(M, 'T1', 1, 0, REAR, l[0])])
        w = next(d['world'] for n, d in t1.nodes.items() if n.startswith('mouth_') and d['world'][0, 3] > 0).copy(); w[0, 3], w[2, 3] = 0, REAR; m.nodes['mouth_3']['world'] = w
    m.nodes['screen_face']['tri'] = m.nodes['screen_face']['tri'] + np.array([0, 0, SCREEN])
    if M not in ('Vat_T4', 'Juicer'):                                             # the whole machine with it
        for n, d in m.nodes.items():
            if n in NODES and M not in PLAN:
                T = d['tri'].copy(); T[..., 2] += SCREEN
                if M in OUT: S = shells(T); sg = np.array([np.sign(mid(T[S == i])[0]) for i in range(S.max() + 1)]); T[..., 0] += OUT[M] * sg[S][:, None]
                d['tri'] = T
            if n in ('turret_yaw', 'rack', 'emitter') or n[:5] in ('floor', 'tube_') or (n[:5] == 'mouth' and M not in PLAN):
                w = d['world'] = d['world'].copy(); w[2, 3] += SCREEN
                if n[:5] == 'mouth' and M in OUT: w[0, 3] += OUT[M] * np.sign(w[0, 3])
            if n in ('turret_yaw', 'rack'): d['tri'] = d['tri'] + np.array([0, 0, SCREEN])
    if M == 'Juicer':
        for n in (*NODES, 'body'): T = m.nodes[n]['tri'].copy(); S = shells(T); m.nodes[n]['tri'] = np.concatenate([juice(T[S == i]) for i in range(S.max() + 1)])
        for n in ('rotor', 'bowl'): w = m.nodes[n]['world'] = m.nodes[n]['world'].copy(); w[2, 3] += JUICE[5]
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
            i += 1; a = [d['world'] for n, d in src[k].nodes.items() if n.startswith('mouth_') and np.hypot(d['world'][0, 3] - s * SRC[k][1], d['world'][2, 3] - SRC[k][2]) < .1]; assert len(a) == 1; w = a[0].copy(); w[:3, 3] = put('', k, s, px, pz, w[:3, 3]) if (M, k) not in TURN else [s * px, w[1, 3], pz]; m.nodes[f'mouth_{i}']['world'] = w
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
    return np.array(T) + np.array([0, GEM_Y, -1.02 + SCREEN]), np.array(V)
