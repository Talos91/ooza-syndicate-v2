class_name HomeUnit
extends UnitFace
## The player's whole unit on HOME's platform: the same living portrait as the match top bar (it breathes, blinks, looks about, reacts), on the
## full-body art at its own size (tools/prep_menu_units.py: 1024 x 784, body 768 at (0, 16), its own eyes and gear in the right strip).
## Boxes: Rect2 on the body (768 px art), Rect2 on the atlas; the numbers are the tool's print.

const HDIR := "res://assets/ui/rooms/"
const FEET := Vector2(384, 735)                   # art px: where it stands
const HRIG := {
	"vex": {"hue": 0.536, "mouth": [Vector2(398, 578), 44.0, -0.34, 9.0, 0.35], "life": 1.1,
		"eyes": [["iris", Vector2(351, 411), Rect2(297, 356, 108, 110), Rect2(770, 18, 108, 110)]],
		"lids": [[Vector2(333, 428), Vector2(68, 68), Color(0.05, 0.66, 0.93)]],
		"fix": [[Rect2(211, 301, 232, 232), Rect2(770, 336, 232, 232)], [Rect2(456, 376, 72, 80), Rect2(770, 236, 72, 80)]]},
	"null": {"hue": 0.920, "mouth": [Vector2(375, 620), 58.0, 0.0, 9.0, 0.0], "zig": 2.0, "life": 0.7,
		"eyes": [["glow", Vector2(290, 534), Rect2(225, 505, 129, 59), Rect2(770, 18, 129, 59)],
				["glow", Vector2(461, 535), Rect2(395, 503, 131, 64), Rect2(770, 82, 131, 64)]], "lids": [],
		"fix": [[Rect2(514, 440, 72, 76), Rect2(770, 236, 72, 76)]]},
	"bloom": {"hue": 0.217, "lift": 0.8, "sat": 1.05, "mouth": [Vector2(396, 570), 42.0, 0.0, 9.0, 0.9], "life": 1.0,
		"eyes": [["bead", Vector2(316, 507), Rect2(269, 459, 94, 96), Rect2(770, 18, 94, 96)],
				["bead", Vector2(473, 508), Rect2(430, 461, 86, 94), Rect2(770, 118, 86, 94)]],
		"lids": [[Vector2(316, 507), Vector2(49, 50), Color(0.62, 0.88, 0.02)], [Vector2(473, 508), Vector2(45, 49), Color(0.62, 0.88, 0.02)]],
		"fix": [[Rect2(352, 370, 76, 76), Rect2(770, 236, 76, 76)]]},
	"ember": {"hue": 0.062, "mouth": [Vector2(403, 557), 92.0, 0.06, 8.0, -0.12], "life": 0.6,
		"eyes": [["slit", Vector2(407, 474), Rect2(308, 458, 199, 33), Rect2(770, 18, 199, 33)]], "lids": [],
		"fix": [[Rect2(356, 346, 76, 76), Rect2(770, 236, 76, 76)]]},
	"solar": {"hue": 0.111, "mouth": [Vector2(375, 292), 51.0, 0.0, 9.0, 0.0], "life": 0.5,
		"eyes": [["lid", Vector2(377, 146), Rect2(329, 127, 98, 43), Rect2(770, 18, 98, 43)],
				["lid", Vector2(317, 218), Rect2(272, 200, 91, 42), Rect2(770, 78, 91, 42)],
				["lid", Vector2(434, 218), Rect2(389, 200, 92, 43), Rect2(770, 138, 92, 43)]], "lids": [],
		"fix": [[Rect2(338, 382, 76, 74), Rect2(770, 236, 76, 74)]]},
}
const NOW_AND_THEN := ["WINNING", "SKILL", "CAPTURE"]

var _left := 0.0                                  # s left of the reaction being played
var _wait := 9.0                                  # s to the next one of its own accord


func setup(f: String, seat_col: Color, _m: Mind, _mirrored: bool) -> void:
	super.setup(f, seat_col, Mind.new("A", "A"), false)
	_rig = HRIG[faction].duplicate()
	_rig["view"] = [FEET.x, 0.0, FEET.y - 40.0]
	_tex = load(HDIR + "unit_" + faction + ".webp")
	_n = 768.0
	_ts = Vector2(1024, 784)
	_body = Rect2(0, 16, 768, 768)
	_white = [Vector2(6, 6), Vector2(1018, 6)]
	_glow = Rect2(904, 672, 112, 112)
	_rows = 16
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("split", 0.75)
	mat.set_shader_parameter("win", Vector4(0, 0, 1.0e5, 1.0e5))
	mat.set_shader_parameter("rad", 0.0)
	colour(seat_col)


func stand(feet: Vector2, k: float) -> void:
	## feet: where it stands (local px); k: px per art px.
	var h := (FEET.y - 40.0) * k
	window = Rect2(feet.x - 384.0 * k, feet.y - 40.0 * k - h, 768.0 * k, h)
	queue_redraw()


func play(id: String, secs := 0.0) -> void:
	mind.cur = id
	_shown = ""                                   # (the same one twice starts over)
	_left = secs if secs > 0.0 else maxf(1.4, float(REACT[id]["dur"]))
	_wait = randf_range(10.0, 17.0)


func advance(dt: float) -> void:
	if _left > 0.0:
		_left -= dt
		if _left <= 0.0:
			mind.cur = "IDLE"
	elif not Juice.reduced():
		_wait -= dt
		if _wait <= 0.0:
			play(NOW_AND_THEN.pick_random(), 2.2)
	super.advance(dt)


func _behind() -> void:
	## Its shadow on the platform (the light behind is the scene's own).
	var c := Vector2(window.get_center().x, window.end.y + 40.0 * _k)
	for q in [Vector2(330, 62), Vector2(250, 40)]:
		var r: Vector2 = q * _k
		_raw_quad(Rect2(c - Vector2(r.x, r.y * 1.25), r * 2.0), _glow, Color(0, 0, 0, 0.62))


func _blank_corner(_from: int) -> void:
	pass                                          # (the white patches have a row of their own here)
