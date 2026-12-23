"""Reads tests/ending_study.gd's lines: python ending_report.py all.jsonl [hit.jsonl]  -> markdown tables on stdout."""
import json, sys, collections, math
def load(p): return [json.loads(l) for l in open(p, encoding="utf-8")]
def sg(x): return (x[0] > x[1]) - (x[0] < x[1])
def flips(series):
    """times the strict leader changed to the other seat (ties in between do not count)"""
    last = 0; n = 0
    for x in series:
        s = sg(x)
        if s and last and s != last: n += 1
        if s: last = s
    return n
def pct(k, n): return "%d %% (%d/%d)" % (round(100 * k / n), k, n) if n else "-"
NAMES = {"ls": "LAST STAND", "a": "surge a", "b": "surge b"}
def table(R, title):
    print("\n**%s**\n" % title)
    print("| Ending | matches | length median (10-90 %) | decided early | tie at 6:00 / to 8:00 | lead changes last 90 s: score / platforms / units | winner = platform leader at 5:00 | behind at 5:00 wins: platforms / units | draws | home side A wins |")
    print("|---|---|---|---|---|---|---|---|---|---|")
    for mode in ["ls", "a", "b"]:
        M = [r for r in R if r["mode"] == mode]
        if not M: continue
        t = sorted(r["t"] for r in M); n = len(M)
        early = [r for r in M if r["reason"] in ("knockout", "towers_only") or r["quota_reason"] == "unreachable"]
        ko = [r for r in M if r["reason"] in ("knockout", "towers_only")]
        avg = lambda k: sum(flips(r[k][-90:]) for r in M) / n
        score = avg("q" if mode == "ls" else "h")
        def behind(k):
            c = w = 0
            for r in M:
                if len(r[k]) < 300 or r["winner"] == "": continue
                s = sg(r[k][299])
                if s == 0: continue
                c += 1; w += (r["winner"] == "A") != (s > 0)
            return w, c
        bh, bu = behind("h"), behind("s")
        side = sum(1 for r in M if r["winner"] and (r["winner"] == "A") != r["swap"])
        dec = sum(1 for r in M if r["winner"])
        print("| %s | %d | %d:%02d (%d-%d s) | %s; knockout %s | %s | %.2f / %.2f / %.2f | %s | %s / %s | %d | %s |" % (NAMES[mode], n, t[n//2] // 60, t[n//2] % 60, t[n//10], t[-1-n//10],
            pct(len(early), n), pct(len(ko), n), "-" if mode == "ls" else "%d / %d" % (sum(r["tie"] for r in M), sum(r["reason"] == "units" for r in M)),
            score, avg("h"), avg("s"), pct(bh[1]-bh[0], bh[1]), pct(*bh), pct(*bu), n - dec, pct(side, dec)))
R = load(sys.argv[1])
print("maps", sorted({r["map"] for r in R}), "level", {r["level"] for r in R}, "not over:", sum(not r["over"] for r in R))
table(R, "All maps")
for m in sorted({r["map"] for r in R}): table([r for r in R if r["map"] == m], m)
if len(sys.argv) > 2:
    H = {(r["map"], r["seed"], r["swap"], r["mode"]): r for r in load(sys.argv[2]) if r["hit"].get("node") is not None}
    B = {(r["map"], r["seed"], r["swap"], r["mode"]): r for r in R}
    print("\n**One producing platform lost at 2:00 (same seeds)**\n\n| Ending | pairs | win rate before | after | cost | knocked out before / after | behind on platforms at 5:00 after |\n|---|---|---|---|---|---|---|")
    keys = [k for k in H if all((k[0], k[1], k[2], m) in H and (k[0], k[1], k[2], m) in B for m in ("ls", "a", "b"))]
    for mode in ["ls", "a", "b"]:
        K = [k for k in keys if k[3] == mode]; n = len(K)
        if not n: continue
        w = lambda D: sum(D[k]["winner"] == "A" for k in K); ko = lambda D: sum(D[k]["winner"] == "B" and D[k]["reason"] == "knockout" for k in K)
        be = [k for k in K if len(H[k]["h"]) >= 300]
        print("| %s | %d | %s | %s | -%d pts | %s / %s | %s |" % (NAMES[mode], n, pct(w(B), n), pct(w(H), n), round(100 * (w(B) - w(H)) / n), pct(ko(B), n), pct(ko(H), n),
            pct(sum(sg(H[k]["h"][299]) < 0 for k in be), len(be))))
