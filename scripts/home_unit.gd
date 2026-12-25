class_name HomeUnit
extends UnitFace
## EVERY BIG UNIT OF THE MENUS (2026-12-26, Daniele: "give some life to all part"): lobby, choose panel, armies, profile, versus, victory, defeat.
## setup() + stand() + act(<mood>). A mood plays Astra's painted poses when they are there (tools/prep_unit_poses.py -> scripts/unit_poses.gd)
## and today's hero picture with a drawn face when not; the motion is code in both:
##   main    breathes, sways, blinks, reacts now and then; chosen() = a small jump
##   versus  leans forward at the rival
##   win     rocks left and right, squashing in the middle, goo splashing; the foot never leaves the ground (poses win1 / win2)
##   lose    melts slowly into its puddle
## One scale for all: `k` px per art px. NULL is small and AEGIS is tall on purpose: never fit them to one height.
## The hero: tools/prep_menu_units.py, 1024 x 784, body 768 at (0, 16), its own eyes and gear in the right strip. Boxes below: Rect2 on the
## body (768 px art), Rect2 on the atlas; the numbers are the tool's print. Names no autoload (net.gd reaches it through VersusScreen).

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
	"solar": {"hue": 0.111, "mouth": [Vector2(375, 292), 51.0, 0.0, 9.0, 0.0], "life": 0.5, "foot": 165.0,
		"eyes": [["lid", Vector2(377, 146), Rect2(329, 127, 98, 43), Rect2(770, 18, 98, 43)],
				["lid", Vector2(317, 218), Rect2(272, 200, 91, 42), Rect2(770, 78, 91, 42)],
				["lid", Vector2(434, 218), Rect2(389, 200, 92, 43), Rect2(770, 138, 92, 43)]], "lids": [],
		"fix": [[Rect2(338, 382, 76, 74), Rect2(770, 236, 76, 74)]]},
}
const NOW_AND_THEN := ["WINNING", "SKILL", "CAPTURE"]
const PDIR := "res://assets/ui/poses/"
const MOODS := {"main": ["main"], "versus": ["versus"], "win": ["win1", "win2"], "lose": ["lose"]}
const FACE := {"main": "IDLE", "versus": "ATTACK", "win": "VICTORY", "lose": "DEFEAT"}   # the hero's drawn face
const POSE_AT := Vector2(384, 740) - Vector2(512, 940)     # a painted pose's px -> the hero's px
const BEAT := 0.62                                # s, from one side to the other
const MELT := 0.9                                 # s, the hero sinks before the painted puddle takes over
const JUMP := 0.5

static var pose_dir := ""                         # tests: a folder of stand-ins (prep_unit_poses.py --out)
static var _stand_ins := {}
static var _pose_sh: Shader

var mood := "main"
var _left := 0.0                                  # s left of the reaction being played
var _wait := 9.0                                  # s to the next one of its own accord
var _m := 0.0                                     # s in this mood
var _feet := Vector2.ZERO
var _pics := []                                   # the mood's painted poses: [texture, what keeps its colours, UnitPoses row]
var _hero_mat: ShaderMaterial
var _pose_mat: ShaderMaterial
var _jump := -1.0                                 # s since chosen()
var _hit := 99.0                                  # s since it landed
var _sq := 0.0                                    # this frame's motion: squash, lean (+ = the art's right), height, width
var _lean := 0.0
var _lift := 0.0
var _broad := 1.0
var _wide := 330.0                                # its shadow's half width


func setup(f: String, seat_col: Color, _mind: Mind, mirrored: bool) -> void:
	super.setup(f, seat_col, Mind.new("A", "A"), mirrored)
	_rig = HRIG[faction].duplicate()
	_rig["view"] = [FEET.x, 0.0, FEET.y - 40.0]
	_n = 768.0
	_rows = 16
	_hero_mat = material as ShaderMaterial
	_hero_mat.set_shader_parameter("split", 0.75)
	_hero_mat.set_shader_parameter("win", Vector4(0, 0, 1.0e5, 1.0e5))
	_hero_mat.set_shader_parameter("rad", 0.0)
	if _pose_sh == null:
		_pose_sh = load("res://shaders/menu_unit.gdshader")
	_pose_mat = ShaderMaterial.new()
	_pose_mat.shader = _pose_sh
	act("main")


func act(name_: String) -> void:
	mood = name_
	_m = 0.0
	_pics = []
	for q in MOODS[mood]:
		var p := _pose(faction, q)
		if not p.is_empty():
			_pics.append(p)
	if _pics.size() < (MOODS[mood] as Array).size():
		_pics = []                                # (half a dance is none)
	_tex = _hero(faction) if _pics.is_empty() or mood == "lose" and not Juice.reduced() else null
	mind.cur = FACE[mood]
	_shown = ""
	_left = 0.0
	colour(_seat_col)
	_move()
	queue_redraw()


func chosen() -> void:
	## A small jump: the player just picked this army.
	if not Juice.reduced():
		_jump = 0.0


func landed(after := 0.0) -> void:
	_hit = -after


func colour(c: Color) -> void:
	_seat_col = c
	for m in [_hero_mat, _pose_mat]:
		if m != null:
			material = m
			super.colour(c)


func stand(feet: Vector2, k: float) -> void:
	## feet: where it stands (local px); k: px per art px.
	_feet = feet
	_k = k
	var h := (FEET.y - 40.0) * k
	window = Rect2(feet.x - 384.0 * k, feet.y - 40.0 * k - h, 768.0 * k, h)
	queue_redraw()


func play(id: String, secs := 0.0) -> void:
	mind.cur = id
	_shown = ""                                   # (the same one twice starts over)
	_left = secs if secs > 0.0 else maxf(1.4, float(REACT[id]["dur"]))
	_wait = randf_range(10.0, 17.0)


# ------------------------------------------------------------------ the pictures
static func _hero(f: String) -> Texture2D:
	return load(HDIR + "unit_" + f + ".webp")


static func _pose(f: String, q: String) -> Array:
	var id := f + "_" + q
	if pose_dir != "":
		if _stand_ins.is_empty():
			_stand_ins = JSON.parse_string(FileAccess.get_file_as_string(pose_dir + "/poses.json"))
		return [_loose(id), _loose(id + "_k"), _stand_ins[id]] if _stand_ins.has(id) else []
	if not UnitPoses.AT.has(id):
		return []
	return [load(PDIR + id + ".webp"), load(PDIR + id + "_k.webp"), UnitPoses.AT[id]]


static func _loose(id: String) -> Texture2D:
	var im := Image.load_from_file(pose_dir + "/" + id + ".webp")
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func warm(factions: Array, mood_: String) -> Array:
	## The pictures a screen will need, decoded now; they stay in memory as long as the caller holds the list.
	var out := []
	for f in factions:
		var f2 := str(f) if HRIG.has(str(f)) else "vex"
		var n := 0
		for q in MOODS[mood_]:
			var p := _pose(f2, q)
			n += 0 if p.is_empty() else 1
			out.append(p)
		if n < (MOODS[mood_] as Array).size():
			out.append(_hero(f2))
	return out


static func boxed(host: Control, r: Rect2, f: String, at: Vector2, k: float) -> HomeUnit:
	## A living unit in a card's picture (its own colour): `r` on the host, cut at its edges; at = where it stands, shares of `r`.
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = r.position
	clip.size = r.size
	host.add_child(clip)
	var u := HomeUnit.new()
	u.setup(f, Rules.FACTIONS[f if HRIG.has(f) else "vex"][1], null, false)
	u.size = r.size
	u.stand(r.size * at, k)
	clip.add_child(u)
	return u


# ------------------------------------------------------------------ motion
func advance(dt: float) -> void:
	if mood == "main":
		if _left > 0.0:
			_left -= dt
			if _left <= 0.0:
				mind.cur = "IDLE"
		elif not Juice.reduced():
			_wait -= dt
			if _wait <= 0.0:
				play(NOW_AND_THEN.pick_random(), 2.2)
	_m += dt
	_hit += dt
	if _jump >= 0.0:
		_jump += dt
		if _jump >= 0.14 + JUMP:
			_jump = -1.0
			_hit = 0.0
	if mood == "lose" and _tex != null and not _pics.is_empty() and _m > MELT:
		_tex = null                               # melted: the hero's picture is not needed any more
	super.advance(dt)
	if mood == "versus":
		p["lx"] = -0.8                            # eyes on the rival
	_move()


func _painted() -> bool:
	return not _pics.is_empty() and _tex == null


func _move() -> void:
	var still := Juice.reduced()
	var life: float = 0.55 + 0.45 * float(_rig["life"])
	_sq = 0.0 if still else sin(_t * 2.3) * 0.016
	_lean = 0.0
	_lift = 0.0
	_broad = 1.0
	match mood:
		"main":
			if not still:
				_sq += float(p["squash"]) - (1.0 - absf(sin(_age * 8.5))) * float(p["hop"]) * 0.05
				_lift = absf(sin(_age * 8.5)) * float(p["hop"]) * 30.0 * life
				_lean = -float(p["lean"]) * 0.5
		"versus":
			var a := 1.0 if still else clampf((_m - 0.45) / 0.35, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			_lean = (0.05 if _painted() else 0.15) * a * (1.0 + (0.0 if still else 0.22 * sin(_t * 1.9)))
			_sq += 0.02 * a
		"win":
			if not still:
				var s := sin(_m / BEAT * PI)
				_lean = (0.06 if _painted() else 0.21) * life * s
				_sq += 0.04 * absf(s) - 0.10 * life * pow(1.0 - absf(s), 2.0)
		"lose":
			if _painted():
				var a := 1.0 if still else 1.0 - exp(-maxf(0.0, _m - MELT) * 3.2)
				_sq = _sq * 0.7 + 0.30 * (1.0 - a)
				_broad = lerpf(0.80, 1.0, a) + (0.0 if still else 0.012 * sin(_t * 0.9))
			elif not _pics.is_empty():
				var a := clampf(_m / MELT, 0.0, 1.0)
				_sq -= 0.45 * a * a
				_broad = 1.0 + 0.12 * a
			else:
				var a := 1.0 if still else 1.0 - exp(-_m / 1.6)
				_sq = _sq * 0.6 - 0.30 * a
				_broad = 1.0 + 0.10 * a
				_lean = 0.03 * a
	if _jump >= 0.0:
		if _jump < 0.14:
			_sq -= 0.16 * sin(_jump / 0.14 * PI / 2.0)
		else:
			var q := (_jump - 0.14) / JUMP
			_lift += 4.0 * q * (1.0 - q) * 105.0 * life
			_sq += 0.10 * cos(q * PI)
	if _hit >= 0.0 and _hit < 1.0:
		_sq -= 0.13 * exp(-_hit * 5.5) * cos(_hit * 15.0)


func _put(q: Vector2) -> Vector2:
	## Art px (the hero's) -> local px, through the body's motion.
	var up := FEET.y - q.y
	var x := (q.x - FEET.x) * _broad * (1.0 - 0.6 * _sq)
	x += _lean * up * (0.65 + 0.35 * up / 600.0)
	if not Juice.reduced():
		x += sin(_t * 2.1 + up * 0.006) * 9.0 * float(_rig["life"]) * pow(up / 600.0, 2.0)      # antennae, crystals and flame sway
		if mood == "main":
			x += sin(_t * 47.0) * float(p["shake"]) * 9.0 * maxf(0.0, 1.0 - _age * 0.8)
	if flip:
		x = -x
	return _feet + Vector2(x, -up * (1.0 + _sq) - _lift) * _k


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if not _painted():
		material = _hero_mat
		_ts = Vector2(1024, 784)
		_body = Rect2(0, 16, 768, 768)
		_white = [Vector2(6, 6), Vector2(1018, 6)]
		_glow = Rect2(904, 672, 112, 112)
		_wide = 330.0
		super._draw()
		return
	var pic: Array = _pics[1 if _pics.size() > 1 and sin(_m / BEAT * PI) > 0.0 and not Juice.reduced() else 0]
	var row: Dictionary = pic[2]
	_pose_mat.set_shader_parameter("keep", pic[1])
	material = _pose_mat
	_ts = _vec(row["ts"])
	_glow = _rect(row["glow"])
	_white = [_vec(row["white"]), _vec(row["white"])]
	_v.clear(); _c.clear(); _u.clear(); _i.clear()
	var art := _rect(row["art"])
	_wide = maxf(300.0, art.size.x * 0.52) if mood == "lose" else 330.0
	_behind()
	_sheet(art, _rect(row["src"]), 14)
	if row.has("blink"):
		_blink -= 1.0 / FPS
		if _blink < 0.0:
			_blink = randf_range(2.4, 5.0)
		if _blink < 0.13 and not Juice.reduced():
			_sheet(_rect(row["blink"][0]), _rect(row["blink"][1]), 4)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _i, _v, _c, _u, PackedInt32Array(), PackedFloat32Array(), (pic[0] as Texture2D).get_rid())


static func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


func _sheet(art: Rect2, src: Rect2, rows: int) -> void:
	## A painted piece in rows, so it bends with the body.
	var n := _v.size()
	for i in range(rows + 1):
		for x in [0.0, 1.0]:
			var c := Vector2(x, float(i) / rows)
			_v.append(_put(art.position + art.size * c + POSE_AT))
			_u.append((src.position + (src.size * c).clamp(Vector2(0.5, 0.5), src.size - Vector2(0.5, 0.5))) / _ts)
			_c.append(Color.WHITE)
	for i in range(rows):
		var o := n + i * 2
		_i.append_array([o, o + 1, o + 3, o, o + 3, o + 2])


func _behind() -> void:
	## Its shadow on the platform (the light behind is the scene's own), and the goo it splashes.
	var far := 1.0 - minf(0.35, _lift / 300.0)
	for q in [Vector2(1.0, 62), Vector2(0.76, 40)]:
		var r := Vector2(q.x * _wide * _broad, q.y) * _k * far
		_raw_quad(Rect2(_feet - Vector2(r.x, r.y * 1.25), r * 2.0), _glow, Color(0, 0, 0, 0.62 * far))
	if Juice.reduced():
		return
	if mood == "win" and _m > BEAT * 0.5:
		var since := fposmod(_m, BEAT)                # it squashes in the middle of every swing
		_splash(since, 1.0 if fposmod(_m, BEAT * 2.0) < BEAT else -1.0, int(_m / BEAT))
	if _hit >= 0.0 and _hit < 0.6:
		_splash(_hit, 1.0, 3)
		_splash(_hit, -1.0, 4)


func _splash(age: float, side: float, seed_: int) -> void:
	for i in range(5):
		var h := fposmod(sin(float(seed_ * 7 + i * 13)) * 437.58, 1.0)
		var h2 := fposmod(sin(float(seed_ * 11 + i * 5) + 1.7) * 951.13, 1.0)
		var foot: float = _rig.get("foot", 250.0)
		var at := Vector2(side * (foot * (0.55 + 0.45 * h2) + (60.0 + 330.0 * h2) * age), (260.0 + 330.0 * h) * age - 1050.0 * age * age)
		if at.y < -30.0:
			continue
		var r := (9.0 + 14.0 * fposmod(h * 7.3, 1.0)) * _k
		var c := _feet + Vector2(at.x, -at.y - 10.0) * _k
		_dot(c, r, _seat_col.darkened(0.12))
		_dot(c - Vector2(r, r) * 0.3, r * 0.32, Color(1, 1, 1, 0.75))


func _dot(c: Vector2, r: float, col: Color) -> void:
	var n := _v.size()
	var uv: Vector2 = _white[1] / _ts
	for ring in [[r, col], [r + 0.9, Color(col, 0.0)]]:
		for j in range(12):
			_v.append(c + Vector2.from_angle(TAU * j / 12.0) * float(ring[0]))
			_c.append(ring[1])
			_u.append(uv)
	for j in range(1, 11):
		_i.append_array([n, n + j, n + j + 1])
	for j in range(12):
		var j2 := (j + 1) % 12
		_i.append_array([n + j, n + 12 + j, n + 12 + j2, n + j, n + 12 + j2, n + j2])


func _blank_corner(_from: int) -> void:
	pass                                          # (the white patches have a row of their own here)
