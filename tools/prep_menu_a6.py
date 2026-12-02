"""A6 HOME master (LOCKED 2026-12-02, Daniele: "Yes, lock rounded A6") -> assets/ui/menu45a6 + key caps for both menu kits.

    python tools/prep_menu_a6.py "<UI direction 2026-12 - 3.0 remake>/round-01/delivery/A6-home/M45" assets/ui/menu45a6
    python tools/prep_menu_a6.py --caps assets/ui/menu45          (adds "caps" to the 45B kit's key families)
    python tools/prep_menu_a6.py --check "<A6>/M45" assets/ui/menu45a6 <scratch dir>   (board_geo_diff --parts of the game set vs A6)

Imports only the nine HOME families LOCKED.txt names (HEADER-CABINET, NAV-CABINET, NAV-BUTTON, HERO-CABINET, PRIMARY-WIDE, KEY-SMALL,
UTILITY-BUTTON, COUNTER-WELL, LEVEL-WELL), every state and mask, downsampled from the master's 4 px/pt to the game's 2 px/pt
(Lanczos, premultiplied), never edited; parts.json in the game's format (tools/prep_menu45.py: family -> variant -> size, slots,
slice, states -> file + masks, in pt). The originals are only read.

"caps" (ui-home-0307, Daniele 2026-12-02: "all buttons should be at least 30% bigger"): Kit45 draws a key bigger than its native
size as the native part scaled evenly to the new height with its two end caps kept whole and only the face between them stretched
across. A cap is the widest of: the alpha shape margin (tools/board_cut.py shape_margins: corners, chamfers), every column whose
paint differs from the face's middle column (bolts, lamps, rims) in any state or mask, and 0.25 x height; never over 40 % of the
width. In pt at the native size.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HOME = ["HEADER-CABINET", "NAV-CABINET", "NAV-BUTTON", "HERO-CABINET", "PRIMARY-WIDE", "KEY-SMALL", "UTILITY-BUTTON", "COUNTER-WELL",
        "LEVEL-WELL"]
KEYS = ["KEY-SMALL", "PRIMARY-WIDE", "NAV-BUTTON", "UTILITY-BUTTON", "SUB-TAB", "TIER-TAB", "LEVEL-WELL", "COUNTER-WELL", "HERO-CABINET", "SELECTOR-CARD"]


def caps_of(files, w_pt: float, h_pt: float):
    """[left, right] cap widths in pt (see the module note) from the part's state / mask files."""
    l = r = 0
    w = None
    for f in files:
        a = np.array(Image.open(f).convert("RGBA")).astype(int)
        h, w = a.shape[:2]
        mid = a[:, w // 2:w // 2 + 1, :]
        diff = np.abs(a - mid)
        alpha = diff[:, :, 3].max(axis=0) > 12
        paint = ((diff[:, :, :3].max(axis=2) > 40) & (a[:, :, 3] > 64)).mean(axis=0) > 0.12
        col = alpha | paint
        xs = np.where(col)[0]
        left = xs[xs < w // 2]
        right = xs[xs >= w // 2]
        if left.size:
            l = max(l, int(left.max()) + 1)
        if right.size:
            r = max(r, w - int(right.min()))
    px = w / w_pt
    lo = 0.25 * h_pt
    cap = 0.4 * w_pt
    return [round(min(max(l / px, lo), cap), 2), round(min(max(r / px, lo), cap), 2)]


def add_caps(kit: Path) -> None:
    pj = json.loads((kit / "parts.json").read_text(encoding="utf-8"))
    for fam in KEYS:
        p = pj["parts"].get(fam)
        if p is None:
            continue
        for vn, v in p["variants"].items():
            files = []
            for s in v["states"].values():
                files.append(kit / "parts" / s["file"])
                files += [kit / "parts" / m for m in s.get("masks", {}).values()]
            v["caps"] = caps_of([f for f in files if f.exists()], float(v["size"][0]), float(v["size"][1]))
            print(f"{kit.name} {fam} {vn}: caps {v['caps']}")
    (kit / "parts.json").write_text(json.dumps(pj, indent=1), encoding="utf-8", newline=chr(10))


def half(src: Path, dst: Path) -> None:
    im = Image.open(src).convert("RGBA")
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(dst, optimize=True)


def import_a6(a6: Path, out: Path) -> None:
    pj = json.loads((a6 / "parts.json").read_text(encoding="utf-8"))
    sc = float(pj["scale"])
    (out / "parts").mkdir(parents=True, exist_ok=True)
    fams = {}
    n = tot = 0
    for name in HOME:
        p = pj["parts"][name]
        vs = {}
        for vn, v in p["variants"].items():
            st = {}
            for sn, s in v["states"].items():
                masks = {k: Path(f).name for k, f in s.get("mask_files", {}).items()}
                st[sn] = {"file": Path(s["file"]).name, "masks": masks}
                for f in [s["file"], *s.get("mask_files", {}).values()]:
                    half(a6 / f, out / "parts" / Path(f).name)
                    tot += (out / "parts" / Path(f).name).stat().st_size
                    n += 1
            e = {"size": v["size_pt"], "slots": {k: [round(c / sc, 2) for c in r] for k, r in v.get("slots_px", {}).items()},
                 "states": st}
            sl = v.get("slice_px") or p.get("slice_px")
            if sl:
                e["slice"] = [c / sc for c in sl]
            vs[vn] = e
        fams[name] = {"mode": p["mode"], "variants": vs}
    (out / "parts.json").write_text(json.dumps({"revision": "A6-home (LOCKED 2026-12-02)", "parts": fams}, indent=1), encoding="utf-8", newline=chr(10))
    print(f"{n} files, {len(HOME)} families -> {out} ({tot / 1e6:.2f} MB)")
    add_caps(out)


def check(a6: Path, game: Path, scratch: Path) -> int:
    """The game's 2x files back at the master's 4 px/pt beside the untouched rest of A6, then board_geo_diff --parts vs A6."""
    if scratch.exists():
        shutil.rmtree(scratch)
    shutil.copytree(a6, scratch)
    for f in (game / "parts").glob("*.png"):
        m = Image.open(a6 / "parts" / f.name)
        Image.open(f).convert("RGBA").resize(m.size, Image.LANCZOS).save(scratch / "parts" / f.name)
    sys.path.insert(0, str(Path(__file__).parent))
    import board_geo_diff
    return board_geo_diff.parts_check(a6, scratch)


if __name__ == "__main__":
    if sys.argv[1] == "--caps":
        add_caps(Path(sys.argv[2]))
    elif sys.argv[1] == "--check":
        sys.exit(check(Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4])))
    else:
        import_a6(Path(sys.argv[1]), Path(sys.argv[2]))
