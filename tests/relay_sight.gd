extends SceneTree
## RELAY BUTTON IN SIGHT (new look 2026-12-25). Headless, real start camera, real meshes: how much of every relay's button pad is hidden
## by a machine (its own or a neighbour's), with a laser and with a juicer on every relay; how near the pad comes to a bridge, a platform.
##   --script res://tests/relay_sight.gd -- --new-look --pt-height=390 [pw=844] [maps=Y-06,Y-07] [out=<json>]
## FAIL = more than 2 % of a pad hidden, or a pad on a bridge / another platform.
const GRID := 24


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


func _meshes(top: Node) -> Array:
	var out := []
	var st: Array = [top]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children(true):
			st.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).is_visible_in_tree():
			out.append(n)
	return out


func _tris(top: Node) -> PackedVector3Array:
	var f := PackedVector3Array()
	for mi in _meshes(top):
		f.append_array((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_faces())
	return f


func _pads(m: Node, what: String) -> Array:
	var cam: Vector3 = (m.cam as Camera3D).global_position
	var ppt := UiKit.pt_per_px(root.get_visible_rect().size)
	var occ := []
	for n in m.sim.nodes:
		var f := _tris(m.vis[n["id"]]["vat_node"])
		if f.is_empty():
			continue
		var tm := TriangleMesh.new()
		tm.create_from_faces(f)
		occ.append([n["id"], tm])
	var out := []
	for n in m.sim.nodes:
		var b = m.vis[n["id"]].get("relay_button")
		if not b is Dictionary:
			continue
		var c: Vector3 = b["tap"]
		var all := 0
		var hid := 0
		var by := {}
		for i in range(GRID):
			for j in range(GRID):
				var o := Vector2((i + 0.5) / GRID * 2.0 - 1.0, (j + 0.5) / GRID * 2.0 - 1.0) * Rules.RELAY_PAD_R
				if o.length() > Rules.RELAY_PAD_R:
					continue
				all += 1
				var p := c + Vector3(o.x, 0.05, o.y)
				for q in occ:
					if not (q[1] as TriangleMesh).intersect_segment(cam, p).is_empty():
						hid += 1
						by[q[0]] = int(by.get(q[0], 0)) + 1
						break
		var bridge := INF
		for ei in range(m.sim.edges.size()):
			for g in [m.sim.edges[ei]["geo"]]:
				var line: Array = m.sim.deck_line(ei)
				for k in range(1, line.size()):
					var a := Vector2(line[k - 1].x, line[k - 1].z)
					var d := Vector2(line[k].x, line[k].z)
					bridge = minf(bridge, Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), a, d).distance_to(Vector2(c.x, c.z)))
		var plat := INF
		for o in m.sim.nodes:
			if o["id"] != n["id"]:
				plat = minf(plat, Vector2(o["pos"].x - c.x, o["pos"].z - c.z).length() - Rules.R)
		var disc := RelayView.hit_disc(m.cam, m.sim, m.vis, n["id"], true)
		var s: Vector2 = disc[0]
		var tapped := RelayView.button_at(m.cam, m.sim, m.vis, s, c * Vector3(1, 0, 1), true)
		out.append({"id": n["id"], "relay": n["relay"], "with": what, "hidden": snappedf(100.0 * hid / all, 0.1), "by": by, "pos": [n["pos"].x, n["pos"].z],
				"pad": [snappedf(c.x, 0.01), snappedf(c.z, 0.01)], "deg": snappedf(rad_to_deg(atan2(b["dir"].z, b["dir"].x)), 0.1), "dist": snappedf(b["dist"], 0.01), "gap": snappedf(b["gap"], 0.1),
				"bridge": snappedf(bridge - Rules.RELAY_PAD_R - Rules.W / 2.0, 0.01), "platform": snappedf(plat - Rules.RELAY_PAD_R, 0.01), "tap_pt": snappedf(disc[1] * 2.0 * ppt, 0.1),
				"screen": [snappedf(s.x * ppt, 0.1), snappedf(s.y * ppt, 0.1)], "tap_ok": tapped == n["id"], "cam": [cam.x, cam.y, cam.z]})
	return out


func _run() -> void:
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 390.0
	root.size = Vector2i(int(float(_arg("pw", "844")) * 2.0), int(ph * 2.0))
	await _frames(3)
	var codes: Array = Array(_arg("maps", "").split(",")) if _arg("maps", "") != "" else Array(MapPool.POOL3)
	var res := {}
	var bad := 0
	for c in codes:
		for f in DirAccess.get_files_at("res://maps4/"):
			if not (f.begins_with(str(c) + "-") and f.ends_with(".json")):
				continue
			load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": "res://maps4/" + f}
			change_scene_to_file("res://main.tscn")
			await _frames(40)
			var m: Node = current_scene
			res[c] = []
			for st in ["laser", "forge"]:
				var t0 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t0 < 1000:
					for n in m.sim.nodes:
						if str(n["relay"]) != "" and st in n["buildable"]:
							n["structure"] = st
							n["tier"] = 1
					await process_frame
				for r in _pads(m, st):
					res[c].append(r)
					var ok: bool = r["hidden"] <= 2.0 and r["bridge"] > 0.0 and r["platform"] > 0.0 and r["tap_ok"] and r["tap_pt"] >= 33.0
					bad += 0 if ok else 1
					print("%s %s node %d %s with %s: hidden %.0f %% by %s, pad at %.0f deg %.1f m (gap %.0f), clear of bridge %.2f platform %.2f m, tap %.0f pt %s at %s" % ["ok  " if ok else "FAIL", c, r["id"],
							r["relay"], st, r["hidden"], r["by"], r["deg"], r["dist"], r["gap"], r["bridge"], r["platform"], r["tap_pt"], r["tap_ok"], r["screen"]])
	if _arg("out", "") != "":
		FileAccess.open(_arg("out", ""), FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	print("RELAY SIGHT DONE, %d bad" % bad)
	quit(0 if bad == 0 else 1)
