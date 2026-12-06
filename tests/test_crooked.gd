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
