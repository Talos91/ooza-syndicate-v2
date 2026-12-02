"""Life pass (round 03, Daniele LOCKED 2026-12-03): ship reduced copies of the locked art into the game.

  python tools/prep_life44.py            (run from Game/2.0; reads the round-03-life folder of the project root)

- the 27 map shots  round-03-life/map-shots/<id>-wide-1624x750.png -> assets/maps4/thumbs/<id>-shot.webp (812 x 375,
  lossy q82): keyed by map id; MapPool.thumb() returns them before the old 960x540 PNG thumbnails.
- the faction heroes  delivery/H1/HERO-<F>.png (1200x1500) -> assets/ui/life44/hero_<faction>.webp (480 x 600) and
  HERO-<F>-AVATAR.png (512) -> assets/ui/life44/avatar_<faction>.webp (128). AEGIS = faction id "solar".
- life pass Part 2: HOME's dimmed CAMPAIGN card  assets/art/campaign/vex-01.jpg (kept out of "Web") ->
  assets/ui/life44/campaign_vex.webp (240 wide, q70); `--campaign` writes only this one.
Sized to the largest display (MATCH SETUP's 300 x 180 pt map card, its 150 x 180 pt army card) at ~2-3 px/pt.
Each .import is written lossy (compress/mode=1), so the .pck keeps WebP-size copies. The originals stay untouched.
"""
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))      # Game/2.0 (or a clone of it)
ROOT = os.environ.get("OOZE_ROOT", r"C:/Users/itisf/projects/Ooze Syndicate")
LIFE = os.path.join(ROOT, "References", "UI direction 2026-12 - 3.0 remake", "round-03-life")
FACTIONS = {"VEX": "vex", "NULL": "null", "BLOOM": "bloom", "EMBER": "ember", "AEGIS": "solar"}
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/lossy_quality=%.2f
mipmaps/generate=false
"""


def save(im, dst, size, q=82):
    im = im.convert("RGB").resize(size, Image.LANCZOS)
    im.save(dst, "WEBP", quality=q, method=6)
    imp = dst + ".import"
    if not os.path.exists(imp):
        open(imp, "w", newline="\n").write(IMPORT % (q / 100.0))
    return os.path.getsize(dst)


def campaign():
    src = Image.open(os.path.join(HERE, "assets", "art", "campaign", "vex-01.jpg"))
    w = 240
    return save(src, os.path.join(HERE, "assets", "ui", "life44", "campaign_vex.webp"), (w, round(src.height * w / src.width)), 70)


def main():
    if "--campaign" in sys.argv:
        print("campaign %d bytes" % campaign())
        return
    total = campaign()
    shots = os.path.join(LIFE, "map-shots")
    codes = sorted(f[:4] for f in os.listdir(shots) if f.endswith("-wide-1624x750.png"))
    for c in codes:
        total += save(Image.open(os.path.join(shots, c + "-wide-1624x750.png")), os.path.join(HERE, "assets", "maps4", "thumbs", c + "-shot.webp"), (812, 375))
    out = os.path.join(HERE, "assets", "ui", "life44")
    os.makedirs(out, exist_ok=True)
    for F, f in FACTIONS.items():
        h1 = os.path.join(LIFE, "delivery", "H1")
        total += save(Image.open(os.path.join(h1, "HERO-%s.png" % F)), os.path.join(out, "hero_%s.webp" % f), (480, 600))
        total += save(Image.open(os.path.join(h1, "HERO-%s-AVATAR.png" % F)), os.path.join(out, "avatar_%s.webp" % f), (128, 128), 85)
    print("maps %d, heroes %d, %d bytes" % (len(codes), len(FACTIONS), total))


if __name__ == "__main__":
    main()
