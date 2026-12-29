class_name ArmyPresets
extends RefCounted
## ARMY PRESETS (0.18.7). Daniele: "time to add armies presets and skills (its own new menu item where you
## select what skill each of your factions will use, follow the skill file from faction ultimates and
## ability pool)". One preset per faction: 1 active skill (Rules.ACTIVE_SKILLS) + 1 map skill
## (Rules.MAP_SKILLS); the ultimate comes with the faction (Rules.FACTION_ULTIMATE_ID). Defaults =
## Rules.FACTION_LOADOUT. Saved to user:// as a ConfigFile; a browser with no storage still plays (the picks
## live for the session and `saved` reports false). Also the skills' icons and their one-line effects, built
## from the Rules.SKILLS numbers (shown at Alpha 11 scale) so the menu, lobby and dock say the same thing.

static var path := "user://armies.cfg"             # tests point this elsewhere
static var picks := {}                              # faction -> {"active": id, "map": id} (only valid ids)
static var cosmetic_picks := {}                     # faction -> {family: id} (0.19.0; only valid ids)
static var core_territory := "neon"                 # "neon" | "goo" (0.19.2): global, not per faction - the
                                                     # ARMIES > COSMETICS > CORE pick that drives Rules.goo_territory
static var saved := true                           # false: the last save failed (no storage) - the menu says so
static var _loaded := false


static func load_all() -> void:
	## Reads the saved presets once (again after `path` changes: call reload_presets()). Unknown or stale ids are
	## dropped, so a preset always falls back to the faction's default.
	_loaded = true
	picks = {}
	cosmetic_picks = {}
	var cf := ConfigFile.new()
	if cf.load(path) != OK:                         # none yet, or no storage at all (private browsing)
		Rules.goo_territory = core_territory == "goo"
		return
	var t := str(cf.get_value("_core", "territory", core_territory))
	core_territory = t if t in ["neon", "goo"] and Cosmetics.SKINS else "neon"   # SKINS OUT: the 3.0 look = NEON
	Rules.goo_territory = core_territory == "goo"    # 0.19.2: was a session-only Rules toggle in OPTIONS -
	                                                  # nothing to migrate from (never persisted before)
	for f in Rules.FACTION_LOADOUT:
		var one := {}
		for slot in ["active", "map"]:
			var id := str(cf.get_value(f, slot, ""))
			if slot == "active":
				id = Rules.active_id(id)                  # (Brace -> Pivot)
			if id in (Rules.active_pool() if slot == "active" else Rules.map_pool()):   # an archived pick plays as the default
				one[slot] = id
		if not one.is_empty():
			picks[f] = one
		var cos := {}
		for family in Cosmetics.OPTIONS:
			var id := str(cf.get_value(f, "cosmetic_" + family, ""))
			if id == "" and family == "machinegoon":      # 0.19.2 spelling fix: read the old key once
				id = str(cf.get_value(f, "cosmetic_machingoon", ""))
			if id in (Cosmetics.OPTIONS[family] as Array):
				cos[family] = id
		if not cos.is_empty():
			cosmetic_picks[f] = cos


static func reload_presets() -> void:
	## Re-read `path`. Not named reload(): ArmyPresets.reload() would call GDScript.reload() and reset `path`.
	_loaded = false
	load_all()


static func _ensure() -> void:
	if not _loaded:
		load_all()


static func loadout_for(faction: String, raw := false) -> Dictionary:
	## The preset for a faction: {"active": id, "map": id}, always both, always valid (defaults fill in).
	## PROGRESSION (0.20.1): a skill the player hasn't unlocked plays as the free one of its slot (Surge / Demolish,
	## Rules.PROGRESSION["free_skills"]); `raw` = the picks as saved. AI seats never come through here.
	_ensure()
	var d: Dictionary = Rules.FACTION_LOADOUT.get(faction, Rules.FACTION_LOADOUT["null"])
	var p: Dictionary = picks.get(faction, {})
	var lo := {"active": str(p.get("active", d["active"])), "map": str(p.get("map", d["map"]))}
	if not raw:
		for slot in ["active", "map"]:
			if not Progression.is_unlocked("skill:" + lo[slot]):
				lo[slot] = free_skill(slot)
	return lo


static func free_skill(slot: String) -> String:
	## PROGRESSION: the slot's free skill (Surge for active, Demolish for map).
	for id in Rules.PROGRESSION["free_skills"]:
		if id in (Rules.ACTIVE_SKILLS if slot == "active" else Rules.MAP_SKILLS):
			return id
	return Rules.ACTIVE_SKILLS[0] if slot == "active" else Rules.MAP_SKILLS[0]


static func effective(faction: String, lo: Dictionary, has_relays: bool) -> Dictionary:
	## What a loadout plays as on a map: {"active", "map", "ultimate", "swapped": the replaced relay skill or ""}
	## (Sim._setup_skills' rule: a relay skill on a map without relays -> the faction's "map_no_relays").
	var out := {"active": Rules.skill_slot_id(faction, lo, "active"), "map": Rules.skill_slot_id(faction, lo, "map"),
			"ultimate": Rules.skill_slot_id(faction, lo, "ultimate"), "swapped": ""}
	if not has_relays and Rules.SKILLS[out["map"]].get("needs_relays", false):
		out["swapped"] = out["map"]
		out["map"] = str(Rules.FACTION_LOADOUT.get(faction, Rules.FACTION_LOADOUT["null"])["map_no_relays"])
	return out


static func set_pick(faction: String, slot: String, id: String) -> bool:
	## Equip a skill in a faction's preset and save. Returns whether it was saved (false: no storage).
	_ensure()
	if not Rules.FACTION_LOADOUT.has(faction) or not slot in ["active", "map"]:
		return false
	if not id in (Rules.active_pool() if slot == "active" else Rules.map_pool()):
		return false
	var p: Dictionary = picks.get(faction, {})
	p[slot] = id
	picks[faction] = p
	return save_all()


static func reset(faction: String) -> bool:
	_ensure()
	picks.erase(faction)
	return save_all()


static func is_default(faction: String) -> bool:
	var d: Dictionary = Rules.FACTION_LOADOUT.get(faction, Rules.FACTION_LOADOUT["null"])
	var lo := loadout_for(faction)
	return lo["active"] == d["active"] and lo["map"] == d["map"]


# ------------------------------------------------------------------ cosmetics (0.19.0, ARMIES > COSMETICS)
static func cosmetic_loadout_for(faction: String, raw := false) -> Dictionary:
	## Every family's pick for this faction, always all present, "default" filling in the rest. `raw`: the picks
	## as saved, locked ones included (the ARMIES page shows them as locked); otherwise what plays.
	_ensure()
	var p: Dictionary = cosmetic_picks.get(faction, {}) if Cosmetics.SKINS else {}   # SKINS OUT: saved picks are ignored
	var out := {}
	for family in Cosmetics.OPTIONS:
		var id := str(p.get(family, "default"))
		out[family] = id if raw or is_unlocked(id, family, faction) else "default"   # a locked pick plays as the default
	return out


static func set_cosmetic_pick(faction: String, family: String, id: String) -> bool:
	_ensure()
	if not Rules.FACTION_LOADOUT.has(faction) or not Cosmetics.OPTIONS.has(family) or not id in (Cosmetics.OPTIONS[family] as Array):
		return false
	var p: Dictionary = cosmetic_picks.get(faction, {})
	p[family] = id
	cosmetic_picks[faction] = p
	return save_all()


static func set_core_territory(v: String) -> bool:
	## CORE · ALL FACTIONS (0.19.2, Daniele: "goo/neon should be in the choice of cosmetic, as general core
	## one maybe"): global, not per faction - drives Rules.goo_territory at once and saves like the other picks.
	_ensure()
	if not v in ["neon", "goo"]:
		return false
	core_territory = v
	Rules.goo_territory = v == "goo"
	return save_all()


static func is_unlocked(item: String, family := "vat", faction := "") -> bool:
	## A cosmetic pick (Cosmetics.OPTIONS id of `family`) - PROGRESSION (0.20.1) asks Progression, the one place
	## unlocks live (open while Rules.UNLOCK_ALL_TESTING; the Graduate vat by the tutorial either way).
	return Progression.is_unlocked(Progression.cosmetic_item(family, item, faction))


static func save_all() -> bool:
	var cf := ConfigFile.new()
	for f in picks:
		for slot in picks[f]:
			cf.set_value(f, slot, picks[f][slot])
	for f in cosmetic_picks:
		for family in cosmetic_picks[f]:
			cf.set_value(f, "cosmetic_" + family, cosmetic_picks[f][family])
	cf.set_value("_core", "territory", core_territory)
	saved = cf.save(path) == OK
	return saved


static func map_has_relays(m: Dictionary) -> bool:
	## A map's data (MapBuilder.load_map) has a relay that moves something (Sim.has_relays, before setup).
	for n in m.get("nodes", []):
		if n.get("relay") != null and str(n.get("relay")) != "":
			return true
	return false


# ------------------------------------------------------------------ the room (menu -> Net)
static func send_to(net: Node, f: String) -> void:
	## Your preset for faction f becomes your room loadout: before JOIN / CREATE it rides in the register and
	## the roster, in a room it goes to the host (Net.set_loadout). Your ARMIES > COSMETICS pick rides the
	## same way (Net.set_cosmetic; spec I: "sends the local loadout in online player info"). `net` is the
	## Net autoload or a test's Net.
	net.set_loadout(loadout_for(f))
	net.set_cosmetic(cosmetic_loadout_for(f))


static func room_faction(net: Node, f: String) -> void:
	## The lobby's faction pick: the faction, and that faction's preset as your loadout.
	net.set_faction(f)
	send_to(net, f)


static func room_toggle_abilities(net: Node) -> void:
	## The lobby's ABILITIES ON / OFF (the host's room setting).
	net.toggle_abilities()


# ------------------------------------------------------------------ icons and texts
static var _icons := {}


static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var p := "res://assets/ui/skills/%s.svg" % id
		_icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]


static func skill_name(id: String) -> String:
	return str(Rules.SKILLS.get(id, {}).get("name", id))


static func cd_text(id: String) -> String:
	## "28 s" for the pools; the ultimate's charge: "~120 s charge" (Overdrive "~90 s charge").
	var sk: Dictionary = Rules.SKILLS.get(id, {})
	if str(sk.get("slot", "")) == "ultimate":
		return "~%d s charge" % int(Rules.ult_charge_time(id))
	return "%d s" % int(sk.get("cd", 0.0))


static func line(id: String) -> String:
	## One short line per skill, in shown numbers (Rules.SKILLS; the full sentence is Rules.SKILLS[id].desc).
	var s: Dictionary = Rules.SKILLS.get(id, {})
	match id:
		"surge":
			return "A line of yours +%d %% speed for %d s" % [_pct(s["mult"]), int(s["dur"])]
		"spore_burst":
			return "A vat makes %sx for %d s, within its cap" % [_x(s["mult"]), int(s["dur"])]
		"pivot":
			return "A vat is a %s of its level for %d s" % [Rules.GAT_NAME, int(s["dur"])]
		"fortify":
			return "A garrison takes %sx less damage for %d s" % [_x(s["div"]), int(s["dur"])]
		"scorch":
			return "A deck burns %d s: enemy lines lose up to %d" % [int(s["dur"]), int(s["cap_shown"])]
		"ghost_line":
			return "A decoy line: looks real, draws fire, never fights"
		"demolish":
			return "A deck falls after %d s, rebuilt after %d s" % [int(s["warn"]), int(s["down"])]
		"mire":
			return "Enemy lines on a deck %d %% slower for %d s" % [roundi((1.0 - float(s["slow"])) * 100.0), int(s["dur"])]
		"anchor":
			return "Lock a deck %d s: no relay moves it, no Wreck" % int(s["dur"])
		"bypass":
			return "A relay holds both of its states for %d s" % int(s["dur"])
		"relay_hack":
			return "Fire an enemy relay, or jam it +%d s" % int(s["jam"])
		"overdrive":
			return "%d s: lines +%d %% speed, doors %sx, fire any %d relays" % [int(s["dur"]), _pct(s["mult"]), _x(s.get("door", 1.0)), int(s["fires"])]
		"echo_split":
			return "%d moving lines spawn decoys that jam %d s" % [int(s["echoes"]), int(s["disrupt"])]
		"superbloom":
			if float(s["cap_shown"]) <= 0.0:          # ULTIMATES REWORK: uncapped, stacks with Spore Burst
				return "Every vat %sx for %d s, on top of Overtime" % [_x(s["mult"]), int(s["dur"])]
			return "Every vat %sx for %d s (at most +%d units)" % [_x(s["mult"]), int(s["dur"]), int(s["cap_shown"])]
		"core_meltdown":                               # POWERS (0.22.2): armed from the start of the trip
			return "Arm an attacking line: on arrival %d %% melts, %d kills a unit" % [roundi(float(s["share"]) * 100.0), int(s["kills_per"])]
		"relay_aegis":
			return "A node + neighbours: vats are %ss, %sx less damage, %d s" % [Rules.GAT_NAME, _x(s["div"]), int(s["dur"])]
		# POWERS (0.22.2)
		"quake":
			return "Your platform's bridges fall, back in %d s" % int(s["down"])
		"sever":
			return "A trap: any bridge drops in %s s, back in %d s" % [str(s["warn"]), int(s["down"])]
		"backwash":
			return "Shove enemy lines on a deck back where they came from"
		"sinkhole":
			return "An enemy structure sinks a tier (T1: destroyed)"
		"fog":
			return "Hide a circle from your enemies for %d s" % int(s["dur"])
		"portal":
			return "Link two nodes %d s: lines in one come out the other" % int(s["dur"])
		"evac":
			return "Force %d %% of an enemy garrison out of its node" % roundi(float(s["share"]) * 100.0)
	return str(s.get("desc", ""))


static func target_hint(id: String, stage := 0) -> String:
	## What the dock asks you to tap while a slot is armed.
	match str(Rules.SKILLS.get(id, {}).get("target", "none")):
		"own_line":
			return "tap an attacking line - it goes off on arrival" if id == "core_meltdown" else "tap one of your lines"   # (POWERS: armed at the start)
		"own_vat":
			return "tap one of your vats"
		"own_node":
			return "tap one of your nodes"
		"enemy_node":                                  # POWERS (Emergency Evac, offensive since 2026-10-07)
			return "tap an enemy node"
		"deck", "fixed_deck":
			if id == "sever":                          # THREE MOMENTS (2026-12-27): the bridges with enemies on them are lit full
				return "tap a bridge while enemies are on it"
			return "tap a bridge - it goes with both connectors" if id in Rules.DROP_SPAN_SKILLS else "tap a deck"   # DEMOLISH-TAP
		"relay":
			return "tap a relay"
		"enemy_relay":
			return "tap an enemy or neutral relay"
		"vat_to_node":
			return "tap the node it starts from" if stage == 0 else "tap where it goes"
		# POWERS (0.22.2)
		"own_platform":
			return "tap one of your platforms - its bridges fall"
		"enemy_structure":
			return "tap an enemy structure"
		"point":
			return "tap the centre of the fog"
		"node_pair":
			return "tap the entrance" if stage == 0 else "tap the exit"
	return ""


static func _pct(mult) -> int:
	return roundi((float(mult) - 1.0) * 100.0)


static func _x(v) -> String:
	var f := float(v)
	return str(int(f)) if f == floorf(f) else ("%.2f" % f).rstrip("0")
