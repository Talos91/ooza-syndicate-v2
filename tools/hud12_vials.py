"""Skill-plate vials for the round-12 HUD (0.30.5, Daniele 12-01: "the charge goo must fill from EMPTY to the TOP").

The style-round-12 plates (assets/ui/hud12/02-skill-*.png, cut by board_cut.py) carry GREY GOO PAINTED INTO THE VIALS
(rows 42..127 of 172 source px) and their player-goo mask covers only that painted part, so in game the grey goo always
showed (white) over the empty blue glass and the faction tint could never pass ~3/4 of the tube.

This makes derivatives (the cut originals stay as they are):
  02-skill-<x>-empty.png                    the plate with the painted goo replaced by the empty glass of the same column
  masks/02-skill-<x>--player-goo-full.png   the goo for the WHOLE glass window (rows 10..127), the painted goo's
                                            left-right shading kept, the original mask's rounded caps at both ends
Usage: python tools/hud12_vials.py   (from Game/2.0; idempotent)
"""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent.parent / "assets" / "ui" / "hud12"
PLATES = ["02-skill-ghost", "02-skill-sever", "02-skill-split"]
GLASS_TOP = 10          # first source row of the vial glass (row 8-9 = the rim)
GLASS_ROWS = range(16, 39)   # rows of empty glass sampled per column
BODY_ROW = 80           # a mid row of the painted goo (its left-right profile)


def run() -> None:
    for name in PLATES:
        shell = Image.open(HERE / f"{name}.png").convert("RGBA")
        mask = Image.open(HERE / "masks" / f"{name}--player-goo.png").convert("RGBA")
        W, H = shell.size
        bbox = mask.getchannel("A").getbbox()        # (9, 42, 131, 128)
        m_top, m_bot = bbox[1], bbox[3] - 1
        empty = shell.copy()
        px, sp, mp = empty.load(), shell.load(), mask.load()
        for x in range(W):
            if all(mp[x, y][3] == 0 for y in range(m_top, m_bot + 1)):
                continue
            g = [0.0, 0.0, 0.0]
            for y in GLASS_ROWS:
                for c in range(3):
                    g[c] += sp[x, y][c] / len(GLASS_ROWS)
            for y in range(m_top, m_bot + 1):
                # the column's own empty look replaces the paint fully above the bottom cap (the painted top's soft
                # edge and the goo's side highlights would leave a seam), and by the mask's coverage in the cap
                a = 1.0 if y < m_bot - 4 else mp[x, y][3] / 255.0
                if a <= 0.0:
                    continue
                o = sp[x, y]
                px[x, y] = tuple(int(round(o[c] * (1.0 - a) + g[c] * a)) for c in range(3)) + (o[3],)
        empty.save(HERE / f"{name}-empty.png")

        full = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        fp = full.load()
        lum = {x: sum(sp[x, BODY_ROW][:3]) / 3.0 for x in range(W) if mp[x, BODY_ROW][3] > 0}
        # each vial's brightest painted column = 1.0 (the shading only, never darker than 0.6)
        vials = []
        for x in sorted(lum):
            if vials and x == vials[-1][-1] + 1:
                vials[-1].append(x)
            else:
                vials.append([x])
        shade = {}
        for v in vials:
            hi = max(lum[x] for x in v)
            for x in v:
                shade[x] = max(0.6, lum[x] / hi)
        cap = 3                                        # the original's top cap rows (m_top .. m_top + 2)
        for x in shade:
            s = int(round(255 * shade[x]))
            for y in range(GLASS_TOP, m_bot + 1):
                a = mp[x, BODY_ROW][3]
                if y < GLASS_TOP + cap:
                    a = min(a, mp[x, m_top + (y - GLASS_TOP)][3])  # the rounded top, moved up to the glass top
                elif y >= m_bot - 4:
                    a = min(a, mp[x, y][3])                        # the rounded bottom as cut
                if a > 0:
                    fp[x, y] = (s, s, s, a)
        full.save(HERE / "masks" / f"{name}--player-goo-full.png")
        print(name, "window rows", GLASS_TOP, "..", m_bot, "cols", [(v[0], v[-1]) for v in vials])


if __name__ == "__main__":
    run()
