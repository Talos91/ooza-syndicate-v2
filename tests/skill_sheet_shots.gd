extends Node
## Every skill's sheet over ARMIES: its words fit, its numbers are the ones of Rules.SKILLS, its keys are on the screen and clear of the window.
##   Godot --path . res://tests/skill_sheet_shots.tscn -- --no-notice --no-account --out=<dir> [--sizes=2436x1125@375,...] [--only=demolish,...]
## Pictures need a window (Tools/Godot/hd.ps1); --headless does the checks alone. Exit 0 = every check passed.
const SIZES := "2436x1125@375,2532x1170@390n,1688x640@320,1920x1664@832,2048x1536@768"
var m
var bad := 0


func _ok(what: String, good: bool) -> void:
	if not good:
		bad += 1
		print("FAIL  ", what)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _said() -> Array:
	return Kit45.audit.map(func(t): return str(t[0]))


func _ready() -> void:
	Kit45.audit_on = true
	var out := ""
	var sizes := SIZES
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--sizes="):
			sizes = a.substr(8)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	ArmyPresets.path = "user://skill_sheet_armies.cfg"
	var digit := RegEx.create_from_string("[0-9]")
	var ids: Array = Rules.ACTIVE_SKILLS + Rules.MAP_SKILLS + Rules.FACTION_ULTIMATE_ID.values()
	for id in ids:
		_ok("%s has no line of its own" % id, SkillSheet.LINES.has(id))
		_ok("%s: a number in its line" % id, digit.search(SkillSheet.line(id)) == null)
		var sk: Dictionary = Rules.SKILLS[id]
		var want := {"LASTS": sk.get("dur"), "FALLS AFTER": sk.get("warn"), "BACK AFTER": sk.get("down"),
				"READY EVERY": Rules.ult_charge_time(id) if sk["slot"] == "ultimate" else sk["cd"]}
		var got := {}
		for r in SkillSheet.rows(id):
			got[r[0]] = float(str(r[1]).trim_prefix("~").trim_suffix(" s"))
		for k in want:
			_ok("%s: %s is %s, the rules say %s" % [id, k, got.get(k), want[k]], got.get(k) == want[k])
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	m = main.menu_layer
	m.mobile = true
	var all: bool = Progression.unlock_all
	for z in sizes.split(","):
		var q := z.trim_suffix("n").split("@")
		var wh := q[0].split("x")
		var v := Vector2i(int(wh[0]), int(wh[1]))
		UiKit.test_pt_h = float(q[1])
		UiKit.test_insets = Vector4(47, 0, 47, 21) * (v.y / float(q[1])) if z.ends_with("n") else Vector4.ZERO
		get_window().content_scale_size = Vector2i.ZERO
		get_window().size = v
		await _frames(8)
		for id in ids + ["locked"]:
			if not only.is_empty() and not id in only:
				continue
			var name_: String = "%s-%dx%d" % [id, v.x, v.y]
			var army: String = Rules.SKILLS.get(id, {}).get("faction", "vex")
			var show: String = id
			if id == "locked":
				Progression.unlock_all = false
				for s in Rules.MAP_SKILLS + Rules.ACTIVE_SKILLS:
					if not Progression.is_unlocked("skill:" + s):
						show = s
						break
			m._skill_tip = ""
			m.show_armies(army, m.show_main)
			await _frames(6)
			Kit45.audit.clear()
			m._skill_tip = show
			m.show_armies(army)
			await _frames(30)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				if out != "":
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
				for t in Kit45.audit:
					_ok("%s: \"%s\" is cut" % [name_, t[0]], not t[2])
					if t[1] < 12.4:
						print("small %s: \"%s\" %.1f pt" % [name_, t[0], t[1]])
				_ok("%s: its line is not drawn" % name_, _said().any(func(t): return SkillSheet.line(show).begins_with(t.substr(0, 12)) or t.contains(SkillSheet.line(show).substr(0, 12))))
			var st: Control = m._stage
			var vp := get_viewport().get_visible_rect()
			var ppt := UiKit.pt_per_px(vp.size)
			var win := Rect2()
			for c in st.get_children():
				if c is TextureRect or c is Panel:
					if c.size.x > win.size.x:
						win = c.get_global_rect()
			_ok("%s: no window" % name_, win.size.x > 0.0 and absf(win.size.aspect() - 16.0 / 9.0) < 0.02 and vp.encloses(win))
			var keys := 0
			for b in st.get_children():
				if b is Kit45.Btn:
					keys += 1
					var r: Rect2 = b.get_global_rect()
					_ok("%s: %s off the screen" % [name_, b.label], vp.grow(1).encloses(r))
					_ok("%s: %s is %.1f pt high" % [name_, b.label, r.size.y * ppt], r.size.y * ppt >= 43.5)
					_ok("%s: %s over the window" % [name_, b.label], not r.intersects(win))
			_ok("%s: %d keys" % [name_, keys], keys == 2)
			if id == "locked":
				_ok("locked: no UNLOCK key", st.get_children().any(func(b): return b is Kit45.Btn and str(b.label).begins_with("UNLOCK")))
			print("sheet %s window %.0f x %.0f pt" % [name_, win.size.x * ppt, win.size.y * ppt])
			Progression.unlock_all = all
	await _film(main)
	print("skill_sheet_shots: ", "PASS" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(1 if bad > 0 else 0)


var _film_on := false
var _film_shows := 0


func _film(main: Node) -> void:
	## When the page is asked for the film and when to take it away (the browser's half: tests/skill_clip_check.py).
	SkillClip.test_page = func(js: String):
		if js.contains("OozeClip.show("):
			_film_on = true
			_film_shows += 1
		elif js.contains("OozeClip.remove()") and not js.contains("createElement"):
			_film_on = false
	m._skill_tip = "demolish"
	m.show_armies("vex", m.show_main)
	await _frames(40)
	_ok("film: asked for with the sheet", _film_on)
	var n := _film_shows
	await _frames(30)
	_ok("film: asked for once while nothing moves", _film_shows == n)
	m._skill_tip = "demolish"
	m.show_armies("vex")
	await _frames(4)
	_ok("film: a sheet drawn anew keeps it", _film_on)
	m._buy_prompt("skill:demolish", "WRECK", "-", m.show_main)
	await _frames(4)
	_ok("film: gone under the UNLOCK sheet", not _film_on)
	m._skill_tip = ""
	m.show_armies("vex")
	await _frames(30)
	var none := 0
	for id in Rules.SKILLS:                            # every sheet: a still means a film is asked for, no still means nothing is
		var has: bool = ResourceLoader.exists("res://assets/ui/clips/%s.webp" % id)
		none += 0 if has else 1
		m._skill_tip = id
		m.show_armies(str(Rules.SKILLS[id].get("faction", "vex")))    # (an ultimate stands only on its own army's page)
		await _frames(8)
		_ok("film: %s %s" % [id, "asks for its film" if has else "has none and asks for nothing"], _film_on == has)
	print("skills without a film: ", none)
	m._skill_tip = "demolish"
	m.show_armies("vex")
	await _frames(30)
	_ok("film: there again", _film_on)
	main.menu_layer.queue_free()                       # a match starts (main._deploy drops the whole menu)
	main.menu_layer = null
	await _frames(3)
	_ok("film: gone when a match takes the menu away", not _film_on)
	SkillClip.test_page = Callable()
