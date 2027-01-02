extends Node
## AI VAT SCREENS (0.30.5, Daniele 2026-12-01: "implement ai screens and remove the current screens to show units ... implement
## also the units reactions to player activity ... we completely remove the old screens"; "the floating panel should be 100%
## gone"; the faces go on the screen that is part of the structure MODEL; round 9 neon-tube face set full-a LOCKED 12-01).
##
## Every node's count and notices are drawn on the GLASS OF ITS OWN STRUCTURE MODEL (kit3 `screen_face`, the 3.5 x 2.29 m quad
## of the vats T1-T4, Googatlings T1-T3, laser, juicer, launchers T1-T3): one small 2D viewport per node (VatScreen) whose
## texture replaces that mesh's material. There is NO panel, Label3D or billboard in the world any more (the old
## slots/count_screen.tscn is deleted). A node whose structure has no screen mesh shows nothing on the map (listed by
## no_screen(); the screen rule: never a panel on top).
##
## WHAT THE SCREEN SHOWS (References/Art direction 2026-11 - style moods/AI-SCREEN-REACTIONS-CATALOGUE.md, Daniele 11-20):
##   - default: the troop count in the round 8 digits, owner colour; neutral: dim grey; a rival's hidden count: ??; Fog: ?;
##   - the owner's AI face (full-a) pops 0.8-2 s on events, a higher priority cuts a lower one (REACT below), the count comes
##     back after; idle peeks at most once every IDLE_MIN-IDLE_MAX s per node and never on two nodes at once;
##   - THE MOVING MOMENTS (0.38.0, Daniele 2027-01-02 "Yes, paint it"; moment(), MOMENTS): captured, hit, upgraded, full, arrive, sent, idle
##     and the launch play OVER the state with the number on top, counting on. They took the place of the four banners, the SENT face, every
##     second idle peek of your side and the siren ("Yes, teeth"). Never what a rival's ?? hides;
##   - notices (notice(): TAKEN / ▼T2 / SUNK / a refused order's reason / JUICER ON ...): the word for FLASH_S;
##   - THE 10 SCREEN STATES (Daniele LOCKED 2026-12-03, BUILD-HANDOFF-VAT-SCREENS.md; screen_state() picks, VatScreen draws):
##     1 yours (seat neon) · 2 rival / neutral · 3 UPGRADE READY (gold pulsing frame + double chevron; replaced fx_upgrade) ·
##     4 UPGRADING (the screen stays ON: count + gold build bar) · 5 FULL · 6 UNDER ATTACK (red blinking frame; teeth at every loss) ·
##     7 LAST STAND next (red hazard stripes, rocket, +N quota points, red goo draining to launch) · 8 its last 3 s (big red
##     3 / 2 / 1) · 9 a later wave (amber stripes + goo) · 10 WAITS (grey stripes, WAIT + count; 0.30.7 rule A). The Last Stand
##     bar replaced the "LAUNCH 6s" word cycle; faces / notices still play over any state, then the state comes back;
##   - the corner symbol (your node): relay ready to fire (fx_relay_ready);
##   - the ROUND 12 SEND RING's "-N" on the source (override).
## The tutorial's reveal set still gates the notices (Hud.shows: danger, upgrade_arrow, relay, floaters).
## TRIGGERS are read from the sim every TICK (owner / tier / units / attack / Last Stand / the end: the same in a match, the
## demo, the tutorial and online) and from sim.events (send, relay fired, powers, monster). AiScreens' PERSONA energy scales
## each faction's motion.

const VatForecast := preload("res://scripts/vat_forecast.gd")
const TICK := 0.1                  # s: 10 Hz is live enough for a count
const FLASH_S := 1.8               # s a notice word holds the screen
const CYCLE_S := 2.4               # s of one Last Stand cycle on a warned screen: NOTICE_S the seconds, then the count
const NOTICE_S := 1.6
const BLINK_HZ := 2.0              # the under-attack / next-launch frame blink
const KEEP_S := 2.5                # s after a line has gone in, or a capture, the number still stays (Daniele 2026-12-31: it was away when it mattered)
const WORD_CHARS := 11             # a notice line wraps past this many characters (two lines at most)
const GAP := 1.0                   # s between two reaction starts on one node (the end / a capture excepted)
const IDLE_MIN := 20.0             # s: an idle peek at most this often per node ...
const IDLE_MAX := 40.0
const IDLE_GAP := 3.0              # ... and never two idle peeks anywhere closer than this
const DANGER_COL := [Color(1.0, 0.17, 0.22), Color(1.0, 0.82, 0.12), Color(0.64, 0.69, 0.77)]   # (the old ui-neon alarm signs)
const ATTACK_COL := Color(1.0, 0.24, 0.2)
## THE MOVING MOMENTS: a higher one cuts a lower one, an equal one waits for its end; Last Stand gives way only to "captured".
const MOMENTS := {"launch": 7, "captured": 6, "hit": 5, "upgraded": 4, "full": 3, "arrive": 2, "sent": 1, "idle": 0}
const MOVING_MAX := 4              # screens that move at once: one more and the lowest goes back to its plain picture
const IN_S := 0.5                  # s after a body went in that a change of the number is still its doing
const QUIET_MIN := 12.0            # s: a quiet screen of yours moves (or its AI peeks) this often
const QUIET_MAX := 20.0
const FINAL_S := 3.0               # s: state 8, the big red 3 / 2 / 1 on the platform that launches next
const GOLD_HZ := 0.6               # state 3: the gold frame's slow pulse
const NEUTRAL_INK := Color(0.4, 0.44, 0.48)       # dim grey (the catalogue: neutral = a dim grey number, no face)
const RELAY_ACCENT := Color("ffb238")   # = Hud.RELAY_ACCENT (not via Hud: tests load this script without the HUD)
## REACTION TABLE (the catalogue): id -> face state (full-a), anim, dur s, prio (higher cuts lower), cd s (per node),
## symbol (corner, fx_*), glitch. A face never shows while a moment plays; the upgrade's comes after it.
const REACT := {
	"BOOT":        {"state": "neutral",  "anim": "boot",   "dur": 1.4, "prio": 5, "cd": 999.0},
	"CAPTURE":     {"state": "happy",    "anim": "hop",    "dur": 2.2, "prio": 6, "cd": 1.5},
	"UNDER_ATTACK": {"state": "worried", "anim": "shake",  "dur": 1.0, "prio": 4, "cd": 9.0},
	"HEAVY":       {"state": "shocked",  "anim": "jitter", "dur": 1.2, "prio": 4, "cd": 6.0, "glitch": 0.3},
	"FALLING":     {"state": "shocked",  "anim": "jitter", "dur": 1.4, "prio": 5, "cd": 6.0, "glitch": 0.7},
	"DEFENDED":    {"state": "happy",    "anim": "bob",    "dur": 1.3, "prio": 2, "cd": 10.0},
	"UPGRADED":    {"state": "happy",    "anim": "hop",    "dur": 1.1, "prio": 4, "cd": 2.0},
	"TIER_LOST":   {"state": "worried",  "anim": "sag",    "dur": 1.6, "prio": 4, "cd": 2.0, "glitch": 0.4},
	"ARRIVED":     {"state": "happy",    "anim": "bob",    "dur": 0.8, "prio": 1, "cd": 6.0},
	"RELAY_FIRED": {"state": "angry",    "anim": "shake",  "dur": 1.4, "prio": 3, "cd": 3.0},
	"POWER_GOOD":  {"state": "happy",    "anim": "hop",    "dur": 1.4, "prio": 3, "cd": 4.0},
	"POWER_BAD":   {"state": "shocked",  "anim": "jitter", "dur": 1.6, "prio": 4, "cd": 4.0, "glitch": 0.3},
	"MONSTER":     {"state": "shocked",  "anim": "jitter", "dur": 1.6, "prio": 4, "cd": 6.0},
	"ALARM":       {"state": "shocked",  "anim": "jitter", "dur": 1.0, "prio": 4, "cd": 7.0},
	"IDLE":        {"state": "sleepy",   "anim": "bob",    "dur": 1.6, "prio": 1, "cd": 20.0},
	"PEEK":        {"state": "neutral",  "anim": "pop",    "dur": 1.0, "prio": 1, "cd": 20.0},
	"WIN":         {"state": "happy",    "anim": "hop",    "dur": 99999.0, "prio": 7, "cd": 99999.0},
	"LOSE":        {"state": "captured", "anim": "sag",    "dur": 99999.0, "prio": 7, "cd": 99999.0, "glitch": 0.2},
}
## POWERS on a node (the catalogue's Powers rows): skill id -> [face state on the nodes it hits, corner symbol, anim]
const POWER_FACE := {
	"surge": ["shocked", "", "jitter"], "overdrive": ["shocked", "", "jitter"], "spore_burst": ["happy", "", "hop"],
	"superbloom": ["happy", "", "hop"], "fortify": ["neutral", "fx_shield", "bob"], "pivot": ["angry", "", "pop"], "relay_aegis": ["neutral", "fx_shield", "bob"],
	"scorch": ["shocked", "fx_fire", "jitter"], "mire": ["sleepy", "fx_slow", "bob"], "anchor": ["neutral", "fx_anchor", "bob"],
	"quake": ["dizzy", "fx_swirl", "spin"], "fog": ["dizzy", "", "spin"], "portal": ["dizzy", "fx_swirl", "spin"],
	"evac": ["shocked", "", "jitter"], "sinkhole": ["worried", "", "sag"], "relay_hack": ["captured", "", "shake"],
}

var main: Node
var hud                            # Hud (untyped: a test may load this script before the autoloads exist)
var scale_k := 1.0
var screens := {}                  # node id -> {"vp": VatScreen, "face": MeshInstance3D|null, "sx": Transform3D (screen -> face),
                                   #   "size": Vector2 m, "vat", "owner", "text", "tier", "units", "attacked", "full", "warned"}
var override := {}                 # ROUND 12 SEND RING (the lab's hook): node id -> text instead of the count ("-24" while the ring is open)
var flashes := {}                  # node id -> {"text", "col", "t" (s left)}
var playing := {}                  # node id -> {"id", "t0", "seat", "state", "anim", "symbol", "n"}: the reaction on that screen
var cds := {}                      # "id|node" -> _clock it may play again
var started := {}                  # node id -> _clock of the last start (GAP)
var idle_next := {}                # node id -> _clock of its next idle peek
var log_: Array = []               # [clock, node, reaction, seat]: every start (tests / the report)
var missing := {}                  # node id -> the structure key without a screen mesh (no_screen())
var _keep := {}                    # node id -> _clock until which its number may not be covered (a line goes in, a capture)
var _in := {}                      # node id -> {seat: _clock its bodies last went in}
var moment_log: Array = []         # [clock, node, moment]: every start (tests / the probe)
var _last_idle := -99.0
var _tiers := {}
var _booted := false
var _boot_at := {}                 # node id -> _clock of its BOOT face (staggered)
var _ev_i := 0
var _n := 0
var _t := 0.0
var _clock := 0.0
var _ended := false
var hold := false                  # plain numbers only (hold_counts)
var _log := "--screen-log" in OS.get_cmdline_user_args()
var _mat_shader: Shader
var rng := RandomNumberGenerator.new()


func setup(m: Node) -> void:
	main = m
	hud = m.hud
	name = "VatCount"
	rng.seed = 11
	if main.get("sim") != null:
		_ev_i = main.sim.events.size()
	_build()


func _build() -> void:
	for id in screens:
		(screens[id]["vp"] as Node).queue_free()
		_restore(screens[id])
	screens = {}
	scale_k = Rules.count_scale()
	for n in main.sim.nodes:
		if n.get("node_kind", "") == "junction":
			continue
		var vp := VatScreen.new()
		vp.name = "Screen%d" % n["id"]
		add_child(vp)
		screens[n["id"]] = {"vp": vp, "face": null, "vat": null, "owner": n["owner"], "text": "", "tier": n.get("tier", 1),
				"units": float(n["units"]), "attacked": false, "full": false, "warned": false, "size": Vector2.ZERO}
		idle_next[n["id"]] = rng.randf_range(IDLE_MIN * 0.5, IDLE_MAX)
	sync(true)


func notice(id: int, text: String, col: Color) -> void:
	## A node-level notice on node id's screen for FLASH_S (the same node again replaces it).
	if not screens.has(id) or text.strip_edges() == "":
		return
	var vp: VatScreen = screens[id]["vp"]
	if vp.moment != "" and int(MOMENTS[vp.moment]) < 4:   # a word for the player goes before the small moments
		vp.stop()
	flashes[id] = {"text": word(text), "col": col.lerp(Color.WHITE, 0.25), "t": FLASH_S}
	if _log:                                          # dev --screen-log: when each notice showed (picks a shot's time)
		print("SCREEN t=%.1f node %d %s" % [float(main.sim.time), id, word(text).replace("\n", " / ")])
	sync()


static func word(text: String) -> String:
	## A notice as the screen shows it: upper case, wrapped at WORD_CHARS, two lines at most (the rest is dropped).
	var lines := [""]
	for w in text.to_upper().replace("·", " ").split(" ", false):
		var cur: String = lines[-1]
		if cur == "" or cur.length() + 1 + w.length() <= WORD_CHARS:
			lines[-1] = (cur + " " + w).strip_edges()
		elif lines.size() < 2:
			lines.append(w)
		else:
			break
	return "\n".join(lines)


func hold_counts(on: bool) -> void:
	## EndPicture: every screen shows its number (no face, banner or notice) until hold_counts(false).
	hold = on
	if not on:
		return
	playing.clear()
	flashes.clear()
	override.clear()
	_boot_at.clear()
	for id in screens:
		(screens[id]["vp"] as VatScreen).stop()
		(screens[id]["vp"] as VatScreen).end_pops()
	sync()
	for id in screens:
		(screens[id]["vp"] as VatScreen).tick(0.0)


func _process(dt: float) -> void:
	if hold:
		if not (flashes.is_empty() and playing.is_empty()):   # (a capture's word arrives a moment later)
			flashes.clear()
			playing.clear()
			sync()
		_reattach()                                    # (a structure that changed in the last instant gets its screen too)
		for id in screens:
			(screens[id]["vp"] as VatScreen).tick(0.0)
		return
	_t += dt
	_clock += dt
	_lines_in()
	for id in flashes.keys():
		if counting(id) or _big(id):                   # (a word waits for the number, a stale one goes)
			flashes[id]["wait"] = float(flashes[id].get("wait", 0.0)) + dt
			if float(flashes[id]["wait"]) > KEEP_S:
				flashes.erase(id)
			continue
		flashes[id]["t"] = float(flashes[id]["t"]) - dt
		if float(flashes[id]["t"]) <= 0.0:
			flashes.erase(id)
	_reattach()
	if _t >= TICK:
		_t = 0.0
		if Rules.count_scale() != scale_k:            # OPTIONS > Count size changed: the digits at the new size
			scale_k = Rules.count_scale()
		_triggers()
		sync()
	else:
		for id in screens:                            # a playing reaction animates every frame, a number with a line going in counts it body by body
			if playing.has(id) or counting(id):
				_show(main.sim.nodes[id], screens[id], _tiers)
	var movers := 0
	for id in screens:
		var vp: VatScreen = screens[id]["vp"]
		vp.tick(dt)
		movers += int(vp.moving())
	while movers > MOVING_MAX:
		if not _still_one():
			break
		movers -= 1


# ------------------------------------------------------------------ placing the picture on the model's own glass
func sync(force := false) -> void:
	var tiers := danger_tiers()
	_tiers = tiers
	for n in main.sim.nodes:
		if not screens.has(n["id"]):
			continue
		var s: Dictionary = screens[n["id"]]
		var entry: Dictionary = main.vis.get(n["id"], {}) if main.get("vis") != null else {}
		var vat = entry.get("vat_node")
		if force or vat != s["vat"] or (s["face"] != null and not is_instance_valid(s["face"])):
			s["vat"] = vat
			_attach(n, s, vat)
		_show(n, s, tiers)


func _reattach() -> void:
	## Every frame (not only at the 10 Hz sync): a structure swapped in (an upgrade starts / ends, a skin) gets the screen in the
	## same frame - the screen never blanks between two ticks (VAT SCREEN STATES rule 1, Daniele 2026-12-03).
	if main.get("vis") == null:
		return
	for id in screens:
		var s: Dictionary = screens[id]
		var vat = main.vis.get(id, {}).get("vat_node")
		if vat != s["vat"] or (s["face"] != null and not is_instance_valid(s["face"])):
			s["vat"] = vat
			_attach(main.sim.nodes[id], s, vat)
			_show(main.sim.nodes[id], s, _tiers)


func _attach(n: Dictionary, s: Dictionary, vat) -> void:
	## The structure's own screen mesh (kit3 `screen_face`) gets this node's screen picture; none: listed, nothing drawn.
	s["face"] = null
	s["size"] = Vector2.ZERO
	if vat == null or not is_instance_valid(vat):
		missing[n["id"]] = "(no structure)"
		return
	var face := _face_mesh(vat)
	if face == null:
		missing[n["id"]] = str((vat as Node).get("key")) if (vat as Node).get("key") != null else String((vat as Node).name)
		return
	missing.erase(n["id"])
	var b := face.mesh.get_aabb()
	var nrm := _mesh_normal(face.mesh)
	var right := Vector3.RIGHT
	var up := nrm.cross(right).normalized()
	var w := b.size.x
	var h := Vector2(b.size.y, b.size.z).length()
	s["sx"] = Transform3D(Basis(right, up, nrm), b.get_center())
	s["size"] = Vector2(w, h)
	s["face"] = face
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = (s["vp"] as VatScreen).get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.resource_name = "VatScreen"
	for k in range(face.mesh.get_surface_count()):
		face.set_surface_override_material(k, mat)
	face.visible = true


static func _face_mesh(vat: Node) -> MeshInstance3D:
	for c in vat.find_children("*screen_face*", "MeshInstance3D", true, false):
		return c
	return null


static func _mesh_normal(mesh: Mesh) -> Vector3:
	var arr := mesh.surface_get_arrays(0)
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr.size() > Mesh.ARRAY_NORMAL and arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var acc := Vector3.ZERO
	for v in ns:
		acc += v
	return acc.normalized() if acc.length() > 0.001 else Vector3(0, 0, 1)


func _restore(_s: Dictionary) -> void:
	pass


func no_screen() -> Dictionary:
	## node id -> the structure key whose model has no screen mesh (nothing shows its count; the report lists them).
	return missing.duplicate()


func screen_xform(id: int) -> Transform3D:
	## World transform of node id's screen: x right, y up the glass, z out of it; origin = the glass centre.
	var s: Dictionary = screens.get(id, {})
	if s.is_empty() or s["face"] == null or not is_instance_valid(s["face"]) or not (s["face"] as Node3D).is_inside_tree():
		return Transform3D()
	return (s["face"] as Node3D).global_transform * (s["sx"] as Transform3D)


func screen_size(id: int) -> Vector2:
	return screens.get(id, {}).get("size", Vector2.ZERO)


func screen_shown(id: int) -> bool:
	var s: Dictionary = screens.get(id, {})
	return not s.is_empty() and s["face"] != null and is_instance_valid(s["face"]) and (s["face"] as Node3D).is_visible_in_tree() \
			and not main.sim.collapsed.get(id, false)


# ------------------------------------------------------------------ the number while a line goes in
func _ahead() -> Dictionary:
	var hv = main.get("hordes")
	return hv.units.ahead if hv != null and is_instance_valid(hv) and hv.units != null else {}


func _lines_in() -> void:
	## Every frame: the nodes a line is going into keep their number on the screen (from its first steps on the platform).
	var ahead := _ahead()
	if ahead.is_empty():
		return
	for h in main.sim.hordes:
		if ahead.has(h["id"]):
			var id := int(h["target"])
			_keep[id] = _clock + KEEP_S
			if not _in.has(id):
				_in[id] = {}
			_in[id][h["owner"]] = _clock


func counting(id: int) -> bool:
	return _clock < float(_keep.get(id, -1.0)) and not _ended


func _steady(s: Dictionary, text: String, owner: String, busy: bool) -> String:
	## A number that runs up (or down) while a line goes in does not take one unit back: that is only the rounding.
	var was: Dictionary = s.get("run", {})
	if not busy or not text.is_valid_int():
		s["run"] = {}
		return text
	var v := int(text)
	if was.is_empty() or was["owner"] != owner:
		s["run"] = {"owner": owner, "v": v, "way": 0}
		return text
	var step := v - int(was["v"])
	if absi(step) == 1 and signi(step) == -int(was["way"]):
		return str(was["v"])
	if step != 0:
		was["v"] = v
		was["way"] = signi(step)
	return text


# ------------------------------------------------------------------ the moving moments (0.38.0: VatScreen plays them)
func moment(id: int, what: String) -> bool:
	## Play moment `what` on node id's screen when it may (MOMENTS: the order; MOVING_MAX). It ends by itself in the plain picture.
	if hold or _ended or not screens.has(id) or override.has(id):
		return false
	var s: Dictionary = screens[id]
	var vp: VatScreen = s["vp"]
	var prio := int(MOMENTS[what])
	if s["face"] == null or not is_instance_valid(s["face"]) or not (s["face"] as Node3D).is_visible_in_tree():
		return false
	if prio < 6 and (int(s.get("vs", 1)) >= 7 or main.sim.collapsed.get(id, false)):
		return false
	if vp.moment != "":
		var cur := int(MOMENTS[vp.moment])
		if prio == cur:
			vp.again = vp._clock                          # (one more line goes in / one more bite: it runs on)
		if prio <= cur:
			return false
	elif prio < 4:
		if flashes.has(id) and not counting(id):       # a word is up
			return false
		var p: Dictionary = playing.get(id, {})
		if not p.is_empty() and (int(p["prio"]) >= 3 or what == "idle"):
			return false
	if not vp.moving() and not _room(prio):
		return false
	vp.play(what, Rules.seat_color(str(s["was"])) if str(s.get("was", "")) != "" else Rules.NEUTRAL)
	started[id] = _clock
	_next_idle(id)
	moment_log.append([snappedf(_clock, 0.01), id, what])
	if moment_log.size() > 4000:
		moment_log.pop_front()
	if _log:
		print("SCREEN_MOMENT t=%.1f node %d %s" % [float(main.sim.time), id, what])
	return true


func _big(id: int) -> bool:
	var m: String = (screens[id]["vp"] as VatScreen).moment if screens.has(id) else ""
	return m != "" and int(MOMENTS[m]) >= 4


func _lowest() -> Array:
	## [how many screens move, the one that matters least, its prio]: a shield's pop counts below every moment, Last Stand above.
	var n := 0
	var low: VatScreen = null
	var low_p := 99
	for id in screens:
		var vp: VatScreen = screens[id]["vp"]
		if not vp.moving():
			continue
		n += 1
		var p := int(MOMENTS[vp.moment]) if vp.moment != "" else (-1 if vp.popping() and int(vp.look.get("vs", 0)) < 7 else 99)
		if p < low_p:
			low_p = p
			low = vp
	return [n, low, low_p]


func _room(prio: int) -> bool:
	var l := _lowest()
	if int(l[0]) < MOVING_MAX:
		return true
	if int(l[2]) >= prio:
		return false
	return _still_one()


func _still_one() -> bool:
	## The screen that matters least goes back to its plain picture.
	var l := _lowest()
	if l[1] == null:
		return false
	(l[1] as VatScreen).stop()
	(l[1] as VatScreen).end_pops()
	return true


func _went_in(id: int, side: String, friends: bool) -> bool:
	## Did bodies of `side`'s friends (or enemies) go into node id just now?
	var d: Dictionary = _in.get(id, {})
	for seat in d:
		if _clock - float(d[seat]) < IN_S and main.sim.allied(seat, side) == friends:
			return true
	return false


func _next_idle(id: int) -> void:
	var mine: bool = hud != null and main.sim.nodes[id]["owner"] == hud.human
	idle_next[id] = _clock + (rng.randf_range(QUIET_MIN, QUIET_MAX) if mine else rng.randf_range(IDLE_MIN, IDLE_MAX))


# ------------------------------------------------------------------ what the screen shows
func _show(n: Dictionary, s: Dictionary, tiers: Dictionary) -> void:
	var sim = main.sim
	var id: int = n["id"]
	var soon: Dictionary = VatForecast.of(sim, n, _ahead())       # with the bodies that are in already
	if soon["owner"] != n["owner"] or soon["units"] != float(n["units"]):
		n = n.duplicate()
		n["hidden_units"] = float(n["units"]) - float(sim.visible_units(n, hud.human if hud != null else "A"))
		if soon["owner"] != n["owner"]:
			n["build_kind"] = ""
			n["hidden_units"] = 0.0
		n["owner"] = soon["owner"]
		n["units"] = soon["units"]
	var owner: String = n["owner"]
	var vp: VatScreen = s["vp"]
	var gone: bool = sim.collapsed.get(id, false)
	var taken: bool = owner != str(s.get("shown_owner", owner)) and owner != ""
	if taken:                                          # the goo of the new owner runs over the screen
		s["was"] = str(s["shown_owner"])
		if not moment(id, "captured"):
			s["pulse_t"] = _clock                      # (no room for it: the number beats once in the new colour)
		_keep[id] = _clock + KEEP_S
	s["shown_owner"] = owner
	var ink := face_ink(owner)
	var text := count_text(n)
	var st := screen_state(n, s, tiers)                # the LOCKED 10 states (VatScreen._draw_state): what is going on here
	var mode := "state"
	var human: String = hud.human if hud != null else "A"
	var look := {}
	var busy := counting(id)
	text = _steady(s, text, owner, busy and _clock < float(_keep[id]) - KEEP_S + 0.3)   # (the line is in: what it makes now counts up)
	var v := int(text) if text.is_valid_int() and not gone else -1   # (?? and ? say nothing: no moment gives them away)
	var was_v := int(s.get("shown_v", -1))
	if v >= 0 and was_v >= 0 and owner != "" and not taken:
		if v < was_v and _went_in(id, owner, false):
			moment(id, "hit")
		elif v > was_v and _went_in(id, owner, true):
			moment(id, "arrive")
	s["shown_v"] = v
	var f: Dictionary = {} if busy or _big(id) else flashes.get(id, {})
	if not f.is_empty():
		text = f["text"]
		ink = f["col"]
		mode = "word"
	if override.has(id):                               # ROUND 12 SEND RING: the units about to leave this source
		text = str(override[id])
		mode = "count"
	var sym := ""
	var sym_col := Color.WHITE
	var lift := 0.0
	if owner == human and f.is_empty() and _shows("relay") and relay_ready(id):   # (state 3's gold chevron replaced fx_upgrade)
		var bob := 0.5 + 0.5 * sin(_clock * 2.4 + float(id))
		sym = "fx_relay_ready"
		sym_col = Color(RELAY_ACCENT, 0.55 + 0.45 * bob)
	var p: Dictionary = playing.get(id, {})
	if busy and not p.is_empty() and int(p["prio"]) < 7:   # no face, no banner over a number that is changing
		playing.erase(id)
		p = {}
	if not p.is_empty() and owner != "" and f.is_empty() and not override.has(id) and vp.moment == "":   # REACT faces over any state
		var r: Dictionary = REACT[p["id"]]
		var age := _clock - float(p["t0"])
		if age >= float(p.get("dur", r["dur"])):
			playing.erase(id)                          # ... and the state comes back after
		else:
			var faction := str(sim.factions.get(owner, "vex"))
			look = {"ai": VatScreen.art_ai(faction), "state": p.get("state", r["state"]), "anim": p.get("anim", r["anim"]),
					"energy": float(AiScreens.PERSONA.get(faction, AiScreens.PERSONA["vex"])["energy"]),
					"glitch": float(r.get("glitch", 0.0)), "glitch_col": face_ink(owner), "react": p["id"], "react_n": p["n"],
					"seed": id, "tint": face_ink(owner)}   # 0.30.7 TINT (Daniele 12-02): the face in the seat ink = the digits
			look["mode"] = "face"
			if str(p.get("symbol", "")) != "":
				sym = p["symbol"]
				sym_col = face_ink(owner)     # 0.30.7 ONE MAIN COLOUR: tears and the corner symbol in the seat ink too
	if look.is_empty():
		look = {"mode": mode, "text": text, "ink": ink,
				"pulse": maxf(0.0, float(s.get("pulse_t", -9.0)) + 0.3 - _clock) / 0.3}
		look["moving"] = float(look["pulse"]) > 0.0
		if mode == "state":
			for k in ["vs", "frac", "pts", "secs"]:
				if st.has(k):
					look[k] = st[k]
			if int(st["vs"]) in [7, 9]:                # the goo behind the number sways at the tick, not every frame
				look["beat"] = int(_clock / TICK)
			look["seat"] = Rules.seat_color(owner) if owner != "" else Rules.NEUTRAL
			if gone:                                   # launched: the rocket leaves, the glass stays dark
				look["mode"] = "state" if vp.moment == "launch" else "off"
				st = {"vs": 1, "frame": Color(0, 0, 0, 0), "frame_w": 4.0}
	var shields := NodeNoir.shield_count(float(n["armour_cap"])) if owner != "" and int(st["vs"]) <= 6 else 0
	if shields > 0 and str(look["mode"]) in ["state", "count"]:   # ARMOUR: 1-3 small shields under the number, in the owner's colour
		look["shields"] = shields
		look["armour"] = snappedf(float(n["armour"]), 0.01)       # (a new picture once a second while it regains)
		look["shield_col"] = face_ink(owner)
	look["frame"] = st["frame"]
	look["frame_w"] = st["frame_w"]
	look["stripes"] = st.get("stripes", 0.0)
	look["scale"] = scale_k
	look["symbol"] = sym if not gone else ""
	look["symbol_col"] = sym_col
	look["symbol_lift"] = snappedf(lift, 0.25)
	s["text"] = text
	s["owner"] = owner
	s["vs"] = int(st["vs"])
	if int(st["vs"]) == 8:
		s["last3"] = _clock
		if absf(vp.left - float(st["left"])) > 0.15:
			vp.left = float(st["left"])
	vp.set_look(look)


func screen_state(n: Dictionary, s: Dictionary, tiers: Dictionary) -> Dictionary:
	## Which of the 10 LOCKED states node n's screen is in (BUILD-HANDOFF-VAT-SCREENS.md, Daniele 2026-12-03), read from the
	## sim like the triggers (the same in a match, the demo and online): {"vs", "frame", "frame_w" / "stripes" (glass art px),
	## + "frac" (a bar), "pts" (+N quota points), "secs" (3 / 2 / 1)}. Last Stand first (any owner), then your side's
	## upgrading > under attack > upgrade ready > full > idle; a rival / neutral shows its count.
	var sim = main.sim
	var id: int = n["id"]
	var owner: String = n["owner"]
	var human: String = hud.human if hud != null else "A"
	var seat_col: Color = Rules.seat_color(owner) if owner != "" else Color(Rules.NEUTRAL, 0.35)
	var blink := fmod(_clock * BLINK_HZ, 1.0) < 0.5
	if tiers.has(id) and _shows("danger"):            # LAST STAND: the bar is the countdown, always with the count
		var secs := maxf(float(sim.drop_in(id)) if sim.v3 else float(sim.last_stand_warn_t), 0.0)
		var full := maxf(float(s.get("ls_full", 0.0)), secs)   # the longest wait seen since it was warned = a full bar
		s["ls_full"] = full
		var frac := snappedf(secs / full, 0.01) if full > 0.0 else 0.0
		if int(tiers[id]) == 0:
			if secs <= FINAL_S:
				return {"vs": 8, "frame": VatScreen.RED, "frame_w": 4.0, "stripes": 16.0, "secs": str(maxi(int(ceil(secs)), 1)), "left": secs}
			return {"vs": 7, "frame": VatScreen.RED, "frame_w": 4.0, "stripes": 16.0, "frac": frac,
					"pts": Sim.launch_points(n) if Rules.quota and Sim.launchable(n) else 0}
		return {"vs": 9, "frame": VatScreen.AMBER, "frame_w": 4.0, "stripes": 10.0, "frac": frac}
	s.erase("ls_full")
	if _shows("danger") and sim.launch_waits(id):     # 0.30.7 QUOTA rule A: a launch that would cut the map WAITS (VLS)
		return {"vs": 10, "frame": VatScreen.GREY, "frame_w": 4.0, "stripes": 10.0}
	if owner != "" and sim.allied(owner, human):
		var attacked: bool = sim.node_under_attack(id, human)
		var atk := VatScreen.RED if blink else Color(VatScreen.RED, 0.4)
		if str(n.get("build_kind", "")) != "":         # UPGRADING: the screen stays on, the gold bar fills to done
			return {"vs": 4, "frame": atk if attacked else seat_col, "frame_w": 12.0 if attacked else 6.0,
					"frac": snappedf(Sim.build_progress(n), 0.01)}
		if attacked:
			return {"vs": 6, "frame": atk, "frame_w": 12.0}
		if owner == human and _shows("upgrade_arrow") and upgrade_ready(id):
			var pulse := 0.5 + 0.5 * sin(_clock * TAU * GOLD_HZ)   # slow pulse (stepped: redrawn at the 10 Hz tick)
			return {"vs": 3, "frame": Color(VatScreen.GOLD, snappedf(0.55 + 0.45 * pulse, 0.05)), "frame_w": 10.0}
		var cap: float = sim.node_cap(n)
		if cap > 0.0 and float(n["units"]) >= cap - 0.01:
			return {"vs": 5, "frame": seat_col, "frame_w": 6.0}
		return {"vs": 1, "frame": seat_col, "frame_w": 6.0}
	return {"vs": 2, "frame": seat_col, "frame_w": 6.0}


static func face_ink(owner: String) -> Color:
	## 0.30.7 TINT: an owned screen's face colour = its count digits' ink (the seat colour + 20 % white; Rules.seat_color follows
	## the colour choice and the colour-blind palette).
	return Rules.seat_color(owner).lerp(Color.WHITE, 0.2) if owner != "" else NEUTRAL_INK


func _shows(part: String) -> bool:
	## The tutorial's reveal set (Hud.shows); everything outside a lesson.
	return hud == null or not hud.has_method("shows") or hud.shows(part)


# ------------------------------------------------------------------ reactions (the queue: priority cuts, GAP, cooldowns)
func react(id: int, what: String, extra := {}) -> bool:
	## Start reaction `what` on node id's screen when it may: a higher priority cuts the one playing; the same or lower waits out
	## GAP and its cooldown (dropped, not queued: a stale face is worse than none). The end / a capture always go through.
	if not screens.has(id) or not REACT.has(what):
		return false
	var n: Dictionary = main.sim.nodes[id]
	if n["owner"] == "" or main.sim.collapsed.get(id, false):
		return false
	var r: Dictionary = REACT[what]
	var prio := int(r["prio"]) + int(extra.get("bonus", 0))
	if _ended and prio < 7:
		return false
	var key := what + "|" + str(id)
	if _clock < float(cds.get(key, -1.0)):
		return false
	var cur: Dictionary = playing.get(id, {})
	if not cur.is_empty() and _clock - float(cur["t0"]) < float(cur.get("dur", REACT[cur["id"]]["dur"])):
		if prio <= int(cur["prio"]):
			return false
	elif prio < 6 and _clock - float(started.get(id, -99.0)) < GAP:
		return false
	if what in ["IDLE", "PEEK"] and (screens[id]["vp"] as VatScreen).moment != "":
		return false
	_n += 1
	var p := {"id": what, "t0": _clock, "prio": prio, "n": _n, "seat": n["owner"]}
	for k in ["state", "anim", "symbol", "dur"]:
		if extra.has(k):
			p[k] = extra[k]
	playing[id] = p
	started[id] = _clock
	cds[key] = _clock + float(r["cd"])
	_next_idle(id)
	log_.append([snappedf(_clock, 0.01), id, what, n["owner"]])
	if log_.size() > 4000:
		log_.pop_front()
	if _log:
		print("SCREEN_REACT t=%.1f node %d %s %s" % [float(main.sim.time), id, what, n["owner"]])
	return true


func on_capture(id: int, new_owner: String, _old: String) -> void:
	## main._on_captured: the new AI is happy (the number first: KEEP_S; the goo over the screen is _show's, as soon as it is seen).
	if screens.has(id):
		screens[id]["owner"] = new_owner
		cds.erase("CAPTURE|" + str(id))
		react(id, "CAPTURE")


func _triggers() -> void:
	## Every TICK: what changed on each node since the last tick, then the sim events since the last read.
	var sim = main.sim
	if sim == null:
		return
	var warned_any := false
	for n in sim.nodes:
		var id: int = n["id"]
		if not screens.has(id):
			continue
		var s: Dictionary = screens[id]
		if sim.collapsed.get(id, false):
			if not s.has("launched"):                  # its last 3 s were on the screen: the rocket takes off
				s["launched"] = true
				if _clock - float(s.get("last3", -9.0)) < 0.5:
					moment(id, "launch")
			continue
		var owner: String = n["owner"]
		var units := float(n["units"])
		var tier := int(n.get("tier", 1))
		if owner != str(s.get("seen_owner", owner)):
			if owner != "" and not (playing.get(id, {}).get("id", "") == "CAPTURE"):
				on_capture(id, owner, str(s.get("seen_owner", "")))
		elif owner != "":
			if tier > int(s["tier"]):
				var late: float = VatScreen.Motion.dur("upgraded") if not _masked(n) and moment(id, "upgraded") else 0.0
				if late > 0.0:
					started.erase(id)                  # (GAP is between two faces: the gear goes straight on into the happy one)
				react(id, "UPGRADED", {"dur": late + float(REACT["UPGRADED"]["dur"])})
			elif tier < int(s["tier"]):
				react(id, "TIER_LOST")
			var cap: float = sim.node_cap(n)
			var attacked: bool = sim.node_under_attack(id, owner)
			if attacked and not bool(s["attacked"]):
				react(id, "UNDER_ATTACK")
			elif not attacked and bool(s["attacked"]):
				react(id, "DEFENDED")
			var drop := float(s["units"]) - units
			if attacked and cap > 0.0 and units < 0.15 * cap and float(s["units"]) >= 0.15 * cap:
				react(id, "FALLING")
			elif attacked and drop > maxf(2.0, 0.25 * float(s["units"])):
				react(id, "HEAVY")
			elif drop < -3.0 * Rules.SCALE and not attacked:  # a line came home (3+ shown units in one tick; production is far slower)
				s["pulse_t"] = _clock
				react(id, "ARRIVED")
			var full := cap > 0.0 and units >= cap - 0.01
			if full and not bool(s["full"]):
				if not _masked(n):                     # (a rival's ?? never says that it is full)
					moment(id, "full")
			s["full"] = full
			s["attacked"] = attacked
			var warned: bool = sim.is_warned(id)
			if warned and not bool(s["warned"]):
				react(id, "ALARM")
			s["warned"] = warned
			if warned:
				warned_any = true
		s["seen_owner"] = owner
		s["tier"] = tier
		s["units"] = units
	_read_events()
	if not _booted:                                   # match start: every owned screen boots its AI, one after the other
		_booted = true
		if float(sim.time) < 3.0:
			var k := 0
			for n in sim.nodes:
				if screens.has(n["id"]) and n["owner"] != "":
					_boot_at[n["id"]] = _clock + 0.6 + 0.18 * k
					k += 1
	for id in _boot_at.keys():
		if _clock >= float(_boot_at[id]):
			_boot_at.erase(id)
			react(id, "BOOT")
	if sim.over and not _ended:
		var winner := str(sim.winner)
		for n in sim.nodes:
			if n["owner"] != "":
				cds.erase("WIN|" + str(n["id"]))
				react(n["id"], "WIN" if n["owner"] == winner or (winner != "" and sim.allied(n["owner"], winner)) else "LOSE")
		_ended = true
	if _ended or warned_any:
		return
	if _clock - _last_idle >= IDLE_GAP:                # IDLE: one peek at a time anywhere, each node every 20-40 s
		for n in sim.nodes:
			var id: int = n["id"]
			if screens.has(id) and n["owner"] != "" and _clock >= float(idle_next.get(id, 0.0)) and not playing.has(id) \
					and screen_shown(id):
				var quiet := _clock - float(started.get(id, 0.0))
				var mine: bool = hud != null and n["owner"] == hud.human
				if mine and not bool(screens[id].get("bubble", false)):    # your side: a bubble and its AI's face in turn
					screens[id]["bubble"] = true
					if moment(id, "idle"):
						_last_idle = _clock
						break
				screens[id]["bubble"] = false
				if react(id, "IDLE" if quiet > IDLE_MAX else "PEEK"):
					_last_idle = _clock
					break
				_next_idle(id)


func _read_events() -> void:
	var sim = main.sim
	var ev: Array = sim.events
	if _ev_i > ev.size():
		_ev_i = 0
	while _ev_i < ev.size():
		var e: Dictionary = ev[_ev_i]
		_ev_i += 1
		match str(e.get("type", "")):
			"send":
				moment(int(e.get("from", -1)), "sent")
			"relay_fired":
				react(int(e.get("node", -1)), "RELAY_FIRED")
			"monster_launch":
				react(int(e.get("target", -1)), "MONSTER")
			"skill":
				_on_skill(e)


func _on_skill(e: Dictionary) -> void:
	## A power cast: the caster's nodes it lands on cheer, a rival's are hit (POWER_FACE: its face + corner symbol).
	var sim = main.sim
	var id := str(e.get("id", ""))
	var pf: Array = POWER_FACE.get(id, ["shocked", "", "jitter"])
	var by := str(e.get("seat", ""))
	var hit := []
	var t = e.get("target")
	var kind := str(Rules.SKILLS.get(id, {}).get("target", ""))
	var on_node := kind.find("node") >= 0 or kind.find("vat") >= 0 or kind.find("relay") >= 0 or kind.find("structure") >= 0 			or kind == "own_platform"
	if on_node and (t is int or t is float) and int(t) >= 0 and int(t) < sim.nodes.size():
		hit.append(int(t))
	if hit.is_empty() and e.get("pos") is Vector3:
		for n in sim.nodes:
			if (n["pos"] as Vector3).distance_to(e["pos"]) <= Rules.R * 2.2:
				hit.append(n["id"])
	for nid in hit:
		var owner: String = sim.nodes[nid]["owner"]
		if owner == "":
			continue
		var friendly: bool = owner == by or sim.allied(owner, by)
		var good := id in ["surge", "overdrive", "spore_burst", "superbloom", "fortify", "pivot", "relay_aegis", "anchor", "portal", "evac"]
		if friendly and good:
			react(nid, "POWER_GOOD", {"state": "happy" if pf[0] != "neutral" else "neutral", "symbol": pf[1], "anim": "hop"})
		elif not friendly:
			react(nid, "POWER_BAD", {"state": pf[0], "symbol": pf[1], "anim": pf[2]})


# ------------------------------------------------------------------ rules the screen reads (unchanged from the count panel)
func danger_tiers() -> Dictionary:
	## Every warned node -> its alarm tier: 0 the next to launch, 1 the one after, 2 the rest (by sim.drop_in, so a warned node
	## missing from the queue never jumps to red). Outside a v3 ring there is one warned node: red.
	var sim = main.sim
	var warned := []
	for n in sim.nodes:
		var id: int = n["id"]
		if not sim.collapsed.get(id, false) and sim.is_warned(id):
			warned.append([sim.drop_in(id) if sim.v3 else 0.0, id])
	warned.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out := {}
	for i in range(warned.size()):
		out[warned[i][1]] = mini(i, 2)
	return out


func upgrade_ready(id: int) -> bool:
	## Your node a double-tap would upgrade right now (Sim.can_upgrade; not while its inspector is open).
	var sim = main.sim
	if sim.collapsed.get(id, false) or (hud != null and int(hud.inspector_id) == id):
		return false
	return sim.nodes[id]["owner"] == hud.human and sim.can_upgrade(id, hud.human) == ""


func relay_ready(id: int) -> bool:
	## Your relay whose double-tap fire is available right now (off cooldown, not mid-warning, not locked, not fixed).
	var sim = main.sim
	var n: Dictionary = sim.nodes[id]
	if n["relay"] == "" or n["owner"] != hud.human or sim.collapsed.get(id, false) or sim.relay_fixed(id):
		return false
	return n["relay_cd"] <= 0.0 and n["relay_phase"] == "" and not sim.is_relay_locked(id) and not sim.relay_held(id) and not sim.relay_states(n).is_empty()


func _masked(n: Dictionary) -> bool:
	return count_text(n).begins_with("?")


func count_text(n: Dictionary) -> String:
	## What this node's count shows: the count, "?" under a rival's Fog, "??" for a rival's hidden count (the catalogue).
	var sim = main.sim
	var human: String = hud.human
	var owner: String = n["owner"]
	var masked: bool = not (owner == "" or sim.allied(owner, human) or (not Rules.hide_enemy_counts and hud.shows("rival_counts")))   # Brawl only (the old HUD badge's rule since the 0.25.2 cleanup)
	var fogged: bool = sim.node_hidden(n["id"], human) and (owner == "" or not sim.allied(owner, human))
	if fogged:
		return "?"
	if masked:
		return "??"
	var units: float = maxf(float(n["units"]) - float(n["hidden_units"]), 0.0) if n.has("hidden_units") else sim.visible_units(n, human)
	return str(Rules.shown(units))


# ------------------------------------------------------------------ the screen on the phone (taps, framing, size probes)
func _corners(id: int, cam: Camera3D) -> PackedVector2Array:
	var xf := screen_xform(id)
	var sz := screen_size(id)
	var poly := PackedVector2Array()
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		poly.append(cam.unproject_position(xf * Vector3(k.x * sz.x * 0.5, k.y * sz.y * 0.5, 0.0)))
	return poly


func screen_at(p: Vector2, cam: Camera3D) -> int:
	## The node whose screen holds screen point p (main._node_at: a tap on a screen picks its node), -1 when none; the nearest
	## screen centre wins where two overlap.
	if cam == null or not cam.is_inside_tree():
		return -1
	var best := -1
	var best_d := INF
	for id in screens:
		if not screen_shown(id):
			continue
		if Geometry2D.is_point_in_polygon(p, _corners(id, cam)):
			var d := p.distance_to(cam.unproject_position(screen_xform(id).origin))
			if d < best_d:
				best = id
				best_d = d
	return best


func screen_rect(id: int, cam: Camera3D) -> Rect2:
	## Node id's screen on the screen (px, its bounding box); empty when it has none (round 12: the build triangles sit on it).
	if cam == null or not cam.is_inside_tree() or not screen_shown(id):
		return Rect2()
	var poly := _corners(id, cam)
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


func digit_height_m() -> float:
	## m: the digit ink height on the glass of the first node with a screen (the glass is the same 2.29 m on every model).
	for id in screens:
		var sz := screen_size(id)
		if sz.y > 0.0:
			return sz.y * minf(VatScreen.DIGIT_FRAC * scale_k, VatScreen.DIGIT_MAX)
	return 0.0


func digit_pt_at(id: int, cam: Camera3D) -> float:
	## The digit height in pt on screen at node id (the glass centre +- half a digit along the glass's up).
	if not screens.has(id) or cam == null or not cam.is_inside_tree() or screen_size(id).y <= 0.0:
		return 0.0
	var xf := screen_xform(id)
	var half := screen_size(id).y * minf(VatScreen.DIGIT_FRAC * scale_k, VatScreen.DIGIT_MAX) * 0.5
	var up := xf.basis.y.normalized() * half
	var p := xf.origin
	var vp := get_viewport().get_visible_rect().size
	return (cam.unproject_position(p + up) - cam.unproject_position(p - up)).length() * UiKit.pt_per_px(vp)


func digit_pt(cam: Camera3D) -> float:
	## At the node nearest the view's aim point (what the overlay shows).
	var best := -1
	var bd := INF
	var aim: Vector3 = main.cam_target
	for n in main.sim.nodes:
		if not screens.has(n["id"]) or screen_size(n["id"]).y <= 0.0:
			continue
		var d := Vector3(n["pos"]).distance_to(aim)
		if d < bd:
			bd = d
			best = n["id"]
	return digit_pt_at(best, cam)
