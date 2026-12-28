extends SceneTree
## UNITS AND MACHINES (Daniele 2026-12-26: "units walk and jump through the tanks"): the real match scene, every drawn body near a machine.
##   godot --headless --fixed-fps 30 --path . -s res://tests/unit_clip.gd -- --no-telemetry --no-account [maps=Y-17] [kinds=vat3,laser1] [units=18,80]
## Per machine and way (in / out / past, front / back door), against the machine's OWN triangles (no numbers per machine):
##   clip = share of bodies with a piece of the machine inside them, or standing inside a tank (a body going down into its opening is not counted)
##   edge = share of bodies on the platform whose middle is beyond the rim lamp; pile = share with another body's middle nearer than PILE
## FAIL on any clip, edge or body on the deck in the circle, and if a machine or a relay type was not seen. `before` numbers: run it on an older commit.
const KINDS := ["vat1", "vat2", "vat3", "vat4", "machinegoon1", "machinegoon2", "machinegoon3", "laser1", "forge1"]
const BODY := 0.9                     # share of the drawn half width that counts (the feet and leaves outside it are soft)
const HIGH := 1.0                     # m: a body's height
const CELL := 0.4
const PILE := 0.5
const LIMIT := 0                      # bodies: none (tests/test_unit_doors.gd runs this count too)
var m: Node
var clouds := {}                     # machine -> {cell: [points]}
var sum := {}
var worst := {}
func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="): return a.substr(name.length() + 1)
	return def
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _plain(n: Dictionary) -> bool:
	return n["relay"] == "" and n["node_kind"] != "junction" and int(n["plaza"]) < 0
func _run() -> void:
	var bad := await _count(Array(_arg("kinds", ",".join(KINDS)).split(",")), Array(_arg("maps", "Y-17").split(",")))
	print("unit_clip: %d failure(s)" % bad)
	quit(mini(bad, 1))
func _count(kinds: Array, maps: Array) -> int:
	for code in maps:
		for kind in kinds:                            # a match each: none runs into its Last Stand
			for units in _arg("units", "18,80").split(","):   # a column by one opening, and by all of them
				await _play(code, kind, float(units))
	var bad := 0
	var keys := sum.keys()
	keys.sort()
	for k in keys:
		var s: Array = sum[k]
		var ok: bool = s[1] <= LIMIT and s[2] == 0 and s[4] == 0
		if not ok: bad += 1
		print("%s  %-28s bodies %6d  clip %d  edge %d  in circle %d  pile %5.1f %%   %s" % ["PASS" if ok else "FAIL", k, s[0], s[1], s[2], s[4], 100.0 * s[3] / s[0], worst.get(k, "")])
	for kind in kinds:                                # nothing seen = nothing proven
		if not keys.any(func(k): return k.begins_with(kind + " in ")) or not keys.any(func(k): return k.begins_with(kind + " out ")):
			bad += 1
			print("FAIL  %s: no bodies seen going in and coming out" % kind)
	return bad
func _play(code: String, kind: String, units: float) -> void:
	seed(7)
	var path := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"): path = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": _arg("faction", "vex"), "rival": "null", "mode": "1v1", "map": path}
	change_scene_to_file("res://main.tscn")
	await _frames(60)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	var foe: int = sim.homes["B"]
	for i in range(50):
		_hold(sim, foe, kind)
		await process_frame
	_lines(sim, kind)
	var routes := []
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			if not d.has(foe): routes.append(d)
	for w in range(int(_arg("waves", "3"))):          # one line out of each platform at a time
		var used := []
		var later := []
		var wave := []
		for r in routes:
			if r[0] in used:
				later.append(r)
				continue
			used.append(r[0])
			sim.nodes[r[0]]["units"] = units * Rules.SCALE
			var had: Array = sim.hordes.map(func(h): return h["id"])
			sim.send(r[0], r[1], 1.0)
			wave.append_array(sim.hordes.filter(func(h): return not h["id"] in had))
		routes = later
		for i in range(450 + int(units * 4.0)):
			await process_frame
			_hold(sim, foe, kind)
			if i % (3 if units < 50.0 else 7) == 0: _look(sim, kind)
			if not wave.any(func(h): return h in sim.hordes): break
func _lines(_sim: Sim, _kind: String) -> void:
	pass                                              # (test_unit_doors: the ways themselves, in this same scene)
func _hold(sim: Sim, foe: int, kind: String) -> void:
	for n in sim.nodes:
		if int(n["id"]) == foe: continue
		n["owner"] = "A"
		if _plain(n):
			n["structure"] = kind.substr(0, kind.length() - 1)
			n["tier"] = int(kind.right(1))
			Sim._sync_legacy(n)
func _cloud(n: Dictionary) -> Dictionary:
	## the machine's surface as points 0.1 m apart, from the node's place
	var vn: Node3D = m.vis[n["id"]]["vat_node"]
	var key := str(m.vis[n["id"]]["model_key"]) + Family.machine(vn)
	if clouds.has(key): return clouds[key]
	var out := {}
	var art: Node3D = Slots3.art(vn) if Slots3.art(vn) != null else vn
	var size := art.global_transform.basis.get_scale()
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree(): continue
		var x: Transform3D = (mi as MeshInstance3D).global_transform
		var f: PackedVector3Array = (mi as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := _rest(x * f[i], n, vn)
			var b := _rest(x * f[i + 1], n, vn)
			var c := _rest(x * f[i + 2], n, vn)
			var k := maxi(1, int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.12)))
			for u in range(k + 1):
				for v in range(k + 1 - u):
					var p := a + (b - a) * (float(u) / k) + (c - a) * (float(v) / k)
					if p.y < 0.12: continue           # (its floor plate)
					var q := Vector3i((p / CELL).floor())
					if not out.has(q): out[q] = {}
					out[q][Vector3i((p / 0.08).round())] = p
	for q in out: out[q] = PackedVector3Array(out[q].values())
	clouds[key] = out
	return out
func _rest(p: Vector3, n: Dictionary, vn: Node3D) -> Vector3:
	var par := vn.get_parent() as Node3D             # (a vat breathes: as at rest)
	return par.global_transform * Transform3D(Basis(vn.quaternion), vn.position) * (vn.global_transform.affine_inverse() * p) - (n["pos"] as Vector3)
func _look(sim: Sim, kind: String) -> void:
	var u = m.hordes.units
	var all := []
	for key in u._xf:
		var b = u._xf[key]
		var fac: String = str(key).get_slice("|", 0)
		for k in range(b.n):
			var t: Transform3D = b.xf[k]
			all.append([t.origin, t.basis.y.length() / maxf(u._scale.get(fac, 1.0), 0.001), Rules.look_size(fac)])
	for n in sim.nodes:
		if n["node_kind"] == "junction" or int(n["plaza"]) >= 0: continue
		var vn = m.vis[n["id"]]["vat_node"]
		if not is_instance_valid(vn) or not vn.visible: continue
		var o: Vector3 = n["pos"]
		var near := all.filter(func(a): return Vector2(a[0].x - o.x, a[0].z - o.z).length() < 8.5)
		if near.is_empty(): continue
		var cloud := _cloud(n)
		for a in near:
			var p: Vector3 = a[0] - o
			var r := Vector2(p.x, p.z).length()
			if r > 7.6 or a[1] < 0.75: continue
			var role := _role(sim, n, a[0])
			var key: String = (kind if _plain(n) else "relay " + str(n["structure"])) + " " + role
			var s: Array = sum.get_or_add(key, [0, 0, 0, 0, 0])
			s[0] += 1
			if _clips(cloud, p, 0.65 * float(a[2]) * BODY, str(vn and Family.machine(vn))):
				s[1] += 1
				worst[key] = "last clip at (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]
			if r + 0.65 * float(a[2]) * BODY > 7.6 and p.y < 0.6 and not _on_deck(sim, n, a[0]):
				s[2] += 1
				worst[key] = "last over the edge at (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]
			if r < 4.35 and p.y < 0.4 and a[1] > 0.95: s[4] += 1     # on the deck inside the machines' circle (the rule: only in the air)
			if near.any(func(b): return not is_same(a, b) and (b[0] as Vector3).distance_to(a[0]) < PILE): s[3] += 1
func _role(sim: Sim, n: Dictionary, p: Vector3) -> String:
	## of the nearest line
	var best := INF
	var res := "?"
	for h in sim.hordes:
		if not int(n["id"]) in Array(h["route"]).map(func(x): return int(x)): continue
		var head: float = h["s"]
		var tail := maxf(0.0, head - Sim.chain_length(h) - 2.0)
		var s := tail
		while s <= minf(head + 1.0, h["L"]):
			var d := (Sim.sample(h, s)[0] as Vector3).distance_to(p)
			if d < best:
				best = d
				var last: bool = int(h["route"][-1]) == int(n["id"])
				var first: bool = int(h["route"][0]) == int(n["id"])
				var door: Vector3 = h["pts"][-1] if last else h["pts"][0]
				res = "past" if not last and not first else ("in " if last else "out ") + ("front" if (door - (n["pos"] as Vector3)).dot(Rules.front_dir()) > 0.0 else "back")
			s += 1.0
	return res
func _on_deck(sim: Sim, n: Dictionary, p: Vector3) -> bool:
	for h in sim.hordes:
		for sp in h["spans"]:
			for s in [sp["s0"], sp["s1"]]:
				if (Sim.sample(h, float(s))[0] as Vector3).distance_to(p) < 3.2: return true
	return false
func _clips(cloud: Dictionary, p: Vector3, r: float, machine: String) -> bool:
	var tanks: Array = Family.data(machine)["tanks"] if FamilyData.M.has(machine) or DynamoData.M.has(machine) else []
	for t in tanks:
		var d := Vector2(p.x - t[0], p.z - t[1]).length()
		if d < float(t[2]) and p.y > 0.0 and p.y < float(t[4]) - 0.3: return true
		if d < float(t[2]) - 0.1 and p.y >= float(t[4]) - 0.3: return false    # over its opening, going down
	var bowl = Family.data(machine)["bowl"] if FamilyData.M.has(machine) or DynamoData.M.has(machine) else null
	if bowl != null and Vector2(p.x - bowl[0], p.z - bowl[2]).length() < float(bowl[3]) * 0.5 and p.y > float(bowl[1]) - 0.3: return false
	var lo := Vector3i(((p - Vector3(r, 0.0, r)) / CELL).floor())
	var hi := Vector3i(((p + Vector3(r, HIGH, r)) / CELL).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				for q in cloud.get(Vector3i(x, y, z), PackedVector3Array()):
					var e := Vector3((q.x - p.x) / r, (q.y - p.y - HIGH * 0.5) / (HIGH * 0.5), (q.z - p.z) / r)
					if e.length_squared() < 1.0: return true
	return false
