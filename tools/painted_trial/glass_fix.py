"""glass_fix.py <in.glb> <out.glb>: standing tanks of the repainted vats and guns (2026-12-25, "error on the glass").
Goo: 6 cm inside the glass (its facet corners stood up to 1 cm outside). Glass: the lid hidden inside the cylinder and the dome's
buried lower half go; wall normals point straight out, tilting only towards the shoulder (repaint_glass fades its reflections by that tilt)."""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
GAP = 0.06
TILT = 0.36
b = bytearray(open(sys.argv[1], 'rb').read())
l = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + l]); O = 28 + l
N = j['nodes']; par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}
def M(i):
    n = N[i]; x, y, z, w = n.get('rotation', [0, 0, 0, 1])
    A = np.eye(4); A[:3, 3] = n.get('translation', [0, 0, 0])
    A[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) * np.array(n.get('scale', [1, 1, 1]))
    return M(par[i]) @ A if i in par else A
CT = {5126: '<f4', 5123: '<u2', 5125: '<u4'}
def view(i, n):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = CT[a['componentType']]; s = np.dtype(t).itemsize
    return np.ndarray((a['count'], n), t, b, O + v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', s * n), s))
def islands(V, I):
    u, inv = np.unique(np.round(V, 3), axis=0, return_inverse=True); inv = inv.ravel(); e = inv[I]
    g = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), (len(u), len(u)))
    return connected_components(g, False)[1][inv]
tanks = []; todo = []
for i, n in enumerate(N):
    if 'mesh' not in n or 'mag' in n['name'] or 'spindle' in n['name']: continue
    for p in j['meshes'][n['mesh']]['primitives']:
        m = j['materials'][p['material']]['name']
        if m.startswith('VAT_G'): todo.append((m.startswith('VAT_Glass'), M(i), p))
for glass, X, p in sorted(todo, key=lambda t: not t[0]):
    P = view(p['attributes']['POSITION'], 3); Q = view(p['attributes']['NORMAL'], 3); F = view(p['indices'], 1)
    V = P @ X[:3, :3].T + X[:3, 3]; R = np.linalg.inv(X[:3, :3]); I = F.reshape(-1, 3).astype(int); isl = islands(V, I)
    W = Q @ X[:3, :3].T; W /= np.linalg.norm(W, axis=1)[:, None]
    parts = [isl == k for k in range(isl.max() + 1)]
    if glass:                                             # cylinder and dome may be one island or two: group them by axis
        groups = []
        for s in parts:
            c = (V[s].min(0) + V[s].max(0)) / 2
            for g in groups:
                if np.hypot(*(g[0] - c)[[0, 2]]) < 0.15: g[1] |= s; break
            else: groups.append([c, s.copy()])
        for _, s in groups:
            c = (V[s].min(0) + V[s].max(0)) / 2; r = np.hypot(V[:, 0] - c[0], V[:, 2] - c[2]); low = V[s][:, 1].min()
            wide = s & (r > r[s].max() - 0.05); top = V[wide][:, 1].max() if V[wide][:, 1].max() > low + 0.1 else low
            cyl = V[wide][:, 1]; E = float(np.max(cyl[cyl < V[s][:, 1].max() - 0.3]))      # the shoulder: where the wall ends and the dome begins
            tanks.append((c, r[s].max(), low, E))
            Y = V[I][:, :, 1]; mine = s[I[:, 0]]; foot = Y < low + 0.02
            kill = mine & ((~foot.any(1) & (Y.max(1) <= E + 0.02)) | foot.all(1))
            I2 = F.reshape(-1, 3); I2[kill] = I2[kill][:, :1]
            d = np.stack([V[:, 0] - c[0], np.zeros(len(V)), V[:, 2] - c[2]], 1); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-4)[:, None]
            f = s & (V[:, 1] < low + 0.02); W[f] = d[f]
            g = s & (V[:, 1] >= low + 0.02) & (W[:, 1] < TILT); g |= s & (abs(V[:, 1] - E) < 0.02)
            W[g] = d[g] * np.sqrt(1 - TILT ** 2) + [0, TILT, 0]
            print('glass c=(%.2f %.2f) r=%.2f y %.2f..%.2f shoulder %.2f, %d of %d triangles hidden inside' % (c[0], c[2], r[s].max(), low, V[s][:, 1].max(), E, kill.sum(), mine.sum()))
        nn = W @ X[:3, :3]; Q[:] = nn / np.linalg.norm(nn, axis=1)[:, None]
    else:
        for s in parts:
            c = (V[s].min(0) + V[s].max(0)) / 2; c0, r0, low, E = min(tanks, key=lambda t: np.hypot(*(t[0] - c)[[0, 2]]))
            r = np.hypot(V[s][:, 0] - c[0], V[s][:, 2] - c[2]); k = (r0 - GAP) / r.max() * 0.995; U = V[s]
            U[:, 0] = c0[0] + (U[:, 0] - c[0]) * k; U[:, 2] = c0[2] + (U[:, 2] - c[2]) * k; U[:, 1] = np.maximum(U[:, 1], low + 0.02); V[s] = U
        P[:] = (V - X[:3, 3]) @ R.T
        a = j['accessors'][p['attributes']['POSITION']]; a['min'] = [float(x) for x in P.min(0)]; a['max'] = [float(x) for x in P.max(0)]
s = json.dumps(j, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
B = bytes(b[20 + l:]); out = b'glTF' + struct.pack('<II', 2, 20 + len(s) + len(B)) + struct.pack('<I', len(s)) + b'JSON' + s + B
open(sys.argv[2], 'wb').write(out)
