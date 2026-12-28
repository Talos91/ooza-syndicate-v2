"""sheet.py <work dir> <out.png>: the painted sheet: Astra's bronze, blue-black steel, an ivory dial; light from the front left as on the family."""
import sys, numpy as np; from PIL import Image, ImageDraw, ImageFilter
W, OUT = sys.argv[1:3]; d = dict(np.load(f'{W}/shape.npz')); d.update(paint=np.load(sys.argv[3])) if len(sys.argv) > 3 else 0; b = np.load(f'{W}/bake.npz'); S = b['ao'].shape[0]; PAINT = ['copper', 'bright', 'steel', 'dark', 'dial', 'needle', 'blade', 'old', 'aged', 'lit', 'ivory']
ids = Image.new('L', (S, S), 255); dr = ImageDraw.Draw(ids)
for w in (3, 0):
    for t, p in zip(b['uv'], d['paint']):
        q = [(float(u * S - .5), float((1 - v) * S - .5)) for u, v in t]; dr.polygon(q, fill=int(p)); dr.line(q + q[:1], fill=int(p), width=w) if w else None
gun = Image.new('L', (S, S), 0); dg = ImageDraw.Draw(gun); names = d['sets'].tolist()      # the goo cannon's greys: harder light, clearer edges (Daniele: "a bit too flat")
for t, p in zip(b['uv'], d['group']):
    if names[p][:4] in ('cyaw', 'chea', 'cbar'): q = [(float(u * S - .5), float((1 - v) * S - .5)) for u, v in t]; dg.polygon(q, fill=1); dg.line(q + q[:1], fill=1, width=3)
gun0 = gun; gun = np.asarray(gun) == 1; ids = np.asarray(ids); Y = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1); n = Y(b['round'] * 2 - 1); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6); f = Y(b['flat'] * 2 - 1); at = Y(b['at']); ao = b['ao'][..., 0]; near = b['near'][..., 0]
sm = lambda a, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((a - lo) / (hi - lo), 0, 1)); L = np.array([-.42, .74, .52]); L /= np.linalg.norm(L); H = L + [0, .707, .707]; H /= np.linalg.norm(H)
for t, p in zip(b['uv'], d['group']):                                      # what turns is lit live (the body shader's `turning`): no fixed light in its paint
    if names[p] in ('spin', 'fanA', 'fanB'): q = [(float(u * S - .5), float((1 - v) * S - .5)) for u, v in t]; dg.polygon(q, fill=2); dg.line(q + q[:1], fill=2, width=5)
live = np.asarray(gun0) == 2; n[live] = [0, 1, 0]; v = .36 + .10 * n[..., 1] + .62 * np.clip(n @ L, 0, 1); v = v * (.30 + .70 * ao ** 1.2); v *= .45 + .55 * sm(near, .45, .92); e = np.linalg.norm(n - f, axis=-1); v[live] = .30 + .30 * ao[live] ** 1.5; edge = sm(e, .10, .45) * sm(near, .80, .97); gl = np.clip(n @ H, 0, 1)
rng = np.random.default_rng(4); g = np.asarray(Image.fromarray((rng.random((S // 8, S // 8)) * 255).astype('u1')).resize((S, S), Image.BICUBIC)) / 255. - .5; g2 = rng.random((S, S)) - .5
BRONZE = [(0, (28, 8, 0)), (.22, (50, 17, 2)), (.45, (112, 48, 12)), (.62, (160, 80, 22)), (.80, (206, 122, 42)), (1, (244, 180, 82)), (1.15, (255, 208, 106)), (1.35, (255, 236, 168))]      # Astra's V7-T4.png (right vat): shadow 62 28 11, middle 135 66 25, light edge 253 205 109; a little deeper here, the game's tone curve lifts it
RAMP = dict(copper=BRONZE, bright=BRONZE, aged=BRONZE, lit=BRONZE,
            steel=[(0, (8, 10, 14)), (.25, (27, 31, 38)), (.5, (52, 58, 67)), (.75, (82, 90, 101)), (1, (128, 139, 152)), (1.3, (196, 206, 216))], dark=[(0, (6, 7, 10)), (.25, (18, 21, 27)), (.5, (35, 40, 49)), (.75, (58, 65, 76)), (1, (98, 107, 120)), (1.3, (170, 180, 192))], blade=[(0, (7, 9, 12)), (.25, (20, 23, 28)), (.5, (41, 46, 54)), (.75, (66, 73, 82)), (1, (104, 113, 124)), (1.3, (160, 170, 180))], ivory=[(0, (70, 66, 58)), (.4, (176, 168, 150)), (.8, (232, 226, 208)), (1.3, (252, 248, 236))], needle=[(0, (90, 8, 8)), (1.3, (238, 44, 34))])
out = np.zeros((S, S, 3)) + [20, 24, 30]
for i, p in enumerate(PAINT):
    k = ids == i
    if p == 'old': out[k] = b['old'][k] * 255; continue
    if p == 'blade':                                                          # today's blades, lighter and with deeper seams
        q = b['old'][k] * 255; l = q.mean(1); m = np.median(l); seam = np.zeros((S, S)); seam[k] = np.clip((m - 7 - l) / 10, 0, 1); near_seam = np.asarray(Image.fromarray((seam * 255).astype('u1')).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(.8))) / 255.; t = np.clip(.5 + (l - m) / 90 + .75 * near_seam[k] * (1 - seam[k]) - .7 * seam[k], -.1, 1.25); out[k] = np.stack([np.interp(t, [-.1, .2, .5, .8, 1.25], c) for c in ([5, 14, 50, 68, 120], [6, 16, 54, 74, 128], [8, 20, 61, 83, 140])], 1); continue
    if p == 'dial':
        q = at[k] - [40, 4.93, .86]; R = .40; x = q[:, 0] / R; y = q @ np.array([0, .70711, -.70711]) / R; r = np.hypot(x, y); a = np.degrees(np.arctan2(x, y)); c = np.array([226, 200, 150.]) * (1 - .30 * sm(r, .72, 1.02))[:, None]; tick = np.zeros(len(r))
        for t in range(-120, 121, 30): big = t % 60 == 0; w = np.abs((a - t + 180) % 360 - 180) * np.pi / 180 * r; tick = np.maximum(tick, (1 - sm(w, .035 + .02 * big, .055 + .02 * big)) * (r > (.62 if big else .70)) * (r < .90))
        red = (np.abs(a) > 88) * (a > 0) * (a < 124) * (r > .80) * (r < .92); c = c * (1 - red[:, None]) + np.array([205, 52, 38]) * red[:, None]; out[k] = c * (1 - tick[:, None]) + np.array([38, 30, 26]) * tick[:, None]; continue
    metal = p in ('copper', 'bright', 'aged', 'lit'); q = v * (1.12 if p == 'bright' else 1.0) + edge * (.45 if p == 'copper' else .6 if p == 'bright' else .9 if metal else .36) + (.22 if metal else .15) * gl ** 14 * ao + (.05 * g + .035 * g2) * (p != 'needle'); X = [x for x, _ in RAMP[p]]
    if not metal: q = np.where(gun > 0, (q - .46) * 1.45 + .47 + .30 * edge, q)
    if metal: q = (q - .5) * 1.25 + .5 + dict(aged=-.16, lit=-.10, copper=-.24).get(p, -.20)                # flashy: more between shadow and light; the steps' tops and fronts are lit
    for c in range(3): out[..., c][k] = np.interp(q[k], X, [x[c] for _, x in RAMP[p]])
Image.fromarray(out.clip(0, 255).round().astype('u1')).save(OUT, optimize=True); print('SHEET', S, {p: round(float((ids == i).mean()), 3) for i, p in enumerate(PAINT)}, 'free %.2f' % (ids == 255).mean())
