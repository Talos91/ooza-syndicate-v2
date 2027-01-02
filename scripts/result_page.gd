class_name ResultPage
extends RefCounted
## VICTORY / DEFEAT / DRAW as a scene (Daniele 2026-12-26; Astra's home-A-layers): your unit in your colour on the platform, cheering or beaten,
## the overlord's mood on the big screen, the winner celebrating on the small one. Left: the verdict and who played; right: what it paid and the match's
## numbers; the thumbs' keys at the foot. Online the players' rematch votes stand where Dr. Vesk speaks offline.
## s: MatchScreens (the layer, the font floor); d: MatchScreens.result's dictionary + "scene" {f, col, winner, map: Texture2D, who [label, colour, name],
## notes [lines]}.


static func draw(s: MatchScreens, d: Dictionary) -> Dictionary:
	s.clear()
	var layer: Control = s.layer
	var won := bool(d.get("won", false))
	var tie := bool(d.get("draw", false))
	var sc: Dictionary = d["scene"]
	var stop := ColorRect.new()                        # nothing reaches the match under it, the notch bands included
	stop.color = Color("03050a")
	stop.position = -layer.position
	stop.size = s.full()
	stop.set_meta("modal", true)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(stop)
	var room := MenuRoom.new()
	layer.add_child(room)
	room.result({"f": sc["f"], "col": sc["col"], "won": won, "draw": tie, "winner": sc["winner"], "winner_col": sc["who"][1], "map": sc["map"]})
	room.position = -layer.position
	var st := MenuBits.stage(s, layer, s.vp())
	st.name = "ResultStage"
	var W := st.W
	var H := st.H
	var L := 10.0
	var R := W - 10.0
	var cw := 180.0 if W > 700.0 else 164.0
	var bw := 216.0 if W > 700.0 else 190.0
	var half := (bw - 8.0) / 2.0
	var counters := []
	# LEFT: the verdict and who played
	var i5 := HudI5.on()
	if i5:
		L = 14.0
		R = W - 14.0
		cw += 12.0
	var iw := cw - (28.0 if i5 else 20.0)
	var tx := L + (14.0 if i5 else 10.0)
	var rows := []                                     # [text, pt, colour, head, line height, gap after]
	for t in MenuBits.wrap(str(d.get("kicker", "")), 12.5, iw):
		rows.append([t, 12.5, Kit45.TEAL44, false, 14.0])
	rows[-1][4] = 17.0
	for t in MenuBits.wrap(str(d.get("headline", "")), 15.0, iw, true):
		rows.append([t, 15.0, Kit45.INK44, true, 17.0])
	rows[-1][4] = 22.0
	rows.append([str(sc["who"][0]), 12.5, sc["who"][1], false, 16.0])
	for t in MenuBits.wrap(str(sc["who"][2]), 16.0, iw, true):
		rows.append([t, 16.0, Kit45.INK44, true, 17.0])
	rows[-1][4] = 20.0
	for n in sc["notes"]:
		for t in MenuBits.wrap(str(n), 12.5, iw):
			rows.append([t, 12.5, Kit45.MUTED44, false, 14.0])
	if str(sc.get("turn", "")) != "":                  # what decided it (TurningPoint)
		rows[-1][4] = 18.0
		for t in MenuBits.wrap(str(sc["turn"]), 13.0, iw):
			rows.append([t, 13.0, Color("ffe08a"), false, 15.0])
	var ph := 58.0
	for r in rows:
		ph += float(r[4])
	if not i5:
		MenuBits.plate(st, L, 10, cw, ph, Color("96623a"), 0.88)
	var word := "DRAW" if tie else ("VICTORY" if won else "DEFEAT")
	var pt := minf(34.0, 34.0 * iw / MenuBits.width(word, 34.0))
	if i5:                                             # TEST (--hud-i5), after B4-3: the verdict in the plate's tab
		var out := layer.position.x / st.u + 2.0
		MenuBits.stub(st, L, 6.0 + (ph + 12.0) * 0.45, true, out)
		MenuBits.stub(st, R, 90.0, false, out)
		MenuBits.stub(st, R, H - 41.0, false, out)
		if not d.get("quiet", []).is_empty():
			MenuBits.stub(st, L, H - 60.0, true, out)
		pt = minf(30.0, 30.0 * (iw - 34.0) / MenuBits.width(word, 30.0))
		MenuBits.tabbed(st, L, 6, cw, ph + 12.0, MenuBits.width(word, pt) + 32.0, "panel-tab")
	var title := st.txt(word, L + (16.0 if i5 else 10.0), 6.5 if i5 else 14.0, iw, 40, pt, Kit45.INK44 if tie else ((Color("ffe08a") if i5 else MatchScreens.GOLD44) if won else MatchScreens.RED44), true)
	var y := 59.2 if i5 else 54.0
	for r in rows:
		st.txt(str(r[0]), tx, y - 2.0, iw + 4, float(r[1]) * 1.45, float(r[1]), r[2], bool(r[3]))
		y += float(r[4])
	# RIGHT: what it paid, the level, the match's numbers
	var rw := 160.0
	var x := R - rw
	var tot := {"soft": 0, "xp": 0, "premium": 0}
	var pay = d.get("rewards", {})
	if pay is Dictionary:
		for l in (pay as Dictionary).get("lines", []):
			for k in tot.keys():
				tot[k] = int(tot[k]) + int((l as Dictionary).get(k, 0))
	var wells := [["CUR-1", "soft", "+%d SCRAP"], ["", "xp", "+%d XP"], ["CUR-2", "premium", "+%d CHIPS"]].filter(func(c): return int(tot[c[1]]) > 0 or (c[1] == "xp" and not d.get("lesson", false)))   # (the tutorial pays nothing: no "+0 XP")
	var metrics: Array = d.get("metrics", [])
	MenuBits.plate(st, x - (8.0 if i5 else 0.0), 6.0 if i5 else 10.0, rw + (8.0 if i5 else 0.0), (10.0 if i5 else 0.0) + 8.0 + 30.0 * wells.size() + 37.0 + 20.0 * metrics.size() + 4.0, Color("96623a"), 0.88)
	y = 16.0 if i5 else 18.0
	for c in wells:
		if not i5:
			st.piece("WELL44", x + 10, y, rw - 20, 26)
		if str(c[0]) != "":
			MenuBits.icon(st, Kit45.art(str(c[0])), x + 25, y + 13, 17)
		var chip := st.txt(str(c[2]) % int(tot[c[1]]), x + (40.0 if str(c[0]) != "" else 20.0), y, rw - 52, 26, 18.0 if i5 else 14.0, Kit45.INK44, true)
		counters.append([chip, str(c[2]), int(tot[c[1]])])
		y += 30.0
	if i5:
		st.piece("DIVIDER-H44", x + 10, y - 1.0, rw - 20, 1)
		y += 2.0
	Progression.level()
	var lf: Dictionary = Progression.level_for(Progression.xp)
	st.txt("LEVEL %d" % int(lf.get("level", 1)), x + 10, y, rw - 20, 20, 14.0, Kit45.INK44, true)
	var bar := st.piece("PROGRESS44", x + 10, y + 22, rw - 20, 7)
	bar.fill = clampf(float(lf.get("into", 0)) / maxf(1.0, float(lf.get("need", 1))), 0.0, 1.0)
	bar.tints = {"fill": PageI5.lit(str(sc["f"])) if i5 else Kit45.TEAL44}
	y += 35.0
	for m in metrics:
		st.txt(str(m[1]).to_upper(), x + 10, y, rw - 20, 20, 12.5, Kit45.MUTED44, false)
		st.txt(str(m[0]), x + 10, y, rw - 20, 20, 15.0, Kit45.INK44, true, 2)
		y += 20.0
	# the keys: two and two under the left thumb, the gold one under the right
	var ways := []
	var det: Callable = d.get("details", Callable())
	if det.is_valid():
		ways.append(["DETAILS", det])
	ways.append_array(d.get("quiet", []))
	var lines := ceili(ways.size() / 2.0)
	var kx := L                                          # the keys' left edge and the gap between two
	var kg := 8.0
	var kk := 44.0
	var kp := 52.0                                       # from one row of keys to the next
	if i5:
		half = 111.0 if W > 700.0 else 98.0
		kx = L + 7.0
		kg = 4.0
		kk = maxf(44.0, 44.3 / maxf(UiKit.pt_per_px(s.full()) * st.u, 0.001))      # (a small phone: 44 real points)
		kp = kk + (8.0 if kk < 45.5 else 3.0)
	if i5 and not ways.is_empty():                       # the keys stand in one panel
		var pw := half * minf(ways.size(), 2.0) + (kg if ways.size() > 1 else 0.0) + 14.0
		MenuBits.plate(st, L, H - 6.0 - 8.0 - kp * lines, pw, kp * lines + 8.0, Color("96623a"))
	for i in range(ways.size()):
		var label := str(ways[i][0])
		var b := st.key("KEY44", kx + (i % 2) * (half + kg), H - (14.0 if i5 else 7.0) - kk - kp * (lines - 1 - i / 2), half, kk, label, ways[i][1])
		b.size_pt = minf(14.0, 14.0 * (half - (16.0 if i5 else 10.0)) / MenuBits.width(label, 14.0))
		if b.size_pt < 12.0 and label.contains(" "):   # two short lines read better than one tiny one
			b.label = ""
			var cut := label.find(" ")
			st.txt(label.substr(0, cut), (b.position.x - st.o.x) / st.u, H - (14.0 if i5 else 7.0) - kk / 2.0 - 18.0 - kp * (lines - 1 - i / 2), half, 20, 13.0, Kit45.INK44, true, 1)
			st.txt(label.substr(cut + 1), (b.position.x - st.o.x) / st.u, H - (14.0 if i5 else 7.0) - kk / 2.0 - 2.0 - kp * (lines - 1 - i / 2), half, 20, 13.0, Kit45.INK44, true, 1)
	var out := {}
	var prim: Array = d.get("primary", [])
	if not prim.is_empty():
		var pb := st.key("GOLD44", R - bw, H - 75.0, bw, 68, str(prim[0]).replace("  →", "").replace(" →", ""), prim[1])
		pb.size_pt = minf(24.0, 24.0 * (bw - (50.0 if i5 else 24.0)) / MenuBits.width(pb.label, 24.0))
		Life44.gold(pb)
		out["primary"] = pb
	# Dr. Vesk, or the room's votes
	var foot := H - 83.0
	var votes: Label = null
	for e in d.get("extras", []):
		if e is Label and votes == null:
			votes = e
		elif e is Node:
			(e as Node).queue_free()
	if votes != null:
		var h := 80.0
		MenuBits.plate(st, R - bw, foot - h, bw, h, Color("96623a"), 0.88)
		st.txt("REMATCH", R - bw + 10, foot - h + 4, bw - 20, 18, 12.5, Kit45.TEAL44, false)
		var r := st.R(R - bw + 10, foot - h + 21, bw - 20, h - 25)
		votes.custom_minimum_size = Vector2.ZERO
		votes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		votes.add_theme_font_size_override("font_size", int(ceil(maxf(12.5 * st.u, Kit45.floor_px(s)))))
		votes.add_theme_constant_override("line_spacing", int(-2.0 * st.u))
		votes.add_theme_color_override("font_color", Kit45.INK44)
		votes.clip_text = true
		votes.position = r.position
		votes.size = r.size
		st.add_child(votes)
	else:
		var says := MenuBits.wrap(str(Life44.VESK["draw" if tie else ("win" if won else "loss")]), 12.5, bw - 20.0)
		var h := 34.0 + 14.0 * says.size()
		if i5:
			h += 8.0
			MenuBits.tabbed(st, R - bw, foot - h, bw, h, 136.0)
		else:
			MenuBits.plate(st, R - bw, foot - h, bw, h, Color("96623a"), 0.88)
		st.txt("DR. VESK", R - bw + (22.0 if i5 else 10.0), foot - h + (4.1 if i5 else 4.0), bw - 20, 18, 12.5, Kit45.TEAL44, false)
		for i in range(says.size()):
			st.txt(str(says[i]), R - bw + (14.0 if i5 else 10.0), foot - h + (29.4 if i5 else 23.0) + 14 * i, bw - 18, 18, 12.5, Kit45.INK44, false)
	_map_key(s, st, room, sc)
	Juice.enter_result(st, title, counters)
	return out


static func _map_key(s: MatchScreens, st: Kit45.Stage, room: MenuRoom, sc: Dictionary) -> void:
	## The map's monitor opens large on a tap (EndMapView); the four corners in its foot say so.
	if sc.get("map") == null or sc.get("main") == null:
		return
	var layer: Control = s.layer
	var r := room.box(MenuRoom.MAP)
	r.position += room.position
	var b := Button.new()
	b.name = "MapKey"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.draw.connect(func():
		var c := Vector2(b.size.x * 0.835, b.size.y * 0.79)
		var a := 5.5 * st.u
		b.draw_circle(c, 10.5 * st.u, Color(0.03, 0.025, 0.02, 0.82))
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p: Vector2 = c + q * a
			b.draw_polyline(PackedVector2Array([p - Vector2(q.x * a * 0.75, 0), p, p - Vector2(0, q.y * a * 0.75)]), Kit45.INK44, 1.6 * st.u, true))
	b.pressed.connect(func(): UiKit.acknowledge(b, func():
		EndMapView.open(s, layer, sc["main"], sc["map"], str(sc.get("map_name", "")), r, st.u)))
	st.add_child(b)
