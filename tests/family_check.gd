extends SceneTree
## THE MACHINE FAMILY in a running match (headless): model per structure and tier, its material slots, goo and capture colours, tank levels,
## number screen, laser emitter, irises, the old / new switch.   --script res://tests/family_check.gd -- --pt-height=390 [--family-rockets]
var bad := 0
var m: Node


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _ok(what: String, good: bool, more = "") -> void:
	print("ok   " if good else "FAIL ", what, "  ", more)
	bad += 0 if good else 1


func _make(id: int, kind: String, tier: int, owner: String, units := 60.0) -> void:
	var n: Dictionary = m.sim.nodes[id]
	n["structure"] = kind
	n["tier"] = tier
	n["owner"] = owner
	n["units"] = units
	MapBuilder.apply_owner(m.vis[id]["parts"], owner)        # what main does when a platform is captured


func _goo(id: int) -> Array:
	## [every goo colour on the machine]
	var out := []
	for mi in (m.vis[id]["vat_node"] as Node).find_children("*", "MeshInstance3D", true, false):
		for s in range((mi as MeshInstance3D).mesh.get_surface_count()):
			var mat := (mi as MeshInstance3D).get_active_material(s) as ShaderMaterial
			if mat and mat.shader and mat.shader.resource_path.get_file() in ["family_vat_liquid.gdshader", "dynamo_goo.gdshader"]:
				out.append(mat.get_shader_parameter("liquid_color"))
	return out


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


const CIRCLE := 4.37       # the platform's inner circle (assets/arena_a/platform.glb: the inner edge of the dark groove)
const PORTAL := Vector2(3.44, 0.74)   # a floor portal's middle (+-x, +-z) and its radius
const SCREEN := Vector3(0, 2.023, 3.663)   # the screen's middle on every machine (tools/family/resize.py SCREEN)
const LOW := 0.65          # bases, feet and plates end under this; the leaning screen starts at 0.69 m and may reach out over the circle


func _stands(machine: String) -> Array:
	## The master layout (Daniele 2026-12-26): a structure's bases stay inside the inner circle and off the four floor portals. -> [farthest reach, nearest edge to a portal's middle, the screen's middle]
	var far := 0.0
	var near := 99.0
	var root3 := (load(Family.file(machine)) as PackedScene).instantiate() as Node3D
	for mi in root3.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var up: Node = mi
		while up is Node3D:
			x = (up as Node3D).transform * x
			up = up.get_parent()
		var f := (mi as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			var t := [x * f[i], x * f[i + 1], x * f[i + 2]]
			if minf(t[0].y, minf(t[1].y, t[2].y)) > LOW:
				continue
			var q := []
			for k in range(3):
				var a: Vector3 = t[k]
				var b: Vector3 = t[(k + 1) % 3]
				if a.y <= LOW:
					q.append(Vector2(a.x, a.z))
				if (a.y - LOW) * (b.y - LOW) < 0.0:          # an edge that goes on up: only as far as LOW
					var c := a.lerp(b, (LOW - a.y) / (b.y - a.y))
					q.append(Vector2(c.x, c.z))
			for k in range(q.size()):
				far = maxf(far, (q[k] as Vector2).length())
				for sx in [-1, 1]:
					for sz in [-1, 1]:
						var c := Vector2(sx, sz) * PORTAL.x
						near = minf(near, c.distance_to(Geometry2D.get_closest_point_to_segment(c, q[k], q[(k + 1) % q.size()])))
						if k > 1 and Geometry2D.point_is_inside_triangle(c, q[0], q[k - 1], q[k]):
							near = 0.0
	var at: Vector3 = (root3.find_child("screen_face", true, false) as Node3D).position
	root3.free()
	return [far, near, at]


func _run() -> void:
	for k in FamilyData.M.keys() + DynamoData.M.keys():
		var r := _stands(k)
		_ok("%s stands inside the inner circle, portals free" % k, r[0] <= CIRCLE and r[1] >= PORTAL.y, "reach %.2f of %.2f m, %.2f m from a portal's middle (radius %.2f)" % [r[0], CIRCLE, r[1], PORTAL.y])
		_ok("%s has its screen in the one place" % k, (r[2] as Vector3).distance_to(SCREEN) < 0.01, r[2])
	root.size = Vector2i(1688, 780)
	await _frames(3)
	seed(7)
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/Y-07-ferry.json"}
	change_scene_to_file("res://main.tscn")
	await _frames(120)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null:
			m.get(k).clear()
	var plain := []
	var relays := []
	for n in m.sim.nodes:
		(relays if str(n["relay"]) != "" else plain).append(n["id"])
	for t in range(1, 5):
		_make(plain[0], "vat", t, "A")
		await _frames(90)
		var id: int = plain[0]
		_ok("vat T%d model" % t, Family.machine(m.vis[id]["vat_node"]) == ("Dynamo_T%d" if Family.dynamo else "Vat_T%d") % t, Family.machine(m.vis[id]["vat_node"]))
		var tanks: int = ([1, 2, 3, 4] if Family.dynamo else [2, 3, 4, 5])[t - 1]
		_ok("  tanks %d" % tanks, Family.mouths(m.vis[id]["vat_node"]) == tanks)
		_ok("  goo is the owner's", not _goo(id).is_empty() and _goo(id).all(func(c): return _near(c, GooTone.liquid("A", Rules.seat_color("A")))), _goo(id))
		_ok("  no bare material", _bare(id) == "", _bare(id))
		_ok("  number screen found", not (m.vis[id]["vat_node"] as Node).find_children("*screen_face*", "", true, false).is_empty())
	for o in ["B", "", "A"]:
		_make(plain[0], "vat", 4, o)
		await _frames(90)
		var want: Color = GooTone.liquid(o, Rules.seat_color(o)) if o != "" else GooTone.NEUTRAL_LIQUID
		_ok("captured by '%s'" % o, _goo(plain[0]).all(func(c): return _near(c, want)), _goo(plain[0]))
	for k in [["laser", "Laser"], ["forge", "Juicer"]] + ([["machinegoon", "Rocket_T3"]] if Family.rockets() else []):
		for o in ["A", "B"]:
			_make(relays[0], k[0], 3, o)
			await _frames(90)
			var v: Node = m.vis[relays[0]]["vat_node"]
			_ok("%s of %s" % [k[1], o], Family.machine(v) == ("Dynamo_" if Family.dynamo else "") + ("Laser_Vat" if Family.dynamo and k[0] == "laser" else k[1]) and _bare(relays[0]) == "", Family.machine(v) + _bare(relays[0]))
			_ok("  goo is the owner's", not _goo(relays[0]).is_empty() and _goo(relays[0]).all(func(c): return _near(c, GooTone.liquid(o, Rules.seat_color(o)))), _goo(relays[0]))
		if k[0] == "laser":
			var e: Vector3 = m.combat._emitter(m.sim.nodes[relays[0]]) - (m.sim.nodes[relays[0]]["pos"] as Vector3)
			_ok("laser emitter in the crystal", e.y > 6.9 and e.y < 8.8, e)
	var vn: Node3D = m.vis[plain[0]]["vat_node"]
	var body := Slots3.art(vn).find_child("body", true, false) as MeshInstance3D
	var shut := body.get_active_material(0)
	Family.open_iris(vn, 2, 0.6)
	var mat := body.get_active_material(0) as ShaderMaterial
	_ok("iris opens on its own material", (mat != shut or Family.dynamo) and absf((mat.get_shader_parameter("open") as PackedFloat32Array)[2] - 0.6) < 0.01)
	var mo := Family.mouth(vn, 2)
	_ok("mouth stands on the machine", Vector2(mo.x - vn.global_position.x, mo.z - vn.global_position.z).length() < 5.0 and mo.w > 0.9, mo)
	Family.open_iris(vn, 2, 0.0)
	_ok("closed: the shared material again", body.get_active_material(0) == shut)
	Family.switch_to(false, m)
	await _frames(90)
	_ok("switch to the old machines", Family.machine(m.vis[plain[0]]["vat_node"]) == "" and _goo(plain[0]).is_empty())
	Family.switch_to(true, m)
	await _frames(90)
	_ok("and back", Family.machine(m.vis[plain[0]]["vat_node"]) == ("Dynamo_T4" if Family.dynamo else "Vat_T4") and not _goo(plain[0]).is_empty())
	print("FAMILY CHECK DONE, %d bad" % bad)
	quit(1 if bad else 0)


func _bare(id: int) -> String:
	## a surface that still wears the model file's own grey material
	for mi in (m.vis[id]["vat_node"] as Node).find_children("*", "MeshInstance3D", true, false):
		for s in range((mi as MeshInstance3D).mesh.get_surface_count()):
			var x := (mi as MeshInstance3D).get_active_material(s)
			if x == null or x is StandardMaterial3D and x.resource_name.contains("family"):
				return "%s/%d" % [mi.name, s]
	return ""
