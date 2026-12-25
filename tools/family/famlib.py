"""famlib.py: read / write GLBs of the machine family (numpy only)."""
import json, struct, os, numpy as np
MACHINES = ["Vat_T1", "Vat_T2", "Vat_T3", "Vat_T4", "Rocket_T1", "Rocket_T2", "Rocket_T3", "Laser", "Juicer"]
TANKS = dict(Vat_T1=2, Vat_T2=3, Vat_T3=4, Vat_T4=5, Rocket_T1=1, Rocket_T2=2, Rocket_T3=4, Laser=2, Juicer=0)
TUBES = dict(Rocket_T1=1, Rocket_T2=2, Rocket_T3=4)
LIMIT = dict(Vat_T1=4500, Vat_T2=5500, Vat_T3=7000, Vat_T4=8000, Rocket_T1=4500, Rocket_T2=5500, Rocket_T3=6800, Laser=5000, Juicer=5000, Rocket_missile=300, Iris=150)
SIZE = dict(Vat_T1=(6.9, 6.8, 4.82), Vat_T2=(6.9, 6.8, 5.88), Vat_T3=(6.9, 6.8, 5.83), Vat_T4=(6.9, 6.8, 6.31), Rocket_T1=(6.1, 6.05, 5.75), Rocket_T2=(7.5, 7.7, 6.15), Rocket_T3=(7.5, 7.7, 6.79), Laser=(7.5, 6.2, 7.2), Juicer=(9.4, 7.0, 6.0))
CT = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)

def acc(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(CT[a['componentType']]); n = NC[a['type']]; off = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or t.itemsize * n
    raw = np.lib.stride_tricks.as_strided(np.frombuffer(b, 'u1', offset=off, count=st * (a['count'] - 1) + t.itemsize * n), (a['count'], t.itemsize * n), (st, 1))
    return np.ascontiguousarray(raw).view(t).reshape(a['count'], n)

def mat(n):
    if 'matrix' in n: return np.array(n['matrix'], float).reshape(4, 4).T
    x, y, z, w = n.get('rotation', [0, 0, 0, 1]); m = np.eye(4)
    m[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) * np.array(n.get('scale', [1, 1, 1])); m[:3, 3] = n.get('translation', [0, 0, 0]); return m

class Model:
    """nodes: name -> dict(world 4x4, up = parent's name, tri = [T,3,3] world or None, nrm)"""
    def __init__(s, path):
        b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); b = b[28 + n:]; s.path, s.json, s.nodes = path, j, {}
        def go(i, m, up):
            nd = j['nodes'][i]; m = m @ mat(nd); name = nd.get('name', str(i)); T, N = [], []
            if 'mesh' in nd:
                for p in j['meshes'][nd['mesh']]['primitives']:
                    P = acc(j, b, p['attributes']['POSITION']).astype(float) @ m[:3, :3].T + m[:3, 3]; I = acc(j, b, p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(P)); T.append(P[I].reshape(-1, 3, 3))
                    if 'NORMAL' in p['attributes']: q = acc(j, b, p['attributes']['NORMAL']).astype(float) @ np.linalg.inv(m[:3, :3]); q /= np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9); N.append(q[I].reshape(-1, 3, 3))
                    else: N.append(np.repeat(fnormal(T[-1])[:, None], 3, 1))
            s.nodes[name] = dict(world=m, up=up, tri=np.concatenate(T) if T else None, nrm=np.concatenate(N) if N else None)
            for c in nd.get('children', []): go(c, m, name)
        for r in j['scenes'][j.get('scene', 0)]['nodes']: go(r, np.eye(4), None)
    def tri(s, name): return s.nodes[name]['tri'] if name in s.nodes and s.nodes[name]['tri'] is not None else np.zeros((0, 3, 3))
    def all(s, skip=()): return np.concatenate([d['tri'] for k, d in s.nodes.items() if d['tri'] is not None and k not in skip])
    def at(s, name): return s.nodes[name]['world'][:3, 3]

def fnormal(T):
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

def weld(T, eps=1e-4):
    _, inv = np.unique(np.round(T.reshape(-1, 3) / eps).astype(np.int64), axis=0, return_inverse=True); return inv.reshape(-1, 3)

def shells(T, eps=1e-4):
    """shell number per triangle: triangles joined by welded corners"""
    if not len(T): return np.zeros(0, int)
    F = weld(T, eps); l = np.arange(F.max() + 1)
    while True:
        m = l[F].min(1); k = l.copy()
        for i in range(3): np.minimum.at(k, F[:, i], m)
        k = k[k]
        if (k == l).all(): break
        l = k
    return np.unique(l[F[:, 0]], return_inverse=True)[1]

def open_edges(T):
    """(edges with one face, edges used twice the same way, edges with more than two faces)"""
    F = weld(T); F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); S = np.sort(E, 1)
    _, inv, c = np.unique(S, axis=0, return_inverse=True, return_counts=True); fw = np.zeros(len(c)); np.add.at(fw, inv.ravel(), np.where(E[:, 0] < E[:, 1], 1, -1)); return int((c == 1).sum()), int(((c == 2) & (fw != 0)).sum()), int((c > 2).sum())

def volume(T): return float(np.einsum('ij,ij->i', T[:, 0], np.cross(T[:, 1], T[:, 2])).sum() / 6)

class Writer:
    def __init__(s, mats): s.b = bytearray(); s.bv, s.ac, s.meshes, s.nodes, s.mats = [], [], [], [], mats
    def put(s, a, typ, target, mm=False):
        s.b += b'\0' * (-len(s.b) % 4); s.bv.append(dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes, target=target)); s.b += a.tobytes()
        d = dict(bufferView=len(s.bv) - 1, componentType={'f4': 5126, 'u2': 5123, 'u4': 5125}[a.dtype.str[1:]], count=a.size if typ == 'SCALAR' else len(a), type=typ)
        if mm: d['min'], d['max'] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
        s.ac.append(d); return len(s.ac) - 1
    def mesh(s, T, N, U=None, U2=None, m=0):
        """triangle corners [T,3,k] -> mesh number (equal corners shared)"""
        c = [T.reshape(-1, 3).round(5), N.reshape(-1, 3).round(3)] + [u.reshape(-1, 2).round(6) for u in (U, U2) if u is not None]
        q, inv = np.unique(np.concatenate(c, 1), axis=0, return_inverse=True); I = inv.ravel(); I = I.astype('<u2' if len(q) < 65536 else '<u4'); at = dict(POSITION=s.put(q[:, :3].astype('<f4'), 'VEC3', 34962, True), NORMAL=s.put(q[:, 3:6].astype('<f4'), 'VEC3', 34962)); k = 6
        for nm, u in (('TEXCOORD_0', U), ('TEXCOORD_1', U2)):
            if u is not None: at[nm] = s.put(q[:, k:k + 2].astype('<f4'), 'VEC2', 34962); k += 2
        p = dict(attributes=at, indices=s.put(I, 'SCALAR', 34963))
        if s.mats: p['material'] = m
        s.meshes.append(dict(primitives=[p])); return len(s.meshes) - 1
    def node(s, name, up=None, **kw):
        s.nodes.append(dict(name=name, **{k: ([float(x) for x in v] if k != 'mesh' else v) for k, v in kw.items() if v is not None})); i = len(s.nodes) - 1
        if up is not None: s.nodes[up].setdefault('children', []).append(i)
        return i
    def save(s, path, root=0):
        s.b += b'\0' * (-len(s.b) % 4); d = dict(asset=dict(version="2.0", generator="ooze tools/family"), scene=0, scenes=[dict(nodes=[root])], nodes=s.nodes, meshes=s.meshes, accessors=s.ac, bufferViews=s.bv, buffers=[dict(byteLength=len(s.b))])
        if s.mats: d['materials'] = s.mats
        t = json.dumps(d).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(t) + len(s.b)) + struct.pack('<I', len(t)) + b'JSON' + t + struct.pack('<I', len(s.b)) + b'BIN\0' + bytes(s.b))
