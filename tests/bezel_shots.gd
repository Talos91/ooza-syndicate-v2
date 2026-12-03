extends SceneTree
## SLIM BEZEL SHOTS (Daniele LOCKED the slim screen bezel 2026-12-04; References/UI direction 2026-12 - 3.0 remake/
## round-05-hud-vat-bezels/bezels/BUILD-HANDOFF-BEZELS.md). In a REAL running match (main.tscn, 1v1, phone game zoom) it
## builds a Googatling on a vat, a Laser tower and a Juicer on relays (real structure orders, the builds run to the end),
## takes a launcher node, then frames each structure (the camera target moved to it, the start zoom kept) and shoots:
##   <out>/BZ-<kind>-<map>.png = the full frame (812 x 375 pt at 2x = 1624 x 750) over a strip with its screen (4x crop).
## Per structure: BEZEL <kind> node <id> glass <w x h m> aspect <a> viewport <W x H> (<a>) OK|MISS. MISS when the structure
## was not built / has no screen, or the viewport aspect is off the glass aspect by more than 2 % (stretched digits).
##   Godot --path . --script res://tests/bezel_shots.gd --audio-driver Dummy --position -6000,-6000 -- --no-notice --no-account --pt-height=375 pw=812
##       map=Y-06 out=<dir>
var vc
var m: Node
var fails := 0
var out := ""
var code := ""


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return def


func _initialize() -> void:
	_run.call_deferred()


func _calm() -> void:
	vc.playing.clear()
	vc.flashes.clear()
	vc.cds.clear()
	for id in vc.screens:
		for k in ["IDLE", "PEEK", "ALARM", "UNDER_ATTACK", "FULL", "SENT", "HEAVY", "ARRIVED", "DEFENDED", "CAPTURE", "BUILT"]:
			vc.cds[k + "|" + str(id)] = 1e9


func _run() -> void:
	var pw := float(_arg("pw", "812"))
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 375.0
	root.size = Vector2i(int(pw * 2.0), int(ph * 2.0))
	await _frames(3)
	out = _arg("out", "")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	code = _arg("map", "Y-06")
	var path := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with(code + "-") and f.ends_with(".json"):
			path = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": _arg("faction", "vex"), "rival": _arg("rival", "ember"), "mode": "1v1", "map": path}
	change_scene_to_file("res://main.tscn")
	await _frames(90)
	m = current_scene
	vc = m.get("vat_count")
	var sim = m.sim
	var human: String = m.HUMAN
	var tw := Time.get_ticks_msec()
	while not bool(m.get("started")) and Time.get_ticks_msec() - tw < 30000:
		await process_frame
	await _secs(3.0)
	print("MATCH %s started %s human %s sim %s t=%.1f, over %s director %s online %s scen %s" % [code, str(m.get("started")), human, str(sim), float(sim.time), str(sim.over), str(m.get("director")), str(m.get("online")), str(m.get("scenario"))])
	sim = m.sim
	# test setup: neutral nodes become yours (vats for the vat + Googatling, relays for the laser / Juicer, a launcher node)
	var want := {"vat": -1, "machinegoon": -1, "laser": -1, "forge": -1, "launcher": -1}
	for n in sim.nodes:
		if n["owner"] != "" or str(n["node_kind"]) == "special":
			continue
		if str(n["relay"]) == "launcher" and want["launcher"] < 0:
			want["launcher"] = n["id"]
		elif str(n["structure"]) == "vat" and str(n["relay"]) == "" and "machinegoon" in n["buildable"]:
			if want["vat"] < 0:
				want["vat"] = n["id"]
			elif want["machinegoon"] < 0:
				want["machinegoon"] = n["id"]
		elif "laser" in n["buildable"]:
			if want["laser"] < 0:
				want["laser"] = n["id"]
			elif want["forge"] < 0:
				want["forge"] = n["id"]
	for k in want:
		if want[k] >= 0:
			var n: Dictionary = sim.nodes[want[k]]
			n["owner"] = human
			n["units"] = 5.0 if k in ["vat", "launcher"] else maxf(sim.node_cap(n), 200.0)
	await _secs(1.0)
	for k in ["machinegoon", "laser", "forge"]:
		if want[k] < 0:
			continue
		var n: Dictionary = sim.nodes[want[k]]
		n["units"] = maxf(float(n["units"]), sim.build_cost(n, k) + 5.0)
		var res: Array = sim.structure_order(human, "build", want[k], {"kind": k})
		print("BUILD %s node %d: %s" % [k, want[k], str(res)])
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		var busy := false
		for k in ["machinegoon", "laser", "forge"]:
			if want[k] >= 0 and str(sim.nodes[want[k]]["build_kind"]) != "":
				busy = true
		if not busy:
			break
		if (Time.get_ticks_msec() - t0) % 2000 < 20:
			for k in ["machinegoon", "laser", "forge"]:
				if want[k] >= 0:
					var q: Dictionary = sim.nodes[want[k]]
					print("  WAIT t=%.1f paused=%s %s node %d build '%s' timer %.1f structure %s owner %s units %.0f" % [float(sim.time), str(m.get("paused")) + " started " + str(m.get("started")), k, want[k], q["build_kind"], float(q.get("build_timer", 0)), q["structure"], q["owner"], float(q["units"])])
		await process_frame
	await _secs(1.5)
	for k in ["vat", "machinegoon", "laser", "forge", "launcher"]:
		await _shot(k, want[k])
	print("bezel_shots: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)


func _shot(kind: String, id: int) -> void:
	var sim = m.sim
	if id < 0 or not vc.screens.has(id) or (kind != "vat" and kind != "launcher" and str(sim.nodes[id]["structure"]) != kind):
		print("BEZEL %s node %d MISS (no such structure on %s: %s)" % [kind, id, code, str(sim.nodes[id]["structure"]) if id >= 0 else "-"])
		fails += 1
		return
	var vat = m.vis[id].get("vat_node")
	if vat != null and is_instance_valid(vat):
		m.cam_target = Vector3((vat as Node3D).global_position.x, m.cam_target.y, (vat as Node3D).global_position.z)
	sim.nodes[id]["units"] = 12.0 if kind != "launcher" else float(sim.nodes[id]["units"])
	await _secs(1.2)
	_calm()
	await _frames(4)
	vc.sync()
	var sz: Vector2 = vc.screen_size(id)
	var va := float(VatScreen.W) / float(VatScreen.H)
	var ga := sz.x / maxf(sz.y, 0.001)
	var ok: bool = vc.screen_shown(id) and absf(va / ga - 1.0) <= 0.02
	print("BEZEL %s node %d glass %.2f x %.2f m aspect %.3f viewport %d x %d (%.3f) %s" % [kind, id, sz.x, sz.y, ga, VatScreen.W, VatScreen.H, va,
			"OK" if ok else "MISS"])
	if not ok:
		fails += 1
	if out == "" or DisplayServer.get_name() == "headless":
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	frame.convert(Image.FORMAT_RGBA8)
	var r: Rect2 = vc.screen_rect(id, m.cam)
	var vsz: Vector2 = m.get_viewport().get_visible_rect().size
	var kx := Vector2(frame.get_size()) / vsz
	r = Rect2(r.position * kx, r.size * kx)
	frame.save_png("%s/BZ-%s-%s-full.png" % [out, kind, code])
	var sheet := Image.create(frame.get_width(), frame.get_height() + 460, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.06, 0.07, 0.08))
	sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), Vector2i.ZERO)
	if r.size.x > 2.0:
		var c := r.grow(maxf(r.size.x, r.size.y) * 0.6).intersection(Rect2(Vector2.ZERO, frame.get_size()))
		var crop := frame.get_region(Rect2i(c))
		var k := 420.0 / crop.get_height()
		crop.resize(int(crop.get_width() * k), 420, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(20, frame.get_height() + 20))
	var p := "%s/BZ-%s-%s.png" % [out, kind, code]
	sheet.save_png(p)
	print("SHOT ", p, " ", sheet.get_size())
