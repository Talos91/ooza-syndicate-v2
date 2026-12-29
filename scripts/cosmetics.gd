class_name Cosmetics
extends RefCounted
## The models of the default look, by structure family (was: cosmetic looks per player, 0.19.0). SKINS OUT (Daniele 2026-12-03,
## the files removed 2026-12-28; the old ones: tag before-cleanup-0.36, originals in Models/ and Art/): every seat plays the
## default look. What a player bought or picked stays in the save: OPTIONS and SKIN_LINE keep those names readable
## (ArmyPresets' picks, Progression's unlocks, a room's player info).
##   key_for(family, seat, tier) -> the kit key MapBuilder places ("Vat_T2")
##   set_factions(sim.factions) at match start / faction_of(seat) (a monster and its hub follow the owner's faction)
##   points(model_name) -> {"muzzles": [Vector3], "emitter": Vector3, "lift": float, "gate": Vector3, "stand": Vector3,
##       "spin": {"axis": Vector2, "r": float, "z0": float}} in the model's own Godot space (metres, y up, front +Z)
##
## LIGHT / HD (Alpha 21 "Phones only", Daniele): assets/kit/ is the light set placed by default (phone triangle budgets);
## assets/kit_hd/ carries the full originals under the same names for the pieces that differ (HD_DEFAULTS). kit_path(key) is
## the one lookup: the light path unless PerfProfile.hd() wants HD and the HD copy is there (always off the web; on the web
## once its own pack hd.pck has been fetched - the "Web HD" preset, BUILD-LOG sec10). Until then the light model shows.

const FAMILIES := ["vat", "machinegoon", "laser", "forge", "monster_hub", "monster"]
const OPTIONS := {
	"vat": ["default", "faction", "graduate", "biopod", "crystal", "distillery", "hive", "reactor"],
	"machinegoon": ["default", "spitter", "pepperbox"],
	"laser": ["default", "obelisk", "tesla"],
	"forge": ["default", "anvil", "heartforge"],
	"monster_hub": ["default", "hatchery", "pit"],
	"monster": ["default", "alt"],
}
const SKIN_LINE := {"biopod": "BioPod", "crystal": "Crystal", "distillery": "Distillery", "hive": "Hive", "reactor": "Reactor"}
const KIT := "res://assets/kit/%s.glb"
const KIT_HD := "res://assets/kit_hd/%s.glb"
# Kit keys with a distinct HD twin (the base kit OPT-MESH slimmed, plus the default
# Machinegoon / monster hub / monster - Skin Designer's phone rebuilds replaced their assets/kit/ copies).
const HD_DEFAULTS := {
	"Platform_Standard": true, "Platform_Pillar": true, "Platform_Rotation": true,
	"Deck_Overpass_High_Ramp": true, "Deck_Overpass_High_Span": true, "Deck_Overpass_Ramp": true, "Deck_Overpass_Span": true,
	"Deck_Retract": true, "Deck_S": true, "Deck_Underpass_Ramp": true, "Deck_Underpass_Span": true,
	"Pier_Connector": true, "Pier_Eject": true, "Pier_Switch": true,
	"Vat_T1": true, "Vat_T2": true, "Vat_T3": true, "Vat_T4": true,
	"Cannon_T1": true, "Cannon_T2": true, "Cannon_T3": true, "Laser": true, "Forge": true,
	"Relay_Remote": true, "Relay_Retract": true, "Relay_Rotation_Tower": true, "Relay_Switch_Hub": true,
	"Machinegoon_T1": true, "Machinegoon_T2": true, "Machinegoon_T3": true,
	"MonsterVat_BLOOM": true, "MonsterVat_EMBER": true, "MonsterVat_NULL": true, "MonsterVat_SOLAR": true, "MonsterVat_VEX": true,
	"Monster_BLOOM": true, "Monster_EMBER": true, "Monster_NULL": true, "Monster_SOLAR": true, "Monster_VEX": true,
	# RELAY V2 (Alpha 22): the relay redo - buttons, mechanisms, relay decks, ghosts (relay_view.gd)
	"Deck_Ghost_Remote_v2": true, "Deck_Ghost_Retract_v2": true, "Deck_Ghost_Rotation_v2": true,
	"Deck_Ghost_Switch_v2": true, "Deck_Remote_v2": true, "Deck_Retract_v2": true, "Deck_Rotation_v2": true,
	"Deck_Switch_v2": true, "Pier_Ghost_v2": true, "Pier_Ghost_Rotation_v2": true, "Pier_Ghost_Switch_v2": true,
	"Pier_Ghost_Remote_v2": true, "Pier_Ghost_Retract_v2": true, "Relay_Button_Remote_v2": true, "Relay_Button_Retract_v2": true,
	"Relay_Button_Rotation_v2": true, "Relay_Button_Switch_v2": true, "Relay_Gate_Remote_v2": true,
	"Relay_Gate_Rotation_v2": true, "Relay_Gate_Switch_v2": true, "Relay_Retract_v2": true,
	"Relay_Gate_Switch_Pylons_v2": true, "Relay_Gate_Rotation_Pylons_v2": true, "Relay_Gate_Remote_Pylons_v2": true,
	"Relay_Retract_Pylons_v2": true,
}
const HD_PACK := "hd.pck"
static var _hd_state := ""            # "" not asked yet / "loading" / "ready" / "failed"
static var _hd_http: HTTPRequest
const LIFT := 0.56                   # ATTACH_Z - SOCKET_Z: the laser looks stand on a relay's attachment socket

static var _factions := {}           # seat -> faction


static func set_factions(seat_factions: Dictionary) -> void:
	_factions = seat_factions.duplicate()


static func faction_of(seat: String) -> String:
	return str(_factions.get(seat, "null"))


static func clear() -> void:
	## A new match: forget the seats.
	_factions = {}


# ------------------------------------------------------------------ models
static func key_for(family: String, seat: String, tier: int) -> String:
	## What a node of `seat` shows for `family`. Called per node per frame (MapBuilder.model_for): tables only.
	return default_key(family, _factions.get(seat, "null"), tier)


const _VAT := ["Vat_T1", "Vat_T1", "Vat_T2", "Vat_T3", "Vat_T4"]
const _MG := ["Machinegoon_T1", "Machinegoon_T1", "Machinegoon_T2", "Machinegoon_T3", "Machinegoon_T4"]   # T4: a T4 vat turned for 15 s, six barrels (Slots3 only)
const _HUB := {"vex": "MonsterVat_VEX", "null": "MonsterVat_NULL", "bloom": "MonsterVat_BLOOM", "ember": "MonsterVat_EMBER", "solar": "MonsterVat_SOLAR"}
const _MONSTER := {"vex": "Monster_VEX", "null": "Monster_NULL", "bloom": "Monster_BLOOM", "ember": "Monster_EMBER", "solar": "Monster_SOLAR"}


static func default_key(family: String, faction: String, tier: int) -> String:
	match family:
		"vat":
			return _VAT[clampi(tier, 0, 4)]
		"machinegoon":
			return _MG[clampi(tier, 0, 4 if Slots3.kit3_on else 3)]
		"laser":
			return "Laser"
		"forge":
			return "Forge"
		"monster_hub":
			return _HUB.get(faction, "MonsterVat_NULL")
		"monster":
			return _MONSTER.get(faction, "Monster_NULL")
	return ""


# ------------------------------------------------------------------ light / HD
static func kit_path(key: String) -> String:
	## The res:// path to load for a kit key ("Vat_T2"): the HD twin when the
	## profile wants it and it is there to give, else the light one everybody already ships. Kicks off
	## the HD pack fetch on first ask (web only; a no-op elsewhere) so it is ready for next time - never
	## blocks, the light model shows meanwhile, exactly like an unloaded skin.
	if key == "Platform_Rotation":                  # its legs, hub and braces are gone (tools/arena_a/strip_underside.py), in every look
		return KIT % "Platform_Rotation_v2"
	if Look.lab:                                    # LAB LOOK TEST (--look=lab, test branch): the "_lab" recolour, light kit only
		return KIT % Look.kit_key(key)
	if not PerfProfile.hd() or not HD_DEFAULTS.has(key):
		return KIT % key
	if not OS.has_feature("web") or _hd_state == "ready":   # native/editor: kit_hd ships in res://, always there
		return KIT_HD % key
	_want_hd()
	return KIT % key


static func _want_hd() -> void:
	if _hd_state != "":
		return
	_hd_state = "loading"
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_hd_state = "failed"
		return
	var dest := "user://" + HD_PACK
	var url := str(JavaScriptBridge.eval("new URL('%s?v=%s', window.location.href).href" % [HD_PACK, Rules.VERSION], true))
	var http := HTTPRequest.new()
	http.download_file = dest
	# GitHub Pages serves the .pck gzip-encoded: the browser's fetch already inflates it, and HTTPRequest's own gunzip of
	# the same (already plain) body fails with RESULT_BODY_DECOMPRESS_FAILED. Never gunzip here.
	http.accept_gzip = false
	_hd_http = http
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and ProjectSettings.load_resource_pack(dest, false)
		_hd_state = "ready" if ok else "failed"
		print("Cosmetics: %s %s (result %d, HTTP %d)" % [HD_PACK, "loaded" if ok else "not available - light stays", result, code])
		_hd_http.queue_free()
		_hd_http = null)
	print("Cosmetics: fetching ", url)
	# deferred (0.21.6): the first ask can come while the root is still adding its children (a fresh first launch:
	# "Parent node is busy setting up children"), so add it next idle frame and request once it is in the tree
	http.tree_entered.connect(func() -> void:
		if http.request(url) != OK:
			_hd_state = "failed", CONNECT_ONE_SHOT)
	tree.root.add_child.call_deferred(http)


static func hd_pack_state() -> String:
	## Debug / tests: the HD pack's state ("" before any HD copy was needed).
	return _hd_state


# ------------------------------------------------------------------ attach points
# Godot space of the model (Blender x, y, z -> x, z, -y): front +Z, up +Y, metres, origin = the node centre.
# Muzzles and emitters are from the builders' printed contracts (Models/2.0/structures_2_1/build_*.py); the
# spin block is the barrel cluster that turns (axis parallel to +Z through (x, y); every mesh island wholly
# within r of it and in front of z0 turns, see MapBuilder.split_spinner). Gate pivots are read from the
# model's own `*_Gate` node at run time (MonsterView); "gate" here is the fallback.
const POINTS := {
	# 0.20.2 v2 (Models/2.0/structures_2_1/glb_machinegoon_v2): low barrels, built for full scale; T3's 6-barrel
	# cluster (r 0.24) turns about +Z through (0, 1.34): its islands lie within 0.40 of the axis from z 1.08 on
	"Machinegoon_T1": {"muzzles": [Vector3(0, 1.34, 2.65)]},
	"Machinegoon_T2": {"muzzles": [Vector3(-0.32, 1.34, 2.75), Vector3(0.32, 1.34, 2.75)]},
	"Machinegoon_T3": {"muzzles": [Vector3(0, 1.34, 2.90)], "spin": {"axis": Vector2(0, 1.34), "r": 0.40, "z0": 1.05}},
	"Laser": {"emitter": Vector3(0, 7.85, 0), "lift": LIFT},
	"Forge": {},
	"MonsterVat_VEX": {"gate": Vector3(0, 0.31, 2.35), "stand": Vector3(0, 1.44, 0)},
	"MonsterVat_NULL": {"gate": Vector3(0, 0.31, 2.24), "stand": Vector3(0, 1.44, 0)},
	"MonsterVat_BLOOM": {"gate": Vector3(0, 0.31, 2.19), "stand": Vector3(0, 1.44, 0)},
	"MonsterVat_EMBER": {"gate": Vector3(0, 0.31, 2.35), "stand": Vector3(0, 1.44, 0)},
	"MonsterVat_SOLAR": {"gate": Vector3(0, 0.31, 2.35), "stand": Vector3(0, 1.44, 0)},
}


static func points(model_name: String) -> Dictionary:
	## Attach points of a model by name ({} for a plain model).
	var k3 := Slots3.kit3_points(model_name)          # KIT3 (0.30.4): the painted art's own muzzles / emitter
	if not k3.is_empty():
		return k3
	return POINTS.get(model_name, {})


static func is_vat_key(key: String) -> bool:
	## A vat model: it gets the living liquid and the residents (Scenery).
	return key.begins_with("Vat_")


static func drops_from(key: String) -> bool:
	## A T1-T3 vat model: its lines drop out of its tanks (HordeView.vat_drop). T4's core
	## is the vat: its lines leave from the door.
	return is_vat_key(key) and not key.ends_with("_T4")
