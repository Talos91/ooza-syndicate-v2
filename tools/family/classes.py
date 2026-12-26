"""What each part of parts.npz is made of. rule(c) looks at the part's machine, node, box; paint(u, c) returns the colours."""
import numpy as np
VIEW = np.array([0, .72, .69])
def rule(c):
    lo, hi = c['lo'], c['hi']; s = hi - lo; M, node = c['M'], c['node']; mid = (lo + hi) / 2
    if M == 'Iris': return 'iris'
    if node == 'rotor': return 'blade'
    if node == 'rack': return 'rack'
    if node == 'turret_yaw': return 'steel'
    n = len(c['T'])
    if lo[1] < .02 and s[1] < .15: return 'plate'
    if n == 320: return 'ring'
    if n == 116: return 'copper' if lo[1] > 4 else 'foot'
    if n == 20: return 'rib'
    if n == 92 and s[0] > 4: return 'frame'
    if n == 636: return 'silo'
    if n == 156: return 'coupling'
    if n == 24 or (n == 28 and mid[2] > .7 and abs(mid[0]) < .1): return 'emblem'
    if n in (136, 220, 230, 172, 94): return 'rubber'
    if n == 1556: return 'coil'
    if n == 396: return 'dome'
    if n == 508: return 'bowl'
    if n == 52: return 'crystal'
    if n == 28 and M == 'Laser' and s[0] < .2: return 'copper'
    if n == 28 and M in ('Vat_T3', 'Vat_T4', 'Rocket_T3') and lo[1] > 1.5: return 'rubber'
    return 'steel'
def paint(u, c):
    k = OVER.get(u) or rule(c); return globals()['p_' + k](c)
OVER = {}
mix = lambda a, b, w: a + (b - a) * np.broadcast_to(w, len(a))[:, None]
def p_steel(c): return c['ramp']('steel', c['v'])
def p_dark(c): return c['ramp']('dark', c['v'])
def p_copper(c): return c['ramp']('copper', c['v'] * 1.08 + .05)
def p_rubber(c):
    r = c['n'] @ np.array([-.45, .72, .53]); return c['ramp']('rubber', c['v'] * .8 + .30 * c['ss'](.86, .99, r))
def disc(c, x, z, r, col, dark=(12, 10, 10)):
    """a bolt seen from above at (x, z)"""
    d = np.hypot(c['p'][:, 0] - x, c['p'][:, 2] - z); up = c['n'][:, 1] > .5; hx = np.hypot(c['p'][:, 0] - x + .3 * r, c['p'][:, 2] - z + .3 * r); col = mix(col, np.array(dark, float), up * c['ss'](1.45 * r, 1.2 * r, d)); st = c['ramp']('steel', .42 + .45 * c['ss'](r, 0, hx)); return mix(col, st, up * c['ss'](1.05 * r, .9 * r, d))
def p_ring(c):
    cu = p_copper(c); st = p_steel(c); mid = (c['lo'] + c['hi']) / 2; R = (c['hi'] - c['lo'])[0] / 2; r = np.hypot(c['p'][:, 0] - mid[0], c['p'][:, 2] - mid[2]); inner = c['n'][:, 0] * (c['p'][:, 0] - mid[0]) + c['n'][:, 2] * (c['p'][:, 2] - mid[2]) < -.3 * r
    col = mix(cu, st, c['ss'](.42, .34, c['u'][:, 1])); col = mix(col, c['ramp']('dark', c['v'] * .6), inner); a = (np.arange(8) + .5) * np.pi / 4
    for t in a: col = disc(c, mid[0] + np.cos(t) * R * .87, mid[2] + np.sin(t) * R * .87, .05 * R + .012, col)
    return col
def p_foot(c):
    y = c['u'][:, 1]; col = p_steel(c); col = mix(col, p_copper(c), c['ss'](.90, .94, y) * (c['n'][:, 1] < .6)); mid = (c['lo'] + c['hi']) / 2; R = (c['hi'] - c['lo'])[0] / 2
    for t in (np.arange(12) + .5) * np.pi / 6: col = disc(c, mid[0] + np.cos(t) * R * .955, mid[2] + np.sin(t) * R * .955, .05, col)
    return col
def p_plate(c): return mix(p_dark(c), p_copper(c), np.exp(-(c['dv'] / .05) ** 2) * (c['p'][:, 1] > c['lo'][1] + .5 * (c['hi'] - c['lo'])[1]))
def p_silo(c):
    y = c['p'][:, 1] - c['lo'][1]; h = (c['hi'] - c['lo'])[1] / 4.6; y = y / h; ss = c['ss']; cu = np.maximum(ss(3.28, 3.32, y), ss(2.33, 2.36, y) * ss(2.62, 2.59, y)); cu = np.maximum(cu, ss(.13, .15, y) * ss(.22, .20, y)); col = mix(p_steel(c), p_copper(c), cu)
    for a in (2.62, 3.28, 3.55): col = mix(col, np.array([14., 12, 13]), np.exp(-((y - a) / .018) ** 2) * .8)
    return col
def p_dome(c): y = c['u'][:, 1]; col = p_copper(c); return mix(col, np.array([14., 12, 13]), np.exp(-((y - .25) / .02) ** 2) * .8)
def p_frame(c):
    """dark bezel between two thin copper lines"""
    f = c['n'] @ np.array([0, .7071, .7071]); e = c['ss'](.045, .025, c['dv']); return mix(p_dark(c), c['ramp']('copper', c['v'] * .85 + .08), e * c['ss'](.2, .5, f))
def p_emblem(c):
    """a copper pipe with a thin black outline, both drawn as the camera sees them (she never turns)"""
    f = c['n'] @ VIEW; q = np.stack([c['p'][:, 0], c['p'] @ np.array([0, .7071, -.7071])], 1); seen = c['fn'] @ VIEW > .02
    if np.ptp(q[:, 0]) > np.ptp(q[:, 1]): edge = np.zeros(len(q))                                   # the short bar under the five pipes
    else:
        a, b = q[:, 1].min(), q[:, 1].max(); t = (q[:, 1] - a) / (b - a); lo, hi = [], []
        for k in (.12, .88): z = q[np.abs(t - k) < .06, 0]; lo.append(z.min()); hi.append(z.max())
        L = lo[0] + (t - .12) / .76 * (lo[1] - lo[0]); R = hi[0] + (t - .12) / .76 * (hi[1] - hi[0]); edge = c['ss'](.62, .70, np.abs((q[:, 0] - (L + R) / 2) / np.maximum((R - L) / 2, .01)))
    col = c['ramp']('copper', np.clip(.52 + .22 * c['ss'](.6, 1., f) + .10 * (c['u'][:, 1] - .5), 0, .84)); return mix(col, np.array([5., 5, 7]), np.maximum(edge, ~seen))
def p_coupling(c):
    x = np.abs(c['u'][:, 0] - .5) * 2; ss = c['ss']; col = mix(p_steel(c), p_copper(c), ss(.70, .72, x) * ss(.90, .88, x)); f = c['n'] @ VIEW; return mix(col, np.array([5., 5, 7]), ss(.70, .66, x) * ss(.45, .6, f))
def p_bowl(c): r = np.hypot(c['p'][:, 0] - (c['lo'] + c['hi'])[0] / 2, c['p'][:, 2] - (c['lo'] + c['hi'])[2] / 2); return mix(p_steel(c), p_copper(c), c['ss'](.90, .93, c['u'][:, 1]) * (r > .8 * r.max()))
def p_blade(c): return c['ramp']('steel', c['v'] * .9 + .30 * np.exp(-(c['dv'] / .05) ** 2))
def p_rack(c):
    """dark block; copper round every tube and along the outer edge of its face"""
    a = np.array([0, np.sin(np.radians(75)), np.cos(np.radians(75))]); f = c['n'] @ a; h = c['p'] @ a; top = h.max(); face = c['ss'](.6, .8, f) * c['ss'](top - .45, top - .35, h); return mix(mix(p_steel(c), p_dark(c), .5), c['ramp']('copper', c['v'] * .9 + .05), face * c['ss'](.075, .05, c['dv']))
def p_crystal(c): return c['ramp']('steel', c['v'])
def p_rib(c):
    """steel strap, a copper line along both edges"""
    o = c['ss'](.055, .035, c['dv']); return mix(p_steel(c), p_copper(c), .75 * o)
def p_coil(c):
    mid = (c['lo'] + c['hi']) / 2; r = np.hypot(c['p'][:, 0] - mid[0], c['p'][:, 2] - mid[2]); y = c['p'][:, 1]; return mix(p_dark(c), c['ramp']('copper', c['v'] * 1.05 + .02), c['ss'](.86, .90, r) * (y > 2.3) * (y < 5.6))
def p_iris(c): return mix(c['ramp']('dark', c['v'] + .10), c['ramp']('steel', np.full(len(c['p']), .80)), .85 * c['ss'](.016, .008, c['dv']) * (c['n'][:, 1] > .3))
