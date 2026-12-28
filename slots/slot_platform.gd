extends Node3D
## PLATFORM SLOT (Slots3, plan sec 2.5). Contract of the root: origin = deck centre, deck top y 0; set_seat(seat, faction);
## `conquest` 0..1 (0 neutral .. 1 fully the owner's). Today the art is the kit platform scaled Rules.R / Slots3.ART_R (no
## pier). Nothing is painted round an owned platform: the owner rim band (Look.rim) went in WP4b (Daniele 2026-11-27: "remove the
## painted halo around a conquered vat ... we'll introduce a less invasive effect more in theme"); `conquest` is the hook that
## effect / the conquest texture will read, set here, read by nothing yet.
## RIM LIGHT (0.30.7 rims-0307; Daniele 2026-12-02 "Rims glow owner colour"): the painted rim is dark gunmetal (tools/kit3/
## mat_pass.py step 4) and an owned platform's rim glows faintly in its owner's seat colour (emission through the rim mask
## PLATFORM_ATLAS_rimglow.png; plain emission, so it reads with the glow pass off on iOS too). Neutral rims stay dark. An owner
## change fades the rim from the old colour to the new one over RIM_FADE s; the first owner a platform gets is set at once.
## Owned platforms of one colour share one material, so MapBatch keeps them in one batch; a fading rim draws on its own.

var key := ""
var seat := ""
var faction := ""
var conquest := 0.0: set = _set_conquest

const RIM_GLOW_TEX := "res://assets/kit3/tex/PLATFORM_ATLAS_rimglow.png"
const RIM_BODY := "PLATFORM_ATLAS"     # the painted body material of assets/kit3/Platform.glb
const RIM_ENERGY := 1.2                # emission energy of the owned rim (faint: the vat neon stays the brightest line)
const RIM_FADE := 0.6                  # s, owner change
static var _rim_mats := {}             # base material id + colour -> the shared owned-rim material
var _rim_seat := "~"                   # "~" = never set (the first owner snaps)
var _rim_col := Color.BLACK
var _rim_tw: Tween


func mount(k: String) -> void:
	key = k
	var piece := Slots3.kit3_piece("platform", k)
	var art := Slots3.kit3_art(piece) if piece != "" else MapBuilder.piece(k)
	art.name = "Art"
	art.scale = Vector3.ONE * Slots3.k(piece != "")
	add_child(art)


func set_seat(s: String, f := "") -> void:
	seat = s
	faction = f
	conquest = 1.0 if s != "" else 0.0
	_rim_to(s)


static func rim_color(s: String) -> Color:
	## The rim light of a platform owned by seat `s` (black = no light: neutral).
	return Rules.seat_color(s) if s != "" else Color.BLACK


func _rim_surfaces() -> Array:
	## [[MeshInstance3D, surface, base material]] of the painted body (kit3 platform only).
	var out := []
	var art := get_node_or_null("Art")
	if art == null:
		return out
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(i)
			if m is StandardMaterial3D and m.resource_name.begins_with(RIM_BODY):
				out.append([mi, i, m])
	return out


static func _rim_mat(base: StandardMaterial3D, c: Color, shared: bool) -> StandardMaterial3D:
	var key := "%d/%s" % [base.get_instance_id(), c.to_html()]
	if shared and _rim_mats.has(key):
		return _rim_mats[key]
	var m := base.duplicate() as StandardMaterial3D
	m.resource_name = base.resource_name + "_rim"
	m.emission_enabled = true
	m.emission_texture = load(ArenaA.DIR + ("platform-owner-s.png" if ArenaA.paint else "platform-mask-line.png" if "--aa-line" in OS.get_cmdline_user_args() else "platform-mask-grey.png") if ArenaA.has("platform") else RIM_GLOW_TEX)   # ARENA A (debug only)
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY   # colour x mask (the default ADD lit the whole platform)
	m.emission = c
	m.emission_energy_multiplier = RIM_ENERGY
	if shared:
		_rim_mats[key] = m
	return m


func _rim_set(c: Color, shared: bool) -> StandardMaterial3D:
	## Every body surface drawn with the rim light `c` (black = the plain neutral material). Returns the (last) material.
	var last: StandardMaterial3D = null
	for e in _rim_surfaces():
		var mi: MeshInstance3D = e[0]
		var m: StandardMaterial3D = null if c == Color.BLACK and shared else _rim_mat(e[2], c, shared)
		mi.set_surface_override_material(e[1], m)
		last = m
	MapBatch.refresh(self)
	return last


func blink(state: int) -> void:
	## LAST STAND departure (DepartFx): the painted rim dark (0), lit (1; a neutral one in pale grey) or as its owner has it (2).
	var c := _rim_col
	if state == 0:
		c = Color.BLACK
	elif state == 1 and c == Color.BLACK:
		c = Rules.NEUTRAL
	_rim_set(c, true)


func _rim_to(s: String) -> void:
	if s == _rim_seat:
		return
	var first := _rim_seat == "~"
	_rim_seat = s
	var to := rim_color(s)
	if _rim_tw != null and _rim_tw.is_valid():
		_rim_tw.kill()
	if first or not is_inside_tree() or _rim_col == to:
		_rim_col = to
		_rim_set(to, true)
		return
	var from := _rim_col
	var m := _rim_set(from, false)                   # one unique material while it fades
	if m == null:
		_rim_col = to
		return
	_rim_tw = create_tween()
	_rim_tw.tween_method(func(t: float) -> void:
		_rim_col = from.lerp(to, t)
		for e in _rim_surfaces():
			var o := (e[0] as MeshInstance3D).get_surface_override_material(e[1]) as StandardMaterial3D
			if o != null:
				o.emission = _rim_col, 0.0, 1.0, RIM_FADE)
	_rim_tw.tween_callback(func() -> void:
		_rim_col = to
		_rim_set(to, true))


func _set_conquest(v: float) -> void:
	conquest = clampf(v, 0.0, 1.0)
