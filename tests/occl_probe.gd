extends SceneTree
## HIDDEN BRIDGE probe (map-centre-view 2026-12-24). Headless. Real start camera (Board3), real structure meshes (number screens
## are part of the models), rays from the camera to a 0.25 m grid on every bridge's walkable surface (Rules.W wide, rim to rim).
##   --script res://tests/occl_probe.gd -- --pt-height=390 pw=844 maps=Y-06,Y-07 | files=res://opt/a.json [out=<json>] [dump=<dir>]
## States: start = as the match begins; tall = every node at the tallest structure it may hold (top tier: vat T3, laser T3, vat T4);
## wide = the other top-tier choice (Googatling T3, juicer T3), lower but broader. Also walk metres between all nodes (Sim paths).
const STEP := 0.25
const DECK_Y := 0.2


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


func _top(f: PackedVector3Array) -> float:
	var y := 0.0
	for v in f:
		y = maxf(y, v.y)
	return y


func _state(m: Node, choice: Dictionary) -> void:
	for n in m.sim.nodes:
		var c = choice.get(_kind(n))
		if c != null:
			n["structure"] = c[0]
			n["tier"] = c[1]


func _kind(n: Dictionary) -> String:
	return "relay" if str(n["relay"]) != "" else "special" if m_special(n) else "common"


func m_special(n: Dictionary) -> bool:
	return str(n.get("node_kind", "")) == "special"


func _measure(m: Node, label: String, dump := "") -> Dictionary:
	var cam: Vector3 = (m.cam as Camera3D).global_position
	var occ := []
	var tops := {}
	for n in m.sim.nodes:
		var f := _tris(m.vis[n["id"]]["vat_node"])
		var tm := TriangleMesh.new()
		tm.create_from_faces(f)
		var bb := AABB(f[0], Vector3.ZERO)
		for v in f:
			bb = bb.expand(v)
		occ.append([n["id"], tm, bb.grow(0.01)])
		tops[n["id"]] = [m.vis[n["id"]]["model_key"], snappedf(bb.end.y, 0.01)]
	var bridges := []
	var px := {}                                       # screen px of the hidden samples and of both deck edges (the overlay sheet)
	for ei in range(m.sim.edges.size()):
		var e: Dictionary = m.sim.edges[ei]
		var g: Dictionary = m.map["layout"]["edges"][ei]
		if g.get("joint", false):
			continue
		var line: Array = g.get("path", [g["A"], g["B"]])
		var pts := []                                  # resample the centre line at STEP
		var total := 0.0
		for i in range(1, line.size()):
			var a := Vector2(line[i - 1][0], line[i - 1][1])
			var b := Vector2(line[i][0], line[i][1])
			var d := a.distance_to(b)
			var k := maxi(1, int(ceil(d / STEP)))
			for j in range(k):
				pts.append([a.lerp(b, (j + 0.5) / k), (b - a).normalized(), d / k])
			total += d
		var hid := 0.0
		var all := 0.0
		var run := 0.0
		var worst := 0.0
		var by := {}
		var half: float = Rules.W / 2.0
		var na := int(round(Rules.W / STEP))
		var dots := []
		var edge_l := []
		var edge_r := []
		for p in pts:
			var nrm := Vector2(-p[1].y, p[1].x)
			for sd in [[edge_l, -half], [edge_r, half]]:
				var eq: Vector2 = p[0] + nrm * sd[1]
				var es: Vector2 = (m.cam as Camera3D).unproject_position(Vector3(eq.x, DECK_Y, eq.y))
				sd[0].append([snappedf(es.x, 0.1), snappedf(es.y, 0.1)])
			var row := 0
			for s in range(na):
				var q: Vector2 = p[0] + nrm * (-half + (s + 0.5) * Rules.W / na)
				var P := Vector3(q.x, DECK_Y, q.y)
				var blocked := false
				for o in occ:
					if (o[2] as AABB).intersects_segment(cam, P) and not (o[1] as TriangleMesh).intersect_segment(cam, P).is_empty():
						blocked = true
						by[o[0]] = float(by.get(o[0], 0.0)) + p[2] / na
						break
				if blocked:
					var sp: Vector2 = (m.cam as Camera3D).unproject_position(P)
					dots.append([snappedf(sp.x, 0.1), snappedf(sp.y, 0.1)])
					row += 1
			hid += p[2] * row / na
			all += p[2]
			if row * 2 >= na:
				run += p[2]
				worst = maxf(worst, run)
			else:
				run = 0.0
		px[ei] = {"l": edge_l, "r": edge_r, "hid": dots}
		var who := {}
		for k in by:
			who[k] = snappedf(100.0 * by[k] / all, 0.1)
		bridges.append({"e": ei, "a": e["a"], "b": e["b"], "ret": m.map["edges"][ei].get("retracts", false), "len": snappedf(all, 0.01),
				"hidden": snappedf(100.0 * hid / all, 0.1), "run_m": snappedf(worst, 0.1), "by": who})
	if _arg("shots", "") != "" and DisplayServer.get_name() != "headless":
		for i in range(20):
			await process_frame
		print("DRAW win ", DisplayServer.window_can_draw(), " paused ", paused, " drawn ", Engine.get_frames_drawn(), " count ", m.sim.nodes[0].get("count", "?"))
		RenderingServer.force_draw(false)
		RenderingServer.force_draw(false)
		var fn := "%s/%s-%s" % [_arg("shots", ""), m.map_path.get_file().get_basename(), label]
		root.get_texture().get_image().save_png(fn + ".png")
		print("SHOT ", fn, " ", root.get_texture().get_image().get_size())
	return {"px": px, "cam": [cam.x, cam.y, cam.z], "tops": tops, "bridges": bridges, "state": label}


func _run() -> void:
	var pw := float(_arg("pw", "844"))
	var pxs := float(_arg("pxs", "2"))
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 390.0
	root.size = Vector2i(int(pw * pxs), int(ph * pxs))
	await _frames(3)
	var files := []
	if _arg("files", "") != "":
		files = Array(_arg("files", "").split(","))
	else:
		var codes: Array = Array(_arg("maps", "").split(",")) if _arg("maps", "") != "" else Array(MapPool.POOL3)
		for c in codes:
			for f in DirAccess.get_files_at("res://maps4/"):
				if f.begins_with(str(c) + "-") and f.ends_with(".json"):
					files.append("res://maps4/" + f)
	var res := {}
	var choice := {}
	for path in files:
		load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": path}
		change_scene_to_file("res://main.tscn")
		await _frames(40)
		var m: Node = current_scene
		var t1 := Time.get_ticks_msec()                  # the opening pulse of the home vats is over
		while Time.get_ticks_msec() - t1 < 800:
			await process_frame
		var ppt := UiKit.pt_per_px(root.get_visible_rect().size)
		var pit: Rect2 = m.pit_rect()
		var vr: Rect2 = Board3.view_rect(m)
		var small := INF                                 # the smallest platform on screen, pt (its width; its height is the tap floor)
		var low := INF
		for n in m.sim.nodes:
			var c3: Camera3D = m.cam
			var np: Vector3 = n["pos"]
			small = minf(small, (c3.unproject_position(np + Vector3(Rules.R, 0, 0)) - c3.unproject_position(np - Vector3(Rules.R, 0, 0))).length() * ppt)
			low = minf(low, (c3.unproject_position(np + Vector3(0, 0, Rules.R)) - c3.unproject_position(np - Vector3(0, 0, Rules.R))).length() * ppt)
		print("FIT %s margins L %.1f R %.1f T %.1f B %.1f pt  smallest platform %.0f x %.0f pt" % [path.get_file().get_basename(), (vr.position.x - pit.position.x) * ppt,
				(pit.end.x - vr.end.x) * ppt, (vr.position.y - pit.position.y) * ppt, (pit.end.y - vr.end.y) * ppt, small, low])
		if _arg("shots", "") != "":
			for cl in m.find_children("*", "CanvasLayer", true, false):   # the board alone, no HUD
				if (cl as CanvasLayer).layer >= 0:            # (RenderScale shows the 3D itself on layer -100, the sky on -50)
					(cl as CanvasLayer).visible = false
		var r := {"start": await _measure(m, "start")}
		if choice.is_empty():                             # the tallest structure each kind of node may hold, measured on its models
			for kind in ["common", "relay", "special"]:
				var best := 0.0
				for s in Rules.NODE_BUILDS[kind]:
					var t := 4 if kind == "special" else 3
					var holder := Node3D.new()
					root.add_child(holder)
					var key := Cosmetics.key_for(s, "", t)
					var nd := MapBuilder.put(holder, key, MapBuilder.centre_lift(key), 0.0)
					var f := _tris(nd)
					print("MODEL %s %s T%d %s top %.2f m" % [kind, s, t, key, _top(f)])
					if _arg("dump", "") != "":
						var fa := FileAccess.open("%s/%s.f32" % [_arg("dump", ""), key], FileAccess.WRITE)
						fa.store_buffer(f.to_byte_array())
					if _top(f) > best:
						best = _top(f)
						choice[kind] = [s, t]
					holder.queue_free()
			print("TALLEST ", choice)
		var walk := {}                                    # Sim's own walk (doors, rings, decks) in metres, relays as they start
		for x in m.sim.nodes:
			for y in m.sim.nodes:
				if x["id"] != y["id"]:
					var rt: Array = m.sim.find_route(x["id"], y["id"])
					if rt.size() > 1:
						var cum: PackedFloat32Array = m.sim.build_path(rt)["cum"]
						walk["%d-%d" % [x["id"], y["id"]]] = snappedf(cum[cum.size() - 1], 0.01)
		r["walk"] = walk
		r["speed"] = Rules.move_speed()
		r["deck_speed"] = Rules.deck_speed()
		var wide := {"common": ["machinegoon", 3], "relay": ["forge", 3], "special": ["vat", 4]}
		for st in [["tall", choice], ["wide", wide]]:
			_state(m, st[1])
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1000:
				_state(m, st[1])
				await process_frame
			r[st[0]] = await _measure(m, st[0])
		res[path.get_file().get_basename()] = r
		for st in ["start", "tall", "wide"]:
			var line := ""
			for b in r[st]["bridges"]:
				line += "  %d-%d%s %.0f%%(%.1fm)" % [b["a"], b["b"], "r" if b["ret"] else "", b["hidden"], b["run_m"]]
			print("HID %s %s%s" % [path.get_file().get_basename(), st, line])
	if _arg("out", "") != "":
		var fo := FileAccess.open(_arg("out", ""), FileAccess.WRITE)
		fo.store_string(JSON.stringify(res, " "))
	print("OCCL DONE ", res.size())
	quit()
