class_name VersusRoom
extends Control
## THE VERSUS ROOM (2026-12-26, Astra's versus-layers, room approved by Daniele 2026-12-25): the picture behind the VERSUS card - the
## cavern, the overlord on his screen, two platforms, your army left and the rival's right (mirrored, so they face each other).
## The goo and the platform's light take the PLAYER's colour (Daniele 2026-12-25), as the match bar's portraits do; eyes, glass, gear and crest
## keep theirs (keep_<faction>). OFF by default: on with --versus-room (VersusScreen._build asks on()).
## Everything is placed in Astra's 2880 x 1620 canvas; at() turns a canvas point into this control's px. Pieces: tools/prep_versus_room.py.
## Names no autoload: net.gd reaches VersusScreen, and this with it.

const DEFAULT := false
const DIR := "res://assets/ui/versus/"
const CANVAS := Vector2(2880, 1620)
const CROP := Rect2(174, 225, 2532, 1170)          # what a 2532 x 1170 phone shows
const RECTS := {
	"screen": Rect2(585, 0, 1715, 754), "left": Rect2(0, 804, 1249, 816), "right": Rect2(1632, 806, 1248, 814),
	"light_left": Rect2(311, 832, 892, 196), "light_right": Rect2(1679, 834, 898, 194), "goo": Rect2(1322, 1137, 232, 483)}
const FEET := {"vex": Vector2(0.413, 0.974), "null": Vector2(0.500, 0.964), "bloom": Vector2(0.490, 0.970), "ember": Vector2(0.499, 0.970),
		"solar": Vector2(0.495, 0.972)}                # the feet's middle and lower edge, shares of the cut (its shadow is under them)
const GOO := {"vex": [0.540, 1.0, 1.0], "null": [0.927, 1.0, 1.0], "bloom": [0.225, 0.8, 1.1], "ember": [0.061, 1.0, 1.0],
		"solar": [0.104, 1.0, 1.0]}                    # the painted goo's hue, power on its brightness, x its saturation (as UnitFace.RIG)
const STAND := [Vector2(746, 975), Vector2(2134, 975)]   # where the feet's lower edge rests
const TILT := 4.9                                  # degrees: the platforms lean towards the gorge
const PLATE := [Vector2(746, 1078), Vector2(2134, 1078)]   # the name plates' top middle, over the platforms' front edge
const LEAD := 0.35                                 # s, the entrance

static var forced := false                         # tests and shots

var k := 1.0                                       # px per canvas px
var off := Vector2.ZERO                            # the canvas origin in this control
var _goo: ShaderMaterial


static func on() -> bool:
	return DEFAULT or forced or "--versus-room" in OS.get_cmdline_user_args()


static func warm(factions: Array) -> void:
	## Decode the pieces before the card needs them (VersusScreen.warm_art).
	for n in ["room"] + RECTS.keys():
		UiKit.tex(DIR + n + ".webp")
	for f in factions:
		UiKit.tex(unit_path(str(f)))
		UiKit.tex(unit_path(str(f), "keep"))


static func unit_path(f: String, kind := "unit") -> String:
	return DIR + kind + "_%s.webp" % (f if FEET.has(f) else "vex")


func fit(area: Vector2) -> void:
	## The crop's full width always shows (both platforms whole); a taller screen shows more of the canvas above and below. A screen
	## taller than the canvas fills its height instead and loses a little at the sides.
	size = area
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	k = maxf(area.x / CROP.size.x, area.y / CANVAS.y)
	var top := clampf(CROP.get_center().y - area.y / k / 2.0, 0.0, maxf(0.0, CANVAS.y - area.y / k))
	off = Vector2(area.x / 2.0 - CROP.get_center().x * k, -top * k)


func at(p: Vector2) -> Vector2:
	return off + p * k


func build(yours: String, rival: String, col_you: Color, col_rival: Color, enter: bool) -> void:
	## `yours` / `rival`: factions ("" = nobody on that platform); `enter`: play the entrance.
	_piece("room", Rect2(Vector2.ZERO, CANVAS))
	var g := _piece("goo", RECTS["goo"])
	_goo = ShaderMaterial.new()
	_goo.shader = _goo_shader()
	g.material = _goo
	_piece("screen", RECTS["screen"])
	for i in range(2):
		var f: String = [yours, rival][i]
		var side: String = ["left", "right"][i]
		_piece(side, RECTS[side])
		if f == "":
			continue
		var lamp := _piece("light_" + side, RECTS["light_" + side])
		lamp.modulate = [col_you, col_rival][i]
		var u := _unit(f, i, [col_you, col_rival][i])
		if enter:
			lamp.modulate.a = 0.0
			create_tween().tween_property(lamp, "modulate:a", 1.0, 0.3).set_delay(LEAD)
			var end := u.position
			u.position.y -= 46.0 * k
			u.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(u, "position", end, LEAD).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(0.08 * i)
			tw.tween_property(u, "modulate:a", 1.0, 0.18).set_delay(0.08 * i)


func _piece(n: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.name = n
	t.texture = UiKit.tex(DIR + n + ".webp")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = at(r.position)
	t.size = r.size * k
	add_child(t)
	return t


func _unit(f: String, i: int, col: Color) -> TextureRect:
	var tx := UiKit.tex(unit_path(f))
	var u := TextureRect.new()
	u.name = "Unit%d" % i
	u.texture = tx
	u.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	u.stretch_mode = TextureRect.STRETCH_SCALE
	u.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	u.flip_h = i == 1
	u.size = tx.get_size() * k                        # cut at the canvas' scale: 556 px from head to feet
	var ft: Vector2 = FEET.get(f, FEET["vex"])
	var fx := ft.x
	if i == 1:
		fx = 1.0 - fx
	u.pivot_offset = Vector2(u.size.x * fx, u.size.y * ft.y)
	u.position = at(STAND[i]) - u.pivot_offset
	u.rotation = deg_to_rad(TILT if i == 0 else -TILT)
	add_child(u)
	var m := ShaderMaterial.new()                    # it breathes: the head rises, the feet stay on the platform
	m.shader = _unit_shader()
	var goo: Array = GOO.get(f, GOO["vex"])
	m.set_shader_parameter("keep", UiKit.tex(unit_path(f, "keep")))
	m.set_shader_parameter("tint", 0.0 if col.is_equal_approx(Rules.FACTIONS[f][1]) else 1.0)
	m.set_shader_parameter("hue_from", goo[0])
	m.set_shader_parameter("hue_to", col.h)
	m.set_shader_parameter("lift", goo[1])
	m.set_shader_parameter("sat", clampf(col.s / 0.9, 0.62, 1.05) * float(goo[2]))
	m.set_shader_parameter("phase", 1.7 * i)
	m.set_shader_parameter("rise", u.size.y * 0.012)
	u.material = m
	return u


static var _goo_sh: Shader


static func _unit_shader() -> Shader:
	return load("res://shaders/versus_unit.gdshader")


static func _goo_shader() -> Shader:
	## The painted river glows in slow waves that run towards the viewer; the mask's alpha says where it is.
	if _goo_sh == null:
		_goo_sh = Shader.new()
		_goo_sh.code = """shader_type canvas_item;
render_mode blend_add;
void fragment() {
	float a = texture(TEXTURE, UV).a;
	float d = 1.0 / (0.35 + UV.y);
	float w = 0.5 + 0.5 * sin(d * 26.0 + TIME * 1.6 + sin(UV.x * 5.0 + TIME) * 0.6);
	COLOR = vec4(vec3(0.62, 0.86, 0.10) * a * w * 0.38, 1.0);
}
"""
	return _goo_sh
