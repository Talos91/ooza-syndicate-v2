"""The emblem as in style-lock/family/EMBLEM.png: five round pipes (bottom 75 % of the top) on one foot, one thin black outline round the whole shape. One mesh, used by all nine machines in place of Astra's fan.
Also: base plates cut back to the tank feet (vat T3, T4, rocket T3), so no corner shows beside the front tanks."""
import numpy as np; from famlib import *; import classes
F, U = np.array([0, .70710678, .70710678]), np.array([0, .70710678, -.70710678]); LINE = .032
PIPES = [(-.25, -.50, .54, .165), (-.125, -.275, .76, .175), (0, 0, .93, .19), (.125, .275, .76, .175), (.25, .50, .54, .165)]   # x at the foot, x and height at the top, width at the top (m, as the camera sees it)
FOOT = (.33, .055)                                                              # half width, half height
SW = dict(pipe=(16, 1936, 96, 104), foot=(120, 1936, 200, 40), black=(120, 1984, 40, 40))    # x, y, w, h in her sheet's empty strip
def shell_rule(T, M, node='body'): q = T.reshape(-1, 3); return classes.rule(dict(lo=q.min(0), hi=q.max(0), M=M, node=node, T=T))
def old(T, M):
    """is this shell a piece of the fan?"""
    s = np.ptp(T.reshape(-1, 3), axis=0); m = abs(T[..., 0].min() + T[..., 0].max()) / 2; return (len(T) == 24 and shell_rule(T, M) == 'emblem') or (len(T) == 28 and abs(s[0] - .5) < .03 and s[1] < .2 and m < .05)
def mesh(foot, back):
    """triangles and UVs (0..1 of the sheet) round the foot's middle; back = how far the machine comes forward behind it"""
    o = np.array([0, *foot[1:]]); d0 = back - foot @ F; T, V = [], []
    at = lambda x, u, d: o + np.array([x, 0, 0]) + U * u + F * d
    sw = lambda n, a, b: ((SW[n][0] + 3 + a * (SW[n][2] - 6)) / 2048, (SW[n][1] + 3 + b * (SW[n][3] - 6)) / 2048)
    def quad(p, uv):
        for i in ((0, 1, 2), (0, 2, 3)):
            t = np.array([p[k] for k in i]); 
            if np.cross(t[1] - t[0], t[2] - t[0]) @ F < 0: i = i[::-1]; t = t[::-1]
            T.append(t); V.append([uv[k] for k in i])
    b, h = d0 + .012, d0 + .02
    for x0, x1, top, w in PIPES:
        a = np.array([x0, .0]); e = np.array([x1, top]); l = (e - a) / np.linalg.norm(e - a); n = np.array([l[1], -l[0]]); w0 = .75 * w
        c = lambda t, s, k: (a + l * -LINE if t == 0 else e + l * LINE) + n * s * ((w0 if t == 0 else w) / 2 + k)
        quad([at(*c(0, -1, LINE), b), at(*c(0, 1, LINE), b), at(*c(1, 1, LINE), b), at(*c(1, -1, LINE), b)], [sw('black', .5, .5)] * 4)
        ang = np.linspace(-90, 90, 6); s = np.sin(np.radians(ang)); z = np.cos(np.radians(ang)) * .5
        for i in range(5):
            P = [at(*((a if t == 0 else e) + n * s[j] * (w0 if t == 0 else w) / 2), h + z[j] * (w0 if t == 0 else w)) for t, j in ((0, i), (0, i + 1), (1, i + 1), (1, i))]
            quad(P, [sw('pipe', (s[j] + 1) / 2, 1 - t) for t, j in ((0, i), (0, i + 1), (1, i + 1), (1, i))])
    X, H = FOOT; k = LINE; quad([at(-X - k, -H - k, b), at(X + k, -H - k, b), at(X + k, H + k, b), at(-X - k, H + k, b)], [sw('black', .5, .5)] * 4)
    f = h + .13; g = .025; I = [(-X, -H), (X, -H), (X, H), (-X, H)]; J = [(x - g * np.sign(x), u - g * np.sign(u)) for x, u in I]; uv = lambda p: sw('foot', (p[0] + X) / 2 / X, 1 - (p[1] + H) / 2 / H)
    quad([at(*p, f) for p in J], [uv(p) for p in J])
    for i in range(4): j = (i + 1) % 4; quad([at(*I[i], h), at(*I[j], h), at(*J[j], f), at(*J[i], f)], [uv(I[i]), uv(I[j]), uv(J[j]), uv(J[i])])
    return np.array(T), np.array(V)
def paint(a):
    """the emblem's three swatches, calm copper, into the sheet (float array)"""
    C = np.array([[0x5E, 0x33, 0x25], [0xA5, 0x65, 0x4A], [0xC9, 0x8A, 0x68], [0xF0, 0xC4, 0xA4]], float); a_ = lambda x, X, k: np.stack([np.interp(x, X, C[k, i]) for i in range(3)], -1)
    x, y, w, h = SW['pipe']; g = np.tile(a_(np.linspace(0, 1, w), [0, .16, .40, .62, .86, 1], [0, 1, 2, 2, 1, 0])[None], (h, 1, 1)); t = np.linspace(0, 1, h)[:, None, None]; g = g * (1 - .22 * np.clip((t - .55) / .45, 0, 1)); g[:7] = C[3]; a[y:y + h, x:x + w] = g
    x, y, w, h = SW['foot']; g = np.tile(a_(np.linspace(0, 1, h), [0, .2, .3, .8, 1], [3, 3, 2, 1, 0])[:, None], (1, w, 1)); a[y:y + h, x:x + w] = g
    x, y, w, h = SW['black']; a[y:y + h, x:x + w] = (6, 6, 8)
def trim(P, M):
    """P = the machine's painted shells: the base plate's eight corners go inside the feet of the tanks that stand on them"""
    if M not in ('Vat_T3', 'Vat_T4', 'Rocket_T3'): return
    feet = [x['T'].reshape(-1, 3) for x in P if x['node'] == 'body' and shell_rule(x['T'], M) == 'foot']; feet = [((q.min(0) + q.max(0)) / 2, np.ptp(q[:, 0]) / 2) for q in feet]; feet = [(c, r) for c, r in feet if abs(c[0]) > 1]
    front = max(feet, key=lambda f: f[0][2] + (f[0][0] > 0) * .01); rear = min(feet, key=lambda f: f[0][2] - (f[0][0] > 0) * .01); n = 0
    for x in P:
        if x['node'] != 'body' or shell_rule(x['T'], M) != 'plate': continue
        q = x['T'].copy(); mid = (q[..., 2].min() + q[..., 2].max()) / 2; wide = np.abs(q[..., 0]) > np.abs(q[..., 0]).max() - .01
        for (c, r), k, s in ((front, q[..., 2] > mid, 1), (rear, q[..., 2] < mid, -1)):
            e = .9 * r; new = np.where(wide, abs(c[0]) + e, abs(c[0])); nz = np.where(wide, c[2], c[2] + s * e); q[..., 0] = np.where(k, np.sign(q[..., 0]) * new, q[..., 0]); q[..., 2] = np.where(k, nz, q[..., 2])
        x['T'] = q; n += 1
    print('TRIM', M, n, 'plate, front feet', front[0].round(2), round(front[1], 2), 'rear', rear[0].round(2), round(rear[1], 2))
