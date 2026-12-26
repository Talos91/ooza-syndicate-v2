"""python layout.py <models dir> <work dir>: every painted shell of the nine machines and the iris; equal shells (moved, or evenly scaled) once. -> work/parts.npz for uv_ao.py"""
import sys, os, numpy as np; from famlib import *; from scipy.spatial import cKDTree
PAINT = ('body', 'turret_yaw', 'rack', 'rotor'); TURN = ('turret_yaw', 'rack', 'rotor')
VIEW = np.array([[np.sin(np.radians(y)) * np.cos(np.radians(p)), np.sin(np.radians(p)), np.cos(np.radians(y)) * np.cos(np.radians(p))] for p in (25, 45, 65, 85) for y in (-50, -25, 0, 25, 50)])
def norm(T): c = T.reshape(-1, 3); lo, hi = c.min(0), c.max(0); return (lo + hi) / 2, (hi - lo).max()
def match(A, B):
    """triangle and corner order that lays shell B on shell A, or None"""
    (ca, sa), (cb, sb) = norm(A), norm(B)
    if len(A) != len(B): return None
    a, b = (A - ca) / sa, (B - cb) / sb; d, i = cKDTree(a.mean(1)).query(b.mean(1))
    if d.max() > .004 or len(np.unique(i)) < len(i) * .98: return None
    q = np.linalg.norm(a[i][:, None, :, :] - b[:, :, None, :], axis=-1); k = q.argmin(2)
    return (i, k) if q.min(2).max() < .008 else None
def gather(D):
    out = []
    for M in MACHINES + ['Iris']:
        m = Model(f'{D}/{M}.glb')
        for nm, d in m.nodes.items():
            if d['tri'] is None or not (nm in PAINT or nm.startswith('blade_')): continue
            S = shells(d['tri'])
            for s in range(S.max() + 1): out.append(dict(M=M, node=nm, shell=s, T=d['tri'][S == s], N=d['nrm'][S == s], w=np.where(S == s)[0]))
    return out
if __name__ == '__main__':
    D, W = sys.argv[1:3]; os.makedirs(W, exist_ok=True); L = gather(D); U = []
    for x in L:
        for u, y in enumerate(U):
            if (x['node'] in TURN) != (y['node'] in TURN): continue
            h = match(y['T'], x['T'])
            if h: x['u'], x['map'] = u, h; y['n'] += 1; y['Ms'].add(x['M']); break
        else: x['u'] = len(U); x['map'] = (np.arange(len(x['T'])), np.tile([0, 1, 2], (len(x['T']), 1))); U.append(dict(T=x['T'], N=x['N'], node=x['node'], M=x['M'], n=1, Ms={x['M']}, shell=x['shell']))
    T = np.concatenate([u['T'] for u in U]); own = np.concatenate([np.full(len(u['T']), i) for i, u in enumerate(U)]); n = fnormal(T); turn = np.array([u['node'] in TURN for u in U])[own]
    see = ((n @ VIEW.T).max(1) > .08) | (turn & (n[:, 1] > -.5)) ; area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2
    ctx = []; cown = []
    for i, u in enumerate(U):
        if u['n'] == 1 and u['M'] != 'Iris': c = Model(f"{D}/{u['M']}.glb").all(); c = c[cKDTree(u['T'].mean(1)).query(c.mean(1))[0] > 1e-4]; ctx.append(c); cown.append(np.full(len(c), i))
    np.savez(f'{W}/parts.npz', T=T, own=own, see=see, ctx=np.concatenate(ctx) if ctx else np.zeros((0, 3, 3)), cown=np.concatenate(cown) if cown else np.zeros(0, int), node=[u['node'] for u in U], M=[u['M'] for u in U], n=[u['n'] for u in U])
    print(f"shells {len(L)}, painted once each: {len(U)}, triangles {len(T)}, never seen {(~see).sum()}, seen area {area[see].sum():.0f} m2")
    if '-v' in sys.argv:
        for i, u in enumerate(U): lo, hi = u['T'].reshape(-1, 3).min(0), u['T'].reshape(-1, 3).max(0); print('%3d %4d tris x%2d %-10s %-10s' % (i, len(u['T']), u['n'], u['M'], u['node']), lo.round(2), hi.round(2))
