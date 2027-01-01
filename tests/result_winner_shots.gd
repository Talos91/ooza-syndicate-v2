extends Node
## VICTORY / DEFEAT / DRAW for every army: the small screen shows the winner celebrating (MenuRoom.WinnerGlass), nobody on a draw; and nobody's own
## big unit changes. Windowed (hidden desktop): Godot --path . res://tests/result_winner_shots.tscn -- --out=<dir> [--sizes=1624x750@375,..] [--t=1.0]
const FS := ["vex", "null", "bloom", "ember", "solar"]
var bad := 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	bad += 0 if ok else 1


func _ready() -> void:
	var a := {"out": "user://", "sizes": "1624x750@375,2184x1968@692", "t": "1.0"}
	for q in OS.get_cmdline_user_args():
		var s := q.trim_prefix("--").split("=", true, 1)
		if s.size() == 2 and a.has(s[0]):
			a[s[0]] = s[1]
	for z in str(a["sizes"]).split(","):
		var q := z.split("@")
		var v := Vector2i(int(q[0].split("x")[0]), int(q[0].split("x")[1]))
		UiKit.test_pt_h = float(q[1])
		get_window().content_scale_size = Vector2i.ZERO
		get_window().size = v
		for i in range(8):
			await get_tree().process_frame
		for i in range(FS.size()):
			for how in ["win", "lose", "online"] if i > 0 else ["win", "lose", "online", "draw"]:
				await _one(FS[i], FS[(i + 1) % FS.size()], how, "%s/%s-%s-%s.png" % [a["out"], q[0], FS[i], how], float(a["t"]))
	print("result_winner_shots: %s" % ("ALL PASS" if bad == 0 else "%d FAILED" % bad))
	get_tree().quit(1 if bad else 0)


func _one(top: String, other: String, how: String, png: String, t: float) -> void:
	## top: the army on the small screen (the winner; on a draw yours). You play it on a win and a draw, `other` on a loss; "online" = a loss with votes.
	var won := how == "win"
	var tie := how == "draw"
	var mine := top if won or tie else other
	var hues: Array = Rules.HUES.values()
	var me: Color = Rules.FACTIONS[mine][1]
	var them: Color = hues[3] if how == "online" else Rules.FACTIONS[top][1]      # (online: a player's own pick of colour)
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var s := MatchScreens.open(panel, true, mine)
	var extras := []
	if how == "online":
		var l := Label.new()
		l.text = "MAX is ready\nWaiting for YOU"
		extras.append(l)
	s.result({"won": won, "draw": tie, "kicker": "THE BOARD IS DELIGHTED", "headline": "MARKET CORNERED.", "metrics": [["06:12", "Match time"], ["7 / 11", "Nodes held"], ["9", "Captures"]],
			"primary": ["REMATCH" if how == "online" else "PLAY AGAIN", func(): pass], "details": func(): pass, "quiet": [["HOME", func(): pass]], "extras": extras, "rewards": {},
			"scene": {"f": mine, "col": me, "winner": top, "who": ["WINNER" if won else ("NO WINNER" if tie else "BEATEN BY"), me if won or tie else them, str(UiKit.NAMES[top])],
					"notes": ["1V1 · 06:12"], "turn": "", "map": null}})
	await get_tree().create_timer(t).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(png)
	var room: MenuRoom = panel.find_child("MenuRoom", true, false)
	var ws: MenuRoom.WinnerGlass = room.get_children().filter(func(c): return c is MenuRoom.WinnerGlass)[0]
	var n := png.get_file()
	check(room.units[0].faction == mine and room.units[0].mood == ("main" if tie else ("win" if won else "lose")), n + ": your own unit as before")
	if tie:
		check(ws.unit == null, n + ": nobody on the small screen")
	else:
		check(ws.unit != null and ws.unit.faction == top and ws.unit.mood == "win" and ws.unit._painted() and ws.unit._seat_col == (me if won else them),
				n + ": %s celebrates in its colour" % top)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in range(0, 40):                         # a whole dance: it stays inside the glass
			ws.unit.advance(0.05)
			for pic in ws.unit._pics:
				var r := HomeUnit._rect(pic[2]["art"])
				for c in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]:
					var at: Vector2 = ws.unit._put(c + HomeUnit.POSE_AT)
					lo = lo.min(at)
					hi = hi.max(at)
		check(lo.x > -0.04 * ws.size.x and lo.y > -0.02 * ws.size.y and hi.x < 1.04 * ws.size.x and hi.y < ws.size.y * 1.02, n + ": inside the glass (%s .. %s)" % [lo / ws.size, hi / ws.size])
	panel.queue_free()
	await get_tree().process_frame
