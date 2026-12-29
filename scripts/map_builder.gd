class_name MapBuilder
extends RefCounted
## Builds the arena from the kit GLBs (assets/kit). The game's maps (maps4/*.json +
## assets/maps4/<code>.glb) carry a baked layout: layout3() reads it and build3() only places pieces
## (see the baked layout section below). The archive roster in maps/ still goes through layout()
## (breadth-first at honest lengths, mark_crossings) for the rules tests, and through build() for
## the desktop --map dev path.
##
## Relay nodes - RELAY V2 (Alpha 22, relay_view.gd): the structure (or the bare attachment socket) holds the
## node centre; the relay is a button platform off the rim in the widest gap between the bridges (the tap
## target), a mechanism on the pier of every relay bridge, the kind's marked decks and violet ghosts of where
## the bridge will be. State colours: a relay-controlled deck's edge lights carry its state's colour; the
## button glyph, gate lamps and deck marks (OS_State) glow in the relay's current state colour (Fx).
## (Before 0.22: a tower on the Relay_Mount ledge, or on the socket when no ledge fitted - LEGACY below.)

static var _scenes := {}     # keyed by resolved path (Cosmetics.kit_path), not by kit key: see piece()


static func load_map(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func layout(map: Dictionary) -> Dictionary:
	if map.has("layout"):                             # maps 3.0: the baked, approved layout
		return layout3(map)
	var schem := {}
	for n in map["nodes"]:
		schem[int(n["id"])] = Vector3(n["x"], 0.0, n["y"])
	var root := 0
	for n in map["nodes"]:
		if n.get("center", false):
			root = int(n["id"])
	var pos := {root: Vector3.ZERO}
	var queue := [root]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		for e in map["edges"]:
			var a := int(e["from"])
			var b := int(e["to"])
			var other := b if a == cur else (a if b == cur else -1)
			if other < 0 or pos.has(other):
				continue
			var mods: int = {"S": 1, "M": 2, "L": 3}[e["tier"]]
			var d: Vector3 = (schem[other] - schem[cur]).normalized()
			pos[other] = pos[cur] + d * Rules.span(mods)
			queue.append(other)
	mark_crossings(map, pos)
	return pos


static func mark_crossings(map: Dictionary, pos: Dictionary) -> void:
	## Decks that cross must be overpasses (GAME-RULES sec7: "overpasses cross at different heights
	## without joining; only a modelled junction allows a turn"). The roster leaves some crossings
	## unmarked (24 maps, e.g. Trident Exchange 6-7 x 1-4 - Daniele: "no overpass"), so on load each
	## crossing pair gets one deck raised: the longer one that isn't relay-controlled. The roster
	## files are not edited (OPEN-QUESTIONS). A deck already marked covers every crossing it has.
	var es: Array = map["edges"]
	for i in range(es.size()):
		for j in range(i + 1, es.size()):
			var e: Dictionary = es[i]
			var g: Dictionary = es[j]
			var ids := [int(e["from"]), int(e["to"]), int(g["from"]), int(g["to"])]
			if ids[0] in [ids[2], ids[3]] or ids[1] in [ids[2], ids[3]]:
				continue
			if not (pos.has(ids[0]) and pos.has(ids[1]) and pos.has(ids[2]) and pos.has(ids[3])):
				continue
			if e.get("overpass", false) or g.get("overpass", false):
				continue
			var a := Vector2(pos[ids[0]].x, pos[ids[0]].z)
			var b := Vector2(pos[ids[1]].x, pos[ids[1]].z)
			var c := Vector2(pos[ids[2]].x, pos[ids[2]].z)
			var d := Vector2(pos[ids[3]].x, pos[ids[3]].z)
			var r := b - a
			var s := d - c
			var den := r.cross(s)
			if absf(den) < 1e-6:
				continue
			var t := (c - a).cross(s) / den
			var u := (c - a).cross(r) / den
			if t <= 0.02 or t >= 0.98 or u <= 0.02 or u >= 0.98:
				continue
			var can_e := _can_raise(e)
			var can_g := _can_raise(g)
			var pick: Dictionary = {}
			if can_e and can_g:
				var fe: bool = e.get("state") == null and not e.get("retracts", false)
				var fg: bool = g.get("state") == null and not g.get("retracts", false)
				if fe != fg:
					pick = e if fe else g
				else:
					pick = e if _mods(e) >= _mods(g) else g
			elif can_e:
				pick = e
			elif can_g:
				pick = g
			if not pick.is_empty():
				pick["overpass"] = true


static func _mods(e: Dictionary) -> int:
	return {"S": 1, "M": 2, "L": 3}[e["tier"]]


static func _can_raise(e: Dictionary) -> bool:
	## An overpass needs a ramp up and a ramp down (2+ modules). Relay decks may be raised too (their
	## ramps carry the state lights), but a fixed deck is preferred when both could go up.
	return _mods(e) >= 2


static func piece(name: String) -> Node3D:
	## Loads through Cosmetics.kit_path (light kit vs kit_hd, "Phones only" - Alpha 21): the path itself
	## is the cache key, so a profile/HD-pack change mid-session never hands back the wrong quality.
	if Rules.kit2 and not _kit2_warm:
		_warm_kit2()
	var scene: PackedScene
	if name.begins_with("skins/"):                  # 0.19.0 cosmetics: loaded on demand, never kept here
		scene = Cosmetics.cached(name)
		if scene == null:
			scene = load(Cosmetics.kit_path(name)) as PackedScene   # (a tier-down ghost of a skin already dropped)
	else:
		var path := Cosmetics.kit_path(name)
		if not _scenes.has(path):
			_scenes[path] = load(path)
		scene = _scenes[path]
	var node: Node3D = scene.instantiate()
	var fit := Cosmetics.fit(name)                  # 0.19.2: the Machinegoon looks at a vat's size, sunk into the socket
	if not fit.is_empty():
		for c in node.get_children():
			if c is Node3D:
				(c as Node3D).scale *= float(fit["scale"])
				(c as Node3D).position = (c as Node3D).position * float(fit["scale"]) - Vector3(0, float(fit["drop"]), 0)
	Mats.apply_detail(node)                         # Alpha 16: surface detail on the flat kit colours
	return node


static var _kit2_warm := false


static func _warm_kit2() -> void:
	## KIT2 (demo2-kit 24c346f): Mats.detail caches one material per kit material NAME, seeded by the first piece that carries it; the lab
	## platform + vat (now replaced by kit2 pieces) used to be first and seeded the cream OS_Plate / OS_Steel every bridge deck shares.
	## Seed it from them the same way, so the bridges keep 0.25.0's look.
	_kit2_warm = true
	for key in ["Platform_Standard", "Vat_T1_capneon"]:
		var path := "res://assets/kit/labkit/%s.glb" % key
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			Mats.apply_detail(n)
			n.free()


const BKit := preload("res://scripts/bridge_kit.gd")   # BRIDGE KIT (0.30.5): the designer's kit: rim-cut ends, swept curves, landings
const KIT3_DECK := "Deck_Bridge3"
const KIT3_MECH := ["retract", "switch"]       # relay kinds whose old gate the r1 mechanism replaces (the rotation keeps its gate + a rotor)            # KIT3 BRIDGE: the key put() turns into Slots3.kit3_deck()


static func put(parent: Node3D, name: String, pos: Vector3, heading := 0.0, stretch := 1.0) -> Node3D:
	## Ooze 3.0 MODEL SLOTS: a platform or a structure key comes back as its Slots3 slot (the kit piece inside, as "Art");
	## everything else (decks, piers, gates, ...) is the kit piece itself.
	var n: Node3D
	if Slots3.owns(name):
		n = Slots3.make(name)
	elif name == KIT3_DECK:
		n = Slots3.kit3_deck()                       # KIT3 BRIDGE (0.30.4): the painted bridge module
	else:
		n = piece(name)
	parent.add_child(n)
	n.position = pos
	n.rotation.y = heading
	if stretch != 1.0:
		n.scale = Vector3(stretch, 1.0, 1.0)
	return n


static func widen(n: Node3D) -> Node3D:
	## OOZE 3.0 WP2c: a kit deck piece (modelled 3.48 m across, Rules.KIT_DECK_W) widened to the 3.0 deck, Rules.DECK_W (4.488 m,
	## bridge kit r1). Pieces lie along +X, so the width is local Z. Ghosts copy the deck's transform (RelayView.add_ghosts).
	n.scale.z = Rules.DECK_SCALE
	return n


# LEGACY (before RELAY V2): the relay towers and their ledge - only campaign_page.gd's diorama and tests/kit_sheet.gd
const RELAY_HOUSING := {"rotation": "Relay_Rotation_Tower", "retract": "Relay_Retract",
		"switch": "Relay_Switch_Hub", "remote": "Relay_Remote"}
const MOUNT_DIST := 7.15             # the tower's centre on the Relay_Mount ledge (kit: 4.6..9.63 m)


static func widest_gap_dir(pos: Vector3, neighbours: Array) -> Vector3:
	## Unit vector into the widest angular gap between this node's piers (where the ledge goes).
	if neighbours.is_empty():
		return Vector3.FORWARD
	var angles := []
	for p in neighbours:
		angles.append(atan2((p as Vector3).z - pos.z, (p as Vector3).x - pos.x))
	angles.sort()
	var best := 0.0
	var best_gap := -1.0
	for i in range(angles.size()):
		var a0: float = angles[i]
		var a1: float = angles[(i + 1) % angles.size()] + (TAU if i == angles.size() - 1 else 0.0)
		if a1 - a0 > best_gap:
			best_gap = a1 - a0
			best = (a0 + a1) / 2.0
	return Vector3(cos(best), 0.0, sin(best))


static func platform_piece(n: Dictionary) -> String:
	## Relay nodes and strategic nodes (those that can host every structure: vat, cannon, forge) stand on
	## the kit's pillar (Daniele, 0.18.7: "relay nodes and special nodes (like the king of the hill ones so the
	## nodes that can build all structure) need to have the pillar we created on blender"). A rotation relay
	## keeps its turning platform (its machinery is the relay).
	## Structures 2.1 (0.19.0): the special nodes (strategic / final / map-placed T4) keep their pillar.
	if n["relay"] == "rotation" and not RelayLook.on:      # (the Dynamo rotor: the normal platform, only what is under it turns)
		return "Platform_Rotation"
	var b: Array = n.get("buildable", [])
	if n["relay"] != "" or n.get("node_kind", "") == "special" or ("cannon" in b and "forge" in b and "vat" in b):
		return "Platform_Pillar"
	return "Platform_Standard"


static func deep_tag(n: Dictionary, nodes: Array) -> String:
	## relay-v3-column (2026-11-15): the kit column carries ONE foot, cut at the floor (WorldLayer: 16 m under the map's lowest
	## node). A node standing one level above the lowest has the floor 18.6 m under its deck: its "_D18" twin of the piece.
	var lo := 0.0
	for m in nodes:
		lo = minf(lo, (m["pos"] as Vector3).y)
	return "_D18" if (n["pos"] as Vector3).y - (lo - 16.0) > 17.3 else ""


static func _deep(piece: String, n: Dictionary, nodes: Array) -> String:
	return piece + deep_tag(n, nodes) if piece == "Platform_Pillar" else piece


static func build(parent: Node3D, sim: Sim) -> Dictionary:
	## Returns node id -> {"parts": [Node3D], "platform", "vat_node", "vat_tier", "attachment",
	## "cannon_tier", "housing", "state_parts": [MeshInstance3D], "mount_dir"}, plus "stretched":
	## [edge index], "edge_decks": edge -> [Node3D], "edge_base": edge -> [Transform3D],
	## "edge_piers": edge -> [Node3D, Node3D], "conduits": edge -> MeshInstance3D.
	var vis := {"stretched": [], "edge_decks": {}, "edge_base": {}, "edge_piers": {}, "edge_conn": {}, "conduits": {}}
	for n in sim.nodes:
		var parts: Array = []
		var relay: String = n["relay"]
		var platform := put(parent, _deep(platform_piece(n), n, sim.nodes), n["pos"])
		parts.append(platform)
		var vat_node: Node3D
		var housing: Node3D = null
		var mount_dir := Vector3.FORWARD
		var state_parts := []
		var button := {}
		if relay != "":
			# RELAY V2 (the archive roster's dev path too): the button platform, and the retract's v2 gate on the pier
			# of every deck it retracts (the legacy piers are radial, so the gate stands at the node centre)
			button = RelayView.put_button(parent, sim, n)
			housing = button["node"]
			mount_dir = button["dir"]
			parts.append(housing)
			var hosts: Array = [housing]
			if relay == "retract":
				for i in sim.controlled_edges(n["id"]):
					var far: int = sim._other_end(i, n["id"])
					var gate := put(parent, RelayView.GATE["retract"], n["pos"], Rules.heading((sim.nodes[far]["pos"] - n["pos"]).normalized()))
					parts.append(gate)
					hosts.append(gate)
			for hs in hosts:
				for mi in (hs as Node3D).find_children("*", "MeshInstance3D", true, false):
					var mesh := (mi as MeshInstance3D).mesh
					for s in range(mesh.get_surface_count()):
						var m := mesh.surface_get_material(s)
						if m and m.resource_name.begins_with("OS_State"):
							state_parts.append([mi, s])
			vat_node = put(parent, "Socket_Attachment", n["pos"], Rules.view_yaw)
		else:
			vat_node = put(parent, "Vat_T%d" % n["tier"], n["pos"], Rules.view_yaw)   # every structure faces the viewer
		parts.append(vat_node)
		vis[n["id"]] = {"parts": parts, "platform": platform, "vat_node": vat_node,
				"vat_tier": -1 if relay != "" else n["tier"], "model_key": "",
				"attachment_node": null, "attachment": "", "cannon_tier": 0, "housing": housing,
				"state_parts": state_parts, "mount_dir": mount_dir}
		if not button.is_empty():
			vis[n["id"]]["relay_button"] = button
	for i in range(sim.edges.size()):
		var e: Dictionary = sim.edges[i]
		var pa: Vector3 = sim.nodes[e["a"]]["pos"]
		var pb: Vector3 = sim.nodes[e["b"]]["pos"]
		var d := (pb - pa).normalized()
		var gap := pa.distance_to(pb) - 2.0 * (Rules.R + Rules.PIER)
		var f: float = gap / (e["modules"] * Rules.S)
		if absf(f - 1.0) > 0.02:
			vis["stretched"].append(i)
		var ctrl: int = sim.edge_controller.get(i, -1)
		var switched: bool = e["state"].begins_with("s")
		var pier_a := put(parent, "Pier_Switch" if switched and ctrl == e["a"] else "Pier_Connector", pa, Rules.heading(d))
		var pier_b := put(parent, "Pier_Switch" if switched and ctrl == e["b"] else "Pier_Connector", pb, Rules.heading(-d))
		vis[e["a"]]["parts"].append(pier_a)
		vis[e["b"]]["parts"].append(pier_b)
		vis["edge_piers"][i] = [pier_a, pier_b]
		vis["edge_conn"][i] = [pier_a, pier_b] if ctrl < 0 else []   # DEMOLISH-TAP: the connectors A, B that fall with deck X
		var piece_name := "Deck_Retract" if e["retracts"] else ("Deck_Remote" if e["state"].begins_with("m") else "Deck_S")
		var deck_nodes: Array = []
		var base: Array = []
		var state_key: String = "retract" if e["retracts"] else e["state"]
		var over: bool = e["overpass"] and e["modules"] >= 2
		for k in range(e["modules"]):
			var deck: Node3D
			if over and k == e["modules"] - 1:           # overpass: ramp down, laid from the far end
				deck = put(parent, "Deck_Overpass_Ramp", pb - d * (Rules.R + Rules.PIER), Rules.heading(-d), f)
			elif over:                                   # ramp up, then the raised span on pylons
				deck = put(parent, "Deck_Overpass_Ramp" if k == 0 else "Deck_Overpass_Span",
						pa + d * (Rules.R + Rules.PIER + k * Rules.S * f), Rules.heading(d), f)
			else:
				deck = put(parent, piece_name, pa + d * (Rules.R + Rules.PIER + k * Rules.S * f), Rules.heading(d), f)
			if state_key != "":
				set_lights(deck, Mats.light_color(Rules.state_color(state_key)))
			deck_nodes.append(deck)
			base.append(deck.transform)
		vis["edge_decks"][i] = deck_nodes
		vis["edge_base"][i] = base
		if e["state"].begins_with("m") and ctrl >= 0:  # remote: a lit conduit from the console to its deck
			var c: Vector3 = sim.nodes[ctrl]["pos"] + vis[ctrl]["mount_dir"] * Rules.RELAY_RIM_DIST   # RELAY V2: the button
			var mid := (pa + pb) / 2.0
			var conduit := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.0, 0.12, 0.22)
			conduit.mesh = box
			conduit.material_override = Mats.light_color(Rules.state_color(e["state"]))
			parent.add_child(conduit)
			var v := mid - c
			conduit.position = (c + mid) / 2.0 + Vector3(0, 0.55, 0)
			conduit.rotation = Vector3(0, Rules.heading(v.normalized()), 0)
			conduit.scale = Vector3(v.length(), 1.0, 1.0)
			vis["conduits"][i] = conduit
	return vis


static func joint_gate(sim: Sim, ei: int) -> MeshInstance3D:
	## LAB JOINT (WP3, grey box): the visible link of two touching platforms - a lit strip across their contact point,
	## square to the centre line (no pier, no deck).
	var e: Dictionary = sim.edges[ei]
	var d: Vector3 = ((sim.nodes[e["b"]]["pos"] - sim.nodes[e["a"]]["pos"]) as Vector3) * Vector3(1, 0, 1)
	var gate := MeshInstance3D.new()
	gate.name = "JointGate_%d" % ei
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.1, 3.0)                 # 0.5 m along the link, 3 m across it
	gate.mesh = box
	gate.material_override = Mats.light_color(Color(0.92, 0.9, 0.78))
	gate.position = sim.joint_point(ei) + Vector3(0, 0.06, 0)
	gate.rotation = Vector3(0, Rules.heading(d.normalized()), 0)
	return gate


static var _light_slots := {}        # piece instance id -> [[MeshInstance3D, surface]]: its OS_Light surfaces (set_lights)


static func set_lights(node: Node3D, mat: Material) -> void:
	## Override every OS_Light surface of a piece (deck edge lights in a state colour, or null). Match feel (view
	## audit): the Last Stand / relay blinks call this several times a second per deck - the surfaces are found once
	## per piece (not two tree searches per call) and only their meshes move batch slots.
	var id := node.get_instance_id()
	var slots: Array = _light_slots.get(id, [])
	if not _light_slots.has(id) or (not slots.is_empty() and not is_instance_valid(slots[0][0])):
		slots = []
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var mesh := (mi as MeshInstance3D).mesh
			if mesh == null:
				continue
			for s in range(mesh.get_surface_count()):
				var m := mesh.surface_get_material(s)
				if m and m.resource_name.begins_with("OS_Light"):
					slots.append([mi, s])
		_light_slots[id] = slots
	var meshes := []
	for sl in slots:
		var mi: MeshInstance3D = sl[0]
		if not is_instance_valid(mi):
			continue
		mi.set_surface_override_material(int(sl[1]), mat)
		if not mi in meshes:
			meshes.append(mi)
	MapBatch.refresh_meshes(meshes)                 # Alpha 21: a batched piece's light slots follow


static func set_state_color(entry: Dictionary, c: Color) -> void:
	for pair in entry["state_parts"]:
		(pair[0] as MeshInstance3D).set_surface_override_material(pair[1], Mats.light_color(c))


const VAT_MODEL := ["", "Vat_T1", "Vat_T2", "Vat_T3", "Vat_T4"]            # by tier (1-4)
const CANNON_MODEL := ["", "Laser", "Laser", "Laser"]                      # LEGACY: every cannon tier is the laser now


static func model_for(n: Dictionary) -> String:
	## Which centre-slot model a node shows right now - the build TARGET while a build runs (Alpha
	## 11 shows the new structure growing out of the socket), otherwise what stands there. Structures
	## 2.1 (0.19.0): a vat or a Machinegoon (T1-T3) on a common node, a Laser tower / Forge / Monster hub
	## (or the bare socket) on a relay, the T4 vat on a special node - each in the look its OWNER picked
	## (Cosmetics.key_for: the default until a skin has loaded). Called per node per frame (main), so the
	## names come from tables and caches, not string formatting.
	var kind: String
	var tier: int
	if n.get("node_kind", "") == "junction":            # JUNCTION: nothing in the centre slot
		return "junction"
	if n["build_kind"] != "" and not n["build_target"].is_empty():
		var t: Dictionary = n["build_target"]
		kind = t["kind"]
		tier = int(t.get("tier", n["tier"]))
		if kind == "cannon":
			kind = "laser"
	else:
		kind = n.get("structure", "vat")
		tier = n["tier"]
	match kind:
		"vat", "machinegoon", "laser", "forge", "monster_hub":
			return Cosmetics.key_for(kind, n["owner"], tier)
	if n["relay"] != "" or kind == "":                # POWERS (0.22.2): a common node a Sinkhole emptied shows the bare socket
		return "Socket_Attachment"
	return VAT_MODEL[clampi(tier, 1, 4)]


static func centre_lift(model: String) -> Vector3:
	## The laser looks stand on the relay's attachment socket (ATTACH_Z - SOCKET_Z up, Cosmetics.LIFT).
	return Vector3(0, float(Cosmetics.points(model).get("lift", 0.0)), 0)


static func set_centre_model(parent: Node3D, entry: Dictionary, model: String, pos: Vector3, seat: String) -> Node3D:
	## Swap the node's centre slot (vat / socket / machinegoon / laser / forge / hub) for `model` at the
	## exact same spot - GAME-RULES sec6: one slot, never an extra piece bolted on the side. Returns the node.
	if entry["model_key"] == model:
		return entry["vat_node"]
	pos = entry.get("centre", pos)                    # maps 3.0: beside a relay tower that holds the socket
	if entry["vat_node"]:
		(entry["parts"] as Array).erase(entry["vat_node"])
		(entry["vat_node"] as Node).queue_free()
	var node := put(parent, model, pos + centre_lift(model), Rules.view_yaw)
	entry["parts"].append(node)
	entry["vat_node"] = node
	entry["model_key"] = model
	apply_owner(entry["parts"], seat)
	MapBatch.track(node)                            # Alpha 21: the new structure is batched (map_batch.gd)
	return node


# ---------------------------------------------------------------- spinning barrels (0.19.0)
static var _spin_split := {}         # "model|mesh id" -> [static ArrayMesh, spinner ArrayMesh, axis Vector2] (shared)


static func split_spinner(turret: MeshInstance3D, model: String) -> MeshInstance3D:
	## The Machinegoon T3 and the Pepperbox turrets carry their barrel cluster inside the turret mesh.
	## Split it off once per model (Cosmetics.points(model)["spin"]: every mesh island wholly within r of
	## an axis parallel to +Z through (x, y), in front of z0) into a child MeshInstance3D centred on the
	## axis, so the view can turn it about its local Z. Returns the spinner (null if the model has none).
	var spec: Dictionary = Cosmetics.points(model).get("spin", {})
	if spec.is_empty() or turret == null or turret.mesh == null:
		return null
	var ck := "%s|%d" % [model, turret.mesh.get_instance_id()]
	if not _spin_split.has(ck):
		_spin_split[ck] = _split_mesh(turret.mesh, spec["axis"], float(spec["r"]), float(spec["z0"]))
	var pair: Array = _spin_split[ck]
	if pair[1] == null:
		return null
	turret.mesh = pair[0]
	var sp := MeshInstance3D.new()
	sp.name = "Spinner"
	sp.mesh = pair[1]
	sp.position = Vector3((pair[2] as Vector2).x, (pair[2] as Vector2).y, 0.0)
	turret.add_child(sp)
	return sp


static func _split_mesh(src: Mesh, axis: Vector2, r: float, z0: float) -> Array:
	var keep := ArrayMesh.new()
	var spin := ArrayMesh.new()
	var moved := 0
	for s in range(src.get_surface_count()):
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			ix = arr[Mesh.ARRAY_INDEX]
		else:
			for i in range(v.size()):
				ix.append(i)
		# islands: vertices joined by triangles or by sharing a position (split normals / UV seams)
		var parent := []                            # (an Array: packed arrays are values, _union must change it)
		parent.resize(v.size())
		for i in range(v.size()):
			parent[i] = i
		var at := {}
		for i in range(v.size()):
			var q := Vector3i(roundi(v[i].x * 2000.0), roundi(v[i].y * 2000.0), roundi(v[i].z * 2000.0))
			if at.has(q):
				_union(parent, i, at[q])
			else:
				at[q] = i
		for k in range(0, ix.size() - 2, 3):
			_union(parent, ix[k], ix[k + 1])
			_union(parent, ix[k + 1], ix[k + 2])
		var inside := {}
		for i in range(v.size()):
			var root := _find(parent, i)
			var ok: bool = Vector2(v[i].x, v[i].y).distance_to(axis) <= r and v[i].z >= z0
			inside[root] = ok and inside.get(root, true)
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		for k in range(0, ix.size() - 2, 3):
			if inside.get(_find(parent, ix[k]), false):
				b.append_array([ix[k], ix[k + 1], ix[k + 2]])
			else:
				a.append_array([ix[k], ix[k + 1], ix[k + 2]])
		var mat := src.surface_get_material(s)
		if not a.is_empty():
			var aa := arr.duplicate()
			aa[Mesh.ARRAY_INDEX] = a
			keep.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, aa)
			keep.surface_set_material(keep.get_surface_count() - 1, mat)
		if not b.is_empty():
			moved += b.size() / 3
			var bb := arr.duplicate()
			var off := PackedVector3Array(v)
			for i in range(off.size()):
				off[i] -= Vector3(axis.x, axis.y, 0.0)
			bb[Mesh.ARRAY_VERTEX] = off
			bb[Mesh.ARRAY_INDEX] = b
			spin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bb)
			spin.surface_set_material(spin.get_surface_count() - 1, mat)
	return [keep, spin if moved > 0 else null, axis]


static func _find(parent: Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _union(parent: Array, a: int, b: int) -> void:
	var ra := _find(parent, a)
	var rb := _find(parent, b)
	if ra != rb:
		parent[ra] = rb


static func apply_owner(parts: Array, seat: String) -> void:
	## Structure = model, ownership = material: swap the lights and the vat ooze per surface.
	for p in parts:
		if not is_instance_valid(p):
			continue
		for mi in (p as Node).find_children("*", "MeshInstance3D", true, false):
			var mesh := (mi as MeshInstance3D).mesh
			for s in range(mesh.get_surface_count()):
				var m := mesh.surface_get_material(s)
				var name := m.resource_name if m else ""
				# no owner: the model's own neutral look - unless the model was authored in seat A's colour
				# (Machinegoon_T*: OS_Light_A / OS_Ooze_A), which takes the neutral grey (Daniele 2026-11-06, proto21:
				# "GooN are default vex color instead of gray" - the neutral machinegoons on round R)
				var seat_a := name.ends_with("_A")
				if name.begins_with("OS_Light"):
					if Calm.colour() and seat != "":         # calm-pass C: structures neutral (owner colour on rims, units, HUD)
						mi.set_surface_override_material(s, Mats.light(""))
						continue
					mi.set_surface_override_material(s, Mats.light(seat) if seat != "" else (Mats.light("") if seat_a else null))
				elif name.begins_with("OS_Ooze"):
					if mi.has_meta("vat_liquid"):             # a living liquid (Scenery) colours itself
						continue
					if name.contains("VAT_Goo_family"):
						mi.set_surface_override_material(s, Family.goo(seat, mi))
						continue
					mi.set_surface_override_material(s, Mats.ooze(seat) if seat != "" else (Mats.ooze_neutral() if seat_a else null))
		Slots3.set_seat(p, seat)                        # Ooze 3.0: a slot platform's owner (its conquest hook; no rim since WP4b)
		MapBatch.refresh(p)                             # Alpha 21: a batched piece's light / ooze slots follow


# ---------------------------------------------------------------- baked layout (maps 3.0 / 4.0 pipeline)
# Maps 4.0 (References/Ooze Syndicate maps 4.0, the landscape phone pack) come with the Blender builder's
# layout baked per map (Models/2.0/export_maps_4_0_game.py -> maps4/*.json + assets/maps4/<code>.glb): 1.7 m
# per map unit, each bridge on its own rim exit, angled piers (Pier_Angled_00..80, mirrored for negative
# leans; plazas get exact cuts in the map's GLB), deck heights 0 / +4 / -4 / +8 from the clearance
# planner, ramps between the pier and the first crossing (the baked relay "mount" ledges are ignored since
# RELAY V2: RelayView.place picks the button's gap); a pocket hop too short for two piers is a dock (one
# straight connector, or plain contact).
# This only places pieces; it never re-plans.
const OVER_H := 4.0                  # Deck_Overpass_High rise per level (builder OVER_H)
const UNDER_BASE := 2.4              # Deck_Underpass depth as modelled (builder base)


static func layout3(map: Dictionary) -> Dictionary:
	var pos := {}
	var nodes: Dictionary = map["layout"]["nodes"]
	var lvl := {}                                    # round R levels (Daniele 2026-11-06, R-01): a platform's "level" (+1 raised /
	for n in map.get("nodes", []):                   # -1 lowered) stands level x RELAYS_PROTO.lift.rise off the ground, so a lift
		if int(n.get("level", 0)) != 0:              # docks it at one of its two heights
			lvl[int(n["id"])] = float(n["level"]) * float(Rules.RELAYS_PROTO["lift"]["rise"])
	for k in nodes:
		pos[int(k)] = Vector3(nodes[k][0], float(lvl.get(int(k), 0.0)), nodes[k][1])
	return pos


static func ramp_xf(near: Vector3, far: Vector3) -> Transform3D:
	## Shears flat deck pieces (laid at y 0) onto the line far -> near: height far.y at `far`, near.y at `near`, linear
	## in between along the deck (Sim.ramp_ends gives the pier ends). Identity when both ends stand on the ground.
	if absf(near.y) < 0.001 and absf(far.y) < 0.001:
		return Transform3D.IDENTITY
	var flat := Vector3(near.x - far.x, 0.0, near.z - far.z)
	var dir := flat.normalized()
	var k := (near.y - far.y) / maxf(flat.length(), 0.01)
	var m := Basis(Vector3(1.0, k * dir.x, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, k * dir.z, 1.0))
	return Transform3D(m, Vector3(0.0, far.y - k * dir.dot(Vector3(far.x, 0.0, far.z)), 0.0))


static func angled_pier(parent: Node3D, exit: Vector3, dir: Vector3, lean: float, switched: bool) -> Node3D:
	var step := clampi(roundi(absf(lean) / 5.0) * 5, 0, 80)
	var n := put(parent, "Pier_Angled_%02d%s" % [step, "_Switch" if switched else ""], exit, Rules.heading(dir))
	if lean < 0.0:
		mirror_z(n)                                # negative lean: the piece mirrored across its deck axis
	return n


static var _mirrored := {}           # kit Mesh -> its copy mirrored across local z (built once, shared)
const MIRROR_Z := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3.ZERO)


static func mirror_z(node: Node3D) -> void:
	## Mirror a placed kit piece across its local z (deck) axis WITHOUT a negative scale. Daniele
	## (0.18.5): "remains a problem a few dark socket connectors" - those were the negative-lean piers,
	## mirrored with scale z = -1: the kit materials are double-sided, and on a mirrored instance the
	## GL Compatibility renderer takes the top faces for back faces and flips their normals down, so
	## the deck plate went almost black. Instead every mesh below the piece is swapped for a mirrored
	## copy (z negated, normals and tangents mirrored, triangles re-wound) and every child transform is
	## conjugated by the mirror, so the piece keeps a proper transform and lights like its neighbours.
	for c in [node] + node.find_children("*", "Node3D", true, false):
		var n3 := c as Node3D
		if n3 != node:                             # the root keeps its placement
			n3.transform = MIRROR_Z * n3.transform * MIRROR_Z
		if n3 is MeshInstance3D and (n3 as MeshInstance3D).mesh != null:
			var mi := n3 as MeshInstance3D
			var src := mi.mesh
			if not _mirrored.has(src):
				_mirrored[src] = _mirror_mesh(src)
			mi.mesh = _mirrored[src]
			for s in range(mi.get_surface_override_material_count()):
				mi.set_surface_override_material(s, null)
	Mats.apply_detail(node)                        # the detail overrides, on the new surfaces


static func _mirror_mesh(src: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in range(src.get_surface_count()):
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in range(v.size()):
			v[k] = v[k] * Vector3(1, 1, -1)
		arr[Mesh.ARRAY_VERTEX] = v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for k in range(nr.size()):
				nr[k] = nr[k] * Vector3(1, 1, -1)
			arr[Mesh.ARRAY_NORMAL] = nr
		if arr[Mesh.ARRAY_TANGENT] != null:            # xyzw: mirror the tangent, flip the binormal sign
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for k in range(0, tg.size(), 4):
				tg[k + 2] = -tg[k + 2]
				tg[k + 3] = -tg[k + 3]
			arr[Mesh.ARRAY_TANGENT] = tg
		if arr[Mesh.ARRAY_INDEX] != null:              # a mirror turns the winding: swap two corners
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for k in range(0, ix.size() - 2, 3):
				var t := ix[k + 1]
				ix[k + 1] = ix[k + 2]
				ix[k + 2] = t
			arr[Mesh.ARRAY_INDEX] = ix
		else:                                          # unindexed: index it in the swapped order
			var ix := PackedInt32Array()
			for k in range(0, v.size() - 2, 3):
				ix.append_array([k, k + 2, k + 1])
			arr[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
		out.surface_set_material(s, src.surface_get_material(s))
		if src is ArrayMesh:
			out.surface_set_name(s, (src as ArrayMesh).surface_get_name(s))
	return out


static func _build_routed(parent: Node3D, sim: Sim, vis: Dictionary, rv, i: int, ctrl: int, kind: String, g_end: int,
		state_key: String) -> void:
	## ROUTED BRIDGES (0.30.7): the bridge kit swept along the baked route, rim cut to rim cut (BridgeRoute.pieces): one piece on a
	## plain bridge, ~4 m pieces on a relay's bridge (the retract slides them along the path, the switch lifts them on the hinge,
	## RelayView's ghosts sit on them), plus the r1 mechanism bent along the path (Kit3Relay.bridge_on_path). No piers: the
	## route plugs radially into both rims.
	var g: Dictionary = sim.edges[i]["geo"]
	var decks: Array = BridgeRoute.pieces(sim, i, BridgeRoute.RELAY_PIECE if kind != "" else 0.0)
	for dk in decks:
		parent.add_child(dk)
		set_lights(dk, Mats.light_color(Rules.state_color(state_key)) if state_key != "" else Look.deck_light())
	vis["edge_piers"][i] = []
	vis["edge_conn"][i] = []
	var mech: Node3D = null
	if kind != "":
		rv.add_ghosts(ctrl, i, decks, null)
		(vis[ctrl]["state_hosts"] as Array).append_array(decks)
		if kind in KIT3_MECH:
			mech = Kit3Relay.bridge_on_path(kind, g, g_end == 1, decks.duplicate(), decks.map(func(x): return (x as Node3D).transform))
			parent.add_child(mech)
			(vis[ctrl]["state_hosts"] as Array).append(mech)
			(vis[ctrl]["parts"] as Array).append(mech)
			vis["edge_mech"][i] = mech
	vis["edge_decks"][i] = decks
	vis["edge_base"][i] = decks.map(func(x): return (x as Node3D).transform)
	if mech != null:
		(mech as Kit3Relay).bases = (vis["edge_base"][i] as Array).duplicate()


static func build3(parent: Node3D, sim: Sim, map: Dictionary) -> Dictionary:
	## In one block. (build3_paced is a coroutine; through a Callable it returns the Dictionary at once when it never suspends,
	## and the parser does not demand an await here.)
	return Callable(MapBuilder, "build3_paced").call(parent, sim, map, Callable())


static func build3_paced(parent: Node3D, sim: Sim, map: Dictionary, pace: Callable) -> Dictionary:
	## STAGED LOAD (0.23.5): pace is called before each node and each edge; main._pace draws a frame once a budget of work
	## has piled up (the await only suspends when pace does).
	var lay: Dictionary = map["layout"]
	var vis := {"stretched": [], "edge_decks": {}, "edge_base": {}, "edge_piers": {}, "edge_conn": {}, "edge_mech": {}, "conduits": {}, "plazas": {}}
	var glb_nodes := {}
	if str(lay.get("glb", "")) != "" and ResourceLoader.exists(lay["glb"]):
		var inst: Node3D = (load(lay["glb"]) as PackedScene).instantiate()
		parent.add_child(inst)
		Mats.apply_detail(inst)
		for c in inst.find_children("*", "Node3D", true, false):
			glb_nodes[String(c.name)] = c
	for pid in lay.get("plazas", {}):
		var members := []
		for n in sim.nodes:
			if n["plaza"] == int(pid):
				members.append(n["id"])
		vis["plazas"][int(pid)] = {"node": glb_nodes.get("Plaza_%s" % pid), "members": members}
	# RELAY V2: the button platform, mechanisms, relay decks and ghosts (RelayView) replace the Relay_Mount ledge, the
	# relay towers and the tower-on-socket fallback: the node centre always holds the structure.
	var rv := RelayView.new()
	parent.add_child(rv)
	rv.setup(sim)
	vis["relay_view"] = rv
	for n in sim.nodes:
		if pace.is_valid():
			await pace.call()
		var id: int = n["id"]
		var parts: Array = []
		var relay: String = n["relay"]
		var on_plaza: bool = n["plaza"] >= 0
		var platform: Node3D = null
		if n.get("junction", "") != "":                # JUNCTION: the piece itself (a curve's origin is its start port)
			var ji := map["nodes"][id] as Dictionary
			if ji.get("junctionDraw", true) == false:     # EXP Crossing: the over lane is a second node at the same point;
				platform = Node3D.new()                   # the piece is drawn once, by the ground-lane node
				parent.add_child(platform)
				platform.position = n["pos"]
			elif Slots3.kit3_on and BKit.supports(str(n["junction"])):   # BRIDGE KIT (0.30.5): the curve swept on its own
				var jd := []                                       # arc / the landing, its ends cut square to the map's decks
				for e2 in sim.edges:
					if not e2["plaza"] and (e2["a"] == id or e2["b"] == id):
						var g2: Dictionary = e2["geo"]
						var a2 := Vector3(g2["A"][0], 0.0, g2["A"][1])
						var b2 := Vector3(g2["B"][0], 0.0, g2["B"][1])
						jd.append([a2, (b2 - a2).normalized()] if e2["a"] == id else [b2, (a2 - b2).normalized()])
				platform = BKit.junction_piece(str(n["junction"]), n["pos"], float(ji.get("junctionYaw", 0.0)), jd)
				parent.add_child(platform)
				set_lights(platform, Mats.light_color(Color(0.12, 0.14, 0.16), "trim_off"))   # (Fx.TRIM_OFF, like the decks)
			else:
				platform = put(parent, "junctions/" + str(n["junction"]), n["pos"], deg_to_rad(float(ji.get("junctionYaw", 0.0))))
			parts.append(platform)
			var empty := Node3D.new()
			parent.add_child(empty)
			empty.position = n["pos"]
			vis[id] = {"parts": parts, "platform": platform, "vat_node": empty, "vat_tier": -1, "model_key": model_for(n),
					"attachment_node": null, "attachment": "", "cannon_tier": 0, "housing": null, "state_parts": [],
					"mount_dir": Vector3.FORWARD, "centre": n["pos"], "state_hosts": []}
			continue
		if not on_plaza:
			platform = put(parent, _deep(platform_piece(n), n, sim.nodes), n["pos"])
			parts.append(platform)
		var housing: Node3D = null
		var mount_dir := Vector3.FORWARD
		var state_parts := []
		var button := {}
		if relay != "":                                # RELAY V2: the button is the relay's housing (fx beacon, cues)
			button = RelayView.put_button(parent, sim, n)
			housing = button["node"]
			mount_dir = button["dir"]
			parts.append(housing)
		var centre := n["pos"] as Vector3
		var vat_node := put(parent, model_for(n), centre + centre_lift(model_for(n)), Rules.view_yaw)
		parts.append(vat_node)
		vis[id] = {"parts": parts, "platform": platform, "vat_node": vat_node,
				"vat_tier": -1 if relay != "" else n["tier"], "model_key": model_for(n),
				"attachment_node": null, "attachment": "", "cannon_tier": 0, "housing": housing,
				"state_parts": state_parts, "mount_dir": mount_dir, "centre": centre,
				"state_hosts": [housing] if housing != null else []}   # every piece carrying an OS_State symbol
		if not button.is_empty():
			vis[id]["relay_button"] = button
	var kit3_swings := {}                             # KIT3: rotation relay id -> [[decks, far end from its centre]]
	for i in range(sim.edges.size()):
		if pace.is_valid():
			await pace.call()
		var e: Dictionary = sim.edges[i]
		if e["plaza"]:
			vis["edge_decks"][i] = []
			vis["edge_base"][i] = []
			vis["edge_piers"][i] = []
			vis["edge_conn"][i] = []
			if e.get("joint", false):
				parent.add_child(joint_gate(sim, i))
			continue
		var g: Dictionary = e["geo"]
		var A := Vector3(g["A"][0], 0.0, g["A"][1])
		var B := Vector3(g["B"][0], 0.0, g["B"][1])
		var d := (B - A).normalized()
		var L: float = g["L"]
		var p0: float = g["p0"]
		var p1: float = g["p1"]
		var ctrl: int = sim.edge_controller.get(i, -1)
		var st: String = e["state"]
		var piers := []
		var kind := RelayView.edge_kind(e) if ctrl >= 0 else ""   # RELAY V2: this bridge's relay kind
		var g_end := RelayView.gate_end(sim, i) if kind != "" else -1
		if Slots3.kit3_on and BridgeRoute.routed(g) and float(g["h"]) == 0.0 and kind != "rotation":
			_build_routed(parent, sim, vis, rv, i, ctrl, kind, g_end, "retract" if e["retracts"] else st)
			continue
		var swing := []                                # RELAY V2: a rotation's own pier + gate turn with its decks
		var conn := []                                 # DEMOLISH-TAP (Daniele 2026-11-15): the bridge's plain connectors A, B
		var gate_xf = null
		for end in range(2):
			var nid: int = e["a"] if end == 0 else e["b"]
			var exit := A if end == 0 else B
			var dir := d if end == 0 else -d
			var p_len: float = p0 if end == 0 else p1
			var lean := float(g["lean%d" % end])
			var pier: Node3D
			# RELAY V2: the full mechanism replaces a straight pier (Pier_Connector's geometry, origin and heading); a
			# leaned / longer / plaza pier stays and gets the mechanism without its pier (v2h *_Pylons_v2, origin at the
			# pier's outer end where the first deck starts, +X along the bridge)
			var gated: bool = end == g_end
			var straight: bool = absf(lean) < 2.5 and absf(p_len - Rules.PIER) < 0.05 and not g.get("dock", false)
			if bool(g["plaza%d" % end]):
				pier = glb_nodes.get("PlazaPier_%d_%d" % [i, end])
			elif g.get("dock", false):                    # maps 4.0 dock: the connector meets the rim directly
				pier = null
			elif sim.nodes[nid].get("junction", "") != "":  # JUNCTION: decks plug straight into the piece's port
				pier = null
			elif gated and straight:
				pier = null
			elif Slots3.kit3_on:                          # BRIDGE KIT (0.30.5): the bridge kit's rim-cut end (R_CAP) replaces
				var span := L - p0 - p1                    # the 2.0 kit's cream pier (no decks: the two ends meet)
				pier = BKit.end_piece(exit, dir, p_len + (span * 0.5 if span < 0.5 else 0.0), sim.nodes[nid]["pos"])
				parent.add_child(pier)
				if ctrl < 0:
					conn.append(pier)
			else:
				pier = angled_pier(parent, exit, dir, lean, st.begins_with("s") and ctrl == nid and not gated)
				if ctrl < 0:                               # (a relay's piers stay: its mechanism lives on them)
					conn.append(pier)
			var gate: Node3D = null
			if gated and not (Slots3.kit3_on and kind in KIT3_MECH):   # (KIT3: the r1 mechanism goes on after the decks, below)
				# the kit pier frame (origin R + PIER behind the deck start): the rotation's ghost pier, the link's masts
				gate_xf = Transform3D(Basis(Vector3.UP, Rules.heading(dir)), exit + dir * (p_len - Rules.PIER) - dir * Rules.R)
				if pier == null and not bool(g["plaza%d" % end]):
					gate = put(parent, RelayView.GATE[kind], (gate_xf as Transform3D).origin, Rules.heading(dir))
				else:
					gate = put(parent, RelayView.GATE_PYLONS[kind], exit + dir * p_len, Rules.heading(dir))
				(vis[ctrl]["state_hosts"] as Array).append(gate)   # its lamps / marks: the relay's state colour
				piers.append(gate)
			if kind == "rotation" and nid == ctrl:
				swing.append_array([pier, gate].filter(func(x): return x != null))
				if pier:
					piers.append(pier)
			else:
				if pier and not piers.has(pier):
					vis[nid]["parts"].append(pier)
					piers.append(pier)
				if gate:
					vis[nid]["parts"].append(gate)
		vis["edge_piers"][i] = piers
		vis["edge_conn"][i] = conn
		var state_key: String = "retract" if e["retracts"] else st
		var s0 := A + d * p0
		var s1 := B - d * p1
		var gap := L - p0 - p1
		var h: float = g["h"]
		var decks: Array = []
		if gap >= 0.5:
			if h == 0.0:
				var piece_name := "Deck_Retract" if e["retracts"] else ("Deck_Remote" if st.begins_with("m") else "Deck_S")
				if kind != "":                           # RELAY V2: the kind's marked relay deck (same size)
					piece_name = RelayView.DECK[kind]
				var mod_len := Rules.S
				if Slots3.kit3_on:                       # KIT3 BRIDGE (0.30.4): every flat deck is the painted bridge, in modules of
					piece_name = KIT3_DECK               # its own length (7.676 m, stretched to fit); a relay deck's goo strip takes
					mod_len = Slots3.KIT3_DECK_L         # the relay's state colour below, a plain one the neutral light
				var nmod := maxi(1, roundi(gap / mod_len))
				var f := gap / (nmod * mod_len)
				for k in range(nmod):
					var dk := widen(put(parent, piece_name, s0 + d * (k * mod_len * f), Rules.heading(d), f))
					if piece_name == KIT3_DECK and state_key == "":
						set_lights(dk, Look.deck_light())     # MAP PALE 0.31.4: the plain bridge strip (Look.BRIDGE_LIGHT)
					decks.append(dk)
			else:
				var r0: float = g["r0"]
				var r1: float = g["r1"]
				var ramp := "Deck_Overpass_High_Ramp" if h > 0.0 else "Deck_Underpass_Ramp"
				var span := "Deck_Overpass_High_Span" if h > 0.0 else "Deck_Underpass_Span"
				var base := OVER_H if h > 0.0 else UNDER_BASE
				var zs := absf(h) / base
				var up := widen(put(parent, ramp, s0, Rules.heading(d), r0 / Rules.S))
				up.scale.y = zs
				var down := widen(put(parent, ramp, s1, Rules.heading(-d), r1 / Rules.S))
				down.scale.y = zs
				decks.append(up)
				var flat := gap - r0 - r1
				if flat > 0.05:
					var nmod := maxi(1, roundi(flat / Rules.S))
					for k in range(nmod):
						var sp := widen(put(parent, span, s0 + d * (r0 + k * flat / nmod), Rules.heading(d), flat / (nmod * Rules.S)))
						sp.position.y = h - base if h > 0.0 else h + base
						decks.append(sp)
				decks.append(down)
		if state_key != "":
			for dk in decks:
				set_lights(dk, Mats.light_color(Rules.state_color(state_key)))
		for pr in piers:                               # KIT3 BRIDGE ENDS: their goo strip lit like the bridge's decks
			if pr is Node3D and (pr as Node).scene_file_path == BKit.END_SCENE:
				set_lights(pr, Mats.light_color(Rules.state_color(state_key)) if state_key != "" else Mats.light(""))
		var mech: Node3D = null
		if kind != "":                                 # RELAY V2: the destination ghosts (flat decks only), the deck
			if h == 0.0:                               # marks in the relay's state colour, the swinging pier + gate
				rv.add_ghosts(ctrl, i, decks, gate_xf if kind == "rotation" else null)
			(vis[ctrl]["state_hosts"] as Array).append_array(decks)
			decks.append_array(swing)
			if Slots3.kit3_on and kind in KIT3_MECH and h == 0.0 and not decks.is_empty():
				# KIT3 (0.30.4): the r1 retract / switch mechanism along this bridge, from the relay end (Kit3Relay reads the decks)
				var at := s0 if g_end == 0 else s1
				var kd := d if g_end == 0 else -d
				mech = Kit3Relay.bridge(kind, at, kd, gap, decks.duplicate(), decks.map(func(x): return (x as Node3D).transform))
				mech.slide_len = float(e["modules"]) * Rules.S
				parent.add_child(mech)
				(vis[ctrl]["state_hosts"] as Array).append(mech)
				(vis[ctrl]["parts"] as Array).append(mech)
				vis["edge_mech"][i] = mech
		if true:                                       # round R levels: piers flat at their platform's height, a non-lift deck
			for pr in piers:                           # sheared into its ramp (a lift's decks: ProtoRelayView._ramp, live)
				if pr is Node3D and not pr in swing:
					var py: float = 0.0
					for nid2 in [e["a"], e["b"]]:
						if (vis[nid2]["parts"] as Array).has(pr):
							py = float((sim.nodes[nid2]["pos"] as Vector3).y)
					(pr as Node3D).position.y += py
			if str(e.get("proto", "")) != "lift":
				var ends: Array = sim.ramp_ends(i, e["b"])
				var rx := ramp_xf(ends[0], ends[1])
				if rx != Transform3D.IDENTITY:
					for dk in decks:
						(dk as Node3D).transform = rx * (dk as Node3D).transform
					if mech != null:                       # (KIT3: the mechanism follows its decks' ramp)
						mech.transform = rx * mech.transform
		vis["edge_decks"][i] = decks
		vis["edge_base"][i] = decks.map(func(x): return (x as Node3D).transform)
		if mech != null:
			(mech as Kit3Relay).bases = (vis["edge_base"][i] as Array).duplicate()   # (after the ramp: what Fx resets them to)
		if Slots3.kit3_on and kind == "rotation" and h == 0.0 and not decks.is_empty():
			if not kit3_swings.has(ctrl):
				kit3_swings[ctrl] = []
			(kit3_swings[ctrl] as Array).append([decks, Rules.R + gap])
		# RELAY V2: the remote's link - a glowing arc from its button to the receiver masts on this bridge's gate (the
		# old straight conduit is gone, Daniele: "the cable looks too weird"); none when the gate sits by the button
		if kind == "remote" and vis[ctrl].has("relay_button") and gate_xf is Transform3D:
			var from: Vector3 = vis[ctrl]["relay_button"]["tap"] + Vector3(0, 0.3, 0)
			var to: Vector3 = (gate_xf as Transform3D) * Rules.RELAY_LINK_MAST
			if from.distance_to(to) > Rules.RELAY_LINK_NEAR:
				vis["conduits"][i] = rv.add_link(ctrl, i, from, to)
	for ctrl in kit3_swings:                          # KIT3 (0.30.4): the r1 rotor on every rotation relay, turning with its swing deck
		if RelayLook.on: break                        # (the Dynamo rotor is RelayLook's own)
		var rot := Kit3Relay.rotor(sim.nodes[ctrl]["pos"], kit3_swings[ctrl])
		parent.add_child(rot)
		(vis[ctrl]["state_hosts"] as Array).append(rot)
		(vis[ctrl]["parts"] as Array).append(rot)
	if RelayLook.on:                                  # RELAYS IN THE DYNAMO STYLE (sample)
		RelayLook.build(parent, sim, vis, kit3_swings)
	for n in sim.nodes:                               # relay symbols (OS_State) on the housings and gates
		for hs in vis[n["id"]]["state_hosts"]:
			for mi in (hs as Node3D).find_children("*", "MeshInstance3D", true, false):
				var mesh := (mi as MeshInstance3D).mesh
				for s in range(mesh.get_surface_count()):
					var m := mesh.surface_get_material(s)
					if m and m.resource_name.begins_with("OS_State"):
						(vis[n["id"]]["state_parts"] as Array).append([mi, s])
	return vis
