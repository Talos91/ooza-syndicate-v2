extends SceneTree
## CROOKED MAPS (maps-crooked, 0.31.3; Daniele 2026-12-06 on Y-12 HOURGLASS, 0.31.2 staging: "game is fine and all but some maps
## are crooked ... see the platform?"). Fails on a map that LOOKS off-axis. Every MapPool.POOL3 map (the maps players can pick):
##   Godot --headless --path . --script res://tests/test_crooked.gd [-- maps=Y-12,Y-11] [-- no-view]
## Exit 0 = all passed.
## DATA (the baked maps4 json):
##  - PORTS: every routed deck ends ON its platforms' rims (|end - centre| = Rules.R, 0.05 m) and leaves / enters RADIALLY
##    (heading = the port's radius, 1 deg): a platform never looks turned against its bridges;
##  - SYMMETRY: a map whose `symmetry` is "mirror left/right" / "point (half turn)" (layout frame, centred on 0) has every platform
##    on a platform's image (0.05 m) and every routed deck on its partner's image, same length (0.05 m). Found 12-06: the bake's
##    router could give mirror partners another arc / line split (Y-07 1.44 m, Y-11 4.73 m, Y-14 0.73 m off).
## VIEW (the real main scene, headless): on every routed relay bridge the r1 mechanism (switch honeycomb, retract stages) lies
##  ON the route: each drawn vertex stands at its straight-frame lateral offset from the route's centre line (0.10 m). Found
##  12-06: meshes were laid rigid per piece, so the switch honeycomb (one mesh, the whole ~17 m route) stood up to ~2 m off a
##  curved deck as a straight slab: the "crooked platform" of Y-12 (the slabs either side of the bottom relay).

const PORT_TOL := 0.05
const RADIAL_TOL := 1.0
const SYM_TOL := 0.05
const BEND_TOL := 0.10

var failures := 0
var checks := 0
var worst := {}                       # map code -> [what, value]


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


static func _near_path(path: Array, p: Vector2) -> float:
	var best := INF
	for k in range(1, path.size()):
		var a := Vector2(float(path[k - 1][0]), float(path[k - 1][1]))
		var b := Vector2(float(path[k][0]), float(path[k][1]))
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		best = minf(best, (a + ab * t).distance_to(p))
	return best


func _note(code: String, what: String, v: float) -> void:
	var key := code + " " + what
	if not worst.has(key) or v > float(worst[key]):
		worst[key] = v


func _data(code: String, m: Dictionary) -> void:
	var lay: Dictionary = m["layout"]
	var nodes := {}
	for k in lay["nodes"]:
		nodes[int(k)] = Vector2(float(lay["nodes"][k][0]), float(lay["nodes"][k][1]))
	# PORTS
	var routes := []                                  # [from, to, path, L]
	for i in range(m["edges"].size()):
		var e: Dictionary = m["edges"][i]
		var g: Dictionary = lay["edges"][i]
		if bool(g.get("joint", false)) or not g.has("path"):
			continue
		var path: Array = g["path"]
		var a := int(e["from"])
		var b := int(e["to"])
		routes.append([a, b, path, float(g.get("L", 0.0))])
		for end in [[0, 1, a], [path.size() - 1, path.size() - 2, b]]:
			var p := Vector2(float(path[end[0]][0]), float(path[end[0]][1]))
			var q := Vector2(float(path[end[1]][0]), float(path[end[1]][1]))
			var c: Vector2 = nodes[end[2]]
			var gap := absf(p.distance_to(c) - Rules.R)
			var dev := absf(rad_to_deg(angle_difference((q - p).angle(), (p - c).angle())))
			_note(code, "rim gap m", gap)
			_note(code, "port off radial deg", dev)
			check(gap <= PORT_TOL, "%s: deck %d-%d ends on node %d's rim (gap %.3f m)" % [code, a, b, end[2], gap])
			check(dev <= RADIAL_TOL, "%s: deck %d-%d leaves node %d radially (%.2f deg off)" % [code, a, b, end[2], dev])
	# SYMMETRY
	var sym := str(m.get("symmetry", ""))
	var kind := "mirror" if sym.begins_with("mirror left/right") else ("point" if sym.begins_with("point") else "")
	if kind == "":
		return
	var img := func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y) if kind == "mirror" else -p
	var partner := {}
	for id in nodes:
		var q: Vector2 = img.call(nodes[id])
		var best := -1
		for j in nodes:
			if best < 0 or (nodes[j] as Vector2).distance_to(q) < (nodes[best] as Vector2).distance_to(q):
				best = j
		var err := (nodes[best] as Vector2).distance_to(q)
		_note(code, "mirror node m", err)
		check(err <= SYM_TOL, "%s: node %d has a %s image (off %.2f m)" % [code, id, kind, err])
		partner[id] = best
	for r in routes:
		var pa: int = partner[r[0]]
		var pb: int = partner[r[1]]
		var other := routes.filter(func(x): return (x[0] == pa and x[1] == pb) or (x[0] == pb and x[1] == pa))
		check(other.size() == 1, "%s: deck %d-%d has a routed partner %d-%d" % [code, r[0], r[1], pa, pb])
		if other.size() != 1:
			continue
		var err := 0.0
		for p in r[2]:
			err = maxf(err, _near_path(other[0][2], img.call(Vector2(float(p[0]), float(p[1])))))
		_note(code, "mirror route m", err)
		check(err <= SYM_TOL, "%s: deck %d-%d lies on its partner %d-%d's image (off %.2f m)" % [code, r[0], r[1], pa, pb, err])
		check(absf(float(r[3]) - float(other[0][3])) <= SYM_TOL, "%s: deck %d-%d is as long as its partner (%.2f vs %.2f m)" % [code, r[0], r[1], r[3], other[0][3]])


func _has_routed_relay(m: Dictionary) -> bool:
	for i in range(m["edges"].size()):
		var e: Dictionary = m["edges"][i]
		if e.get("relay") != null and (m["layout"]["edges"][i] as Dictionary).has("path"):
			return true
	return false


func _view(code: String, path: String) -> void:
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": path}
	change_scene_to_file("res://main.tscn")
	for i in range(60):
		await process_frame
	var main: Node = current_scene
	var mechs := main.find_children("Kit3Relay_*", "Node3D", true, false)
	var n := 0
	for k3 in mechs:
		if not "path_g" in k3 or (k3.path_g as Dictionary).is_empty():
			continue
		var inv: Transform3D = (k3 as Node3D).global_transform.affine_inverse()
		var route: Array = k3.path_g["path"]
		for pr in k3._bent:
			var m: MeshInstance3D = pr[0]
			var b: MeshInstance3D = pr[1]
			if not b.visible or b.mesh == null or m.mesh == null:
				continue
			n += 1
			# the drawn mesh (b) against its straight source (the bent copy's own cached, tessellated source when it is bent, so
			# the vertex order matches); vertices AND triangle centroids (a long triangle's chord across the curve shows there)
			var ab: Array = b.mesh.surface_get_arrays(0)
			var a0: Array = (pr[3]["arrays"][0] as Array) if pr.size() > 3 and pr[3] != null and (pr[3] as Dictionary).has("arrays") else m.mesh.surface_get_arrays(0)
			var vs: PackedVector3Array = ab[Mesh.ARRAY_VERTEX]
			var vs0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
			check(vs.size() == vs0.size(), "%s: %s's %s keeps its source's vertices (%d vs %d)" % [code, k3.name, m.name, vs.size(), vs0.size()])
			var err := 0.0
			var bg := b.global_transform
			var ms := inv * m.global_transform
			var idx = ab[Mesh.ARRAY_INDEX]
			var tris := (idx as PackedInt32Array).size() / 3 if idx != null else 0
			var step := maxi(1, tris / 400)
			for t in range(0, tris, step):
				var w := Vector3.ZERO
				var z := 0.0
				for k in range(3):
					var i: int = idx[t * 3 + k]
					w += bg * vs[i] / 3.0
					z += (ms * vs0[i]).z / 3.0
					var wi := bg * vs[i]
					err = maxf(err, absf(_near_path(route, Vector2(wi.x, wi.z)) - absf((ms * vs0[i]).z)))
				err = maxf(err, absf(_near_path(route, Vector2(w.x, w.z)) - absf(z)))
			_note(code, "mechanism off route m", err)
			check(err <= BEND_TOL, "%s: %s's %s lies on its route (worst vertex %.2f m off)" % [code, k3.name, m.name, err])
	check(n > 0, "%s: the routed relay mechanisms were found in the scene (%d meshes)" % [code, n])
	if not "no-anim" in OS.get_cmdline_user_args():
		await _anim(code, main)


# ANIMATED STATES (curved-bridges J1, 0.31.6; Daniele 2026-12-11 on 0.31.5 staging: "maps with curves have the bridges crooked and
# the animations are broken when the bridge switch or else"). Every routed relay of the map is posed through its motion (the
# real Fx._relay_motion, the sim held still) at ANIM_P: mid-switch / mid-slide and nearly raised / retracted, both ways
# (the going deck and the coming one). At every pose:
#  - DECK ON ITS ROUTE: every drawn vertex of a moving deck piece is where the route puts it (ANIM_TOL; _expected): taken at
#    its rest route coordinates (s, lateral, height), the retract slides it along the route (straight on into the platform),
#    the switch's drawbridge pitches it about the hinge at the relay's port, unrolled along the route (on a straight route:
#    the rigid drawbridge). Found 12-11: a switch lifted its whole curved deck as one rigid slab about one hinge, so the far
#    half of a 90 deg route swung out sideways by metres (and rolled over on its edge); the retract slid rigid curved
#    3.84 m pieces onto straight parts (1-2 m off). ANIM_TOL (SMOOTH BRIDGES 0.31.11, Daniele 12-14: "one smooth curve"): the
#    moving piece is ONE skinned mesh, a bone every 0.48 m (BridgeRoute.CHUNK_LEN): exact at every bone, and between two bones
#    the GPU's linear blend - continuous, no step - sits up to ~0.09 m off this ideal (the unrolled drawbridge re-curves the
#    deck: its rest curvature is not the route's at s2) at the deck edge of a 5.09 m arc (Y-16). 0.31.6's rigid chunks
#    reached 0.24 m and stepped at every cut (a jagged staircase). The SEAM check: two pieces meet within 0.01 m.
#  - MECHANISM ON ITS ROUTE: the r1 honeycomb / retract stages in motion lie on the route as at rest (BEND_TOL x 2).
#  - MECHANISM IN STEP: the switch honeycomb dissolves as its own deck lifts (the read lift = the deck's progress, 0.1).
const ANIM_P := [0.5, 0.9]
const ANIM_TOL := 0.12


static func _route_coords(g: Dictionary, p: Vector3) -> Vector3:
	## (s, lateral, height) of point p (the deck's parent space) on the route carried straight on past both ends: s = arc length
	## from A, lateral along the A->B frame's +Z. Coarse 0.5 m search, then 0.02 m.
	var L := BridgeRoute.length(g)
	var best := 0.0
	var bd := INF
	var s := -30.0
	while s <= L + 30.0:
		var d := Vector2(p.x, p.z).distance_squared_to(Vector2(BridgeRoute.xf(g, s).origin.x, BridgeRoute.xf(g, s).origin.z))
		if d < bd:
			bd = d
			best = s
		s += 0.5
	var lo := best - 0.5
	s = lo
	while s <= lo + 1.0:
		var o := BridgeRoute.xf(g, s).origin
		var d := Vector2(p.x, p.z).distance_squared_to(Vector2(o.x, o.z))
		if d <= bd:
			bd = d
			best = s
		s += 0.02
	var f := BridgeRoute.xf(g, best)
	var q := p - f.origin
	return Vector3(best + q.dot(f.basis.x), q.dot(f.basis.z), p.y)


static func _expected(g: Dictionary, c: Vector3, kind: String, at_b: bool, a: float, b: float) -> Vector3:
	## Where a deck point at rest route coords c (_route_coords) belongs mid-motion when the deck follows its route:
	##  retract: slid a m along the route (straight on into the platform), sunk b m;
	##  switch: the drawbridge pitched by a about its hinge at the relay's port, unrolled along the route (a point u m out
	##  stands over the route u.cos(a) - b m out, u.sin(a) up; b = the tuck) - on a straight route, the rigid drawbridge.
	if kind == "retract":
		var f := BridgeRoute.xf(g, c.x + a)
		return f.origin + f.basis * Vector3(0.0, c.z - b, c.y)
	var L := BridgeRoute.length(g)
	var u := L - c.x if at_b else c.x
	var u2 := u * cos(a) - b
	var f2 := BridgeRoute.xf(g, L - u2 if at_b else u2, at_b)
	return f2.origin + f2.basis * (Basis(Vector3.BACK, a) * Vector3(0.0, c.z, -c.y if at_b else c.y)) + Vector3(0.0, u * sin(a), 0.0)


func _deck_dev(piece: Node3D, base: Transform3D, g: Dictionary, kind: String, at_b: bool, a: float, b: float) -> float:
	## The worst distance of the piece's drawn vertices (sampled) from where the route says they belong (_expected).
	if not piece.is_visible_in_tree():
		return 0.0
	var par := (piece.get_parent() as Node3D).global_transform.affine_inverse()
	var inv_root := piece.global_transform.affine_inverse()
	var worst := 0.0
	for mi in piece.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var sk := m.get_parent() as Skeleton3D if m.skin != null else null
		var loc: Transform3D = Transform3D() if sk != null else inv_root * m.global_transform
		var rest_m: Transform3D = base * loc         # (a skinned piece's vertices are in its root's frame)
		for sf in range(m.mesh.get_surface_count()):
			var arr: Array = m.mesh.surface_get_arrays(sf)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var step := maxi(1, vs.size() / 120)
			for i in range(0, vs.size(), step):
				var w: Vector3 = par * (sk.global_transform * BridgeRoute.skin_eval(sk, arr, i) if sk != null else m.global_transform * vs[i])
				var rc := _route_coords(g, rest_m * vs[i])
				var want := _expected(g, rc, kind, at_b, a, b)
				var dd := w.distance_to(want)
				if dd > ANIM_TOL and "dbg" in OS.get_cmdline_user_args():
					print("DBG %s/%s now %s want %s dev %.2f rc %s" % [piece.name, m.name, w, want, dd, rc])
				worst = maxf(worst, dd)
	return worst


func _mech_dev(k3: Node) -> float:
	## The bent r1 meshes against their straight sources' CURRENT pose (as _view, without the vertex count check).
	var inv: Transform3D = (k3 as Node3D).global_transform.affine_inverse()
	var route: Array = k3.path_g["path"]
	var err := 0.0
	for pr in k3._bent:
		var m: MeshInstance3D = pr[0]
		var b: MeshInstance3D = pr[1]
		if not b.is_visible_in_tree() or b.mesh == null or m.mesh == null:
			continue
		var a0: Array = (pr[3]["arrays"][0] as Array) if pr[3] != null and (pr[3] as Dictionary).has("arrays") else m.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = b.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var vs0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
		if vs.size() != vs0.size():
			continue
		var bg := b.global_transform
		var ms := inv * m.global_transform
		var step := maxi(1, vs.size() / 400)
		for i in range(0, vs.size(), step):
			var wi := bg * vs[i]
			err = maxf(err, absf(_near_path(route, Vector2(wi.x, wi.z)) - absf((ms * vs0[i]).z)))
	for ch in k3._chunks:                             # SMOOTH BRIDGES: the skinned copy drawn while it moves
		var sm: MeshInstance3D = ch[0]
		var sk: Skeleton3D = ch[1]
		if sm == null or not sk.is_visible_in_tree():
			continue
		var sa: Array = (ch[2] as Array)[0]
		var sv: PackedVector3Array = (k3._bent.filter(func(q): return q[0] == sm)[0][3]["arrays"][0] as Array)[Mesh.ARRAY_VERTEX]
		var ms2 := inv * sm.global_transform
		var nv := (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for i in range(0, nv, maxi(1, nv / 200)):
			var wi := sk.global_transform * BridgeRoute.skin_eval(sk, sa, i)
			err = maxf(err, absf(_near_path(route, Vector2(wi.x, wi.z)) - absf((ms2 * sv[i]).z)))
	return err


func _anim(code: String, main: Node) -> void:
	var sim: Sim = main.sim
	var fx: Fx = main.fx
	var vis: Dictionary = main.vis
	main.paused = true
	var mechs := main.find_children("Kit3Relay_*", "Node3D", true, false)
	var posed := 0
	for n in sim.nodes:
		if not n["relay"] in ["switch", "retract"]:
			continue
		var id: int = n["id"]
		var routed := (sim.controlled_edges(id) as Array).filter(func(i): return BridgeRoute.routed(sim.edges[i]["geo"]))
		if routed.is_empty():
			continue
		var idx: int = n["relay_index"]
		var nxt: int = (idx + 1) % (sim.relay_states(n) as Array).size()
		var closing := []
		var opening := []
		for i in sim.controlled_edges(id):
			var now_open := sim._edge_open_at(i, idx)
			var then_open := sim._edge_open_at(i, nxt)
			if now_open and not then_open:
				closing.append(i)
			elif then_open and not now_open:
				opening.append(i)
		for p in ANIM_P:
			fx._moves.erase(id)
			n["relay_phase"] = "moving"
			n["relay_anim"] = {"delta": 0.0, "closing": closing, "opening": opening, "pairs": {}, "progress": p}
			n["moving_edges"] = closing + opening
			for f in range(3):
				await process_frame
			var eased := smoothstep(0.0, 1.0, p)
			for i in closing + opening:
				if not BridgeRoute.routed(sim.edges[i]["geo"]):
					continue
				var g: Dictionary = sim.edges[i]["geo"]
				var at_b: bool = sim.edges[i]["b"] == id
				var k2 := eased if i in closing else 1.0 - eased
				var a := (BridgeRoute.length(g) * (1.0 if at_b else -1.0)) * k2 if n["relay"] == "retract" else Fx.DRAWBRIDGE_UP * k2
				var b := 0.9 * k2 if n["relay"] == "retract" else Fx.SWITCH_TUCK * k2
				var dev := 0.0
				var decks: Array = vis["edge_decks"][i]
				for k in range(decks.size()):
					dev = maxf(dev, _deck_dev(decks[k], vis["edge_base"][i][k], g, n["relay"], at_b, a, b))
				var how := "%s %s edge %d %s p %.2f" % [n["relay"], code, i, "going" if i in closing else "coming", p]
				var seam := 0.0                           # SMOOTH BRIDGES: two pieces meet (s1's bone = the next one's s0 bone)
				for k in range(decks.size() - 1):
					var s1: Skeleton3D = (decks[k] as Node3D).get_meta("skin", null)
					var s2: Skeleton3D = (decks[k + 1] as Node3D).get_meta("skin", null)
					if s1 == null or s2 == null or not s1.is_visible_in_tree():
						continue
					var c1: PackedFloat32Array = (decks[k] as Node3D).get_meta("skin_src")[1]
					var b1: Skin = (s1.get_meta("mi") as MeshInstance3D).skin
					var b2: Skin = (s2.get_meta("mi") as MeshInstance3D).skin
					for lat in [-1.2, 0.0, 1.2]:
						var p0: Vector3 = BridgeRoute.xf(g, c1[c1.size() - 2]) * Vector3(0.0, 0.1, lat)
						var q1: Vector3 = s1.global_transform * (b1.get_bind_pose(c1.size() - 2) * ((s1.global_transform.affine_inverse() * (decks[k] as Node3D).get_parent().global_transform) * p0))
						var q2: Vector3 = s2.global_transform * (b2.get_bind_pose(1) * ((s2.global_transform.affine_inverse() * (decks[k + 1] as Node3D).get_parent().global_transform) * p0))
						seam = maxf(seam, q1.distance_to(q2))
				_note(code, "anim seam between pieces m", seam)
				check(seam <= 0.01, "%s: the moving pieces meet without a gap (worst %.3f m)" % [how, seam])
				_note(code, "anim deck off route m", dev)
				check(dev <= ANIM_TOL, "%s: the moving deck stays on its route (worst vertex %.2f m off)" % [how, dev])
				posed += 1
				for k3 in mechs:
					if "path_g" in k3 and not (k3.path_g as Dictionary).is_empty() and k3.decks.size() > 0 and k3.decks[0] in decks:
						var md := _mech_dev(k3)
						_note(code, "anim mechanism off route m", md)
						check(md <= 2.0 * BEND_TOL, "%s: the r1 mechanism moves along its route (worst vertex %.2f m off)" % [how, md])
						if n["relay"] == "switch":
							var want := eased if i in closing else 1.0 - eased
							var lift := float(k3._last)
							var look = vis[int(sim.edge_controller[i])].get("relay_look")   # the Dynamo switch (0.36.1): RelayLook's own hexagons, `share` = how much of the move is done
							if look != null:
								check((look.tiles[i] as Node3D).visible, "%s: its hexagons are shown" % how)
								var share := float(((look.tiles[i] as MultiMeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("share"))
								lift = share if i in closing else 1.0 - share
							check(absf(lift - want) <= 0.1, "%s: the honeycomb dissolves in step with its deck (lift %.2f, deck %.2f)" % [how, lift, want])
		n["relay_phase"] = ""
		n["relay_anim"] = {"progress": 0.0}
		n["moving_edges"] = []
		for f in range(2):
			await process_frame
	check(posed > 0, "%s: the routed relays were posed through their motion (%d poses)" % [code, posed])
	main.paused = false


func _run() -> void:
	var only := _arg("maps", "")
	var paths := {}
	for p in MapPool.all():
		var code: String = str(p).get_file().substr(0, 4)
		if code in MapPool.POOL3 and (only == "" or code in only.split(",")):
			paths[code] = p
	check(only != "" or paths.size() == MapPool.POOL3.size(), "every MapPool.POOL3 map is baked (%d of %d)" % [paths.size(), MapPool.POOL3.size()])
	var codes: Array = paths.keys()
	codes.sort()
	for code in codes:
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(paths[code]))
		_data(code, m)
		if not "no-view" in OS.get_cmdline_user_args() and _has_routed_relay(m):
			await _view(code, paths[code])
	var keys: Array = worst.keys()
	keys.sort()
	for k in keys:
		print("WORST %s %.3f" % [k, worst[k]])
	print("test_crooked: %d checks, %d failures over %d maps" % [checks, failures, codes.size()])
	quit(0 if failures == 0 else 1)
