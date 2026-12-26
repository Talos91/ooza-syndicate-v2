"""python view.py <game root> <sheet.png> <out.png> [px per metre] [pitch] [iris 0..1]: the game copies as drawn by the paint alone, all nine at one scale (no Godot; the screen line shows that all screens stand level)."""
import sys, json, struct, numpy as np; from PIL import Image, ImageDraw; from famlib import *
G, SH, OUT = sys.argv[1:4]; K = float(sys.argv[4]) if len(sys.argv) > 4 else 60; PI = np.radians(float(sys.argv[5]) if len(sys.argv) > 5 else 45); OP = float(sys.argv[6]) if len(sys.argv) > 6 else 0
CL = 1.07; import re; src = open(f'{G}/scripts/family_data.gd').read(); HG = np.array([[float(v) for v in h] for h in re.findall(r'Vector3\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)', src)]); ANG = float(re.search(r'IRIS_ANGLE := ([-\d.]+)', src)[1]); DATA = {m: json.loads(d) for m, d in re.findall(r'\t"(\w+)": (\{.*\}),\n', src)}
sheet = np.asarray(Image.open(SH).convert('RGB')).astype(float); S = 2; F = np.array([0, np.sin(PI), np.cos(PI)]); UP = np.array([0, np.cos(PI), -np.sin(PI)])
def prims(p, M):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); b = b[28 + n:]; out = []
    def go(i, m):
        nd = j['nodes'][i]; m = m @ mat(nd)
        if 'mesh' in nd:
            q = j['meshes'][nd['mesh']]['primitives'][0]; at = q['attributes']; P = acc(j, b, at['POSITION']).astype(float); N = acc(j, b, at['NORMAL']).astype(float) @ m[:3, :3].T; uv = acc(j, b, at['TEXCOORD_0']).astype(float)
            if 'TEXCOORD_1' in at:
                u2 = acc(j, b, at['TEXCOORD_1']).round().astype(int)
                for t, mo in enumerate(DATA[M]['mouths']):
                    for k in range(6): s = (u2[:, 0] == t + 1) & (u2[:, 1] == k); c = np.array(mo[:3]); q2 = ((P[s] - c) / mo[3] - HG[k]) * (CL + (.16 - CL) * OP); a = ANG * OP; q2 = np.stack([q2[:, 0] * np.cos(a) + q2[:, 2] * np.sin(a), q2[:, 1], -q2[:, 0] * np.sin(a) + q2[:, 2] * np.cos(a)], 1); P[s] = c + mo[3] * (HG[k] + q2)
            I = acc(j, b, q['indices']).reshape(-1, 3).astype(int); out.append((nd['name'], (P @ m[:3, :3].T + m[:3, 3])[I], N[I], uv[I]))
        for c in nd.get('children', []): go(c, m)
    go(j['scenes'][0]['nodes'][0], np.eye(4)); return out
def draw(M):
    k = K * S; W, H = int(10.4 * k), int(10.0 * k); im = np.tile(np.array([33, 48, 58.]), (H, W, 1)); Z = np.full((H, W), -1e9); lay = []
    for nm, T, N, uv in prims(f'{G}/assets/family/{M}.glb', M): (lay.append if nm == 'vat_glass' else lambda x: lay.insert(0, x))((nm, T, N, uv))
    for nm, T, N, uv in lay:
        X = T[..., 0] * k + W / 2; Y = H - 2.7 * k - (T @ UP) * k; D = T @ F; face = (X[:, 1] - X[:, 0]) * (Y[:, 2] - Y[:, 0]) - (X[:, 2] - X[:, 0]) * (Y[:, 1] - Y[:, 0])
        for t in np.where(face < -1e-6)[0]:
            x, y = X[t], Y[t]; x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 1, W - 1), max(int(y.min()), 0), min(int(y.max()) + 1, H - 1); 
            if x1 < x0 or y1 < y0: continue
            gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]; d = face[t]; b1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / d; b2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / d; b0 = 1 - b1 - b2; s = (b0 >= -1e-6) & (b1 >= -1e-6) & (b2 >= -1e-6)
            if not s.any(): continue
            b = np.stack([b0[s], b1[s], b2[s]], 1); r, c = gy[s], gx[s]; z = b @ D[t]; v = z > Z[r, c]; r, c, b, z = r[v], c[v], b[v], z[v]
            if not len(r): continue
            n = b @ N[t]; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            if nm == 'vat_glass': rim = 1 - np.clip(n @ F, 0, 1); a = (.10 + .75 * np.clip((rim - .62) / .3, 0, 1) + .5 * np.exp(-((n[:, 0] + .55) / .07) ** 2))[:, None].clip(0, .85); im[r, c] = im[r, c] * (1 - a) + np.array([190, 235, 245.]) * a; continue
            Z[r, c] = z
            if nm == 'vat_goo': p = b @ T[t]; h = np.clip((p[:, 1] - uv[t, 0, 0]) / max(uv[t, 0, 1] - uv[t, 0, 0], .1), 0, 1); f = np.clip(n @ F, 0, 1); w = np.clip(.15 + .75 * h + .5 * (1 - f), 0, 1)[:, None]; col = np.array([0, 70, 130.]) * (1 - w) + np.array([40, 215, 240.]) * w
            elif nm == 'vat_neon': col = np.array([[150, 250, 255.]])
            elif nm == 'screen_face': q = b @ uv[t]; col = np.stack([10 + 0 * q[:, 0], 14 + 16 * (1 - q[:, 1]), 20 + 22 * (1 - q[:, 1])], 1)
            else: q = b @ uv[t]; h = sheet.shape[0]; col = sheet[np.clip((q[:, 1] * h).astype(int), 0, h - 1), np.clip((q[:, 0] * h).astype(int), 0, h - 1)]
            im[r, c] = col
    return Image.fromarray(im.clip(0, 255).astype('u1')).resize((W // S, H // S), Image.LANCZOS)
if __name__ == '__main__':
    ims = [draw(M) for M in (sys.argv[7].split(',') if len(sys.argv) > 7 else MACHINES)]; w, h = ims[0].size; n = min(5, len(ims)); o = Image.new('RGB', (w * n, h * -(-len(ims) // n)), (33, 48, 58)); [o.paste(i, (w * (k % n), h * (k // n))) for k, i in enumerate(ims)]; o.save(OUT); print(OUT, o.size)
