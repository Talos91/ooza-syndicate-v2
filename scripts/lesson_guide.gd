class_name LessonGuide
extends CanvasLayer
## THE TUTORIAL (Daniele 2027-01-02: one single session that covers all the basics). One guided match on Y-14 TWIN STARS, VEX against an
## EMBER that only does what the step needs: TAKE, GROW, SHOOT, DROP, 5:00, WIN - no list, no menu, no reload in between.
## main.gd asks it three things: tick() (how much match time passes), allows() (is this order part of the step) and can_inspect().
## A wrong tap never costs anything: the order is not taken, and the hand shows the move again 4 s after the last touch. Numbers and
## rules are the match's own; only the staging (garrisons, the rival's two waves) is set here.
## Goo stays the faction's colour; the hand's lights, the ring and the title are the player's (neon = player).

const MAP := "res://maps4/Y-14-twin-stars.json"
const PARTS := ["TAKE", "GROW", "SHOOT", "DROP", "5:00", "WIN"]
const HOME := 0
const GUN := 2                                       # takes the Gooket Launcher
const DOOR := 3                                      # the platform behind the relay
const RELAY := 4
const FAR := 5                                       # the 30 come from here
const LAST := 8                                      # the rival's home
const OUTER := [1, 7]                                # fall at 5:00
const HINT_FIRST := 0.5                              # s before the hand shows a new move
const HINT_AGAIN := 4.0                              # ... and after the last touch
const WAVE_GUN := 12.0                               # shown units of the wave the launcher shoots
const WAVE := 30.0                                   # ... and of the one that falls
const BASE := ["floaters", "rival_counts"]
# step -> [part, line, what the HUD shows besides BASE]
const STEPS := {
	"take1": [0, "Drag from your platform to the grey one.", []],
	"take2": [0, "Good. Now take the next grey one.", []],
	"grow": [1, "Double-tap your platform. It makes more.", ["upgrade"]],
	"growing": [1, "A bigger vat makes units faster.", ["upgrade"]],
	"gun": [2, "Tap this platform.", ["machinegoon"]],
	"gun_pick": [2, "Build the Gooket Launcher.", ["machinegoon"]],
	"building": [2, "It shoots the bridge next to it.", []],
	"wave": [2, "Here they come. Watch it shoot.", []],
	"walk": [3, "30 more. Let them onto the bridge.", ["relay"]],
	"drop": [3, "Double-tap the relay. They all fall.", ["relay"]],
	"fall": [3, "Gone. Every bridge can fall.", ["relay"]],
	"clock": [4, "Collection Day: the outside falls. Move in.", ["danger"]],
	"attack": [5, "Drag to the last one.", ["dock"]],
	"rush": [5, "Tap RUSH, then tap your line.", ["dock"]],
	"blitz": [5, "Tap BLITZ. All your lines run.", ["dock"]],
	"last": [5, "Take it and you win.", ["dock"]],
}
const ORDER := ["take1", "take2", "grow", "growing", "gun", "building", "wave", "walk", "drop", "fall", "clock", "attack", "rush", "blitz", "last"]

static var _tex := {}

var main
var sim: Sim
var step := ""
var step_t := 0.0                                    # real seconds in this step
var idle := 0.0                                      # ... since the last touch
var touched := false                                 # touched since the step began
var down := false
var art: Control
var skip: Button
var done := false
var _hud                                             # the Hud the reveal was given to (main rebuilds it on a size change)
var _shown := []
var _t0 := 0
var _part_t0 := 0
var _wave_id := -1
var _fell0 := 0.0
var _said := ""                                      # a short answer in the line's place ("Not yet ...")
var _said_t := 0.0
var _anim := 0.0
var _card := Rect2()


func setup(m) -> void:
	main = m
	sim = m.sim
	layer = 6                                          # over the HUD and the send ring, under the VERSUS card
	art = Control.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_art)
	add_child(art)
	skip = Button.new()
	skip.name = "SkipTutorial"
	skip.text = "SKIP"
	skip.focus_mode = Control.FOCUS_NONE
	skip.flat = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		skip.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		skip.add_theme_color_override(c, Color.TRANSPARENT)   # (the art draws the word)
	skip.add_theme_font_size_override("font_size", 1)
	skip.pressed.connect(_on_skip)
	add_child(skip)
	_t0 = Time.get_ticks_msec()
	for n in sim.nodes:                                # nobody grows but the player's own platforms
		if n["owner"] == "":
			n["regen_cap"] = 0.0
	_units(HOME, 30.0)
	_units(GUN, 15.0)
	_units(DOOR, 15.0)
	_go("take1")


# ------------------------------------------------------------------ what main asks
func allows(method: String, id: int, args := {}) -> bool:
	## Is this order part of the step? No: nothing happens, nothing is lost.
	match method:
		"send":
			var to := int(args.get("to", -1))
			if to == id:
				return true
			if to < 0 or to >= sim.nodes.size():
				return false
			if sim.nodes[to]["owner"] == "A":
				return not step in ["walk", "drop"] or (to != RELAY and id != RELAY)
			if step in ["take1", "take2"]:
				return to in [GUN, DOOR]
			if to == LAST and step in ["attack", "rush", "blitz", "last"]:
				return id != FAR                       # (next door there is no bridge to run over)
		"upgrade":
			return step == "grow"
		"build":
			return step in ["gun", "gun_pick"] and id == GUN and str(args.get("kind", "")) == "machinegoon"
		"switch":
			if step == "walk":
				_say("Not yet. Let them onto the bridge.")
			return step == "drop" and id == RELAY
		"cast":
			return (step == "rush" and id == 0) or (step == "blitz" and id == 2)
	return false


func can_inspect(id: int) -> bool:
	return (step == "grow" and sim.nodes[id]["structure"] == "vat") or (step in ["gun", "gun_pick"] and id == GUN)


func tick(dt: float) -> float:
	## Once a frame while the match runs: moves the lesson on and says how much match time this frame is worth.
	if done or sim.over:
		return dt
	_keep_hud()
	step_t += dt
	idle += dt
	_said_t = maxf(_said_t - dt, 0.0)
	_units_cap()
	var speed := 1.0
	match step:
		"take1", "take2":
			if _mine(GUN) and _mine(DOOR):
				_go("grow")
			elif (_mine(GUN) or _mine(DOOR)) and step == "take1":
				_go("take2")
			elif _free():
				var from := _source()
				if idle > HINT_AGAIN or from < 0:
					_fill(from if from >= 0 else HOME, Rules.shown(sim.nodes[_grey()]["units"]) + 8.0, dt)
		"grow":
			if str(sim.nodes[_grown()]["build_kind"]) != "":
				_go("growing")
			else:
				_fill(HOME, Rules.shown(sim.upgrade_cost(sim.nodes[HOME])) + 1.0, dt)
		"growing":
			speed = 2.0 if step_t > 1.5 else 1.0
			if _built() and step_t > 3.0:
				_go("gun")
		"gun", "gun_pick":
			var n: Dictionary = sim.nodes[GUN]
			if str(n["build_kind"]) != "" or str(n["structure"]) == "machinegoon":
				_go("building")
			else:
				_fill(GUN, Rules.shown(sim.build_cost(n, "machinegoon")) + 6.0, dt)
				var open: bool = main.hud.inspector_id == GUN
				if open != (step == "gun_pick"):
					_go("gun_pick" if open else "gun", true)
		"building":
			speed = 2.0 if step_t > 1.5 else 1.0
			_fill(GUN, 20.0, dt)                         # (whoever gets past it must not take it)
			if _built() and step_t > 3.0:
				_go("wave")
		"wave":
			if step_t > 1.0 and not _foes() and _wave_id >= 0:
				_go("walk")
			elif _wave_id < 0 and step_t > 0.6:
				_wave_id = _send_wave(OUTER[0], GUN, WAVE_GUN)
		"walk", "drop":
			speed = _walk_step()
		"fall":
			if step_t > 2.2 and _relay_back() and step_t > 3.2:
				_go("clock")
		"clock":
			if step_t > 1.6 and not sim.collapsed.get(OUTER[0], false):
				sim._drop_node(OUTER[0])
			elif step_t > 2.4 and not sim.collapsed.get(OUTER[1], false):
				sim._drop_node(OUTER[1])
			elif step_t > 5.5:
				_go("attack")
		"attack", "rush", "blitz", "last":
			speed = _attack_step(dt)
	return dt * speed


func _walk_step() -> float:
	## The 30 walk to the relay's bridge; on it the match slows down until the relay is fired.
	if _wave_id < 0:
		if step_t > 0.6 and _relay_back():
			_wave_id = _send_wave(FAR, DOOR, WAVE)
			_fell0 = float(sim.fall_losses.get("B", 0.0))
		return 1.0
	var h := _horde(_wave_id)
	var fell := Rules.shown(float(sim.fall_losses.get("B", 0.0)) - _fell0)
	if fell >= WAVE * 0.5:                              # (the few already across fight your garrison first)
		for x in _foe_lines():
			if float(x["units"]) < 2.0 * Rules.SCALE:      # one or two left behind the gap go home
				sim.hordes.erase(x)
		if not _foes():
			if not _mine(DOOR):
				sim._capture(sim.nodes[DOOR], "A", 15.0 * Rules.SCALE)
			_go("fall")
		return 1.0
	if h.is_empty() and not _foes():                    # they got across: the same wave comes again, nothing is lost
		if not _mine(DOOR):
			sim._capture(sim.nodes[DOOR], "A", 15.0 * Rules.SCALE)
		_wave_id = -1
		_go("walk", true)
		_say("They got across. Here they come again.")
		return 1.0
	if str(sim.nodes[RELAY]["relay_phase"]) != "":
		return 1.0
	var p := _on_bridge(h)
	if step == "walk":
		if p > 0.4:
			_go("drop")
		return 1.6 if p < 0.0 and step_t > 1.5 else 1.0
	return clampf((1.0 - p) * 0.5, 0.1, 0.25) if step_t < 12.0 else 1.0   # time to read it and tap; then they do get across


func _attack_step(_dt: float) -> float:
	var line := _attack_line()
	if step == "attack":
		if not line.is_empty() and not down:
			_go("rush")
		elif idle > HINT_AGAIN and line.is_empty():
			_fill(DOOR, 45.0, _dt)
		return 1.0
	if line.is_empty():                                 # the line is gone and the rival still stands: send another
		if step_t > 1.0 and not _mine(LAST):
			_go("attack")
		return 1.0
	if step == "rush" and sim.cooldown("A", "active") > 0.0:
		_go("blitz")
	if step == "blitz" and sim.charge("A") < 1.0:
		_go("last")
	if step == "last":
		return 1.0
	var left := (float(line["cum"][-1]) - float(line["s"])) / float(line["cum"][-1])   # time nearly stops before the line arrives
	return clampf((left - (0.45 if step == "rush" else 0.2)) * 2.0, 0.02, 0.6)


# ------------------------------------------------------------------ steps
func _go(to: String, same := false) -> void:
	var was := step
	step = to
	step_t = 0.0
	if not same:
		idle = 0.0
		touched = false
	_anim = 0.0
	if was == "" or STEPS[was][0] != STEPS[to][0]:
		if was != "":
			Telemetry.funnel("lesson_done", str(PARTS[STEPS[was][0]]).to_lower(), {"seconds": (Time.get_ticks_msec() - _part_t0) / 1000})
		_part_t0 = Time.get_ticks_msec()
		Telemetry.funnel("lesson_start", str(PARTS[STEPS[to][0]]).to_lower())
	if main.hud and not same and was != "":
		main.hud.close_inspector()
	match to:
		"wave":
			_wave_id = -1
			sim._capture(sim.nodes[OUTER[0]], "B", WAVE_GUN * Rules.SCALE)
		"walk":
			if not same:
				_wave_id = -1
				sim._capture(sim.nodes[RELAY], "A", 12.0 * Rules.SCALE)
			sim.nodes[RELAY]["relay_cd"] = 0.0
			if sim.nodes[FAR]["owner"] != "B":
				sim._capture(sim.nodes[FAR], "B", WAVE * Rules.SCALE)
		"attack":
			if sim.nodes[FAR]["owner"] != "A":
				sim._capture(sim.nodes[FAR], "A", 8.0 * Rules.SCALE)
			if was == "clock":
				_units(DOOR, 45.0)
				sim.skill_cd["A"] = {}
				sim.ult_charge["A"] = 1.0
	_keep_hud()


func _on_skip() -> void:
	if done:
		return
	done = true
	Lessons.mark("skipped")
	Telemetry.funnel("lesson_done", "skip", {"seconds": (Time.get_ticks_msec() - _t0) / 1000, "result": "skipped"})
	main.to_menu()


func finish(winner: String) -> void:
	## The match is over (main._on_finished).
	if done:
		return
	done = true
	visible = false
	if winner == "A":
		Lessons.mark("completed")
		Telemetry.funnel("lesson_done", "win", {"seconds": (Time.get_ticks_msec() - _t0) / 1000, "result": "completed"})


# ------------------------------------------------------------------ the board
func _units(id: int, shown: float) -> void:
	sim.nodes[id]["units"] = shown * Rules.SCALE


func _fill(id: int, shown: float, dt: float) -> void:
	## Never stuck for want of units: the platform tops up to what the move costs, 6 a second.
	if sim.nodes[id]["units"] < shown * Rules.SCALE:
		sim.nodes[id]["units"] = minf(shown * Rules.SCALE, float(sim.nodes[id]["units"]) + 6.0 * Rules.SCALE * dt)


func _units_cap() -> void:
	sim.nodes[LAST]["units"] = minf(float(sim.nodes[LAST]["units"]), 12.0 * Rules.SCALE)   # the last platform stays takeable
	if step != "walk" and step != "drop" and sim.nodes[FAR]["owner"] == "B":
		sim.nodes[FAR]["units"] = minf(float(sim.nodes[FAR]["units"]), WAVE * Rules.SCALE)


func _mine(id: int) -> bool:
	return sim.nodes[id]["owner"] == "A"


func _grey() -> int:
	return GUN if not _mine(GUN) else DOOR


func _source() -> int:
	## The platform the hand drags from: the fullest of yours that beats the grey one, else none.
	var best := -1
	for id in [HOME, GUN, DOOR]:
		if _mine(id) and sim.nodes[id]["units"] > float(sim.nodes[_grey()]["units"]) * 1.15 and (best < 0 or sim.nodes[id]["units"] > sim.nodes[best]["units"]):
			best = id
	return best


func _grown() -> int:
	## The platform under construction (the player may grow another of theirs), else home.
	for n in sim.nodes:
		if n["owner"] == "A" and str(n["build_kind"]) != "":
			return int(n["id"])
	return HOME


func _built() -> bool:
	return sim.nodes.all(func(n): return n["owner"] != "A" or str(n["build_kind"]) == "")


func _free() -> bool:
	## None of your units on the way: the next move is yours.
	return not sim.hordes.any(func(h): return h["owner"] == "A")


func _foe_lines() -> Array:
	return sim.hordes.filter(func(h): return h["owner"] == "B")


func _foes() -> bool:
	return not _foe_lines().is_empty()


func _horde(id: int) -> Dictionary:
	for h in sim.hordes:
		if int(h["id"]) == id:
			return h
	return {}


func _attack_line() -> Dictionary:
	for h in sim.hordes:
		if h["owner"] == "A" and int((h["route"] as Array)[-1]) == LAST:
			return h
	return {}


func _send_wave(from: int, to: int, shown: float) -> int:
	_units(from, shown)
	var h := sim.send(from, to, 1.0)
	return -1 if h.is_empty() else int(h["id"])


func _on_bridge(h: Dictionary) -> float:
	## How far the line's head is over the relay's bridge to DOOR, 0..1 (-1: not there yet).
	for sp in h.get("spans", []):
		var e: Dictionary = sim.edges[sp["edge"]]
		if e["a"] in [RELAY, DOOR] and e["b"] in [RELAY, DOOR]:
			return -1.0 if h["s"] < sp["s0"] else (float(h["s"]) - float(sp["s0"])) / maxf(float(sp["s1"]) - float(sp["s0"]), 0.01)
	return -1.0


func _relay_back() -> bool:
	## The relay's bridges lie between DOOR and FAR again; if not, it turns back by itself (a switch stays where it went).
	var n: Dictionary = sim.nodes[RELAY]
	if str(n["relay_phase"]) != "":
		return false
	if sim.find_route(DOOR, FAR) == [DOOR, RELAY, FAR]:
		return true
	n["relay_cd"] = 0.0
	sim.fire_relay(RELAY)
	return false


func _say(t: String) -> void:
	_said = t
	_said_t = 2.5


# ------------------------------------------------------------------ the screen
func _keep_hud() -> void:
	## Only what the step needs is on screen; the score bar and its portraits make room for the card. main may have built a new Hud.
	var hud = main.hud
	if hud == null:
		return
	var keys: Array = BASE + STEPS[step][2]
	if hud != _hud or keys != _shown:
		_hud = hud
		_shown = keys
		hud.reveal(keys)
	if hud.nav12:
		hud.nav12.visible = false
	if hud.dock and hud.dock.slots.size() == 3:
		hud.dock.slots[0].visible = true
		hud.dock.slots[1].visible = false
		hud.dock.slots[2].visible = STEPS[step][0] == 5 and not step in ["attack", "rush"]
	hud.extra_ui_rects = [_card, skip.get_global_rect()]


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		down = event.is_pressed()
		idle = 0.0
		touched = true


func _process(dt: float) -> void:
	visible = not done and main.started and not main.paused and not sim.over
	if not visible:
		return
	_anim += dt
	_layout()
	art.queue_redraw()


func _layout() -> void:
	var vp: Vector2 = art.get_viewport_rect().size
	var u := Hud12.px(vp) / 3.0
	var ins := UiKit.safe_insets(vp)
	skip.position = Vector2(ins.x + 24.0 * u, ins.y + 22.0 * u)
	skip.size = Vector2(250.0, 138.0) * u
	var right := vp.x - ins.z
	for b in [main.hud.pause_button, main.hud.music_button]:
		if b and b.visible:
			right = minf(right, (b as Control).get_global_rect().position.x)
	var l := skip.position.x + skip.size.x + 20.0 * u
	var r := right - 20.0 * u
	var w := minf(1400.0 * u, r - l)
	_card = Rect2(clampf((vp.x - w) / 2.0, l, r - w), ins.y + 6.0 * u, w, 168.0 * u)


func hint() -> Dictionary:
	## The move the hand shows now: {"drag": [from, to]} | {"tap": screen point, "n": taps}, or {} (nothing to do, or a finger is down).
	if down or main.drag_from >= 0 or idle < (HINT_AGAIN if touched else HINT_FIRST):
		return {}
	match step:
		"take1", "take2":
			var from := _source()
			if from >= 0 and _free():
				return {"drag": [_scr(from), _scr(_grey())], "room": _room(_grey())}
		"grow":
			if sim.nodes[HOME]["units"] >= sim.upgrade_cost(sim.nodes[HOME]):
				return {"tap": _scr(HOME), "n": 2, "room": _room(HOME)}
		"gun":
			return {"tap": _scr(GUN), "n": 1, "room": _room(GUN)}
		"drop":
			if str(sim.nodes[RELAY]["relay_phase"]) == "":
				return {"tap": _scr(RELAY), "n": 2, "room": _room(RELAY)}
		"attack":
			if _free():
				return {"drag": [_scr(DOOR), _scr(LAST)], "room": _room(LAST)}
	return {}


func quick_hint() -> Dictionary:
	## Two-tap moves: the second place shows at once (the first tap was right).
	if down:
		return {}
	match step:
		"gun_pick":
			var r: Rect2 = main.hud.action_rect("MACHINEGOON")
			if r.has_area():
				return {"tap": r.get_center(), "n": 1, "room": main.hud.action_buttons["MACHINEGOON"].bbox_global().size / 2.0}
		"rush":
			if main.hud.dock.armed == 0:
				var h := _attack_line()
				if not h.is_empty():
					return {"tap": main.cam.unproject_position(Sim.sample(h, maxf(float(h["s"]) - 3.0, 0.5))[0]), "n": 1}
			elif step_t > HINT_FIRST and (not touched or idle > 1.5):
				return {"tap": main.hud.dock_slot_rect(0).get_center(), "n": 1, "room": main.hud.dock_slot_rect(0).size / 2.0}
		"blitz":
			if step_t > HINT_FIRST:
				return {"tap": main.hud.dock_slot_rect(2).get_center(), "n": 1, "room": main.hud.dock_slot_rect(2).size / 2.0}
	return {}


func marks() -> Array:
	match step:
		"take1", "take2":
			return [_grey()]
		"grow":
			return [HOME]
		"gun":
			return [GUN]
		"drop":
			return [RELAY] if str(sim.nodes[RELAY]["relay_phase"]) == "" else []
		"clock":
			return OUTER.filter(func(i): return not sim.collapsed.get(i, false))
		"attack", "last":
			return [LAST]
	return []


func _scr(id: int) -> Vector2:
	return main.cam.unproject_position(sim.nodes[id]["pos"])


const HAND_TIP := Vector2(0.1706, 0.1365)              # the claw tip in the hand's pictures: the point that touches the target
const HAND_H := 300.0                                  # the hand's picture, its height in parts of a 1125 px high phone screen (the one size)


const LIFT := Vector2(3.9, 26.0)                       # a tap: the pointing hand waits this far off the target, in u

var shown := {}                                        # the hand as last drawn (tests/test_lessons.gd measures what it hides)
var _way := {}                                         # _place's choice
var _solid := {}                                       # pose -> the hand's solid points, from its claw tip


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://assets/ui/tutorial/%s.png" % n)
	return _tex[n]


func _draw_art() -> void:
	var vp := art.size
	var u := Hud12.px(vp) / 3.0
	var k := u * 3.0
	var me: Color = Rules.seat_color("A")
	HudI5.smooth(art)
	var beat := 0.5 if Juice.reduced() else 0.5 + 0.5 * sin(_anim * 4.0)
	for id in marks():                                  # the ring round the platform the step is about
		var c: Vector3 = sim.nodes[id]["pos"]
		var pts := PackedVector2Array()
		for i in range(65):
			pts.append(main.cam.unproject_position(c + Vector3(cos(TAU * i / 64.0), 0, sin(TAU * i / 64.0)) * (Rules.R + 0.5)))
		art.draw_polyline(pts, Color(HudP1.INK, 0.2 + 0.25 * beat), 13.0 * u, true)
		art.draw_polyline(pts, HudP1.INK, 5.0 * u, true)
	var h := quick_hint()
	if h.is_empty():
		h = hint()
	if not h.is_empty():
		_draw_hint(h, u, vp, me)
	_draw_card(u, k, me)
	HudI5.piece(art, "key-oval", Rect2(skip.position, skip.size), u, Color(0.75, 0.75, 0.75) if skip.is_pressed() else Color.WHITE)
	HudP1.text(art, "SKIP", skip.position + skip.size / 2.0, HudP1.fpx(15.0, k), HudP1.INK, HudP1.RUSSO, 0)


func _draw_card(u: float, k: float, me: Color) -> void:
	var part: int = STEPS[step][0]
	var title: String = PARTS[part]
	var line: String = _said if _said_t > 0.0 else str(STEPS[step][1])
	var r := _card
	HudI5.piece(art, "hint-bar", r, u * 1.25)
	var room := r.size.x - 96.0 * u
	var fs := HudP1.fpx(20.0, k)
	var gap := 36.0 * u
	var nw := HudP1.RUSSO.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var rw := HudP1.RAJ.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if nw + gap + rw <= room:
		var x := r.get_center().x - (nw + gap + rw) / 2.0
		var y := r.get_center().y - 18.0 * u
		HudP1.text(art, title, Vector2(x, y), fs, me, HudP1.RUSSO, -1)
		HudP1.text(art, line, Vector2(x + nw + gap, y), fs, HudP1.INK, HudP1.RAJ, -1)
		_dots(Vector2(r.get_center().x, r.end.y - 36.0 * u), part, u, me)
	else:                                               # a narrow screen: the name with the dots, the line under it
		var fs2 := HudP1.fit(line, 19.0, k, room, HudP1.RAJ)
		var w := nw + gap + (PARTS.size() - 1) * 40.0 * u
		var x := r.get_center().x - w / 2.0
		HudP1.text(art, title, Vector2(x, r.position.y + 54.0 * u), fs, me, HudP1.RUSSO, -1)
		_dots(Vector2(x + nw + gap + (PARTS.size() - 1) * 20.0 * u, r.position.y + 54.0 * u), part, u, me)
		HudP1.text(art, line, Vector2(r.get_center().x, r.position.y + 114.0 * u), fs2, HudP1.INK, HudP1.RAJ, 0)


func _dots(c: Vector2, part: int, u: float, me: Color) -> void:
	for i in range(PARTS.size()):
		art.draw_circle(c + Vector2((i - (PARTS.size() - 1) / 2.0) * 40.0 * u, 0), 8.0 * u, me if i <= part else Color(HudP1.INK, 0.28), true, -1.0, true)


func _draw_hint(h: Dictionary, u: float, vp: Vector2, me: Color) -> void:
	var still := Juice.reduced()
	if h.has("drag"):
		var way := _place("drag", h["drag"], h["room"], u, vp)
		var a: Vector2 = h["drag"][0] + way["by"]
		var b: Vector2 = h["drag"][1] + way["by"]
		var t := fmod(_anim, 2.2)
		var p := 1.0 if still else smoothstep(0.35, 1.35, t)
		var fade := 1.0 if still else minf(minf(t / 0.2, (2.2 - t) / 0.3), 1.0)
		var tip := a.lerp(b, p)
		art.draw_line(a, tip, Color(0.03, 0.04, 0.05, 0.55 * fade), 20.0 * u, true)
		art.draw_line(a, tip, Color(me, fade), 9.0 * u, true)
		art.draw_circle(a, 16.0 * u, Color(me, fade), true, -1.0, true)
		_hand("drag", tip, u, way, me, fade)
		return
	var way := _place("point", [h["tap"]], h.get("room", Vector2.ZERO), u, vp)
	var at: Vector2 = h["tap"] + way["by"]
	var n: int = h["n"]
	var cyc := 1.5
	var t := 0.3 if still else fmod(_anim, cyc)
	var push := 0.0
	for i in range(n):                                  # a tap: the finger goes down, a ring runs out
		var q := t - 0.3 - 0.28 * i
		if q > -0.12 and q < 0.12:
			push = 1.0 - absf(q) / 0.12
		if q >= 0.0 and q < 0.55:
			art.draw_arc(at, (30.0 + 110.0 * q) * u, 0, TAU, 56, Color(HudP1.INK, 1.0 - q / 0.55), 8.0 * u, true)
	_hand("press" if push > 0.4 else "point", at + LIFT * u * (1.0 - push), u, way, me, 1.0)


func _hand(pose: String, tip: Vector2, u: float, way: Dictionary, me: Color, a: float) -> void:
	## The Overseer's hand (point / press / drag), its claw tip at `tip`, its glow and lights in the player's colour.
	var sz := Vector2(HAND_H * 0.8, HAND_H) * u
	var xf := _hand_xf(tip, way)
	shown = {"pose": pose, "xf": xf, "size": sz, "frame": Engine.get_process_frames()}
	art.draw_set_transform_matrix(xf)
	var r := Rect2(-sz * HAND_TIP, sz)
	art.draw_texture_rect(tex("%s-1-glow" % pose), r, false, Color(me, a))
	art.draw_texture_rect(tex("%s-2-hand" % pose), r, false, Color(1, 1, 1, a))
	art.draw_texture_rect(tex("%s-3-lights" % pose), r, false, Color(me, a))
	art.draw_set_transform(Vector2.ZERO)


static func _hand_xf(tip: Vector2, way: Dictionary) -> Transform2D:
	var f := -1.0 if way["flip"] else 1.0
	return Transform2D(float(way["turn"]) * f, Vector2(f, 1.0), 0.0, tip)


func _room(id: int) -> Vector2:
	## Half the platform's size on the screen: how far beside its middle a tap is still on it.
	var c := _scr(id)
	var p: Vector3 = sim.nodes[id]["pos"]
	return Vector2(absf(main.cam.unproject_position(p + Vector3(7.0, 0, 0)).x - c.x), absf(main.cam.unproject_position(p + Vector3(0, 0, 7.0)).y - c.y))


func _keep_clear() -> Array:
	## What the hand must not hide: every number on the board, the keys' names, the card and its keys.
	var out: Array = [_card, skip.get_global_rect()]
	for n in sim.nodes:
		out.append(main.vat_count.screen_rect(n["id"], main.cam) if main.vat_count else Rect2())
	var g: Rect2 = main.hud.action_rect("MACHINEGOON") if step == "gun_pick" else Rect2()
	for r in [g] + ([main.hud.dock_slot_rect(0), main.hud.dock_slot_rect(2)] if step in ["rush", "blitz"] else []):
		out.append((r as Rect2).grow(-minf(r.size.x, r.size.y) * 0.1))
	if HudI5.on():                                       # (the name plate is wider than the key's own square)
		if g.has_area():
			out += HudI5.words_on(main.hud.action_buttons["MACHINEGOON"], false)
		if step in ["rush", "blitz"]:
			out += HudI5.words_on(main.hud.dock.slots[0], true) + HudI5.words_on(main.hud.dock.slots[2], true)
	return out.filter(func(r): return (r as Rect2).has_area())


func _place(pose: String, at: Array, room: Vector2, u: float, vp: Vector2) -> Dictionary:
	## Where on the target the claw touches and how the hand lies, so that it hides the least: {"by", "flip", "turn"}. Chosen once for
	## each target (it must not hop about), again when the picture moved.
	var key := "%s %s %s %s" % [step, pose, (at[0] / (6.0 * u)).round(), (at[-1] / (6.0 * u)).round()]
	if _way.get("key", "") == key:
		return _way
	var stands := []                                    # [pose, tip] the hand takes here: both of a tap, five along a drag
	if pose == "drag":
		for i in range(5):
			stands.append(["drag", (at[0] as Vector2).lerp(at[-1], i / 4.0)])
	else:
		stands = [["point", at[0] + LIFT * u], ["press", at[0]]]
	for s in stands:                                    # each hand's own shape: a grid of its solid points
		if _solid.has(s[0]):
			continue
		var img: Image = tex("%s-2-hand" % s[0]).get_image()
		var pts := PackedVector2Array()
		for y in range(2, 40):
			for x in range(0, 32):
				if img.get_pixel(int((x + 0.5) / 32.0 * img.get_width()), int((y + 0.5) / 40.0 * img.get_height())).a > 0.5:
					pts.append(Vector2((x + 0.5) / 32.0, (y + 0.5) / 40.0) - HAND_TIP)
		_solid[s[0]] = pts
	var clear := _keep_clear()
	var screen := Rect2(Vector2.ZERO, vp)
	var sz := Vector2(HAND_H * 0.8, HAND_H) * u
	var best := {}
	var low := INF
	for off in ([Vector2.ZERO] if room == Vector2.ZERO else [Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0, 0.6), Vector2(0.4, -0.4), Vector2(-0.4, -0.4), Vector2(0.62, 0), Vector2(-0.62, 0), Vector2(0.62, -0.5), Vector2(-0.62, -0.5), Vector2(0, -0.6), Vector2.ZERO]):
		for flip in [false, true]:
			for turn in [0.0, 0.5, -0.5, -1.3]:
				var w := {"by": off * room, "flip": flip, "turn": turn}
				var bad := (0.5 if flip else 0.0) + absf(turn) * 2.0 + (off as Vector2).length()
				for st in stands:
					var tip: Vector2 = st[1] + w["by"]
					var xf := _hand_xf(tip, w)
					var near := clear.filter(func(r): return (r as Rect2).grow(sz.y).has_point(tip))
					for q in _solid[st[0]]:
						var s: Vector2 = xf * (q * sz)
						if not screen.has_point(s):
							bad += 1.0
						for r in near:
							if (r as Rect2).has_point(s):
								bad += 3.0
				if bad < low:
					low = bad
					best = w
	best["key"] = key
	_way = best
	return _way
