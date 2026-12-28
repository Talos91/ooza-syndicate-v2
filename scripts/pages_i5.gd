class_name PagesI5
extends RefCounted
## PROFILE, GUIDE, SETTINGS and JOIN on Astra's painted parts (`--hud-i5`), after ARMIES (B6-1): header and bottom bar on their pipe, a row of keys,
## one panel. Places in shape px of 2532 x 1170 (PageI5); same calls as the older pages in Menu.

const L := 90.0
const R := 2438.0


static func open(m, crumb: String, tab: String, title: String, sub: String, back := Callable(), reach := 200.0) -> PageI5:
	## reach: where the pipe from the screen's side ends (under the page's panel).
	m.bare_open(crumb, tab, back)
	m.scene.show_room("pages")
	var st := MenuBits.stage(m, m.content, m.content.size)
	m._stage = st
	var p := PageI5.open(m, st)
	p.row(2)
	pipes(p, reach)
	p.row(0)
	p.top(title, sub, back if reach <= 200.0 else Callable(), "BACK")      # (JOIN has its own BACK beside the gold key)
	return p


static func pipes(p: PageI5, reach := 200.0) -> void:
	var x0 := (-p.page.x - p.o.x) / p.u
	p.pipe(x0, reach, 383, 114)
	p.pipe(2500.0 - reach if reach <= 200.0 else 2532.0 - reach, x0 + p.full.x / p.u, 383, 114, true)
	p.both(func(x: Callable, fl: bool): p.sleeve(x.call(38.0), 440.0, 136, fl))


static func tabs(p: PageI5, list: Array, sel: String) -> void:
	## [[id, word, call], ...] over the page's width; the open one lit.
	p.row(1)
	var w := (R - L - 14.0 * (list.size() - 1)) / list.size()
	for i in range(list.size()):
		p.btn("key-oval", Rect2(L + i * (w + 14.0), 164, w, 132), str(list[i][1]), list[i][2], str(list[i][0]) == sel, false, 14.0)


# ------------------------------------------------------------------ PROFILE
static func profile_tabs(m) -> Array:
	return [["OVERVIEW", "OVERVIEW", m.show_profile], ["CHALLENGES", "CHALLENGES", func(): m.show_challenges()], ["LEADERBOARD", "LEADERBOARD", m.show_leaderboard],
			["MATCH HISTORY", "HISTORY", m.show_history], ["ACCOUNT", "ACCOUNT", m.show_account]]


static func profile(m) -> void:
	var p := open(m, "OOZE / PROFILE", "profile", "PROFILE", "YOUR SYNDICATE RECORD")
	tabs(p, profile_tabs(m), "OVERVIEW")
	p.row(2)
	var fav: String = m._fav_army()
	var hole := Rect2(150, 304, 432, 432)
	ArmiesI5.window(p, hole, fav)
	var plate := Rect2(L, 706, 552, 284)
	var top := p.tab_words(plate, "FAVOURITE", str(UiKit.NAMES[fav]))
	top += 13.0                                             # (its three lines as one block in the middle of the plate)
	Progression.level()
	var lf := Progression.level_for(Progression.xp)
	var who: String = m._account().player_name.to_upper()
	p.say("LEVEL %d" % int(lf["level"]), Rect2(146, top + 2, 230, 56), 17.0, Kit45.INK44, true, -1)
	p.say("%s / %s XP" % [m._thou(int(lf["into"])), m._thou(int(lf["need"]))], Rect2(370, top + 6, 226, 50), 12.5, Kit45.MUTED44, false, 1)
	p.bars(Rect2(146, top + 64, 450, 24), float(lf["into"]) / maxf(1.0, float(lf["need"])), PageI5.lit())
	for it in [["CUR-1", "soft", "SCRAP", 146.0], ["CUR-2", "premium", "CHIPS", 376.0]]:
		p.pic(Kit45.art(it[0]), Rect2(it[3], top + 107, 48, 48))
		p.say(("%s" if p.tight else "%s " + it[2]) % m._thou(Progression.balance(it[1])), Rect2(it[3] + 60, top + 104, 160, 54), 14.0, Kit45.INK44, false, -1)
	p.hit(Rect2(150, 304, 432, 402), "FAVOURITE " + str(UiKit.NAMES[fav]), func(): m.show_armies(fav))
	# --- the five armies
	var foot := p.foot()
	var box := Rect2(672, 308, R - 672, foot - 308)
	p.put("panel", box)
	var need: int = Rules.PROGRESSION["faction_vat_wins"]
	p.say((who + " · " if who != "" else "") + "%d WINS WITH AN ARMY UNLOCK ITS VAT" % need, Rect2(728, 326, 1640, 50), 13.0, Kit45.TEAL44, false, -1)
	p.line(728, 2394, 384)
	var step: float = (box.end.y - 28.0 - 394.0) / m.FACTIONS.size()
	for i in range(m.FACTIONS.size()):
		var f: String = m.FACTIONS[i]
		var fs := Progression.faction_stats(f)
		var owned := Progression.owns("vat:faction:" + f)
		var y: float = 394.0 + step * (i + 0.5)
		var col := UiKit.accent(f)
		p.face(f, Rect2(728, y - 43, 86, 86))
		p.say(str(UiKit.NAMES[f]), Rect2(846, y - 30, 270, 60), 16.0, Rules.FACTIONS[f][1], true, -1)
		p.say("PLAYED %d · WON %d" % [int(fs["plays"]), int(fs["wins"])], Rect2(1120, y - 27, 480, 54), 13.0, Kit45.MUTED44, false, -1)
		p.bars(Rect2(1620, y - 12, 540, 24), 1.0 if owned else float(fs["vat_wins"]) / maxf(1.0, float(need)), Rules.FACTIONS[f][1])
		p.say("OWNED" if owned else "%d / %d" % [int(fs["vat_wins"]), need], Rect2(2180, y - 27, 214, 54), 14.0, col if owned else Kit45.INK44, true, 1)
	p.bar("profile")


# ------------------------------------------------------------------ GUIDE
static func guide(m) -> void:
	var p := open(m, "OOZE / GUIDE", "guide", "GUIDE", "HOW TO PLAY")
	var go := func(id: String): return func():
		m._guide_tab = id
		m.show_help()
	tabs(p, [["basics", "BASICS", go.call("basics")], ["factions", "FACTIONS", go.call("factions")], ["skills", "SKILLS", go.call("skills")], ["maps", "MAPS", go.call("maps")]], m._guide_tab)
	p.row(2)
	var foot := p.foot()
	p.put("panel", Rect2(L, 308, R - L, foot - 308))
	var pages: Array = m.GUIDE.get(m._guide_tab, m.GUIDE["basics"])
	var id := "guide:" + str(m._guide_tab)
	var n := clampi(int(m._pg.get(id, 0)), 0, pages.size() - 1)
	var x := 940.0
	if m._guide_tab in ["factions", "skills"]:
		var d := minf(foot - 308.0 - 60.0, 560.0)
		var hole := Rect2(L + 100.0, 308.0 + (foot - 308.0 - d) / 2.0, d, d)
		x = hole.end.x + 90.0
		ArmiesI5.window(p, hole, m.faction)
	else:
		x = 780.0 if p.tight else 940.0
		var w := Rect2(L + 44.0, 352, x - 60.0 - L - 44.0, foot - 352.0 - 44.0)
		var q := p.st.pt_of(p.at(w))
		Life44.inset(p.st, UiKit.map_thumb(MapPool.thumb(str(m._selected_map().get("code", "")))), q.position.x + 3.0, q.position.y + 3.0, q.size.x - 6.0, q.size.y - 6.0, 7.0)
		p.over()
		p.art.calls.append(func(ci): PageI5.rim(ci, p.at(w), p.u))   # a picture tile: the one copper rim
		if m._guide_tab == "basics" and n == 0:            # TAKE CONTROL: a send drawn across the board in your colour
			var a := p.at(Rect2(w.position + w.size * Vector2(0.27, 0.70), Vector2.ZERO)).position
			var b := p.at(Rect2(w.position + w.size * Vector2(0.65, 0.39), Vector2.ZERO)).position
			p.art.calls.append(func(ci):
				var col: Color = Rules.FACTIONS[m.faction][1]
				for lw in [[22.0, 0.25], [9.0, 1.0]]:
					ci.draw_line(a, b, Color(col, lw[1]), lw[0] * p.u, true)
				var d := (b - a).normalized()
				ci.draw_colored_polygon(PackedVector2Array([b + d * 34.0 * p.u, b + d.orthogonal() * 20.0 * p.u, b - d.orthogonal() * 20.0 * p.u]), col))
	var pg: Array = pages[n]
	p.say(str(pg[0]), Rect2(x, 340, R - 50.0 - x, 62), 18.0, Kit45.TEAL44, true, -1)
	var lines := []                                        # [number or "", text]
	var pt := 15.0
	var room := foot - 44.0 - 150.0 - 420.0
	while true:
		lines = []
		for k in range(pg[1].size()):
			var i := 0
			for t in p.wrap(str(pg[1][k]), pt, R - 60.0 - x - 84.0):
				lines.append([str(k + 1) if i == 0 else "", t])
				i += 1
		if pt <= 12.5 or lines.size() * p.line_px(pt) <= room and (lines.size() == pg[1].size() or pt <= 13.5):
			break
		pt -= 0.5
	var step := minf(room / maxf(1.0, lines.size()), 76.0)
	for k in range(lines.size()):
		var y := 420.0 + step * (k + 0.5)
		if lines[k][0] != "":
			var dot := p.at(Rect2(x, y - 26, 52, 52))
			p.art.calls.append(func(ci): ci.draw_circle(dot.get_center(), dot.size.x / 2.0, PageI5.deep(PageI5.lit()), true, -1.0, true))
			p.say(lines[k][0], Rect2(x, y - 26, 52, 52), 12.5)
		p.say(lines[k][1], Rect2(x + 78, y - 30, R - 56.0 - x - 78, 60), pt, Kit45.INK44, false, -1)
	var ky := foot - 44.0 - 132.0
	if pages.size() > 1:
		var turn := func(d: int): return func():
			m._pg[id] = n + d
			m.show_help()
		p.btn("key-oval", Rect2(x, ky, 170, 132), "<", turn.call(-1), false, n <= 0, 18.0)
		p.say("%d / %d" % [n + 1, pages.size()], Rect2(x + 180, ky + 35, 150, 60), 15.0)
		p.btn("key-oval", Rect2(x + 340, ky, 170, 132), ">", turn.call(1), false, n >= pages.size() - 1, 18.0)
	var rk := Rect2(R - 44.0 - 522.0, ky, 522, 132)
	if m._guide_tab in ["factions", "skills"]:
		p.btn("key-oval", rk, "ARMIES", func(): m.show_armies(), false, false, 15.0)
	else:
		p.btn("key-oval", rk, "TRAINING" if TutorialDirector.ENABLED else "TRAINING · SOON", m.show_tutorial, false, not TutorialDirector.ENABLED, 15.0)
	p.bar("guide")


# ------------------------------------------------------------------ SETTINGS
static func settings(m) -> void:
	var p := open(m, "OOZE / SETTINGS", "home", "SETTINGS", "APPLY AT ONCE", func(): m._meta_back("settings", m.show_main))
	m._page = "settings"
	var foot := p.foot()
	var box := Rect2(L, 176, R - L, foot - 176)
	p.put("panel", box)
	var mid := box.get_center().x
	p.stroke(Rect2(mid - 1.5, box.position.y + 40, 3, box.size.y - 80))
	var rows := SettingsRows.rows()
	var top := box.position.y + 21.0
	var step := (box.size.y - 48.0) / 4.0
	var quiet := not Sfx.sound_on()
	var redraw := func(call: Callable): return func():
		call.call()
		m._last_show.call()
	var row := func(x: float, i: int, name: String, keys: Array) -> void:      # keys: [word, lit, call, off]; no call = the value between - and +
		var y := top + step * (i + 0.5)
		p.say(name, Rect2(x, y - 33, 250, 64), 15.0, Kit45.INK44, false, -1)
		var w := (mid - L - 96.0 - 262.0 - 12.0 * (keys.size() - 1)) / keys.size()
		for j in range(keys.size()):
			var k: Array = keys[j]
			var r := Rect2(x + 262.0 + j * (w + 12.0), y - 66, w, 132)
			if not (k[2] as Callable).is_valid():
				p.say(k[0], Rect2(r.position + Vector2(0, 33), Vector2(w, 64)), 16.0, Kit45.INK44_OFF if k[3] else Kit45.INK44)
				continue
			p.btn("key-oval", r, k[0], k[2], k[1], k[3], 13.0)
	var opts := func(id: String, off := false) -> Array:
		return rows[id]["opts"].map(func(o): return [str(o[0]), bool(o[1]), redraw.call(o[2]), off])
	var steps := func(id: String, off: bool) -> Array:
		var i := SettingsRows.picked(rows[id])
		var o: Array = rows[id]["opts"]
		return [["-", false, redraw.call(o[maxi(i - 1, 0)][2]), off or i <= 0], [str(rows[id]["now"]), false, Callable(), off],
				["+", false, redraw.call(o[mini(i + 1, o.size() - 1)][2]), off or i >= o.size() - 1]]
	var a := L + 56.0
	var b := mid + 40.0
	row.call(a, 0, "Sound", opts.call("sound") + [["TEST", false, rows["test"]["act"], quiet]])
	row.call(a, 1, "Volume", steps.call("volume", quiet))
	row.call(a, 2, "Music", opts.call("music"))
	row.call(a, 3, "In match" if p.tight else "Match music", steps.call("match_music", not Music.music_on()))
	row.call(b, 0, "Graphics", opts.call("graphics"))
	row.call(b, 1, "Frame rate", opts.call("fps", PerfProfile.level() == "low"))
	row.call(b, 2, "Detail", opts.call("detail"))
	if rows.has("fullscreen"):
		row.call(b, 3, "Screen", [["FULLSCREEN", false, rows["fullscreen"]["act"], false]])
	else:
		p.say("Now", Rect2(b, top + step * 3.5 - 32, 250, 64), 15.0, Kit45.INK44, false, -1)
		p.say("%s · %s" % [rows["graphics"]["now"], rows["fps"]["now"]], Rect2(b + 262, top + step * 3.5 - 32, 800, 64), 14.0, Kit45.MUTED44, false, -1)
	p.bar("")


# ------------------------------------------------------------------ JOIN
static func join(m) -> void:
	var p := open(m, "OOZE / JOIN", "home", "ONLINE", "JOIN WITH A CODE", m._close_join, 760.0)
	m._page = "online"
	var web := OS.has_feature("web")
	var foot := p.foot()
	var box := Rect2(706, 176, 1120, foot - 176)
	p.put("panel", box)
	p.face(m.faction, Rect2(766, 212, 116, 116))
	p.say("JOIN A ROOM", Rect2(914, 208, 850, 66), 19.0, Kit45.INK44, true, -1)
	var err: String = m._code_error if m._code_error != "" else HudI5.net().status
	p.say(err if err != "" else "Enter the four-letter room code.", Rect2(914, 276, 850, 54), 14.0, UiKit.STAR if err != "" else Kit45.MUTED44, false, -1)
	var code: String = m._code_value.to_upper()
	var y := 364.0
	for k in range(4):
		var f := Rect2(794.0 + 244.0 * k, y, 212, 200)
		p.put("chat-field", f)
		if k == mini(code.length(), 3):
			p.edge(f.grow(-4.0), 18.0, PageI5.lit())
		if k < code.length():
			p.say(code.substr(k, 1), Rect2(f.position + Vector2(0, 46), Vector2(212, 108)), 30.0)
	var line := LineEdit.new()                             # the frame the HTML field sits on (never typed into)
	line.editable = false
	line.focus_mode = Control.FOCUS_NONE
	for sn in ["normal", "read_only", "focus"]:
		line.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
	var br := p.at(Rect2(794, y, 944, 200))
	line.position = br.position
	line.size = br.size
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.st.add_child(line)
	m._code_box = line
	var says := "DR. VESK: %s" % str(Life44.VESK["join"])
	var n := 0
	for t in p.wrap(says, 13.0, 980.0):
		p.say(t, Rect2(776, y + 222.0 + n * p.line_px(13.0), 980, 52), 13.0, Kit45.MUTED44, false)
		n += 1
	var ky := foot - 36.0 - 150.0
	p.btn("key-oval", Rect2(766, ky + 9, 340, 132), "BACK", m._close_join, false, false, 15.0)
	p.btn("key-gold", Rect2(1130, ky, 636, 150), "JOIN ROOM", m._join_from_field, false, not web, 18.0).tooltip_text = "" if web else "Online rooms run in the browser build"
	p.bar("")
	if web:
		m._place_code_field.call_deferred()
