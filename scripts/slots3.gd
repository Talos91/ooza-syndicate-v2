class_name Slots3
extends RefCounted
## MODEL SLOTS (Ooze 3.0, plan 3.0-ARCHITECTURE-PLAN 2026-11-27 sec 2.5). ONE place decides which model stands where: every
## node platform and every structure on a node in a match is made here, so the export-r1 art (OOZE3_Platform, OOZE3_VatT1-4,
## GooGatling_T1-3, Laser, Juicer, ...) replaces the grey-box kit pieces without touching sim, map or HUD code.
## - A slot is a small scene in res://slots/ (its root script holds the contract); the ART is its child "Art", today the
##   kit piece MapBuilder.piece loads (light / HD / skins as before), later the new GLB.
## - platform: slots/Platform_slot.tscn (named "Platform_*" so MapBatch batches it as a static kit piece); origin = deck
##   centre, deck top y 0; the art is scaled Rules.R / ART_R["platform"] (7.6 / 6.0 in this build: no pier); set_seat(seat,
##   faction) and the conquest parameter 0..1 (no owner rim since WP4b; the conquest effect / texture reads it next round).
## - structure_<kind>_t<n>.tscn: origin = deck centre; Marker3D ScreenMount over the model (the count screen mounts there,
##   WP4); structures are NOT scaled in this build. Node categories (Daniele 2026-11-27) each have their slots:
##     normal         vat T1-T3, Googatling (kit Machinegoon) T1-T3 - no upgrade to T4
##     special        vat T4 (own category, indestructible; the existing T4 vat look for now)
##     relay          laser, juicer (the forge's new name; kit Forge for now), socket (bare: a sinkhole emptied it)
##     relay_special  launcher (next structure, after 0.30.0; the proto launcher's cannon stands in)
##     legacy         monster hub (old maps only)
## - MapBuilder.put / set_centre_model / build3 route every platform and structure key here (owns()), so effects that
##   drop a ghost of a structure (CombatFx) get the same slot.
## - Hook, pck: slot scenes load by path, so the new art can live in an on-demand pack (as skins do).

const DIR := "res://slots/"
const ART_R := {"platform": 6.0}      # the radius the art was modelled at (7.66 for OOZE3_Platform when it lands)
const PLATFORM_SCENE := "res://slots/Platform_slot.tscn"
const PLATFORM_KEYS := ["Platform_Standard", "Platform_Pillar", "Platform_Rotation"]   # (+ _D18 deep twins)
# slot name -> [kind, tier, category]
const STRUCTURES := {
	"structure_vat_t1": ["vat", 1, "normal"], "structure_vat_t2": ["vat", 2, "normal"], "structure_vat_t3": ["vat", 3, "normal"],
	"structure_vat_t4": ["vat", 4, "special"],
	"structure_gatling_t1": ["gatling", 1, "normal"], "structure_gatling_t2": ["gatling", 2, "normal"],
	"structure_gatling_t3": ["gatling", 3, "normal"], "structure_gatling_t4": ["gatling", 4, "special"],
	"structure_laser_t1": ["laser", 1, "relay"], "structure_juicer_t1": ["juicer", 1, "relay"],
	"structure_socket_t1": ["socket", 1, "relay"],
	"structure_launcher_t1": ["launcher", 1, "relay_special"], "structure_launcher_t2": ["launcher", 2, "relay_special"],
	"structure_launcher_t3": ["launcher", 3, "relay_special"],
	"structure_hub_t1": ["hub", 1, "legacy"],
}

# KIT3 (0.30.4, Daniele 2026-12-01 "Yes, import"): the painted export r8 / relays r1 art, built into res://assets/kit3/ by
# tools/kit3/make_kit3.py (512 px textures, each shared texture stored once). A slot shows its kit3 piece instead of the kit
# piece; skins (skins/ keys) keep their own model. Designer GLBs: Blender front -Y = Godot +Z (the viewer), origin = deck centre.
const KIT3 := "res://assets/kit3/%s.glb"
const KIT3_ART := {
	"platform": "Platform", "structure_vat_t1": "VatT1", "structure_vat_t2": "VatT2", "structure_vat_t3": "VatT3",
	"structure_vat_t4": "VatT4", "structure_gatling_t1": "GooGatling_T1", "structure_gatling_t2": "GooGatling_T2",
	"structure_gatling_t3": "GooGatling_T3", "structure_gatling_t4": "GooGatling_T4", "structure_laser_t1": "Laser", "structure_juicer_t1": "Juicer",
	"structure_launcher_t1": "Launcher_T1", "structure_launcher_t2": "Launcher_T2", "structure_launcher_t3": "Launcher_T3",
}
const KIT3_PLATFORM_R := 7.66          # OOZE3_Platform's deck radius as modelled
const _DeckEnds := preload("res://scripts/kit3_deck_ends.gd")   # 0.30.5: flat module joints (the ends: scripts/bridge_kit.gd)
const KIT3_DECK_SCENE := "res://assets/kit3/Deck_Bridge3.tscn"   # the Bridge GLB in a Deck_* wrapper (MapBatch)
const KIT3_DECK_L := 7.676             # OOZE3_Bridge's length as modelled (x -3.836..3.84): one deck module
const KIT3_RELAY_PLATFORM := "RelayPedestal"   # relay nodes stand on the relay pedestal (r1), not the plain platform
# the designer's live materials -> the game's tint slots (MapBuilder.apply_owner: OS_Light = neon = seat, OS_Ooze = goo = faction)
const KIT3_LIGHT := ["VAT_Neon_", "KIT_seat_strip"]
const KIT3_OOZE := ["VAT_Goo_", "KIT_juicer_goo"]
const KIT3_HIDE := ["Face_num_"]      # the model's own digits: VatCount puts the AI screen (VatScreen) on that glass instead
static var kit3_on := not ("--kit-old" in OS.get_cmdline_user_args())
static var _kit3_points := {}         # kit key -> {"muzzles"|"emitter"} measured on the kit3 art (Cosmetics.points)
static var _kit3_mat_done := {}


static func kit3_piece(slot: String, key: String) -> String:
	## The kit3 piece for a slot and model key ("" = keep the kit piece).
	if not kit3_on or key.begins_with("skins/"):
		return ""
	if slot == "platform" and key.begins_with("Platform_Rotation"):
		return ""                                    # the rotation relay keeps its turning platform (its machinery)
	return str(KIT3_ART.get(slot, ""))


static func kit3_art(piece: String, neon_state := false) -> Node3D:
	## One kit3 piece, its live materials renamed onto the game's tint slots, the model's own digits hidden.
	if piece == "Platform" and ArenaA.has("platform"):  # ARENA A (debug only, --arena-a)
		var pa := ArenaA.platform()
		kit3_mats(pa, false, neon_state)
		return pa
	if piece == "GooGatling_T4" and Family.piece(piece) == "":   # the six barrels exist in the machine family only
		piece = "GooGatling_T3"
	var path := KIT3 % piece
	var trial := PaintedTrial.vat_piece(piece)       # PAINTED TRIAL (debug only, --painted=B|C)
	if trial != "":
		path = trial
	var repaint := Repaint.vat(piece)                # REPAINT TEST (debug only, --repaint)
	if repaint != "":
		path = repaint
	var low := LowStructures.piece(piece)            # LOW STRUCTURES (debug only, --low-structures)
	if low != "":
		path = low
	var battery := GatRockets.piece(piece)           # GOO ROCKETS (trial, only with --gat-rockets): Astra's battery, once its files are in
	if battery != "":
		path = battery
		repaint = ""                                 # (the Googatling's paint does not fit it)
	var fam := Family.piece(piece)                   # THE MACHINE FAMILY (--machines=old = the machines of 0.33)
	if fam != "":
		path = fam
		repaint = ""
		low = ""
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var art: Node3D = (_scenes[path] as PackedScene).instantiate()
	if piece.begins_with("Launcher_"):               # the launcher view (ProtoRelayView) aims "Turret" and lifts "Head"
		for pair in [["turret_yaw", "Turret"], ["head_pivot", "Head"]]:
			var nd := _find(art, pair[0])
			if nd:
				nd.name = pair[1]
	kit3_mats(art, false, neon_state)
	if piece.begins_with("Relay") and ArenaA.has("relay"):   # ARENA A batch 2 (debug only, --aa-b2)
		ArenaA.relay(art)
	if PaintedTrial.mode in ["B", "C"] and piece == "VatT1":
		PaintedTrial.apply_vat(art)
	elif PaintedTrial.mode == "L" and piece == "VatT1":
		PaintedTrial.repair_vat(art)
	if repaint != "":
		Repaint.apply(art, piece)
	if low != "":
		LowStructures.apply(art, piece)
	if fam != "":
		Family.apply(art, piece)
	return art


static func kit3_deck() -> Node3D:
	## KIT3 BRIDGE (export r8 Bridge, 7.676 m module): the deck wrapper scene (named Deck_* so MapBatch batches it as a static
	## deck; origin = deck start, +X along the bridge, deck top y 0, width fitted so MapBuilder.widen gives Rules.DECK_W). Its goo
	## strip is the deck's light strip: OS_Light (MapBuilder.set_lights: relay state colour, neutral on a plain bridge).
	if not _scenes.has(KIT3_DECK_SCENE):
		_scenes[KIT3_DECK_SCENE] = load(KIT3_DECK_SCENE)
	var d: Node3D = (_scenes[KIT3_DECK_SCENE] as PackedScene).instantiate()
	kit3_mats(d, true)
	_DeckEnds.flatten(d.get_node("Art"))            # 0.30.5: square ends, modules meet flush (no lens hole at the joints)
	d.set_meta("deck_len", KIT3_DECK_L)
	return d


static func kit3_mats(art: Node, goo_is_light := false, neon_state := false) -> void:
	## The designer's live materials renamed onto the game's tint slots (once per material), the model's own digits hidden.
	for mi in art.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in range(mesh.get_surface_count()):
			var m := mesh.surface_get_material(s)
			if m == null:
				continue
			var n := m.resource_name
			if not _kit3_mat_done.has(m):
				_kit3_mat_done[m] = true
				for p in KIT3_LIGHT:
					if n.begins_with(p):
						m.resource_name = ("OS_State_k3_" if neon_state else "OS_Light_k3_") + n + ("" if neon_state else "_A")   # relay pieces: the relay state colour (Fx._relay_look)   # _A: unowned = the neutral grey (apply_owner), not the NULL pink it was painted with
				for p in KIT3_OOZE:
					if n.begins_with(p):
						m.resource_name = ("OS_Light_k3_" if goo_is_light else "OS_Ooze_k3_") + n + "_A"
			for p in KIT3_HIDE:
				if n.begins_with(p) or n.ends_with(p.trim_suffix("_")):
					(mi as MeshInstance3D).set_surface_override_material(s, _hidden())


static var _hide_mat: StandardMaterial3D


static func _hidden() -> StandardMaterial3D:
	if _hide_mat == null:
		_hide_mat = StandardMaterial3D.new()
		_hide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hide_mat.albedo_color = Color(0, 0, 0, 0)
		_hide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _hide_mat


static func kit3_points(key: String) -> Dictionary:
	## Cosmetics.points for a kit key whose slot shows kit3 art (empty when it does not): the Googatling's muzzles in its
	## turret_yaw space (the barrel tips: the spinner's front), the laser's emitter over the deck centre (its crown).
	var slot := slot_of(key)
	var piece := kit3_piece(slot, key)
	if piece == "" or not (slot.begins_with("structure_gatling") or slot == "structure_laser_t1"):
		return {}
	if _kit3_points.has(key):
		return _kit3_points[key]
	var art := kit3_art(piece)
	var d := {}
	if slot.begins_with("structure_gatling"):
		var yaw := _find(art, "turret_yaw")
		var sp := _find(art, "spinner")
		if yaw and sp:
			var b := _box(sp, yaw)
			d["muzzles"] = [Vector3(b.get_center().x, b.get_center().y, b.end.z)]
	else:
		var b := _box(art, art)
		d["emitter"] = Vector3(0, b.end.y - 0.6, b.get_center().z)
		if LowStructures.on:                             # the model's own node: the middle of its crystal
			d["emitter"] = _xf_to_root(_find(art, "emitter")).origin
	art.free()
	_kit3_points[key] = d
	return d


static func _find(root: Node, part: String) -> Node3D:
	for c in root.find_children("*", "Node3D", true, false):
		if String(c.name).contains(part):
			return c
	return null


static func _box(of: Node, space: Node) -> AABB:
	## The meshes under `of`, in `space`'s local frame (both inside one art tree, not in a scene tree yet).
	var box := AABB()
	var first := true
	var inv := _xf_to_root(space).affine_inverse()
	for mi in ([of] if of is MeshInstance3D else []) + of.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = inv * _xf_to_root(mi) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _xf_to_root(n: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c is Node3D:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf



static var _scenes := {}
static var _slot_of := {}             # model key -> slot name ("" = not a slot key), cached (called per structure swap)


static func k(kit3 := false) -> float:
	## the platform art's scale: Rules.R over the radius it was modelled at
	return Rules.R / (KIT3_PLATFORM_R if kit3 else float(ART_R["platform"]))


static func is_platform(key: String) -> bool:
	return key.trim_suffix("_D18") in PLATFORM_KEYS


static func slot_of(key: String) -> String:
	## The slot a kit / skin model key stands in ("" when the key is not a platform or a structure).
	if _slot_of.has(key):
		return _slot_of[key]
	var s := ""
	var bare := key.get_file()                        # "skins/NULL_Vat_T2" -> "NULL_Vat_T2"
	if is_platform(key):
		s = "platform"
	elif bare.contains("Vat_T") and not bare.contains("MonsterVat"):
		s = "structure_vat_t%d" % clampi(int(bare.substr(bare.find("Vat_T") + 5, 1)), 1, 4)
	elif bare.contains("Machinegoon_T"):
		s = "structure_gatling_t%d" % clampi(int(bare.substr(bare.find("Machinegoon_T") + 13, 1)), 1, 4)
	elif bare.contains("Laser") and not bare.begins_with("Relay_"):
		s = "structure_laser_t1"
	elif bare.contains("Forge") or bare.contains("Juicer"):
		s = "structure_juicer_t1"
	elif bare == "Socket_Attachment":
		s = "structure_socket_t1"
	elif bare.begins_with("Relay_Cannon_v4") or bare == "Relay_Launcher_v3":
		var t := 1
		if bare.contains("_T2"):
			t = 2
		elif bare.contains("_T3"):
			t = 3
		s = "structure_launcher_t%d" % t
	elif bare.begins_with("MonsterVat_"):
		s = "structure_hub_t1"
	_slot_of[key] = s
	return s


static func owns(key: String) -> bool:
	return slot_of(key) != ""


static func scene_path(slot: String) -> String:
	return PLATFORM_SCENE if slot == "platform" else DIR + slot + ".tscn"


static func make(key: String) -> Node3D:
	## The slot node for a model key, its art mounted; the caller places it (MapBuilder.put).
	var slot := slot_of(key)
	var path := scene_path(slot)
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var node: Node3D = (_scenes[path] as PackedScene).instantiate()
	node.call("mount", key)
	return node


static func screen_mount(slot_node: Node) -> Marker3D:
	## A structure slot's ScreenMount (null for anything else).
	if slot_node == null or not is_instance_valid(slot_node):
		return null
	return slot_node.get_node_or_null("ScreenMount") as Marker3D


static func art(slot_node: Node) -> Node3D:
	## The model inside a slot (the node itself when it is not a slot).
	if slot_node != null and slot_node.has_method("mount"):
		return slot_node.get_node_or_null("Art") as Node3D
	return slot_node as Node3D


static func category(slot_node: Node) -> String:
	return str(slot_node.get("category")) if slot_node != null and slot_node.get("category") != null else ""


static func set_seat(part: Node, seat: String, faction := "") -> void:
	## MapBuilder.apply_owner: a slot platform's owner (its conquest hook); a no-op for anything else.
	if is_instance_valid(part) and part.has_method("set_seat"):
		part.call("set_seat", seat, faction)
