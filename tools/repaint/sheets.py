"""Painting sheets for the artist and the way back onto the model.
  python sheets.py make  <game root> <work> <out dir> <models...>     <model>-paint.png (start picture), -mask.png (white = paint, blue = live part, black = nothing), -views.json
  python sheets.py back  <game root> <work> <painted sheet.png> <views.json> <model> <atlas out.png> [size]   sheet -> atlas; prints the share of seen surface covered
  python sheets.py drift <views mask.png> <painted sheet.png>          does the painted outline still sit on the template? (px)
Views are parallel, at the game's pitch (45); structures front / 40 deg left / 40 deg right; guns get a second row with the turning part alone; units from 4 sides."""
import sys, os, json, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(__file__)); import glb, vis, view
# x, y, radius in the FRONT view of the sheet: painted there only, a side view would smear them
EYES = {"vex": [(223, 587, 76)], "null": [(192, 577, 62), (337, 577, 62)], "bloom": [(187, 597, 44), (322, 597, 44)], "ember": [(258, 577, 76)], "solar": [(250, 332, 50), (207, 390, 50), (297, 390, 50)]}
BADGE = {"ember": (258, 520, 40), "solar": (254, 567, 46)}          # gold shells whose hue is close to the body's: the steel clean-up leaves them alone
BODY = {"vex": .55, "null": .895, "bloom": .215, "ember": .070, "solar": .120}      # hue of the painted goo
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

def bleed(im, info, pr, u, R, Wk, M, uv):
    """The white background never reaches the model: 2 px inside each outline the paint is stretched outward."""
    out = im.copy()
    for v in info['views']:
        ib = cell(pr, u, (v['name'], v['az'], v['pitch'], v['turn']), None, info['ppm'])[3]; h, w = ib.shape; k = np.zeros((h + 24, w + 24), bool); k[12:-12, 12:-12] = ib >= 0; k = nd.binary_erosion(k, iterations=2)
        y0, x0 = v['oy'] - 12, v['ox'] - 12; yy, xx = np.mgrid[y0:y0 + h + 24, x0:x0 + w + 24]; src = im[yy.clip(0, im.shape[0] - 1), xx.clip(0, im.shape[1] - 1)]
        j = nd.distance_transform_edt(~k, return_distances=False, return_indices=True); near = nd.distance_transform_edt(~k) < 12; ok = near & ~k & (yy >= 0) & (yy < im.shape[0]) & (xx >= 0) & (xx < im.shape[1]); out[yy[ok], xx[ok]] = src[j[0], j[1]][ok]
    return out

def back(R, Wk, sheet, vj, M, out, N=512):
    info = json.load(open(vj)); u, pr = load(R, M); uv = uvs(R, Wk, M, u, pr); im = np.asarray(Image.open(sheet).convert("RGB").resize((W, info.get('height', H)), Image.LANCZOS)).astype(float); ppm = info['ppm']
    pa = [g for g in pr if glb.painted(g, u)]; P = np.concatenate([g['pos'][g['idx']] for g in pa]); Nn = np.concatenate([g['nrm'][g['idx']] for g in pa])
    TR = np.concatenate([[glb.turns(g)] * len(g['idx']) for g in pa]); S2 = uv * N; lo = np.zeros((N, N), int) - 1; bc = np.zeros((N, N, 3))
    from uv_check import raster
    for i, y, x, b in raster(S2, N, N): lo[y, x] = i; bc[y, x] = b
    y, x = np.nonzero(lo >= 0); t = lo[y, x]; pos = (bc[y, x][..., None] * P[t]).sum(1); nr = (bc[y, x][..., None] * Nn[t]).sum(1); nr /= np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-9)
    acc = np.zeros((len(t), 3)); wt = np.zeros(len(t))
    im = bleed(im, info, pr, u, R, Wk, M, uv)
    eye = np.zeros(len(t), bool)
    sheetgoo = None
    if M in EYES and M != 'vex': sheetgoo = nd.maximum_filter(np.asarray(Image.open(vj.replace('-views.json', '-goo.png')).convert('L')).astype(float), 5)      # what the template calls goo, 2 px wider
    ga = np.zeros(len(t))
    badge = np.zeros(len(t), bool)
    if M in EYES:
        v = info['views'][0]; vv = (v['name'], v['az'], v['pitch'], v['turn']); s, Q, S, ib, f = cell(pr, u, vv, None, ppm); up = np.cross(f, [1, 0, 0]); q0 = np.stack([Q[..., 0], -(Q @ up)], -1).reshape(-1, 2).min(0) * ppm - 2
        eye = np.any([np.hypot(pos[:, 0] * ppm - q0[0] + v['ox'] - ex, -(pos @ up) * ppm - q0[1] + v['oy'] - ey) < er for ex, ey, er in EYES[M]], 0) & (nr @ f > (0.3 if M == 'vex' else 0.12))
        if M in BADGE: ex, ey, er = BADGE[M]; badge = (np.hypot(pos[:, 0] * ppm - q0[0] + v['ox'] - ex, -(pos @ up) * ppm - q0[1] + v['oy'] - ey) < er) & (nr @ f > -0.2)
    for v in info['views']:
        vv = (v['name'], v['az'], v['pitch'], v['turn']); s, Q, S, ib, f = cell(pr, u, vv, None, ppm); own = paint_uv(s, pr, u, uv); a = np.radians(v['az']); r = np.array([np.cos(a), 0, -np.sin(a)]); up = np.cross(f, r)
        o = np.stack([Q @ r, -(Q @ up)], -1).reshape(-1, 2).min(0) * ppm - 2; px = pos @ r * ppm - o[0]; py = -(pos @ up) * ppm - o[1]
        yy, xx, tt, w = view.bary(S, ib); zb = np.full(ib.shape, -1e9); zb[yy, xx] = (w * (Q @ f)[tt]).sum(1); zb = nd.maximum_filter(zb, 1)
        ix, iy = np.clip(px.astype(int), 0, ib.shape[1] - 1), np.clip(py.astype(int), 0, ib.shape[0] - 1); vis_ = pos @ f > zb[iy, ix] - 2.5 / ppm
        c = np.stack([nd.map_coordinates(im[..., k], [py + v['oy'] - .5, px + v['ox'] - .5], order=1, mode='nearest') for k in range(3)], 1); ww = np.where(vis_ & (TR[t] | (not v['turn'])), np.clip(nr @ f, 0.02, 1) ** 6, 0)
        rim = nd.distance_transform_edt(ib >= 0); zc = np.where(ib >= 0, zb, zb[ib >= 0].min()); step = nd.maximum_filter(zc, 7)[iy, ix] - pos @ f      # px to the outline; something in front within 3 px
        ww = ww * np.where(rim[iy, ix] < 4, 0.02, 1) * np.where(step > (0.10 if not u else 0.03) + 6 / ppm, 0.02, 1)
        if u and v['name'] != 'front': ww = ww * np.where(eye, 1e-4, 1)          # the eye comes from the front view alone
        acc += c * ww[:, None]; wt += ww
        if sheetgoo is not None: ga += ww * nd.map_coordinates(sheetgoo, [py + v['oy'] - .5, px + v['ox'] - .5], order=1, mode='nearest') / 255
    got = wt > 1e-9; T = np.zeros((N, N, 3)); m = np.zeros((N, N), bool); T[y[got], x[got]] = acc[got] / wt[got][:, None]; m[y[got], x[got]] = True
    j = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); T = T[j[0], j[1]]
    from scipy.spatial import cKDTree
    F = np.concatenate([pos * [0.5, 2.5, 0.5], nr * 0.5], 1) if not u else np.concatenate([pos, nr * 0.2], 1); k = cKDTree(F[got]).query(F[~got])[1]; hid = acc[got] / wt[got][:, None]
    T[y[~got], x[~got]] = hid[k]                                    # what no view shows: the nearest painted spot of the model at the same height
    if not u:                                                       # the back of a machine is never on screen (it does not turn, the camera stays in front): the plain stand-in
        fb = np.asarray(Image.open(f"{Wk}/{M}_paint.png").convert("RGB").resize((N, N), Image.LANCZOS)).astype(float); bk = ~got & (nr[:, 2] < -0.05); T[y[bk], x[bk]] = fb[y[bk], x[bk]]
    if not u:                                                       # alpha = round dark metal (dome, pipes): there the game adds the light edge, an outline cannot live in a texture
        NT = np.concatenate([g['nrm'][g['idx']] for g in pa]); NT = NT / np.maximum(np.linalg.norm(NT, axis=2, keepdims=True), 1e-9); rd = (NT * np.roll(NT, 1, 1)).sum(-1).min(1) < 0.9995
        fc = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); ar = np.linalg.norm(fc, axis=1); fc /= np.maximum(ar, 1e-12)[:, None]; dv = (NT * fc[:, None]).sum(-1).min(1)
        if (ar * (dv < 0.87)).sum() > 0.15 * ar.sum():                 # a model smoothed over its hard edges (the low machines): judge whole pieces, a box or a blade is not round
            uq, iv = np.unique(P.reshape(-1, 3).round(3), axis=0, return_inverse=True); F_ = iv.reshape(-1, 3); lb = np.arange(len(uq))
            while True:
                kk = lb.copy(); mm = lb[F_].min(1)
                for i in range(3): np.minimum.at(kk, F_[:, i], mm)
                if (kk == lb).all(): break
                lb = kk
            sh = lb[F_[:, 0]]
            for q_ in np.unique(sh):
                w_ = sh == q_; dr = np.unique(fc[w_].round(1), axis=0, return_inverse=True)[1].ravel()
                if np.bincount(dr, ar[w_]).max() > 0.15 * ar[w_].sum(): rd[w_] = False
        R_ = np.zeros((N, N)); R_[y, x] = rd[t]; L_ = nd.gaussian_filter(T.mean(-1), 6); R_ = nd.gaussian_filter(R_[j[0], j[1]] * np.clip((125 - L_) / 40, 0, 1), 1); T = np.dstack([T, 255 * (0.25 + 0.75 * R_)]); print("ROUND share %.2f" % R_[lo >= 0].mean())
    if M in EYES and M != "vex":                                    # gear that no view shows well can catch the body's colour: take the nearest painted steel instead
        import matplotlib.colors as mc; sg = np.asarray(Image.open(f"{Wk}/{M}_paint.png").getchannel("A").resize((N, N), Image.LANCZOS)).astype(float); gear = nd.binary_erosion(sg < 90, iterations=2)[y, x]
        q = T[y, x]; h_ = mc.rgb_to_hsv(np.clip(q, 0, 255) / 255); steel = gear & (h_[:, 1] < 0.35) & (q.max(1) < 140); bad = gear & (np.abs((h_[:, 0] - BODY[M] + .5) % 1 - .5) < 0.06) & (h_[:, 1] > 0.45) & ~badge
        if steel.any(): T[y[bad], x[bad]] = q[steel][cKDTree(pos[steel]).query(pos[bad])[1]]; print("STEEL texels cleaned", int(bad.sum()))
        T = T[j[0], j[1]]
    if M in EYES:                                                   # alpha = 0.25 + 0.75 goo, from the artist's own blue; the eye is never goo
        mx, mn = T.max(-1), T.min(-1); sat = (mx - mn) / np.maximum(mx, 1); e = np.zeros((N, N), bool)
        if M == "vex": g = np.clip((sat - 0.30) / 0.25, 0, 1) * (T[..., 2] >= T[..., 0] * 1.2); e[y[eye], x[eye]] = True
        else:                                                       # goo = the unit's own hue inside the template's goo; badges, visor, eye white and lids are not
            import matplotlib.colors as mc; hu = mc.rgb_to_hsv(np.clip(T, 0, 255) / 255)[..., 0]; dh = np.abs((hu - BODY[M] + .5) % 1 - .5); tg = np.zeros((N, N)); tg[y[got], x[got]] = ga[got] / wt[got]; tg[y[~got], x[~got]] = tg[y[got], x[got]][k]
            g = np.clip((sat - (0.10 if M == "null" else 0.40)) / 0.2, 0, 1) * np.clip((0.075 - dh) / 0.02, 0, 1) * np.clip((mx - 30) / 25, 0, 1) * np.clip(tg * 2, 0, 1); g = g[j[0], j[1]]
        g = np.where(e, 0, g); T = np.dstack([T, 255 * (0.25 + 0.75 * g)]); print("GOO share %.2f" % g[lo >= 0].mean())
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

def goo(R, Wk, O, M):
    """<model>-goo.png: the units' goo as white on the same sheet (what the game recolours)"""
    from PIL import Image as I; t = f"{Wk}/{M}_paint.png"; keep = open(t, "rb").read(); al = I.open(t).getchannel("A").point(lambda v: max(0, min(255, (v - 64) * 4 // 3)))
    try: I.merge("RGB", [al] * 3).save(t); make(R, Wk, O + "/_g", M)
    finally: open(t, "wb").write(keep)
    g = np.asarray(I.open(f"{O}/_g/{M}-paint.png").convert("L")).astype(float); k = np.asarray(I.open(f"{O}/_g/{M}-mask.png").convert("L")); g[k < 128] = 0; I.fromarray(g.astype("u1")).save(f"{O}/{M}-goo.png")

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == 'make': [make(a[1], a[2], a[3], m) for m in a[4:]]
    elif a[0] == 'goo': [goo(a[1], a[2], a[3], m) for m in a[4:]]
    elif a[0] == 'back': back(a[1], a[2], a[3], a[4], a[5], a[6], int(a[7]) if len(a) > 7 else 512)
    else: drift(a[1], a[2])
