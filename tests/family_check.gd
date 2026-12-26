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
			if mat and mat.shader and mat.shader.resource_path.ends_with("family_vat_liquid.gdshader"):
				out.append(mat.get_shader_parameter("liquid_color"))
	return out


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


func _run() -> void:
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
		_ok("vat T%d model" % t, Family.machine(m.vis[id]["vat_node"]) == "Vat_T%d" % t, Family.machine(m.vis[id]["vat_node"]))
		_ok("  tanks %d" % [2, 3, 4, 5][t - 1], Family.mouths(m.vis[id]["vat_node"]) == [2, 3, 4, 5][t - 1])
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
			_ok("%s of %s" % [k[1], o], Family.machine(v) == k[1] and _bare(relays[0]) == "", Family.machine(v) + _bare(relays[0]))
			_ok("  goo is the owner's", not _goo(relays[0]).is_empty() and _goo(relays[0]).all(func(c): return _near(c, GooTone.liquid(o, Rules.seat_color(o)))), _goo(relays[0]))
		if k[0] == "laser":
			var e: Vector3 = m.combat._emitter(m.sim.nodes[relays[0]]) - (m.sim.nodes[relays[0]]["pos"] as Vector3)
			_ok("laser emitter in the crystal", e.y > 5.8 and e.y < 7.6, e)
	var vn: Node3D = m.vis[plain[0]]["vat_node"]
	var body := Slots3.art(vn).find_child("body", true, false) as MeshInstance3D
	var shut := body.get_active_material(0)
	Family.open_iris(vn, 2, 0.6)
	var mat := body.get_active_material(0) as ShaderMaterial
	_ok("iris opens on its own material", mat != shut and absf((mat.get_shader_parameter("open") as PackedFloat32Array)[2] - 0.6) < 0.01)
	var mo := Family.mouth(vn, 2)
	_ok("mouth stands on the machine", Vector2(mo.x - vn.global_position.x, mo.z - vn.global_position.z).length() < 5.0 and mo.w > 0.9, mo)
	Family.open_iris(vn, 2, 0.0)
	_ok("closed: the shared material again", body.get_active_material(0) == shut)
	Family.switch_to(false, m)
	await _frames(90)
	_ok("switch to the old machines", Family.machine(m.vis[plain[0]]["vat_node"]) == "" and _goo(plain[0]).is_empty())
	Family.switch_to(true, m)
	await _frames(90)
	_ok("and back", Family.machine(m.vis[plain[0]]["vat_node"]) == "Vat_T4" and not _goo(plain[0]).is_empty())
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
