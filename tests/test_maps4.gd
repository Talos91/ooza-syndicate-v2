extends SceneTree
## Maps 4.x check (maps4/ holds maps 4.1):  Godot --headless --path . --script res://tests/test_maps4.gd
## Exit code 0 = all passed. For every map of the pool:
## - layout (re-checked here in game coordinates, independently of the Blender builder): deck edges
##   at least 0.3 m apart wherever two decks are at the same height, no deck over a foreign platform
##   or plaza unless it is raised, no piers that overlap, piers within 100 degrees (kit: 80, clamped;
##   steeper exits are reported), pocket docks
##   (maps 4.0) straight on the socket -> node line with no piers, the builder's own verification is
##   clean, the plaza GLB has every plate and every plaza pier (docks have none);
## - invariants Sim relies on: node ids are 0..N-1 in array order, one edge per node pair;
## - seats: the 1v1 seats (the only mode since 2026-11-27) exist and count 2;
## - Last Stand (Daniele, Alpha 17): waves drop whole rings in the method's order, the order's last
##   ring never falls, a relay falls only once every ring it links to has fallen, and after every
##   wave the surviving map is one connected piece over fixed decks and plaza links; 0.18.7: the drops
##   cycle the starting corners from a seeded random one (opposite next), in every mode and method;
## - heights: a path over a raised deck climbs to it, and lines only meet on the same height.

const DECK_HW := Rules.DECK_W * 0.5     # real deck half-width (builder D_PHYS; 3.0 WP2c: 2.244 of the 4.488 m bridge kit r1 deck, was 1.74)
const GAP := 0.3
const CLEAR_H := 3.5
const STEP := 0.75
const PLAYERS := {"1v1": 2}   # BRAWL 1v1 only (2026-11-27): other seat keys stay in the map data, unread

var failures := 0
var checks := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _z(g: Dictionary, s: float) -> float:
	var h: float = g["h"]
	if h == 0.0:
		return 0.0
	var L: float = g["L"]
	var p0: float = g["p0"]
	var p1: float = g["p1"]
	var r0: float = g["r0"]
	var r1: float = g["r1"]
	if s <= p0 or s >= L - p1:
		return 0.0
	if s < p0 + r0:
		return h * (s - p0) / r0
	if s > L - p1 - r1:
		return h * (L - p1 - s) / r1
	return h


func _samples(g: Dictionary, A: Vector2, B: Vector2) -> Array:
	## ROUTED BRIDGES (0.30.7): a deck's centre line as points (the baked route's path, else the straight A..B)
	var out := []
	if g.has("path"):
		for q in g["path"]:
			out.append(Vector2(float(q[0]), float(q[1])))
	else:
		var n := maxi(2, int(A.distance_to(B) / STEP))
		for t in range(n + 1):
			out.append(A.lerp(B, float(t) / n))
	return out


func _nearest(pts: Array, p: Vector2) -> Vector2:
	var best: Vector2 = pts[0]
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var q := a + ab * t
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _layout(m: Dictionary, path: String) -> void:
	var code: String = m["code"]
	var lay: Dictionary = m["layout"]
	var v: Dictionary = lay["verify"]
	var debug: bool = m.get("group", "") == "debug"   # D-04 meets two retract half-decks at one pier on purpose
	check((debug or (int(v["clashes"]) == 0 and int(v["over_platform"]) == 0)) and int(v["short"]) == 0 and int(v["ledge_hits"]) == 0,
			"%s: the builder's verification is clean %s" % [code, str(v)])
	var geo: Array = lay["edges"]
	var decks := []
	var steep := 0                                    # maps 4.0 ring nodes: exits spread past the kit's 80 degrees
	for k in range(geo.size()):
		var g: Dictionary = geo[k]
		var A := Vector2(g["A"][0], g["A"][1])
		var B := Vector2(g["B"][0], g["B"][1])
		decks.append({"A": A, "u": (B - A).normalized(), "L": float(g["L"]), "g": g, "e": m["edges"][k], "pts": _samples(g, A, B)})
		if g.get("dock", false):                      # maps 4.0 pocket dock: no piers, straight at the node
			var e: Dictionary = m["edges"][k]
			var plaza_end: int = int(e["from"]) if bool(g["plaza0"]) else int(e["to"])
			var node_end: int = int(e["to"]) if bool(g["plaza0"]) else int(e["from"])
			var sock := Vector2(lay["nodes"][str(plaza_end)][0], lay["nodes"][str(plaza_end)][1])
			var cen := Vector2(lay["nodes"][str(node_end)][0], lay["nodes"][str(node_end)][1])
			var rim := B if bool(g["plaza0"]) else A
			var lip := A if bool(g["plaza0"]) else B
			check(float(g["p0"]) == 0.0 and float(g["p1"]) == 0.0 and float(g["h"]) == 0.0, "%s: dock %d has no piers and stays on the ground" % [code, k])
			check(absf(rim.distance_to(cen) - Rules.R) < 0.05 and (float(g["L"]) < 0.01 or (lip - sock).normalized().dot((rim - sock).normalized()) > 0.9999),
					"%s: dock %d runs straight from the plaza to the node's rim" % [code, k])
		else:
			check(float(g["L"]) - float(g["p0"]) - float(g["p1"]) >= 0.0, "%s: deck %d leaves room for its piers" % [code, k])
			var ek: Dictionary = m["edges"][k]
			if str(ek.get("shape", "")) == "sbend":   # EXP flex S-bridge (maps E-*): walked at its S length, baked straight
				print("WARN  %s: deck %d is a flex S-bridge (%.1f m of S, %.1f m straight)" % [code, k, float(ek.get("deckMetres", 0.0)), float(g["L"]) - float(g["p0"]) - float(g["p1"])])
			elif float(g["h"]) == 0.0:                 # maps 4.1: a ground deck keeps its tier's honest length (Alpha 18:
				# DECK KNOB (map-shrink 2026-11-15): the builder's DECK_K (Tools/MapBuilder mb/kit.py; 1 = tiers 4 / 8 / 12 m, 0.5 = 2 / 4 / 6 m)
				# reaches the game through the map: each deck's `modules` (written by mb/shrink.py) or the map's `deckK` x its tier
				var honest: float = Rules.S * (float(ek["modules"]) if ek.get("modules") != null else float({"S": 1, "M": 2, "L": 3}[ek["tier"]]) * float(m.get("deckK", 1.0)))   # maps 4.0 ran 3.6x long); EXP: `modules`
				# ROUTED BRIDGES (0.30.7): the art may be longer; the link keeps its NOMINAL deck (nomDeck, timed by Sim.travel_len)
				var drawn: float = float(g["nomDeck"]) if g.has("nomDeck") else float(g["L"]) - float(g["p0"]) - float(g["p1"])
				var off := absf(drawn - honest)
				check(debug or off <= 2.5, "%s: deck %d is its tier's honest %.1f m (off by %.1f m)" % [code, k, honest, off])
				if off > 1.5:
					print("WARN  %s: deck %d is %.1f m off its honest %.1f m (pack drawing)" % [code, k, off, honest])
		var lean := maxf(absf(float(g["lean0"])), absf(float(g["lean1"])))
		check(lean <= 100.0, "%s: deck %d piers within 100 degrees (the kit clamps to 80)" % [code, k])
		if lean > 82.5:
			steep += 1
	if steep > 0:
		print("WARN  %s: %d deck(s) with piers past the kit's 80 degrees (clamped; pack layout)" % [code, steep])
	# deck against deck at full width, same height only
	var clashes := 0
	var junction := {}                                # JUNCTION: deck junctions and curves (maps 5.0) - not platforms
	var twin := {}                                    # EXP Crossing: two lane nodes at one point are one piece
	for nd in m["nodes"]:
		if str(nd.get("junction", "") if nd.get("junction") != null else "") != "":
			junction[int(nd["id"])] = true
			for od in m["nodes"]:
				if int(od["id"]) != int(nd["id"]) and str(od.get("junction", "") if od.get("junction") != null else "") == str(nd["junction"]) \
						and absf(float(od["x"]) - float(nd["x"])) < 0.05 and absf(float(od["y"]) - float(nd["y"])) < 0.05:
					twin[int(nd["id"])] = int(od["id"])
	for i in range(decks.size()):
		var di: Dictionary = decks[i]
		for j in range(i + 1, decks.size()):
			var dj: Dictionary = decks[j]
			var ends_i := [int(di["e"]["from"]), int(di["e"]["to"])]
			for x in ends_i.duplicate():
				if twin.has(x):
					ends_i.append(twin[x])
			var shared := ends_i.filter(func(x): return x in [int(dj["e"]["from"]), int(dj["e"]["to"])])
			if shared.any(func(x): return junction.has(x)):
				continue                              # JUNCTION: decks meeting at a piece's ports (the piece's own plate)
			var routed_pair: bool = (di["g"] as Dictionary).has("path") or (dj["g"] as Dictionary).has("path")
			var n := maxi(2, int(di["L"] / STEP))
			for t in range(n + 1):
				var s: float = di["L"] * t / n
				var p: Vector2 = di["A"] + di["u"] * s
				var sj := clampf((p - dj["A"]).dot(dj["u"]), 0.0, dj["L"])
				var q: Vector2 = dj["A"] + dj["u"] * sj
				if routed_pair:                       # ROUTED BRIDGES: the routes' own samples (both curved or one)
					p = (di["pts"] as Array)[mini(t * ((di["pts"] as Array).size() - 1) / n, (di["pts"] as Array).size() - 1)]
					q = _nearest(dj["pts"], p)
					sj = 0.0
					s = 0.0
				if p.distance_to(q) < 2.0 * DECK_HW + GAP and absf(_z(di["g"], s) - _z(dj["g"], sj)) < CLEAR_H:
					clashes += 1
					break
	if debug:                                         # debug maps: known planner leftovers are reported, not hidden
		check(clashes == int(v["clashes"]), "%s: game sees the builder's %d clash(es) (%d)" % [code, int(v["clashes"]), clashes])
		if clashes > 0:
			print("WARN  %s: %d deck clash(es) the approved planner leaves (debug map)" % [code, clashes])
	else:
		check(clashes == 0, "%s: no two decks at the same height closer than %.1f m (%d)" % [code, GAP, clashes])
	# deck against foreign platforms and plazas
	var over := 0
	for d in decks:
		var e: Dictionary = d["e"]
		var mine := [int(e["from"]), int(e["to"])]
		var mine_plazas := []
		for nd in m["nodes"]:
			if int(nd["id"]) in mine and nd.get("plaza") != null:
				mine_plazas.append(int(nd["plaza"]))
		var n := maxi(2, int(d["L"] / STEP))
		for t in range(n + 1):
			var s: float = d["L"] * t / n
			var p: Vector2 = d["A"] + d["u"] * s
			if (d["g"] as Dictionary).has("path"):    # ROUTED BRIDGES: along the route
				p = (d["pts"] as Array)[mini(t * ((d["pts"] as Array).size() - 1) / n, (d["pts"] as Array).size() - 1)]
			var z := _z(d["g"], s)
			for nd in m["nodes"]:
				if int(nd["id"]) in mine or nd.get("plaza") != null or junction.has(int(nd["id"])):   # JUNCTION: not a platform
					continue
				var key := str(int(nd["id"]))
				var c := Vector2(lay["nodes"][key][0], lay["nodes"][key][1])
				if p.distance_to(c) < Rules.R + DECK_HW and z < CLEAR_H:
					over += 1
			for pid in lay["plazas"]:
				if int(pid) in mine_plazas:
					continue
				var pl: Dictionary = lay["plazas"][pid]
				var q := (p - Vector2(pl["c"][0], pl["c"][1])).rotated(-float(pl["phi"]))
				if pow(q.x / (float(pl["ax"]) + DECK_HW), 2) + pow(q.y / (float(pl["ay"]) + DECK_HW), 2) < 1.0 and z < CLEAR_H:
					over += 1
	if debug and int(v["over_platform"]) > 0:
		check(over > 0, "%s: game sees the builder's deck over a platform" % code)
		print("WARN  %s: %d deck(s) over a platform the planner leaves (debug map)" % [code, int(v["over_platform"])])
	else:
		check(over == 0, "%s: no deck crosses a foreign platform or plaza unless raised (%d samples)" % [code, over])
	# the plaza GLB carries every plate and every plaza-end pier
	if not (lay["plazas"] as Dictionary).is_empty():
		check(ResourceLoader.exists(lay["glb"]), "%s: plaza scene %s exists" % [code, lay["glb"]])
		if ResourceLoader.exists(lay["glb"]):
			var inst: Node = (load(lay["glb"]) as PackedScene).instantiate()
			var names := {}
			for c in inst.find_children("*", "", true, false):
				names[String(c.name)] = true
			inst.free()
			for pid in lay["plazas"]:
				check(names.has("Plaza_%s" % pid), "%s: plaza plate %s in the scene" % [code, pid])
			for k in range(geo.size()):
				for end in range(2):
					if bool(geo[k]["plaza%d" % end]) and not geo[k].get("dock", false):
						check(names.has("PlazaPier_%d_%d" % [k, end]), "%s: plaza pier %d.%d in the scene" % [code, k, end])


func _seats(m: Dictionary) -> void:
	var code: String = m["code"]
	for md in m["modes"]:
		if md != "1v1":
			continue                                   # 2v2 / FFA deleted 2026-11-27: the game never reads those seats
		var list: Array = m["seats"].get(md, [])
		check(not list.is_empty(), "%s: seats for %s" % [code, md])
		check(list.size() == PLAYERS.get(md, -1), "%s: %s has %d seats (want %d)" % [code, md, list.size(), PLAYERS.get(md, -1)])
		var ids := {}
		for s in list:
			ids[int(s["node"])] = true
		check(ids.size() == list.size(), "%s: %s seats on distinct nodes" % [code, md])


const EDGE_KINDS := ["deck", "joint"]          # OOZE 3.0 (plan 2.2): Sim.edge_kind's kinds; a map may never ship one the sim does not know
const NODE_CATEGORIES := ["normal", "special", "relay", "relay_special"]   # Daniele 2026-11-27 (nodeCategory)


func _ooze3(m: Dictionary, path: String) -> void:
	## OOZE 3.0 pool (MapPool.POOL3) checks, plan 2.3 / 2.4: (1) the bake's stamps match the game: frame.nodeRadius == Rules.R
	## (a stale bake) and frame.box == Board3.BOX_ID (built into this zoom box); (2) every platform rim (Board3.BOX_RIM) lies
	## inside Board3's box at the baked position; (3) edge kinds and node categories are known; (4) joints are exactly two
	## touching platforms apart and no two platforms' owner bands overlap.
	var code: String = m["code"]
	if not code in MapPool.POOL3 and not code in MapPool.TEST_MAPS:
		return
	var fr: Dictionary = m.get("frame", {})
	check(absf(float(fr.get("nodeRadius", -1.0)) - Rules.R) < 0.001, "%s: frame.nodeRadius %s == Rules.R %.2f (else re-bake)" % [code, str(fr.get("nodeRadius")), Rules.R])
	check(absf(Board3.BOX_R - Rules.R) < 0.001, "%s: Board3 was measured at R %.2f == Rules.R %.2f (else re-run box_probe)" % [code, Board3.BOX_R, Rules.R])
	check(str(fr.get("box", "")) == Board3.BOX_ID, "%s: frame.box %s == Board3.BOX_ID %s (else re-bake into the box)" % [code, str(fr.get("box")), Board3.BOX_ID])
	var lay: Dictionary = m["layout"]["nodes"]
	var worst := INF
	var worst_id := -1
	for k in lay:
		var p: Array = lay[k]
		var mg := Board3.rim_margin(float(p[0]), float(p[1]))
		if mg < worst:
			worst = mg
			worst_id = int(k)
	# ROUTED BRIDGES (0.30.7): a spread map is fitted by its START VIEW, not by this ground box: the game lens-shifts Board3's
	# camera so the view (rims, towers, count screens: Board3.view_rect) sits centred in the pit, which an un-shifted ground
	# trapezoid does not model. The generator fits the view with the routed decks (route3.fits) and tests/box_probe.gd (CENTRE
	# ... PASS on both phones) is the gate for those maps; this margin is reported only.
	if (m["layout"]["edges"] as Array).any(func(g): return (g as Dictionary).has("route")):
		print("INFO  %s: routed map, ground-box margin %.2f m (node %d); fitted by its view (box_probe)" % [code, worst, worst_id])
	else:
		check(worst >= -0.01, "%s: every rim inside Board3's box (worst node %d, margin %.2f m)" % [code, worst_id, worst])
	for e in m["edges"]:
		check(str(e.get("kind", "")) in EDGE_KINDS, "%s: edge %s-%s kind '%s' is known (%s)" % [code, str(e["from"]), str(e["to"]), str(e.get("kind")), str(EDGE_KINDS)])
		check((str(e.get("kind")) == "joint") == bool(e.get("joint", false)), "%s: edge %s-%s kind matches its joint flag" % [code, str(e["from"]), str(e["to"])])
	var homes := {}
	for s in m["seats"]["1v1"]:
		homes[int(s["node"])] = true
	for n in m["nodes"]:
		var cat := str(n.get("nodeCategory", ""))
		check(cat in NODE_CATEGORIES, "%s: node %d nodeCategory '%s' is known" % [code, int(n["id"]), cat])
		check((cat in ["relay", "relay_special"]) == (n.get("relay") != null and str(n.get("relay")) != ""), "%s: node %d is a relay exactly when its category is relay" % [code, int(n["id"])])
	var jd := float(fr.get("jointDistance", 2.0 * (Rules.R + 0.14)))
	var ids: Array = lay.keys()
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Array = lay[ids[i]]
			var b: Array = lay[ids[j]]
			check(Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1])) >= jd - 0.05, "%s: platforms %s and %s do not overlap (>= %.1f m apart)" % [code, ids[i], ids[j], jd])
	for k in range(m["edges"].size()):
		var e: Dictionary = m["edges"][k]
		if bool(e.get("joint", false)):
			var a: Array = lay[str(int(e["from"]))]
			var b: Array = lay[str(int(e["to"]))]
			check(absf(Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1])) - jd) < 0.05, "%s: joint %s-%s is two touching platforms (%.1f m)" % [code, str(e["from"]), str(e["to"]), jd])
	check(m["seats"]["1v1"].size() == 2 and m["modes"] == ["1v1"], "%s: a 3.0 map is 1v1 only" % code)
	# WP2b (Daniele 2026-11-27: "relays are never in clusters"; the 0.25.3 hotfix: every relay offers its build option): no joint
	# touches a relay node, and every relay is a kind the 3.0 relay set plays (an archived kind would play as a plain node and
	# offer no laser / juicer) with a non-empty relay build list.
	var relay_ids := {}
	for n in m["nodes"]:
		if n.get("relay") != null and str(n.get("relay")) != "":
			relay_ids[int(n["id"])] = true
			check(not (str(n["relay"]) in Rules.RELAY_ARCHIVED), "%s: relay %d (%s) is a kind the 3.0 relay set plays" % [code, int(n["id"]), str(n["relay"])])
			check(str(n["relay"]) == "launcher" or not (Rules.NODE_BUILDS["relay"] as Array).is_empty(), "%s: relay %d offers its build option (%s)" % [code, int(n["id"]), str(Rules.NODE_BUILDS["relay"])])
	for e in m["edges"]:
		if bool(e.get("joint", false)):
			check(not relay_ids.has(int(e["from"])) and not relay_ids.has(int(e["to"])), "%s: relay never in a cluster (joint %s-%s)" % [code, str(e["from"]), str(e["to"])])


func _invariants(m: Dictionary) -> void:
	## What Sim silently assumes: nodes[id] is node id (ids 0..N-1 in array order), and one edge per
	## node pair (find_route picks a link, the path builder re-resolves the pair's first edge).
	var code: String = m["code"]
	for i in range(m["nodes"].size()):
		check(int(m["nodes"][i]["id"]) == i, "%s: node ids are 0..N-1 in array order (index %d has id %s)" % [code, i, str(m["nodes"][i]["id"])])
	var md: String = m["modes"][0]
	var seats := {}
	for s in m["seats"][md]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
	for id in sim.adj:
		var seen := {}
		for link in sim.adj[id]:
			check(not seen.has(link[0]), "%s: one edge per node pair, plaza links included (%d-%d)" % [code, id, link[0]])
			seen[link[0]] = true
	_relay_buttons(sim, code)


var _relay_min_gap := 360.0
var _relay_tight := []


func _relay_buttons(sim: Sim, code: String) -> void:
	## RELAY V2 (the map rule for the builder): every relay node off a plaza has a gap of at least 2 x RELAY_MIN_SEP
	## (51.9 deg) between two of its bridges (headings where the decks cross the button's circle, RIM_DIST 8.45 m), so
	## its button pad sits in that gap at 8.45 m without touching a deck; and the pad (radius 2) clears every other
	## platform and every deck of the map by 0.3 m. A tighter node still works in game (the pad moves out, the Strut
	## stretches) but is reported and fails here.
	for n in sim.nodes:
		if n["relay"] == "" or n["plaza"] >= 0:
			continue
		var pl := RelayView.place(sim, n["id"])
		_relay_min_gap = minf(_relay_min_gap, float(pl["gap"]))
		if bool(pl["tight"]):
			_relay_tight.append("%s node %d (%.1f deg)" % [code, n["id"], pl["gap"]])
		check(not bool(pl["tight"]), "%s: relay node %d has a %.1f deg button gap (>= %.1f needed)" % [code, n["id"], pl["gap"], 2.0 * Rules.RELAY_MIN_SEP])
		var p: Vector3 = (n["pos"] as Vector3) + (pl["dir"] as Vector3) * float(pl["dist"])
		for o in sim.nodes:
			if o["id"] != n["id"]:
				check(Vector2(p.x - o["pos"].x, p.z - o["pos"].z).length() >= Rules.R + Rules.RELAY_PAD_R + 0.3,
						"%s: relay %d's button clears node %d's platform" % [code, n["id"], o["id"]])
		for ei in range(sim.edges.size()):
			var line: Array = sim.deck_line(ei)
			for k in range(1, line.size()):
				var q := Geometry3D.get_closest_point_to_segment(p, (line[k - 1] as Vector3) * Vector3(1, 0, 1), (line[k] as Vector3) * Vector3(1, 0, 1))
				check(q.distance_to(p * Vector3(1, 0, 1)) >= Rules.RELAY_BUTTON_CLEAR - 0.05,
						"%s: relay %d's button clears deck %d (%.2f m)" % [code, n["id"], ei, q.distance_to(p * Vector3(1, 0, 1))])


func _connected(sim: Sim, gone: Dictionary) -> bool:
	var start := -1
	for n in sim.nodes:
		if not gone.get(n["id"], false):
			start = n["id"]
			break
	if start < 0:
		return true
	var seen := {start: true}
	var open := [start]
	while not open.is_empty():
		var cur: int = open.pop_front()
		for link in sim.adj[cur]:
			var e: Dictionary = sim.edges[link[1]]
			if ((e["state"] != "" or e["retracts"]) and not sim._hub_edges().has(link[1])) or gone.get(link[0], false) or seen.has(link[0]):
				continue                                  # JUNCTION: a relay hub's decks hold like fixed ones (Sim._hub_edges)
			seen[link[0]] = true
			open.append(link[0])
	for n in sim.nodes:
		if not gone.get(n["id"], false) and not seen.has(n["id"]):
			return false
	return true


func _last_stand(m: Dictionary) -> void:
	var code: String = m["code"]
	var md: String = m["modes"][0]
	var seats := {}
	for s in m["seats"][md]:
		seats[int(s["node"])] = s["seat"]
	var methods: Array = m["lastStand"].get("methods", [])
	if methods.is_empty():                            # tutorials: the pack gives them no Last Stand
		var s0 := Sim.new()
		s0.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
		while s0.time < Rules.LAST_STAND_TIME + 5.0:
			s0.step(0.5)
		check(not s0.last_stand_active, "%s: a map without Last Stand methods never collapses" % code)
		return
	for method in methods:
		var orders: Array = [m["lastStand"]["orders"][method]] if method != "chaos" else m["lastStand"]["orders"]["chaos"]
		for oi in range(orders.size()):
			var order: Array = orders[oi]
			var sim := Sim.new()
			sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
			sim._map_last_stand = {"methods": [method], "orders": {method: order if method != "chaos" else [order]}}
			sim._ring_orders = sim._map_last_stand["orders"]
			sim._start_rings()
			var keep_ring: int = int(order[-1])
			var fallen_rings := {}
			var gone := {}
			var ok_rings := true
			var ok_relays := true
			var ok_conn := true
			var k := 0
			var ok_steps := true
			for w in sim.last_stand_waves:
				sim.collapsed = gone.duplicate()             # 0.18.4: a ring falls platform by platform - every
				var step_gone := gone.duplicate()           # single drop keeps the rest connected
				var seq: Array = sim._drop_sequence(w)
				if seq.size() != (w as Array).size():
					ok_steps = false
				for id in seq:
					step_gone[id] = true
					if not _connected(sim, step_gone):
						ok_steps = false
				sim.collapsed = {}
				while k < order.size() - 1 and not (w as Array).any(func(id): return sim.nodes[id]["ring"] == int(order[k]) and sim.nodes[id]["relay"] == ""):
					fallen_rings[int(order[k])] = true      # a ring may have gone entirely with an earlier wave
					k += 1
				if k < order.size() - 1:
					fallen_rings[int(order[k])] = true
					k += 1
				for id in w:
					gone[id] = true
					if sim.last_stand_keep.has(id):
						ok_rings = false
				for id in w:                              # a relay: all its rings gone, or it would be an island
					if sim.nodes[id]["relay"] == "":
						continue
					var waiting := false
					var anchored := false
					for link in sim.adj[id]:
						var nb: Dictionary = sim.nodes[link[0]]
						if not fallen_rings.has(nb["ring"]) and not gone.get(nb["id"], false):
							waiting = true
						var le: Dictionary = sim.edges[link[1]]
						if not gone.get(nb["id"], false) and ((le["state"] == "" and not le["retracts"]) or sim._hub_edges().has(link[1])):
							anchored = true
					if waiting and anchored:
						ok_relays = false
				if not _connected(sim, gone):
					ok_conn = false
			var tag := "%s %s#%d" % [code, method, oi]
			check(ok_rings, "%s: the last ring (%d) never falls" % [tag, keep_ring])
			check(ok_relays, "%s: relays fall only after all their rings" % tag)
			check(ok_conn, "%s: the surviving map stays connected after every wave" % tag)
			check(ok_steps, "%s: every single platform drop keeps the rest connected" % tag)
			var survivors := sim.nodes.filter(func(n): return not gone.get(n["id"], false))
			check(not survivors.is_empty() and survivors.all(func(n): return sim.last_stand_keep.has(n["id"]) or n["relay"] != ""),
					"%s: at the end only the last ring (and relays tied to it) remains" % tag)


func _side(sim: Sim, id: int) -> int:
	## The corner (a home in the match's corner cycle) a platform is nearest to; ties go to the earlier corner.
	var best := -1
	var best_d := INF
	for c in sim.last_stand_corners:
		var d := sim._flat_dist(id, c)
		if d < best_d - 0.01:
			best_d = d
			best = c
	return best


func _corners(m: Dictionary) -> void:
	## 0.18.7 (Daniele): the collapse starts at a random starting corner, then the opposite one, then the
	## others, and back - one platform per corner in turn. For every mode, method (and chaos order) and
	## seeds 1..8, the real collapse is run from the reveal to its last drop: (a) every drop keeps the rest
	## connected, (b) two drops in a row lie nearer different corners whenever the ring has platforms
	## near several corners and one on another side could fall safely, (c) the first corner and the first drop are not always the same
	## across the seeds, (d) the collapse ends before the hard end.
	var code: String = m["code"]
	var methods: Array = m["lastStand"].get("methods", [])
	if methods.is_empty():
		return
	for md in m["modes"]:
		var seats := {}
		for s in m["seats"][md]:
			seats[int(s["node"])] = s["seat"]
		for method in methods:
			var orders: Array = [m["lastStand"]["orders"][method]] if method != "chaos" else m["lastStand"]["orders"]["chaos"]
			for oi in range(orders.size()):
				var tag := "%s %s %s#%d" % [code, md, method, oi]
				var starts := {}
				var first_sides := {}
				var first_spread := false
				var ok_conn := true
				var ok_alt := true
				var ok_corners := true
				var alt_miss := ""
				var latest := 0.0
				var drops_any := false
				for seed in range(1, 9):
					var sim := Sim.new()
					sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, seed)
					sim._map_last_stand = {"methods": [method], "orders": {method: orders[oi] if method != "chaos" else [orders[oi]]}}
					sim._ring_orders = sim._map_last_stand["orders"]
					sim.time = Rules.LAST_STAND_TIME
					sim._start_rings()
					var homes := sim.homes.values()
					homes.sort()
					var cyc := sim.last_stand_corners.duplicate()
					cyc.sort()
					if cyc != homes:
						ok_corners = false
					if sim.last_stand_corners.size() >= 2:          # the second corner is the one farthest from the first
						var c0: int = sim.last_stand_corners[0]
						for c in sim.last_stand_corners:
							if sim._flat_dist(c0, c) > sim._flat_dist(c0, sim.last_stand_corners[1]) + 0.01:
								ok_corners = false
					if sim.last_stand_waves.is_empty():
						continue
					drops_any = true
					starts[sim.last_stand_corners[0]] = true
					var ring_count := 0
					var seen := {}
					var guard := 0
					while (not sim.last_stand_queue.is_empty() or sim.last_stand_next < sim.last_stand_waves.size()) and guard < 4000:
						guard += 1
						if ring_count < sim.last_stand_next:        # a ring was just warned: its queue is the real order
							ring_count = sim.last_stand_next
							var q: Array = sim.last_stand_queue
							var sides := {}
							for id in q:
								if sim.nodes[id]["relay"] == "":
									sides[_side(sim, id)] = true
							if ring_count == 1 and not q.is_empty():
								first_sides[_side(sim, q[0])] = true
								first_spread = first_spread or sides.size() >= 2
							var down := sim.collapsed.duplicate()
							for i in range(q.size() - 1):            # consecutive drops: another side whenever one can go
								down[q[i]] = true
								if sides.size() < 2 or sim.nodes[q[i + 1]]["relay"] != "" or _side(sim, q[i]) != _side(sim, q[i + 1]):
									continue
								for x in q.slice(i + 1):
									if sim.nodes[x]["relay"] != "" or _side(sim, x) == _side(sim, q[i]):
										continue
									var trial := down.duplicate()
									trial[x] = true
									if _connected(sim, trial):
										ok_alt = false
										alt_miss = "seed %d ring %d: %d then %d, both nearest %d, while %d could go" % [seed, ring_count, q[i], q[i + 1], _side(sim, q[i]), x]
										break
							if q.size() >= 2 and sides.size() >= 2:
								_pairs += 1
								if _side(sim, q[0]) != _side(sim, q[1]):
									_pairs_alt += 1
						sim.time += 0.25
						sim._step_rings(0.25)
						for id in sim.collapsed:
							if not seen.has(id):
								seen[id] = true
								latest = maxf(latest, sim.time)
								if not _connected(sim, sim.collapsed):
									ok_conn = false
				if not drops_any:
					continue
				check(ok_corners, "%s: the corners are the match's homes, the second the farthest from the first" % tag)
				check(ok_conn, "%s: every drop of the corner cycle keeps the rest connected" % tag)
				check(ok_alt, "%s: consecutive drops of a ring alternate corners whenever another side can fall (%s)" % [tag, alt_miss])
				check(starts.size() >= 2, "%s: across seeds 1..8 the collapse does not always start at the same corner %s" % [tag, str(starts.keys())])
				if first_spread:
					check(first_sides.size() >= 2, "%s: across seeds 1..8 the first drop is not always nearest the same corner %s" % [tag, str(first_sides.keys())])
				check(latest < Rules.MATCH_HARD_END, "%s: the collapse ends before the hard end (%.0f s)" % [tag, latest])
				_latest_end = maxf(_latest_end, latest)


var _latest_end := 0.0
var _pairs := 0          # rings (all runs) with platforms near several corners
var _pairs_alt := 0      # ... whose first two drops lie nearer different corners


func _relay_multi() -> void:
	## RELAY V2 composability (Daniele via Skin Designer: the relay pieces are basic pieces, no cap on bridges per relay)
	## on tests/relay_multi.json (never pooled): a 6-bridge switch SW, a rotation RO carrying 3 decks over 6 headings,
	## a retract RT with 2 bridges, a remote RC driving decks at 2 different nodes. One button per relay; a mechanism
	## on every controlled bridge (the controlling end; a remote's at the target bridge); the relay's decks on each;
	## ghosts: the switch's 5 inactive bridges, the rotation's 3 next headings (deck + pier), none for the extended
	## retract until it retracts (then both), the remote's 2 targets once they are off.
	var m := MapBuilder.load_map("res://tests/relay_multi.json")
	var nm: Dictionary = m["names"]
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, 1)
	sim.keep_whole = false                            # 12-17: this fixture hangs whole nodes on its relays to show every ghost
	var holder := Node3D.new()
	root.add_child(holder)
	var vis := MapBuilder.build3(holder, sim, m)
	var rv: RelayView = vis["relay_view"]
	var want := {"SW": 6, "RO": 6, "RT": 2, "RC": 2}
	for k in want:
		var id: int = int(nm[k])
		var ce := sim.controlled_edges(id)
		check(ce.size() == want[k], "relay_multi: %s drives %d bridges (%d)" % [k, want[k], ce.size()])
		var buttons := (vis[id]["parts"] as Array).filter(func(p): return is_instance_valid(p) and (p as Node).scene_file_path.get_file().begins_with("Relay_Button_"))
		check(buttons.size() == 1 and vis[id].has("relay_button"), "relay_multi: %s has one button" % k)
		var gates := 0
		for h in vis[id]["state_hosts"]:
			if (h as Node).scene_file_path.get_file().begins_with("Relay_Gate_") or (h as Node).scene_file_path.get_file().begins_with("Relay_Retract_"):
				gates += 1
			elif h is Kit3Relay and (h as Kit3Relay).kind != "rotation":   # KIT3 (0.30.4): the r1 retract / switch mechanism
				gates += 1
		check(gates == ce.size(), "relay_multi: %s has a mechanism on each of its %d bridges (%d)" % [k, ce.size(), gates])
		var kind: String = sim.nodes[id]["relay"]
		for ei in ce:
			var decks: Array = vis["edge_decks"][ei]
			var k3_deck := MapBuilder.KIT3_DECK + ".tscn" if Slots3.kit3_on else ""   # KIT3 (0.30.4): the painted bridge carries the relay deck
			var marked := decks.filter(func(d): return (d as Node).scene_file_path.get_file() in [RelayView.DECK[kind] + ".glb", k3_deck])
			check(not marked.is_empty(), "relay_multi: %s bridge %d carries %s" % [k, ei, RelayView.DECK[kind]])
			check(rv.has_ghost(ei), "relay_multi: %s bridge %d has its ghost" % [k, ei])
		var pl := RelayView.place(sim, id)
		check(not bool(pl["tight"]) and float(pl["gap"]) >= 2.0 * Rules.RELAY_MIN_SEP, "relay_multi: %s button gap %.1f deg" % [k, pl["gap"]])
	var shown := func(id: int) -> int:
		var c := 0
		for ei in sim.controlled_edges(id):
			c += 1 if RelayView.ghost_wanted(sim, id, ei) else 0
		return c
	check(shown.call(int(nm["SW"])) == 5, "relay_multi: the 6-way switch shows 1 bridge + 5 ghosts (%d)" % shown.call(int(nm["SW"])))
	check(shown.call(int(nm["RO"])) == 3, "relay_multi: the rotation shows its 3 next headings (%d)" % shown.call(int(nm["RO"])))
	check(shown.call(int(nm["RT"])) == 0, "relay_multi: an extended retract shows no ghost")
	var ro_pier := 0
	for g in rv.groups:
		if int(g["ctrl"]) == int(nm["RO"]):
			ro_pier += (g["items"] as Array).filter(func(it): return str(it[0]).begins_with("Pier_Ghost_")).size()
	check(ro_pier == (0 if RelayLook.on else 6), "relay_multi: every rotation heading has its ghost pier, none on a Dynamo rotor (%d)" % ro_pier)
	var rc_links := 0
	for ei in sim.controlled_edges(int(nm["RC"])):
		rc_links += 1 if vis["conduits"].has(ei) else 0
	check(rc_links == 2, "relay_multi: the remote links to both target bridges (%d)" % rc_links)
	for k in ["RT", "RC", "SW", "RO"]:                   # fire each; after the move the ghosts follow the new state
		var id: int = int(nm[k])
		sim.nodes[id]["owner"] = "A"
		check(sim.fire_relay(id), "relay_multi: %s fires" % k)
	for i in range(int((Rules.RELAY_WARNING + Rules.RELAY_MOVE + 0.5) / 0.1)):
		sim.step(0.1)
	check(shown.call(int(nm["RT"])) == 2, "relay_multi: a retracted 2-bridge retract ghosts both extensions (%d)" % shown.call(int(nm["RT"])))
	check(shown.call(int(nm["RC"])) == 2, "relay_multi: the remote's 2 targets, now off, are ghosts (%d)" % shown.call(int(nm["RC"])))
	check(shown.call(int(nm["SW"])) == 5, "relay_multi: after a switch still 5 ghosts (%d)" % shown.call(int(nm["SW"])))
	check(shown.call(int(nm["RO"])) == 3, "relay_multi: after a turn the other 3 headings are the ghosts (%d)" % shown.call(int(nm["RO"])))
	holder.free()


func _heights() -> void:
	## A raised deck crossing a ground deck: paths follow the height and the two lines never meet.
	for path in _pool:
		var m := MapBuilder.load_map(path)
		var geo: Array = m["layout"]["edges"]
		for i in range(geo.size()):
			if float(geo[i]["h"]) <= 0.0 or m["edges"][i].get("state") != null:
				continue
			var sim := Sim.new()
			var md: String = m["modes"][0]
			var seats := {}
			for s in m["seats"][md]:
				seats[int(s["node"])] = s["seat"]
			sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
			var e: Dictionary = sim.edges[i]
			var top := -INF
			for p in sim.build_path([e["a"], e["b"]])["pts"]:
				top = maxf(top, (p as Vector3).y)
			check(absf(top - float(geo[i]["h"])) < 0.01, "%s: the path over deck %d climbs to %+.0f m" % [m["code"], i, float(geo[i]["h"])])
			check(Sim.level_of(Vector3(0, float(geo[i]["h"]), 0)) != Sim.level_of(Vector3.ZERO), "%s: a raised line is on another level" % m["code"])
			return


func _drop_timing() -> void:
	## 0.18.4: after the ring's 10 s warning its platforms drop one at a time, Sim.last_stand_gap apart (adaptive, 2026-09-27).
	for path in _pool:
		var m := MapBuilder.load_map(path)
		if (m["lastStand"].get("methods", []) as Array).is_empty():
			continue
		var md: String = m["modes"][0]
		var seats := {}
		for st in m["seats"][md]:
			seats[int(st["node"])] = st["seat"]
		var sim := Sim.new()
		sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
		sim._start_rings()
		if sim.last_stand_waves.is_empty() or (sim.last_stand_waves[0] as Array).size() < 2:
			continue
		var warned_at := sim.time
		var drops := []
		var seen := {}
		while sim.time < warned_at + 60.0 and drops.size() < 3:
			sim._step_rings(0.1)
			sim.time += 0.1
			for id in sim.collapsed:
				if not seen.has(id):
					seen[id] = true
					drops.append([id, sim.time])
		check(drops.size() >= 2 and absf(float(drops[0][1]) - warned_at - Rules.LAST_STAND_WARNING) < 0.25,
				"%s: the ring's first platform drops after the %d s warning" % [m["code"], int(Rules.LAST_STAND_WARNING)])
		if drops.size() >= 2:
			check(absf(float(drops[1][1]) - float(drops[0][1]) - sim.last_stand_gap) < 0.25,
					"%s: the next platform drops the match's gap later (%.1f s), not with it (%.1f s)" % [m["code"], sim.last_stand_gap, float(drops[1][1]) - float(drops[0][1])])
		return


func _degree(sim: Sim, id: int, gone: Dictionary) -> int:
	## Open decks from `id` to other surviving platforms (mirrors Sim._vls_open_links, kept local so
	## this test doesn't depend on the private helper's exact name).
	var c := 0
	for link in sim.adj[id]:
		var e: Dictionary = sim.edges[link[1]]
		if e["state"] != "" or e["retracts"] or gone.get(link[0], false):
			continue
		c += 1
	return c


func _very_last_stand() -> void:
	## Daniele (0.18.9): "Very Last Stand: at 6 every 10 sec a node with 2 or 1 connection falls
	## randomly until only 1 node is left" - then "whatever the number of nodes left, they drop one by
	## one in the same time span until one is left at 7; the time between falls is due to the number
	## of nodes" (evenly spaced from 6:00, the last drop landing at MATCH_HARD_END). Runs the real
	## collapse (ring Last Stand, then Very Last Stand) with no orders, on maps of different sizes
	## plus a tutorial (no ring Last Stand at all), and checks it never stalls the map.
	var maps := []
	for path in _pool:
		maps.append(MapBuilder.load_map(path))
	maps.sort_custom(func(a, b): return (a["nodes"] as Array).size() < (b["nodes"] as Array).size())
	var picks: Array = []
	for m in maps:
		if (m["lastStand"].get("methods", []) as Array).is_empty():
			picks.append(m)
			break
	# the spread picks are maps WITH a Last Stand order (lab maps have none: their board is a fixed size and they are not
	# picked by list position, which moved whenever a map was added), the Last Stand drop check is unchanged for them
	var ringed: Array = maps.filter(func(mm): return not (mm["lastStand"].get("methods", []) as Array).is_empty())
	for i in ([0, ringed.size() / 3, ringed.size() * 2 / 3, ringed.size() - 1] if not ringed.is_empty() else []):   # OOZE 3.0: the Z pool has no ring orders (quota)
		if not ringed[i] in picks:
			picks.append(ringed[i])
	for m in picks:
		var code: String = m["code"]
		var md: String = m["modes"][0]
		var seats := {}
		for s in m["seats"][md]:
			seats[int(s["node"])] = s["seat"]
		for seed in [1, 2]:
			var sim := Sim.new()
			sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, seed)
			var tag := "%s seed %d" % [code, seed]
			var started_at := -1.0
			var expected_gap := 0.0
			var last_drop_t := -1.0
			var drops := 0
			var ok_degree := true
			var ok_conn := true
			var ok_gap := true
			var dt := 0.1
			while sim.time < Rules.MATCH_HARD_END + 1.0:
				var before: Dictionary = sim.collapsed.duplicate()
				sim._step_last_stand(dt)
				sim._step_very_last_stand(dt)
				sim.time += dt
				if sim.very_last_stand_active and started_at < 0.0:
					started_at = sim.time
					expected_gap = sim.very_last_stand_gap
				for n in sim.nodes:
					var id: int = n["id"]
					if sim.collapsed.get(id, false) and not before.get(id, false):
						if started_at >= 0.0:                     # a Very Last Stand drop (not the ring's)
							drops += 1
							if _degree(sim, id, before) > 2:
								ok_degree = false
							if not _connected(sim, sim.collapsed):
								ok_conn = false
							if last_drop_t >= 0.0 and expected_gap > 0.0 and absf(sim.time - last_drop_t - expected_gap) > 0.35:
								ok_gap = false
							last_drop_t = sim.time
			check(started_at >= 0.0, "%s: Very Last Stand engages" % tag)
			if started_at >= 0.0:
				check(absf(started_at - Rules.VERY_LAST_STAND_TIME) < 0.15, "%s: it starts at 6:00 (%.1f s)" % [tag, started_at])
				check(ok_degree, "%s: every dropped platform had 1-2 open connections when picked" % tag)
				check(ok_conn, "%s: the map stays connected after every drop" % tag)
				check(ok_gap, "%s: drops are evenly spaced (%.1f s apart)" % [tag, expected_gap])
				var survivors := sim.nodes.filter(func(n): return not sim.collapsed.get(n["id"], false))
				check(survivors.size() == 1, "%s: exactly one platform survives before the hard end (%d left)" % [tag, survivors.size()])
				if drops > 0:
					check(last_drop_t <= Rules.MATCH_HARD_END + 0.35, "%s: the last drop lands at the hard end, not after" % tag)
	# seeded reproducibility: the same seed drops the same platforms at the same times
	var m: Dictionary = picks[-1]
	var md: String = m["modes"][0]
	var seats := {}
	for s in m["seats"][md]:
		seats[int(s["node"])] = s["seat"]
	var runs := []
	for run in range(2):
		var sim := Sim.new()
		sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 3)
		var order := []
		while sim.time < Rules.MATCH_HARD_END + 1.0:
			var before: Dictionary = sim.collapsed.duplicate()
			sim._step_last_stand(0.1)
			sim._step_very_last_stand(0.1)
			sim.time += 0.1
			for n in sim.nodes:
				if sim.collapsed.get(n["id"], false) and not before.get(n["id"], false):
					order.append(n["id"])
		runs.append(order)
	check(runs[0] == runs[1], "%s: the same seed drops the same platforms in the same order (reproducible)" % m["code"])
	# a map already down to one surviving platform by 6:00 (the ring Last Stand's own keep ring, or a
	# 1-node tutorial): Very Last Stand must do nothing rather than error on a (survivors-1) of zero.
	var solo := Sim.new()
	solo.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
	for n in solo.nodes:
		if n["id"] != 0:
			solo.collapsed[n["id"]] = true
	solo.time = Rules.VERY_LAST_STAND_TIME
	for i in range(50):
		solo._step_very_last_stand(0.1)
		solo.time += 0.1
	var solo_left := solo.nodes.filter(func(n): return not solo.collapsed.get(n["id"], false))
	check(solo_left.size() == 1 and solo.very_last_stand_gap == 0.0,
			"%s: already down to one platform at 6:00 - Very Last Stand does nothing" % m["code"])


func _hubs(pool: Array) -> void:
	## JUNCTION: relay hubs (maps 5.0): a rotation / switch keeping 2+ decks in every state holds to the map, so a hub on
	## the survivor ring never falls with a wave (Sim._hub_edges in _islands) - the 6-way grinder / switch centres.
	var seen := 0
	for path in pool:
		var m := MapBuilder.load_map(path)
		var md: String = m["modes"][0]
		var seats := {}
		for s in m["seats"][md]:
			seats[int(s["node"])] = s["seat"]
		var sim := Sim.new()
		sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
		var hub_nodes := {}
		for i in sim._hub_edges():
			hub_nodes[sim.edge_controller[i]] = true
		if hub_nodes.is_empty():
			continue
		for method in m["lastStand"].get("methods", []):
			if method == "chaos":
				continue
			var order: Array = m["lastStand"]["orders"][method]
			var sim2 := Sim.new()
			sim2.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember", "C": "vex", "D": "solar", "E": "bloom", "F": "null"}, 1)
			sim2._map_last_stand = {"methods": [method], "orders": {method: order}}
			sim2._ring_orders = sim2._map_last_stand["orders"]
			sim2._start_rings()
			for h in hub_nodes:
				if int(sim2.nodes[h]["ring"]) != int(order[-1]):
					continue
				seen += 1
				var dropped := false
				for w in sim2.last_stand_waves:
					if h in w:
						dropped = true
				check(not dropped, "%s %s: survivor-ring relay hub %d never falls with a wave" % [m["code"], method, h])
	check(seen > 0 or not pool.any(func(p): return str(p).contains("N-09")), "a hub map in the pool was checked (%d hubs)" % seen)


var _pool: Array = []                               # the maps this run checks (see _run)


func _run() -> void:
	## SCOPE (Daniele 2026-11-06: "suites verify only the round-R / MapPool.PROTO maps; old-map failures are not blockers"):
	## on a proto build (Rules.proto_debug) only the proto picker's maps are checked; `-- scope=all` checks every baked map;
	## `-- scope=pool` checks MapPool.test_scope() (the G pool, 2026-11-15) on any build.
	## OOZE 3.0 (plan 2.4): while MapPool.POOL3 is set the default scope is the Z pool on every build line (old maps: `-- scope=all`).
	# OOZE 3.0 (WP1 a934f51f): the Last Stand is the quota by default (Rules.quota) and archived relay kinds play as plain nodes
	# (Rules.RELAY_SET). This suite checks map geometry and the legacy collapse (ring Last Stand / Very Last Stand) the maps must
	# still survive, so it runs with quota off, as before WP1; the quota end is test_rules3's. RELAY_SET is off only for _relay_multi.
	var quota0 := Rules.quota
	Rules.quota = false
	var full := (MapPool.POOL3.is_empty() and not Rules.proto_debug and not "scope=pool" in OS.get_cmdline_user_args()) or "scope=all" in OS.get_cmdline_user_args()
	var pool := MapPool.all()
	var only := []
	if not full:
		pool = pool.filter(func(p): return str(p).get_file().substr(0, 4) in MapPool.test_scope())
		for a in OS.get_cmdline_user_args():           # maps=X-02: these of them only
			if a.begins_with("maps="):
				only = Array(a.substr(5).split(","))
				pool = pool.filter(func(p): return str(p).get_file().substr(0, 4) in only)
		print("SCOPE pool: %d maps (MapPool.test_scope() = %s); -- scope=all for every baked map" % [pool.size(), "POOL3, the Z maps" if not MapPool.POOL3.is_empty() else "the G maps"])
	_pool = pool
	var baked := Array(DirAccess.get_files_at(MapPool.DIR)).filter(func(f): return f.trim_suffix(".remap").ends_with(".json")).size()
	if full:
		check(pool.size() == baked - MapPool.WITHHELD.size() and pool.size() > 0, "every baked map is in the pool except the withheld (%d of %d)" % [pool.size(), baked])
	else:
		check(pool.size() == (MapPool.test_scope().size() if only.is_empty() else only.size()), "proto + keep scope: every MapPool.PROTO / KEEP_OLD map is baked (%d of %d)" % [pool.size(), MapPool.test_scope().size()])
	for code in (MapPool.WITHHELD_MODES if full else {}):                # a per-mode withhold names a baked map and modes it really seats
		var hit := pool.filter(func(p): return str(p).get_file().begins_with(code))
		check(hit.size() == 1 and (MapPool.WITHHELD_MODES[code] as Array).all(func(md): return MapBuilder.load_map(hit[0])["seats"].has(md)),
				"%s: WITHHELD_MODES %s names a baked map seating those modes" % [code, str(MapPool.WITHHELD_MODES[code])])
	for path in pool:
		var m := MapBuilder.load_map(path)
		check(m.has("layout"), "%s: baked layout present" % path)
		if not m.has("layout"):
			continue
		_layout(m, path)
		_ooze3(m, path)
		_invariants(m)
		_seats(m)
		_last_stand(m)
		_corners(m)
	print("Last Stand corner cycle: the latest collapse ends at %d:%02d; %d of %d multi-corner rings open on two sides (the rest: only one side could fall safely)" % [
			int(_latest_end) / 60, int(_latest_end) % 60, _pairs_alt, _pairs])
	print("RELAY V2 button gaps: the narrowest widest-gap is %.1f deg (rule >= %.1f); tight nodes: %s" % [_relay_min_gap, 2.0 * Rules.RELAY_MIN_SEP, str(_relay_tight)])
	var relay_set0 := Rules.RELAY_SET
	Rules.RELAY_SET = false                           # tests/relay_multi.json composes every relay kind, the archived remote included
	_relay_multi()
	Rules.RELAY_SET = relay_set0
	_heights()
	_drop_timing()
	_very_last_stand()
	_hubs(pool)
	Rules.quota = quota0
	print("\n%d checks - %s" % [checks, "ALL PASSED (0 failed)" if failures == 0 else "%d FAILED" % failures])
	quit(1 if failures > 0 else 0)
