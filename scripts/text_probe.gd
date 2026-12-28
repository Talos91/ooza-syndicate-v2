class_name TextProbe
## Dev (--text-gaps=<file>): every word and every frame as drawn, in screen px, for tools/text_gaps.py, which measures the gaps between the
## visible letters and the frame. Off in play: note() returns at once.
static var on := false
static var items: Dictionary = {}                    # canvas item id -> {ci, frame, list}


static func note(ci: CanvasItem, d: Dictionary) -> void:
	if not on:
		return
	var id := ci.get_instance_id()
	var e: Dictionary = items.get(id, {})
	if e.is_empty() or e["frame"] != Engine.get_frames_drawn():   # (drawn again: its old words are gone)
		e = {"ci": weakref(ci), "frame": Engine.get_frames_drawn(), "list": []}
		items[id] = e
	e["list"].append(d)


static func word(ci: CanvasItem, t: String, at: Vector2, f: Font, fs: int, w: float, box := Rect2(), align := 0) -> void:
	## at = the start of the base line; the letters stand from there up to the cap height.
	if on:
		var h := UiKit.cap(f, fs)
		note(ci, {"t": t, "r": Rect2(at.x, at.y - h, w, h), "fs": fs, "head": f == UiKit.HEAD, "box": box, "align": align})


static func dump(root: Node, path: String) -> void:
	var out := []
	var put := func(ci: CanvasItem, d: Dictionary) -> void:
		var x := ci.get_global_transform_with_canvas()
		var o := d.duplicate()
		for k in ["r", "box"]:
			if o.has(k):
				var q: Rect2 = x * (o[k] as Rect2)
				o[k] = [q.position.x, q.position.y, q.size.x, q.size.y]
		o["s"] = x.get_scale().x
		o["by"] = str(root.get_path_to(ci)).right(90)
		o["i"] = out.size()
		out.append(o)
	for id in items:
		var ci = items[id]["ci"].get_ref()
		if ci != null and ci.is_inside_tree() and ci.is_visible_in_tree():
			for d in items[id]["list"]:
				put.call(ci, d)
	for n in root.find_children("*", "Control", true, false):
		if (n is Label or n is Button) and n.is_visible_in_tree() and n.text != "" and n.get_theme_color("font_color").a > 0.05:
			var f: Font = n.get_theme_font("font")
			var fs: int = n.get_theme_font_size("font_size")
			var w := f.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, n.size.x if n is Label and n.autowrap_mode != 0 else -1.0, fs)
			var rows := maxi(1, roundi(w.y / f.get_height(fs)))
			var h: float = w.y
			var y: float = (n.size.y - h) / 2.0
			if n is Label and n.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
				y = 0.0
			elif n is Button:
				var sb: StyleBox = n.get_theme_stylebox("normal")
				y = sb.get_margin(SIDE_TOP) + (n.size.y - sb.get_minimum_size().y - h) / 2.0
			var al: int = n.horizontal_alignment if n is Label else n.alignment
			var x0: float = 0.0 if al == 0 else ((n.size.x - w.x) / 2.0 if al == 1 else n.size.x - w.x)
			var top := y + f.get_ascent(fs) - UiKit.cap(f, fs)
			put.call(n, {"t": n.text, "node": n.get_class(), "r": Rect2(x0, top, w.x, y + h - f.get_descent(fs) - top), "fs": fs, "rows": rows, "box": Rect2(Vector2.ZERO, n.size), "align": al})
	var j := FileAccess.open(path, FileAccess.WRITE)
	j.store_string(JSON.stringify(out))
