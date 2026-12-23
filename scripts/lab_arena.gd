class_name LabArena
extends CanvasLayer
## LAB BUILD, ARENA A TEST (2026-12-24; export preset "Web Lab Arena", feature arena_lab, or --arena-lab for a test run). VIEW ONLY.
## HOME: a panel over the TV - PLAY Y-06 VS AI (your army and AI level as set), the LOOK switch and the ENDING switch (LAST STAND /
## GOO SURGE, Rules.goo_surge: it counts for every vs-AI match on any map; --lab-ending=surge / surge-even starts with it on).
## MATCH: bottom left, the frame-time readout (screenshot it) and the LOOK switch: it restarts the same match in the other look.
## Any other build never creates this node, and ArenaA.on stays false there.

const MAP := "res://maps4/Y-06-strait-2.json"
const WINDOW := 5.0                                  # s of play the readout averages
static var on := OS.has_feature("arena_lab") or "--arena-lab" in OS.get_cmdline_user_args()

var main: Node
var _home: Panel
var _match: Panel
var _text: Label
var _u := 0.0                                        # viewport units per point
var _keys := {}
var _ms := PackedFloat32Array()
var _sum := 0.0
var _last := 0
var _say := 0.0
var _n_all := 0                                      # the whole match so far
var _sum_all := 0.0


static var _flips := int(PaintedTrial.knob("--lab-flip=", 0.0))   # tests: press the switch this many times, then play on


static var _asked := false                           # the start argument is read once (a restart reloads the scene)


static func boot(host: Node) -> void:
	if on and not Net.dedicated:
		var l := LabArena.new()
		l.main = host
		host.add_child(l)


static func look_name() -> String:
	return "ARENA A" if ArenaA.on else "TODAY"


func _ready() -> void:
	name = "LabArena"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lab-ending=") and not _asked:
			Rules.goo_surge = arg.contains("surge")
			Rules.surge_even = arg.contains("even")
	_asked = true
	layer = 2                                        # over the HUD (1), under the VERSUS card (6)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _box(pos: Vector2, dims: Vector2) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.86)
	sb.border_color = Color(0.35, 0.85, 0.85, 0.8)
	sb.set_border_width_all(maxi(1, int(_u)))
	sb.set_corner_radius_all(int(6.0 * _u))
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = dims
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(p)
	return p


func _label(p: Control, r: Rect2, text: String, pt: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position * _u
	l.size = r.size * _u
	l.add_theme_font_override("font", UiKit.BODY)
	l.add_theme_font_size_override("font_size", int(round(pt * _u)))
	l.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", int(-2.0 * _u))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l


func _key(p: Control, id: String, r: Rect2, text: String, lit: bool, call: Callable, pt := 14.0) -> void:
	var b := Button.new()
	b.name = id
	b.text = text
	b.position = r.position * _u
	b.size = r.size * _u
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiKit.BODY)
	b.add_theme_font_size_override("font_size", int(round(pt * _u)))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.72, 0.25) if lit else Color(0.14, 0.18, 0.22)
		if st == "pressed":
			sb.bg_color = sb.bg_color.lightened(0.2)
		sb.set_corner_radius_all(int(5.0 * _u))
		b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_color" if st == "normal" else "font_%s_color" % st, Color(0.08, 0.07, 0.05) if lit else Color(0.9, 0.9, 0.88))
	b.pressed.connect(call)
	p.add_child(b)
	_keys[id] = b


func _build(home: bool) -> void:
	## (again whenever the screen changes size)
	for p in [_home, _match]:
		if p != null:
			p.queue_free()
	_home = null
	_match = null
	_text = null
	_keys = {}
	if home:
		var tv := _tv()
		_home = _box(tv.position, tv.size)
		var w := tv.size.x / _u
		var h := tv.size.y / _u
		_label(_home, Rect2(8, 2, w - 16, h - 104), "LAB  %s   LOOK + ENDING" % Rules.VERSION, 13.0)
		_key(_home, "Play", Rect2(8, h - 100, w - 16, 44), "PLAY Y-06 VS AI", true, play)
		var a := (w - 34.0) * 0.21                      # look keys; the ending keys are wider
		var e := (w - 34.0) * 0.29
		_key(_home, "Today", Rect2(8, h - 50, a, 44), "LOOK\nTODAY", not ArenaA.on, look.bind(false), 11.5)
		_key(_home, "Arena", Rect2(12 + a, h - 50, a, 44), "LOOK\nARENA A", ArenaA.on, look.bind(true), 11.5)
		_key(_home, "LastStand", Rect2(22 + 2.0 * a, h - 50, e, 44), "ENDING\nLAST STAND", not Rules.goo_surge, ending.bind(false), 11.5)
		_key(_home, "GooSurge", Rect2(26 + 2.0 * a + e, h - 50, e, 44), "ENDING\nGOO SURGE", Rules.goo_surge, ending.bind(true), 11.5)
	else:
		var vp := get_viewport().get_visible_rect().size
		var safe := _inset()
		_match = _box(Vector2(safe + 6.0 * _u, vp.y - 89.0 * _u), Vector2(160, 86) * _u)   # clear of the nearest platform (its taps); over the map's name
		_text = _label(_match, Rect2(5, 47, 153, 36), "", 9.5)
		_key(_match, "Today", Rect2(3, 3, 75, 44), "TODAY", not ArenaA.on, look.bind(false))
		_key(_match, "Arena", Rect2(82, 3, 75, 44), "ARENA A", ArenaA.on, look.bind(true))


func _inset() -> float:
	## the left notch, viewport units
	var win := DisplayServer.window_get_size()
	var s := DisplayServer.get_display_safe_area()
	return maxf(0.0, float(s.position.x)) * get_viewport().get_visible_rect().size.x / maxf(1.0, float(win.x)) if s.size.x > 0 and s.size.x < win.x else 0.0


func _tv() -> Rect2:
	var m: Node = main.get("menu_layer")
	var tv := m.find_child("HomeTV", true, false) as Control if m != null and is_instance_valid(m) else null
	return tv.get_global_rect() if tv != null and tv.is_visible_in_tree() else Rect2()


func _process(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0 if _last > 0 else 0.0
	_last = now
	if main == null:
		return
	var u := 1.0 / maxf(UiKit.pt_per_px(get_viewport().get_visible_rect().size), 0.0001)
	var in_match: bool = bool(main.get("started")) and main.get("menu_layer") == null and not get_tree().paused and not main.paused and not main.sim.over
	var tv := Rect2() if in_match else _tv()
	if not is_equal_approx(u, _u) or (tv.has_area() and (_home == null or _home.position != tv.position)) or (in_match and _match == null):
		_u = u
		if tv.has_area() or in_match:
			_build(tv.has_area())
	if _home != null:
		_home.visible = tv.has_area()
	if _match != null:
		_match.visible = in_match and not Net.online() and not "--lab-hide" in OS.get_cmdline_user_args()
	if not in_match or _text == null:
		return
	if _flips > 0:
		_flips -= 1
		look(not ArenaA.on)
		return
	if main.sim.time < 2.0 or ms <= 0.0:             # the first frames load and compile
		return
	_ms.append(ms)
	_sum += ms
	_n_all += 1
	_sum_all += ms
	while _sum > WINDOW * 1000.0 and _ms.size() > 1:
		_sum -= _ms[0]
		_ms.remove_at(0)
	_say -= dt
	if _say > 0.0:
		return
	_say = 0.5
	_text.text = readout()


func readout() -> String:
	var s := _ms.duplicate()
	s.sort()
	var avg := _sum / maxf(1.0, s.size())
	return "%s %s  %d FPS (cap %d)  avg %.1f ms\n5%% slow %.1f ms  worst %.0f ms\nmatch avg %.1f ms  3D x%.2f  draw %d" % [look_name(), "SURGE" if main.sim.surge_on else "LS", roundi(1000.0 / maxf(avg, 0.01)),
		Engine.max_fps, avg, s[int((s.size() - 1) * 0.95)], s[-1], _sum_all / maxf(1.0, _n_all), RenderScale.scale_now(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]


func play() -> void:
	var m = main.get("menu_layer")
	if m == null:
		return
	m.map_path = MAP
	m.mode = "1v1"
	m.deploy()


func ending(surge: bool) -> void:
	## Home only: the ending counts from the next match on.
	if surge == Rules.goo_surge or Net.online() or Net.in_room() or main.get("menu_layer") == null:
		return
	Rules.goo_surge = surge
	_build.call_deferred(true)


func look(arena: bool) -> void:
	if arena == ArenaA.on or Net.online() or Net.in_room():
		return
	ArenaA.switch_to(arena)
	if main.get("menu_layer") == null:
		main.restart.call_deferred()                   # the same map, armies and AI from 0:00; after the tap is done (this button goes with the scene)
	else:
		_build(true)
