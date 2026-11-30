class_name SendRing12
extends Control
## ROUND 12 SEND RING (Daniele 2026-11-30, NO-LEFT-HUD: "send = radial around the SOURCE node, as in the lab build"; art
## style-round-12 06-send-*): the HUD's send panel is gone; how many units go is picked on a ring of four sectors (25 / 50 / 75 /
## ALL) round the node the drag started from. The ring opens once the finger leaves the source (Rules.SEND_DEAD_ZONE_PT):
##  - finger on a sector = that share, live (the sector lights, its neon in your seat colour, its goo in your faction colour);
##    resting on it (DWELL s) keeps it when the finger moves on to the target, so ONE gesture = source -> sector -> target;
##  - let go on a target (or anywhere the normal send gesture aims) = send with the kept share (the last one used otherwise);
##  - let go ON a sector (no node under the finger) = only set the share for the next sends (no send);
##  - a node under the finger always wins over a sector lying on it (the target).
## The ring's shape follows cuts.json radial_placement_rule: a full circle, else (source near the pit's top) "near-top" opening
## down, else (near the bottom) "near-bottom" opening up. VIEW + input filter only: the send goes through main's existing path
## (node_action "send", {to, fraction}); sim, AI, online and replays are untouched. main.gd hooks marked "ROUND 12 SEND RING".

const DWELL := 0.12
const NAMES := {"25": "25%", "50": "50%", "75": "75%", "all": "ALL"}
const FRACTIONS := {"25": 0.25, "50": 0.5, "75": 0.75, "all": 1.0}
const LABEL_PT := 13.0
const SLACK_PT := 10.0                    # past the outer edge still on the sector (an overshooting finger)
# per layout: radii (pt), the art's view box round the source (pt), sectors [start, end deg (screen: 0 = right, + = down), action]
const LAYOUTS := {
	"circle": {"r": Vector2(62, 106), "view": Rect2(-107, -107, 214, 214),
			"sectors": [[-165.0, -105.0, "25"], [-75.0, -15.0, "50"], [15.0, 75.0, "75"], [105.0, 165.0, "all"]]},
	"near-top": {"r": Vector2(62, 106), "view": Rect2(-107, -1, 214, 108),
			"sectors": [[146.0, 177.0, "25"], [109.0, 140.0, "50"], [40.0, 71.0, "75"], [3.0, 34.0, "all"]]},
	"near-bottom": {"r": Vector2(72, 116), "view": Rect2(-117, -117, 234, 118),
			"sectors": [[183.0, 214.0, "25"], [220.0, 251.0, "50"], [289.0, 320.0, "75"], [326.0, 357.0, "all"]]},
}

var main: Node
var from := -1
var kind := "circle"
var centre := Vector2.ZERO
var live := ""                            # the sector under the finger now ("" = none)
var kept := ""                            # the share this gesture sends ("" = main.fraction)
var _cand := ""
var _cand_t := 0.0


var _demo := ""                           # shot helper --ring-demo=<25|50|75|all>[:<node id>]: the ring held open (no input)


func setup(m: Node) -> void:
	main = m
	name = "SendRing12"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ring-demo="):
			_demo = a.substr(12)


func _process(_dt: float) -> void:
	if _demo == "" or main.sim == null or main.cam == null:
		return
	var key := _demo.get_slice(":", 0)
	var id := int(_demo.get_slice(":", 1)) if _demo.contains(":") else -1
	if id < 0:                                        # your first node
		for n in main.sim.nodes:
			if str(n["owner"]) == str(main.HUMAN):
				id = int(n["id"])
				break
	if id < 0:
		return
	from = id
	centre = main.cam.unproject_position(main.sim.nodes[id]["pos"])
	kind = layout_for(centre, main.pit_rect(), px())
	kept = key if FRACTIONS.has(key) else ""
	live = ""
	queue_redraw()


static func key_of(f: float) -> String:
	if f >= 0.99:
		return "all"
	if f >= 0.74:
		return "75"
	if f >= 0.49:
		return "50"
	return "25"


static func layout_for(c: Vector2, bounds: Rect2, k: float) -> String:
	## cuts.json radial_placement_rule: the full circle when it stays inside the pit; else open down (near the top) or up.
	var r: float = (LAYOUTS["circle"]["r"] as Vector2).y * k
	if c.y - r < bounds.position.y:
		return "near-top"
	if c.y + r > bounds.end.y:
		return "near-bottom"
	return "circle"


static func hit(kind_: String, d: Vector2, k: float) -> String:
	## The sector at offset d (px) from the source, "" outside every sector.
	var L: Dictionary = LAYOUTS[kind_]
	var rr: Vector2 = L["r"]
	var len := d.length()
	if len < rr.x * k or len > (rr.y + SLACK_PT) * k:
		return ""
	var a := rad_to_deg(d.angle())
	for s in L["sectors"]:
		var a0: float = s[0]
		var a1: float = s[1]
		var rel := fposmod(a - a0, 360.0)
		if rel <= a1 - a0:
			return str(s[2])
	return ""


func px() -> float:
	return Hud12.px(get_viewport_rect().size) if is_inside_tree() else 1.0


func is_open() -> bool:
	return from >= 0


func fraction() -> float:
	var key := live if live != "" else kept
	return float(FRACTIONS[key]) if key != "" else float(main.fraction)


func track(f: int, screen: Vector2) -> void:
	## The finger moved during a send drag from node f.
	if not bool(main._drag_out):
		return
	var k := px()
	if from != f:
		from = f
		kept = ""
		_cand = ""
		centre = main.cam.unproject_position(main.sim.nodes[f]["pos"])
		kind = layout_for(centre, main.pit_rect(), k)
	var under: int = main._node_at(main._ground(screen), screen)
	var s := "" if under >= 0 and under != f else hit(kind, screen - centre, k)
	live = s
	var now := Time.get_ticks_msec() / 1000.0
	if s != _cand:
		_cand = s
		_cand_t = now
	elif s != "" and now - _cand_t >= DWELL:
		kept = s
	queue_redraw()


func release(f: int, screen: Vector2) -> Dictionary:
	## At the release: {"set": share} = let go on a sector (only set the share), else {"fraction": share} for the send.
	track(f, screen)
	if from < 0:
		return {"fraction": float(main.fraction)}
	if live != "":
		return {"set": float(FRACTIONS[live])}
	return {"fraction": fraction()}


func end() -> void:
	from = -1
	live = ""
	kept = ""
	_cand = ""
	queue_redraw()


func _draw() -> void:
	if from < 0 or main == null or main.sim == null:
		return
	var k := px()
	var L: Dictionary = LAYOUTS[kind]
	var sel := key_of(fraction())
	var n := "06-send-%s-%s" % [kind, sel]
	var view: Rect2 = L["view"]
	var r := Rect2(centre + view.position * k, view.size * k)
	var seat: String = str(main.HUMAN)
	var goo := Hud12.goo_of(seat, main.sim)
	Hud12.layer(self, n, r, goo, Rules.seat_color(seat))
	var rr: Vector2 = L["r"]
	var font := HudLab.bold()
	var fsz := Hud12.fs(LABEL_PT, k)
	for s in L["sectors"]:
		var mid := deg_to_rad((float(s[0]) + float(s[1])) / 2.0)
		var at := centre + Vector2(cos(mid), sin(mid)) * (rr.x + rr.y) / 2.0 * k
		var on := str(s[2]) == sel
		HudLab.text_c(self, NAMES[s[2]], at, fsz, Color(Rules.seat_color(seat).lightened(0.45), 1.0) if on else Hud12.INK, font,
				maxi(2, int(round(2.0 * k))), Color(0, 0, 0, 0.7))
