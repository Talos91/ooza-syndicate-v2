class_name UnitFace
extends Control
## LIVING UNIT PORTRAITS in the match top bar (Daniele 2026-12-24 "the units are the stars", 12-25 "increase size of your faction frame
## and we need to have animations for them to respond to what's going on", "tinted in the actual player color if it's not the base one").
## One portrait = the approved hero picture cut into layers (tools/prep_unit_faces.py): the body, its eyes, and lids + mouth drawn here, all
## in ONE triangle array on one atlas (one draw call), 30 times a second, clipped and tinted by shaders/unit_face.gdshader.
## Mind = what it feels (no drawing, tests/test_unit_face.gd). THE RIVAL'S PORTRAIT KNOWS ONLY WHAT YOU SEE: lines and nodes inside its
## fog are left out, a decoy line counts exactly like a real one, and a skill counts only when it touches you (as the callouts do).
## Dev: --face-show = every reaction in turn on both sides (prints FACE <id>); --face-hold=<ID> = one reaction held.

const DIR := "res://assets/ui/unit_faces/"
const FPS := 30.0
const ART := 720.0                                # the art square (px of the hero picture) = the atlas' left half
const DARK := Color(0.09, 0.05, 0.06)

## id -> prio, how long it plays, how long before it may play again. Bases (prio 0) hold while true.
const REACT := {
	"IDLE":       {"prio": 0, "dur": 0.0, "cd": 0.0},
	"WINNING":    {"prio": 0, "dur": 0.0, "cd": 0.0},
	"LOSING":     {"prio": 0, "dur": 0.0, "cd": 0.0},
	"ATTACK":     {"prio": 2, "dur": 1.4, "cd": 6.0},
	"ATTACKED":   {"prio": 3, "dur": 1.6, "cd": 6.0},
	"CAPTURE":    {"prio": 4, "dur": 1.6, "cd": 3.0},
	"SKILL":      {"prio": 5, "dur": 1.6, "cd": 2.0},
	"HIT":        {"prio": 5, "dur": 1.5, "cd": 3.0},
	"LOST":       {"prio": 6, "dur": 1.8, "cd": 3.0},
	"LAST_STAND": {"prio": 7, "dur": 2.4, "cd": 9999.0},
	"VICTORY":    {"prio": 9, "dur": 9999.0, "cd": 9999.0},
	"DEFEAT":     {"prio": 9, "dur": 9999.0, "cd": 9999.0},
}
const MIN_S := 0.7                                # a reaction plays at least this long, whatever comes (the end of the match excepted)
const WAIT_S := 1.2                               # one that has to wait is dropped after this
const BASE_S := 4.0                               # a base mood holds at least this long
const LEAD := [0.66, 0.60]                        # the bar's share: clearly winning from / until (losing = the mirror)
const LEAD_FROM_T := 20.0                         # s: no winning / losing before this
const LEAD_QUOTA := 2                             # or this many quota points ahead

## The pose of each reaction (what it adds to rest). lid / low: upper / lower lid 0..1; tilt: + angry, - sad; eye: size; look: towards
## the rival (x) / down (y); smile -1..1; gape 0..1; lean; squash (- flat); hop, shake: motion; glow: the player's light behind;
## flash: colour + strength at the start; sweat.
const REST := {"lid": 0.0, "low": 0.0, "tilt": 0.0, "eye": 1.0, "lx": 0.0, "ly": 0.0, "smile": 0.0, "gape": 0.0, "lean": 0.0, "squash": 0.0,
		"hop": 0.0, "shake": 0.0, "glow": 0.35, "sweat": 0.0, "flash": 0.0}
const POSE := {
	"IDLE":       {},
	"WINNING":    {"lid": 0.22, "low": 0.18, "smile": 0.7, "lean": -0.04, "squash": 0.03, "glow": 0.7},
	"LOSING":     {"tilt": -0.55, "smile": -0.8, "squash": -0.08, "ly": 0.4, "glow": 0.15, "sweat": 1.0},
	"ATTACK":     {"lid": 0.2, "tilt": 0.75, "smile": 0.3, "lx": 0.8, "lean": 0.16, "glow": 0.75},
	"ATTACKED":   {"eye": 1.18, "tilt": -0.35, "smile": -0.6, "gape": 0.45, "lx": 0.7, "shake": 0.5, "lean": -0.08, "flash": 0.55},
	"CAPTURE":    {"low": 0.5, "smile": 1.0, "gape": 0.7, "hop": 1.0, "glow": 1.0},
	"SKILL":      {"lid": 0.3, "low": 0.15, "tilt": 0.9, "smile": 0.9, "gape": 0.35, "lean": 0.12, "squash": 0.08, "glow": 1.4},
	"HIT":        {"eye": 1.28, "smile": -0.5, "gape": 1.0, "shake": 1.0, "squash": -0.12, "flash": 0.7},
	"LOST":       {"lid": 0.25, "tilt": 1.0, "smile": -1.0, "gape": 0.5, "shake": 0.9, "ly": 0.3, "glow": 0.15, "flash": 0.9},
	"LAST_STAND": {"eye": 1.22, "tilt": 0.3, "smile": -0.4, "gape": 0.3, "shake": 0.35, "squash": 0.06, "glow": 1.0, "flash": 0.8},
	"VICTORY":    {"low": 0.55, "smile": 1.0, "gape": 0.9, "hop": 1.0, "glow": 1.4},
	"DEFEAT":     {"lid": 0.62, "tilt": -0.9, "smile": -1.0, "squash": -0.18, "ly": 0.9, "glow": 0.0, "sweat": 1.0},
}
const RED := Color(1.0, 0.16, 0.12)
const AMBER := Color(1.0, 0.72, 0.15)

## Per unit, in art px: view = the window's centre x, top, height; hue = the painted goo; eyes: [kind, centre, art rect, atlas rect];
## lids: [centre, radii, colour] drawn over it; mouth = centre, half width, angle, thickness, its smile at rest.
const RIG := {
	"vex": {"hue": 0.540, "view": [345.0, 135.0, 520.0], "mouth": [Vector2(368, 598), 46.0, -0.30, 13.0, 0.35], "life": 1.3,
		"eyes": [["iris", Vector2(314, 440), Rect2(262, 388, 104, 104), Rect2(258, 2, 52, 52)]],
		"lids": [[Vector2(293, 457), Vector2(104, 104), Color(0.05, 0.66, 0.93)]]},
	"null": {"hue": 0.927, "view": [320.0, 150.0, 535.0], "mouth": [Vector2(257, 628), 62.0, 0.0, 14.0, 0.0], "zig": 2.0, "life": 0.8,
		"eyes": [["glow", Vector2(170, 517), Rect2(110, 460, 110, 92), Rect2(258, 2, 55, 46)],
				["glow", Vector2(352, 512), Rect2(248, 450, 222, 106), Rect2(258, 62, 111, 53)]], "lids": []},
	"bloom": {"hue": 0.292, "lift": 0.66, "sat": 1.3, "view": [312.0, 150.0, 510.0], "mouth": [Vector2(208, 588), 34.0, 0.10, 13.0, 0.8], "life": 1.2,
		"eyes": [["bead", Vector2(160, 511), Rect2(132, 464, 56, 96), Rect2(258, 2, 28, 48)],
				["bead", Vector2(291, 524), Rect2(238, 470, 108, 110), Rect2(258, 62, 54, 55)]],
		"lids": [[Vector2(160, 511), Vector2(31, 52), Color(0.36, 0.78, 0.10)], [Vector2(291, 524), Vector2(58, 60), Color(0.38, 0.80, 0.10)]]},
	"ember": {"hue": 0.061, "view": [318.0, 140.0, 530.0], "mouth": [Vector2(233, 583), 98.0, 0.11, 14.0, -0.12], "life": 0.65,
		"eyes": [["slit", Vector2(243, 466), Rect2(140, 460, 208, 46), Rect2(258, 2, 104, 23)]], "lids": []},
	"solar": {"hue": 0.104, "view": [318.0, 22.0, 480.0], "mouth": [Vector2(303, 311), 48.0, 0.0, 12.0, 0.0], "life": 0.5,
		"eyes": [["lid", Vector2(306, 165), Rect2(), Rect2()], ["lid", Vector2(250, 238), Rect2(), Rect2()], ["lid", Vector2(362, 238), Rect2(), Rect2()]],
		"lids": []},
}

static var _atlas := {}
static var _shader: Shader


# ------------------------------------------------------------------------------------------------ what it feels

class Mind extends RefCounted:
	## The reactions of one seat's portrait, as one viewer may see them. feed(): 10 times a second; on_fx(): the fx events of the frame.
	var seat := ""
	var viewer := ""
	var cur := "IDLE"
	var at := 0.0                                 # when cur started (match clock)
	var base := "IDLE"
	var base_at := -99.0
	var tense := false                            # Last Stand is on: quicker breathing
	var log_: Array = []                          # [time, id] (tests)
	var _next := ""
	var _next_at := 0.0
	var _ready := {}                              # id -> the time it may play again
	var _owner := {}                              # node -> owner last seen
	var _lines := {}                              # line id -> [by me, against me] already told

	func _init(s: String, v: String) -> void:
		seat = s
		viewer = v

	func react(id: String, now: float) -> void:
		## Ask for a reaction: a stronger one cuts in after MIN_S, an equal or weaker one waits WAIT_S at most.
		if REACT[cur]["prio"] >= 9 or now < float(_ready.get(id, -99.0)):
			return
		if REACT[id]["prio"] >= 9:
			_start(id, now)
			return
		if REACT[cur]["prio"] == 0:
			_start(id, now)
		elif id != cur and (_next == "" or REACT[id]["prio"] >= REACT[_next]["prio"]):
			_next = id
			_next_at = now

	func _start(id: String, now: float) -> void:
		cur = id
		at = now
		_next = ""
		_ready[id] = now + float(REACT[id]["dur"]) + float(REACT[id]["cd"])
		log_.append([now, id])

	func tick(now: float) -> void:
		if REACT[cur]["prio"] >= 9:
			return
		if _next != "" and now - _next_at > WAIT_S and now - at < float(REACT[cur]["dur"]):
			_next = ""
		var age := now - at
		if REACT[cur]["prio"] > 0:
			if _next != "" and age >= MIN_S and REACT[_next]["prio"] > REACT[cur]["prio"] or _next != "" and age >= float(REACT[cur]["dur"]):
				_start(_next, now)
			elif age >= float(REACT[cur]["dur"]):
				_start(base, now)
		elif cur != base:
			_start(base, now)

	func feed(sim, share: float) -> void:
		## share = the bar's own reading for this seat (0..1).
		var now := float(sim.time)
		if sim.over:
			if str(sim.winner) != "":
				react("VICTORY" if str(sim.winner) == seat else "DEFEAT", now)
			tick(now)
			return
		if sim.is_out(seat):
			react("DEFEAT", now)
			return
		if sim.last_stand_active and not tense:
			tense = true
			react("LAST_STAND", now)
		# platforms that changed hands (not inside a fog that hides them from this viewer)
		for n in sim.nodes:
			var id: int = n["id"]
			var o := str(n["owner"])
			var was := str(_owner.get(id, o))
			if o != was and seat != viewer and sim.node_hidden(id, viewer):
				continue                          # told when the fog lifts
			_owner[id] = o
			if o == was:
				continue
			if o == seat:
				react("CAPTURE", now)
			elif was == seat:
				react("LOST", now)
		# lines on their way (a decoy is a line like any other: nobody may tell it apart here)
		var seen := {}
		for h in sim.hordes:
			var by := str(h["owner"])
			var goal: int = int(h["target"])
			if goal < 0 or h.get("retreat", false) or sim.allied(str(sim.nodes[goal]["owner"]), by):
				continue
			var hid: int = int(h["id"])
			var told: Array = _lines.get(hid, [false, false])
			seen[hid] = told
			if by != viewer and (sim.node_hidden(goal, viewer) or _fogged(sim, h)):
				continue
			if by == seat and not told[0]:
				told[0] = true
				react("ATTACK", now)
			elif by != seat and str(sim.nodes[goal]["owner"]) == seat and not told[1]:
				told[1] = true
				react("ATTACKED", now)
		_lines = seen
		# clearly ahead / behind
		var lead := 0
		var foe := 0
		for s in sim.factions:
			if str(s) != seat:
				foe = maxi(foe, int(sim.quota_of(str(s))))
		lead = int(sim.quota_of(seat)) - foe
		var want := base
		var up: float = LEAD[1] if base == "WINNING" else LEAD[0]
		var down: float = LEAD[1] if base == "LOSING" else LEAD[0]
		if now < LEAD_FROM_T:
			want = "IDLE"
		elif lead >= LEAD_QUOTA or lead > -LEAD_QUOTA and share >= up:
			want = "WINNING"
		elif lead <= -LEAD_QUOTA or 1.0 - share >= down:
			want = "LOSING"
		else:
			want = "IDLE"
		if want != base and now - base_at >= BASE_S:
			base = want
			base_at = now
		tick(now)

	func _fogged(sim, h: Dictionary) -> bool:
		var p: Array = Sim.sample(h, float(h["s"]))
		return p.size() > 0 and p[0] is Vector3 and sim.fog_hides(p[0], viewer)

	func on_fx(ev: Dictionary, sim) -> void:
		if str(ev.get("type", "")) != "skill":
			return
		var by := str(ev.get("seat", ""))
		if by == viewer:
			if by == seat:
				react("SKILL", float(sim.time))   # your own cast (decoys too: only you see your portrait)
			elif not ev.has("private") and seat in (ev.get("affects", []) as Array):
				react("HIT", float(sim.time))
		elif SkillFx.touches(ev, sim, viewer):    # a rival's: only what the callout tells you
			react("SKILL" if by == seat else "HIT", float(sim.time))


# ------------------------------------------------------------------------------------------------ the portrait

var mind: Mind
var faction := "vex"
var flip := false                                 # your unit looks right, at the rival (the art looks left)
var window := Rect2()                             # the frame's window, local px
var out := false
var _seat_col := Color.WHITE
var exact := false                                # true: the goo takes the seat's colour even when it is the faction's own (the painting's hue is a little off it)
var p := REST.duplicate()                         # the pose now, eased
var _t := 0.0
var _acc := 0.0
var _age := 0.0
var _shown := ""
var _blink := 2.0
var _v := PackedVector2Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _i := PackedInt32Array()
var _rig: Dictionary
var _k := 1.0
## The atlas' layout (HomeUnit has a bigger one): art square, texture size, the body's top left in it, the tinted / untinted white, the glow.
var _n := ART
var _ts := Vector2(512, 256)
var _body := Rect2(0, 0, 256, 256)
var _white := [Vector2(5, 5), Vector2(507, 5)]
var _glow := Rect2(393, 137, 110, 110)
var _rows := 10
var _tex: Texture2D


static func atlas(f: String) -> Texture2D:
	if not _atlas.has(f):
		var path := DIR + f + ".webp"
		_atlas[f] = load(path) if ResourceLoader.exists(path) else null
	return _atlas[f]


func setup(f: String, seat_col: Color, m: Mind, mirrored: bool) -> void:
	faction = f if RIG.has(f) else "vex"
	mind = m
	flip = mirrored
	_rig = RIG[faction]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _shader == null:
		_shader = load("res://shaders/unit_face.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	material = mat
	colour(seat_col)
	_t = 1.7 if mirrored else 0.0                 # the two never breathe or blink together


func colour(c: Color) -> void:
	## The player's colour: the painted goo's hue moves to it; the faction's own colour keeps the painting as it is.
	_seat_col = c
	var mat := material as ShaderMaterial
	var own: Color = Rules.FACTIONS[faction][1]
	mat.set_shader_parameter("tint", 0.0 if c.is_equal_approx(own) and not exact else 1.0)
	mat.set_shader_parameter("hue_from", _rig["hue"])
	mat.set_shader_parameter("hue_to", c.h)
	mat.set_shader_parameter("lift", _rig.get("lift", 1.0))
	mat.set_shader_parameter("sat", clampf(c.s / 0.9, 0.62, 1.05) * float(_rig.get("sat", 1.0)))


func lay(w: Rect2, rad: float) -> void:
	window = w
	var mat := material as ShaderMaterial
	var h := w.size / 2.0
	mat.set_shader_parameter("win", Vector4(w.position.x + h.x, w.position.y + h.y, h.x, h.y))
	mat.set_shader_parameter("rad", rad)
	queue_redraw()


func _process(dt: float) -> void:
	_acc += dt
	if _acc < 1.0 / FPS:
		return
	advance(_acc)
	_acc = 0.0
	queue_redraw()


func advance(dt: float) -> void:
	_t += dt
	var id := mind.cur if mind else "IDLE"
	if id != _shown:
		_shown = id
		_age = 0.0
	_age += dt
	var pose: Dictionary = POSE[id]
	var a := 1.0 - exp(-dt * 13.0)
	for key in REST:
		p[key] = lerpf(p[key], float(pose.get(key, REST[key])), a if key != "flash" else 1.0)


func _flash_col() -> Color:
	return AMBER if _shown == "LAST_STAND" else RED


# --- the drawing: everything goes into one array

func _put(q: Vector2) -> Vector2:
	## Art px -> local px, through the body's motion (so eyes, lids and mouth ride on it).
	var v: Array = _rig["view"]
	var base: float = v[1] + v[2] + 40.0
	var up := base - q.y
	var x: float = q.x - v[0]
	var life: float = _rig["life"]
	var m := 0.0 if Juice.reduced() else 1.0
	var breath := sin(_t * (5.2 if mind and mind.tense else 2.3)) * 0.016 * m
	var hop := absf(sin(_age * 8.5)) * float(p["hop"]) * 34.0 * m * (0.6 + 0.4 * life)
	var land := (1.0 - absf(sin(_age * 8.5))) * float(p["hop"]) * 0.05 * m
	var sq: float = float(p["squash"]) + breath - land
	x *= 1.0 - 0.6 * sq
	x -= float(p["lean"]) * up * 0.55                                               # the art looks left: forward = -x
	x += sin(_t * 47.0) * float(p["shake"]) * 9.0 * m * maxf(0.0, 1.0 - _age * 0.8)
	x += sin(_t * 2.1 + up * 0.006) * 9.0 * life * pow(up / 600.0, 2.0) * m           # antennae, crystals and flame sway
	if flip:
		x = -x
	return window.position + Vector2(window.size.x / 2.0 + x * _k, window.size.y + (40.0 - up * (1.0 + sq) - hop) * _k)


func _poly(pts: PackedVector2Array, col: Color, tinted: bool) -> void:
	## A convex fan in art px, plain colour.
	var n := _v.size()
	var uv: Vector2 = _white[0 if tinted else 1] / _ts
	for q in pts:
		_v.append(_put(q))
		_c.append(col)
		_u.append(uv)
	for i in range(1, pts.size() - 1):
		_i.append_array([n, n + i, n + i + 1])


func _strip(a: PackedVector2Array, b: PackedVector2Array, col: Color) -> void:
	## The band between two lines of the same length (a mouth, a lid's edge), dark ink, with a soft 1 px edge.
	var f := 0.5 / _k
	var none := Color(col, 0.0)
	var n := _v.size()
	var uv: Vector2 = _white[1] / _ts
	for i in range(a.size()):
		var d := (b[i] - a[i]).normalized() * f
		if d == Vector2.ZERO:
			d = Vector2(0, f)
		for row in [[a[i] - d, none], [a[i] + d, col], [b[i] - d, col], [b[i] + d, none]]:
			_v.append(_put(row[0]))
			_c.append(row[1])
			_u.append(uv)
	for i in range(a.size() - 1):
		for j in range(3):
			var o := n + i * 4 + j
			_i.append_array([o, o + 4, o + 5, o, o + 5, o + 1])


func _quad(centre: Vector2, art: Rect2, src: Rect2, xf: Transform2D, col := Color.WHITE) -> void:
	var n := _v.size()
	for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		_v.append(_put(centre + xf * (art.position + art.size * c - centre)))
		_u.append((src.position + src.size * c) / _ts)
		_c.append(col)
	_i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func _raw_quad(r: Rect2, src: Rect2, col: Color) -> void:
	var n := _v.size()
	for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		_v.append(r.position + r.size * c)
		_u.append((src.position + src.size * c) / _ts)
		_c.append(col)
	_i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func _lid(l: Array, cover: float, slope: float, bow: float, upper: bool) -> void:
	## A lid = the part of the eye's ellipse beyond a tilted, bowed edge; cover 0..1 of its height. Lighter where it bulges, dark edge.
	if cover < 0.02:
		return
	var c: Vector2 = l[0]
	var r: Vector2 = l[1]
	var s := -1.0 if upper else 1.0
	var line := s * (1.0 - 2.0 * clampf(cover, 0.0, 1.0))                            # in radii, down = +
	var skin: Color = l[2]
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var n := 14
	var last := []
	for i in range(n + 1):
		var x := -cos(PI * i / n)
		var y := sqrt(maxf(0.0, 1.0 - x * x))
		var e := clampf(line + slope * x + bow * (1.0 - x * x), -y, y)
		var rim := c + Vector2(x, s * y) * r
		var edge := c + Vector2(x, e) * r
		if not last.is_empty() and (absf(e - s * y) > 0.001 or absf(last[2]) > 0.001):
			var q := _v.size()
			_poly(PackedVector2Array([last[0], rim, edge, last[1]]), skin, true)
			_c[q] = skin.darkened(0.28)                # shade under the rim
			_c[q + 1] = skin.darkened(0.28)
			_c[q + 2] = skin.lightened(0.12)
			_c[q + 3] = skin.lightened(0.12)
		last = [rim, edge, e - s * y]
		if absf(e - s * y) > 0.001:
			a.append(edge - Vector2(0, 5.0))
			b.append(edge + Vector2(0, 5.0))
	if a.size() > 1:
		_strip(a, b, DARK)


func _mouth(smile: float, gape: float) -> void:
	var m: Array = _rig["mouth"]
	var c: Vector2 = m[0]
	var w: float = m[1] * (1.0 + 0.12 * absf(smile) - 0.22 * gape)
	var th: float = m[3]
	var zig: float = _rig.get("zig", 0.0)
	var rot := Transform2D(float(m[2]) * (1.0 - 0.7 * gape), c)
	var deep := minf(m[1], 58.0)
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var n := 12
	for i in range(n + 1):
		var x := -1.0 + 2.0 * i / n
		var y := (0.5 - x * x) * smile * deep * 0.62
		var z := 0.0
		if zig > 0.0:
			z = (absf(fposmod((x + 1.0) * zig / 2.0, 1.0) * 2.0 - 1.0) - 0.5) * 30.0
		var o := sqrt(maxf(0.0, 1.0 - x * x)) * gape * deep * 0.95
		var t := th * 0.5 * (1.0 - 0.35 * x * x)
		a.append(rot * Vector2(x * w, y + z - t - o * 0.35))
		b.append(rot * Vector2(x * w, y + z * (1.0 - gape) + t + o))
	_strip(a, b, DARK)
	if gape > 0.25:                               # the tongue: goo, a shade darker
		var tongue := PackedVector2Array()
		for i in range(11):
			var g := PI * i / 10.0
			tongue.append(rot * Vector2(cos(g) * w * 0.5, (0.5 * smile * deep * 0.62) + gape * deep * (0.78 - 0.42 * (1.0 - sin(g)) - 0.1)))
		var red := faction == "ember"             # (its painted tongue is red in every player colour)
		_poly(tongue, Color.from_hsv(0.015 if red else float(_rig["hue"]), 0.8, 0.85 if red else 0.75, clampf((gape - 0.25) * 4.0, 0.0, 1.0)), not red)


func _draw() -> void:
	var tex := _tex if _tex != null else atlas(faction)
	if tex == null or window.size.x < 4.0:
		return
	_v.clear(); _c.clear(); _u.clear(); _i.clear()
	var view: Array = _rig["view"]
	_k = window.size.y / float(view[2])
	var life: float = _rig["life"]
	var dim := Color(1, 1, 1, 0.45) if out else Color.WHITE
	_behind()
	# the body: rows, so it bends
	var n := _v.size()
	for i in range(_rows + 1):
		var y := float(i) / _rows
		for x in [0.0, 1.0]:
			_v.append(_put(Vector2(x, y) * _n))
			_u.append((_body.position + _body.size * Vector2(x, y)).clamp(_body.position + Vector2(0.0, 0.5), _body.end - Vector2(0.75, 0.5)) / _ts)
			_c.append(dim)
	_blank_corner(n)
	for i in range(_rows):
		var o := n + i * 2
		_i.append_array([o, o + 1, o + 3, o, o + 3, o + 2])
	for fx in _rig.get("fix", []):                # gear that keeps its own colours (its place, its cut)
		_quad((fx[0] as Rect2).get_center(), fx[0], fx[1], Transform2D.IDENTITY, dim)
	# blinking (never while the eyes are wide with fright)
	_blink -= 1.0 / FPS
	if _blink < 0.0:
		_blink = 2.4 + fmod(absf(sin(_t * 12.9898)) * 43758.5453, 1.0) * 2.6
	var shut := clampf(1.0 - absf(_blink - 0.09) / 0.09, 0.0, 1.0) if float(p["eye"]) < 1.1 else 0.0
	var tilt: float = p["tilt"]
	var idle_look := sin(_t * 0.7) * sin(_t * 0.31 + 1.0) * clampf(1.0 - absf(float(p["lx"])), 0.0, 1.0)
	var look := Vector2(-(float(p["lx"]) + idle_look * 0.7), float(p["ly"]))
	var lid := clampf(maxf(float(p["lid"]), shut), 0.0, 1.0)
	var low: float = p["low"]
	var wide: float = p["eye"]
	for i in range((_rig["eyes"] as Array).size()):
		var e: Array = _rig["eyes"][i]
		var c: Vector2 = e[1]
		var side := 1.0 if i == 0 else -1.0       # which way "inwards" is: anger drops the inner ends
		match e[0]:
			"bead":
				_quad(c, e[2], e[3], Transform2D(0.0, Vector2(wide, wide), 0.0, look * Vector2(5, 5)), dim)
			"iris":                               # the pupil wanders on a painted ball
				_quad(c, e[2], e[3], Transform2D(0.0, Vector2.ONE * (2.0 - wide if wide > 1.0 else 1.0), 0.0, Vector2(minf(0.0, look.x * 22.0 - 10.0), look.y * 9.0)), dim)
			"glow":
				var sy := (1.0 - lid) * (1.0 - 0.45 * low) * minf(wide, 1.06)
				_quad(c, e[2], e[3], Transform2D(-side * tilt * 0.07, Vector2(1.0, maxf(sy, 0.05)), 0.0, look * Vector2(7, 3)), dim)
				var hot := maxf(0.0, tilt) * 0.55 + (wide - 1.0) * 1.6
				if hot > 0.05:                    # anger and fright burn brighter
					var r := (e[2] as Rect2).size.x * 0.75
					_quad(c, Rect2(c - Vector2(r, r * 0.7), Vector2(r, r * 0.7) * 2.0), _glow, Transform2D.IDENTITY, Color(1.0, 0.45, 0.85, hot * 0.6 * sy))
			"slit":
				var sy := (1.0 - lid) * (1.0 - 0.4 * low) * (1.0 + (wide - 1.0) * 1.5)
				_quad(c, e[2], e[3], Transform2D(tilt * 0.05, Vector2(1.0 - 0.06 * absf(tilt), maxf(sy, 0.06)), 0.0, look * Vector2(6, 0)), dim)
				var hot := maxf(0.0, tilt) * 0.5 + (wide - 1.0) * 1.6
				if hot > 0.05:
					_quad(c, Rect2(c + Vector2(-150, -58), Vector2(300, 150)), _glow, Transform2D.IDENTITY, Color(1.0, 0.75, 0.2, hot * 0.5 * sy))
			"lid":
				var sy := (1.0 - lid) * (1.0 - 0.45 * low) * (1.0 + (wide - 1.0) * 2.2)
				var turn := 0.0 if i == 0 else (1.0 if i == 1 else -1.0) * tilt * 0.22
				_quad(c, e[2] if (e[2] as Rect2).has_area() else _solar_art(i), e[3] if (e[3] as Rect2).has_area() else _solar_src(i), Transform2D(turn, Vector2(1.0 + (wide - 1.0) * 0.6, maxf(sy, 0.12)), 0.0, look * Vector2(5, 3)), dim)
	for i in range((_rig["lids"] as Array).size()):
		var side := 1.0 if i == 0 else -1.0
		if (_rig["lids"] as Array).size() == 1:
			side = -1.0                           # one big eye: the brow drops towards the rival
		_lid(_rig["lids"][i], lid + absf(tilt) * 0.16 * (1.0 - lid), side * tilt * 0.42, -0.12, true)
		_lid(_rig["lids"][i], maxf(low * 0.55, shut * 0.25), 0.0, -0.3, false)
	_mouth(clampf(float(p["smile"]) * (0.55 + 0.45 * minf(life, 1.0)) + float(_rig["mouth"][4]) * (1.0 - absf(float(p["smile"]))), -1.0, 1.0),
			float(p["gape"]) * (0.65 + 0.35 * minf(life, 1.0)))
	if float(p["sweat"]) > 0.05:                  # a drop runs down the brow
		var run := fposmod(_t * 0.55, 1.0)
		var at := Vector2(float(view[0]) + 150.0, float(view[1]) + 120.0 + 190.0 * run)
		var drop := PackedVector2Array([at + Vector2(0, -34)])
		for i in range(9):
			var q := -0.35 + (PI + 0.7) * i / 8.0
			drop.append(at + Vector2(cos(q), sin(q)) * 17.0)
		_poly(drop, Color(0.80, 0.95, 1.0, float(p["sweat"]) * minf(1.0, 4.0 * (1.0 - run))), false)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _i, _v, _c, _u, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


func _behind() -> void:
	## The light behind: the player's colour, brighter on a win or a cast; a red or amber flash at the start of a bad moment.
	var g: float = float(p["glow"]) * (1.0 + 0.12 * sin(_t * 6.0) * float(p["glow"]))
	var glow_r := Rect2(window.get_center() - Vector2.ONE * window.size.x * 0.72, Vector2.ONE * window.size.x * 1.44)
	_raw_quad(glow_r, _glow, Color(_seat_col, clampf(g * 0.6, 0.0, 0.95)))
	var fl := float(p["flash"]) * maxf(0.0, 1.0 - _age / 0.9)
	if fl > 0.01:
		_raw_quad(window, Rect2(504, 4, 2, 2), Color(_flash_col(), fl * 0.8))


func _blank_corner(n: int) -> void:
	## The solid white patch sits in the body half's top left corner (12 px): the first row starts under it.
	for j in range(2):
		_v[n + j] = _put(Vector2(ART * j, 13.0 / 256.0 * ART))
		_u[n + j].y = 13.0 / 256.0


static func _solar_art(i: int) -> Rect2:
	return [Rect2(256, 144, 102, 44), Rect2(210, 216, 80, 46), Rect2(308, 216, 108, 46)][i]


static func _solar_src(i: int) -> Rect2:
	return [Rect2(258, 2, 51, 22), Rect2(258, 62, 40, 23), Rect2(258, 122, 54, 23)][i]
