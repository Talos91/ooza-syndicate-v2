"""python astra.py <models-painted dir> <work dir>: Astra's painted sheet (family-09) as the game's sheet: copper calmed to 0.32.2 (tools/copper_calm A), and the five-pipe emblem of classes.py set in its free strip.
Writes work/family_paint.png and work/astra_uv.npz (build.py takes it when ASTRA=1). Needs work/parts.npz, uv.npz and work/paint4k.png (paint.py <work> 4096). Her files are only read."""
import sys, json, struct, numpy as np; from PIL import Image, ImageDraw; from famlib import *; import classes, layout
D, W = sys.argv[1:3]; OWN = ('emblem', 'coupling'); K = .7; FREE = [(12, 1933, 2044, 2048), (684, 1156, 1996, 1218)]            # the empty parts of her sheet
H = lambda s: np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float); lum = lambda c: c @ np.array([.299, .587, .114])
OLD, NEW = H('180A08 3A1F18 8A4A32 C4794F D99870 F2C3A0 FFE6D0'), H('160A07 351B14 6B3B2A A5654A C98A68 F0C4A4 FBE2CE')
def copper(c):
    mx, mn = c.max(-1), c.min(-1); s = (mx - mn) / np.maximum(mx, 1); r, g, b = c[..., 0], c[..., 1], c[..., 2]; hue = 60 * (g - b) / np.maximum(r - b, 1); return np.clip((s - .22) / .13, 0, 1) * (r >= g) * (g >= b * .95) * np.clip((44 - hue) / 8, 0, 1) * np.clip((mx - 34) / 16, 0, 1)
def uvs(path):
    """node name -> corner UVs in the same triangle order as famlib.Model"""
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); b = b[28 + n:]; o = {}
    for nd in j['nodes']:
        if 'mesh' in nd: o[nd['name']] = np.concatenate([acc(j, b, p['attributes']['TEXCOORD_0']).astype(float)[acc(j, b, p['indices']).ravel()] if 'TEXCOORD_0' in p['attributes'] else np.zeros((acc(j, b, p['indices']).size, 2)) for p in j['meshes'][nd['mesh']]['primitives']]).reshape(-1, 3, 2)
    return o
if __name__ == '__main__':
    a = np.asarray(Image.open(f'{D}/family-metal.png').convert('RGB')).astype(float); S = len(a); l = lum(a); X = lum(OLD); G = float(sys.argv[3]) if len(sys.argv) > 3 else 1.1
    st = Image.new('L', (S, S)); dr = ImageDraw.Draw(st); A = {}                       # calm share: feet, brackets and other plain steel parts of classes.py lose their copper bands
    for x in layout.gather(D):
        p = x['T'].reshape(-1, 3)
        if classes.rule(dict(lo=p.min(0), hi=p.max(0), M=x['M'], node=x['node'], T=x['T'])) != 'steel': continue
        for t in A.setdefault(x['M'], uvs(f"{D}/{x['M']}.glb"))[x['node']][x['w']]: dr.polygon([tuple(v * S) for v in t], fill=255, outline=255, width=3)
    st = np.asarray(st) > 0; STEEL = H('0E1013 1C2024 30373D 4A535C 6E7983 AEB8C0 D5DCE1')
    q = np.stack([np.where(st, np.interp(l * 1.05, X, STEEL[:, k]), np.interp(l * G, X, NEW[:, k])) for k in range(3)], -1); w = copper(a)[..., None]; a = a * (1 - w) + q * w
    d = np.load(f'{W}/parts.npz', allow_pickle=True); z = np.load(f'{W}/uv.npz'); big = Image.open(f'{W}/paint4k.png').convert('RGB'); B = big.size[0]; UV = np.full((len(d['T']), 3, 2), np.nan); UV[z['tri']] = z['uv']; UV[..., 1] = 1 - UV[..., 1]; out = np.full_like(UV, .001); a[:8, :8] = (10, 12, 15)
    f = 0; x, y, row = *FREE[0][:2], 0; isl = []; own = []
    for u in range(d['own'].max() + 1):
        k = np.where(d['own'] == u)[0]; p = d['T'][k].reshape(-1, 3); r = classes.rule(dict(lo=p.min(0), hi=p.max(0), M=str(d['M'][u]), node=str(d['node'][u]), T=d['T'][k]))
        if r not in OWN: continue
        own.append(u); k = k[~np.isnan(UV[k, 0, 0])]; s = shells(np.concatenate([UV[k], np.zeros((len(k), 3, 1))], 2), 1e-5); isl += [k[s == i] for i in range(s.max() + 1)]
    for k in sorted(isl, key=lambda k: -np.ptp(UV[k][..., 1])):
        v = UV[k].reshape(-1, 2) * B; lo = np.floor(v.min(0)).astype(int) - 5; hi = np.ceil(v.max(0)).astype(int) + 5; c = big.crop((*lo, *hi)); n = tuple(int(round(t * K)) for t in c.size)
        if x + n[0] > FREE[f][2]: x, y, row = FREE[f][0], y + row + 2, 0
        if y + n[1] > FREE[f][3]: f += 1; x, y, row = *FREE[f][:2], 0
        a[y:y + n[1], x:x + n[0]] = np.asarray(c.resize(n, Image.LANCZOS)); out[k] = ((UV[k] * B - lo) * (np.array(n) / np.array(c.size)) + (x, y)) / S; x += n[0] + 2; row = max(row, n[1])
    Image.fromarray(a.clip(0, 255).round().astype('u1')).save(f'{W}/family_paint.png'); np.savez(f'{W}/astra_uv.npz', uv=out, own=own); print('ASTRA sheet', S, 'own shells', own, 'strip', f, 'used to', y + row)
