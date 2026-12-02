"""0.30.7 face tint (Daniele 2026-12-02, Desk dec-face-tint = TINT): white masters of the round 9 full-a AI face layers.

The originals in assets/art/vat_screen/<ai>/ (LOCKED 12-01, painted in each AI's tube colour) are never touched; this writes
derivative copies to assets/art/vat_screen/white/<ai>/ that keep every shape (eyes / mouth, the glow halo, the alpha) and turn the
colour into a grey level, so VatScreen multiplies them by the owner's seat ink (= the count digits' ink) in every colour choice,
colour-blind palettes included.

Grey level: the tube body (a saturated colour) -> BODY, the white-hot core -> 1.0, so the hot core still reads after the multiply:
    g = BODY * V + (1 - BODY) * min(r, g, b)     (V = max channel; then normalised so the layer's brightest pixel = 1.0)
Usage (repo root):  python tools/vat_face_white.py
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art", "vat_screen")
AIS = ["vex", "ember", "bloom", "null", "aegis"]
BODY = 0.80


def white(src: str, dst: str) -> None:
    im = Image.open(src).convert("RGBA")
    px = im.load()
    w, h = im.size
    levels = []
    peak = 1e-6
    for y in range(h):
        row = []
        for x in range(w):
            r, g, b, a = px[x, y]
            v = max(r, g, b) / 255.0
            m = min(r, g, b) / 255.0
            lv = BODY * v + (1.0 - BODY) * m
            row.append((lv, a))
            if a > 8:
                peak = max(peak, lv)
        levels.append(row)
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            lv, a = levels[y][x]
            g = int(round(min(1.0, lv / peak) * 255.0))
            op[x, y] = (g, g, g, a)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    out.save(dst, optimize=True)


def main() -> None:
    n = 0
    for ai in AIS:
        for f in sorted(os.listdir(os.path.join(ROOT, ai))):
            if f.endswith(".png"):
                white(os.path.join(ROOT, ai, f), os.path.join(ROOT, "white", ai, f))
                n += 1
    print("white masters:", n)


if __name__ == "__main__":
    main()
