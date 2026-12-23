"""Batch 1 paint against the locked layouts. python check_style.py <batch-1 folder>"""
import sys, numpy as np
from PIL import Image
B = sys.argv[1]; L = lambda f: np.asarray(Image.open(B + f)).astype(int)
pc, pm, rc, rm, gm, gg, gs = [L('/style/' + f) for f in ('platform-colour-2048x1024.png', 'platform-mask-2048x1024.png', 'road-colour-1024x2048.png', 'road-mask-1024x2048.png', 'goo-tile-mask-1024.png', 'goo-gradient-256x16.png', 'goo-sprites-1024x512.png')]
yy, xx = np.mgrid[0:1024, 0:2048]
for off in (0, .5):
    r = np.hypot(xx - 512 + off, yy - 512 + off); ex = np.zeros_like(pm[..., 0]); ex[(r >= 436) & (r < 442)] = 64; ex[(r >= 442) & (r < 460)] = 255; print('owner mask vs spec, offset', off, ': wrong px', int((ex != pm[..., 0]).sum()), 'of', int((ex > 0).sum()))
print('platform mask G,B max', pm[..., 1].max(), pm[..., 2].max())
r = np.hypot(xx - 512, yy - 512); lum = pc.mean(-1)
print('deck mean', lum[r < 460].mean().round(1), 'ring 4.4 m to 6.9', lum[(r > 278) & (r < 436)].mean().round(1), 'owner strip', np.unique(pc[(r > 440) & (r < 458)], axis=0)[:4].tolist(), 'bevel', lum[(r > 463) & (r < 478)].mean().round(1), 'deck RGB', pc[r < 436].mean(0).round(1), 'p99', np.percentile(lum[r < 436], 99))
s = pc[0:512, 1024:]; print('side strip loop diff', abs(s[:, 0] - s[:, -1]).max(), 'neighbours', abs(s[:, 500] - s[:, 501]).max(), 'recess rows 99-201 mean', lum[104:196, 1024:].mean().round(1), 'max', lum[104:196, 1024:].max().round(1))
g = L('/geometry/road-mask-1024x2048.png')[..., 0]; print('road red vs locked: wrong px', int((g != rm[..., 0]).sum()), '| green max', rm[..., 1].max(), '| blue', rm[..., 2].min(), rm[..., 2].max(), rm[..., 2].mean().round(1))
print('road loop colour', abs(rc[:, 0] - rc[:, -1]).max(), 'mask', abs(rm[:, 0] - rm[:, -1]).max(), '| walking deck mean', rc[776:1720].mean().round(1), rc[776:1720].mean((0, 1)).round(1), '| lanes', [np.unique(rc[a:b]).tolist()[:4] for a, b in ((666, 774), (1722, 1828))], '| lit px in colour', np.unique(rc[g > 127]).tolist()[:5], '| p99', np.percentile(rc[776:1720].mean(-1), 99))
a = L('/geometry/goo-tile-mask-1024.png'); hard = a > 127; R = gm[..., 0]; print('goo ridge: locked %.2f %%, painted >127 %.2f %%, >0 %.2f %%, painted outside locked px %d, locked px empty %d' % (hard.mean() * 100, (R > 127).mean() * 100, (R > 8).mean() * 100, int(((R > 8) & ~hard).sum()), int((hard & (R < 8)).sum())))
for c in range(3): x = gm[..., c]; print('goo ch', 'RGB'[c], x.min(), x.max(), x.mean().round(1), 'loop x', abs(x[:, 0] - x[:, -1]).max(), 'inside', abs(x[:, 0] - x[:, 1]).max(), 'loop y', abs(x[0] - x[-1]).max(), 'inside', abs(x[0] - x[1]).max())
print('gradient', [('#%02X%02X%02X' % tuple(gg[8, i])) for i in (0, 90, 193, 255)], 'rows same', bool((gg == gg[:1]).all()), 'monotone', bool((np.diff(gg[8].sum(-1)) >= 0).all()))
o = L('/geometry/goo-sprites-1024x512.png')[..., 3] > 8; n = gs[..., 3] > 8; print('sprites: outside locked outline', int((n & ~o).sum()), 'of', int(o.sum()), '| saturation max', (gs[..., :3].max(-1) - gs[..., :3].min(-1))[n].max(), '| grey range', gs[..., 0][n].min(), gs[..., 0][n].max())
