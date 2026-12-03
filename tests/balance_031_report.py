"""Tables for tests/balance_031.gd JSONL output (balance prep 2026-12-03, measurement only).
python tests/balance_031_report.py <file.jsonl> [...]   -> one row per (tag, map) and one per tag (all maps)."""
import json
import sys
from collections import defaultdict


def row(name, rs):
    n = len(rs)
    if not n:
        return
    a = sum(r["winner"] == "A" for r in rs)
    b = sum(r["winner"] == "B" for r in rs)
    d = n - a - b
    ts = sorted(r["t"] for r in rs)
    reasons = defaultdict(int)
    for r in rs:
        reasons[r["reason"]] += 1
    ls = sum(r["ls"] >= 0 for r in rs)
    vls = sum(r["vls"] >= 0 for r in rs)
    q = [r["qa"] + r["qb"] for r in rs]
    margin = [abs(r["qa"] - r["qb"]) for r in rs]
    spec_n = sum(len(r["specials"]) for r in rs)
    spec_taken = [s[0] for r in rs for s in r["specials"] if s[0] >= 0]
    gats = sum(r["gats"]["A"] + r["gats"]["B"] for r in rs)
    l180 = sum(1 for r in rs if r["lead"].get("180") in ("A", "B") and r["lead"]["180"] == r["winner"])
    l180n = sum(1 for r in rs if r["lead"].get("180") in ("A", "B"))
    rs_txt = " ".join(f"{k}:{v}" for k, v in sorted(reasons.items()))
    sp = f"{len(spec_taken)}/{spec_n} med {sorted(spec_taken)[len(spec_taken)//2]:.0f}s" if spec_taken else f"0/{spec_n}"
    print(f"{name:<24} n={n:<3} A/B/D {a}/{b}/{d}  t med {ts[n//2]:.0f} min {ts[0]:.0f} max {ts[-1]:.0f}  "
          f"LS {ls}/{n} VLS {vls}/{n}  pts med {sorted(q)[n//2]} margin med {sorted(margin)[n//2]}  "
          f"end[{rs_txt}]  special taken {sp}  gats/match {gats/n:.1f}  lead@3:00 held {l180}/{l180n}")


def main():
    recs = []
    for p in sys.argv[1:]:
        with open(p, encoding="utf-8") as f:
            recs += [json.loads(x) for x in f if x.strip()]
    by_tag = defaultdict(list)
    by_tm = defaultdict(list)
    for r in recs:
        by_tag[r["tag"]].append(r)
        by_tm[(r["tag"], r["map"])].append(r)
    for tag in by_tag:
        for (t, m), rs in sorted(by_tm.items()):
            if t == tag:
                row(f"{tag} {m}", rs)
        row(f"{tag} ALL", by_tag[tag])


if __name__ == "__main__":
    main()
