"""PAINTED-MODEL TRIAL: the unit's ONE atlas for candidate B (after build_candidates.py).
python tools/painted_trial/compose_unit_atlas.py <game root> [faction]
RGB = the approved diffuse x the baked AO (strength 0.8), A = the widened neon mask (ONE MAIN COLOUR tint), 512 x 512.
The approved textures are only read; the result is a new file in assets/painted_trial/."""
import sys, os
from PIL import Image, ImageChops

root = sys.argv[1]
f = sys.argv[2] if len(sys.argv) > 2 else "vex"
U = os.path.join(root, "assets", "units")
O = os.path.join(root, "assets", "painted_trial")
dif = Image.open(os.path.join(U, "%s_texture_diffuse.png" % f)).convert("RGB")
ao = Image.open(os.path.join(O, "_%s_B_ao_debug.png" % f)).convert("L").resize(dif.size, Image.LANCZOS)
ao = ao.point(lambda v: int(255 * (0.2 + 0.8 * v / 255.0)))
paint = ImageChops.multiply(dif, Image.merge("RGB", (ao, ao, ao)))
tp = os.path.join(U, "%s_tint_w.png" % f)
if not os.path.exists(tp):
    tp = os.path.join(U, "%s_tint.png" % f)
mask = Image.open(tp).convert("RGB").split()[0]
out = paint.resize((512, 512), Image.LANCZOS)
out.putalpha(mask.resize((512, 512), Image.LANCZOS))
out.save(os.path.join(O, "%s_B_paint.png" % f))
print("wrote", os.path.join(O, "%s_B_paint.png" % f))
