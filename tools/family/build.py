"""python build.py <models dir> <work dir> <game root>: game copies -> assets/family/*.glb (shared sheet, irises in the body, goo that knows its tank, screen face with its picture layout) and scripts/family_data.gd."""
import sys, os, json, numpy as np; from famlib import *; import layout, emblem, resize
D, W, G = sys.argv[1:4]; ANGLE = float(os.environ.get('IRIS_ANGLE', '80')); SHRINK = .16; O = f'{G}/assets/family'
FILE = dict(Vat_T2='Vat_T2_v2', Vat_T3='Vat_T3_v2')                                                 # a changed machine goes into a new file, the old one stays (scripts/family.gd FILE says the same)
MATS = [dict(name=n, pbrMetallicRoughness=dict(baseColorFactor=c, metallicFactor=0, roughnessFactor=.5), **x) for n, c, x in (('RP_BODY_family', [.3, .32, .35, 1], {}), ('VAT_Glass_family', [.6, .75, .8, .08], dict(alphaMode='BLEND')), ('VAT_Goo_family', [1, .01, .407, 1], dict(emissiveFactor=[.8, .008, .326])), ('VAT_Neon_family', [1, .01, .407, 1], dict(emissiveFactor=[.8, .008, .326])), ('Face_num_family', [0, 0, 0, 1], {}))]
SLOT = dict(vat_glass=1, vat_goo=2, vat_neon=3, screen_face=4)
d = np.load(f'{W}/parts.npz', allow_pickle=True); z = np.load(f'{W}/uv.npz'); CN = np.load(f'{W}/cn.npy'); UV = np.zeros((len(d['T']), 3, 2)); UV[:] = np.array([.001, .999]); UV[z['tri']] = z['uv']; UV[..., 1] = 1 - UV[..., 1]; UV[~d['see']] = .001; start = np.searchsorted(d['own'], np.arange(d['own'].max() + 2))
L = layout.gather(D); U = []; done = []                                      # the same walk as layout.py: which part each shell is
for x in L:
    for u, y in enumerate(U):
        if (x['node'] in layout.TURN) != (y['node'] in layout.TURN): continue
        h = layout.match(y['T'], x['T'])
        if h: break
    else: u = len(U); U.append(x); h = (np.arange(len(x['T'])), np.tile([0, 1, 2], (len(x['T']), 1)))
    i, k = h; a = start[u]; x['uv'] = UV[a:start[u + 1]][i[:, None], k]; x['cn'] = CN[a:start[u + 1]][i[:, None], k]; s = np.einsum('ijk,ik->ij', x['cn'], fnormal(x['T'])); x['cn'] = np.where((s.min(1) < .2)[:, None, None], fnormal(x['T'])[:, None], x['cn'])
if os.environ.get('ASTRA'):                                                   # Astra's own UVs (models-painted)
    import astra; P = os.environ['ASTRA']; A = {M: astra.uvs(f'{P}/{M}.glb') for M in MACHINES + ['Iris']}
    for x in L:
        x['uv'] = A[x['M']][x['node']][x['w']]
L = resize.body(L)
def slice_goo(T, uv, step=.9):
    """cuts the goo along level planes, so its surface can sink inside a tank of any shape"""
    out, u2 = [], []
    for t, u in zip(T, uv):
        todo = [t]; y0 = u[0, 0]
        for h in np.arange(y0 + step, u[0, 1] - .1, step):
            nx = []
            for q in todo:
                up = q[:, 1] > h + 1e-6; dn = q[:, 1] < h - 1e-6
                if not up.any() or not dn.any(): nx.append(q); continue
                hi, lo = [], []
                for i in range(3):
                    a, b = q[i], q[(i + 1) % 3]
                    if a[1] >= h - 1e-6: hi.append(a)
                    if a[1] <= h + 1e-6: lo.append(a)
                    if (a[1] - h) * (b[1] - h) < -1e-12: c = a + (b - a) * (h - a[1]) / (b[1] - a[1]); hi.append(c); lo.append(c)
                nx += [np.array([g[0], g[i], g[i + 1]]) for g in (hi, lo) for i in range(1, len(g) - 1)]
            todo = nx
        out += todo; u2 += [np.tile(u[0], (3, 1))] * len(todo)
    out = np.array(out); k = np.linalg.norm(np.cross(out[:, 1] - out[:, 0], out[:, 2] - out[:, 0]), axis=1) > 1e-7; return out[k], np.array(u2)[k]
iris = Model(f'{D}/Iris.glb'); hinge = [iris.at(f'blade_{i}') for i in range(1, 7)]; data = {}
def screen(T):
    n = fnormal(T); f = n[np.argmax(np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) * (n[:, 2] > 0))]; k = n @ f > .95; T, h = T[k], T[k].reshape(-1, 3) @ f; q = T.mean(1) @ f > h.max() - .02; T = T[q]; up = np.cross(f, [1, 0, 0]); up *= np.sign(up[1]); x, y = T[..., 0], T @ up
    return T, np.repeat(f[None, None], len(T), 0).repeat(3, 1), np.stack([(x - x.min()) / np.ptp(x), (y.max() - y) / np.ptp(y)], -1)
for M in MACHINES:
    m = Model(f'{D}/{M}.glb'); resize.model(M, m, lambda n: Model(f'{D}/{n}.glb')); w = Writer(MATS); r = w.node('Family_' + M); mouths = [(m.at(f'mouth_{i}'), np.linalg.norm(m.nodes[f'mouth_{i}']['world'][:3, 0])) for i in range(1, TANKS[M] + 1)]; tanks = []; ids = {}
    order = [k for k in ('body', 'vat_glass', 'vat_goo', 'vat_neon', 'screen_face', 'turret_yaw', 'rack', 'rotor') if k in m.nodes]
    for nm in order:
        nd = m.nodes[nm]; T = nd['tri']; mv = nm in layout.TURN; X = nd['world']; inv = np.linalg.inv(X) if mv else np.eye(4); loc = lambda P: P @ inv[:3, :3].T + inv[:3, 3]; dr = lambda N: N @ X[:3, :3] if mv else N
        if nm in layout.PAINT:
            P = [x for x in L if x['M'] == M and x['node'] == nm and not (M == 'Laser' and len(x['T']) == 52)]
            if nm == 'body': fan = [x for x in P if emblem.old(x['T'], M)]; assert len(fan) == 6, (M, len(fan)); P = [x for x in P if not any(x is y for y in fan)]; emblem.trim(P, M); ft = next(x['T'] for x in fan if len(x['T']) == 28).reshape(-1, 3); near = np.concatenate([x['T'] for x in P if emblem.shell_rule(x['T'], M) == 'coupling']).reshape(-1, 3); fo = (ft.min(0) + ft.max(0)) / 2; top = max((x['T'].reshape(-1, 3) @ emblem.U).max() for x in P if emblem.shell_rule(x['T'], M) == 'frame'); fo = fo + emblem.U * (top - .01 - (fo @ emblem.U - .085)); q = np.concatenate([x['T'].reshape(-1, 3) for x in P if emblem.shell_rule(x['T'], M) not in ('frame', 'ring', 'foot', 'rib')]); u = (q - fo) @ emblem.U; k = (np.abs(q[:, 0]) < .8) & (u > .2) & (u < 1.7); EM = emblem.mesh(fo, max((near @ emblem.F).max(), (q[k] @ emblem.F).max() if k.any() else -9),   # in front of whatever stands behind it
                (.80 if M == 'Rocket_T3' else 1) * emblem.SIZE)
            T = np.concatenate([x['T'] for x in P]); N = np.concatenate([x['cn'] for x in P]); uv = np.concatenate([x['uv'] for x in P]); u2 = np.zeros((len(T), 3, 2))
            if nm == 'body': T = np.concatenate([T, EM[0]]); N = np.concatenate([N, np.repeat(fnormal(EM[0])[:, None], 3, 1)]); uv = np.concatenate([uv, EM[1]]); u2 = np.zeros((len(T), 3, 2))
            if nm == 'body' and mouths:
                for t, (c, dia) in enumerate(mouths):
                    for b in range(6):
                        for x in L:
                            if x['M'] == 'Iris' and x['node'] == f'blade_{b + 1}': T = np.concatenate([T, x['T'] * dia + c]); N = np.concatenate([N, x['cn']]); uv = np.concatenate([uv, x['uv']]); u2 = np.concatenate([u2, np.tile([t + 1., b], (len(x['T']), 3, 1))])
            me = w.mesh(loc(T), dr(N), uv, u2 if nm == 'body' else None, 0)
        elif nm == 'screen_face': T, N, uv = screen(T); c = (T.reshape(-1, 3).min(0) + T.reshape(-1, 3).max(0)) / 2; ids[nm] = w.node(nm, r, mesh=w.mesh(T - c, N, uv, None, 4), translation=c); continue
        elif nm == 'vat_goo':
            S = shells(T); uv = np.zeros((len(T), 3, 2))
            for s in range(S.max() + 1): k = S == s; q = T[k].reshape(-1, 3); lo, hi = q.min(0), q.max(0); uv[k] = (lo[1], hi[1]); tanks.append([round(float(v), 3) for v in ((lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2, min(hi[0] - lo[0], hi[2] - lo[2]) / 2, lo[1], hi[1])])
            T, uv = slice_goo(T, uv); from paint import corner_normals; 
            if M == 'Laser': GT, GU = resize.gem(); T = np.concatenate([T, GT]); uv = np.concatenate([uv, GU])     # the diamond glows in the player's colour
            if M == 'Juicer': c = m.at('bowl'); k = np.hypot(T.mean(1)[:, 0] - c[0], T.mean(1)[:, 2] - c[2]) < 2.3; uv[k] = uv[k][..., 1:]
            N = corner_normals(T, 50); q = np.arange(len(T)) >= len(T) - len(GT) if M == 'Laser' else np.zeros(len(T), bool); N[q] = fnormal(T[q])[:, None]; me = w.mesh(T, N, uv, None, 2)
        else: from paint import corner_normals; me = w.mesh(T, corner_normals(T, 50), np.zeros((len(T), 3, 2)), None, SLOT[nm])
        if nm == 'rack': Y = np.linalg.inv(m.nodes['turret_yaw']['world']) @ X; q = Y[:3, :3]; a = np.arctan2(q[2, 1], q[1, 1]); ids[nm] = w.node(nm, ids['turret_yaw'], mesh=me, translation=Y[:3, 3], rotation=[np.sin(a / 2), 0, 0, np.cos(a / 2)])
        else: ids[nm] = w.node(nm, r, mesh=me, translation=X[:3, 3] if mv else None)
    for nm, nd in m.nodes.items():
        if nd['tri'] is not None or nd['up'] is None: continue
        if nd['up'] == 'rack': w.node(nm, ids['rack'], translation=(np.linalg.inv(m.nodes['rack']['world']) @ nd['world'])[:3, 3])
        else: w.node(nm, r, translation=nd['world'][:3, 3], scale=[float(np.linalg.norm(nd['world'][:3, 0]))] * 3)
    w.save(f'{O}/{FILE.get(M, M)}.glb'); n = sum(a['count'] // 3 for me in w.meshes for a in [w.ac[me['primitives'][0]['indices']]])
    e = m.at('emitter') if M == 'Laser' else None; b = m.nodes['bowl']['world'] if M == 'Juicer' else None; rim = None
    if M == 'Juicer': q = m.tri('body').reshape(-1, 3); q = q[np.abs(np.hypot(q[:, 0] - b[0, 3], q[:, 2] - b[2, 3]) - np.linalg.norm(b[:3, 0]) / 2) < .5]; rim = float(q[:, 1].max())
    data[M] = dict(mouths=[[*[round(float(v), 4) for v in c], round(float(x), 4)] for c, x in mouths], tanks=tanks, bowl=None if b is None else [*[round(float(v), 3) for v in b[:3, 3]], round(float(np.linalg.norm(b[:3, 0])), 3), round(rim, 3)]); print('BUILT', M, n, 'triangles with irises,', os.path.getsize(f'{O}/{FILE.get(M, M)}.glb') // 1024, 'KB')
g = lambda v: 'null' if v is None else str(v) if not isinstance(v, dict) else '{' + ', '.join(f'"{k}": {g(x)}' for k, x in v.items()) + '}'
open(f'{G}/scripts/family_data.gd', 'w', newline='\n').write('class_name FamilyData\n## Written by tools/family/build.py: never by hand. mouths = [x, y, z, inner diameter] per tank, tanks = [x, z, radius, lowest, highest goo], bowl = [x, y, z, inner diameter, rim height].\n' + f'const IRIS_ANGLE := {np.radians(ANGLE):.4f}\nconst IRIS_SHRINK := {SHRINK}\nconst HINGE := [' + ', '.join('Vector3(%.4f, %.4f, %.4f)' % tuple(h) for h in hinge) + ']\nconst M := {\n' + ''.join(f'\t"{k}": {g(v)},\n' for k, v in data.items()) + '}\n')
