"""Solve the game camera of a 2532x1170 shot from the platforms' left / right edges in it (damped least squares, fov 42 fixed)."""
import json, math, numpy as np
d = json.load(open('maps4/Y-06-strait-2.json'))['layout']['nodes']
obs = {0: (111, 390), 1: (1878, 2158), 10: (950, 1320), 5: (979, 1288), 6: (140, 477), 7: (1792, 2129), 2: (1004, 1266), 3: (471, 770), 8: (363, 714)}
obsy = {0: (290, 437), 5: (529, 740), 10: (798, 1100)}                       # deck back / front edges, checked, not fitted
P0 = math.radians(45)
th = np.linspace(0, 2 * np.pi, 721); s = 585 / math.tan(math.radians(21))
def ext(c, k):
    sx, sy, y = c; x, z, p = 0., y + .4, P0; n = d[str(k)]; X = n[0] + 7.6 * np.cos(th) - x; Z = n[1] + 7.6 * np.sin(th) - z
    f = y * math.sin(p) - Z * math.cos(p); u = -y * math.cos(p) - Z * math.sin(p)
    return sx + s * X / f, sy - s * u / f
def res(c):
    r = []
    for k, (a, b) in obs.items():
        X, Y = ext(c, k); r += [X.min() - a, X.max() - b]
        if k in obsy: r += [Y.min() - obsy[k][0], Y.max() - obsy[k][1]]
    return np.array(r)
c = np.array([1133., 700., 50.]); lam = 1.
for _ in range(200):
    r = res(c); J = np.array([(res(c + np.eye(3)[i] * 1e-4) - r) / 1e-4 for i in range(3)]).T; A = J.T @ J
    n = c - np.linalg.solve(A + lam * np.diag(np.diag(A)), J.T @ r)
    if (res(n) ** 2).sum() < (r ** 2).sum(): c, lam = n, lam / 3
    else: lam = min(lam * 4, 1e6)
if __name__ == '__main__':
    r = res(c); print('CAMERA shift px', [round(float(v), 1) for v in c[:2]], 'height', round(float(c[2]), 3), 'rms px', round(float(np.sqrt((r ** 2).mean())), 2), 'worst', round(float(abs(r).max()), 1)); print([round(float(v), 1) for v in r])
