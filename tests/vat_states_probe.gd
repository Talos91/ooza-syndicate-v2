extends SceneTree
## VAT SCREEN STATES PROBE (Daniele LOCKED the 10 states 2026-12-03; References/UI direction 2026-12 - 3.0 remake/
## round-05-hud-vat-bezels/vat-screens/BUILD-HANDOFF-VAT-SCREENS.md). In a REAL running match (main.tscn, 1v1, the start camera
## = phone game zoom) it drives each state from the sim and shoots it:
##   1 yours · 2 rival · 3 upgrade ready · 4 upgrading (a real upgrade; every frame of the build checks the screen is shown) ·
##   5 full · 6 under attack (a real rival send) · then the Last Stand (sim.time jumped to LAST_STAND_TIME, the match runs):
##   7 launches next · 8 its last 3 s · 9 a later wave · 10 waits (0.30.7 rule A).
## Per state: STATE <n> node <id> vs=<picked> OK|MISS, and (windowed) <out>/VS-<nn>-<map>.png = the full 1624 x 750 frame (812 x
## 375 pt at 2x) over a strip with that node's screen (4x crop) next to its target VS-<nn>.png. BLANK_DURING_BUILD = frames of
## the upgrade whose screen was not shown (must be 0). Exit 1 when a state is missed or the screen blanked.
##   Godot --path . --script res://tests/vat_states_probe.gd --audio-driver Dummy --position -6000,-6000 -- --pt-height=375 pw=812
##       map=Y-06 out=<dir> targets=<folder of VS-01..10.png>
## (a state that needs a platform this map lacks - e.g. no launch waits on Y-06 - is named MISS; run map=Y-07 for it.)

var vc
var m: Node
var fails := 0
var shots := false
var out := ""
var code := ""
var targets := ""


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
	## faces / banners off for the shot (they play over any state by design; the probe shows the state under them)
	vc.playing.clear()
	vc.flashes.clear()
	vc.cds.clear()
	for id in vc.screens:
		vc.cds["IDLE|" + str(id)] = 1e9
		vc.cds["PEEK|" + str(id)] = 1e9
		vc.cds["ALARM|" + str(id)] = 1e9
		vc.cds["UNDER_ATTACK|" + str(id)] = 1e9
		vc.cds["FULL|" + str(id)] = 1e9
		vc.cds["SENT|" + str(id)] = 1e9
		vc.cds["HEAVY|" + str(id)] = 1e9
		vc.cds["ARRIVED|" + str(id)] = 1e9
		vc.cds["DEFENDED|" + str(id)] = 1e9


func _run() -> void:
	var pw := float(_arg("pw", "812"))
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 375.0
	root.size = Vector2i(int(pw * 2.0), int(ph * 2.0))
	await _frames(3)
	out = _arg("out", "")
	targets = _arg("targets", "")
	shots = out != "" and DisplayServer.get_name() != "headless"
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	code = _arg("map", "Y-06")
	var only := _arg("states", "1,2,3,4,5,6,7,8,9,10").split(",")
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
	var st0 := float(sim.time)
	await _secs(3.0)                                      # the BOOT faces are over
	print("MATCH %s started %s, sim %.1f -> %.1f s" % [code, str(m.get("started")), st0, float(sim.time)])
	var rival := ""
	for n in sim.nodes:
		if n["owner"] != "" and n["owner"] != human:
			rival = n["owner"]
	# ---------------------------------------------------- 1-6: your side (neutral vats with a screen become yours: test setup)
	var mine := []
	var theirs := -1
	for n in sim.nodes:
		if not vc.screen_shown(n["id"]):
			continue
		if n["owner"] == human:
			mine.append(n["id"])
		elif n["owner"] != "" and theirs < 0:
			theirs = n["id"]
	for n in sim.nodes:
		if mine.size() >= 5:
			break
		if n["owner"] == "" and vc.screen_shown(n["id"]) and str(n["structure"]) == "vat" and str(n["relay"]) == "":
			n["owner"] = human
			n["units"] = 5.0
			mine.append(n["id"])
	await _secs(2.6)                                      # the CAPTURE faces of the test setup are over
	_calm()
	print("PROBE %s human %s rival %s mine %s theirs %d" % [code, human, rival, str(mine), theirs])
	var used := {}
	# 4 UPGRADING: a real upgrade, the screen checked on every frame of the build
	var s4 := -1
	for id in mine:
		var n: Dictionary = sim.nodes[id]
		n["units"] = sim.node_cap(n) * 0.95
		if sim.can_upgrade(id, human) == "":
			var res: Array = sim.structure_order(human, "upgrade", id, {})
			if bool(res[0]):
				s4 = id
				break
	used[s4] = true
	var blank := 0
	var frames := 0
	var built_mid := false
	if s4 >= 0:
		while str(sim.nodes[s4]["build_kind"]) != "" and frames < 2400:
			await process_frame
			frames += 1
			if not vc.screen_shown(s4):
				blank += 1
				var sf: Dictionary = vc.screens[s4]
				print("BLANK frame %d progress %.2f face %s valid %s vat %s" % [frames, Sim.build_progress(sim.nodes[s4]), str(sf["face"]),
						str(sf["face"] != null and is_instance_valid(sf["face"])), str(m.vis[s4].get("vat_node"))])
			if not built_mid and Sim.build_progress(sim.nodes[s4]) >= 0.55 and "4" in only:
				built_mid = true
				_calm()
				await _frames(2)
				_state(4, s4)
	print("BLANK_DURING_BUILD %s node %d: %d of %d frames (build %s)" % [code, s4, blank, frames, "done" if s4 >= 0 and str(sim.nodes[s4]["build_kind"]) == "" else "NOT RUN"])
	if "4" in only and (s4 < 0 or blank > 0 or not built_mid):
		fails += 1
	# the rest at one moment: 1 idle, 3 upgrade ready, 5 full, 6 under attack, 2 rival
	var pick := func(cond: Callable) -> int:
		for id in mine:
			if not used.has(id) and sim.nodes[id]["owner"] == human and cond.call(id):
				used[id] = true
				return id
		return -1
	var s3: int = pick.call(func(id):
		sim.nodes[id]["units"] = sim.node_cap(sim.nodes[id]) * 0.9
		return sim.can_upgrade(id, human) == "")
	var s5 := -1
	if s4 >= 0 and "5" in only:                           # FULL: the upgraded node goes on to its top tier (a second real
		var n4: Dictionary = sim.nodes[s4]                 # upgrade), then fills - full and nothing left to upgrade
		n4["units"] = sim.node_cap(n4) * 0.95
		if sim.can_upgrade(s4, human) == "" and bool(sim.structure_order(human, "upgrade", s4, {})[0]):
			var g := 0
			while str(n4["build_kind"]) != "" and g < 2400:
				await process_frame
				g += 1
				if not vc.screen_shown(s4):
					blank += 1
		n4["units"] = sim.node_cap(n4)
		print("FULL node %d tier %d can_upgrade '%s' blank %d" % [s4, int(n4["tier"]), sim.can_upgrade(s4, human), blank])
		if sim.can_upgrade(s4, human) != "":
			s5 = s4
	if s5 < 0:
		s5 = pick.call(func(id):
			var n: Dictionary = sim.nodes[id]
			var u: float = n["units"]
			n["units"] = sim.node_cap(n)
			if sim.can_upgrade(id, human) != "":
				return true
			n["units"] = u
			return false)
	var s1: int = pick.call(func(id):
		sim.nodes[id]["units"] = 5.0
		return true)
	var s6: int = pick.call(func(id):
		sim.nodes[id]["units"] = 3.0
		return true)
	if s6 >= 0 and theirs >= 0:
		sim.nodes[theirs]["units"] = maxf(float(sim.nodes[theirs]["units"]), 40.0)
		var h: Dictionary = sim.send(theirs, s6, 0.5)
		print("ATTACK send %d -> %d: %s" % [theirs, s6, "a real line" if not h.is_empty() else "no route"])
	await _secs(0.5)
	_calm()
	await _secs(0.3)
	for pair in [[1, s1], [2, theirs], [3, s3], [5, s5], [6, s6]]:
		if str(pair[0]) in only:
			if pair[0] == 6:                              # the blink's ON half
				while fmod(vc._clock * vc.BLINK_HZ, 1.0) >= 0.5:
					await process_frame
				await _frames(1)
			_state(pair[0], pair[1])
	# ---------------------------------------------------- 7-10: the Last Stand, the match running
	if not ("7" in only or "8" in only or "9" in only or "10" in only):
		_end()
		return
	sim.time = Rules.LAST_STAND_TIME - 0.5
	var t0 := Time.get_ticks_msec()
	var got := {}
	Engine.time_scale = 2.0
	while Time.get_ticks_msec() - t0 < 240000 and got.size() < 4 and not sim.over:
		await process_frame
		var tiers: Dictionary = vc.danger_tiers()
		for id in tiers:
			if not vc.screens.has(id) or not vc.screen_shown(id):
				continue
			var vs := int(vc.screens[id].get("vs", 0))
			var fr := float((vc.screens[id]["vp"] as VatScreen).look.get("frac", 1.0))
			if vs in [7, 8, 9] and not got.has(vs) and not vc.playing.has(id) and (vs == 8 or fr <= 0.7):   # (a bar part drained)
				got[vs] = id
				_state(vs, id)
		if not got.has(10):
			for n in sim.nodes:
				var id: int = n["id"]
				if vc.screens.has(id) and int(vc.screens[id].get("vs", 0)) == 10 and vc.screen_shown(id) and not vc.playing.has(id):
					got[10] = id
					_state(10, id)
					break
		if got.size() < 4:
			_calm()
	Engine.time_scale = 1.0
	for k in [7, 8, 9, 10]:
		if not got.has(k) and str(k) in only:
			print("STATE %d node -1 vs=- MISS (%s: not seen by %.0f s)" % [k, code, float(sim.time)])
			fails += 1
	_end()


func _end() -> void:
	print("vat_states_probe: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)


func _state(want: int, id: int) -> void:
	if id < 0 or not vc.screens.has(id):
		print("STATE %d node %d vs=- MISS (no node for it on %s)" % [want, id, code])
		fails += 1
		return
	vc.sync()
	var vs := int(vc.screens[id].get("vs", 0))
	var ok := vs == want
	print("STATE %d node %d vs=%d %s text '%s' look %s" % [want, id, vs, "OK" if ok else "MISS", vc.screens[id]["text"],
			_brief((vc.screens[id]["vp"] as VatScreen).look)])
	if not ok:
		fails += 1
	if not shots:
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	var r: Rect2 = vc.screen_rect(id, m.cam)
	var vsz: Vector2 = m.get_viewport().get_visible_rect().size   # (the stretch: viewport units -> image px)
	var kx := Vector2(frame.get_size()) / vsz
	r = Rect2(r.position * kx, r.size * kx)
	var sheet := Image.create(frame.get_width(), frame.get_height() + 460, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.06, 0.07, 0.08))
	frame.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), Vector2i.ZERO)
	if r.size.x > 2.0:                                    # a ring round the node on the frame
		var g := r.grow(6.0)
		for t in range(3):
			var gg := g.grow(t)
			for x in range(int(gg.position.x), int(gg.end.x)):
				for y in [int(gg.position.y), int(gg.end.y)]:
					if x >= 0 and y >= 0 and x < frame.get_width() and y < frame.get_height():
						sheet.set_pixel(x, y, Color(1, 1, 1))
			for y in range(int(gg.position.y), int(gg.end.y)):
				for x in [int(gg.position.x), int(gg.end.x)]:
					if x >= 0 and y >= 0 and x < frame.get_width() and y < frame.get_height():
						sheet.set_pixel(x, y, Color(1, 1, 1))
		var c := r.grow(maxf(r.size.x, r.size.y) * 0.3).intersection(Rect2(Vector2.ZERO, frame.get_size()))
		var crop := frame.get_region(Rect2i(c))
		var k := 420.0 / crop.get_height()
		crop.resize(int(crop.get_width() * k), 420, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(20, frame.get_height() + 20))
	var tp := "%s/VS-%02d.png" % [targets, want]
	if targets != "" and FileAccess.file_exists(tp):
		var ti := Image.load_from_file(tp)
		ti.convert(Image.FORMAT_RGBA8)
		var k2 := 420.0 / ti.get_height()
		ti.resize(int(ti.get_width() * k2), 420, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(ti, Rect2i(Vector2i.ZERO, ti.get_size()), Vector2i(sheet.get_width() - ti.get_width() - 20, frame.get_height() + 20))
	var p := "%s/VS-%02d-%s.png" % [out, want, code]
	sheet.save_png(p)
	print("SHOT ", p, " ", sheet.get_size())


static func _brief(l: Dictionary) -> String:
	var o := {}
	for k in ["mode", "vs", "frac", "pts", "secs", "frame_w", "stripes"]:
		if l.has(k):
			o[k] = l[k]
	return str(o)
