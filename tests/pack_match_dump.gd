extends SceneTree
## What a match really draws, written down for tests/pack_check.py, which compares the project with an exported pack.
## Two moments: the first drawn frame of the match and 45 frames later. Of each: the picture, and a line per visible mesh (its size in
## vertices, its materials, their shader and their textures with sizes). `--fixed-fps 30` makes both runs the same.
## Godot --fixed-fps 30 --path . --script res://tests/pack_match_dump.gd -- --map=res://maps4/... --seed=7 --demo --ff=40 dump=<dir>/<name>
var m: Node
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dump="):
			out = a.substr(5)
	_run.call_deferred()


func _run() -> void:
	seed(7)
	m = (load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene).instantiate()
	root.add_child(m)
	current_scene = m
	var guard := 0
	while MapBatch.current == null and guard < 900:      # the frame the map's pieces are merged in, looked at as soon as it is drawn
		await RenderingServer.frame_post_draw
		guard += 1
	_dump("first")
	for i in range(45):
		await process_frame
	await RenderingServer.frame_post_draw
	_dump("later")
	quit()


func _tex(t) -> String:
	if t == null:
		return "none"
	if not t is Texture2D:
		return (t as Object).get_class()
	var p: String = (t as Texture2D).resource_path
	return "%s %dx%d" % [p if not p.contains("::") else "inside", (t as Texture2D).get_width(), (t as Texture2D).get_height()]


func _mat(mt: Material) -> String:
	if mt == null:
		return "NO MATERIAL"
	var s := mt.get_class()
	if mt is ShaderMaterial:
		var sh: Shader = (mt as ShaderMaterial).shader
		if sh == null:
			return s + " NO SHADER"
		s += " " + (sh.resource_path if not sh.resource_path.contains("::") else "inside")
		for u in sh.get_shader_uniform_list():
			var v = (mt as ShaderMaterial).get_shader_parameter(u["name"])
			if v is Texture:
				s += " %s=%s" % [u["name"], _tex(v)]
	elif mt is BaseMaterial3D:
		for k in ["albedo_texture", "normal_texture", "metallic_texture", "roughness_texture", "emission_texture"]:
			var v = mt.get(k)
			if v != null:
				s += " %s=%s" % [k, _tex(v)]
	return s


func _dump(when: String) -> void:
	root.get_texture().get_image().save_png("%s-%s.png" % [out, when])
	var lines := {}
	var roads := 0
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi.layers == 0:
			continue
		var mesh: Mesh = null
		var many := 1
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
			if mesh == null and (gi as MeshInstance3D).name != "":
				lines["%s without a mesh: %s" % [gi.get_class(), gi.get_parent().name]] = 1
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
			many = (gi as MultiMeshInstance3D).multimesh.visible_instance_count
		if mesh == null or many == 0 or mesh is ImmediateMesh:
			continue
		for s in range(mesh.get_surface_count()):
			var mt: Material = gi.material_override
			if mt == null and gi is MeshInstance3D:
				mt = (gi as MeshInstance3D).get_active_material(s)
			elif mt == null:
				mt = mesh.surface_get_material(s)
			var vc := (mesh as ArrayMesh).surface_get_array_len(s) if mesh is ArrayMesh else 0
			var line := "%s %d vertices | %s" % [mesh.get_class(), vc, _mat(mt)]
			lines[line] = int(lines.get(line, 0)) + 1
	if MapBatch.current != null:
		roads = MapBatch.current._dirty.size()
		if roads > 0:
			lines["PIECES NOT BUILT YET: %d merged meshes (roads, piers) are missing from this frame" % roads] = roads
	var f := FileAccess.open("%s-%s.txt" % [out, when], FileAccess.WRITE)
	var keys := lines.keys()
	keys.sort()
	for k in keys:
		f.store_line("%s x%d" % [k, lines[k]])
	f.close()
	print("DUMP ", when, " ", keys.size(), " kinds, not built ", roads)
