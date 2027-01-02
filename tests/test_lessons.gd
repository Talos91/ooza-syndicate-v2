extends SceneTree
## THE TUTORIAL, played by a scripted player with real pointer events (lesson_guide.gd): SKIP is "skipped" and never "completed"; the old
## tutorial's keys don't count; every wrong tap recovers; the 30 come again when they get across; the whole round ends in VICTORY and is
## no match of record; the card and SKIP cover no platform.
##   Godot --headless --path . --fixed-fps 30 -s res://tests/test_lessons.gd -- --mobile --pt-height=375 --no-account [size=812x375] [out=<dir>] [only=skip|play|end|offer] [quick=1]
##   only=offer needs a window and --offer-lessons
## With out= (a window, hd.ps1) it keeps pictures of the steps.
var failures := 0
var m
var g
var shots := {}
var worst := INF
var seen := []
var hides := {}                                       # step -> the largest share of a number the hand hid
var numbers := 0
var hides_w := {}                                     # "step (pose) word" -> the largest share of a word the hand hid
var words := {}                                       # every word measured
var probe                                             # TextProbe (loaded late)
var hand_img := {}
var ran := []                                         # the parts that came to their end (a script error ends one silently)
var T                                                 # Lessons (loaded late: the scripts name autoloads)


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(n + "="):
			return a.substr(n.length() + 1)
	return d


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in range(n):
		await process_frame
		_watch()


func real(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await frames(1)


func _watch() -> void:
	if g == null or not is_instance_valid(g) or not g.visible:
		return
	if seen.is_empty() or seen[-1] != g.step:
		seen.append(g.step)
		print("STEP  %s at %.1f s of match, %.1f s on the clock" % [g.step, m.sim.time, Engine.get_process_frames() / 30.0])
	_hides()
	for n in m.sim.nodes:                             # platforms against the card and SKIP
		if m.sim.collapsed.get(n["id"], false):
			continue
		for i in range(24):
			var p: Vector2 = m.cam.unproject_position(n["pos"] + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 7.6)
			for r in [g._card, g.skip.get_global_rect()]:
				if (r as Rect2).has_area():
					var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
					worst = minf(worst, p.distance_to(q) if not (r as Rect2).has_point(p) else -1.0)


func _hides() -> void:
	## The hand against every number on the board: the share of its screen that the hand's solid picture lies over, the worst per step.
	var h: Dictionary = g.shown
	if h.is_empty() or Engine.get_process_frames() - int(h["frame"]) > 1:
		return
	if not hand_img.has(h["pose"]):
		hand_img[h["pose"]] = Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/tutorial/%s-2-hand.png" % h["pose"]))
	var img: Image = hand_img[h["pose"]]
	var back: Transform2D = (h["xf"] as Transform2D).affine_inverse()
	for n in m.sim.nodes:
		var r: Rect2 = m.vat_count.screen_rect(n["id"], m.cam) if m.vat_count else Rect2()
		if not r.has_area():
			continue
		numbers += 1
		var k := 0
		for y in range(8):
			for x in range(12):
				var q: Vector2 = (back * (r.position + r.size * Vector2((x + 0.5) / 12.0, (y + 0.5) / 8.0))) / h["size"] + g.HAND_TIP
				if Rect2(0, 0, 1, 1).has_point(q) and img.get_pixelv(Vector2i(q * Vector2(img.get_size()))).a > 0.5:
					k += 1
		var key := "%s (%s)" % [g.step, h["pose"] if h["pose"] == "drag" else "tap"]
		hides[key] = maxf(hides.get(key, 0.0), k / 96.0)
	for id in probe.items:                             # ... and against every word as it is drawn (key names, prices, READY, the card)
		var ci = probe.items[id]["ci"].get_ref()
		if ci == null or not ci.is_inside_tree() or not ci.is_visible_in_tree():
			continue
		for d in probe.items[id]["list"]:
			if not d.has("t"):
				continue
			var w: Rect2 = ci.get_global_transform_with_canvas() * (d["r"] as Rect2)
			var k := 0
			for y in range(6):
				for x in range(30):
					var q: Vector2 = (back * (w.position + w.size * Vector2((x + 0.5) / 30.0, (y + 0.5) / 6.0))) / h["size"] + g.HAND_TIP
					if Rect2(0, 0, 1, 1).has_point(q) and img.get_pixelv(Vector2i(q * Vector2(img.get_size()))).a > 0.5:
						k += 1
			words[d["t"]] = true
			if k > 0:
				var key := "%s (%s) %s" % [g.step, h["pose"] if h["pose"] == "drag" else "tap", d["t"]]
				hides_w[key] = maxf(hides_w.get(key, 0.0), k / 180.0)


func mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e, true)


func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)


func tap(p: Vector2) -> void:
	mouse(p, true)
	await frames(1)
	mouse(p, false)
	await frames(1)


func drag(a: Vector2, b: Vector2) -> void:
	mouse(a, true)
	await frames(1)
	for i in range(1, 7):
		move(a.lerp(b, i / 6.0))
		await frames(1)
	mouse(b, false)
	await frames(1)


func at(id: int) -> Vector2:
	return m.cam.unproject_position(m.sim.nodes[id]["pos"])


func double(id: int) -> void:
	await tap(at(id))
	await tap(at(id))


func until(what: Callable, secs: float, name: String) -> bool:
	for i in range(int(secs * 30.0)):
		if what.call():
			return true
		await frames(1)
	check(false, "%s (still at %s after %.0f s)" % [name, g.step if is_instance_valid(g) else "-", secs])
	return false


func until_step(s: String, secs := 60.0) -> bool:
	return await until(func(): return g.step == s, secs, "reaches " + s)


func hand(name: String) -> void:
	## After a wrong move: nothing lost, and the hand is back 4 s after the last touch.
	if arg("quick", "") != "":
		await frames(130)
		return
	var i := 0
	while i < 150 and g.hint().is_empty() and g.quick_hint().is_empty():
		i += 1
		await frames(1)
	check(i >= 60 and i <= 126, "%s: the hand comes back after %.1f s" % [name, i / 30.0])


func shot(name: String) -> void:
	if arg("out", "") == "":
		return
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()


func open_lessons() -> void:
	m = current_scene
	check(not m.started and is_instance_valid(m.menu_layer), "HOME is open")
	var b: Button = null
	for c in m.menu_layer.find_children("*", "Button", true, false):
		if c.text == "TUTORIAL" and c.is_visible_in_tree():
			b = c
	check(b != null, "HOME has the TUTORIAL key")
	if b == null:
		return
	var r := b.get_global_rect()
	var ptpx: float = load("res://scripts/ui_kit.gd").pt_per_px(root.get_visible_rect().size)
	check(minf(r.size.x, r.size.y) * ptpx >= 43.9, "the TUTORIAL key is %.0f x %.0f pt" % [r.size.x * ptpx, r.size.y * ptpx])
	await shot("0-home")
	await tap(r.get_center())
	await frames(4)
	g = m.lesson
	check(g != null and m.started, "one tap opens the tutorial")
	for i in range(900):                              # (on a screen: the VERSUS card first)
		if not m.paused:
			break
		await frames(1)
	await frames(3)


func _run() -> void:
	var sz := arg("size", "812x375").split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	T = load("res://scripts/lessons.gd")
	probe = load("res://scripts/text_probe.gd")
	probe.on = true
	var P = load("res://scripts/progression.gd")
	var path: String = load("res://scripts/old_progress.gd").tutorial_path
	var cf := ConfigFile.new()
	cf.set_value("progress", "completed_v2", ["quick", "relays", "structures", "skills", "team"])
	cf.save(path)
	check(T.offer_due(), "a new player gets the offer; the old tutorial's keys don't count")
	change_scene_to_file("res://main.tscn")
	await frames(60)
	if arg("only", "skip") == "skip":
		await open_lessons()
		if g == null:
			return _end()
		var vp: Vector2 = root.get_visible_rect().size
		var s: Rect2 = g.skip.get_global_rect()
		check(Rect2(Vector2.ZERO, vp).encloses(s) and minf(s.size.x, s.size.y) * load("res://scripts/ui_kit.gd").pt_per_px(vp) >= 43.9, "SKIP is on the screen and >= 44 pt")
		m.restart()                                    # RESTART MATCH in the pause sheet: the tutorial again, from its start
		await frames(60)
		m = current_scene
		g = m.lesson
		check(g != null and m.started and g.step == "take1", "RESTART MATCH starts the tutorial again")
		await tap(g.skip.get_global_rect().get_center())
		await frames(60)
		check(T.has("skipped") and not T.has("completed"), "SKIP is stored as skipped, never as completed")
		check(not T.offer_due(), "after SKIP no offer comes again")
		check(current_scene.menu_layer != null and not current_scene.started, "SKIP leads HOME")
		ran.append("skip")
	if arg("only", "") == "offer":
		await _offer()
	if arg("only", "play") in ["play", "end"]:
		await _play()
	cf = ConfigFile.new()
	cf.load(path)
	check((cf.get_value("progress", "completed_v2", []) as Array).size() == 5, "the old tutorial's keys are kept")
	check(P.xp == 0 and P.history.is_empty(), "no XP and no history from the tutorial")
	_end()


func _sheet() -> Node:
	var l := current_scene.find_children("*", "ConfirmSheet", true, false)
	return l[0] if not l.is_empty() else null


func _offer() -> void:
	## A new player is asked once, on HOME; NOT NOW closes it for good, PLAY TUTORIAL opens the round.
	for i in range(300):
		if _sheet():
			break
		await frames(1)
	check(_sheet() != null and T.has("offered"), "the offer comes on HOME")
	if _sheet() == null:
		return
	await frames(20)
	await shot("0-offer")
	for b in _sheet().find_children("*", "Button", true, false):
		if b.text == "NOT NOW":
			await tap(b.get_global_rect().get_center())
			break
	await frames(30)
	check(_sheet() == null and not current_scene.started, "NOT NOW closes it")
	check(not T.offer_due(), "it never comes again")
	ran.append("offer")


func _play() -> void:
	await open_lessons()
	if g == null:
		return
	var sim = m.sim
	if arg("only", "") == "end":                       # short: straight to the last steps
		for id in [2, 3, 4]:
			sim._capture(sim.nodes[id], "A", 100.0)
		sim._capture(sim.nodes[5], "B", 50.0)
		sim.fire_relay(4)
		await frames(90)
		g._go("fall")
		await _win(sim)
		ran.append("end")
		return
	check(g.step == "take1", "it starts with TAKE")
	check(not m.hud.nav12 or not m.hud.nav12.visible, "the score bar makes room for the card")
	await frames(45)                                   # (the hand is on its way)
	await shot("1-take")
	# --- TAKE, wrong first
	await drag(at(0), at(8))
	await double(0)
	await tap(at(8))
	await frames(12)
	check(g.step == "take1" and sim.hordes.is_empty() and sim.nodes[0]["tier"] == 1 and sim.nodes[0]["build_kind"] == "", "TAKE: a far drag, a double tap and a rival tap do nothing")
	await hand("TAKE")
	await drag(at(0), at(2))
	await until_step("take2", 30.0)
	await until(func(): return not g.hint().is_empty(), 20.0, "the second move is shown")
	var h: Dictionary = g.hint()
	await drag(h["drag"][0], h["drag"][1])
	await until_step("grow", 40.0)
	# --- GROW
	await drag(at(0), at(4))
	check(g.step == "grow", "GROW: a send to the relay is not taken")
	await until(func(): return not g.hint().is_empty(), 20.0, "GROW is shown")
	await frames(14)
	await shot("2-grow")
	await double(0)
	await until_step("growing", 5.0)
	await until_step("gun", 30.0)
	check(sim.nodes[0]["tier"] == 2, "home is level 2")
	# --- SHOOT
	await double(2)
	await real(0.45)
	check(sim.nodes[2]["tier"] == 1 and sim.nodes[2]["build_kind"] == "", "SHOOT: a double tap builds nothing")
	m.hud.close_inspector()
	await real(0.45)
	await frames(3)
	m.hud.close_inspector()
	await tap(at(8))
	await hand("SHOOT")
	await shot("3-gun")
	await tap(at(2))
	await real(0.45)
	await until_step("gun_pick", 5.0)
	await until(func(): return not g.quick_hint().is_empty(), 5.0, "the launcher's slice is shown")
	await frames(14)
	await shot("3-gun-pick")
	await tap(m.hud.action_rect("MACHINEGOON").get_center())
	await until_step("building", 5.0)
	await until_step("wave", 30.0)
	await frames(150)
	await shot("3-wave")
	await until_step("walk", 60.0)
	check(sim.nodes[2]["owner"] == "A" and sim.nodes[2]["structure"] == "machinegoon", "the launcher stands and is yours (%d units)" % int(sim.nodes[2]["units"] / 5.0))
	# --- DROP: too early, then not at all, then right
	await frames(30)
	await double(4)
	check(g._said.begins_with("Not yet") and sim.nodes[4]["relay_phase"] == "", "DROP: too early says so, the relay stays")
	await until_step("drop", 60.0)
	if arg("quick", "") == "":                         # quick=1 (pictures): without the slow wrong turns
		await until(func(): return g.step == "walk", 120.0, "DROP: they get across and come again")
		check(sim.nodes[3]["owner"] == "A", "DROP: nothing is lost when they get across")
		await until_step("drop", 60.0)
	await frames(20)
	await shot("4-drop")
	var fell: float = sim.fall_losses.get("B", 0.0)
	await double(4)
	await frames(45)
	await shot("4-drop-fall")
	await until_step("fall", 20.0)
	fell = (float(sim.fall_losses.get("B", 0.0)) - fell) / 5.0
	check(fell >= 27.0, "DROP: %.0f of the 30 fell" % fell)
	await _win(sim)
	ran.append("play")
	check(worst > 0.0, "the card and SKIP never touch a platform (nearest %.0f px)" % worst)
	print("HAND  hides at most, of one number: ", hides)
	var taps := hides.keys().filter(func(k): return "tap" in k and hides[k] > 0.0)
	check(numbers > 0 and taps.is_empty(), "the tapping hand leaves the numbers readable %s" % [taps])
	print("HAND  hides at most, of one word: ", hides_w)
	var off := hides_w.keys().filter(func(k): return "(tap)" in k)
	check(["GOOKET", "RUSH", "BLITZ"].all(func(w): return words.has(w)) and off.is_empty(), "the tapping hand hides no letter of any word %s" % [off])
	var order := []
	for s in g.ORDER:
		if s in seen:
			order.append(s)
	check(order == g.ORDER, "one round, every step: %s" % [order])
	m.start_first_match()
	await frames(60)
	m = current_scene
	check(m.started and m.lesson == null and m.ais.size() == 1 and m.ai_level == "Training" and m.sim.vls_enabled and not m.hud.gated, "FIRST MATCH is a normal match against the Training AI")
	await shot("8-first-match")
	g = null


func _win(sim) -> void:
	var h := {}
	await until_step("clock", 30.0)
	await frames(75)
	await shot("5-clock")
	# --- WIN
	await until_step("attack", 30.0)
	check(sim.collapsed.get(1, false) and sim.collapsed.get(7, false), "5:00: both outer platforms are gone")
	await tap(at(6))
	await drag(at(5), at(8))
	await frames(3)
	check(g.step == "attack" and sim.hordes.is_empty(), "WIN: the wrong platform sends nothing")
	await hand("WIN")
	await shot("6-attack")
	await drag(at(3), at(8))
	await until_step("rush", 10.0)
	await frames(40)
	await shot("6-rush")
	await tap(m.hud.dock_slot_rect(0).get_center())
	await frames(3)
	check(m.hud.dock.armed == 0, "RUSH is armed by a tap")
	await tap(at(0) + Vector2(0, -60))                # beside everything: disarmed, nothing spent
	await frames(3)
	check(m.hud.dock.armed < 0 and g.step == "rush", "RUSH: a tap beside the line spends nothing")
	await frames(60)
	await tap(m.hud.dock_slot_rect(0).get_center())
	await frames(4)
	await shot("6-rush-line")
	h = g.quick_hint()
	check(h.has("tap"), "the line to tap is shown")
	if h.has("tap"):
		await tap(h["tap"])
	await until_step("blitz", 5.0)
	await frames(24)
	await shot("6-blitz")
	await tap(m.hud.dock_slot_rect(2).get_center())
	await until_step("last", 5.0)
	check(not T.has("completed"), "not completed before the win")
	await until(func(): return sim.over, 60.0, "the rival falls")
	check(sim.winner == "A" if "winner" in sim else true, "VICTORY")
	check(T.has("completed"), "the tutorial is stored as completed")
	await frames(90)
	await shot("7-end")
	var names := []
	for c in m.hud.end_panel.find_children("*", "Button", true, false):
		if c.is_visible_in_tree():
			names.append(str(c.text))
	check(names.any(func(t): return t.begins_with("FIRST MATCH")) and names.has("HOME"), "the end offers FIRST MATCH and HOME %s" % [names])


func _end() -> void:
	var want := ["skip", "play"] if arg("only", "") == "" else [arg("only", "")]
	check(ran == want, "every part ran to its end: %s of %s" % [ran, want])
	for n in shots:
		(shots[n] as Image).save_png("%s/%s.png" % [arg("out", "."), n])
	print("test_lessons: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
