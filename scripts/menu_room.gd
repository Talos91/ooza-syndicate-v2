class_name MenuRoom
extends Control
## THE MENU ROOMS (2026-12-26, Astra's layers, References/Art direction 2026-12 - menus units first): the moving picture behind a menu.
##   main    the overlord's box over the arena (main-D): goo flows, the arena's lights breathe, he breathes, lamp glow, now and then a jar blinks
##   lobby   the copper door (lobby-layers): a platform per seat, the players' whole units on them; or one platform while you choose
##   pages   the quiet cavern behind ARMIES, PROFILE, GUIDE, MAPS, CHALLENGES ...
##   result  VICTORY / DEFEAT (home-A-layers): your unit on the big platform, the overlord's mood on his screen
## One room is in memory at a time: show_room() drops the last one's pictures. Everything is placed on Astra's 2880 x 1620 canvas;
## at() / box() turn canvas px into screen px. Pictures: tools/prep_menu_rooms.py, units: tools/prep_menu_units.py.

const DIR := "res://assets/ui/rooms/"
const CANVAS := Vector2(2880, 1620)
const CROP := Rect2(174, 225, 2532, 1170)          # what a 2532 x 1170 phone shows
const RECTS := {
	"main_lord": Rect2(400, 640, 1196, 524), "main_cart": Rect2(248, 900, 396, 612), "main_lamp": Rect2(116, 304, 628, 580),
	"main_jars": Rect2(336, 440, 376, 140), "lobby_screen": Rect2(1092, 148, 696, 392),
	"result_screens": Rect2(508, 0, 1948, 952), "result_stand": Rect2(776, 1004, 1324, 592), "result_ring": Rect2(932, 1004, 1016, 212),
	"result_back": Rect2(844, 460, 1192, 700), "result_front": Rect2(996, 1032, 888, 188)}
const JARS := [Rect2(341, 444, 76, 134), Rect2(420, 451, 70, 126), Rect2(494, 446, 75, 130), Rect2(572, 447, 69, 128), Rect2(642, 450, 65, 125)]
const LAMP := Color("ff9433")
const SCREEN := Rect2(1110, 268, 660, 248)         # the lobby's hanging screen: its glass
const FOUR := Rect2(-42, -29, 2964, 1667)          # four seats: the lobby drawn a little larger
const ASIDE := 384.0                               # canvas px the lobby moves left while you choose
const STANDS2 := [Vector3(399, 652, 676), Vector3(1450, 652, 676)]   # platforms: x, y, width in crop px
const STANDS4 := [Vector3(226, 690, 520), Vector3(766, 681, 484), Vector3(1285, 681, 484), Vector3(1788, 690, 516)]
const STAND_H := 0.49                              # a platform's height by its width
const FOOT := 0.27                                 # where the unit stands on it, a share of that height
const OVERLORD := Rect2(1046, 318, 767, 328)       # the results' screens
const SMALL := Rect2(817, 649, 213, 199)              # the small screen's glass: the winner celebrates on it
const SHARES := [Vector2(1911, 601), Vector2(2116, 556), Vector2(2116, 693), Vector2(1908, 720)]
const MAP := Rect2(1725, 734, 366, 194)               # the map's monitor; its slanted glass (the corners measured in result_screens.webp):
const MAP_GLASS := [Vector2(1751, 740), Vector2(2084, 740), Vector2(2049, 921), Vector2(1731, 895)]
const FEET := Vector2(1440, 1131)
const UNIT := 0.72                                 # canvas px per art px, every unit: AEGIS (the tallest with VEX) just reaches the screens

var kind := ""
var _sign: Control
var k := 1.0                                       # screen px per canvas px
var off := Vector2.ZERO
var units := []                                    # HomeUnit per platform (null: empty)
var _bits := []                                    # [node, canvas rect]
var _room_mat: ShaderMaterial
var _lord_mat: ShaderMaterial
var _lamp: TextureRect
var _glows := []                                   # [node, colour, low, high]
var _jar: TextureRect
var _jar_t := 3.0
var _burst: TextureRect                            # the overlord laughing / raging over his calmer picture
var _t := 0.0
var _stands := []                                  # per platform: {stand, light, unit, f, box}
var _four := false
var _solo := Rect2()


func _init() -> void:
	name = "MenuRoom"
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false


func show_room(which: String) -> void:
	if kind != which:
		_clear()
		kind = which
		match which:
			"main": _build_main()
			"lobby": _build_lobby()
			"pages":
				_build_room("pages")
				_room_mat.set_shader_parameter("haze", 1.0)
			"result": _build_result()
	visible = true
	set_process(true)
	fit()


func hide_room() -> void:
	_clear()
	visible = false
	set_process(false)


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	kind = ""
	_bits = []
	_glows = []
	_stands = []
	units = []
	_solo = Rect2()
	_four = false
	_lamp = null
	_jar = null
	_burst = null
	_t = 0.0
	_lord_mat = null
	_room_mat = null


# ------------------------------------------------------------------ placing
func fit() -> void:
	## The crop's full width always shows; a taller screen shows more of the canvas above and below, one taller than the canvas fills its
	## height and loses a little at the sides.
	var area := get_viewport_rect().size
	position = Vector2.ZERO
	size = area
	k = maxf(area.x / CROP.size.x, area.y / CANVAS.y)
	var top := clampf(CROP.get_center().y - area.y / k / 2.0, 0.0, maxf(0.0, CANVAS.y - area.y / k))
	if kind == "lobby":
		top = minf(top, 214.0)                         # the hanging screen is never cut
	off = Vector2(area.x / 2.0 - CROP.get_center().x * k, -top * k)
	for b in _bits:
		_put(b[0], box(b[1]))
	if _lord_mat != null:
		_lord_mat.set_shader_parameter("rise", 9.0 * k)
	_place_stands()
	if kind == "result" and not units.is_empty():
		units[0].size = size
		units[0].stand(at(FEET), UNIT * k)


func at(p: Vector2) -> Vector2:
	## A canvas point on the screen (the lobby moves aside while you choose and grows for four seats).
	if kind == "lobby":
		if _four:
			p = FOUR.position + p * FOUR.size.x / CANVAS.x
		if _solo.size.x > 0.0:
			p.x -= ASIDE
	return off + p * k


func box(r: Rect2) -> Rect2:
	var a := at(r.position)
	return Rect2(a, at(r.end) - a)


func _put(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


# ------------------------------------------------------------------ building
func _pic(t: Texture2D, r: Rect2, add := true) -> TextureRect:
	var x := TextureRect.new()
	x.texture = t
	x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	x.stretch_mode = TextureRect.STRETCH_SCALE
	x.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	x.mouse_filter = MOUSE_FILTER_IGNORE
	if add:
		add_child(x)
		_bits.append([x, r])
	return x


func _piece(n: String) -> TextureRect:
	return _pic(load(DIR + n + ".webp"), RECTS[n])


func _speed() -> float:
	return 0.0 if Juice.reduced() else 1.0


func _build_room(n: String) -> void:
	var r := _pic(load(DIR + n + ".webp"), Rect2(Vector2.ZERO, CANVAS))
	_room_mat = ShaderMaterial.new()
	_room_mat.shader = load("res://shaders/menu_room.gdshader")
	_room_mat.set_shader_parameter("fx", load(DIR + n + "_fx.webp"))
	_room_mat.set_shader_parameter("speed", _speed())
	r.material = _room_mat


func _lord(node: TextureRect, feed: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/menu_lord.gdshader")
	m.set_shader_parameter("feed", feed)
	m.set_shader_parameter("speed", _speed())
	node.material = m
	if feed == 0.0:
		_lord_mat = m


func _build_main() -> void:
	_build_room("main")
	_jar = _pic(AtlasTexture.new(), JARS[0])
	(_jar.texture as AtlasTexture).atlas = load(DIR + "main_jars.webp")
	_jar.visible = false
	_lord(_piece("main_lord"), 0.0)
	_piece("main_cart")
	_lamp = _piece("main_lamp")


func _build_lobby() -> void:
	_build_room("lobby")
	_sign = _piece("lobby_screen")


func _build_result() -> void:
	_build_room("result")
	_room_mat.set_shader_parameter("far", 0.655)
	_room_mat.set_shader_parameter("calm", 0.5)


# ------------------------------------------------------------------ the lobby's platforms
func seats(list: Array, solo := Rect2()) -> void:
	## list: per seat {f: faction or "", col: Color}. solo (screen px; its height is ignored): one platform there, for list[0] alone.
	_solo = solo
	if is_instance_valid(_sign):                       # (choosing: the panel lies over it, an empty half would look out)
		_sign.visible = not (HudI5.on() and solo.size.x > 0.0)
	_four = list.size() > 2
	var same := _stands.size() == list.size()          # (the panel opened or closed: nobody was picked)
	while _stands.size() > list.size():
		var s: Dictionary = _stands.pop_back()
		for n in ["stand", "light", "unit"]:
			if s[n] != null:
				s[n].queue_free()
	while _stands.size() < list.size():
		var s := {"stand": _pic(load(DIR + "stand.webp"), Rect2(), false), "light": _pic(load(DIR + "stand_light.webp"), Rect2(), false), "unit": null, "f": ""}
		add_child(s["stand"])
		add_child(s["light"])
		_stands.append(s)
	units = []
	for i in range(list.size()):
		var s: Dictionary = _stands[i]
		var f := str(list[i]["f"])
		var col: Color = list[i]["col"]
		(s["light"] as TextureRect).modulate = col.lerp(Color.WHITE, 0.12) if f != "" else Color(0.45, 0.55, 0.6)
		if s["f"] != f:
			var other: bool = same and s["f"] != "" and f != ""
			if s["unit"] != null:
				s["unit"].queue_free()
			s["unit"] = _unit(f, col) if f != "" else null
			s["f"] = f
			if other:
				s["unit"].chosen()
		elif s["unit"] != null:
			s["unit"].colour(col)
		units.append(s["unit"])
	fit()


func _unit(f: String, col: Color) -> HomeUnit:
	var u := HomeUnit.new()
	u.exact = true                                # unit, platform light and plate: one colour
	u.setup(f, col, null, false)
	add_child(u)
	return u


func stand_box(i: int) -> Rect2:
	## A platform's place on the screen.
	return _stands[i]["box"]


func _place_stands() -> void:
	for i in range(_stands.size()):
		var s: Dictionary = _stands[i]
		var b: Rect2
		if _solo.size.x > 0.0:
			b = Rect2(_solo.position, Vector2(_solo.size.x, _solo.size.x * STAND_H))
		else:
			var q: Vector3 = (STANDS4 if _four else STANDS2)[i]
			b = Rect2(off + (CROP.position + Vector2(q.x, q.y)) * k, Vector2(q.z, q.z * STAND_H) * k)
		s["box"] = b
		_put(s["stand"], b)
		_put(s["light"], b)
		if s["unit"] != null:
			var u: HomeUnit = s["unit"]
			u.position = Vector2.ZERO
			u.size = size
			var share := 1.02 if _solo.size.x > 0.0 else (0.90 if _four else 0.80)
			u.stand(Vector2(b.get_center().x, b.position.y + b.size.y * FOOT), b.size.x * share / 768.0)


# ------------------------------------------------------------------ VICTORY / DEFEAT
func result(d: Dictionary) -> void:
	## d: f, col (your unit), won, draw, winner, winner_col (the winner's army and colour, for the small screen), map (Texture2D).
	kind = ""                                          # (always built anew: the unit starts its pose with the screen)
	show_room("result")
	var won := bool(d["won"])
	var lost := not won and not bool(d["draw"])
	var col: Color = d["col"]
	var low := 0.5 if lost else 1.0
	_room_mat.set_shader_parameter("dim", low)
	_room_mat.set_shader_parameter("sat", 0.72 if lost else 1.0)
	var glow := 0.10 if lost else 1.0
	_glows.append([_piece("result_back"), col, 0.72 * glow, 0.92 * glow])
	var lord := _pic(load(DIR + "lord_%s.webp" % ("angry" if lost else ("pleased" if won else "calm"))), OVERLORD.grow(3.0))
	_lord(lord, 1.0)
	if not bool(d["draw"]):                            # now and then it overcomes him
		_burst = _pic(load(DIR + "lord_%s.webp" % ("rage" if lost else "laugh")), OVERLORD.grow(3.0))
		_lord(_burst, 1.0)
		_burst.modulate.a = 0.0
	var ws := WinnerGlass.new()
	ws.mouse_filter = MOUSE_FILTER_IGNORE
	ws.clip_contents = true
	add_child(ws)
	_bits.append([ws, SMALL.grow(3.0)])
	if not bool(d["draw"]):
		ws.show_winner(str(d["winner"]), d["winner_col"])
	var sh := Shares.new()
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	sh.way = -1 if lost else (1 if won else 0)
	add_child(sh)
	_bits.append([sh, Rect2(1905, 553, 214, 170)])
	var mp := MapGlass.new()
	mp.mouse_filter = MOUSE_FILTER_IGNORE
	mp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mp.pic = d["map"]
	mp.tint = Color(1.05, 1.08, 1.10) if lost else Color(1.45, 1.5, 1.5)
	add_child(mp)
	_bits.append([mp, MAP])
	_piece("result_screens").modulate = Color(low, low, low, 1.0)
	_piece("result_stand").modulate = Color(low, low, low, 1.0)
	_glows.append([_piece("result_ring"), col.lerp(Color.WHITE, 0.12), 0.28 if lost else 0.9, 0.34 if lost else 1.0])
	var u := _unit(str(d["f"]), col)
	units = [u]
	if lost:
		u.modulate = Color(0.8, 0.8, 0.8)
	if not bool(d["draw"]):
		u.act("win" if won else "lose")
	_glows.append([_piece("result_front"), col, 0.70 * glow, 1.0 * glow])
	fit()
	_tick(0.0)


# ------------------------------------------------------------------ life
func _process(dt: float) -> void:
	_tick(dt)


func _tick(dt: float) -> void:
	if Juice.reduced():
		dt = 0.0
	_t += dt
	if _lamp != null:
		_lamp.modulate = Color(LAMP, 0.80 + 0.12 * sin(_t * 1.3) + 0.05 * sin(_t * 7.3) * sin(_t * 2.9))
	for g in _glows:
		g[0].modulate = Color(g[1], lerpf(g[2], g[3], 0.5 + 0.5 * sin(_t * 1.15)))
	if _burst != null:
		var q := fposmod(_t - 0.9, 8.5)
		_burst.modulate.a = 0.0 if _t < 0.9 else clampf(q / 0.18, 0.0, 1.0) * clampf((3.4 - q) / 0.35, 0.0, 1.0)
	if _jar != null:
		_jar_t -= dt
		if _jar_t <= 0.0:
			_jar.visible = not _jar.visible
			_jar_t = 0.17 if _jar.visible else randf_range(1.6, 5.0)
			if _jar.visible:
				var i := randi() % JARS.size()
				var a := _jar.texture as AtlasTexture
				a.region = Rect2((JARS[i] as Rect2).position - (RECTS["main_jars"] as Rect2).position, (JARS[i] as Rect2).size)
				_bits.filter(func(b): return b[0] == _jar)[0][1] = JARS[i]
				_put(_jar, box(JARS[i]))


class WinnerGlass extends Control:
	## The small screen: the winner celebrating, the same living pictures as on its own VICTORY. Nobody won: dark glass.
	const FOOT_Y := 0.945                              # where it stands, a share of the glass
	var unit: HomeUnit
	var col := Color("0c1a1d")
	var _art := Vector2.ONE                            # art px its dance takes up

	func show_winner(f: String, c: Color) -> void:
		col = c
		unit = HomeUnit.new()
		unit.setup(f, c, null, false)
		unit.act("win")
		add_child(unit)
		var b := Rect2()
		for q in HomeUnit.MOODS["win"]:
			var a := HomeUnit._rect(UnitPoses.AT[unit.faction + "_" + q]["art"])
			b = a if b.size == Vector2.ZERO else b.merge(a)
		var side := maxf(UnitPoses.FOOT.x - b.position.x, b.end.x - UnitPoses.FOOT.x)
		_art = Vector2(side * 2.0 + 60.0, (UnitPoses.FOOT.y - b.position.y) * 1.05)     # (the sway and the stretch beside it)
		resized.connect(_stand)
		_stand()

	func _stand() -> void:
		unit.size = size
		unit.stand(size * Vector2(0.5, FOOT_Y), minf(size.x / _art.x, size.y * (FOOT_Y - 0.02) / _art.y))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("060b0c"))
		if unit == null:
			return
		var c := size * Vector2(0.5, 0.62)             # its colour behind it, fading to the edges
		for i in range(24):
			var a := TAU * i / 24.0
			var e := TAU * (i + 1) / 24.0
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * size * 0.78, c + Vector2.from_angle(e) * size * 0.78]),
					PackedColorArray([Color(col.darkened(0.35), 0.75), Color(col, 0.0), Color(col, 0.0)]))


class MapGlass extends Control:
	## The map on its slanted glass: the whole picture inside the four corners, a little under the frame, the glass's shine over it.
	const UNDER := 0.018                               # how far it reaches under the frame, a share of the glass
	const COLS := 6
	var pic: Texture2D
	var tint := Color.WHITE

	func _q(u: float, v: float) -> Vector2:
		var c := []
		for p in MAP_GLASS:
			c.append((p - MAP.position) * size / MAP.size)
		return (c[0] as Vector2).lerp(c[1], u).lerp((c[3] as Vector2).lerp(c[2], u), v)

	func _quad(a: Vector2, b: Vector2) -> PackedVector2Array:
		return PackedVector2Array([_q(a.x, a.y), _q(b.x, a.y), _q(b.x, b.y), _q(a.x, b.y)])

	func _draw() -> void:
		var o := Vector2(-UNDER, -UNDER * 2.0)
		var e := Vector2.ONE - o
		draw_colored_polygon(_quad(o, e), Color("060b0c"))
		if pic != null:
			var wide := (MAP_GLASS[0] as Vector2).distance_to(MAP_GLASS[1]) / (MAP_GLASS[0] as Vector2).distance_to(MAP_GLASS[3])
			var s := Vector2(1.0, wide / pic.get_size().aspect()) if pic.get_size().aspect() > wide else Vector2(pic.get_size().aspect() / wide, 1.0)
			if s.x > 0.86 and s.y > 0.86:                  # nearly the glass's shape: fill it; else (a stock picture) whole, on dark
				s = Vector2.ONE
			var a := Vector2(0.5, 0.5) - s / 2.0
			for i in range(COLS):                          # (in columns: two triangles alone would bend the picture along their edge)
				var u0 := float(i) / COLS
				var u1 := float(i + 1) / COLS
				draw_polygon(_quad(Vector2(a.x + s.x * u0, a.y), Vector2(a.x + s.x * u1, a.y + s.y)), PackedColorArray([tint]),
						PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), pic)
		var hi := Color(0.85, 1.0, 1.0, 0.17 * minf(tint.b, 1.2))     # the shine: a slanted band from the upper left, a thin one beside it
		var no := Color(hi, 0.0)
		draw_polygon(PackedVector2Array([_q(o.x, o.y), _q(0.34, o.y), _q(0.12, e.y), _q(o.x, e.y)]), PackedColorArray([hi, Color(hi, hi.a * 0.55), no, no]))
		draw_polygon(PackedVector2Array([_q(0.39, o.y), _q(0.44, o.y), _q(0.22, e.y), _q(0.17, e.y)]), PackedColorArray([Color(hi, hi.a * 0.6), Color(hi, hi.a * 0.6), no, no]))
		var dark := Color(0.0, 0.02, 0.03, 0.45)           # the glass darkens towards the foot
		draw_polygon(_quad(Vector2(o.x, 0.8), e), PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark]))


class Shares extends Control:
	## The share price on its sloping glass: up when you win, down when you lose.
	const UP := [0.10, 0.22, 0.16, 0.38, 0.30, 0.52, 0.47, 0.72, 0.90]
	var way := 1

	func _q(u: float, v: float) -> Vector2:
		var c := []
		for p in SHARES:
			c.append((p - Vector2(1905, 553)) * size / Vector2(214, 170))
		return (c[0] as Vector2).lerp(c[1], u).lerp((c[3] as Vector2).lerp(c[2], u), v)

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([_q(-0.02, -0.03), _q(1.02, -0.03), _q(1.02, 1.03), _q(-0.02, 1.03)]), Color(0.02, 0.09, 0.10) if way >= 0 else Color(0.08, 0.03, 0.04))
		var ink := Color("3fe0c8") if way >= 0 else Color("e8584a")
		for i in range(1, 5):
			draw_line(_q(i / 5.0, 0.0), _q(i / 5.0, 1.0), Color(ink, 0.14), 1.0, true)
			draw_line(_q(0.0, i / 5.0), _q(1.0, i / 5.0), Color(ink, 0.14), 1.0, true)
		var pts := PackedVector2Array()
		for i in range(UP.size()):
			var v: float = UP[i] if way != 0 else 0.5 + 0.12 * sin(i * 2.4)
			pts.append(_q(0.08 + 0.84 * i / (UP.size() - 1), 1.0 - v if way >= 0 else v))
		draw_polyline(pts, ink, maxf(1.5, size.x * 0.022), true)
