class_name Family
## THE MACHINE FAMILY (Daniele 2026-12-26): Astra's nine machines, one look: vats T1-T4, rocket batteries T1-T3, laser, juicer. View only.
##   --machines=old = the machines of 0.33 (Repaint / LowStructures); switch_to() does the same while a match runs (lab).
## The game copies (assets/family/*.glb, one shared painted sheet) and scripts/family_data.gd are written by tools/family/all.sh.
##  - every tank's iris is part of the body mesh: open_iris(vat_node, tank, 0..1) turns and shrinks its six blades in the shader
##  - mouth(vat_node, tank) = where a unit goes in: the middle of the opening, in the world, and its inner width
##  - the rockets come in place of the Googatling only while Rules.GAT_ROCKETS is on; until then the Googatling keeps its own model

const DIR := "res://assets/family/"
const PIECE := {"VatT1": "Vat_T1", "VatT2": "Vat_T2", "VatT3": "Vat_T3", "VatT4": "Vat_T4", "Laser": "Laser", "Juicer": "Juicer",
		"GooGatling_T1": "Rocket_T1", "GooGatling_T2": "Rocket_T2", "GooGatling_T3": "Rocket_T3",
		"GooGatling_T4": "Rocket_T3x6",                    # six barrels, a turned T4 vat only (Dynamo only; no file = the T3)
		"Launcher_T1": "Cannon_T1", "Launcher_T2": "Cannon_T2", "Launcher_T3": "Cannon_T3"}                    # the goo cannon: Dynamo only
const FILE := {"Vat_T2": "Vat_T2_v2", "Vat_T3": "Vat_T3_v2"}     # a changed machine stands in a new file, the old one stays (tools/family/build.py FILE); v2 = every tank is T1's, T3's close round the silo (Daniele 2026-12-28)
static var on := ArenaA.all() and not "--machines=old" in OS.get_cmdline_user_args() and not "--grey-machines" in OS.get_cmdline_user_args()
static var dynamo := not "--vats=today" in OS.get_cmdline_user_args()     # DYNAMO TRIAL (branch vats-dynamo, Daniele 2026-12-28 "Yes, Dynamo", then "now do all structures in the same style"): all nine; tools/dynamo writes the models
const FAN_Y := -0.34                       # the blades' middle in the rotor's own height (tools/dynamo/shape.py FY)
const GAUGED := ["Dynamo_T1", "Dynamo_T2", "Dynamo_T3", "Dynamo_T4"]                    # those with a dial
static var six := "--launcher=6" in OS.get_cmdline_user_args()              # the big launcher with six barrels, a try (view only: it still fires four, Rules.GAT_ROCKET_COUNT)
static var four := "--laser=4" in OS.get_cmdline_user_args()               # the laser between four tanks instead of in one wide vat (Daniele's drawing, 2026-12-28)
static var engine_b := "--juicer=B" in OS.get_cmdline_user_args()          # the juicer's jet engine with nine broad blades instead of sixteen slim ones, a try (Daniele 2026-12-28)
static var _mat := {}


static func name_of(piece: String) -> String:
	## The family's machine for a kit3 piece ("" = not one of them, or switched off).
	if not on or not PIECE.has(piece):
		return ""
	if piece.begins_with("GooGatling") and not rockets() or piece.begins_with("Launcher_") and not dynamo:
		return ""
	return PIECE[piece] if not dynamo else "Dynamo_" + (PIECE[piece] as String).trim_prefix("Vat_") + ("x6" if six and piece == "GooGatling_T3" else "_Vat" if piece == "Laser" and not four else "_B" if piece == "Juicer" and engine_b else "")


static func rockets() -> bool:
	## The rocket battery's rule (its own branch: looked up, not named, so this file also stands without it).
	return (Rules as Script).get("GAT_ROCKETS") == true or "--family-rockets" in OS.get_cmdline_user_args()


static func piece(kit3: String) -> String:
	var n := name_of(kit3)
	return file(n) if n != "" and ResourceLoader.exists(file(n)) else ""


static func data(n: String) -> Dictionary:
	return DynamoData.M[n] if DynamoData.M.has(n) else FamilyData.M[n]


static func file(machine_name: String) -> String:
	if is_dynamo(machine_name):
		return "res://assets/dynamo/" + machine_name + ".glb"
	return DIR + str(FILE.get(machine_name, machine_name)) + ".glb"


static func missile() -> String:
	## The family's rocket for GatRockets ("" = its own).
	return DIR + "Rocket_missile.glb" if on and ResourceLoader.exists(DIR + "Rocket_missile.glb") else ""


static func _body(name: String) -> ShaderMaterial:
	if not _mat.has(name):
		var m := ShaderMaterial.new()
		var dyn := is_dynamo(name)
		m.shader = load("res://shaders/dynamo_body.gdshader" if dyn else "res://shaders/family_body.gdshader")
		m.set_shader_parameter("paint", load("res://assets/dynamo/dynamo_paint.png" if dyn else DIR + "family_paint.png"))
		if dyn:
			m.set_shader_parameter("wing", Vector3(DynamoData.WING[0], DynamoData.WING[1], deg_to_rad(DynamoData.WING[2])))
			m.set_shader_parameter("dial", DynamoData.DIAL)
		m.set_shader_parameter("gain", PaintedTrial.knob("--fam-gain=", 1.0))
		m.set_shader_parameter("angle", FamilyData.IRIS_ANGLE)
		m.set_shader_parameter("shrink", FamilyData.IRIS_SHRINK)
		m.set_shader_parameter("hinge", PackedVector3Array(FamilyData.HINGE))
		var mo := []
		for i in range(5):
			var l: Array = data(name)["mouths"]
			mo.append(Vector4(l[i][0], l[i][1], l[i][2], l[i][3]) if i < l.size() else Vector4(0, 0, 0, 1))
		m.set_shader_parameter("mouths", mo)
		var bowl = data(name)["bowl"]
		m.set_shader_parameter("rings", mo if bowl == null else [Vector4(bowl[0], float(bowl[1]) + 0.32 if dyn else float(bowl[4]), bowl[2], bowl[3])])
		m.set_shader_parameter("shine", 1.0)
		var shut := clampf(PaintedTrial.knob("--iris=", 0.0), 0.0, 1.0)      # pictures: every iris at this share
		m.set_shader_parameter("open", PackedFloat32Array([shut, shut, shut, shut, shut]))
		ArenaA.tone(m)
		_mat[name] = m
	return _mat[name]


static func glass() -> ShaderMaterial:
	if not _mat.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/family_glass.gdshader")
		m.render_priority = 1                                    # over the goo
		ArenaA.tone(m)
		_mat["glass"] = m
	return _mat["glass"]


static func goo(seat: String, piece: Node = null) -> ShaderMaterial:
	## The full goo of a rocket battery, laser or juicer in its owner's colour (a vat's goo is Scenery's: it rises and falls).
	var c: Color = GooTone.liquid(seat, Rules.seat_color(seat)) if seat != "" else GooTone.NEUTRAL_LIQUID
	var n := machine_of(piece)
	var k := "goo_" + c.to_html() + ("_" + n if is_dynamo(n) else "")
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		_goo_shader(m, n)
		m.set_shader_parameter("liquid_color", c)
		ArenaA.tone(m)
		_mat[k] = m
	return _mat[k]


static func apply(art: Node, kit3: String) -> void:
	var name := name_of(kit3)
	art.set_meta("family", name)
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s)
			if m and m.resource_name.begins_with("RP_BODY_family"):
				(mi as MeshInstance3D).set_surface_override_material(s, _body(name) if not (mi.name == &"rotor" and is_dynamo(name)) else _fan())
			elif m and m.resource_name.begins_with("FAN_Blur"):
				var b := ShaderMaterial.new()
				b.shader = load("res://shaders/dynamo_fan_blur.gdshader")
				ArenaA.tone(b)
				(mi as MeshInstance3D).set_surface_override_material(s, b)
				(mi as MeshInstance3D).visible = false
			elif m and m.resource_name.begins_with("VAT_Glass"):
				(mi as MeshInstance3D).set_surface_override_material(s, glass())


static func _fan() -> ShaderMaterial:
	## The jet engine's blades: each juicer its own material, lit live while they turn.
	var m: ShaderMaterial = _body("Dynamo_Juicer").duplicate()
	m.set_shader_parameter("turning", 1.0)
	m.set_shader_parameter("low_edge", FAN_Y)
	m.set_shader_parameter("rings", [Vector4(0, -99, 0, 1)])
	m.set_shader_parameter("shine", 0.3)
	return m


static func fan_state(rotor: Node3D, blur: MeshInstance3D, seat: String, speed: float) -> void:
	## The goo's light on the blades and, at speed (0..1), the soft disc over them (LowStructures.step, once a frame).
	var c := Color(0, 0, 0, 0)
	if seat != "":
		c = GooTone.liquid(seat, Rules.seat_color(seat))
	var m := (rotor as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	if m and (not rotor.has_meta("glow") or rotor.get_meta("glow") != c):
		rotor.set_meta("glow", c)
		m.set_shader_parameter("glow", c)
	if blur:
		blur.visible = speed > 0.02
		if blur.visible:
			var b := blur.get_surface_override_material(0) as ShaderMaterial
			b.set_shader_parameter("speed", speed)
			b.set_shader_parameter("glow", c)


static func is_dynamo(n: String) -> bool:
	return n.begins_with("Dynamo_")


static func crystal(vat_node: Node) -> Node3D:
	## The Dynamo laser's `emitter` node, the middle of its crystal (null on every other machine).
	if vat_node == null or not is_instance_valid(vat_node) or not machine(vat_node).begins_with("Dynamo_Laser"):
		return null
	if not vat_node.has_meta("crystal") or not is_instance_valid(vat_node.get_meta("crystal")):
		vat_node.set_meta("crystal", Slots3._find(Slots3.art(vat_node), "emitter"))
	return vat_node.get_meta("crystal")


static func is_juicer(vat_node: Node) -> bool:
	return machine(vat_node).trim_suffix("_B").ends_with("Juicer")


static func machine_of(piece: Node) -> String:
	## The machine a mesh belongs to: the mark apply() left on the model above it ("" = another model).
	while piece != null:
		if piece.has_meta("family"):
			return str(piece.get_meta("family"))
		piece = piece.get_parent()
	return ""


static func _goo_shader(m: ShaderMaterial, n: String) -> void:
	m.shader = load("res://shaders/dynamo_goo.gdshader" if is_dynamo(n) else "res://shaders/family_vat_liquid.gdshader")
	if is_dynamo(n):
		m.set_shader_parameter("wide", float(data(n)["tanks"][0][2]))
		if n == "Dynamo_Laser_Vat":
			m.set_shader_parameter("foot", 1.40 / float(data(n)["tanks"][0][2]))      # (machines.py: its mast)


static func laser(vat_node: Node, n: Dictionary, dt: float) -> void:
	## The laser in its wide vat shows its real charge (looks only: it reads the match's recharge and burst times, which online guests get too).
	## Recharging = the light climbs its coils, ready = all of them and the crystal glow, firing = the crystal burns, the coils go dark and the goo drops, to rise again with the charge.
	if machine(vat_node) != "Dynamo_Laser_Vat" or str(n.get("structure", "")) != "laser":
		return
	var art := Slots3.art(vat_node)
	var mi: MeshInstance3D = art.get_meta("pool") if art.has_meta("pool") else null
	if mi == null:
		mi = art.find_child("vat_goo", true, false) as MeshInstance3D
		if mi == null:
			return
		art.set_meta("pool", mi)
	var m := mi.get_surface_override_material(0) as ShaderMaterial
	if m == null:
		return
	var old: Variant = mi.get_meta("charge") if mi.has_meta("charge") else null
	var fresh := not m.has_meta("pool")
	if fresh:                                                    # (goo() is shared by all of one colour: every laser charges on its own)
		m = m.duplicate() as ShaderMaterial
		m.set_meta("pool", true)
		mi.set_surface_override_material(0, m)
	var fires: bool = float(n["cannon_burst"]) > 0.0
	var want := 0.0 if fires else clampf(1.0 - float(n["cannon_cd"]) / maxf(Rules.LASER_RECHARGE, 0.01), 0.0, 1.0)
	var s: Vector3 = old if old != null else Vector3(want, 0.0, want)       # charge, flash, how full the pool is
	var now := Vector3(move_toward(s.x, want, dt * 5.0), 0.0, move_toward(s.z, want, dt * (0.7 if fires else 5.0)))
	if fires:
		now.y = 1.0 if s.y <= 0.0 else move_toward(s.y, 0.45, dt * 1.6)
	else:
		now.y = move_toward(s.y, 0.0, dt * 4.0)
	if old != null and not fresh and now.is_equal_approx(s):
		return                                                       # ready and at rest: nothing to send
	mi.set_meta("charge", now)
	m.set_shader_parameter("charge", now.x)
	m.set_shader_parameter("flash", now.y)
	m.set_shader_parameter("level", 1.0 - 0.20 * (1.0 - now.z))


static func machine(vat_node: Node) -> String:
	## "Vat_T3" ... for a machine of the family standing on a node ("" = another model).
	var art := Slots3.art(vat_node) if is_instance_valid(vat_node) else null
	return str(art.get_meta("family", "")) if art != null else ""


static func liquid(vat_node: Node, mat: ShaderMaterial) -> void:
	## Scenery's liquid in a tank of the family.
	if machine(vat_node) != "":
		_goo_shader(mat, machine(vat_node))
		ArenaA.tone(mat)


static func tanks(mesh: Mesh) -> Array:
	## Scenery.tank_info for a goo mesh of the family ([] = another model): measured by build.py, small to tall.
	for s in range(mesh.get_surface_count()):
		var m := mesh.surface_get_material(s)
		if m and m.resource_name.contains("VAT_Goo_family"):
			var top: float = mesh.get_aabb().end.y
			var n := mesh.get_aabb()
			for name in FamilyData.M.keys() + DynamoData.M.keys():
				var l: Array = data(name)["tanks"]
				var hi := l.map(func(t): return float(t[4])).max() as float
				var left := l.map(func(t): return float(t[0]) - float(t[2])).min() as float
				var back := l.map(func(t): return float(t[1]) - float(t[2])).min() as float      # T1, T2 and T3 have the same tanks: only this tells them apart
				if ((name as String).begins_with("Vat") or (name as String).begins_with("Dynamo_T")) and absf(hi - top) < 0.02 and absf(left - n.position.x) < 0.06 and absf(back - n.position.z) < 0.12:
					return l.map(func(t): return {"c": Vector3(t[0], 0.0, t[1]), "r": float(t[2]), "y0": float(t[3]), "y1": float(t[4])})
	return []


# ------------------------------------------------------------------ the openings
static func mouths(vat_node: Node) -> int:
	var n := machine(vat_node)
	return (data(n)["mouths"] as Array).size() if n != "" else 0


static func mouth(vat_node: Node3D, tank: int) -> Vector4:
	## xyz = the middle of tank `tank`'s opening in the world (0 = front left first), w = its inner width.
	var m: Array = data(machine(vat_node))["mouths"][tank]
	var p := Slots3.art(vat_node).global_transform * Vector3(m[0], m[1], m[2])
	return Vector4(p.x, p.y, p.z, m[3])


static func open_iris(vat_node: Node, tank: int, share: float) -> void:
	## 0 = closed, 1 = open. A machine with every iris closed goes back to the shared material.
	var n := machine(vat_node)
	if n == "" or tank < 0 or tank >= (data(n)["mouths"] as Array).size():
		return
	var art := Slots3.art(vat_node)
	var mi := art.find_child("body", true, false) as MeshInstance3D
	var own: ShaderMaterial = art.get_meta("iris_mat") if art.has_meta("iris_mat") else null
	var now: PackedFloat32Array = art.get_meta("iris_open", PackedFloat32Array([0, 0, 0, 0, 0]))
	if absf(now[tank] - share) < 0.001:
		return
	now[tank] = clampf(share, 0.0, 1.0)
	art.set_meta("iris_open", now)
	if own == null:
		own = _own(art, n)
	own.set_shader_parameter("open", now)
	var shut := now[0] + now[1] + now[2] + now[3] + now[4] < 0.001
	var want: ShaderMaterial = _body(n) if shut and not n in GAUGED else own
	if mi.get_surface_override_material(0) != want:
		mi.set_surface_override_material(0, want)


static func _own(art: Node, n: String) -> ShaderMaterial:
	var own: ShaderMaterial = _body(n).duplicate()
	art.set_meta("iris_mat", own)
	return own


static func gauge(vat_node: Node, fill: float) -> void:
	## The Dynamo vats' needle: how full the vat is, 0..1 (view only; Scenery calls it when the goo moves).
	var n := machine(vat_node)
	if not n in GAUGED:
		return
	var art := Slots3.art(vat_node)
	var own: ShaderMaterial = art.get_meta("iris_mat") if art.has_meta("iris_mat") else _own(art, n)
	own.set_shader_parameter("fill", fill)
	var mi := art.find_child("body", true, false) as MeshInstance3D
	if mi.get_surface_override_material(0) != own:
		mi.set_surface_override_material(0, own)


# ------------------------------------------------------------------ the juicer's bowl
static func bowl() -> Array:
	## [x, y, z, inner diameter, rim height] of the family's juicer, or [] while the old one stands.
	return data("Dynamo_Juicer" if dynamo else "Juicer")["bowl"] if on else []


# ------------------------------------------------------------------ the switch while a match runs (lab)
# The machines of 0.33 stay out of the Web pack (export_presets.cfg): without their files the family is always on.
static var old_there := ResourceLoader.exists("res://assets/kit3/VatT1.glb")


static func _static_init() -> void:
	on = on or not old_there


static func switch_to(v: bool, main: Node) -> void:
	if v == on or not old_there:
		return
	on = v
	Slots3._kit3_points.clear()                                  # muzzles and emitters are measured on the machine
	for id in main.vis:                                          # main puts every machine up again on its next frame
		if not main.vis[id] is Dictionary:                          # (the bridges' list sits in the same table)
			continue
		var e: Dictionary = main.vis[id]
		if e.get("vat_node") != null and Slots3.slot_of(str(e.get("model_key", ""))).begins_with("structure_"):
			e["model_key"] = ""


# ------------------------------------------------------------------ pictures
static var _row: Node3D = null


static func row(view: Node3D) -> void:
	## Debug picture (--fam-row=<seat letter>, n = nobody's): all nine beside each other, one scale, screens on one line, on a dark sheet over the map.
	if _row != null:
		return
	var seat := "-"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fam-row="):
			seat = a.substr(10).to_upper()
	if seat == "-":
		return
	seat = "" if seat == "N" else seat
	var px := DisplayServer.window_get_size()
	var vp := SubViewport.new()                                       # a world of its own, with the match's light curve
	vp.own_world_3d = true
	vp.size = px
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var over := CanvasLayer.new()
	over.layer = 120
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(pic)
	view.get_tree().root.add_child(over)
	over.add_child(vp)
	pic.texture = vp.get_texture()
	var we := WorldEnvironment.new()
	var env := view.get_viewport().find_world_3d().environment
	we.environment = env.duplicate() if env else Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.02, 0.03, 0.04)
	we.environment.fog_enabled = false
	vp.add_child(we)
	_row = Node3D.new()
	vp.add_child(_row)
	var names := ["VatT1", "VatT2", "VatT3", "VatT4", "GooGatling_T1", "GooGatling_T2", "GooGatling_T3", "Laser", "Juicer"]
	var only := PaintedTrial.knob("--fam-only=", -1.0)               # one machine, large
	if only >= 0.0:
		names = [names[int(only)]]
	for i in range(names.size()):
		var art := Slots3.kit3_art(names[i])
		_row.add_child(art)
		art.position = Vector3((i - (names.size() - 1) * 0.5) * 9.6, 0, 0)
		MapBuilder.apply_owner([art], seat)
	var cam := Camera3D.new()                                         # flat, at the game's 45 degrees: nothing leans
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = names.size() * 9.6 + 1.0 if names.size() > 1 else 21.0
	_row.add_child(cam)
	cam.rotation_degrees.x = -45.0
	cam.position = Vector3(0, 41.5 if names.size() > 1 else 43.5, 40)
	cam.far = 200.0
	cam.make_current()
