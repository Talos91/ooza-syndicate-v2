extends "res://tests/relay_look_shot.gd"
## EVERY RELAY MAP IN THE MATCH (2026-12-29). Windowed, only through hd.ps1:
##   --fixed-fps 30 -s res://tests/relay_maps.gd -- --no-telemetry --no-account --mobile --pt-height=390 maps=Y-01,Y-02 shots=<dir> tag=<name>
## Pictures: <tag>-<map>-1.png ready, -2.png after every relay has moved once; LOAD lines = draw calls and triangles; TAP lines = the button's tap disc in points.
## With dump=<dir> --no-batch and no pictures: the triangles of every relay part and of all that comes within its box, in five or more positions, for the overlap check in Blender.
func _mine(g: GeometryInstance3D) -> bool:
	var mat: Material = g.material_override
	return mat is ShaderMaterial and mat.shader != null and mat.shader.resource_path.get_file() in ["relay_body.gdshader", "relay_lamp.gdshader"]
func _solid(g: Node) -> bool:
	return (g is MeshInstance3D or g is MultiMeshInstance3D) and g.is_visible_in_tree() and g.layers != 0
func _label(g: GeometryInstance3D) -> String:
	var mat: Material = g.material_override
	var me: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g.multimesh != null else null
	if mat == null and me != null and me.get_surface_count() > 0: mat = me.surface_get_material(0)
	var what: String = "" if mat == null else mat.shader.resource_path.get_file() if mat is ShaderMaterial and mat.shader != null else mat.resource_name + (" see-through" if mat is BaseMaterial3D and mat.transparency != 0 else "")
	return (str(g.get_path()) + "~" + what).replace("|", "/")
func _bodies(g: GeometryInstance3D) -> Array:
	if g is MeshInstance3D: return [[g.mesh, g.global_transform]] if g.mesh != null else []
	var mm: MultiMesh = g.multimesh
	if mm == null or mm.mesh == null: return []
	var out := []
	for k in range(mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count): out.append([mm.mesh, g.global_transform * mm.get_instance_transform(k)])
	return out
var faces := {}
func _dump(name: String) -> void:
	var mine := []
	var rest := []
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		if not _solid(g): continue
		var own := _mine(g)
		var l := _bodies(g)
		for k in range(l.size()):
			(mine if own else rest).append([_label(g) + "#%d" % k, l[k][0], l[k][1], (l[k][1] as Transform3D) * (l[k][0] as Mesh).get_aabb()])
	rest = rest.filter(func(r): return mine.any(func(q): return (q[3] as AABB).grow(0.02).intersects(r[3])))
	var f := FileAccess.open("%s/%s.bin" % [_arg("dump", ""), name], FileAccess.WRITE)
	for set_ in [mine, rest]:
		for r in set_:
			var me: Mesh = r[1]
			if not faces.has(me): faces[me] = me.get_faces()
			var t: PackedVector3Array = (r[2] as Transform3D) * (faces[me] as PackedVector3Array)
			f.store_line("%s|%s|%d" % ["mine" if set_ == mine else "rest", r[0], t.size()])
			f.store_buffer(t.to_byte_array())
	f.close()
	print("DUMP ", name, " mine ", mine.size(), " rest ", rest.size())
func _run() -> void:
	root.size = Vector2i(2532, 1170)
	await _frames(3)
	var dump := _arg("dump", "") != ""
	for code in _arg("maps", "Y-07").split(","):
		want = code
		await _match("vex", "ember")
		var l: Array = m.sim.nodes.filter(func(n): return str(n["relay"]) in RelayLook.KINDS)
		for i in range(l.size()): l[i]["owner"] = "A" if i % 2 == 0 else "B"
		for n in m.sim.nodes: n["units"] = 20.0
		await _frames(120)
		for q in m.sim.nodes: MapBuilder.apply_owner(m.vis[q["id"]]["parts"], q["owner"])
		await _frames(10)
		if dump: _dump(code + "-ready")
		else: _shot(code, 1)
		for n in l:
			var disc: Array = RelayView.hit_disc(m.cam, m.sim, m.vis, n["id"], true)
			print("TAP %s node %d %s: %s, %.0f pt across, look %s" % [code, n["id"], n["relay"], disc[0], 2.0 * float(disc[1]) * UiKit.pt_per_px(root.get_visible_rect().size), m.vis[n["id"]].has("relay_look")])
			print("FIRE ", code, " ", n["id"], " ", m.sim.fire_relay(int(n["id"])))
		for i in range(600):
			await process_frame
			if dump and i in [15, 26, 32, 38, 44, 50, 56, 62, 68]: _dump("%s-f%02d" % [code, i])
			if i > 80 and l.all(func(n): return n["relay_phase"] in ["", "away"]): break
		await _frames(12)
		if dump: _dump(code + "-after")
		else: _shot(code, 2)
	print("MAPS DONE")
	quit()
func _shot(code: String, k: int) -> void:
	_whole("%s-%d" % [code, k])
var want := ""
func _arg(name: String, def: String) -> String:
	return want if name == "map" and want != "" else super(name, def)
