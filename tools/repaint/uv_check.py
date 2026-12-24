"""UV check for painting: python uv_check.py <game root> <out dir> [pitch=45]
Per model: islands, texels used twice (and by surfaces the play camera sees), mirrored UVs, outside 0-1, texels per metre against
the screen pixels per metre, visible seam length. Visibility = id buffer from the play pitch at 5 azimuths (perspective turn +-40 deg)."""
import sys, os, json, numpy as np
from collections import defaultdict
sys.path.insert(0, os.path.dirname(__file__)); import glb
PITCH = 45.0
KIT = ["VatT1", "VatT2", "VatT3", "VatT4", "GooGatling_T1", "GooGatling_T2", "GooGatling_T3", "Laser", "Juicer"]
UNITS = ["vex", "null", "bloom", "ember", "solar"]
N = 512

def raster(tri, w, h):
    """yield (triangle index, ys, xs, barycentric) of pixel centres inside each 2D triangle"""
    for i, t in enumerate(tri):
        x0, y0 = np.floor(t.min(0) - .5).astype(int); x1, y1 = np.ceil(t.max(0) + .5).astype(int)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, w - 1), min(y1, h - 1)
        if x1 < x0 or y1 < y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); px, py = gx + .5, gy + .5
        (ax, ay), (bx, by), (cx, cy) = t; d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(d) < 1e-12: continue
        a = ((by - cy) * (px - cx) + (cx - bx) * (py - cy)) / d; b = ((cy - ay) * (px - cx) + (ax - cx) * (py - cy)) / d; c = 1 - a - b
        m = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6)
        if m.any(): yield i, gy[m], gx[m], np.stack([a[m], b[m], c[m]], 1)

def visible(P, az, ppm, pitch):
    """hit counts per triangle; P = tris x 3 x 3, camera at pitch / azimuth, looking down"""
    a, p = np.radians(az), np.radians(pitch); f = np.array([np.sin(a) * np.cos(p), np.sin(p), np.cos(a) * np.cos(p)])   # toward camera
    r = np.array([np.cos(a), 0, -np.sin(a)]); u = np.cross(f, r)
    S = np.stack([P @ r, -(P @ u)], -1) * ppm; lo = S.reshape(-1, 2).min(0) - 2; S -= lo; W, H = (S.reshape(-1, 2).max(0) + 3).astype(int)
    z = P @ f; zb = np.full((H, W), -1e9); ib = np.full((H, W), -1)
    for i, y, x, b in raster(S, W, H):
        d = b @ z[i]; k = d > zb[y, x]; zb[y[k], x[k]] = d[k]; ib[y[k], x[k]] = i
    return np.bincount(ib[ib >= 0], minlength=len(P))

def group(m): return 'pipe' if m.startswith('KIT_pipe') else 'barrel' if m.startswith('KIT_barrel') else 'body'

def check(name, prims, ppm):
    solid = [g for g in prims if not g['mat'].startswith(('VAT_Glass',))]
    P = np.concatenate([g['pos'][g['idx']] for g in solid]); own = np.concatenate([[k] * len(g['idx']) for k, g in enumerate(solid)])
    vis = np.zeros(len(P))
    for az in (-40, -20, 0, 20, 40): vis = np.maximum(vis, visible(P, az, ppm, PITCH))
    res = {}
    for key in ('body', 'pipe', 'barrel'):
        gi = [k for k, g in enumerate(solid) if g['uv'] is not None and group(g['mat']) == key and not g['mat'].startswith(('Face', 'KIT_seat', 'VAT_', 'KIT_juicer')) or
              (key == 'body' and '_BODY_painted' in g['mat'] and g['uv'] is not None)]
        if not gi: continue
        for ch in ('uv', 'uv2'):
            if any(solid[k][ch] is None for k in gi):
                if ch == 'uv2': continue
            UV = np.concatenate([solid[k][ch][solid[k]['idx']] for k in gi]); sel = np.isin(own, gi); Q, v = P[sel], vis[sel]
            keys = np.concatenate([np.round(solid[k]['pos'], 4)[solid[k]['idx']] for k in gi])
            e1, e2 = UV[:, 1] - UV[:, 0], UV[:, 2] - UV[:, 0]; sa = (e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2
            A3 = np.linalg.norm(np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]), axis=1) / 2
            seen = v > 0; dens = np.sqrt(np.abs(sa) * N * N / np.maximum(A3, 1e-9))
            # islands: triangles joined by an edge equal in position and uv
            par = np.arange(len(UV))
            def fd(x):
                while par[x] != x: par[x] = par[par[x]]; x = par[x]
                return x
            em, ps = {}, defaultdict(list)
            uk = np.round(UV, 5)
            for t in range(len(UV)):
                for a, b in ((0, 1), (1, 2), (2, 0)):
                    p = sorted([(tuple(keys[t, a]), tuple(uk[t, a])), (tuple(keys[t, b]), tuple(uk[t, b]))]); k = tuple(p)
                    if k in em: par[fd(t)] = fd(em[k])
                    em[k] = t; ps[(p[0][0], p[1][0])].append((t, k))
            isl = np.array([fd(t) for t in range(len(UV))])
            seam = 0.0
            for (a, b), l in ps.items():
                if len(l) > 1 and len({x[1] for x in l}) > 1 and sum(seen[x[0]] for x in l) >= 2: seam += np.linalg.norm(np.array(a) - np.array(b))
            cnt = np.zeros((N, N), int); vc = np.zeros((N, N), int); T = [[] for _ in range(len(UV))]
            W = np.mod(UV - np.floor(UV.min(1, keepdims=True)), 1e9) * N
            for t, y, x, _ in raster(W, N, N):
                cnt[y, x] += 1; vc[y, x] += seen[t]; T[t] = (y, x)
            used = cnt > 0; shared_vis = sum(v[t] for t in range(len(UV)) if len(T[t]) and (vc[T[t]] >= 2).mean() > .5)
            res[key + ('' if ch == 'uv' else '_uv2')] = dict(tris=len(UV), islands=len(set(isl)), used=round(used.mean() * 100, 1),
                twice=round((cnt > 1).sum() / max(used.sum(), 1) * 100, 1), twice_seen=round((vc > 1).sum() / max((vc > 0).sum(), 1) * 100, 1),
                screen_share_on_shared=round(100 * shared_vis / max(v.sum(), 1), 1),
                mirrored_area=round(100 * A3[sa * np.sign(np.median(sa[np.abs(sa) > 0]) if (np.abs(sa) > 0).any() else 1) < 0].sum() / A3.sum(), 1),
                outside=round(100 * A3[(UV.min((1, 2)) < -1e-3) | (UV.max((1, 2)) > 1.001)].sum() / A3.sum(), 1),
                seen_area=round(A3[seen].sum(), 1), area=round(A3.sum(), 1),
                texels_never_seen=round(100 * ((vc == 0) & used).sum() / max(used.sum(), 1), 1),
                px_per_m=[int(x) for x in wq(dens[seen], v[seen], (.1, .5, .9))], seam_m=round(seam, 1),
                screen_share=round(100 * v.sum() / vis.sum(), 1))
    lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0)
    return dict(model=name, size=[round(float(x), 2) for x in hi - lo], groups=res)

def wq(x, w, q):
    o = np.argsort(x); c = np.cumsum(w[o]) / w.sum(); return [x[o][np.searchsorted(c, k)] for k in q]

if __name__ == "__main__":
    ROOT, OUT = sys.argv[1], sys.argv[2]; PITCH = float(sys.argv[3]) if len(sys.argv) > 3 else 45.0
    out = []
    for n in KIT + UNITS:
        f = f"{ROOT}/assets/kit3/{n}.glb" if n in KIT else f"{ROOT}/assets/units/{n}.glb"
        r = check(n, glb.load(f), 40 if n in KIT else 160); out.append(r)
        print(n, r['size']); [print('   ', k, v) for k, v in r['groups'].items()]; sys.stdout.flush()
    json.dump(out, open(OUT + "/uv_check.json", "w"), indent=1)
