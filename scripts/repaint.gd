class_name Repaint
## REPAINT TEST (2026-12-24, debug only: nothing changes without --repaint). VatT1 and the VEX unit with paint that carries its own light:
## the same models, the vat on a new one-picture layout (assets/repaint/, made by tools/repaint/). *_paint_a.png = the artist's (Astra); --rp-standin shows my stand-in.
##   --repaint            both    --repaint=vat | --repaint=unit   one of them
##   --rp-vat= --rp-unit=  brightness of the paint    --rp-hi= --rp-edge=  the unit's highlight and dark edge    --rp-rim= --rp-shine=  light edge and reflection on dome and pipes

const DIR := "res://assets/repaint/"
static var which := _read()
static var _mat := {}
static var _hand := "" if "--rp-standin" in OS.get_cmdline_user_args() else "_a"


static func _read() -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--repaint":
			return "vat,unit"
		if a.begins_with("--repaint="):
			return a.substr(10)
	return ""


static func _paint(k: String) -> Texture2D:
	var p := DIR + k + "_paint%s.png"
	return load(p % _hand) if ResourceLoader.exists(p % _hand) else load(p % "")


static func vat(piece: String) -> String:
	## The repainted copy of a kit3 structure ("" = the normal one).
	return DIR + piece + ".glb" if "vat" in which and ResourceLoader.exists(DIR + piece + ".glb") else ""


static func apply(art: Node, piece: String) -> void:
	if not _mat.has(piece):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/repaint.gdshader")
		m.set_shader_parameter("paint", _paint(piece))
		m.set_shader_parameter("gain", PaintedTrial.knob("--rp-vat=", 1.0))
		if _hand != "":                                          # the stand-in's alpha says nothing
			m.set_shader_parameter("rim", PaintedTrial.knob("--rp-rim=", 0.75))
			m.set_shader_parameter("shine", PaintedTrial.knob("--rp-shine=", 0.45))
		ArenaA.tone(m)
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
	return "unit" in which and ResourceLoader.exists(DIR + faction + "_paint.png")


static func unit_material(faction: String) -> ShaderMaterial:
	## UnitView.style then sets the player's hue on it, as on Mats.creature.
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/repaint_unit.gdshader")
	m.set_shader_parameter("paint", _paint(faction))
	m.set_shader_parameter("tint_glow", 1.0)
	m.set_shader_parameter("gain", PaintedTrial.knob("--rp-unit=", 1.15))
	m.set_shader_parameter("highlight", PaintedTrial.knob("--rp-hi=", 0.75))
	m.set_shader_parameter("edge", PaintedTrial.knob("--rp-edge=", 0.6))
	var leg: Array = Mats.V4_LEGS.get(faction, [0.0, 0.3, 0.45])
	m.set_shader_parameter("leg_amp", leg[0])
	m.set_shader_parameter("leg_r", Vector2(leg[1], leg[2]))
	ArenaA.tone(m)
	return m


static func _smoke() -> ShaderMaterial:
	## Smoky glass of the locked picture: dark body, two light streaks and a lit rim. The goo behind it stays the game's.
	if not _mat.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/repaint_glass.gdshader")
		m.set_shader_parameter("body", PaintedTrial.knob("--rp-smoke=", 0.42))
		ArenaA.tone(m)
		_mat["glass"] = m
	return _mat["glass"]
