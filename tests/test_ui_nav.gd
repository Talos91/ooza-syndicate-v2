extends Node
## Every tab of the bottom bar, touched once from every page that shows the bar, lands on its page; BACK (the top bar's
## on phones, the title row's link on desktop) lands on the page the meta pages were opened from (Daniele's 0.22.0 test:
## "tapping HOME in the bottom tab bar doesn't go back to home, it just highlights the button"; "the BACK in LEADERBOARD
## just reloads the leaderboard"). Touches go through Input as a phone's browser delivers them (emulate_mouse_from_touch).
##   Godot --path . --resolution 1280x720 res://tests/test_ui_nav.tscn -- --no-notice --no-account
##   Godot --path . --resolution 1136x640 res://tests/test_ui_nav.tscn -- --mobile --no-notice --no-account
## (NOT --headless: the headless display server routes no input.) Exit code 0 = all passed.

const TAB_PAGE := {"home": "home", "play": "play", "armies": "armies", "campaign": "campaign", "profile": "profile", "guide": "guide"}
# Round 04 (old-screens): setup_advanced (RULES) is a modal sheet over MATCH SETUP now - its dim covers the tab bar
# (OLD-03), so the tabs are not tapped from it.
const FROM := ["main", "play", "armies", "chapters", "factions", "maps", "setup", "seats", "profile", "challenges",
		"leaderboard", "history", "account", "options", "settings", "help", "online"]
var m
var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _tap(c: Control) -> void:
	# window pixels: the page's own scale, then the viewport's stretch (touches arrive in window coordinates)
	var p: Vector2 = c.get_viewport().get_screen_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0))
	for pressed in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = pressed
		Input.parse_input_event(t)
		await _frames(2)
	await _frames(6)                                    # the flash frame, then the page


func _settle() -> void:
	## A page that loads (LEADERBOARD, MATCH HISTORY) rebuilds itself when its answer comes back: tap after that, not during.
	await _frames(3)
	for i in range(120):
		if str(m.get("_board_state")) != "loading" and str(m.get("_history_state")) != "loading":
			break
		await _frames(1)
	await _frames(2)


func _find_back(n: Node) -> Control:
	## A visible BACK key anywhere under n (45B: the keys sit on the page's Stage).
	for c in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and str(c.text).contains("BACK"):
			return c
		var d := _find_back(c)
		if d != null:
			return d
	return null


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	var tabs_seen := 0
	for from in FROM:
		for tab in TAB_PAGE:
			m.call("show_" + from)
			await _settle()
			if not is_instance_valid(m.nav_bar) or not m.nav_bar.buttons.has(tab):
				continue                                # a phone's slim sub-page: no tab bar (BACK only)
			tabs_seen += 1
			await _tap(m.nav_bar.buttons[tab])
			check(m._page == TAB_PAGE[tab], "from %s, one tap on %s lands on %s (got %s)" % [from, tab.to_upper(), TAB_PAGE[tab], m._page])
	check(tabs_seen >= 16, "the tab bar was there to tap (%d taps)" % tabs_seen)   # 4 tabs (GUIDE) since 2026-11-05
	# BACK: a page opened from another goes back where it came from (Daniele's 0.22.0 test). 45B: the remake keeps a BACK key
	# on MATCH SETUP and JOIN only (sizes.json); LEADERBOARD / ACCOUNT / CHALLENGES / SETTINGS go back through the page's
	# own way back (shell_back: Android back / Esc), and their PROFILE sub-tabs / the nav (checked above).
	for path in [["main", "setup"], ["main", "options"], ["main", "settings"], ["profile", "leaderboard"], ["profile", "account"], ["armies", "challenges"]]:
		for p in path:
			m.call("show_" + p)
			await _settle()
		var back: Control = null
		if is_instance_valid(m.top_bar):
			back = _find_back(m.top_bar)
		if back == null:
			back = _find_back(m.content)
		if back != null:
			await _tap(back)
		elif m.shell_back.is_valid():
			m.bar_back()
			await _frames(6)
		else:
			check(false, "a way back from %s" % " > ".join(path))
			continue
		var want: String = TAB_PAGE.get(path[path.size() - 2], path[path.size() - 2])
		if path[path.size() - 2] == "main":
			want = "home"
		check(m._page == want, "%s: %s lands on %s (got %s)" % [" > ".join(path), "one tap on BACK" if back != null else "back", want, m._page])
	await _count_size_stepper()
	await _settings_gear()
	# OOZE 3.0 (WP4): BRAWL 1v1 only, no LAB screen
	check(m.MODES_OFFERED == ["1v1"], "3.0: the menu offers 1v1 only (%s)" % [m.MODES_OFFERED])
	check(m._pool_modes() == ["1v1"], "3.0: the map picker's mode chips = 1v1 only (%s)" % [m._pool_modes()])
	check(m.mode == "1v1", "3.0: the match setup's mode is 1v1 (%s)" % m.mode)
	check(main.find_children("*", "", true, false).all(func(c): return not str(c.get_script().resource_path if c.get_script() else "").ends_with("lab_menu.gd")),
			"3.0: no LAB screen in the tree")
	print("test_ui_nav: ", "PASS" if failures == 0 else "%d FAILED" % failures, " (%d tab taps)" % tabs_seen)
	get_tree().quit(1 if failures > 0 else 0)


func _key(label_prefix: String) -> Control:
	for c in m.content.find_children("*", "Control", true, false):
		if str(c.name).begins_with(label_prefix):
			return c
	return null


func _settings_gear() -> void:
	## SETTINGS (Daniele 2026-12-28): the gear on HOME and in a page's bar opens the page; every key changes the value PAUSE > SETTINGS shows
	## too (SettingsRows), and every value is read back from the file as after a reload.
	for from in ["main", "armies"]:
		m.call("show_" + from)
		await _settle()
		var gear: Control = _key("SettingsGear")
		if gear == null and is_instance_valid(m.top_bar):
			gear = m.top_bar.find_child("SettingsGear", true, false)
		check(gear != null, "%s: the bar has the SETTINGS gear" % from)
		if gear != null:
			await _tap(gear)
			check(m._page == "settings", "%s: one tap on the gear opens SETTINGS (page %s)" % [from, m._page])
	m.show_settings()
	await _settle()
	Sfx.set_on(true)
	Music.set_on(true)
	PerfProfile.set_mode("auto")
	for id in ["fps", "detail", "graphics", "volume", "match_music", "music", "sound"]:      # (sound and music OFF grey their volume, LOW RES the frame rate)
		var row: Dictionary = SettingsRows.rows()[id]
		var was: int = SettingsRows.picked(row)
		var want: int = (was + 1) % row["opts"].size()
		m.show_settings()
		await _settle()
		var key := _setting_key({"fps": "Frame rate", "detail": "Detail", "graphics": "Graphics", "volume": "Volume", "match_music": "Match music", "music": "Music", "sound": "Sound"}[id], str(row["opts"][want][0]))
		check(key != null, "SETTINGS has a key for %s %s" % [row["name"], row["opts"][want][0]])
		if key != null:
			await _tap(key)
		Sfx._volume = -1                                   # (as after a reload: read from the file again)
		Music._volume = -1
		PerfProfile._mode = ""
		PerfProfile._level = ""
		if id == "detail":
			Rules.low_detail = false
		var now: Dictionary = SettingsRows.rows()[id]
		check(SettingsRows.picked(now) == want, "%s: %s -> %s, kept across a reload (got %s)" % [row["name"], row["now"], row["opts"][want][0], now["now"]])
		check(SettingsRows.pause_key(now, func(): pass)[0].begins_with(str(row["name"]) + ": "), "%s: PAUSE shows the same (%s)" % [row["name"], SettingsRows.pause_key(now, func(): pass)[0]])
	PerfProfile.set_mode("auto")
	PerfProfile.set_fps("auto")
	PerfProfile.set_detail(false)


func _setting_key(label: String, value: String) -> Control:
	## The key of a settings row: "Step+ <label>", else the key with this value on the label's own line.
	var plus := _key("Step+ " + label)
	if plus != null:
		return plus
	for l in m.content.find_children("*", "Control", true, false):
		if l.get("text") != label or l is BaseButton:
			continue
		var y: float = l.get_global_rect().get_center().y
		for b in m.content.find_children("*", "BaseButton", true, false):
			var r: Rect2 = b.get_global_rect()
			if str(b.get("text")) == value and y > r.position.y and y < r.end.y and r.position.x > l.get_global_rect().position.x and r.position.x - l.get_global_rect().position.x < 420.0 * m.content.size.y / 390.0:
				return b
	return null


func _count_size_stepper() -> void:
	## OOZE 3.0 WP4: SETTINGS > GAME > Count size: "+" / "-" step through Rules.COUNT_SIZES (5 sizes, default index 2 = x1.0), the
	## pick is saved and read back after a reload (the static cache dropped, as a new page load starts).
	var keep_path: String = Rules.settings_path
	Rules.settings_path = "user://test_ui_nav_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Rules.settings_path))
	Rules._count_size = -1
	check(Rules.count_size() == Rules.COUNT_SIZE_DEFAULT and is_equal_approx(Rules.count_scale(), 1.0), "count size default = x1.0 (%s)" % Rules.count_scale())
	check(Rules.COUNT_SIZES.size() == 5, "count size: 5 sizes (%s)" % [Rules.COUNT_SIZES])
	m._opt_tab = "display"
	m.show_options()
	await _settle()
	var plus := _key("Step+ ")
	var minus := _key("Step- ")
	check(plus != null and minus != null, "SETTINGS > GAME has the Count size stepper")
	if plus != null and minus != null:
		await _tap(minus)
		minus = _key("Step- ")
		await _tap(minus)
		check(Rules.count_size() == 0, "two taps on - reach the smallest size (%d)" % Rules.count_size())
		minus = _key("Step- ")
		check(minus != null and minus.get("disabled") == true, "- is greyed at the smallest size")
		plus = _key("Step+ ")
		await _tap(plus)
		check(Rules.count_size() == 1, "+ steps up one (%d)" % Rules.count_size())
		Rules._count_size = -1                         # a reload: the setting comes back from the file
		check(Rules.count_size() == 1, "the count size is kept across a reload (%d)" % Rules.count_size())
	Rules.set_count_size(Rules.COUNT_SIZE_DEFAULT)
	Rules.settings_path = keep_path
	Rules._count_size = -1
