"""pit-0307: per-map pit variant for every 3.0 map (19 Y + 8 Z): flip (none / X / Y / XY, spread evenly by code order),
lake colour (a set clear of every faction goo hue), and the smallest pit scale (>= 1) at which no rock rises under any
platform higher than it does under MAP r1's own platforms (the approved layout). Writes <game>/assets/pit/pit_maps.json.
usage: python tools/pit/pit_maps.py . "<root>/Models/2.0/map-r1/export-r1/OOZE3_MapR1_Pit_r1_1k.glb"  (reads MAP_r1_placement_v5.json next to it)"""
import colorsys, glob, json, os, sys
import numpy as np
import glb_rock

GAME, GLB = sys.argv[1], sys.argv[2]
K = 0.78927                       # game metres per pit (Blender) metre
RIM = 7.74                        # Board3.BOX_RIM: the platform disc (rock may not rise through a deck)
FLIPS = ["none", "X", "Y", "XY"]
FACTION_HUES = {"vex": 0.518, "null": 0.894, "bloom": 0.236, "ember": 0.085, "solar": 0.12}   # Rules.FACTIONS goo hues
LAKES = {"emerald": "#22e057", "cobalt": "#2f6bff", "orchid": "#b02cf0"}   # HSV hue 0.38 / 0.62 / 0.78 (violet 0.72 dropped: read as cobalt in the dark)

def hue_gap(h):
    return min(min(abs(h - f), 1 - abs(h - f)) for f in FACTION_HUES.values())

for n, c in LAKES.items():
    r, g, b = (int(c[i:i + 2], 16) / 255 for i in (1, 3, 5))
    h = colorsys.rgb_to_hsv(r, g, b)[0]
    assert hue_gap(h) >= 0.08, (n, h)

rock = glb_rock.load(GLB)
walls = np.vstack([v for k, v in rock.items() if k.startswith("OOZE3_PIT_rock") and "FLOOR" not in k])
floor = rock["OOZE3_PIT_rock_FLOOR"]

def worst(nodes, s, flip):
    """highest rock (game m, deck = 0) inside RIM of any node, pit scaled s and flipped"""
    fx = -1.0 if "X" in flip else 1.0
    fz = -1.0 if "Y" in flip else 1.0      # Y = the floor bed + pools only (the back wall stays at the back)
    k = K * s
    w = walls * [fx * k, k, k]
    f = floor * [fx * k, k, fz * k]
    pts = np.vstack([w, f])
    top = -1e9
    for x, z in nodes:
        d = (pts[:, 0] - x) ** 2 + (pts[:, 2] - z) ** 2
        m = pts[d < RIM * RIM]
        if len(m):
            top = max(top, float(m[:, 1].max()))
    return top

# the reference: MAP r1's own 15 platforms at scale 1 (game metres)
pl = json.load(open(os.path.join(os.path.dirname(GLB), "MAP_r1_placement_v5.json")))
r1 = [(n["game_m"][0], n["game_m"][2]) for n in pl["nodes"]]
REF = worst(r1, 1.0, "none")
LIMIT = max(REF, -1.0)
print("MAP r1 reference: highest rock under a platform %.2f m (limit %.2f)" % (REF, LIMIT))

out = {"made": "pit-0307 tools/pit_maps.py", "game_m_per_pit_m": K, "limit_rock_y": round(LIMIT, 3),
       "lakes": LAKES, "faction_hues": FACTION_HUES, "maps": {}}
files = sorted(glob.glob(os.path.join(GAME, "maps4", "[YZ]-*.json")))
for i, fp in enumerate(files):
    d = json.load(open(fp))
    code = d["code"]
    nodes = [(p["x"] - 80.0, p["y"] - 40.0) for p in d["nodes"]]
    flip = FLIPS[i % 4]
    lake = list(LAKES)[(i + i // 4) % len(LAKES)]
    s = 1.0
    while worst(nodes, s, flip) > LIMIT + 1e-6 and s < 1.8:
        s = round(s + 0.02, 2)
    out["maps"][code] = {"flip": flip, "lake": lake, "scale": s, "rock_top": round(worst(nodes, s, flip), 2)}
    print(code, flip, lake, s, out["maps"][code]["rock_top"])
os.makedirs(os.path.join(GAME, "assets", "pit"), exist_ok=True)
json.dump(out, open(os.path.join(GAME, "assets", "pit", "pit_maps.json"), "w"), indent=1)
