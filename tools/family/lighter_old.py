"""python lighter_old.py: the machines from before the family (old Googatling, --machines=old) get the same lighter copper: *_paint_cb.png -> *_paint_cd.png (new files)."""
import glob, os, numpy as np; from PIL import Image; from astra import copper, lighter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets')
for p in sorted(glob.glob(f'{R}/repaint/*_paint_cb.png') + glob.glob(f'{R}/low_structures/*_paint_cb.png')):
    a = np.asarray(Image.open(p).convert('RGB')).astype(float); w = copper(a)[..., None]; q = a * (1 - w) + lighter(a) * w; Image.fromarray(q.clip(0, 255).round().astype('u1')).save(p.replace('_cb', '_cd')); print(os.path.basename(p), 'copper share %.2f' % w.mean())
