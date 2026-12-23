"""Batch 1 rock paint and platform v2 against the reply. python check_rock_paint.py <batch-1 folder>"""
import sys, json, struct, numpy as np
from PIL import Image
B = sys.argv[1]; L = lambda f: np.asarray(Image.open(B + f).convert('RGB')).astype(int)
c, m = L('/style/rock-tile-colour-1024.png'), L('/style/rock-tile-mask-1024.png'); lum = c.mean(-1)
for n, a, b in (('sides', 0, 512), ('tops', 512, 717), ('spare', 717, 1024)):
    s = lum[a:b]; x = c[a:b]; print(n, 'mean %.1f' % s.mean(), 'RGB', x.mean((0, 1)).round(1), 'min/max', s.min().round(), s.max().round(), '>110: %.2f %%' % ((s > 110).mean() * 100), '>150: %.2f %%' % ((s > 150).mean() * 100), '| mask means', m[a:b].mean((0, 1)).round(1), 'red>127 %.2f %%' % ((m[a:b, :, 0] > 127).mean() * 100))
for n, im in (('colour', c), ('mask', m)):
    print(n, 'loop left-right', np.abs(im[:717, 0] - im[:717, -1]).mean().round(2), 'neighbours', np.abs(im[:717, 500] - im[:717, 501]).mean().round(2), '| sides row 0 to 511', np.abs(im[0] - im[511]).mean().round(2), 'neighbours', np.abs(im[200] - im[201]).mean().round(2))
def glb(p):
    d = open(p, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); return j, d[28 + n:]
def acc(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; t = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']]
    st = v.get('byteStride', 0); w = np.dtype(t).itemsize * k
    if st and st != w: return np.stack([np.frombuffer(b, t, k, o + q * st) for q in range(a['count'])])
    return np.frombuffer(b, t, a['count'] * k, o).reshape(-1, k)
j1, b1 = glb(B + '/geometry/rock-kit-v2.glb'); j2, b2 = glb(B + '/style/rock-kit-painted.glb')
print('nodes same', [(n.get('name'), n.get('translation')) for n in j1['nodes']] == [(n.get('name'), n.get('translation')) for n in j2['nodes']], 'materials', [x.get('name') for x in j2.get('materials', [])], 'images', len(j2.get('images', [])))
for a, z in zip(j1['meshes'], j2['meshes']):
    p, q = a['primitives'][0], z['primitives'][0]; r = []
    for k in ('POSITION', 'NORMAL', 'TEXCOORD_0'):
        u, v = acc(j1, b1, p['attributes'][k]), acc(j2, b2, q['attributes'][k]); r.append(k[:3] + (' %.6f' % np.abs(u - v).max() if u.shape == v.shape else ' SHAPE %s %s' % (u.shape, v.shape)))
    I = (acc(j1, b1, p['indices']) == acc(j2, b2, q['indices'])).all(); C = acc(j2, b2, q['attributes']['COLOR_0']).astype(float); acct = j2['accessors'][q['attributes']['COLOR_0']]
    C = C / {5126: 1, 5121: 255, 5123: 65535}[acct['componentType']]; N = acc(j2, b2, q['attributes']['NORMAL']); P = acc(j2, b2, q['attributes']['POSITION']); U = acc(j2, b2, q['attributes']['TEXCOORD_0'])
    g = C[:, 0]; top = N[:, 1] > .5; h = P[:, 1] > np.percentile(P[:, 1], 60); lit = (N[:, 0] < -.4) & ~top; rt = (N[:, 0] > .6) & ~top; bk = (N[:, 2] < -.6) & ~top
    rng = lambda s: '%.2f-%.2f' % (g[s].min(), g[s].max()) if s.any() else '-'
    print(z.get('name', '?')[:14], r, 'idx', bool(I), 'grey', float(np.abs(C[:, :3] - C[:, :1]).max()), '| tops', rng(top), 'left high', rng(lit & h), 'right high', rng(rt & h), 'back high', rng(bk & h), 'foot', rng(~top & (P[:, 1] < .1)), '| V sides', U[~top, 1].min().round(3), U[~top, 1].max().round(3), 'tops', U[top, 1].min().round(3), U[top, 1].max().round(3))
o, n = L('/style/platform-colour-2048x1024.png'), L('/style/platform-colour-v2-2048x1024.png'); d = np.abs(o - n).max(-1); yy, xx = np.nonzero(d > 2)
print('platform v2: changed px %d (%.2f %%)' % (len(xx), (d > 2).mean() * 100), 'max outside deck', int((xx > 1024).sum()), 'new ring value', n[d > 2].mean(-1).min().round(), np.median(n[d > 2].mean(-1)).round(), n[d > 2].mean(-1).max().round(), 'old', np.median(o[d > 2].mean(-1)).round())
r = np.hypot(xx - 512, yy - 512); a = np.degrees(np.arctan2(yy - 512, xx - 512)) % 360; H = np.histogram(a, 24)[0]; print('radius px', r.min().round(), r.max().round(), 'angles', [(int(i * 15), int(v)) for i, v in enumerate(H) if v])
