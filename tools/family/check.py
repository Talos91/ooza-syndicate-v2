"""python check.py <models dir>: Astra's family files against ASTRA-PROMPT-family-08 (names, origin, one screen, sizes, triangles, closed surfaces, identical parts, rack sweep, things over an opening)."""
import sys, os, numpy as np; from famlib import *
bad, warn = [], []
def say(ok, m, *a, soft=False):
    t = ' '.join(str(x) for x in a); (None if ok else (warn if soft else bad).append(f'{m}: {t}')); print(('ok   ' if ok else 'warn ' if soft else 'BAD  ') + m.ljust(15) + t)
def key(T):
    """shape of a shell, wherever it stands and whatever its size"""
    c = T.reshape(-1, 3); lo, hi = c.min(0), c.max(0); q = (T.mean(1) - (lo + hi) / 2) / (hi - lo).max(); return (len(T),) + tuple(np.round((hi - lo) / (hi - lo).max(), 1)) + tuple(np.round((q ** 2).mean(0) ** .5, 2))
def rot(ax, a):
    c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) if ax == 'y' else np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
if __name__ == '__main__':
    D = sys.argv[1]; scr = {}; parts = {}
    for M in MACHINES + ['Rocket_missile', 'Iris']:
        p = f'{D}/{M}.glb'
        if not os.path.exists(p): say(False, M, 'missing'); continue
        m = Model(p); T = m.all(); n = len(T); P = T.reshape(-1, 3); say(n <= LIMIT[M], M, n, 'triangles, limit', LIMIT[M], soft=True)
        need = ['missile_body', 'missile_glass', 'missile_goo'] if M == 'Rocket_missile' else [f'blade_{i}' for i in range(1, 7)] if M == 'Iris' else ['body', 'vat_glass', 'vat_goo', 'vat_neon', 'screen_face'] + [f'mouth_{i}' for i in range(1, TANKS[M] + 1)] + (['turret_yaw', 'rack'] + [f'{k}_{i}' for k in ('tube', 'floor') for i in range(1, TUBES[M] + 1)] if M in TUBES else ['emitter'] if M == 'Laser' else ['rotor', 'bowl'] if M == 'Juicer' else [])
        miss = [k for k in need if k not in m.nodes]; more = [k for k in m.nodes if k not in need and m.nodes[k]['up'] is not None]; say(not miss, M, 'names all there' if not miss else f'missing {miss}'); say(not more, M, 'no other nodes' if not more else f'also there: {more}', soft=True)
        for k, d in m.nodes.items():
            if d['tri'] is None: continue
            o, f, x = open_edges(d['tri']); a = np.linalg.norm(np.cross(d['tri'][:, 1] - d['tri'][:, 0], d['tri'][:, 2] - d['tri'][:, 0]), axis=1); S = shells(d['tri']); inside = [int(s) for s in range(S.max() + 1) if volume(d['tri'][S == s] - d['tri'][S == s].mean((0, 1))) < -1e-6]; flat = k == 'screen_face'
            say((flat or o == 0) and f == 0 and not (inside and not flat), M, f'{k}: {len(d["tri"])} tris, {S.max() + 1} shells, open edges {o}, turned faces {f}, edges with 3+ faces {x}, inside-out shells {len(inside)}, empty faces {(a < 1e-9).sum()}', soft=True)
        print('     ', M, 'size', np.ptp(P, 0).round(2), 'from', P.min(0).round(2), 'to', P.max(0).round(2))
        if M not in MACHINES or miss: continue
        s = np.ptp(P, 0); w, d, h = SIZE[M]; say(s[0] <= w + .06 and s[2] <= d + .06 and s[1] <= h + .06, M, 'width %.2f depth %.2f height %.2f, limit %.2f %.2f %.2f' % (s[0], s[2], s[1], w, d, h), soft=True); say(abs(P[:, 1].min()) < .02, M, 'stands on the ground, lowest %.3f' % P[:, 1].min())
        F = m.tri('screen_face').reshape(-1, 3); up = F[:, 1] > F[:, 1].mean(); scr[M] = np.array([[f(F[up == u][:, 0]), F[up == u][:, 1].max() if u else F[up == u][:, 1].min(), F[up == u][:, 2].min() if u else F[up == u][:, 2].max()] for u in (True, False) for f in (np.min, np.max)]); say(abs(P[:, 2].max() - 3.3) < .02, M, 'front edge z %.3f' % P[:, 2].max())
        for i in range(1, TANKS[M] + 1):
            W = m.nodes[f'mouth_{i}']['world']; c = W[:3, 3]; r = np.linalg.norm(W[:3, 0]) / 2; g = m.tri('vat_goo'); g = g[np.hypot(g.mean(1)[:, 0] - c[0], g.mean(1)[:, 2] - c[2]) < r * 1.15]; top = g[..., 1].max() if len(g) else np.nan
            fx = m.all(('turret_yaw', 'rack', 'vat_goo')); q = fx.reshape(-1, 3); q = np.concatenate([q, fx.mean(1)]); over = q[(np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]) < r * .94) & (q[:, 1] > c[1] - .1)]
            say(W[1, 1] > 0 and not len(over) and .1 < c[1] - top < .5, M, f'mouth_{i} at {c.round(2)}, hole {2 * r:.2f}, goo {c[1] - top:.2f} below, {len(over)} points in the way', soft=len(over) == 0)
        if M in TUBES:
            say(m.nodes['rack']['up'] == 'turret_yaw', M, 'rack under turret_yaw'); y, k = m.at('turret_yaw'), m.at('rack'); R0 = m.nodes['rack']['world'][:3, :3]; tilt = np.degrees(np.arcsin(np.clip(m.nodes['tube_1']['world'][1, 1] / np.linalg.norm(m.nodes['tube_1']['world'][:3, 1]), -1, 1))); say(abs(tilt - 75) < 1 and m.nodes['tube_1']['world'][2, 1] > 0, M, 'tilt as exported %.1f' % tilt)
            for i in range(1, TUBES[M] + 1): t, f = m.nodes[f'tube_{i}']['world'], m.nodes[f'floor_{i}']['world']; a = t[:3, 1] / np.linalg.norm(t[:3, 1]); d = t[:3, 3] - f[:3, 3]; say(np.linalg.norm(d - a * (d @ a)) < .05 and d @ a > .4, M, f'tube_{i} {d @ a:.2f} m deep, floor {np.linalg.norm(d - a * (d @ a)):.3f} off its axis')
            fixed = m.all(('turret_yaw', 'rack')); arms = m.tri('turret_yaw'); rk = m.tri('rack'); q = fixed.reshape(-1, 3); worst = 9
            for tl in (65, 72, 80):
                X = (rk - k) @ rot('x', np.radians(tilt - tl)).T + k; r = np.hypot(X[..., 0] - y[0], X[..., 2] - y[2]).max(); near = q[np.hypot(q[:, 0] - y[0], q[:, 2] - y[2]) < r]; near = near[np.hypot(near[:, 0] - y[0], near[:, 2] - y[2]) > .9]; worst = min(worst, X[..., 1].min() - (near[:, 1].max() if len(near) else 0))
            say(worst > .05, M, 'lowest point of the turning block over everything in its circle: %.2f m' % worst, soft=True)
        S = shells(m.tri('body'))
        for i in range(S.max() + 1): t = m.tri('body')[S == i]; parts.setdefault(key(t), []).append((M, i, len(t), np.ptp(t.reshape(-1, 3), 0).round(2)))
    if scr:
        a = scr[next(iter(scr))]; print('screen corners', a.round(3).tolist())
        for M, b in scr.items(): say(np.abs(a - b).max() < .005, M, 'screen off by %.4f' % np.abs(a - b).max())
    rep = sum(len(v) for v in parts.values()); print(f'body shells {rep}, different shapes {len(parts)}')
    for k, v in sorted(parts.items(), key=lambda x: -x[1][0][2] * len(x[1]))[:60]: print('  %4d tris x %2d  %s  e.g. %s' % (k[0], len(v), v[0][3], ', '.join(dict.fromkeys(x[0] for x in v))))
    print('\nFAULTS', len(bad)); [print('  ', b) for b in bad]; print('NOTES', len(warn)); [print('  ', b) for b in warn]
