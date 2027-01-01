extends SceneTree
## The menu's standing frame and kept pages (MenuFrame, Menu._keep): Godot --headless --path . --script res://tests/test_menu_pages.gd -- --no-notice --no-account --no-telemetry
var m
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool) -> void:
	if not good:
		bad += 1
	print("%s  %s" % ["ok  " if good else "FAIL", what])


func _wait(n := 30) -> void:
	for i in range(n):
		await process_frame


func _layers(when: String) -> void:
	## From the back: the room, what the page draws under the frame (HOME: the shade at the foot), the frame with the bottom bar, the page. The first HOME
	## had its shade over the bar: dark until you went to another page and back (Daniele 2027-01-02).
	_ok("%s: room, shade, frame, page lie in this order" % when, m.scene.get_index() < m.under.get_index() and m.under.get_index() < m._frame.get_index() and m._frame.get_index() < m.content.get_index())


func _key(word: String) -> Button:
	for b in m._play_pick.find_children("*", "Button", true, false):
		if b.text == word:
			return b
	return null


func _run() -> void:
	Progression.path = "user://test_menu_pages.cfg"
	ArmyPresets.path = "user://test_menu_armies.cfg"
	var main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	m = root.find_children("*", "", true, false).filter(func(n): return n.has_method("show_armies"))[0]
	_ok("the game opens on HOME", m._page == "home")
	_layers("HOME just opened")
	m._warm_done = true
	m.show_main()
	await _wait()
	var bar = m._frame.parts["bar"]["node"]
	for id in ["armies", "profile", "guide", "home"]:
		m._on_tab(id)
		_ok("%s: the frame stands in the same frame" % id, m._frame.parts.has("bar") and m._frame.parts["bar"]["node"].modulate.a == 1.0 and m._page == id)
		await _wait()
		_ok("%s: one page on the tree, whole" % id, m._old.is_empty() and m.content.modulate.a == 1.0)
		_layers(id)
	_ok("the lit key moved (the bar was drawn anew)", m._frame.parts["bar"]["node"] != bar)
	var top = null
	m._on_tab("profile")
	await _wait()
	var kept = m.content
	top = m._frame.parts["side"]["node"]
	m._on_tab("guide")
	await _wait()
	_ok("the side pipes are the same ones", m._frame.parts["side"]["node"] == top)
	m._on_tab("profile")
	await _wait()
	_ok("PROFILE comes back as it was kept", m.content == kept)
	m._on_tab("armies")
	await _wait()
	var a = m.content
	m._on_tab("home")
	await _wait()
	var f: String = "bloom" if m.faction != "bloom" else "vex"
	m.faction = f                                      # another army chosen elsewhere
	m._on_tab("armies")
	await _wait()
	_ok("another army: ARMIES is built for it", m.content != a and m._army == f)
	m._on_tab("profile")
	await _wait()
	_ok("another army: PROFILE is built anew", m.content != kept)
	kept = m.content
	m._on_tab("home")
	await _wait()
	Progression.wallet["soft"] = int(Progression.wallet["soft"]) + 7
	m._on_tab("profile")
	await _wait()
	_ok("another balance: PROFILE is built anew", m.content != kept)
	kept = m.content
	m._on_tab("home")
	await _wait()
	var was := root.size                               # the phone is unfolded while PROFILE is kept
	root.size = Vector2i(1092, 984)
	await _wait()
	m._on_tab("profile")
	await _wait()
	_ok("another screen: PROFILE is built for it", m.content != kept and absf(m._frame.parts["bar"]["node"].size.x - m.content.size.x) < 1.0)
	root.size = was
	await _wait()
	_ok("resized while open: frame and page have one size", absf(m._frame.parts["bar"]["node"].size.x - m.content.size.x) < 1.0)
	for i in range(3):                                 # quicker than the fade
		for id in ["armies", "guide", "profile", "home"]:
			m._on_tab(id)
			if i > 0:
				await process_frame
	await _wait()
	_ok("quick taps: the last one stands alone", m._page == "home" and m._old.is_empty() and m.content.modulate.a == 1.0 and m.find_children("HomeStage", "", true, false).size() == 1)
	m.show_challenges()
	await _wait()
	_ok("CHALLENGES keeps PROFILE lit in the bar", m._frame.parts.has("bar") and m._page == "challenges")
	m.bar_back()
	await _wait()
	_ok("its BACK leads home", m._page == "home")
	for id in ["home", "profile"]:                     # PLAY's selector
		m._on_tab(id)
		await _wait()
		var page = m.content
		PlayPick.test_why = ""
		PlayPick.toggle(m)
		await _wait()
		_ok("%s: PLAY opens the selector over the page" % id, is_instance_valid(m._play_pick) and m.content == page and _key("VS AI") != null and _key("ONLINE") != null and not main.started)
		PlayPick.toggle(m)
		await _wait()
		_ok("%s: PLAY again closes it, the page stands" % id, m._play_pick == null and m.content == page and m._frame.parts["bar"]["node"].visible)
	PlayPick.toggle(m)
	await _wait()
	_key("ONLINE").pressed.emit()
	await _wait()
	_ok("ONLINE: HOST and JOIN in the same plate", _key("HOST") != null and _key("JOIN") != null)
	_key("JOIN").pressed.emit()
	await _wait()
	_ok("JOIN leads to the code page", m._play_pick == null and m._join_open)
	m._close_join()
	await _wait()
	PlayPick.test_why = "No connection"
	PlayPick.toggle(m)
	await _wait()
	_ok("no connection: ONLINE is dimmed and says so", _key("ONLINE").disabled and _key("ONLINE").tooltip_text == "No connection")
	m._on_tab("guide")
	await _wait()
	_ok("another page closes it", m._play_pick == null and m._page == "guide")
	PlayPick.toggle(m)
	await _wait()
	_key("VS AI").pressed.emit()
	await _wait()
	_ok("VS AI leads to the lobby against the AI", m._play_pick == null and m._page == "setup" or m._page == "lobby")
	m.show_main()
	await _wait()
	m.show_setup()
	await _wait()
	_ok("the lobby has no bar, and lets go of HOME's rooms", not m._frame.parts.has("bar") and m._rooms["main"].kind == "" and m._rooms["pages"].kind == "")
	m.show_main()
	await _wait()
	_ok("back from it HOME stands in its room", m._frame.parts.has("bar") and m.scene.kind == "main" and m.scene.visible)
	_layers("HOME after the lobby")
	main.queue_free()                                  # a match ends: the scene, and the menu with it, is made anew
	await _wait(3)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	m = root.find_children("*", "", true, false).filter(func(n): return n.has_method("show_armies"))[0]
	_layers("HOME of a new menu")
	print("test_menu_pages: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	main.queue_free()
	await _wait(3)
	quit(1 if bad else 0)
