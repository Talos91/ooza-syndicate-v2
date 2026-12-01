extends SceneTree
## VAT SCREEN PROBE (0.30.5 AI screens on the models' own glass): per map, in a running match at the Board3 start camera:
##   PANEL_SCAN  nodes that would be a floating count panel anywhere in the tree (count_screen nodes / the old slot script,
##               any Label3D / Sprite3D / billboard, any 3D geometry under VatCount): must be 0;
##   NO_SCREEN   nodes whose structure model has no screen mesh (nothing shows their count);
##   DIGIT       the count digit height in pt on every node (min = the far node), must be >= 12.5 pt at count size x1.0;
##   REACT       the reaction log after `secs` of play (wired to the live match, not only forced);
## and, windowed (not --headless), HD shots at the phone size: counts, a face pop, CAPTURED, UNDER_ATTACK.
##   Godot --path . --script res://tests/vat_screen_probe.gd --audio-driver Dummy --position -6000,-6000 -- --pt-height=390 pw=844
##       maps=R-01,Z-01 out=<dir> secs=40 [mode=demo]
## Exit 1 when a scan finds a panel node or a default digit is under 12.5 pt.
const FLOOR_PT := 12.5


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


static func panel_scan(root_node: Node) -> Array:
	## Every node that is (or would be) a floating COUNT panel: the old count_screen nodes / slot script, any 3D geometry under
	## VatCount, and any VISIBLE Label3D whose text is a count ("12", "?", "??", "-24"); [] = none.
	var out := []
	for n in _all(root_node):
		var sc = n.get_script()
		var sp: String = sc.resource_path if sc is Script else ""
		var why := ""
		if String(n.name).to_lower().contains("count_screen") or sp.ends_with("slot_count_screen.gd"):
			why = "count_screen"
		elif n is Node3D and String(n.get_path()).contains("/VatCount/"):
			why = "3D under VatCount"
		elif n is Label3D and (n as Label3D).is_visible_in_tree() and _is_count((n as Label3D).text):
			why = "Label3D count '%s'" % (n as Label3D).text
		if why != "":
			out.append("%s (%s)" % [str(n.get_path()), why])
	return out


static func other_3d_text(root_node: Node) -> Array:
	## Every VISIBLE Label3D / billboard sprite that is not a count (listed in the report, not failed): [path, text, script].
	var out := []
	for n in _all(root_node):
		if (n is Label3D or n is SpriteBase3D) and (n as Node3D).is_visible_in_tree():
			var owner_sc = n.get_parent().get_script() if n.get_parent() else null
			var t: String = (n as Label3D).text if n is Label3D else "(sprite)"
			out.append("%s '%s' %s" % [String(n.name), t, (owner_sc as Script).resource_path.get_file() if owner_sc is Script else String(n.get_parent().name)])
	return out


static func _is_count(t: String) -> bool:
	var s := t.strip_edges().trim_prefix("-").trim_prefix("+")
	return s != "" and (s.is_valid_int() or s == "?" or s == "??")


static func _all(root_node: Node) -> Array:
	var out := []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		for c in n.get_children(true):
			stack.append(c)
	return out


func _run() -> void:
	var pw := float(_arg("pw", "844"))
	var ph := UiKit.test_pt_h if UiKit.test_pt_h > 0.0 else 390.0
	root.size = Vector2i(int(pw * 2.0), int(ph * 2.0))
	await _frames(3)
	var out := _arg("out", "")
	var shots := out != "" and DisplayServer.get_name() != "headless"
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var secs := float(_arg("secs", "30"))
	var fails := 0
	for code in Array(_arg("maps", "R-01,Z-01").split(",")):
		var path := ""
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(str(code) + "-") and f.ends_with(".json"):
				path = "res://maps4/" + f
		if path == "":
			print("PROBE %s: no map file" % code)
			fails += 1
			continue
		load("res://scripts/main.gd").relaunch = {"faction": _arg("faction", "vex"), "rival": _arg("rival", "ember"), "mode": "1v1", "map": path}
		change_scene_to_file("res://main.tscn")
		await _frames(90)
		var m: Node = current_scene
		var vc = m.get("vat_count")
		if vc == null:
			print("PROBE %s: no vat_count" % code)
			fails += 1
			continue
		var scan := panel_scan(root)
		print("PANEL_SCAN %s %d%s" % [code, scan.size(), (" " + str(scan)) if not scan.is_empty() else ""])
		if not scan.is_empty():
			fails += 1
		print("OTHER_3D_TEXT %s %s" % [code, str(other_3d_text(root))])
		var ns: Dictionary = vc.no_screen()
		print("NO_SCREEN %s %d %s" % [code, ns.size(), str(ns)])
		var lo := INF
		var far := -1
		var hi := 0.0
		for id in vc.screens:
			var p: float = vc.digit_pt_at(id, m.cam)
			if p <= 0.0:
				continue
			if p < lo:
				lo = p
				far = id
			hi = maxf(hi, p)
		print("DIGIT %s min %.1f pt (far node %d) max %.1f pt  glass %s m  nodes %d  pitch %.0f" % [code, lo, far, hi,
				str(vc.screen_size(far)), vc.screens.size(), float(m.cam_pitch)])
		if lo < FLOOR_PT:
			fails += 1
		var human: String = m.HUMAN
		var mine := -1
		var theirs := -1
		for n in m.sim.nodes:
			if not vc.screen_shown(n["id"]):
				continue
			if n["owner"] == human and mine < 0:
				mine = n["id"]
			elif n["owner"] != "" and n["owner"] != human and theirs < 0:
				theirs = n["id"]
		if shots:
			await _secs(3.0)                              # the BOOT faces are over: counts
			_shot(out, code, "1-counts")
			vc.cds.clear()
			vc.started.clear()
			vc.react(mine, "PEEK")
			vc.react(theirs, "POWER_BAD", {"state": "dizzy", "anim": "spin", "symbol": "fx_swirl"})
			await _secs(0.5)
			_shot(out, code, "2-face-pop")
			await _secs(1.5)
			vc.playing.clear()
			vc.cds.clear()
			vc.started.clear()
			vc.on_capture(mine, human, "")
			vc.react(theirs, "UNDER_ATTACK")
			await _secs(0.6)
			_shot(out, code, "3-captured-underattack")
			await _secs(1.2)
			_shot(out, code, "4-after-banners-faces")
			print("SHOT_NODES %s mine %d theirs %d far %d" % [code, mine, theirs, far])
		var t0: float = m.sim.time
		while float(m.sim.time) - t0 < secs:
			await _frames(10)
		var kinds := {}
		for l in vc.log_:
			kinds[l[2]] = int(kinds.get(l[2], 0)) + 1
		print("REACT %s %d starts in %.0f s: %s" % [code, vc.log_.size(), float(m.sim.time), str(kinds)])
		scan = panel_scan(root)
		print("PANEL_SCAN_LATE %s %d" % [code, scan.size()])
		if not scan.is_empty():
			fails += 1
	print("vat_screen_probe: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)


func _shot(out: String, code: String, what: String) -> void:
	var img := root.get_texture().get_image()
	var p := "%s/%s-%s.png" % [out, code, what]
	img.save_png(p)
	print("SHOT ", p, " ", img.get_size())
