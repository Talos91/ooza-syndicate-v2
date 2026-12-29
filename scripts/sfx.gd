class_name Sfx
extends Node
## SOUND (the sound pass, Daniele 2026-12-28): the goo reacts to what happens to YOU, about 12-16 sounds a minute, soft over the music.
## Files: assets/audio/sfx/ooze/ (tools/sound/game_set.py; CREDITS.txt); every number: Rules' SOUND block.
## main.gd calls Sfx.attach(self) once at the top of _ready, right after PerfProfile.apply (one marked line); the
## room server and headless runs build nothing. The node plays the LOCAL VIEW's match (hear()):
## - the view's one-off events: main's sim.fx_events loop hands each one to Sfx.on_fx (a second marked line). Online
##   guests get the host's fx events through Net into that same list, so they hear the same match;
## - what fx_events does not carry (a platform taken or lost, an attack arriving at your platform, your Gooket firing, a skill ready, the end) from the
##   board itself, each frame. A guest's board is the host's snapshots, so this works online too.
## You hear: an attack on your platform, a platform lost / taken, your skill used / ready, your platform about to leave / leaving, a relay
## moving, (Very) Last Stand, your own Gooket / laser now and then, your vat turning into a Gooket and back, the end. Everything else is silent.
## Of sounds that clash the higher rank plays and the other is dropped (_decide). The goo speaks on some of them, at most every
## Rules.SOUND_SAY_GAP s, its takes in turn. The music is never turned down. No positional audio.
## Menus: every key sounds in ONE place, Sfx.press(key), called by UiKit.acknowledge (all menu keys answer their tap there), so no key can
## sound twice. Which sound: what the page said with Sfx.mark(key, kind), else its word (kind_of). play_ui(kind) = the sound itself.
## SETTINGS > DISPLAY > AUDIO (and PAUSE > SETTINGS): SOUND ON / OFF (Daniele 2026-09-28: "don't forget a sound
## on/off in the options"; OFF = silent, menus and matches alike) and VOLUME (Rules.SOUND_VOLUME_STEPS, %), saved in
## user://settings.cfg [audio] and applied to the Sfx bus at once (MUSIC / MUSIC VOLUME drive the Music bus the same way,
## music.gd, so the two are independent; Master stays 0 dB; Web's sample playback mirrors every bus's volume and mute).
## Web: browsers start audio on the first tap - Godot's web audio resumes its
## context on the first input event, so nothing plays before it and nothing needs unlocking here.
## Web (0.23.4): effects play as STREAMS (mixed in wasm, out through the AudioWorklet), never as WebAudio samples - the
## sample chain was silent on Android Chrome (its output 15x over full scale); PCM .wav, loaded when the match node is made.
## Debug: --sfx-log (after `--`) prints every sound played.

const ROOT := "res://assets/audio/sfx/ooze/"
const UI_FILES := {"tap": "ui_tap", "page": "ui_page", "select": "ui_select", "confirm": "ui_confirm", "play": "ui_play", "back": "ui_back",
		"error": "ui_error", "test": "capture"}   # "test": AUDIO DIAG's TEST SOUND
const RELAY_SOUND := {"rotation": "rotor", "switch": "hexagon"}   # every other relay: "bridge"

static var path := "user://settings.cfg"   # tests point this elsewhere
static var _volume := -1                  # VOLUME, % (-1 until read)
static var _on := true                    # SOUND ON / OFF
static var _streams := {}                 # file name -> AudioStream, loaded once per run
static var _live: Sfx = null
static var _ui_voices: Array = []         # AudioStreamPlayers under the tree root (they survive a scene reload)
static var _ui_last := 0
static var played := {}                   # event -> plays this run (debug / tests/sound_check.gd)

var main: Node
var sim: Sim = null
var log_on := "--sfx-log" in OS.get_cmdline_user_args()
var voices: Array[AudioStreamPlayer] = []
var voice_event: Array = []               # per voice the event it plays
var envelopes: Array = []                 # per voice its fade-out Tween (null when none runs)
var pending: Array = []                   # this frame's fx events (main's loop, before it clears the list)
var log_played: Array = []                # the last sounds [msec, event, rank, voice]
var last_play := {}                       # event -> msec
var last_say := -100000                   # msec of the last voice
var take := {}                            # event -> its next take
var wants: Array = []                     # this frame's candidates [event, rank]
var owners := {}                          # node id -> owner last frame
var pouring := {}                         # rival line id -> pouring into my platform last frame
var attacked := {}                        # my node id -> match time of its last attack
var rockets := {}                         # rocket ids seen
var ready_slots := {}                     # skill slot -> was ready last frame
var ended := false                        # my end was played (knocked out, or the match over)
var was_over := false
var human := "A"                          # the viewer's seat (main.HUMAN, read each frame)


# ------------------------------------------------------------------ the settings (user://settings.cfg [audio])
static func _load() -> void:
	if _volume >= 0:
		return
	_volume = Rules.SOUND_VOLUME_DEFAULT
	_on = Rules.SOUND_ON_DEFAULT
	var cf := ConfigFile.new()
	if cf.load(path) == OK:
		_volume = clampi(int(cf.get_value("audio", "volume", _volume)), 1, 100)
		# 0.23.5: a new key again, so SOUND starts OFF on every device (Rules.SOUND_ON_DEFAULT; Daniele: default muted even now
		# that it works) - SETTINGS / MUTE turn it on and that choice is saved.
		# 2026-12-28: ON for who never chose. A saved OFF stays; who only knows the speaker key switched the music off with it: silent stays silent.
		_chosen = cf.has_section_key("audio", "on_v3")
		_on = bool(cf.get_value("audio", "on_v3", Rules.SOUND_ON_DEFAULT and bool(cf.get_value("audio", "music_on_v3", true))))


static func _save() -> void:
	var cf := ConfigFile.new()
	cf.load(path)                                      # keep the other sections ([graphics], ...)
	cf.set_value("audio", "volume", _volume)
	if _chosen:                                        # (a new VOLUME alone is no choice of ON or OFF)
		cf.set_value("audio", "on_v3", _on)
	cf.save(path)


static func volume() -> int:
	_load()
	return _volume


static func sound_on() -> bool:
	_load()
	return _on


static func set_volume(pct: int) -> void:
	## SETTINGS > VOLUME: saved and heard at once (the Sfx bus).
	_load()
	_volume = clampi(pct, 1, 100)
	_save()
	apply_settings()


static func set_on(on: bool) -> void:
	## SETTINGS > SOUND ON / OFF: OFF mutes the Sfx bus (menus and matches; the music has its own MUSIC switch), keeping the
	## VOLUME for ON.
	_load()
	_on = on
	_chosen = true
	_save()
	apply_settings()


# ------------------------------------------------------------------ the speaker key (menus, match)
static var _chosen := false
static var _was := [true, true]                    # what the speaker key switched off: effects, music
static var _awake := false


static func heard() -> bool:
	## What the speaker shows: something is on, and the browser lets it be heard (it waits for the first tap).
	return (sound_on() or Music.music_on()) and awake()


static func awake(for_ms := 0) -> bool:
	## The browser plays sound since `for_ms` or longer.
	if not _awake:
		var ms := 1e9 if not OS.has_feature("web") else float(JavaScriptBridge.eval("window.OozeMusic&&OozeMusic.awake?OozeMusic.awake():-1", true))
		_awake = ms >= 1000.0
		return ms >= 0.0 and ms >= for_ms
	return true


static func toggle_all() -> void:
	## The speaker key: everything off, or back on as it was.
	if not awake(600):                                 # (this very tap wakes the sound: it is not a wish for silence)
		if not (sound_on() or Music.music_on()):
			set_on(true)
			Music.set_on(true)
		return
	if sound_on() or Music.music_on():
		_was = [sound_on(), Music.music_on()]
		set_on(false)
		Music.set_on(false)
	else:
		set_on(_was[0])
		Music.set_on(_was[1])


static func next_volume() -> int:
	## The step after the current one, round (a one-tap cycling control, e.g. the pause menu's SETTINGS).
	var steps: Array = Rules.SOUND_VOLUME_STEPS
	var i := steps.find(volume())
	return int(steps[(i + 1) % steps.size()])


static func volume_label(pct := -1) -> String:
	return "%d %%" % (volume() if pct < 0 else pct)


static func bus_db() -> float:
	## What the VOLUME setting puts on the Sfx bus (over Rules.SOUND_SFX_BUS_DB).
	return linear_to_db(volume() / 100.0)


static func apply_settings() -> void:
	_load()
	ensure_buses()
	var i := AudioServer.get_bus_index(Rules.SOUND_SFX_BUS)
	AudioServer.set_bus_volume_db(i, Rules.SOUND_SFX_BUS_DB + bus_db())
	AudioServer.set_bus_mute(i, not _on)


static func ensure_buses() -> void:
	## The "Sfx" bus every sound plays on and the "Music" bus the soundtrack plays on (music.gd), both sending to Master.
	for spec in [[Rules.SOUND_SFX_BUS, Rules.SOUND_SFX_BUS_DB], [Rules.SOUND_MUSIC_BUS, Rules.SOUND_MUSIC_BUS_DB]]:
		if AudioServer.get_bus_index(str(spec[0])) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, str(spec[0]))
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, float(spec[1]))


static func _can_play(n: Node) -> bool:
	## Never on the room server (Net.dedicated: nobody hears it) nor a headless run (tests, exports).
	if DisplayServer.get_name() == "headless":
		return false
	var net: Node = null
	if n != null and n.is_inside_tree():
		net = n.get_node_or_null("/root/Net")          # (by path: the --script tests have no autoloads)
	return net == null or not bool(net.get("dedicated"))


static func _stream(f: String) -> AudioStream:
	if not _streams.has(f):
		var p := ROOT + f + ".wav"                     # PCM: the web's STREAM playback mixes it for nothing (Vorbis would decode on the main thread)
		_streams[f] = load(p) if ResourceLoader.exists(p) else null
		if _streams[f] == null:
			push_warning("Sfx: missing " + p)
	return _streams[f]


# ------------------------------------------------------------------ the match node
static func attach(m: Node) -> void:
	## main.gd, top of _ready, after PerfProfile.apply (one marked line).
	if not _can_play(m):
		return
	apply_settings()
	var node := Sfx.new()
	node.name = "Sfx"
	node.main = m
	m.add_child(node)
	_live = node


static func on_fx(ev: Dictionary) -> void:
	## main.gd's sim.fx_events loop (one marked line): kept until this frame's _process (main clears the list first).
	if _live != null and is_instance_valid(_live):
		_live.pending.append(ev)


func _ready() -> void:
	for i in range(Rules.SOUND_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = Rules.SOUND_SFX_BUS
		add_child(p)
		voices.append(p)
		voice_event.append("")
		envelopes.append(null)
	for f in files():                                  # load the set now, not in the first fight
		_stream(f)


static func files() -> Array:
	## Every match sound's file.
	var out := []
	for ev in Rules.SOUND_EVENTS:
		if not ev in Rules.SOUND_SAY_ALWAYS:
			out.append(ev)
		for i in range(int(Rules.SOUND_SAY.get(ev, 0))):
			out.append("%s_say%d" % [ev, i + 1])
	return out + Rules.SOUND_SAY_ALWAYS


func _exit_tree() -> void:
	if _live == self:
		_live = null


func _process(_delta: float) -> void:
	if main == null or not bool(main.get("started")):
		pending.clear()
		return
	var s: Sim = main.get("sim")
	if s == null:
		return
	if not _on:                                        # SOUND OFF: no board tracking at all (code audit); it is
		pending.clear()                                # learned afresh, silently, when the sound comes back on
		sim = null
		return
	human = str(main.get("HUMAN"))
	hear(s, Time.get_ticks_msec(), bool(main.get("demo")))


func hear(s: Sim, now_ms: int, demo := false) -> void:
	## One frame of the match: what happened to `human`, and at most one sound for it. (tests/test_sfx.gd drives this headless.)
	if s != sim:                                       # a new match (or a rebuilt Sim): learn the board silently
		sim = s
		pending.clear()
		attacked = {}
		ended = false
		was_over = sim.over
		_remember()
		return
	wants = []
	for ev in pending:
		if ev.has("private") and str(ev["private"]) != human:
			continue                                   # another seat's secret (Ghost Line): not ours to hear
		var id := int(ev["node"]) if typeof(ev.get("node")) in [TYPE_INT, TYPE_FLOAT] else -1
		var n: Dictionary = sim.nodes[id] if id >= 0 and id < sim.nodes.size() else {}
		var own: bool = not n.is_empty() and str(n["owner"]) == human
		match str(ev.get("type", "")):
			"skill":
				if str(ev.get("seat", "")) == human:
					_want("skill")
			"collapse_warning":
				if own:
					_want("leaving")
			"collapse":
				if str(ev.get("from", owners.get(id, ""))) == human:
					_want("lift_mine")
			"relay_warning":
				if not n.is_empty():
					_want(str(RELAY_SOUND.get(str(n["relay"]), "bridge")), Rules.SOUND_RANK_UNDER_ME if _under_me(n) else -1.0)
			"cannon":
				if own:
					_want("laser")
			"turned":                                  # vat <-> Gooket (the skill's own fx event)
				if own:
					_want("turned_back" if bool(ev.get("back", false)) else "turned")
			"last_stand", "very_last_stand":
				_want(str(ev["type"]))
			"eliminated":
				if str(ev.get("seat", "")) == human and not ended:
					ended = true
					_want("defeat")
	pending.clear()
	for n in sim.nodes:                                # platforms taken and lost: who holds them now (a flip and back inside one frame is nothing)
		var was := str(owners.get(n["id"], ""))
		var is_now := str(n["owner"])
		if is_now == was or is_now == "":              # ("": it left in the Last Stand - "collapse" says it)
			continue
		if _mine(is_now) and not _mine(was):
			_want("capture")
		elif _mine(was) and not _mine(is_now):
			_want("lost")
	var now := _pouring()
	for h in now:                                      # a rival line starts pouring into my platform
		if not pouring.has(h):
			var at: int = now[h]
			if sim.time - float(attacked.get(at, -1000.0)) > Rules.SOUND_ATTACK_AGAIN:
				_want("attack")
			attacked[at] = sim.time
	for r in sim.rockets:
		if not rockets.has(r["id"]) and str(r["seat"]) == human:
			_want("gooket")
	var rs := _ready_slots()
	for slot in rs:
		if rs[slot] and not ready_slots.get(slot, false):
			_want("ready")
	if sim.over and not was_over and not ended:
		ended = true
		_want("win" if demo or (str(sim.winner) != "" and _mine(str(sim.winner))) else "defeat")
	was_over = sim.over
	_remember()
	wants.sort_custom(func(a, b): return a[1] > b[1])
	for w in wants:
		if _decide(w[0], w[1], now_ms):
			break                                      # the same moment: only the most important one


func _mine(seat: String) -> bool:
	return seat != "" and sim.allied(seat, human)


func _want(event: String, rank := -1.0) -> void:
	wants.append([event, rank if rank >= 0.0 else float(Rules.SOUND_EVENTS[event][2])])


func _remember() -> void:
	for n in sim.nodes:
		owners[n["id"]] = str(n.get("owner", ""))
	pouring = _pouring()
	rockets = {}
	for r in sim.rockets:
		rockets[r["id"]] = true
	ready_slots = _ready_slots()


func _pouring() -> Dictionary:
	## Rival lines pouring into a platform of my side now: line id -> node id.
	var out := {}
	for h in sim.hordes:
		if str(h.get("state", "")) != "absorb" or float(h.get("units", 0.0)) <= 0.0 or _mine(str(h["owner"])) or int(h.get("target", -1)) < 0:
			continue
		var to := sim.pours_at(h)                      # TUNNEL: they land at the exit
		if to >= 0 and not sim.collapsed.get(to, false) and _mine(str(sim.nodes[to]["owner"])):
			out[h["id"]] = to
	return out


func _ready_slots() -> Dictionary:
	var cds: Dictionary = sim.skill_cd.get(human, {})
	return {"active": float(cds.get("active", 1.0)) <= 0.0, "map": float(cds.get("map", 1.0)) <= 0.0, "ultimate": sim.charge(human) >= 1.0}


func _under_me(n: Dictionary) -> bool:
	## One of my side's lines has bodies on a deck this relay is about to take away.
	var full: bool = int(n["relay_pending"]) == int(n["relay_index"])
	for i in sim.controlled_edges(n["id"]):
		if not sim._edge_open_at(i, int(n["relay_index"])) or (sim._edge_open_at(i, int(n["relay_pending"])) and not full):
			continue
		for h in sim.hordes:
			if _mine(str(h["owner"])):
				for sp in h.get("spans", []):
					if int(sp["edge"]) == i and sim._overlap(h, sp["s0"], sp["s1"]) > 0.0:
						return true
	return false


# ------------------------------------------------------------------ playback
func _decide(event: String, rank: float, now_ms: int) -> bool:
	## The lean rules (Rules' SOUND block): plays it, or drops it for good.
	if now_ms - int(last_play.get(event, -100000)) < int(float(Rules.SOUND_EVENTS[event][1]) * 1000.0):
		return false
	while not log_played.is_empty() and now_ms - int(log_played[0][0]) >= int(Rules.SOUND_WINDOW * 1000.0):
		log_played.pop_front()
	var replaced := []
	if not log_played.is_empty():
		var last: Array = log_played[-1]
		var since := now_ms - int(last[0])
		if since < int(Rules.SOUND_SPACE * 1000.0):
			if rank <= float(last[2]):
				return false
			if since < int(Rules.SOUND_SOON * 1000.0):
				replaced = last
	if rank < Rules.SOUND_KEEP and log_played.size() - (0 if replaced.is_empty() else 1) >= Rules.SOUND_MOST:
		return false
	if not replaced.is_empty():
		log_played.pop_back()
		last_play.erase(replaced[1])
		_fade_out(int(replaced[3]))
	last_play[event] = now_ms
	log_played.append([now_ms, event, rank, _start(event, now_ms)])
	played[event] = int(played.get(event, 0)) + 1
	if event in Rules.MUSIC_DUCK_EVENTS:
		Music.duck()
	return true


func _start(event: String, now_ms: int) -> int:
	## Plays the event's file (or one of its voices) on a free player; returns the player.
	var f := event
	if event in Rules.SOUND_SAY_ALWAYS:
		last_say = now_ms
	elif Rules.SOUND_SAY.has(event) and now_ms - last_say >= int(Rules.SOUND_SAY_GAP * 1000.0):
		var i := int(take.get(event, 0))
		take[event] = i + 1
		last_say = now_ms
		f = "%s_say%d" % [event, i % int(Rules.SOUND_SAY[event]) + 1]
	if log_on:
		print("SFX t=%.1f %s -> %s.wav" % [sim.time if sim else 0.0, event, f])
	if voices.is_empty():
		return -1                                      # (tests: the rules without players)
	var vi := 0
	for i in range(voices.size()):
		if not voices[i].playing:
			vi = i
			break
	var st := _stream(f)
	if st == null:
		return -1
	if envelopes[vi] != null:
		(envelopes[vi] as Tween).kill()
		envelopes[vi] = null
	var p := voices[vi]
	p.stop()
	p.stream = st
	p.volume_db = float(Rules.SOUND_EVENTS[event][0])
	p.play()
	voice_event[vi] = event
	return vi


func _fade_out(i: int) -> void:
	## Player i fades out (a more important sound replaces it), then stops.
	if i < 0 or i >= voices.size() or not voices[i].playing:
		return
	if envelopes[i] != null:
		(envelopes[i] as Tween).kill()
	var p := voices[i]
	var tw := create_tween()
	tw.tween_property(p, "volume_db", p.volume_db - Rules.SOUND_TAIL_DB, Rules.SOUND_XFADE).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.stop)
	envelopes[i] = tw


static func mark(b: Object, kind: String) -> void:
	## This key's sound, where its word does not tell it ("page" a tab, "select" a map / army / skill, "none" its call sounds itself).
	b.set_meta("sound", kind)


static func kind_of(b: Object) -> String:
	if b.has_meta("sound"):
		return str(b.get_meta("sound"))
	var w := str(b.get("label")) if b is Kit45.Btn and str(b.get("label")) != "" else str(b.get("text"))
	w = w.replace("→", "").replace("←", "").strip_edges()
	if w in ["<", ">", "‹", "›"]:
		return "page"
	if w in ["TEST", "TEST SOUND", "JOIN ROOM"]:        # (they sound themselves: the test sound; confirm or error)
		return "none"
	if w in ["PLAY", "PLAY AGAIN"]:
		return "play"
	if w in ["BACK", "CLOSE", "CANCEL", "LEAVE ROOM", "LEAVE MATCH", "EXIT MATCH", "HOME", "NO THANKS"]:
		return "back"
	return "confirm" if w == "DONE" or b is Kit45.Btn and str(b.get("fam")).begins_with("GOLD") else "tap"


static func press(b: Object) -> void:
	var kind := kind_of(b)
	if kind != "none":
		play_ui(kind)


static func play_ui(kind: String, force := false) -> void:
	## A menu sound (UI_FILES). Its players live under the tree
	## root, so a button that reloads the scene (DEPLOY, PLAY AGAIN) still finishes its sound.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not _can_play(tree.root):
		return
	var now_ms := Time.get_ticks_msec()
	if not force and now_ms - _ui_last < int(Rules.SOUND_UI_GAP * 1000.0):   # force: AUDIO DIAG's TEST (right after its tap)
		return
	var st := _stream(str(UI_FILES.get(kind, "")))
	if st == null:
		return
	if _ui_voices.is_empty() or not is_instance_valid(_ui_voices[0]):
		_ui_voices = []
		apply_settings()                               # the first sound of the run: the saved level first
		for i in range(Rules.SOUND_UI_VOICES):
			var p := AudioStreamPlayer.new()
			p.name = "SfxUi%d" % i
			p.bus = Rules.SOUND_SFX_BUS
			tree.root.add_child(p)
			_ui_voices.append(p)
	var pick: AudioStreamPlayer = _ui_voices[0]
	for p in _ui_voices:
		if not (p as AudioStreamPlayer).playing:
			pick = p
			break
	_ui_last = now_ms
	pick.stop()
	pick.stream = st
	pick.volume_db = float(Rules.SOUND_UI_VOL.get(kind, -10.0))
	pick.play()
	played["ui_" + kind] = int(played.get("ui_" + kind, 0)) + 1
