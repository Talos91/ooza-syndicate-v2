"""Rock kit v2 against the four fixes: column widths / depths / sides, tilts, cap islands. python check_rock_v2.py <glb>"""
import sys, numpy as np
from collections import Counter, defaultdict
SRC = sys.argv[1]; sys.argv = ['x', 'x']; exec(open('tools/arena_a/measure_batch1.py').read().split('sil = {}')[0])
for name, mat, T, ex, P, N, UV, F, at in glb(SRC):
    t = P[F]; u = UV[F]; n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None]; idx = list(np.where(n[:, 1] > .5)[0]); caps = []
    key = lambda i: {t[i, j].round(3).tobytes() for j in range(3)}
    while idx:
        g = [idx.pop()]; s = key(g[0]); ch = True
        while ch:
            ch = False
            for i in idx[:]:
                if len(key(i) & s) >= 2 and n[i] @ n[g[0]] > .995: s |= key(i); g.append(i); idx.remove(i); ch = True
        caps.append(g)
    row = []; cut = 0
    for g in caps:
        p = t[g].reshape(-1, 3); q = u[g].reshape(-1, 2); m = {}
        for a, b in zip(p.round(3), q):
            if tuple(a) in m and np.abs(m[tuple(a)] - b).max() > .002: cut += 1
            m[tuple(a)] = b
        A = np.linalg.norm(np.cross(t[g][:, 1] - t[g][:, 0], t[g][:, 2] - t[g][:, 0]), axis=1).sum(); e = u[g]; a1, a2 = e[:, 1] - e[:, 0], e[:, 2] - e[:, 0]; B = np.abs(a1[:, 0] * a2[:, 1] - a1[:, 1] * a2[:, 0]).sum()
        row.append((round(float(np.ptp(p[:, 0])), 1), round(float(np.ptp(p[:, 2])), 1), len(m), int(round(np.degrees(np.arccos(n[g].mean(0)[1])))), int(round(np.sqrt(B / A) * 1024)), round(float(p[:, 0].mean()), 1), round(float(p[:, 2].mean()), 1)))
    row.sort(key=lambda r: (r[6] > 0, r[5])); w = [r[0] for r in row]
    print(name, 'caps', len(row), 'widths', w, 'max depth', max(r[1] for r in row), 'corners', dict(Counter(r[2] for r in row)), 'tilt', sorted(r[3] for r in row), 'px/m', min(r[4] for r in row), '-', max(r[4] for r in row), 'cut cap corners', cut)
