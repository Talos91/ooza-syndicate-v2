extends Node
## Dev (--tap-probe, tests/web_tap_check.py): does a tap land on what is SEEN? A flat magenta ball stands on every node (3D, through the
## match's camera) or, in a menu, a magenta square lies on every key; the check finds them in the browser's own screenshot and taps them. Prints
##   TAPPROBE {"node" | "key", "x", "y"}   what a press at that point picks
##   TAPVIEW {...}                          the sizes the game works with, whenever they change (and the truth: where each target should be)
## With ?taps in the page's address (watch) it only shows: a cross where the game felt the press, the node it picked, its sizes; the page
## draws its own ring there (web/viewport-fix.js). For a tester's screenshot; nothing is stored or sent.
var main: Node
var watch := false
var _show: Label
var _cross: Array[ColorRect] = []                    # two lines, exactly on the press
var _marks := {}                                    # node id -> MeshInstance3D
var _squares: CanvasLayer
var _last := ""
var _t := 0.0
var _last_aim := ""
var _play := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not watch and Array(OS.get_cmdline_user_args()).any(func(q): return q == "--tap-soak" or q.begins_with("--tap-role=")):
		# a whole match (or a room of rematches) nobody disturbs: no marks, no presses; --tap-role alone: only the way into the room
		var s: Node = load("res://scripts/tap_soak.gd").new()
		s.main = main
		add_child(s)


func _ball() -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.5
	s.height = 3.0
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1, 0, 1)
	mt.no_depth_test = true
	mt.render_priority = 127
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.disable_fog = true
	s.material = mt
	var b := MeshInstance3D.new()
	b.mesh = s
	return b


func _keys() -> Array:
	var out := []
	if main.menu_layer == null:
		return out
	for b in main.menu_layer.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.size.x < 600.0:
			out.append(b)
	return out


static func asked() -> bool:                          # (a word: eval hands a JS true over as the number 1, and 1 == true is false here)
	return OS.has_feature("web") and JavaScriptBridge.eval("/[?&]taps\\b/.test(location.search) ? 'yes' : ''", true) == "yes"


func _watch(p: Vector2) -> void:
	if _show == null:
		var l := CanvasLayer.new()
		l.layer = 125
		add_child(l)
		_show = Label.new()
		_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_show.add_theme_color_override("font_color", Color.WHITE)
		_show.add_theme_color_override("font_outline_color", Color.BLACK)
		_show.add_theme_constant_override("outline_size", 8)
		l.add_child(_show)
		for sz in [Vector2(40, 3), Vector2(3, 40)]:
			var c := ColorRect.new()
			c.color = Color(1, 0.85, 0.2)
			c.size = sz
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.add_child(c)
			_cross.append(c)
	var vp := get_viewport().get_visible_rect().size
	var rs := RenderScale.current
	var got := "menu"
	if main.started:
		var n: int = main._node_at(main._ground(p), p)
		var c: Vector2 = main.cam.unproject_position(main.sim.nodes[n]["pos"]) if n >= 0 else p
		got = ("node %d, centre %d,%d" % [n, c.x, c.y]) if n >= 0 else "no node"
		if main.hud.pointer_over_ui(p):
			got += ", on the HUD"
	_show.text = "game: press %d,%d  %s\nview %dx%d  window %dx%d  3D %s" % [p.x, p.y, got, vp.x, vp.y, get_window().size.x, get_window().size.y,
			str(rs.sub.size) if rs != null else "direct"]
	_show.add_theme_font_size_override("font_size", int(maxf(12.0 / maxf(UiKit.pt_per_px(vp), 0.01), 8.0)))
	_show.position = Vector2(vp.x * 0.25, vp.y * 0.78)
	for c in _cross:
		c.position = p - c.size / 2.0


func _idle() -> bool:                                 # --tap-match-only: the menus stay as they are (tests/web_touch_online.py walks through them)
	return "--tap-soak" in OS.get_cmdline_user_args() or (not main.started and "--tap-match-only" in OS.get_cmdline_user_args())


func _process(dt: float) -> void:
	if watch or _idle():
		return
	_aim()
	if main.started and "--tap-drop" in OS.get_cmdline_user_args():   # an open Fold that proves too slow: its 3D goes to the scaled path in mid-match
		_play += dt
		if _play > 5.0 and RenderScale.current == null:
			RenderScale.attach(main, 0.6)
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var vp := get_viewport().get_visible_rect().size
	var at := {}
	if main.started and main.sim != null and main.cam != null:
		for n in main.sim.nodes:
			if n.get("node_kind", "") == "junction":
				continue
			if not _marks.has(n["id"]):
				_marks[n["id"]] = _ball()
				main.add_child(_marks[n["id"]])
			_marks[n["id"]].global_position = n["pos"]
			var p: Vector2 = main.cam.unproject_position(n["pos"])
			at[str(n["id"])] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	elif main.menu_layer != null:
		if _squares == null:
			_squares = CanvasLayer.new()
			_squares.layer = 120
			add_child(_squares)
		for c in _squares.get_children():
			c.queue_free()
		for b in _keys():
			var q: Vector2 = (b as Control).get_global_rect().get_center()
			var r := ColorRect.new()
			r.color = Color(1, 0, 1)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.size = Vector2(12, 12)
			r.position = q - Vector2(6, 6)
			_squares.add_child(r)
			at[_name(b)] = [snappedf(q.x, 0.1), snappedf(q.y, 0.1)]
	var rs := RenderScale.current
	var s := JSON.stringify({"view": [vp.x, vp.y], "window": [get_window().size.x, get_window().size.y], "sub": [rs.sub.size.x, rs.sub.size.y] if rs != null else [],
			"sub2d": [rs.sub.size_2d_override.x, rs.sub.size_2d_override.y] if rs != null else [], "at": at})
	if s != _last:
		_last = s
		print("TAPVIEW " + s)


func _name(b: BaseButton) -> String:
	return "%s#%d" % [b.tooltip_text if b.tooltip_text != "" else (str(b.get("text")) if str(b.get("text")) != "" else str(b.name)), b.get_index()]


func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if watch:
		_watch(e.position)
		return
	if _idle():
		return
	var d := {"x": snappedf(e.position.x, 0.1), "y": snappedf(e.position.y, 0.1)}
	if main.started:
		d["node"] = main._node_at(main._ground(e.position), e.position)
		var g: Vector3 = main._ground(e.position)         # where the ground this press is taken for is DRAWN (the same spot, or picking is off)
		var q: Vector2 = main.cam.unproject_position(g) if g != Vector3.INF else Vector2(-9999, -9999)
		d["gx"] = snappedf(q.x, 0.1)
		d["gy"] = snappedf(q.y, 0.1)
		d["hud"] = main.hud.pointer_over_ui(e.position)
		main._tap_node = -1
		_after.call_deferred(d)                        # (the press goes on through the HUD to the match: what did the match take?)
		return
	else:
		d["key"] = ""
		for b in _keys():
			if (b as Control).get_global_rect().has_point(e.position):
				d["key"] = _name(b)
	print("TAPPROBE " + JSON.stringify(d))
	get_viewport().set_input_as_handled()            # (only the place is asked: nothing is pressed)


func _after(d: Dictionary) -> void:
	await get_tree().process_frame
	d["took"] = main._tap_node
	d["drag"] = main.drag_from
	print("TAPPROBE " + JSON.stringify(d))


func _aim() -> void:
	## The send gesture under way: what letting go here would do (printed when it changes).
	if not main.started or main.drag_from < 0 or not main._drag_out:
		return
	var m := get_viewport().get_mouse_position()
	var a: Dictionary = main._send_aim(main.drag_from, m)
	var t := JSON.stringify({"from": main.drag_from, "kind": a["kind"], "to": a.get("to", -1), "x": snappedf(m.x, 0.1), "y": snappedf(m.y, 0.1)})
	if t != _last_aim:
		_last_aim = t
		print("TAPAIM " + t)
