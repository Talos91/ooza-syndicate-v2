class_name EndMapView
extends Control
## The result's map monitor, large (Daniele 2026-12-28: "tap the final map picture to see it large, tap again to close"). It grows out of the monitor;
## a tap anywhere closes it. It opens with the monitor's own picture and swaps in a sharp one a few frames later (EndPicture.large).

var pic: Texture2D
var name_text := ""
var from := Rect2()                                   # the monitor on the screen, in this layer's units
var u := 1.0                                          # one point
var m                                                 # the screen (Kit45's font floor)
var _t := 0.0
var _hi: SubViewport = null


static func open(screen, layer: Control, main: Node, picture: Texture2D, map_name: String, start: Rect2, point: float) -> EndMapView:
	var v := EndMapView.new()
	v.name = "EndMapView"
	v.m = screen
	v.pic = picture
	v.name_text = map_name
	v.from = start
	v.u = point
	v.position = -layer.position / layer.scale
	v.size = layer.get_viewport_rect().size / layer.scale
	v.from.position -= v.position
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.set_meta("modal", true)
	layer.add_child(v)
	if Juice.reduced():
		v._t = 1.0
	v._sharpen(main)
	return v


func _sharpen(main: Node) -> void:
	var e := EndPicture.of(main)
	if e == null:
		return                                         # (no picture of the end: the map's stock picture stays)
	_hi = await e.large(self, int(_frame().size.x * get_global_transform_with_canvas().get_scale().x))
	if _hi != null and is_instance_valid(self):
		pic = _hi.get_texture()
		queue_redraw()


func _frame() -> Rect2:
	## The open picture: as large as the screen lets it, its shape kept, room for the name above and the hint below.
	var a := pic.get_size().aspect() if pic != null else 1.0 / EndPicture.SHAPE
	var room := Vector2(size.x - 44.0 * u, size.y - 60.0 * u)
	var w := minf(room.x, room.y * a)
	return Rect2((size - Vector2(w, w / a)) / 2.0, Vector2(w, w / a))


func _process(dt: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + dt / 0.18)
		queue_redraw()


func _draw() -> void:
	var k := 1.0 - pow(1.0 - _t, 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.025, 0.94 * k))
	var to := _frame()
	var r := Rect2(from.position.lerp(to.position, k), from.size.lerp(to.size, k))
	draw_rect(r.grow(4.0 * u), Color("0b0908"))
	draw_rect(r.grow(4.0 * u), Color("96623a"), false, 1.6 * u)
	if pic != null:
		draw_texture_rect(pic, r, false)
	draw_rect(r, Color("3a2415"), false, 1.0 * u)
	if k > 0.98:
		_word(name_text.to_upper(), to.position.y - 11.0 * u, 16.0, Kit45.INK44, true)
		_word("TAP TO CLOSE", to.end.y + 23.0 * u, 13.0, Kit45.MUTED44, false)


func _word(t: String, base: float, pt: float, col: Color, head: bool) -> void:
	var f: Font = UiKit.HEAD if head else UiKit.BODY
	var px := int(ceil(maxf(pt * u, Kit45.floor_px(m))))
	draw_string(f, Vector2((size.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) / 2.0, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		Sfx.play_ui("back")
		queue_free()
