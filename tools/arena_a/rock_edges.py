"""ARENA A: the rock kit again (same triangles, normals, UVs, shade) with the distance to the top edges of every plate in the free vertex
colours, so arena_rock can draw a painted light edge there. python tools/arena_a/rock_edges.py [<painted.glb> <out.glb>]   default: the rock kit -> assets/arena_a/rock-kit-edges.glb
COLOR_0: R = the artist's shade; G, B, A = distance of this point to the triangle's three sides / 16 m (1 = that side is no top edge)."""
import json, struct, os, sys, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "repaint")); import glb
A = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "arena_a"); SRC, OUT = sys.argv[1:3] if len(sys.argv) > 2 else (A + "/rock-kit-painted.glb", A + "/rock-kit-edges.glb"); b = open(SRC, "rb").read()
n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bn = b[28 + n:]; D = 16.0; out = bytearray(); acc, bv = [], []
def put(a, typ, ct, norm=False, mm=False):
    while len(out) % 4: out.append(0)
    bv.append(dict(buffer=0, byteOffset=len(out), byteLength=a.nbytes)); out.extend(a.tobytes()); d = dict(bufferView=len(bv) - 1, componentType=ct, count=len(a), type=typ)
    if norm: d['normalized'] = True
    if mm: d['min'], d['max'] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
    acc.append(d); return len(acc) - 1
for m in j['meshes']:
    for p in m['primitives']:
        at = p['attributes']; P, N, U, C = (glb._acc(j, bn, at[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0')); I = glb._acc(j, bn, p['indices']).reshape(-1, 3).astype(int); T = P[I]
        fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9); fn *= np.sign((fn * N[I].mean(1)).sum(1))[:, None]
        ed = {}
        for t in range(len(T)):
            for k in range(3): a, c = (tuple(T[t, (k + s) % 3].round(3)) for s in (1, 2)); ed.setdefault((min(a, c), max(a, c)), []).append(t)
        E = np.full((len(T), 3, 3), D); hits = 0
        for t in range(len(T)):
            for k in range(3):
                a, c = (tuple(T[t, (k + s) % 3].round(3)) for s in (1, 2)); o = [q for q in ed[(min(a, c), max(a, c))] if q != t]
                if not o:                                      # cap and side do not share corners here: an open side of a top face is a top edge
                    if fn[t, 1] <= .45: continue
                    o = [t]
                q = o[0]; up = max(fn[t, 1], fn[q, 1]); mid = T[t].mean(0); convex = (fn[t] * (T[q].mean(0) - T[t, (k + 1) % 3])).sum() < 1e-3
                if q == t or (up > .45 and (fn[t] * fn[q]).sum() < .85 and convex):
                    v, w = T[t, (k + 1) % 3], T[t, (k + 2) % 3]; h = np.linalg.norm(np.cross(w - v, T[t, k] - v)) / max(np.linalg.norm(w - v), 1e-6); E[t, :, k] = 0; E[t, k, k] = min(h, D); hits += 1
        c4 = np.concatenate([C[I][..., :1], E / D], 2).reshape(-1, 4); c4 = c4 if c4[:, 0].max() <= 1.001 else c4 / [255, 1, 1, 1]
        F = I.ravel(); p['attributes'] = dict(POSITION=put(P[F].astype('<f4'), 'VEC3', 5126, mm=True), NORMAL=put(N[F].astype('<f4'), 'VEC3', 5126), TEXCOORD_0=put(U[F].astype('<f4'), 'VEC2', 5126), COLOR_0=put((c4.clip(0, 1) * 255).round().astype('u1'), 'VEC4', 5121, True))
        p['indices'] = put(np.arange(len(F)).astype('<u2'), 'SCALAR', 5123); print(m['name'], "tris", len(T), "verts", len(P), "->", len(F), "top edge sides", hits)
for k in ('images', 'textures', 'samplers'): j.pop(k, None)
j['materials'] = [dict(name=x['name']) for x in j.get('materials', [])]; j.update(accessors=acc, bufferViews=bv, buffers=[dict(byteLength=len(out))]); out += b'\0' * (-len(out) % 4)
t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4); open(OUT, "wb").write(b'glTF' + struct.pack('<II', 2, 28 + len(t) + len(out)) + struct.pack('<I', len(t)) + b'JSON' + t + struct.pack('<I', len(out)) + b'BIN\0' + bytes(out))
