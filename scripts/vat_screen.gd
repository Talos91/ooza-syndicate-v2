class_name VatScreen
extends SubViewport
## ONE NODE'S AI SCREEN (0.30.5; Daniele 2026-12-01: "implement ai screens and remove the current screens to show units ... we
## completely remove the old screens", "the floating panel should be 100% gone"). The picture is drawn HERE, in a small 2D
## viewport, and shown on the glass that is part of the structure MODEL (kit3 `screen_face`: vats T1-T4, Googatlings, laser,
## juicer, launchers): VatCount puts this viewport's texture on that mesh. Nothing is added to the 3D world.
##
## What it draws (AI-SCREEN-REACTIONS-CATALOGUE.md, Daniele 11-20): the dark glass (round 9 full-a glass) and, on it, ONE of
##   count  - the troop count in the round 8 digits, owner colour (neutral: dim grey; a rival's hidden count: ??),
##   face   - the owner AI's face (round 9 full-a neon tubes, LOCKED 12-01: eyes + mouth layers) with its pop animation
##            (squash / hop / shake / glitch, scaled by the faction's PERSONA energy). 0.30.7 TINT (Daniele 12-02, Desk
##            dec-face-tint): drawn from the WHITE masters (white/<ai>/, tools/vat_face_white.py; the painted originals stay)
##            multiplied by look.tint = the owner's seat ink, the count digits' own ink - face = digits = neon in every colour
##            choice, colour-blind palettes included. No tint (old callers): the painted original.
##   banner - a full-a banner (CAPTURED / UNDER_ATTACK / UPGRADE / FULL: white masters tinted, then brightened),
##   word   - a notice line (TAKEN / ▼T2 / a refused order's reason / LAUNCH 6s), one or two lines,
## plus the seat-colour neon frame (neon = seat; the Last Stand alarm colours / the under-attack blink) and a symbol in the
## corner (upgrade ready / relay ready / the power on the node). The look is a Dictionary from VatCount; a frame is rendered
## only when it changed (UPDATE_ONCE), every frame only while something moves.

const W := 154                     # px: the glass (616 x 400 delivery) at 1/4 - the screen is ~16-24 pt tall on a phone
const H := 107                     # SLIM BEZEL (2026-12-04, Daniele LOCKED): the glass grew to 4.30 x 3.00 m (aspect 1.433;
                                   # 3.5 x 2.29 = 1.53 before), so 154 x 107 keeps the art undistorted (was 100)
const ART := "res://assets/art/vat_screen/"
const S := float(W) / 308.0        # art px (half-size layers, layers.json) -> viewport px
const ART_O := Vector2((W - 308.0 * S) * 0.5, (H - 200.0 * S) * 0.5)   # the 308 x 200 art canvas centred on the glass (slim bezel)
const ART_MID := Vector2(154.0, 100.0) * S                              # the art canvas centre in viewport px (before ART_O)
# SAFE AREA (0.30.6, Daniele 2026-12-02 after his phone check of 0.30.5: the faces and counts sat on the glass border, "too
# big"). Everything drawn on the screen - count, face, banner, words, symbol - stays inside one centred rectangle of SAFE x the
# glass (a SAFE_MARGIN band on every side); only the seat-colour frame and the glitch tears use the border.
const SAFE := 0.80                 # fraction of the glass width / height kept for the picture
const SAFE_MARGIN := (1.0 - SAFE) * 0.5
const SAFE_RECT := Rect2(W * SAFE_MARGIN, H * SAFE_MARGIN, W * SAFE, H * SAFE)
const DIGIT_FRAC := 0.72           # digit ink / glass height at count size x1.0 (0.95 until 0.30.5); the arrival pulse (+12 %)
                                   # peaks at the safe area
const DIGIT_MAX := SAFE * 0.95     # the larger OPTIONS count sizes (x1.15, x1.3) and the pulse stop at the safe area (the
                                   # digit glow reaches ~5 % past the ink: measured by tests/vat_screen_margin.gd)
const FACE_FIT := 0.74             # the face canvas (308 x 200 art px, the tubes span ~97 % of its height) at this share of the
                                   # glass, so the hop / bob motion has room inside the safe area
const DIGIT_INK := 145.0 / 151.0   # ink / cell height of a half-size digit cell (84 x 151)
const DIGIT_PITCH := 174.0 / 325.0 # cell pitch / cell height (round 8 review screens)
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
# SCREEN STATES (Daniele LOCKED the 10 states 2026-12-03, "Yes, lock them", after his 0.31.0 note: the screens "don't represent
# well what's going on in game, very hard to understand when last stand is happening, when to upgrade or else, also they
# shouldn't shut down when you upgrade"). References/UI direction 2026-12 - 3.0 remake/round-05-hud-vat-bezels/vat-screens/
# BUILD-HANDOFF-VAT-SCREENS.md + VS-01..10.png; every place / size below is the mock's (vat_states.py) in GLASS ART px
# (308 x 200), drawn at S. look["vs"] = the state VatCount picked (1 yours, 2 rival / neutral, 3 upgrade ready, 4 upgrading,
# 5 full, 6 under attack, 7 Last Stand next, 8 the last 3 s, 9 a later wave, 10 waits); frame / frame_w / stripes come with it.
const GOLD := Color("ffcd3c")      # upgrade
const RED := Color("ff2d37")       # Last Stand next / under attack
const AMBER := Color("ffaa1e")     # Last Stand later wave
const GREY := Color("969eaa")      # Last Stand waits
const LIGHT := Color8(242, 230, 208)
const BAR_BACK := Color8(40, 36, 34)
const RUSSO := preload("res://assets/fonts/RussoOne-Regular.ttf")
const STATE_K := 1.25              # the mock's 120 art px count (state 1) is drawn at the 0.30.6 size (DIGIT_FRAC: 150 art px
                                   # cells) - kept for readability (vat_screen_probe floor); the other states' counts scale alike
                                   # and then fit their own area
const ART_SAFE := Rect2(308.0 * SAFE_MARGIN, 200.0 * SAFE_MARGIN, 308.0 * SAFE, 200.0 * SAFE)   # SAFE_RECT in art px
static var _stripes := {}          # band width px -> the clipped hazard stripe polygons (computed once)
static var _sb: StyleBoxFlat
const STATES := {                  # full-a face states (compose_fulla.py, the locked review sheet)
	"neutral": ["eyes_open", "mouth_neutral"], "happy": ["eyes_happy", "mouth_smile_big"],
	"worried": ["eyes_worried", "mouth_wavy"], "angry": ["eyes_angry", "mouth_determined"],
	"captured": ["eyes_x", "mouth_frown_big"], "sleepy": ["eyes_closed", "mouth_yawn"],
	"dizzy": ["eyes_dizzy", "mouth_o"], "shocked": ["eyes_wide", "mouth_o"],
}

# ARMOUR (Daniele 2026-12-26: "show it at the bottom of the screen there should be 1 to 3 small shield representing it"): with shields
# the state's picture moves up and gets a little smaller: state -> [size, middle, new middle] (glass px); the others stay as locked
# 0.38.0 (Daniele 2027-01-02, "Yes, paint it"): the painted shields, 21 px tall instead of 13, in front of the goo, up to 4 (a Gooket T4)
const SHIELD_H := 21.0
const SHIELD_Y := 85.0
const SHIELD_STEP := 24.0              # px from one shield to the next
const LIFTED := {1: [0.73, 53.5, 40.5], 2: [0.73, 53.5, 40.5], 3: [0.82, 53.5, 39.5], 4: [0.80, 51.5, 39.0], 5: [0.74, 51.5, 36.0], 6: [0.73, 53.5, 40.5]}
# THE MOVING MOMENTS (0.38.0): play(name) runs one over the state's picture; the number stays on top of it and keeps counting
const Motion := preload("res://scripts/vat_motion.gd")
const FRAME_S := 1.0 / 30.0            # a moving screen is redrawn at most 30 times a second
const GLIDE_S := 0.1                   # s: the number's way to the middle and back (states 3, 4, 7-10 hold it elsewhere)
const ALERT_S := 1.5                   # s: the alarm when a platform becomes the next to launch
const POP_S := 0.3                     # s: a shield that has just filled
const NIGHT := Color8(3, 6, 8)         # the dark edge behind a number, a rocket, a shield

static var _tex := {}
static var _boxes := {}

var canvas: Control
var look := {}                     # what VatCount wants now (see _draw_screen)
var age := 0.0                     # s since the current reaction started (its animation clock)
var animating := false
var _lift := Vector3(1.0, 0.0, 0.0)  # size, x, y of the picture over its shields (LIFTED)
var _clock := 0.0
var _redraw := true
var rng := RandomNumberGenerator.new()
var moment := ""                     # the moment playing ("" = none)
var mt := 0.0                        # s into it
var again := -99.0                   # _clock when it was asked for once more (arrive / hit repeat while units go in)
var old_seat := Color.WHITE          # captured: the colour it had before
var draws := 0                       # pictures drawn so far (the cost probe)
var left := 0.0                      # s to the launch (VatCount sets it, counts on here between its ticks)
var _out := 0.0                      # s since the number left its place for the middle
var _vs_at := 0.0                    # s since the state changed
var _pops := [9.0, 9.0, 9.0, 9.0]    # per shield: s since it filled
var _since := 0.0


func _init() -> void:
	size = Vector2i(W, H)
	transparent_bg = false
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	# a flat picture: without this the engine ran the match's sky / glow / colour pass on it before every redraw (11 passes)
	RenderingServer.viewport_set_environment_mode(get_viewport_rid(), RenderingServer.VIEWPORT_ENVIRONMENT_DISABLED)
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas = Control.new()
	canvas.name = "Canvas"
	canvas.size = Vector2(W, H)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_screen)
	add_child(canvas)


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var p := ART + name + ".png"
		_tex[name] = load(p) if ResourceLoader.exists(p) else null
	return _tex[name]


static func preload_art(factions: Array) -> void:
	## FIRST-USE HITCH (opt-031, 2026-12-03): tex() loads a layer the first time a screen draws it, and each load cost 3-15 ms
	## of script on a desktop (26 loads, 142 ms in a 70 s Y-06 demo; a new face state or banner = one stall mid-match).
	## Warmup calls this behind the VERSUS card: the glass, the digits, every face part of the seated AIs (the tinted white
	## master, else the painted original, as _draw_face picks for the tinted faces VatCount asks for), the shared banners
	## and symbols. Draws are unchanged.
	var names: Array[String] = ["glass"]
	for d in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "minus", "plus", "question"]:
		names.append("digits/" + d)
	for f in factions:
		var ai := art_ai(str(f))
		for st in STATES.values():
			for part in st:
				if tex("white/%s/%s" % [ai, part]) == null:
					names.append("%s/%s" % [ai, part])
	for n in Motion.names():
		Motion.tex(n)
	for f in ResourceLoader.list_directory(ART + "shared"):
		if f.get_extension() == "png" and not f.begins_with("banner_") and f != "fx_siren.png":   # (the moments took their place)
			names.append("shared/" + f.get_basename())
	for n in names:
		tex(n)
	box("glass")                                         # layers.json read once here, not on the first face


static func box(name: String) -> Rect2:
	if _boxes.is_empty():
		var f := FileAccess.open(ART + "layers.json", FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				for k in d["boxes"]:
					var b: Array = d["boxes"][k]
					_boxes[k] = Rect2(b[0], b[1], b[2], b[3])
	return _boxes.get(name, Rect2())


static func art_ai(faction: String) -> String:
	## The game's faction key -> the art folder (AEGIS is "solar" in the rules).
	return "aegis" if faction == "solar" else (faction if faction in ["vex", "ember", "bloom", "null"] else "vex")


func set_look(l: Dictionary) -> void:
	if l == look:
		return
	var restart: bool = l.get("react", "") != look.get("react", "") or l.get("react_n", 0) != look.get("react_n", 0)
	if int(l.get("vs", 0)) != int(look.get("vs", 0)):
		_vs_at = 0.0
	var n := int(l.get("shields", 0))                   # a shield that has just filled pops (on the change, not on the value)
	if n > 0 and n == int(look.get("shields", 0)) and l["shield_col"] == look["shield_col"]:
		for i in range(mini(n, 4)):
			if NodeNoir.shield_fill(i, l["armour"]) >= 0.995 and NodeNoir.shield_fill(i, look["armour"]) < 0.995:
				_pops[i] = 0.0
	look = l
	if restart:
		age = 0.0
	animating = l.get("react", "") != "" or l.get("moving", false)
	_redraw = true


func play(name: String, was := Color.WHITE) -> void:
	## Start a moment (VatCount.moment decides whether it may).
	if moment == "":
		_out = 0.0
	moment = name
	mt = 0.0
	again = -99.0
	old_seat = was
	_since = FRAME_S
	_redraw = true


func stop() -> void:
	## Cut: the plain picture of the state is back with the next frame.
	if moment != "":
		moment = ""
		_redraw = true


func popping() -> bool:
	return _pops.min() < POP_S


func end_pops() -> void:
	_pops = [9.0, 9.0, 9.0, 9.0]
	_redraw = true


func moving() -> bool:
	## Is this screen redrawn 30 times a second now: a moment, the Last Stand alarm, its last 3 s, a shield that pops.
	if moment != "" or popping():
		return true
	var vs := int(look.get("vs", 0))
	return look.get("mode", "") == "state" and (vs == 8 or (vs == 7 and _vs_at < ALERT_S))


func tick(dt: float) -> void:
	## VatCount drives this (one _process for every screen).
	_clock += dt
	_since += dt
	var was := moving()
	if moment == "":                                    # (the alarm waits for the end of a capture)
		_vs_at += dt
	left = maxf(left - dt, 0.0)
	if was:
		for i in range(_pops.size()):
			_pops[i] = float(_pops[i]) + dt
		_redraw = true
		if moment != "":
			mt += dt
			_out += dt
			if mt >= Motion.dur(moment) and _clock - again < 0.35:   # more of them are going in: once more
				mt = fmod(mt, Motion.dur(moment))
				again = -99.0
			elif mt >= Motion.dur(moment) + GLIDE_S:
				moment = ""
	if animating:
		age += dt
		_redraw = true
	if was and dt > 0.0 and _since < FRAME_S - 0.004:
		return
	if _redraw:
		_redraw = false
		_since = 0.0
		draws += 1
		canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_screen() -> void:
	var c := canvas
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var g := tex("glass")
	if g:
		c.draw_texture_rect(g, Rect2(0, 0, W, H), false)
	else:
		c.draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.07, 0.08))
	var mode: String = look.get("mode", "count")
	if moment != "" and mode == "state":
		if moment == "launch":
			_draw_launch(c)
		else:
			_draw_moment(c)
		return
	if mode == "state" and int(look.get("vs", 1)) >= 7:
		_draw_stand(c, int(look["vs"]))
		return
	var shake := Vector2.ZERO
	var glitch := float(look.get("glitch", 0.0))
	if glitch > 0.0:
		rng.seed = int(_clock * 30.0) * 7919 + int(look.get("seed", 0))
		shake.x = (rng.randf() - 0.5) * 6.0 * glitch
	_set_lift(int(look.get("vs", 1)) if mode == "state" else 1)
	match mode:
		"face":
			_draw_face(c, shake)
		"banner":
			_draw_banner(c, shake)
		"word":
			_draw_word(c, str(look.get("text", "")), look.get("ink", Color.WHITE))
		"state":
			_draw_state(c)
		"off":
			pass
		_:
			_place(c, Vector2.ZERO)
			_draw_count(c, str(look.get("text", "")), look.get("ink", Color.WHITE), float(look.get("pulse", 0.0)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if int(look.get("shields", 0)) > 0:
		_draw_shields(c, int(look["shields"]), float(look["armour"]), look["shield_col"])
	if glitch > 0.0:                                     # tears in the AI colour
		var gc: Color = look.get("glitch_col", Color(1, 1, 1))
		for k in range(3):
			var y := rng.randf() * H
			c.draw_rect(Rect2(0, y, W, 1.0 + rng.randf() * 3.0), Color(gc, 0.35 * glitch))
	var sym: String = look.get("symbol", "")
	if sym != "":
		_draw_symbol(c, sym, look.get("symbol_col", Color.WHITE), float(look.get("symbol_lift", 0.0)))
	var fc: Color = look.get("frame", Color(0, 0, 0, 0))
	if fc.a > 0.0:                                       # the state's frame (seat neon / gold / red / hazard stripes) under any face
		_frame(c, fc, float(look.get("frame_w", 4.0)), float(look.get("stripes", 0.0)))


func _place(c: Control, o: Vector2) -> void:
	c.draw_set_transform(Vector2(_lift.y, _lift.z) + o * _lift.x, 0.0, Vector2.ONE * _lift.x)


func _draw_shields(c: Control, n: int, armour: float, col: Color, bite := -1.0) -> void:
	## The painted shields in a row along the bottom, each with a dark edge: full, filling from the bottom, or an empty rim. One that has
	## just filled pops and flashes; bite = s since the teeth closed: the whole ones flash and hold.
	var k := SHIELD_H / Motion.K / 240.0                # (painted 240 px tall)
	var y := SHIELD_Y / Motion.K - Motion.MID.y
	for i in range(n):
		var x := (float(i) - float(n - 1) * 0.5) * SHIELD_STEP / Motion.K
		var f := NodeNoir.shield_fill(i, armour)
		var pop := maxf(0.0, 1.0 - float(_pops[i]) / POP_S) if i < 4 and f >= 0.995 else 0.0
		var hit := maxf(0.0, 1.0 - (bite - i * 0.03) / POP_S) if f >= 0.995 and bite >= i * 0.03 else 0.0
		var ks := k * (1.0 + 0.3 * pop + 0.1 * hit)
		var at := Vector2(x, y)
		Motion.put(c, "shield", at, Vector2(ks * 1.22, ks * 1.18), 0.0, Color(NIGHT, 0.9), 1.0, 0.0)
		if f < 0.995:
			Motion.put(c, "shield_empty", at, Vector2(ks, ks), 0.0, col, 0.7)
			if f > 0.05:
				_shield_part(c, at, ks, f, col)
		else:
			Motion.put(c, "shield", at, Vector2(ks, ks), 0.0, col.lerp(Color.WHITE, minf(1.0, maxf(pop, hit) * 1.3)))


func _shield_part(c: Control, at: Vector2, k: float, f: float, col: Color) -> void:
	## The lower part of a shield that is coming back.
	c.draw_set_transform((Motion.MID + at) * Motion.K, 0.0, Vector2(k, k))
	for name in ["shield", "shield_light"]:
		var t := Motion.tex(name)
		var b := Motion.box(name)
		var top := maxf(b.position.y, 240.0 * (0.53 - 1.06 * f))
		if t == null or top >= b.end.y:
			continue
		var cut := (top - b.position.y) / b.size.y
		var ts := t.get_size()
		c.draw_texture_rect_region(t, Rect2(b.position.x * Motion.K, top * Motion.K, b.size.x * Motion.K, (b.end.y - top) * Motion.K),
				Rect2(0, ts.y * cut, ts.x, ts.y * (1.0 - cut)), col if name == "shield" else Color.WHITE)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ the moving moments (0.38.0)
func _spot(vs: int, text: String) -> Vector3:
	## Where state `vs` holds its number: its middle and its cell height, px of the glass (with the shields' lift).
	var cells := _cells(text)
	if cells.is_empty():
		return Vector3(W * 0.5, H * 0.5, 0.0)
	if vs >= 7:
		if vs == 8:
			return _spot(1, text)
		var h := minf(66.5 * float(look.get("scale", 1.0)), 76.0)
		return Vector3(98.0, 52.0, h * minf(1.0, 82.5 / _wide(cells, h)))
	var v := Vector3.ZERO
	match vs:
		3: v = _fit_at(cells, Vector2(123, 100), 112.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, 182, ART_SAFE.size.y))
		4: v = _fit_at(cells, Vector2(154, 72), 96.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, ART_SAFE.size.x, 112))
		5: v = _fit_at(cells, Vector2(154, 80), 104.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, ART_SAFE.size.x, 118))
		_: v = _fit_mid(cells, 0.0) - Vector3(ART_O.x, ART_O.y, 0.0)
	return Vector3((v.x + ART_O.x) * _lift.x + _lift.y, (v.y + ART_O.y) * _lift.x + _lift.z, v.z * _lift.x)


func _set_lift(vs: int) -> void:
	_lift = Vector3(1.0, 0.0, 0.0)
	if int(look.get("shields", 0)) > 0 and LIFTED.has(vs):
		var l: Array = LIFTED[vs]
		_lift = Vector3(l[0], W * 0.5 * (1.0 - l[0]), l[2] - l[1] * l[0])


func _number(c: Control, text: String, at: Vector3, ink: Color, sc := Vector2.ONE, dy := 0.0, foot := 0.48) -> void:
	## The number with its dark edge and its thickness, scaled about its foot (or its middle: foot 0).
	var cells := _cells(text)
	var f := Vector2(at.x, at.y + at.z * foot)
	var o := f * (Vector2.ONE - sc) + Vector2(0.0, dy)
	c.draw_set_transform(o + Vector2(1.25, 2.0), 0.0, sc)
	_row(c, cells, at, Color(NIGHT, 1.0), true)
	c.draw_set_transform(o + Vector2(1.0, 2.25), 0.0, sc)
	_row(c, cells, at, Color(ink.r * 0.38, ink.g * 0.38, ink.b * 0.38))
	c.draw_set_transform(o, 0.0, sc)
	_row(c, cells, at, ink)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_moment(c: Control) -> void:
	## glass < back layers < frame < near layers < the number < the shields < the goo along the border
	var M: Dictionary = Motion.moment(moment)
	var on := mt <= float(M["dur"])
	var vs := int(look.get("vs", 1))
	var text := str(look.get("text", ""))
	var seat: Color = look.get("seat", Color.WHITE)
	if moment == "captured" and mt < 0.1:
		seat = old_seat
	var tint: Color = {"red": RED, "gold": GOLD}.get(M["col"], seat)
	var shields := int(look.get("shields", 0))
	if on:
		Motion.layers(c, M, "back", mt, tint)
	_frame(c, tint if on else seat, 10.0 if moment == "hit" and on else 6.0, 0.0)
	if on:
		Motion.layers(c, M, "mid", mt, tint)
	if on and moment == "upgraded":                      # (the gear is as bright as the number: a dark middle under it)
		var at := _spot(1, text)
		_dark(c, Vector2(at.x, at.y), Vector2(_wide(_cells(text), at.z) * 1.5 + at.z * 0.3, at.z * 1.6), 0.9 * smoothstep(0.02, 0.2, mt))
	var mid := 5 if moment == "full" else 1              # the number's place in the moment ...
	_set_lift(mid)
	var to := _spot(mid, text)
	if moment == "full" and (on or vs == 5):
		_place(c, ART_O)
		_text(c, Vector2(154, 160 + 5 * float(on)), "FULL", 40.0, LIGHT, 200.0, 4)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_set_lift(vs)                                        # ... and the state's own: it glides there and back
	var g := smoothstep(0.0, 1.0, minf(_out, float(M["dur"]) + GLIDE_S - mt) / GLIDE_S)
	to = _spot(vs, text).lerp(to, g)
	var k := Motion.key(M["number"], mt)
	if k.is_empty():
		k = [0.0, 1.0, 1.0, 0.0, 0.0]
	if float(k[4]) > 0.5:                                # under the flood: a dark number on the bright goo
		var f := Vector2(to.x, to.y + to.z * 0.48)
		c.draw_set_transform(f * (Vector2.ONE - Vector2(k[1], k[2])) + Vector2(0, k[3] * Motion.K), 0.0, Vector2(k[1], k[2]))
		_row(c, _cells(text), to, Color8(4, 8, 10))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_number(c, text, to, seat.lerp(Color.WHITE, 0.2), Vector2(k[1], k[2]), float(k[3]) * Motion.K)
	if shields > 0:
		_draw_shields(c, shields, float(look["armour"]), look["shield_col"], mt - 0.13 if moment == "hit" else -1.0)
	if on:
		Motion.layers(c, M, "front", mt, tint, shields > 0)


static var _pool: GradientTexture2D


static func _dark(c: Control, at: Vector2, size: Vector2, a: float) -> void:
	## A soft dark pool under a number, so that it reads on a bright picture.
	if _pool == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
		g.colors = PackedColorArray([Color.BLACK, Color(0, 0, 0, 0.9), Color(0, 0, 0, 0)])
		_pool = GradientTexture2D.new()
		_pool.gradient = g
		_pool.width = 64
		_pool.height = 64
		_pool.fill = GradientTexture2D.FILL_RADIAL
		_pool.fill_from = Vector2(0.5, 0.5)
		_pool.fill_to = Vector2(1.0, 0.5)
	c.draw_texture_rect(_pool, Rect2(at - size * 0.5, size), false, Color(1, 1, 1, a))


func _level(c: Control, frac: float, col: Color) -> void:
	## Last Stand: the countdown is goo that drains from behind the number (it was a bar).
	var y := 20.0 + (1.0 - frac) * 390.0
	Motion.put(c, "goo_flood", Vector2(sin(_clock * 1.9) * 60.0, y - 34.0), Vector2(1.35, 1.0), 0.0, col, 0.31)
	Motion.put(c, "goo_flood", Vector2(-sin(_clock * 1.5 + 1.0) * 60.0, y), Vector2(1.35, 1.0), 0.0, col, 0.5, 1.6)


func _draw_stand(c: Control, vs: int) -> void:
	## Last Stand (any owner): 7 launches next (an alarm of ALERT_S, then at rest) · 8 its last 3 s · 9 a later wave · 10 waits.
	var col: Color = {9: AMBER, 10: GREY}.get(vs, RED)
	var text := str(look.get("text", ""))
	if vs == 8:
		var u := ceilf(left) - left                        # s into this second
		var n := clampi(int(ceilf(left)), 1, 3)
		var t := clampf(3.0 - left, 0.0, 3.0)
		var beat := maxf(0.0, 1.0 - u * 1.3)
		c.draw_rect(Rect2(0, 0, W, H), Color(col, 0.37 * beat))
		_dark(c, Vector2(101.0, 53.5), Vector2(118, 122), 0.9)   # (the red wash stays off the digit ...)
		var q := 2.0 + t * 1.6                             # it shakes more and more
		var at := Vector2(-158.0 + sin(t * 71.0) * q, 6.0 + sin(t * 57.0) * q)
		Motion.put(c, "rocket_flame", at + Vector2(0, 118), Vector2(0.86, 0.86 * (0.55 + 0.25 * t + 0.12 * sin(t * 40.0))), 0.0, GOLD)
		Motion.put(c, "rocket", at, Vector2(0.86, 0.86), 0.0, col)
		var k := 0.92 + 0.22 * (1.0 - minf(1.0, u / 0.13)) - 0.1 * sin(clampf((u - 0.13) / 0.15, 0.0, 1.0) * PI)
		_number(c, str(n), Vector3(101.0, 53.5, 80.5), Color8(255, 87, 95).lerp(Color.WHITE, 0.75 * beat), Vector2(k, k), 0.0, 0.0)
		Motion.put(c, "hazard_frame", Vector2.ZERO, Vector2.ONE, 0.0, col)
		return
	var st := vs == 7 and _vs_at < ALERT_S                 # the alarm: the frame slams on, the rocket rises big, then goes to its place
	var k := smoothstep(0.08, 0.34, _vs_at) if st else 1.0
	var big := 1.0 - smoothstep(0.8, 1.2, _vs_at) if st else 0.0
	if vs != 10:
		_level(c, float(look.get("frac", 0.0)) * (smoothstep(0.2, 0.7, _vs_at) if st else 1.0), col)
	var rs := 0.6 + 0.36 * big
	var at := Vector2(-176.0 + 22.0 * big, -46.0 + 40.0 * big)
	if st:
		at.y += (1.0 - Motion.over(0.18, 0.55, _vs_at, 0.1)) * 420.0
	if vs == 7:
		at += Vector2(sin(_clock * 31.0) * 1.5, sin(_clock * 9.0) * 3.0)
		Motion.put(c, "rocket_flame", at + Vector2(0, 136.0 * rs), Vector2(rs, rs * (0.62 + 0.16 * sin(_clock * 23.0) + 0.4 * big)), 0.0, GOLD)
	Motion.put(c, "rocket_shade", at, Vector2(rs, rs), 0.0, NIGHT)
	Motion.put(c, "rocket", at, Vector2(rs, rs), 0.0, col, 0.85 if vs == 10 else 1.0)
	_set_lift(1)
	var nb := sin(clampf((_vs_at - 0.3) / 0.3, 0.0, 1.0) * PI) if st else 0.0
	var spot := _spot(1, text).lerp(_spot(vs, text), k)
	if vs != 10:                                           # (a red or orange count on red or amber goo)
		_dark(c, Vector2(spot.x, spot.y), Vector2(_wide(_cells(text), spot.z) * 1.45 + spot.z * 0.3, spot.z * 1.6), 0.8)
	_number(c, text, spot, look.get("ink", Color.WHITE), Vector2(1.0 + nb * 0.15, 1.0 - nb * 0.2))
	var pts := int(look.get("pts", 0))
	if vs == 10:
		_text(c, Vector2(66, 165), "WAIT", 30.0, LIGHT, 72.0, 4)
	elif vs == 7 and pts > 0 and big < 0.05:
		_text(c, Vector2(66, 171), "+%d" % pts, 42.0, LIGHT, 72.0, 4)
	var fk := 1.0
	if st:
		fk += 0.5 * (1.0 - minf(1.0, _vs_at / 0.16)) + 0.05 * sin(clampf((_vs_at - 0.16) / 0.16, 0.0, 1.0) * PI)
	if fk > 1.02:
		_frame(c, col, 6.0, 0.0)
	Motion.put(c, "hazard_frame", Vector2.ZERO, Vector2(fk, fk), 0.0, col, 0.78 + 0.22 * cos(_clock * TAU) if vs == 7 and not st else 1.0)


func _draw_launch(c: Control) -> void:
	## The launch: the rocket leaves the screen.
	var y := 6.0 - mt * mt * 3600.0
	if mt < 0.45:
		Motion.put(c, "rocket_flame", Vector2(-158, y + 118.0), Vector2(0.86, 2.0), 0.0, GOLD)
		Motion.put(c, "rocket", Vector2(-158, y), Vector2(0.86, 0.86 * (1.0 + 0.25 * minf(1.0, mt * 8.0))), 0.0, RED)
	var a := 1.0 - mt * 1.5
	if a > 0.0:
		for p in [[-230.0, 1.0, -1.0], [-90.0, 0.9, -1.0], [60.0, 0.8, 1.0]]:
			var s := float(p[1]) * (0.6 + mt * 1.6)
			Motion.put(c, "puff", Vector2(p[0] + mt * 60.0 * p[2], 150.0 - mt * 60.0), Vector2(s, s), deg_to_rad(mt * 30.0), Color(LIGHT, a), 0.8)
	Motion.put(c, "hazard_frame", Vector2.ZERO, Vector2.ONE, 0.0, RED)


# ------------------------------------------------------------------ the 10 states (glass art px, the mock's places)
func _draw_state(c: Control) -> void:
	var vs := int(look.get("vs", 1))
	var text := str(look.get("text", ""))
	var ink: Color = look.get("ink", Color.WHITE)
	var frac := float(look.get("frac", 0.0))
	_place(c, ART_O)                                    # art px places -> the centred art canvas
	match vs:
		3:                                               # UPGRADE READY: count left, gold double chevron right
			_count_at(c, text, ink, Vector2(123, 100), 112.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, 182, ART_SAFE.size.y))
			_chevron(c, Vector2(242, 100), 28.0, GOLD)
		4:                                               # UPGRADING: the screen stays ON - count top, gold build bar, chevron
			_count_at(c, text, ink, Vector2(154, 72), 96.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, ART_SAFE.size.x, 112))
			_bar(c, Rect2(30, 140, 196, 34), frac, GOLD)
			_chevron(c, Vector2(250, 157), 20.0, GOLD)
		5:                                               # FULL: count + FULL
			_count_at(c, text, ink, Vector2(154, 80), 104.0, Rect2(ART_SAFE.position.x, ART_SAFE.position.y, ART_SAFE.size.x, 118))
			_text(c, Vector2(154, 160), "FULL", 40.0, LIGHT, 200.0)
		_:                                               # 1 yours / 2 rival or neutral / 6 under attack: the count (the 0.30.6 size)
			var p := 1.0 + 0.12 * float(look.get("pulse", 0.0))
			if int(look.get("shields", 0)) > 0 and not _cells(text).is_empty():
				_number(c, text, _spot(vs, text), ink, Vector2(p, p), 0.0, 0.0)
				return
			_place(c, Vector2.ZERO)                      # (centred on the whole glass)
			_draw_count(c, text, ink, float(look.get("pulse", 0.0)))


static func _cells(text: String) -> Array:
	var cells := []
	for ch in text:
		match ch:
			"-": cells.append("minus")
			"+": cells.append("plus")
			"?": cells.append("question")
			_:
				if ch >= "0" and ch <= "9":
					cells.append(ch)
	return cells


static func _wide(cells: Array, h: float) -> float:
	return h * DIGIT_PITCH * (cells.size() - 1) + h * 84.0 / 151.0


func _fit_at(cells: Array, at: Vector2, cell_art: float, area: Rect2) -> Vector3:
	## Middle and cell height (px) of a count centred on `at` (art px), cell height cell_art x STATE_K x the OPTIONS count size, shrunk
	## to fit `area` (art px, inside the safe area) and moved inside it.
	var reg := Rect2(area.position * S, area.size * S)
	var ch := minf(cell_art * STATE_K * S * float(look.get("scale", 1.0)), reg.size.y / DIGIT_INK)
	ch *= minf(1.0, reg.size.x / _wide(cells, ch))
	var w := _wide(cells, ch) * 0.5
	var pad := ch * (1.0 - DIGIT_INK) * 0.5
	return Vector3(clampf(at.x * S, reg.position.x + w, reg.end.x - w), clampf(at.y * S, reg.position.y - pad + ch * 0.5, reg.end.y + pad - ch * 0.5), ch)


func _fit_mid(cells: Array, pulse: float) -> Vector3:
	## ... of the big count in the middle of the glass (4+ glyphs: narrower, never out of the safe area).
	var ch := minf(DIGIT_FRAC * float(look.get("scale", 1.0)) * (1.0 + 0.12 * pulse), DIGIT_MAX) * H / DIGIT_INK
	return Vector3(W * 0.5, H * 0.5, ch * minf(1.0, SAFE_RECT.size.x / _wide(cells, ch)))


func _row(c: Control, cells: Array, at: Vector3, ink: Color, edge := false) -> void:
	## The digits of a count (or their dark edge, a cell 12 / 151 larger on each side).
	var cw := at.z * 84.0 / 151.0
	var x := at.x - _wide(cells, at.z) * 0.5
	var g := at.z * 12.0 / 151.0 if edge else 0.0
	for cell in cells:
		var t := Motion.tex("digit_" + cell) if edge else tex("digits/" + cell)
		if t:
			c.draw_texture_rect(t, Rect2(x - g, at.y - at.z * 0.5 - g, cw + 2.0 * g, at.z + 2.0 * g), false, ink)
		x += at.z * DIGIT_PITCH


func _count_at(c: Control, text: String, ink: Color, at: Vector2, cell_art: float, area: Rect2) -> void:
	var cells := _cells(text)
	if not cells.is_empty():
		_row(c, cells, _fit_at(cells, at, cell_art, area), ink)


func _text(c: Control, at: Vector2, s: String, pt: float, col: Color, max_art: float, edge := 0) -> void:
	## A word centred on `at` (art px), at most max_art art px wide (the font shrinks to fit); edge = px of a dark edge (over goo).
	var fs := int(round(pt * S))
	var w := RUSSO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > max_art * S:
		fs = int(fs * max_art * S / w)
		w = RUSSO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := at.y * S + UiKit.cap(RUSSO, fs) * 0.5
	var p := Vector2(at.x * S - w * 0.5, base)
	if edge > 0:
		c.draw_string_outline(RUSSO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge, NIGHT)
		c.draw_string(RUSSO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		return
	c.draw_string(RUSSO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, 0.35))   # (a soft glow under the letters)
	c.draw_string_outline(RUSSO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 2, Color(col, 0.3))
	c.draw_string(RUSSO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _box() -> StyleBoxFlat:
	if _sb == null:
		_sb = StyleBoxFlat.new()
		_sb.anti_aliasing = true
	return _sb


func _bar(c: Control, r_art: Rect2, frac: float, col: Color) -> void:
	## A rounded bar: the dark track, the fill from the left (at least a round end), a soft glow.
	var r := Rect2(r_art.position * S, r_art.size * S)
	var sb := _box()
	sb.draw_center = true
	sb.set_border_width_all(0)
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	sb.bg_color = BAR_BACK
	c.draw_style_box(sb, r)
	var fw := maxf(r.size.y, r.size.x * clampf(frac, 0.0, 1.0))
	sb.bg_color = Color(col, 0.35)
	c.draw_style_box(sb, Rect2(r.position - Vector2(1, 1), Vector2(fw + 2.0, r.size.y + 2.0)))
	sb.bg_color = col
	c.draw_style_box(sb, Rect2(r.position, Vector2(fw, r.size.y)))


func _chevron(c: Control, at: Vector2, s: float, col: Color) -> void:
	## The double chevron (upgrade): two V's, glow then the line.
	var p := at * S
	var k := s * S
	for pass_i in range(2):
		var w := k * 0.32 + (k * 0.15 if pass_i == 0 else 0.0)
		var cc := Color(col, 0.3) if pass_i == 0 else col
		for j in [0, 1]:
			var y := p.y + (float(j) - 0.5) * k * 0.75
			c.draw_polyline(PackedVector2Array([Vector2(p.x - k, y + k * 0.45), Vector2(p.x, y - k * 0.25), Vector2(p.x + k, y + k * 0.45)]),
					cc, w, true)


func _frame(c: Control, col: Color, w_art: float, stripes_art: float) -> void:
	## The glass frame: hazard stripes round the edge (Last Stand), then the rounded neon line with a soft glow.
	if stripes_art > 0.0:
		for poly in _stripe_polys(maxf(1.0, round(stripes_art * S))):
			c.draw_colored_polygon(poly, col)
	var w := maxf(1.0, round(w_art * S))
	var sb := _box()
	sb.draw_center = false
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(7)
	sb.set_border_width_all(int(w + 2.0))
	sb.border_color = Color(col, col.a * 0.3)
	c.draw_style_box(sb, Rect2(0, 0, W, H))
	sb.set_border_width_all(int(w))
	sb.border_color = col
	c.draw_style_box(sb, Rect2(0, 0, W, H))


static func _stripe_polys(band: float) -> Array:
	## Diagonal stripes (the mock's 14 on / 14 off art px, slanted one glass height) clipped to the band round the edge.
	if _stripes.has(band):
		return _stripes[band]
	var out := []
	var rects := [Rect2(0, 0, W, band), Rect2(0, H - band, W, band), Rect2(0, band, band, H - 2.0 * band), Rect2(W - band, band, band, H - 2.0 * band)]
	var x := -float(H)
	while x < W + H:
		var stripe := PackedVector2Array([Vector2(x, 0), Vector2(x + 7.0, 0), Vector2(x + 7.0 + H, H), Vector2(x + H, H)])
		for r in rects:
			var rp := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			for poly in Geometry2D.intersect_polygons(stripe, rp):
				if poly.size() >= 3:
					out.append(poly)
		x += 14.0
	_stripes[band] = out
	return out


func _draw_count(c: Control, text: String, ink: Color, pulse: float) -> void:
	if text == "":
		return
	var cells := _cells(text)
	if cells.is_empty():
		_draw_word(c, text, ink)
		return
	_row(c, cells, _fit_mid(cells, pulse), ink)


func _draw_face(c: Control, shake: Vector2) -> void:
	var ai: String = look.get("ai", "vex")
	var st: Array = STATES.get(look.get("state", "neutral"), STATES["neutral"])
	var t := age
	var anim: String = look.get("anim", "pop")
	var energy := float(look.get("energy", 1.0))
	var sc := Vector2.ONE
	var off := shake
	var rot := 0.0
	var pin := clampf(t / 0.14, 0.0, 1.0)              # pop in: squash to full with an overshoot
	var over := sin(pin * PI) * 0.12 * energy
	sc = Vector2(0.75 + 0.25 * pin + over, 0.75 + 0.25 * pin - over * 0.5)
	match anim:
		"hop":
			off.y -= absf(sin(t * 9.0)) * 7.0 * energy
		"shake":
			off.x += sin(t * 55.0) * 3.0 * energy
		"sag":
			off.y += minf(t * 10.0, 6.0)
			sc.y *= 0.96
		"bob":
			off.y += sin(t * 5.0) * 2.0 * energy
		"jitter":
			off += Vector2(sin(t * 41.0), cos(t * 37.0)) * 1.6 * energy
		"spin":
			rot = sin(t * 7.0) * 0.12
		"boot":                                          # CRT boot: a line that opens to the face
			sc = Vector2(minf(1.0, t / 0.18), clampf((t - 0.12) / 0.2, 0.04, 1.0))
	var mid := Vector2(W, H) * 0.5
	sc *= FACE_FIT
	var ext := Rect2()                                   # the drawn parts around the centre (art px -> viewport px, scaled)
	for part in st:
		var bx := box(ai + "/" + part)
		if bx.size != Vector2.ZERO:
			var r := Rect2(bx.position * S - ART_MID, bx.size * S)
			ext = r if ext.size == Vector2.ZERO else ext.merge(r)
	if ext.size != Vector2.ZERO:                         # the motion never carries the face out of the safe area
		var lo := SAFE_RECT.position - mid - ext.position * sc
		var hi := SAFE_RECT.end - mid - ext.end * sc
		off.x = clampf(off.x, lo.x, hi.x) if lo.x <= hi.x else (lo.x + hi.x) * 0.5
		off.y = clampf(off.y, lo.y, hi.y) if lo.y <= hi.y else (lo.y + hi.y) * 0.5
	c.draw_set_transform(mid + off, rot, sc)
	var tinted := look.has("tint")
	var tint: Color = look.get("tint", Color.WHITE)
	for part in st:
		var name: String = ai + "/" + part
		var tx := tex("white/" + name) if tinted else null
		var col := tint
		if tx == null:                                   # the painted original (no tint asked, or no white master)
			tx = tex(name)
			col = Color.WHITE
		if tx:
			var b := box(name)
			c.draw_texture_rect(tx, Rect2(b.position * S - ART_MID, b.size * S), false, col)
			if tinted and col != Color.WHITE:            # the white master x the ink reads dimmer than the digits (the 0.30.7 shot
				c.draw_texture_rect(tx, Rect2(b.position * S - ART_MID, b.size * S), false, Color(col.lerp(Color.WHITE, 0.3), 0.45))   # check): a second
				# pass a little whiter, as the banners do, so the tubes glow like the count
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_banner(c: Control, shake: Vector2) -> void:
	var name: String = "shared/banner_" + str(look.get("banner", "CAPTURED"))
	var tx := tex(name)
	if tx == null:
		return
	var t := age
	var col: Color = look.get("banner_col", Color.WHITE)
	var flash := 0.5 + 0.5 * cos(t * 14.0) if t < 0.4 else 1.0
	var mid := Vector2(W, H) * 0.5
	var b := box(name)
	var fit := minf(SAFE_RECT.size.x / maxf(b.size.x * S, 1.0), SAFE_RECT.size.y / maxf(b.size.y * S, 1.0))
	var k := fit * (1.0 - maxf(0.0, 0.18 - t) * 1.0)   # pops in from a little smaller (it landed from bigger until 0.30.5)
	var bmid := (b.position + b.size * 0.5) * S        # the banner's own centre on the glass centre
	c.draw_set_transform(mid + shake - (bmid - mid) * k, 0.0, Vector2(k, k))
	# the white master multiplied by the colour comes out darker than the tube faces (the r9 check): draw it twice, the second
	# pass additive-ish (brighter colour), so it glows like the faces.
	var bright := col.lerp(Color.WHITE, 0.25)
	c.draw_texture_rect(tx, Rect2(b.position * S - mid, b.size * S), false, Color(bright, flash))
	c.draw_texture_rect(tx, Rect2(b.position * S - mid, b.size * S), false, Color(bright, 0.45 * flash))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_word(c: Control, text: String, ink: Color) -> void:
	var lines := text.split("\n")
	var fs := int(H * (0.4 if lines.size() == 1 else 0.33))
	for l in lines:                                      # the widest line fits the glass
		var w := FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w + 8.0 > SAFE_RECT.size.x:                   # + the 4 px outline on each side
			fs = int(fs * (SAFE_RECT.size.x - 8.0) / w)
	var lh := fs * 1.0
	var y0 := (H - lh * lines.size()) * 0.5 + fs * 0.78
	for i in range(lines.size()):
		var w := FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2((W - w) * 0.5, y0 + i * lh)
		c.draw_string_outline(FONT, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
		c.draw_string(FONT, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _draw_symbol(c: Control, sym: String, col: Color, lift: float) -> void:
	var name := "shared/" + sym
	var tx := tex(name)
	if tx == null:
		return
	var b := box(name)
	var side := H * 0.30
	var k := side / maxf(b.size.x, b.size.y)
	var sz := b.size * k
	var y := SAFE_RECT.position.y + maxf(0.0, 3.0 - lift)  # the bob moves it inside the safe area (up from 3 px down)
	c.draw_texture_rect(tx, Rect2(Vector2(SAFE_RECT.end.x - sz.x, y), sz), false, col)
