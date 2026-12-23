"""ARENA A batch 1: measures the artist's GLBs / PNGs independently. python measure_batch1.py <geometry folder>"""
import sys, json, struct, math, os, collections, numpy as np
from PIL import Image
G = sys.argv[1]; CT = {5126: 'f4', 5125: 'u4', 5123: 'u2', 5121: 'u1'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def glb(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; nc = NC[a['type']]; dt = np.dtype('<' + CT[a['componentType']]); st = v.get('byteStride', dt.itemsize * nc)
        off = o + v.get('byteOffset', 0) + a.get('byteOffset', 0); return np.stack([np.frombuffer(b, dt, a['count'], off + k * dt.itemsize) if st == dt.itemsize else np.ndarray((a['count'],), dt, b, off + k * dt.itemsize, (st,)) for k in range(nc)], 1)
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        T = np.array(nd.get('translation', [0, 0, 0]), float); extra = {k: nd[k] for k in ('rotation', 'scale', 'matrix') if k in nd}
        for p_ in j['meshes'][nd['mesh']]['primitives']:
            at = p_['attributes']; yield nd['name'], j['materials'][p_['material']]['name'] if 'material' in p_ else '-', T, extra, acc(at['POSITION']).astype(float), acc(at['NORMAL']).astype(float), acc(at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else None, acc(p_['indices'])[:, 0].reshape(-1, 3), sorted(at)
def topo(P, F):
    k = np.round(P, 3); _, inv = np.unique(k, axis=0, return_inverse=True); f = inv.reshape(-1)[F]; bad = (f[:, 0] == f[:, 1]) | (f[:, 1] == f[:, 2]) | (f[:, 0] == f[:, 2]); c = collections.Counter(); dr = collections.Counter(); ends = {}
    for t in f[~bad]:
        for a, b in ((0, 1), (1, 2), (2, 0)): e = (t[a], t[b]); c[tuple(sorted(e))] += 1; dr[e] += 1; ends[tuple(sorted(e))] = e
    first = {}
    for i, v in enumerate(inv.reshape(-1)): first.setdefault(v, i)
    op = [e for e, n in c.items() if n == 1]; oy = [max(P[first[e[0]]][1], P[first[e[1]]][1]) for e in op]
    return int(bad.sum()), len(op), sum(y > .02 for y in oy), sum(n > 2 for n in c.values()), sum(n > 1 for n in dr.values()), op, first
sil = {}
for f in ('platform.glb', 'rock-kit.glb', 'bridge-span-v2.glb'):
    print('==', f, os.path.getsize(G + '/' + f))
    for name, mat, T, ex, P, N, UV, F, at in glb(G + '/' + f):
        W = P + T; tri = P[F]; n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); A = np.linalg.norm(n, axis=1) / 2; un = n / np.maximum(2 * A, 1e-9)[:, None]; dot = (un * N[F].mean(1)).sum(1)
        dg, op, opup, nm, dup, _, _ = topo(P, F)
        r = np.hypot(W[:, 0] - 0, W[:, 2]).max()
        print('%-20s mat %-18s tris %4d pos %s min %s max %s r %.3f %s' % (name, mat, len(F), T.round(3), W.min(0).round(3), W.max(0).round(3), r, ex or ''))
        print('   degenerate %d tiny(<1e-4 m2) %d | open edges %d (above ground %d) nonmanifold %d same-direction edges %d | normals against winding %d, off>60deg %d, nonunit %d | attrs %s' % (dg, (A < 1e-4).sum(), op, opup, nm, dup, (dot < 0).sum(), (dot < .5).sum(), (abs(np.linalg.norm(N, axis=1) - 1) > .01).sum(), at))
        u = UV[F]; q1, q2 = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; ua = abs(q1[:, 0] * q2[:, 1] - q1[:, 1] * q2[:, 0]) / 2
        if 'R' == name[0]:
            D = np.sqrt(ua / np.maximum(A, 1e-9)) * 12; top = un[:, 1] > .5; vy = u[:, :, 1] * 1024
            print('   UV sides: density x%.2f..%.2f of 12 m tile, rows %.0f-%.0f | tops: %d tris, density x%.2f..%.2f, rows %.0f-%.0f | top tris in the side strip %d, side tris in the top strip %d | tris in the root strip %d' % (*np.percentile(D[~top], (0, 100)), vy[~top].min(), vy[~top].max(), top.sum(), *(np.percentile(D[top], (1, 99)) if top.any() else (0, 0)), *((vy[top].min(), vy[top].max()) if top.any() else (0, 0)), (top & (vy.min(1) < 511.5)).sum(), (~top & (vy.max(1) > 512.5)).sum(), (vy.max(1) > 717).sum()))
            # anisotropic stretch: singular values of the uv->world map
            e1, e2 = tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]; d1, d2 = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; ok = abs(det) > 1e-9
            du = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2])[ok] / det[ok][:, None]; dv = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1])[ok] / det[ok][:, None]; lu, lv = np.linalg.norm(du, axis=1), np.linalg.norm(dv, axis=1); print('   metres per tile u %.2f..%.2f v %.2f..%.2f, zero-uv tris %d, mirrored uv %d' % (*np.percentile(lu, (1, 99)), *np.percentile(lv, (1, 99)), (~ok).sum(), (det[ok] > 0).sum() if (det > 0).sum() < (det < 0).sum() else (det[ok] < 0).sum()))
            hs = sorted({round(float(y), 1) for y in W[N[:, 1] > .7][:, 1]}); print('   top heights', hs); sil[name] = (W, F, un)
            wide = [tuple(np.ptp(W[:, i]).round(2) for i in (0, 2))]; print('   lower-half faces %d of %d; boxes' % ((tri[:, :, 1].max(1) < W[:, 1].max() / 2).sum(), len(F)), wide)
        else:
            px = (2048, 1024) if f == 'platform.glb' else (1024, 2048)
            print('   UV px x %.0f..%.0f y %.0f..%.0f, zero-uv tris %d' % (UV[:, 0].min() * px[0], UV[:, 0].max() * px[0], UV[:, 1].min() * px[1], UV[:, 1].max() * px[1], (ua < 1e-9).sum()))
            if name == 'Platform_BODY':
                deck = (UV[:, 0] < .5); p = W[deck]; q = UV[deck] * px; err = np.abs(q - np.stack([512 + p[:, 0] * 480 / 7.6, 512 + p[:, 2] * 480 / 7.6], 1)); print('   deck verts %d, error to G4 max %.2f px; deck y %.3f..%.3f; flat to r %.3f' % (deck.sum(), err.max(), p[:, 1].min(), p[:, 1].max(), np.hypot(p[p[:, 1] > -.001][:, 0], p[p[:, 1] > -.001][:, 2]).max()))
                sd = (UV[:, 0] >= .5) & (UV[:, 1] < .5); p = W[sd]; q = UV[sd] * px; a = np.degrees(np.arctan2(p[:, 2], p[:, 0])) % 45; print('   side: verts', sd.sum(), 'angle->x error', np.minimum(abs((q[:, 0] - 1024) / 1024 * 45 - a), 45 - abs((q[:, 0] - 1024) / 1024 * 45 - a)).max().round(3), 'deg;', sorted({(round(float(y), 2), round(float(np.hypot(x, z)), 2), int(v)) for (x, y, z), v in zip(p, q[:, 1])}, reverse=True)[:14])
                rr = np.hypot(W[:, 0], W[:, 2]); print('   profile (r,y):', sorted({(round(float(a), 2), round(float(b), 2)) for a, b in zip(rr, W[:, 1]) if a > 6.8}, key=lambda t: -t[1])); print('   underside y levels', sorted({round(float(y), 2) for y in W[:, 1]}))
            if 'vat_goo' in name:
                a = np.degrees(np.arctan2(W[:, 2], W[:, 0])) % 360; print('   angles', [(round(a[(a > k * 45) & (a < k * 45 + 45)].min(), 1), round(a[(a > k * 45) & (a < k * 45 + 45)].max(), 1)) for k in range(8)], 'r', np.hypot(W[:, 0], W[:, 2]).min().round(3), np.hypot(W[:, 0], W[:, 2]).max().round(3)); front = np.hypot(*(tri[:, :, (0, 2)].mean(1).T)) > 7.4; print('   facing out:', ((un[:, 0] * tri[:, :, 0].mean(1) + un[:, 2] * tri[:, :, 2].mean(1)) > 0).sum(), 'of', len(F))
            if 'Bridge' in name:
                run = UV[:, 1] * 2048; q = np.abs(W[:, 0] / 3.84 - UV[:, 0]); top = (W[:, 1] > -.03); print('   U = x/3.84 error (deck verts) %.4f' % q[top & (run > 460)].max(), '| cut: edge x %.3f, centre x %.3f' % (W[abs(W[:, 2]) > 2.2][:, 0].max(), W[(abs(W[:, 2]) < .05)][:, 0].max() if (abs(W[:, 2]) < .05).any() else -1)); pr = W[:, 0] < .001; print('   profile (z,y,V px,U px,ny):', sorted({(round(float(w[2]), 3), round(float(w[1]), 3), int(v[1] * 2048), int(v[0] * 1024), round(float(nn[1]), 1)) for w, v, nn in zip(W[pr], UV[pr], N[pr])})); vz = 2048 * (1 - (.01 + (W[:, 2] + 2.244) / 5.9)); vz2 = 2048 * (1 - (.01 + (-W[:, 2] + 2.244) / 5.9)); m = top & (run > 460); print('   deck V error to G5 %.1f px' % min(abs(run - vz)[m].max(), abs(run - vz2)[m].max()))
json.dump({k: [v[0].tolist(), v[1].tolist()] for k, v in sil.items()}, open('C:/Users/itisf/ooze-wt/painted-trial-shots/rock.json', 'w'))
print('== PNG')
for f in sorted(os.listdir(G)):
    if not f.endswith('.png'): continue
    i = Image.open(G + '/' + f); a = np.asarray(i).astype(int); a = a[..., None] if a.ndim == 2 else a
    print('%-34s %s %s channels %s icc %s' % (f, i.size, i.mode, [(int(a[..., c].min()), int(a[..., c].max()), round(float((a[..., c] > 127).mean() * 100), 2)) for c in range(a.shape[2])], 'icc_profile' in i.info))
    if 'goo-tile' in f or 'road' in f or 'rock' in f:
        e = lambda x, y: float((abs(x - y).max(-1) > 40).mean() * 100); print('   edge mismatch: left/right %.2f %% (inside neighbours %.2f), top/bottom %.2f %% (inside %.2f)' % (e(a[:, 0], a[:, -1]), e(a[:, 500], a[:, 501]), e(a[0], a[-1]), e(a[500], a[501])))
m = np.asarray(Image.open(G + '/road-mask-1024x2048.png').convert('RGB'))[..., 0] > 127
for y in (1248, 225): x = np.where(m[y])[0]; s = np.split(x, np.where(np.diff(x) > 1)[0] + 1); print('road red row', y, [(int(q[0]), int(q[-1])) for q in s if len(q)])
for x in (280, 745, 100): y = np.where(m[:, x])[0]; print('road red col', x, int(y.min()), int(y.max()))
m = np.asarray(Image.open(G + '/platform-mask-2048x1024.png').convert('RGB'))[..., 0] > 127; x = np.where(m[512, :1024])[0]; print('rim red at centre row (m from centre)', sorted({round(abs(int(v) - 512) * 7.6 / 480, 2) for v in (x.min(), x[x < 512].max(), x[x > 512].min(), x.max())})); yy = np.where(m[:, 1536])[0]; print('side strip red rows', (int(yy.min()), int(yy.max())) if len(yy) else None)
w = Image.open(G + '/goo-sprites-1024x512.png').convert('RGBA'); al = np.asarray(w)[..., 3]
print('sprite cells bbox', [(lambda q: (int(q[1].min()), int(q[0].min()), int(q[1].max()), int(q[0].max())) if len(q[0]) else None)(np.where(al[r * 256:r * 256 + 256, c * 256:c * 256 + 256] > 8)) for r in range(2) for c in range(4)])
