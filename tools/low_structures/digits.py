"""python digits.py <game root> <bodies.json> <probe log>: how much of the juicer's digits do the drawn unit bodies hide? (dump as for clip.py)
Rays from the game's own camera to points on the glass, against each unit model filled into 4 cm cells."""
import sys, os, re, json, numpy as np
from collections import defaultdict
A = sys.argv; A0 = A[2]; A[2] = os.devnull; sys.argv = A[:3]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "clip.py")).read().split("hit, tot")[0]; exec(src); F = A0
cam = {int(a): np.array([float(x) for x in b.split(",")]) for a, b in re.findall(r"CAM (\d+) \(([^)]*)\)", open(A[3], errors="ignore").read())}
SC = np.array([[x, .2 + 2.87 * t, 3.47 - .88 * t] for x in np.linspace(-1.5, 1.5, 16) for t in np.linspace(.15, .85, 10)])   # where the digits stand
G = defaultdict(list)
for b in json.load(open(F)): G[(b[0], tuple(b[1]), b[2])].append(b)
out = defaultdict(list)
for (f, l, t), bs in G.items():
    j = l[0] if l[0] in (0, 8) else l[1] if l[1] in (0, 8) else 8 if l[0] == 6 else 0
    h = np.zeros(len(SC), bool); C0 = cam[j]
    for b in bs:
        B = np.linalg.inv(np.array(b[3:12]).reshape(3, 3).T); o = np.array(b[12:15]); d = C0 - SC; d /= np.linalg.norm(d, axis=1)[:, None]
        for s in np.arange(0, 9, .06):
            q = (SC + d * s - o) @ B.T; lo, v = V[f]; i = np.floor((q - lo) / C).astype(int); ok = ((i >= 0) & (i < v.shape)).all(1); h[ok] |= v[tuple(i[ok].T)]
    out[(f, "%d>%d" % l)].append(h.mean())
for k, v in out.items(): print(k, "digits hidden: worst %.0f %%  mean %.1f %%  frames %d" % (100 * max(v), 100 * np.mean(v), len(v)))
