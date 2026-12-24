"""Painting sheets for the artist and the way back onto the model.
  python sheets.py make  <game root> <work> <out dir> <models...>     <model>-paint.png (start picture), -mask.png (white = paint, blue = live part, black = nothing), -views.json
  python sheets.py back  <game root> <work> <painted sheet.png> <views.json> <model> <atlas out.png> [size]   sheet -> atlas; prints the share of seen surface covered
  python sheets.py drift <views mask.png> <painted sheet.png>          does the painted outline still sit on the template? (px)
Views are parallel, at the game's pitch (45); structures front / 40 deg left / 40 deg right; guns get a second row with the turning part alone; units from 4 sides."""
import sys, os, json, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(__file__)); import glb, vis, view
UN = ("vex", "null", "bloom", "ember", "solar"); W, H = 2048, 1024; BG = (255, 255, 255)

def load(R, M):
    u = M in UN; pr = glb.load(f"{R}/assets/{'units' if u else 'kit3'}/{M}.glb"); return u, pr

def plan(u, pr):
    """[(name, azimuth, pitch, only turning parts)]"""
    if u: return [("front", 0, 25, False), ("right", 90, 25, False), ("back", 180, 45, False), ("left", -90, 25, False)]
    v = [("front", 0, 45, False), ("left 40", -40, 45, False), ("right 40", 40, 45, False)]
    if any(glb.turns(g) for g in pr): v += [("gun back", 180, 45, True), ("gun left", -90, 45, True), ("gun right", 90, 45, True)]
    return v

def parts(pr, u, turn):
    s = [g for g in pr if not g['mat'].startswith('VAT_Glass') and (not turn or glb.turns(g))]
    return s

def cell(pr, u, v, box, ppm):
    s = parts(pr, u, v[3]); P = np.concatenate([g['pos'][g['idx']] for g in s]); S, off, f = view.frame(P, v[1], v[2], ppm); ib = vis.idbuf(P, v[1], v[2], ppm)
    return s, P, S, ib, f

def layout(u, pr):
    vs = plan(u, pr); nc = 4 if u else 3; cw = W // nc; sz = [cell(pr, u, v, None, 20)[3].shape for v in vs]; hs = H * ((len(vs) + nc - 1) // nc)
    ppm = 20 * min((cw - 48) / max(s[1] for s in sz), (H - 48) / max(s[0] for s in sz)); return vs, cw, ppm, nc, hs

def paint_uv(s, pr, u, uv):
    ids, k = {}, 0
    for g in pr:
        if glb.painted(g, u): ids[id(g)] = (k, k + len(g['idx'])); k += len(g['idx'])
    return np.concatenate([np.arange(*ids[id(g)]) if id(g) in ids else np.full(len(g['idx']), -1) for g in s])

def uvs(R, Wk, M, u, pr):
    return np.concatenate([g['uv'][g['idx']] for g in pr]) if u else np.load(f"{Wk}/{M}_uv.npz")['uv']

def make(R, Wk, O, M):
    u, pr = load(R, M); uv = uvs(R, Wk, M, u, pr); tex = np.asarray(Image.open(f"{Wk}/{M}_paint.png").convert("RGB")); vs, cw, ppm, nc, HS = layout(u, pr)
    A = np.empty((HS * 2, W * 2, 3)); A[:] = BG; K = np.zeros((HS * 2, W * 2, 3)); info = dict(model=M, ppm=ppm, cell=cw, height=HS, views=[])
    for i, v in enumerate(vs):                                      # drawn at double size, then halved: clean edges
        s, P, S, ib, f = cell(pr, u, v, None, ppm * 2); t2 = paint_uv(s, pr, u, uv); y, x, t, w = view.bary(S, ib); h, wd = ib.shape
        ox, oy = 2 * (cw * (i % nc)) + (2 * cw - wd) // 2 // 2 * 2, 2 * H * (i // nc) + (2 * H - h) // 2 // 2 * 2; tt = t2[t]; ok = tt >= 0; q = (w[ok][..., None] * uv[tt[ok]]).sum(1); n = tex.shape[0]
        c = np.empty((len(t), 3)); c[:] = (24, 26, 29); c[ok] = tex[np.clip((q[:, 1] * n).astype(int), 0, n - 1), np.clip((q[:, 0] * n).astype(int), 0, n - 1)]
        A[y + oy, x + ox] = c; K[y + oy, x + ox] = np.where(ok[:, None], 255, np.array([0, 0, 255])); info['views'].append(dict(name=v[0], az=v[1], pitch=v[2], turn=v[3], ox=ox // 2, oy=oy // 2))
    half = lambda a: Image.fromarray(a.clip(0, 255).astype('u1')).resize((W, HS), Image.BOX); os.makedirs(O, exist_ok=True)
    half(A).save(f"{O}/{M}-paint.png"); half(K).save(f"{O}/{M}-mask.png"); json.dump(info, open(f"{O}/{M}-views.json", "w"), indent=1); print("SHEET", M, "%.0f px/m" % ppm)

def back(R, Wk, sheet, vj, M, out, N=512):
    info = json.load(open(vj)); u, pr = load(R, M); uv = uvs(R, Wk, M, u, pr); im = np.asarray(Image.open(sheet).convert("RGB").resize((W, info.get('height', H)), Image.LANCZOS)).astype(float); ppm = info['ppm']
    pa = [g for g in pr if glb.painted(g, u)]; P = np.concatenate([g['pos'][g['idx']] for g in pa]); Nn = np.concatenate([g['nrm'][g['idx']] for g in pa])
    TR = np.concatenate([[glb.turns(g)] * len(g['idx']) for g in pa]); S2 = uv * N; lo = np.zeros((N, N), int) - 1; bc = np.zeros((N, N, 3))
    from uv_check import raster
    for i, y, x, b in raster(S2, N, N): lo[y, x] = i; bc[y, x] = b
    y, x = np.nonzero(lo >= 0); t = lo[y, x]; pos = (bc[y, x][..., None] * P[t]).sum(1); nr = (bc[y, x][..., None] * Nn[t]).sum(1); nr /= np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-9)
    acc = np.zeros((len(t), 3)); wt = np.zeros(len(t))
    for v in info['views']:
        vv = (v['name'], v['az'], v['pitch'], v['turn']); s, Q, S, ib, f = cell(pr, u, vv, None, ppm); own = paint_uv(s, pr, u, uv); a = np.radians(v['az']); r = np.array([np.cos(a), 0, -np.sin(a)]); up = np.cross(f, r)
        o = np.stack([Q @ r, -(Q @ up)], -1).reshape(-1, 2).min(0) * ppm - 2; px = pos @ r * ppm - o[0]; py = -(pos @ up) * ppm - o[1]
        yy, xx, tt, w = view.bary(S, ib); zb = np.full(ib.shape, -1e9); zb[yy, xx] = (w * (Q @ f)[tt]).sum(1); zb = nd.maximum_filter(zb, 1)
        ix, iy = np.clip(px.astype(int), 0, ib.shape[1] - 1), np.clip(py.astype(int), 0, ib.shape[0] - 1); vis_ = pos @ f > zb[iy, ix] - 2.5 / ppm
        c = np.stack([nd.map_coordinates(im[..., k], [py + v['oy'] - .5, px + v['ox'] - .5], order=1, mode='nearest') for k in range(3)], 1); ww = np.where(vis_ & (TR[t] | (not v['turn'])), np.clip(nr @ f, 0.02, 1) ** 4, 0); acc += c * ww[:, None]; wt += ww
    got = wt > 1e-9; T = np.zeros((N, N, 3)); m = np.zeros((N, N), bool); T[y[got], x[got]] = acc[got] / wt[got][:, None]; m[y[got], x[got]] = True
    j = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); T = T[j[0], j[1]]
    fb = np.asarray(Image.open(f"{Wk}/{M}_paint.png").convert("RGB").resize((N, N), Image.LANCZOS)).astype(float); hole = (lo >= 0) & ~m; T[hole] = fb[hole]      # what no view shows keeps the stand-in
    Image.fromarray(T.clip(0, 255).round().astype('u1')).save(out)
    # what counts: painted pixels in the game's views, not texels (big triangles run on under their neighbours)
    a = b = 0; hits = {}; m |= lo < 0                                  # gutter texels take the nearest paint
    for az in ((0, 60, 120, 180, 240, 300) if u else (-45, -20, 0, 20, 45)):
        s, Q, S, ib, f = cell(pr, u, ("", az, 45, False), None, 40 if not u else 100); own = paint_uv(s, pr, u, uv); yy, xx, tt, w = view.bary(S, ib); o = own[tt]; k = o >= 0
        q = (w[k][..., None] * uv[o[k]]).sum(1); g = m[np.clip((q[:, 1] * N).astype(int), 0, N - 1), np.clip((q[:, 0] * N).astype(int), 0, N - 1)]; a += g.sum(); b += len(g); hits[az] = float(round(100 * g.mean(), 1))
    print("BACK", M, "painted pixels in the game's views covered: %.1f %%" % (100 * a / b), hits)

def drift(mask, sheet):
    k = np.asarray(Image.open(mask).convert("RGB")).astype(int).max(-1) > 128; k = nd.binary_fill_holes(k); g = np.asarray(Image.open(sheet).convert("RGB").resize(k.shape[::-1], Image.LANCZOS)).astype(float); bg = np.median(g[:8].reshape(-1, 3), 0)
    m = nd.binary_fill_holes(np.abs(g - bg).max(-1) > 14); m = nd.binary_opening(m, iterations=2); e1, e2 = k ^ nd.binary_erosion(k), m ^ nd.binary_erosion(m)
    d = nd.distance_transform_edt(~e1)[e2]; d2 = nd.distance_transform_edt(~e2)[e1]; print("DRIFT outline mean %.1f px, 95 %% %.1f px (template -> paint 95 %% %.1f); pass = 95 %% under 4 px both ways" % (d.mean(), np.percentile(d, 95), np.percentile(d2, 95)))

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == 'make': [make(a[1], a[2], a[3], m) for m in a[4:]]
    elif a[0] == 'back': back(a[1], a[2], a[3], a[4], a[5], a[6], int(a[7]) if len(a) > 7 else 512)
    else: drift(a[1], a[2])
