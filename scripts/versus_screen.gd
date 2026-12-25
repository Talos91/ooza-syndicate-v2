class_name VersusScreen
extends CanvasLayer
## VERSUS (Alpha 21 UI pass, screen system 15): the card between DEPLOY (or a campaign mission's START) and the
## battle - your side left (YOU / SEAT A; you by your name), the rivals right (RIVAL / SEAT B; free-for-alls:
## every rival's faction, compact), VS between them, the map / mode / difficulty line, ENTER BATTLE. A tap
## anywhere, a key, or AUTO_SECONDS goes on. It sits over the freshly built match, which is held paused until then
## (hold_match / hold_mission), so the match's own set-up and clock are untouched - it only starts a moment later.
## Never shown for lessons, the dedicated host, headless runs or command-line match / screenshot runs (wanted());
## a RESTART / REMATCH relaunches straight into the match (main._ready -> _start_map), so it never slows repeated
## play; a campaign RETRY (the same mission again, relaunched) skips it too. Canvas units like the menu's shell
## pages (UiKit), >= 44 pt / 12.5 pt on phones.
## ONLINE (0.22.3, Daniele 2026-09-29: "every time you press DEPLOY you can see the map loading"): a room's round
## shows the card too (hold_online, from main._start_online), as a loading screen: it covers the map build and the
## warm-up and only goes once this client is loaded (Warmup gone, a few frames drawn), the round runs (Net.started:
## the host's loading barrier passed) and - a guest - the first snapshot is in; at least Rules.VERSUS_ONLINE_MIN s,
## at most Rules.VERSUS_ONLINE_MAX s (then the HUD's waiting text takes over). It never pauses or holds the match:
## the host's clock and the barrier are untouched (the fairness rules stay). A tap / key before that does nothing;
## the countdown line says what it waits for. Nothing runs once it has gone (it frees itself).

signal finished

const AUTO_SECONDS := 3.0
const SKIP_ARGS := ["--map=", "--demo", "--shots=", "--ff=", "--menu-", "--mission", "--tutorial=", "--scenario=",
		"--thumb=", "--focus="]
static var last_mission := ""                      # the mission the card was last offered for (its RETRY skips it)
static var _mission_ok := false                    # start_mission's verdict, used by the next _mission_start

var main: Node
var mobile := false
var content: Control
var mission_key := ""
var _t := 0.0
var _left := 0.0                                   # seconds before AUTO continues (the countdown line)
var _count: Label
var _bar_fill: ColorRect                           # STAGED LOAD (0.23.4): the thin loading bar under the line (main.load_progress)
var _bar_w := 0.0
var _gone := false
var _shot := ""
var online := false                                # ONLINE: a room's round (hold_online) - a loading screen, not a hold
var net: Node = null                               # ONLINE: the Net the card watches (the autoload; tests hand in theirs)
var _screens := []                                 # PREMATCH AI SCREENS: [TextureRect, faction, blink phase] - the AI blinks now and then
const HERO_K := 0.72                               # the ooze's share of its cell (feet on the cell's floor), the AI screen above it
const SCREEN_K := 0.25                             # the AI screen's size (of the cell)
const BLINK_EVERY := 4.2
const BLINK_FOR := 0.14
var _frames := 0                                   # ONLINE: frames drawn under the card (the warm-up needs a few)
var lobby := false                                 # 0.23.2: raised from the lobby on DEPLOY (hold_lobby), until the match scene's card replaces it
var _lobby_view: Node = null                       # (the stand-in `main` a lobby card reads; freed with the card)
static var _lobby_card: VersusScreen = null        # the lobby card raised (hold_lobby), until it goes


class LobbySim extends RefCounted:
	## What the card asks a Sim, answered from the lobby: the seats' factions and who stands with whom (only yourself).
	var factions := {}
	func allied(a: String, b: String) -> bool:
		return a != "" and a == b


class LobbyView extends Node:
	## What the card asks main, answered from the room before the match scene exists (0.23.2, Daniele: "the vs screen should
	## be the loading, so when you click deploy that's what players see until the map is ready").
	var mobile := false
	var HUMAN := "A"
	var SEAT_FACTIONS := {}
	var sim: LobbySim = LobbySim.new()
	var map := {}
	var mode := ""
	var ai_level := ""
	var director = null
	var online := true
	var my_name := ""
	var ai := {}
	var net: Node = null

	func seat_who(seat: String) -> Dictionary:
		var f := str(SEAT_FACTIONS.get(seat, ""))
		var out := {"name": "", "faction": str(UiKit.NAMES.get(f, f.to_upper())), "tag": "", "human": false, "you": seat == HUMAN}
		for id in net.roster:
			if net.seat_of(int(id)) == seat:
				out["human"] = true
				var nm: String = my_name if seat == HUMAN else str(net.name_of(int(id))).to_upper()
				out["name"] = nm if nm.length() <= Rules.HUD_NAME_MAX else nm.substr(0, Rules.HUD_NAME_MAX - 1) + "…"
				return out
		var level := str(ai.get(seat, net.ai_fill))
		out["tag"] = ("%s AI" % level.to_upper()) if level != "" else "AI"
		return out


# ------------------------------------------------------------------ when (main.gd's hooks)
static func wanted(m) -> bool:
	## The card only for a match picked in the menu, on a screen, by a player.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--versus-shot="):              # the screenshot helper asks for it
			return true
	var nt := _net_node()
	if (nt != null and bool(nt.dedicated)) or m.online or m.director != null or DisplayServer.get_name() == "headless":
		return false
	for a in OS.get_cmdline_user_args():
		for p in SKIP_ARGS:
			if a.begins_with(p):
				return false
	return true


static func hold_match(m) -> void:
	## After main.start_match's _start_map (the match built, running): pause it under the card; the card's end resumes it.
	if not wanted(m):
		return
	m.paused = true
	var v := VersusScreen.new()
	v.main = m
	v.finished.connect(func(): m.paused = false)
	m.add_child(v)


static func hold_online(m) -> bool:
	## main._start_online, after _start_map: the card over a room's round while it loads (never the room server's
	## match host, a lesson, a headless run). The match is not paused: Net's barrier and the host's clock run as before.
	var nt := _net_node()
	if (nt != null and bool(nt.dedicated)) or m.director != null or DisplayServer.get_name() == "headless":
		return false
	for a in OS.get_cmdline_user_args():
		for p in SKIP_ARGS:
			if a.begins_with(p):
				return false
	var v := VersusScreen.new()
	v.main = m
	v.online = true
	v.net = nt
	m.add_child(v)
	LaunchCard.drop(m.get_tree().root)                 # UI (0.23.1): the launch card hands over to this card
	return true


static func warm_art(factions: Array) -> void:
	## 0.23.3 (Daniele: "still freezes on deploy for like 3 sec, then the versus shows nicely"): the card's stage and creature
	## images decode the first time they're drawn - seconds on a phone, with the lobby frozen meanwhile. The lobby calls this
	## once it's on screen, so DEPLOY finds them in UiKit's texture cache.
	if VersusRoom.on():
		VersusRoom.warm(factions)
		return
	UiKit.tex(Armies43.DIR + "ARMIES-PLATE.jpg")      # 45B: the room plate behind both sides
	for f in factions:
		UiKit.tex(UiKit.hero_path(str(f)))
		UiKit.tex("res://assets/art/ui/hero_neon_%s.png" % str(f))
		UiKit.tex(UiKit.ai_screen_path(str(f)))
		UiKit.tex(UiKit.ai_screen_path(str(f), true))


static func _net_node() -> Node:
	## The Net autoload, looked up at run time: naming the global would make this script (and net.gd, which calls it) fail to
	## compile in a --script test, where autoloads don't exist.
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("Net") if ml != null and ml.root != null else null


static func hold_lobby(root: Node, info := {}) -> void:
	## 0.23.2: the VERSUS card from the moment DEPLOY is pressed (the owner) or the launch arrives (everyone) - on the window's
	## root, so it survives the room's scene reload; main._start_online's card replaces it (LaunchCard.drop) once the match
	## scene is up. `info`: the launch packet when there is one, else the lobby's own state (the seats known so far).
	var nt := _net_node()
	if nt == null or bool(nt.dedicated) or DisplayServer.get_name() == "headless":
		return
	if _lobby_card != null and is_instance_valid(_lobby_card) and not _lobby_card.is_queued_for_deletion():
		return                                         # already up since DEPLOY: the launch carries on under it
	LaunchCard.drop(root)
	var lv := LobbyView.new()
	var scene := root.get_tree().current_scene
	lv.mobile = bool(scene.get("mobile")) if scene != null and scene.get("mobile") != null else false
	lv.my_name = str(scene.call("_my_name")) if scene != null and scene.has_method("_my_name") else ""
	lv.HUMAN = nt.local_seat()
	lv.net = nt
	lv.mode = str(info.get("mode", nt.mode))
	var path := str(info.get("map", nt.map_path))
	lv.map = {"name": str(nt.map_data(path).get("name", path.get_file().get_basename()))}
	var players: Dictionary = info.get("players", {})
	if players.is_empty():
		for id in nt.roster:
			players[nt.seat_of(int(id))] = str(nt.roster[id]["faction"])
	lv.SEAT_FACTIONS = players.duplicate()
	lv.sim.factions = players.duplicate()
	lv.ai = (info.get("ai", {}) as Dictionary).duplicate()
	var v := VersusScreen.new()
	v.name = LaunchCard.NAME                           # (LaunchCard.drop removes it, whichever card is up)
	v.main = lv
	v._lobby_view = lv
	v.online = true
	v.lobby = true
	v.net = nt
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	_lobby_card = v
	root.add_child.call_deferred(v)                    # (deferred: the root may be busy; _lobby_card guards a second raise meanwhile)


func online_loaded() -> bool:
	## ONLINE: this client's world is built (main.started: STAGED LOAD builds it over several frames, 0.23.4) and its effects
	## warmed (Warmup freed itself; a few frames drawn).
	return _frames > Rules.WARMUP_FRAMES + 1 and main.get("started") == true and main.get_node_or_null("Warmup") == null


func online_ready() -> bool:
	## ONLINE: the battlefield may show - loaded here, the round running (the barrier passed), a guest's first snapshot in.
	if not online_loaded() or net == null or not bool(net.started):
		return false
	return bool(net.hosting) or int(net._rx_snaps) > 0


func online_done() -> bool:
	## ONLINE: the card may go - ready and on screen for VERSUS_ONLINE_MIN, or VERSUS_ONLINE_MAX passed (the HUD says why).
	if lobby:                                        # 0.23.2: the match scene's own card takes over; it never goes by itself
		return false
	return (online_ready() and _t >= Rules.VERSUS_ONLINE_MIN) or _t >= Rules.VERSUS_ONLINE_MAX


func online_wait_text() -> String:
	## ONLINE: the countdown line - what the card still waits for.
	if lobby:
		return "DEPLOYING  ·  LOADING THE BATTLEFIELD…"
	if not online_loaded():
		return "LOADING THE BATTLEFIELD…"
	if net == null or not bool(net.started):
		return "WAITING FOR EVERY PLAYER TO LOAD…"
	if not bool(net.hosting) and int(net._rx_snaps) == 0:
		return "WAITING FOR THE HOST'S FIRST FRAME…"
	return "ENTERING BATTLE…"


static func note_mission(key: String, from_menu: bool) -> void:
	## main.start_mission: the card for a mission started from the campaign page or a new one (NEXT MISSION), not for
	## a RETRY of the same mission.
	_mission_ok = from_menu or key != last_mission
	last_mission = key


static func hold_mission(m) -> bool:
	## main._mission_start (the briefing's START): true = the card is up and calls _mission_start again when it ends.
	if not _mission_ok or not wanted(m):
		return false
	_mission_ok = false
	m.paused = true                                   # (--mission-start comes here unpaused)
	var v := VersusScreen.new()
	v.main = m
	v.mission_key = str(m.mission.key) if m.mission != null else ""
	v.finished.connect(func(): m._mission_start())
	m.add_child(v)
	return true


# ------------------------------------------------------------------ the card
func _ready() -> void:
	layer = 6                                        # over the HUD (1) and the mission overlay (3)
	if lobby:
		layer = 120                                  # 0.23.2: over the lobby's menus too
	mobile = bool(main.mobile)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--versus-shot="):
			_shot = a.substr(14)
	_left = AUTO_SECONDS
	get_viewport().size_changed.connect(_build)
	_build()
	if _shot != "":
		_shoot()


func _exit_tree() -> void:
	if _lobby_view != null and is_instance_valid(_lobby_view):
		_lobby_view.queue_free()


func _pt_factor() -> float:
	## Menu._pt_factor's rule (UiKit reads it): raw unit -> pt at the live fit, 0.0 on desktop.
	if not mobile:
		return 0.0
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return 0.0
	return UiKit.K * minf(vp.x / 1280.0, vp.y / 720.0) * UiKit.pt_per_px(vp)


func _sides() -> Array:
	## [your side, the rivals]: seat letters, yours first.
	var you := str(main.HUMAN)
	var mine := [you]
	var them := []
	var seats: Array = main.sim.factions.keys()
	seats.sort()
	for s in seats:
		if str(s) == you:
			continue
		if main.sim.allied(str(s), you):
			mine.append(str(s))
		else:
			them.append(str(s))
	return [mine, them]


func _build() -> void:
	## Round 04 (old-screens, OLD-10 VERSUS / LOADING, Daniele LOCKED 2026-12-03): a 44 stage over the dimmed room plate -
	## two hero cards (yours left, the rival right; the department line in the faction colour, the name), the gold VS, the
	## map card (its shot, ring, name · mode), the gold ENTER BATTLE, the loading bar (PROGRESS44) and the line under it.
	## No goo pool under the heroes (Daniele 2026-12-03). A tap anywhere still goes on (offline).
	if _gone:
		return
	if is_instance_valid(content):
		content.queue_free()
	var vp := get_viewport().get_visible_rect().size
	var ins := UiKit.safe_insets(vp)                   # inside the notch / home-indicator bands
	content = Control.new()
	content.position = Vector2(ins.x, ins.y)
	content.size = vp - Vector2(ins.x + ins.z, ins.y + ins.w)
	content.mouse_filter = Control.MOUSE_FILTER_STOP     # a tap anywhere goes on (and nothing reaches the board)
	content.gui_input.connect(_on_input)
	add_child(content)
	var full := Rect2(-Vector2(ins.x, ins.y), vp)       # the art still fills the whole screen (bands too)
	var room := TextureRect.new()
	room.texture = UiKit.tex(Armies43.DIR + "ARMIES-PLATE.jpg")
	room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.position = full.position
	room.size = full.size
	room.modulate = Color(0.35, 0.35, 0.35)
	content.add_child(room)
	var shade := UiKit.rect(full.position, full.size, Color(0, 0, 0, 0.0))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP     # a tap in a band goes on too (never to the board)
	shade.gui_input.connect(_on_input)
	content.add_child(shade)
	if VersusRoom.on():                                # Astra's versus room (2026-12-26), off by default (--versus-room)
		room.queue_free()
		_build_room(full)
		return
	var st := Life44.overlay(content, content.size, self, 0.0)
	var W := st.W
	var you := str(main.HUMAN)
	var yf := str(main.SEAT_FACTIONS[you])
	var sides := _sides()
	var cards := [[sides[0][0] if not (sides[0] as Array).is_empty() else you, 60.0],
			[sides[1][0] if not (sides[1] as Array).is_empty() else "", W - 60.0 - 200.0]]
	for c in cards:
		var seat := str(c[0])
		if seat == "":
			continue
		var f := str(main.sim.factions.get(seat, main.SEAT_FACTIONS.get(seat, yf)))
		var cx: float = c[1]
		var k := st.key("KEY44", cx, 24, 200, 234, "", Callable())
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Life44.card(k, Life44.hero_tex(f), true, Vector2(0.5, 0.42))
		var t := _title_of(seat, f)
		Life44.t44(st, cx + 14.0, 24.0 + 178.0, 172, str(t[1]).to_upper(), 11.0, UiKit.accent(f))
		Life44.t44(st, cx + 14.0, 24.0 + 193.0, 172, ("YOU" if seat == you and str(t[0]) == "PLAYER" else str(t[0])).to_upper(), 16.0, Kit45.INK44, true)
		if (sides[0 if cx < W / 2.0 else 1] as Array).size() > 1:   # (a side of several seats: the others named under)
			var more := []
			for s2 in (sides[0 if cx < W / 2.0 else 1] as Array).slice(1):
				more.append(_compact_of(str(s2), str(main.sim.factions.get(s2, ""))))
			Life44.t44(st, cx + 14.0, 24.0 + 214.0, 172, " · ".join(more), 11.0, Kit45.MUTED44)
	var vs := Life44.t44(st, W / 2.0, 104.0, 200, "VS", 54.0, Color("f0c846"), true, 1, true)
	vs.pivot_offset = vs.size / 2.0
	var mx := W / 2.0 - 110.0
	var code := str(main.map.get("code", ""))
	var shot := UiKit.map_thumb(MapPool.thumb(code)) if code != "" else null
	var mk := st.key("KEY44", mx, 148, 220, 96, "", Callable())
	mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Life44.card(mk, shot, true)                       # the map card: its shot, shaded under the name, the ring
	Life44.t44(st, mx + 10.0, 148.0 + 78.0, 200, _info_line(), 12.0, Kit45.INK44, true)
	_foot(st, 262.0, 318.0, 330.0)
	if _t == 0.0:                                     # the entrance, once: VS lands, the sides slide in
		_land(vs)


func _foot(st: Kit45.Stage, by: float, ty: float, cy: float) -> void:
	## ENTER BATTLE at `by`, the loading bar at `ty`, the countdown / waiting line at `cy` (pt).
	var W := st.W
	var b := st.key("GOLD44", W / 2.0 - 100.0, by, 200, 44, "ENTER BATTLE", _go)
	Life44.gold(b)
	var track := st.piece("PROGRESS44", W / 2.0 - 200.0, ty, 400, 8)
	track.name = "LoadTrack"
	var fr := st.R(W / 2.0 - 198.0, ty + 2.0, 396, 4)
	_bar_fill = UiKit.rect(fr.position, Vector2(0.0, fr.size.y), UiKit.accent(_bar_faction()))
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(_bar_fill)
	_bar_w = fr.size.x
	track.visible = online and not lobby
	_bar_fill.visible = online and not lobby
	_count = Label.new()
	_count.add_theme_font_override("font", UiKit.BODY)
	_count.add_theme_font_size_override("font_size", int(maxf(13.0 * st.u, float(UiKit.px(self, 0.0)))))
	_count.add_theme_color_override("font_color", Kit45.MUTED44)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cr := st.R(0, cy, W, 20)
	_count.position = cr.position
	_count.size = cr.size
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(_count)
	_tick_text()


func _land(vs: Control, wait := 0.0) -> void:
	## VS lands: from 1.6 x and clear to its size.
	vs.scale = Vector2(1.6, 1.6)
	vs.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(vs, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	tw.tween_property(vs, "modulate:a", 1.0, 0.25).set_delay(wait)


func _seat_col(seat: String) -> Color:
	## A seat's colour. A room's lobby card comes before the match sets the colours: it asks the room.
	if lobby and net != null:
		var hue := str(net.room_colours().get(seat, ""))
		if Rules.HUES.has(hue):
			return Rules.HUES[hue]
	return Rules.seat_color(seat)


func _build_room(full: Rect2) -> void:
	## THE VERSUS ROOM: the picture fills the screen; over it a name plate on each platform's edge, VS in the gap under the
	## overlord's screen, the map under VS, ENTER BATTLE and the loading line at the foot. The same facts as the card above.
	var sides := _sides()
	var seats := ["" if (sides[0] as Array).is_empty() else str(sides[0][0]), "" if (sides[1] as Array).is_empty() else str(sides[1][0])]
	var fs := ["", ""]
	for i in range(2):
		if seats[i] != "":
			fs[i] = str(main.sim.factions.get(seats[i], main.SEAT_FACTIONS.get(seats[i], main.SEAT_FACTIONS[str(main.HUMAN)])))
	var room := VersusRoom.new()
	room.name = "VersusRoom"
	room.position = full.position
	content.add_child(room)
	room.fit(full.size)
	room.build(fs[0], fs[1], _seat_col(seats[0]), _seat_col(seats[1]), _t == 0.0)
	var st := Life44.overlay(content, content.size, self, 0.0)
	var pt := func(p: Vector2) -> Vector2: return (room.at(p) + full.position - st.o) / st.u   # a canvas point in the stage's pt
	var by := st.H - 75.0
	var W := st.W
	for i in range(2):
		if seats[i] == "":
			continue
		var t := _title_of(seats[i], fs[i])
		var top: Vector2 = pt.call(VersusRoom.PLATE[i])
		var more := []                                # (a side of several seats: the others named under)
		for s2 in (sides[i] as Array).slice(1):
			more.append(_compact_of(str(s2), str(main.sim.factions.get(s2, ""))))
		var ph := 42.0 if more.is_empty() else 58.0
		var px := clampf(top.x - 98.0, 8.0, W - 8.0 - 196.0)
		var py := minf(top.y, st.H - 8.0 - ph)
		var p := Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.055, 0.05, 0.88)
		sb.border_color = _seat_col(seats[i])
		sb.set_border_width_all(maxi(1, roundi(1.2 * st.u)))
		sb.set_corner_radius_all(roundi(6.0 * st.u))
		p.add_theme_stylebox_override("panel", sb)
		var r := st.R(px, py, 196, ph)
		p.position = r.position
		p.size = r.size
		st.add_child(p)
		var nm := ("YOU" if i == 0 and str(t[0]) == "PLAYER" else str(t[0])).to_upper()
		Life44.t44(st, px + 98.0, py + 13.0, 184, nm, 16.0, Kit45.INK44, true, 1, true)
		Life44.t44(st, px + 98.0, py + 30.0, 184, str(t[1]).to_upper(), 12.5, Kit45.MUTED44, false, 1, true)
		if not more.is_empty():
			Life44.t44(st, px + 98.0, py + 47.0, 184, " · ".join(more), 12.5, Kit45.MUTED44, false, 1, true)
	var gap: Vector2 = pt.call(Vector2(1440, 660))
	var vs := Life44.t44(st, W / 2.0, gap.y, 200, "VS", 60.0, Color("f0c846"), true, 1, true)
	vs.pivot_offset = vs.size / 2.0
	var line := _info_line().split("  ·  ", true, 1)   # the map's name, then the rest
	var ly := minf((pt.call(Vector2(1440, 800)) as Vector2).y, by - 48.0)
	Life44.t44(st, W / 2.0, ly, 150, line[0], 16.0, Kit45.INK44, true, 1, true)
	if line.size() > 1:
		var rest := str(line[1]).split("  ·  ")       # one fact a line: the gap between the platforms is narrow
		for j in range(rest.size()):
			Life44.t44(st, W / 2.0, ly + 19.0 + 16.0 * j, 150, rest[j], 12.5, Kit45.TEAL44 if j == 0 else Kit45.MUTED44, false, 1, true)
	var under := Panel.new()                         # the loading bar and line stay readable over the bright goo
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ub := StyleBoxFlat.new()
	ub.bg_color = Color(0.02, 0.025, 0.03, 0.82)
	ub.set_corner_radius_all(roundi(6.0 * st.u))
	under.add_theme_stylebox_override("panel", ub)
	var ur := st.R(W / 2.0 - 208.0, by + 45.0, 416, 29)
	under.position = ur.position
	under.size = ur.size
	st.add_child(under)
	_foot(st, by, by + 47.0, by + 55.0)
	if _t == 0.0:
		_land(vs, VersusRoom.LEAD)


func _wash(r: Rect2, across: bool) -> void:
	## A dark wash: `across` = a vertical seam band (dark in its middle), else a foot band (dark at its bottom).
	var g := Gradient.new()
	g.set_color(0, Color(UiKit.BASE, 0.0))
	if across:
		g.add_point(0.5, Color(UiKit.BASE, 0.62))
		g.set_color(g.get_point_count() - 1, Color(UiKit.BASE, 0.0))
	else:
		g.set_color(1, Color(UiKit.BASE, 0.88))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2.ZERO
	gt.fill_to = Vector2(1, 0) if across else Vector2(0, 1)
	var w := TextureRect.new()
	w.texture = gt
	w.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.position = r.position
	w.size = r.size
	content.add_child(w)


func _side(seats: Array, pos: Vector2, dims: Vector2, mine: bool) -> float:
	## One side: the kicker, then each seat's character (standing on the side's stage), emblem, name and seat (one
	## large; several smaller, side by side). Returns the floor line the side's front row stands on (0: no seats).
	if seats.is_empty():
		return 0.0
	var f0 := str(main.SEAT_FACTIONS[seats[0]])
	var kick := ("YOU / SEAT %s" % seats[0]) if mine else ("RIVAL / SEAT %s" % seats[0] if seats.size() == 1 else "RIVALS")
	var k := UiKit.label(self, kick, 13, UiKit.accent(f0) if (mine or seats.size() == 1) else UiKit.INK, true, 3)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.size = Vector2(dims.x, UiKit.line_h(self, 13, true))
	k.position = pos
	var kw := UiKit.text_w(self, kick, 13, true) + kick.length() * 3.0 + 28.0   # on a dark plate: the sky is bright
	content.add_child(UiKit.rect(Vector2(pos.x + (dims.x - kw) / 2.0, pos.y - 5.0), Vector2(kw, k.size.y + 10.0),
			Color(UiKit.BASE, 0.82)))
	content.add_child(k)
	var n := seats.size()
	var name_h := UiKit.line_h(self, 34 if n == 1 else 18, true) + UiKit.line_h(self, 12) + 8.0
	var gap := 12.0
	# one row, or two (3+ seats; 1v1 only since 2026-11-27) when that makes the characters bigger - the side's height is there
	var room := dims.y - k.size.y - 12.0
	var cols := n
	var hs := minf(room - name_h, (dims.x - gap * (n - 1)) / float(n))
	if n >= 3:
		var c2 := int(ceil(n / 2.0))
		var hs2 := minf((room - 2.0 * name_h - gap) / 2.0, (dims.x - gap * (c2 - 1)) / float(c2))
		if hs2 > hs:
			cols = c2
			hs = hs2
	var rows := int(ceil(n / float(cols)))
	var block_h := rows * (hs + name_h) + (rows - 1) * gap
	var y0 := pos.y + k.size.y + 12.0 + (room - block_h) / 2.0
	var from := -60.0 if mine else 60.0
	var floor_y := y0 + (rows - 1) * (hs + name_h + gap) + hs * 0.97   # the front (last) row's feet
	for i in range(n):
		var seat := str(seats[i])
		var f := str(main.SEAT_FACTIONS[seat])
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var r := i / cols
		var in_row := mini(cols, n - r * cols)              # a short last row is centred on its own
		var row_w := hs * in_row + gap * (in_row - 1)
		cell.position = Vector2(pos.x + (dims.x - row_w) / 2.0 + (i % cols) * (hs + gap), y0 + r * (hs + name_h + gap))
		cell.size = Vector2(hs, hs + name_h)
		content.add_child(cell)
		# PREMATCH (Daniele 2026-11-17: "both the unit and in smaller (should be like in a screen above them) the AI"): the
		# seat's ooze hero, its neon in the SEAT colour, and its faction AI on a small screen above it.
		var ss := hs * SCREEN_K
		var scr := TextureRect.new()
		scr.texture = UiKit.tex(UiKit.ai_screen_path(f))
		scr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		scr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scr.size = Vector2(ss, ss)
		scr.position = Vector2((hs - ss) / 2.0, -hs * 0.03)   # FIX 8: >= 4 pt over the ooze's head
		cell.add_child(scr)
		_screens.append([scr, f, float(i) * 1.3 + (0.0 if mine else 0.7)])
		var hero := UiKit.hero(self, f, Vector2.ZERO, Vector2(hs, hs) * HERO_K, false, Rules.seat_color(seat))
		content.remove_child(hero)                    # the cutout, into the cell (on the stage: no glow)
		hero.position = Vector2(hs * (1.0 - HERO_K) / 2.0, hs * (1.0 - HERO_K))
		cell.add_child(hero)
		var who := _title_of(seat, f)
		if n > 1:                                    # compact: one short line under the name
			who[1] = _compact_of(seat, f)
		var lw := hs + gap if n > 1 else maxf(hs, 160.0)
		if n == 1:                                    # iOS: the plate holds its line ("VEX · BIOENGINEERS" ran past it)
			lw = maxf(lw, UiKit.text_w(self, str(who[1]), 12, true) + str(who[1]).length() * 2.0 + 28.0)
		var fs := 34 if n == 1 else 18
		var nh := UiKit.line_h(self, fs, true)
		var es := nh * 0.9                            # the race emblem, left of the name
		var name_w := minf(UiKit.text_w(self, str(who[0]), fs, true), lw - es - 8.0)
		var plate := UiKit.rect(Vector2((hs - lw) / 2.0, hs + 2.0), Vector2(lw, nh + UiKit.line_h(self, 12) + 12.0),
				Color(UiKit.BASE, 0.8))                # the name reads on the bright platform
		cell.add_child(plate)
		var em := TextureRect.new()
		em.texture = UiKit.emblem(f, es)
		em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		em.mouse_filter = Control.MOUSE_FILTER_IGNORE
		em.size = Vector2(es, es)
		em.position = Vector2((hs - name_w - es - 8.0) / 2.0, hs + 4.0 + (nh - es) / 2.0)
		cell.add_child(em)
		var nm := UiKit.label(self, who[0], fs, UiKit.INK, true)
		nm.clip_text = true
		nm.size = Vector2(name_w + 4.0, nh)
		nm.position = Vector2(em.position.x + es + 8.0, hs + 4.0)
		cell.add_child(nm)
		var sub := UiKit.label(self, who[1], 12, UiKit.MUTED, true, 2)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.clip_text = true
		sub.size = Vector2(lw, UiKit.line_h(self, 12))
		sub.position = Vector2((hs - sub.size.x) / 2.0, nm.position.y + nm.size.y)
		cell.add_child(sub)
		var dot := UiKit.rect(Vector2((hs - 36.0) / 2.0, sub.position.y + sub.size.y + 4.0), Vector2(36, 3), Rules.seat_color(seat))
		cell.add_child(dot)                          # the seat's ownership colour (never the faction accent)
		if _t == 0.0:
			var end := cell.position
			cell.position.x += from
			cell.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(cell, "position", end, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.05 * i)
			tw.tween_property(cell, "modulate:a", 1.0, 0.3).set_delay(0.05 * i)
	return floor_y


func _title_of(seat: String, f: String) -> Array:
	## [name, caption] under a character. HUD pass (Daniele: "if the user is a human his name needs to be shown ...
	## instead of his faction only"): a human by the player's name over the faction; an AI by its faction over its
	## level ("MAW  ·  VETERAN AI"); a mission's rival by its name.
	var nm: String = UiKit.NAMES.get(f, f.to_upper())
	var sub: String = UiKit.SUBS.get(f, "")
	if mission_key != "" and seat != str(main.HUMAN):
		var r := Campaign.rival_of(Campaign.mission(mission_key))
		return [str(r.get("name", nm)), "%s  ·  %s" % [nm, sub]]
	var w: Dictionary = main.seat_who(seat) if main.has_method("seat_who") else {}
	if bool(w.get("human", false)):
		return [str(w["name"]) if str(w["name"]) != "" else "PLAYER", "%s  ·  %s" % [nm, sub]]
	if not w.is_empty():
		return [nm, "%s  ·  %s" % [sub, str(w["tag"])]]
	return [nm, "%s  ·  SEAT %s" % [sub, seat]]


func _compact_of(seat: String, f: String) -> String:
	## The one short line under a name when a side shows several seats: a human's faction (yours: YOU first), an
	## AI's level.
	var w: Dictionary = main.seat_who(seat) if main.has_method("seat_who") else {}
	if w.is_empty():
		return ("YOU  ·  SEAT %s" if seat == str(main.HUMAN) else "SEAT %s") % seat
	if bool(w["human"]):
		return ("YOU  ·  %s" if bool(w["you"]) else "%s") % str(UiKit.NAMES.get(f, f.to_upper()))
	return str(w["tag"])


func _info_line() -> String:
	var mp := str(main.map.get("name", "")).replace("*", "").to_upper()
	if mission_key != "":
		return "%s  ·  CAMPAIGN  ·  %s" % [mp, str(main.ai_level).to_upper()]
	if online and net != null:
		return "%s  ·  %s  ·  ROOM %s  ·  ROUND %d" % [mp, _mode_names().get(str(main.mode), str(main.mode)), str(net.room_code), int(net.match_round) + (1 if lobby else 0)]   # (a lobby card: the round about to start)
	return "%s  ·  %s  ·  %s" % [mp, _mode_names().get(str(main.mode), str(main.mode)), str(main.ai_level).to_upper()]


func _bar_faction() -> String:
	var f = main.get("SEAT_FACTIONS")
	return str((f as Dictionary).get(str(main.HUMAN), "vex")) if f is Dictionary else "vex"


func load_fraction() -> float:
	## STAGED LOAD: how far this client's world build has got (main.load_progress), 1 once loaded; -1 when unknown.
	if online_loaded():
		return 1.0
	var p = main.get("load_progress")
	return float(p) if p != null else -1.0


func _tick_text() -> void:
	if not is_instance_valid(_count):
		return
	if online:
		_count.text = online_wait_text()
		if is_instance_valid(_bar_fill):
			var f := load_fraction()
			_bar_fill.get_parent().get_node("LoadTrack").visible = f >= 0.0
			_bar_fill.visible = f >= 0.0
			_bar_fill.size.x = _bar_w * clampf(f, 0.0, 1.0)
		return
	_count.text = "TAP ANYWHERE  ·  STARTING IN %d" % maxi(1, int(ceil(_left)))


func _process(dt: float) -> void:
	if _gone:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for sc in _screens:                              # the AI screens blink (ai-clean EYES-CLOSED), each on its own beat
		if is_instance_valid(sc[0]):
			(sc[0] as TextureRect).texture = UiKit.tex(UiKit.ai_screen_path(sc[1], fposmod(now + sc[2], BLINK_EVERY) < BLINK_FOR))
	if online:                                       # a loading screen: goes by itself once loaded, running and MIN up
		_frames += 1
		_tick_text()
		if lobby:
			_t += dt
			if _t > Rules.VERSUS_LOBBY_MAX:              # 0.23.2 safety: a launch that never came (refused, dropped)
				queue_free()
			return
		if _shot != "":                              # (the screenshot helper: the line is live, the card stays)
			return
		_t += dt
		if online_done():
			_go()
		return
	if _shot != "":
		return
	_t += dt
	_left -= dt
	_tick_text()
	if _left <= 0.0:
		_go()


func _on_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		get_viewport().set_input_as_handled()          # (the content or the full-screen shade: either took it)
		_go()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		_go()


func _go() -> void:
	## On to the battle: once, the card fades, the match runs.
	if _gone or (online and not online_done()):      # ONLINE: a tap can't reveal a battlefield that isn't there yet
		return
	_gone = true
	finished.emit()
	var tw := create_tween()
	tw.tween_property(content, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


func _shoot() -> void:
	## --versus-shot=<png>: the card once its entrance has played, saved, then quit.
	for i in range(50):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot)
	print("screenshot ", _shot)
	get_tree().quit()


static func _mode_names() -> Dictionary:
	## Menu.MODE_NAMES looked up at RUN time (WP4, the test_net hang): net.gd -> LaunchCard -> VersusScreen -> menu.gd was a compile
	## dependency, and menu.gd names the Net autoload (170 times), which does not exist yet while net.gd itself compiles
	## ("Identifier not found: Net" at menu.gd:177; fixing that line alone moves the error to the next use). PROJECT.md
	## autoload rule: what net.gd reaches must not name Net, so this script no longer names Menu.
	return load("res://scripts/menu.gd").MODE_NAMES
