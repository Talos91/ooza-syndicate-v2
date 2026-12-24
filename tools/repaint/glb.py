"""Small GLB reader (numpy): every primitive in world space with its node, material, UV sets. Read-only."""
import json, struct, numpy as np
CT = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def _acc(j, bn, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    t = np.dtype(CT[a['componentType']]); n = NC[a['type']]
    off = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or t.itemsize * n
    raw = np.lib.stride_tricks.as_strided(np.frombuffer(bn, 'u1', offset=off, count=st * (a['count'] - 1) + t.itemsize * n),
                                          (a['count'], t.itemsize * n), (st, 1))
    d = np.ascontiguousarray(raw).view(t).reshape(a['count'], n)
    if a.get('normalized'):
        d = d.astype('f4') / np.iinfo(t).max
    return d

def _mat(n):
    if 'matrix' in n:
        return np.array(n['matrix'], float).reshape(4, 4).T
    m = np.eye(4); x, y, z, w = n.get('rotation', [0, 0, 0, 1]); s = n.get('scale', [1, 1, 1])
    r = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    m[:3, :3] = r * np.array(s); m[:3, 3] = n.get('translation', [0, 0, 0]); return m

def load(path):
    """-> list of dict(node, chain, mat, pos, nrm, uv, uv2, idx)"""
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n]); bn = b[20 + n + 8:]
    out = []
    def walk(i, m, chain):
        nd = j['nodes'][i]; m = m @ _mat(nd); chain = chain + [nd.get('name', str(i))]
        if 'mesh' in nd:
            for p in j['meshes'][nd['mesh']]['primitives']:
                at = p['attributes']; pos = _acc(j, bn, at['POSITION']).astype(float)
                nr = _acc(j, bn, at['NORMAL']).astype(float)
                g = dict(node=nd['name'], chain=chain, mat=j['materials'][p['material']]['name'], prim=p,
                         m=m, lpos=pos, lnrm=nr, pos=pos @ m[:3, :3].T + m[:3, 3], nrm=nr @ np.linalg.inv(m[:3, :3]))
                g['nrm'] /= np.maximum(np.linalg.norm(g['nrm'], axis=1, keepdims=True), 1e-9)
                g['uv'] = _acc(j, bn, at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else None
                g['uv2'] = _acc(j, bn, at['TEXCOORD_1']).astype(float) if 'TEXCOORD_1' in at else None
                g['idx'] = _acc(j, bn, p['indices']).reshape(-1, 3).astype(int)
                out.append(g)
        for c in nd.get('children', []):
            walk(c, m, chain)
    for r in j['scenes'][j.get('scene', 0)]['nodes']:
        walk(r, np.eye(4), [])
    if 'kit3' in path.replace('\\', '/').split('/'):
        for g in out: round_drums(g)
    return out

def round_drums(g):
    """The low drums of a structure (lids, ribs, feet) get 32 sides instead of 16: rim edges are split and the new corner goes out to the circle. In memory only."""
    if not painted(g) or kind(g) != 'body' or turns(g): return
    P = g['pos'][g['idx']]; u, inv = np.unique(np.round(P.reshape(-1, 3), 3), axis=0, return_inverse=True); F = inv.reshape(-1, 3)
    l = np.arange(len(u))                                          # shells, plain numpy: Blender has no scipy
    while True:
        k = l.copy(); m = l[F].min(1)
        for i in range(3): np.minimum.at(k, F[:, i], m)
        if (k == l).all(): break
        l = k
    ts = l[F[:, 0]]
    keys = [k for k in ('pos', 'nrm', 'uv', 'uv2') if g[k] is not None]; C = {k: g[k][g['idx']] for k in keys}; drop = np.zeros(len(F), bool); new = {k: [] for k in keys}
    for s in np.unique(l):
        V = u[l == s]; lo, hi = V.min(0), V.max(0); e = hi - lo; c = (lo + hi) / 2
        if not (2.2 < e[0] < 2.7 and abs(e[0] - e[2]) < .2 and e[1] < .2 and hi[1] < 1.3 and abs(c[0]) > 1.5): continue
        ang = np.unique(np.round(np.degrees(np.arctan2(V[:, 2] - c[2], V[:, 0] - c[0])))) 
        if not 12 <= len(ang) <= 18: continue
        for t in np.where(ts == s)[0]:
            q = C['pos'][t]; r = np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]); a = np.arctan2(q[:, 2] - c[2], q[:, 0] - c[0]); poly = []
            side = abs(np.cross(q[1] - q[0], q[2] - q[0])[1]) < 1e-3
            N = {k: C[k][t].copy() for k in keys}
            if side: N['nrm'] = np.stack([(q[:, 0] - c[0]) / r, 0 * r, (q[:, 2] - c[2]) / r], 1)
            for i in range(3):
                k2 = (i + 1) % 3; poly.append({k: N[k][i] for k in keys}); d = abs((a[k2] - a[i] + np.pi) % (2 * np.pi) - np.pi)
                if abs(q[i, 1] - q[k2, 1]) < .004 and min(r[i], r[k2]) > .4 * e[0] and .2 < d < .6:
                    m = {k: (N[k][i] + N[k][k2]) / 2 for k in keys}; h = m['pos'][[0, 2]] - c[[0, 2]]; m['pos'][[0, 2]] = c[[0, 2]] + h / np.linalg.norm(h) * (r[i] + r[k2]) / 2
                    m['nrm'] /= max(np.linalg.norm(m['nrm']), 1e-9); poly.append(m)
            if len(poly) == 3 and not side: continue
            drop[t] = True; st = next((i for i in range(len(poly)) if len(poly) > 3 and np.linalg.norm(np.cross(poly[i - 1]['pos'] - poly[i]['pos'], poly[(i + 1) % len(poly)]['pos'] - poly[i]['pos'])) > 0 and any(poly[i][k] is not None and not any(np.allclose(poly[i]['pos'], x) for x in q) for k in ('pos',))), 0)
            poly = poly[st:] + poly[:st]                                # fan from a new corner: no thin leftovers
            for i in range(1, len(poly) - 1):
                for k in keys: new[k].append([poly[0][k], poly[i][k], poly[i + 1][k]])
    if not drop.any(): return
    for k in keys: g[k] = np.concatenate([C[k][~drop], np.array(new[k])]).reshape(-1, C[k].shape[-1])
    M = np.linalg.inv(g['m']); g['lpos'] = g['pos'] @ M[:3, :3].T + M[:3, 3]; g['lnrm'] = g['nrm'] @ g['m'][:3, :3]; g['lnrm'] /= np.maximum(np.linalg.norm(g['lnrm'], axis=1, keepdims=True), 1e-9)
    g['idx'] = np.arange(len(g['pos'])).reshape(-1, 3)

def kind(g):
    m = g['mat']; return 'pipe' if m.startswith('KIT_pipe') else 'barrel' if m.startswith('KIT_barrel') else 'body'

def painted(g, unit=False):
    m = g['mat']; return unit or m.startswith(('KIT_pipe', 'KIT_barrel')) or '_BODY_painted' in m or '_ATLAS' in m

def turns(g):
    return any(k in c for c in g['chain'] for k in ('turret_yaw', 'head_pivot', 'spinner', 'rotor', 'sprinkler'))
