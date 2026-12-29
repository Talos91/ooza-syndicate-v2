class_name VatWindow
extends RefCounted
## THE VAT WINDOW OF ARMIES (2026-12-29): Astra's round 16 in exact shapes (tools/vat_window_exact.py, installed by vat_window_install.py). Back to front:
## wall, pool, ripples, the living unit, goo in front, stream, glass, ring with wings, collar and neck, name plate.
## Every part is the whole canvas (CANVAS, px of the drawing) at one scale, K page px per canvas px, both ways: nothing is ever stretched.

const CANVAS := Vector2(1340, 1240)
const K := 0.5
const MID := Vector2(750, 600)                       # the ring's middle on the canvas; opening radius 450
const LAND := Vector2(384, 800)                      # where the stream meets the pool
const FEET := Vector2(750, 892)                      # where the unit stands: a little under the pool's front edge, so it rises out of the goo
const UNIT := 0.48                                   # page px per art px
const PLATE := Rect2(222, 1105, 1056, 132)
const BUBBLES := [[514, 884, 15.0], [694, 946, 11.0], [962, 908, 26.0]]
const OUTER := [262.0, 520.0, 275.0, 519.0, 288.1, 518.2, 301.1, 517.7, 314.2, 517.5, 327.3, 517.8, 340.3, 518.7, 353.2, 520.5, 365.9, 523.5, 378.0, 528.5, 389.2, 535.2, 399.2, 543.6, 407.8, 553.4, 415.1, 564.2, 421.2, 575.8, 426.1, 587.9, 429.9, 600.4, 432.8, 613.1, 434.9, 626.0, 436.2, 639.0, 436.9, 652.1, 436.9, 665.1, 435.7, 678.2, 433.3, 691.0, 430.1, 703.7, 426.5, 716.2, 422.8, 728.8, 419.4, 741.4, 416.4, 754.1, 414.0, 767.0, 412.3, 779.9, 411.3, 792.9, 411.0, 806.0]
const INNER := [262.0, 682.0, 267.3, 682.0, 272.5, 682.1, 277.8, 682.3, 283.0, 682.7, 288.2, 683.5, 293.2, 685.0, 297.8, 687.5, 301.2, 691.4, 302.3, 696.6, 303.4, 701.7, 304.6, 706.8, 305.9, 711.9, 307.2, 717.0, 308.6, 722.1, 310.0, 727.2, 311.5, 732.2, 313.0, 737.2, 314.6, 742.2, 316.3, 747.2, 318.0, 752.2, 319.8, 757.1, 321.6, 762.1, 323.5, 767.0, 325.5, 771.9, 327.5, 776.7, 329.5, 781.6, 331.6, 786.4, 333.8, 791.2, 336.0, 795.9, 338.3, 800.7, 340.6, 805.4, 343.0, 810.1]

static var _mats := {}


static func draw(p: PageI5, mid: Vector2, f: String, jump: bool) -> void:
	## `mid` = the ring's middle on the page.
	var id := "aegis" if f == "solar" else f
	var o := mid - MID * K
	var all := p.at(Rect2(o, CANVAS * K))
	var goo: Color = Rules.FACTIONS[f][1]
	var still: bool = Juice.reduced()
	_part(p, "vat-wall", all)
	_part(p, "vat-back-" + id, all)
	var rip := Control.new()
	var at := p.at(Rect2(o + (LAND - Vector2(135, 22)) * K, Vector2(270, 44) * K))
	rip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rip.material = _mat("vat_ripple", still)
	(rip.material as ShaderMaterial).set_shader_parameter("tint", Color(goo.lightened(0.45), 0.7))
	rip.draw.connect(func(): rip.draw_texture_rect(_white(), at, false))
	p.st.add_child(rip)
	var box := Rect2(MID - Vector2(450, 450), Vector2(900, 900))
	var unit := HomeUnit.boxed(p.st, p.at(Rect2(o + box.position * K, box.size * K)), f, (FEET - box.position) / box.size, UNIT * p.u)
	if jump:
		unit.chosen()
	p.over()
	_part(p, "vat-front-" + id, all)
	p.art.calls.append(func(ci):
		for b in BUBBLES:
			ArmiesI5._bubble(ci, all.position + Vector2(b[0], b[1]) * all.size.x / CANVAS.x, b[2] * all.size.x / CANVAS.x, goo.lightened(0.55)))
	var flow := HudI5.tex("vat-flow-" + id)
	var fall := Control.new()
	fall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fall.material = _mat("vat_stream", still)
	(fall.material as ShaderMaterial).set_shader_parameter("streaks", HudI5.tex("vat-streaks"))
	(fall.material as ShaderMaterial).set_shader_parameter("sway", 1.6 * K * p.u)
	fall.draw.connect(func(): _stream(fall, all, flow))
	p.st.add_child(fall)
	p.over()
	_part(p, "vat-glass", all)


static func ring(p: PageI5, mid: Vector2) -> void:
	## The metal: over whatever stands under the name plate.
	var all := p.at(Rect2(mid - MID * K, CANVAS * K))
	_part(p, "vat-frame", all)
	_part(p, "vat-plate", all)


static func words(p: PageI5, mid: Vector2, small: String, big: String) -> void:
	## The army's two names, together in the middle of the plate; on a small phone, when both do not fit, the name alone.
	var r := Rect2(mid + (PLATE.position - MID) * K, PLATE.size * K)
	var fl := Kit45.floor_px(p.m) / p.u
	var room: float = r.size.x - 2.0 * 42.0                 # between the screws
	for s: Array in [[39.0, 51.0, 26.0], [37.5, 46.0, 16.0]]:
		var a := maxf(s[0], fl)
		var b := maxf(s[1], fl)
		var w1 := UiKit.BODY.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * a
		var w2 := UiKit.HEAD.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 * b
		var x: float = r.get_center().x - (w1 + s[2] + w2) / 2.0
		if w1 + s[2] + w2 <= room:
			p.say(small, Rect2(x, r.position.y + 9, w1 + 2, 48), s[0] / 3.0, Kit45.TEAL44, false, -1)
			p.say(big, Rect2(x + w1 + s[2], r.position.y + 5, w2 + 2, 56), s[1] / 3.0, Kit45.INK44, true, -1)
			return
	p.say(big, Rect2(r.position + Vector2(42, 5), Vector2(room, 56)), 17.0, Kit45.INK44, true)


static func _part(p: PageI5, n: String, all: Rect2) -> void:
	var t := HudI5.tex(n)
	p.art.calls.append(func(ci):
		HudI5.smooth(ci)
		ci.draw_texture_rect(t, all, false))


static func _mat(n: String, still: bool) -> ShaderMaterial:
	if not _mats.has(n):
		_mats[n] = load("res://shaders/%s.gdshader" % n)
	var mt := ShaderMaterial.new()
	mt.shader = _mats[n]
	if still:
		mt.set_shader_parameter("speed", 0.0)
	return mt


static func _white() -> Texture2D:
	if not _mats.has("white"):
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_mats["white"] = ImageTexture.create_from_image(im)
	return _mats["white"]


static func _stream(ci: CanvasItem, all: Rect2, t: Texture2D) -> void:
	## The stream as a ribbon between its two smooth lines.
	HudI5.smooth(ci)
	var k := all.size.x / CANVAS.x
	var n := OUTER.size() / 2
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	const ACROSS := 6
	for i in range(n):
		var a := Vector2(OUTER[2 * i], OUTER[2 * i + 1])
		var b := Vector2(INNER[2 * i], INNER[2 * i + 1])
		for j in range(ACROSS + 1):
			var s := float(j) / ACROSS
			pts.append(all.position + a.lerp(b, s) * k)
			uv.append(Vector2(s, float(i) / (n - 1)))
			cols.append(Color.WHITE)
			if i > 0 and j > 0:
				var q := i * (ACROSS + 1) + j
				idx.append_array([q, q - 1, q - ACROSS - 1, q - 1, q - ACROSS - 2, q - ACROSS - 1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols, uv, PackedInt32Array(), PackedFloat32Array(), t.get_rid())
