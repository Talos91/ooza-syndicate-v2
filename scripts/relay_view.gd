class_name RelayView
extends Node3D
## RELAY V2 - the relay redo (Alpha 22; Skin Designer's build_relay_v2.py, approved by Daniele 2026-09-28: "they
## good" / "implement them (remember the tutorial gets touched too)"). Every number: Rules' RELAY V2 block, from
## Models/2.0/structures_2_1/relay_v2.json.
##  - BUTTON: one standard platform per relay (Relay_Button_<Kind>_v2) off the rim, in the middle of the widest gap
##    between the node's bridges; its "Button" empty is a second tap target for the relay node (main.gd RELAY V2
##    blocks; Daniele: "the tap target should be both the button or the whole node, as relays activate with double
##    tap anyway"): a double-tap on it or on the node fires the relay, a tap selects / inspects / sends from the node
##    as before. The node centre holds the structure. A gap under 51.9 deg moves the
##    pad out to CLEAR / sin(gap / 2) and stretches the child "Strut" back under the rim; "Glyph" faces the viewer.
##  - MECHANISM: Relay_Retract_v2 / Relay_Gate_<Kind>_v2 in place of a straight pier of every relay bridge, the
##    *_Pylons_v2 version (no pier) on a leaned / longer / plaza pier (MapBuilder.build3).
##  - RELAY DECKS: Deck_<Kind>_v2 on relay bridges (flat decks; the maps have no raised relay deck).
##  - GHOSTS: Deck_Ghost_<Kind>_v2 (+ Pier_Ghost_v2 on a rotation's own pier) where the bridge WILL be - a deck that
##    is not there now and appears on the relay's next state (rotation's next heading, the switch's inactive
##    bridge, the remote target, the retract's extended length). This node shows them, live, every frame: each kind in its
##    own ghost hue (v2g: Rules.RELAY_GHOST_COLORS - never an owner / state colour), brighter while the relay's warning runs, hidden while the real deck
##    moves in, once it is there, or when an end has dropped. Never batched (MapBatch never sees them).
##  - LINK: a remote relay's glowing arc from its button to the receiver masts on each far bridge it drives (add_link).
## Placement and hit testing are static helpers (main.gd, tests/phone_fit.gd, tests/test_maps4.gd use them).

const BUTTON := {"rotation": "Relay_Button_Rotation_v2", "retract": "Relay_Button_Retract_v2",
		"switch": "Relay_Button_Switch_v2", "remote": "Relay_Button_Remote_v2"}
const GATE := {"rotation": "Relay_Gate_Rotation_v2", "retract": "Relay_Retract_v2",
		"switch": "Relay_Gate_Switch_v2", "remote": "Relay_Gate_Remote_v2"}
const DECK := {"rotation": "Deck_Rotation_v2", "retract": "Deck_Retract_v2",
		"switch": "Deck_Switch_v2", "remote": "Deck_Remote_v2"}
const GHOST := {"rotation": "Deck_Ghost_Rotation_v2", "retract": "Deck_Ghost_Retract_v2",
		"switch": "Deck_Ghost_Switch_v2", "remote": "Deck_Ghost_Remote_v2"}
const PIER_GHOST := {"rotation": "Pier_Ghost_Rotation_v2", "retract": "Pier_Ghost_Retract_v2",
		"switch": "Pier_Ghost_Switch_v2", "remote": "Pier_Ghost_Remote_v2"}   # v2g; Pier_Ghost_v2: the violet fallback
const STRUT_BASE := Rules.R - 0.5 - 0.1   # strut scale.x = dist - PAD_R - (R - 0.5) + 0.1 (json placement)
const GATE_PYLONS := {"rotation": "Relay_Gate_Rotation_Pylons_v2", "retract": "Relay_Retract_Pylons_v2",
		"switch": "Relay_Gate_Switch_Pylons_v2", "remote": "Relay_Gate_Remote_Pylons_v2"}   # v2h: on a kit angled pier

var sim: Sim
var groups: Array = []                    # [{ctrl, edge, items: [[piece, Transform3D]], on: bool, warm: bool}]
var _mm := {}                             # "<ghost piece>[|w]" -> MultiMeshInstance3D
static var _mats := {}                    # "ghost" / "edge" / "ghost_w" / "edge_w" -> StandardMaterial3D (shared)


func setup(s: Sim) -> void:
	sim = s
	name = "RelayView"


# ------------------------------------------------------------------ placement (pure: sim geometry only)
static func edge_kind(e: Dictionary) -> String:
	## The relay kind a relay bridge belongs to ("" for a fixed deck).
	if e.get("retracts", false):
		return "retract"
	var st: String = e.get("state", "")
	return {"r": "rotation", "s": "switch", "m": "remote"}.get(st.substr(0, 1), "") if st != "" else ""


static func bridge_heading(sim: Sim, ei: int, id: int, r: float) -> float:
	## Angle (atan2(z, x) round node `id`) at which edge ei's deck centre line crosses the circle of radius r: where
	## the bridge actually is at the button's distance (a leaned pier leaves the rim at an angle).
	var line: Array = sim.deck_line(ei)
	if sim.edges[ei]["b"] == id:
		line.reverse()
	var c: Vector3 = sim.nodes[id]["pos"]
	if line.is_empty():
		var o: Vector3 = sim.nodes[sim._other_end(ei, id)]["pos"]
		return atan2(o.z - c.z, o.x - c.x)
	var q: Vector3 = line[-1]
	for k in range(1, line.size()):
		var a: Vector3 = line[k - 1] * Vector3(1, 0, 1)
		var b: Vector3 = line[k] * Vector3(1, 0, 1)
		var da := Vector2(a.x - c.x, a.z - c.z).length()
		var db := Vector2(b.x - c.x, b.z - c.z).length()
		if (da - r) * (db - r) <= 0.0:
			q = a.lerp(b, 0.0 if absf(db - da) < 1e-5 else clampf((r - da) / (db - da), 0.0, 1.0))
			break
	return atan2(q.z - c.z, q.x - c.x)


static func place(sim: Sim, id: int) -> Dictionary:
	## Where node `id`'s button goes: {"dir": Vector3, "dist": float, "gap": deg of the widest gap, "tight": bool,
	## "strut": Strut scale.x}. The middle of the widest gap between its bridge headings (every relay-controlled
	## bridge counts, open or not - a rotation's decks can stand on any of them); a gap under 2 x RELAY_MIN_SEP moves
	## the pad out until pad and bridges clear each other again (relay_v2.json "if_gap_is_smaller").
	var hs := []
	for link in sim.adj.get(id, []):
		if not sim.edges[link[1]].get("plaza", false):
			hs.append(bridge_heading(sim, int(link[1]), id, Rules.RELAY_RIM_DIST))
	var mid := PI / 2.0
	var gap := TAU
	if not hs.is_empty():
		hs.sort()
		gap = -1.0
		for i in range(hs.size()):
			var a0: float = hs[i]
			var a1: float = hs[(i + 1) % hs.size()] + (TAU if i == hs.size() - 1 else 0.0)
			var h := (a0 + a1) / 2.0
			var front := absf(a1 - a0 - gap) < 0.001 and (sin(h) > sin(mid) + 0.001 or (absf(sin(h) - sin(mid)) <= 0.001 and cos(h) > cos(mid)))   # equal gaps = the one in front, else the right one
			if a1 - a0 > gap + 0.001 or front:
				gap = a1 - a0
				mid = (a0 + a1) / 2.0
	var out := 0.0
	if LowStructures.on:                              # NEW LOOK: the low laser / juicer would stand in front of a button right behind it
		var b := _beside(sim, sim.nodes[id]["pos"], mid, gap)
		mid = b[0]
		out = b[1]
	var tight := gap < 2.0 * deg_to_rad(Rules.RELAY_MIN_SEP)
	var dist := Rules.RELAY_RIM_DIST + out
	if tight:
		dist = maxf(dist, Rules.RELAY_BUTTON_CLEAR / maxf(sin(gap / 2.0), 0.05))
	return {"dir": Vector3(cos(mid), 0.0, sin(mid)), "dist": dist, "gap": rad_to_deg(gap), "tight": tight,
			"strut": dist - Rules.RELAY_PAD_R - STRUT_BASE}


# NEW LOOK: where a pad shows whole past the low laser / juicer (tests/relay_sight.gd) and inside the screen (tests/relay_onscreen.gd): BESIDE deg
# off the camera's line of sight over the node, or, in a gap too narrow for that, BEYOND metres further out. EYE = the play camera's place
# seen from above (as ArenaA's rocks). The start view always shows every platform's rim whole, so a pad no nearer to the viewer than the
# nearest rim is on screen too, on any screen size (LIP = the pad's own near edge and the thickness under it).
const BESIDE := 46.0
const BEYOND := 2.6
const EYE := Vector2(0.0, 53.4)
const LIP := Rules.RELAY_PAD_R + 0.4


static func _beside(sim: Sim, at: Vector3, mid: float, gap: float) -> Array:
	## [heading, metres further out]: the pad slides round the rim, inside its own gap, to the nearest place where it shows whole.
	var back := (Vector2(at.x, at.z) - EYE).angle()
	var low := -INF
	for n in sim.nodes:
		low = maxf(low, (n["pos"] as Vector3).z + Rules.R - LIP)
	var room := maxf(0.0, gap / 2.0 - deg_to_rad(Rules.RELAY_MIN_SEP))
	var first := 1.0 if wrapf(mid - back, -PI, PI) >= 0.0 else -1.0
	var turn := 0.0
	while turn <= room:
		for s in [first, -first]:
			var h: float = mid + s * turn
			if absf(wrapf(h - back, -PI, PI)) >= deg_to_rad(BESIDE) and at.z + sin(h) * Rules.RELAY_RIM_DIST <= low and _clear(sim, at + Vector3(cos(h), 0.0, sin(h)) * Rules.RELAY_RIM_DIST):
				return [h, 0.0]
		turn += deg_to_rad(0.25)
	return [mid, BEYOND if absf(wrapf(mid - back, -PI, PI)) < deg_to_rad(BESIDE) else 0.0]


static func _clear(sim: Sim, p: Vector3) -> bool:
	## No bridge comes closer to a pad at p than the map rule allows (a bridge can bend toward it: Y-07).
	for ei in range(sim.edges.size()):
		var line: Array = sim.deck_line(ei)
		for k in range(1, line.size()):
			var a: Vector3 = line[k - 1]
			var b: Vector3 = line[k]
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			if q.distance_to(Vector2(p.x, p.z)) < Rules.RELAY_BUTTON_CLEAR + 0.2:      # (the painted road is a little wider than W)
				return false
	return true


static func gate_end(sim: Sim, ei: int) -> int:
	## The end (0 = a, 1 = b) of relay bridge ei that carries its mechanism: the controlling relay's own end, or for a
	## remote's far bridge the end nearer the remote. -1: not a relay bridge.
	var ctrl: int = sim.edge_controller.get(ei, -1)
	if ctrl < 0:
		return -1
	var e: Dictionary = sim.edges[ei]
	if e["a"] == ctrl:
		return 0
	if e["b"] == ctrl:
		return 1
	var c: Vector3 = sim.nodes[ctrl]["pos"]
	return 0 if (sim.nodes[e["a"]]["pos"] as Vector3).distance_to(c) <= (sim.nodes[e["b"]]["pos"] as Vector3).distance_to(c) else 1


static func put_button(parent: Node3D, sim: Sim, n: Dictionary) -> Dictionary:
	## Places node n's button; returns vis[id]["relay_button"]: {"node", "tap" (world pos of the Button empty),
	## "dir", "dist", "gap", "tight", "strut"}.
	var pl := place(sim, n["id"])
	var piece: String = BUTTON.get(n["relay"], "")
	if piece == "":                                   # RELAYS 3.0 PROTOTYPES: 🎨's Relay_Button_<Kind>_v2 once it exists,
		piece = proto_button(str(n["relay"]))         # until then the switch's button with its glyph hidden (Fx draws
		pl["glyph_hidden"] = piece == BUTTON["switch"]   # the kind's symbol as a label instead)
	var btn := MapBuilder.put(parent, piece, n["pos"])
	if _child(btn, "Button") == null:
		push_warning("RELAY V2: %s has no Button empty" % piece)
	if pl.get("glyph_hidden", false):
		var g := _child(btn, "Glyph")
		if g != null:
			g.visible = false
	pl["node"] = btn
	pl["tap"] = seat_button(btn, n["pos"], pl["dir"], float(pl["dist"]))
	return pl


const PROTO_V3_BUTTONS := ["ferry", "conveyor", "launcher", "lift", "tilt"]   # round 3: the relays-4.0 buttons (ferry / conveyor ticked on the Hub; launcher / lift / tilt added 2026-11-05: "create all relay model that are missing")


static func proto_button(kind: String) -> String:
	## RELAYS 3.0 PROTOTYPES: the kind's own button piece (Relay_Button_Ferry_v2 ...) if the kit has it, else the switch's.
	## Round 3: Relay_Button_<Kind>_v3 (relays-4.0) for the kinds in PROTO_V3_BUTTONS.
	var v3 := "Relay_Button_%s_v3" % kind.capitalize()
	if kind in PROTO_V3_BUTTONS and ResourceLoader.exists(Cosmetics.kit_path(v3)):
		return v3
	var own := "Relay_Button_%s_v2" % kind.capitalize()
	return own if ResourceLoader.exists(Cosmetics.kit_path(own)) else BUTTON["switch"]


static func seat_button(btn: Node3D, centre: Vector3, dir: Vector3, dist: float) -> Vector3:
	## Puts a button piece at `dist` m from `centre` along `dir` (local +X out of the rim), its Strut reaching back
	## under the rim (relay_v2.json: scale.x = dist - PAD_R - (R - 0.5) + 0.1), its Glyph square to the camera.
	## Returns the tap target (the Button empty) in the parent's space.
	btn.position = centre + dir * dist
	btn.rotation.y = Rules.heading(dir)
	for c in btn.find_children("*", "Node3D", true, false):
		match _base(String(c.name)):
			"Glyph":
				(c as Node3D).rotation.y = Rules.view_yaw - btn.rotation.y   # every structure faces the viewer
			"Strut":
				(c as Node3D).scale.x = dist - Rules.RELAY_PAD_R - STRUT_BASE
	return _button_world(btn, btn.position + Vector3(0, Rules.RELAY_BUTTON_Y, 0))


static func _base(nm: String) -> String:
	## A GLB child's name without Blender's duplicate suffix ("Button_002" -> "Button": the four buttons share one scene).
	var k := nm.rfind("_")
	return nm.substr(0, k) if k > 0 and nm.substr(k + 1).is_valid_int() else nm


static func _child(root: Node, base: String) -> Node3D:
	for c in root.find_children("*", "Node3D", true, false):
		if _base(String(c.name)) == base:
			return c as Node3D
	return null


static func _button_world(btn: Node3D, fallback: Vector3) -> Vector3:
	## The Button empty's position in the piece's parent space (the map root: world), whatever its depth in the GLB.
	var b := _child(btn, "Button")
	if b == null:
		return fallback
	var xf := Transform3D.IDENTITY
	var p: Node = b
	while p != null and p != btn:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return (btn.transform * xf).origin


# ------------------------------------------------------------------ ghosts
func add_ghosts(ctrl: int, ei: int, decks: Array, pier_xf) -> void:
	## A ghost of every module of relay bridge ei (same transform as the real deck) and, for a rotation's own
	## bridge, of its pier (pier_xf: the gate's Transform3D, or null). Drawn as MultiMeshes (one per ghost piece and
	## brightness: 2 draw calls each however many ghosts show), rebuilt only when a ghost appears / goes / warms.
	var kind := edge_kind(sim.edges[ei])
	if kind == "":
		return
	var items := []                                   # [piece name, Transform3D] (or ["@route", MeshInstance3D])
	var g: Dictionary = sim.edges[ei].get("geo", {})
	if BridgeRoute.routed(g) and not decks.is_empty() and (decks[0] as Node).has_meta("route_s0"):
		items.append(["@route", _route_ghost(GHOST[kind], g, decks)])   # SMOOTH BRIDGES: one ghost bent along the route
		decks = []
	for dk in decks:                                  # (a KIT3 bridge module is longer than the 4 m ghost piece: stretched to it)
		var xf: Transform3D = (dk as Node3D).transform
		var dl := float((dk as Node).get_meta("deck_len", Rules.S))
		items.append([GHOST[kind], xf * Transform3D(Basis.from_scale(Vector3(dl / Rules.S, 1, 1)), Vector3.ZERO)])
	if pier_xf is Transform3D:
		items.append([PIER_GHOST.get(kind, "Pier_Ghost_v2"), pier_xf])
	groups.append({"ctrl": ctrl, "edge": ei, "items": items, "on": false, "warm": false})


func _route_ghost(piece: String, g: Dictionary, decks: Array) -> MeshInstance3D:
	## SMOOTH BRIDGES (0.31.11; Daniele 2026-12-14: switch bridges "crooked, not continuous, made of pieces that don't visually
	## connect instead of being a nice curve"): a routed (curved) relay bridge's ghost was one STRAIGHT kit ghost tile per 3.84 m
	## deck piece, laid on the piece's start heading, so on a curve the tiles fanned out with wedge gaps between them. Now each
	## piece's tile (stretched to its length as before) is split into short triangles (Kit3Relay._tessellate) and bent along
	## the route vertex by vertex, as the deck itself is swept: one continuous curved ghost, the same kit look. Never batched;
	## surface materials as _batch's (meta "mats" = [cold, warm] per surface).
	var src := MapBuilder.piece(piece)
	var mesh := ArrayMesh.new()
	var cold := []
	var warm := []
	var gm: MeshInstance3D = null
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		gm = mi
		break
	if gm != null:
		var local := (gm as MeshInstance3D).transform
		var m := gm.mesh
		for k in range(m.get_surface_count()):
			if m.surface_get_primitive_type(k) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var nm := m.surface_get_material(k).resource_name if m.surface_get_material(k) else ""
			var key := "edge" if nm.ends_with("_Edge") else "ghost"
			var vs := PackedVector3Array()
			var ix := PackedInt32Array()
			for dk in decks:
				var s0: float = float((dk as Node).get_meta("route_s0"))
				var dl := float((dk as Node).get_meta("route_s1")) - s0
				var ts := Transform3D(Basis.from_scale(Vector3(dl / Rules.S, 1, 1)), Vector3.ZERO) * local
				var a: Array = Kit3Relay._tessellate(m.surface_get_arrays(k), ts, 0.25)
				var base := vs.size()
				for v in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var p := ts * v
					vs.append(BridgeRoute.xf(g, s0 + clampf(p.x, 0.0, dl)) * Vector3(p.x - clampf(p.x, 0.0, dl), p.y, p.z))
				for j in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
					ix.append(base + j)
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_INDEX] = ix
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			cold.append(_mat(key, _kind_of(nm)))
			warm.append(_mat(key + "_w", _kind_of(nm)))
			mesh.surface_set_material(mesh.get_surface_count() - 1, cold[-1])
	src.free()
	var out := MeshInstance3D.new()
	out.name = "RouteGhost"
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visible = false
	out.set_meta("mats", [cold, warm])
	add_child(out)
	return out


func _batch(piece: String, warm: bool) -> MultiMeshInstance3D:
	var key := piece + ("|w" if warm else "")
	if _mm.has(key):
		return _mm[key]
	var src := MapBuilder.piece(piece)                # the kit ghost (light / HD like every piece)
	var mesh := ArrayMesh.new()
	var local := Transform3D.IDENTITY
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		local = src.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform if src.is_inside_tree() 				else (mi as MeshInstance3D).transform
		for k in range(m.get_surface_count()):
			var nm := m.surface_get_material(k).resource_name if m.surface_get_material(k) else ""
			mesh.add_surface_from_arrays(m.surface_get_primitive_type(k), m.surface_get_arrays(k))
			mesh.surface_set_material(mesh.get_surface_count() - 1,
					_mat(("edge" if nm.ends_with("_Edge") else "ghost") + ("_w" if warm else ""), _kind_of(nm)))
		break                                         # (a ghost GLB is one mesh)
	src.free()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = MultiMesh.new()
	mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mmi.multimesh.mesh = mesh
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("local", local)
	add_child(mmi)
	_mm[key] = mmi
	return mmi


func _rebuild() -> void:
	var lists := {}                                   # batch key -> [piece, warm, [Transform3D]]
	for g in groups:
		for it in g["items"]:                         # SMOOTH BRIDGES: a routed bridge's own bent ghost
			if str(it[0]) == "@route":
				var rg: MeshInstance3D = it[1]
				rg.visible = bool(g["on"])
				var ms: Array = rg.get_meta("mats")[1 if bool(g["warm"]) else 0]
				for k in range(ms.size()):
					if rg.get_surface_override_material(k) != ms[k]:
						rg.set_surface_override_material(k, ms[k])
		if not bool(g["on"]):
			continue
		for it in g["items"]:
			if str(it[0]) == "@route":
				continue
			var key: String = str(it[0]) + ("|w" if bool(g["warm"]) else "")
			if not lists.has(key):
				lists[key] = [it[0], bool(g["warm"]), []]
			(lists[key][2] as Array).append(it[1])
	for key in _mm:
		if not lists.has(key):
			(_mm[key] as MultiMeshInstance3D).visible = false
	for key in lists:
		var mmi := _batch(str(lists[key][0]), bool(lists[key][1]))
		var xs: Array = lists[key][2]
		var local: Transform3D = mmi.get_meta("local")
		mmi.multimesh.instance_count = xs.size()
		for k in range(xs.size()):
			mmi.multimesh.set_instance_transform(k, (xs[k] as Transform3D) * local)
		mmi.visible = true


func has_ghost(ei: int) -> bool:
	## Does this node draw relay bridge ei's destination ghost (Fx then skips its own warning copy)?
	return groups.any(func(g): return int(g["edge"]) == ei)


static func _kind_of(material_name: String) -> String:
	## v2g: "OS_Ghost_Switch" / "OS_Ghost_Switch_Edge" -> "switch"; the violet OS_Ghost / OS_Ghost_Edge -> "".
	for k in Rules.RELAY_GHOST_COLORS:
		if material_name.begins_with("OS_Ghost_" + str(k).capitalize()):
			return k
	return ""


static func _mat(key: String, kind := "") -> StandardMaterial3D:
	## A ghost material: floor ("ghost") or frame ("edge"), warm ("_w": the warning) or not, in the kind's own hue
	## (Rules.RELAY_GHOST_COLORS, floor alpha RELAY_GHOST_ALPHA) or the neutral violet for kind "".
	var mk := key + "|" + kind
	if not _mats.has(mk):
		var m := StandardMaterial3D.new()
		var warm := key.ends_with("_w")
		var edge := key.begins_with("edge")
		var c: Color = Rules.RELAY_GHOST_EDGE if edge else Rules.RELAY_GHOST
		var a: float = Rules.RELAY_GHOST.a
		if kind != "":
			c = (Rules.RELAY_GHOST_COLORS[kind] as Color).lerp(Color.WHITE, 0.25 if edge else 0.0)
			a = Rules.RELAY_GHOST_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(c.r, c.g, c.b, 1.0 if edge else minf(a * (1.4 if warm else 1.0), 0.8))
		if not edge:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = (1.4 if edge else 0.8) * (Rules.RELAY_GHOST_WARN if warm else 1.0)
		_mats[mk] = m
	return _mats[mk]


static func ghost_wanted(sim: Sim, ctrl: int, ei: int) -> bool:
	## Is relay bridge ei a destination right now? A deck that is not there and comes on the relay's next state (the
	## pending one while the warning runs) - rotation's next heading, a retract's extension, a remote's target. A
	## SWITCH shows every bridge it has that is not there (Daniele, via Skin Designer: a 6-way switch reads 1 solid +
	## 5 ghosts). Never while it moves in, never for a deck Anchor / Aegis hold, never once an end fell.
	var e: Dictionary = sim.edges[ei]
	if sim.collapsed.get(e["a"], false) or sim.collapsed.get(e["b"], false) or sim.collapsed.get(ctrl, false):
		return false
	var n: Dictionary = sim.nodes[ctrl]
	if n["relay_phase"] == "moving" or sim.is_edge_open(ei) or sim.anchor_state(ei) != null:
		return false
	var cur: int = n["relay_index"]
	if n["relay"] == "switch":
		return not sim._edge_open_at(ei, cur)
	return is_next(sim, ctrl, ei)


static func is_next(sim: Sim, ctrl: int, ei: int) -> bool:
	## Does relay bridge ei come in on its relay's next state (the pending one while the warning runs)?
	var n: Dictionary = sim.nodes[ctrl]
	var cur: int = n["relay_index"]
	var nxt: int = sim.relay_heading(n)
	return nxt != cur and not sim._edge_open_at(ei, cur) and sim._edge_open_at(ei, nxt)


func _process(_dt: float) -> void:
	if sim == null:
		return
	var dirty := false
	for g in groups:
		var on := ghost_wanted(sim, int(g["ctrl"]), int(g["edge"]))
		var warm: bool = on and sim.nodes[int(g["ctrl"])]["relay_phase"] == "warning" and is_next(sim, int(g["ctrl"]), int(g["edge"]))
		if on != bool(g["on"]) or warm != bool(g["warm"]):
			g["on"] = on
			g["warm"] = warm
			dirty = true
	if dirty:
		_rebuild()
	_links()


# ------------------------------------------------------------------ the remote's link (arc)
const LINK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float base = 0.2;
uniform float pulse = 0.0;
uniform float flash = 0.0;
uniform float len = 20.0;
uniform float gap = 7.0;
uniform float speed = 9.0;
void fragment() {
	float across = 1.0 - smoothstep(0.35, 1.0, abs(UV.y - 0.5) * 2.0);
	float ph = fract((UV.x * len - TIME * speed) / gap);
	float p = smoothstep(0.82, 0.97, ph) * (1.0 - smoothstep(0.97, 1.0, ph));
	float ends = smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
	ALBEDO = col.rgb;
	ALPHA = clamp(across * ends * (base + pulse * p + flash), 0.0, 1.0);
}
"""
static var _link_shader: Shader
var links: Array = []                     # [{ctrl, edge, mi, mat, key}]


func add_link(ctrl: int, ei: int, from: Vector3, to: Vector3) -> MeshInstance3D:
	## The remote relay's link to a far bridge's receiver masts: a ribbon along a raised arc (quadratic, apex
	## RELAY_LINK_RISE x its length, clamped), flat to the ground so the 58 deg camera sees its width. Its look follows
	## the relay in _links (uniforms only, on change; the pulses run in the shader). Returns it (vis["conduits"]).
	if _link_shader == null:
		_link_shader = Shader.new()
		_link_shader.code = LINK_SHADER
	var length := from.distance_to(to)
	var rise := clampf(length * Rules.RELAY_LINK_RISE, Rules.RELAY_LINK_RISE_MIN, Rules.RELAY_LINK_RISE_MAX)
	var ctl := (from + to) / 2.0 + Vector3(0, rise * 2.0, 0)       # control point (the apex is half of it)
	var n := 40
	var pts := []
	for k in range(n + 1):
		var t := float(k) / n
		pts.append(from.lerp(ctl, t).lerp(ctl.lerp(to, t), t))
	var total := 0.0
	for k in range(1, pts.size()):
		total += (pts[k] as Vector3).distance_to(pts[k - 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var run := 0.0
	for k in range(pts.size()):
		var q: Vector3 = pts[k]
		if k > 0:
			run += q.distance_to(pts[k - 1])
		var tan: Vector3 = ((pts[mini(k + 1, n)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
		var side := tan.cross(Vector3.UP).normalized() * Rules.RELAY_LINK_W * 0.5
		st.set_uv(Vector2(run / maxf(total, 0.01), 0.0))
		st.add_vertex(q - side)
		st.set_uv(Vector2(run / maxf(total, 0.01), 1.0))
		st.add_vertex(q + side)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _link_shader
	mat.set_shader_parameter("len", total)
	mat.set_shader_parameter("gap", Rules.RELAY_LINK_GAP)
	mat.set_shader_parameter("speed", Rules.RELAY_LINK_SPEED)
	mi.material_override = mat
	add_child(mi)
	links.append({"ctrl": ctrl, "edge": ei, "mi": mi, "mat": mat, "key": ""})
	return mi


func _links() -> void:
	## Each link's look: the relay's state colour; faint + pulses when owned and ready; dim on cooldown / neutral;
	## blinking bright through the warning (the fire), one fading flash as the bridge moves; hidden once an end fell.
	for l in links:
		var ctrl: int = l["ctrl"]
		var e: Dictionary = sim.edges[int(l["edge"])]
		var n: Dictionary = sim.nodes[ctrl]
		var gone: bool = sim.collapsed.get(ctrl, false) or sim.collapsed.get(e["a"], false) or sim.collapsed.get(e["b"], false)
		var mi: MeshInstance3D = l["mi"]
		mi.visible = not gone
		if gone:
			continue
		var phase: String = n["relay_phase"]
		var ready: bool = n["owner"] != "" and phase == "" and n["relay_cd"] <= 0.0 and not sim.is_relay_locked(ctrl) and not sim.relay_held(ctrl)
		var flash := 0.0
		if phase == "warning":
			flash = 0.9 if int(sim.time * 5.0) % 2 == 0 else 0.45
		elif phase == "moving":
			flash = snappedf(0.8 * clampf(float(n["relay_t"]) / Rules.RELAY_MOVE, 0.0, 1.0), 0.05)
		var state := sim.relay_state_key(n, n["relay_index"])
		var key := "%s|%s|%d|%.2f" % [state, phase, int(ready), flash]
		if key == l["key"]:
			continue
		l["key"] = key
		var mat: ShaderMaterial = l["mat"]
		mat.set_shader_parameter("col", Rules.state_color(state))
		mat.set_shader_parameter("base", Rules.RELAY_LINK_REST if ready or phase != "" else Rules.RELAY_LINK_DIM)
		mat.set_shader_parameter("pulse", Rules.RELAY_LINK_PULSE if ready else 0.0)
		mat.set_shader_parameter("flash", flash)


# ------------------------------------------------------------------ hit testing (main.gd, tests/phone_fit.gd)
static func hit_disc(cam: Camera3D, sim: Sim, vis: Dictionary, id: int, mobile: bool) -> Array:
	## The button's tap disc on screen: [centre px, radius px], or [] (no button / behind the camera): centred on the
	## pad, at least its projected radius x RELAY_HIT_PAD and on a phone at least RELAY_HIT_PT across (UiKit.pt_per_px).
	## It overlaps its own node's platform on a small map - both answer the same node, so that costs nothing.
	var b = vis.get(id, {}).get("relay_button")
	if not b is Dictionary or cam == null:
		return []
	var tap: Vector3 = b["tap"]
	if cam.is_position_behind(tap):
		return []
	var c := cam.unproject_position(tap)
	var r := cam.unproject_position(tap + cam.global_transform.basis.x * Rules.RELAY_PAD_R).distance_to(c) * Rules.RELAY_HIT_PAD
	if mobile:
		var vp := cam.get_viewport().get_visible_rect().size
		r = maxf(r, Rules.RELAY_HIT_PT * 0.5 / maxf(UiKit.pt_per_px(vp), 0.01))
	return [c, r]


static func button_at(cam: Camera3D, sim: Sim, vis: Dictionary, screen: Vector2, ground: Vector3, mobile: bool) -> int:
	## The relay whose button disc holds this screen point (the nearest disc centre wins), or -1. A point on another
	## node's platform (within R of its centre on the ground) stays that node's.
	var best := -1
	var best_d := INF
	for n in sim.nodes:
		if n["relay"] == "" or sim.collapsed.get(n["id"], false):
			continue
		var disc := hit_disc(cam, sim, vis, n["id"], mobile)
		if disc.is_empty():
			continue
		var dd := (disc[0] as Vector2).distance_to(screen)
		if dd <= float(disc[1]) and dd < best_d:
			best_d = dd
			best = n["id"]
	if best >= 0 and ground != Vector3.INF:
		for n in sim.nodes:
			if n["id"] != best and not sim.collapsed.get(n["id"], false) \
					and Vector2(ground.x - n["pos"].x, ground.z - n["pos"].z).length() <= Rules.R:
				return -1
	return best


static func button_screen(cam: Camera3D, vis: Dictionary, id: int) -> Array:
	## The pad on screen: [centre px, projected pad radius px], or [] (hud_overlay's ready glow and cue).
	var b = vis.get(id, {}).get("relay_button")
	if not b is Dictionary or cam == null or cam.is_position_behind(b["tap"]):
		return []
	var c := cam.unproject_position(b["tap"])
	return [c, cam.unproject_position((b["tap"] as Vector3) + cam.global_transform.basis.x * Rules.RELAY_PAD_R).distance_to(c)]
