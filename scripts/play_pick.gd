class_name PlayPick
extends Control
## PLAY's selector (Daniele 2026-12-28: "when you click play a small selector comes up vs ai / online and you select the mode you want"): a plate
## that rises out of the bottom bar over the page you are on, with two keys. VS AI = the lobby against the AI, ONLINE = HOST or JOIN in the same
## plate (back into the seat you dropped out of, when there is one). PLAY again, a tap beside it or the browser's back closes it.
## The layer draws the bar once more over the plate, so the plate comes from behind it; the frame's own bar hides meanwhile.

const RISE := 0.15
const PLATE := Rect2(626, 700, 1280, 350)             # shape px, from the bar's foot; what is under 996 lies behind the bar
const KEY := Vector2(590, 204)
const FOOT := 940.0                                   # the keys' lower edge (PLAY starts at 960)

var m
var p: PageI5
var step := ""                                        # "" the modes, "online" HOST / JOIN
var plate: Control
var shade: ColorRect
var _x := 0.0
var _closing := false
var _back := false                                    # the browser has a step of ours to go back
var _t := 0.0
static var test_why = null                            # tests: what reason() says off the web
static var _server := ""                              # "" nothing known, "ok", "away"
static var _asked_at := -1e9


static func toggle(menu) -> void:
	if HudI5.net().in_room():                               # (looking at ARMIES out of a room: PLAY leads back into it)
		menu.show_lobby()
		return
	if is_instance_valid(menu._play_pick) and not menu._play_pick._closing:
		menu._play_pick.close()
		return
	drop(menu)
	var d: Dictionary = menu.frame_i5().parts.get("bar", {})
	if d.is_empty():
		return
	var n := PlayPick.new()
	n.m = menu
	n.name = "PlayPick"
	n.p = PageI5.new()
	for v in ["m", "u", "o", "size", "page", "full", "tight"]:
		n.p.set(v, d["page"].get(v))
	menu._play_pick = n
	menu.add_child(n)
	n.position = menu._frame.position
	n.scale = menu._frame.scale
	n.size = n.p.size
	n._ask_server()
	n._web_back(true)
	n._draw_all()
	d["node"].visible = false


static func drop(menu) -> void:
	## Gone at once (another page comes).
	var n = menu._play_pick
	menu._play_pick = null
	if is_instance_valid(n):
		n._web_back(false)
		n.queue_free()
		n.visible = false
	if is_instance_valid(menu._frame) and menu._frame.parts.has("bar"):
		menu._frame.parts["bar"]["node"].visible = true


func close() -> void:
	_closing = true
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	_x = clampf(_x + minf(dt, 0.034) / RISE * (-1.0 if _closing else 1.0), 0.0, 1.0)
	_place()
	if _closing and _x <= 0.0:
		drop(m)
		return
	_t += dt
	if _t > 0.1 and OS.has_feature("web"):
		_t = 0.0
		if _back and bool(JavaScriptBridge.eval("!!window.__oozePop", true)):
			_back = false                                # (the browser went that step itself)
			close()
			return
		var was := reason()
		var a = JavaScriptBridge.eval("window.__oozeAlive||''", true)
		_server = str(a) if str(a) != "" else _server
		if reason() != was or was != str(get_meta("why", was)):
			_draw_all()


func _place() -> void:
	var e := 1.0 - pow(1.0 - _x, 3.0)
	if is_instance_valid(plate):
		plate.position.y = 0.0 if Juice.reduced() else (1.0 - e) * 300.0 * p.u
		plate.modulate.a = clampf(_x * 2.5, 0.0, 1.0)
		shade.color.a = 0.5 * e


static func reason() -> String:
	## Why ONLINE cannot be played now ("" it can).
	if not OS.has_feature("web"):
		return "Browser only" if test_why == null else str(test_why)
	if not bool(JavaScriptBridge.eval("navigator.onLine!==false", true)):
		return "No connection"
	return "Server away" if _server == "away" else ""


func _ask_server() -> void:
	## Is the room server there? One empty connection, closed at once; asked again after 20 s.
	if not OS.has_feature("web") or Time.get_ticks_msec() - _asked_at < 20000.0 and _server == "ok":
		return
	_asked_at = Time.get_ticks_msec()
	JavaScriptBridge.eval("(function(){window.__oozeAlive='';try{var w=new WebSocket(%s),t=setTimeout(function(){end('away')},6000);function end(s){clearTimeout(t);if(!window.__oozeAlive)window.__oozeAlive=s;try{w.close()}catch(e){}}w.onopen=function(){end('ok')};w.onerror=function(){end('away')}}catch(e){window.__oozeAlive='away'}})()" % JSON.stringify(HudI5.net().relay_url()), true)


func _web_back(on: bool) -> void:
	## The browser's back closes the selector instead of leaving the game.
	if not OS.has_feature("web") or on == _back:
		return
	_back = on
	JavaScriptBridge.eval("(function(){if(!window.__oozeBack){window.__oozeBack=1;addEventListener('popstate',function(){window.__oozePop=1})}window.__oozePop=0;if(%s)history.pushState({ooze:'play'},'');else if(history.state&&history.state.ooze==='play')history.back()})()" % str(on), true)


func _draw_all() -> void:
	for c in get_children():
		c.queue_free()
		remove_child(c)
	var why := reason()
	set_meta("why", why)
	shade = ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.0, 0.01, 0.015, 0.0)
	shade.position = -p.page
	shade.size = p.full
	add_child(shade)
	var out := Control.new()                             # a tap beside it closes it
	out.name = "TapOut"
	out.position = -p.page
	out.size = p.full
	out.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			Sfx.play_ui("back")
			close.call_deferred())
	add_child(out)
	plate = Control.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size = size
	add_child(plate)
	var keep := p.o
	p.st = MenuBits.stage(m, plate, size)
	p.over()
	p.o.y = p.size.y - PageI5.S.y * p.u
	var h := maxf(KEY.y, p.need() + 6.0)
	var top := FOOT - h
	var box := Rect2(PLATE.position.x, top - 36.0, PLATE.size.x, 1050.0 - top + 36.0)
	var stop := p.hit(box, "", Callable())               # (between the keys: nothing)
	stop.name = "PlayPlate"
	p.put("panel", box)
	var x := box.position.x + 42.0
	var two := []
	var net = HudI5.net()
	if step == "":
		var seat: String = "" if net.rejoin.is_empty() else str(net.rejoin["code"])
		two = [["VS AI", "Map and level", "ai", m.show_setup, false],
			["ONLINE", why if why != "" else ("Back to %s" % seat if seat != "" else "With a friend"), "online",
				(func(): m.open_room("reconnect")) if seat != "" else (func():
					step = "online"
					_draw_all()), why != ""]]
	else:
		two = [["HOST", why if why != "" else "Open a room", "host", func(): m.open_room("host"), why != ""],
			["JOIN", why if why != "" else "Type a code", "join", m.open_join, why != ""]]
	for it in two:
		_key(Rect2(Vector2(x, top), Vector2(KEY.x, h)), it)
		x += KEY.x + 16.0
	p.o = keep
	var foot := Control.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.size = size
	add_child(foot)
	p.st = MenuBits.stage(m, foot, size)
	p.over()
	p._bar(m._bar_sel)
	for b in foot.find_children("*", "Button", true, false):
		if b.text == "PLAY":                             # (open: PLAY closes it again)
			Sfx.mark(b, "back")
	_place()


func _key(r: Rect2, it: Array) -> void:
	var off: bool = it[4]
	var lit: bool = step == "" and not off and UiKit.last_play() == it[2]
	var ink := Kit45.MUTED44 if off else Kit45.INK44
	p.put("key-oval", r, Color(0.6, 0.6, 0.6) if off else Color.WHITE)
	if lit:
		var q := p.at(r)
		p.art.calls.append(func(ci): PageI5.light(ci, "key-oval", q, p.u, PageI5.lit()))
	var lo := Kit45.floor_px(m) / p.u                    # icon and words = one group in the middle of the key
	var w0 := UiKit.HEAD.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(63.0, lo)
	var w1 := UiKit.BODY.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * maxf(39.0, lo)
	var w := minf(maxf(w0, w1) + 2.0, r.size.x - 190.0)
	var x := r.get_center().x - (w + 96.0 + 30.0) / 2.0
	var i := p.at(Rect2(x, r.get_center().y - 48, 96, 96))
	p.art.calls.append(func(ci): icon(ci, it[2], i, ink))
	var two := HudI5.two(r.get_center().y, 60.0, 0.7 * maxf(63.0, lo), 0.643 * maxf(39.0, lo))
	p.say(it[0], Rect2(x + 126.0, two.x - 37, w, 74), 21.0, ink, true, -1, lit)
	p.say(it[1], Rect2(x + 126.0, two.y - 23, w, 46), 13.0, ink if lit or off else Kit45.TEAL44, false, -1, lit)
	p.hit(r, it[0], it[3], off).tooltip_text = it[1]


static func icon(ci: CanvasItem, id: String, r: Rect2, col: Color) -> void:
	## Drawn in the line style of the bar's icons.
	var c := r.get_center()
	var s := r.size.x
	var w := s * 0.075
	var ln := func(a: Vector2, b: Vector2) -> void: ci.draw_line(c + a * s, c + b * s, col, w, true)
	match id:
		"ai":                                              # a chip
			var pts := HudP1.round_rect_pts(Rect2(c - Vector2(0.27, 0.27) * s, Vector2(0.54, 0.54) * s), s * 0.07)
			pts.append(pts[0])
			ci.draw_polyline(pts, col, w, true)
			ci.draw_rect(Rect2(c - Vector2(0.10, 0.10) * s, Vector2(0.20, 0.20) * s), col)
			for t in [-0.13, 0.13]:
				for e in [-1.0, 1.0]:
					ln.call(Vector2(t, 0.27 * e), Vector2(t, 0.45 * e))
					ln.call(Vector2(0.27 * e, t), Vector2(0.45 * e, t))
		"online":                                          # the globe
			ci.draw_arc(c, s * 0.42, 0.0, TAU, 48, col, w, true)
			ln.call(Vector2(-0.42, 0), Vector2(0.42, 0))
			var pts := PackedVector2Array()
			for k in range(41):
				var a := TAU * k / 40.0
				pts.append(c + Vector2(cos(a) * 0.19, sin(a) * 0.42) * s)
			ci.draw_polyline(pts, col, w, true)
		"host":
			ci.draw_arc(c, s * 0.42, 0.0, TAU, 48, col, w, true)
			ln.call(Vector2(-0.2, 0), Vector2(0.2, 0))
			ln.call(Vector2(0, -0.2), Vector2(0, 0.2))
		"join":                                            # in through the door
			ci.draw_polyline(PackedVector2Array([c + Vector2(0.02, -0.4) * s, c + Vector2(0.38, -0.4) * s, c + Vector2(0.38, 0.4) * s, c + Vector2(0.02, 0.4) * s]), col, w, true)
			ln.call(Vector2(-0.42, 0), Vector2(0.14, 0))
			ln.call(Vector2(-0.04, -0.18), Vector2(0.15, 0))
			ln.call(Vector2(-0.04, 0.18), Vector2(0.15, 0))
