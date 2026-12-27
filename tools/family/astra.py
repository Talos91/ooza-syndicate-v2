"""python astra.py <models-painted dir> <work dir>: Astra's painted sheet (family-09) as the game's sheet: copper calmed to 0.32.2 (tools/copper_calm A), and the swatches of emblem.py in its empty strip.
Writes work/family_paint.png; build.py takes her UVs when ASTRA=<models-painted dir>. Her files are only read."""
import sys, json, struct, numpy as np; from PIL import Image, ImageDraw; from famlib import *; import classes, layout, emblem
D, W = (sys.argv + ['', ''])[1:3]
H = lambda s: np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float); lum = lambda c: c @ np.array([.299, .587, .114])
OLD, NEW = H('180A08 3A1F18 8A4A32 C4794F D99870 F2C3A0 FFE6D0'), H('160A07 351B14 6B3B2A A5654A C98A68 F0C4A4 FBE2CE')
def lighter(c, k=1.42, less=.15):
    """Daniele 2026-12-26: copper "20% lighter in general", measured on screen (the tone curve eats about a third of what the paint gains). One factor for all three channels, so the hue stays copper; it eases off towards white so that highlights do not burn out"""
    c = np.asarray(c, float); g = lum(c)[..., None]; c = g + (c - g) * (1 - less); v = c.max(-1, keepdims=True) / 255; return c * k / (1 + (k - 1) * v ** 3)
def copper(c):
    mx, mn = c.max(-1), c.min(-1); s = (mx - mn) / np.maximum(mx, 1); r, g, b = c[..., 0], c[..., 1], c[..., 2]; hue = 60 * (g - b) / np.maximum(r - b, 1); return np.clip((s - .22) / .13, 0, 1) * (r >= g) * (g >= b * .95) * np.clip((44 - hue) / 8, 0, 1) * np.clip((mx - 34) / 16, 0, 1)
def uvs(path):
    """node name -> corner UVs in the same triangle order as famlib.Model"""
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); b = b[28 + n:]; o = {}
    for nd in j['nodes']:
        if 'mesh' in nd: o[nd['name']] = np.concatenate([acc(j, b, p['attributes']['TEXCOORD_0']).astype(float)[acc(j, b, p['indices']).ravel()] if 'TEXCOORD_0' in p['attributes'] else np.zeros((acc(j, b, p['indices']).size, 2)) for p in j['meshes'][nd['mesh']]['primitives']]).reshape(-1, 3, 2)
    return o
if __name__ == '__main__':
    a = np.asarray(Image.open(f'{D}/family-metal.png').convert('RGB')).astype(float); S = len(a); l = lum(a); X = lum(OLD); NEW = lighter(NEW); G = float(sys.argv[3]) if len(sys.argv) > 3 else 1.1
    st = Image.new('L', (S, S)); dr = ImageDraw.Draw(st); A = {}                       # calm share: feet, brackets and other plain steel parts of classes.py lose their copper bands
    for x in layout.gather(D):
        p = x['T'].reshape(-1, 3)
        if classes.rule(dict(lo=p.min(0), hi=p.max(0), M=x['M'], node=x['node'], T=x['T'])) != 'steel': continue
        for t in A.setdefault(x['M'], uvs(f"{D}/{x['M']}.glb"))[x['node']][x['w']]: dr.polygon([tuple(v * S) for v in t], fill=255, outline=255, width=3)
    st = np.asarray(st) > 0; STEEL = H('0E1013 1C2024 30373D 4A535C 6E7983 AEB8C0 D5DCE1')
    q = np.stack([np.where(st, np.interp(l * 1.05, X, STEEL[:, k]), np.interp(l * G, X, NEW[:, k])) for k in range(3)], -1); w = copper(a)[..., None]; a = a * (1 - w) + q * w
    a[:8, :8] = (10, 12, 15); emblem.paint(a, lighter)
    Image.fromarray(a.clip(0, 255).round().astype('u1')).save(f'{W}/family_paint.png'); print('ASTRA sheet', S)
