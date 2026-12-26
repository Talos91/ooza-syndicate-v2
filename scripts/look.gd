class_name Look
extends RefCounted
## LAB LOOK (Daniele 2026-11-12: lab2 = the new standard, default since 0.24.2 via Rules.LOOK_LAB2; --look-old = 0.24.1). --look=lab swaps
##  - the kit pieces to their "_lab" recolours (assets/kit/<key>_lab.glb, Models/2.0/look-lab/recolour_kit_lab.py;
##    geometry identical, colours from the 26S-structure-A zone sheets: ivory shell, mint glass, goo = AI tint,
##    neon = the thin player rim only), when the file is there (else the normal piece);
##  - lab2 (default): the PRODUCTION LAB KIT first (assets/kit/labkit/<key>.glb, branch lab-kit 9d2f186: vats = the
##    capneon set, Daniele's pick - since kit2 the vats + platform come from assets/kit/kit2 (labkit vats deleted 2026-11-23); structures, piers, conveyors, platforms; node base + pit as vertex-colour meshes for
##    the world shaders), then the "_lab2" recolour, then the normal piece. Runtime tint slots kept (OS_Light / OS_Ooze_*).
##  - the floor to deliveries/26F-floors-B/TILE-LAB.png (2048 px = 16 m);
##  - a screen-pinned surround in front of the floor, behind the board and the HUD: lab2 = the 26B2 surround
##    (deliveries/26B2-lab-surround/SURROUND-*-WALLS.png, tools/lab_wire/make_surround.py): the PHONE plate on phone
##    aspects, the WIDE plate on 16:9 and narrower; v1 = generated/look-test-2026-11-12/LAB-SURROUND-cutout.png.
## Pure view: no rule changes.

static var lab := _arg() in ["lab", "lab2"]
static var v2 := _arg() == "lab2"   # designer v2 (2026-11-12): cream satin shell kept under the glow, owner rim ~2x and brighter,
                                    # goo shows through clearer glass; floor / surround / lights as v1
const RIM_OUT := Rules.R + 0.14     # the platform lip's outer edge at Rules.R (was 6.14 at R 6.0; the v2 owner rim band lay there until WP4b)
const RIM_ENERGY := 1.5             # v2 owner neon emission (Mats.light: 3.0)
const KIT_RIM_ENERGY := 1.5         # vat-neon round 2: 4.5 / 2.2 tonemapped every channel > 1 to WHITE (the owner colour only in the halo); <= ~1.5 keeps the hue. Was 2.2 (owner neon far too faint on a phone, Daniele 2026-11-13); owner reads at a glance
const KIT2 := ["Platform_Standard", "Vat_T1", "Vat_T2", "Vat_T3", "Vat_T4"]   # KIT2 look keys (Rules.kit2: assets/kit/kit2/)
static var _missing := {}

const GLASS := Color("#AECAC7")    # 26S GLASS (neutral mint)
const FLOOR := "res://assets/world/look_lab/tile_lab.png"
const FLOOR_M := 16.0
const SURROUND := "res://assets/world/look_lab/lab_surround_cutout.png"     # v1 only (out of the Web export)
const SURROUND_PHONE := "res://assets/world/look_lab/lab_surround_phone.png"  # 26B2, 2436 x 1125 (3248 x 1500 source)
const SURROUND_WIDE := "res://assets/world/look_lab/lab_surround_wide.png"    # 26B2, 2560 x 1440 (3840 x 2160 source)
const LABKIT := "res://assets/kit/labkit/%s.glb"
const LABKIT_SKIP := ["Relay_Mount"]   # fx / goo_territory match its path; the kit's reference pieces are not kit keys
const SURROUND_SHADER := preload("res://shaders/look_surround.gdshader")
const SURROUND_DROP := 3.0       # metres under the lowest deck: the surround plane (board above it, floor under it)


static func _arg() -> String:
	## Default = "lab2" while Rules.LOOK_LAB2 (staging 0.24.2, Daniele 2026-11-12). Dev: --look-old = the 0.24.1 look,
	## --look=lab = the v1 test (its _lab kit twins are not in the Web export, so on Web it falls back to the normal kit).
	var args := OS.get_cmdline_user_args()
	if "--look-old" in args:
		return ""
	for a in args:
		if a.begins_with("--look="):
			var v := a.substr(7).to_lower()
			if v in ["lab", "lab2"]:
				return v                      # (other --look= values are the FACTION LOOK debug in main.gd)
	return "lab2" if Rules.LOOK_LAB2 else ""


static func kit_key(key: String) -> String:
	## The lab twin of a kit key when --look=lab and the file exists; logs each key without a twin once.
	if Rules.kit2 and key in KIT2:                   # KIT2 size D (staging 0.25.1): the baked copper punk platform + vats
		return "kit2/" + key
	if not lab or key.begins_with("skins/") or key in ["Relay_Mount", "Relay_Retract"]:   # fx / goo_territory match those paths
		return key
	if v2:
		var lk := ("labkit/%s_capneon" % key) if key.begins_with("Vat_T") else "labkit/" + key
		if not key in LABKIT_SKIP and ResourceLoader.exists(LABKIT % lk.substr(7)):
			return lk
	var k := key + ("_lab2" if v2 else "_lab")
	if ResourceLoader.exists("res://assets/kit/%s.glb" % k):
		return k
	if not _missing.has(key):
		_missing[key] = true
		print("LOOK lab: no twin for ", key)
	return key


static func add_surround(parent: Node3D, deck_low_y: float) -> MeshInstance3D:
	## A big horizontal plane SURROUND_DROP under the lowest deck, coloured from the screen-space picture: the board
	## (above it) occludes it, the floor / mist (under it) are covered where the picture is opaque.
	if not lab:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "LookSurround"
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = SURROUND_SHADER
	if v2:
		var vs := parent.get_viewport().get_visible_rect().size if parent.is_inside_tree() else Vector2(812, 375)
		var phone := vs.x / maxf(vs.y, 1.0) > 1.97      # between 16:9 (1.78) and the phone plate (2.165)
		m.set_shader_parameter("tex", load(LookTheme.world("surround_phone", SURROUND_PHONE) if phone else LookTheme.world("surround_wide", SURROUND_WIDE)))   # THEMES
		m.set_shader_parameter("tex_aspect", 3248.0 / 1500.0 if phone else 16.0 / 9.0)
	else:
		m.set_shader_parameter("tex", load(SURROUND))
		m.set_shader_parameter("tex_aspect", 1840.0 / 854.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, deck_low_y - SURROUND_DROP, 0)
	parent.add_child(mi)
	return mi


static func lab_world(main: Node) -> void:
	## The lab setting's air (WorldLayer.setup, after the lab backdrop): the scene's violet fill / rim / ambient made a
	## neutral mint-white so the ivory shell stays warm ivory (26S), and the height fog thinned so the TILE-LAB floor
	## shows at its own value (26F in-frame mock). The floor mist sheet and floor haze are skipped in WorldLayer.
	if not lab:
		return
	for l in main.find_children("*", "DirectionalLight3D", true, false):
		var d := l as DirectionalLight3D
		if d.light_color.b > 0.9 and d.light_color.r < 0.8:      # fill / rim (violet)
			d.light_color = Color(0.86, 0.95, 0.92)
			d.light_energy *= _lifted(FILL_K_0305, FILL_K) if v2 else 0.7   # LIGHT 0.30.6 x1.0 (0.30.5 x0.7), scaled by light_lift()
		elif d.light_color.r > 0.99 and d.light_color.b < 0.9:   # the sun (warm key; the phone profile has switched its shadows off)
			d.light_energy *= _lifted(SUN_K_0305, SUN_K) if v2 else 0.78   # v2: x0.45 until 0.30.5 (cream lab kit, deck luma ~214); 0.30.6: x0.8
	for c in main.find_children("*", "WorldEnvironment", true, false):
		var env := (c as WorldEnvironment).environment
		if env != null:
			env.ambient_light_color = Color(0.86, 0.9, 0.86)
			env.fog_height_density = 0.008
			if v2:
				_metal_light(env)                  # LIGHT 0.30.6: warm ambient + a reflection-only sky for the painted metal kit
				env.glow_hdr_threshold = 1.4      # v2: the cream shell stays under the bloom threshold, neon (energy 3-5) still glows
				env.glow_bloom = 0.0              # (bloom > 0 blooms every pixel whatever the threshold: the white haze at 1920)
				env.glow_intensity = 0.5           # the neon halo stays, the cream shell does not haze over
				if not bool(main.get("mobile")):   # the desktop path (no RenderScale SubViewport) renders the cream ~1.5x brighter:
					env.tonemap_exposure = _knob("--exposure=", PHONE_EXPOSURE if ArenaA.on else 0.5)   # ARENA BRIGHT 0.34.x: 0.5 was for the cream kit (0.9 clipped it);
					                                   # the painted arena is mixed for 0.9 (ArenaA.TONE), so 0.5 made every desktop browser dark. --old-look keeps 0.5
				else:
					env.tonemap_exposure = _knob("--exposure=", PHONE_EXPOSURE)   # MAP PALE 0.31.4: the phone exposure


# LIGHT 0.30.6 (Daniele 12-02 "does the game actually have lighting? everything looks extra dark"): the r8 structures are
# painted black + gold METAL (high metallic, albedo ~36/255). A metal has almost no diffuse, so the sun / fill / ambient
# alone barely lift it; with the canvas background (Scenery.build_environment: BG_CANVAS) it had nothing to reflect and read
# as a black silhouette. A sky used ONLY for reflections (the background stays the canvas, nothing else draws it) gives the
# metal a warm grey-gold world to mirror; the warm ambient keeps the gold trim gold. Light values only: no texture,
# material or map change. Phone and desktop take the same values (desktop has its own exposure only in the old look: lab_world).
const SUN_K := 0.8                                    # the warm key: 1.1 x 0.8 = 0.88 (was x 0.45 = 0.495)
const AMBIENT_ENERGY := 0.4                           # was 0.3 (Scenery.build_environment)
const AMBIENT_WARM := Color(1.0, 0.93, 0.82)          # was the cream kit's mint-white (0.86, 0.9, 0.86)
const FILL_K := 1.0                                   # fill 0.45 / rim 0.55 at full (was x0.7 = 0.315 / 0.385)
const REFLECT_SKY_ENERGY := 2.0                       # the reflection sky's strength (0 = the old black reflections)


# LIGHT 0.30.7 (Daniele 12-02 on 0.30.6, his phone: "light is too light now almost hurt the eyes"): the lift 0.30.6 added over
# 0.30.5 (sun, fill / rim, ambient energy + warm colour, reflection sky) is scaled by one factor; the constants above stay the
# 0.30.6 values (lift 1.0) and the *_0305 ones are 0.30.5 (lift 0). Three named levels were shot on Y-07 (polish-0307 sheet);
# LIGHT_LIFT ships. Shots / probes: --light-lift=<f> for that run (nothing saved).
const SUN_K_0305 := 0.45
const FILL_K_0305 := 0.7
const AMBIENT_ENERGY_0305 := 0.3
const AMBIENT_0305 := Color(0.86, 0.9, 0.86)
const LIGHT_LIFT_HIGH := 0.75
const LIGHT_LIFT_MID := 0.55
const LIGHT_LIFT_LOW := 0.40
const LIGHT_LIFT := LIGHT_LIFT_MID                    # shipped in 0.30.7
static var _lift := -1.0


static func light_lift() -> float:
	if _lift < 0.0:
		_lift = LIGHT_LIFT
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--light-lift="):
				_lift = clampf(float(arg.substr(13)), 0.0, 1.0)
	return _lift


static func _lifted(at_0305: float, at_0306: float) -> float:
	return lerpf(at_0305, at_0306, light_lift())


static func _metal_light(env: Environment) -> void:
	env.ambient_light_color = AMBIENT_0305.lerp(AMBIENT_WARM, light_lift())
	env.ambient_light_energy = _lifted(AMBIENT_ENERGY_0305, AMBIENT_ENERGY)
	if light_lift() <= 0.0:
		return                                         # 0.30.5: no reflection sky
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.85, 0.8, 0.72)
	psm.sky_horizon_color = Color(0.7, 0.64, 0.55)
	psm.ground_horizon_color = Color(0.35, 0.33, 0.3)
	psm.ground_bottom_color = Color(0.15, 0.14, 0.13)
	psm.energy_multiplier = REFLECT_SKY_ENERGY * light_lift() * _knob("--reflect-k=", REFLECT_K)
	var sky := Sky.new()
	sky.sky_material = psm
	sky.radiance_size = Sky.RADIANCE_SIZE_32            # tiny: a soft studio mirror, computed once
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY   # reflections only; background_mode stays BG_CANVAS


# MAP PALE (Daniele 12-07 on 0.31.3 staging: "the game play good but the map is way too pale"). Measured in the WEB build
# (headless Chrome WebGL, phone emulation; matches his phone shot): the grey platform / bridge decks render ~23 % brighter
# on Web than in the desktop windowed shots the 0.30.6 / 0.30.7 light was tuned on. Knobs: the deck paint's albedo tint
# (multiplies the painted deck textures: platform body, r8 bridge, bridge-kit trim, relay pedestal, the relay switch /
# retract / rotor decks), the phone exposure
# and the reflection sky. Defaults = 0.31.3 (no change). Shots: --deck-tone=r,g,b --exposure=<f> --reflect-k=<f>.
const DECK_TONE := Color(0.55, 0.6, 0.7)            # MAP PALE option (1,1,1 = the painted textures as they are, 0.31.3)
const PHONE_EXPOSURE := 0.9                           # Scenery.build_environment's 0.9 (0.31.3)
const REFLECT_K := 1.0                                # x the reflection sky energy (0.31.3)
const BRIDGE_LIGHT := 0.5                             # x the plain bridges' neutral light strip (the honeycomb windows; Mats.light(""), 0.31.3)
const DECK_SCENES := ["res://assets/kit3/Platform.glb", "res://assets/kit3/Bridge.glb", "res://assets/kit3/BK_LandingL.glb",
		"res://assets/kit3/BK_LandingT.glb", "res://assets/kit3/RelayPedestal.glb", "res://assets/kit3/RelaySwitch.glb",
		"res://assets/kit3/RelayRetract.glb", "res://assets/kit3/RelayRotor.glb"]
const DECK_MATS := ["PLATFORM_ATLAS", "BRIDGE11_BODY", "BRIDGEKIT_trim", "RELAYPED_BODY", "RBHEX_BODY", "RBRAM_BODY", "RBROT_BODY"]   # decks you walk on (relay posts / neon keep theirs)
static var _deck_done := false
const _BridgeKit := preload("res://scripts/bridge_kit.gd")
static var _deck_keep: Array[PackedScene] = []          # held so the resource cache keeps the tinted materials for the board's own load()


static func _knob(flag: String, def: float) -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(flag):
			return float(arg.substr(flag.length()))
	return def


static func deck_tone_color() -> Color:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--deck-tone="):
			var p := arg.substr(12).split(",")
			if p.size() >= 3:
				return Color(float(p[0]), float(p[1]), float(p[2]))
	return DECK_TONE


static func deck_tone() -> void:
	## Tints the shared deck materials once (Scenery.build_environment, before any platform / bridge / rim material is made:
	## the owned-rim materials duplicate the body, so they inherit it). Every instance shares the imported material.
	if _deck_done:
		return
	_deck_done = true
	var c := deck_tone_color()
	if c == Color(1, 1, 1):
		return
	for path in DECK_SCENES:
		if not ResourceLoader.exists(path):
			continue
		var ps := load(path) as PackedScene
		_deck_keep.append(ps)
		var root := ps.instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := (mi as MeshInstance3D).mesh
			for i in range(mesh.get_surface_count() if mesh != null else 0):
				var m := mesh.surface_get_material(i)
				if m is StandardMaterial3D:
					for k in DECK_MATS:
						if m.resource_name.begins_with(k):
							(m as StandardMaterial3D).albedo_color = c
		root.free()
	var trim: Material = _BridgeKit.trim_mat()                   # the routed bridges' sweep holds its own trim (it may be fetched before this)
	if trim is StandardMaterial3D and not ArenaA.has("road"):   # (ARENA A, debug only: its own grey)
		(trim as StandardMaterial3D).albedo_color = c


static func deck_light() -> StandardMaterial3D:
	## The light strip of a plain (unowned, non-relay) bridge: the neutral light, scaled by BRIDGE_LIGHT (--bridge-light=<f>).
	var k := _knob("--bridge-light=", BRIDGE_LIGHT)
	if is_equal_approx(k, 1.0):
		return Mats.light("")
	var c := Rules.NEUTRAL * k
	c.a = 1.0
	return Mats.light_color(c, "deck_light_%.2f" % k)


static func light_energy() -> float:
	## v2: the owner neon strips brighter than the normal 3.0
	return KIT_RIM_ENERGY if v2 and ResourceLoader.exists(LABKIT % "Platform_Standard") else (RIM_ENERGY if v2 else 3.0)


static func kit_vc_mesh(key: String, light_k := 0.6, goo := true) -> ArrayMesh:
	## lab2: a production lab-kit piece (assets/kit/labkit/<key>.glb) merged into ONE vertex-colour surface for the world
	## shaders (world_entrance / world_ring), so it drops into their MultiMesh as the procedural mesh did: OS_Light* = the
	## magenta owner-light key (k, 0, k), OS_Ooze* = the green goo key (0, 0.6, 0) when goo, every other material its albedo
	## (display value) - the shaders' kit branch shades it like the kit pieces. Null when not lab2 or the file is not there.
	if not v2 or not ResourceLoader.exists(LABKIT % key):
		return null
	var root := (load(LABKIT % key) as PackedScene).instantiate()
	var kind := LookTheme.kind_of(key + ".glb")         # THEMES: Node_Base = deck zones, Pit = pit zones
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var xf := m3.transform
		var p := m3.get_parent()
		while p != null and p != root and p is Node3D:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		for s in range(m3.mesh.get_surface_count()):
			var mat := m3.mesh.surface_get_material(s)
			var nm := mat.resource_name if mat != null else ""
			var c := Color(0.5, 0.5, 0.5)
			if nm.begins_with("OS_Light"):
				c = Color(light_k, 0.0, light_k)
			elif goo and nm.begins_with("OS_Ooze"):
				c = Color(0.0, 0.6, 0.0)
			elif mat is StandardMaterial3D:
				c = (mat as StandardMaterial3D).albedo_color           # display values: the world shaders output COLOR as is
				var th := LookTheme.role(kind, nm)
				if not th.is_empty():
					c = th[0]
				if c.g < 0.02 and c.r > 0.03 and absf(c.r - c.b) < 0.03:
					c.g = 0.03                                  # never read as the owner key
			var arr := m3.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx = arr[Mesh.ARRAY_INDEX]
			var order: Array = range(vs.size()) if idx == null else Array(idx)
			for i in order:
				st.set_color(c)
				st.set_normal((xf.basis * ns[i]).normalized() if ns.size() > i else Vector3.UP)
				st.add_vertex(xf * vs[i])
				n += 1
	root.free()
	if n == 0:
		return null
	var out := st.commit()
	out.resource_name = "labkit"                         # world_layer: the entrance shader's kit branch
	return out
