#!/usr/bin/env bash
# One headless suite, judged against the line's known failures. Used by CI (.github/workflows/suites.yml) and locally:
#   tools/ci/run_suite.sh <suite>            e.g. sim, net, maps4, map_pool, round_r, ui_kit, lobby_stay, ai_curve
#   (tests/test_<suite>.tscn when there is one: a scene suite with the autoloads, -- --no-notice --no-account)
#   GODOT=<Godot 4.6.1 binary> (default: godot on PATH)   CAP=<timeout in s> (default 900)   LINE=main|proto|demo
# The line comes from Rules.VERSION ("-proto" -> proto, "-demo" -> demo, else main) unless LINE is set.
#   tools/ci/baseline/<line>/<suite>.txt   FAIL lines that are known and allowed (exactly as printed, one per line)
#   tools/ci/baseline/<line>/<suite>.errors.txt   SCRIPT ERROR lines that are known and allowed (the message, one per line).
#     Since optimise-0364 any other SCRIPT ERROR fails the run: Godot prints it, skips the rest of that function and still
#     exits 0, so a suite could say PASS with half its checks never run.
#   tools/ci/baseline/<line>/nonblocking   suites that are reported but never fail the run (one name per line)
# Exit 0 = no new FAIL line and no new SCRIPT ERROR. A timeout, or a non-zero exit without any FAIL line (a crash), fails unless nonblocking.
# Logs: ci-logs/test_<suite>.log, plus <suite>.fails / .new / .gone (known lines that no longer fail: trim the baseline).
set -uo pipefail
suite="${1:?usage: tools/ci/run_suite.sh <suite>}"
GODOT="${GODOT:-godot}"
CAP="${CAP:-900}"
cd "$(dirname "$0")/../.."
logs="ci-logs"
mkdir -p "$logs"
log="$logs/test_$suite.log"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"

if [ -z "${LINE:-}" ]; then
	ver=$(sed -n 's/^const VERSION := "\([^"]*\)".*/\1/p' scripts/rules.gd)
	case "$ver" in
		*-proto*) LINE=proto ;;
		*-demo*) LINE=demo ;;
		*) LINE=main ;;
	esac
fi
base="tools/ci/baseline/$LINE"

if [ ! -f "tests/test_$suite.gd" ]; then
	echo "SKIP $suite: tests/test_$suite.gd is not on this branch" | tee -a "$summary"
	exit 0
fi

start=$(date +%s)
if [ -f "tests/test_$suite.tscn" ]; then          # a scene suite (it needs the autoloads, e.g. the real Menu + Net: lobby_stay)
	timeout "$CAP" "$GODOT" --headless --path . "res://tests/test_$suite.tscn" -- --no-notice --no-account > "$log" 2>&1
else
	timeout "$CAP" "$GODOT" --headless --path . --script "res://tests/test_$suite.gd" > "$log" 2>&1
fi
code=$?
secs=$(( $(date +%s) - start ))

clean() { sed 's/\r$//; s/[[:space:]]*$//' | grep -v '^$' | sort -u; }
grep -E '^FAIL' "$log" | clean > "$logs/$suite.fails"
if [ -f "$base/$suite.txt" ]; then clean < "$base/$suite.txt" > "$logs/$suite.known"; else : > "$logs/$suite.known"; fi
comm -23 "$logs/$suite.fails" "$logs/$suite.known" > "$logs/$suite.new"
comm -13 "$logs/$suite.fails" "$logs/$suite.known" > "$logs/$suite.gone"
sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -oE '(SCRIPT ERROR|USER SCRIPT ERROR): .*' | clean > "$logs/$suite.errors"
if [ -f "$base/$suite.errors.txt" ]; then clean < "$base/$suite.errors.txt" > "$logs/$suite.errors.known"; else : > "$logs/$suite.errors.known"; fi
comm -23 "$logs/$suite.errors" "$logs/$suite.errors.known" > "$logs/$suite.errors.new"
nonblocking=0
if [ -f "$base/nonblocking" ] && sed 's/\r$//' "$base/nonblocking" | grep -qx "$suite"; then nonblocking=1; fi

total=$(wc -l < "$logs/$suite.fails")
new=$(wc -l < "$logs/$suite.new")
gone=$(wc -l < "$logs/$suite.gone")
errs=$(wc -l < "$logs/$suite.errors.new")
verdict=ok
if [ "$code" -eq 124 ]; then
	verdict="timeout after ${CAP} s"
elif [ "$new" -gt 0 ]; then
	verdict="$new new FAIL line(s)"
elif [ "$errs" -gt 0 ]; then
	verdict="$errs new SCRIPT ERROR(s)"
elif [ "$code" -ne 0 ] && [ "$total" -eq 0 ]; then
	verdict="exit $code without FAIL lines (crash?)"
fi

line="$suite [$LINE]: exit $code in ${secs} s, $total FAIL ($new new, $gone known no longer failing), $errs new SCRIPT ERROR -> $verdict"
[ "$nonblocking" -eq 1 ] && line="$line (nonblocking)"
echo "$line"
echo "- $line" >> "$summary"
if [ "$new" -gt 0 ]; then
	echo "New FAIL lines ($suite):"
	head -n 40 "$logs/$suite.new"
	{ echo '```'; head -n 40 "$logs/$suite.new"; echo '```'; } >> "$summary"
fi
if [ "$errs" -gt 0 ]; then
	echo "New SCRIPT ERRORs ($suite; the line number follows each in $log):"
	head -n 20 "$logs/$suite.errors.new"
	{ echo '```'; head -n 20 "$logs/$suite.errors.new"; echo '```'; } >> "$summary"
fi
if [ "$gone" -gt 0 ]; then
	echo "Known FAIL lines that passed this time - remove them from $base/$suite.txt:"
	head -n 40 "$logs/$suite.gone"
fi

if [ "$verdict" != ok ] && [ "$nonblocking" -eq 0 ]; then exit 1; fi
exit 0
