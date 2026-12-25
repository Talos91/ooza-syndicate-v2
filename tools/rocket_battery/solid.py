"""GOO ROCKETS: are the models closed, outward and free of parts hitting each other while the block turns and tilts?   python solid.py <models dir>"""
import sys, numpy as np, make
from collections import Counter

def cut(A, B):
    """pairs (i, j) where an edge of one triangle passes through the other"""
    a0, a1 = A.min(1), A.max(1); b0, b1 = B.min(1), B.max(1); I, J = [], []
    for s in range(0, len(A), 256):
        m = ((a0[s:s + 256, None] < b1[None] - 1e-4) & (a1[s:s + 256, None] > b0[None] + 1e-4)).all(2); i, k = np.nonzero(m); I.append(i + s); J.append(k)
    I, J = np.concatenate(I), np.concatenate(J); hit = np.zeros(len(I), bool); e = 1e-4
    for P, Q in ((A[I], B[J]), (B[J], A[I])):
        for k in range(3):
            o = P[:, k]; d = P[:, (k + 1) % 3] - o; e1 = Q[:, 1] - Q[:, 0]; e2 = Q[:, 2] - Q[:, 0]; h = np.cross(d, e2); det = (e1 * h).sum(1); ok = np.abs(det) > 1e-9; f = np.where(ok, 1 / np.where(ok, det, 1), 0)
            s = o - Q[:, 0]; u = f * (s * h).sum(1); q = np.cross(s, e1); v = f * (d * q).sum(1); t = f * (e2 * q).sum(1); hit |= ok & (u > e) & (v > e) & (u + v < 1 - e) & (t > .002) & (t < .998)
    return I[hit], J[hit]

def rot(ax, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]]) if ax == 'x' else np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

src = sys.argv[1]; R = {k: v for k, v in make.low.tris(f"{src}/Rocket_missile.glb").items()}
for M in make.LIMIT:
    j, bn = make.low.read(f"{src}/{M}.glb"); T = make.low.tris(f"{src}/{M}.glb"); W = make.world(j)
    for k, t in T.items():
        q = np.round(t, 4); ids = {}; ix = np.array([[ids.setdefault(tuple(v), len(ids)) for v in tr] for tr in q]); E = Counter(); 
        for tr in ix:
            for a, b in ((0, 1), (1, 2), (2, 0)): E[(tr[a], tr[b])] += 1
        openn = sum(1 for (a, b), c in E.items() if E.get((b, a), 0) != c); flat = int((np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) < 1e-7).sum()); dup = len(ix) - len({tuple(sorted(x)) for x in ix}); vol = np.einsum('ij,ij->i', t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() / 6
        bad = (openn and k not in ('screen_face',)) or flat or dup or (vol <= 0 and k != 'screen_face'); print("BAD " if bad else "OK  ", M, k, f"open edges {openn}, flat {flat}, doubled {dup}, volume {vol:.2f}")
        nd = W[k][2]; p = j['meshes'][nd['mesh']]['primitives'][0]; N = make.glb._acc(j, bytes(bn), p['attributes']['NORMAL']).astype(float) @ W[k][0][:3, :3].T; I = make.glb._acc(j, bytes(bn), p['indices']).ravel().astype(int).reshape(-1, 3) if 'indices' in p else np.arange(len(N)).reshape(-1, 3)
        fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); inward = int(((N[I].mean(1) * fn).sum(1) < 0).sum())
        if inward: print("BAD ", M, k, inward, "triangles whose normals point the other way")
    if M == "Rocket_missile": continue
    fixed = np.concatenate([T[k] for k in ('body', 'vat_glass', 'vat_neon', 'screen_face')]); name = np.concatenate([[k] * len(T[k]) for k in ('body', 'vat_glass', 'vat_neon', 'screen_face')]); Y0 = W['turret_yaw'][0][:3, 3]; X0 = W['rack'][0][:3, 3]; tubes = [W[f"tube_{i}"][0] for i in range(1, make.TUBES[M] + 1)]
    rk = np.concatenate([T['rack']] + [np.concatenate(list(R.values())) @ t[:3, :3].T + t[:3, 3] for t in tubes]); nr = len(T['rack']); seen = {}; rest = set(zip(*[x.tolist() for x in cut(T['turret_yaw'], fixed)]))
    for tilt in (65, 70, 75, 80):
        r = (rk - X0) @ rot('x', 75 - tilt).T + X0; i, k = cut(r[:nr], T['turret_yaw'])
        if len(i): P = T['turret_yaw'][k].reshape(-1, 3); print("NOTE", M, f"tilt {tilt}: block and arms cross in {len(i)} pairs, at x", P.min(0).round(2), P.max(0).round(2))
        for yaw in range(0, 360, 5):
            m = np.concatenate([r, T['turret_yaw']]); m = (m - Y0) @ rot('y', yaw).T + Y0; low_ = m[:, :, 1].min(1) < fixed[:, :, 1].max(); i, k = cut(m[low_], fixed); w = np.nonzero(low_)[0][i]
            for a, b in zip(w, k): seen.setdefault(("rack" if a < nr else "rocket" if a < len(rk) else "arms/column", name[b]), set()).add((yaw, tilt)) if not (a >= len(rk)) else seen.setdefault(("column/arms", name[b]), set()).add((yaw, tilt))
    print("TURN", M, "72 headings x 4 tilts:", "nothing touches" if not seen else {k: f"{len(v)} poses, first {sorted(v)[0]}" for k, v in seen.items()})
    top = max(v[1] for v in [np.concatenate(list(R.values())).reshape(-1, 3).max(0)]); t = tubes[0]; f = W['floor_1'][0]; depth = np.linalg.norm(t[:3, 3] - f[:3, 3])
    worst = 0
    for y in np.linspace(-depth - top, 0, 25):
        m = np.concatenate(list(R.values())) + [0, y, 0]; m = m @ t[:3, :3].T + t[:3, 3]; i, k = cut(m, T['rack'])
        if len(i):
            P = (T['rack'][k].reshape(-1, 3) - t[:3, 3]) @ t[:3, 1]; worst = max(worst, int((T['rack'][k].mean(1) - t[:3, 3] @ np.eye(3)).dot(t[:3, 1]).max() > -depth + .02))
    print("SLIDE", M, "a rising rocket touches the walls" if worst else "a rising rocket touches only the floor it comes through")
