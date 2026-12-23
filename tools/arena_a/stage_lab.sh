#!/bin/bash
# ARENA A LAB BUILD -> one LOCAL gh-pages commit on the remote tip: lab/ <- an exported "Web Lab Arena" folder. Never pushes: prints the
# push line. Root (live), staging/ and CNAME stay untouched (checked). After tools/stage_lab.sh of the lab6-sendring branch.
# Usage:  SRC=C:/path/to/export bash tools/arena_a/stage_lab.sh
set -e
R="$(cd "$(dirname "$0")/../.." && pwd)"; T="${R}-ghpages"
[ -f "$SRC/index.pck" ] || { echo "no \$SRC/index.pck: export the preset 'Web Lab Arena' first"; exit 1; }
grep -q '"args":\[\]' "$SRC/index.html" || { echo "index.html carries test arguments: export again"; exit 1; }
[ "$(stat -c %s "$SRC/index.pck")" -lt 85000000 ] || { echo "pck over 85 MB"; exit 1; }
cd "$R"; [ -z "$(git status --short -uno)" ] || { echo "uncommitted changes"; exit 1; }
git fetch -q origin +gh-pages:refs/remotes/origin/gh-pages
TIP=$(git rev-parse origin/gh-pages)
[ ! -e "$T" ] || { echo "$T exists: look at it and remove it first"; exit 1; }
git worktree prune; git worktree add -q --detach "$T" "$TIP"
cd "$T"
git rm -r -q lab; mkdir -p lab; cp -r "$SRC/"* lab/
find lab \( -name '*.import' -o -name 'pt-*.html' \) -delete
git -c core.autocrlf=false add -A lab
git -c core.autocrlf=false commit -q -m "gh-pages: lab/ = arena A test ($(grep -o 'VERSION := "[0-9.]*' "$R/scripts/rules.gd" | cut -d'"' -f2), painted-trial $(git -C "$R" rev-parse --short HEAD)); root and staging/ untouched"
BAD=$(git diff --name-only "$TIP" HEAD | grep -v '^lab/' || true)
[ -z "$BAD" ] || { echo "TOUCHED OUTSIDE lab/:"; echo "$BAD" | head; exit 1; }
echo "TIP   $TIP"; echo "BUILT $(git rev-parse HEAD)"; git diff --stat "$TIP" HEAD | tail -1
for p in "" :staging :lab; do echo "HEAD$p"; git ls-tree -l "HEAD$p" | grep '.pck$' || true; done
echo "NOT PUSHED. To publish (fast-forward only, never force):"
echo "  git -C \"$T\" push origin HEAD:gh-pages"
