"""build.py <work dir> <game root>: assets/dynamo/Dynamo_*.glb and scripts/dynamo_data.gd (same mesh names and materials as tools/family/build.py writes)."""
import sys, os, re, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H, '..', 'family')); from famlib import *; from paint import corner_normals
W, G = sys.argv[1:3]; sys.argv = ['shape.py', G, W]; sys.path.insert(0, H); import shape as D, machines
MATS = [dict(name=n, pbrMetallicRoughness=dict(baseColorFactor=c, metallicFactor=0, roughnessFactor=.5), **x) for n, c, x in (('RP_BODY_family', [.3, .32, .35, 1], {}), ('VAT_Glass_family', [.6, .75, .8, .08], dict(alphaMode='BLEND')), ('VAT_Goo_family', [1, .01, .407, 1], dict(emissiveFactor=[.8, .008, .326])), ('VAT_Neon_family', [1, .01, .407, 1], dict(emissiveFactor=[.8, .008, .326])), ('Face_num_family', [0, 0, 0, 1], {}), ('FAN_Blur_family', [.2, .2, .2, .5], dict(alphaMode='BLEND')))]
d = np.load(f'{W}/shape.npz'); UV = np.load(f'{W}/bake.npz')['uv'].copy(); UV[..., 1] = 1 - UV[..., 1]; nrm = np.zeros_like(d['T'])
for p in np.unique(d['part']): k = d['part'] == p; nrm[k] = corner_normals(d['T'][k], 38)
def raw(file, name):
    """(positions, normals, uv, uv2) of one mesh of today's machine as they lie in its file, and the file's nodes"""
    b = open(f'{G}/assets/family/{file}.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bb = b[28 + n:]; nd = next(x for x in j['nodes'] if x['name'] == name); me = j['meshes'][nd['mesh']]['primitives'][0]; I = acc(j, bb, me['indices']).ravel().astype(int); a = lambda k, c: acc(j, bb, me['attributes'][k]).astype(float)[I].reshape(-1, 3, c) if k in me['attributes'] else None
    return a('POSITION', 3), a('NORMAL', 3), a('TEXCOORD_0', 2), a('TEXCOORD_1', 2), nd, j['nodes']
face = raw('Vat_T4', 'screen_face'); f = lambda v: '[' + ', '.join('%g' % round(float(x), 4) if x % 1 else '%.1f' % x for x in v) + ']'; rows = []
for M, s in machines.SPEC.items():
    w = Writer(MATS); r = w.node(f'Family_{M}'); A = machines.assemble(d, M); TK, sc, dy = [a[:2] for a in s['tanks']], s['sc'], s['dy']; up = [machines.low(s, a) - dy for a in s['tanks']]; nt = len(TK); many = lambda q, y: np.concatenate([q + np.stack([0 * q[..., 0] + x, h * (q[..., 1] > y), 0 * q[..., 0] + z], -1) for (x, z), h in zip(TK, up)]); same = lambda q: np.tile(q, (nt, 1, 1))
    def mesh(node, inv=None):
        L = [a for a in A if a[4] == node]; k = np.concatenate([a[1] for a in L]); T = np.concatenate([a[2] for a in L]); N = np.concatenate([corner_normals(a[2], 38) if a[0].startswith('fan') else nrm[a[1]] for a in L])
        if inv is not None: T = T @ inv[:3, :3].T + inv[:3, 3]; N = N @ inv[:3, :3].T
        return w.mesh(T, N, UV[k], np.repeat(np.concatenate([a[3] for a in L])[:, None], 3, 1), 0)
    w.node('body', r, mesh=mesh('body'))
    drum = s['lid'] == 'drum'; ns = 36 if drum else D.N; gr, g0, g1 = machines.DRUMS[M]['glass'] if drum else D.GLASS; q = D.lathe([(gr * sc, g0 + .004), (gr * sc, g1 + dy - .004)], ns); w.node('vat_glass', r, mesh=w.mesh(many(q, 1.5), same(corner_normals(q, 50)), np.zeros((nt * len(q), 3, 2)), None, 1))
    gr, g0, _ = D.GOO; gr = machines.DRUMS[M]['goo'] if drum else gr * sc; g1 = s['goo']; lv = list(np.arange(g0, g1 - .2, 1.25)) + [g1]; q = D.lathe([(gr, y) for y in lv] + [(gr * .80, g1), (0, g1)], ns); goo = [many(q, g1 - .01), same(corner_normals(q, 50)), np.concatenate([np.tile(np.array([g0, g1 + h]), (len(q), 3, 1)) for h in up]), same(q[..., [0, 2]] / gr)]
    def wide(T):                                                              # the gem grows with its tower
        w = machines.DRUMS[M].get('tower', 1) if drum else 1; c = np.array([s['tanks'][0][0], T[..., 1].min(), s['tanks'][0][1]]); return (T - c) * [w, 1 + (w - 1) / 2, w] + c
    gem = np.array([0, 0, .42]) + (machines.DRUMS[M]['shift'] if drum else 0)
    if M == 'Dynamo_Laser_Vat':                                                    # the shader's marks: 300 + n = the light under coil n + 1, 400 = the crystal
        gl = np.concatenate(D.LGLOW); lv = np.repeat(np.arange(4), [len(q) for q in D.LGLOW]); gm = D.LGEM; flat = np.repeat(fnormal(gm)[:, None], 3, 1); flat = flat / np.linalg.norm(flat, axis=-1, keepdims=True)
        goo = [np.concatenate([a, *b]) for a, b in zip(goo, ((gl, gm), (corner_normals(gl, 50), flat), (np.tile((300. + lv)[:, None, None], (1, 3, 2)), np.full((len(gm), 3, 2), 400.)), (np.zeros((len(gl), 3, 2)), np.zeros((len(gm), 3, 2)))))]
    elif s['src'] == 'Laser':                                                        # the diamond: today's, as it is
        o = raw(s['src'], 'vat_goo'); S = shells(o[0]); k = np.isin(S, [i for i in range(S.max() + 1) if abs(o[0][S == i].reshape(-1, 3).mean(0)[0]) < .3]); goo = [np.concatenate([a, b]) for a, b in zip(goo, (wide(o[0][k] + gem), o[1][k], o[2][k], o[3][k] if o[3] is not None else np.zeros((k.sum(), 3, 2))))]
    w.node('vat_goo', r, mesh=w.mesh(*goo, 2)); q = machines.neon(d, M); w.node('vat_neon', r, mesh=w.mesh(q, corner_normals(q, 50), np.zeros((len(q), 3, 2)), None, 3))
    w.node('screen_face', r, mesh=w.mesh(face[0], face[1], face[2], None, 4), translation=face[4]['translation'])
    if s['src']:                                                                   # what the game finds by name: turret and rack with their marks, the rotor, the bowl, the beam's start
        nodes = raw(s['src'], 'body')[5]
        def copy(i, up, m, shift):
            n = nodes[i]
            if s['turret'] == 4 and n['name'].startswith(('tube_', 'floor_')):          # the upper two move up a row, the middle row's two come after them
                n = dict(n); t0 = n['translation']; a, b = n['name'].split('_')
                if b in '34': n['translation'] = [*t0[:2], t0[2] - 2 * D.CELL]; w.node(f'{a}_{int(b) + 2}', up, translation=t0)
            m = m @ mat(n); kw = {k: n[k] for k in ('rotation', 'scale') if k in n}; t = np.array(n.get('translation', [0, 0, 0])) + shift; m2 = m.copy(); m2[:3, 3] += machines.UP if s['turret'] else machines.DRUMS[M]['shift'] if drum else 0; me = mesh(n['name'], np.linalg.inv(m2)) if 'mesh' in n else None; u = w.node(n['name'], up, mesh=me, translation=t, **kw); [copy(c, u, m, np.zeros(3)) for c in n.get('children', [])]
        for i, n in enumerate(nodes):
            if n['name'] in ('turret_yaw', 'rotor', 'bowl', 'emitter'): copy(i, r, np.eye(4), np.array(machines.UP if n['name'] == 'turret_yaw' else (np.array([0, 6.92, -1.02]) - n['translation'] if M == 'Dynamo_Laser_Vat' else gem) if n['name'] == 'emitter' else machines.DRUMS[M]['shift'] if drum else (0, 0, 0)))
    if M in machines.FAN:                                                          # what the eye sees of the racing blades: one soft disc, shown only at speed
        x, z = s['tanks'][0][:2]; q = D.lathe([(2.55, 3.72), (2.0, 3.745), (1.3, 3.765), (.68, 3.78)], 40); w.node('fan_blur', r, mesh=w.mesh(q, corner_normals(q, 60), q[..., [0, 2]] / 2.55, None, 5), translation=[x, 0, z])
    if s['cannon']:                                                                # turntable > breech > barrel > the goo in its mouth; the barrel's own y runs along it
        C = machines.CANNON[s['cannon']]; at = lambda p, R=np.eye(3): np.vstack([np.hstack([R, np.array(p, float)[:, None]]), [0, 0, 0, 1]]); TN = machines.TURN; pv = [0, C['pivot'], TN[2]]; RB = np.stack([D.AU, D.AX, D.EZ], 1); h = machines.TILT - np.pi / 2
        yaw = w.node('turret_yaw', r, mesh=mesh('turret_yaw', np.linalg.inv(at(TN))), translation=list(TN)); head = w.node('head_pivot', yaw, mesh=mesh('head_pivot', np.linalg.inv(at(pv))), translation=[0, C['pivot'] - TN[1], 0])
        bar = w.node('barrel', head, mesh=mesh('barrel', np.linalg.inv(at(pv, RB))), translation=[0, 0, 0], rotation=[0, 0, float(np.sin(h / 2)), float(np.cos(h / 2))])
        g = D.CGOO[s['cannon']]; two = lambda T, a, b: np.tile(np.array([a, b], float), (len(T), 3, 1)); nz = np.zeros      # the shader's marks: 100 + from / to = goo in a tube, 200 = a round piece
        ch, ba, sk = g['chamber'], g['ball'], g['sack'] - pv; w.node('muzzle_goo', bar, mesh=w.mesh(np.concatenate([ch, ba]), np.concatenate([corner_normals(ch, 50), corner_normals(ba, 80)]), np.concatenate([two(ch, 100 + g['low'], 100 + g['high']), two(ba, 200, 200)]), np.concatenate([ch, ba])[..., [0, 2]] / g['r'], 2))
        w.node('sack_goo', head, mesh=w.mesh(sk, corner_normals(sk, 80), two(sk, 200, 200), nz((len(sk), 3, 2)), 2)); lp = g['lamp'] - TN; w.node('mount_neon', yaw, mesh=w.mesh(lp, corner_normals(lp, 50), nz((len(lp), 3, 2)), None, 3)); w.node('claw_neon', bar, mesh=w.mesh(g['light'], corner_normals(g['light'], 50), nz((len(g['light']), 3, 2)), None, 3))
    iy = D.IRIS_Y + dy; op = s['lid'] == 'iris'
    if op: [w.node(f'mouth_{t + 1}', r, translation=[x, iy + up[t], z], scale=[D.MOUTH] * 3) for t, (x, z) in enumerate(TK)]
    ring = [[machines.DRUMS[M]['at'][0] + q * np.cos(np.radians(a)), machines.DRUMS[M]['bowl'][1] + .45, machines.DRUMS[M]['at'][1] + q * np.sin(np.radians(a)), wd] for q, wd, l in [machines.DRUMS[M]['ring']] for a in l] if drum and 'ring' in machines.DRUMS[M] else []; [w.node(f'mouth_{t + 1}', r, translation=q[:3], scale=[q[3]] * 3) for t, q in enumerate(ring)]
    p = f'{G}/assets/dynamo/{M}.glb'; w.save(p); ct = [w.ac[m['primitives'][0]['indices']]['count'] // 3 for m in w.meshes]; print('BUILT', M, ct, sum(ct), 'triangles', os.path.getsize(p) // 1024, 'KB')
    rows.append(f'\t"{M}": {{"mouths": [' + ', '.join(f([x, iy + h, z, D.MOUTH]) for (x, z), h in zip(TK, up) if op) + ', '.join(f(q) for q in ring) + '], "tanks": [' + ', '.join(f([x, z, gr, g0, g1 + h]) for (x, z), h in sorted(zip(TK, up))) + f'], "bowl": {f(machines.DRUMS[M]["bowl"]) if drum else "null"}}},')
open(f'{G}/scripts/dynamo_data.gd', 'w', newline='\n').write('class_name DynamoData\n## Written by tools/dynamo/build.py: never by hand. As FamilyData.M; wing = [hinge from the tank\'s middle, hinge height, degrees out], dial = the needle\'s pin.\n' + f'const WING := [{D.HINGE[0]}, {D.HINGE[1]}, {D.WING_OPEN}]\nconst DIAL := Vector3({D.DIAL[0][0]}, {D.DIAL[0][1]}, {D.DIAL[0][2]})\nconst M := {{\n' + '\n'.join(rows) + '\n}\n')
