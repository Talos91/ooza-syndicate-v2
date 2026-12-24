"""Software views of a painted model (numpy): python view.py <root> <work> <model> <paint.png|today> <out.png> [az ...]; also used for the templates."""
import sys, os, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__)); import glb, vis

def frame(P, az, pitch, ppm):
    a, p = np.radians(az), np.radians(pitch); f = np.array([np.sin(a) * np.cos(p), np.sin(p), np.cos(a) * np.cos(p)]); r = np.array([np.cos(a), 0, -np.sin(a)]); u = np.cross(f, r)
    S = np.stack([P @ r, -(P @ u)], -1) * ppm; off = S.reshape(-1, 2).min(0) - 2; return S - off, off, f

def bary(S, ib):
    y, x = np.nonzero(ib >= 0); t = ib[y, x]; A, B, C = S[t, 0], S[t, 1], S[t, 2]; px, py = x + .5, y + .5
    d = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1]); d = np.where(np.abs(d) < 1e-9, 1e-9, d)
    a = ((B[:, 1] - C[:, 1]) * (px - C[:, 0]) + (C[:, 0] - B[:, 0]) * (py - C[:, 1])) / d; b = ((C[:, 1] - A[:, 1]) * (px - C[:, 0]) + (A[:, 0] - C[:, 0]) * (py - C[:, 1])) / d
    return y, x, t, np.stack([a, b, 1 - a - b], 1)

def shot(prims, paint, uv, tex, az, pitch, ppm, extra=(40, 44, 48), bg=(150, 153, 160)):
    solid = [g for g in prims if not g['mat'].startswith('VAT_Glass')]; P = np.concatenate([g['pos'][g['idx']] for g in solid])
    UV = np.full((len(P), 3, 2), np.nan); o = k = 0; ids = {id(g) for g in paint}
    for g in solid:
        n = len(g['idx'])
        if id(g) in ids: UV[o:o + n] = uv[k:k + n]; k += n
        o += n
    S, _, _ = frame(P, az, pitch, ppm); ib = vis.idbuf(P, az, pitch, ppm); y, x, t, w = bary(S, ib); im = np.empty(ib.shape + (3,)); im[:] = bg
    q = (w[..., None] * UV[t]).sum(1); ok = ~np.isnan(q[:, 0]); h = tex.shape[0]; c = np.empty((len(t), 3)); c[:] = extra
    c[ok] = tex[np.clip((q[ok, 1] * h).astype(int), 0, h - 1), np.clip((q[ok, 0] * h).astype(int), 0, h - 1), :3]; im[y, x] = c; return im.clip(0, 255).astype('u1')

if __name__ == "__main__":
    R, W, M, TX, OUT = sys.argv[1:6]; az = [float(a) for a in sys.argv[6:]] or [0, -30, 30]; unit = M in ("vex", "null", "bloom", "ember", "solar")
    pr = glb.load(f"{R}/assets/{'units' if unit else 'kit3'}/{M}.glb"); pa = [g for g in pr if glb.painted(g, unit)]
    uv = np.load(f"{W}/{M}_uv.npz")['uv'] if not unit else np.concatenate([g['uv'][g['idx']] for g in pa]); tex = np.asarray(Image.open(TX).convert("RGB"))
    ims = [Image.fromarray(shot(pr, pa, uv, tex, a, 48, 600 if unit else 140)) for a in az]; ims = [i.resize((i.width // 2, i.height // 2), Image.LANCZOS) for i in ims]
    S = Image.new("RGB", (sum(i.width for i in ims) + 20 * len(ims), max(i.height for i in ims)), (150, 153, 160)); x = 0
    for i in ims: S.paste(i, (x, 0)); x += i.width + 20
    S.save(OUT)
