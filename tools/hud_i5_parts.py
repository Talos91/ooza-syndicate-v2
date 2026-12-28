"""Astra's painted interface parts into the game in ONE step (the test interface, --hud-i5).
  python tools/hud_i5_parts.py "<.../interface-11>" [--check]        --check = only look, change nothing.
Checks every PNG of painted/ against parts.json (canvas, clear 16 px border, a repeating middle really repeats), copies those the game draws
into assets/ui/hud_i5 (same names), writes scripts/hud_i5_parts.gd (fixed corners + repeat lengths from parts.json) and removes the flat
stand-ins (flat-*) whose painted part has come. Then: the Godot import, pictures, export. Exit 1 = something does not fit; nothing is copied then."""
import glob, json, os, shutil, sys
import numpy as np
from PIL import Image
src, check, new = sys.argv[1], "--check" in sys.argv, "--new" in sys.argv      # --new = also parts the game does not draw yet
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); dst = os.path.join(root, "assets/ui/hud_i5"); PAD = 16
P = {p["name"]: p for p in json.load(open(os.path.join(src, "parts.json"), encoding="utf8"))["parts"]}
bad = []; margin = {}; repeat = {}; todo = []; unused = []
def repeats(p):                                             # {"x": 72}: "repeat" {axis, length} (or a list of them), or repeat_length alone
    r = p.get("repeat") or []; r = [r] if isinstance(r, dict) else r
    out = {q.get("axis", "x"): int(q["length"]) for q in r if "length" in q}      # (the send sectors' "repeat" counts pieces: not this)
    if not out and p.get("repeat_length"): out = {"x": int(p["repeat_length"])}
    if p.get("mode") == "repeat" and not out: bad.append(p["name"] + ": says repeat, gives no length")
    return out
for f in sorted(glob.glob(os.path.join(src, "painted", "*.png"))):
    n = os.path.basename(f)[:-4]; base = n if n in P else n.rsplit("-", 1)[0]    # key-oval-lit, skill-armed = states of key-oval, skill
    if base not in P: bad.append(n + ": not in parts.json"); continue
    p = P[base]; im = Image.open(f).convert("RGBA"); a = np.asarray(im).astype(int); w, h = im.size
    if [w, h] != p["canvas_size"]: bad.append("%s: canvas %dx%d, parts.json %s" % (n, w, h, p["canvas_size"])); continue
    old = os.path.join(dst, n + ".png"); known = os.path.exists(old)
    if known and Image.open(old).size != (w, h) and p["margins"] != "fixed": print("%s: now %dx%d (its middle stretches: fits)" % (n, w, h))
    elif known and Image.open(old).size != (w, h): bad.append("%s: canvas %dx%d, the game's %s" % (n, w, h, Image.open(old).size))
    al = a[..., 3].copy(); al[PAD:h - PAD, PAD:w - PAD] = 0
    if al.max() > 24: bad.append("%s: paint in the clear border (alpha %d)" % (n, al.max()))
    m = p["margins"]; r = repeats(p)
    if m != "fixed": margin[n] = m
    if r:
        repeat[n] = r
        for ax, L in r.items():
            i = 0 if ax == "x" else 1; lo = PAD + (0 if m == "fixed" else m[i]); hi = (w, h)[i] - PAD - (0 if m == "fixed" else m[i + 2])
            b = np.moveaxis(a[..., :3] * (a[..., 3:] / 255.0), 1 - i, 0)
            if lo + L > hi: bad.append("%s: the repeat (%d) is longer than the middle (%d)" % (n, L, hi - lo)); continue
            step = np.abs(np.diff(b[lo:lo + L], axis=0)).mean(axis=1).max(); seam = np.abs(b[lo + L - 1] - b[lo]).mean()
            print("%s: repeats every %d px (%s), jump at the seam %.1f, inside at most %.1f" % (n, L, ax, seam, step))
            if seam > max(step * 1.5, 6): bad.append("%s: a seam shows where it repeats (%.1f against %.1f)" % (n, seam, step))
            if (hi - lo) % L and n in ("panel-tab", "machine-card", "key-oval", "chat-field"): print("  NOTE %s: middle %d is no multiple of %d (the chat page tiles the whole middle)" % (n, hi - lo, L))
    (todo if known or new else unused).append((n, f))
have = {n for n, _ in todo}
flat = [os.path.basename(f)[5:-4] for f in glob.glob(os.path.join(dst, "flat-*.png"))]
menu = {"key-bottom", "header", "panel", "housing-middle"} <= have                # HOME changes as a whole: only when its own parts are in the folder
keep = [n for n in flat if not (menu and n in have)]
missing = sorted(os.path.basename(f)[:-4] for f in glob.glob(os.path.join(dst, "*.png")) if not os.path.basename(f).startswith(("flat-", "logo")))
missing = [n for n in missing if n not in have]
print("%d parts for the game; not drawn by the game (yet): %s" % (len(todo), ", ".join(n for n, _ in unused) or "none"))
print("still the older painting:", ", ".join(missing) or "none", "| flat stand-ins kept:", ", ".join(keep) or "none")
for b in bad: print("FAIL", b)
if bad or check: print("hud_i5_parts:", "%d FAILED, nothing changed" % len(bad) if bad else "PASS (check only)"); sys.exit(bool(bad))
for n, f in todo: shutil.copyfile(f, os.path.join(dst, n + ".png"))
for n in flat:
    if n not in keep:
        for e in (".png", ".png.import"):
            q = os.path.join(dst, "flat-" + n + e); os.path.exists(q) and os.remove(q)
for n, p in P.items():                                      # (parts not in this folder keep their corners too)
    if p["margins"] != "fixed": margin.setdefault(n, p["margins"])
    if n in missing: continue
margin.update({"flat-key-oval": [63, 64, 63, 64], "flat-tube-collar": [3, 4, 3, 4]})
g = lambda d: "{\n" + "".join("\t%s: %s,\n" % (json.dumps(k), json.dumps(d[k])) for k in sorted(d)) + "}\n" if d else "{}\n"
open(os.path.join(root, "scripts/hud_i5_parts.gd"), "w", encoding="utf8", newline="\n").write(
    "class_name HudI5Parts\n## Written by tools/hud_i5_parts.py from Astra's parts.json: do not edit by hand.\n"
    "## MARGIN = [left, top, right, bottom] shape px that never stretch; REPEAT = the length after which a middle repeats (none = it stretches).\n"
    "const MARGIN := " + g(margin) + "const REPEAT := " + g(repeat))
print("hud_i5_parts: PASS, %d copied" % len(todo))
