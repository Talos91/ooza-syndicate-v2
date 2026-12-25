"""ARENA A, Astra's cartoon batch 2 (road, bark, bridges): small game copies, originals never touched.
python tools/arena_a/shrink_toon2.py <.../batch-2/style-cartoon>  ->  assets/arena_a/road-colour-c.png, b2/*-c.png, b2/root-kit-c.glb, b2/bed-shelves-c.glb
Bark alpha = where wet collects (mask green), 64-255 like the rock tile. Bridge sheets at 512."""
import sys, os, shutil, subprocess
from PIL import Image
RIM = (150, 160, 170)
S, H = sys.argv[1], os.path.dirname(os.path.abspath(__file__)); O = os.path.join(H, "..", "..", "assets", "arena_a")
Image.open(S + "/road-colour-1024x2048.png").convert("RGB").resize((512, 1024), Image.Resampling.BOX).save(O + "/road-colour-c.png")
c = Image.open(S + "/root-bark-colour-1024x512.png").convert("RGB"); c.putalpha(Image.open(S + "/root-bark-mask-1024x512.png").getchannel("G").point(lambda v: 64 + v * 3 // 4)); c.save(O + "/b2/root-bark-c.png")
for k in ("rbpost", "rbram", "rbhex", "rbrot"):
    Image.open(f"{S}/{k}-colour-1024.png").convert("RGB").resize((512, 512), Image.Resampling.BOX).save(f"{O}/b2/{k}-c.png")
# rbhex: the sheet's tile rims are as dark as the tiles, so on screen only the hair-thin light between two tiles was left and it broke into
# speckles. Our copy gets a light grey rim where the kit's own sheet has its rim (same UVs).
kit = Image.open(O + "/../kit3/tex/rbhex_body_basecolor.png").convert("L").resize((512, 512)); hx = Image.open(O + "/b2/rbhex-c.png")
rim = kit.point(lambda v: max(0, min(255, (v - 78) * 9))); hx.paste(Image.new("RGB", hx.size, RIM), (0, 0), rim); hx.save(O + "/b2/rbhex-c.png")
shutil.copyfile(S + "/root-kit-painted.glb", O + "/b2/root-kit-c.glb")
subprocess.run([sys.executable, H + "/rock_edges.py", S + "/bed-shelves-painted.glb", O + "/b2/bed-shelves-c.glb"], check=True)
