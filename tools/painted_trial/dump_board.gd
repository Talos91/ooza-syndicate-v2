extends RefCounted
## ARENA A (debug only, --pt-dump=<folder>): what really stands on the board, one row per drawn mesh -> board.json, and its triangles in
## world space -> mesh_<row>.bin (per surface: u32 surface, u32 count, then count x 5 floats: x y z u v) for the artist's templates.
## Reads the running match; changes nothing.

static func run(host: Node, dir: String) -> void:
	var rows := []
	for g in host.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var xfs := [gi.global_transform]
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			xfs = []
			for i in range(mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				xfs.append(gi.global_transform * mm.get_instance_transform(i))
		if mesh == null or xfs.is_empty():
			continue
		var mats := []
		var tris := 0
		var f := FileAccess.open("%s/mesh_%04d.bin" % [dir, rows.size()], FileAccess.WRITE)
		for s in range(mesh.get_surface_count()):
			var m: Material = gi.material_override
			if m == null and gi is MeshInstance3D:
				m = (gi as MeshInstance3D).get_active_material(s)
			if m == null:
				m = mesh.surface_get_material(s)
			var tex := ""
			if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture:
				tex = (m as BaseMaterial3D).albedo_texture.resource_path.get_file()
			elif m is ShaderMaterial and (m as ShaderMaterial).shader:
				tex = (m as ShaderMaterial).shader.resource_path.get_file()
			mats.append("%s|%s" % [m.resource_name if m else "-", tex])
			var a := mesh.surface_get_arrays(s)
			if a.is_empty():
				continue
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX]
			var uv = a[Mesh.ARRAY_TEX_UV]
			var order: PackedInt32Array = idx if idx != null and idx.size() > 0 else PackedInt32Array(range(vs.size()))
			tris += order.size() / 3
			var buf := PackedFloat32Array()
			for x in xfs:
				for i in order:
					var p: Vector3 = (x as Transform3D) * vs[i]
					buf.append_array([p.x, p.y, p.z, uv[i].x if uv != null and uv.size() > i else 0.0, uv[i].y if uv != null and uv.size() > i else 0.0])
			f.store_32(s)
			f.store_32(buf.size() / 5)
			f.store_buffer(buf.to_byte_array())
		f.close()
		var box: AABB = (xfs[0] as Transform3D) * mesh.get_aabb()
		rows.append({"path": str(gi.get_path()), "class": gi.get_class(), "n": xfs.size(), "tris": tris, "mats": mats, "mesh": mesh.resource_path.get_file(),
			"min": [box.position.x, box.position.y, box.position.z], "max": [box.end.x, box.end.y, box.end.z]})
	var cam: Camera3D = host.cam
	var o := cam.global_position
	var c := {"pos": [o.x, o.y, o.z], "rot_deg": [rad_to_deg(cam.global_rotation.x), rad_to_deg(cam.global_rotation.y), rad_to_deg(cam.global_rotation.z)],
		"fov": cam.fov, "keep_aspect": cam.keep_aspect, "h_offset": cam.h_offset, "v_offset": cam.v_offset, "projection": cam.projection, "size": str(cam.get_viewport().get_visible_rect().size)}
	var out := FileAccess.open(dir + "/board.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"camera": c, "time": host.sim.time, "rows": rows}, " "))
	out.close()
	print("PT dump: %d drawn meshes" % rows.size())
