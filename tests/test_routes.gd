extends SceneTree
## ROUTED BRIDGES (0.30.7, bridges-0307; Daniele 2026-12-02: spread + routed bridges on every map, "Keep travel times").
##   Godot --headless --path . --script res://tests/test_routes.gd [-- maps=Y-07,Z-03] [-- no-view]
## Exit 0 = all passed. For every MapPool.POOL3 map:
## - ROUTES: every deck except a rotation relay's and a moving bridge (X-02 MILL) is routed; its path starts / ends on the platform rims (R), leaves and enters
##   RADIALLY (heading = port angle, 0.5 deg), arcs only on the bridge kit's radii, ports on a platform >= 40 deg apart (and
##   >= 35 from a joint's contact point);
## - TRAVEL: every deck's nominal (nomL) = its 0.30.6 length (tests/fixtures/deck_lengths_0306.json): 0 diffs; Sim's path over the
##   link spends its DRAWN metres on the span at the one Rules.deck_speed() (BRIDGE SPEED, Daniele 2026-12-03: longer bridge =
##   longer crossing, same speed), edge_cost = drawn / speed, and a unit sampled on the span stands on the route;
## - RELAYS ON CURVES (the real main scene, headless, on a retract map and a switch map): the routed relay decks are laid in
##   pieces with ghosts, the r1 mechanism is bent along the route; firing the relay slides / lifts the pieces (retract: along the
##   route, the mechanism's stages hide; switch: the honeycomb dissolves); the ownership trims follow the curve.

const FIXTURE := "res://tests/fixtures/deck_lengths_0306.json"
const KIT_R := [5.09, 7.64, 10.19]

var failures := 0
var checks := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


static func _wrap(a: float) -> float:
	return fposmod(a + 180.0, 360.0) - 180.0


static func _near_path(path: Array, p: Vector2) -> float:
	var best := INF
	for k in range(1, path.size()):
		var a := Vector2(float(path[k - 1][0]), float(path[k - 1][1]))
		var b := Vector2(float(path[k][0]), float(path[k][1]))
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		best = minf(best, (a + ab * t).distance_to(p))
	return best


func _path_of(code: String) -> String:
	for p in MapPool.all():
		if p.get_file().begins_with(code):
			return p
	return ""


func _sim_for(m: Dictionary) -> Sim:
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "vex", "B": "ember"}, 1)
	return sim


func _data(code: String, m: Dictionary, before: Dictionary) -> Dictionary:
	var lay: Dictionary = m["layout"]
	var nodes := {}
	for k in lay["nodes"]:
		nodes[int(k)] = Vector2(float(lay["nodes"][k][0]), float(lay["nodes"][k][1]))
	var rot := {}
	for n in m["nodes"]:
		if str(n.get("relay", "") if n.get("relay") != null else "") == "rotation":
			rot[int(n["id"])] = true
	var ports := {}                                    # node -> [[angle, kind]]
	var st := {"decks": 0, "routed": 0, "diffs": 0, "art": 0.0, "nom": 0.0}
	for k in range(m["edges"].size()):
		var e: Dictionary = m["edges"][k]
		var g: Dictionary = lay["edges"][k]
		var a := int(e["from"])
		var b := int(e["to"])
		if g.get("joint", false):
			var d: Vector2 = nodes[b] - nodes[a]
			(ports.get_or_add(a, []) as Array).append([rad_to_deg(d.angle()), "joint"])
			(ports.get_or_add(b, []) as Array).append([rad_to_deg((-d).angle()), "joint"])
			continue
		st["decks"] += 1
		var bf: Array = before["edges"].get(str(k), [])
		check(not bf.is_empty() and g.has("nomL") and absf(float(g["nomL"]) - float(bf[0])) < 0.001,
				"%s: deck %d keeps its 0.30.6 length as its nominal (%s vs %s)" % [code, k, str(g.get("nomL")), str(bf[0] if not bf.is_empty() else "?")])
		if bf.is_empty() or not g.has("nomL") or absf(float(g["nomL"]) - float(bf[0])) >= 0.001:
			st["diffs"] += 1
		st["nom"] += float(g.get("nomL", 0.0))
		var is_rot: bool = (e.get("relay") != null and rot.has(int(e["relay"]))) or str(e.get("proto", "")) == "ferry"   # (MILL's moving bridge: one flat sliding piece)
		if is_rot:
			check(not g.has("route"), "%s: rotation relay / moving deck %d stays straight" % [code, k])
			for end in range(2):
				var q := Vector2(float(g["A" if end == 0 else "B"][0]), float(g["A" if end == 0 else "B"][1]))
				var c: Vector2 = nodes[a if end == 0 else b]
				(ports.get_or_add(a if end == 0 else b, []) as Array).append([rad_to_deg((q - c).angle()), "deck"])
			st["art"] += float(g["L"])
			continue
		check(g.has("route") and g.has("path"), "%s: deck %d is routed" % [code, k])
		if not g.has("route"):
			continue
		st["routed"] += 1
		var r: Dictionary = g["route"]
		var path: Array = g["path"]
		var p0 := Vector2(float(path[0][0]), float(path[0][1]))
		var p1 := Vector2(float(path[-1][0]), float(path[-1][1]))
		check(absf(p0.distance_to(nodes[a]) - Rules.R) < 0.05 and absf(p1.distance_to(nodes[b]) - Rules.R) < 0.05,
				"%s: deck %d starts and ends on the rims (%.2f / %.2f m from the centres)" % [code, k, p0.distance_to(nodes[a]), p1.distance_to(nodes[b])])
		var h0 := float(r["h"])
		var f1: Array = BridgeRoute.frame(g, BridgeRoute.length(g))
		var h1 := float(f1[1])
		check(absf(_wrap(h0 - rad_to_deg((p0 - nodes[a]).angle()))) < 0.5 and absf(_wrap(h1 - rad_to_deg((nodes[b] - p1).angle()))) < 0.5,
				"%s: deck %d leaves and enters radially (%.2f / %.2f deg off)" % [code, k, _wrap(h0 - rad_to_deg((p0 - nodes[a]).angle())), _wrap(h1 - rad_to_deg((nodes[b] - p1).angle()))])
		check((f1[0] as Vector3).distance_to(Vector3(p1.x, 0, p1.y)) < 0.02, "%s: deck %d's route and its baked path agree" % [code, k])
		for sg in r["segs"]:
			if str(sg[0]) == "arc":
				check(KIT_R.any(func(x): return absf(float(sg[1]) - x) < 0.01), "%s: deck %d bends on a kit radius (%.2f)" % [code, k, float(sg[1])])
		check(absf(float(g["L"]) - BridgeRoute.length(g)) < 0.01, "%s: deck %d's L is its route's length" % [code, k])
		(ports.get_or_add(a, []) as Array).append([rad_to_deg((p0 - nodes[a]).angle()), "deck"])
		(ports.get_or_add(b, []) as Array).append([rad_to_deg((p1 - nodes[b]).angle()), "deck"])
		st["art"] += float(g["L"])
	for nid in ports:
		var l: Array = ports[nid]
		for i in range(l.size()):
			for j in range(i + 1, l.size()):
				if l[i][1] == "joint" and l[j][1] == "joint":
					continue
				var need := 35.0 if (l[i][1] == "joint" or l[j][1] == "joint") else 40.0
				var sep := absf(_wrap(float(l[i][0]) - float(l[j][0])))
				check(sep >= need - 0.5, "%s: node %d sockets %.0f / %.0f deg apart >= %.0f (%.1f)" % [code, nid, float(l[i][0]), float(l[j][0]), need, sep])
	# Sim: the span over every deck is its nominal; a unit on it stands on the route
	var sim := _sim_for(m)
	for k in range(sim.edges.size()):
		var e: Dictionary = sim.edges[k]
		if e["plaza"]:
			continue
		var bf: Array = before["edges"].get(str(k), [])
		for dirn in range(2):
			var route: Array = [e["a"], e["b"]] if dirn == 0 else [e["b"], e["a"]]
			var path: Dictionary = sim.build_path(route)
			var span: Dictionary = {}
			for sp in path["spans"]:
				if int(sp["edge"]) == k:
					span = sp
			var got: float = float(span.get("s1", 0.0)) - float(span.get("s0", 0.0))
			# BRIDGE SPEED (Daniele 2026-12-03): the span is the DRAWN length, walked at the one speed; its seconds = edge_cost
			check(absf(got - sim.travel_len(k)) < 0.01,
					"%s: crossing deck %d (%s) spends its drawn metres on the span (%.3f m vs %.3f m)" % [code, k, "a->b" if dirn == 0 else "b->a", got, sim.travel_len(k)])
			check(absf(got / maxf(sim.edge_cost(k), 0.001) - Rules.deck_speed()) < 0.01,
					"%s: deck %d (%s) is crossed at the one deck speed (%.3f m/s vs %.3f)" % [code, k, "a->b" if dirn == 0 else "b->a", got / maxf(sim.edge_cost(k), 0.001), Rules.deck_speed()])
			if (e["geo"] as Dictionary).has("path"):
				var h := {"pts": path["pts"], "cum": path["cum"], "fast": path["fast"]}
				for t in [0.2, 0.5, 0.8]:
					var s: float = lerpf(float(span["s0"]), float(span["s1"]), t)
					var q: Vector3 = Sim.sample(h, s)[0]
					check(_near_path(e["geo"]["path"], Vector2(q.x, q.z)) < 0.05, "%s: a unit on deck %d stands on the route (t %.1f)" % [code, k, t])
		check(absf(sim.edge_cost(k) * Rules.deck_speed() - sim.travel_len(k)) < 0.01, "%s: deck %d's route cost is its drawn length" % [code, k])
		if (e["geo"] as Dictionary).has("path"):
			check(absf(sim.travel_len(k) - float(e["geo"]["L"])) < 0.05,
					"%s: deck %d's drawn length is its route's L (%.3f vs %.3f)" % [code, k, sim.travel_len(k), float(e["geo"]["L"])])
	return st


func _view(code: String) -> void:
	## The real main scene on map `code`: routed relay decks, their ghosts, the bent mechanism, the trims, then the relay fired.
	var path := _path_of(code)
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": path}
	change_scene_to_file("res://main.tscn")
	for i in range(90):
		await process_frame
	var main: Node = current_scene
	var sim: Sim = main.sim
	var vis: Dictionary = main.vis
	var rv = vis.get("relay_view")
	var relays := {}
	for i in range(sim.edges.size()):
		var ctrl: int = sim.edge_controller.get(i, -1)
		var g: Dictionary = sim.edges[i]["geo"]
		if ctrl < 0 or not BridgeRoute.routed(g):
			continue
		relays[ctrl] = true
		var decks: Array = vis["edge_decks"][i]
		check(decks.size() >= (2 if float(g["route"]["L"]) > BridgeRoute.RELAY_PIECE else 1), "%s: routed relay deck %d is laid in pieces (%d)" % [code, i, decks.size()])   # a deck under one piece is one (Y-07 centre, 3.49 m)
		for d in decks:
			var o: Vector3 = (d as Node3D).position
			check(_near_path(g["path"], Vector2(o.x, o.z)) < 0.05, "%s: relay deck %d's piece starts on the route" % [code, i])
		if rv != null:
			var look = vis[ctrl].get("relay_look")               # the Dynamo relays (0.36.1): a switch shows its missing road as an outline of hexagons, a rotor none
			if look != null:
				check(look.ghosts.has(i) == (str(sim.nodes[ctrl]["relay"]) == "switch"), "%s: relay deck %d has its outline, a rotor's has none" % [code, i])
			var grp: Array = (rv.groups as Array).filter(func(x): return look == null and int(x["edge"]) == i)
			check(look != null or grp.size() == 1 and (grp[0]["items"] as Array).size() == 1 and str(grp[0]["items"][0][0]) == "@route",
					"%s: relay deck %d has ONE ghost bent along its route (smooth bridges 0.31.11)" % [code, i])
			if grp.size() == 1 and str(grp[0]["items"][0][0]) == "@route":
				var gh: MeshInstance3D = grp[0]["items"][0][1]
				var gw := 0.0
				var gn := 0
				for sf in range(gh.mesh.get_surface_count()):
					for v in (gh.mesh.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
						gw = maxf(gw, _near_path(g["path"], Vector2(v.x, v.z)))
						gn += 1
				check(gn > 0 and gw < Rules.W * 0.6 + 0.6, "%s: relay deck %d's ghost lies on its route (widest %.2f m)" % [code, i, gw])
		var halves: Array = main.fx._trims.get(i, [null, null])
		var near_ok := true
		var any := false
		for hv in halves:
			if hv == null:
				continue
			var arr: Array = (hv as MeshInstance3D).mesh.surface_get_arrays(0)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				any = true
				var dd := _near_path(g["path"], Vector2(v.x, v.z))
				if dd > Rules.W * 0.42 + 0.6:
					near_ok = false
		check(any and near_ok, "%s: deck %d's trims follow the route" % [code, i])
	var mechs := []
	for c in main.find_children("*", "Node3D", true, false):
		if c is Kit3Relay and not ((c as Kit3Relay).path_g as Dictionary).is_empty():
			mechs.append(c)
	check(not mechs.is_empty(), "%s: a relay mechanism is bent along a route (%d)" % [code, mechs.size()])
	for mk in mechs:
		var k3 := mk as Kit3Relay
		var far := 0
		for pr in k3._bent:
			var b: MeshInstance3D = pr[1]
			if b.visible:
				var c3: Vector3 = b.global_transform * (pr[2] as Vector3)
				if _near_path(k3.path_g["path"], Vector2(c3.x, c3.z)) > Rules.DECK_W:
					far += 1
		check(far == 0, "%s: the %s mechanism's meshes sit on its route (%d off)" % [code, k3.kind, far])
	# fire every routed relay (owner A) and let the move play
	var fired := []
	for id in relays:
		sim.nodes[id]["owner"] = "A"
		sim.nodes[id]["relay_cd"] = 0.0
		if sim.fire_relay(id):
			fired.append(id)
	check(not fired.is_empty(), "%s: a routed relay fires" % code)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int((Rules.RELAY_WARNING + Rules.RELAY_MOVE + 2.0) * 1000.0 / maxf(Engine.time_scale, 0.01)):
		await process_frame
	for id in fired:
		check(str(sim.nodes[id]["relay_phase"]) == "", "%s: relay %d finished its move" % [code, id])
	for mk in mechs:
		var k3 := mk as Kit3Relay
		var moved := false
		for d in k3.decks:
			var dn := d as Node3D
			var base_i := k3.decks.find(d)
			if dn.visible and base_i >= 0 and base_i < k3.bases.size() and dn.transform.origin.distance_to((k3.bases[base_i] as Transform3D).origin) > 0.5:
				moved = true
			elif not dn.visible:
				moved = true
		if k3.kind == "retract":
			var hid := 0
			var stages := 0
			for pr in k3._bent:
				if String((pr[0] as Node).get_parent().name).begins_with("RETRACT_stage") or String((pr[0] as Node).name).begins_with("RETRACT_stage"):
					stages += 1
					if not (pr[1] as MeshInstance3D).visible:
						hid += 1
			var s_now: float = k3._last
			print("INFO  %s retract mechanism: slide %.2f, stage meshes hidden %d / %d" % [code, s_now, hid, stages])
			check(moved or s_now < 0.03, "%s: a retract's pieces moved along the route or stayed home with its mechanism" % code)
		else:
			print("INFO  %s switch mechanism: lift state %.2f" % [code, k3._last])
			check(moved or k3._last < 0.03, "%s: a switch's pieces lifted or stayed down with its honeycomb" % code)
	# every relay piece that moved still lies on the route's extension (retract) or rose on the hinge (switch)
	for i in range(sim.edges.size()):
		var ctrl2: int = sim.edge_controller.get(i, -1)
		var g2: Dictionary = sim.edges[i]["geo"]
		if ctrl2 < 0 or not BridgeRoute.routed(g2) or sim.nodes[ctrl2]["relay"] != "retract":
			continue
		for d in vis["edge_decks"][i]:
			var dn2 := d as Node3D
			if dn2.visible and dn2.has_meta("slide"):
				var sl := float(dn2.get_meta("slide"))
				var o2 := dn2.position + Vector3(0, 0.9 * sl, 0)
				var at_a: bool = sim.edges[i]["a"] == ctrl2
				var want := BridgeRoute.xf(g2, float(dn2.get_meta("route_s0")) + (-1.0 if at_a else 1.0) * BridgeRoute.length(g2) * sl).origin
				check(o2.distance_to(want) < 0.05, "%s: retract deck %d's piece slid along the route" % [code, i])


func _run() -> void:
	var fx_txt := FileAccess.get_file_as_string(FIXTURE)
	var before: Dictionary = JSON.parse_string(fx_txt)["maps"]
	var only := _arg("maps", "")
	var codes: Array = MapPool.POOL3.duplicate() if only == "" else Array(only.split(","))
	var total := {"decks": 0, "routed": 0, "diffs": 0}
	for code in codes:
		var p := _path_of(code)
		check(p != "", "%s: baked" % code)
		if p == "":
			continue
		var m := MapBuilder.load_map(p)
		var st := _data(code, m, before[code])
		print("MAP %s decks %d routed %d nominal diffs %d  art %.1f m / nominal %.1f m (x%.2f)" % [code, st["decks"], st["routed"], st["diffs"], st["art"], st["nom"], float(st["art"]) / maxf(float(st["nom"]), 0.01)])
		for k in ["decks", "routed", "diffs"]:
			total[k] += st[k]
	print("TRAVEL %d decks, %d routed, %d nominal diffs vs 0.30.6" % [total["decks"], total["routed"], total["diffs"]])
	if not "no-view" in OS.get_cmdline_user_args():
		for code in _arg("view", "Z-03,Y-07").split(","):
			await _view(code)
	print("%d checks, %d failed" % [checks, failures])
	print("ALL PASSED" if failures == 0 else "FAILURES (%d failed)" % failures)
	quit(0 if failures == 0 else 1)
