"""python clip.py <game root> <bodies.json>   (from tests/low_structures_probe.gd mode=dump): does any drawn unit body touch the juicer?
Each unit model is filled into 4 cm cells; the juicer's surface (body, screen, tanks, pipes; not the open bowl's inside nor the blade) is sampled
every 6 cm and moved into each body's own space."""
import sys, os, json, numpy as np
from scipy import ndimage as nd
from collections import defaultdict
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "repaint")); import glb
def dense(T, h):
    o = []
    for t in T:
        n = int(np.clip(np.ceil(max(np.linalg.norm(t[i] - t[i - 1]) for i in range(3)) / h), 1, 120)); i, j = np.meshgrid(range(n + 1), range(n + 1)); k = i + j <= n; a, b = i[k] / n, j[k] / n
        o.append(t[0] + a[:, None] * (t[1] - t[0]) + b[:, None] * (t[2] - t[0]))
    return np.concatenate(o)
R, F = sys.argv[1:3]; C = .04
S = {}
for g in glb.load(R + "/assets/low_structures/Juicer.glb"):
    if g['node'] == 'rotor': continue
    p = dense(g['pos'][g['idx']], .06); r = np.hypot(p[:, 0], p[:, 2]); S[g['node']] = p[~((r < 2.45) & (p[:, 1] < 4.0) & (p[:, 1] > 3.0))]
P = np.concatenate(list(S.values())); W = np.concatenate([[k] * len(v) for k, v in enumerate(S.values())]); names = list(S)
V = {}
for f in ("vex", "null", "bloom", "ember", "solar"):
    q = np.concatenate([dense(g['pos'][g['idx']], .03) for g in glb.load(f"{R}/assets/units/{f}.glb")]); lo = q.min(0) - 2 * C; n = np.ceil((q.max(0) - lo) / C).astype(int) + 3; v = np.zeros(n, bool); v[tuple(((q - lo) / C).astype(int).T)] = True
    V[f] = (lo, nd.binary_erosion(nd.binary_fill_holes(v)))
hit, tot, worst = defaultdict(int), defaultdict(int), defaultdict(lambda: defaultdict(int)); ex = {}
for b in json.load(open(F)):
    f, l = b[0], tuple(b[1]); B = np.array(b[3:12]).reshape(3, 3).T; o = np.array(b[12:15]); k = (f, "%d>%d" % l); tot[k] += 1
    near = np.abs(P - o - B @ [0, .95, 0]).max(1) < 1.9
    q = (P[near] - o) @ np.linalg.inv(B).T; lo, v = V[f]; i = np.floor((q - lo) / C).astype(int); ok = ((i >= 0) & (i < v.shape)).all(1); inside = np.zeros(len(q), bool); inside[ok] = v[tuple(i[ok].T)]
    if inside.any():
        hit[k] += 1; ex.setdefault(k, (o.round(2).tolist(), round(b[2], 2)))
        for w in np.unique(W[near][inside]): worst[k][names[w]] += 1
for k in tot: print(k, "bodies drawn", tot[k], "touching", hit[k], dict(worst[k]), ex.get(k, ""))
print("CLIP TOTAL", sum(tot.values()), "touching", sum(hit.values()))
