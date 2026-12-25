extends SceneTree
## NOTHING LEFT UNDER A HOVERING PLATFORM (new look 2026-12-25). NOT headless (that keeps no MultiMesh places): off-screen window. On every
## offered map: every drawn thing of the pit world (columns, drills, collars, branches) within 9 m of a platform's centre that reaches
## more than 2.5 m under its deck, and anything at all that reaches more than 5 m under it.
##   --script res://tests/hover_left.gd -- --new-look [--no-hover] [maps=Y-10]        FAIL = something found (with --no-hover: the drills)


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _placed() -> bool:
	var tubes: Array = WorldLayer.active._tubes if WorldLayer.active != null else []
	var n := 0
	for t in tubes:                                   # one without a machine over it stays hidden and is never placed
		if (t["mi"] as Node3D).visible and float(t["top_y"]) > 900.0:
			return false
		n += 1 if (t["mi"] as Node3D).visible else 0
	return n > 0


func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _frames(3)
	var codes: Array = Array(MapPool.POOL3)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("maps="):
			codes = Array(a.substr(5).split(","))
	var bad := 0
	for c in codes:
		for f in DirAccess.get_files_at("res://maps4/"):
			if not (f.begins_with(str(c) + "-") and f.ends_with(".json")):
				continue
			load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/" + f}
			change_scene_to_file("res://main.tscn")
			await _frames(40)
			var m: Node = current_scene
			WorldLayer.active.sync(0.02)                  # the columns and drills take their places (off-screen the match may not run yet)
			await _frames(3)
			if not _placed():
				bad += 1
				print("FAIL %s: the columns never took their places" % f)
			var pit: Node3D = root.find_child("Pit3D", true, false)
			var found := {}
			var seen := 0
			for g in root.find_children("*", "GeometryInstance3D", true, false):
				var gi := g as GeometryInstance3D
				if not gi.is_visible_in_tree() or gi.layers == 0 or pit.is_ancestor_of(gi) or String(gi.name).begins_with("ArenaRock_") or String(gi.name).begins_with("ArenaB2_"):
					continue
				var boxes := []
				if gi is MultiMeshInstance3D:
					var mm := (gi as MultiMeshInstance3D).multimesh
					if mm == null or mm.mesh == null:
						continue
					var bb := mm.mesh.get_aabb()
					for i in range(mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
						boxes.append(gi.global_transform * mm.get_instance_transform(i) * bb)
				elif gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
					boxes.append(gi.global_transform * (gi as MeshInstance3D).mesh.get_aabb())
				for b: AABB in boxes:
					seen += 1
					if b.size.length() < 0.1 or b.size.x > 40.0 or b.size.z > 40.0 or b.size.y < 0.3:
						continue
					for n in m.sim.nodes:
						var p: Vector3 = n["pos"]
						var q := b.get_center()
						if Vector2(q.x - p.x, q.z - p.z).length() < 9.0 and b.position.y < p.y - 2.5 and (WorldLayer.active.is_ancestor_of(gi) or b.position.y < p.y - 5.0):
							var k := "%s < %s (bottom %.1f, wide %.1f)" % [gi.name, gi.get_parent().name, b.position.y - p.y, maxf(b.size.x, b.size.z)]
							found[k] = int(found.get(k, 0)) + 1
			var nd := 0
			for g in root.find_children("HoverView", "Node", true, false):
				nd = g._ids.size()
			if nd != m.sim.nodes.size() or not found.is_empty():
				bad += 1
			print("%s %s: %d drawn, %d platforms, %d shadows, left: %s" % ["ok  " if found.is_empty() and nd == m.sim.nodes.size() else "FAIL", f, seen, m.sim.nodes.size(), nd, found])
	print("HOVER LEFT DONE, %d bad" % bad)
	quit(1 if bad else 0)
