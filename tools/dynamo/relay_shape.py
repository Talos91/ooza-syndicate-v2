"""relay_shape.py <game root> <family work dir> <relay work dir>: THE RELAYS IN THE DYNAMO STYLE (sample, 2026-12-28; plan PLAN-relay-bridges-look). Looks only.
Sets, metres, y up, the platform's deck at y 0, front = +z: base (skirt with lamp sockets under the platform's edge), gear (rotor only, below the skirt), clamp (both sides of one bridge, +x = out along it), pod (a lamp beside a bridge's root), button (gauge, r 2), tube (1 m along -x, stretched to the rim).
Then bake.py, sheet.py, relay_build.py as for the machines (relay.sh)."""
import sys, os, numpy as np
G, FW, W = sys.argv[1:4]; sys.argv = ['shape.py', G, FW]; import shape as D; from famlib import *
D.parts.clear(); add, lathe, slab, bow, pol, rivet, turn, out = D.add, D.lathe, D.slab, D.bow, D.pol, D.rivet, D.turn, D.out
X, Y, Z = np.eye(3); LAMPS = {k: [] for k in ('base', 'clamp', 'pod', 'hLamp', 'dock')}
def lamp(where, o, n, r, mark, N=16):
    """a round lamp in a bronze socket at o, looking along n; mark = its place in the row (0..1), or 2 = no part in the count"""
    n = np.asarray(n, float) / np.linalg.norm(n); u = np.cross(n, Y if abs(n[1]) < .9 else X); u /= np.linalg.norm(u); w = np.cross(u, n); put = lambda T: out(turn(T, u, n, w, o))
    add(where, 'dark', put(lathe([(0, -.05), (r * 1.42, -.05), (r * 1.42, .06), (r * 1.1, .06), (0, .06)], N))); add(where, 'bright', put(lathe([(r * 1.12, .065), (r * 1.52, .065), (r * 1.52, .10), (r * 1.36, .15), (r * 1.12, .13)], N, close=True)))
    a = np.radians((0, 30, 60, 90)); T = put(lathe([(0, .065)] + [(r * 1.06 * np.cos(x) * (x < 1.5), .066 + .11 * np.sin(x)) for x in a], N - 2)); LAMPS[where].append((T, mark))
# the skirt: a dark flaring wall between two bronze hoops, ribs, lamps in the front half
P0, P1 = (8.36, -1.46), (9.08, -2.32); sl = np.array([P0[1] - P1[1], P1[0] - P0[0]]); sl /= np.linalg.norm(sl); cen = lambda a, k=0.: pol((P0[0] + P1[0]) / 2 + k * sl[0], a, (P0[1] + P1[1]) / 2 + k * sl[1])
add('base', 'steel', lathe([(7.30, -1.37), (8.20, -1.425), P0, P1, (9.10, -2.60), (8.90, -2.70), (7.30, -2.70)], 72, close=True))
band = lambda t: (P0[0] + (P1[0] - P0[0]) * t, P0[1] + (P1[1] - P0[1]) * t); off = lambda t, k: (band(t)[0] + k * sl[0], band(t)[1] + k * sl[1])
add('base', 'copper', lathe([(7.76, -1.36), (7.76, -1.27), (8.28, -1.27), (8.40, -1.34), off(.13, .10), off(.15, .012), off(.02, .012), (8.20, -1.415)], 72, close=True)); add('base', 'copper', lathe([off(.85, .012), off(.87, .10), (9.27, -2.32), (9.34, -2.42), (9.34, -2.60), (9.22, -2.68), (9.115, -2.62), off(.98, .012)], 72, close=True))      # one closed skirt between two broad bronze hoops
for k in range(24):
    a = np.radians(90 + 7.5 + 15 * k); e, t = pol(1, a, 0), pol(1, a + np.pi / 2, 0); q = [off(.17, .012), off(.17, .16), off(.83, .16), off(.83, .012)]; w = lambda s, m: (lambda p: e * p[0] + Y * p[1] + t * s * m)
    add('base', 'copper', out(slab(q, w(-1, .16), w(1, .16)))); add('base', 'bright', rivet(cen(a, .165), e * sl[0] + Y * sl[1], .07, .05))
for i in range(11): a = np.radians(90 + 75 - 15 * i); n = np.array([np.cos(a) * sl[0], sl[1], np.sin(a) * sl[0]]); lamp('base', cen(a, .05), n, .26, i / 10)
# the rotor's gear ring
add('gear', 'copper', lathe([(8.62, -3.32), (9.32, -3.32), (9.38, -3.26), (9.38, -2.94), (9.32, -2.88), (8.62, -2.88)], 72, close=True)); add('gear', 'dark', lathe([(8.72, -2.872), (9.22, -2.872), (9.18, -2.72), (8.76, -2.72)], 72, close=True))
for k in range(36):
    a = np.radians(10 * k); e, t = pol(1, a, 0), pol(1, a + np.pi / 2, 0); f = lambda y: (lambda p: e * p[0] + t * p[1] + Y * y); add('gear', 'bright' if k % 6 else 'steel', out(slab([(9.40, -.38), (9.80, -.21), (9.80, .21), (9.40, .38)], f(-3.26), f(-2.94))))
# the clamps: a steel foot each side of the bridge and a bronze claw that opens outwards (mv = 1 left / 2 right, turned by the shader round PIN)
PIN = (2.93, -.12)                                                            # z, y
for s in (-1, 1):
    m = lambda x: (lambda p: X * x + Z * s * p[0] + Y * p[1]); mv = (1 if s < 0 else 2, 0)
    add('clamp', 'steel', out(slab([(2.46, -1.262), (3.24, -1.262), (3.42, -1.08), (3.42, -.30), (3.20, -.16), (2.46, -.16)], m(8.35), m(10.05)))); add('clamp', 'copper', out(slab([(2.43, -.80), (3.45, -.80), (3.45, -.66), (2.43, -.66)], m(8.27), m(10.13))))
    for x in (8.62, 9.42):
        add('clamp', 'copper', out(slab([(2.70, -.14), (3.16, -.14), (3.24, .34), (3.02, .70), (2.62, .80), (2.27, .62), (2.27, .44), (2.60, .52), (2.80, .38)], m(x), m(x + .36))), mv); add('clamp', 'bright', out(slab([(2.30, .655), (2.61, .815), (3.03, .715), (3.05, .755), (2.62, .87), (2.29, .70)], m(x + .09), m(x + .27))), mv)
    add('clamp', 'bright', out(turn(lathe([(0, 0), (.13, 0), (.13, 1.46), (0, 1.46)], 12), Y, X, Z, X * 8.47 + Z * s * PIN[0] + Y * (PIN[1] + .16))), mv)
    add('arm' + 'LR'[s > 0], 'steel', out(slab([(2.50, -1.262), (3.14, -1.262), (3.14, -1.05), (2.50, -1.05)], m(-1), m(0)))); add('arm' + 'LR'[s > 0], 'copper', out(slab([(2.60, -1.045), (3.04, -1.045), (3.04, -.95), (2.60, -.95)], m(-1), m(0))))      # its arm over the skirt's shoulder to the platform, stretched
    lamp('clamp', np.array([10.10, -.42, s * 2.95]), (1, .35, 0), .15, 2)
# a pylon each side of a bridge's end (x 0 = the deck's end, +x along it): a short steel post in bronze, its foot holds on to the platform's side, a lamp on top
for s in (-1, 1):
    box = lambda y0, y1, h, c=(.40, 2.68): out(slab([(c[0] - h, c[1] - h), (c[0] + h, c[1] - h), (c[0] + h, c[1] + h), (c[0] - h, c[1] + h)], lambda p: X * p[0] + Z * s * p[1] + Y * y0, lambda p: X * p[0] + Z * s * p[1] + Y * y1))
    add('pod', 'steel', out(slab([(-.24, 2.44), (.165, 2.44), (.165, 2.92), (-.42, 2.92)], lambda p: X * p[0] + Z * s * p[1] - Y * .92, lambda p: X * p[0] + Z * s * p[1] - Y * .50)))
    add('pod', 'steel', box(-1.065, .62, .225)); add('pod', 'copper', box(.625, .80, .275)); add('pod', 'copper', box(-1.262, -1.07, .26))
    for k in (-1, 1): add('pod', 'copper', out(slab([(-.30, .08), (-.30, .52), (-.236, .52), (-.236, .08)], lambda p: X * (.40 + k * .13 - .07) + Y * p[1] + Z * s * (2.68 - p[0]), lambda p: X * (.40 + k * .13 + .07) + Y * p[1] + Z * s * (2.68 - p[0]))))
    lamp('pod', X * .40 + Z * s * 2.68 + Y * .86, (0, 1, 0), .175, 2)
# a dock: stands on the rim of the platform where a turning or hovering bridge arrives, one each side of it (origin = that platform's middle, +x out): a dark block, a bronze cap, a claw towards both sides, a lamp on top
bx = lambda x0, x1, h, y0, y1, k=0.: out(slab([(x0, -h), (x1 - k, -h), (x1, -h + k), (x1, h - k), (x1 - k, h), (x0, h)] if k else [(x0, -h), (x1, -h), (x1, h), (x0, h)], lambda p: X * p[0] + Z * p[1] + Y * y0, lambda p: X * p[0] + Z * p[1] + Y * y1))
add('dock', 'steel', bx(7.75, 8.05, .34, -1.10, .50, .08)); add('dock', 'copper', bx(7.71, 8.10, .40, .505, .68, .09)); add('dock', 'copper', bx(7.73, 8.09, .38, -1.28, -1.105, .08)); add('dock', 'copper', bx(8.055, 8.10, .10, -1.10, .50))
lamp('dock', X * 7.905 + Y * .735, (0, 1, 0), .185, 2)
# the button: a gauge
add('button', 'steel', lathe([(0, -1.28), (1.05, -1.28), (1.62, -.92), (1.96, -.34), (1.96, -.06), (1.74, .0), (0, .0)], 48)); add('button', 'copper', lathe([(1.76, -.06), (1.99, -.06), (2.05, .0), (2.05, .11), (1.97, .19), (1.82, .19), (1.76, .13)], 48, close=True)); add('button', 'copper', lathe([(1.965, -.32), (2.03, -.30), (2.03, -.18), (1.965, -.16)], 48, close=True)); add('button', 'dark', lathe([(1.50, .005), (1.75, .005), (1.75, .055), (1.50, .055)], 48, close=True))
for k in range(8): a = np.radians(22.5 + 45 * k); add('button', 'bright', rivet(pol(1.90, a, .19), Y, .07, .05)); e, t = pol(1, a, 0), pol(1, a + np.pi / 2, 0); add('button', 'copper', out(slab([(1.10, -1.27), (1.66, -.95), (1.985, -.36), (2.06, -.36), (1.74, -1.02), (1.14, -1.36)], lambda p: e * p[0] + Y * p[1] - t * .10, lambda p: e * p[0] + Y * p[1] + t * .10)))
# the tube between button and platform: from the button's side (x 0) to the rim (x -1), stretched
tb = lambda q: out(turn(lathe(q, 16), Y, -X, Z, Y * -.52)); add('tube', 'steel', tb([(0, 0), (.30, 0), (.30, 1.), (0, 1.)])); [add('tube', 'copper', tb([(.31, y), (.42, y), (.42, y + h), (.31, y + h), (.31, y)])) for y, h in ((.02, .16), (.42, .16), (.80, .18))]
# the hover bridge: the game's own bridge deck lies on it (|z| < 2.34, y -1.25 .. 0). hRail: 1 m of both side rails, stretched; hEnd: the corners at x 0; hPod: one thruster at +z with its beam to the middle; hLamp: a lamp on the rail
BZ = lambda x0, x1: (lambda q, s=1: out(slab(q, lambda p: X * x0 + Z * s * p[0] + Y * p[1], lambda p: X * x1 + Z * s * p[0] + Y * p[1])))
for s in (-1, 1):
    add('hRail', 'steel', BZ(0, 1)([(2.40, -1.02), (2.86, -1.02), (2.98, -.90), (2.98, -.36), (2.40, -.36)], s)); add('hRail', 'copper', BZ(0, 1)([(2.37, -.35), (3.04, -.35), (3.04, -.24), (2.97, -.17), (2.37, -.17)], s)); add('hRail', 'copper', BZ(0, 1)([(2.99, -.88), (3.06, -.84), (3.06, -.70), (2.99, -.66)], s))
    add('hEnd', 'dark', BZ(.12, .98)([(2.38, -1.20), (2.92, -1.20), (3.13, -1.00), (3.13, -.30), (2.38, -.30)], s)); add('hEnd', 'copper', BZ(.08, .99)([(2.37, -.29), (3.18, -.29), (3.18, -.14), (3.07, -.04), (2.37, -.04)], s))
    for x in (.34, .74): add('hEnd', 'bright', rivet(np.array([x, -.04, s * 2.72]), Y, .09, .06)); add('hEnd', 'copper', BZ(x - .09, x + .09)([(3.14, -1.0), (3.21, -.96), (3.21, -.40), (3.14, -.36)], s))
C = np.array([0, 0, 3.72]); LT = lambda q, n=18, **k: lathe(q, n, (C[0], C[2]), **k)
add('hPod', 'steel', LT([(0, -1.80), (.40, -1.80), (.50, -1.62), (.54, -1.20), (.54, -.62), (.44, -.36), (0, -.30)])); add('hPod', 'copper', LT([(.41, -1.96), (.52, -1.96), (.60, -1.84), (.60, -1.70), (.52, -1.66), (.505, -1.70), (.41, -1.82)], close=True)); add('hPod', 'copper', LT([(.55, -1.04), (.62, -1.02), (.62, -.80), (.55, -.78)], close=True))
add('hPod', 'copper', LT([(.45, -.35), (.50, -.38), (.52, -.30), (.40, -.18), (.24, -.16), (.24, -.285)], close=True)); add('hPod', 'dark', LT([(0, -.285), (.23, -.285), (.23, -.22), (0, -.20)], 20))
for a in (0, 90, 180): e = pol(1, np.radians(a), 0); t = pol(1, np.radians(a + 90), 0); add('hPod', 'copper', out(slab([(.63, -1.50), (.70, -1.40), (.70, -.60), (.63, -.50)], lambda p: C + e * p[0] + Y * p[1] - t * .07, lambda p: C + e * p[0] + Y * p[1] + t * .07)))
add('hPod', 'dark', BZ(-.24, .24)([(.02, -1.72), (3.02, -1.72), (3.16, -1.60), (3.16, -1.34), (.02, -1.34)])); add('hPod', 'copper', BZ(-.30, .30)([(2.38, -1.33), (2.72, -1.33), (2.68, -1.05), (2.42, -1.05)]))
lamp('hLamp', np.array([0, -.11, 2.705]), (0, 1, 0), .205, 2, 12)
from famlib import volume
for p in D.parts:
    if volume(p['T'] - p['T'].reshape(-1, 3).mean(0)) < 0: p['T'] = p['T'][:, ::-1]      # (the skirt and its hoops were written inside out)
parts = D.parts; SETS = list(dict.fromkeys(p['g'] for p in parts)); cat = lambda f: np.concatenate([f(p) for p in parts]); os.makedirs(W, exist_ok=True); from paint import corner_normals
if __name__ == '__main__':
    np.savez(f'{W}/shape.npz', sets=np.array(SETS), hinge=0, air=1, T=cat(lambda p: p['T']), paint=cat(lambda p: p['p']), group=cat(lambda p: np.full(len(p['T']), SETS.index(p['g']))), zone=cat(lambda p: np.full(len(p['T']), SETS.index(p['g']))), part=np.concatenate([np.full(len(p['T']), i) for i, p in enumerate(parts)]), move=cat(lambda p: p['mv']), old=cat(lambda p: p['old']))
    lean = lambda p: D.PAINT[p['p'][0]] == 'copper' and (p['g'] in ('base', 'gear') and len(p['T']) > 700 or p['g'] in ('hRail', 'hEnd') and p['T'][..., 1].max() > -.2)      # LESS BRONZE: the broad hoops, the gear's ring and the rails' tops in steel; ribs, teeth, sockets, claws and bands stay bronze
    np.save(f'{W}/paint_lean.npy', cat(lambda p: np.full(len(p['T']), D.PAINT.index('steel')) if lean(p) else p['p'])); print('LEAN', [(p['g'], len(p['T'])) for p in parts if lean(p)])
    np.save(f'{W}/normals.npy', np.concatenate([corner_normals(p['T'], 38) for p in parts])); print('RELAY', {s: sum(len(p['T']) for p in parts if p['g'] == s) for s in SETS}, 'lamps', {k: sum(len(t) for t, _ in v) for k, v in LAMPS.items()})
    for p in parts:
        e = open_edges(p['T'])
        if e[1] + e[2]: print('  open', p['g'], D.PAINT[p['p'][0]], len(p['T']), e)
