class_name PaintedTrial
## PAINTED-MODEL TRIAL (2026-12-23, branch painted-trial, debug only - nothing changes without the switch).
##   --painted=B   reduced closed meshes + ONE painted atlas + the For Better or Rift style paint shader (view-space toon light)
##   --painted=C   light painted in for the play camera: vat body = the baked lit look (unshaded); units = 8 painted directions
##   --painted=L   the current look repaired: same models and shaders, 512 mipmapped + compressed textures
##   --pt-gain=    brightness of the unshaded vat paint (the scene's tonemap exposure also darkens unshaded surfaces)
##   --pt-stats    print draw calls / primitives / memory / frame time every 2 s ("PTSTATS ...", read by the Web capture)
## Subjects: the tier-1 vat (kit3 VatT1) and the VEX unit. Assets: res://assets/painted_trial/ (tools/painted_trial/*.py).

const DIR := "res://assets/painted_trial/"
const UNIT_FACTIONS := ["vex"]
static var mode := _read_mode()
static var reduced := "--pt-reduced" in OS.get_cmdline_user_args()   # the vat body at 30 % of its triangles, re-baked (failed variant)
static var basis := "--pt-basis" in OS.get_cmdline_user_args()   # the same paint as Basis Universal (one copy, transcoded at load)


static func tex(name: String) -> Texture2D:
	var b := DIR + name + "_bu.png"                  # not every paint has a Basis copy (the unit does)
	return load(b if basis and ResourceLoader.exists(b) else DIR + name + ".png")


static func _read_mode() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--painted=") and ResourceLoader.exists(DIR + "vex_B_paint.png"):   # (its pictures are not in the Web pack)
			return a.substr(10).to_upper()
	return ""


static func knob(name: String, fallback: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name):
			return float(a.substr(name.length()))
	return fallback


static func tune(inst: GeometryInstance3D, faction: String) -> void:
	## Unit LOD: the engine picks one LOD for a whole MultiMesh; a higher bias keeps more triangles.
	## Measured: at play zoom today's units already draw at 976 of their 7,818 triangles, so no candidate changes it.
	if faction in UNIT_FACTIONS and knob("--pt-lod=", 0.0) > 0.0:
		inst.lod_bias = knob("--pt-lod=", 1.0)
	if mode == "L" and faction in UNIT_FACTIONS:
		var m := inst.material_override as ShaderMaterial
		m.set_shader_parameter("albedo_tex", tex("%s_L_diffuse" % faction))
		m.set_shader_parameter("mr_tex", tex("%s_L_mr" % faction))
		m.set_shader_parameter("tint_tex", tex("%s_L_tint" % faction))


static func repair_vat(art: Node) -> void:
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s) as BaseMaterial3D
			if m and m.resource_name.begins_with("VAT_T1_BODY"):
				if _vat_mat == null:
					var c := m.duplicate() as BaseMaterial3D
					c.albedo_texture = tex("VatT1_L_base")
					c.metallic_texture = tex("VatT1_L_mr")
					c.roughness_texture = tex("VatT1_L_mr")
					c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					_vat_mat = c
				(mi as MeshInstance3D).set_surface_override_material(s, _vat_mat)


static func vat_piece(piece: String) -> String:
	## The GLB path kit3_art loads for this piece ("" = the normal one).
	if mode in ["B", "C"] and piece == "VatT1" and reduced:
		return DIR + "VatT1_%s.glb" % mode
	return ""


static var _vat_mat: Material


static func apply_vat(art: Node) -> void:
	## Binds the trial body material (the GLB carries the PT_BODY_* placeholder); live surfaces keep kit3_mats' handling.
	if _vat_mat == null:
		if mode == "B":
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/painted_trial.gdshader")
			m.set_shader_parameter("paint", tex("VatT1_B_paint" if reduced else "VatT1_Bf_paint"))
			m.set_shader_parameter("rim_gain", 0.0)
			m.set_shader_parameter("shade_base", 0.70)
			m.set_shader_parameter("edge_dark", 0.6)
			m.set_shader_parameter("albedo_gain", knob("--pt-gain=", 1.15))
			_vat_mat = m
		else:
			var s := StandardMaterial3D.new()
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s.albedo_texture = tex("VatT1_C_paint" if reduced else "VatT1_Cf_paint")
			var g := knob("--pt-gain=", 1.15)
			s.albedo_color = Color(g, g, g)
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_vat_mat = s
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s)
			if m and (m.resource_name.begins_with("PT_BODY") or m.resource_name.begins_with("VAT_T1_BODY")):
				(mi as MeshInstance3D).set_surface_override_material(s, _vat_mat)


static func unit_on(faction: String) -> bool:
	return mode in ["B", "C"] and faction in UNIT_FACTIONS


static func unit_mesh(faction: String) -> Mesh:
	if mode == "B":
		var root: Node = (load(DIR + "%s_B.glb" % faction) as PackedScene).instantiate()
		var mesh: Mesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		root.free()
		return mesh
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	q.custom_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 6.0, 4.0))
	return q


static func unit_material(faction: String) -> ShaderMaterial:
	## The trial body material (UnitView.style then sets hue_shift / accent / tint_color per seat, as for Mats.creature).
	var m := ShaderMaterial.new()
	if mode == "B":
		m.shader = load("res://shaders/painted_trial.gdshader")
		m.set_shader_parameter("paint", tex("%s_B_paint" % faction))
		m.set_shader_parameter("tint_mix", 0.9)
		m.set_shader_parameter("edge_dark", 0.5)
		var leg: Array = Mats.V4_LEGS.get(faction, [0.0, 0.3, 0.45])
		m.set_shader_parameter("leg_amp", leg[0])
		m.set_shader_parameter("leg_r", Vector2(leg[1], leg[2]))
	else:
		m.shader = load("res://shaders/painted_sprite.gdshader")
		m.set_shader_parameter("sprites", tex("%s_C_sprites" % faction))
		m.set_shader_parameter("half_size", 1.22)
		m.set_shader_parameter("centre_h", 0.9486)
		m.set_shader_parameter("sprites_mask", tex("%s_C_sprites_mask" % faction))
	m.set_shader_parameter("tint_glow", 1.0)
	m.set_shader_parameter("albedo_gain", float(Mats.V4_ALBEDO_F.get(faction, Mats.V4_ALBEDO)) / 0.72)
	return m


class Stats extends Node:
	var t := 0.0
	var frames := 0
	var worst := 0.0
	var fired := false
	var shots: Array[float] = []                  # --pt-shots=8,20: print "ptshot <t>" when the match clock passes each (Web capture)

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--pt-shots="):
				for v in a.substr(11).split(","):
					shots.append(float(v))

	func units() -> int:
		## Unit bodies drawn this frame (UnitView MultiMeshes; discs and blobs are not UnitView bodies of a faction mesh).
		var n := 0
		for mmi in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			if mmi.get_parent() is UnitView and (mmi as MultiMeshInstance3D).visible:
				var mm := (mmi as MultiMeshInstance3D).multimesh
				if mm and (mm.mesh is ArrayMesh or mm.mesh is QuadMesh):   # the faction bodies (blobs are SphereMesh)
					n += mm.visible_instance_count
		return n

	func _process(delta: float) -> void:
		var host := get_parent()
		var fire := PaintedTrial.knob("--aa-fire=", -1.0)   # every relay fires at this second (to photograph a move)
		if fire >= 0.0 and not fired and host.get("sim") != null and float(host.sim.time) >= fire:
			fired = true
			for n in host.sim.nodes:
				if str(n["relay"]) != "":
					n["relay_cd"] = 0.0
					print("PTFIRE t=%.2f node %d %s %s" % [host.sim.time, n["id"], n["relay"], host.sim._fire_relay_by(n, n["owner"] if n["owner"] != "" else "A")])
		if "--pt-uncap" in OS.get_cmdline_user_args():
			Engine.max_fps = 0                             # frame time without the profile's 45 fps cap
		if "--pt-nohud" in OS.get_cmdline_user_args() and host.get("hud") != null:
			host.hud.visible = false                        # source pictures without the HUD
		var aa := PaintedTrial.knob("--pt-msaa=", -1.0)
		if aa >= 0.0 and host.get("cam") != null and (host.cam as Camera3D).is_inside_tree():
			(host.cam as Camera3D).get_viewport().msaa_3d = int(aa) as Viewport.MSAA
		if not shots.is_empty() and host and host.get("sim") != null and float(host.sim.time) >= shots[0]:
			print("ptshot %d draw=%d prims=%d units=%d" % [int(shots[0]), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), units()])
			var cam: Camera3D = host.cam                       # the match camera (it may live in RenderScale's SubViewport)
			var vp := cam.get_viewport()
			var yaws := []
			for v in get_tree().root.find_children("VatT1__body*", "MeshInstance3D", true, false):
				var to: Vector3 = cam.global_position - v.global_position
				yaws.append([roundi(rad_to_deg(v.global_rotation.y)), roundi(rad_to_deg(atan2(to.x, to.z)))])
			var env := cam.get_world_3d().environment
			print("PT3D size=%s msaa=%d scale=%.2f fps_cap=%d" % [vp.get_visible_rect().size if RenderScale.current == null else Vector2(vp.size), vp.msaa_3d, RenderScale.scale_now(), Engine.max_fps])
			print("PTCAM pitch=%.1f fov=%.1f vat_yaw_vs_view=%s exposure=%s" % [-rad_to_deg(cam.global_rotation.x), cam.fov, yaws, env.tonemap_exposure if env else -1.0])
			shots.pop_front()
			for da in OS.get_cmdline_user_args():
				if da.begins_with("--pt-dump="):                 # what stands on the board, for the artist templates
					load("res://tools/painted_trial/dump_board.gd").run(host, da.substr(10))
			if "--pt-freeze" in OS.get_cmdline_user_args():    # every candidate is photographed in the very same instant
				get_tree().paused = true
		t += delta
		frames += 1
		worst = maxf(worst, delta)
		if t >= 2.0:
			print("PTSTATS units=%d mode=%s fps=%.1f worst_ms=%.1f draw=%d prims=%d objs=%d vmem_mb=%.2f tex_mb=%.2f buf_mb=%.2f" % [units(),
				PaintedTrial.mode if PaintedTrial.mode != "" else "A", frames / t, worst * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
			t = 0.0
			frames = 0
			worst = 0.0


static func boot(host: Node) -> void:
	var a := OS.get_cmdline_user_args()
	var want := "--pt-stats" in a
	for x in a:
		want = want or x.begins_with("--pt-shots=")
	if want:
		host.add_child(Stats.new())
