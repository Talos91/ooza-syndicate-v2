"""The copper name of the loading screen for HOME: crops Astra's splash layers (never edited) to the glow's box, at the size HOME needs.
Usage: python tools/prep_home_logo.py "<References>/Art direction 2026-12 - menus units first/splash-layers"  -> assets/ui/hud_i5/logo.png, logo-glow.png"""
import sys
from PIL import Image
for src, out in (("01b-name", "logo"), ("01c-name-glow", "logo-glow")):
    im = Image.open("%s/%s.png" % (sys.argv[1], src)).convert("RGBA").crop((596, 301, 1668, 774))
    im.convert("RGBa").resize((804, 355), Image.LANCZOS).convert("RGBA").save("assets/ui/hud_i5/%s.png" % out, optimize=True)
