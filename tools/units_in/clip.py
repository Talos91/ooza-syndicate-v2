"""python tools/units_in/clip.py <dump.json> : drawn bodies (the dump= of tests/test_unit_doors.gd before 2026-12-27; the overlap count now runs in that test itself, no dump) against the machine models. A body = a 0.42 m ball at its middle;
inside its last 12 % of the jump (going in through the opening) it may touch. Prints the share that touches the model, per setting and machine."""
import sys, os, json, collections, numpy as np
sys.path.insert(0, os.path.dirname(__file__)); import measure as M
R = os.path.join(os.path.dirname(__file__), '..', '..', 'assets')
D = json.load(open(sys.argv[1])); G = collections.defaultdict(list)
for w, k, t, x, y, z, s in D: G[(k, w)].append((x, y, z, s, t))
S = {}
def surf(k):
    if k not in S:
        p = os.path.join(sys.argv[2], k[7:] + '.glb') if k.startswith('family/') else os.path.join(R, 'low_structures' if k in ('VatT4', 'Laser') else 'repaint', k + '.glb')
        t = np.concatenate([v[f] for _, _, v, f in M.load(p)]); a = np.linalg.norm(np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]), axis=1) / 2
        rng = np.random.default_rng(1); i = rng.choice(len(t), 60000, p=a / a.sum()); u = rng.random((60000, 2)); f = u.sum(1) > 1; u[f] = 1 - u[f]
        S[k] = t[i, 0] + u[:, :1] * (t[i, 1]-t[i, 0]) + u[:, 1:] * (t[i, 2]-t[i, 0]); S[k] = S[k][S[k][:, 1] > .25]
    return S[k]
for (k, w), b in sorted(G.items()):
    b = np.array(b); full = b[b[:, 3] > .8]; P = surf(k); c = full[:, :3] + np.c_[np.zeros(len(full)), full[:, 3] * .5, np.zeros(len(full))]
    d = np.array([np.sqrt(((P - q) ** 2).sum(1).min()) for q in c]) if len(c) else np.zeros(0); hit = d < .38
    ex = '' if not hit.any() else ' worst %.2f at (%.1f %.1f %.1f)' % (d.min(), *full[d.argmin(), :3])
    print('%-14s %s  %5d full-size bodies, touching %4d = %.1f %%%s' % (k, w, len(full), hit.sum(), 100 * hit.mean() if len(hit) else 0, ex))
