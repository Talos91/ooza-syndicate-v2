class_name Mats
extends RefCounted
## Shared, cached materials: seat lights and vat ooze for the kit, goo and creatures for hordes,
## state colours for relays, the effect materials (rings, beams, construction, relay ghosts) and the
## kit surface detail (detail/apply_detail).

static var _cache := {}
const CREATURE_SHADER := preload("res://shaders/creature.gdshader")
const GLASS_SHADER := preload("res://shaders/kit_glass.gdshader")


static func light(seat: String) -> StandardMaterial3D:
	return light_color(Rules.seat_color(seat), "light_" + Rules.seat_color(seat).to_html())


static func light_color(c: Color, key := "") -> StandardMaterial3D:
	## An emissive light strip in any colour (relay state colours on decks and towers).
	if key == "":
		key = "lc_" + c.to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c * 0.35 if Look.v2 else c   # vat-neon round 2: a dark albedo, the sun on cream albedo washed the owner colour to white
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = Look.light_energy()   # 3.0 (LAB LOOK TEST v2: brighter owner neon)
		_cache[key] = m
	return _cache[key]


static func ooze(seat: String) -> StandardMaterial3D:
	var c: Color = GooTone.liquid(seat, Rules.seat_color(seat))   # goo = the faction's body tone (GooTone)
	var key := "ooze_" + c.to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c * 0.6
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.2
		_cache[key] = m
	return _cache[key]


static func ooze_neutral() -> StandardMaterial3D:
	## The kit's unowned ooze (Vat_T*'s OS_Ooze_Neutral): for models authored in seat A's colour standing neutral.
	if not _cache.has("ooze_neutral"):
		var m := StandardMaterial3D.new()   # 0.30.6: the light grey neutral goo (GooTone.NEUTRAL_LIQUID; was near-black 0.035)
		var c := GooTone.NEUTRAL_LIQUID
		m.albedo_color = c * 0.6
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.5
		_cache["ooze_neutral"] = m
	return _cache["ooze_neutral"]


static func goo(seat: String) -> StandardMaterial3D:
	var c: Color = GooTone.of_seat(seat, Rules.seat_color(seat))   # goo = the faction's body tone (GooTone)
	var key := "goo_" + c.to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r * 0.55, c.g * 0.55, c.b * 0.55)
		m.roughness = 0.1
		m.clearcoat_enabled = true
		m.clearcoat = 0.6
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.9
		_cache[key] = m
	return _cache[key]


static func creature(faction: String, seat: String, tex: Texture2D) -> ShaderMaterial:
	## Body hue = seat colour (hue-shifted texture), race colour as a rim accent (rules §5).
	## ALPHA 24 UNITS v4: when tex is a v4 unit's own texture (it ships assets/units/<faction>_tint.png), the body keeps the
	## AI's colour and the apparatus neon + logo take the seat colour (v4_setup; UnitView.style keeps it per look).
	var key := "cr_%s_%s_%d" % [faction, Rules.seat_color(seat).to_html(), tex.get_instance_id() if tex else 0]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = CREATURE_SHADER
		m.set_shader_parameter("albedo_tex", tex)
		m.set_shader_parameter("hue_shift", body_shift(faction, seat, false))
		m.set_shader_parameter("accent", Rules.seat_color(seat))   # 0.30.7 ONE MAIN COLOUR: the rim in the seat colour (was the race colour)
		v4_setup(m, faction, seat, tex)
		_cache[key] = m
	return _cache[key]


# WALK legs per faction: [amplitude (model units), feet radius from, to] - measured on the Rodin feet (low vertices' radius)
# OOZE MODELS 2026-11-17: radii rescaled by the new feet (median low-vertex radius new / old); AEGIS now has a puddle base like the others
const V4_LEGS := {"vex": [0.07, 0.40, 0.59], "null": [0.07, 0.52, 0.69], "bloom": [0.04, 0.45, 0.70], "ember": [0.07, 0.60, 0.77], "solar": [0.06, 0.42, 0.60]}
const V4_TINT_MIX := 0.9             # the neon's albedo -> seat colour
const V4_TINT_GLOW := 1.6            # the neon's emission in the seat colour (reads at phone scale on the dark board)
const V4_EYE_GLOW := 0.5
const V4_ALBEDO := 0.72            # the Rodin goo albedo is near full cyan: a little darker so the board light doesn't bleach it
const V4_ALBEDO_F := {"solar": 1.0}   # per-faction override (designer 10, 2026-11-17: AEGIS read mustard / olive at 0.72; the others stay)
static var v4_seat_rim := 0.0     # v4 bodies: > 0 = rim accent in the SEAT colour at this gain (0 = off until Daniele decides; 3.0 was the designer 6 pick, designer 7 says wait)
const V4_RIM := 0.8                # race rim gain (classic 2.2)
const V4_SELF_GLOW := 0.05           # body glow (the classic units' 0.45 washes out the glossy goo)


static func v4_tint(faction: String, tex: Texture2D) -> Texture2D:
	## The v4 tint mask, only for the v4 unit texture itself (the monsters' minions keep the old mesh + texture).
	if tex == null or tex.resource_path != "res://assets/units/%s_texture_diffuse.png" % faction:
		return null
	var path := "res://assets/units/%s_tint_w.png" % faction   # the widened neon mask (tools/units/widen_tint.py); *_tint.png is the original
	if not ResourceLoader.exists(path):
		path = "res://assets/units/%s_tint.png" % faction
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func v4_setup(m: ShaderMaterial, faction: String, seat: String, tex: Texture2D) -> void:
	var tint := v4_tint(faction, tex)
	if tint == null:
		return
	m.set_shader_parameter("hue_shift", body_shift(faction, seat, true))
	m.set_shader_parameter("tint_tex", tint)
	m.set_shader_parameter("tint_color", Rules.seat_color(seat))
	m.set_shader_parameter("tint_mix", V4_TINT_MIX)
	m.set_shader_parameter("tint_glow", V4_TINT_GLOW)
	m.set_shader_parameter("eye_glow", V4_EYE_GLOW)
	m.set_shader_parameter("self_glow", V4_SELF_GLOW)
	m.set_shader_parameter("albedo_gain", float(V4_ALBEDO_F.get(faction, V4_ALBEDO)))
	m.set_shader_parameter("rim_gain", V4_RIM)
	var leg: Array = V4_LEGS.get(faction, [0.0, 0.3, 0.45])
	m.set_shader_parameter("leg_amp", leg[0])
	m.set_shader_parameter("leg_r", Vector2(leg[1], leg[2]))
	m.set_shader_parameter("leg_bob", leg[3] if leg.size() > 3 else 0.0)
	var mr_path := "res://assets/units/%s_texture_metallic-texture_roughness.png" % faction
	if ResourceLoader.exists(mr_path):
		m.set_shader_parameter("mr_tex", load(mr_path))
		m.set_shader_parameter("use_mr", 1.0)


# ONE MAIN COLOUR (Daniele 2026-12-02: "goo/units/ai/troop count/halo etc all one main color, whatever the player pick, default is
# the race color"): a v4 body's goo is hue-shifted from its painted hue to the seat colour's hue (it was always the AI's colour).
# The painted body hue per faction, measured on assets/units/<f>_texture_diffuse.png (saturation-weighted circular mean of the
# goo texels, S > 0.35, V > 0.2, outside the tint mask; 67-83 % of the atlas, S 0.86-0.94).
const V4_BODY_HUE := {"vex": 0.537, "null": 0.912, "bloom": 0.203, "ember": 0.070, "solar": 0.131}


static func body_shift(faction: String, seat: String, v4: bool) -> float:
	## The creature shader's hue_shift that turns `faction`'s painted body into `seat`'s colour.
	var from: float = float(V4_BODY_HUE.get(faction, 0.0)) if v4 else float(Rules.FACTIONS.get(faction, [0.0])[0])
	return fposmod(Rules.seat_color(seat).h - from, 1.0)


static func is_v4(m: ShaderMaterial) -> bool:
	return m != null and float(m.get_shader_parameter("tint_glow") if m.get_shader_parameter("tint_glow") != null else 0.0) > 0.0


static func seam() -> StandardMaterial3D:
	## The hot line where two hordes' goo meets at a frontline.
	if not _cache.has("seam"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 1.0, 1.0)
		m.roughness = 0.05
		m.emission_enabled = true
		m.emission = Color(1.0, 0.98, 0.9)
		m.emission_energy_multiplier = 2.4
		_cache["seam"] = m
	return _cache["seam"]


static func line(seat: String) -> StandardMaterial3D:
	var key := "line_" + Rules.seat_color(seat).to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Rules.seat_color(seat)
		m.no_depth_test = true
		_cache[key] = m
	return _cache[key]


static func glow(c: Color, alpha := 1.0, unshaded := true, key := "") -> StandardMaterial3D:
	## Unshaded emissive colour, optionally translucent - rings, beams, warnings, overlays.
	if key == "":
		key = "glow_%s_%.2f_%s" % [c.to_html(), alpha, str(unshaded)]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(c.r, c.g, c.b, alpha)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.6
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = m
	return _cache[key]


static func construction() -> StandardMaterial3D:
	## The build state: the kit's construction yellow, pulsing (see Fx).
	return glow(Rules.state_color("build"), 0.85, true, "construction")


static func ghost(c: Color) -> StandardMaterial3D:
	## A tinted, translucent version of a piece: the NEXT relay state's preview during a warning.
	var key := "ghost_" + c.to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(c.r, c.g, c.b, 0.28)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.9
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cache[key] = m
	return _cache[key]


static func glass(c: Color) -> ShaderMaterial:
	## 0.18.7 kit glass (shaders/kit_glass.gdshader): clear body, lit rim, tinted - the vats' tanks take
	## their owner's colour (Scenery), every other glass the neutral light (apply_detail).
	var key := "glass_" + c.to_html()
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = GLASS_SHADER
		m.set_shader_parameter("tint", c)
		if Look.v2:                                 # LAB LOOK TEST v2: clearer glass, softer white rim
			m.set_shader_parameter("body_alpha", 0.03)
			m.set_shader_parameter("rim_glow", 0.45)
		_cache[key] = m
	return _cache[key]


# ------------------------------------------------------------------ Alpha 16 surface detail
# OS_Shell: the 0.18.7 structure housings (vats, cannons, forge, relay housings) - brushed like steel
const DETAILED := {"OS_Plate": "plate", "OS_Dark": "grain", "OS_Steel": "grain", "OS_Recess": "grain", "OS_Shell": "grain"}


static func detail(orig: Material) -> Material:
	## The kit's flat colours get world-space surface detail (Alpha 16 visual pass: "better textures"):
	## deck and platform plates get cell seams and wear, dark metal and steel a brushed grain. Same
	## base colours, metal and roughness; the texture only varies them. Phones and LOW detail skip the
	## normal map (the cache is keyed by that choice, so a Detail toggle applies at the next map build).
	var base := orig as StandardMaterial3D
	if base == null or not DETAILED.has(base.resource_name):
		return orig
	var phone := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	var normals := not phone and not Rules.low_detail
	var key := "detail_%s_%d" % [base.resource_name, int(normals)]
	if _cache.has(key):
		return _cache[key]
	var kind: String = DETAILED[base.resource_name]
	var m := base.duplicate() as StandardMaterial3D
	var tx := _detail_textures(kind, normals)
	m.albedo_texture = tx[0]
	m.roughness_texture = tx[0]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	if tx[1] != null:
		m.normal_enabled = true
		m.normal_texture = tx[1]
		m.normal_scale = 0.35 if kind == "plate" else 0.25
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (0.2 if kind == "plate" else 0.45)
	_cache[key] = m
	return m


static func _detail_textures(kind: String, normals: bool) -> Array:
	## [albedo/roughness noise, normal map or null] per detail kind: the three grain materials share
	## one set (same seed and settings, so the pixels are identical).
	var key := "dtex_%s_%d" % [kind, int(normals)]
	if not _cache.has(key):
		var noise := FastNoiseLite.new()
		noise.seed = 7
		if kind == "plate":
			noise.noise_type = FastNoiseLite.TYPE_CELLULAR
			noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
			noise.frequency = 0.012
		else:
			noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			noise.frequency = 0.02
			noise.fractal_octaves = 4
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.84, 0.84, 0.87) if kind == "plate" else Color(0.8, 0.8, 0.83))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		var tex := NoiseTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.seamless = true
		tex.noise = noise
		tex.color_ramp = ramp
		var ntex: NoiseTexture2D = null
		if normals:
			ntex = NoiseTexture2D.new()
			ntex.width = 256
			ntex.height = 256
			ntex.seamless = true
			ntex.as_normal_map = true
			ntex.bump_strength = 2.5 if kind == "plate" else 1.5
			ntex.noise = noise
		_cache[key] = [tex, ntex]
	return _cache[key]


static func apply_detail(node: Node) -> void:
	var kind := LookTheme.kind_of(node.scene_file_path) if LookTheme.styled() else ""   # THEMES (+ READABILITY D on the lab): the piece kind for its material set
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var src := mesh.surface_get_material(s)
			if src == null or (mi as MeshInstance3D).get_surface_override_material(s) != null:
				continue
			if kind != "" and src is StandardMaterial3D and not LookTheme.role(kind, src.resource_name).is_empty():
				(mi as MeshInstance3D).set_surface_override_material(s, themed(src, kind))
			elif DETAILED.has(src.resource_name):
				(mi as MeshInstance3D).set_surface_override_material(s, detail(src))
			elif src.resource_name == "OS_Glass" or src.resource_name == "OS_Glass_Low":   # (lab kit vats: the clearer lower band)           # 0.18.7: lit-rim glass instead of a grey film
				(mi as MeshInstance3D).set_surface_override_material(s, glass(LookTheme.glass() if Look.lab else Rules.NEUTRAL))   # LAB LOOK TEST: mint glass; THEMES: the setting's glass


static func themed(src: Material, kind: String) -> Material:
	## THEMES: the kit material in the theme's zone colour / roughness / metalness (MATERIALS-<S>.md), keeping the detail
	## texture of the plate / grain materials. One material per theme + kind + slot (MapBatch batches by material).
	var nm := src.resource_name.get_slice(".", 0)
	var key := "theme_%s_%s_%s" % [LookTheme.current, kind, nm]
	if not _cache.has(key):
		var r := LookTheme.role(kind, src.resource_name)
		var m := (detail(src) if DETAILED.has(src.resource_name) else src).duplicate() as StandardMaterial3D
		m.resource_name = src.resource_name           # MapBatch.FIXED / game code match by name
		m.albedo_color = r[0]
		m.roughness = r[1]
		m.metallic = r[2]
		_cache[key] = m
	return _cache[key]


# ------------------------------------------------------------------ Label3D looks (perf pass)
static func label_look(l: Label3D, c: Color, outline_a: float) -> void:
	## Perf pass (audit B5): a Label3D rebuilds its text mesh on every modulate / outline change - set them only when
	## they change (the alphas in 1/64 steps: a fade still rebuilds, a steady or blinking label no longer every frame).
	c.a = roundf(c.a * 64.0) / 64.0
	outline_a = roundf(outline_a * 64.0) / 64.0
	if l.modulate != c:
		l.modulate = c
	if l.outline_modulate.a != outline_a:
		l.outline_modulate.a = outline_a


static func label_pixel(l: Label3D, pixel: float) -> void:
	## The label drawn at `pixel` m per font pixel by its scale, not pixel_size (pixel_size rebuilds the mesh; a
	## label sized for the screen changed it every frame the camera or the label moved).
	l.scale = Vector3.ONE * (pixel / l.pixel_size)
