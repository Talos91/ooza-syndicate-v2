"""Gaps between the visible letters (cap height) and the inner edge of their frame, from TextProbe's lists (--text-gaps).
    python tools/text_gaps.py <dir> <size, 2532x1170> <px per pt> [min_pt] [scene ...]
The inner edges come from the painted parts themselves: from the word outwards to the first copper (or, on gold, dark) row."""
import json, glob, os, sys
import numpy as np
from PIL import Image
A = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "hud_i5")
PAD = 16
# windows in shape px from the part's own edges: (x0, y0, x1, y1, left / right / top / bottom anchored) - the inside of the rim
T = {}


def tex(n):
    if n not in T:
        T[n] = np.asarray(Image.open(os.path.join(A, n + ".png")).convert("RGBA")).astype(int)[PAD:-PAD, PAD:-PAD]
    return T[n]


# top and bottom rim in shape px: from the part's edge to where the glass begins (read off the parts' own pixel rows)
RIMS = {"key-oval": (5, 7), "key-bottom": (5, 7), "key-map": (5, 7), "key-picture": (5, 7), "key-gold": (11, 12), "key-round": (12, 19), "header": (7, 13),
        "hint-bar": (10, 12), "panel": (7, 13), "machine-card": (12, 14), "quote-box": (7, 13), "panel-tab": (7, 13), "price-plate": (5, 6), "play-raised": (21, 25),
        "rim": (10, 10)}


def rims(n):
    return RIMS.get(n, (0, 0))


# parts with several windows: (name, x0, y0, x1, y1) in shape px of the unscaled part, measured on the art
WIN = {
    "skill": [("pill", 6, 143, 210, 247)],
    "key-skill-choice": [("word", 0, 98, 234, 150)],
    "action-key": [("name", 0, 87, 233, 147), ("price", 66, 150, 168, 200)],
}


def windows(d):
    x, y, w, h = d["r"]
    u = d["u"] * d["s"]
    n = d["p"]
    if n in WIN:
        out = []
        for nm, x0, y0, x1, y1 in WIN[n]:
            t, b = inner(n, x0, y0, x1, y1)
            out.append((n + "/" + nm, x + x0 * u, y + t * u, x + x1 * u, y + b * u))
        return out
    if n == "top-bar":
        return []
    if "tab" in d:
        m = {"panel-tab": 132, "quote-box": 86}[n]
        a = tex(n)
        c = a[:, 150:200].mean(1)
        warm = c[:, 0] - c[:, 2]
        rows = [i for i in range(40, m) if warm[i] > 32]
        t, b = rims(n)
        return [(n + "/tab", x, y + t * u, x + d["tab"] * u, y + min(rows) * u), (n + "/body", x, y + (max(rows) + 1) * u, x + w, y + h - b * u)]
    t, b = rims(n)
    return [(n, x, y + t * u, x + w, y + h - b * u)]


def inner(n, x0, y0, x1, y1):
    a = tex(n)
    xm = (x0 + x1) // 2
    c = a[:, xm - 4:xm + 5].mean(1)
    warm = c[:, 0] - c[:, 2]
    mid = (y0 + y1) // 2
    t = b = mid
    while t > y0 and warm[t] < 32:
        t -= 1
    while b < y1 - 1 and warm[b] < 32:
        b += 1
    return t + 1, b


def run(d, size, ppt, only=()):
    rows = []
    for f in sorted(glob.glob(os.path.join(d, "*-%s.json" % size))):
        sc = os.path.basename(f)[:-len(size) - 6]
        if sc.startswith(("chat-skin", "place", "collar")):
            continue
        if only and sc not in only:
            continue
        it = json.load(open(f, encoding="utf8"))
        if not isinstance(it, list) or not it or "by" not in it[0]:
            continue
        fr = [(w, i["i"]) for i in it if "p" in i and not i["p"].startswith(("tube", "menu-", "share", "portrait", "send", "port", "old:NAV")) for w in windows(i)]
        seen = {}
        for i in it:
            if "t" not in i or not i["t"].strip():
                continue
            x, y, w, h = i["r"]
            c = (x + w / 2, y + h / 2)
            hit = [q for q in fr if q[0][1] <= c[0] <= q[0][3] and q[0][2] - 2 <= c[1] <= q[0][4] + 2]
            if not hit:
                rows.append([sc, "(no frame)", i["t"], None, None, None, None, h / ppt, i.get("node", ""), i["by"]])
                continue
            q = min(hit, key=lambda q: (q[0][4] - q[0][2]) * (q[0][3] - q[0][1]))[0]
            seen.setdefault((q[0], round(q[1]), round(q[2]), round(q[3]), round(q[4])), []).append((x, y, w, h, i))
        for q, ws in seen.items():
            uniq = {}
            for w in ws:                                    # (a word drawn again as its own shadow)
                k = (w[4]["t"], round(w[0] / 12), round(w[1] / 12))
                uniq[k] = w
            ws = list(uniq.values())
            top = min(w[1] for w in ws)
            bot = max(w[1] + w[3] for w in ws)
            l = min(w[0] for w in ws)
            r = max(w[0] + w[2] for w in ws)
            rows.append([sc, q[0], " | ".join(w[4]["t"].replace("\n", "/") for w in sorted(ws, key=lambda w: (round(w[1] / 20), w[0])))[:80],
                         (top - q[2]) / ppt, (q[4] - bot) / ppt, (l - q[1]) / ppt, (q[3] - r) / ppt, (bot - top) / ppt, len({round(w[1] / 14) for w in ws}), ws[0][4]["by"][-40:]])
    return rows


if __name__ == "__main__":
    d, size, ppt = sys.argv[1], sys.argv[2], float(sys.argv[3])
    lim = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
    done = set()
    for r in run(d, size, ppt, sys.argv[5:]):
        if r[3] is None:
            k = (r[1], r[2])
            if k not in done:
                print("%-14s %-16s %-60s h %.1f %s %s" % (r[0], r[1], r[2][:60], r[7], r[8], r[9][-46:]))
            done.add(k)
            continue
        k = (r[1], r[2], round(r[3], 1), round(r[4], 1))
        if k in done or abs(r[3] - r[4]) < lim:
            continue
        done.add(k)
        print("%-14s %-16s %-60s top %5.1f bot %5.1f  diff %+5.1f | l %5.1f r %5.1f  rows %s" % (r[0], r[1], r[2][:60], r[3], r[4], r[4] - r[3], r[5], r[6], r[8]))
