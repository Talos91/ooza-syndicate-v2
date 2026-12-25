extends SceneTree
## Style P1 HUD shots + checks (windowed, hidden desktop): a real Y-07 FERRY match, NULL vs EMBER (the targets' armies).
##   A = playing + CATCH-UP; B = node card open (a neutral vat) + the Last Stand line + GHOST armed.
## It also prints the HUD's real-pt rects (the plates 82 x 86, every tap >= 44 pt) and the map's tappable nodes under the HUD.
## Godot --path . --script res://tests/hud_p1_shots.gd --audio-driver Dummy --position -6000,-6000 --resolution 1624x750
##     -- --mobile --no-notice --no-telemetry --no-account --pt-height=375 out=<dir> tag=812 [--hud-12]
var m: Node
var out := ""
var tag := ""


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


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _shot(name: String) -> void:
	await _frames(3)
	var img := root.get_texture().get_image()
	img.save_png(out.path_join("%s-%s.png" % [name, tag]))
	print("SHOT ", name, " ", img.get_size())


func _freeze() -> void:
	## The targets' moment: 01:29, GHOST + FOG ready, the ultimate charging.
	var h: String = m.hud.human
	m.sim.time = 89.0
	m.sim.skill_cd[h] = {"active": 0.0, "map": 0.0}
	m.sim.ult_charge[h] = 0.55
	m.sim.ult_since[h] = 100.0                    # the charge is capped by since / min time


func _run() -> void:
	out = _arg("out", "user://")
	tag = _arg("tag", "812")
	DirAccess.make_dir_recursive_absolute(out)
	var map := ""
	for f in DirAccess.get_files_at("res://maps4"):
		if f.begins_with("Y-07") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": _arg("faction", "null"), "rival": _arg("rival", "ember"), "mode": "1v1",
			"map": map, "colour": "faction"}
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _wait(5.0)
	m.ais.clear()
	m.paused = false
	var hud = m.hud
	var vp: Vector2 = root.get_visible_rect().size
	var ppt := UiKit.pt_per_px(vp)
	print("HUDP1 on=%s vp %s px = %.1f x %.1f pt" % [HudP1.on(), vp, vp.x * ppt, vp.y * ppt])
	# --- scene A: playing + CATCH-UP
	_freeze()
	hud.p1_force_status = "catchup"
	await _wait(0.6)
	_freeze()
	await _shot("A")
	for sl in hud.dock.slots:
		print("HUDP1 slot %d id=%s cd=%.1f frac=%.2f ready=%s level=%.2f" % [sl.index, sl.id, sl.cd, sl.frac, sl.is_ready, Hud12.vial_level(sl)])
	# --- the rects (real pt) and the taps
	var rects := {}
	if hud.nav12:
		rects["top bar"] = Rect2(hud.nav12.position * ppt, hud.nav12.size * ppt)
		for i in range(2):
			var fr: Rect2 = HudP1.face_rect(i, hud.nav12.over)
			var fk: float = hud.nav12.size.x / HudP1.BAR.x
			rects["portrait %d" % i] = Rect2((hud.nav12.position + fr.position * fk) * ppt, fr.size * fk * ppt)
	var worst := INF
	for b in [hud.pause_button, hud.music_button, hud.debug_button, hud.chat_button]:
		if b != null and b.visible:
			var r := Rect2(b.global_position * ppt, b.size * ppt)
			rects["key " + str(b.get_meta("h40", "?"))] = r
			worst = minf(worst, minf(r.size.x, r.size.y))
	for sl in hud.dock.slots:
		var r := Rect2((sl as Control).global_position * ppt, (sl as Control).size * ppt)
		rects["plate %d" % sl.index] = r
		worst = minf(worst, minf(r.size.x, r.size.y))
	for k in rects:
		var r: Rect2 = rects[k]
		print("HUDP1 RECT %-10s %.1f x %.1f pt at (%.1f, %.1f)" % [k, r.size.x, r.size.y, r.position.x, r.position.y])
	print("HUDP1 TAPS min %.1f pt (%s)" % [worst, "PASS" if worst >= 44.0 - 0.05 else "FAIL"])
	# the map's tappable nodes: none under a HUD piece (the node's centre, + its 22 pt tap radius)
	var under := 0
	var nodes := 0
	for n in m.sim.nodes:
		if n.get("node_kind", "") == "junction":
			continue
		nodes += 1
		var q: Vector2 = m.cam.unproject_position(n["pos"]) * ppt
		for k in rects:
			var r: Rect2 = rects[k]
			if r.grow(0.0).has_point(q):
				under += 1
				print("HUDP1 NODE UNDER %s: node %d at (%.1f, %.1f) pt" % [k, n["id"], q.x, q.y])
			elif r.grow(22.0).has_point(q):
				print("HUDP1 node %d within 22 pt of %s (centre clear)" % [n["id"], k])
	print("HUDP1 NODES %d, centres under the HUD %d (%s)" % [nodes, under, "PASS" if under == 0 else "FAIL"])
	# --- scene B: node card (a neutral vat on screen) + Last Stand line + GHOST armed
	var pick := -1
	var best := INF
	for n in m.sim.nodes:
		if n.get("node_kind", "") == "junction" or str(n["owner"]) != "" or str(n.get("relay", "")) != "":
			continue
		var q: Vector2 = m.cam.unproject_position(n["pos"])
		var d := q.distance_to(Vector2(vp.x * 0.3, vp.y * 0.55))
		if Rect2(Vector2.ZERO, vp).grow(-60.0).has_point(q) and d < best:
			best = d
			pick = n["id"]
	print("HUDP1 card node ", pick)
	_freeze()
	hud.p1_force_status = "LAST STAND · 0:42"
	if pick >= 0:
		hud.inspect(pick, m.cam)
	await _wait(0.5)
	hud.dock.armed = 0
	_freeze()
	await _wait(0.3)
	var card = hud.inspector.get_meta("card") if is_instance_valid(hud.inspector) else null
	if card:
		print("HUDP1 RECT card       %.1f x %.1f pt at (%.1f, %.1f)" % [card.size.x * ppt, card.size.y * ppt, card.global_position.x * ppt, card.global_position.y * ppt])
	await _shot("B")
	quit()
