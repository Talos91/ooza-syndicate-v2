extends SceneTree
## Pictures of the portraits (windowed, off-screen): colours.png = 5 factions in every player colour (room hues, then the SETUP picks B C D F; A = cyan, E = gold); reactions.png = every reaction;
## frames/<id>-NN.png with clip=1. Args: out=<dir> [k=3] [clip=1]
var out := "user://"
var k := 3.0


class Frame extends Control:
	var col := Color.WHITE
	var k := 3.0
	func _draw() -> void:
		HudP1.draw_face_frame(self, Rect2(Vector2.ZERO, Vector2(81, 64) * k), k, col, false)


func _face(host: Control, at: Vector2, f: String, col: Color, id: String, mirrored := false) -> UnitFace:
	var fr := Frame.new()
	fr.k = k
	fr.col = col
	fr.position = at
	fr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	host.add_child(fr)
	var u := UnitFace.new()
	var m := UnitFace.Mind.new("A", "A")
	m.cur = id
	fr.add_child(u)
	u.setup(f, col, m, mirrored)
	u.lay(Rect2(Vector2.ZERO, Vector2(81, 64) * k).grow(-HudP1.FACE_BEZEL * k), 4.0 * k)
	u.set_process(false)
	return u


func _word(host: Control, at: Vector2, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_size_override("font_size", int(8 * k))
	host.add_child(l)


func _save(sv: SubViewport, path: String) -> void:
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in range(3):
		await process_frame
	sv.get_texture().get_image().save_png(path)
	print("SHEET ", path)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var clip := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("k="):
			k = float(a.substr(2))
		elif a == "clip=1":
			clip = true
	DirAccess.make_dir_recursive_absolute(out)
	var fs := ["vex", "null", "bloom", "ember", "solar"]
	for page in ["colours", "reactions"]:
		var cols := ["own"] + Rules.HUES.keys() + ["B", "C", "D", "F"] if page == "colours" else UnitFace.REACT.keys()
		var sv := SubViewport.new()
		sv.size = Vector2i(int((cols.size() * 88 + 8) * k), int((5 * 70 + 22) * k))
		root.add_child(sv)
		var bg := ColorRect.new()
		bg.color = Color("20262b")
		bg.size = sv.size
		sv.add_child(bg)
		var all := []
		for x in range(cols.size()):
			_word(bg, Vector2(10 + x * 88, 4) * k, str(cols[x]).to_upper())
			for y in range(5):
				var own: Color = Rules.FACTIONS[fs[y]][1]
				var c: Color = own if page == "reactions" or cols[x] == "own" else Rules.HUES.get(cols[x], Rules.SEATS.get(cols[x], own))
				all.append(_face(bg, Vector2(8 + x * 88, 20 + y * 70) * k, fs[y], c, "IDLE" if page == "colours" else cols[x], page == "reactions" and y % 2 == 1))
		for u in all:
			for i in range(14):
				u.advance(1.0 / 30.0)
			u.queue_redraw()
		await _save(sv, out.path_join(page + ".png"))
		if clip and page == "reactions":
			DirAccess.make_dir_recursive_absolute(out.path_join("frames"))
			for i in range(54):
				for u in all:
					if i == 6:
						u._shown = ""
					u.advance(1.0 / 30.0)
					u.queue_redraw()
				await process_frame
				await process_frame
				sv.get_texture().get_image().save_png(out.path_join("frames/%03d.png" % i))
		sv.queue_free()
	quit()
