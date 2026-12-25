"""python paint.py <work dir> <size> [out png]: paints the shared sheet (the light is IN the paint, as on the machines of 0.32): copper, dark steel with light edges, black rubber, bolts.
Master: style-lock/family/round-7/parts.png; brightness and copper tone: tools/copper_calm (B). classes.py says what each part is made of."""
import sys, numpy as np; from PIL import Image; from scipy import ndimage as nd; from scipy.spatial import cKDTree; from famlib import *; import classes
H = lambda s: np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float)
RAMP = dict(copper=H('160A07 351B14 6B3B2A A5654A C98A68 F0C4A4 FBE2CE'), steel=H('0B0D10 171B20 2A313A 414A55 616C78 A2AEB8 D5DCE1'), rubber=H('030406 090B0F 11151B 1C222B 2F3945 5A6877 8E9BA8'), dark=H('050608 0C0F12 171B20 242A31 3A424C 78848F B4BDC5'))
X = np.array([0, .14, .32, .52, .72, .9, 1.])
ramp = lambda name, v: np.stack([np.interp(v, X, RAMP[name][:, i]) for i in range(3)], -1)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def noise(p, f, seed=0):
    q = p * f + seed * 17.3; i = np.floor(q).astype(np.int64); t = q - i; t = t * t * (3 - 2 * t); o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): h = np.sin((i[:, 0] + a) * 127.1 + (i[:, 1] + b) * 311.7 + (i[:, 2] + c) * 74.7) * 43758.5453; o = o + (h - np.floor(h)) * np.where(a, t[:, 0], 1 - t[:, 0]) * np.where(b, t[:, 1], 1 - t[:, 1]) * np.where(c, t[:, 2], 1 - t[:, 2])
    return o
def raster(uv, S):
    """texel (row, column), triangle, weights of every triangle, one pixel fat"""
    R, C, I, B = [], [], [], []
    for t, q in enumerate(uv):
        x, y = q[:, 0] * S - .5, (1 - q[:, 1]) * S - .5; x0, x1, y0, y1 = int(max(x.min() - 1, 0)), int(min(x.max() + 2, S - 1)), int(max(y.min() - 1, 0)), int(min(y.max() + 2, S - 1)); d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if abs(d) < 1e-9 or x1 < x0 or y1 < y0: continue
        gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]; b1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / d; b2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / d; b0 = 1 - b1 - b2; e = .75 * max(np.hypot(*(np.roll(x, 1) - x, np.roll(y, 1) - y)[0:2]).max() / abs(d), 0); k = (b0 >= -e) & (b1 >= -e) & (b2 >= -e)
        R.append(gy[k]); C.append(gx[k]); I.append(np.full(k.sum(), t)); b = np.clip(np.stack([b0[k], b1[k], b2[k]], 1), 0, 1); B.append(b / b.sum(1, keepdims=True))
    return tuple(np.concatenate(a) for a in (R, C, I, B))
def corner_normals(T, crease=42):
    F = weld(T); a = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); u = fnormal(T); by = {}; N = np.zeros_like(T); c = np.cos(np.radians(crease))
    for t, f in enumerate(F):
        for k in f: by.setdefault(k, []).append(t)
    for t, f in enumerate(F):
        for i, k in enumerate(f): o = np.array(by[k]); o = o[u[o] @ u[t] > c]; s = a[o].sum(0) if len(o) else u[t]; N[t, i] = s / max(np.linalg.norm(s), 1e-9)
    return N
def crease(T, deg=24):
    """points along the outward and the inward edges of one shell"""
    F = weld(T); u = fnormal(T); P = {}; out, inn = [], []
    for t, f in enumerate(F):
        for i in range(3): P.setdefault((min(f[i], f[(i + 1) % 3]), max(f[i], f[(i + 1) % 3])), []).append((t, i))
    for e in P.values():
        if len(e) != 2: continue
        (a, i), (b, j) = e
        if u[a] @ u[b] > np.cos(np.radians(deg)): continue
        p, q = T[a][i], T[a][(i + 1) % 3]; s = p + np.linspace(0, 1, max(2, int(np.linalg.norm(q - p) / .03)))[:, None] * (q - p); (out if (T[b].mean(0) - T[a].mean(0)) @ u[a] < 0 else inn).append(s)
    return [np.concatenate(z) if z else np.full((1, 3), 99.) for z in (out, inn)]
if __name__ == '__main__':
    W, S = sys.argv[1], int(sys.argv[2]); d = np.load(f'{W}/parts.npz', allow_pickle=True); T, own = d['T'], d['own']; z = np.load(f'{W}/uv.npz'); uv, tri = z['uv'], z['tri']; ao = np.load(f'{W}/ao.npy'); R, C, I, B = raster(uv, S)
    img = np.zeros((S, S, 3)); fill = np.zeros((S, S), bool); CN = np.zeros_like(T); o = own[tri[I]]
    if ao.shape[0] != S: ao = nd.zoom(ao, S / ao.shape[0], order=1)
    for u in np.unique(own):
        k = own == u; CN[k] = corner_normals(T[k]); m = np.where(o == u)[0]
        if not len(m): continue
        t = tri[I[m]]; b = B[m]; p = np.einsum('ij,ijk->ik', b, T[t]); n = np.einsum('ij,ijk->ik', b, CN[t]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); a = ao[R[m], C[m]]; q = T[k].reshape(-1, 3); lo, hi = q.min(0), q.max(0); cv, cc = crease(T[k]); dv = cKDTree(cv).query(p)[0]; dc = cKDTree(cc).query(p)[0]
        turn = d['node'][u] in ('turret_yaw', 'rack', 'rotor'); L = np.array([-.42, .72, .55] if not turn else [-.15, .95, .25]); L /= np.linalg.norm(L); lam = np.clip(n @ L, 0, 1); sky = .5 + .5 * n[:, 1]
        v = .10 + .42 * lam + .20 * sky; v = v * (.38 + .62 * np.clip(a, 0, 1) ** 1.1)
        g = noise(p, 2.2, u) * .6 + noise(p, 7., u + 3) * .4 - .5; v += .09 * g + .05 * (noise(p, 26., u) - .5)
        s = noise(np.stack([(p[:, 0] + p[:, 1] * .8) * 1.1, (p[:, 0] - p[:, 1] + p[:, 2] * .6) * 38, p[:, 2] * 1.1], 1), 1, u); v += .10 * ss(.86, .97, s) * ss(.45, .7, noise(p, 1.7, u + 9))                                  # fine scratches in patches
        hl = np.exp(-(dv / .032) ** 2) * (.35 + .65 * ss(-.3, .6, sky * 2 - 1)); v = v + .26 * hl; v = v * (1 - .45 * np.exp(-(dc / .04) ** 2))                                                                                  # light edges, dark seams
        c = dict(p=p, n=n, fn=fnormal(T)[t], v=v, lo=lo, hi=hi, u=(p - lo) / np.maximum(hi - lo, 1e-6), ao=a, dv=dv, dc=dc, ramp=ramp, ss=ss, noise=noise, M=str(d['M'][u]), node=str(d['node'][u]), T=T[k])
        img[R[m], C[m]] = classes.paint(int(u), c); fill[R[m], C[m]] = True
    j = nd.distance_transform_edt(~fill, return_distances=False, return_indices=True); img = img[j[0], j[1]]; img[:8, :8] = (10, 12, 15)
    O = sys.argv[3] if len(sys.argv) > 3 else f'{W}/family_paint.png'; Image.fromarray(img.clip(0, 255).round().astype('u1')).save(O); np.save(f'{W}/cn.npy', CN); print('PAINT', O, 'covered %.0f %%' % (100 * fill.mean()))
