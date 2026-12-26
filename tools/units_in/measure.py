"""The openings of today's machines, measured from their models (stand-ins until Astra's models carry mouth_1..n / bowl nodes).
python tools/units_in/measure.py  -> prints one line per tank: centre x z, inner radius, height of the lid over it, rim box of the machine."""
import json, struct, sys, os
import numpy as np
T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def load(path):
    b = open(path, 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + L]); buf = b[28 + L:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; n = N[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        t = np.dtype(T[a['componentType']]); st = v.get('byteStride', 0) or t.itemsize * n
        raw = np.frombuffer(buf, np.uint8, count=st * (a['count'] - 1) + t.itemsize * n, offset=o)
        r = np.lib.stride_tricks.as_strided(raw, (a['count'], t.itemsize * n), (st, 1)).copy().view(t).reshape(a['count'], n)
        if a.get('normalized'): r = r / np.iinfo(t).max
        return r.astype(np.float64) if t.kind == 'f' or a.get('normalized') else r
    def mat(n):
        if 'matrix' in n: return np.array(n['matrix']).reshape(4, 4).T
        x, y, z, w = n.get('rotation', [0, 0, 0, 1]); s = n.get('scale', [1, 1, 1]); m = np.eye(4)
        m[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) * s
        m[:3, 3] = n.get('translation', [0, 0, 0]); return m
    out = []
    def walk(i, M):
        n = j['nodes'][i]; M = M @ mat(n)
        if 'mesh' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                v = acc(p['attributes']['POSITION'])[:, :3].astype(float); f = acc(p['indices']).reshape(-1, 3).astype(int)
                out.append((n.get('name', ''), j['materials'][p['material']]['name'] if 'material' in p else '', (M @ np.c_[v, np.ones(len(v))].T).T[:, :3], f))
        for c in n.get('children', []): walk(c, M)
    for r in j['scenes'][j.get('scene', 0)]['nodes']: walk(r, np.eye(4))
    return out

def parts(v, f):
    _, w = np.unique(np.round(v, 3), axis=0, return_inverse=True); w = w.ravel(); p = list(range(w.max() + 1))
    def root(a):
        while p[a] != a: p[a] = p[p[a]]; a = p[a]
        return a
    for a, b, c in w[f]: p[root(a)] = root(b); p[root(b)] = root(c)
    g = {}
    for i, k in enumerate(w): g.setdefault(root(k), []).append(i)
    return [v[i] for i in g.values()]

def top(tris, x, z):
    """highest surface over (x, z)"""
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    d = (b[:, 2]-c[:, 2])*(a[:, 0]-c[:, 0]) + (c[:, 0]-b[:, 0])*(a[:, 2]-c[:, 2]); ok = np.abs(d) > 1e-9; d = np.where(ok, d, 1)
    u = ((b[:, 2]-c[:, 2])*(x-c[:, 0]) + (c[:, 0]-b[:, 0])*(z-c[:, 2])) / d; w = ((c[:, 2]-a[:, 2])*(x-c[:, 0]) + (a[:, 0]-c[:, 0])*(z-c[:, 2])) / d
    ok &= (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
    return (u*a[:, 1] + w*b[:, 1] + (1-u-w)*c[:, 1])[ok].max() if ok.any() else 0.0

if __name__ == '__main__':
    R = os.path.join(os.path.dirname(__file__), '..', '..', 'assets')
    F = ['repaint/VatT1', 'repaint/VatT2', 'repaint/VatT3', 'low_structures/VatT4', 'repaint/GooGatling_T1', 'repaint/GooGatling_T2', 'repaint/GooGatling_T3', 'low_structures/Laser', 'low_structures/Juicer'] + sys.argv[1:]
    for k in F:
        P = load(os.path.join(R, k + '.glb')); tris = np.concatenate([v[f] for _, _, v, f in P])
        print(k, 'box x %.2f z %.2f..%.2f top %.2f' % (np.abs(tris[..., 0]).max(), tris[..., 2].min(), tris[..., 2].max(), tris[..., 1].max()))
        for name, m, v, f in P:
            if 'vat_goo' not in m.lower(): continue
            for q in parts(v, f):
                lo, hi = q.min(0), q.max(0)
                r = min(hi[0]-lo[0], hi[2]-lo[2]) / 2
                if r < .5: continue
                c = (lo + hi) / 2; h = [top(tris, c[0]+r*e*np.cos(t), c[2]+r*e*np.sin(t)) for e in (0, .4, .7) for t in np.arange(0, 6.28, .785)]
                print('   %-34s x %6.2f z %6.2f r %.2f goo %.2f..%.2f | lid %.2f (%.2f..%.2f)' % (name[:34], c[0], c[2], r, lo[1], hi[1], np.median(h), min(h), max(h)))
