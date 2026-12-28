"""Compares a match drawn from an exported pack with the same match drawn from the project (files of tests/pack_match_dump.gd).
python tests/pack_check.py <dir> <project name> <pack name> [more pairs]      exit 1 = something differs
Fails on: a mesh, material, shader or texture drawn from the project and not from the pack; pieces not built on a drawn frame; a
picture that differs in any 40 px square by more than the limit (roads, a machine or a rock gone)."""
import sys
from PIL import Image, ImageChops, ImageStat
LIMIT = 14.0
d, names = sys.argv[1], sys.argv[2:]
bad = 0
def say(ok, what):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what)
for a, b in zip(names[::2], names[1::2]):
    for when in ("first", "later"):
        A, B = [{l.rsplit(" x", 1)[0] for l in open(f"{d}/{n}-{when}.txt", encoding="utf8").read().splitlines()} for n in (a, b)]
        late = [l for l in A | B if l.startswith("PIECES NOT BUILT")]
        say(not late, f"{b} {when}: every road and pier is built" + "".join("\n       " + l for l in late))
        gone = sorted(A - B)
        say(not gone, f"{b} {when}: {len(A)} kinds of drawn meshes, {len(gone)} not in the pack" + "".join("\n       " + l[:230] for l in gone[:8]))
        P, Q = [Image.open(f"{d}/{n}-{when}.png").convert("RGB") for n in (a, b)]
        df = ImageChops.difference(P, Q)
        worst = max((sum(ImageStat.Stat(df.crop((x, y, x + 40, y + 40))).mean) / 3, x, y) for x in range(0, P.width - 39, 40) for y in range(0, P.height - 39, 40))
        say(worst[0] <= LIMIT, f"{b} {when}: worst 40 px square differs by {worst[0]:.1f} of 255 at {worst[1]},{worst[2]} (limit {LIMIT:.0f})")
print("pack_check:", "FAIL" if bad else "PASS")
sys.exit(bad > 0)
