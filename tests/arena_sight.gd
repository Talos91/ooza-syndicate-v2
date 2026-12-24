extends SceneTree
## ROCK, ROOTS AND SHELVES IN THE WAY (new look 2026-12-25). NOT headless (that keeps no MultiMesh places): off-screen window, real start camera: rays from the camera to every bridge (0.5 m grid, rim to rim),
## platform, relay button and to the machine on each platform up to 9 m (its number screen is part of it), against every rock, root and shelf.
##   --script res://tests/arena_sight.gd -- --new-look --pt-height=390 [maps=Y-06]        FAIL = one ray stopped, or a map without roots or shelves


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _frames(3)
	var codes: Array = Array(_arg("maps", "").split(",")) if _arg("maps", "") != "" else Array(MapPool.POOL3)
	var bad := 0
	for c in codes:
		for f in DirAccess.get_files_at("res://maps4/"):
			if not (f.begins_with(str(c) + "-") and f.ends_with(".json")):
				continue
			load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/" + f}
			change_scene_to_file("res://main.tscn")
			await _frames(40)
			var m: Node = current_scene
			var cam: Vector3 = (m.cam as Camera3D).global_position
			var rocks := []
			var count := {"ArenaRock": 0, "roots": 0, "shelves": 0}
			for g in root.find_children("Arena*", "MultiMeshInstance3D", true, false):
				var nm := String(g.name)
				if not (nm.begins_with("ArenaRock_") or nm.begins_with("ArenaB2_")):
					continue
				var mm := (g as MultiMeshInstance3D).multimesh
				count["ArenaRock" if nm.begins_with("ArenaRock_") else "roots" if nm.begins_with("ArenaB2_RT") else "shelves"] += mm.instance_count
				var faces := mm.mesh.get_faces()
				for i in range(mm.instance_count):
					var tm := TriangleMesh.new()
					var w: PackedVector3Array = (g as Node3D).global_transform * mm.get_instance_transform(i) * faces
					tm.create_from_faces(w)
					var bb := AABB(w[0], Vector3.ZERO)
					for v in w:
						bb = bb.expand(v)
					rocks.append([nm, tm, bb.grow(0.01)])
			var aims := {"bridge": [], "platform": [], "button": [], "machine": []}
			for ei in range(m.sim.edges.size()):
				var line: Array = m.sim.deck_line(ei)
				for k in range(1, line.size()):
					var a: Vector3 = line[k - 1]
					var b: Vector3 = line[k]
					var side := (b - a).cross(Vector3.UP).normalized()
					var steps := maxi(1, int(ceil(a.distance_to(b) / 0.5)))
					for s in range(steps + 1):
						for l: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
							(aims["bridge"] as Array).append(a.lerp(b, float(s) / steps) * Vector3(1, 0, 1) + side * l * Rules.W * 0.5 + Vector3(0, 0.2, 0))
			for n in m.sim.nodes:
				var p: Vector3 = n["pos"]
				for r: float in [0.0, 0.35, 0.7, 1.0]:
					for t in range(24):
						var o := Vector3(cos(TAU * t / 24.0), 0, sin(TAU * t / 24.0)) * r
						(aims["platform"] as Array).append(p + o * Rules.R + Vector3(0, 0.1, 0))
						for h: float in [2.0, 4.5, 7.0, 9.0]:
							(aims["machine"] as Array).append(p + o * 4.5 + Vector3(0, h, 0))
						if m.vis[n["id"]].get("relay_button") is Dictionary:
							(aims["button"] as Array).append((m.vis[n["id"]]["relay_button"]["tap"] as Vector3) + o * Rules.RELAY_PAD_R + Vector3(0, 0.05, 0))
			var said := ""
			var ok: bool = count["roots"] > 0 and count["shelves"] > 0
			for kind in aims:
				var hit := 0
				var by := {}
				for p in aims[kind]:
					for q in rocks:
						if (q[2] as AABB).intersects_segment(cam, p) and not (q[1] as TriangleMesh).intersect_segment(cam, p).is_empty():
							hit += 1
							by[q[0]] = int(by.get(q[0], 0)) + 1
							break
				ok = ok and hit == 0
				said += "  %s %d/%d%s" % [kind, hit, (aims[kind] as Array).size(), "" if by.is_empty() else str(by)]
			bad += 0 if ok else 1
			print("%s %s rocks %d roots %d shelves %d; rays stopped:%s" % ["ok  " if ok else "FAIL", c, count["ArenaRock"], count["roots"], count["shelves"], said])
	print("ARENA SIGHT DONE, %d bad" % bad)
	quit(0 if bad == 0 else 1)
