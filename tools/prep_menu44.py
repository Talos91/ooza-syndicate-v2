"""The 3.0 menu at 44 pt (LOCKED: HOME S2 "Yes, lock S2" 2026-12-02, its keys S3 bronze ring 2026-12-03, SCREENS S1 "Yes, lock and build" 2026-12-03) -> assets/ui/menu44.

    python tools/prep_menu44.py "<UI direction 2026-12 - 3.0 remake>/round-02-layout44" assets/ui/menu44
    python tools/prep_menu44.py --check "<...>/round-02-layout44" assets/ui/menu44 <scratch dir>

Every S2 key face (CHANGE, PLAY, HOST, JOIN, SOON, CHALLENGES, UTILITY, NAV-TAB) is one material 9-sliced at [9, 9, 18, 9] pt: the
dark faces are identical apart from their width, so the game keeps ONE dark key (KEY44, from KEY-HOST-102) and ONE gold key (GOLD44,
from KEY-PLAY-148) and 9-slices them to every rect. The bars, wells and the S1 pieces (panel, field, progress, dividers) are
9-sliced from their manifest margins too; the HOME console keeps its native files (768 / 808 pt: the divider columns stay put).
Files are downsampled from the delivery's 4 px/pt to the game's 2 px/pt (Lanczos on premultiplied alpha); originals only read.
No board_cut.py pass: these are parts packs already cut at their final canvases by the director (no boards.json); the --check
step is the guard instead.

--check: every LOCKED original file (all 54 key states / masks of the eight key families, bars, console, wells, S1 pieces) is
rebuilt from the GAME's 2 px/pt file exactly as Kit45 draws it (9-slice to the original's size), brought back to 4 px/pt, and
compared with tools/board_geo_diff.py parts_check (same canvas, alpha shape XOR within its MAX_PCT, metadata unchanged).
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

PX = 4                                               # delivery px per pt
GAME_PX = 2                                          # game px per pt (Kit45.nine)

# family -> (source folder, source base, size pt, slice pt, states, masks per state, mode)
KEY_ST = ["NORMAL", "PRESSED", "SELECTED", "DISABLED"]
KEY_MASKS = {"SELECTED": {"glow": "SELECTED-GLOW-WHITE", "seat": "SELECTED-WHITE"}}
FAMS = {
    "KEY44": ("S3", "KEY-HOST-102x44pt", [102, 44], [9, 9, 18, 9], KEY_ST, KEY_MASKS),
    "GOLD44": ("S3", "KEY-PLAY-148x44pt", [148, 44], [9, 9, 18, 9], KEY_ST, KEY_MASKS),
    "HEADER44": ("S2", "HEADER-BAR-852x54pt", [852, 54], [12, 12, 12, 12], ["STATIC"], {}),
    "NAV44": ("S2", "NAV-BAR-852x58pt", [852, 58], [12, 12, 12, 12], ["STATIC"], {}),
    "WELL44": ("S2", "CURRENCY-1-WELL-92x36pt", [92, 36], [8, 8, 8, 8], ["STATIC"], {}),
    "LEVEL44": ("S2", "LEVEL-WELL-104x36pt", [104, 36], [8, 8, 8, 8], ["STATIC"], {}),
    "PANEL44": ("S1", "PANEL-200x118pt", [200, 118], [13, 13, 13, 13], ["STATIC"], {}),
    "FIELD44": ("S1", "FIELD-102x44pt", [102, 44], [9, 9, 9, 9], ["NORMAL", "FOCUSED", "DISABLED"], {"FOCUSED": {"seat": "FOCUSED-WHITE"}}),
    "PROGRESS44": ("S1", "PROGRESS-200x8pt", [200, 8], [4, 4, 4, 4], ["STATIC"], {"STATIC": {"fill": "FILL-WHITE"}}),
    "DIVIDER-H44": ("S1", "DIVIDER-H-200x1pt", [200, 1], [0, 0, 0, 0], ["STATIC"], {}),
    "DIVIDER-V44": ("S1", "DIVIDER-V-1x100pt", [1, 100], [0, 0, 0, 0], ["STATIC"], {}),
}
GLOW_W = {44: "KEY-UTILITY-44x44pt", 90: "KEY-CHANGE-90x44pt", 128: "KEY-CHALLENGES-128x44pt", 136: "KEY-NAV-TAB-136x44pt",
          168: "KEY-CHALLENGES-168x44pt"}   # KEY44 variants: the shared HOST face, each locked width's own soft glow mask
CONSOLES = {"768x118pt": "CONSOLE-768x118pt", "808x118pt": "CONSOLE-808x118pt"}   # native, dividers at 266 / 502 / 628 pt


def src_dir(root: Path, which: str) -> Path:
    return root / {"S2": "HOME/delivery/S2/parts", "S3": "HOME/delivery/S3/parts"}.get(which, "SCREENS/delivery/S1/parts")


def fname(base: str, st: str) -> str:
    return f"{base}.png" if st == "STATIC" and not base.startswith("KEY") and not base.startswith("FIELD") else f"{base}-{st}.png"


def half(src: Path, dst: Path) -> None:
    im = Image.open(src).convert("RGBA").convert("RGBa")
    k = GAME_PX / PX
    im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS).convert("RGBA").save(dst, optimize=True)


def build(root: Path, out: Path) -> None:
    if (out / "parts").exists():
        shutil.rmtree(out / "parts")
    (out / "parts").mkdir(parents=True)
    parts = {}
    n = tot = 0
    for fam, (which, base, size, sl, states, masks) in FAMS.items():
        sd = src_dir(root, which)
        st = {}
        for s in states:
            f = fname(base, s)
            mk = {ch: f"{base}-{m}.png" for ch, m in masks.get(s, {}).items()}
            for g in [f, *mk.values()]:
                half(sd / g, out / "parts" / g)
                tot += (out / "parts" / g).stat().st_size
                n += 1
            st[s] = {"file": f, "masks": mk}
        v = {"size": size, "slots": {}, "states": st}
        if any(sl):
            v["slice"] = sl
        parts[fam] = {"mode": "stretch", "variants": {f"{size[0]}x{size[1]}pt": v}}
        if fam == "KEY44":
            for w, gb in GLOW_W.items():
                g = f"{gb}-SELECTED-GLOW-WHITE.png"
                half(sd / g, out / "parts" / g)
                tot += (out / "parts" / g).stat().st_size
                n += 1
                vw = json.loads(json.dumps(v))
                vw["size"] = [w, 44]
                vw["states"]["SELECTED"]["masks"]["glow"] = g
                parts[fam]["variants"][f"{w}x44pt"] = vw
    vs = {}
    for k, base in CONSOLES.items():
        half(src_dir(root, "S2") / f"{base}.png", out / "parts" / f"{base}.png")
        tot += (out / "parts" / f"{base}.png").stat().st_size
        n += 1
        w = float(k.split("x")[0])
        vs[k] = {"size": [w, 118.0], "slots": {}, "states": {"STATIC": {"file": f"{base}.png", "masks": {}}}, "fixed_x": 640.0}
    parts["CONSOLE44"] = {"mode": "console", "variants": vs}
    (out / "parts.json").write_text(json.dumps({"revision": "menu44: HOME S2 (LOCKED 2026-12-02), keys S3 bronze (LOCKED 2026-12-03) + SCREENS S1 (LOCKED 2026-12-03)",
                                                "parts": parts}, indent=1), encoding="utf-8", newline=chr(10))
    print(f"{n} files, {len(parts)} families -> {out} ({tot / 1e6:.2f} MB)")


def nine_np(a: np.ndarray, w: int, h: int, m: list) -> Image.Image:
    """Kit45.nine at whole pixels: corners native, edges / centre stretched (m = l, t, r, b in px of `a`)."""
    im = Image.fromarray(a, "RGBA").convert("RGBa")
    IW, IH = im.size
    l, t, r, b = [int(round(x)) for x in m]
    l, r = min(l, w // 2), min(r, w // 2)
    t, b = min(t, h // 2), min(b, h // 2)
    out = Image.new("RGBa", (w, h))
    for sx0, sx1, dx0, dx1 in ((0, l, 0, l), (l, IW - r, l, w - r), (IW - r, IW, w - r, w)):
        for sy0, sy1, dy0, dy1 in ((0, t, 0, t), (t, IH - b, t, h - b), (IH - b, IH, h - b, h)):
            if dx1 > dx0 and dy1 > dy0 and sx1 > sx0 and sy1 > sy0:
                out.paste(im.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS), (dx0, dy0))
    return out.convert("RGBA")


def check(root: Path, game: Path, scratch: Path) -> int:
    """Every locked original vs the game's 9-slice of its 2x file, at the original's canvas, through board_geo_diff.parts_check."""
    if scratch.exists():
        shutil.rmtree(scratch)
    ma, ne = scratch / "master", scratch / "game"
    (ma / "parts").mkdir(parents=True)
    (ne / "parts").mkdir(parents=True)
    pj = json.loads((game / "parts.json").read_text(encoding="utf-8"))["parts"]
    key_src = {"KEY44": "KEY-HOST-102x44pt", "GOLD44": "KEY-PLAY-148x44pt"}
    jobs = []                                        # (original path, game file, slice pt)
    s2 = src_dir(root, "S2")
    for f in sorted(src_dir(root, "S3").glob("KEY-*.png")):   # the keys: S3 bronze ring (LOCKED 2026-12-03)
        fam = "GOLD44" if f.name.startswith("KEY-PLAY") else "KEY44"
        tail = f.name.split("pt-", 1)[1]             # NORMAL.png, SELECTED-GLOW-WHITE.png ...
        w = int(f.name.split("x44pt")[0].rsplit("-", 1)[1])
        gf = f"{key_src[fam]}-{tail}"
        if tail == "SELECTED-GLOW-WHITE.png" and w in GLOW_W:
            gf = f"{GLOW_W[w]}-{tail}"               # the variant of that width carries its own glow
        jobs.append((f, gf, [9, 9, 18, 9]))
    for f in sorted(s2.glob("HEADER-BAR-*.png")):
        jobs.append((f, "HEADER-BAR-852x54pt.png", [12, 12, 12, 12]))
    for f in sorted(s2.glob("NAV-BAR-*.png")):
        jobs.append((f, "NAV-BAR-852x58pt.png", [12, 12, 12, 12]))
    for f in ["CURRENCY-1-WELL-92x36pt.png", "CURRENCY-2-WELL-92x36pt.png"]:
        jobs.append((s2 / f, "CURRENCY-1-WELL-92x36pt.png", [8, 8, 8, 8]))
    jobs.append((s2 / "LEVEL-WELL-104x36pt.png", "LEVEL-WELL-104x36pt.png", [8, 8, 8, 8]))
    for base in CONSOLES.values():
        jobs.append((s2 / f"{base}.png", f"{base}.png", None))
    for fam, (which, base, size, sl, states, masks) in FAMS.items():
        if which != "S1":
            continue
        for s in states:
            jobs.append((src_dir(root, "S1") / fname(base, s), fname(base, s), sl))
            for m in masks.get(s, {}).values():
                jobs.append((src_dir(root, "S1") / f"{base}-{m}.png", f"{base}-{m}.png", sl))
    listing = {}
    for orig, gf, sl in jobs:
        o = Image.open(orig).convert("RGBA")
        shutil.copy(orig, ma / "parts" / orig.name)
        g = np.array(Image.open(game / "parts" / gf).convert("RGBA"))
        gw, gh = round(o.width * GAME_PX / PX), round(o.height * GAME_PX / PX)
        if sl and any(sl):
            r = nine_np(g, gw, gh, [c * GAME_PX for c in sl])
        else:
            r = Image.fromarray(g, "RGBA").resize((gw, gh), Image.LANCZOS)
        r.convert("RGBa").resize(o.size, Image.LANCZOS).convert("RGBA").save(ne / "parts" / orig.name)
        listing[orig.stem] = {"variants": {"file": orig.name, "from": gf, "slice": sl}}
    for d in (ma, ne):
        (d / "parts.json").write_text(json.dumps({"parts": listing}, indent=1), encoding="utf-8")
    sys.path.insert(0, str(Path(__file__).parent))
    import board_geo_diff
    return board_geo_diff.parts_check(ma, ne)


if __name__ == "__main__":
    if sys.argv[1] == "--check":
        sys.exit(check(Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])))
    build(Path(sys.argv[1]), Path(sys.argv[2]))
