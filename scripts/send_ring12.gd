class_name SendRing12
extends Control
## ROUND 12 SEND RING (art style-round-12 06-send-*), BEHAVIOUR = THE LAB's (lab6-sendring scripts/send_ring.gd, live at /lab/;
## hotfix 0.30.2, Daniele 2026-11-30: 0.30.1 opened the ring round the SOURCE - "it must open on the TARGET vat exactly as in
## the lab"). The HUD send panel is gone; how many units go is picked INSIDE the send gesture, on a ring round the TARGET:
##  - drag from your node as today; when the finger reaches a reachable node's tap disc a ring opens round THAT node
##    (four sectors 25 / 50 / 75 / ALL);
##  - let go in the centre (or in a gap / a half ring's open side, inside the ring's reach) = the default share (ALL at match
##    start, then the last sector picked); slide out onto a sector = that share; let go anywhere else = cancel (no cone pick,
##    no flick send with the ring);
##  - another reachable node under the finger moves the ring there, with the ring open only within TAKEOVER_PT of its centre;
##  - the share about to leave shows on the ring (each sector's "-N", the centre's "-N") and on the SOURCE vat's screen
##    (VatCount.override), and the route label ("TAKE · N units · S s") sits in a pill above the ring (beside / below it when
##    the top has no room), clear of the finger - where the lab puts its pick label.
## The ring's SHAPE is the round-12 art's (cuts.json radial_placement_rule): a full circle, else "near-top" opening down, else
## "near-bottom" opening up, picked for the target's place in the pit. VIEW + input filter only: the send goes through main's
## existing path (node_action "send", {to, fraction}); sim, AI, online and replays are untouched. main.gd hooks "ROUND 12 SEND RING".

const NAMES := {"25": "25%", "50": "50%", "75": "75%", "all": "ALL"}
const FRACTIONS := {"25": 0.25, "50": 0.5, "75": 0.75, "all": 1.0}
const LABEL_PT := 13.0
const AMOUNT_PT := 12.5                   # the text floor
const SLACK_PT := 18.0                    # past the outer edge still picks (the lab's overshooting finger)
const TAKEOVER_PT := 28.0                 # with a ring open, another node takes it over only this near its centre (lab)
const EDGE_PT := 4.0
# per layout: radii (pt), the art's view box round the ring centre (pt), sectors [start, end deg (screen: 0 = right, + = down), key]
const LAYOUTS := {
	"circle": {"r": Vector2(62, 106), "view": Rect2(-107, -107, 214, 214),
			"sectors": [[-165.0, -105.0, "25"], [-75.0, -15.0, "50"], [15.0, 75.0, "75"], [105.0, 165.0, "all"]]},
	"near-top": {"r": Vector2(62, 106), "view": Rect2(-107, -1, 214, 108),
			"sectors": [[146.0, 177.0, "25"], [109.0, 140.0, "50"], [40.0, 71.0, "75"], [3.0, 34.0, "all"]]},
	"near-bottom": {"r": Vector2(72, 116), "view": Rect2(-117, -117, 234, 118),
			"sectors": [[183.0, 214.0, "25"], [220.0, 251.0, "50"], [289.0, 320.0, "75"], [326.0, 357.0, "all"]]},
}

static var last_fraction := 1.0           # the centre's share: ALL at match start (setup), then the last sector picked

var main: Node
var from := -1                            # the drag's origin (-1: no drag)
var target := -1                          # the node the ring is open on (-1: closed)
var kind := "circle"
var centre := Vector2.ZERO                # the ring's centre on screen = the TARGET node
var pick := ""                            # "out" (a release cancels), "centre" (last_fraction) or a sector key; "" = closed
var label := ""                           # main's route label while the ring is open ("TAKE · 4 units · 14 s")
var _t := 0.0
var _demo := ""                           # shot helper --ring-demo=<25|50|75|all|centre>[:<target id>[:<source id>[:own]]]


func setup(m: Node) -> void:
	main = m
	name = "SendRing12"
	last_fraction = 1.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ring-demo="):
			_demo = a.substr(12)


# ------------------------------------------------------------------ pure geometry (tests/test_send_ring12.gd)
static func key_of(f: float) -> String:
	if f >= 0.99:
		return "all"
	if f >= 0.74:
		return "75"
	if f >= 0.49:
		return "50"
	return "25"


static func layout_for(c: Vector2, bounds: Rect2, k: float) -> String:
	## cuts.json radial_placement_rule round the ring's centre (the target): the full circle when it stays inside the pit;
	## else open down (near the top) or up (near the bottom).
	var r: float = (LAYOUTS["circle"]["r"] as Vector2).y * k
	if c.y - r < bounds.position.y:
		return "near-top"
	if c.y + r > bounds.end.y:
		return "near-bottom"
	return "circle"


static func hit(kind_: String, d: Vector2, k: float) -> String:
	## At offset d (px) from the ring centre: "centre" inside the inner radius (and in a gap / the open side within reach),
	## a sector key on a sector, "out" past the outer edge + SLACK_PT (a release there cancels).
	var L: Dictionary = LAYOUTS[kind_]
	var rr: Vector2 = L["r"]
	var len := d.length()
	if len <= rr.x * k:
		return "centre"
	if len > (rr.y + SLACK_PT) * k:
		return "out"
	var a := rad_to_deg(d.angle())
	for s in L["sectors"]:
		var a0: float = s[0]
		var a1: float = s[1]
		if fposmod(a - a0, 360.0) <= a1 - a0:
			return str(s[2])
	return "centre"


static func fraction_for(p: String) -> float:
	if p == "centre":
		return last_fraction
	if FRACTIONS.has(p):
		return float(FRACTIONS[p])
	return 0.0


# ------------------------------------------------------------------ the gesture (main.gd hooks)
func px() -> float:
	return Hud12.px(get_viewport_rect().size) if is_inside_tree() else 1.0


func is_open() -> bool:
	return target >= 0


func fraction_now() -> float:
	return fraction_for(pick)


func filter_aim(aim: Dictionary, f: int, screen: Vector2, release := false) -> Dictionary:
	## main._send_aim's answer seen through the ring (the lab's rule): ring open + finger inside its reach = a send to the
	## ring's TARGET with the picked share ({"fraction"}); a send the ring did not give (cone pick, flick) = cancel;
	## hold / fail / cancel unchanged.
	track(f, screen)
	if target >= 0 and pick != "out" and pick != "":
		var out := {"kind": "send", "to": target, "fraction": fraction_now(), "ring": pick}
		if release and FRACTIONS.has(pick):
			last_fraction = float(FRACTIONS[pick])
		return out
	if str(aim.get("kind", "")) == "send":
		return {"kind": "cancel", "ring_cancel": true}
	return aim


func track(f: int, screen: Vector2) -> void:
	## The finger moved: keep the ring on its target while the finger is inside its reach, else close it and open one on the
	## node under the finger (reachable, not the origin).
	from = f
	var k := px()
	var under: int = main._node_at(main._ground(screen), screen)
	if under >= 0 and (under == f or under == target or main.sim.find_route(f, under).is_empty()):
		under = -1                                    # only ANOTHER reachable node takes the ring
	if under >= 0 and target >= 0 and \
			screen.distance_to(main.cam.unproject_position(main.sim.nodes[under]["pos"])) > TAKEOVER_PT * k:
		under = -1                                    # and with the ring open only near its middle (a sector may lie on its disc)
	if target >= 0:
		var old := pick
		pick = hit(kind, screen - centre, k)
		if pick != "out" and under < 0 and not main.sim.collapsed.get(target, false):
			if pick != old:
				_sync()
			return
		_close()
	if under < 0:
		return
	_open(under, f)
	pick = hit(kind, screen - centre, k)
	if pick == "out":                                 # opened from a badge far off the disc: the default share
		pick = "centre"
	_sync()


func _open(t: int, f: int) -> void:
	from = f
	target = t
	centre = main.cam.unproject_position(main.sim.nodes[t]["pos"])
	kind = layout_for(centre, main.pit_rect(), px())


func end() -> void:
	## The gesture is over (sent, cancelled, lost).
	_close()
	from = -1


func _close() -> void:
	target = -1
	pick = ""
	label = ""
	_sync()


func leaving() -> int:
	## The units this release would send, shown (Alpha 11 scale).
	if from < 0 or target < 0 or pick == "" or pick == "out":
		return 0
	return Rules.shown(int(floorf(float(main.sim.nodes[from]["units"]) * fraction_now())))


func _sync() -> void:
	## The source vat's screen shows the number about to leave while the ring is open (a release here sends), else its count.
	var vc = main.get("vat_count") if main else null
	if vc != null and "override" in vc:
		(vc.override as Dictionary).clear()
		if from >= 0 and target >= 0 and pick != "" and pick != "out":
			vc.override[from] = "-%d" % leaving()
		vc.sync()
	queue_redraw()


func _process(dt: float) -> void:
	if _demo != "" and main.sim != null and main.cam != null:
		_demo_hold()
	if target < 0:
		return
	_t += dt
	if _t >= 0.1:                                     # the vat still fills while you hold: the "-N" follows (10 Hz)
		_t = 0.0
		_sync()


func _demo_hold() -> void:
	## --ring-demo=<share>[:target[:source]]: the ring held open on a target (default: a node next to your first one).
	var parts := _demo.split(":")
	var f := int(parts[2]) if parts.size() > 2 else -1
	var t := int(parts[1]) if parts.size() > 1 else -1
	if f < 0:
		for n in main.sim.nodes:
			if str(n["owner"]) == str(main.HUMAN):
				f = int(n["id"])
				break
	if t < 0 and f >= 0:
		for n in main.sim.nodes:
			if int(n["id"]) != f and n.get("node_kind", "") != "junction" and not main.sim.find_route(f, int(n["id"])).is_empty():
				t = int(n["id"])
				break
	if f < 0 or t < 0:
		return
	if parts.size() > 3 and parts[3] == "own" and str(main.sim.nodes[t]["owner"]) != str(main.HUMAN):
		main.sim.nodes[t]["owner"] = main.HUMAN       # own -> own shot: the target made yours (dev helper only)
	_open(t, f)                                       # the real gesture, held: the finger on the target (or on a sector)
	var sp := centre
	for sec in LAYOUTS[kind]["sectors"]:
		if str(sec[2]) == parts[0]:
			var a := deg_to_rad((float(sec[0]) + float(sec[1])) / 2.0)
			sp = centre + Vector2(cos(a), sin(a)) * ((LAYOUTS[kind]["r"] as Vector2).x + (LAYOUTS[kind]["r"] as Vector2).y) / 2.0 * px()
	main.drag_from = f
	main._drag_out = true
	main._draw_drag(f, main._ground(sp), sp)


# ------------------------------------------------------------------ drawing
func pill_centre(sz: Vector2) -> Vector2:
	## The label pill, clear of the finger (the lab's bubble rule): above the ring; beside it (the side with room) when the top
	## has none; below as a last resort.
	var k := px()
	var ro: float = (LAYOUTS[kind]["r"] as Vector2).y * k
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2(1688, 780)
	var ins := UiKit.safe_insets(vp)
	var b := Rect2(Vector2(ins.x, ins.y), vp - Vector2(ins.x + ins.z, ins.y + ins.w)).grow(-EDGE_PT * k)
	var tries := [centre + Vector2(0, -ro - 8.0 * k - sz.y / 2.0), centre + Vector2(ro + 8.0 * k + sz.x / 2.0, 0),
			centre + Vector2(-ro - 8.0 * k - sz.x / 2.0, 0), centre + Vector2(0, ro + 8.0 * k + sz.y / 2.0)]
	for p: Vector2 in tries:
		if b.encloses(Rect2(p - sz / 2.0, sz)):
			return p
	return (tries[0] as Vector2).clamp(b.position + sz / 2.0, b.end - sz / 2.0)


func _draw() -> void:
	if target < 0 or main == null or main.sim == null or pick == "":
		return
	var k := px()
	var L: Dictionary = LAYOUTS[kind]
	var sel := key_of(fraction_now())
	var view: Rect2 = L["view"]
	var r := Rect2(centre + view.position * k, view.size * k)
	var seat: String = str(main.HUMAN)
	var neon := Rules.seat_color(seat)
	Hud12.layer(self, "06-send-%s-%s" % [kind, sel], r, Hud12.goo_of(seat, main.sim), neon)
	var rr: Vector2 = L["r"]
	var font := HudLab.bold()
	var fsz := Hud12.fs(LABEL_PT, k)
	var asz := Hud12.fs(AMOUNT_PT, k)
	var units: float = float(main.sim.nodes[from]["units"]) if from >= 0 else 0.0
	var ow := maxi(2, int(round(2.0 * k)))
	for s in L["sectors"]:
		var mid := deg_to_rad((float(s[0]) + float(s[1])) / 2.0)
		var at := centre + Vector2(cos(mid), sin(mid)) * (rr.x + rr.y) / 2.0 * k
		var on := pick == str(s[2])
		var col := Color(neon.lightened(0.45), 1.0) if on else Hud12.INK
		HudLab.text_c(self, NAMES[s[2]], at + Vector2(0, -7.0 * k), fsz, col, font, ow, Color(0, 0, 0, 0.7))
		var n := Rules.shown(int(floorf(units * float(FRACTIONS[s[2]]))))
		HudLab.text_c(self, "-%d" % n, at + Vector2(0, 8.0 * k), asz, neon.lerp(Color.WHITE, 0.5 if on else 0.2), font, ow,
				Color(0, 0, 0, 0.7))
	# the centre (the default share's zone, on the target): the count about to leave, and the share's name when it is the pick
	HudLab.text_c(self, "-%d" % leaving(), centre + Vector2(0, -8.0 * k), Hud12.fs(18.0, k), neon.lerp(Color.WHITE, 0.45), font,
			ow, Color(0, 0, 0, 0.8))
	if pick == "centre":
		HudLab.text_c(self, NAMES[key_of(last_fraction)], centre + Vector2(0, 10.0 * k), asz, Hud12.INK, font, ow, Color(0, 0, 0, 0.8))
	if label != "":
		var fs := maxi(Hud12.fs(15.0, k), 1)
		var sz := Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0 * k, 26.0 * k)
		NodeNoir.pill(self, pill_centre(sz), label, neon, Hud.UI_FONT, fs, k, HudNoir.INK)
