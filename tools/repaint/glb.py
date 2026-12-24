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
                         lpos=pos, lnrm=nr, pos=pos @ m[:3, :3].T + m[:3, 3], nrm=nr @ np.linalg.inv(m[:3, :3]))
                g['nrm'] /= np.maximum(np.linalg.norm(g['nrm'], axis=1, keepdims=True), 1e-9)
                g['uv'] = _acc(j, bn, at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else None
                g['uv2'] = _acc(j, bn, at['TEXCOORD_1']).astype(float) if 'TEXCOORD_1' in at else None
                g['idx'] = _acc(j, bn, p['indices']).reshape(-1, 3).astype(int)
                out.append(g)
        for c in nd.get('children', []):
            walk(c, m, chain)
    for r in j['scenes'][j.get('scene', 0)]['nodes']:
        walk(r, np.eye(4), [])
    return out

def kind(g):
    m = g['mat']; return 'pipe' if m.startswith('KIT_pipe') else 'barrel' if m.startswith('KIT_barrel') else 'body'

def painted(g, unit=False):
    m = g['mat']; return unit or m.startswith(('KIT_pipe', 'KIT_barrel')) or '_BODY_painted' in m or '_ATLAS' in m

def turns(g):
    return any(k in c for c in g['chain'] for k in ('turret_yaw', 'head_pivot', 'spinner', 'rotor', 'sprinkler'))
