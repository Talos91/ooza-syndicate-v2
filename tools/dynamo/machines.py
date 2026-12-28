"""machines.py: which parts of the Dynamo library (shape.py) each of the nine machines is made of, and where they stand. Used by build.py and by the overlap check."""
import numpy as np
F, B = [(-2.56, .8), (2.56, .8)], [(-1.92, -1.85), (1.92, -1.85)]                 # front pair and back pair (vat T4, approved by Daniele 2026-12-28); the game counts front left first
UP = (0, .5, .59)                                                                # the launchers' turret stands this much higher and further forward than today's: it turns over the lids
LOW = (0, -.85, -.45)                                                            # their crown: under the turning rack
GUN = dict(dy=-1.30, goo=3.0)                                                    # guns stand on short tanks: the lid comes down, the glass is shorter
SILO = ['silo', 'gauge', 'arm', 'crown', 'screen', 'front_L', 'front_R']; TURRET = ['silo', 'cap', 'armlow', ('crown', LOW), 'screen']
TILT = np.radians(35)                                                            # how far up the goo cannon looks as modelled; the game lifts it 8 to 38 degrees more
# coils: 1, 3, 5 before the final ring, all the same way apart, the barrel as much longer: the tier is read by counting (Daniele 2026-12-28)
CANNON = {1: dict(r=.86, coils=1, gap=.46, muzzle=2.90, pivot=5.80), 2: dict(r=.96, coils=3, gap=.43, muzzle=3.73, pivot=5.90), 3: dict(r=1.06, coils=5, gap=.42, muzzle=4.54, pivot=6.00)}; TURN = (0, 3.73, .90)      # barrel radius, from the pivot to the mouth, the pivot's height; where the turntable turns
SPEC = {
    'Dynamo_T1': dict(tanks=F[1:], mid=[q for q in SILO if q != 'front_L']),      # the column stays in the middle on every vat, only the tanks grow in number (Daniele 2026-12-28)
    'Dynamo_T2': dict(tanks=F, mid=SILO),
    'Dynamo_T3': dict(tanks=F + [(0, -1.95)], mid=SILO + ['back_M']),
    'Dynamo_T4': dict(tanks=F + B, mid=SILO + ['back_L', 'back_R']),
    'Dynamo_Rocket_T1': dict(tanks=F[1:], mid=TURRET + ['front_R'], turret=1, src='Rocket_T1', **GUN),
    'Dynamo_Rocket_T2': dict(tanks=F, mid=TURRET + ['front_L', 'front_R'], turret=2, src='Rocket_T2', **GUN),
    'Dynamo_Rocket_T3': dict(tanks=F + B, mid=TURRET + ['front_L', 'front_R', 'back_L', 'back_R'], turret=3, src='Rocket_T3', **GUN),
    'Dynamo_Rocket_T3x6': dict(tanks=F + B, mid=TURRET + ['front_L', 'front_R', 'back_L', 'back_R'], turret=4, src='Rocket_T3', **GUN),      # six barrels, two wide and three high: a try, --launcher=6
    'Dynamo_Cannon_T1': dict(tanks=F[1:], mid=TURRET + ['front_R'], cannon=1, **GUN),
    'Dynamo_Cannon_T2': dict(tanks=F, mid=TURRET + ['front_L', 'front_R'], cannon=2, **GUN),
    'Dynamo_Cannon_T3': dict(tanks=F + B, mid=TURRET + ['front_L', 'front_R', 'back_L', 'back_R'], cannon=3, **GUN),
    'Dynamo_Laser': dict(tanks=F + B, mid=['silo', 'laser', 'arm', 'crown', 'screen', 'front_L', 'front_R', 'back_L', 'back_R'], src='Laser', **GUN),      # four tanks, like the big launcher (Daniele 2026-12-28)
    'Dynamo_Laser_Vat': dict(tanks=[(0, -1.02)], mid=['basin', ('mast', (0, -.65, -1.92)), ('claser', (0, -.65, -1.92), 1.3), ('crown', (0, -.50, .10)), 'screen'], src='Laser', lid='drum', goo=2.65),      # the tower stands in one short, very wide vat, units jump in all round it (Daniele's drawing, 2026-12-28)
    'Dynamo_Juicer': dict(tanks=[(0, -1.02)], mid=['drum', 'stator', ('crown', (0, -.25, .10)), 'screen'], src='Juicer', lid='drum', goo=2.86),      # one very large open vat, the fan on its goo; as wide as the laser's, its rim half way between that one and the first juicer's (Daniele 2026-12-28)
}
SPEC['Dynamo_Juicer_B'] = dict(SPEC['Dynamo_Juicer']); FAN = {'Dynamo_Juicer': ('fanA', 16), 'Dynamo_Juicer_B': ('fanB', 9)}      # the jet engine: sixteen slim blades or nine broad ones, a try (Daniele 2026-12-28)
for s in SPEC.values(): s.setdefault('dy', 0); s.setdefault('goo', 3.62); s.setdefault('sc', 1.); s.setdefault('lid', 'iris'); s.setdefault('turret', 0); s.setdefault('src', ''); s.setdefault('cannon', 0)
DRUMS = {      # glass: radius, from, to; goo: radius; bowl: the goo's middle, the opening, the rim's height
    'Dynamo_Juicer': dict(at=(0, -1.02), wider=.53, higher=-1.15, strap=(2.91, 3.82), arm=3.61, crown=(0, -.25, .10), glass=(2.91, .96, 3.40), goo=2.85, slim=.09, bowl=[0., 3.80, -1.02, 5.60, 4.15], shift=(0, 3.80 - 4.156, -1.02 - .623), engine=1),
    'Dynamo_Laser_Vat': dict(at=(0, -1.02), wider=.53, higher=-2.30, strap=(1.90, 2.68), arm=2.47, crown=(0, -.50, .10), glass=(2.91, .96, 2.25), goo=2.85, slim=.09, bowl=[0., 2.65, -1.02, 5.60, 3.00], shift=(0, -.65, -1.92), tower=1.3, ring=(2.10, 1.4, (55, 125, 235, 305)))}      # shift: how far the fan / the tower moved from its old place; ring: where units jump in, between tower and rim
DRUMS['Dynamo_Juicer_B'] = DRUMS['Dynamo_Juicer']
def put(T, at, dy, sc): return T * [sc, 1, sc] + [at[0], dy, at[1]]
def low(s, at): return at[2] if len(at) > 2 else s['dy']                              # how far this tank's lid comes down
def assemble(d, M):
    """[(label, index into the library's triangles, triangles in place (at rest), what moves, node)], one entry per closed part"""
    s = SPEC[M]; names = d['sets'].tolist(); out = []
    def take(name, f, tank=0, node='body'):
        g = names.index(name)
        for p in np.unique(d['part'][d['group'] == g]):
            k = np.where(d['part'] == p)[0]; mv = d['move'][k].copy(); mv[:, 0] *= tank or 1; out.append((f'{name}{tank or ""}.{p}', k, f(d['T'][k]), mv, node))
    for t, at in enumerate(s['tanks'] if s['lid'] == 'iris' else []):
        take('tank', lambda T: put(T, at, 0, s['sc']), t + 1)
        for q in ('collar', 'rim', 'iris'): take(q, lambda T: put(T, at, low(s, at), s['sc']), t + 1)
    for m in s['mid']:
        m, o, w = (*m, 1)[:3] if isinstance(m, tuple) else (m, (0, 0, 0), 1); c = np.array([s['tanks'][0][0], 0, s['tanks'][0][1]]) * (w != 1)      # w: that much wider round the vat's middle (the laser's tower, Daniele 2026-12-28)
        for q in ('crown', 'socket') if m == 'crown' and s['lid'] != 'drum' else (m,): take(q, lambda T: (T + np.array(o) - c) * [w, 1, w] + c)      # the block with the tubes' plugs behind the fan: not on the juicer
    if s['turret']:
        for n, q in (('turret_yaw', 'yaw'), ('rack', 'rack')): take(f'{q}{min(s["turret"], 3) if q == "yaw" else s["turret"]}', lambda T: T + np.array(UP), 0, n)
    if s['cannon']:
        for n, q in (('turret_yaw', 'cyaw'), ('head_pivot', 'chead'), ('barrel', 'cbarrel')): take(f'{q}{s["cannon"]}', lambda T: T, 0, n)
    if M in FAN:
        c = np.array([DRUMS[M]['at'][0], 0, DRUMS[M]['at'][1]]); take('spin', lambda T: T, 0, 'rotor'); g, n = FAN[M]
        for i in range(n):
            a = 2 * np.pi * i / n; R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); m = len(out); take(g, lambda T: (T - c) @ R.T + c, 0, 'rotor'); out[m] = (f'{g}{i}', *out[m][1:])
    return out
def neon(d, M):
    s = SPEC[M]
    if s['lid'] == 'drum': return d['neon_' + M.replace('_B', '')]
    return np.concatenate([q for at in s['tanks'] for q in (put(d['neon_low'], at, 0, s['sc']), put(d['neon_top'], at, low(s, at), s['sc']))])
