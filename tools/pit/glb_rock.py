"""Read the rock vertices (world, Godot axes, GLB units = Blender metres) of the MAP r1 pit GLB. numpy only."""
import json, struct, sys
import numpy as np

def _mat(n):
    if 'matrix' in n:
        return np.array(n['matrix'], dtype=float).reshape(4, 4).T
    t = np.eye(4)
    if 'scale' in n:
        t = t @ np.diag(list(n['scale']) + [1.0])
    if 'rotation' in n:
        x, y, z, w = n['rotation']
        r = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
        R = np.eye(4); R[:3, :3] = r; t = R @ t
    if 'translation' in n:
        T = np.eye(4); T[:3, 3] = n['translation']; t = T @ t
    return t

def load(path):
    b = open(path, 'rb').read()
    jl = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20+jl])
    bin0 = 20 + jl + 8
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
        off = bin0 + bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        n = {'VEC3': 3, 'VEC2': 2, 'SCALAR': 1, 'VEC4': 4}[a['type']]
        dt = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]
        return np.frombuffer(b, dtype=dt, count=a['count']*n, offset=off).reshape(-1, n) if n > 1 else np.frombuffer(b, dtype=dt, count=a['count'], offset=off)
    out = {}
    def walk(ni, parent):
        n = j['nodes'][ni]; m = parent @ _mat(n)
        if 'mesh' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                mat = j['materials'][p['material']]['name'] if 'material' in p else ''
                v = acc(p['attributes']['POSITION']).astype(float)
                w = (m @ np.c_[v, np.ones(len(v))].T).T[:, :3]
                out.setdefault(mat, []).append(w)
        for c in n.get('children', []):
            walk(c, m)
    for r in j['scenes'][j.get('scene', 0)]['nodes']:
        walk(r, np.eye(4))
    return {k: np.vstack(v) for k, v in out.items()}

if __name__ == '__main__':
    d = load(sys.argv[1])
    for k, v in d.items():
        print(k, len(v), v.min(0).round(2), v.max(0).round(2))
