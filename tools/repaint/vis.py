"""Which triangles the player can see: id buffers from the play pitches (45 and 62) at the azimuths the perspective makes (+-45);
turning parts and units from all sides. Vectorised by triangle size, so it stays quick."""
import numpy as np, glb

def area(P): return np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) / 2

def idbuf(P, az, pitch, ppm):
    a, p = np.radians(az), np.radians(pitch); f = np.array([np.sin(a) * np.cos(p), np.sin(p), np.cos(a) * np.cos(p)])
    r = np.array([np.cos(a), 0, -np.sin(a)]); u = np.cross(f, r)
    S = np.stack([P @ r, -(P @ u)], -1) * ppm; S -= S.reshape(-1, 2).min(0) - 2; W, H = (S.reshape(-1, 2).max(0) + 3).astype(int)
    z = P @ f; zb = np.full(H * W, -1e9); ib = np.full(H * W, -1)
    lo = np.floor(S.min(1)).astype(int); hi = np.ceil(S.max(1)).astype(int); w = hi - lo + 1; area2 = w[:, 0] * w[:, 1]
    sz = np.ceil(np.log2(w)).astype(int); key = sz[:, 0] * 64 + sz[:, 1]; order = np.argsort(key, kind='stable'); start = 0      # batches of the same box shape
    while start < len(order):
        c = key[order[start]]; e = start + np.searchsorted(key[order[start:]], c, 'right'); n = max(1, min(4000, int(4e6 // 2.0 ** (c // 64 + c % 64)))); b = order[start:min(start + n, e)]; start += len(b)
        mw, mh = w[b].max(0); gx, gy = np.meshgrid(np.arange(mw), np.arange(mh)); X = lo[b, 0][:, None] + gx.ravel(); Y = lo[b, 1][:, None] + gy.ravel()
        px, py = X + .5, Y + .5; A, B, C = S[b, 0], S[b, 1], S[b, 2]
        d = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1]); d = np.where(np.abs(d) < 1e-9, np.nan, d)[:, None]
        l0 = ((B[:, 1] - C[:, 1])[:, None] * (px - C[:, 0][:, None]) + (C[:, 0] - B[:, 0])[:, None] * (py - C[:, 1][:, None])) / d
        l1 = ((C[:, 1] - A[:, 1])[:, None] * (px - C[:, 0][:, None]) + (A[:, 0] - C[:, 0])[:, None] * (py - C[:, 1][:, None])) / d; l2 = 1 - l0 - l1
        m = (l0 >= -1e-6) & (l1 >= -1e-6) & (l2 >= -1e-6) & (X < W) & (Y < H)
        t, k = np.nonzero(m); zz = l0[t, k] * z[b[t], 0] + l1[t, k] * z[b[t], 1] + l2[t, k] * z[b[t], 2]; ix = Y[t, k] * W + X[t, k]
        o = np.argsort(zz); ix, zz, tt = ix[o], zz[o], b[t[o]]; top = np.full(H * W, -1); top[ix] = np.arange(len(ix)); q = top[top >= 0]
        k = zz[q] > zb[ix[q]]; q = q[k]; zb[ix[q]] = zz[q]; ib[ix[q]] = tt[q]
    return ib.reshape(H, W)

def seen(prims, paint, unit, ppm=None):
    solid = [g for g in prims if not g['mat'].startswith('VAT_Glass')]; P = np.concatenate([g['pos'][g['idx']] for g in solid])
    hit = np.zeros(len(P), bool); ppm = ppm or (150 if unit else 60); tp = any(glb.turns(g) for g in paint)
    az = range(0, 360, 30) if unit else (-45, -30, -15, 0, 15, 30, 45)
    for pitch in (45, 62):
        for a in az: i = idbuf(P, a, pitch, ppm); hit[np.unique(i[i >= 0])] = True
    off, out, st = 0, [], {}
    for g in solid: st[id(g)] = (off, off + len(g['idx'])); off += len(g['idx'])
    if tp:                                                             # turning parts alone, all round
        own = np.concatenate([[glb.turns(g)] * len(g['idx']) for g in solid]); Q = P[own]; h = np.zeros(len(Q), bool)
        for a in range(0, 360, 30): i = idbuf(Q, a, 50, ppm); h[np.unique(i[i >= 0])] = True
        hit[np.where(own)[0][h]] = True
    return np.concatenate([hit[slice(*st[id(g)])] for g in paint])
