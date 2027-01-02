class_name PitBackdrop
extends RefCounted
## MATCH BACKGROUND. 0.30.7 (pit-0307, Daniele 2026-12-02 Desk dec-pit-r1-scope, ALL maps): the MAP r1 DRAINING PIT in 3D (Pit3D,
## pit3d.gd: the art director's painted rock C + the goo lake, draining with the match clock, a flip and a lake colour per map)
## replaces ROUND 44 B4's painted 2D lake (crust / rim / goo tile / lake mask / screen-space goo plane, 0.25.1-0.30.6: removed,
## and with it the "painted lake ~17 pt right" offset - the pit is world geometry, centred on the map by the same camera).
## What this class still does:
##  - BACK (the Environment's background canvas, under the 3D map): one flat colour, the pit's deep shade, behind the 3D pit
##    (only seen where no rock reaches: nowhere at the Board3 camera).
##  - PIT: builds the Pit3D under the world layer (build_pit) and drives its drain from the match clock (sync).
##  - MOUNTS (the HUD's first children, under every HUD control): NEAR-L behind the send tube, NEAR-R behind the skill
##    column, the score ledge behind the timer tube, the utility keys behind SOUND / PAUSE (/ CHAT when it shows), each
##    fitted round its control's rect every frame (sync), so they follow the HUD at every size (round-12 HUD: hidden).
## On: every match with the world layer; off with --no-pit-bg or --no-world (the old sky backdrop).
## VIEW ONLY: nothing in the Sim or the protocol.

const DIR := "res://assets/art/bg44b4/"           # the HUD mounts + layout.json (the B4 pack's remaining part)
const REF := Vector2(812.0, 375.0)                # the B4 pack's reference frame (the mounts' zones are measured in it)
const BACK_COLOUR := Color(0.012, 0.010, 0.009)   # the pit's deep shade (rock C in the dark), sRGB
static var on := false

var main: Node
var hud: Node
var layout: Dictionary = {}
var back: CanvasLayer
var pit3d: Pit3D                      # the 3D draining pit (build_pit)
var _mounts: Dictionary = {}         # id -> TextureRect
var _mount_root: Control
const GOO_DROP := 5.0                 # m: (no pit) the goo surface under the lowest deck (WorldLayer.floor_y fallback)
var drop_pt := 0.0                    # (B4 only; kept for the dev PIT CHECK line) the pit is world geometry now: no screen drop
var bases_in := 0
var bases_n := 0


static func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	return Rules.world_layer and not "--no-pit-bg" in args and Pit3D.exists()


func build_pit(parent: Node3D, map_code: String) -> Pit3D:
	## The 3D draining pit at the Board3 frame centre (world origin; every 3.0 map is built round it). Returns it; its
	## full_y() is the 0:00 goo surface (WorldLayer.floor_y).
	pit3d = Pit3D.new()
	parent.add_child(pit3d)
	pit3d.build(map_code)
	return pit3d


func _tex(f: String) -> Texture2D:
	return load(DIR + f) as Texture2D


func _el(id: String) -> Dictionary:
	return (layout.get("elements", {}) as Dictionary).get(id, {})


func build_back(m: Node) -> CanvasLayer:
	## The background canvas layer (replaces Scenery's sky layer: same layer, drawn by the Environment as the background).
	main = m
	var f := FileAccess.open(DIR + "layout.json", FileAccess.READ)
	if f:
		layout = JSON.parse_string(f.get_as_text())
	back = CanvasLayer.new()
	back.layer = -50
	var c := ColorRect.new()
	c.name = "PitShade"
	c.color = BACK_COLOUR
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(c)
	m.add_child(back)
	return back


func lake_centre_px() -> Vector2:
	## Where the pit's centre (the lake's middle) is on screen now (centre_probe: LAKE centre vs the map centre).
	var cam: Camera3D = main.get("cam") if main != null else null
	if cam == null or pit3d == null:
		return Vector2(-1, -1)
	return cam.unproject_position(Vector3(pit3d.global_position.x, pit3d.full_y(), pit3d.global_position.z))


func count_inside() -> Array:
	## [platforms over the open pit floor, platforms] (dev PIT CHECK line; launched / dropped nodes left out)
	var sim = main.get("sim") if main != null else null
	if sim == null or pit3d == null:
		return [0, 0]
	var k := 0
	var n := 0
	for i in range(sim.nodes.size()):
		if sim.collapsed.has(i):
			continue
		n += 1
		if pit3d.inside(sim.nodes[i]["pos"]):
			k += 1
	bases_in = k
	bases_n = n
	return [k, n]


func sync_post() -> void:
	pass                                              # (B4's screen-space goo plane read the post chain; the 3D pit is lit)

# ------------------------------------------------------------------ the mounts under the HUD
func build_mounts(h: Node) -> void:
	hud = h
	var root: Control = h.get("root")
	if root == null:
		return
	_mount_root = Control.new()
	_mount_root.name = "PitMounts"
	_mount_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mount_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_mount_root)
	root.move_child(_mount_root, 0)                   # under every HUD control
	for id in ZONE_OF:
		var e := _el(id)
		if e.is_empty():
			continue
		var t := TextureRect.new()
		t.texture = _tex(str(e["file"]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.visible = false
		_mount_root.add_child(t)
		_mounts[id] = t
	sync()


# Each mount follows its HUD zone (Hud43.zones, the 0.25.0 HUD the B4 pack was drawn round: ui-build-43b ac44b3c). layout.json
# places them at the 812 x 375 reference with a 32.48 pt left safe inset; there the zones are Hud43.zones in pt at hud unit
# 375 / 360. A mount keeps its offset from its zone's corner and its size, in HUD units. The utility keys are laid by count
# (MUTE, PAUSE, CHAT, DEBUG right-aligned), so their backings sit on the live buttons instead.
const ZONE_OF := {"NEAR-L": "send", "NEAR-R": "skill", "MOUNT-SCORE-LEDGE": "score", "MOUNT-AI-L": "ai_l", "MOUNT-AI-MOOD-L": "ai_l",
		"MOUNT-AI-R": "ai_r", "MOUNT-AI-MOOD-R": "ai_r", "MOUNT-UTILITY-SOUND": "music_button", "MOUNT-UTILITY-PAUSE": "pause_button",
		"MOUNT-UTILITY-CHAT": "chat_button"}
const REF_INSET_L := 32.48
var _ref_zones: Dictionary = {}


func _ref_zone(z: String) -> Rect2:
	## The zone at the pack's reference, in pt (Hud43.zones' formulas, no device: unit = 375 / 360, left inset 32.48 pt).
	if _ref_zones.is_empty():
		var u := UiKit.hud_k_for(375.0) / UiKit.hud_k_for(360.0)
		var l := REF_INSET_L
		var r := REF.x
		var cy := REF.y / 2.0
		var ah := minf(Hud43.AI_PT.y, 66.0 + 2.0 - Hud43.AI_Y)
		_ref_zones = {"u": u,
			"send": Rect2(l, cy - Hud43.COL_H * u / 2.0, Hud43.SEND_W * u, Hud43.COL_H * u),
			"skill": Rect2(r - Hud43.SKILL_W * u, cy - Hud43.COL_H * u / 2.0, Hud43.SKILL_W * u, Hud43.COL_H * u),
			"score": Rect2((l + r) / 2.0 - Hud43.SCORE_PT.x * u / 2.0, 0.0, Hud43.SCORE_PT.x * u, Hud43.SCORE_PT.y * u),
			"ai_l": Rect2(l + Hud43.AI_X * u, Hud43.AI_Y * u, Hud43.AI_PT.x * u, ah * u),
			"ai_r": Rect2(r - (Hud43.AI_X + Hud43.AI_PT.x) * u, Hud43.AI_Y * u, Hud43.AI_PT.x * u, ah * u)}
	return _ref_zones.get(z, Rect2())


func _target(id: String, zones: Dictionary, upx: float) -> Rect2:
	## Where a mount goes now (global px; empty: hidden).
	var e := _el(id)
	var m: Array = e.get("pt", [0, 0, 0, 0])
	var mr := Rect2(m[0], m[1], m[2], m[3])
	var z: String = ZONE_OF[id]
	var k: float = upx / float(_ref_zones.get("u", 1.0))   # px per reference pt
	if z.ends_with("_button"):
		var b: Control = hud.get(z)
		if b == null or not b.is_visible_in_tree():
			return Rect2()
		return Rect2(b.get_global_rect().get_center() - mr.size * k / 2.0, mr.size * k)
	if not zones.has(z):
		return Rect2()
	if z == "skill":
		var d: Control = hud.get("dock")
		if d == null or not d.is_visible_in_tree():
			return Rect2()
	if z.begins_with("ai_"):                            # (the two AI screens of the old HUD are gone)
		return Rect2()
	var zr: Rect2 = zones[z]
	var ref := _ref_zone(z)
	return Rect2(zr.position + (mr.position - ref.position) * k, mr.size * k)

func sync() -> void:
	if pit3d != null and main != null:                # the drain follows the match clock
		var sim = main.get("sim")
		if sim != null:
			pit3d.set_time(float(sim.time))
	if _mount_root == null or hud == null:
		return
	if Hud12.on():                                        # round 12 (no left HUD): the pieces carry their own plates, no mounts
		_mount_root.visible = false
		return
	var vp2: Vector2 = hud.get_viewport().get_visible_rect().size
	var zones := Hud43.zones(vp2) if Hud43.on() else {}
	_ref_zone("send")
	var upx := Hud43.unit(vp2) if Hud43.on() else 1.0      # px per HUD pt now
	var o := _mount_root.get_global_rect().position
	for id in _mounts:
		var t: TextureRect = _mounts[id]
		var r := _target(id, zones, upx) if Hud43.on() else Rect2()
		if r.size.x < 2.0 or r.size.y < 2.0:
			t.visible = false
			continue
		t.position = r.position - o
		t.size = r.size
		t.visible = true
