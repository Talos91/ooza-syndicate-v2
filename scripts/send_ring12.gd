class_name SendRing12
extends Control
## ROUND 12 SEND RING = THE LAB's SEND RING (lab6-sendring scripts/send_ring.gd, live at oozesyndicate.com/lab/), copied whole for
## hotfix 0.30.2 (Daniele 2026-11-30 on 0.30.1: the ring opened on the SOURCE vat; "the goo in the hud is very plain and the 4 tabs
## should make a full circle with the center being the same amount as previous selected" ... "(same as in the LAB)"). Shape, look,
## centre behaviour and start value are the lab's; only the hooks differ (round 12 has no send panel, so the ring is always on).
## Drag from your node as today; when the finger reaches a reachable node's tap disc a ring opens round THAT node, split into
## 25 / 50 / 75 / ALL. Let go in the centre = the default (ALL at match start, then whatever you picked last); slide out onto a
## segment = that share. Let go anywhere else = cancel (no cone pick, no flick send with the ring).
## The share about to leave shows live on the ring (centre "-24" + the pick above the ring, clear of the finger) and on the
## SOURCE vat's screen (VatCount.override).
##
## Only a VIEW + input filter: the release goes through main's existing send path (node_action "send", {to, fraction}), so AI,
## online and replays are untouched.
##
## LOOK (lab): the in-match radial's ring geometry - slices of a round ring, smoked glass, the neon tube on the outer edge in the
## player's seat colour, the picked slice lit with the accent glowing up to its rim - drawn with NodeNoir.glass / NodeNoir.neon.
##
## SIZES (pt; px = pt / UiKit.pt_per_px): the centre zone covers the target's tap disc (50..60 pt radius; lab 40..60), each segment is BAND_PT
## deep (>= 44 pt touch) and, for the narrowest layout (a 135 deg fan, 4 x 33.75 deg), >= 44 pt across at its middle. The ring
## stays inside the pit (round 12: main.pit_rect(), clear of the top band and the skill rail; the lab: the safe screen): a full
## ring when it fits, else a 3/4 ring, else a half-ring / 135 deg fan turned away from the edges (the direction closest to
## "onward", away from the source). Hit-testing allows SLACK_PT past the outer edge.
##
## 0.30.7 HOLD TO OPEN (Daniele 2026-12-02, Desk dec-send-ring: "the ring opens only if the player holds the finger on the node
## longer, not as soon as the player crosses one ... give it a little delay; if the player selects a node before the ring opens it
## sends at the last sent value"): a reachable node under the finger is only a CANDIDATE (`pending`) until the finger has RESTED on
## it for OPEN_DELAY_S (a finger faster than REST_PT_S is passing over and restarts the wait), so the nodes a drag crosses never
## open a ring. While the finger waits, the candidate grows a seat-colour charge arc round its tap disc (the readout of the delay)
## and the route + label + the source's "-N" show the quick send; a release on the candidate before the ring opens = a send at the
## last share (ALL at match start). A release on nothing (no ring, no candidate) = the CANCELLED cue at the finger (cancel_cue()).
##
## Another reachable node under the finger moves the ring there (a drag passing over a node on its way): with the ring open,
## only when the finger is within TAKEOVER_PT of that node's centre, so a segment lying over a neighbour's tap disc still picks.
##
## main.gd hooks (marked "ROUND 12 SEND RING"): created in _start_map with Hud12; filter_aim() in _draw_drag and at the release;
## end() in _end_drag. VatCount.override carries the "-24".
##
## 0.30.3 ART (Daniele 2026-11-30 approved ring geometry r01 + style r01, "so long as its clear that is 25 50 75 or all and we are
## good"): References/UI direction 2026-11-28 no-left-hud/ring-style-round-01 (locked master ring-geometry-round-01; parts copied
## 1:1 into assets/ui/hud12/ring/, 480 px = 240 pt, ring centre at the piece centre). The ring is FIXED r_in 57 / r_out 109 pt
## (cuts.json). A full ring draws the painted frame (ring-idle / ring-pick-<share>), the game pours the faction GOO into each empty
## socket (level = that sector's share: 25% fills a quarter of the socket depth, ALL fills it), tints the seat NEON (neon-outer /
## neon-centre masks) and writes 25% / 50% / 75% / ALL at 16 pt in each sector's cuts.json name box, its "-N" at 12.5 pt in the count
## box, the centre's "-N" (18 pt) and share (12.5 pt) in the centre boxes. The full art ring may open over the top band / rail (it
## only lives during a drag; its hit-test is its own): it needs only the safe screen. Where even that does not fit, the lab's
## code-drawn 3/4 / half / 135 deg fan (inside the pit) carries the same goo, labels and sizes.

const FRACTIONS := [0.25, 0.5, 0.75, 1.0]
const NAMES := ["25%", "50%", "75%", "ALL"]
const CENTRE_MIN_PT := 57.0      # the art's r_in (cuts.json ring.r_in): the centre zone covers the target's tap disc; was 50..60 (lab 40..60)
const CENTRE_MAX_PT := 57.0
const BAND_PT := 52.0            # segment depth, ring inner -> outer edge (>= 44 pt touch) = cuts.json ring.band
const ART_DIR := "res://assets/ui/hud12/ring/"
const ART_PT := 240.0            # piece canvas (pt); ring centre at its middle
const SOCKET_PT := Vector2(61.0, 105.0)   # the empty socket (goo) radii
const SOCKET_INSET_PT := 4.0     # socket edge = seam axis + 4 pt (parallel)
const ART_KEYS := ["25", "50", "75", "all"]
# the text boxes (pt from the ring centre, x, y, w, h; cuts.json sectors[i].text, centre_text)
const NAME_BOX := [Rect2(-73.7, -73.65, 30, 16), Rect2(43.7, -73.65, 30, 16), Rect2(43.7, 43.7, 30, 16), Rect2(-73.7, 43.7, 30, 16)]
const COUNT_BOX := [Rect2(-72.7, -56.2, 28, 13), Rect2(44.7, -56.2, 28, 13), Rect2(44.7, 61.2, 28, 13), Rect2(-72.7, 61.2, 28, 13)]
const CENTRE_COUNT_BOX := Rect2(-19, -17, 38, 18)
const CENTRE_SHARE_BOX := Rect2(-16, 3.5, 32, 13)
const COUNT_PT := 12.5           # the text floor (PROJECT.md UI)
const SLACK_PT := 18.0           # past the outer edge still picks the segment (an overshooting finger)
const TAKEOVER_PT := 28.0       # with a ring open, another node takes it over only this near its centre (passing through)
const OPEN_DELAY_S := 0.3        # 0.30.7: the finger rests this long on a node before its ring opens (Daniele 12-02)
const REST_PT_S := 140.0         # a finger moving faster than this (pt/s) is passing over, not resting: the wait restarts
const CUE_S := 0.6               # the CANCELLED cue's life at the release point
const EDGE_PT := 4.0             # kept clear of the safe screen edge
const GAP_PT := 3.0              # the dark seam between segments
const LABEL_PT := 16.0
const BUBBLE_PT := 18.0
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")

static var last_fraction := 1.0  # the centre's share: ALL at match start (setup), then the last segment picked

var main: Node
var from := -1                   # the drag's origin (-1: no drag)
var target := -1                 # the node the ring is open on (-1: closed)
var lay := {}                    # layout(): {"c", "r_in", "r_out", "a0", "span"} in px
var pick := -1                   # -1 outside (cancel), 0 centre (last_fraction), 1..4 = FRACTIONS[pick - 1]
var bounds := Rect2()            # the pit (inside the safe screen) in px a fan keeps inside
var screen_bounds := Rect2()     # the safe screen in px: the painted full ring keeps inside it
var ppx := 1.0                   # px per pt
var _t := 0.0
var pending := -1                # 0.30.7: the node under the finger whose ring waits for the rest (-1: none)
var rest_t := 0.0                # s the finger has rested on `pending`
var finger := Vector2(-1, -1)    # the last finger point (screen px) and its time, for the rest speed
var _finger_ms := 0
var cue_t := -1.0                # the CANCELLED cue: s since the release (-1: none)
var cue_at := Vector2.ZERO
var _demo := ""                  # shot helper --ring-demo=<25|50|75|all|centre>:<target>:<source>[:own[:last share]]


func setup(m: Node) -> void:
	main = m
	name = "SendRing12"
	last_fraction = 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ring-demo="):
			_demo = a.substr(12)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# ------------------------------------------------------------------ pure geometry (tests/test_send_ring.gd)
static func seg_angles(l: Dictionary, i: int) -> Vector2:
	## Segment i (0..3) as [a0, a1] radians, screen space (0 = right, + = clockwise).
	var w: float = float(l["span"]) / 4.0
	return Vector2(float(l["a0"]) + w * i, float(l["a0"]) + w * (i + 1))


static func _arc_margin(c: Vector2, r: float, a0: float, span: float, b: Rect2) -> float:
	## The smallest distance from the outer arc (and the label ring) to the bounds' edges; < 0 = it crosses an edge.
	var steps := maxi(8, int(ceil(span / deg_to_rad(5.0))))
	var worst := INF
	for k in range(steps + 1):
		var a := a0 + span * float(k) / steps
		var p := c + Vector2(cos(a), sin(a)) * r
		worst = minf(worst, minf(minf(p.x - b.position.x, b.end.x - p.x), minf(p.y - b.position.y, b.end.y - p.y)))
	return worst


static func layout(c: Vector2, r_in: float, r_out: float, b: Rect2, prefer: float, avoid: Array = [], near := 0.0) -> Dictionary:
	## The ring round screen point c: a full ring when it fits inside b, else a 3/4 ring, else a half-ring fan, else a 135 deg
	## fan (a pit corner); a partial ring turns to the fitting direction closest to `prefer` (radians; onward = away from the
	## source). Nothing fits: the 135 deg fan with the most room. avoid (interface round 8) = other machines' middles: a direction whose
	## segments' middles all stay `near` px clear of them wins, or a drag into that segment would jump to the machine below it.
	if not avoid.is_empty():
		for clear in [true, false]:
			var got := _layout_in(c, r_in, r_out, b, prefer, avoid if clear else [], near)
			if not clear or bool(got.get("fits", false)):
				got.erase("fits")
				return got
	var out := _layout_in(c, r_in, r_out, b, prefer, [], 0.0)
	out.erase("fits")
	return out


static func _layout_in(c: Vector2, r_in: float, r_out: float, b: Rect2, prefer: float, avoid: Array, near: float) -> Dictionary:
	var l := {"c": c, "r_in": r_in, "r_out": r_out, "a0": -PI, "span": TAU}
	if _arc_margin(c, r_out, -PI, TAU, b) >= 0.0:
		l["fits"] = true
		return l
	var best_span := PI * 0.75
	var best_a0 := prefer - PI / 2.0
	var best_m := -INF
	for span: float in [PI * 1.5, PI, PI * 0.75]:
		var found := false
		var best_off := INF
		for k in range(48):                           # 7.5 deg steps
			var d := float(k) * TAU / 48.0
			var a0 := d - span / 2.0
			var mg := _arc_margin(c, r_out, a0, span, b)
			if mg >= 0.0:
				var blocked := false
				for i in range(4 if not avoid.is_empty() else 0):
					var m := c + Vector2.from_angle(a0 + span * (i + 0.5) / 4.0) * (r_in + r_out) / 2.0
					for q: Vector2 in avoid:
						blocked = blocked or m.distance_to(q) < near
				if blocked:
					continue
				var off := absf(angle_difference(d, prefer))
				if off < best_off:
					best_off = off
					l["a0"] = a0
					l["span"] = span
					found = true
			elif span == PI * 0.75 and mg > best_m:
				best_m = mg
				best_a0 = a0
		if found:
			l["fits"] = true
			return l
	l["a0"] = best_a0
	l["span"] = best_span
	return l


static func hit(l: Dictionary, p: Vector2, slack: float) -> int:
	## -1 = outside (a release cancels), 0 = the centre or a fan's open side (the default share), 1..4 = a segment.
	var v: Vector2 = p - (l["c"] as Vector2)
	var r := v.length()
	if r <= float(l["r_in"]):
		return 0
	if r > float(l["r_out"]) + slack:
		return -1
	var span: float = l["span"]
	var rel := wrapf(v.angle() - float(l["a0"]), 0.0, TAU)
	if rel >= span - 0.0001 and span < TAU - 0.001:
		return 0                                      # a fan's open side, inside the ring's reach: still the default
	return 1 + mini(3, int(rel / (span / 4.0)))


static func fraction_for(p: int) -> float:
	if p == 0:
		return last_fraction
	if p >= 1 and p <= 4:
		return FRACTIONS[p - 1]
	return 0.0


static func seg_size_pt(l: Dictionary, pt_px: float) -> Dictionary:
	## A segment's touch size in pt: depth (inner -> outer edge) and the chord across its middle radius.
	var r_mid := (float(l["r_in"]) + float(l["r_out"])) / 2.0
	var w: float = float(l["span"]) / 4.0
	var depth := (float(l["r_out"]) - float(l["r_in"])) * pt_px
	var chord := 2.0 * r_mid * sin(w / 2.0) * pt_px
	return {"depth": depth, "chord": chord, "min": minf(depth, chord)}


static func radii(tap_r_px: float, ppx_: float) -> Vector2:
	## (r_in, r_out) in px: the centre covers the target's tap disc (40..60 pt), BAND_PT of segment outside it.
	var r_in := clampf(tap_r_px + 4.0 * ppx_, CENTRE_MIN_PT * ppx_, CENTRE_MAX_PT * ppx_)
	return Vector2(r_in, r_in + BAND_PT * ppx_)


# ------------------------------------------------------------------ the gesture (main.gd hooks)
func is_open() -> bool:
	return target >= 0


func fraction_now() -> float:
	return fraction_for(pick)


func filter_aim(aim: Dictionary, f: int, screen: Vector2, release := false) -> Dictionary:
	## main._send_aim's answer, seen through the ring: ring open + finger inside it = a send to the ring's target with the
	## picked share ({"fraction"}); a send the ring did not give (cone pick, flick) = cancel; hold / fail / cancel unchanged.
	track(f, screen)
	if target >= 0 and pick >= 0:
		var out := {"kind": "send", "to": target, "fraction": fraction_now(), "ring": pick}
		if release and pick >= 1:
			last_fraction = FRACTIONS[pick - 1]
		return out
	if target < 0 and pending >= 0:                   # 0.30.7: on a node whose ring has not opened yet = the quick send (last share)
		return {"kind": "send", "to": pending, "fraction": last_fraction, "ring": -2}
	if str(aim.get("kind", "")) == "send":
		return {"kind": "cancel", "ring_cancel": true}
	if str(aim.get("kind", "")) == "fail":            # 0.30.7: a cone's "no node that way" is a release on nothing = cancel;
		var u: int = main._node_at(main._ground(screen), screen)   # NO ROUTE stays for the node under the finger
		if u < 0 or u != int(aim.get("to", -1)):
			return {"kind": "cancel", "ring_cancel": true}
	return aim


func track(f: int, screen: Vector2) -> void:
	## The finger moved: keep the ring on its target while the finger is inside it, else close it and open one on the node
	## under the finger (reachable, not the origin).
	from = f
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2(844, 390)
	var now := Time.get_ticks_msec()
	if finger.x >= 0.0 and screen != finger:          # 0.30.7: the finger's speed since its last point; fast = passing over
		var secs := maxf(float(now - _finger_ms) / 1000.0, 1.0 / 120.0)
		if screen.distance_to(finger) / secs * UiKit.pt_per_px(vp) > REST_PT_S:
			rest_t = 0.0
	if screen != finger:
		finger = screen
		_finger_ms = now
	ppx = 1.0 / maxf(UiKit.pt_per_px(vp), 0.01)
	var ins := UiKit.safe_insets(vp)
	bounds = Rect2(Vector2(ins.x, ins.y), vp - Vector2(ins.x + ins.z, ins.y + ins.w)).grow(-EDGE_PT * ppx)
	screen_bounds = bounds
	if main.has_method("pit_rect"):                   # round 12: the pit (clear of the top band and the rail), inside the safe screen
		bounds = bounds.intersection(main.pit_rect().grow(-EDGE_PT * ppx))
	var under: int = main._node_at(main._ground(screen), screen)
	if under >= 0 and (under == f or under == target or main.sim.find_route(f, under).is_empty()):
		under = -1                                    # only ANOTHER reachable node takes the ring away,
	if under >= 0 and target >= 0 and 			screen.distance_to(main.cam.unproject_position(main.sim.nodes[under]["pos"])) > TAKEOVER_PT * ppx:
		under = -1                                    # and with the ring open only near its middle (a segment may lie on its disc)
	if target >= 0:
		var old := pick
		pick = hit(lay, screen, SLACK_PT * ppx)
		if pick >= 0 and under < 0 and not main.sim.collapsed.get(target, false):
			if pick != old:
				_sync()
			return
		_close()
	if under != pending:                              # 0.30.7: a new candidate (or none) starts the rest from zero
		pending = under
		rest_t = 0.0
		_sync()
	if under < 0 or rest_t < OPEN_DELAY_S:
		return
	_open(under, f, screen)


func _open(under: int, f: int, screen: Vector2) -> void:
	## The finger rested on `under` long enough: the ring opens round it.
	var c: Vector2 = main.cam.unproject_position(main.sim.nodes[under]["pos"])
	var rr := radii(_tap_r_px(under), ppx)
	var o: Vector2 = main.cam.unproject_position(main.sim.nodes[f]["pos"])
	var fit := maxf(rr.y, 116.0 * ppx) if HudI5.on() else rr.y   # Astra's ring is 120 pt: whole on the screen (EDGE_PT is 4)
	if art_on() and _arc_margin(c, fit, -PI, TAU, screen_bounds) >= 0.0:
		lay = {"c": c, "r_in": rr.x, "r_out": rr.y, "a0": -PI, "span": TAU}   # the painted full ring: the safe screen is enough
	else:
		var others := []
		if HudI5.on():
			for n in main.sim.nodes:
				if int(n["id"]) != under and int(n["id"]) != f and not main.sim.collapsed.get(n["id"], false):
					others.append(main.cam.unproject_position(n["pos"]))
		lay = layout(c, rr.x, fit, bounds, (c - o).angle(), others, (TAKEOVER_PT + 2.0) * ppx)
		lay["r_out"] = rr.y
	target = under
	pending = -1
	pick = hit(lay, screen, SLACK_PT * ppx)
	if pick < 0:                                      # opened by a badge far off the disc: the default share
		pick = 0
	_sync()


func end() -> void:
	## The gesture is over (sent, cancelled, lost).
	pending = -1
	rest_t = 0.0
	finger = Vector2(-1, -1)
	_close()
	from = -1


func cancel_cue(at: Vector2) -> void:
	## 0.30.7: a drag released on nothing - the short CANCELLED cue at the finger (main's release, kind "cancel").
	cue_at = at
	cue_t = 0.0
	queue_redraw()


func _close() -> void:
	target = -1
	pick = -1
	lay = {}
	_sync()


func _tap_r_px(id: int) -> float:
	## main._node_at's tap disc (R + 2.5 m on a phone) on screen: its longer axis, so a finger entering it lands in the centre.
	var cam: Camera3D = main.cam
	var c: Vector3 = main.sim.nodes[id]["pos"]
	var m: float = Rules.R + (2.5 if main.mobile else 1.0)
	var p0 := cam.unproject_position(c)
	var right := cam.global_transform.basis.x
	var fwd := Vector3(right.z, 0.0, -right.x).normalized()
	return maxf(cam.unproject_position(c + right * m).distance_to(p0), cam.unproject_position(c + fwd * m).distance_to(p0))


func leaving() -> int:
	## The units this release would send, shown (Alpha 11 scale) - the main label's own count.
	if from < 0 or target < 0 or pick < 0:
		return 0
	return Rules.shown(int(floorf(float(main.sim.nodes[from]["units"]) * fraction_now())))


func _sync() -> void:
	## The source vat's screen shows the number about to leave while the ring is open (a release here sends), else its count.
	var vc = main.get("vat_count") if main else null
	if vc != null and "override" in vc:
		(vc.override as Dictionary).clear()
		if from >= 0 and target >= 0 and pick >= 0:
			vc.override[from] = "-%d" % leaving()
		elif from >= 0 and target < 0 and pending >= 0:   # 0.30.7: the quick send's count while the ring waits
			vc.override[from] = "-%d" % Rules.shown(int(floorf(float(main.sim.nodes[from]["units"]) * last_fraction)))
		vc.sync()
	queue_redraw()


func _process(dt: float) -> void:
	if _demo != "" and main.sim != null and main.cam != null:
		_demo_hold()
	if cue_t >= 0.0:                                  # the CANCELLED cue fades out
		cue_t += dt
		if cue_t > CUE_S:
			cue_t = -1.0
		queue_redraw()
	if target < 0 and pending >= 0 and from >= 0:     # 0.30.7: the finger rests on a candidate (no motion events while still)
		rest(dt)
		return
	if target < 0:
		return
	_t += dt
	if _t >= 0.1:                                     # the vat still fills while you hold: the "-24" follows (10 Hz)
		_t = 0.0
		_sync()


func rest(dt: float) -> void:
	## The rest clock (from _process; tests call it with a fixed dt): once the finger has rested OPEN_DELAY_S on the candidate, the
	## ring opens through main._draw_drag (track) so the route, label and source count move onto it at once.
	if target >= 0 or pending < 0 or from < 0:
		return
	rest_t += dt
	queue_redraw()
	if rest_t >= OPEN_DELAY_S and main.cam != null and main.sim != null and finger.x >= 0.0:
		main._draw_drag(from, main._ground(finger), finger)


func _demo_hold() -> void:
	## Shots: --ring-demo=<25|50|75|all|centre>:<target>:<source>[:own[:<last share>]] holds the real gesture - the finger on the
	## target (centre) or on that segment's middle, through main._draw_drag (route ribbon, label, ring). ":own" makes the target
	## yours first; <last share> (e.g. 0.75) = the centre's remembered pick.
	var parts := _demo.split(":")
	if parts.size() < 3:
		return
	var t := int(parts[1])
	var f := int(parts[2])
	if parts.size() > 3 and parts[3] == "own" and str(main.sim.nodes[t]["owner"]) != str(main.HUMAN):
		main.sim.nodes[t]["owner"] = main.HUMAN
	if parts.size() > 4 and float(parts[4]) > 0.0:
		last_fraction = float(parts[4])
	var c: Vector2 = main.cam.unproject_position(main.sim.nodes[t]["pos"])
	var sp := c
	var i := ["25", "50", "75", "all"].find(parts[0])
	if i >= 0 and target == t and not lay.is_empty():
		var a := seg_angles(lay, i)
		var mid := (a.x + a.y) / 2.0
		sp = c + Vector2(cos(mid), sin(mid)) * (float(lay["r_in"]) + float(lay["r_out"])) / 2.0
	main.drag_from = f
	main._drag_out = true
	main._draw_drag(f, main._ground(sp), sp)


# ------------------------------------------------------------------ drawing
func _slice(c: Vector2, ri: float, ro: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := maxi(4, int(ceil((a1 - a0) / deg_to_rad(5.0))))
	for k in range(steps + 1):
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * ro)
	for k in range(steps, -1, -1):
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * ri)
	return pts


func _arc(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := maxi(4, int(ceil((a1 - a0) / deg_to_rad(5.0))))
	for k in range(steps + 1):
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _text(p: Vector2, s: String, size_pt: float, col: Color) -> void:
	var fs := int(ceil(size_pt * ppx - 0.01))           # never under the size (16 pt labels, 12.5 pt floor)
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var asc := FONT.get_ascent(fs)
	var desc := FONT.get_descent(fs)
	var at := p + Vector2(-w / 2.0, (asc - desc) / 2.0)
	draw_string_outline(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(fs * 0.22)), Color(0, 0, 0, 0.85))
	draw_string(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func art_on() -> bool:
	return ResourceLoader.exists(ART_DIR + "ring-idle.png")


static var _art := {}


static func art(n: String) -> Texture2D:
	if not _art.has(n):
		var p := ART_DIR + n + ".png"
		_art[n] = load(p) if ResourceLoader.exists(p) else null
	return _art[n]


func _goo_slice(c: Vector2, a0: float, a1: float, r0: float, r1: float) -> PackedVector2Array:
	## A socket's goo from r0 to r1 (px): the socket's edges run parallel to the seam axes, SOCKET_INSET_PT off them.
	var ins := SOCKET_INSET_PT * ppx
	var pts := PackedVector2Array()
	var e0 := a0 + asin(clampf(ins / r1, 0.0, 1.0))
	var e1 := a1 - asin(clampf(ins / r1, 0.0, 1.0))
	pts.append_array(_arc(c, r1, e0, e1))
	var f0 := a0 + asin(clampf(ins / r0, 0.0, 1.0))
	var f1 := a1 - asin(clampf(ins / r0, 0.0, 1.0))
	var inner := _arc(c, r0, f0, f1)
	inner.reverse()
	pts.append_array(inner)
	return pts


func _goo(c: Vector2, a: Vector2, i: int, goo: Color, on_it: bool, r_lo: float, r_hi: float) -> void:
	## The faction goo in sector i's empty socket, its level = that sector's share (25% = a quarter of the socket depth, ALL =
	## full): the amount reads as a fill before the word is read. The picked sector's goo glows; the surface gets a lit meniscus.
	var top := lerpf(r_lo, r_hi, float(FRACTIONS[i]))
	var poly := _goo_slice(c, a.x, a.y, r_lo, top)
	var gc := PackedColorArray()
	for q in poly:
		var u := clampf(((q - c).length() - r_lo) / maxf(r_hi - r_lo, 1.0), 0.0, 1.0)
		var base := goo.darkened(0.35).lerp(goo, u)
		gc.append(Color(base, 0.95 if on_it else (0.45 if pick >= 1 else 0.62)))   # a pick dims the others
	draw_polygon(NodeNoir.clean(poly), gc)
	var ins := SOCKET_INSET_PT * ppx
	var lip := _arc(c, top, a.x + asin(clampf(ins / top, 0.0, 1.0)), a.y - asin(clampf(ins / top, 0.0, 1.0)))
	draw_polyline(lip, Color(goo.lightened(0.45), 0.95 if on_it else 0.6), (2.0 if on_it else 1.25) * ppx, true)


func _lit_socket(c: Vector2, a: Vector2, accent: Color, r_lo: float, r_hi: float) -> void:
	## The picked sector reads at a glance (style r01's pick is only a brighter brass edge): the whole socket takes a seat-colour
	## wash and a lit seat-neon rim.
	var poly := _goo_slice(c, a.x, a.y, r_lo, r_hi)
	draw_colored_polygon(NodeNoir.clean(poly), Color(accent, 0.16))
	var loop := poly.duplicate()
	loop.append(poly[0])
	NodeNoir.neon(self, loop, accent, 1.5 * ppx, 0.6, 0.9)


func _text_box(box_pt: Rect2, s: String, size_pt: float, col: Color) -> void:
	## s centred in a cuts.json text box (pt from the ring centre).
	var c: Vector2 = lay["c"]
	_text(c + box_pt.get_center() * ppx, s, size_pt, col)


func _draw() -> void:
	if cue_t >= 0.0:
		_draw_cue()
	if target < 0 and pending >= 0 and from >= 0 and main.sim != null:
		_draw_charge()
	if target < 0 or lay.is_empty():
		return
	var accent := Rules.seat_color(main.HUMAN)              # neon = seat colour
	var goo: Color = Hud12.goo_of(str(main.HUMAN), main.sim) if main.sim != null else accent   # goo = faction colour
	var c: Vector2 = lay["c"]
	var ri: float = lay["r_in"]
	var ro: float = lay["r_out"]
	var units: float = float(main.sim.nodes[from]["units"]) if from >= 0 else 0.0
	var full_art: bool = art_on() and is_equal_approx(float(lay["span"]), TAU)
	if full_art:
		_draw_art(c, accent, goo, units)
	else:
		_draw_fan(c, ri, ro, accent, goo, units)
	_bubble(accent)


func _draw_art(c: Vector2, accent: Color, goo: Color, units: float) -> void:
	## The painted ring (style r01): frame + empty sockets, the picked state's own piece, then the goo, the neon, the words.
	if HudI5.on():                                   # TEST (--hud-i5): Astra's flat shapes
		HudI5.draw_send(self, c, accent, goo, units)
		return
	var sz := ART_PT * ppx
	var r := Rect2(c - Vector2(sz, sz) / 2.0, Vector2(sz, sz))
	var n: String = ("ring-pick-" + str(ART_KEYS[pick - 1])) if pick >= 1 and pick <= 4 else "ring-idle"
	var t := art(n)
	if t == null:
		t = art("ring-idle")
	draw_texture_rect(t, r, false)
	for i in range(4):
		_goo(c, seg_angles(lay, i), i, goo, pick == i + 1, SOCKET_PT.x * ppx, SOCKET_PT.y * ppx)
	var no := art("neon-outer")
	if no != null:
		draw_texture_rect(no, r, false, Color(accent, 0.55))
	var nc := art("neon-centre")
	if nc != null:
		draw_texture_rect(nc, r, false, Color(accent, 1.0 if pick == 0 else 0.4))
	if pick >= 1:                                         # the picked sector's tube lit along the outer groove
		var a := seg_angles(lay, pick - 1)
		_lit_socket(c, a, accent, SOCKET_PT.x * ppx, SOCKET_PT.y * ppx)
		var gap := 2.0 * ppx / (107.5 * ppx)
		NodeNoir.neon(self, _arc(c, 107.5 * ppx, a.x + gap, a.y - gap), accent, 2.0 * ppx, 0.9)
	for i in range(4):
		var on_it := pick == i + 1
		var cnt := Rules.shown(int(floorf(units * FRACTIONS[i])))
		_text_box(NAME_BOX[i], NAMES[i], LABEL_PT, Color.WHITE if on_it else Color(1, 1, 1, 0.92))
		_text_box(COUNT_BOX[i], "-%d" % cnt, COUNT_PT, accent.lerp(Color.WHITE, 0.6 if on_it else 0.35))
	_text_box(CENTRE_COUNT_BOX, "-%d" % leaving(), BUBBLE_PT, accent.lerp(Color.WHITE, 0.45))
	_text_box(CENTRE_SHARE_BOX, _share_name(fraction_for(0)), COUNT_PT, Color(1, 1, 1, 0.95 if pick == 0 else 0.7))


func _draw_fan(c: Vector2, ri: float, ro: float, accent: Color, goo: Color, units: float) -> void:
	## No room for the full ring (a pit edge / corner): the lab's code-drawn 3/4 / half / 135 deg fan, same sizes, same goo and words.
	if HudI5.on():                                   # TEST (--hud-i5): Astra's narrow sectors
		HudI5.draw_send_fan(self, c, accent, goo, units)
		return
	var gap := GAP_PT * ppx / ((ri + ro) / 2.0)        # the seam, radians at the middle radius
	for i in range(4):
		var a := seg_angles(lay, i)
		var on_it := pick == i + 1
		var poly := _slice(c, ri, ro, a.x + gap / 2.0, a.y - gap / 2.0)
		NodeNoir.glass(self, poly, 0.9, Color(accent, 0.0))
		_goo(c, a, i, goo, on_it, ri + 4.0 * ppx, ro - 4.0 * ppx)
		if on_it:
			_lit_socket(c, a, accent, ri + 4.0 * ppx, ro - 4.0 * ppx)
		var edge := poly.duplicate()
		edge.append(poly[0])
		draw_polyline(edge, Color(accent, 0.3), 1.0 * ppx, true)
		NodeNoir.neon(self, _arc(c, ro - 1.5 * ppx, a.x + gap / 2.0, a.y - gap / 2.0), accent, (3.0 if on_it else 2.0) * ppx,
				0.9 if on_it else 0.25)
		var m := (a.x + a.y) / 2.0
		var lp := c + Vector2(cos(m), sin(m)) * (ri + ro) / 2.0
		var n := Rules.shown(int(floorf(units * FRACTIONS[i])))
		_text(lp + Vector2(0, -7.0 * ppx), NAMES[i], LABEL_PT, Color.WHITE if on_it else Color(1, 1, 1, 0.92))
		_text(lp + Vector2(0, 10.0 * ppx), "-%d" % n, COUNT_PT, accent.lerp(Color.WHITE, 0.6 if on_it else 0.35))
	NodeNoir.neon(self, _arc(c, ri, 0.0, TAU), accent, (2.5 if pick == 0 else 1.5) * ppx, 0.9 if pick == 0 else 0.3)
	_text(c + Vector2(0, -8.0 * ppx), "-%d" % leaving(), BUBBLE_PT, accent.lerp(Color.WHITE, 0.45))
	_text(c + Vector2(0, 10.0 * ppx), _share_name(fraction_for(0)), COUNT_PT, Color(1, 1, 1, 0.95 if pick == 0 else 0.7))


func _draw_charge() -> void:
	## 0.30.7: the candidate's ring is charging - a seat-colour arc grows round its tap disc over OPEN_DELAY_S, with the quick
	## send's share above it ("ALL" / "75%": what a release now sends).
	var accent := Rules.seat_color(main.HUMAN)
	var c: Vector2 = main.cam.unproject_position(main.sim.nodes[pending]["pos"])
	var k := clampf(rest_t / OPEN_DELAY_S, 0.0, 1.0)
	var r := CENTRE_MIN_PT * ppx * 0.82
	draw_arc(c, r, 0.0, TAU, 48, Color(accent, 0.25), 2.0 * ppx, true)
	if k > 0.0:
		NodeNoir.neon(self, _arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * k), accent, 2.5 * ppx, 0.9)
	_text(c + Vector2(0, -r - 10.0 * ppx), _share_name(last_fraction), COUNT_PT, Color(1, 1, 1, 0.95))


func _draw_cue() -> void:
	## 0.30.7: CANCELLED at the release point - a warn-colour X in a ring that shrinks and fades, the word above it.
	var k := clampf(cue_t / CUE_S, 0.0, 1.0)
	var a := 1.0 - k * k
	var col := Color(Rules.state_color("warn"), a)
	var r := (22.0 - 8.0 * k) * ppx
	draw_arc(cue_at, r, 0.0, TAU, 32, col, 2.5 * ppx, true)
	var d := r * 0.5
	draw_line(cue_at + Vector2(-d, -d), cue_at + Vector2(d, d), col, 3.0 * ppx, true)
	draw_line(cue_at + Vector2(-d, d), cue_at + Vector2(d, -d), col, 3.0 * ppx, true)
	_text(cue_at + Vector2(0, -r - 12.0 * ppx - 6.0 * ppx * k), "CANCELLED", LABEL_PT, Color(1, 1, 1, a))


func _share_name(f: float) -> String:
	return "ALL" if f >= 0.999 else "%d%%" % int(round(f * 100.0))


func bubble_rect() -> Rect2:
	## The pick, clear of the finger: above the ring; beside it (the side with room) when the top has none; below as a last resort.
	var s := "SEND %d · %s" % [leaving(), _share_name(fraction_now())]
	var fs := int(round(BUBBLE_PT * ppx))
	var sz := Vector2(FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0 * ppx, 30.0 * ppx)
	var c: Vector2 = lay["c"]
	var ro: float = lay["r_out"]
	var tries := [c + Vector2(-sz.x / 2.0, -ro - 8.0 * ppx - sz.y), c + Vector2(ro + 8.0 * ppx, -sz.y / 2.0),
			c + Vector2(-ro - 8.0 * ppx - sz.x, -sz.y / 2.0), c + Vector2(-sz.x / 2.0, ro + 8.0 * ppx)]
	for b: Rect2 in [bounds, screen_bounds]:          # the pit first; the safe screen when the painted ring opened over the band
		for p in tries:
			if HudI5.on() and HudI5.on_number(main, Rect2(p, sz)):
				continue
			if b.encloses(Rect2(p, sz)):
				return Rect2(p, sz)
	var r := Rect2(tries[0], sz)
	r.position = r.position.clamp(bounds.position, bounds.end - sz)
	return r


func _bubble(accent: Color) -> void:
	var r := bubble_rect()
	if HudI5.on():
		HudI5.piece(self, "hint-bar", r, ppx / 3.0)
		_text(r.get_center(), "SEND %d · %s" % [leaving(), _share_name(fraction_now())], BUBBLE_PT, HudP1.INK)
		return
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	NodeNoir.glass(self, pts, 0.92, Color(accent, 0.18))
	var loop := pts.duplicate()
	loop.append(pts[0])
	NodeNoir.neon(self, loop, accent, 1.5 * ppx, 0.6)
	_text(r.get_center(), "SEND %d · %s" % [leaving(), _share_name(fraction_now())], BUBBLE_PT, Color.WHITE)
