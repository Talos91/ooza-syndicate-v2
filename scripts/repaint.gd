class_name Repaint
## REPAINT TEST (2026-12-24, debug only: nothing changes without --repaint). The vats, the guns and the units with paint that carries its own light:
## the same models, the machines on a new one-picture layout (assets/repaint/, made by tools/repaint/). *_paint_a.png = the artist's (Astra); --rp-standin shows my stand-in.
##   --repaint            both    --repaint=vat | --repaint=unit   one of them
##   --rp-vat= --rp-unit=  brightness of the paint    --rp-hi= --rp-edge=  the unit's highlight and dark edge    --rp-rim= --rp-shine=  light edge and reflection on dome and pipes

const DIR := "res://assets/repaint/"
# ONE BODY COLOUR PER PLAYER: VEX's paint is the reference (the locked style); the others' goo follows its hue and brightness.
# The number lifts the darker paints to VEX's median brightness (a power on the goo's value; 1 = as painted).
const LIKE_VEX := {"null": 0.67, "bloom": 0.65, "ember": 1.0, "solar": 1.0}
static var which := _read()
static var _mat := {}
static var _cam: Camera3D
# LIGHTER MACHINES (Daniele 2026-12-25 "a bit too dark ... Yes, try both"): --machines-light=1 (a bit) / =2 (clearly), off by default. Material only.
static var light := clampi(int(PaintedTrial.knob("--machines-light=", 0.0)), 0, 2)
const LIGHT := [0.0, 0.16, 0.3]
const LIGHT_RIM := [0.0, 0.08, 0.15]
# COPPER MACHINES (Daniele 2026-12-25 "i want it in the next staging build aswell all of them"): Astra's copper paint is the new look's; --grey-machines = the grey one.
static var copper := not ("--grey-machines" in OS.get_cmdline_user_args())
# CALMER COPPER (Daniele 2026-12-26, on his phone: "too copper", "too much in your face"): C is the default = B 20 % lighter ("20% lighter in general", the same day; tools/family/lighter_old.py); --copper=A calmer, same places / =B calmer and fewer parts / =0 as painted by Astra (0.32.1).
static var tone := _tone()
const TONES := {"0": "c", "A": "ca", "B": "cb", "C": "cd"}
const TONE := "C"
const COPPER_GAIN := 1.0             # the one correction for the game's light, all machines alike (--mc-gain= to try others)
static var _hand := "" if "--rp-standin" in OS.get_cmdline_user_args() else "_a"


static func _read() -> String:
	if ArenaA.all():                                          # --new-look
		return "vat,unit"
	for a in OS.get_cmdline_user_args():
		if a == "--repaint":
			return "vat,unit"
		if a.begins_with("--repaint="):
			return a.substr(10)
	return ""


static func _tone() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--copper=") and TONES.has(a.substr(9)):
			return TONES[a.substr(9)]
	return TONES[TONE]


static func machine(dir: String, name: String, m: ShaderMaterial) -> Texture2D:
	## A machine's paint: Astra's copper (*_paint_c / _ca / _cb.png, see TONE) unless --grey-machines; the grey one where no copper sheet exists yet.
	var p := dir + name + "_paint_%s.png" % tone
	if _hand == "" or not copper or not ResourceLoader.exists(p):
		return _paint(name) if dir == DIR else load(dir + name + "_paint_a.png")
	m.set_shader_parameter("gain", COPPER_GAIN if PaintedTrial.knob("--mc-gain=", 0.0) <= 0.0 else PaintedTrial.knob("--mc-gain=", 1.0))
	return load(p)


static func _paint(k: String) -> Texture2D:
	var p := DIR + k + "_paint%s.png"
	return load(p % _hand) if ResourceLoader.exists(p % _hand) else load(p % "")


static func vat(piece: String) -> String:
	## The repainted copy of a kit3 structure ("" = the normal one).
	return DIR + piece + ".glb" if "vat" in which and ResourceLoader.exists(DIR + piece + ".glb") else ""


static func lighten(m: ShaderMaterial, k := 1.0) -> void:
	if light > 0:
		m.set_shader_parameter("light", PaintedTrial.knob("--ml-lift=", LIGHT[light]) * k)
		m.set_shader_parameter("rim", float(m.get_shader_parameter("rim")) + LIGHT_RIM[light])


static func apply(art: Node, piece: String) -> void:
	if not _mat.has(piece):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/repaint.gdshader")
		m.set_shader_parameter("gain", PaintedTrial.knob("--rp-vat=", 1.0))
		m.set_shader_parameter("paint", machine(DIR, piece, m))
		if _hand != "":                                          # the stand-in's alpha says nothing
			m.set_shader_parameter("rim", PaintedTrial.knob("--rp-rim=", 0.75))
			m.set_shader_parameter("shine", PaintedTrial.knob("--rp-shine=", 0.45))
		ArenaA.tone(m)
		if _hand != "":
			lighten(m)
		_mat[piece] = m
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s)
			if m and m.resource_name.begins_with("RP_BODY"):
				(mi as MeshInstance3D).set_surface_override_material(s, _mat[piece])
			elif m and m.resource_name.begins_with("VAT_Glass") and PaintedTrial.knob("--rp-glass=", 1.0) > 0.0:
				(mi as MeshInstance3D).set_surface_override_material(s, _smoke())


static func unit_on(faction: String) -> bool:
	return "unit" in which and (ResourceLoader.exists(DIR + faction + "_paint.png") or (_hand != "" and ResourceLoader.exists(DIR + faction + "_paint_a.png")))


static func unit_material(faction: String) -> ShaderMaterial:
	## UnitView.style then sets the player's hue on it, as on Mats.creature.
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/repaint_unit.gdshader")
	m.set_shader_parameter("paint", _paint(faction))
	m.set_shader_parameter("tint_glow", 1.0)
	if _hand != "" and LIKE_VEX.has(faction) and PaintedTrial.knob("--rp-likevex=", 1.0) > 0.0:
		m.set_shader_parameter("like_vex", 1.0)
		m.set_shader_parameter("own_hue", Mats.V4_BODY_HUE[faction])
		m.set_shader_parameter("lift", LIKE_VEX[faction])
	m.set_shader_parameter("gain", PaintedTrial.knob("--rp-unit=", 1.15))
	m.set_shader_parameter("highlight", PaintedTrial.knob("--rp-hi=", 0.75))
	m.set_shader_parameter("edge", PaintedTrial.knob("--rp-edge=", 0.6))
	var leg: Array = Mats.V4_LEGS.get(faction, [0.0, 0.3, 0.45])
	m.set_shader_parameter("leg_amp", leg[0])
	m.set_shader_parameter("leg_r", Vector2(leg[1], leg[2]))
	ArenaA.tone(m)
	return m


# every machine on one map (Y-06), for pictures: node -> [structure, tier, owner]
const STAGE := {6: ["vat", 1, "A"], 3: ["vat", 2, "A"], 8: ["vat", 3, "A"], 0: ["machinegoon", 1, "A"], 5: ["vat", 4, "A"], 1: ["machinegoon", 2, "B"],
		4: ["machinegoon", 3, "A"], 7: ["vat", 1, "B"], 9: ["vat", 3, "B"], 2: ["laser", 1, "A"], 10: ["forge", 1, "A"]}
const T4_STAGE := {8: [1, "A"], 3: [4, "A"], 6: [2, "A"], 9: [1, ""], 5: [4, ""], 1: [2, ""], 7: [1, "B"], 4: [4, "B"], 2: [2, "B"]}
const TIERS := {8: [1, "A"], 6: [2, "A"], 5: [3, "A"], 9: [4, "A"], 1: [1, "B"], 3: [2, "B"], 4: [3, "B"], 0: [4, "B"]}   # Y-07: vats T1-T4 in both players' colours
static var aim := deg_to_rad(PaintedTrial.knob("--rp-aim=", 0.0)) if PaintedTrial.knob("--rp-aim=", -999.0) > -999.0 else INF
static var aim_step := deg_to_rad(PaintedTrial.knob("--rp-aimstep=", 0.0))


static var staged := false


static func stage(sim: Sim) -> void:
	## Debug picture (--rp-stage: owned, --rp-stage=n: nobody's): one of every machine. --rp-aim=<deg> holds the guns, --rp-aimstep=<deg> adds that much per node.
	var a := OS.get_cmdline_user_args()
	var tiers: Dictionary = TIERS if "--rp-stage=tiers" in a else T4_STAGE
	if "--rp-stage=t4" in a or "--rp-stage=tiers" in a:                                         # COPPER T4: yours left, nobody's middle, the rival's right, T1 / T2 / T4 in each
		staged = true
		for id in tiers:
			var x: Dictionary = sim.nodes[id]
			x["structure"] = "vat"
			x["tier"] = tiers[id][0]
			x["owner"] = tiers[id][1]
			x["units"] = PaintedTrial.knob("--rp-units=", 60.0)
		return
	if not ("--rp-stage" in a or "--rp-stage=n" in a):
		return
	staged = true
	for id in STAGE:
		if id >= sim.nodes.size():
			continue
		var n: Dictionary = sim.nodes[id]
		n["structure"] = STAGE[id][0]
		n["tier"] = STAGE[id][1]
		n["owner"] = "" if "--rp-stage=n" in a and not id in [6, 7] else STAGE[id][2]
		n["units"] = PaintedTrial.knob("--rp-units=", 18.0)


static func _smoke() -> ShaderMaterial:
	## Smoky glass of the locked picture: dark body, two light streaks and a lit rim. The goo behind it stays the game's.
	if not _mat.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/repaint_glass.gdshader")
		m.set_shader_parameter("body", PaintedTrial.knob("--rp-smoke=", 0.12))
		m.set_shader_parameter("edge", PaintedTrial.knob("--gl-edge=", 0.55))
		m.set_shader_parameter("glint", PaintedTrial.knob("--gl-glint=", 0.42))
		m.render_priority = 1                                    # over the goo (same mesh, same depth: the order was left to chance)
		ArenaA.tone(m)
		_mat["glass"] = m
	return _mat["glass"]


static func goo(vat_node: Node, mat: ShaderMaterial) -> void:
	## Scenery's liquid in a repainted tank: calm, thick goo (vat_liquid flickers under the smoky glass). --rp-goo=0 = the game's.
	if which == "" or PaintedTrial.knob("--rp-goo=", 1.0) <= 0.0:
		return
	for mi in vat_node.find_children("*", "MeshInstance3D", true, false):
		for s in range((mi as MeshInstance3D).get_surface_override_material_count()):
			var m := (mi as MeshInstance3D).get_surface_override_material(s) as ShaderMaterial
			if m and m.shader.resource_path.ends_with("repaint.gdshader"):
				mat.shader = load("res://shaders/repaint_vat_liquid.gdshader")
				ArenaA.tone(mat)
				if m == LowStructures._mat.get("VatT4"):
					mat.set_shader_parameter("ball", Vector3(1.86, 2.70, 6.06))
				return


static func parade(view: UnitView) -> void:
	## Debug picture (--rp-parade=<metres between bodies>): all five units, own colour and one other, walking towards the camera (front row), across and away.
	var gap := PaintedTrial.knob("--rp-parade=", 0.0)
	if gap <= 0.0:
		return
	if not is_instance_valid(_cam):                         # RenderScale moves the 3D scene to its own viewport: ask once, keep it
		_cam = view.get_viewport().get_camera_3d()
	if _cam == null:
		return
	var cam := _cam
	var right := cam.global_basis.x
	var near := (cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var mid := cam.global_position - cam.global_basis.z * cam.global_position.y * PaintedTrial.knob("--rp-parade-at=", 0.8) \
			+ right * PaintedTrial.knob("--rp-parade-x=", 0.0) + near * PaintedTrial.knob("--rp-parade-z=", 0.0)
	if PaintedTrial.knob("--rp-parade-colours=", 0.0) > 0.0:   # every player colour: two blocks of four rows, each row the five units of one player
		for i in range(8):
			var key: String = ["cyan", "blue", "purple", "rose", "green", "gold", "orange", "red"][i]
			Rules.seat_colors[key] = Rules.HUES[key]
			for u in range(5):
				view.add_unit(["vex", "null", "bloom", "ember", "solar"][u], key, mid + right * gap * (u - 5.0 + (i / 4) * 6.0) + near * gap * 1.3 * ((i % 4) - 1.5), Rules.heading(near))
		return
	var cast := [["vex", "A", "D"], ["null", "F", "green"], ["bloom", "green", "C"], ["ember", "orange", "A"], ["solar", "E", "F"]]
	for k in ["green", "orange"]:                           # a match recolours seats: these two stay what they say
		Rules.seat_colors[k] = Rules.HUES[k]
	for i in range(5):
		for c in range(2):
			for r in range(3):
				var way: Vector3 = [near, right, -near][r]
				view.add_unit(cast[i][0], cast[i][1 + c], mid + right * gap * (i * 2 + c - 4.5) + near * gap * 1.25 * (1 - r), Rules.heading(way))
