"""CIEDE2000 of goo colours against every faction and seat colour. python colour_check.py <picture A>"""
import sys, re, math, numpy as np
from PIL import Image
def lab(c):
    c = np.asarray(c, float) / 255; c = np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)
    x = c @ np.array([[.4124, .2126, .0193], [.3576, .7152, .1192], [.1805, .0722, .9505]]) / np.array([.95047, 1, 1.08883]); f = np.where(x > .008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)
def de(a, b):
    L1, a1, b1 = a; L2, a2, b2 = b; C = (math.hypot(a1, b1) + math.hypot(a2, b2)) / 2; G = .5 * (1 - math.sqrt(C ** 7 / (C ** 7 + 25 ** 7))); a1 *= 1 + G; a2 *= 1 + G
    C1, C2 = math.hypot(a1, b1), math.hypot(a2, b2); h1, h2 = math.degrees(math.atan2(b1, a1)) % 360, math.degrees(math.atan2(b2, a2)) % 360; dh = (h2 - h1 + 180) % 360 - 180
    H = (h1 + dh / 2) % 360; L = (L1 + L2) / 2; Cm = (C1 + C2) / 2; dH = 2 * math.sqrt(C1 * C2) * math.sin(math.radians(dh / 2))
    T = 1 - .17 * math.cos(math.radians(H - 30)) + .24 * math.cos(math.radians(2 * H)) + .32 * math.cos(math.radians(3 * H + 6)) - .2 * math.cos(math.radians(4 * H - 63))
    Sl = 1 + .015 * (L - 50) ** 2 / math.sqrt(20 + (L - 50) ** 2); Sc = 1 + .045 * Cm; Sh = 1 + .015 * Cm * T
    Rt = -math.sin(math.radians(60 * math.exp(-((H - 275) / 25) ** 2))) * 2 * math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7))
    return math.sqrt(((L2 - L1) / Sl) ** 2 + ((C2 - C1) / Sc) ** 2 + (dH / Sh) ** 2 + Rt * (C2 - C1) / Sc * dH / Sh)
h = lambda s: [int(s[i:i + 2], 16) for i in (1, 3, 5)]
src = open('C:/Users/itisf/ooze-wt/painted-trial/scripts/rules.gd', encoding='utf-8').read()
ref = {'VEX': '#267193', 'EMBER': '#E76414', 'AEGIS': '#E4B14E', 'BLOOM': '#7DAF2E', 'NULL': '#A91A56', 'BLOOM neon': '#6fff2a', 'AEGIS neon': '#ffbe19', 'VEX neon': '#19e5ff', 'seat B': '#7dff5a', 'seat E': '#ffd23f'}
im = np.asarray(Image.open(sys.argv[1]).convert('RGB')).reshape(-1, 3); a = im[(im[:, 1] > 150) & (im[:, 0] > 110) & (im[:, 2] < 60) & (im[:, 1] >= im[:, 0])]
m = np.median(a, 0).astype(int); cand = {'A lime (median of %d px)' % len(a): '#%02x%02x%02x' % tuple(m), 'A mid goo': '#%02x%02x%02x' % tuple(np.median(im[(im[:, 1] > 50) & (im[:, 1] < 90) & (im[:, 1] > im[:, 0]) & (im[:, 2] < 25)], 0).astype(int)), 'ink': '#0b0f08', 'deep olive': '#23260f', 'olive': '#4a4a1e', 'peak': '#a59c55', 'peak hot': '#c9c08a', 'rock dark': '#14171c', 'rock mid': '#2b313b', 'rock light': '#666a70', 'peak alt': '#a39a5e', 'metal deck': '#2c3036', 'rock edge': '#8d99a8'}
for n, c in cand.items():
    r = sorted((round(de(lab(h(c)), lab(h(v))), 1), k) for k, v in ref.items()); print('%-28s %s nearest %s' % (n, c, r[:3]))
