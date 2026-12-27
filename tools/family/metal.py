"""python metal.py <copper_master.png> <out dir>: the machines' copper in other metals (Daniele 2026-12-26: "too orange, I'd like it more goldish or silverish").
Only the metal changes: every copper pixel keeps its place on the light-to-dark ramp, so wear, highlights and bolts stay. Writes family_paint_<k>.png: G champagne gold, S warm silver, B1 dark antique bronze, B2 lighter statue bronze, B3 polished light bronze, B4 the same a little darker, highlights kept (the game's, with the shine of family_body.gdshader; Daniele 2026-12-27); new files."""
import sys, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter, distance_transform_edt; from astra import H, NEW, lum, lighter
# brighter than they should look: the game's light curve takes about a fifth of the mid tones
RAMP = dict(G=H('120E09 3C301E 7D6742 C4A46C EFD29C FFEDC8 FFF8E8'), S=H('0E0E0E 353433 706E6A B2AFA9 E4E0D8 F8F6F1 FFFEFC'),
    B1=H('0A0705 21180E 4A3720 78603A A0835A E6CB98 FFF2D2'), B2=H('0E0A06 2C1F12 664A2B A27B4A D0A56C F6DBA8 FFF5DE'), B3=H('100B06 352516 805C3A C2965A E8C084 FCE6B8 FFF8E6'), B4=H('0E0A05 2E2013 704F30 AB824C D5AB71 F8DFAE FFF8E6'))
# bronze: more metal contrast. (shading: how much stronger than its surroundings a light or dark spot is; edge: worn bright rim, luminance added at the border of a part; k: contrast round the middle tone)
FORGE = dict(B1=(1.9, 92, 1.25), B2=(1.7, 62, 1.2), B3=(.45, 58, 1.25), B4=(.45, 58, 1.25))
def forge(l, w, k):
    a, e, c = FORGE[k]; m = w > .5; g = l; n = np.maximum(gaussian_filter(w, 14), 1e-3); mean = gaussian_filter(l * w, 14) / n; d = distance_transform_edt(m)
    q = 176 + (mean - 176) * c + (l - mean) * a + (4 if a < 1 else -12) + e * np.exp(-np.maximum(d - 1.5, 0) / 3.2) * (l > 95)
    if a < 1: q = np.where(g - mean < -26, np.minimum(q, mean + (g - mean) * 1.9), q)                                       # polished: grain and dirt go, bolts and seams stay dark
    y0, x0 = (np.array(l.shape) * (.935, .32)).astype(int); q[y0:, x0:] = 176 + (l[y0:, x0:] - 176) * 1.45 + 14                    # the emblem's own swatches: light pipes, dark sides
    return np.clip(q, 0, 255)
def weight(a):
    """how much of a pixel is copper: warm where all the steel is blue; pale highlights too"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]; return np.clip(((r - b) / np.maximum(r, 1) - .05) / .10, 0, 1) * (r >= g) * np.clip((g - b * .78) / np.maximum(b * .08, 1), 0, 1)
def metal(a, k):
    l = lum(a); X = lum(lighter(NEW)); w = weight(a); l = forge(l, w, k) if k in FORGE else l; w = w[..., None]; return a * (1 - w) + np.stack([np.interp(l, X, RAMP[k][:, i]) for i in range(3)], -1) * w
if __name__ == '__main__':
    a = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float); print('metal share %.3f' % weight(a).mean())
    for k in RAMP: Image.fromarray(metal(a, k).clip(0, 255).round().astype('u1')).save(f'{sys.argv[2]}/family_paint_{k}.png')
