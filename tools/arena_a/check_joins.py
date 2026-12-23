"""Road-to-rim angle on every map (how far each routed end leans off the platform's radius) and the rock kit's cap / side UV seams, silhouettes."""
import json, glob, math, sys, numpy as np
from collections import Counter
n = 0; worst = (0, ''); ang = Counter(); maps = 0; cen = 0
for f in sorted(glob.glob('maps4/[YZ]-*.json') + glob.glob('maps4/X-*.json')):
    d = json.load(open(f, encoding='utf-8')); L = d['layout']; N = L.get('nodes') or d['nodes']; P = {}
    P = {k: (v[0], v[1]) for k, v in L['nodes'].items()}
    k = 0
    for e, g in zip(d['edges'], L['edges'].values() if isinstance(L['edges'], dict) else L['edges']):
        r = g.get('route') if isinstance(g, dict) else None
        if not r: continue
        k += 1; x, y = r['start']; h = r['h']; ends = [(x, y, h)]
        for s in r['segs']:
            if s[0] == 'line': x += math.cos(math.radians(h)) * s[1]; y += math.sin(math.radians(h)) * s[1]
            else:
                R, a = s[1], s[2]; sg = 1 if a > 0 else -1; cx = x - math.sin(math.radians(h)) * R * sg; cy = y + math.cos(math.radians(h)) * R * sg; h += a; x = cx + math.sin(math.radians(h)) * R * sg; y = cy - math.cos(math.radians(h)) * R * sg
        ends.append((x, y, h + 180))
        for x_, y_, h_ in ends:
            c = min(P.values(), key=lambda p: math.dist(p, (x_, y_))); rad = math.degrees(math.atan2(y_ - c[1], x_ - c[0])); off = abs((h_ - rad + 180) % 360 - 180); n += 1; ang[round(h_ % 360)] += 1
            if off > worst[0]: worst = (round(off, 3), f, round(math.dist(c, (x_, y_)), 3))
    maps += k > 0
print('maps with routes %d, routed ends %d, compass angles used %d: %s' % (maps, n, len(ang), sorted(ang))); print('worst lean off the radius (deg, map, start distance from centre):', worst)
sys.argv = ['x', 'x']; exec(open('tools/arena_a/measure_batch1.py').read().split('sil = {}')[0])
for name, mat, T, ex, P_, Nn, UV, F, at in glb('assets/arena_a/rock-kit.glb'):
    t = P_[F]; u = UV[F]; nn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); top = nn[:, 1] / np.linalg.norm(nn, axis=1) > .5
    E = {}
    for i in range(len(F)):
        for a, b in ((0, 1), (1, 2), (2, 0)):
            ka, kb = tuple(t[i, a].round(3)), tuple(t[i, b].round(3)); ua, ub = u[i, a], u[i, b]
            if ka > kb: ka, kb, ua, ub = kb, ka, ub, ua
            E.setdefault((ka, kb), []).append((top[i], ua, ub))
    st = Counter()
    for v in E.values():
        if len(v) == 2:
            kind = 'cap-cap' if v[0][0] and v[1][0] else 'side-side' if not (v[0][0] or v[1][0]) else 'cap-side'
            d1 = v[0][1] - v[1][1]; d2 = v[0][2] - v[1][2]; same = all(abs(z - np.round(z)).max() < .01 for z in (d1 * [1, 2], d2 * [1, 2])); st[kind, 'joined' if same else 'cut'] += 1
    print(name, {' '.join(k): v for k, v in st.items()})
from PIL import Image
G = 'C:/Users/itisf/projects/Ooze Syndicate/References/Art direction 2026-12 - arena A production/batch-1/geometry/'
a = np.asarray(Image.open(G + 'rock-tile-layout-1024.png').convert('L')).astype(int); print('side strip row 0 vs 511: max diff', abs(a[0] - a[511]).max(), '| cap strip 512 vs 716', abs(a[512] - a[716]).max(), '| values', np.unique(a)[:12])
