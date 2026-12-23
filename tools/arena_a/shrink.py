"""ARENA A: small game copies of the artist's textures (the originals stay in References/, never touched).
python tools/arena_a/shrink.py <batch-1/style folder>  ->  assets/arena_a/*-s.png
Area filtered. Owner mask, goo mask's three channels and sprites keep their meaning; one-channel maps are stored as grey."""
import sys, os
from PIL import Image
S, O = sys.argv[1], os.path.join(os.path.dirname(__file__), "..", "..", "assets", "arena_a")
def put(src, dst, size, ch=None):
    im = Image.open(os.path.join(S, src))
    if ch is not None: im = im.getchannel(ch)
    if im.size != size: im = im.resize(size, Image.Resampling.BOX if im.size[0] % size[0] == 0 else Image.Resampling.LANCZOS)
    im.save(os.path.join(O, dst)); print(dst, im.size, im.mode)
put("platform-colour-v2-2048x1024.png", "platform-colour-s.png", (1024, 512))
put("platform-mask-2048x1024.png", "platform-owner-s.png", (1024, 512), "R")
put("road-colour-1024x2048.png", "road-colour-s.png", (512, 1024))
put("goo-tile-mask-1024.png", "goo-mask-s.png", (512, 512))
im = Image.open(os.path.join(S, "goo-sprites-1024x512.png")).convert("LA").resize((512, 256), Image.Resampling.BOX); im.save(os.path.join(O, "goo-sprites-s.png"))
# the rock: rows 0-716 only (the rest is spare), colour + the mask's green (where wet collects) as alpha: one read in arena_rock.gdshader
c = Image.open(os.path.join(S, "rock-tile-colour-1024.png")).convert("RGB"); c.putalpha(Image.open(os.path.join(S, "rock-tile-mask-1024.png")).getchannel("G").point(lambda v: 64 + v * 3 // 4))   # never clear: a clear pixel loses its colour in the compression
c = c.crop((0, 0, 1024, 717)).resize((1024, 512), Image.Resampling.LANCZOS); c.save(os.path.join(O, "rock-tile-s.png")); print("rock-tile-s.png", c.size, c.mode)
