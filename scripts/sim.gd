class_name Sim
extends RefCounted
## Game state and rules, no visuals. Deterministic for a given sequence of sends, time steps and
## seed. Rules: Docs/Game Design/Ooze Syndicate 2.0/01 Rules/GAME-RULES.md (§5 hordes, §6 nodes,
## §7 bridges, §8 relays, §10 Last Stand). Baked map layouts and plazas, ring Last Stand,
## always-on goo corridors; lines land Alpha 11 style (BRAWL). SIEGE (bridge combat: fights on decks,
## tug-of-war, recall, sieges on platforms, transit fights) was deleted 2026-11-23 - back from tag archive-2026-11-23.

signal captured(node_id: int, new_owner: String, old_owner: String)
signal finished(winner: String)

var nodes: Array = []          # see setup()
var edges: Array = []          # {a, b, modules, state, retracts}
var adj: Dictionary = {}       # node id -> Array of [neighbour id, edge index]
var hordes: Array = []         # see _new_horde()
var factions: Dictionary = {}  # seat -> faction
var homes: Dictionary = {}     # seat -> home node id
var time := 0.0
var over := false
var winner := ""
var events: Array = []         # telemetry: {t, type, ...}
var fx_events: Array = []      # for the view, drained every frame: falls, bursts, captures...
var combat_losses: Dictionary = {}   # seat -> units lost in combat
var fall_losses: Dictionary = {}     # seat -> units lost to falls (relays, Last Stand)
var fights: Array = []               # [horde id, horde id] contact pairs - a fight lasts to the death
var fight_info: Dictionary = {}      # "lo:hi" -> {kind: "frontline"/"rear", attacker: horde id} (for the view)
var relay_groups: Dictionary = {}    # "r"/"s"/"m" -> [sorted state keys]
var edge_controller: Dictionary = {} # edge index -> relay node id that fires it (-1 if none)
var _ctrl_edges: Dictionary = {}     # relay node id -> [edge indices] it fires (filled once in setup; read-only)
var collapsed: Dictionary = {}       # node id -> true once dropped by the Last Stand
var breaking: Dictionary = {}        # THE WAVE (0.22.3): edge index -> {a, b: m broken from that end, fa, fb: breaking from
                                     # that end, L: deck length, t: s toward the next segment} while a dropped node's deck
                                     # breaks outward (Rules.LAST_STAND_WAVE_STEP / _SEGMENT); gone from here = closed
var eliminated: Dictionary = {}      # seat -> true once the collapse took its last node
var last_stand_active := false
var last_stand_method := ""          # hidden until it starts, then revealed with the whole order
var last_stand_order: Array = []     # node ids in drop order (the final is never in it)
var last_stand_waves: Array = []     # maps 3.0: [[node ids]] - one ring per wave (plus relays / islands)
var last_stand_keep: Dictionary = {} # maps 3.0: node id -> true for the last ring (never falls)
var last_stand_warn: Dictionary = {} # node id -> true while under the 10 s warning
var v3 := false                      # a maps 3.0 map (baked layout, rings, plazas)
var _ring_orders: Dictionary = {}    # maps 3.0: method -> ring order (chaos: [orders])
var last_stand_final := -1
var last_stand_next := 0
var last_stand_warn_node := -1       # node under its 10 s warning (-1: none)
var last_stand_warn_t := 0.0         # seconds to the next drop (the ring's warning, then the gap between drops)
var last_stand_queue: Array = []     # the warned ring's platforms still to drop, in drop order (0.18.4)
var last_stand_wave := 20.0
var last_stand_gap := Rules.LAST_STAND_DROP_GAP_MAX   # maps 3.0: s between a ring's drops, fixed at the start (_fit_gap)
var ls_drop_gap_override := -1.0     # TUTORIAL: >= 0 forces the ring's drop gap (L7 pins Rules.LAST_STAND_DROP_GAP); -1 adaptive
var last_stand_corners: Array = []  # 0.18.7: home node ids of the match's seats in corner-cycle order
var _ls_corner_k := 0                # the corner the next planned drop aims at (carries across rings)
var _next_wave_at := 0.0
var very_last_stand_active := false  # 0.18.9: the post-ring stalemate breaker (Rules.VERY_LAST_STAND_TIME)
var vls_enabled := true              # TUTORIAL: false keeps the Very Last Stand off (every lesson but L7 / the first match)
var vls_gap_override := -1.0         # TUTORIAL: > 0 fixes the Very Last Stand's interval (start_very_last_stand_now)
var match_hard_end: float = Rules.MATCH_HARD_END   # TUTORIAL: a lesson moves the 7:00 end out of its way (INF)
var very_last_stand_gap := 0.0       # this match's current interval, derived from the survivor count
                                      # and the time left to Rules.MATCH_HARD_END (Daniele: "the time
                                      # between falls is due to the number of nodes") - reuses
                                      # last_stand_warn / last_stand_queue / last_stand_warn_node /
                                      # last_stand_warn_t so the badges, camera, fx and net snapshot
                                      # need no separate plumbing
var rng := RandomNumberGenerator.new()
var _next_id := 1
var match_seed := 0                  # the setup seed (the 7:00 draw line is picked by it)
# STRUCTURES 2.1 (0.18.10) - see the STRUCTURES 2.1 block before _setup_skills for the whole contract
var monsters: Array = []             # live monsters, see launch_monster()
var _next_monster := 1
# LAST STAND = QUOTA (Rules.quota, lab option quota_tier): side (the seat) -> quota points; launches pay at liftoff
var quota: Dictionary = {}
var quota_last_side = ""             # the side that held the latest platform to launch ("" = neutral / none yet)
var quota_reason := ""               # how a quota match ended: "unreachable" | "final" | "" (elimination, or not over)
var end_reason := ""                 # END RULES (12-11): how the match ended - "knockout" | "towers_only" | "quota" | "time" | ""
var draw_line := ""                # 7:00 with a neutral last platform: the DRAW call-out (Rules.DRAW_LINES)
var _forge_seats: Dictionary = {}    # seats holding a completed forge last step ("forge_lost" events)
# SKILLS 2.0 (0.18.7) - see the "skills" section at the end of this file for the API
var abilities_on := true             # Rules.abilities_on at setup (the match setting)
var loadouts: Dictionary = {}        # seat -> {"active": id, "map": id, "ultimate": id}
var skill_cd: Dictionary = {}        # seat -> {"active": s, "map": s} seconds of cooldown left
var ult_charge: Dictionary = {}      # seat -> 0..1 ultimate charge (1 = ready)
var ult_since: Dictionary = {}       # seat -> seconds since the match start or the last ultimate
var debug_prod: Dictionary = {}      # PROTO DEBUG: seat -> production multiplier (Rules.proto_debug only)
var effects: Array = []              # active skill effects, see _add_effect()
var demolished: Dictionary = {}      # edge index -> seconds until the demolished deck rebuilds
var _route_pts: Dictionary = {}      # ROUTED BRIDGES: edge index -> its baked path (Vector3s, a to b)
var _drawn: Dictionary = {}          # BRIDGE SPEED: edge index -> drawn metres rim to rim (travel_len)
var has_relays := false              # the map has at least one relay (Bypass / Relay Hack need one)
var _kill_credit: Dictionary = {}    # seat -> enemy units killed this step (ultimate charge)
var _fx_idx: Dictionary = {}         # "on:target" -> [effects] (rebuilt by _index_effects)
var _popped: Array = []              # decoys that touched an enemy this step (they dissolve)
var _down_seen: Dictionary = {}      # POWERS: edges whose "down" timer was set this step (_step_skills)
var ai_builds := false               # POWERS: set before setup() - a seat with no loadout gets a Rules.AI_LOADOUTS build
var catchup_on := true               # CATCH-UP (Rules.CATCHUP_*): lessons and campaign missions set it false (opt-in: true)
var _catchup: Dictionary = {}        # side (the seat) -> true while it trails; refreshed every step


func setup(map: Dictionary, positions: Dictionary, seats: Dictionary, seat_factions: Dictionary, seed_value: int = -1, seat_loadouts: Dictionary = {}) -> void:
	rng.seed = seed_value if seed_value >= 0 else int(Time.get_unix_time_from_system()) % 100000
	match_seed = int(rng.seed)
	factions = resolve_factions(seat_factions, seats.values() if not seats.is_empty() else seat_factions.keys(), match_seed)
	_map_last_stand = map.get("lastStand", {})
	Rules.rotor_wait = float(map.get("rotorWait", 0.0))   # the rotor test maps only (X-01..X-03)
	_route_pts.clear()
	_drawn.clear()
	var quota_rings: Dictionary = {}
	if Rules.quota and _map_last_stand.get("quota") is Dictionary:   # QUOTA (lab): the map's launch order (rings + orders)
		quota_rings = _map_last_stand["quota"].get("rings", {})
		_map_last_stand = _map_last_stand["quota"]
	v3 = map.has("layout")
	if v3:
		_ring_orders = _map_last_stand.get("orders", {})
	for n in map["nodes"]:
		var id: int = n["id"]
		var owner: String = seats.get(id, "")
		if owner != "":
			homes[owner] = id
		var relay: String = n["relay"] if n.get("relay") != null else ""
		if relay in Rules.RELAY_ARCHIVED and Rules.RELAY_SET:   # 3.0 RELAY SET (was lab relay_set): archived kinds never play
			push_warning("3.0 relay set: node %d's %s relay is archived; it plays as a plain node" % [id, relay])
			relay = ""
		# a relay node has no vat (GAME-RULES sec6, centreHasNoVat): it is a modest neutral
		# waypoint that must be fed from elsewhere, never a fortress at the map's centre
		var neutral = n.get("neutral") if v3 else null
		var tier := Rules.HOME_TIER if owner != "" \
				else (clampi(int(neutral["tier"]), 1, 4) if neutral is Dictionary \
				else (1 if v3 else (3 if (n["category"] == "final" or n.get("center", false)) and relay == "" else 1)))
		var units := float(Rules.HOME_UNITS if owner != "" else Rules.NEUTRAL_UNITS[tier])
		# STRUCTURES 2.1 node kinds (Rules.NODE_BUILDS): a relay; special = a strategic / final node or a
		# map-placed T4 (it holds only its vat); common = every other vat node
		var kind := "relay" if relay != "" else ("special" if str(n.get("category", "normal")) in ["strategic", "final"] \
				or (owner == "" and tier >= 4) else "common")
		if kind == "special" and owner != "":            # 3.0: a SPECIAL T4 is a neutral hotspot, never a home (a seat plays it common)
			kind = "common"
		var junction: String = str(n.get("junction", "")) if n.get("junction") != null else ""
		if junction != "":                              # JUNCTION: a deck junction or curve - no owner, no units, no structure
			kind = "junction"
			tier = 1
			units = 0.0
		if kind == "special" and owner == "":            # Daniele, 2026-09-27: a special node is always a T4 vat
			tier = 4
			units = float(Rules.SPECIAL_GARRISON)          # 3.0 HOTSPOT: its big neutral garrison (placeholder, Rules)
		nodes.append({
			"id": id, "pos": positions[id], "owner": owner, "tier": tier, "units": units,
			"category": n.get("category", "normal"), "center": n.get("center", false), "relay": relay,
			"ring": int(n.get("ring", 0)) if n.get("ring") != null else 0,
			"plaza": int(n["plaza"]) if n.get("plaza") != null else -1,
			"node_kind": kind,       # "common" / "relay" / "special" (fixed at setup); JUNCTION: "junction". 3.0 names: node_category()
			"edge_rule": str(n.get("edgeRule", "")) if n.get("edgeRule") != null else "",   # 3.0 HOOK: a node's special-bridge rule (next round; ignored now)
			"junction": junction,   # JUNCTION: the piece (Junction_X / T / Y / L / K / Fork, Curve_45 / 90; "" on a platform)
			"junction_yaw": float(n.get("junctionYaw", 0.0)) if junction != "" else 0.0,   # JUNCTION: degrees, ccw seen from above
			"lane": str(n.get("lane", "")),   # EXP Crossing: "over" on the raised lane's node (walked up its ramps, over its span)
			"streaming": {},        # {hid, remaining}: the one order the door is emitting
			"transit": {},          # seat -> {"units", "hordes": [Horde]}: passing-through this frame
			"node_loss": {},        # seat -> units/s lost on this platform last step (view)
			"buildable": [] if kind == "junction" else (Rules.NODE_BUILDS[kind] as Array).duplicate(),   # what the owner may place here
			"structure": "" if kind in ["relay", "junction"] else "vat",   # "vat" / "machinegoon" / "laser" / "forge" / "monster_hub" / ""
			"shot": {},             # laser / machinegoon fire for the fx: {"t", "target_horde", "kills", "pos"}
			"load": {},             # LAUNCHER TURRET: seat -> {"units", "faction"} loaded in the cannon this salvo
			"monster_ready_t": 0.0, # monster hub: match time from which its next monster may launch
			"hub_monster": -1,      # monster hub: id of its monster still out (-1: none)
			"attachment": "",       # LEGACY mirror of "structure" for views not yet on Structures 2.1 (_sync_legacy)
			"cannon_tier": 0,       # LEGACY mirror (3 while a laser stands: the old cannon's strongest look)
			"build_kind": "",       # "" / "vat" / "vat_restore" / "machinegoon" / "laser" / "forge" / "monster_hub"
			"build_timer": 0.0,     # seconds left on the current build
			"build_target": {},     # {"kind", "tier"} the view shows growing while build_timer runs
			"swap_cd": 0.0,         # seconds before the structure may be swapped again
			"gat_until": 0.0,       # PIVOT / HALO: match time at which this Gooket turns back into its vat (0: a structure of its own)
			"cannon_cd": 0.0,       # laser: seconds of recharge left after a burst (the cannon's code path)
			"cannon_burst": 0.0,    # laser: seconds left in the current burst (0 = not firing)
			"cannon_kill_left": 0.0,
			"cannon_target": Vector3.ZERO,
			"cannon_zone": 0,       # laser: the one bridge or platform this burst stays on (_zone_at)
			"relay_index": int(n.get("relayStart", 0)),   # current position in this relay's state cycle (retract: 0 out / 1 in);
			                        # 2026-10-28: a map may start a console / switch at another index (N-04 / N-24: the
			                        # shortcuts start DOWN, the console raises them - as their notes always said)
			"relay_pending": 0,     # the state a fired relay is moving to
			"relay_phase": "",      # "" / "warning" / "moving" / "away" (a switch out for a moment, relay_home)
			"relay_t": 0.0,         # seconds left in the phase
			"relay_home": -1,       # A SWITCH AWAY FOR A MOMENT (12-28): the position it comes back to (-1: it stays where it goes)
			"relay_cd": 0.0,        # cooldown before the next fire
			"relay_anim": {},       # {"delta", "closing": [edge], "opening": [edge], "pairs": {c: o}}
			"moving_edges": [],     # edges in motion this moment (closed to new routes)
			# RELAYS 3.0 PROTOTYPES: the kind's map parameters (ferry.dock, conveyor.dir, launcher.target, lift.level,
			# tilt.exits - 01 Rules/relays-proto-schema.md) and how long its current motion lasts (RELAY_MOVE otherwise)
			"proto": (n.get(relay) as Dictionary).duplicate(true) if Rules.is_proto(relay) and n.get(relay) is Dictionary else {},
			"relay_move": Rules.RELAY_MOVE,
			"armour": 1.0,          # VAT ARMOUR: garrison damage divisor now (Rules.ARMOUR_TIER, regains after a capture)
			"armour_cap": 1.0,      # ... the value it climbs to (the tier's on an owned vat, else 1.0)
			"armour_from": 1.0,     # ... its value at armour_t0 (match time) - armour is recomputed from these, never summed
			"armour_t0": 0.0,
		})
		# 0.25.3 HOTFIX (Daniele 2026-11-27: "old laser nodes that can t change to forge ... some maps that don t have optons to
		# build relay structures"): the ferry's console and the laser relay hold a laser OR a forge, like every relay's player
		# pie (the ferry took no structure in v1; the laser relay a laser only). No monster hub: players build none since 11-13.
		if relay in ["ferry", "laser_relay"]:             # LASER RELAY (Daniele 2026-11-09, WIP: "a relay that can only hold a
			nodes[-1]["buildable"] = ["laser", "forge"]   # laser, no other function"): replaces the round-R lift nodes; it moves
															# no deck, is never fired, holds a laser only (relay prices / tiers,
															# falls like any relay node)
		if relay == "launcher":                           # 2026-11-06 (Daniele: "it should occupy the relay building slot"): the
			nodes[-1]["buildable"] = []                   # launcher's cannon IS its building - nothing else is built there. The
			nodes[-1]["tier"] = clampi(int((nodes[-1]["proto"] as Dictionary).get("tier", 1)), 1, Rules.LAUNCHER_MAX_TIER)   # TURRET
			# (Desk dec-launcher-turret): tiers 1-3, T1 unless the map's "launcher": {"tier": n} says otherwise (the neutral
			# tier keeps sizing its garrison); it falls in the Last Stand like any node (his note: not indestructible)
		adj[id] = []
		if v3 and owner == "" and kind == "relay" and relay != "launcher" and neutral is Dictionary and str(neutral.get("structure", "")) in ["cannon", "laser", "forge"]:
			nodes[-1]["structure"] = "forge" if neutral["structure"] == "forge" else "laser"   # an armed relay (old cannons -> laser)
		if v3 and owner == "" and kind == "common" and neutral is Dictionary and str(neutral.get("structure", "")) == "machinegoon":
			nodes[-1]["structure"] = "machinegoon"        # round R (Daniele 2026-11-06): a map-placed neutral machinegoon - it
														# shoots every seat's lines; whoever takes the platform keeps it
		_sync_legacy(nodes[-1])
		var cap0 := armour_cap(nodes[-1])              # VAT ARMOUR: homes start fully armoured
		nodes[-1]["armour"] = cap0
		nodes[-1]["armour_from"] = cap0
		nodes[-1]["armour_cap"] = cap0
	for k in quota_rings:                                # QUOTA (lab): outer platforms launch first, homes last
		nodes[int(k)]["ring"] = int(quota_rings[k])
	var geo: Array = map["layout"]["edges"] if v3 else []
	for ek in range(map["edges"].size()):
		var e: Dictionary = map["edges"][ek]
		# EXP (maps E-*, 2026-10-28): a deck may carry `modules` (0.5 = a 2 m half bridge, 4 / 5 = 16 / 20 m spans, a flex
		# S-bridge's real length); else its tier's 1 / 2 / 3
		var mods: float = float(e["modules"]) if e.get("modules") != null else float({"S": 1, "M": 2, "L": 3}[e["tier"]])
		var st: String = e["state"] if e.get("state") != null else ""     # JSON stores "state": null
		var retracts: bool = e.get("retracts", false) == true or st == "ret"   # maps 3.0 spells a retract "ret"
		if st == "ret":
			st = ""
		# LAB JOINT (Daniele 2026-11-23, WP3; 3.0: Rules.JOINTS): two touching platforms of a cluster, joined with no
		# deck. It rides the plaza-link path (no deck, no pier, no relay, never breaks, no deck skill or effect targets it:
		# every deck check already skips plaza links) plus "joint": true for its own path (vat -> contact point -> vat).
		# With the option off the map is not offered (MapPool) and nothing here changes.
		var joint: bool = v3 and (e.get("joint", false) == true or str(e.get("kind", "")) == "joint") and Rules.JOINTS   # 3.0 JOINTS
		if joint:
			mods = 0.0
		edges.append({"a": int(e["from"]), "b": int(e["to"]), "modules": mods,
				"state": st, "retracts": retracts, "overpass": e.get("overpass", false) == true,
				"geo": geo[ek] if v3 else {}, "plaza": false,
				"relay_node": int(e["relay"]) if v3 and e.get("relay") != null else -1,
				# RELAYS 3.0 PROTOTYPES: "ferry" / "conveyor" / "lift" / "tilt" on a deck a prototype relay moves ("" on any
				# other); a lift deck's level; the gap a ferry crosses (m)
				"proto": str(e["proto"]) if e.get("proto") != null else "",
				"lift_level": int((e["lift"] as Dictionary).get("level", 0)) if e.get("lift") is Dictionary else 0,
				# RELAYS 3.0 round 3: a deck that is a map piece on its own (no relay): "belt": "AB" / "BA" on a
				# "proto": "conveyor" deck (the flow, from `from` to `to` = AB), "ferry": {"dock": "A" / "B"} on a
				# "proto": "ferry" deck (its clock starts in line / half a cycle on) - relays-proto-schema.md "Round 3"
				"belt": str(e["belt"]) if e.get("belt") != null else "",
				"ferry": (e["ferry"] as Dictionary).duplicate() if e.get("ferry") is Dictionary else {},
				"deck_m": float(e.get("deckMetres", 0.0)) if e.get("deckMetres") != null else 0.0})
		edges[-1]["kind"] = "joint" if joint else ("plaza" if edges[-1]["plaza"] else "deck")   # 3.0: read through edge_kind()
		if joint:
			edges[-1]["plaza"] = true
			edges[-1]["joint"] = true
		var i := edges.size() - 1
		adj[int(e["from"])].append([int(e["to"]), i])
		adj[int(e["to"])].append([int(e["from"]), i])
		if st != "":
			var prefix := st.substr(0, 1)
			if not relay_groups.has(prefix):
				relay_groups[prefix] = []
			if st not in relay_groups[prefix]:
				relay_groups[prefix].append(st)
	if v3:                                            # maps 3.0 plazas: every socket reaches every other
		var by_plaza := {}
		for n in nodes:
			if n["plaza"] >= 0:
				if not by_plaza.has(n["plaza"]):
					by_plaza[n["plaza"]] = []
				by_plaza[n["plaza"]].append(n["id"])
		for pid in by_plaza:
			var ids: Array = by_plaza[pid]
			for x in range(ids.size()):
				for y in range(x + 1, ids.size()):
					edges.append({"a": ids[x], "b": ids[y], "modules": 0, "state": "", "retracts": false,
							"overpass": false, "geo": {}, "plaza": true, "relay_node": -1, "proto": "", "lift_level": 0, "deck_m": 0.0,
							"belt": "", "ferry": {}})
					var pi := edges.size() - 1
					adj[ids[x]].append([ids[y], pi])
					adj[ids[y]].append([ids[x], pi])
	for k in relay_groups:
		(relay_groups[k] as Array).sort()
	var prefix_kind := {"r": "rotation", "s": "switch", "m": "remote"}
	for i in range(edges.size()):                    # which relay node governs each relay-controlled edge
		var e: Dictionary = edges[i]
		if e.get("proto", "") != "" and e["relay_node"] >= 0:   # RELAYS 3.0 PROTOTYPES: the deck names its relay
			edge_controller[i] = e["relay_node"]
			continue
		if e["state"] == "" and not e["retracts"]:
			continue
		if v3 and e["relay_node"] >= 0:                 # maps 3.0 names the controlling relay
			edge_controller[i] = e["relay_node"]
			continue
		var want: String = "retract" if e["retracts"] else prefix_kind[e["state"].substr(0, 1)]
		var ctrl := -1
		for end in [e["a"], e["b"]]:
			if nodes[end]["relay"] == want:
				ctrl = end
		if ctrl < 0 and want == "remote":                # a remote console is wired to decks elsewhere
			for n in nodes:
				if n["relay"] == "remote":
					ctrl = n["id"]
					break
		edge_controller[i] = ctrl
	_ctrl_edges = {}
	for i in edge_controller:                        # per-relay lists, ascending edge order (read-only)
		if not _ctrl_edges.has(edge_controller[i]):
			_ctrl_edges[edge_controller[i]] = []
		_ctrl_edges[edge_controller[i]].append(i)
	_movers = null
	_rest_links = {}
	_held_cache = {}
	_setup_proto()
	_setup_skills(seat_loadouts)


func _setup_lab_gat_start() -> void:
	## LAB card GOOGATLING (WP4, option gat_start; the map format has no owned start structure): each seat starts owning a
	## full T1 Googatling on the platform next to its home - a joint neighbour when the home is in a cluster, else the nearest
	## linked node; the lowest id wins a tie, so mirrored maps stay mirror-fair.
	for seat in homes:
		var home: int = homes[seat]
		var pick := -1
		var pick_joint := false
		var pick_d := INF
		for link in adj[home]:
			var nb: int = link[0]
			var m: Dictionary = nodes[nb]
			if m["owner"] != "" or m["node_kind"] != "common":
				continue
			var j: bool = edge_kind(link[1]) == "joint"
			var d: float = (m["pos"] as Vector3).distance_to(nodes[home]["pos"])
			if pick < 0 or (j and not pick_joint) or (j == pick_joint and (d < pick_d - 0.01 or (absf(d - pick_d) <= 0.01 and nb < pick))):
				pick = nb
				pick_joint = j
				pick_d = d
		if pick < 0:
			continue
		var n: Dictionary = nodes[pick]
		n["owner"] = seat
		n["structure"] = "machinegoon"
		n["tier"] = 1
		n["units"] = gat_cap(n)
		_sync_legacy(n)
		var cap := armour_cap(n)
		n["armour"] = cap
		n["armour_from"] = cap
		n["armour_cap"] = cap


var _map_last_stand: Dictionary = {}


static func resolve_factions(wanted: Dictionary, seats: Array, seed_value: int) -> Dictionary:
	## PER-SEAT FACTIONS (0.19.2): seat -> faction for these seats. `wanted[seat]` is a faction id (Rules.FACTIONS)
	## or "random" (or missing / unknown): each random seat gets its own pick, preferring a faction no other seat
	## has, drawn from `seed_value` (the match seed: host and guests resolve the same). Sim.setup runs this on
	## its `seat_factions` argument; main may call it first (e.g. to colour seats by faction).
	var out := {}
	for seat in seats:
		var f := str(wanted.get(seat, "random"))
		if Rules.FACTIONS.has(f):
			out[seat] = f
	var pick := RandomNumberGenerator.new()
	pick.seed = seed_value * 31 + 7
	var names: Array = Rules.FACTIONS.keys()
	names.sort()
	var order := seats.duplicate()
	order.sort()
	for seat in order:
		if out.has(seat):
			continue
		var free := names.filter(func(x): return not x in out.values())
		var pool: Array = free if not free.is_empty() else names
		out[seat] = pool[pick.randi_range(0, pool.size() - 1)]
	return out


func controlled_edges(node_id: int) -> Array:
	## The edges this relay fires. Cached at setup; callers must not modify the returned array.
	return _ctrl_edges.get(node_id, [])


# ------------------------------------------------------------------ orders
func send(from_id: int, to_id: int, fraction: float) -> Dictionary:
	## Order a send; returns the new horde or {} if the order is not possible.
	## Units leave the vat only as the door emits them into the line (Rules.exit_rate()); until then
	## they stay in the vat's count and are still the player's to order. A new send takes over the
	## previous order's not-yet-emitted part (Daniele, 2026-09-25).
	var src: Dictionary = nodes[from_id]
	if over or from_id == to_id or src["owner"] == "":
		return {}
	if src["node_kind"] == "junction" or nodes[to_id]["node_kind"] == "junction":   # JUNCTION: never a source or a target
		return {}
	var count := floorf(src["units"] * fraction)
	if count < 1.0:
		return {}
	var route := find_route(from_id, to_id)
	if route.size() < 2:
		return {}
	if not src["streaming"].is_empty():
		_end_streaming(src, "superseded")
	var h := _new_horde(src["owner"], count, route)
	hordes.append(h)
	src["streaming"] = {"hid": h["id"], "remaining": count}
	events.append({"t": time, "type": "send", "seat": h["owner"], "from": from_id, "to": to_id, "units": count,
			"target_owner": nodes[to_id]["owner"]})
	return h


func hold(node_id: int) -> bool:
	## HOLD (Daniele, 2026-11-03): an order to the origin itself. Like any redirect, only the units still in the vat stop
	## (the door stops emitting); whatever is already out on the bridge is committed and walks on. False: nothing queued.
	if over or node_id < 0 or node_id >= nodes.size():
		return false
	var src: Dictionary = nodes[node_id]
	if src["owner"] == "" or src["streaming"].is_empty():
		return false
	_end_streaming(src, "held")
	return true


# ------------------------------------------------------------------ structures 2.1 (0.18.10)
static func has_vat(n: Dictionary) -> bool:
	## A producing vat stands here (not a machinegoon, not a relay structure).
	return n["structure"] == "vat"


static func vat_cost(n: Dictionary) -> int:
	## The next vat upgrade's price (0: none - owned vats stop at T3, Rules.VAT_MAX_UPGRADE).
	return Rules.VAT_COST.get(n["tier"], 0) if n["tier"] < Rules.VAT_MAX_UPGRADE else 0


# ---------------------------------------------------------------- OOZE 3.0 categories and edge kinds (WP1)
static func node_category(n: Dictionary) -> String:
	## 3.0 node category (Daniele 2026-11-27; Rules.NODE_CATEGORIES): "normal" (a vat or a Googatling, T1-T3), "special" (a
	## T4 vat: indestructible, irreplaceable), "relay" (a laser or a juicer), "relay_special" (the launcher's slot; no launcher
	## in 0.30.0); "junction" for a deck junction (legacy maps).
	match str(n["node_kind"]):
		"special":
			return "special"
		"relay":
			return "relay_special" if n["relay"] == "launcher" else "relay"
		"junction":
			return "junction"
	return "normal"


static func is_special(n: Dictionary) -> bool:
	## A SPECIAL node: always a T4 vat - no power lowers or removes it, no build replaces it, a capture keeps its tier.
	return str(n["node_kind"]) == "special"


static func edge_kind_of(e: Dictionary) -> String:
	## The one read of an edge's role (plan sec 2.2 hook): "deck" (a bridge), "joint" (touching platforms, no deck) or, on
	## legacy maps, "plaza" (a plaza link). New roles (toll, tar, lock) add a kind and a branch here, never a new flag.
	if e.get("joint", false) == true:
		return "joint"
	return str(e.get("kind", "plaza" if e.get("plaza", false) else "deck"))


func edge_kind(ei: int) -> String:
	return edge_kind_of(edges[ei])


static func vat_paused(n: Dictionary) -> bool:
	## VAT COLUMN (Daniele, 2026-11-07): a vat whose upgrade (blueprint) is filling makes nothing until it is done.
	return Rules.VAT_UPGRADE_PAUSES and n["build_kind"] == "vat" and n["structure"] == "vat"


static func build_progress(n: Dictionary) -> float:
	if n["build_kind"] == "":
		return 1.0
	return clampf(1.0 - n["build_timer"] / Rules.BUILD_SECONDS, 0.0, 1.0)


static func _sync_legacy(n: Dictionary) -> void:
	## Keeps the pre-2.1 "attachment" / "cannon_tier" fields readable for views not yet on "structure": a laser
	## reads as the old T3 cannon, a forge as the forge, a monster hub as itself, anything else as "".
	var st: String = n["structure"]
	n["attachment"] = "cannon" if st == "laser" else (st if st in ["forge", "monster_hub"] else "")
	n["cannon_tier"] = 3 if st == "laser" else 0


func production(n: Dictionary) -> float:
	## Units/s this vat makes now: tier x faction x skills (Spore Burst, Superbloom, Aegis; Echo jams it).
	return _base_production(n) * prod_mult(n)


static func gat_cap(n: Dictionary) -> float:
	## GOOGAT: the most ammo it makes on its own = the node's cap at its tier (its ammo IS its garrison; 0: no GooGat here).
	if n["structure"] != "machinegoon":
		return 0.0
	return float(Rules.CAPS[clampi(int(n["tier"]), 1, 4)])


func gat_rate(n: Dictionary) -> float:
	## GOOGAT: ammo (garrison units) made per second now: Rules.GOOGATLING_PROD x the same-tier vat's rate - an owned one
	## through production() (faction stat, production skills, an Echo jam stops it), a neutral one at the plain half rate.
	if n["structure"] != "machinegoon":
		return 0.0
	if n["owner"] != "":
		return production(n)
	if not Rules.NEUTRAL_REGEN:                        # Daniele 2026-11-11: a neutral node regrows nothing (readouts read 0)
		return 0.0
	return 0.0 if is_disrupted(n["id"]) else float(Rules.PROD[clampi(int(n["tier"]), 1, 3)]) * Rules.GOOGATLING_PROD


static func gat_fire_rate(n: Dictionary) -> float:
	## GOOGAT: garrison units fired per second while a target is in range (= kills/s before Anchor).
	## LAB option gat_power (lab4 job 5; Daniele: "feels not powerful enough"): x this rate (1.0 outside the lab).
	var t: int = clampi(int(n["tier"]), 1, 4)
	return float(Rules.MACHINEGOON_RATE.get(t, Rules.MACHINEGOON_RATE.get(str(t), 8.0))) * Rules.GAT_POWER


static func gat_ammo() -> float:
	## LAB option gat_ammo (lab4 job 5; Daniele: "not sure about it shooting the troops inside or if it does shouldn t be a 1 to 1
	## bu lower ratio"): own garrison units spent per unit killed. 1.0 = the real game (one unit per kill); 0.5 = one per two
	## kills; 0 = free (it then fires with an empty garrison too).
	return Rules.GAT_AMMO                                 # 3.0: 1 unit per 3 kills (Daniele 11-27)


func _base_production(n: Dictionary) -> float:
	var held := turned(n)
	if held and not _in_halo(n):                           # PIVOT: no units made while the vat is a Gooket; HALO: its vats go on as vats
		return 0.0
	if n["owner"] != "" and n["structure"] == "machinegoon" and not held:   # GOOGAT: its ammo = its garrison, grown at half the vat rate
		return Rules.PROD[clampi(int(n["tier"]), 1, 3)] * stat(n["owner"], "production") * Rules.GOOGATLING_PROD
	if n["owner"] == "" or not (held or has_vat(n)):
		return 0.0
	if vat_paused(n):                                      # VAT COLUMN: paused while the blueprint fills
		return 0.0
	var p: float = (Rules.SPECIAL_PROD if is_special(n) else float(Rules.PROD[n["tier"]])) * stat(n["owner"], "production")   # 3.0: SPECIAL = the most
	if Rules.proto_debug and not debug_prod.is_empty():   # PROTO DEBUG: MY PRODUCTION (readouts follow it too)
		p *= float(debug_prod.get(n["owner"], 1.0))
	return p * Rules.CATCHUP_PRODUCTION if _catchup.has(n["owner"]) else p


func catchup_sides() -> Dictionary:
	## CATCH-UP: side -> true for every side holding fewer than Rules.CATCHUP_NODE_RATIO of the leading side's nodes
	## (owned nodes of any kind; a side = the seat). Off: {}.
	if not catchup_on:
		return {}
	var held := {}
	for s in factions.keys():
		held[s] = 0
	for n in nodes:
		if n["owner"] != "" and not collapsed.get(n["id"], false):
			var side: String = n["owner"]
			held[side] = int(held.get(side, 0)) + 1
	var lead := 0
	for side in held:
		lead = maxi(lead, int(held[side]))
	var out := {}
	for side in held:
		if float(held[side]) < float(lead) * Rules.CATCHUP_NODE_RATIO:
			out[side] = true
	return out


func catchup_active(seat: String) -> bool:
	## CATCH-UP: is this seat's side producing +15 % now (the HUD tag)? Recounts from the nodes: an online guest never
	## steps its Sim (Net snapshots carry the owners), so the HUD's call keeps its tag and production readout current.
	_catchup = catchup_sides()
	return _catchup.has(seat)


func node_cap(n: Dictionary) -> float:
	## The node's capacity (its tier's cap): the halo tiers and the shared cap read it.
	if is_special(n):                                    # 3.0 SPECIAL T4 hotspot (Rules.SPECIAL_CAP)
		return float(Rules.SPECIAL_CAP)
	return float(Rules.CAPS.get(n["tier"], Rules.CAPS[1]))


func build_cost(n: Dictionary, kind: String) -> int:
	## What building `kind` here costs now (units from the node's garrison).
	match kind:
		"vat":
			return Rules.VAT_RESTORE_COST                # a machinegoon gives way to the vat again (15 shown, Daniele 2026-09-27)
		"machinegoon":
			return Rules.MACHINEGOON_COST[1]
		"laser":
			return Rules.LASER_COST
		"forge":
			return Rules.FORGE_COST
		"monster_hub":
			return Rules.MONSTER_HUB_COST
	return 0


func _node_open(node_id: int) -> bool:
	return node_id >= 0 and node_id < nodes.size() and not collapsed.get(node_id, false) and not over


func has_hub(seat: String) -> bool:
	## Does this seat hold (or build) a monster hub? One per player.
	for n in nodes:
		if n["owner"] == seat and not collapsed.get(n["id"], false) \
				and (n["structure"] == "monster_hub" or n["build_kind"] == "monster_hub"):
			return true
	return false


const STRUCTURE_NAMES := {"vat": "Vat", "machinegoon": Rules.GAT_NAME, "laser": "Laser tower", "forge": Rules.JUICER,
		"monster_hub": "Monster hub"}


func can_build(node_id: int, seat: String, kind: String) -> String:
	## "" if `seat` may build `kind` on this node now, else the refusal line for a toast. Kinds: "vat" (a
	## machinegoon back to its vat), "machinegoon", "laser", "forge", and "monster_hub".
	if kind == "machingoon":                          # 0.19.2 spelling fix; old id accepted for one release
		kind = "machinegoon"
	if not _node_open(node_id):
		return "That node is gone"
	var n: Dictionary = nodes[node_id]
	if n["owner"] != seat:
		return "Not your node"
	if n["build_kind"] != "":
		return "Construction already in progress"
	if turned(n):
		return "It turns back into a vat in %d s" % turned_left(n)
	if not kind in STRUCTURE_NAMES:
		return "Unknown structure"
	if not kind in n["buildable"]:
		match n["node_kind"]:
			"relay":
				return "A relay holds a Laser tower or a %s" % Rules.JUICER
			"special":
				return "A special node holds only its vat"
		return "A node holds a vat or a %s" % Rules.GAT_NAME
	if n["structure"] == kind:
		return "A %s already stands here" % STRUCTURE_NAMES[kind]
	if n["structure"] != "" and n["swap_cd"] > 0.0:
		return "Swap ready in %d s" % int(ceil(n["swap_cd"]))
	if kind == "monster_hub" and has_hub(seat):
		return "One Monster hub per player - you already have one"
	var cost := build_cost(n, kind)
	if n["units"] < cost:
		return "%s needs %d units (%d here)" % [STRUCTURE_NAMES[kind], Rules.shown(cost), Rules.shown(n["units"])]
	return ""


func build(node_id: int, seat: String, kind: String) -> bool:
	if kind == "machingoon":                          # 0.19.2 spelling alias (see can_build)
		kind = "machinegoon"
	## Start building `kind` (see can_build). Paid from the node's garrison when
	## it starts; completes after Rules.BUILD_SECONDS. A swap (vat <-> machinegoon, or one relay structure for
	## another) keeps the tier and starts Rules.SWAP_COOLDOWN when it completes.
	if can_build(node_id, seat, kind) != "":
		return false
	var n: Dictionary = nodes[node_id]
	n["units"] -= build_cost(n, kind)
	var build_kind := "vat_restore" if kind == "vat" else kind
	var tier: int = n["tier"] if kind in ["vat", "machinegoon"] else 1
	_start_build(n, build_kind, {"kind": kind, "tier": tier})
	return true


func can_upgrade(node_id: int, seat: String) -> String:
	## "" if the vat or machinegoon here can go up a tier now, else the refusal line.
	if not _node_open(node_id):
		return "That node is gone"
	var n: Dictionary = nodes[node_id]
	if n["owner"] != seat:
		return "Not your node"
	if n["build_kind"] != "":
		return "Construction already in progress"
	if turned(n):
		return "It turns back into a vat in %d s" % turned_left(n)
	var st: String = n["structure"]
	if n["relay"] == "launcher":                       # LAUNCHER TURRET: T1 -> T2 -> T3 (Desk dec-launcher-turret)
		if n["tier"] >= Rules.LAUNCHER_MAX_TIER:
			return "Launcher is already at max tier"
		if n["relay_phase"] != "":
			return "The launcher is busy - upgrade it between salvos"
	elif st == "vat":
		if n["tier"] >= 4:
			return "Vat is already at max tier"
		if n["tier"] >= Rules.VAT_MAX_UPGRADE:
			return "Vats stop at T3 - a T4 only stands where the map puts it"
	elif st == "machinegoon":
		if n["tier"] >= 3:
			return "%s is already at max tier" % Rules.GAT_NAME
	elif st == "":
		return "Nothing to upgrade here"
	else:
		return "A %s has no further tier" % STRUCTURE_NAMES.get(st, st)
	var cost := upgrade_cost(n)
	if n["units"] < cost:
		return "Upgrade needs %d units (%d here)" % [Rules.shown(cost), Rules.shown(n["units"])]
	return ""


func upgrade(node_id: int, seat: String) -> bool:
	## The vat (T1 -> T2 -> T3) or the machinegoon (T1 -> T2 -> T3) goes up a tier: paid now, Rules.BUILD_SECONDS.
	if can_upgrade(node_id, seat) != "":
		return false
	var n: Dictionary = nodes[node_id]
	n["units"] -= upgrade_cost(n)
	var kind: String = "launcher" if n["relay"] == "launcher" else n["structure"]
	_start_build(n, kind, {"kind": kind, "tier": n["tier"] + 1})
	return true


func upgrade_cost(n: Dictionary) -> int:
	## What the next tier costs here right now (HUD; 0 = no upgrade).
	if n["relay"] == "launcher":
		return int(Rules.LAUNCHER_COST.get(int(n["tier"]) + 1, 0)) if int(n["tier"]) < Rules.LAUNCHER_MAX_TIER else 0
	if n["structure"] == "machinegoon":
		return Rules.MACHINEGOON_COST.get(n["tier"] + 1, 0) if n["tier"] < 3 else 0
	if n["structure"] == "vat":
		return vat_cost(n)
	return 0


func structure_order(seat: String, action: String, node_id: int, args := {}) -> Array:
	## One structure order for `seat`, validated here: [accepted, feedback line] (main.perform can hand its
	## structure orders - offline and guests' via Net - straight to this). action: "upgrade"; "build" (args
	## "kind"); "launch_monster" (args "to"); and the pre-2.1 names "build_cannon" (-> laser),
	## "build_forge", "restore" (-> vat).
	var kind := ""
	match action:
		"upgrade":
			var why := can_upgrade(node_id, seat)
			if why != "":
				return [false, why]
			var cost := upgrade_cost(nodes[node_id])
			upgrade(node_id, seat)
			return [true, ("Upgrade started - %d units, %d s" % [Rules.shown(cost), int(Rules.BUILD_SECONDS)])
					+ (" - vat paused" if vat_paused(nodes[node_id]) else "")]
		"launch_monster":
			var why := launch_monster(node_id, seat, int(args.get("to", -1)))
			if why != "":
				return [false, why]
			return [true, "Monster launched - %d units, next in %d s" % [Rules.shown(Rules.MONSTER_COST), int(Rules.MONSTER_COOLDOWN)]]
		"build":
			kind = str(args.get("kind", ""))
		"build_cannon":
			kind = "laser"
		"build_forge":
			kind = "forge"
		"restore":
			kind = "vat"
		_:
			return [false, ""]
	var why2 := can_build(node_id, seat, kind)
	if why2 != "":
		return [false, why2]
	var cost2 := build_cost(nodes[node_id], kind)
	build(node_id, seat, kind)
	return [true, "%s construction started - %d units, %d s" % [STRUCTURE_NAMES[kind], Rules.shown(cost2), int(Rules.BUILD_SECONDS)]]


# pre-2.1 entry points (hud.gd / main.gd / tests/balance_*.gd still call them): thin wrappers
func upgrade_vat(node_id: int) -> bool:
	var n: Dictionary = nodes[node_id]
	return n["structure"] == "vat" and upgrade(node_id, n["owner"])


func build_attachment(node_id: int, kind: String) -> bool:
	## "cannon" builds the laser tower now; "forge" the forge (relay nodes only).
	return build(node_id, nodes[node_id]["owner"], "laser" if kind == "cannon" else kind)


func restore_vat(node_id: int) -> bool:
	## A machinegoon gives way to its vat again (Structures 2.1: special nodes hold only their vat).
	return build(node_id, nodes[node_id]["owner"], "vat")


func upgrade_structure(node_id: int) -> bool:
	## Alpha 11 double-tap: upgrades whatever is there (vat or machinegoon).
	return upgrade(node_id, nodes[node_id]["owner"])


func _start_build(n: Dictionary, kind: String, target: Dictionary) -> void:
	n["build_kind"] = kind
	n["build_timer"] = Rules.BUILD_SECONDS
	n["build_target"] = target
	events.append({"t": time, "type": "build_start", "node": n["id"], "seat": n["owner"], "kind": kind})


func _finish_build(n: Dictionary) -> void:
	var kind: String = n["build_kind"]
	var target: Dictionary = n["build_target"]
	n["build_kind"] = ""
	n["build_target"] = {}
	if kind == "launcher":                             # LAUNCHER TURRET: an upgrade (the cannon grows a tier)
		n["tier"] = clampi(int(target.get("tier", n["tier"] + 1)), 1, Rules.LAUNCHER_MAX_TIER)
	elif kind in ["vat", "machinegoon"] and n["structure"] == kind:
		n["tier"] = mini(int(target.get("tier", n["tier"] + 1)), 4)   # an upgrade
	else:
		var st: String = "vat" if kind == "vat_restore" else kind
		if n["structure"] != "":                       # a swap
			n["swap_cd"] = Rules.SWAP_COOLDOWN
		n["structure"] = st
		if st in ["vat", "machinegoon"]:
			n["tier"] = clampi(int(target.get("tier", n["tier"])), 1, 4)
		n["cannon_cd"] = 0.0
		n["cannon_burst"] = 0.0
		n["shot"] = {}
		if st == "monster_hub":
			n["monster_ready_t"] = time + Rules.MONSTER_COOLDOWN   # charges from the hub's completion
	_sync_legacy(n)
	events.append({"t": time, "type": "build_done", "node": n["id"], "seat": n["owner"], "kind": kind})
	fx_events.append({"type": "build_done", "node": n["id"]})


var rockets: Array = []              # GOO ROCKETS in the air (Rules.GAT_ROCKETS): {id, node, seat, tier, hid, slot, load, t0, land, from, at}
var _next_rocket := 1


func _step_structures(dt: float) -> void:
	## Builds complete after Rules.BUILD_SECONDS. A laser bursts for LASER_BURST s, killing up to LASER_KILL
	## units outright (Alpha 11: body kills bypass HP), then recharges AFTER the burst. ONE BRIDGE PER BURST (Daniele,
	## 2026-12-26: "the laser kills anything for the duration it shoots but only on the bridge it targets"): a burst stays on
	## the bridge (or platform) its beam lands on at the start; every enemy line there is hit, and only the bodies standing
	## on it within LASER_RANGE die (_laser_kill). Nobody left there = the burst ends. A machinegoon streams at the nearest enemy line in range, MACHINEGOON_RATE[tier] kills/s.
	## "In range" = any part of the line, not only its head (Daniele, 2026-09-28); each line's body is traced
	## once per step (_body), for every tower.
	_bodies.clear()
	if not rockets.is_empty():
		_step_rockets()
	for n in nodes:
		if turned(n) and time + 0.0001 >= float(n["gat_until"]):
			_turn_back(n)
		if n["swap_cd"] > 0.0:
			n["swap_cd"] = maxf(0.0, n["swap_cd"] - dt)
		if n["owner"] == "" or n["build_kind"] == "":
			continue
		n["build_timer"] -= dt
		if n["build_timer"] <= 0.0:
			_finish_build(n)
	for n in nodes:
		if n["structure"] == "machinegoon":
			if Rules.GAT_ROCKETS:
				_fire_battery(n, dt)
			else:
				_fire_machinegoon(n, dt)
			continue
		if n["structure"] != "laser" or is_disrupted(n["id"]):   # (a NEUTRAL laser fires too; on a relay only at lines attacking it: _attackers_only)
			n["cannon_burst"] = 0.0                       # (an Echo Split echo jams it: no burst, no recharge)
			continue
		if n["cannon_burst"] > 0.0:
			var zone: int = n["cannon_zone"]
			var targets := _attackers_only(n, _hordes_in_range(n, Rules.LASER_RANGE)).filter(
					func(h): return not _in_beam(n, h, zone).is_empty())
			if targets.is_empty():
				n["cannon_burst"] = 0.0
				n["cannon_cd"] = Rules.LASER_RECHARGE
				continue
			var budget: float = minf(n["cannon_kill_left"], Rules.LASER_KILL / Rules.LASER_BURST * dt)
			n["cannon_kill_left"] -= budget
			var each: float = budget / targets.size()
			var killed := 0.0
			var first: int = targets[0]["id"]
			for h in targets:
				var hit := _laser_kill(n, h, zone, each * _cannon_mult(h))   # Anchor: half kills on the caster's lines
				killed += float(hit[0])
				if h["id"] == first:
					n["cannon_target"] = hit[1]                  # (after the kill: the head it pulled back)
			n["shot"] = {"t": time, "target_horde": first, "kills": killed, "pos": n["cannon_target"]}
			n["cannon_burst"] -= dt
			if n["cannon_burst"] <= 0.0 or n["cannon_kill_left"] <= 0.0:
				n["cannon_burst"] = 0.0
				n["cannon_cd"] = Rules.LASER_RECHARGE
			continue
		n["cannon_cd"] -= dt
		if n["cannon_cd"] > 0.0:
			continue
		var aim := []
		for h in _attackers_only(n, _hordes_in_range(n, Rules.LASER_RANGE)):
			aim = _laser_aim(n, h)
			if not aim.is_empty():
				break                                     # (a line the beam cannot hit is passed over: no burst, no recharge for it)
		if aim.is_empty():
			continue
		n["cannon_burst"] = Rules.LASER_BURST
		n["cannon_kill_left"] = Rules.LASER_KILL
		n["cannon_zone"] = aim[0]
		n["cannon_target"] = aim[1]
		events.append({"t": time, "type": "cannon_burst", "node": n["id"], "seat": n["owner"]})
		fx_events.append({"type": "cannon", "node": n["id"]})


func _attackers_only(n: Dictionary, lines: Array) -> Array:
	## PREBUILT RELAY BUILDINGS HOLD FIRE (Daniele 2026-11-11: "prebuilt buildings on relays do NOT shoot players until
	## conquered, but defend when troops attack them"): a NEUTRAL relay's laser fires only at lines marching onto it. Once a
	## seat owns it, it fires at every enemy line in range - also on a nearby bridge it does not connect to (Daniele
	## 2026-11-11: the laser relay may hit troops on such a bridge; range is distance only, no edge check). Neutral
	## machinegoons on common nodes keep "neutral shoot all" (2026-11-06): the rule names relays only.
	if n["owner"] != "" or n["node_kind"] != "relay":
		return lines
	return lines.filter(func(h): return int(h["target"]) == int(n["id"]))


func _fire_machinegoon(n: Dictionary, dt: float) -> void:
	## GOOGAT (id "machinegoon", Daniele 2026-11-06 + Desk dec-googatling): its AMMO IS ITS GARRISON (n["units"], grown at half
	## the vat rate up to the node's cap; lines walking in add to it). One stream at the nearest enemy line with any part
	## within MACHINEGOON_RANGE fires that garrison at gat_fire_rate (one unit per kill) until it is empty, then each unit as
	## soon as it is made (fire > production: a long column runs it dry unless new units enter). Single target, good against
	## trickles, weak against big blobs. Jammed by an Echo Split echo like a vat. A neutral one fires its neutral garrison at
	## every seat (Daniele 2026-11-06: "neutral shoot all").
	if is_disrupted(n["id"]):
		return
	var ammo := gat_ammo()                                              # LAB gat_ammo: units spent per kill (1.0 = the real game)
	if ammo > 0.0 and float(n["units"]) <= 0.0001:
		return
	var reach := gat_reach()
	var targets := _hordes_in_range(n, reach)
	if targets.is_empty():
		return
	var c: Vector3 = n["pos"]
	var best: Dictionary = targets[0]
	var best_d := INF
	for h in targets:
		var d: float = _body_dist2(h, c)
		if d < best_d:
			best_d = d
			best = h
	var fire: float = gat_fire_rate(n) * dt
	if ammo > 0.0:
		fire = minf(fire, float(n["units"]) / ammo)                      # the garrison caps the burst: empty = trickle
	var mult := _cannon_mult(best)                                      # Anchor halves these too (Daniele, 2026-09-27)
	var kill: float = minf(fire * mult, best["units"])
	n["units"] = maxf(0.0, float(n["units"]) - (kill / mult if mult > 0.0 else fire) * ammo)
	var at := _hit_point(n, best, reach)
	var hid: int = best["id"]
	_structure_kill(n, best, kill, "machinegoon")
	n["shot"] = {"t": time, "target_horde": hid, "kills": kill, "pos": at, "trickle": fire < gat_fire_rate(n) * dt * 0.99}


static func gat_reach() -> float:
	## How far a Googatling reaches from its node centre. LAB option gat_own_platform (Daniele 2026-11-23: "covers only its node
	## area not beyond (or we have spawn kill)"): only the bodies on its own platform (within Rules.R, the rim), never a
	## neighbour platform or a deck. Off (and in the real game): MACHINEGOON_RANGE. LAB option gat_range (lab4 job 5; Daniele: "its
	## range is too little to really make a difference"), when > 0, is the reach in metres (over both).
	## 3.0 (Daniele 11-27): Rules.GAT_REACH = its own platform, R 7.6 m (0.25: MACHINEGOON_RANGE 10 m).
	return Rules.GAT_ROCKET_REACH if Rules.GAT_ROCKETS else Rules.GAT_REACH


func reach_of(n: Dictionary) -> float:
	## How far THIS Gooket reaches (what is fired at and what the circle shows): AEGIS's reach further, by tier (Rules.AEGIS_GAT_REACH).
	var r := gat_reach()
	if Rules.GAT_ROCKETS and n["structure"] == "machinegoon" and str(factions.get(n["owner"], "")) == "solar":
		r *= float(Rules.AEGIS_GAT_REACH[clampi(int(n["tier"]), 1, 4)])
	return r


# ------------------------------------------------------------------ a vat turned into a Gooket (Pivot, Halo; Daniele 2026-12-28)
# The node keeps owner, garrison and tier; only its structure changes, until "gat_until". No build, no upgrade meanwhile.
# Units: none under Pivot; under Halo at the vat's normal rate (Daniele 2026-12-29: "production should continue in aegis ulti"), as long as the Halo lasts.
# Captured, or fallen: a vat again at once (then the usual tier loss). Demoted: a tier less, still a Gooket. Cast twice: the longer time counts.
static func turned(n: Dictionary) -> bool:
	return float(n.get("gat_until", 0.0)) > 0.0


func _in_halo(n: Dictionary) -> bool:
	## A Halo of the owner's side covers this node now (from the effects, so a guest reads the same).
	return _fx_node.get(n["id"], []).any(func(e): return e["id"] == "relay_aegis" and allied(e["seat"], n["owner"]))


func turned_left(n: Dictionary) -> int:
	## Whole seconds until it is a vat again (the countdown on the machine).
	return maxi(0, int(ceil(float(n["gat_until"]) - time - 0.001))) if turned(n) else 0


func can_turn(n: Dictionary) -> String:
	## "" if this node's vat may become a Gooket now, else the refusal line.
	if turned(n):
		return ""
	if not has_vat(n):
		return "Pick one of your vats"
	return "Wait for the construction to finish" if n["build_kind"] != "" else ""


func _turn(n: Dictionary, dur: float) -> void:
	if not turned(n):
		n["structure"] = "machinegoon"
		n["cannon_cd"] = 0.0
		n["cannon_burst"] = 0.0
		n["shot"] = {}
		_sync_legacy(n)
		fx_events.append({"type": "turned", "node": n["id"], "back": false})
	n["gat_until"] = maxf(float(n["gat_until"]), time + dur)


func _turn_back(n: Dictionary) -> void:
	n["gat_until"] = 0.0
	n["structure"] = "vat"
	n["cannon_cd"] = 0.0
	n["shot"] = {}
	_sync_legacy(n)
	fx_events.append({"type": "turned", "node": n["id"], "back": true})


# ------------------------------------------------------------------ goo rockets (Rules.GAT_ROCKETS)
# Decided for the trial (Daniele 2026-12-25; the open details in the most conservative reading):
# - TARGET GONE in flight: the rocket keeps flying to where the line last was and hits whoever is in the circle; it never picks a new line.
# - EMPTY GARRISON: a rocket leaves only when the garrison holds its whole price; short of that the tubes wait (the regrowing garrison
#   then pays one rocket at a time, the stream's trickle).
# - A SALVO SPLITS (Daniele 2026-12-28: "make sure they all don't land in the same spot ... missiles try when possible to split"): one rocket
#   per line in reach, the nearest first; those left over go to the lines with the most units in reach. A line whose units are covered by the
#   rockets in the air gets no more; tubes with nothing left to hit stay loaded (no ammo wasted). Rockets on ONE line spread over the part of
#   it in reach: circles side by side where it is long enough, else as far apart as it allows.
# - A HIT NEVER MOVES A LINE BACK (Daniele 2026-12-28: "the line should continue just with diminished power"): the head keeps its place and
#   marches on, the units hit are gone and those behind close up (h["hits"], drawn by UnitView). The laser still cuts as before.
# - RELOAD: it runs after every salvo, however few rockets left, with or without targets, through a capture and an upgrade.
# - ECHO JAM: no launch and no reloading; rockets in the air still land. CAPTURED / SWAPPED / FALLEN battery: the same, for the seat that fired.
# - ANCHOR: half kills on the caster's lines, checked where they stand at the landing. DECOYS draw rockets like real lines (nothing real dies).
# - NEUTRAL batteries fire at every seat, as the stream does. NO FRIENDLY DAMAGE: only lines the firing seat is not allied with are hit.
static func rocket_count(n: Dictionary) -> int:
	return int(Rules.GAT_ROCKET_COUNT[clampi(int(n["tier"]), 1, 4)])


static func rocket_load(n: Dictionary) -> float:
	## Units one rocket kills in each enemy line it lands on (sim units), before Anchor.
	return gat_fire_rate(n) * Rules.GAT_LOAD_S / rocket_count(n)


func _fire_battery(n: Dictionary, dt: float) -> void:
	if is_disrupted(n["id"]):
		return
	n["cannon_cd"] = maxf(-dt, float(n["cannon_cd"]) - dt)      # (a step's remainder carries over: the salvo rate does not hang on dt)
	if float(n["cannon_cd"]) > 0.0001:
		return
	var kills := rocket_load(n)
	var price := kills * gat_ammo()
	if float(n["units"]) + 0.0001 < price:
		return
	var targets := _hordes_in_range(n, reach_of(n))
	if targets.is_empty():
		return
	var c: Vector3 = n["pos"]
	targets.sort_custom(func(a, b):
		var da := _body_dist2(a, c)
		var db := _body_dist2(b, c)
		return int(a["id"]) < int(b["id"]) if da == db else da < db)
	var left := mini(rocket_count(n), int((float(n["units"]) + 0.0001) / price))
	var lines := []                                       # nearest first: {h, need, near, got}
	for h in targets:
		var mult := _cannon_mult(h)
		if mult <= 0.0:
			continue
		var need: float = h["units"]                      # what the rockets already in the air will not have taken
		for r in rockets:
			if int(r["hid"]) == int(h["id"]) and str(r["seat"]) == str(n["owner"]):
				need -= float(r["load"]) * mult
		var part := _near_stretch(h, 0.0, INF, c, reach_of(n))
		var near: float = 0.0 if part.is_empty() else float(h["units"]) * (float(part[1]) - float(part[0])) / maxf(chain_length(h), 0.001)
		lines.append({"h": h, "need": need, "near": near, "kill": kills * mult, "got": 0})
	var picks := []
	for l in lines:                                       # one each, the nearest line first
		if left > 0 and l["need"] > 0.0001:
			picks.append(l)
			l["got"] = 1
			left -= 1
	while left > 0:                                       # the rest: where the most units in reach are still uncovered
		var best := {}
		for l in lines:
			if l["need"] - l["got"] * l["kill"] > 0.0001 and (best.is_empty() \
					or l["near"] - l["got"] * l["kill"] > best["near"] - best["got"] * best["kill"] + 0.0001):
				best = l
		if best.is_empty():
			break
		picks.append(best)
		best["got"] += 1
		left -= 1
	var k := 0
	var slots := {}
	for l in picks:
		var h: Dictionary = l["h"]
		var slot: int = slots.get(h["id"], 0)
		slots[h["id"]] = slot + 1
		n["units"] = maxf(0.0, float(n["units"]) - price)
		var t0 := time + k * Rules.GAT_ROCKET_STAGGER
		rockets.append({"id": _next_rocket, "node": n["id"], "seat": n["owner"], "tier": clampi(int(n["tier"]), 1, 4), "hid": h["id"],
				"slot": slot, "of": l["got"], "tube": k, "load": kills, "t0": t0, "land": t0 + Rules.GAT_ROCKET_FLIGHT,
				"at": _rocket_aim(n, h, kills, slot, l["got"])})
		_next_rocket += 1
		k += 1
	if k == 0:
		return
	n["cannon_cd"] = Rules.GAT_SALVO_S + minf(0.0, float(n["cannon_cd"]))
	n["shot"] = {"t": time, "target_horde": int(rockets[-k]["hid"]), "kills": 0.0, "pos": rockets[-k]["at"], "trickle": false}


func _rocket_aim(n: Dictionary, h: Dictionary, kills: float, slot: int, of: int) -> Vector3:
	## Where rocket `slot` of the `of` a salvo sent at this line would land now. One rocket: the middle of the stretch it will kill, at the
	## line's end nearest the battery (a line only passing by: its nearest point). Several: spread evenly over the part of the line in reach.
	var length := chain_length(h)
	var head := _hit_head(n, h)
	var c: Vector3 = n["pos"]
	var part: float = kills * length / maxf(float(h["units"]), 0.001)
	var reach := [] if of <= 1 else _near_stretch(h, 0.0, INF, c, reach_of(n))
	if not reach.is_empty():
		var lo: float = reach[0]
		var hi: float = reach[1]
		if head:                                      # a line just coming in: at least over the stretch the salvo kills, as before
			lo = minf(lo, maxf(h["s"] - length, hi - part * of))
		else:
			hi = maxf(hi, minf(h["s"], lo + part * of))
		var edge: float = minf(part, hi - lo) * 0.5
		var off: float = edge + (hi - lo - 2.0 * edge) * slot / (of - 1)
		return sample(h, hi - off if head else lo + off)[0]
	var end: Vector3 = sample(h, h["s"] if head else h["s"] - length)[0]
	if end.distance_to(c) > reach_of(n):
		return sample(h, _body_nearest_s(h, c))[0]
	part = minf(part, length)
	return sample(h, h["s"] - part * 0.5 if head else h["s"] - length + part * 0.5)[0]


func _step_rockets() -> void:
	## Rockets in the air follow their line; at its landing time each one hits every enemy line in its circle.
	for r in rockets.duplicate():
		var h := _horde(int(r["hid"]))
		if h.is_empty() or h["units"] <= 0.0:
			r["hid"] = -1                                 # target gone: it falls where the line last was
		else:
			r["at"] = _rocket_aim(nodes[int(r["node"])], h, float(r["load"]), int(r["slot"]), int(r.get("of", 1)))
		if time >= float(r["land"]) - 0.0001:
			rockets.erase(r)
			_rocket_land(r)


func _rocket_land(r: Dictionary) -> void:
	var at: Vector3 = r["at"]
	var rad: float = Rules.GAT_ROCKET_RADIUS
	var killed := 0.0
	var lines := 0
	for h in hordes.duplicate():
		if allied(h["owner"], r["seat"]) or h["units"] <= 0.0 or not (h in hordes):
			continue
		var kill := _rocket_kill(r, h, float(r["load"]) * _cannon_mult(h))
		if kill <= 0.0:
			continue
		killed += kill
		lines += 1
	events.append({"t": time, "type": "rocket_hit", "node": r["node"], "seat": r["seat"], "kills": killed, "lines": lines})
	var n: Dictionary = nodes[int(r["node"])]
	if n["structure"] == "machinegoon" and n["owner"] == r["seat"]:   # its shot counts the kills of this step (fx, studies)
		var sh: Dictionary = n["shot"]
		var more: float = float(sh.get("kills", 0.0)) if float(sh.get("t", -1.0)) == time else 0.0
		n["shot"] = {"t": time, "target_horde": int(r["hid"]), "kills": killed + more, "pos": at, "trickle": false}


func _rocket_kill(r: Dictionary, h: Dictionary, want: float) -> float:
	## Up to `want` units of this line die, all of them bodies standing in the rocket's circle; nothing of the line outside it
	## (Daniele, 2026-12-26, as the laser). Returns the units killed.
	if want <= 0.0:
		return 0.0
	var at: Vector3 = r["at"]
	var rad: float = Rules.GAT_ROCKET_RADIUS
	var length := chain_length(h)
	var kill: float
	var from_head := 0.0                               # metres behind the head where the hole begins
	if length < 0.05:                                  # a line just leaving its door: all in one spot
		if (sample(h, h["s"])[0] as Vector3).distance_to(at) > rad:
			return 0.0
		kill = minf(want, h["units"])
	else:
		var blast := _near_stretch(h, 0.0, INF, at, rad)
		if blast.is_empty():
			return 0.0
		var dense: float = float(h["units"]) / length      # units per metre
		var lo: float = blast[0]
		var hi: float = blast[1]
		kill = minf(minf(want, (hi - lo) * dense), h["units"])
		from_head = float(h["s"]) - minf(float(blast[2]) + kill / dense * 0.5, hi)
	# the head stays where it is and marches on (its fight, its door, its lip too); the line is shorter by the units lost, from its tail
	h["units"] = maxf(0.0, float(h["units"]) - kill)
	var hits := [[time, maxf(0.0, from_head), kill]]       # (a new array: the online base snapshot holds the old one)
	for x in h.get("hits", []):
		if time - float(x[0]) < Rules.GAT_HIT_SEEN:
			hits.append(x)
	h["hits"] = hits
	_bodies.erase(h["id"])
	if not h.get("decoy", false):
		combat_losses[h["owner"]] = combat_losses.get(h["owner"], 0.0) + kill
		_credit(r["seat"], h["owner"], kill)
	if h["units"] <= 0.0001:
		_kill_horde(h, "machinegoon")
	return kill


func _structure_kill(n: Dictionary, h: Dictionary, kill: float, why: String) -> void:
	## Body kills from a machinegoon (the laser: _laser_kill): they die at the end of the line nearest the node.
	if kill <= 0.0:
		return
	if _hit_head(n, h):
		_cut_front(h, kill)
	else:
		h["units"] -= kill                              # the tail is nearer: the line shortens from it
	_book_kill(n, h, kill, why)


func _book_kill(n: Dictionary, h: Dictionary, kill: float, why: String) -> void:
	if not h.get("decoy", false):                    # a decoy draws the fire; its losses are not real
		combat_losses[h["owner"]] = combat_losses.get(h["owner"], 0.0) + kill
		_credit(n["owner"], h["owner"], kill)
	if h["units"] <= 0.0:
		_kill_horde(h, why)


func _zone_at(h: Dictionary, s: float) -> int:
	## What the line stands on at arc length s of its path: a bridge (its edge index) or a platform (-1 - its node id).
	var spans: Array = h["spans"]
	for i in range(spans.size()):
		if s < float(spans[i]["s0"]):
			return -1 - int(h["route"][i])
		if s <= float(spans[i]["s1"]):
			return int(spans[i]["edge"])
	return -1 - int(h["route"][-1])


func _zone_range(h: Dictionary, zone: int) -> Array:
	## [s0, s1] of the line's path on that bridge or platform, or [].
	if zone < 0:
		return _platform_range(h, -1 - zone)
	for sp in h["spans"]:
		if int(sp["edge"]) == zone:
			return [float(sp["s0"]), float(sp["s1"])]
	return []


func _laser_aim(n: Dictionary, h: Dictionary) -> Array:
	## Where a burst starting on this line lands: [zone, point], or [] when the beam could kill nobody there (the kill's own test,
	## _in_beam: a line cut back to exactly LASER_RANGE is "in range" but has no body in the beam). An end standing just where a
	## bridge meets a platform is on the side its bodies are on.
	var land := _hit_s(n, h, Rules.LASER_RANGE)
	for s in [land, land - 0.01, land + 0.01]:
		var zone := _zone_at(h, s)
		if not _in_beam(n, h, zone).is_empty():
			return [zone, sample(h, land)[0]]
	return []


func _in_beam(n: Dictionary, h: Dictionary, zone: int) -> Array:
	## The stretch of this line the laser can burn: [s0, s1, s of the point nearest the tower] of its path, standing on `zone`
	## within LASER_RANGE; [] = none. (A bridge that bends out of range and back: the stretch nearest the tower.)
	var z := _zone_range(h, zone)
	if z.is_empty() or h["units"] <= 0.0:
		return []
	return _near_stretch(h, z[0], z[1], n["pos"], Rules.LASER_RANGE)


func _near_stretch(h: Dictionary, from: float, to: float, c: Vector3, reach: float) -> Array:
	## The stretch of the line's body between `from` and `to` of its path that stands within `reach` m of `c`:
	## [s0, s1, s of its point nearest c], [] = none. Two such stretches: the nearest one.
	var cum: PackedFloat32Array = h["cum"]
	var pts: PackedVector3Array = h["pts"]
	var lo: float = maxf(maxf(h["s"] - chain_length(h), 0.0), from)
	var hi: float = minf(minf(h["s"], cum[-1]), to)
	if hi - lo < 0.001:
		return []
	var r2: float = reach * reach
	var out := []
	var best := INF
	var run := []                                         # the stretch being walked, tail to head
	var i := maxi(cum.bsearch(lo, false) - 1, 0)          # the segment lo is on
	while i < cum.size() - 1 and cum[i] < hi:
		var a := maxf(lo, cum[i])
		var b := minf(hi, cum[i + 1])
		if b - a > 0.00001:
			var u := (pts[i + 1] - pts[i]).normalized()
			var mid: float = cum[i] + (c - pts[i]).dot(u)     # where the segment's line passes the tower nearest
			var d2 := (pts[i] + u * (mid - cum[i])).distance_squared_to(c)
			if d2 < r2:
				var half := sqrt(r2 - d2)
				var a1 := maxf(a, mid - half)
				var b1 := minf(b, mid + half)
				if b1 > a1:
					if run.is_empty() or a1 > float(run[1]) + 0.0005:
						run = [a1, b1, a1]
					run[1] = b1
					var near := clampf(mid, a1, b1)
					var nd := d2 + (near - mid) * (near - mid)
					if out.is_empty() or nd < best:
						best = nd
						run[2] = near
						out = run                             # (the same Array: it keeps growing with its stretch)
		i += 1
	return out if not out.is_empty() and float(out[1]) - float(out[0]) > 0.001 else []


func _laser_kill(n: Dictionary, h: Dictionary, zone: int, want: float) -> Array:
	## The laser burns up to `want` units of this line, all of them bodies standing in its beam's stretch (_in_beam): from the
	## line's head or tail when that end is in it, else a hole at the point nearest the tower - what is past the hole walks on as
	## a line of its own (as when a deck goes from under a line's middle). Returns [units killed, where].
	var beam := _in_beam(n, h, zone)
	if beam.is_empty():
		return [0.0, n["cannon_target"]]
	var cut := _kill_stretch(h, beam, want, _hit_head(n, h))
	var pos: Vector3 = sample(h, cut[1])[0]
	_book_kill(n, h, cut[0], "cannon")
	return [cut[0], pos]


func _kill_stretch(h: Dictionary, beam: Array, want: float, head_first: bool) -> Array:
	## Up to `want` units of the line die, all of them bodies standing in `beam` (_near_stretch): from the head or the tail when
	## that end is in it, else a hole at its nearest point, and what is past the hole walks on as a line of its own.
	## Returns [units killed, where along the path]. The caller books the kills.
	var head: float = h["s"]
	var tail: float = maxf(head - chain_length(h), 0.0)
	var dense: float = float(h["units"]) / maxf(head - tail, 0.001)   # units per metre
	var lo: float = beam[0]
	var hi: float = beam[1]
	var kill: float = minf(minf(want, (hi - lo) * dense), h["units"])
	var at_head: bool = hi >= head - 0.01 or (head - hi) * dense < 0.5    # (less than a body past the beam: no line of its own)
	var at_tail: bool = lo <= tail + 0.01 or (lo - tail) * dense < 0.5
	if at_head and at_tail:
		at_head = head_first
	var at: float
	if at_head:
		_cut_front(h, kill)
		at = h["s"]
	elif at_tail:
		h["units"] -= kill
		at = h["s"] - chain_length(h)
	else:
		var w := kill / dense
		at = clampf(float(beam[2]) - w * 0.5, lo, hi - w)
		_split_front(h, (head - at - w) * dense)
		h["units"] = maxf(0.0, float(h["units"]) - kill)
		h["fcut"] = h.get("fcut", 0.0) + head - at           # (view: the rest keeps its place)
		h["s"] = at
		h["state"] = "move"                                  # its fight, its door or its lip was at the head, gone with the front
		h["pour"] = false
		h["pour_lip"] = -1.0
	_bodies.erase(h["id"])                                   # its body changed: traced again for the next shot
	return [kill, at]


# CANNONS KILL WHERE THE LASER HITS (Daniele, 0.18.7: "towers kills enemies blobs from the bottom instead
# of from the top"): the beam hits the end of the line nearest the tower - the head of a line coming at
# it, the tail of one leaving it - and the bodies die at that end.
func _hit_head(n: Dictionary, h: Dictionary) -> bool:
	## Is the line's head the end nearest this tower (else its tail)?
	var c: Vector3 = n["pos"]
	var head: Vector3 = sample(h, h["s"])[0]
	var tail: Vector3 = sample(h, h["s"] - chain_length(h))[0]
	return head.distance_squared_to(c) <= tail.distance_squared_to(c) + 0.01


func _hit_point(n: Dictionary, h: Dictionary, reach := -1.0) -> Vector3:
	## Where the shot lands on this line (_hit_s), as a point.
	return sample(h, _hit_s(n, h, reach))[0]


func _hit_s(n: Dictionary, h: Dictionary, reach := -1.0) -> float:
	## Where the shot lands on this line, along its path: the end it kills from - or, when only the line's middle is within
	## `reach` (a line passing the tower), the nearest point of its body.
	var end: float = h["s"] if _hit_head(n, h) else maxf(h["s"] - chain_length(h), 0.0)
	var c: Vector3 = n["pos"]
	if reach < 0.0 or (sample(h, end)[0] as Vector3).distance_to(c) <= reach:
		return end
	return _body_nearest_s(h, c)


func _cut_front(h: Dictionary, kill: float) -> float:
	## `kill` units die at the head: the head pulls back by the length they took up and the tail stays
	## where it is (streaming, fighting, riding and queued lines alike).
	## A line pouring in through a door keeps its head there - the ones at the door die instead of going
	## in. h["fcut"] counts the metres of line taken off the front, so the view keeps every surviving
	## body where it was and pops the front ones. Returns how far the head went back.
	var before := chain_length(h)
	var units_before: float = h["units"]
	h["units"] -= kill
	if h["state"] == "absorb":
		h["fcut"] = h.get("fcut", 0.0) + maxf(0.0, before - chain_length(h))
		return 0.0
	var back: float
	if before >= h["s"] - 0.001:                      # the tail is still at the door (a line pouring out
		back = kill * before / maxf(units_before, 0.001)   # denser than it walks): what they took of it
	else:
		back = before - full_length(maxf(h["units"], 0.0))
	back = clampf(back, 0.0, h["s"])
	h["s"] -= back
	h["fcut"] = h.get("fcut", 0.0) + back
	return back


func _hordes_in_range(n: Dictionary, reach: float) -> Array:
	## Enemy lines with any part of their body within `reach` m of the node (Daniele, 2026-09-28: "anywhere
	## within range", not only the head).
	var out := []
	var c: Vector3 = n["pos"]
	for h in hordes:
		if allied(h["owner"], n["owner"]) or h["units"] <= 0.0:
			continue
		var r := reach
		var b: Array = _body(h)
		if c.x < b[1] - r or c.x > b[2] + r or c.z < b[3] - r or c.z > b[4] + r:
			continue                                      # (its whole body is further than that)
		if _body_dist2(h, c) <= r * r:
			out.append(h)
	return out


# A line's body for the towers, traced once per step (cleared in _step_structures): [vertices tail -> head
# (PackedVector3Array: the tail, the path's own corners between, the head), min x, max x, min z, max z].
var _bodies: Dictionary = {}


func _body(h: Dictionary) -> Array:
	var hid: int = h["id"]
	if _bodies.has(hid):
		return _bodies[hid]
	var cum: PackedFloat32Array = h["cum"]
	var pts: PackedVector3Array = h["pts"]
	var head_s: float = clampf(h["s"], 0.0, cum[-1])
	var tail_s: float = clampf(h["s"] - chain_length(h), 0.0, head_s)
	var v := PackedVector3Array()
	v.append(sample(h, tail_s)[0])
	var i := cum.bsearch(tail_s, false)              # the first corner past the tail
	while i < cum.size() and cum[i] < head_s:
		v.append(pts[i])
		i += 1
	v.append(sample(h, head_s)[0])
	var b := [v, INF, -INF, INF, -INF]
	for p in v:
		b[1] = minf(b[1], p.x)
		b[2] = maxf(b[2], p.x)
		b[3] = minf(b[3], p.z)
		b[4] = maxf(b[4], p.z)
	_bodies[hid] = b
	return b


func _body_dist2(h: Dictionary, c: Vector3) -> float:
	## Squared distance from `c` to the nearest point of the line's body (this step's trace).
	var v: PackedVector3Array = _body(h)[0]
	var best := c.distance_squared_to(v[0])
	for k in range(v.size() - 1):
		best = minf(best, _seg_dist2(c, v[k], v[k + 1]))
	return best


func _body_nearest_s(h: Dictionary, c: Vector3) -> float:
	## The point of the line's body nearest `c`, along its path (where a tower hits a line passing it by).
	var v: PackedVector3Array = _body(h)[0]
	var s: float = maxf(h["s"] - chain_length(h), 0.0)
	var best_s := s
	var best := INF
	for k in range(v.size() - 1):
		var p: Vector3 = Geometry3D.get_closest_point_to_segment(c, v[k], v[k + 1])
		var d := c.distance_squared_to(p)
		if d < best:
			best = d
			best_s = s + v[k].distance_to(p)
		s += v[k].distance_to(v[k + 1])
	return best_s


func forge_of(seat: String) -> float:
	## Forge multiplier for everything this seat's troops deal (Alpha 11: +50 attack on 100). Only a
	## completed forge counts; forges do not stack.
	if seat == "":
		return 1.0
	for n in nodes:
		if n["owner"] == seat and n["structure"] == "forge":
			return 1.0 + Rules.forge_bonus
	return 1.0


func forge_defence(seat: String) -> float:
	## The forge's defence half (0.18.10): while `seat` holds a completed forge every one of its garrisons
	## takes damage / Rules.FORGE_DEFENCE (20 % less). 1.0 without a forge.
	return Rules.FORGE_DEFENCE if has_forge(seat) else 1.0


func stat(seat: String, key: String) -> float:
	## The seat's faction stat (Rules.FACTION_STATS): speed, health, attack, production, garrison.
	return Rules.stat(factions.get(seat, "null"), key) if seat != "" else 1.0


func attack_of(seat: String) -> float:
	## Damage dealt: faction attack x forge.
	return stat(seat, "attack") * forge_of(seat)


func has_forge(seat: String) -> bool:
	return forge_of(seat) > 1.0


func _step_forges() -> void:
	## "Forge lost" (0.18.10): a seat that held a completed forge last step and holds none now (captured,
	## swapped away, collapsed) - the HUD toasts it and the view fades the forge glow.
	var now := {}
	for n in nodes:
		if n["structure"] == "forge" and n["owner"] != "" and not collapsed.get(n["id"], false):
			now[n["owner"]] = true
	for seat in _forge_seats:
		if not now.has(seat):
			events.append({"t": time, "type": "forge_lost", "seat": seat})
			fx_events.append({"type": "forge_lost", "seat": seat})
	_forge_seats = now


# ------------------------------------------------------------------ relays (GAME-RULES sec8)
func relay_states(n: Dictionary) -> Array:
	## The relay's fixed, visible state order (retract: out / in).
	if n["relay"] == "retract":
		return ["out", "retract"]
	if n["relay"] == "laser_relay":                   # LASER RELAY: no states, nothing to fire
		return []
	if Rules.is_proto(n["relay"]):
		return _proto_states(n)
	var prefix: String = {"rotation": "r", "switch": "s", "remote": "m"}.get(n["relay"], "")
	return _states_of(prefix)


func _states_of(prefix: String) -> Array:
	## A remote or switch whose decks all share one state toggles them on / off (0.18.6: the maps 4.3
	## remotes each drive a single "m1" deck and did nothing when fired).
	var grp: Array = relay_groups.get(prefix, [])
	if grp.size() == 1 and prefix in ["m", "s"]:
		return [grp[0], "off"]
	return grp


func relay_state_key(n: Dictionary, index: int) -> String:
	var states := relay_states(n)
	if states.is_empty():
		return ""
	var k: String = states[index % states.size()]
	return k


func relay_next_index(n: Dictionary) -> int:
	var states := relay_states(n)
	return (n["relay_index"] + 1) % maxi(states.size(), 1)


func _edge_open_at(edge_index: int, index: int) -> bool:
	var e: Dictionary = edges[edge_index]
	if e.get("proto", "") != "":                    # RELAYS 3.0: only a lift's decks open and close with its state
		return e["proto"] != "lift" or int(e["lift_level"]) == index % 2
	if e["retracts"]:
		return index == 0
	var grp: Array = _states_of(e["state"].substr(0, 1))
	if grp.is_empty():
		return true
	return grp[index % grp.size()] == e["state"]


func is_edge_open(edge_index: int) -> bool:
	## Is this deck currently usable / present? Closed while its relay is mid-motion, while its
	## state is not the current one, or when either end has collapsed.
	var e: Dictionary = edges[edge_index]
	if (collapsed.get(e["a"], false) or collapsed.get(e["b"], false)) and not breaking.has(edge_index):
		return false                                # (a deck still breaking in the wave is walked until it is gone)
	return _edge_open(edge_index)


func _edge_open(edge_index: int) -> bool:
	if demolished.has(edge_index):                  # Demolish (0.18.7): the deck is gone until it rebuilds
		return false
	var e: Dictionary = edges[edge_index]
	if e.get("proto", "") != "":
		return _proto_edge_open(edge_index)
	if not e["retracts"] and e["state"] == "":
		return true
	var ctrl: int = edge_controller.get(edge_index, -1)
	var index := 0
	if ctrl >= 0:
		if edge_index in nodes[ctrl]["moving_edges"]:
			return false
		var held = anchor_state(edge_index)          # Anchor / Relay Aegis: the deck stays as it was
		if held != null:
			return held
		if is_bypassed(ctrl):                        # Bypass: the relay holds both states
			return true
		# a neutral relay sits at index 0 unless Relay Hack or Overdrive fired it (0.18.7: it used to ignore
		# the index while unowned, which was the same thing - nobody could fire it)
		index = nodes[ctrl]["relay_index"]
	return _edge_open_at(edge_index, index)


func fire_relay(node_id: int) -> bool:
	## The owner's control over their relay (GAME-RULES sec8: "fire the switch"): starts the 3 s
	## warning; the authoritative tick then moves the deck and applies the per-kind troop fate.
	var n: Dictionary = nodes[node_id]
	if n["owner"] == "":
		return false
	return _fire_relay_by(n, n["owner"])


func _fire_relay_by(n: Dictionary, seat: String) -> bool:
	## Starts a relay's warning on behalf of `seat` (its owner, or a Relay Hack / Overdrive caster).
	if n["relay"] == "" or n["relay_cd"] > 0.0 or n["relay_phase"] != "" or is_relay_locked(n["id"]):
		return false
	if relay_states(n).is_empty() or relay_fixed(n["id"]):   # RELAYS 3.0: a ferry without a hold / a conveyor without a
		return false                                  # switch runs on its own
	var cut := relay_cut(n["id"])                     # (12-28) it would split the map: a rotor makes A FULL TURN and ends where
	var full: bool = cut and n["relay"] in Rules.RELAY_FULL_TURN   # it is, a switch goes FOR A MOMENT and comes back by itself
	if cut and relay_cut_kind(n) == "":               # NO NODE IS EVER CUT OFF (12-17): whoever fires it
		relay_refused[seat] = int(relay_refused.get(seat, 0)) + 1
		return false
	if n["relay"] == "ferry":                         # RELAYS 3.0 round 3: the fire HOLDS the bridge in line (no warning)
		return _ferry_hold(n, seat)
	if n["relay"] == "launcher":                      # RELAYS 3.0 round 2: the fire LOCKS the target it aims at now
		n["proto"]["target"] = launcher_aim(n["id"])
		if _launcher_hostile(n, seat):                # round 3: a rival's Relay Hack / Rewire scrambles it - a MISFIRE
			n["misfire_next"] = seat
	n["relay_pending"] = int(n["relay_index"]) if full else relay_next_index(n)
	n["relay_home"] = int(n["relay_index"]) if cut and not full else -1
	n["relay_phase"] = "warning"
	n["relay_t"] = Rules.RELAY_WARNING
	if n["relay"] == "launcher" and not n.has("misfire_next"):
		n["relay_t"] = 0.0                            # LAUNCHER TURRET: "you tap: the aim freezes and loading starts"
	n["relay_by"] = seat                              # who fired it: its falls credit this seat (progression)
	events.append({"t": time, "type": "relay_fired", "node": n["id"], "seat": seat, "index": n["relay_pending"]})
	fx_events.append({"type": "relay_warning", "node": n["id"]})
	return true


func _step_relays(dt: float) -> void:
	for n in nodes:
		if n["relay"] == "":
			continue
		if n["relay_cd"] > 0.0:
			n["relay_cd"] = maxf(0.0, n["relay_cd"] - dt)
		match n["relay_phase"]:
			"warning":
				n["relay_t"] -= dt
				if n["relay_t"] <= 0.0:
					_relay_begin_move(n)
			"away":
				n["relay_t"] -= dt
				if n["relay_t"] <= 0.0:
					_relay_back(n)
			"moving":
				n["relay_t"] -= dt
				n["relay_anim"]["progress"] = clampf(1.0 - n["relay_t"] / float(n["relay_move"]), 0.0, 1.0)   # the view's deck motion
				if n["relay"] == "launcher":
					if n.get("misfire", "") != "":
						_launcher_misfire_catch(n, dt)    # round 3: scrambled, it throws whatever steps on into the void
					else:
						_launcher_catch(n, dt)
				elif n["relay"] == "tilt":
					_tilt_slide(n, int(n.get("tilt_exit", -1)), dt)   # tipped for the hold: what steps on is redirected
				if n["relay_t"] <= 0.0:
					_relay_apply(n)
		if n["relay"] == "launcher" and n["relay_phase"] == "":
			_launcher_track(n)                       # round 2: the aim steps on by itself
	_step_flights(dt)


func _relay_begin_move(n: Dictionary) -> void:
	## The authoritative tick: the state changes, the affected decks start moving, and every deck that is
	## going away is gone for the troops right now (_relay_drop): whatever is on it falls.
	var old_index: int = n["relay_index"]
	var new_index: int = n["relay_pending"]
	n["relay_move"] = Rules.RELAY_MOVE
	if Rules.is_proto(n["relay"]) and n["relay"] != "lift":
		_proto_begin_move(n, old_index, new_index)    # RELAYS 3.0: ferry / conveyor / launcher / tilt (a lift is a switch below)
		return
	var full: bool = old_index == new_index and n["relay"] in Rules.RELAY_FULL_TURN   # A FULL TURN: the present decks go and come back
	if full:
		n["relay_move"] = Rules.RELAY_FULL_MOVE
	var closing := []
	var opening := []
	for i in controlled_edges(n["id"]):
		if anchor_state(i) != null or is_bypassed(n["id"]):
			continue                                      # Anchor / Aegis lock the deck; Bypass keeps both states
		var was := _edge_open_at(i, old_index)
		var now: bool = _edge_open_at(i, new_index) and not full
		if was and not now:
			closing.append(i)
		elif now and not was:
			opening.append(i)
	n["relay_index"] = new_index
	n["moving_edges"] = closing + opening
	var turn := rotation_turn(n["id"], closing, opening) if n["relay"] == "rotation" else [0.0, {}]
	var delta: float = turn[0]
	var pairs: Dictionary = turn[1]
	if full:
		delta = TAU
	n["relay_anim"] = {"delta": delta, "closing": closing, "opening": opening, "pairs": pairs, "progress": 0.0, "full": full}
	_relay_drop(n, closing, delta)
	if n["relay"] == "lift":
		n["relay_move"] = float(Rules.RELAYS_PROTO["lift"]["move"])
		_lift_riders(n, closing)                      # RELAYS 3.0: the lines on the platform ride it
	n["relay_phase"] = "moving"
	n["relay_t"] = n["relay_move"]
	events.append({"t": time, "type": "relay_tick", "node": n["id"], "seat": n["owner"], "index": new_index})
	fx_events.append({"type": "relay_tick", "node": n["id"]})


func rotation_turn(id: int, closing: Array, opening: Array) -> Array:
	## A rotation relay's turn: [delta (rad, atan2(z, x) sense), pairs {closing edge: opening edge}]. Each going deck
	## pivots from its old pier to the nearest new one; the turn is the last pair's. Pure geometry: a guest's view
	## (Fx) recomputes it exactly instead of reading the snapshot's rounded copy.
	var pairs := {}
	var delta := 0.0
	var pos: Vector3 = nodes[id]["pos"]
	for c in closing:
		var a: int = _other_end(int(c), id)
		var ang_a := _angle_from(pos, nodes[a]["pos"])
		var best := -1
		var best_d := INF
		for o in opening:
			var b: int = _other_end(int(o), id)
			var d := wrapf(_angle_from(pos, nodes[b]["pos"]) - ang_a, -PI, PI)
			if absf(d) < absf(best_d):
				best_d = d
				best = o
		if best >= 0:
			pairs[c] = best
			delta = best_d
	return [delta, pairs]


# RELAYS TAKE THE GROUND AWAY (Daniele, 0.18.7, replacing the per-kind troop fates: "when a switch happens
# units start to fall, no delay, no bridge = bridge down but until the bridge is there they can still try
# to reach the end, as per the rule, so since now switch activation is 1 sec, units on the bridge have 1 sec
# to clear the bridge then bye bye, this applies to all type of switch including the retract (currently
# retract brings unit to the retraction point while the idea is instead that it takes the ground away from
# under the feet, not pull the unit). other bridges are more straightforward: bridge there ok walk, bridge
# not there fall. rotation bridge when it starts moving, all on it falls"). During the warning the deck is
# there and walkable; the moment its motion starts it is gone for the troops, whatever the kind.
func _relay_drop(n: Dictionary, closing: Array, delta: float) -> void:
	## The motion starts: every line with bodies on a deck going away - any owner, the relay owner's own
	## included - loses them to the void, a fall loss exactly like walking off a missing deck. A line only
	## partly on it keeps the rest: the part behind the lip keeps its order and walks off it (the
	## waterfall, _check_missing_decks), the part already past the far pier made it. One fx per line:
	## a turning deck flings the bodies outward and sideways ("fling", Daniele 0.18.3: "shaken down into
	## the void as if the fall due to centrifugal power"); the other kinds drop them straight down where
	## they stand ("fall"). Both carry the node and the shown units for the HUD toast.
	var turn := signf(delta) if delta != 0.0 else 1.0
	for h in hordes.duplicate():
		var ranges := []
		for sp in h["spans"]:
			if sp["edge"] in closing and _overlap(h, sp["s0"], sp["s1"]) > 0.0:
				ranges.append([sp["s0"], sp["s1"], sp["edge"]])
		if ranges.is_empty():
			continue
		# tail-side deck first: cutting it only pulls the tail up, so the next range stays valid, and
		# only the last range can hold the head (the one cut that parks it at the lip)
		ranges.sort_custom(func(x, y): return x[0] < y[0])
		var seat: String = h["owner"]
		var faction: String = h["faction"]
		var acc := {"pts": [], "units": 0.0, "by": str(n.get("relay_by", n["owner"])), "relay": n["id"]}
		for r in ranges:
			_cut_range(h, r[0], r[1], false, acc)
		if acc["units"] <= 0.0:
			continue
		if n["relay"] == "rotation" or n["relay_anim"].get("full", false):
			fx_events.append({"type": "fling", "node": n["id"], "seat": seat, "units": Rules.shown(acc["units"]),
					"faction": faction, "pts": acc["pts"], "centre": n["pos"], "turn": turn, "by": acc["by"]})
		else:
			fx_events.append({"type": "fall", "seat": seat, "faction": faction, "pts": acc["pts"], "units": acc["units"],
					"hid": h["id"], "pour": false, "relay": n["id"], "edge": ranges[0][2], "shown": Rules.shown(acc["units"]),
					"by": acc["by"]})


func _relay_back(n: Dictionary) -> void:
	## A SWITCH AWAY FOR A MOMENT (Daniele 2026-12-28) goes back: the usual warning, then the usual move. If platforms fell
	## meanwhile it ends on the position that joins more of the standing map (the same: its own).
	var movers := _relay_movers()
	var k: int = movers.find(n["id"])
	var at: Array = _rests(collapsed, true)[0]
	var away := at.duplicate()
	at[k] = int(n["relay_home"])
	away[k] = int(n["relay_index"])
	if _loose(collapsed, away).size() < _loose(collapsed, at).size():
		n["relay_home"] = -1
		n["relay_phase"] = ""
		n["relay_cd"] = Rules.relay_cooldown(str(n["relay"])) + maxf(n["relay_cd"], 0.0)
		fx_events.append({"type": "relay_done", "node": n["id"]})
		return
	n["relay_pending"] = int(n["relay_home"])
	n["relay_phase"] = "warning"
	n["relay_t"] += Rules.RELAY_WARNING
	fx_events.append({"type": "relay_warning", "node": n["id"]})


func relay_is_away(n: Dictionary) -> bool:
	## A switch out for a moment: from the start of its move out to the start of its move back.
	return int(n.get("relay_home", -1)) >= 0 and int(n["relay_index"]) != int(n["relay_home"])


func relay_away_left(n: Dictionary) -> float:
	## Seconds until a switch that is away starts back (-1: it is not away).
	if not relay_is_away(n):
		return -1.0
	match n["relay_phase"]:
		"moving":
			return float(n["relay_t"]) + Rules.RELAY_AWAY
		"away":
			return float(n["relay_t"]) + Rules.RELAY_WARNING
	return maxf(float(n["relay_t"]), 0.0)


func _relay_apply(n: Dictionary) -> void:
	## Motion over: the new state's decks become walkable (they were closed while moving) and the
	## cooldown starts. The troops' fate was settled when the motion began (_relay_drop).
	n["moving_edges"] = []
	if n["relay"] == "launcher":
		_launcher_release(n)
	if n["relay"] == "tilt":
		_tilt_release(n)
	if n["relay"] == "ferry":
		_ferry_unhold(n)
	if relay_is_away(n):                              # out for a moment: its last second is the warning of the way back
		n["relay_phase"] = "away"
		n["relay_t"] = Rules.RELAY_AWAY - Rules.RELAY_WARNING
		return
	n["relay_home"] = -1
	n["relay_phase"] = ""
	n["relay_cd"] = Rules.relay_cooldown(str(n["relay"])) + maxf(n["relay_cd"], 0.0)   # (0 unless Relay Hack jammed it meanwhile)
	fx_events.append({"type": "relay_done", "node": n["id"]})


func _set_route(h: Dictionary, route: Array) -> void:
	if (not _fx_node.is_empty() or h.has("portal")) and not h.get("no_portal", false):
		route = _portal_cut(h, route)                  # POWERS: a route into a Portal's entrance ends there
	var path := build_path(route)
	h["route"] = route
	h["target"] = route[-1]
	h["pts"] = path["pts"]
	h["cum"] = path["cum"]
	h["fast"] = path["fast"]
	h["spans"] = path["spans"]
	h["node_spans"] = path["node_spans"]
	h["L"] = path["cum"][-1]
	_reset_front(h)


static func _reset_front(h: Dictionary) -> void:
	## A new path: nothing cut off its front yet, not pouring (see _cut_front, _cut_range).
	h["fcut"] = 0.0          # metres of line taken off the head (cannon hits, walking off a lip): view identity
	h["pour"] = false        # the head is parked at the lip of a missing deck, the line walking off it
	h["pour_lip"] = -1.0     # arc length of that lip
	h["pour_k"] = 0.0        # fcut when the pour began: the view drops what walks off after it (Fx the rest)


func _other_end(edge_index: int, node_id: int) -> int:
	var e: Dictionary = edges[edge_index]
	return e["b"] if e["a"] == node_id else e["a"]


static func _angle_from(c: Vector3, p: Vector3) -> float:
	return atan2(p.z - c.z, p.x - c.x)


func _overlap(h: Dictionary, s0: float, s1: float) -> float:
	## Metres of the horde's line inside [s0, s1] of its path.
	var head: float = h["s"]
	var tail: float = head - chain_length(h)
	return maxf(0.0, minf(head, s1) - maxf(tail, s0))


var _pour_ev: Dictionary = {}        # horde id -> [its pour's "fall" event, the lip s]: one event per pour (_cut_range)


func _cut_range(h: Dictionary, s0: float, s1: float, reroute := true, fling = null) -> void:
	## Units of the horde inside [s0, s1] of its path fall into the void. If the head itself was inside,
	## whatever is left behind the range is re-routed from the node before it (reroute true, Last Stand
	## drops) or walks on off the lip (reroute false, relays and missing decks: the order stands, 0.18.6);
	## if nothing is left, the horde is gone. `fling` (a {pts, units} Dictionary, relays): the fall is
	## counted the same, but its points and units go there for one fx per line (_relay_drop) instead of
	## a "fall" fx here. (0.18.7: a relay never carries troops into its node any more - the carry fate is gone.)
	if not (h in hordes):
		return
	var len := chain_length(h)
	var on := _overlap(h, s0, s1)
	if on <= 0.0:
		return
	var frac := clampf(on / maxf(len, 0.001), 0.0, 1.0)
	var units_on: float = h["units"] * frac
	h.erase("conv_carry")                             # CONVEYOR CARRY (Daniele 2026-11-10): a line that falls loses the belt's speed
	# reroute false: the deck is gone but the order stands (Daniele, 0.18.6: "if someone retract a bridge
	# and your troops had order to go on said bridge they should go even if the bridge is no longer there
	# hence... waterfall"): the vat keeps sending and whatever is behind the deck marches off its lip
	var pours: bool = h["streaming"] and not reroute
	var head_in: bool = h["s"] >= s0 and h["s"] <= s1
	# THE POUR IS ONE MOTION (Daniele, 0.18.7: "the animation should be seamless and exaggerates so it looks
	# cooler"): a head that just walked over the lip (or was parked there last step) is the line walking
	# off it - the line's own view drops those bodies as they pass the lip (pour-tagged fall, no Fx
	# bodies); anything bigger is a stretch that was on the deck when it went (Fx drops it where it was)
	var walked: bool = not reroute and head_in and not (fling is Dictionary) and (h["s"] - s0 <= Rules.POUR_STEP \
			or (h.get("pour_prev", false) and absf(float(h.get("pour_lip", -1.0)) - s0) < 0.01))
	var survives: bool = pours or h["units"] - units_on >= 1.0
	if h["streaming"] and not pours:
		var src: Dictionary = nodes[h["route"][0]]
		if src["streaming"].get("hid", -1) == h["id"]:
			_end_streaming(src, "cut")
	var decoy: bool = h.get("decoy", false)          # a Ghost Line / echo falls like a real line but loses nothing real
	if not decoy:
		fall_losses[h["owner"]] = fall_losses.get(h["owner"], 0.0) + units_on
	var pts := []
	var k := 0.0
	while k <= on:
		pts.append(sample(h, minf(h["s"], s1) - k)[0])
		k += Rules.PATCH_SPACING
	if fling is Dictionary:
		(fling["pts"] as Array).append_array(pts)
		fling["units"] += units_on
		if not decoy:
			events.append({"t": time, "type": "fall", "seat": h["owner"], "units": units_on, "why": "relay",
					"by": fling.get("by", ""), "relay": fling.get("relay", -1)})   # by = the seat that fired it
	else:
		fx_events.append({"type": "fall", "seat": h["owner"], "faction": h["faction"], "pts": pts, "units": units_on,
				"hid": h["id"], "pour": walked and survives})
		if not decoy:                                  # a line walking off one lip is ONE "fall" event, its units
			var pe: Array = _pour_ev.get(h["id"], [])  # adding up while it pours (audit B4: was one per step)
			if walked and not pe.is_empty() and absf(float(pe[1]) - s0) < 0.01:
				pe[0]["units"] = float(pe[0]["units"]) + units_on
			else:
				var fev := {"t": time, "type": "fall", "seat": h["owner"], "units": units_on}
				events.append(fev)
				if walked:
					_pour_ev[h["id"]] = [fev, s0]
				else:
					_pour_ev.erase(h["id"])
	h["units"] -= units_on
	if not reroute and not head_in and h["s"] > s1 and h["s"] - len < s0:
		_split_front(h, (h["units"] + units_on) * (h["s"] - s1) / maxf(len, 0.001))   # the deck went from under its middle
		head_in = true
	if not reroute and head_in:
		h["fcut"] = h.get("fcut", 0.0) + maxf(0.0, h["s"] - s0)   # what walked off (view: the rest keeps its place)
		h["s"] = s0                                       # the head waits at the lip; the next step pours more
		h["state"] = "move"
		if not walked:
			h["pour_k"] = h["fcut"]                       # the stretch on the deck fell with it (Fx); the rest walks off
		h["pour"] = true
		h["pour_lip"] = s0
	if pours and (decoy or nodes[h["route"][0]]["streaming"].get("hid", -1) == h["id"]):
		h["units"] = maxf(h["units"], 0.0)                   # the vat is still feeding this line
		return
	if h["units"] < 1.0:
		_kill_horde(h, "fall")
		return
	if reroute and h["s"] >= s0 and h["s"] <= s1:        # the head was inside: what's left is behind it
		var from_node := _node_before(h, s0)
		if from_node < 0 or collapsed.get(from_node, false):
			_kill_horde(h, "fall")
			return
		var route := find_route(from_node, h["target"])
		if route.size() < 2:                              # nowhere to go: it stays where it is
			_arrive(nodes[from_node], h, h["units"])
			h["units"] = 0.0
			_kill_horde(h, "absorbed")
			return
		_set_route(h, route)
		h["s"] = minf(chain_length(h), h["spans"][0]["s0"])
		h["ordered"] = h["units"]


func _split_front(h: Dictionary, units_front: float) -> void:
	## A deck vanished under the middle of a line (0.18.7): the `units_front` past its far pier made it and
	## walk on as a finished line of their own; `h` keeps the part behind the lip (and the vat's order, if
	## any), its head brought back to the lip by _cut_range.
	if units_front < 0.5:
		return
	var f: Dictionary = h.duplicate()                 # same path (the packed arrays are shared copy-on-write)
	f["id"] = _next_id
	_next_id += 1
	f["units"] = units_front
	f["ordered"] = units_front
	f["start_units"] = maxf(units_front, 1.0)
	f["streaming"] = false
	f["fcut"] = 0.0
	f["hits"] = []
	f["pour"] = false
	f["pour_lip"] = -1.0
	f["pour_k"] = 0.0
	f.erase("pending_loss")
	if f.has("ghost_left"):                           # the source feeds only the part behind the lip (audit 2026-09-28): a decoy door keeps emitting into `h`, never the front
		f["ghost_left"] = 0.0
	h["units"] = maxf(0.0, h["units"] - units_front)
	hordes.append(f)
	# its fights were at the head, which is the new line now
	var hid: int = h["id"]
	for pair in fights:
		for q in range(2):
			if pair[q] == hid:
				pair[q] = f["id"]
		pair.sort()
	for key in fight_info.keys():
		var ids: PackedStringArray = key.split(":")
		if int(ids[0]) != hid and int(ids[1]) != hid:
			continue
		var info: Dictionary = fight_info[key]
		fight_info.erase(key)
		var other: int = int(ids[1]) if int(ids[0]) == hid else int(ids[0])
		if info["attacker"] == hid:
			info["attacker"] = f["id"]
		fight_info["%d:%d" % [mini(other, f["id"]), maxi(other, f["id"])]] = info
	events.append({"t": time, "type": "line_split", "seat": h["owner"], "units": units_front})


func _node_before(h: Dictionary, s: float) -> int:
	## The route node whose platform precedes arc length s on the horde's path.
	var idx := 0
	for i in range(h["spans"].size()):
		if h["spans"][i]["s0"] < s:
			idx = i + 1
	return h["route"][mini(idx, h["route"].size() - 1)] if idx > 0 else h["route"][0]


func _kill_horde(h: Dictionary, why: String) -> void:
	if h["streaming"]:
		var src: Dictionary = nodes[h["route"][0]]
		if src["streaming"].get("hid", -1) == h["id"]:
			_end_streaming(src, "destroyed")
	if h in hordes:
		hordes.erase(h)
		events.append({"t": time, "type": "horde_destroyed", "seat": h["owner"], "units": h["start_units"], "why": why})


# ------------------------------------------------------------------ routing
func edge_cost(ei: int) -> float:
	## Seconds to cross a link. maps 3.0: its drawn length at the constant speed (plaza links: socket to
	## socket); legacy maps: the tier's modules.
	var e: Dictionary = edges[ei]
	if not v3:
		return e["modules"] * Rules.MODULE_SECONDS
	if e["plaza"] and edge_kind_of(e) != "joint":     # (LAB JOINT: its baked L, 0 m rim to rim: the walk is on the platforms)
		return (nodes[e["a"]]["pos"] as Vector3).distance_to(nodes[e["b"]]["pos"]) / Rules.move_speed()
	return travel_len(ei) / Rules.deck_speed()


func travel_len(ei: int) -> float:
	## BRIDGE SPEED (Daniele 2026-12-03, after a phone test of 0.31.0: "units on bridges move based on length of bridge while
	## the speed at which units move should be consistent"; replaces 12-02 "Keep travel times"): a link's crossing is timed at
	## its DRAWN length rim to rim (the routed art, the same line _build_path3 walks), at the one constant Rules.deck_speed().
	## A longer bridge takes longer; nothing moves faster on the art. The 0.30.6 nominal (geo nomL) is kept only as data.
	var e: Dictionary = edges[ei]
	if e["plaza"]:
		return float(e["geo"]["L"])
	if _drawn.has(ei):
		return _drawn[ei]
	var line := deck_line(ei)
	var drawn := 0.0
	for k in range(1, line.size()):
		drawn += (line[k] as Vector3).distance_to(line[k - 1])
	_drawn[ei] = drawn if drawn > 0.01 else float(e["geo"]["L"])
	return _drawn[ei]


func node_cost(id: int) -> float:
	## What crossing node `id` adds to a route: Rules.ROUTE_NODE_SECONDS, 0 at a junction piece (JUNCTION: a line never stops
	## there). SeatAI's route tree uses the same so its trip times match find_route.
	return 0.0 if nodes[id]["node_kind"] == "junction" else Rules.ROUTE_NODE_SECONDS


func find_route(from_id: int, to_id: int, avoid := {}) -> Array:
	## Fastest route by deck travel time (Dijkstra; each node crossed costs a little). Skips
	## closed relay decks and nodes dropped by the Last Stand collapse. `avoid` (edge index -> true):
	## decks left out too (the AI's relay-aware routing, 0.18.7).
	if collapsed.get(from_id, false) or collapsed.get(to_id, false):
		return []
	var dist := {from_id: 0.0}
	var prev := {}
	var open := [from_id]
	while not open.is_empty():
		open.sort_custom(func(x, y): return dist[x] < dist[y])
		var cur: int = open.pop_front()
		if cur == to_id:
			break
		for link in adj[cur]:
			var nb: int = link[0]
			if collapsed.get(nb, false) or not _edge_open(link[1]) or avoid.has(link[1]):
				continue
			var cost: float = dist[cur] + edge_cost(link[1]) + node_cost(nb)   # JUNCTION: no stop at a junction
			if not dist.has(nb) or cost < dist[nb]:
				dist[nb] = cost
				prev[nb] = cur
				if nb not in open:
					open.append(nb)
	if not dist.has(to_id):
		return []
	var route := [to_id]
	while route[0] != from_id:
		route.push_front(prev[route[0]])
	return route


# ------------------------------------------------------------------ path geometry
func _new_horde(owner: String, units: float, route: Array, extra := {}) -> Dictionary:
	var h := {
		"id": _next_id, "owner": owner, "faction": factions.get(owner, "null"),
		"units": 0.0,                                 # units OUT of the vat (the line); grows as the door emits
		"ordered": units, "start_units": units, "streaming": true,
		"s": 0.0, "state": "move", "speed": 1.0, "blocked": false,
	}
	h.merge(extra)                                    # POWERS: "no_portal" (a Portal carry), "evac" / "evac_left" (Evac)
	_set_route(h, route)
	_next_id += 1
	return h


func build_path(route: Array) -> Dictionary:
	if v3:
		return _build_path3(route)
	return _build_path_legacy(route)


func exit_of(ei: int, node_id: int) -> Vector3:
	## maps 3.0: where edge ei leaves node_id's footprint (the baked rim exit); plaza links leave a
	## socket at the tower's footprint toward the other socket.
	var e: Dictionary = edges[ei]
	if edge_kind_of(e) == "joint":                    # LAB JOINT: both ends leave by the contact point
		return joint_point(ei)
	if e["plaza"]:
		var o: Vector3 = nodes[_other_end(ei, node_id)]["pos"]
		var p: Vector3 = nodes[node_id]["pos"]
		return p + (o - p).normalized() * Rules.ARC_R
	var g: Dictionary = e["geo"]
	var q: Array = g["A"] if e["a"] == node_id else g["B"]
	return Vector3(q[0], _lift_end_y(ei, node_id), q[1])


func joint_point(ei: int) -> Vector3:
	## LAB JOINT: where the two touching platforms meet (the baked contact point, midway between the centres).
	var e: Dictionary = edges[ei]
	var q: Array = e["geo"]["A"]
	return Vector3(q[0], ((nodes[e["a"]]["pos"] as Vector3).y + (nodes[e["b"]]["pos"] as Vector3).y) * 0.5, q[1])


func joint_hops() -> Vector2:
	## LAB JOINT: [shortest, longest] vat-to-vat walk across one joint, in seconds at the move speed (both directions of
	## every joint: the doors differ); (-1, -1) on a map without joints. The overlay's "hop" and test_lab_joints read it.
	var lo := INF
	var hi := -INF
	for ei in range(edges.size()):
		if edge_kind(ei) != "joint":
			continue
		for r in [[edges[ei]["a"], edges[ei]["b"]], [edges[ei]["b"], edges[ei]["a"]]]:
			var cum: PackedFloat32Array = build_path(r)["cum"]
			var t: float = cum[cum.size() - 1] / Rules.move_speed()
			lo = minf(lo, t)
			hi = maxf(hi, t)
	return Vector2(lo, hi) if lo <= hi else Vector2(-1.0, -1.0)


const CROSSING_OVER_H := 4.0       # EXP Crossing over lane: the span's height (build_connectors_exp.py H = OVER_H)
const CROSSING_RAMP := 4.0         # m of ramp from each over-lane port to the span


func _lift_end_y(ei: int, node_id: int) -> float:
	## Daniele 2026-11-05 ("the lift node raises and dips but the bridges it connects are all at the same level, so units
	## teleport"): a lift deck's lift end stands at ITS level (UP decks dock RELAYS_PROTO.lift.rise up, DOWN decks on the
	## ground), so the UP decks are ramps and a line walks up them onto the raised platform.
	## Round R levels (Daniele 2026-11-06, R-01: "top part of the map is raised and bottom is lowered so we can use the
	## lifts"): any other end stands at its platform's level (pos.y = level x rise, MapBuilder.layout3).
	if str(edges[ei].get("proto", "")) != "lift" or str(nodes[node_id].get("relay", "")) != "lift":
		return float((nodes[node_id]["pos"] as Vector3).y)
	return float(Rules.RELAYS_PROTO["lift"]["rise"]) * float(lift_base(node_id) + int(edges[ei]["lift_level"]))


func lift_base(node_id: int) -> int:
	## a lift's lower level: 0 (levels 0 / +1) or -1 (a lowered lift: -1 / 0; map node "lift": {"base": -1})
	var n: Dictionary = nodes[node_id]
	if str(n.get("relay", "")) != "lift":
		return 0
	return int((n.get("proto", {}) as Dictionary).get("base", 0))


func node_y(node_id: int) -> float:
	## the walking height ADDED on a node: a lift platform stands at its level ((base + 0 / 1) x RELAYS_PROTO.lift.rise);
	## every other node is 0 here (a raised / lowered platform carries its level in pos.y)
	var n: Dictionary = nodes[node_id]
	if str(n.get("relay", "")) != "lift":
		return 0.0
	return float(Rules.RELAYS_PROTO["lift"]["rise"]) * float(lift_base(node_id) + int(n["relay_index"]) % 2)


func ramp_ends(ei: int, near_id: int) -> Array:
	## [near pier end, far pier end] of deck ei with their heights: a deck whose ends stand at different heights (a lift
	## level, a raised / lowered platform) ramps between its pier ends, the piers stay flat at their platform's height.
	var e: Dictionary = edges[ei]
	var g: Dictionary = e["geo"]
	var far_id := _other_end(ei, near_id)
	var qn: Array = g["A"] if e["a"] == near_id else g["B"]
	var qf: Array = g["A"] if e["a"] == far_id else g["B"]
	var pn: float = float(g["p0"] if e["a"] == near_id else g["p1"])
	var pf: float = float(g["p0"] if e["a"] == far_id else g["p1"])
	var N := Vector3(qn[0], 0.0, qn[1])
	var F := Vector3(qf[0], 0.0, qf[1])
	var u := (F - N).normalized()
	return [N + u * pn + Vector3.UP * _lift_end_y(ei, near_id), F - u * pf + Vector3.UP * _lift_end_y(ei, far_id)]


func pass_curve(nid: int) -> bool:
	## DEMOLISH-TAP (view / aim query, no state): a junction that only bends one path (a Curve_* or Sbend_* piece with
	## exactly two decks): it is one of the connectors of each of its two bridges.
	if nid < 0 or nid >= nodes.size():
		return false
	var j := str(nodes[nid].get("junction", ""))
	return (j.begins_with("Curve_") or j.begins_with("Sbend_")) and (adj.get(nid, []) as Array).size() == 2


func curve_other(ei: int, nid: int) -> int:
	## The other deck at a pass curve (pass_curve), or -1.
	if not pass_curve(nid):
		return -1
	for pair in adj[nid]:
		if int(pair[1]) != ei:
			return int(pair[1])
	return -1


func span_line(ei: int) -> Array:
	## DEMOLISH-TAP: a bridge's whole A + X + B span, rim to rim: deck_line (deck X with its piers), carried on
	## through a pass curve at either end (the curve piece is that end's connector), port to port.
	var line := deck_line(ei)
	if line.is_empty():
		return line
	var e: Dictionary = edges[ei]
	var oa := curve_other(ei, e["a"])
	if oa >= 0:
		line = [exit_of(oa, e["a"])] + line
	var ob := curve_other(ei, e["b"])
	if ob >= 0:
		line = line + [exit_of(ob, e["b"])]
	return line


func deck_line(ei: int) -> Array:
	## A deck's centre line rim to rim, a to b, with its ramps (views: goo corridors, trims).
	## Plaza links have no deck: [].
	var e: Dictionary = edges[ei]
	if e.get("plaza", false):
		return []
	if v3:
		return [exit_of(ei, e["a"])] + deck_points(ei, e["a"]) + [exit_of(ei, e["b"])]
	var pa: Vector3 = nodes[e["a"]]["pos"]
	var pb: Vector3 = nodes[e["b"]]["pos"]
	var dir := (pb - pa).normalized()
	return [pa + dir * Rules.R] + deck_points(ei, e["a"]) + [pb - dir * Rules.R]


func _build_path3(route: Array) -> Dictionary:
	## maps 3.0: out of the node (Alpha 11's front door round the ring),
	## to the deck's baked rim exit, along the pier, up / down the baked ramps, across, and at every
	## node on the way round its tower to the next exit; plaza links cross the plate socket to socket.
	var pts := []
	var fast := []
	var spans := []
	var node_spans := []
	var cl := [0.0]                                   # cum: path metres, drawn (BRIDGE SPEED: no warp, one speed everywhere)
	var add := func(p: Vector3, f: int) -> void:
		if not pts.is_empty():
			cl.append(float(cl[-1]) + p.distance_to(pts[-1]))
		pts.append(p)
		fast.append(f)
	var ring: float = Rules.BRAWL_RING
	var a0: Dictionary = nodes[route[0]]
	var ex0 := exit_of(_edge_index(route[0], route[1]), route[0])
	var y0 := Vector3.UP * node_y(route[0])          # a lift platform: walk at its level
	var d0 := (((ex0 - a0["pos"]) as Vector3) * Vector3(1, 0, 1)).normalized()
	var joint0: bool = edge_kind(_edge_index(route[0], route[1])) == "joint"
	var a_exit := Rules.exit_angle(atan2(d0.z, d0.x))   # the front door (DOOR_EXITS: or the back, if nearer)
	add.call(a0["pos"] + _door_dir(a_exit) * Rules.EXIT_R + y0, 1)
	if not joint0:                                    # LAB JOINT: out of the vat straight to the contact point
		for p in _arc(a0["pos"], a_exit, atan2(d0.z, d0.x), ring):
			add.call(p + y0, 1)
	add.call(ex0, 1)
	for i in range(route.size() - 1):
		var b: Dictionary = nodes[route[i + 1]]
		var ei := _edge_index(route[i], route[i + 1])
		var e: Dictionary = edges[ei]
		var s0: float = cl[-1]
		if not e["plaza"]:
			var deck := deck_points(ei, route[i])     # one speed everywhere (Daniele: "units speed is always constant")
			for k in range(deck.size()):
				add.call(deck[k], 0 if k < deck.size() - 1 else 1)
		var ex_in := exit_of(ei, route[i + 1])
		add.call(ex_in, 1)
		spans.append({"edge": ei, "s0": s0, "s1": float(cl[-1]), "forward": e["a"] == route[i]})
		var node_s0: float = cl[-1]
		var yb := Vector3.UP * node_y(route[i + 1])
		var din := (((ex_in - b["pos"]) as Vector3) * Vector3(1, 0, 1)).normalized()
		if i + 1 < route.size() - 1:
			var ex_out := exit_of(_edge_index(route[i + 1], route[i + 2]), route[i + 1])
			var dout := (((ex_out - b["pos"]) as Vector3) * Vector3(1, 0, 1)).normalized()
			if b["node_kind"] == "junction" and str(b["junction"]).begins_with("Curve_"):   # JUNCTION: along the curve's arc
				var c := _curve_centre(b)
				var a_in := atan2(ex_in.z - c.z, ex_in.x - c.x)
				var a_out := atan2(ex_out.z - c.z, ex_out.x - c.x)
				for p in _arc(c, a_in, a_out, curve_r(str(b["junction"]))):
					add.call(p, 1)
			elif b["node_kind"] == "junction" and b["lane"] == "over":   # EXP Crossing, over lane: up the ramp, over the span
				var dv := ((ex_out - ex_in) as Vector3) * Vector3(1, 0, 1)         # (Daniele 2026-11-05: "lines go around the
				var dl := dv.length()                                                # bridge instead of over it")
				var du := dv / maxf(dl, 0.01)
				var run := minf(CROSSING_RAMP, dl * 0.4)
				add.call(ex_in + du * run + Vector3.UP * CROSSING_OVER_H, 1)
				add.call(ex_out - du * run + Vector3.UP * CROSSING_OVER_H, 1)
			elif b["node_kind"] == "junction":             # JUNCTION: straight across the junction plate
				add.call(b["pos"], 1)
			else:
				for p in _arc(b["pos"], atan2(din.z, din.x), atan2(dout.z, dout.x), ring):
					add.call(p + yb, 1)
			add.call(ex_out, 1)
			node_spans.append({"node": route[i + 1], "s0": node_s0, "s1": float(cl[-1])})
		else:                                         # Alpha 11: round the ring to the front door, then in
			var a_door := Rules.entry_angle(atan2(din.z, din.x))   # TWO_DOORS: or the back door, if nearer
			if edge_kind_of(e) != "joint":            # LAB JOINT: from the contact point straight to the vat
				for p in _arc(b["pos"], atan2(din.z, din.x), a_door, ring):
					add.call(p + yb, 1)
			add.call(b["pos"] + _door_dir(a_door) * Rules.EXIT_R + yb, 1)
	var cum := PackedFloat32Array(cl)
	return {"pts": PackedVector3Array(pts), "cum": cum, "fast": PackedByteArray(fast), "spans": spans,
			"node_spans": node_spans}


func _build_path_legacy(route: Array) -> Dictionary:
	## Centre line a horde follows: out of the tank bottoms, along each deck, onto the platform of
	## EVERY node it passes (an order passing through a node always counts as passing through it),
	## and onto the destination's platform at the end.
	var pts := []                                   # plain Arrays: lambdas capture them by reference
	var fast := []                                  # 1 = node/pier segment (fast), 0 = deck
	var spans := []                                 # {edge, s0, s1, forward}
	var node_spans := []                            # {node, s0, s1}: intermediate nodes only
	var add := func(p: Vector3, is_fast: bool) -> void:
		pts.append(p)
		fast.append(1 if is_fast else 0)
	var a: Dictionary = nodes[route[0]]
	var d := (nodes[route[1]]["pos"] - a["pos"]).normalized() as Vector3
	var a_exit := Rules.exit_angle(atan2(d.z, d.x))   # Alpha 11: out of the front door, round the ring to the bridge
	add.call(a["pos"] + _door_dir(a_exit) * Rules.EXIT_R, true)
	for p in _arc(a["pos"], a_exit, atan2(d.z, d.x), Rules.BRAWL_RING):
		add.call(p, true)
	add.call(a["pos"] + d * (Rules.R - 0.5), true)
	for i in range(route.size() - 1):
		a = nodes[route[i]]
		var b: Dictionary = nodes[route[i + 1]]
		d = (b["pos"] - a["pos"]).normalized()
		var ei := _edge_index(route[i], route[i + 1])
		var deck := deck_points(ei, route[i])
		add.call(deck[0], false)
		var s0 := _length(pts)
		for k in range(1, deck.size() - 1):
			add.call(deck[k], false)                 # overpass: up the ramp, along the raised span
		add.call(deck[-1], true)
		spans.append({"edge": ei, "s0": s0, "s1": _length(pts), "forward": edges[ei]["a"] == route[i]})
		var node_s0 := _length(pts)                 # b's platform starts here for every route node
		add.call(b["pos"] - d * (Rules.R - 0.5), true)
		var a_in := atan2(-d.z, -d.x)               # direction from b's centre back toward a
		var a_out: float
		if i + 1 < route.size() - 1:
			var d2 := (nodes[route[i + 2]]["pos"] - b["pos"]).normalized() as Vector3
			a_out = atan2(d2.z, d2.x)
			for p in _arc(b["pos"], a_in, a_out, Rules.BRAWL_RING):
				add.call(p, true)
			add.call(b["pos"] + d2 * (Rules.R - 0.5), true)
			node_spans.append({"node": route[i + 1], "s0": node_s0, "s1": _length(pts)})
		else:
			# destination: straight onto the platform from this side, up to the tower's footprint -
			# the whole platform is the node, every side is an entrance
			var a_door := Rules.entry_angle(a_in)     # Alpha 11: round the ring to the front door, then in (TWO_DOORS: or the back door, if nearer)
			for p in _arc(b["pos"], a_in, a_door, Rules.BRAWL_RING):
				add.call(p, true)
			add.call(b["pos"] + _door_dir(a_door) * Rules.EXIT_R, true)
	var cum := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		cum.append(cum[k - 1] + (pts[k] as Vector3).distance_to(pts[k - 1]))
	return {"pts": PackedVector3Array(pts), "cum": cum, "fast": PackedByteArray(fast), "spans": spans,
			"node_spans": node_spans}


const CURVE_R := 5.09                  # JUNCTION: the curve pieces' centreline radius (Models/2.0/structures_2_1/junctions.json)
# EXP curves (connectors_exp.json, maps E-* 2026-10-28): Curve_30 / 60 turn on 7.64 m, the wide 45 / 90 on 10.19 m
const CURVE_R_BY := {"Curve_45": 5.09, "Curve_90": 5.09, "Curve_30": 7.64, "Curve_60": 7.64, "Curve_W45": 10.19, "Curve_W90": 10.19}


static func curve_r(piece: String) -> float:
	return float(CURVE_R_BY.get(piece, CURVE_R))


func _curve_centre(n: Dictionary) -> Vector3:
	## JUNCTION: a curve's origin is its start port; its arc turns left round a centre one radius to the piece's left
	## (+Y in the piece, the scene's -Z), turned by the piece's yaw. A right turn is the same piece crossed backwards.
	var yaw := deg_to_rad(float(n.get("junction_yaw", 0.0)))
	return (n["pos"] as Vector3) + Vector3(-sin(yaw), 0.0, -cos(yaw)) * curve_r(str(n.get("junction", "")))


static func _door_dir(a_door: float) -> Vector3:
	## The door at a_door: the front door is exactly Rules.front_dir() (one door = today's paths to the bit); TWO_DOORS'
	## back door is its opposite.
	var front := Rules.front_dir()
	return front if is_equal_approx(a_door, atan2(front.z, front.x)) else -front


func entry_door_dir(h: Dictionary) -> Vector3:
	## BRAWL: the door a line enters its target by (views: the fight at the door) - the end of its path.
	var pts: PackedVector3Array = h["pts"]
	var n: Dictionary = nodes[h["target"]]
	var d: Vector3 = pts[pts.size() - 1] - (n["pos"] as Vector3)
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Rules.front_dir()


func _arc(c: Vector3, a0: float, a1: float, r: float) -> Array:
	var delta := wrapf(a1 - a0, -PI, PI)
	var steps := maxi(2, int(absf(delta) / deg_to_rad(12.0)))
	var out := []
	for k in range(steps + 1):
		var a := a0 + delta * k / steps
		out.append(c + Vector3(cos(a), 0.0, sin(a)) * r)
	return out


func _length(pts: Array) -> float:
	var total := 0.0
	for k in range(1, pts.size()):
		total += (pts[k] as Vector3).distance_to(pts[k - 1])
	return total


func _edge_index(x: int, y: int) -> int:
	for link in adj[x]:
		if link[0] == y:
			return link[1]
	return -1


func deck_points(ei: int, from_id: int) -> Array:
	if v3:
		return _deck_points3(ei, from_id)
	return _deck_points_legacy(ei, from_id)


func _deck_points3(ei: int, from_id: int) -> Array:
	## maps 3.0: pier end to pier end along the baked exits, up the ramp to the planner's height
	## (+4 / +8 overpass, -4 underpass), flat, and down - the pieces MapBuilder lays for it.
	var e: Dictionary = edges[ei]
	if e["plaza"]:
		return [exit_of(ei, from_id), exit_of(ei, _other_end(ei, from_id))]
	var g: Dictionary = e["geo"]
	if g.has("path"):                                 # ROUTED BRIDGES (0.30.7): the baked route, rim to rim (BridgeRoute)
		if not _route_pts.has(ei):
			var rp := []
			for q in g["path"]:
				rp.append(Vector3(float(q[0]), 0.0, float(q[1])))
			_route_pts[ei] = rp
		var out_r: Array = (_route_pts[ei] as Array).duplicate()
		if from_id != e["a"]:
			out_r.reverse()
		return out_r
	var A := Vector3(g["A"][0], 0.0, g["A"][1])
	var B := Vector3(g["B"][0], 0.0, g["B"][1])
	var u := (B - A).normalized()
	var h: float = g["h"]
	var out := [A + u * float(g["p0"])]
	if h != 0.0:
		out.append(A + u * (float(g["p0"]) + float(g["r0"])) + Vector3.UP * h)
		out.append(B - u * (float(g["p1"]) + float(g["r1"])) + Vector3.UP * h)
	out.append(B - u * float(g["p1"]))
	var ya := _lift_end_y(ei, e["a"])
	var yb := _lift_end_y(ei, e["b"])
	if ya != 0.0 or yb != 0.0:                        # a lift's UP deck / a raised or lowered platform: flat on the piers,
		var span := A.distance_to(B)                  # a ramp between the pier ends (MapBuilder / ProtoRelayView shear the
		var r0: float = float(g["p0"])                # deck pieces along the same line)
		var run := maxf(span - r0 - float(g["p1"]), 0.01)
		for k in range(out.size()):
			var t := clampf((((out[k] as Vector3) - A).dot(u) - r0) / run, 0.0, 1.0)
			out[k] = (out[k] as Vector3) + Vector3.UP * lerpf(ya, yb, t)
	if from_id != e["a"]:
		out.reverse()
	return out


func _deck_points_legacy(ei: int, from_id: int) -> Array:
	## A deck's centre line from its pier end at from_id to the far pier end. An overpass rises
	## OVERPASS_H over its first module, runs raised, and comes down over its last - the same shape
	## as the kit's Deck_Overpass_Ramp / Span / Ramp that MapBuilder lays for it.
	var e: Dictionary = edges[ei]
	var pa: Vector3 = nodes[from_id]["pos"]
	var pb: Vector3 = nodes[_other_end(ei, from_id)]["pos"]
	var d := (pb - pa).normalized()
	var p0 := pa + d * (Rules.R + Rules.PIER)
	var p1 := pb - d * (Rules.R + Rules.PIER)
	var out := [p0]
	if e["overpass"] and e["modules"] >= 2 and e["state"] == "" and not e["retracts"]:
		for k in range(1, e["modules"]):
			out.append(p0.lerp(p1, float(k) / e["modules"]) + Vector3.UP * Rules.OVERPASS_H)
	out.append(p1)
	return out


static func level_of(p: Vector3) -> int:
	## maps 3.0: "lines only meet on the same height" - decks sit at 0, +4, -4 or +8 m (ramps between).
	return roundi(p.y / 3.0)


static func overpass_at(h: Dictionary, s: float, edge_list: Array) -> int:
	## The overpass edge a horde's line is on at arc length s, or -1 (any other deck, pier, platform).
	for sp in h["spans"]:
		if s >= sp["s0"] and s <= sp["s1"]:
			return sp["edge"] if edge_list[sp["edge"]]["overpass"] else -1
	return -1


static func sample(h: Dictionary, s: float) -> Array:
	## [position, unit tangent, is_fast] at arc length s along a horde's path.
	var cum: PackedFloat32Array = h["cum"]
	var pts: PackedVector3Array = h["pts"]
	s = clampf(s, 0.0, cum[-1])
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(cum[hi] - cum[lo], 0.0001)
	var t := (s - cum[lo]) / seg
	var pos := pts[lo].lerp(pts[hi], t)
	var fwd := (pts[hi] - pts[lo]).normalized()
	return [pos, fwd, h["fast"][lo] == 1]


# ------------------------------------------------------------------ simulation step
func step(dt: float) -> void:
	if over:
		return
	time += dt
	_step_last_stand(dt)
	_step_very_last_stand(dt)
	if Rules.quota and not over and last_stand_active:
		_check_quota_end()
	if time >= match_hard_end and not over:
		_force_end()
	if over:
		return
	_catchup = catchup_sides()                        # CATCH-UP: who trails, from this step's node count
	for n in nodes:                                   # production (vat nodes only), up to the cap
		if n["owner"] != "" and (has_vat(n) or n["structure"] == "machinegoon") and n["units"] < Rules.CAPS[n["tier"]]:   # a GooGat grows its ammo (half rate)
			_produce(n, dt)
		elif Rules.NEUTRAL_REGEN and n["owner"] == "" and n["structure"] == "machinegoon" and not collapsed.get(n["id"], false) \
				and n["units"] < float(n.get("regen_cap", Rules.NEUTRAL_UNITS.get(n["tier"], 0))):   # a neutral GooGat regrows its ammo (half rate)
			n["units"] = minf(float(n.get("regen_cap", Rules.NEUTRAL_UNITS[n["tier"]])), n["units"] + gat_rate(n) * dt)
		elif Rules.NEUTRAL_REGEN and n["owner"] == "" and has_vat(n) and not collapsed.get(n["id"], false) 				and n["units"] < float(n.get("regen_cap", Rules.NEUTRAL_UNITS.get(n["tier"], 0))):   # (TUTORIAL: "regen_cap" - a staged node regrows only to that)
			n["units"] = minf(float(n.get("regen_cap", Rules.NEUTRAL_UNITS[n["tier"]])), n["units"] + Rules.PROD[n["tier"]] * dt)   # a neutral village regrows to its garrison (0.18.9)
	_step_relays(dt)
	_step_structures(dt)
	_step_armour()
	_step_skills(dt)
	for n in nodes:                                   # the door emits the current order into its line
		if n["streaming"].is_empty():
			continue
		var h := _horde(n["streaming"]["hid"])
		if h.is_empty() or h["owner"] != n["owner"]:
			_end_streaming(n, "lost")
			continue
		var x: float = minf(n["streaming"]["remaining"], minf(Rules.exit_rate() * door_mult(h) * dt, n["units"]))
		n["units"] -= x
		h["units"] += x
		n["streaming"]["remaining"] -= x
		if n["streaming"]["remaining"] <= 0.001 or n["units"] <= 0.0:
			_end_streaming(n, "done")
	_emit_decoys(dt)
	_emit_evacs(dt)                                   # POWERS: Emergency Evac bursts out of the door
	_step_breaks(dt)
	_check_missing_decks()
	for h in hordes:
		if h.has("launch") or h.has("tilt_catch"):   # RELAYS 3.0: parked on an armed launcher / a tipped tilt
			continue
		if h["state"] == "move" and not h.get("blocked", false):
			var here := sample(h, h["s"])
			var fast_here: bool = here[2]
			var mult: float = Rules.platform_mult() if fast_here else 1.0
			var boost := skill_speed(h)                   # Surge / Overdrive
			mult *= deck_slow(h) * boost                  # enemy goo (home advantage) or Mire, the stronger
			if not _conv_edges.is_empty() or not _belt_edges.is_empty():   # (R-01 review: plain belts alone count too)
				mult *= conveyor_mult(h)                  # RELAYS 3.0: with / against a conveyor's flow
			var ds: float = Rules.move_speed() * h.get("speed", 1.0) * stat(h["owner"], "speed") * mult * dt
			if h["streaming"]:                        # the head cannot outrun the door: the line stays attached
				ds = minf(ds, Rules.exit_rate() * Rules.metres_per_unit() * maxf(boost, door_mult(h)) * dt)
			var s_was: float = h["s"]
			h["s"] += ds
			if h["s"] >= h["L"]:
				h["s"] = h["L"]
				h["state"] = "absorb"
				h.erase("conv_carry")                     # CONVEYOR CARRY: cleared at the destination node
			if not _ferry_edges.is_empty():
				_ferry_count(h, s_was)                    # RELAYS 3.0 round 2: bodies past the moving bridge's far end
	_step_armed()                                     # POWERS: an armed Core Meltdown goes off on arrival
	_step_monsters(dt)
	_detect_contacts()
	_pop_decoys()
	var dead := []
	for pair in fights:                               # every contact pair trades losses, to the death
		var a := _horde(pair[0])
		var b := _horde(pair[1])
		if a.is_empty() or b.is_empty():
			continue
		var la: float = (Rules.FIGHT_RATE_BASE + Rules.FIGHT_RATE_K * b["units"]) * dt * attack_of(b["owner"]) / stat(a["owner"], "health")
		var lb: float = (Rules.FIGHT_RATE_BASE + Rules.FIGHT_RATE_K * a["units"]) * dt * attack_of(a["owner"]) / stat(b["owner"], "health")
		a["pending_loss"] = a.get("pending_loss", 0.0) + la
		b["pending_loss"] = b.get("pending_loss", 0.0) + lb
		_blame(a, b["owner"], la)                     # who dealt it: the ultimate charge
		_blame(b, a["owner"], lb)
	for h in hordes:
		if h["state"] == "absorb":
			# the line keeps pouring in through the door: units enter as fast as the tail advances
			var len := chain_length(h)
			var tail := sample(h, h["L"] - len)
			var tail_speed: float = Rules.move_speed() * (Rules.platform_mult() if tail[2] else 1.0)
			var rate: float = tail_speed * h["units"] / maxf(len, 0.5) * door_mult(h)   # Surge: pours in twice as fast
			var x := minf(h["units"], maxf(rate, Rules.POUR_MIN_RATE) * dt)
			var past := _ferry_past(h) if not _ferry_edges.is_empty() else {}   # RELAYS 3.0 round 2 (the tally)
			h["units"] -= x
			_arrive(nodes[h["target"]], h, x)
			for fe in past:                           # the line shortens from its tail: bodies come off the bridge
				_ferry_note(h, fe, "ok", float(_ferry_past(h).get(fe, 0.0)) - (float(past[fe]) - x))
			if h["units"] <= 0.0 and not h["streaming"]:
				dead.append(h)
	for h in hordes:                                  # apply combat losses simultaneously
		h["loss_rate"] = 0.0                          # units/s lost this step (drives the view's shrink and splash)
		if h.has("pending_loss"):
			var before: float = h["units"]
			h["units"] = maxf(0.0, h["units"] - h["pending_loss"])
			combat_losses[h["owner"]] = combat_losses.get(h["owner"], 0.0) + before - h["units"]
			h["loss_rate"] = (before - h["units"]) / maxf(dt, 0.0001)
			_credit_blame(h, before - h["units"])
			h.erase("pending_loss")
			if h["units"] <= 0.0:
				dead.append(h)
				events.append({"t": time, "type": "horde_destroyed", "seat": h["owner"], "units": h["start_units"]})
	for h in dead:
		if h in hordes and h["streaming"]:            # the rest of the order never left: it stays in the vat
			var src: Dictionary = nodes[h["route"][0]]
			if src["streaming"].get("hid", -1) == h["id"]:
				_end_streaming(src, "destroyed")
		if h in hordes:
			hordes.erase(h)
	var alive := {}
	for h in hordes:
		alive[h["id"]] = true
	fights = fights.filter(func(p): return alive.has(p[0]) and alive.has(p[1]))
	for key in fight_info.keys():
		var ids: PackedStringArray = key.split(":")
		if not (alive.has(int(ids[0])) and alive.has(int(ids[1]))):
			fight_info.erase(key)
	var fighting := {}
	for p in fights:
		fighting[p[0]] = true
		fighting[p[1]] = true
	for h in hordes:                                  # no contact left: march on
		if h["state"] == "fight" and not fighting.has(h["id"]):
			h["state"] = "move"
		elif h["state"] == "move" and fighting.has(h["id"]) and not h.get("retreat", false):
			h["state"] = "fight"
	_step_decoys()
	_step_portals()                                   # POWERS: a carry whose line has fully gone through stops streaming
	_step_forges()
	_step_charge(dt)
	if not _ferry_tally.is_empty():
		_ferry_tally_step()                           # RELAYS 3.0 round 2: the FERRY n / m CROSSED readout
	_check_end()


func _check_missing_decks() -> void:
	## A horde never walks across a deck that is no longer there (Daniele, Alpha 12/14 playtests:
	## "the enemy crossed a bridge even if there was no bridge"; "when units are crossing a bridge
	## and the bridge changes they still don't consistently fall"). Every deck the line overlaps is
	## checked each step - not only the one under its head - so a tail still on a deck that has
	## dissolved, retracted or collapsed falls too, and a line that walked onto a deck while it was
	## moving falls once the motion ends. A head reaching the lip of a missing deck walks off it:
	## the line pours into the void at deck speed.
	## (audit B3: the step's closed decks are found once, and a step with none only rolls the pour flags.)
	var closed := {}
	for ei in range(edges.size()):
		if not is_edge_open(ei):                      # a deck in motion is not (0.18.7): going or not yet there
			closed[ei] = true
	for ei in _ferry_edges:                           # RELAYS 3.0 round 2: the moving bridge out of line is no floor
		if ferry_edge_out(int(ei)):
			closed[ei] = true
	if closed.is_empty() and breaking.is_empty():
		for h in hordes:
			h["pour_prev"] = h.get("pour", false)
			h["pour"] = false
		_pour_ev.clear()
		return
	for h in hordes.duplicate():
		if not (h in hordes):
			continue
		h["pour_prev"] = h.get("pour", false)             # parked at a lip last step (_cut_range: walking off)
		h["pour"] = false
		var head: float = h["s"]
		var tail: float = head - chain_length(h)
		for sp in h["spans"]:
			if not (h in hordes):
				break
			var ei: int = sp["edge"]
			var gone_sp: Dictionary = _with_curves(h, sp) if demolished.has(ei) and not breaking.has(ei) else sp   # DEMOLISH-TAP
			if head < gone_sp["s0"] or tail > gone_sp["s1"]:
				continue                                  # the line doesn't touch this deck
			if not closed.has(ei) and not breaking.has(ei):
				continue
			var fell0: float = fall_losses.get(h["owner"], 0.0)   # (RELAYS 3.0 round 2: the ferry's tally of the fallen)
			# the vat keeps sending: an order across a deck that has gone is still obeyed, every unit
			# marches on and pours into the void (Daniele, 0.18.6: "they should go even if the bridge is
			# no longer there hence... waterfall")
			# THE WAVE (0.22.3): a breaking deck is gone only over the segments broken so far, from the dropped
			# end(s); bodies on those fall, the rest of the line walks on - away from the node it outruns
			# the break, toward it the head meets the break and pours off it, lip after lip
			for r in _gone_ranges(gone_sp):
				if not (h in hordes):
					break
				var r0: float = r[0]
				var r1: float = r[1]
				if head < r0 or tail > r1:
					continue
				var head_on: bool = head >= r0 and head <= r1
				if not head_on and tail >= r0 - Rules.LAST_STAND_WAVE_SEGMENT and _ferry_edges.has(ei):
					_ferry_tail_cut(h, r0, r1)            # RELAYS 3.0 round 2: the order stands (no reroute)
					continue
				if not head_on and tail >= r0 - Rules.LAST_STAND_WAVE_SEGMENT:
					_cut_range(h, r0, r1, true)           # only its tail was on the segment: those bodies fall
					continue                              # (no lip to pour off: the head is past it; the tail's
				_cut_range(h, r0, r1, false)              # slack behind r0 is the line's density rounding, not a
				if head_on and h in hordes:               # stretch left on the far side - that case splits below)
					h["s"] = r0                           # the head stays at the lip; the next step pours more
					h["state"] = "move"
					h["pour"] = true                      # (also when it did not move this step)
					h["pour_lip"] = r0
			if _ferry_edges.has(ei):
				_ferry_note(h, ei, "fell", fall_losses.get(h["owner"], 0.0) - fell0)
	for hid in _pour_ev.keys():                           # a pour that ended: the next one is a new event
		var ph := _horde(hid)
		if ph.is_empty() or not ph.get("pour", false):
			_pour_ev.erase(hid)


func _current_span(h: Dictionary) -> Dictionary:
	for sp in h["spans"]:
		if h["s"] >= sp["s0"] and h["s"] <= sp["s1"]:
			return sp
	return {}


func _with_curves(h: Dictionary, sp: Dictionary) -> Dictionary:
	## DEMOLISH-TAP (Daniele 2026-11-15: a dropped bridge takes its connectors A and B with it): a pass curve
	## (pass_curve) at either end of a deck that is down is gone too, so the stretch of the line's path across it
	## counts as missing - a line pours off at the curve's far port instead of walking across nothing.
	var e: Dictionary = edges[sp["edge"]]
	var out := sp
	for ns in h["node_spans"]:
		var nid: int = ns["node"]
		if (nid != e["a"] and nid != e["b"]) or not pass_curve(nid):
			continue
		if absf(float(ns["s1"]) - float(out["s0"])) < 0.05:
			out = out.duplicate()
			out["s0"] = ns["s0"]
		elif absf(float(ns["s0"]) - float(out["s1"])) < 0.05:
			out = out.duplicate()
			out["s1"] = ns["s1"]
	return out


func _gone_ranges(sp: Dictionary) -> Array:
	## The stretches of a horde's deck span [s0, s1] (path arc length) that are no longer there: the whole span
	## of a closed deck, or the broken segments of a breaking one (THE WAVE) from the dropped end(s).
	var ei: int = sp["edge"]
	if not breaking.has(ei):
		return [[sp["s0"], sp["s1"]]]
	var rec: Dictionary = breaking[ei]
	var L: float = maxf(float(rec["L"]), 0.001)
	var s0: float = sp["s0"]
	var s1: float = sp["s1"]
	var span: float = s1 - s0
	var out := []
	var fa: float = minf(float(rec["a"]) / L, 1.0)     # fraction gone from a's end
	var fb: float = minf(float(rec["b"]) / L, 1.0)     # fraction gone from b's end
	if fa > 0.0:
		out.append([s0, s0 + fa * span] if sp["forward"] else [s1 - fa * span, s1])
	if fb > 0.0:
		out.append([s1 - fb * span, s1] if sp["forward"] else [s0, s0 + fb * span])
	return out


func deck_length(ei: int) -> float:
	## A deck's walked length rim exit to rim exit (the path's span; plaza links socket to socket).
	var e: Dictionary = edges[ei]
	var line := deck_line(ei)
	if line.is_empty():                                   # a plaza link
		if v3:
			return (exit_of(ei, e["a"]) as Vector3).distance_to(exit_of(ei, e["b"]))
		return (nodes[e["a"]]["pos"] as Vector3).distance_to(nodes[e["b"]]["pos"])
	return _length(line)


func _begin_break(ei: int, node_id: int) -> void:
	## THE WAVE: node_id dropped - its deck ei starts breaking from that end (or, already breaking from the other
	## end, from both). A deck that is not there (closed relay state, demolished, already gone) has nothing to break.
	var e: Dictionary = edges[ei]
	if edge_kind_of(e) == "joint":                        # LAB JOINT: no deck to break (it goes with its platforms)
		return
	var end := "a" if e["a"] == node_id else "b"
	if breaking.has(ei):
		breaking[ei]["f" + end] = true
	else:
		if collapsed.get(_other_end(ei, node_id), false) or not _edge_open(ei):
			return                                        # gone with the other end already, or not there
		breaking[ei] = {"a": 0.0, "b": 0.0, "fa": end == "a", "fb": end == "b", "L": deck_length(ei), "t": 0.0}
	_advance_break(ei)                                    # the first segment goes with the platform


func _advance_break(ei: int) -> void:
	## One segment more from every breaking end; the deck is gone (closed) once the ends meet.
	var rec: Dictionary = breaking[ei]
	var L: float = rec["L"]
	for end in ["a", "b"]:
		if not rec["f" + end]:
			continue
		var was: float = rec[end]
		var other: float = rec["b" if end == "a" else "a"]
		var now: float = minf(was + Rules.LAST_STAND_WAVE_SEGMENT, L - other)
		if now <= was:
			continue
		rec[end] = now
		var e: Dictionary = edges[ei]
		fx_events.append({"type": "deck_break", "edge": ei, "node": e[end], "from": was, "to": now,
				"done": rec["a"] + rec["b"] >= L - 0.001})   # the view drops the modules the break passed
	if rec["a"] + rec["b"] >= L - 0.001:
		breaking.erase(ei)
		events.append({"t": time, "type": "deck_gone", "edge": ei})


func _step_breaks(dt: float) -> void:
	## THE WAVE's clock: every breaking deck loses a segment each Rules.LAST_STAND_WAVE_STEP s.
	if breaking.is_empty():
		return
	for ei in breaking.keys():
		if not breaking.has(ei):
			continue
		var rec: Dictionary = breaking[ei]
		rec["t"] = float(rec["t"]) + dt
		while breaking.has(ei) and float(rec["t"]) >= Rules.LAST_STAND_WAVE_STEP:
			rec["t"] = float(rec["t"]) - Rules.LAST_STAND_WAVE_STEP
			_advance_break(ei)



static func full_length(units: float) -> float:
	## Length of a horde's line once it has fully left its vat.
	return clampf(units * Rules.metres_per_unit(), 1.0, Rules.max_chain())


static func chain_length(h: Dictionary) -> float:
	## Deck a horde occupies behind its head. While it is still streaming out of its vat the tail is
	## at the source, so the line is only as long as the head has travelled.
	return minf(full_length(h["units"]), maxf(h["s"], 1.0))


func _detect_contacts() -> void:
	## Geometric contact, anywhere on the board (Alpha 12 - Daniele: "whenever an enemy crosses the
	## hitbox of a unit they fight... always a combat to death"): every patch of every line goes into
	## a spatial hash; a horde's HEAD within Rules.CONTACT_R of an enemy patch engages it (frontline
	## if the two heads face each other, rear if it caught the enemy's body or tail); a friend's
	## body ahead going the same way blocks (queue, no passing through).
	_contact_now = {}
	_detect_contacts_inner()
	# fights are to the death, EXCEPT that a retreating horde breaks off once out of contact
	for key in fight_info.keys():
		if _contact_now.has(key):
			continue
		var ids: PackedStringArray = key.split(":")
		var a := _horde(int(ids[0]))
		var b := _horde(int(ids[1]))
		if a.get("retreat", false) or b.get("retreat", false):
			fight_info.erase(key)
			fights = fights.filter(func(p): return not (p[0] == int(ids[0]) and p[1] == int(ids[1])))


func _detect_contacts_inner() -> void:
	for h in hordes:                                 # Alpha 11: no fights or queues in transit
		h["blocked"] = false
		h.erase("blocked_by")


var _contact_now := {}                            # pair keys in contact this step


func _horde(id: int) -> Dictionary:
	for h in hordes:
		if h["id"] == id:
			return h
	return {}


func _end_streaming(n: Dictionary, why: String) -> void:
	## The door stops emitting this order. Whatever never left stays in the vat. A horde with
	## nothing out yet disappears; one already out on the deck becomes a finished order of what left.
	var st: Dictionary = n["streaming"]
	n["streaming"] = {}
	if st.is_empty():
		return
	var h := _horde(st["hid"])
	if h.is_empty():
		return
	h["streaming"] = false
	h["ordered"] = h["units"]
	h["start_units"] = maxf(h["units"], 1.0)
	if why != "done":
		events.append({"t": time, "type": "order_" + why, "seat": h["owner"], "left_inside": st["remaining"]})
	if h["units"] <= 0.0:
		hordes.erase(h)


func _arrive(n: Dictionary, h: Dictionary, x: float) -> void:
	## The line pours onto the platform. Own node: reinforce the garrison. Otherwise they land Alpha 11 style
	## (_land_classic); the whole platform is the node.
	var owner: String = h["owner"]
	if h.has("portal") and n["id"] == int(h["portal"]["node"]):
		_portal_carry(n, h, x)                         # POWERS: into the entrance, out of the exit
		return
	if h.get("decoy", false):                          # a Ghost Line pours in and vanishes (skills section)
		_decoy_arrive(n, h)
		return
	if n["owner"] == owner:                            # own node: reinforce it
		n["units"] += x
		return
	_att_mult = tilt_mult(h, n) if h.has("tilt_by") else 1.0   # RELAYS 3.0 round 3: a TILT-redirected line
	_land_classic(n, owner, x)
	_att_mult = 1.0


func _land_classic(n: Dictionary, seat: String, x: float) -> void:
	## CLASSIC MODE (bridge combat OFF) = Alpha 11's core rule (Daniele: "exactly the core rule of
	## Alpha 11"; "units wait outside - they should just go in"). Each unit is resolved the moment it
	## reaches the target (Alpha 11 simulation.gd land()): it trades blows with the garrison until one
	## of them is gone - an attacker kills attack / (health x garrison) defenders before dying, and takes
	## the defender's attack / its own health per exchange. At baseline that is one-for-one. When the
	## garrison reaches zero the survivors take the node. Nothing sits outside.
	var att: float = attack_of(seat) * _att_mult
	var hp_att: float = stat(seat, "health")
	var d_seat: String = n["owner"]
	var total: float = float(n["units"])
	var tough: float = stat(d_seat, "health") * stat(d_seat, "garrison")   # health x garrison stat
	var d_att: float = attack_of(d_seat) if d_seat != "" else 1.0           # defender attack
	var kill_per: float = att / (tough * garrison_div(n))                 # defenders per exchange (Fortify / Aegis / forge divide it)
	var cost_per: float = d_att / hp_att                                  # attacker per exchange
	var ratio: float = kill_per / maxf(cost_per, 0.0001)                  # defenders killed per attacker
	var killed: float = minf(total, x * ratio)
	var spent: float = minf(x, killed / maxf(ratio, 0.0001))
	var frac: float = killed / total if total > 0.0001 else 0.0
	var own_killed: float = float(n["units"]) * frac
	n["units"] = maxf(0.0, float(n["units"]) - own_killed)
	if d_seat != "":
		combat_losses[d_seat] = combat_losses.get(d_seat, 0.0) + own_killed
	_credit(seat, d_seat, own_killed)
	combat_losses[seat] = combat_losses.get(seat, 0.0) + spent
	_credit(d_seat, seat, spent)
	var left: float = x - spent
	if float(n["units"]) <= 0.0001 and left > 0.0001:
		var old: String = n["owner"]
		_capture(n, seat, left)
		events.append({"t": time, "type": "capture", "node": n["id"], "seat": seat, "from": old})
		captured.emit(n["id"], seat, old)


func _capture(n: Dictionary, seat: String, garrison: float) -> void:
	if turned(n):                                      # PIVOT / HALO: whoever takes it takes a vat
		_turn_back(n)
	if not n["streaming"].is_empty():
		_end_streaming(n, "lost")
	if n["relay_phase"] == "warning" and not relay_is_away(n):   # capturing a relay during its warning cancels
		n["relay_home"] = -1                           # (never the way back of a switch that is away)
		n["relay_phase"] = ""                          # the pending switch (GAME-RULES sec8)
		n["relay_t"] = 0.0
	n["build_kind"] = ""                               # construction is cancelled by capture
	n["build_target"] = {}
	# conquest costs a tier (Daniele: "if a vat or tower is conquered it gets downgraded one tier,
	# minimum 1") - both modes: a vat or a machinegoon. The laser, forge and monster hub are single-tier and
	# kept as they are; a T4 is never downgraded (Daniele, 2026-09-27: "Keeps T4").
	if n["owner"] != "" and n["owner"] != seat:
		if n["structure"] in ["vat", "machinegoon"] and n["tier"] < 4:
			n["tier"] = maxi(1, n["tier"] - 1)
		if n["structure"] == "monster_hub":
			n["monster_ready_t"] = time + Rules.MONSTER_COOLDOWN   # the new owner's hub charges afresh
		if n["relay"] == "launcher":                   # LAUNCHER TURRET: tiered like a vat - a conquest costs a tier, never below T1
			n["tier"] = maxi(1, int(n["tier"]) - 1)
	var second_hub := _second_hub(n, seat)             # (asked before the node is the capturer's)
	n["owner"] = seat
	n["units"] = garrison
	_reset_armour(n)                                   # VAT ARMOUR: a captured vat (T4 included) starts again at 1.0
	n["hub_monster"] = -1                              # the old owner's monster out is not this owner's to wait for
	if second_hub:
		_destroy_hub(n, seat)
	_sync_legacy(n)
	_capture_effects(n, seat)
	fx_events.append({"type": "capture", "node": n["id"], "seat": seat})


func _second_hub(n: Dictionary, seat: String) -> bool:
	## ONE MONSTER PER PLAYER (Daniele, 2026-09-28): would `seat` taking this node hold a second Monster hub? It
	## already owns (or builds) one elsewhere.
	return n["structure"] == "monster_hub" and n["owner"] != seat and has_hub(seat)


func _destroy_hub(n: Dictionary, seat: String) -> void:
	## A second Monster hub captured / handed over is destroyed on capture: the relay slot is left empty
	## (buildable again). The view plays the demolish and the HUD says why ("hub_destroyed").
	n["structure"] = ""
	n["hub_monster"] = -1
	n["monster_ready_t"] = 0.0
	n["shot"] = {}
	events.append({"t": time, "type": "hub_destroyed", "node": n["id"], "seat": seat})
	fx_events.append({"type": "hub_destroyed", "node": n["id"], "seat": seat})


# ------------------------------------------------------------------ Last Stand (GAME-RULES sec10)
func bonded(edge_index: int) -> bool:
	## The goo corridor between two adjacent nodes of one player - always on (Daniele, Alpha 14:
	## "goo corridors appear between any two adjacent nodes you own"). Capture either end and it
	## drains (the view animates the drain).
	var e: Dictionary = edges[edge_index]
	var a: Dictionary = nodes[e["a"]]
	var b: Dictionary = nodes[e["b"]]
	return a["owner"] != "" and a["owner"] == b["owner"] and is_edge_open(edge_index)


func goo_owner(edge_index: int) -> String:
	## Whose goo covers this deck ("" = none).
	return nodes[edges[edge_index]["a"]]["owner"] if bonded(edge_index) else ""


func _step_last_stand(dt: float) -> void:
	if over:
		return
	if not last_stand_active:
		if not Rules.last_stand:
			return
		if time < Rules.LAST_STAND_TIME:
			return
		if v3 and ((_map_last_stand.get("methods", []) as Array).is_empty()):
			return                                        # maps 3.0 tutorials have no Last Stand
		_start_last_stand()
		return
	if v3:
		_step_rings(dt)
		return
	if last_stand_warn_node >= 0:
		last_stand_warn_t -= dt
		if last_stand_warn_t <= 0.0:
			_drop_node(last_stand_warn_node)
			last_stand_warn_node = -1
	elif last_stand_next < last_stand_order.size() and time >= _next_wave_at:
		last_stand_warn_node = last_stand_order[last_stand_next]
		last_stand_next += 1
		last_stand_warn_t = Rules.LAST_STAND_WARNING
		_next_wave_at += last_stand_wave
		events.append({"t": time, "type": "collapse_warning", "node": last_stand_warn_node})
		fx_events.append({"type": "collapse_warning", "node": last_stand_warn_node})


func _start_last_stand() -> void:
	if v3:
		_start_rings()
		return
	_start_last_stand_legacy()


# ---------------------------------------------------------------- maps 3.0: ring Last Stand
# Daniele, Alpha 17: "Last Stand no longer works with a designated first and last node but with the
# rings designed on the maps; a relay only falls when all its connecting rings already fell (it skips
# the rule until the others have gone); and Last Stand NEVER leaves platforms unconnected -
# especially important for chaos." Each wave drops one whole ring in the order of the revealed method
# (the map's orders; chaos: one of its connected orders); the order's last ring never falls; a relay
# waits until every ring it links to has fallen; anything a wave would cut off from the surviving map
# (fixed decks and plaza links only - never counting on a relay deck) falls with that wave.
func _start_rings() -> void:
	last_stand_active = true
	var methods: Array = (_map_last_stand.get("methods", []) as Array).filter(func(m): return _ring_orders.has(m))
	if methods.is_empty():                             # the map has no Last Stand (maps 3.0 tutorials)
		last_stand_waves = []
		last_stand_method = ""
		return
	last_stand_method = methods[rng.randi_range(0, methods.size() - 1)]
	var order: Array = []
	if last_stand_method == "chaos":
		var all: Array = _ring_orders.get("chaos", [])
		order = all[rng.randi_range(0, all.size() - 1)] if not all.is_empty() else []
	else:
		order = _ring_orders.get(last_stand_method, [])
	if order.is_empty():                                 # a map without orders: rings from the outside in
		var rs := {}
		for n in nodes:
			rs[n["ring"]] = true
		order = rs.keys()
		order.sort()
		order.reverse()
		last_stand_method = "inward"
	var keep_ring: int = int(order[-1])
	last_stand_keep = {}
	for n in nodes:
		if n["ring"] == keep_ring:
			last_stand_keep[n["id"]] = true
	last_stand_final = last_stand_keep.keys()[0] if not last_stand_keep.is_empty() else -1
	last_stand_corners = _corner_cycle()                  # drawn after the method and order: same seed, same picks
	_ls_corner_k = 0
	last_stand_waves = _plan_waves(order)
	last_stand_order = []
	for w in last_stand_waves:
		last_stand_order.append_array(w)
	last_stand_next = 0
	last_stand_wave = clampf((_hard_end() - Rules.LAST_STAND_WAVE_SPARE - Rules.LAST_STAND_TIME) / maxf(last_stand_waves.size(), 1.0),
			Rules.LAST_STAND_WAVE_MIN, Rules.LAST_STAND_WAVE_MAX)
	last_stand_gap = ls_drop_gap_override if ls_drop_gap_override >= 0.0 else _fit_gap(last_stand_waves, Rules.VERY_LAST_STAND_TIME - time)
	if Rules.quota:                                      # 3.0 (Daniele 11-27 "Last Stand = the quota"): no INWARD / OUTWARD
		last_stand_method = "quota"                      # state is left - the map's quota order is the only one
	events.append({"t": time, "type": "last_stand", "method": last_stand_method, "order": order.duplicate(),
			"waves": last_stand_waves.duplicate(true), "gap": last_stand_gap})
	fx_events.append({"type": "last_stand", "method": last_stand_method})
	_next_wave_at = time + last_stand_wave
	_warn_wave()                                          # the first warning starts with the reveal


static func _fit_gap(waves: Array, window: float) -> float:
	## The ring drop gap for this collapse: the rings go back to back, each a LAST_STAND_WARNING warning then
	## its drops `gap` apart, the next ring's warning `gap` after the last drop - so the last platform falls
	## warning x waves + gap x (drops - 1) after the start. As slow as fits in `window` (3 s spare), between
	## Rules.LAST_STAND_DROP_GAP_MIN and _MAX (Daniele, 2026-09-27: "Aim for 20 s, fit the time").
	var drops := 0
	for w in waves:
		drops += (w as Array).size()
	if drops <= 1:
		return Rules.LAST_STAND_DROP_GAP_MAX
	var g: float = (window - Rules.LAST_STAND_FIT_SPARE - Rules.LAST_STAND_WARNING * waves.size()) / float(drops - 1)
	return clampf(g, Rules.LAST_STAND_DROP_GAP_MIN, Rules.LAST_STAND_DROP_GAP_MAX)


func _plan_waves(order: Array) -> Array:
	## The whole collapse, planned at the reveal so the badges can show it: ring by ring, relays held
	## back until every ring they link to has gone, and nothing ever left as an island.
	if Rules.quota:
		return _plan_waves_quota(order)
	var gone := collapsed.duplicate()
	var fallen_rings := {}
	var waves := []
	var held := []                                        # relays waiting for their rings
	for k in range(order.size() - 1):
		var r: int = int(order[k])
		fallen_rings[r] = true
		var wave := []
		for n in nodes:
			if gone.get(n["id"], false) or last_stand_keep.has(n["id"]):
				continue
			if n["ring"] == r:
				if Rules.quota and not launchable(n):        # QUOTA: relays never launch (nor fall)
					continue
				if n["relay"] != "":
					if not n["id"] in held:
						held.append(n["id"])
				else:
					wave.append(n["id"])
		for id in held.duplicate():                        # a relay goes once all its rings have fallen
			var ready := true
			for link in adj[id]:
				var nb: Dictionary = nodes[link[0]]
				if not fallen_rings.has(nb["ring"]) and not gone.get(nb["id"], false) and not nb["id"] in wave:
					ready = false
			if ready:
				wave.append(id)
				held.erase(id)
		for id in wave:
			gone[id] = true
		for id in _islands(gone):                          # never leave a platform unconnected
			if not id in wave:
				wave.append(id)
				gone[id] = true
				held.erase(id)
		if not wave.is_empty():
			waves.append(wave)
	return waves


func _plan_waves_quota(order: Array) -> Array:
	## QUOTA: the launches, ring by ring in the map's quota order, never cut the map (0.30.7; strict since 12-17). A platform
	## whose launch would cut any standing node off, or leave a relay unable to fire (_launch_free), WAITS and launches
	## with a later ring's wave once it is safe; what still waits after the last wave launches in the Very Last Stand. A wave
	## with no such platform still launches one that leaves the map whole as the relays stand: they are held there from then
	## on. Each wave is built in an order where every single launch keeps the map whole.
	var gone := collapsed.duplicate()
	var waves := []
	var held := []
	for k in range(order.size() - 1):
		var r: int = int(order[k])
		var cand: Array = held.duplicate()
		for n in nodes:
			if n["ring"] == r and not gone.get(n["id"], false) and not last_stand_keep.has(n["id"]) and launchable(n) \
					and not n["id"] in cand:
				cand.append(n["id"])
		var wave := []
		var grew := true
		while grew:
			grew = false
			for id in cand:
				if not id in wave and _launch_free(gone, id):
					wave.append(id)
					gone[id] = true
					grew = true
			if wave.is_empty():                             # nothing free: one launch all the same, so the Last Stand keeps
				var one := _launch_one(gone, cand, waves.size())   # going - the map stays whole, a relay is held
				if one >= 0:
					wave.append(one)
					gone[one] = true
					grew = true
		held = cand.filter(func(id): return not id in wave)
		if not wave.is_empty():
			waves.append(wave)
	return waves


# JUNCTION: relay hubs (maps 5.0, Daniele 2026-09-29: 6-way grinder / switch centres). A rotation or switch relay that
# keeps at least 2 decks in EVERY state of its group is never stranded, so its decks hold it to the map like fixed
# decks when the Last Stand looks for islands (a hub with no fixed deck would otherwise fall with the first wave).
var _hubs_cache = null


func _hub_edges() -> Dictionary:
	if _hubs_cache != null:
		return _hubs_cache
	_hubs_cache = {}
	var per := {}                                         # relay node -> state -> deck count
	for i in edge_controller:
		var e: Dictionary = edges[i]
		var c: int = edge_controller[i]
		if c < 0 or e["retracts"] or e["state"] == "" or not str(nodes[c]["relay"]) in ["rotation", "switch"]:
			continue
		if not per.has(c):
			per[c] = {}
		per[c][e["state"]] = int(per[c].get(e["state"], 0)) + 1
	for c in per:
		var prefix: String = (per[c].keys()[0] as String).substr(0, 1)
		var ok := true
		for st in relay_groups.get(prefix, []):
			if int(per[c].get(st, 0)) < 2:
				ok = false
		if ok:
			for i in edge_controller:
				if edge_controller[i] == c and not edges[i]["retracts"] and edges[i]["state"] != "":
					_hubs_cache[i] = true
	return _hubs_cache


# NO NODE IS EVER CUT OFF (Daniele 2026-12-17: "we need to remove any way nodes can end up disconnected from others ... nodes
# need to never remain unaccessible (except temporarily if bridges collapse)"). The standing map - relays included - is one
# piece over the decks that are open with the relays at rest, at every moment. It replaces 0.30.7's looser rule, where a relay
# held the map as long as it was no dead end itself. Three places keep it true:
#   relay_cut()     a relay is not fired into a state that would cut a node off (now, or after the launches already warned):
#                   a rotor makes a full turn instead, a switch goes for RELAY_AWAY s and comes back (relay_cut_kind,
#                   2026-12-28), the other kinds are refused;
#   _launch_cost()  the Last Stand launches only platforms whose loss leaves the map whole and every relay free to fire; with
#                   none left, the Very Last Stand takes one that leaves it whole as the relays stand (they are then held
#                   there), and only if there is none either does a relay left without a bridge go up with the platform
#                   that held it;
#   the maps        a relay's own node keeps a fixed bridge (tests/test_connectivity).
# Decks an ability brought down count as standing (they come back); so does a relay's own motion (its new state counts).
# Nodes are bits: a standing set and each node's neighbours are one int, so a check is a few operations.
var relay_refused := {}                # seat -> fires refused by relay_cut (tests: the AI never asks for one)
var keep_whole := true                 # relay_cut on (a fixture whose relays are shown shutting every bridge turns it off)
const RELAY_CUT_WHY := "Its bridge holds the map together - firing it would cut a node off"
var _movers = null                     # relay ids whose states open and close decks (null: not worked out yet)
var _rest_links := {}                  # relay states key -> PackedInt64Array: node -> the nodes its open decks reach
var _held_cache := {}                  # relay id -> [time, held] (relay_held: the views ask every frame)


func _relay_movers() -> Array:
	if _movers == null:
		_movers = []
		for n in nodes:
			var c: int = n["id"]
			var k := relay_states(n).size()
			if n["relay"] == "" or k < 2 or relay_fixed(c):
				continue
			for i in controlled_edges(c):
				if range(1, k).any(func(x): return _edge_open_at(i, x) != _edge_open_at(i, 0)):
					_movers.append(c)
					break
	return _movers


func _links_at(at: Array) -> PackedInt64Array:
	## Each node's neighbours over open decks with the movers resting at `at` (one index per _relay_movers()).
	if _rest_links.has(at):
		return _rest_links[at]
	var out := PackedInt64Array()
	out.resize(nodes.size())
	for i in range(edges.size()):
		var e: Dictionary = edges[i]
		if e["retracts"] or str(e["state"]) != "" or str(e.get("proto", "")) != "":
			var k: int = _relay_movers().find(edge_controller.get(i, -1))
			if not _edge_open_at(i, at[k] if k >= 0 else 0):
				continue
		out[e["a"]] |= 1 << int(e["b"])
		out[e["b"]] |= 1 << int(e["a"])
	_rest_links[at.duplicate()] = out
	return out


func _loose(gone: Dictionary, at: Array) -> Array:
	## The standing nodes cut off from the main piece (the one with the most platforms, then the most nodes) with the relays
	## resting at `at`; [] = the map is whole. Junctions are walked through but never missed.
	if nodes.size() > 62:
		return []
	var links := _links_at(at)
	var left := 0
	for n in nodes:
		if not gone.get(n["id"], false):
			left |= 1 << int(n["id"])
	var parts := []
	while left != 0:
		var part := []
		for id in range(nodes.size()):
			if left & (1 << id):
				part.append(id)
				left &= ~(1 << id)
				break
		var k := 0
		while k < part.size():
			var near: int = links[part[k]] & left
			k += 1
			if near == 0:
				continue
			for id in range(nodes.size()):
				if near & (1 << id):
					part.append(id)
			left &= ~near
		part = part.filter(func(id): return nodes[id]["node_kind"] != "junction")
		if not part.is_empty():
			parts.append(part)
	if parts.size() < 2:
		return []
	var best := 0
	var best_score := -1
	for i in range(parts.size()):
		var score: int = (parts[i] as Array).filter(func(id): return launchable(nodes[id])).size() * 100 + (parts[i] as Array).size()
		if score > best_score:
			best_score = score
			best = i
	parts.remove_at(best)
	var out := []
	for p in parts:
		out.append_array(p)
	return out


func _rests(gone: Dictionary, live: bool, fire := -1) -> Array:
	## The relays' resting states, one Array of indices per _relay_movers() each. live: where they can be without anybody firing
	## again - now, and where a warning already running takes them (a capture can still stop it); else every combination.
	## `fire`: this relay is fired now. A relay that is gone stays at its last state.
	var out := [[]]
	for c in _relay_movers():
		var n: Dictionary = nodes[c]
		var opts := [int(n["relay_index"])]
		if live and not gone.get(c, false) and int(n.get("relay_home", -1)) >= 0:
			opts = [int(n["relay_home"])]                 # (a switch out for a moment rests where it comes back to)
		elif not gone.get(c, false):
			if c == fire:
				opts = [relay_next_index(n)]
			elif not live:
				opts = range(relay_states(n).size())
			elif n["relay_phase"] == "warning" and int(n["relay_pending"]) != opts[0]:
				opts.append(int(n["relay_pending"]))
		var next := []
		for at in out:
			for o in opts:
				next.append(at + [o])
				if next.size() >= 256:                    # (an old map with many relays: enough of them)
					break
		out = next
	return out


func relay_cut(id: int) -> bool:
	## Would firing this relay now leave a node cut off - on the map as it stands, or after any launch already warned? (A map
	## that is cut already may be mended: only a state that cuts off more is refused.)
	if not keep_whole or not id in _relay_movers() or collapsed.get(id, false):
		return false
	var gone := collapsed.duplicate()
	var units: Array = [last_stand_queue] if Rules.quota and very_last_stand_active else last_stand_queue.map(func(x): return [x])
	for step in [[]] + units:
		for x in step:
			gone[x] = true
		if gone.get(id, false) or not nodes.any(func(n): return launchable(n) and not gone.get(n["id"], false)):
			break
		var now := 0
		for at in _rests(gone, true):
			now = maxi(now, _loose(gone, at).size())
		for at in _rests(gone, true, id):
			if _loose(gone, at).size() > now:
				return true
	return false


func relay_cut_kind(n: Dictionary) -> String:
	## What this kind of relay does when its next position would split the standing map (Daniele 2026-12-28): "full" = one full
	## turn, "away" = it goes and comes back by itself after RELAY_AWAY s, "" = it is refused (the kinds not in play).
	return "full" if n["relay"] in Rules.RELAY_FULL_TURN else ("away" if n["relay"] in Rules.RELAY_BRIEF else "")


func relay_full(id: int) -> bool:
	## A FULL TURN: fired now, this rotor goes all the way round and ends where it is. Its bridges throw off what is on them
	## and come back.
	return relay_cut_kind(nodes[id]) == "full" and relay_cut(id)


func relay_brief(id: int) -> bool:
	## Fired now, this switch goes only for a moment.
	return relay_cut_kind(nodes[id]) == "away" and relay_cut(id)


func relay_refused_why(id: int) -> String:
	## Why a relay that would split the map is not fired at all (the other kinds); "" = it may be.
	return RELAY_CUT_WHY if relay_cut_kind(nodes[id]) == "" and relay_cut(id) else ""


func relay_sign(n: Dictionary) -> String:
	## What the relay's button shows: "full" (a tap turns it all the way round, or it is doing it), "away" (a tap takes its
	## bridge only for a moment, or it is out), "" (its usual sign).
	if int(n.get("relay_home", -1)) >= 0:
		return "away"
	if n["relay_phase"] == "moving":
		return "full" if n["relay_anim"].get("full", false) else ""
	if n["relay_phase"] == "warning":
		return "full" if int(n["relay_pending"]) == int(n["relay_index"]) and n["relay"] in Rules.RELAY_FULL_TURN else ""
	return relay_cut_kind(n) if relay_cut_kind(n) != "" and _cut_seen(n["id"]) else ""


func relay_heading(n: Dictionary) -> int:
	## The position this relay goes to next: where a running warning takes it, else where a tap now would (its present one: a full turn).
	if n["relay_phase"] == "warning":
		return int(n["relay_pending"])
	return int(n["relay_index"]) if relay_full_shown(n["id"]) else relay_next_index(n)


func relay_takes(n: Dictionary, ei: int) -> bool:
	## Does this relay's running warning take the open deck `ei` away (for good, or for its full turn)?
	return not _edge_open_at(ei, n["relay_pending"]) \
			or (int(n["relay_pending"]) == int(n["relay_index"]) and n["relay"] in Rules.RELAY_FULL_TURN)


func relay_full_shown(id: int) -> bool:
	## relay_full for the readouts and the AI's routes, once per sim moment (_cut_seen).
	return nodes[id]["relay"] in Rules.RELAY_FULL_TURN and _cut_seen(id)


func relay_held(id: int) -> bool:
	## relay_cut of a relay that is refused, for the readouts (button, card, ready cues).
	return relay_cut_kind(nodes[id]) == "" and _cut_seen(id)


func _cut_seen(id: int) -> bool:
	## relay_cut worked out once per sim moment. Online a guest works it out from the snapshot's own fields (relay states,
	## launched and warned platforms).
	var c: Array = _held_cache.get(id, [])
	if c.is_empty() or float(c[0]) != time or int(c[1]) != int(nodes[id]["relay_index"]):
		c = [time, int(nodes[id]["relay_index"]), relay_cut(id)]
		_held_cache[id] = c
	return c[2]


func _launch_cost(gone: Dictionary, id: int) -> Array:
	## What launching platform `id` costs the standing map: [platforms it cuts off, relays it cuts off (both as the relays stand
	## now), relays that could fire before and are held after it, relay state combinations it makes unsafe].
	var after := gone.duplicate()
	after[id] = true
	if not nodes.any(func(n): return launchable(n) and not after.get(n["id"], false)):
		return [0, 0, 0, 0]                               # the last platform: the match ends with it
	var cut := _launch_strands(after)
	var plats: int = cut.filter(func(x): return launchable(nodes[x])).size()
	var lost := 0
	for at in _rests(gone, false):
		if not _loose(after, at).is_empty() and _loose(gone, at).is_empty():
			lost += 1
	var held := 0
	for c in (_relay_movers() if lost > 0 else []):
		if not after.get(c, false) and _holds(after, c) and not _holds(gone, c):
			held += 1
	return [plats, cut.size() - plats, held, lost]


func _holds(gone: Dictionary, c: int) -> bool:
	## With these platforms gone, would firing relay `c` from where the relays stand cut a node off?
	return _rests(gone, true, c).any(func(at): return not _loose(gone, at).is_empty())


func _launch_strands(gone: Dictionary) -> Array:
	## The nodes cut off with these platforms gone, as the relays stand now (or a running warning leaves them).
	var out := []
	for at in _rests(gone, true):
		for x in _loose(gone, at):
			if not x in out:
				out.append(x)
	return out


func _launch_one(gone: Dictionary, ids: Array, turn: int) -> int:
	## The one launch of a wave with no free platform: it cuts nothing off as the relays stand; the fewest relays held, then
	## the nearest to the corner whose turn it is, then the lowest id. -1: none.
	var best := -1
	var key := []
	var corner: int = last_stand_corners[(_ls_corner_k + turn) % last_stand_corners.size()] if not last_stand_corners.is_empty() else -1
	for id in ids:
		var c := _launch_cost(gone, id)
		var k := [c[0] + c[1], c[2], snappedf(_flat_dist(id, corner), 0.01) if corner >= 0 else 0.0, id]
		if int(k[0]) == 0 and (best < 0 or k < key):
			best = id
			key = k
	return best


func _launch_free(gone: Dictionary, id: int) -> bool:
	## A launch the ring waves may make: nothing is cut off and every relay that could fire still can (12-17).
	return _launch_cost(gone, id).slice(0, 3) == [0, 0, 0]


func _islands(gone: Dictionary) -> Array:
	## Surviving nodes cut off from the surviving map's main part (the one holding the most of the last
	## ring, then the most nodes), over fixed decks and plaza links only.
	## (The legacy ring collapse only: a quota match asks _launch_cost.)
	var comp := {}
	var groups := []
	for n in nodes:
		var id: int = n["id"]
		if gone.get(id, false) or comp.has(id):
			continue
		var g := [id]
		comp[id] = groups.size()
		var open := [id]
		while not open.is_empty():
			var cur: int = open.pop_front()
			for link in adj[cur]:
				var e: Dictionary = edges[link[1]]
				if (e["state"] != "" or e["retracts"]) and not _hub_edges().has(link[1]):   # JUNCTION: hubs
					continue                              # a relay deck may be switched away
				var nb: int = link[0]
				if gone.get(nb, false) or comp.has(nb):
					continue
				comp[nb] = groups.size()
				g.append(nb)
				open.append(nb)
		groups.append(g)
	if groups.size() <= 1:
		return []
	# 2026-10-28 PROPOSAL (🗺️ maps-exp worker, needs Daniele's / ⚡'s yes): an exact tie between two parts (the same
	# last-ring count and size - N-24 / N-04's outward rims split into two equal halves in the Very Last Stand) used to
	# keep the part found first, i.e. the one holding the lowest node id, which is seat A's side on every map (nodes are
	# written top-left first): seat A won 92 % / 78 % of AI matches. The tie now goes against the corner the cycle is
	# aiming at (the ring drops aim at the same corner), so over seeds it is a coin flip, like the first corner itself.
	var corner: int = last_stand_corners[_ls_corner_k % last_stand_corners.size()] if not last_stand_corners.is_empty() else -1
	var best := 0
	var best_score := -1
	var best_has_corner := false
	for gi in range(groups.size()):
		var keep_n := 0
		var has_corner := false
		for id in groups[gi]:
			if last_stand_keep.has(id):
				keep_n += 1
			if id == corner:
				has_corner = true
		var score: int = keep_n * 1000 + (groups[gi] as Array).size()
		if score > best_score or (score == best_score and best_has_corner and not has_corner):
			best_score = score
			best = gi
			best_has_corner = has_corner
	var out := []
	for gi in range(groups.size()):
		if gi != best:
			out.append_array(groups[gi])
	return out


func _warn_wave() -> void:
	last_stand_warn = {}
	last_stand_warn_node = -1
	if last_stand_next >= last_stand_waves.size():
		return
	var wave := []
	for id in last_stand_waves[last_stand_next]:
		if not collapsed.get(id, false):
			wave.append(id)
	last_stand_queue = _drop_sequence(wave)           # (QUOTA: a launch that would cut the map is left out - it waits)
	for id in wave:
		if not id in last_stand_queue:
			continue
		last_stand_warn[id] = true
		fx_events.append({"type": "collapse_warning", "node": id})
	last_stand_warn_node = last_stand_queue[0] if not last_stand_queue.is_empty() else -1
	last_stand_warn_t = Rules.LAST_STAND_WARNING
	events.append({"t": time, "type": "collapse_warning", "nodes": last_stand_queue.duplicate()})
	last_stand_next += 1


func _corner_cycle() -> Array:
	## 0.18.7, Daniele: "last stand always starts from the same node - change the logic to start randomly
	## from one of the starting corners then move to the opposite, then another then another and then
	## back to the first until all nodes that are supposed to fall are gone; this makes it a bit more
	## fair, otherwise the first player usually loses all his nodes all together with no reaction time".
	## The corners are the home platforms of the seats in this match (a home that was taken or fell
	## keeps its place as the corner). The first is drawn from the match's seeded rng; each next one is
	## the unvisited corner farthest from the last visited (ties: farthest from all visited, then seat
	## order), so 1v1 alternates the two homes and four corners go start, opposite, then the other two.
	var seats := homes.keys()
	seats.sort()
	var left := []
	for s in seats:
		left.append(homes[s])
	if left.is_empty():
		return []
	var cycle := [left[rng.randi_range(0, left.size() - 1)]]
	left.erase(cycle[0])
	while not left.is_empty():
		var best: int = left[0]
		var best_key := Vector2(-INF, -INF)
		for id in left:
			var sum := 0.0
			for v in cycle:
				sum += _flat_dist(id, v)
			var key := Vector2(_flat_dist(id, cycle[-1]), sum)
			if key.x > best_key.x + 0.01 or (absf(key.x - best_key.x) <= 0.01 and key.y > best_key.y + 0.01):
				best_key = key
				best = id
		cycle.append(best)
		left.erase(best)
	return cycle


func _flat_dist(a: int, b: int) -> float:
	var pa: Vector3 = nodes[a]["pos"]
	var pb: Vector3 = nodes[b]["pos"]
	return Vector2(pa.x, pa.z).distance_to(Vector2(pb.x, pb.z))


func _drop_sequence(wave: Array) -> Array:
	## The order a ring's platforms fall in, one at a time (0.18.4): each drop is a platform whose loss
	## leaves every other standing platform connected over fixed decks (the rule for falling bridges -
	## never an island), relays after the ring's other platforms. 0.18.7: each drop aims at the next
	## corner of the cycle (_corner_cycle, carried across rings) and takes the safe platform closest to
	## it, preferring one that is not on the previous drop's side (nearest the same corner) so no player
	## loses two platforms in a row while another side still has a safe one; with no safe platform it
	## takes the least unsafe closest and the cycle still moves on. Ties (and a match with no corners)
	## fall back to the far side of the last ring first.
	var gone := collapsed.duplicate()
	var left: Array = wave.duplicate()
	var depth := _keep_depth()
	var out := []
	var prev_side := -1
	while not left.is_empty():
		var corner: int = last_stand_corners[_ls_corner_k % last_stand_corners.size()] if not last_stand_corners.is_empty() else -1
		var best := -1
		var best_tier := 99
		var best_d := INF
		var best_depth := -1
		for id in left:
			var trial := gone.duplicate()
			trial[id] = true
			var tier := 2 if nodes[id]["relay"] != "" else 0
			if (not _launch_free(gone, id)) if Rules.quota else (not _islands(trial).is_empty()):
				tier += 4                                  # would strand another platform: only as a last resort
			if prev_side >= 0 and nearest_corner(id) == prev_side:
				tier += 1                                  # the same side twice in a row: only if no other side can go
			var d: float = _flat_dist(id, corner) if corner >= 0 else 0.0
			var dep: int = depth.get(id, 0)
			var better := tier < best_tier
			if tier == best_tier:
				if d < best_d - 0.01:
					better = true
				elif d <= best_d + 0.01:
					better = dep > best_depth or (dep == best_depth and id < best)
			if better:
				best_tier = tier
				best_d = d
				best_depth = dep
				best = id
		if Rules.quota and best_tier >= 4:
			best = _launch_one(gone, left, 0) if out.is_empty() else -1
			if best < 0:
				break                                      # QUOTA (0.30.7): no launch ever cuts the map - the rest waits (VLS)
		out.append(best)
		left.erase(best)
		gone[best] = true
		prev_side = nearest_corner(best)
		if not last_stand_corners.is_empty():
			_ls_corner_k = (_ls_corner_k + 1) % last_stand_corners.size()
	return out


func nearest_corner(id: int) -> int:
	## The Last Stand corner (a home in last_stand_corners) a platform lies nearest to, ties to the
	## earlier corner of the cycle; -1 with no corners.
	var best := -1
	var best_d := INF
	for c in last_stand_corners:
		var d := _flat_dist(id, c)
		if d < best_d - 0.01:
			best_d = d
			best = c
	return best


func _keep_depth() -> Dictionary:
	## Hops from the last ring (the one that never falls) over fixed decks: the Last Stand collapses
	## from the far side toward it.
	var dist := {}
	var open := []
	for id in last_stand_keep:
		dist[id] = 0
		open.append(id)
	while not open.is_empty():
		var cur: int = open.pop_front()
		for link in adj[cur]:
			var e: Dictionary = edges[link[1]]
			if e["state"] != "" or e["retracts"] or dist.has(link[0]):
				continue
			dist[link[0]] = dist[cur] + 1
			open.append(link[0])
	return dist


func drop_in(id: int) -> float:
	## Seconds until a warned platform drops (its place in the ring's queue), or -1.
	var k := last_stand_queue.find(id)
	if Rules.quota and very_last_stand_active:            # 12-17: what a launch would strand goes up with it
		k = mini(k, 0)
	return last_stand_warn_t + k * _queue_gap() if k >= 0 else -1.0


func _queue_gap() -> float:
	## Seconds between two drops of the warned queue: the ring's gap, or the Very Last Stand's interval once it
	## runs (its rare stranded-island batches drop one interval apart too; audit 2026-09-28).
	return very_last_stand_gap if very_last_stand_active else last_stand_gap


func _hard_end() -> float:
	## This match's end for the collapse timing: match_hard_end (a lesson moves it to INF - its collapses then
	## pace on the usual 7:00, as before).
	return match_hard_end if is_finite(match_hard_end) else Rules.MATCH_HARD_END


func _step_rings(dt: float) -> void:
	if not last_stand_queue.is_empty():
		last_stand_warn_t -= dt
		if last_stand_warn_t <= 0.0:
			var id: int = last_stand_queue.pop_front()
			last_stand_warn.erase(id)
			if not collapsed.get(id, false):
				_drop_node(id)
			if Rules.quota and very_last_stand_active:         # 12-17: a relay this launch leaves without a bridge goes with it
				while not last_stand_queue.is_empty() and not over:
					var with: int = last_stand_queue.pop_front()
					last_stand_warn.erase(with)
					if not collapsed.get(with, false):
						_drop_node(with)
			while not last_stand_queue.is_empty() and collapsed.get(last_stand_queue[0], false):
				last_stand_warn.erase(last_stand_queue.pop_front())   # taken by an earlier cut
			if last_stand_queue.is_empty():
				last_stand_warn = {}
				last_stand_warn_node = -1
				_next_wave_at = time + last_stand_gap + minf(last_stand_warn_t, 0.0)   # the next ring's warning, one gap after the last drop
			else:
				last_stand_warn_node = last_stand_queue[0]
				last_stand_warn_t += _queue_gap()             # (the step's overshoot carries: the countdowns stay exact)
	elif last_stand_next < last_stand_waves.size() and time >= _next_wave_at:
		_next_wave_at += last_stand_wave
		_warn_wave()


func is_warned(id: int) -> bool:
	return last_stand_warn.has(id) if v3 else last_stand_warn_node == id


func launch_waits(id: int) -> bool:
	## QUOTA (0.30.7, Daniele 2026-12-02 "A: a cutting launch waits"): a platform the ring launches passed over because its
	## launch would have cut the map - in no wave still to come, not warned, not the order's last ring - so it launches in the
	## Very Last Stand. Read only from fields every guest gets in the snapshot (waves, wave index, keep ring, warned set), so
	## the vat screen shows WAITS online too. False once the Very Last Stand runs (then everything launches in its turn).
	if not (Rules.quota and v3 and last_stand_active) or very_last_stand_active or over:
		return false
	if collapsed.get(id, false) or not launchable(nodes[id]) or last_stand_keep.has(id) or is_warned(id) or id in last_stand_queue:
		return false
	for w in range(last_stand_next, last_stand_waves.size()):
		if id in last_stand_waves[w]:
			return false
	return true


func is_final(id: int) -> bool:
	if very_last_stand_active:
		return false                                       # nothing is safe any more once it starts
	return last_stand_keep.has(id) if v3 else id == last_stand_final


# ---------------------------------------------------------- Very Last Stand (Daniele, 0.18.9)
# "Very Last Stand: at 6 every 10 sec a node with 2 or 1 connection falls randomly until only 1 node
# is left" - a stalemate breaker for whatever the ring Last Stand left standing (or, on a map with no
# Last Stand at all, the whole map): the surviving ring can otherwise hold to the 7:00 hard end.
# Follow-up: "whatever the number of nodes left, they drop one by one in the same time span until one
# is left at 7; the time between falls is due to the number of nodes" - the interval is derived, not
# fixed, so the last drop lands exactly at Rules.MATCH_HARD_END. It reuses the ring machinery's own
# fields (last_stand_warn / last_stand_queue / last_stand_warn_node / last_stand_warn_t) so the
# badges, the camera zoom, the fx and the net snapshot need no changes.
func _step_very_last_stand(dt: float) -> void:
	if over:                                          # (0.18.10: it runs with LAST STAND OFF too - Daniele,
		return                                        # 2026-09-27: "Very Last Stand anyway")
	if not very_last_stand_active:
		if time < Rules.VERY_LAST_STAND_TIME or not vls_enabled:
			return
		_start_very_last_stand()
		return
	if last_stand_warn_node >= 0 or _vls_surviving().size() <= (0 if Rules.quota else 1):
		return
	_vls_queue_next()


func _start_very_last_stand() -> void:
	very_last_stand_active = true
	last_stand_active = true             # a tutorial never ran the ring collapse: this is its Last Stand
	events.append({"t": time, "type": "very_last_stand"})
	fx_events.append({"type": "very_last_stand"})
	_vls_queue_next()


# ---------------------------------------------------------- PROTO DEBUG (Rules.proto_debug; the HUD's Debug panel)
func debug_refill(seat: String) -> int:
	## Every skill of `seat` ready now (actives, map skill, ultimate) and its own relays off cooldown. Returns the
	## relays refilled. Nothing without Rules.proto_debug.
	if not Rules.proto_debug or over:
		return 0
	var cds: Dictionary = skill_cd.get(seat, {})
	for k in cds.keys():
		cds[k] = 0.0
	ult_charge[seat] = 1.0
	ult_since[seat] = maxf(float(ult_since.get(seat, 0.0)), Rules.ULT_MIN_TIME)
	var count := 0
	for n in nodes:
		if n["relay"] != "" and n["owner"] == seat and n["relay_cd"] > 0.0:
			n["relay_cd"] = 0.0
			count += 1
	return count


func debug_add_units(id: int, seat: String, shown_units: int = Rules.DEBUG_ADD_UNITS) -> bool:
	## +shown_units (on-screen units) on `seat`'s own node `id`, over the cap if need be. Nothing without Rules.proto_debug.
	if not Rules.proto_debug or over or id < 0 or id >= nodes.size() or nodes[id]["owner"] != seat:
		return false
	nodes[id]["units"] += float(shown_units) * Rules.SCALE
	return true


# ---------------------------------------------------------- TUTORIAL (L7): start the collapses on cue
func start_last_stand_now() -> void:
	## The Last Stand at once - the real reveal (fx "last_stand": the banner), rings, warnings and drops -
	## instead of at Rules.LAST_STAND_TIME. A map without Last Stand methods reveals nothing, as at 3:00.
	if last_stand_active or over:
		return
	_start_last_stand()


func start_very_last_stand_now(gap := -1.0) -> void:
	## The Very Last Stand at once; `gap` > 0 fixes the seconds between drops (else the usual derived gap).
	if very_last_stand_active or over:
		return
	vls_enabled = true
	vls_gap_override = gap
	_start_very_last_stand()


func _vls_surviving() -> Array:
	## The platforms the Very Last Stand still has to drop (a launcher too since the turret: Daniele 2026-11-06).
	var out := []
	for n in nodes:
		if not collapsed.get(n["id"], false) and not (Rules.quota and n["node_kind"] == "relay"):   # QUOTA: relays stay
			out.append(n["id"])
	return out


func _vls_open_links(id: int, gone: Dictionary) -> int:
	## Decks to other surviving platforms - a relay deck counts only while it is actually open (Daniele,
	## 2026-09-28: the Very Last Stand counts open relay decks as open links).
	var c := 0
	for link in adj[id]:
		var e: Dictionary = edges[link[1]]
		if gone.get(link[0], false):
			continue
		if (e["state"] != "" or e["retracts"]) and not _edge_open(link[1]):
			continue
		c += 1
	return c


func _vls_pick(gone: Dictionary) -> int:
	## The next platform to fall: a random pick (seeded) among surviving platforms with 1 or 2 open
	## connections whose drop leaves everyone else still connected; if every such platform would
	## strand something, the least-stranding one (the island rule from _drop_sequence).
	var survivors := []
	for n in nodes:
		if not gone.get(n["id"], false) and not (Rules.quota and n["node_kind"] == "relay"):   # QUOTA: relays stay
			survivors.append(n["id"])
	var candidates := []
	for id in survivors:
		if _vls_open_links(id, gone) <= 2:
			candidates.append(id)
	candidates.sort()
	if Rules.quota:
		return _vls_pick_quota(gone, survivors, candidates)
	var safe := []
	for id in candidates:
		var trial := gone.duplicate()
		trial[id] = true
		if _islands(trial).is_empty():
			safe.append(id)
	if not safe.is_empty():
		return safe[rng.randi_range(0, safe.size() - 1)]
	var pool: Array = candidates if not candidates.is_empty() else survivors   # no 1-2-conn
	pool.sort()                                                                            # platform at
	var best_stranded := 999999                                                            # all: fall back
	var ties := []                                                                         # to any survivor
	for id in pool:
		var trial := gone.duplicate()
		trial[id] = true
		var stranded: int = _islands(trial).size()
		if stranded < best_stranded:
			best_stranded = stranded
			ties = [id]
		elif stranded == best_stranded:
			ties.append(id)
	return ties[rng.randi_range(0, ties.size() - 1)]


func _vls_pick_quota(gone: Dictionary, survivors: Array, candidates: Array) -> int:
	## QUOTA: the Very Last Stand's pick, free launches first (_launch_free: nothing cut off, no relay held by it) and
	## the map's order as far as it can go. In turn: a free platform with 1-2 open connections (the 0.18.9 rule) that is not in
	## the order's last ring (the platforms the ring waves held back go before the homes); a free one off the last ring with any
	## number of connections; a free one of the last ring (1-2 connections first). With none free (12-17): the cheapest - one
	## that leaves the map whole as the relays stand (they are held there from now on), else one that takes only a relay along.
	var cost := {}
	for id in survivors:
		cost[id] = _launch_cost(gone, id)
	var any_free: Array = survivors.filter(func(id): return cost[id].slice(0, 3) == [0, 0, 0])
	any_free.sort()
	var free: Array = any_free.filter(func(id): return id in candidates)
	for pool in [free, any_free]:
		var early: Array = pool.filter(func(id): return not last_stand_keep.has(id))
		if not early.is_empty():
			return early[rng.randi_range(0, early.size() - 1)]
	for pool in [free, any_free]:
		if not (pool as Array).is_empty():
			return pool[rng.randi_range(0, pool.size() - 1)]
	var least: Array = cost[survivors[0]]
	for id in survivors:
		if cost[id] < least:
			least = cost[id]
	var ties: Array = survivors.filter(func(id): return cost[id] == least)
	ties.sort()
	return ties[rng.randi_range(0, ties.size() - 1)]


func _vls_queue_next() -> void:
	var survivors := _vls_surviving()
	if survivors.size() <= (0 if Rules.quota else 1):   # QUOTA: the last platform launches too (and scores)
		last_stand_warn_node = -1
		last_stand_warn_t = 0.0
		last_stand_warn = {}
		last_stand_queue = []
		return
	very_last_stand_gap = vls_gap_override if vls_gap_override > 0.0 else maxf(0.0, (_hard_end() - time) / float(survivors.size() - 1))
	if Rules.quota and vls_gap_override <= 0.0:          # QUOTA: every survivor launches, the last one QUOTA_END_SPARE before the end
		very_last_stand_gap = maxf(0.0, (_hard_end() - Rules.QUOTA_END_SPARE - time) / float(survivors.size()))
	var gone := collapsed.duplicate()
	var id := _vls_pick(gone)
	var batch := [id]
	gone[id] = true
	for extra in (_launch_strands(gone) if Rules.quota and survivors.size() > 1 else [] if Rules.quota else _islands(gone)):   # this pick
			# would strand others too (the rare fallback case). QUOTA: a relay left without a bridge; they go up in the same moment
		if not extra in batch:
			batch.append(extra)
			gone[extra] = true
	last_stand_warn = {}
	for bid in batch:
		last_stand_warn[bid] = true
	last_stand_queue = batch
	last_stand_warn_node = batch[0]
	last_stand_warn_t = very_last_stand_gap
	if batch.size() > 1 and not last_stand_corners.is_empty():   # 2026-10-28 PROPOSAL: a stranding drop moves the corner on
		_ls_corner_k = (_ls_corner_k + 1) % last_stand_corners.size()
	for bid in batch:
		fx_events.append({"type": "collapse_warning", "node": bid})
	events.append({"t": time, "type": "collapse_warning", "nodes": batch.duplicate(), "very_last_stand": true})


func _start_last_stand_legacy() -> void:
	## The hidden method is revealed with the whole order. inward: rim first, the centre final
	## survives; outward: centre first, the map's outward final survives; chaos: a seeded random
	## order (home nodes never before the end), the inward final survives.
	last_stand_active = true
	var methods: Array = _map_last_stand.get("methods", ["inward"])
	if methods.is_empty():
		methods = ["inward"]
	var outward_final = _map_last_stand.get("outwardFinal")
	if outward_final == null:
		methods = methods.filter(func(m): return m != "outward")
	last_stand_method = methods[rng.randi_range(0, methods.size() - 1)]
	var inward_final: int = int(_map_last_stand.get("inwardFinal", 0)) if _map_last_stand.get("inwardFinal") != null else 0
	last_stand_final = int(outward_final) if last_stand_method == "outward" else inward_final
	var centre := Vector3.ZERO
	for n in nodes:
		if n["center"]:
			centre = n["pos"]
	var order := _collapse_order(last_stand_method, centre)
	if order.is_empty() and last_stand_method == "chaos":
		# chaos would have to cut the map into islands or drop a home early (e.g. a line map like
		# Two Piers) - Daniele: "chaos cannot activate on maps like Two Piers; we can't leave
		# isolated nodes". Fall back to inward.
		last_stand_method = "inward"
		last_stand_final = inward_final
		order = _collapse_order("inward", centre)
	last_stand_order = order
	if Rules.quota:                                      # 3.0: the quota names the Last Stand, never a method
		last_stand_method = "quota"
	last_stand_next = 0
	last_stand_wave = clampf((_hard_end() - Rules.LAST_STAND_WAVE_SPARE - Rules.LAST_STAND_TIME) / maxf(order.size(), 1.0),
			Rules.LAST_STAND_WAVE_MIN, Rules.LAST_STAND_WAVE_MAX)
	events.append({"t": time, "type": "last_stand", "method": last_stand_method, "order": order.duplicate(), "final": last_stand_final})
	fx_events.append({"type": "last_stand", "method": last_stand_method})
	_next_wave_at = time + last_stand_wave
	if not order.is_empty():                              # the first warning starts with the reveal
		last_stand_warn_node = order[0]
		last_stand_next = 1
		last_stand_warn_t = Rules.LAST_STAND_WARNING
		events.append({"t": time, "type": "collapse_warning", "node": last_stand_warn_node})
		fx_events.append({"type": "collapse_warning", "node": last_stand_warn_node})


func _collapse_order(method: String, centre: Vector3) -> Array:
	## Builds the drop order for a method so that NO drop ever cuts the remaining map into islands
	## (every surviving node keeps a physical path to the final). Preference per method: inward =
	## farthest from the centre first, outward = nearest first, chaos = seeded random with home
	## nodes never before the end. Returns [] if the method cannot be honoured on this map.
	var remaining := []
	for n in nodes:
		if n["id"] != last_stand_final and not collapsed.get(n["id"], false):
			remaining.append(n["id"])
	var pref := remaining.duplicate()
	match method:
		"outward":
			pref = _ring_order(pref, centre, false)
		"chaos":
			for i in range(pref.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = pref[i]
				pref[i] = pref[j]
				pref[j] = tmp
		_:
			pref = _ring_order(pref, centre, true)
	var order := []
	var gone := collapsed.duplicate()
	while not remaining.is_empty():
		var pick := -1
		for pass_homes in [false, true]:
			if method != "chaos" and not pass_homes:
				continue                                  # only chaos keeps homes for the end
			for id in pref:
				if not (id in remaining):
					continue
				if not pass_homes and id in homes.values():
					continue
				gone[id] = true
				var ok := _connected_to(last_stand_final, gone)
				gone.erase(id)
				if ok:
					pick = id
					break
			if pick >= 0:
				break
		if pick < 0:
			return []
		order.append(pick)
		remaining.erase(pick)
		gone[pick] = true
	if method == "chaos":
		# "home nodes never before the end" can't hold literally on maps whose homes are leaves;
		# homes are kept as late as connectivity allows, and chaos is only offered where no home
		# has to fall in the first half of the order (otherwise it is just inward with noise)
		for k in range(order.size() / 2):
			if order[k] in homes.values():
				return []
	return order


func _connected_to(root: int, gone: Dictionary) -> bool:
	## Every node not in `gone` can still reach `root` over physical decks (relay states ignored).
	var seen := {root: true}
	var open := [root]
	while not open.is_empty():
		var cur: int = open.pop_front()
		for link in adj[cur]:
			var nb: int = link[0]
			if seen.has(nb) or gone.get(nb, false):
				continue
			seen[nb] = true
			open.append(nb)
	for n in nodes:
		if not gone.get(n["id"], false) and not seen.has(n["id"]):
			return false
	return true


func drop_order_of(node_id: int) -> int:
	## 1-based position in the revealed drop order, 0 if not in it (final, or not revealed yet).
	## maps 3.0: the wave the node falls in.
	if not last_stand_active:
		return 0
	if v3:
		for w in range(last_stand_waves.size()):
			if node_id in last_stand_waves[w]:
				return w + 1
		return 0
	var i := last_stand_order.find(node_id)
	return i + 1 if i >= 0 else 0


func _drop_node(id: int) -> void:
	## Everything on a falling node dies (GAME-RULES sec10): garrison, every horde portion on the
	## platform. The attachment goes with it. THE WAVE (0.22.3, Daniele): its decks do not go at once - each
	## breaks outward from this end segment by segment (_begin_break / _step_breaks); bodies on a deck fall
	## with their segment (_check_missing_decks), so a line walking away can still reach the far pier.
	var n: Dictionary = nodes[id]
	var launch: bool = Rules.quota and launchable(n)    # QUOTA: the platform launches; its owner scores its tier at liftoff
	if launch:
		var side = side_of(str(n["owner"]))
		quota_last_side = side
		if str(n["owner"]) != "":
			quota[side] = int(quota.get(side, 0)) + launch_points(n)
		events.append({"t": time, "type": "launch", "node": id, "seat": str(n["owner"]), "points": launch_points(n),
				"quota": int(quota.get(side, 0)) if str(n["owner"]) != "" else 0})
	for k in n.get("load", {}):              # LAUNCHER TURRET: what it was loading falls with it (no salvo)
		if not bool(n["load"][k].get("decoy", false)):
			fall_losses[k] = fall_losses.get(k, 0.0) + float(n["load"][k]["units"])
	n["load"] = {}
	if n["relay_phase"] == "moving":
		_relay_apply(n)                     # finish the tick: the view restores the decks
	collapsed[id] = true
	var old: String = n["owner"]
	if not n["streaming"].is_empty():
		_end_streaming(n, "collapsed")
	if old != "" and n["units"] > 0.0:
		fall_losses[old] = fall_losses.get(old, 0.0) + n["units"]
	n["owner"] = ""
	n["units"] = 0.0
	n["transit"] = {}
	n["gat_until"] = 0.0
	n["structure"] = ""                                 # the structure goes with it
	n["shot"] = {}
	_sync_legacy(n)
	n["build_kind"] = ""
	n["build_target"] = {}
	n["relay_phase"] = ""
	n["relay_home"] = -1
	n["moving_edges"] = []
	for h in hordes.duplicate():
		if not (h in hordes):
			continue
		var lo := INF
		var hi := -INF
		for ns in h["node_spans"]:                    # (the decks stay for now: THE WAVE takes them)
			if ns["node"] == id:
				lo = minf(lo, ns["s0"])
				hi = maxf(hi, ns["s1"])
		var sps: Array = h["spans"]                   # empty after a recall that never left the plaza
		if h["target"] == id:
			lo = minf(lo, sps[-1]["s1"] if not sps.is_empty() else 0.0)
			hi = maxf(hi, h["L"])
		if h["route"][0] == id:
			lo = 0.0
			hi = maxf(hi, sps[0]["s0"] if not sps.is_empty() else h["L"])
		if lo <= hi:
			_cut_range(h, lo, hi)
	events.append({"t": time, "type": "collapse", "node": id, "from": old})
	fx_events.append({"type": "collapse", "node": id, "from": old, "launch": Rules.quota,   # (12-17: a relay going along flies too) the view pours the old owner's goo
			"quota": int(quota.get(side_of(old), 0)) if launch and old != "" else 0})   # (QUOTA: flies it to orbit)
	for link in adj[id]:                                # its decks break outward from here, segment by segment
		_begin_break(link[1], id)
	for m in monsters:                                  # a monster on the platform or its decks falls
		if m["state"] == "walking" and _monster_touches(m, id):
			_monster_fall(m)
	if launch and not over:                             # QUOTA: the score first - a side whose own launch is its last
		_check_quota_end()                              # platform still banks the points (the last launch decides)
	if not over:                                        # KNOCKOUT (12-11): the launches too - a seat left with nothing is out
		_check_eliminations()                           # LINES KEEP YOU ALIVE (0.18.10): no more line kill


func _alive_seats() -> Dictionary:
	## Seats with anything left on the board: a node, a line (not a decoy) or a
	## monster out (Daniele, 2026-09-27: "Lines keep you alive" - collapse included).
	var alive := {}
	for n in nodes:
		if n["owner"] != "":
			alive[n["owner"]] = true
	for h in hordes:
		if not h.get("decoy", false):                 # a seat is never kept alive by a Ghost Line
			alive[h["owner"]] = true
	for m in monsters:
		if m["state"] == "walking":
			alive[m["seat"]] = true
	for f in flights:                                 # RELAYS 3.0: a launcher's throw in the air is a line too
		if not f.get("void", false):                  # (round 3: not a misfire's throw - it is lost)
			alive[f["seat"]] = true
	return alive


func _check_eliminations(alive := {}) -> void:
	## A seat is out only when it has no nodes and no lines left (and no monster). `alive`:
	## this step's _alive_seats() when the caller already has it.
	if alive.is_empty():
		alive = _alive_seats()
	var left: Array = factions.keys().filter(func(x): return not eliminated.has(x))
	if Rules.quota and last_stand_active and left.all(func(x): return not alive.has(x)):
		return                                        # every seat gone at once in the launches: the quota decides (_check_end)
	for seat in factions.keys():
		if not eliminated.has(seat) and not alive.has(seat):
			eliminated[seat] = true
			events.append({"t": time, "type": "eliminated", "seat": seat})
			fx_events.append({"type": "eliminated", "seat": seat})   # the HUD: YOU'RE OUT / a seat greys out


func is_out(seat: String) -> bool:
	## 0.19.2: this seat is out of the match (no nodes, no lines, no monster left) - the HUD
	## offers SPECTATE / MAIN MENU. Guests read it from the host's snapshots ("eliminated"), so it works online.
	return eliminated.has(seat)


func _force_end() -> void:
	## 7:00 (Daniele, 2026-09-27: "simply should follow the very last stand rule, team who owns last vat
	## wins"): the seat owning the last platform the Very Last Stand left wins, its owner named the winner. A
	## still-neutral last platform is a DRAW with a call-out line (draw_line, Rules.DRAW_LINES, picked by the
	## match seed). If several platforms somehow remain (the VLS could not finish), the strongest seat wins.
	if Rules.quota:
		_quota_end(true)
		return
	over = true
	end_reason = "time"
	var left := _vls_surviving()
	if left.size() == 1:
		winner = nodes[left[0]]["owner"]
		if winner == "":
			draw_line = str(Rules.DRAW_LINES[absi(match_seed) % Rules.DRAW_LINES.size()])
			events.append({"t": time, "type": "draw", "line": draw_line})
			fx_events.append({"type": "draw", "line": draw_line})
		events.append({"t": time, "type": "end", "winner": winner, "forced": true, "draw": winner == ""})
		finished.emit(winner)
		return
	var best := ""
	var best_v := -1.0
	for s in factions.keys():
		var v := seat_strength(s)
		if v > best_v:
			best_v = v
			best = s
	winner = best
	events.append({"t": time, "type": "end", "winner": winner, "forced": true})
	finished.emit(winner)


func _check_end() -> void:
	## END RULES (Daniele 2026-12-11). KNOCKOUT: a seat with nothing left on the board (_alive_seats: no node, no line, no
	## throw, no monster) is out at once and the last seat standing wins - the quota Last Stand included ("a game
	## disappearing is a hard loss"; before 0.31.6 the launches kept every seat in until the last launch). If every seat
	## goes in the same step, the quota decides (Last Stand) or it is a draw. TOWERS ONLY: _check_towers_only.
	var alive := _alive_seats()                       # (once per step: audit B3)
	if time > 1.0:
		_check_eliminations(alive)
	for s in eliminated:
		alive.erase(s)
	var sides := {}
	for s in alive:
		sides[s] = s
	if sides.size() <= 1 and time > 1.0:
		if sides.is_empty() and Rules.quota and last_stand_active:
			_quota_end(false)                         # nobody left: the points banked decide
			return
		_end_now(sides.values()[0] if sides.size() == 1 else "", "knockout")
		return
	_check_towers_only()


func towers_only(seat: String) -> bool:
	## TOWERS ONLY (Daniele 2026-12-11: "if a player is still alive but only holds a laser tower that player cannot win"): the
	## seat holds at least one node, every node it holds is a finished tower (Rules.TOWER_STRUCTURES: Googatling / Laser
	## tower, nothing building on it), and it has no line, throw or monster out. Conservative reading (OPEN-QUESTIONS
	## 12-11): a vat, a relay, a special, a Juicer or a build in progress keeps the seat in the game.
	var held := 0
	for n in nodes:
		if n["owner"] != seat:
			continue
		held += 1
		if not str(n["structure"]) in Rules.TOWER_STRUCTURES or str(n.get("build_kind", "")) != "" \
				or str(n["node_kind"]) in ["relay", "special"]:
			return false
	if held == 0:
		return false
	for h in hordes:
		if h["owner"] == seat and not h.get("decoy", false):
			return false
	for f in flights:
		if f["seat"] == seat and not f.get("void", false):
			return false
	for m in monsters:
		if m["seat"] == seat and m["state"] == "walking":
			return false
	return true


func _check_towers_only() -> void:
	## TOWERS ONLY: in a 1v1 (two seats in the match), a seat left with towers only loses once the rival's quota reaches
	## Rules.TOWERS_ONLY_QUOTA.
	var left: Array = factions.keys().filter(func(x): return not eliminated.has(x))
	if over or left.size() != 2:
		return
	for i in 2:
		var me: String = left[i]
		var rival: String = left[1 - i]
		if towers_only(me) and quota_of(rival) >= Rules.TOWERS_ONLY_QUOTA and not towers_only(rival):
			_end_now(rival, "towers_only")
			return


func end_reason_line() -> String:
	## END RULES (Daniele 2026-12-11): the end screen's reason line (Hud._build_end), from Sim.end_reason (a guest gets it in the snapshot).
	## "" = no line (a time-out outside the quota, or a match not over).
	match str(end_reason):
		"knockout":
			return "KNOCKOUT  ·  NOTHING LEFT ON THE BOARD"
		"towers_only":
			return "ONLY TOWERS LEFT  ·  NO VAT, NO UNITS"
		"quota", "time":
			if Rules.quota and last_stand_active:
				return {"unreachable": "QUOTA LEAD NOBODY COULD CATCH", "final": "QUOTA AFTER THE LAST LAUNCH"}.get(quota_reason, "QUOTA")
	return ""


func _end_now(win: String, reason: String) -> void:
	## Ends the match for `win` ("" = draw) with the end screen's reason (end_reason).
	over = true
	winner = win
	end_reason = reason
	events.append({"t": time, "type": "end", "winner": winner, "reason": reason})
	finished.emit(winner)


# ---------------------------------------------------------- LAST STAND = QUOTA (Rules.quota; demo bd016a0d, lab tier points)
func side_of(seat: String):
	## The side a seat scores for: itself ("" = neutral).
	return seat


func quota_of(seat: String) -> int:
	## The quota of the seat's side.
	return int(quota.get(side_of(seat), 0)) if seat != "" else 0


static func launchable(n: Dictionary) -> bool:
	## QUOTA: does this node launch? Not a junction (no owner, never scores) and not a relay (Daniele 2026-11-23: "relays
	## shouldn t launch (as some pas break if they do)"): a relay never launches on its own; it only goes along, for no points,
	## with the platform that held its last bridge (12-17).
	return not str(n["node_kind"]) in ["junction", "relay"]


static func launch_points(n: Dictionary) -> int:
	## QUOTA BY TIER (Daniele 2026-11-23: "launch i agree should be 1 point per tier"): T1 1 ... T4 4; a node holding a tower /
	## forge scores its node tier.
	return clampi(int(n["tier"]), 1, 4)


func quota_left() -> int:
	## Platforms still to launch.
	var k := 0
	for n in nodes:
		if launchable(n) and not collapsed.get(n["id"], false):
			k += 1
	return k


func quota_points_left() -> int:
	## The points still on the board: every platform still to launch, at its tier (what a trailing side could still gain).
	var k := 0
	for n in nodes:
		if launchable(n) and not collapsed.get(n["id"], false):
			k += launch_points(n)
	return k


func quota_readout() -> String:
	## The HUD's score line (Hud._quota_sync): "QUOTA  A 5 · B 3  ·  4 LAUNCHES LEFT (9 PTS)" - both sides' points, the
	## launches and the points still on the board.
	return "QUOTA  A %d · B %d  ·  %d LAUNCHES LEFT (%d PTS)" % [quota_of("A"), quota_of("B"), quota_left(), quota_points_left()]


func quota_standing() -> Dictionary:
	## {"sides": [side, ...] still in the match, best first; "lead": leader minus the best other side; "left": platforms to
	## launch; "points": the points still on the board}.
	var sides := {}
	for s in factions.keys():
		if not eliminated.has(s):
			sides[side_of(s)] = true
	var order: Array = sides.keys()
	order.sort_custom(func(a, b): return int(quota.get(a, 0)) > int(quota.get(b, 0)))
	var lead := 0
	if order.size() >= 2:
		lead = int(quota.get(order[0], 0)) - int(quota.get(order[1], 0))
	return {"sides": order, "lead": lead, "left": quota_left(), "points": quota_points_left()}


func _check_quota_end() -> void:
	## A lead nobody can catch ends it; so does the last launch.
	var st := quota_standing()
	if (st["sides"] as Array).size() < 2:
		return                                        # one side left: elimination (_check_end) decides
	if int(st["lead"]) > int(st["points"]) or int(st["left"]) == 0:
		_quota_end(false)


func _quota_end(forced: bool) -> void:
	## The quota decides: the most wins; a tie goes to the side that held the last platform to launch, if it is one of
	## the tied sides; otherwise (a neutral last platform) a DRAW with a call-out line.
	var st := quota_standing()
	var order: Array = st["sides"]
	over = true
	end_reason = "quota"
	quota_reason = "unreachable" if int(st["left"]) > 0 else "final"
	var best = order[0] if not order.is_empty() else ""
	if int(st["lead"]) <= 0 and order.size() >= 2:
		var top := int(quota.get(order[0], 0))
		var tied := order.filter(func(x): return int(quota.get(x, 0)) == top)
		best = quota_last_side if (str(quota_last_side) != "" and quota_last_side in tied) else ""
	winner = _side_seat(best) if str(best) != "" else ""
	if winner == "":
		draw_line = str(Rules.DRAW_LINES[absi(match_seed) % Rules.DRAW_LINES.size()])
		events.append({"t": time, "type": "draw", "line": draw_line})
		fx_events.append({"type": "draw", "line": draw_line})
	events.append({"t": time, "type": "end", "winner": winner, "forced": forced, "draw": winner == "", "quota": quota.duplicate(),
			"reason": quota_reason})
	finished.emit(winner)


func _side_seat(side) -> String:
	## The seat named the winner for a side (the side is the seat).
	var best := ""
	for s in factions.keys():
		if str(side_of(s)) != str(side):
			continue
		if best == "" or (eliminated.has(best) and not eliminated.has(s)) \
				or (eliminated.has(best) == eliminated.has(s) and seat_strength(s) > seat_strength(best)):
			best = s
	return best


func seat_strength(seat: String) -> float:
	var total := 0.0
	for n in nodes:
		if n["owner"] == seat:
			total += n["units"]
	for h in hordes:
		if h["owner"] == seat and not h.get("decoy", false):
			total += h["units"]
	return total


func allied(a: String, b: String) -> bool:
	## Same seat (BRAWL is 1v1: no teams). Neutral ("") is nobody's ally.
	return a != "" and a == b


func _ring_order(ids: Array, centre: Vector3, far_first: bool) -> Array:
	## Inward / outward order by distance from the centre, but nodes on the same ring (within 4 m -
	## symmetric maps have many) come in a seeded random order, so the first node to fall differs
	## from match to match (Daniele, Alpha 14 playtest: "it's always the same node falling first").
	var rings := {}
	for id in ids:
		var key := int(round(nodes[id]["pos"].distance_to(centre) / 4.0))
		if not rings.has(key):
			rings[key] = []
		rings[key].append(id)
	var keys := rings.keys()
	keys.sort()
	if far_first:
		keys.reverse()
	var out := []
	for k in keys:
		var ring: Array = rings[k]
		for i in range(ring.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = ring[i]
			ring[i] = ring[j]
			ring[j] = tmp
		out.append_array(ring)
	return out


# ================================================================== STRUCTURES 2.1 (0.18.10)
# Daniele, 2026-09-27 (GAME-BIBLE sec17, OPEN-QUESTIONS "Structures 2.1 numbers"; numbers in Rules).
# PUBLIC API (HUD, main, Net, AI and tests use these; keep the names)
#   can_build(node_id, seat, kind) -> String   "" = ok, else the refusal line. kinds: "vat" (a machinegoon back
#                                         to its vat), "machinegoon", "laser", "forge", "monster_hub"
#   build(node_id, seat, kind) -> bool    starts it (paid now, Rules.BUILD_SECONDS)
#   can_upgrade(node_id, seat) -> String / upgrade(node_id, seat) -> bool / upgrade_cost(n) -> int
#                                         vat T1 -> T3 (never T3 -> T4), machinegoon T1 -> T3
#   build_cost(n, kind) -> int            units a build of `kind` costs here
#   structure_order(seat, action, node_id, args) -> [accepted, line]   "upgrade" | "build" {"kind"} |
#                                         "launch_monster" {"to"} (+ "build_cannon", "build_forge", "restore")
#   launch_monster(hub_id, seat, target_id) -> String   "" = launched, else the refusal line
#   monster_reach(hub_id) -> Array        node ids a monster from this hub may be sent to (<= MONSTER_REACH bridges)
#   node_cap(n) / has_hub(seat) / forge_defence(seat) / skill_div(n)
#   has_vat(n) (static): a producing vat stands here
#   pre-2.1 wrappers kept for old callers: upgrade_vat, build_attachment ("cannon" -> laser), restore_vat,
#   upgrade_structure
# NODE STATE (all in snapshots)
#   "node_kind": "common" | "relay" | "special" (fixed at setup; special = strategic / final / map-placed T4)
#   "structure": "vat" | "machinegoon" | "laser" | "forge" | "monster_hub" | "" (a relay without a build, or collapsed)
#   "tier": the vat's or machinegoon's tier; "buildable": Rules.NODE_BUILDS[node_kind]
#   "shot": {"t", "target_horde", "kills" (sim units this step), "pos"} the laser / machinegoon's latest fire
#   "monster_ready_t": match time from which the hub may launch; "hub_monster": its monster's id out (-1 none)
#   "build_kind": "" | "vat" (upgrade) | "vat_restore" (machinegoon -> vat) | "machinegoon" | "laser" | "forge" |
#       "monster_hub"; "build_target": {"kind", "tier"}; laser fire state in "cannon_cd" / "cannon_burst" /
#       "cannon_target" (the old cannon's code path); LEGACY mirrors "attachment" / "cannon_tier" (_sync_legacy)
#   monsters: [{"id", "seat", "faction", "hub", "target", "route" (node ids), "path" (edge indices), "pos" (Vector3),
#       "dir" (Vector3), "edge" (edge index under it, -1 on a platform), "s", "L", "t" (s in the current state),
#       "state": "walking" | "falling" | "done"}, plus its path arrays ("pts", "cum", "fast", "spans", "node_spans")
#       so Sim.sample(m, s) works]. A "done" monster stays listed Rules.MONSTER_GONE s for the views, then goes.
#   draw_line: the 7:00 DRAW call-out ("" unless the last platform was neutral)
# EVENTS (sim.fx_events for the views, the same in sim.events with "t")
#   {"type": "monster_launch", "id", "seat", "hub", "target", "path"}
#   {"type": "monster_kick", "id", "seat", "seat_hit", "units" (sim units), "shown", "pos"} (+ a "fall" fx per line):
#       bodies on its decks and bodies of lines in transit over the platforms it crosses (never a garrison there)
#   {"type": "monster_take", "id", "seat", "node", "friendly": bool} (friendly: the node lost a tier)
#   {"type": "monster_fall", "id", "seat", "pos"}
#   {"type": "forge_lost", "seat"}   {"type": "draw", "line"}


func monster_speed() -> float:
	return Rules.move_speed() * Rules.MONSTER_SPEED


func _bridges(route: Array) -> int:
	## Bridges along a route (plaza links between sockets don't count). JUNCTION: a road through junctions and curves
	## is one bridge (only a deck that lands on a platform counts).
	var k := 0
	for i in range(route.size() - 1):
		if not edges[_edge_index(route[i], route[i + 1])]["plaza"] and nodes[route[i + 1]]["node_kind"] != "junction":
			k += 1
	return k


func monster_reach(hub_id: int) -> Array:
	## Every node a monster from this hub can be sent to now: up to Rules.MONSTER_REACH bridges along the
	## fastest route (the route it would walk).
	var out := []
	if not _node_open(hub_id):
		return out
	for n in nodes:
		var id: int = n["id"]
		if id == hub_id or collapsed.get(id, false) or n["node_kind"] == "junction":   # JUNCTION: never a monster's target
			continue
		var r := find_route(hub_id, id)
		if r.size() >= 2 and _bridges(r) <= Rules.MONSTER_REACH:
			out.append(id)
	return out


func _monster_of(id: int) -> Dictionary:
	for m in monsters:
		if m["id"] == id:
			return m
	return {}


func launch_monster(hub_id: int, seat: String, target_id: int) -> String:
	## Launch a monster from a completed hub `seat` owns toward `target_id` (see the STRUCTURES 2.1 block):
	## costs Rules.MONSTER_COST of the hub's garrison and restarts its Rules.MONSTER_COOLDOWN; one monster per
	## hub at a time. "" = launched, else the refusal line.
	if not _node_open(hub_id):
		return "That node is gone"
	var n: Dictionary = nodes[hub_id]
	if n["owner"] != seat:
		return "Not your node"
	if n["structure"] != "monster_hub":
		return "No Monster hub here"
	if not _monster_of(int(n["hub_monster"])).is_empty() and _monster_of(int(n["hub_monster"]))["state"] == "walking":
		return "Its monster is still out"
	if time < float(n["monster_ready_t"]):
		return "Monster ready in %d s" % int(ceil(float(n["monster_ready_t"]) - time))
	if n["units"] < Rules.MONSTER_COST:
		return "A monster needs %d units (%d here)" % [Rules.shown(Rules.MONSTER_COST), Rules.shown(n["units"])]
	if target_id == hub_id or not _node_open(target_id):
		return "Pick a node in reach"
	var route := find_route(hub_id, target_id)
	if route.size() < 2:
		return "No route there"
	if _bridges(route) > Rules.MONSTER_REACH:
		return "Out of reach - up to %d decks" % Rules.MONSTER_REACH
	n["units"] -= Rules.MONSTER_COST
	n["monster_ready_t"] = time + Rules.MONSTER_COOLDOWN
	var path := build_path(route)
	var edge_list := []
	for sp in path["spans"]:
		edge_list.append(sp["edge"])
	var m := {"id": _next_monster, "seat": seat, "faction": factions.get(seat, "null"), "hub": hub_id,
			"target": target_id, "route": route, "path": edge_list, "s": 0.0, "L": float(path["cum"][-1]),
			"pts": path["pts"], "cum": path["cum"], "fast": path["fast"], "spans": path["spans"],
			"node_spans": path["node_spans"], "t": 0.0, "state": "walking", "edge": -1,
			"pos": path["pts"][0], "dir": Vector3.FORWARD}
	_next_monster += 1
	_monster_place(m)
	monsters.append(m)
	n["hub_monster"] = m["id"]
	var ev := {"type": "monster_launch", "id": m["id"], "seat": seat, "hub": hub_id, "target": target_id, "path": edge_list.duplicate()}
	fx_events.append(ev)
	var tev := ev.duplicate()
	tev["t"] = time
	events.append(tev)
	return ""


func _monster_place(m: Dictionary) -> void:
	var smp := sample(m, m["s"])
	m["pos"] = smp[0]
	if (smp[1] as Vector3).length() > 0.01:
		m["dir"] = smp[1]
	m["edge"] = -1
	for sp in m["spans"]:
		if m["s"] >= sp["s0"] and m["s"] <= sp["s1"] and not edges[sp["edge"]]["plaza"]:
			m["edge"] = sp["edge"]
			break


func _monster_node(m: Dictionary) -> int:
	## The platform the monster stands on (-1 while it is on a deck).
	if m["edge"] >= 0:
		return -1
	var spans: Array = m["spans"]
	if spans.is_empty() or m["s"] < spans[0]["s0"]:
		return m["route"][0]
	if m["s"] > spans[-1]["s1"]:
		return m["target"]
	for ns in m["node_spans"]:
		if m["s"] >= ns["s0"] and m["s"] <= ns["s1"]:
			return ns["node"]
	for sp in spans:                                   # a plaza link: the socket it left
		if m["s"] >= sp["s0"] and m["s"] <= sp["s1"]:
			return edges[sp["edge"]]["a"] if sp["forward"] else edges[sp["edge"]]["b"]
	return m["target"]


func _monster_touches(m: Dictionary, node_id: int) -> bool:
	if m["edge"] >= 0:
		var e: Dictionary = edges[m["edge"]]
		return e["a"] == node_id or e["b"] == node_id
	return _monster_node(m) == node_id


func _step_monsters(dt: float) -> void:
	## Monsters walk their route at monster_speed(); every body on the decks they walk is kicked off (friend
	## or foe), and so is every body of a line walking across a platform on the way (Daniele, 2026-09-27) -
	## those platforms' garrisons and stored allied troops are never touched; only a fall kills one (the deck
	## under it gone or moving - relays, Demolish, a missing deck - or the platform under it dropped).
	for m in monsters.duplicate():
		m["t"] = float(m["t"]) + dt
		match m["state"]:
			"falling":
				if m["t"] >= Rules.MONSTER_FALL_TIME:
					m["state"] = "done"
					m["t"] = 0.0
				continue
			"done":
				if m["t"] >= Rules.MONSTER_GONE:
					monsters.erase(m)
				continue
		var s0: float = m["s"]
		var s1: float = minf(s0 + monster_speed() * dt, m["L"])
		m["s"] = s1
		_monster_place(m)
		if (m["edge"] >= 0 and not is_edge_open(m["edge"])) or (m["edge"] < 0 and collapsed.get(_monster_node(m), false)):
			_monster_fall(m)
			continue
		_monster_sweep(m, s0 - Rules.MONSTER_R, s1 + Rules.MONSTER_R)
		_monster_sweep_platforms(m, s0, s1)
		if s1 >= m["L"] - 0.001:
			_monster_end(m)


func _monster_sweep(m: Dictionary, lo: float, hi: float) -> void:
	## Kick every body on the monster's decks inside its arc-length window [lo, hi] this step.
	for msp in m["spans"]:
		if edges[msp["edge"]]["plaza"] or hi < msp["s0"] or lo > msp["s1"]:
			continue
		var a := maxf(lo, msp["s0"])
		var b := minf(hi, msp["s1"])
		# deck coordinates from the edge's "a" end (every path spans a deck exit to exit, either way)
		var u0: float = a - msp["s0"] if msp["forward"] else msp["s1"] - b
		var u1: float = b - msp["s0"] if msp["forward"] else msp["s1"] - a
		for h in hordes.duplicate():
			if not (h in hordes):
				continue
			for hsp in h["spans"]:
				if hsp["edge"] != msp["edge"]:
					continue
				var hlo: float = hsp["s0"] + u0 if hsp["forward"] else hsp["s1"] - u1
				var hhi: float = hsp["s0"] + u1 if hsp["forward"] else hsp["s1"] - u0
				_monster_kick(m, h, clampf(hlo, hsp["s0"], hsp["s1"]), clampf(hhi, hsp["s0"], hsp["s1"]))
				break


func _monster_sweep_platforms(m: Dictionary, s0: float, s1: float) -> void:
	## On a platform it walks across (an intermediate node of its route), kick the bodies of every line in
	## transit over that platform (the line's own crossing of it, friend or foe) within Rules.MONSTER_PLATFORM_R
	## of the monster's path this step. Lines leaving or entering there, garrisons and stored troops are safe.
	for mns in m["node_spans"]:
		if s1 < mns["s0"] or s0 > mns["s1"]:
			continue
		var a: Vector3 = sample(m, maxf(s0, mns["s0"]))[0]
		var b: Vector3 = sample(m, minf(s1, mns["s1"]))[0]
		var r2: float = Rules.MONSTER_PLATFORM_R * Rules.MONSTER_PLATFORM_R
		for h in hordes.duplicate():
			if not (h in hordes):
				continue
			var head: float = h["s"]
			var tail: float = head - chain_length(h)
			for hns in h["node_spans"]:
				if hns["node"] != mns["node"] or head < hns["s0"] or tail > hns["s1"]:
					continue
				var lo := INF
				var hi := -INF
				var k := maxf(tail, hns["s0"])
				var end := minf(head, hns["s1"])
				while true:                                # the stretch of its crossing the monster brushes
					var p: Vector3 = sample(h, k)[0]
					if _seg_dist2(p, a, b) <= r2:
						lo = minf(lo, k)
						hi = maxf(hi, k)
					if k >= end:
						break
					k = minf(k + 0.25, end)
				if lo <= hi:
					_monster_kick(m, h, lo - 0.1, hi + 0.1)
				break


static func _seg_dist2(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_squared_to(a + ab * t)


func _monster_kick(m: Dictionary, h: Dictionary, lo: float, hi: float) -> void:
	## The bodies of line `h` inside [lo, hi] of its path are kicked off the deck: they fall (fall losses,
	## a "fall" fx). The head is kicked back, a tail shortens, a middle cut splits the line (the front walks on).
	if not (h in hordes) or h["units"] <= 0.0:
		return
	var head: float = h["s"]
	var len := maxf(chain_length(h), 0.001)
	var tail: float = head - len
	var on := minf(head, hi) - maxf(tail, lo)
	if on <= 0.0:
		return
	var units_on: float = minf(h["units"], h["units"] * on / len)
	if units_on <= 0.0001:
		return
	var pts := []
	var k := maxf(tail, lo)
	while k <= minf(head, hi):
		pts.append(sample(h, k)[0])
		k += Rules.PATCH_SPACING
	if pts.is_empty():
		pts.append(m["pos"])
	if head <= hi:                                     # the head walked into it: bodies die at the front
		_cut_front(h, units_on)
	elif tail >= lo:                                   # it took the tail
		h["units"] -= units_on
	else:                                              # the middle: the front part walks on as its own line
		var total: float = h["units"]
		_split_front(h, total * (head - hi) / len)
		h["units"] = maxf(0.0, h["units"] - units_on)
		h["fcut"] = h.get("fcut", 0.0) + maxf(0.0, h["s"] - lo)
		h["s"] = lo
	var decoy: bool = h.get("decoy", false)
	if not decoy:
		fall_losses[h["owner"]] = fall_losses.get(h["owner"], 0.0) + units_on
		events.append({"t": time, "type": "fall", "seat": h["owner"], "units": units_on, "why": "monster"})
		events.append({"t": time, "type": "monster_kick", "id": m["id"], "seat": m["seat"], "seat_hit": h["owner"], "units": units_on})
	fx_events.append({"type": "fall", "seat": h["owner"], "faction": h["faction"], "pts": pts, "units": units_on,
			"hid": h["id"], "pour": false, "monster": m["id"], "shown": Rules.shown(units_on)})
	fx_events.append({"type": "monster_kick", "id": m["id"], "seat": m["seat"], "seat_hit": h["owner"], "units": units_on,
			"shown": Rules.shown(units_on), "pos": m["pos"]})
	if h["units"] < 0.5:
		var src: Dictionary = nodes[h["route"][0]]
		if not (h["streaming"] and src["streaming"].get("hid", -1) == h["id"]):
			_kill_horde(h, "monster")


func _monster_fall(m: Dictionary) -> void:
	m["state"] = "falling"
	m["t"] = 0.0
	_monster_gone(m)
	fx_events.append({"type": "monster_fall", "id": m["id"], "seat": m["seat"], "pos": m["pos"]})
	events.append({"t": time, "type": "monster_fall", "id": m["id"], "seat": m["seat"]})


func _monster_gone(m: Dictionary) -> void:
	var hub: Dictionary = nodes[m["hub"]]
	if int(hub["hub_monster"]) == int(m["id"]):
		hub["hub_monster"] = -1


func _monster_end(m: Dictionary) -> void:
	## The end node: an enemy's or a neutral one is taken empty - its garrison
	## kicked off, conquest's tier rule applied (a T4 keeps its tier) - unless it holds more than Rules.MONSTER_TAKE_MAX:
	## then that many are kicked and the node keeps its owner ("held"); a friendly one (own) loses
	## a tier instead (min 1, a T4 excepted) and keeps its troops. Then the monster is gone.
	var n: Dictionary = nodes[m["target"]]
	if collapsed.get(n["id"], false):
		_monster_fall(m)
		return
	var seat: String = m["seat"]
	var friendly: bool = n["owner"] != "" and allied(n["owner"], seat)
	var held := false                                  # more than Rules.MONSTER_TAKE_MAX defenders: kicked, not taken
	if friendly:
		if n["structure"] in ["vat", "machinegoon"] and n["tier"] < 4:
			n["tier"] = maxi(1, n["tier"] - 1)
	else:
		var old: String = n["owner"]
		var kicked := {old: float(n["units"])}
		var total := 0.0
		for k in kicked:
			total += maxf(float(kicked[k]), 0.0)
		held = total > Rules.MONSTER_TAKE_MAX + 0.0001     # Rules.MONSTER_TAKE_MAX: more defenders than it can kick - the node holds
		if held:
			var f := Rules.MONSTER_TAKE_MAX / total        # the defenders lose the 40
			n["units"] = float(n["units"]) * (1.0 - f)
			for k in kicked:
				kicked[k] = float(kicked[k]) * f
		for k in kicked:
			if kicked[k] <= 0.0001:
				continue
			if k != "":
				fall_losses[k] = fall_losses.get(k, 0.0) + kicked[k]
				events.append({"t": time, "type": "monster_kick", "id": m["id"], "seat": seat, "seat_hit": k, "units": kicked[k]})
			fx_events.append({"type": "monster_kick", "id": m["id"], "seat": seat, "seat_hit": k, "units": kicked[k],
					"shown": Rules.shown(kicked[k]), "pos": n["pos"]})
		if not held:
			_capture(n, seat, 0.0)
			events.append({"t": time, "type": "capture", "node": n["id"], "seat": seat, "from": old, "monster": true})
			captured.emit(n["id"], seat, old)
	fx_events.append({"type": "monster_take", "id": m["id"], "seat": seat, "node": n["id"], "friendly": friendly, "held": held,
			"left": Rules.shown(float(n["units"])) if held else 0})
	events.append({"t": time, "type": "monster_take", "id": m["id"], "seat": seat, "node": n["id"], "friendly": friendly, "held": held})
	m["state"] = "done"
	m["t"] = 0.0
	_monster_gone(m)


# ================================================================== SKILLS 2.0 (0.18.7)
# Daniele (0.18.7): "time to add armies presets and skills (its own new menu item where you select what
# skill each of your factions will use, follow the skill file from faction ultimates and ability pool)".
# Rules: SKILLS-2.0-DRAFT.md draft 2 (approved; ultimates = the sec5.2 rebalance). Numbers: Rules.SKILLS.
# A seat's loadout is fixed at setup (faction -> ultimate, plus
# one active and one map skill; missing -> Rules.FACTION_LOADOUT; a relay skill on a map without relays
# -> the faction's "map_no_relays" skill).
#
# PUBLIC API (dock, targeting UI, AI and Net use only these; everything else here is internal)
#   skill_id(seat, slot) -> String        slot: "active" | "map" | "ultimate"; "" if none
#   cooldown(seat, slot) -> float         seconds left; ultimate: seconds of charge left (0 = ready)
#   charge(seat) -> float                 ultimate charge 0..1 (1 = ready)
#   overdrive_left(seat) -> int              Overdrive is running: relay fires left (then the ultimate slot fires relays)
#   cast_check(seat, slot, target) -> String   "" = castable, else a short reason for a toast
#   can_cast(seat, slot, target) -> bool
#   cast(seat, slot, target) -> bool      validates (cast_check), applies, starts the cooldown / spends the charge
#   targets_for(seat, slot) -> Array      every target cast_check accepts now (Ghost Line: its source nodes;
#                                         a no-target skill: [null] when castable)
#   effects_on(on, target) -> Array       active effects on "node" | "edge" | "horde" | "relay" | "seat"
#   is_ghost_for(h, viewer) -> bool       draw this horde as a ghost for `viewer` (only its owner knows)
#   node_under_attack(node_id, seat) -> bool   hostile units on its platform or a hostile line bound for it
#   garrison_div(n), prod_mult(n), skill_speed(h), deck_slow(h), anchor_state(edge), is_bypassed(relay),
#   is_relay_locked(relay), is_disrupted(node)   the rule lookups, for readouts
# TARGET SHAPES (Rules.SKILLS[id].target)
#   own_line: horde id  |  own_vat, own_node: node id  |  deck, fixed_deck: edge index  |  relay: node id
#   enemy_relay: relay node id (fire) or [relay node id, "jam"] / [id, "fire"]
#   vat_to_node: [source node id, destination node id] or [src, dst, fraction 0..1] (default SKILLS.ghost_line.fraction)
#   none: null (anything). Overdrive running: the ultimate slot takes a relay node id (any relay, once each).
# STATE (all in snapshots)
#   loadouts[seat] = {"active", "map", "ultimate"}; skill_cd[seat] = {"active": s, "map": s};
#   ult_charge[seat] 0..1; ult_since[seat] s; demolished[edge] = s until it rebuilds;
#   effects = [{"id": skill id, "seat": caster, "on": "node"|"edge"|"horde"|"relay"|"seat", "target": id or seat,
#       "t": s left, "dur": s total, ...extras}]. Extras: surge "mult" (speed), "door" (door rate, 0.19.2 - door_mult);
#       scorch "left" (sim units it may still kill), "kills";
#       demolish "phase" "warning" (3 s) / "down" (20 s); anchor and Aegis decks "open" (the frozen state);
#       relay_hack "mode" "fire" / "jam"; overdrive "fires" left, "fired" [relay ids]; superbloom "left" (extra
#       sim units still allowed; -1 = uncapped); relay_aegis "center" (the node cast on); an Echo Split jam
#       is {"id": "echo_split", "on": "node"}.
#   Decoys (Ghost Line, echoes) are ordinary hordes with h["decoy"] = true (echoes also "echo"); they stream,
#   move, fall, draw cannon fire and pour in like real lines, but never fight, block, capture or defend: an
#   enemy line touching one dissolves it; landing ends it (an echo landing on an
#   enemy node jams its vat and cannon). Net strips those keys from the broadcast snapshot and tells only
#   the owner (a private "ghosts" packet). A decoy never sets its node's n["streaming"]: a view
#   that wants the door puddle for every line should draw it from h["streaming"].
# FX EVENTS (sim.fx_events; a key "private": seat = only that seat may see it - Net forwards it to that seat
# only, views must skip it unless it is theirs)
#   {"type": "skill", "id", "seat", "slot", "target", "pos": Vector3, "affects": [seats hit]}   every cast
#       (Ghost Line's is private and carries "hid"; a Overdrive relay fire has "fire": relay id)
#   {"type": "ghosts", "seat", "hids": [...], "private": seat}   Echo Split: which new lines are echoes
#   {"type": "skill_end", "id", "seat", "on", "target"}          an effect ran out
#   {"type": "demolish", "edge", "seat"} the deck goes | {"type": "deck_rebuilt", "edge"} |
#   {"type": "demolish_failed", "edge", "seat"} (anchored at the end of the warning)
#   {"type": "relay_settle", "node", "closing": [edges]}          Bypass / Anchor ended: those decks go now
#   {"type": "meltdown", "node", "seat", "hid", "sacrificed", "killed" (shown units), "captured": bool}
#   {"type": "disrupt", "node", "seat"} an echo jammed a node | {"type": "ghost_end", "hid", "seat", "why"}
# EVENTS (sim.events, telemetry): {"type": "skill", "id", "seat", "slot", "target", "affects"},
#   {"type": "skill_end", "id", "seat", "kills" (sim units, Scorch)}, {"type": "meltdown", ...}.

func _setup_skills(seat_loadouts: Dictionary) -> void:
	abilities_on = Rules.abilities_on
	has_relays = false
	for n in nodes:
		if n["relay"] != "" and not relay_states(n).is_empty():
			has_relays = true
	loadouts = {}
	skill_cd = {}
	ult_charge = {}
	ult_since = {}
	effects = []
	demolished = {}
	_kill_credit = {}
	_index_effects()
	var picked := {}                                 # POWERS: faction -> AI build indices already given this match
	var order: Array = factions.keys()
	order.sort()
	for seat in order:
		var f: String = factions[seat]
		var want = seat_loadouts.get(seat, {})
		if not want is Dictionary:
			want = {}
		if ai_builds and not seat_loadouts.has(seat):
			want = _ai_build(str(seat), f, picked)
		var lo := {"active": Rules.skill_slot_id(f, want, "active"), "map": Rules.skill_slot_id(f, want, "map"),
				"ultimate": Rules.skill_slot_id(f, want, "ultimate")}
		if not has_relays and Rules.SKILLS[lo["map"]].get("needs_relays", false):
			lo["map"] = str(Rules.FACTION_LOADOUT.get(f, Rules.FACTION_LOADOUT["null"])["map_no_relays"])
		loadouts[seat] = lo
		skill_cd[seat] = {"active": 0.0, "map": 0.0}
		if Rules.SKILLS_START_ON_COOLDOWN:            # 0.19.2: as if they had just been used
			for slot in ["active", "map"]:
				skill_cd[seat][slot] = float(Rules.SKILLS[lo[slot]]["cd"])
		ult_charge[seat] = 0.0
		ult_since[seat] = 0.0


# ------------------------------------------------------------------ queries
func skill_id(seat: String, slot: String) -> String:
	return str(loadouts.get(seat, {}).get(slot, ""))


func cooldown(seat: String, slot: String) -> float:
	if slot == "ultimate":
		var c := charge(seat)
		if c >= 1.0:
			return 0.0
		var u := skill_id(seat, "ultimate")            # 0.23.21: each ultimate's own charge (Overdrive 90 / 75 s)
		return maxf((1.0 - c) * Rules.ult_charge_time(u), Rules.ult_min_time(u) - float(ult_since.get(seat, 0.0)))
	return float(skill_cd.get(seat, {}).get(slot, 0.0))


func charge(seat: String) -> float:
	return float(ult_charge.get(seat, 0.0))


func overdrive_left(seat: String) -> int:
	for e in _fx_seat.get(seat, []):
		if e["id"] == "overdrive":
			return int(e["fires"])
	return 0


func effects_on(on: String, target) -> Array:
	match on:
		"node":
			return _fx_node.get(target, [])
		"edge":
			return _fx_edge.get(target, [])
		"horde":
			return _fx_horde.get(target, [])
		"relay":
			return _fx_relay.get(target, [])
		"seat":
			return _fx_seat.get(target, [])
	return []


static func is_ghost_for(h: Dictionary, viewer: String) -> bool:
	return h.get("decoy", false) and h["owner"] == viewer


func node_under_attack(node_id: int, seat: String) -> bool:
	var n: Dictionary = nodes[node_id]
	for k in n["transit"]:
		if not allied(k, seat):
			return true
	for h in hordes:                                   # (a Ghost Line counts: nobody can tell it apart)
		if h["target"] == node_id and not allied(h["owner"], seat) and not h.get("retreat", false):
			return true
	return false


# effect lookups used by the rules (cheap: the index dicts are empty when nothing is active)
var _fx_node: Dictionary = {}
var _fx_edge: Dictionary = {}
var _fx_horde: Dictionary = {}
var _fx_relay: Dictionary = {}
var _fx_seat: Dictionary = {}


func _index_effects() -> void:
	_fx_node = {}
	_fx_edge = {}
	_fx_horde = {}
	_fx_relay = {}
	_fx_seat = {}
	for e in effects:
		var d: Dictionary = {"node": _fx_node, "edge": _fx_edge, "horde": _fx_horde, "relay": _fx_relay, "seat": _fx_seat}.get(e["on"], {})
		var k = e["target"]
		if not d.has(k):
			d[k] = []
		d[k].append(e)


func anchor_state(ei: int):
	## The frozen presence of an anchored deck (Anchor, Relay Aegis), or null when it is not anchored.
	if _fx_edge.is_empty() or not _fx_edge.has(ei):
		return null
	for e in _fx_edge[ei]:
		if e.has("open"):
			return e["open"]
	return null


func is_bypassed(relay_id: int) -> bool:
	if _fx_relay.is_empty():
		return false
	for e in _fx_relay.get(relay_id, []):
		if e["id"] == "bypass":
			return true
	return false


func is_relay_locked(relay_id: int) -> bool:
	## Relay Aegis locks the relays among its nodes: nobody can fire them (nor hack them) while it lasts.
	if _fx_node.is_empty():
		return false
	for e in _fx_node.get(relay_id, []):
		if e["id"] == "relay_aegis":
			return true
	return false


func is_disrupted(node_id: int) -> bool:
	if _fx_node.is_empty():
		return false
	for e in _fx_node.get(node_id, []):
		if e["id"] == "echo_split":
			return true
	return false


func garrison_div(n: Dictionary) -> float:
	## The garrison takes this many times less damage: Fortify / Relay Aegis (the strongest applies) x the
	## owner's forge defence half (0.18.10, Rules.FORGE_DEFENCE while it holds a completed forge) x the vat's
	## armour (2026-11-03, Rules.ARMOUR_TIER).
	if n["owner"] == "":
		return 1.0
	return skill_div(n) * forge_defence(n["owner"]) * float(n.get("armour", 1.0))


func armour_cap(n: Dictionary) -> float:
	## VAT ARMOUR: what this node's armour climbs to - an owned vat's or Gooket Launcher's tier value, 1.0 for anything else and on
	## every relay node (Daniele 2026-12-26: "for now not on relays node only vat/gooket nodes").
	if n["owner"] == "" or n["relay"] != "":
		return 1.0
	if n["structure"] == "machinegoon":
		return float(Rules.ARMOUR_GAT.get(int(n["tier"]), 1.0))
	return float(Rules.ARMOUR_TIER.get(int(n["tier"]), 1.0)) if has_vat(n) else 1.0


func armour_full_in(n: Dictionary) -> float:
	## VAT ARMOUR: seconds until the armour reaches its cap (0 when it is there).
	return maxf(0.0, (float(n["armour_cap"]) - float(n["armour"])) / Rules.ARMOUR_REGAIN_PER_S)


func _reset_armour(n: Dictionary) -> void:
	n["armour"] = 1.0
	n["armour_from"] = 1.0
	n["armour_t0"] = time
	n["armour_cap"] = armour_cap(n)


func _step_armour() -> void:
	## VAT ARMOUR: a closed form of match time (no per-step sum, so no drift whatever the step size): from armour_from at
	## armour_t0 up at ARMOUR_REGAIN_PER_S to the cap. A cap change (upgrade, downgrade, swap, owner) re-anchors it at
	## min(armour, new cap), so an upgraded vat climbs to its new tier too.
	for n in nodes:
		var cap := armour_cap(n)
		if cap != float(n["armour_cap"]):
			n["armour_from"] = minf(float(n["armour"]), cap)
			n["armour_t0"] = time
			n["armour_cap"] = cap
		n["armour"] = minf(cap, float(n["armour_from"]) + Rules.ARMOUR_REGAIN_PER_S * (time - float(n["armour_t0"])))


func skill_div(n: Dictionary) -> float:
	## Fortify / Relay Aegis alone (the strongest applies).
	if _fx_node.is_empty() or n["owner"] == "":
		return 1.0
	var d := 1.0
	for e in _fx_node.get(n["id"], []):
		if e.has("div") and allied(e["seat"], n["owner"]):
			d = maxf(d, float(e["div"]))
	return d


func prod_mult(n: Dictionary) -> float:
	return _prod_info(n)[0]


func _prod_info(n: Dictionary) -> Array:
	## [production multiplier, the Superbloom effect it comes from or null]: Spore Burst, Superbloom and
	## Relay Aegis do not stack (the strongest applies); an Echo Split jam stops the vat.
	if n["owner"] == "" or (_fx_node.is_empty() and _fx_seat.is_empty()):
		return [1.0, null]
	if is_disrupted(n["id"]):
		return [0.0, null]
	var m := 1.0
	for e in _fx_node.get(n["id"], []):
		if e["id"] == "spore_burst" and e["seat"] == n["owner"]:
			m = maxf(m, float(e["mult"]))
		elif e["id"] == "relay_aegis" and allied(e["seat"], n["owner"]):
			m = maxf(m, float(e.get("prod", 1.0)))
	var bloom = null
	for e in _fx_seat.get(n["owner"], []):
		if e["id"] != "superbloom" or float(e["left"]) == 0.0:
			continue
		if e.get("stack", false):                      # ULTIMATES REWORK: on top of Spore Burst / Relay Aegis
			m *= float(e["mult"])
			bloom = e
		elif float(e["mult"]) > m:
			m = float(e["mult"])
			bloom = e
	return [m, bloom]


func _produce(n: Dictionary, dt: float) -> void:
	var base := _base_production(n)
	var info := _prod_info(n)
	var cap: float = Rules.CAPS[n["tier"]]
	var before: float = n["units"]
	var bloom = info[1]
	var add: float = base * float(info[0]) * dt
	if bloom != null and float(bloom["left"]) > 0.0:      # Superbloom "cap": at most `left` extra units in all
		var extra: float = minf(add - base * dt, float(bloom["left"]))
		add = base * dt + extra
	n["units"] = minf(cap, before + add)
	if bloom != null and float(bloom["left"]) > 0.0:
		bloom["left"] = maxf(0.0, float(bloom["left"]) - maxf(0.0, n["units"] - before - base * dt))


func skill_speed(h: Dictionary) -> float:
	## Surge / Overdrive speed multiplier (they do not stack).
	var m := 1.0
	if not _fx_horde.is_empty():
		for e in _fx_horde.get(h["id"], []):
			if e["id"] == "surge":
				m = maxf(m, float(e["mult"]))
	if not _fx_seat.is_empty():
		for e in _fx_seat.get(h["owner"], []):
			if e["id"] == "overdrive":
				m = maxf(m, float(e["mult"]))
	return m


func door_mult(h: Dictionary) -> float:
	## Door-rate multiplier for this line (0.19.2 Surge: its units leave the source door and pour into the
	## target twice as fast while it lasts; 1.0 otherwise). Views scale the pour-out / pour-in by it.
	if h.get("evac", false):                           # POWERS: an Evac line leaves "at once" (burst x the door rate)
		return float(Rules.SKILLS["evac"]["burst"])
	var m := 1.0
	if not _conv_edges.is_empty() or not _belt_edges.is_empty():   # RELAYS 3.0 round 2: a belt pulls a line out of its vat faster
		m = maxf(m, conveyor_mult(h))
	if _fx_horde.is_empty() and _fx_seat.is_empty():   # demo-world merge: Overdrive is a SEAT effect (main 0.23.21)
		return m
	for e in _fx_horde.get(h["id"], []):
		if e["id"] == "surge":
			m = maxf(m, float(e.get("door", 1.0)))
	for e in _fx_seat.get(h["owner"], []):             # ULTIMATES REWORK: Overdrive doubles every own line's doors too
		if e["id"] == "overdrive":
			m = maxf(m, float(e.get("door", 1.0)))
	return m


func deck_slow(h: Dictionary) -> float:
	## Speed factor of the deck under the head: an enemy Mire (draft sec4, Daniele 0.18.7).
	if _fx_edge.is_empty():
		return 1.0
	var sp := _current_span(h)
	if sp.is_empty():
		return 1.0
	var slow := 1.0
	for e in _fx_edge.get(sp["edge"], []):
		if e["id"] == "mire" and not allied(e["seat"], h["owner"]):
			slow = minf(slow, float(e["slow"]))
	return slow


func _cannon_mult(h: Dictionary) -> float:
	## Anchor (and Aegis decks): the caster's lines on it take half the cannon kills.
	if _fx_edge.is_empty():
		return 1.0
	var sp := _current_span(h)
	if sp.is_empty():
		return 1.0
	for e in _fx_edge.get(sp["edge"], []):
		if e.has("open") and allied(e["seat"], h["owner"]):
			return float(Rules.SKILLS["anchor"]["cannon_mult"])
	return 1.0


# ------------------------------------------------------------------ ultimate charge
func _credit(killer: String, victim: String, units: float) -> void:
	## An enemy combat kill (troops, garrison, cannon, Scorch) speeds the killer's ultimate. Neutrals,
	## own troops, decoys, sacrifices, ultimate kills and falls never reach here.
	if killer == "" or victim == "" or units <= 0.0 or allied(killer, victim):
		return
	_kill_credit[killer] = _kill_credit.get(killer, 0.0) + units


func _blame(h: Dictionary, seat: String, amount: float) -> void:
	var b: Dictionary = h.get("blame", {})
	b[seat] = b.get(seat, 0.0) + amount
	h["blame"] = b


func _credit_blame(h: Dictionary, actual: float) -> void:
	var b: Dictionary = h.get("blame", {})
	h.erase("blame")
	var total := 0.0
	for s in b:
		total += b[s]
	if total <= 0.0:
		return
	for s in b:
		_credit(s, h["owner"], actual * b[s] / total)


func _step_charge(dt: float) -> void:
	for seat in ult_charge:
		if eliminated.has(seat):
			continue
		ult_since[seat] = float(ult_since[seat]) + dt
		var u := skill_id(seat, "ultimate")            # 0.23.21: each ultimate's own charge (Overdrive 90 / 75 s)
		var gain: float = dt / Rules.ult_charge_time(u) \
				+ Rules.shown_f(_kill_credit.get(seat, 0.0)) * Rules.ULT_KILL_SECONDS / Rules.ult_charge_time(u)
		ult_charge[seat] = minf(minf(1.0, float(ult_charge[seat]) + gain), float(ult_since[seat]) / Rules.ult_min_time(u))
	_kill_credit = {}


# ------------------------------------------------------------------ casting
func can_cast(seat: String, slot: String, target = null) -> bool:
	return cast_check(seat, slot, target) == ""


func cast_check(seat: String, slot: String, target = null) -> String:
	if over:
		return "The match is over"
	if not abilities_on:
		return "Abilities are off in this match"
	if not loadouts.has(seat) or eliminated.has(seat):
		return "No skills for this seat"
	if not slot in ["active", "map", "ultimate"]:
		return "No such slot"
	var id := skill_id(seat, slot)
	if not Rules.SKILLS.has(id):
		return "No skill in that slot"
	var sk: Dictionary = Rules.SKILLS[id]
	if slot == "ultimate":
		if id == "overdrive" and overdrive_left(seat) > 0:
			return _check_overdrive_fire(seat, target)
		if charge(seat) < 1.0:
			return "%s charging - %d %%" % [sk["name"], int(charge(seat) * 100.0)]
	elif cooldown(seat, slot) > 0.0:
		return "%s ready in %d s" % [sk["name"], int(ceil(cooldown(seat, slot)))]
	if sk.get("needs_relays", false) and not has_relays:
		return "No relays on this map"
	return _target_check(seat, id, target)


static func _as_int(v) -> int:
	if v is int:
		return v
	if v is float and is_finite(v) and v == floorf(v):
		return int(v)
	return -999999


func _node_ok(id: int) -> bool:
	return id >= 0 and id < nodes.size() and not collapsed.get(id, false)


func _deck_ok(ei: int) -> bool:
	if ei < 0 or ei >= edges.size():
		return false
	var e: Dictionary = edges[ei]
	return not e["plaza"] and not collapsed.get(e["a"], false) and not collapsed.get(e["b"], false)


func _deck_moving(ei: int) -> bool:
	var ctrl: int = edge_controller.get(ei, -1)
	return ctrl >= 0 and ei in nodes[ctrl]["moving_edges"]


func _relay_target(target) -> Array:
	## [relay node id, mode] from a relay target (id, [id], [id, "jam"|"fire"]).
	if target is Array and not (target as Array).is_empty():
		var mode := str(target[1]) if (target as Array).size() > 1 and target[1] is String else "fire"
		return [_as_int(target[0]), mode]
	return [_as_int(target), "fire"]


func _target_check(seat: String, id: String, target) -> String:
	var sk: Dictionary = Rules.SKILLS[id]
	match id:
		"surge":
			var h := _horde(_as_int(target))
			if h.is_empty() or h["owner"] != seat:
				return "Pick one of your lines"
			if h["state"] == "absorb":
				return "That line has already arrived"
		"core_meltdown":                               # POWERS (0.22.2): armed from the start of the trip
			var h := _horde(_as_int(target))
			if h.is_empty() or h["owner"] != seat or h.get("decoy", false):
				return "Pick one of your attacking lines"
			var n: Dictionary = nodes[line_goal(h)]
			if allied(n["owner"], seat) or collapsed.get(n["id"], false) or h.get("retreat", false):
				return "That line is not attacking"
			if h.get("armed", false):
				return "That line is already armed"
			var size: float = maxf(h["units"], float(h["ordered"])) if h["streaming"] else h["units"]
			if size < float(sk["min_shown"]) * Rules.SCALE:
				return "The line needs at least %d units" % int(sk["min_shown"])
		"spore_burst":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["owner"] != seat or not has_vat(nodes[i]):
				return "Pick one of your vats"
		"pivot":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["owner"] != seat:
				return "Pick one of your vats"
			return can_turn(nodes[i])
		"fortify", "relay_aegis":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["owner"] != seat:
				return "Pick one of your nodes"
		"scorch", "mire":
			if not _deck_ok(_as_int(target)):
				return "Pick a deck"
		"anchor":
			var ei := _as_int(target)
			if not _deck_ok(ei):
				return "Pick a deck"
			if demolished.has(ei):
				return "That deck is gone"
			if _deck_moving(ei):
				return "That deck is moving"
		"demolish":
			var ei := _as_int(target)
			if not _deck_ok(ei):
				return "Pick a deck"
			var e: Dictionary = edges[ei]
			if e["state"] != "" or e["retracts"]:
				return "Pick a deck no relay moves"
			if deck_going(ei):
				return "That deck is already coming down"
			if anchor_state(ei) != null:
				return "That deck is anchored"
		"bypass":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["relay"] == "" or relay_states(nodes[i]).is_empty():
				return "Pick a relay"
			if nodes[i]["relay_phase"] == "moving":
				return "That relay is moving"
			if is_relay_locked(i):
				return "That relay is locked"
			if is_bypassed(i):
				return "That relay is already bypassed"
		"relay_hack":
			var rt := _relay_target(target)
			var i: int = rt[0]
			if not _node_ok(i) or nodes[i]["relay"] == "" or relay_states(nodes[i]).is_empty():
				return "Pick a relay"
			if nodes[i]["owner"] != "" and allied(nodes[i]["owner"], seat):
				return "Pick an enemy or neutral relay"
			if is_relay_locked(i):
				return "That relay is locked"
			if rt[1] == "fire":
				if nodes[i]["relay_phase"] != "":
					return "That relay is already switching"
				if nodes[i]["relay_cd"] > 0.0:
					return "That relay is on cooldown - jam it instead"
				if relay_refused_why(i) != "":
					return RELAY_CUT_WHY
			elif rt[1] != "jam":
				return "Fire or jam"
		"ghost_line":
			if not target is Array or (target as Array).size() < 2:
				return "Pick a source and a destination"
			var src := _as_int(target[0])
			var dst := _as_int(target[1])
			if not _node_ok(src) or nodes[src]["owner"] != seat:
				return "Start from one of your nodes"
			if not _node_ok(dst) or dst == src:
				return "Pick a destination"
			if floorf(nodes[src]["units"] * _ghost_fraction(target)) < 1.0:
				return "No units to copy"
			if find_route(src, dst).size() < 2:
				return "No route to that node"
		"echo_split":
			if _echo_plan(seat).is_empty():
				return "Echoes needs your lines on the move"
		"quake", "sever", "backwash", "sinkhole", "fog", "portal", "evac":
			return _power_check(seat, id, target)
		"superbloom":
			if Rules.SUPERBLOOM_MODE == "under_attack" and not nodes.any(func(n): return n["owner"] == seat and node_under_attack(n["id"], seat)):
				return "Bonanza needs one of your nodes under attack"
	return ""


func _ghost_fraction(target) -> float:
	if target is Array and (target as Array).size() > 2 and (target[2] is float or target[2] is int):
		return clampf(float(target[2]), 0.01, 1.0)
	return float(Rules.SKILLS["ghost_line"]["fraction"])


func _check_overdrive_fire(seat: String, target) -> String:
	var i := _as_int(target)
	if not _node_ok(i) or nodes[i]["relay"] == "" or relay_states(nodes[i]).is_empty():
		return "Blitz: pick a relay to fire"
	for e in _fx_seat.get(seat, []):
		if e["id"] == "overdrive" and i in e["fired"]:
			return "Blitz already fired that relay"
	if is_relay_locked(i):
		return "That relay is locked"
	if nodes[i]["relay_phase"] != "":
		return "That relay is already switching"
	if nodes[i]["relay_cd"] > 0.0:
		return "That relay is on cooldown"
	return relay_refused_why(i)


func cast(seat: String, slot: String, target = null) -> bool:
	## A player's (or the AI's) cast: validated by cast_check, then applied at once. Returns false and
	## changes nothing when it is not possible.
	if cast_check(seat, slot, target) != "":
		return false
	var id := skill_id(seat, slot)
	var sk: Dictionary = Rules.SKILLS[id]
	var ev := {"type": "skill", "id": id, "seat": seat, "slot": slot, "target": target}
	if slot == "ultimate" and id == "overdrive" and overdrive_left(seat) > 0:
		var r := _as_int(target)
		for e in _fx_seat.get(seat, []):
			if e["id"] == "overdrive":
				e["fires"] = int(e["fires"]) - 1
				(e["fired"] as Array).append(r)
		_fire_relay_by(nodes[r], seat)
		ev["fire"] = r
		ev["pos"] = nodes[r]["pos"]
		ev["affects"] = _hostile_list(seat, [nodes[r]["owner"]])
		_cast_done(ev)
		return true
	ev["pos"] = _target_pos(sk["target"], target, seat)
	ev["affects"] = []
	match id:
		"surge":
			var hid := _as_int(target)
			_drop_effects("horde", hid, "surge")
			_add_effect(id, seat, "horde", hid, sk["dur"], {"mult": sk["mult"], "door": sk.get("door", 1.0)})
		"spore_burst":
			_drop_effects("node", _as_int(target), id)
			_add_effect(id, seat, "node", _as_int(target), sk["dur"], {"mult": sk["mult"]})
		"pivot":
			_drop_effects("node", _as_int(target), id)
			_add_effect(id, seat, "node", _as_int(target), sk["dur"])
			_turn(nodes[_as_int(target)], sk["dur"])
		"fortify":
			_drop_effects("node", _as_int(target), id)
			_add_effect(id, seat, "node", _as_int(target), sk["dur"], {"div": sk["div"]})
		"scorch":
			var ei := _as_int(target)
			_add_effect(id, seat, "edge", ei, sk["dur"], {"left": float(sk["cap_shown"]) * Rules.SCALE, "kills": 0.0})
			ev["affects"] = _deck_seats(seat, ei)
		"mire":
			var ei := _as_int(target)
			_drop_effects("edge", ei, id)
			_add_effect(id, seat, "edge", ei, sk["dur"], {"slow": sk["slow"]})
			ev["affects"] = _deck_seats(seat, ei)
		"anchor":
			var ei := _as_int(target)
			var held = anchor_state(ei)
			_add_effect(id, seat, "edge", ei, sk["dur"], {"open": held if held != null else _edge_open(ei), "cannon_mult": sk["cannon_mult"]})
		"demolish":
			var ei := _as_int(target)
			_add_effect(id, seat, "edge", ei, sk["warn"], {"phase": "warning"})
			ev["affects"] = _deck_seats(seat, ei)
		"bypass":
			_add_effect(id, seat, "relay", _as_int(target), sk["dur"])
			ev["affects"] = _hostile_list(seat, [nodes[_as_int(target)]["owner"]])
		"relay_hack":
			var rt := _relay_target(target)
			var n: Dictionary = nodes[rt[0]]
			if rt[1] == "jam":
				n["relay_cd"] = maxf(n["relay_cd"], 0.0) + float(sk["jam"])
				_add_effect(id, seat, "relay", n["id"], n["relay_cd"], {"mode": "jam"})
				if n["relay"] == "launcher":              # RELAYS 3.0 round 3: jamming a launcher scrambles it at once
					launcher_misfire(n["id"], seat)
			else:
				_fire_relay_by(n, seat)
				_add_effect(id, seat, "relay", n["id"], Rules.RELAY_WARNING, {"mode": "fire"})
			ev["affects"] = _hostile_list(seat, [n["owner"]])
		"ghost_line":
			var src := _as_int(target[0])
			var count := floorf(nodes[src]["units"] * _ghost_fraction(target))
			var g := _spawn_decoy(seat, src, _as_int(target[1]), count, false)
			ev["hid"] = g.get("id", -1)
			ev["private"] = seat                         # nobody else may learn it is a ghost
		"echo_split":
			var hids := []
			for p in _echo_plan(seat):
				var g := _spawn_decoy(seat, p[0], p[1], p[2], true)
				if not g.is_empty():
					hids.append(g["id"])
			ev["count"] = hids.size()
			ev["affects"] = _hostile_list(seat, factions.keys())
			ev["private"] = seat                         # POWERS (0.22.2): nobody else may learn the new lines are echoes
			fx_events.append({"type": "ghosts", "seat": seat, "hids": hids, "private": seat})
		"overdrive":
			_add_effect(id, seat, "seat", seat, sk["dur"], {"mult": sk["mult"], "door": sk.get("door", 1.0), "fires": int(sk["fires"]), "fired": []})
			ev["affects"] = _hostile_list(seat, factions.keys())
		"superbloom":
			var left: float = float(sk["cap_shown"]) * Rules.SCALE if Rules.SUPERBLOOM_MODE == "cap" and float(sk["cap_shown"]) > 0.0 else -1.0
			_add_effect(id, seat, "seat", seat, sk["dur"], {"mult": sk["mult"], "left": left, "stack": sk.get("stack", false)})
		"core_meltdown":                               # POWERS (0.22.2): armed now, goes off on arrival (_step_armed)
			var hm := _horde(_as_int(target))
			var goal: Dictionary = nodes[line_goal(hm)]
			ev["affects"] = _hostile_list(seat, [goal["owner"]])
			hm["armed"] = true
		"relay_aegis":
			_aegis(seat, _as_int(target))
		"quake", "sever", "backwash", "sinkhole", "fog", "portal", "evac":
			_power_cast(seat, id, target, ev)
	if slot == "ultimate":
		ult_charge[seat] = 0.0
		ult_since[seat] = 0.0
	else:
		skill_cd[seat][slot] = float(sk["cd"])
	_cast_done(ev)
	if id == "core_meltdown":
		_step_armed()                                    # POWERS: a line already at its target goes off at once
	return true


func _cast_done(ev: Dictionary) -> void:
	fx_events.append(ev)
	var tel := ev.duplicate()
	tel.erase("pos")
	tel["t"] = time
	events.append(tel)


func targets_for(seat: String, slot: String) -> Array:
	## Every target cast_check accepts right now, for the targeting UI (call it on a tap, not per frame).
	var id := skill_id(seat, slot)
	if not Rules.SKILLS.has(id):
		return []
	var kind: String = Rules.SKILLS[id]["target"]
	if slot == "ultimate" and id == "overdrive" and overdrive_left(seat) > 0:
		kind = "relay"
	var cands := []
	match kind:
		"own_line":
			for h in hordes:
				if h["owner"] == seat:
					cands.append(h["id"])
		"own_vat", "own_node":
			for n in nodes:
				if n["owner"] == seat:
					cands.append(n["id"])
		"deck", "fixed_deck":
			cands = range(edges.size())
		"relay", "enemy_relay":
			for n in nodes:
				if n["relay"] != "":
					cands.append(n["id"])
		"own_platform", "enemy_structure", "point", "enemy_node":   # POWERS
			for n in nodes:
				cands.append(n["id"])
		"node_pair":                                   # POWERS (Portal): the entrances; then portal_exits(entrance)
			var out := []
			if cast_check(seat, slot, [-1, -1]) == "Pick an entrance":
				for n in nodes:
					if not collapsed.get(n["id"], false) and _portal_exit(n["id"]) < 0 and not portal_exits(n["id"]).is_empty():
						out.append(n["id"])
			return out
		"vat_to_node":
			var out := []
			if cast_check(seat, slot, [-1, -1]) == "Start from one of your nodes":   # slot ready: list the sources
				for n in nodes:
					if n["owner"] == seat and not collapsed.get(n["id"], false) and floorf(n["units"] * _ghost_fraction(null)) >= 1.0:
						out.append(n["id"])
			return out
		_:
			return [null] if cast_check(seat, slot, null) == "" else []
	if kind == "enemy_relay":                         # fire where it can, else offer the jam
		var out := []
		for c in cands:
			if cast_check(seat, slot, c) == "":
				out.append(c)
			elif cast_check(seat, slot, [c, "jam"]) == "":
				out.append([c, "jam"])
		return out
	return cands.filter(func(t): return cast_check(seat, slot, t) == "")


# ------------------------------------------------------------------ effects over time
func _add_effect(id: String, seat: String, on: String, target, dur: float, extra := {}) -> Dictionary:
	var e := {"id": id, "seat": seat, "on": on, "target": target, "t": float(dur), "dur": float(dur)}
	e.merge(extra)
	effects.append(e)
	_index_effects()
	return e


func _drop_effects(on: String, target, id: String) -> void:
	## A recast on the same target refreshes the effect instead of stacking it.
	var before := effects.size()
	effects = effects.filter(func(e): return not (e["on"] == on and e["target"] == target and e["id"] == id))
	if effects.size() != before:
		_index_effects()


func _step_skills(dt: float) -> void:
	for seat in skill_cd:
		var cd: Dictionary = skill_cd[seat]
		for k in cd:
			if cd[k] > 0.0:
				cd[k] = maxf(0.0, cd[k] - dt)
	if effects.is_empty():
		return
	var ended := []
	for e in effects:
		e["t"] = float(e["t"]) - dt
		if e["id"] == "scorch":
			_burn(e, dt)
		if e.get("phase", "") == "down" and e["on"] == "edge":   # POWERS: Demolish / Quake / Sever, the longest wins
			var t0: float = demolished.get(e["target"], 0.0) if _down_seen.has(e["target"]) else 0.0
			demolished[e["target"]] = maxf(t0, float(e["t"]))
			_down_seen[e["target"]] = true
		if float(e["t"]) <= 0.0 or (e["on"] == "horde" and _horde(e["target"]).is_empty()):
			ended.append(e)
	_down_seen.clear()
	for e in ended:
		_end_effect(e)


func _end_effect(e: Dictionary) -> void:
	effects = effects.filter(func(x): return not is_same(x, e))
	_index_effects()
	fx_events.append({"type": "skill_end", "id": e["id"], "seat": e["seat"], "on": e["on"], "target": e["target"]})
	events.append({"t": time, "type": "skill_end", "id": e["id"], "seat": e["seat"], "kills": e.get("kills", 0.0)})
	match e["id"]:
		"demolish", "quake", "sever":                  # POWERS: one deck-drop path for all three
			if e["on"] == "edge":
				_deck_drop_end(e)
		"portal":
			_portal_end(e)
		"anchor", "relay_aegis":
			if e["on"] == "edge":
				_settle_edge(e["target"], bool(e["open"]))
		"bypass":
			_settle_bypass(e["target"])


func _settle_edge(ei: int, was_open: bool) -> void:
	## An anchor ends: a relay deck no longer where its relay says goes now; its riders fall (_settle).
	var ctrl: int = edge_controller.get(ei, -1)
	if ctrl < 0 or anchor_state(ei) != null:
		return
	if was_open and not _edge_open(ei):
		_settle(nodes[ctrl], [ei])


func _settle_bypass(relay_id: int) -> void:
	var n: Dictionary = nodes[relay_id]
	var closing := []
	for i in controlled_edges(relay_id):
		if anchor_state(i) == null and not i in n["moving_edges"] and not _edge_open(i) and not collapsed.get(edges[i]["a"], false) \
				and not collapsed.get(edges[i]["b"], false):
			closing.append(i)
	if not closing.is_empty():
		_settle(n, closing)


func _settle(n: Dictionary, closing: Array) -> void:
	## Bypass / Anchor over: the decks that go away drop everything on them at once (Daniele, 0.18.7: every
	## relay kind drops its riders, no "carried in"; a rotation flings them as its turn does).
	_relay_drop(n, closing, 0.0)                          # the same fate as a relay's own tick
	fx_events.append({"type": "relay_settle", "node": n["id"], "closing": closing})


func _burn(e: Dictionary, dt: float) -> void:
	## Scorch: every enemy line on the deck loses `rate` of the units it has on it per second, up to the
	## cast's total (Alpha 11: 25 HP/s per unit, 1000 HP).
	var ei: int = e["target"]
	var rate: float = Rules.SKILLS["scorch"]["rate"]
	for h in hordes.duplicate():
		if float(e["left"]) <= 0.0:
			return
		if allied(h["owner"], e["seat"]) or h["units"] <= 0.0:
			continue
		var on := 0.0
		for sp in h["spans"]:
			if sp["edge"] == ei:
				on += _overlap(h, sp["s0"], sp["s1"])
		if on <= 0.0:
			continue
		var units_on: float = h["units"] * clampf(on / maxf(chain_length(h), 0.001), 0.0, 1.0)
		var loss: float = minf(minf(rate * units_on * dt / stat(h["owner"], "health"), float(e["left"])), h["units"])
		e["left"] = float(e["left"]) - loss
		h["units"] -= loss
		if not h.get("decoy", false):
			combat_losses[h["owner"]] = combat_losses.get(h["owner"], 0.0) + loss
			_credit(e["seat"], h["owner"], loss)
			e["kills"] = float(e["kills"]) + loss
		if h["units"] <= 0.0 and not h["streaming"]:
			_kill_horde(h, "scorch")


func _capture_effects(n: Dictionary, seat: String) -> void:
	## A node changes hands: the old owner's protection on it ends; an echo jam ends if its caster's side took it.
	if _fx_node.is_empty() or not _fx_node.has(n["id"]):
		return
	var id: int = n["id"]
	effects = effects.filter(func(e):
		if e["on"] != "node" or e["target"] != id:
			return true
		if e["id"] == "pivot":                          # whoever takes it: it is a vat again
			return false
		if e["id"] in ["spore_burst", "fortify", "relay_aegis"]:
			return allied(e["seat"], seat)
		if e["id"] == "echo_split":
			return not allied(e["seat"], seat)
		return true)
	_index_effects()


# ------------------------------------------------------------------ skill effects that act at once
func _meltdown(seat: String, h: Dictionary) -> void:
	## Core Meltdown (sec5.2): sacrifice share of the line (at least min_shown, no upper cap); each unit
	## sacrificed kills kills_per defenders (cap_shown at most; Fortify / Aegis divide it); a garrison at zero
	## -> the rest of the line captures. No charge from any of it.
	var sk: Dictionary = Rules.SKILLS["core_meltdown"]
	var n: Dictionary = nodes[h["target"]]
	var sac: float = minf(h["units"], maxf(h["units"] * float(sk["share"]), float(sk["min_shown"]) * Rules.SCALE))
	h["units"] -= sac
	combat_losses[seat] = combat_losses.get(seat, 0.0) + sac
	var total: float = float(n["units"])
	var kills: float = minf(minf(sac * float(sk["kills_per"]), float(sk["cap_shown"]) * Rules.SCALE) / garrison_div(n), total)
	var frac: float = kills / total if total > 0.0001 else 0.0
	var own_killed: float = float(n["units"]) * frac
	n["units"] = maxf(0.0, float(n["units"]) - own_killed)
	if n["owner"] != "":
		combat_losses[n["owner"]] = combat_losses.get(n["owner"], 0.0) + own_killed
	var took := false
	if float(n["units"]) <= 0.0001:
		n["units"] = 0.0
		var rest: float = h["units"]
		if rest > 0.0:
			if h["streaming"]:
				_end_streaming(nodes[h["route"][0]], "done")    # what never left stays in the vat
			hordes.erase(h)
			var old: String = n["owner"]
			_capture(n, seat, rest)
			events.append({"t": time, "type": "capture", "node": n["id"], "seat": seat, "from": old})
			captured.emit(n["id"], seat, old)
			took = true
	if not took and h["units"] <= 0.0 and h in hordes:
		_kill_horde(h, "meltdown")
	fx_events.append({"type": "meltdown", "node": n["id"], "seat": seat, "hid": h["id"], "sacrificed": Rules.shown(sac),
			"killed": Rules.shown(kills), "captured": took})
	events.append({"t": time, "type": "meltdown", "node": n["id"], "seat": seat, "sacrificed": sac, "killed": kills, "captured": took})


func _aegis(seat: String, id: int) -> void:
	## Halo: the node and its adjacent own nodes (over open decks) are shielded and their vats become Gookets; the
	## decks between them are anchored and the relays among them locked, for `dur` seconds.
	var sk: Dictionary = Rules.SKILLS["relay_aegis"]
	var group := [id]
	var ring := [id]
	for _r in range(int(sk.get("rings", 1))):          # ULTIMATES REWORK: "rings" bridges out over open decks
		var next := []
		for c in ring:
			for link in adj[c]:
				var nb: int = link[0]
				if nodes[nb]["owner"] == seat and not collapsed.get(nb, false) and is_edge_open(link[1]) and not nb in group:
					group.append(nb)
					next.append(nb)
		ring = next
	for g in group:
		_drop_effects("node", g, "relay_aegis")
		_add_effect("relay_aegis", seat, "node", g, sk["dur"], {"div": sk["div"], "center": id})
		if can_turn(nodes[g]) == "":                       # HALO (12-28): the own vats in it are Gookets for its time
			_turn(nodes[g], sk["dur"])
	for ei in range(edges.size()):
		var e: Dictionary = edges[ei]
		if e["plaza"] or not (e["a"] in group and e["b"] in group) or _deck_moving(ei):
			continue
		var held = anchor_state(ei)
		_add_effect("relay_aegis", seat, "edge", ei, sk["dur"], {"open": held if held != null else _edge_open(ei), "center": id})


# ------------------------------------------------------------------ decoys (Ghost Line, Echo Split)
func _spawn_decoy(seat: String, src: int, dst: int, count: float, echo: bool) -> Dictionary:
	var route := find_route(src, dst)
	if route.size() < 2 or count < 1.0:
		return {}
	var h := _new_horde(seat, count, route)            # looks like any send: streams out, same fields
	h["decoy"] = true
	h["ghost_left"] = count
	if echo:
		h["echo"] = true
	hordes.append(h)
	return h


func _echo_plan(seat: String) -> Array:
	## [[source, destination, units]] for Echo Split: the biggest own lines on the move (echoes at most), each
	## echoed from its own source toward the enemy node nearest its target (another route).
	var lines := hordes.filter(func(h): return h["owner"] == seat and not h.get("decoy", false) and h["state"] in ["move", "fight"] \
			and not h.get("retreat", false) and h["units"] >= 1.0)
	lines.sort_custom(func(a, b): return a["units"] > b["units"])
	var out := []
	for h in lines:
		if out.size() >= int(Rules.SKILLS["echo_split"]["echoes"]):
			break
		var src: int = h["route"][0]
		if nodes[src]["owner"] != seat or collapsed.get(src, false):
			continue
		var tp: Vector3 = nodes[h["target"]]["pos"]
		var cands := nodes.filter(func(n): return n["id"] != h["target"] and n["id"] != src and not collapsed.get(n["id"], false) \
				and n["owner"] != "" and not allied(n["owner"], seat))
		cands.sort_custom(func(a, b): return (a["pos"] as Vector3).distance_to(tp) < (b["pos"] as Vector3).distance_to(tp))
		for n in cands:
			if find_route(src, n["id"]).size() >= 2:
				out.append([src, n["id"], floorf(h["units"])])
				break
	return out


func _emit_decoys(dt: float) -> void:
	## A decoy streams out of its vat at the door rate like a real order (without touching the vat).
	for h in hordes:
		if not h.get("decoy", false) or float(h.get("ghost_left", 0.0)) <= 0.0:
			continue
		var src: Dictionary = nodes[h["route"][0]]
		if src["owner"] != h["owner"] or collapsed.get(src["id"], false):
			_decoy_done_streaming(h)
			continue
		var x: float = minf(h["ghost_left"], Rules.exit_rate() * dt)
		h["units"] += x
		h["ghost_left"] -= x
		h["ghost_sent"] = float(h.get("ghost_sent", 0.0)) + x   # POWERS: visible_units() takes it off the source for rivals
		if h["ghost_left"] <= 0.001:
			_decoy_done_streaming(h)


func _decoy_done_streaming(h: Dictionary) -> void:
	h["ghost_left"] = 0.0
	if h["streaming"]:
		h["streaming"] = false
		h["ordered"] = h["units"]
		h["start_units"] = maxf(h["units"], 1.0)


func _decoy_arrive(n: Dictionary, h: Dictionary) -> void:
	## A decoy pours in and vanishes: nothing reinforces, nothing attacks. An echo landing on an enemy node
	## jams its vat and cannon (Echo Split's payload, Alpha 11 Hostile Takeover).
	if h.get("landed", false):
		return
	h["landed"] = true
	if h.get("echo", false) and n["owner"] != "" and not allied(n["owner"], h["owner"]) and not collapsed.get(n["id"], false):
		_drop_effects("node", n["id"], "echo_split")
		_add_effect("echo_split", h["owner"], "node", n["id"], Rules.SKILLS["echo_split"]["disrupt"])
		fx_events.append({"type": "disrupt", "node": n["id"], "seat": h["owner"]})
		events.append({"t": time, "type": "disrupt", "node": n["id"], "seat": h["owner"], "victim": n["owner"]})
	fx_events.append({"type": "ghost_end", "hid": h["id"], "seat": h["owner"], "why": "landed", "node": n["id"]})


func _step_decoys() -> void:
	_pop_decoys()


func _pop_decoys() -> void:
	for g in _popped:
		if g in hordes:
			fx_events.append({"type": "ghost_end", "hid": g["id"], "seat": g["owner"], "why": "contact"})
			_kill_horde(g, "ghost")
	_popped = []


# ------------------------------------------------------------------ helpers for events
func _hostile_list(seat: String, seats: Array) -> Array:
	var out := []
	for s in seats:
		if str(s) != "" and not allied(str(s), seat) and not str(s) in out:
			out.append(str(s))
	return out


func _deck_seats(seat: String, ei: int) -> Array:
	## Hostile seats a deck skill touches: the owners of its ends and of the lines on it.
	var seats := [nodes[edges[ei]["a"]]["owner"], nodes[edges[ei]["b"]]["owner"]]
	for h in hordes:
		for sp in h["spans"]:
			if sp["edge"] == ei and _overlap(h, sp["s0"], sp["s1"]) > 0.0:
				seats.append(h["owner"])
				break
	return _hostile_list(seat, seats)


func _target_pos(kind: String, target, seat: String) -> Vector3:
	match kind:
		"own_line":
			var h := _horde(_as_int(target))
			return sample(h, h["s"])[0] if not h.is_empty() else Vector3.ZERO
		"deck", "fixed_deck":
			var line := deck_line(_as_int(target))
			return (line[0] as Vector3).lerp(line[-1], 0.5) if not line.is_empty() else Vector3.ZERO
		"vat_to_node", "node_pair":
			return nodes[_as_int(target[0])]["pos"]
		"enemy_relay":
			return nodes[_relay_target(target)[0]]["pos"]
		"none":
			return nodes[homes[seat]]["pos"] if homes.has(seat) else Vector3.ZERO
	var i := _as_int(target)
	return nodes[i]["pos"] if i >= 0 and i < nodes.size() else Vector3.ZERO



# ------------------------------------------------------------------ POWERS (0.22.2)
# Daniele, 2026-09-28: "we need more powers like demolish as its very fun and very op". Spec and first numbers:
# Docs/Game Design/Ooze Syndicate 2.0/01 Rules/NEW-POWERS-2026-09-28.md (numbers in Rules.SKILLS). Every power
# is an ordinary skill: cast_check -> cast -> effects / fx events, streamed in snapshots like the others.
#   quake     map     one of the caster's OWN platforms, home included (2026-12-27; it was any platform but a home):
#                     every deck touching it (never a joint) gets a Demolish-style warning, then drops
#                     (riders fall) for SKILLS.quake.down s. Effects: "quake" on each "edge" (phase warning /
#                     down, "center"), plus one on the "node" (phase "", "edges") for the view's shake.
#   sever     map     any deck, relay decks too: a short warning, then down for SKILLS.sever.down s ("sever" on "edge").
#   backwash  map     a deck: every hostile line whose head is on it is shoved back to the lip it came from
#                     (its order stands; nothing lost). fx {"type": "backwash", "edge", "seat", "hids"}.
#   sinkhole  active  an enemy structure: a vat / Machinegoon drops a tier, a T1 or single-tier one is destroyed
#                     (never a T4; a home keeps a T1 vat). fx {"type": "sinkhole", "node", "seat", "structure",
#                     "from", "to", "destroyed"}.
#   fog       map     a node as the circle's centre: "fog" on "node" {"radius"}; fog_hides / node_hidden say what a
#                     viewer may not see (views only: the Sim and the data online are unchanged for now).
#   portal    map     [entrance, exit] within SKILLS.portal.reach bridges: "portal" on the entrance "node"
#                     {"exit"}; TWO-WAY (Daniele, 2026-09-29): either end leads to the other. A route into an end ends there (h["portal"] = {"node", "exit", "dest"});
#                     (2026-12-28: a line already pouring into an end at the cast goes through too, _portal_catch; pours_at(h))
#                     what pours in comes out of the exit as a carry line (h["carry_src"], "no_portal") walking
#                     on to "dest" - or lands at the exit when that was the goal. fx "portal_pass" {"hid",
#                     "node", "exit", "seat"} once per line. When it ends, lines still on the way walk on.
#   evac      active  an ENEMY node (Daniele, 2026-10-07: offensive): SKILLS.evac.share of its owner's garrison is
#                     forced out at once (out of the node at the cast) toward the OWNER's nearest own node not under
#                     attack, by route: the owner's line with h["evac"] and h["evac_left"] still to burst out of the
#                     door; no immunity. Refused when they have nowhere to run (nothing is ever simply deleted).
#                     fx {"type": "evac", "node", "seat" (caster), "victim", "hid", "to"}.
#   core_meltdown (the ultimate): castable from the start of the trip - h["armed"]; _step_armed sets it off
#                     within SKILLS.core_meltdown.range m of the target (or pouring in); fx "meltdown_fizzled"
#                     {"hid", "seat"} when the target turns friendly first.
# PUBLIC (views, dock, AI): deck_going(ei), line_goal(h), portal_exits(entrance), portal_of(node) -> exit or -1,
# fog_hides(pos, viewer), node_hidden(node_id, viewer), visible_units(n, viewer) (a Ghost Line's source count
# drops for rivals as if the decoy were real).
const DECK_DROPS := ["demolish", "quake", "sever"]


func line_goal(h: Dictionary) -> int:
	## Where a line is really going: its target, or past a Portal's entrance, the node it was sent to.
	return int(h["portal"]["dest"]) if h.has("portal") else int(h["target"])


func deck_going(ei: int) -> bool:
	## The deck is down or under a Demolish / Quake / Sever warning.
	if demolished.has(ei):
		return true
	for x in effects_on("edge", ei):
		if x["id"] in DECK_DROPS and x.get("phase", "") != "":
			return true
	return false


func portal_of(node_id: int) -> int:
	return _portal_exit(node_id)


func _portal_exit(node_id: int) -> int:
	## Two-way (Daniele, 2026-09-29): either end of an open Portal leads to the other.
	if _fx_node.is_empty():
		return -1
	for e in effects:
		if e["id"] != "portal":
			continue
		if int(e["target"]) == node_id:
			return int(e["exit"])
		if int(e["exit"]) == node_id:
			return int(e["target"])
	return -1


func portal_exits(entrance: int) -> Array:
	## Every node a Portal from `entrance` may open on (within SKILLS.portal.reach bridges by route).
	var out := []
	if not _node_ok(entrance):
		return out
	var reach := int(Rules.SKILLS["portal"]["reach"])
	for n in nodes:
		var id: int = n["id"]
		if id == entrance or collapsed.get(id, false):
			continue
		var r := find_route(entrance, id)
		if r.size() >= 2 and _bridges(r) <= reach:
			out.append(id)
	return out


func fog_hides(pos: Vector3, viewer: String) -> bool:
	## Is this point inside a Fog of War cast by someone outside the viewer's side?
	if _fx_node.is_empty():
		return false
	for e in effects:
		if e["id"] != "fog" or (viewer != "" and allied(str(e["seat"]), viewer)):
			continue
		var c: Vector3 = nodes[int(e["target"])]["pos"]
		if Vector2(pos.x - c.x, pos.z - c.z).length() <= float(e["radius"]):
			return true
	return false


func node_hidden(node_id: int, viewer: String) -> bool:
	return fog_hides(nodes[node_id]["pos"], viewer)


func visible_units(n: Dictionary, viewer: String) -> float:
	## The garrison count a viewer should see: the truth for its own side; for a rival, a node that sends a Ghost
	## Line (or an echo) looks as if the decoy's units had left it, as a real send would.
	var u: float = n["units"]
	if viewer == "" or n["owner"] == "" or allied(str(n["owner"]), viewer):
		return u
	for h in hordes:
		if h.get("decoy", false) and h["owner"] == n["owner"] and int(h["route"][0]) == int(n["id"]):
			u -= float(h.get("ghost_sent", 0.0))
	return maxf(u, 0.0)


# ---- checks
func _power_check(seat: String, id: String, target) -> String:
	var sk: Dictionary = Rules.SKILLS[id]
	match id:
		"quake":
			var i := _as_int(target)
			if not _node_ok(i):
				return "Pick one of your platforms"
			if nodes[i]["owner"] != seat:                  # THREE MOMENTS (2026-12-27): your own door only, home included
				return "%s only guards your own platforms" % sk["name"]
			if _quake_decks(i).is_empty():
				return "No bridge there can drop now"
		"sever":
			var ei := _as_int(target)
			if not _deck_ok(ei):
				return "Pick a bridge"
			if deck_going(ei):
				return "That bridge is already coming down"
			if anchor_state(ei) != null:
				return "That bridge is anchored"
			if _deck_moving(ei) or not is_edge_open(ei):
				return "That bridge is not there now"
		"backwash":
			var ei := _as_int(target)
			if not _deck_ok(ei):
				return "Pick a deck"
			if _backwash_lines(seat, ei).is_empty():
				return "No enemy lines on that deck"
		"sinkhole":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["owner"] == "" or allied(nodes[i]["owner"], seat):
				return "Pick an enemy structure"
			var n: Dictionary = nodes[i]
			if n["relay"] == "launcher":              # LAUNCHER TURRET (Daniele 2026-11-06): a special relay keeps its T1
				if int(n["tier"]) <= 1:
					return "A launcher never drops below T1"
			elif n["structure"] == "":
				return "Nothing to sink there"
			if (n["structure"] in ["vat", "machinegoon"] and n["tier"] >= 4) or is_special(n):   # 3.0 SPECIAL: indestructible
				return "A T4 holds its ground"
			if (n["structure"] == "vat" or turned(n)) and n["tier"] <= 1 and i in homes.values():
				return "A home keeps its vat"
		"fog":
			if not _node_ok(_as_int(target)):
				return "Pick a spot"
		"portal":
			if not target is Array or (target as Array).size() < 2:
				return "Pick an entrance and an exit"
			var a := _as_int(target[0])
			var b := _as_int(target[1])
			if not _node_ok(a):
				return "Pick an entrance"
			if _portal_exit(a) >= 0:
				return "That node already has a tunnel"
			if not _node_ok(b) or b == a:
				return "Pick an exit"
			if _portal_exit(b) >= 0:
				return "That exit already has a tunnel"
			var r := find_route(a, b)
			if r.size() < 2 or _bridges(r) > int(sk["reach"]):
				return "The exit must be within %d bridges" % int(sk["reach"])
		"evac":
			var i := _as_int(target)
			if not _node_ok(i) or nodes[i]["owner"] == "" or allied(nodes[i]["owner"], seat):
				return "Pick an enemy node"
			if floorf(nodes[i]["units"] * float(sk["share"])) < 1.0:
				return "No troops to force out"
			if _evac_route(nodes[i]["owner"], i).is_empty():
				return "They have nowhere to run"
	return ""


func _quake_decks(i: int) -> Array:
	## The decks a Quake on platform i drops: every deck touching it that is there now and not anchored.
	var out := []
	for link in adj[i]:
		var ei: int = link[1]
		if edges[ei]["plaza"] or not _deck_ok(ei) or deck_going(ei) or anchor_state(ei) != null or ei in out:
			continue
		if _deck_moving(ei) or not is_edge_open(ei):
			continue
		out.append(ei)
	return out


func _backwash_lines(seat: String, ei: int) -> Array:
	## [[horde, span]] for every hostile line whose head is on deck ei.
	var out := []
	for h in hordes:
		if allied(h["owner"], seat) or h["state"] == "absorb" or h["units"] <= 0.0:
			continue
		for sp in h["spans"]:
			if sp["edge"] == ei and h["s"] >= sp["s0"] and h["s"] <= sp["s1"]:
				out.append([h, sp])
				break
	return out


func _evac_route(seat: String, src: int) -> Array:
	## The route to the nearest own node that is not under attack nor under a Last Stand warning ([] if none).
	var best := []
	var best_t := INF
	for n in nodes:
		var id: int = n["id"]
		if id == src or n["owner"] != seat or collapsed.get(id, false) or is_warned(id) or node_under_attack(id, seat):
			continue
		var r := find_route(src, id)
		if r.size() < 2:
			continue
		var t := 0.0
		for k in range(r.size() - 1):
			t += edge_cost(_edge_index(r[k], r[k + 1])) + Rules.ROUTE_NODE_SECONDS
		if t < best_t:
			best_t = t
			best = r
	return best


# ---- casts
func _power_cast(seat: String, id: String, target, ev: Dictionary) -> void:
	var sk: Dictionary = Rules.SKILLS[id]
	match id:
		"quake":
			var i := _as_int(target)
			var decks := _quake_decks(i)
			var hit := [nodes[i]["owner"]]
			for ei in decks:
				_add_effect("quake", seat, "edge", ei, sk["warn"], {"phase": "warning", "center": i})
				hit += _deck_seats(seat, ei)
			_add_effect("quake", seat, "node", i, float(sk["warn"]) + float(sk["down"]), {"edges": decks})
			ev["edges"] = decks
			ev["affects"] = _hostile_list(seat, hit)
		"sever":
			var ei := _as_int(target)
			_add_effect("sever", seat, "edge", ei, sk["warn"], {"phase": "warning"})
			ev["affects"] = _deck_seats(seat, ei)
		"backwash":
			var ei := _as_int(target)
			var hids := []
			var hit := []
			for pair in _backwash_lines(seat, ei):
				var h: Dictionary = pair[0]
				h["s"] = maxf(float(pair[1]["s0"]), 1.0)      # the head back at the lip it came from; the order stands
				h["pour"] = false
				if h["state"] == "fight":
					h["state"] = "move"
				hids.append(h["id"])
				hit.append(h["owner"])
			ev["hids"] = hids
			ev["affects"] = _hostile_list(seat, hit)
			fx_events.append({"type": "backwash", "edge": ei, "seat": seat, "hids": hids})
		"sinkhole":
			var n: Dictionary = nodes[_as_int(target)]
			ev["affects"] = _hostile_list(seat, [n["owner"]])
			_sinkhole(seat, n)
		"fog":
			var i := _as_int(target)
			_drop_effects("node", i, "fog")
			_add_effect("fog", seat, "node", i, sk["dur"], {"radius": float(sk["radius_m"])})
			var hit := []
			for n in nodes:
				if fog_hides(n["pos"], n["owner"]) and n["owner"] != "":
					hit.append(n["owner"])
			ev["affects"] = _hostile_list(seat, hit)
		"portal":
			var a := _as_int(target[0])
			var b := _as_int(target[1])
			_add_effect("portal", seat, "node", a, sk["dur"], {"exit": b})
			ev["exit"] = b
			ev["affects"] = _hostile_list(seat, [nodes[a]["owner"], nodes[b]["owner"]])
			for h in hordes:                                 # lines already on their way through the entrance
				if h["state"] == "absorb":                 # TUNNEL 2026-12-28 (Daniele): already pouring into an end, enemy or own:
					_portal_catch(h, a, b)                 # what is left of it goes through too
					continue
				if h.get("no_portal", false) or h.has("portal") or h["state"] == "absorb" or h.get("retreat", false):
					continue
				var ahead := false                         # an end still ahead of its head (either end: two-way)
				for ns in h["node_spans"]:
					if int(ns["node"]) in [a, b] and int(ns["node"]) != int(h["route"][0]) and float(h["s"]) <= float(ns["s1"]):
						ahead = true
				if ahead:
					_reroute_keep(h, h["route"])
		"evac":                                          # offensive: the defender's troops are forced out
			var src: Dictionary = nodes[_as_int(target)]
			var victim: String = src["owner"]
			var route := _evac_route(victim, src["id"])
			var count := floorf(src["units"] * float(sk["share"]))
			src["units"] -= count                           # out of the node at once: the garrison left is what an attack meets
			var h := _new_horde(victim, count, route, {"evac": true, "evac_left": count})
			hordes.append(h)
			ev["hid"] = h["id"]
			ev["to"] = route[-1]
			ev["victim"] = victim
			ev["affects"] = _hostile_list(seat, [victim])
			fx_events.append({"type": "evac", "node": src["id"], "seat": seat, "victim": victim, "hid": h["id"], "to": route[-1]})
			events.append({"t": time, "type": "evac", "seat": seat, "victim": victim, "node": src["id"], "units": count, "to": route[-1]})


func _deck_drop_end(e: Dictionary) -> void:
	## A Demolish / Quake / Sever phase ends. Warning over: the deck goes (unless an Anchor holds it or it is gone),
	## its lines and every order across it pour off (0.18.6 waterfall). Down over: it is back when nothing else
	## keeps it down.
	var ei: int = e["target"]
	var id: String = e["id"]
	if e.get("phase", "") == "warning":
		if anchor_state(ei) != null or not _deck_ok(ei):
			fx_events.append({"type": "demolish_failed", "edge": ei, "seat": e["seat"], "id": id})
			events.append({"t": time, "type": "demolish_failed", "edge": ei, "seat": e["seat"], "id": id})
			return
		var down: float = Rules.SKILLS[id]["down"]
		var was_down := demolished.has(ei)
		demolished[ei] = maxf(float(demolished.get(ei, 0.0)), down)
		_add_effect(id, e["seat"], "edge", ei, down, {"phase": "down"})
		if not was_down:
			fx_events.append({"type": "demolish", "edge": ei, "seat": e["seat"], "id": id})
		return
	for x in effects_on("edge", ei):
		if x["id"] in DECK_DROPS and x.get("phase", "") == "down":
			return                                          # another drop still keeps it down
	demolished.erase(ei)
	fx_events.append({"type": "deck_rebuilt", "edge": ei})


func _sinkhole(seat: String, n: Dictionary) -> void:
	if is_special(n):                                       # 3.0 SPECIAL: indestructible (cast_check refuses it; a guard here)
		return
	var old: String = n["structure"]
	var from: int = n["tier"]
	if n["build_kind"] != "":                               # an upgrade in progress sinks with it
		n["build_kind"] = ""
		n["build_target"] = {}
	var destroyed := true
	if n["relay"] == "launcher":                            # LAUNCHER TURRET: one tier down (cast_check refuses a T1)
		n["tier"] = maxi(1, from - 1)
		destroyed = false
	elif old in ["vat", "machinegoon"] and from > 1:
		n["tier"] = from - 1
		destroyed = false
	else:
		n["structure"] = ""
		n["gat_until"] = 0.0
		n["shot"] = {}
		if old == "monster_hub":
			n["hub_monster"] = -1
			n["monster_ready_t"] = 0.0
	_sync_legacy(n)
	fx_events.append({"type": "sinkhole", "node": n["id"], "seat": seat, "structure": old, "from": from, "to": n["tier"],
			"destroyed": destroyed, "victim": n["owner"]})
	events.append({"t": time, "type": "sinkhole", "node": n["id"], "seat": seat, "victim": n["owner"], "structure": old,
			"from": from, "destroyed": destroyed})


func _ai_build(seat: String, f: String, picked: Dictionary) -> Dictionary:
	## An AI seat's loadout: one of Rules.AI_LOADOUTS[f] by the match seed, never one another seat of that faction has.
	var builds: Array = Rules.AI_LOADOUTS.get(f, [])
	if builds.is_empty():
		return {}
	var used: Array = picked.get(f, [])
	if used.size() >= builds.size():
		used = []                                   # (more AIs of one faction than builds: start over)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s" % [match_seed, seat])
	var free := []
	for i in range(builds.size()):
		if not i in used:
			free.append(i)
	var k: int = free[r.randi_range(0, free.size() - 1)]
	used.append(k)
	picked[f] = used
	return builds[k]


func _emit_evacs(dt: float) -> void:
	## An Evac line bursts out of the door (its units already left the node at the cast).
	for h in hordes:
		var left: float = float(h.get("evac_left", 0.0))
		if left <= 0.0:
			continue
		var x: float = minf(left, Rules.exit_rate() * door_mult(h) * dt)
		h["units"] += x
		h["evac_left"] = left - x
		if h["evac_left"] <= 0.001:
			h["evac_left"] = 0.0
			h["streaming"] = false
			h["ordered"] = h["units"]
			h["start_units"] = maxf(h["units"], 1.0)


func _step_armed() -> void:
	## Core Meltdown armed at the start of the trip: it goes off once the head is within range of the target (or
	## pouring in); a target that turned friendly or dropped wastes it.
	for h in hordes.duplicate():
		if not h.get("armed", false) or not (h in hordes) or h.has("portal"):
			continue
		var n: Dictionary = nodes[h["target"]]
		if allied(n["owner"], h["owner"]) or collapsed.get(n["id"], false) or h.get("retreat", false):
			h.erase("armed")
			fx_events.append({"type": "meltdown_fizzled", "hid": h["id"], "seat": h["owner"]})
			events.append({"t": time, "type": "meltdown_fizzled", "seat": h["owner"]})
			continue
		if h["state"] == "absorb" or float(h["L"]) - float(h["s"]) <= float(Rules.SKILLS["core_meltdown"]["range"]):
			h.erase("armed")
			_meltdown(h["owner"], h)


# ---- Portal
func _portal_catch(h: Dictionary, a: int, b: int) -> void:
	## A Tunnel opens on the node this line is pouring into: from now on its units land at the other end (_portal_carry), as an attack or a
	## reinforcement there. What has landed stays landed. A retreating line goes on as it is, and so does one an older, closed Tunnel
	## still carries on to a goal further away.
	var at: int = h["target"]
	if h.get("retreat", false) or not at in [a, b] or (h.has("portal") and not int(h["portal"]["dest"]) in [at, int(h["portal"]["exit"])]):
		return
	h["portal"] = {"node": at, "exit": b if at == a else a, "dest": at}
	h.erase("carry_id")
	h["thru"] = 0.0


func pours_at(h: Dictionary) -> int:
	## Where a pouring line's units land now: its target, or a Tunnel's exit (-1 = they walk on from there as a new line).
	var at: int = h["target"]
	if not h.has("portal") or at != int(h["portal"]["node"]) or collapsed.get(int(h["portal"]["exit"]), false):
		return at
	if h.has("carry_id"):
		return -1
	return int(h["portal"]["exit"])


func _portal_cut(h: Dictionary, route: Array) -> Array:
	## A route into a Portal's entrance ends there; h["portal"] remembers the exit and where the line is going.
	var dest: int = route[-1]
	if h.has("portal") and dest == int(h["portal"]["node"]):
		dest = int(h["portal"]["dest"])                     # (a reroute toward the entrance keeps the real goal)
	h.erase("portal")
	for i in range(1, route.size()):
		var x := _portal_exit(route[i])
		if x >= 0:
			h["portal"] = {"node": route[i], "exit": x, "dest": dest}
			return route.slice(0, i + 1)
	return route


func _reroute_keep(h: Dictionary, route: Array) -> void:
	## A new route with the same start and the same path so far (the line keeps its place and its view state).
	var keep := {}
	for k in ["fcut", "pour", "pour_lip", "pour_k"]:
		keep[k] = h.get(k)
	_set_route(h, route)
	for k in keep:
		if keep[k] != null:
			h[k] = keep[k]
	if h["s"] >= h["L"]:
		h["s"] = h["L"]
		h["state"] = "absorb"


func _portal_carry(n: Dictionary, h: Dictionary, x: float) -> void:
	## Units pouring into a Portal's entrance come out of its exit: a carry line toward the line's goal, or they
	## land at the exit when that was the goal (or the way on is cut).
	var p: Dictionary = h["portal"]
	var ex: int = int(p["exit"])
	var dest: int = int(p["dest"])
	if collapsed.get(ex, false):
		h.erase("portal")                                   # the exit is gone: they land at the entrance
		_arrive(n, h, x)
		return
	h["thru"] = float(h.get("thru", 0.0)) + x             # (the view's bodies at the exit: TunnelOut)
	if not p.get("passed", false):
		p["passed"] = true
		fx_events.append({"type": "portal_pass", "hid": h["id"], "node": n["id"], "exit": ex, "seat": h["owner"]})
	var c := _horde(int(h.get("carry_id", -1)))
	if c.is_empty():
		var route := [] if dest == ex or dest == int(p["node"]) else find_route(ex, dest)
		if route.size() < 2:
			_arrive(nodes[ex], h, x)                        # the exit was the goal: they land there
			return
		var extra := {"no_portal": true, "carry_src": h["id"]}
		for k in ["decoy", "echo"]:
			if h.get(k, false):
				extra[k] = true
		c = _new_horde(h["owner"], h["units"] + x, route, extra)
		if h.get("armed", false):
			c["armed"] = true
			h.erase("armed")
		hordes.append(c)
		h["carry_id"] = c["id"]
	c["units"] += x


func _step_portals() -> void:
	for c in hordes.duplicate():
		if not c.has("carry_src") or not c["streaming"] or not _horde(int(c["carry_src"])).is_empty():
			continue
		c.erase("carry_src")                                # everything went through: a finished order
		c["streaming"] = false
		c["ordered"] = c["units"]
		c["start_units"] = maxf(c["units"], 1.0)
		if c["units"] <= 0.0:
			hordes.erase(c)


func _portal_end(e: Dictionary) -> void:
	## The portal closes: lines still on their way to the entrance walk on to their goal; one pouring through
	## finishes going through.
	var ends := [int(e["target"]), int(e["exit"])]
	for h in hordes.duplicate():
		if not h.has("portal") or not int(h["portal"]["node"]) in ends or h["state"] == "absorb":
			continue
		var a: int = int(h["portal"]["node"])
		var dest: int = int(h["portal"]["dest"])
		var rest := find_route(a, dest) if dest != a else []
		if rest.size() < 2:
			h.erase("portal")
			continue
		_reroute_keep(h, (h["route"] as Array) + rest.slice(1))


# ------------------------------------------------------------------ RELAYS 3.0 PROTOTYPES (test maps only)
# 01 Rules/RELAYS-3.0-PROTOTYPES.md (spec v1, 2026-10-27), map schema 01 Rules/relays-proto-schema.md, numbers
# Rules.RELAYS_PROTO. Five relay-like kinds that exist only where a map uses them (the P test maps): the common relay
# rules hold (owner fires, RELAY_WARNING with a ghost, the motion, the kind's cooldown); what the motion does is here.
#   ferry     (round 2) a moving bridge on a clock (ferry_phase); never fired, relay_index stays 0
#   conveyor  relay_index 0 = flow A->B, 1 = B->A; "moving" = the 1.4 s flip (no flow)
#   launcher  relay_index stays 0; "moving" = ARMED (own lines entering the node are thrown at proto.target); round 2:
#             the aim steps through proto.targets every RELAYS_PROTO.launcher.cycle s, a fire locks it into proto.target
#   lift      relay_index = the platform's level; a switch whose decks are tagged by level (+ the riders rule)
#   tilt      relay_index = the NEXT exit (proto.exits); round 2: "moving" = tipped for RELAYS_PROTO.tilt.hold s, every
#             line on the platform meanwhile slides out that exit
var _ferry_edges := {}               # ferry deck edge index -> its ferry node id
var _conv_edges := {}                # conveyor deck edge index -> its conveyor node id
var _conv_pieces := {}               # round R (Daniele 2026-11-05: "speed / slow can be curves"): a curve junction whose two decks are
                                     # speed decks of one relay (or two plain belts) -> true; a line crossing it is pushed like on the decks
var flights: Array = []              # launcher throws in the air: {seat, faction, units, left, from, to, t0, land, end}
var _ferry_tally := {}               # horde id -> {node, edge, seat, ok, fell, shown} (the FERRY n / m CROSSED readout)
var _att_mult := 1.0                 # round 3: the arriving line's TILT attack multiplier while _land_classic runs
var _belt_edges := {}                # round 3: a plain belt deck (no relay) -> 0 flowing A -> B (its from -> to), 1 B -> A
var _ferry_groups := {}              # round R: 3-position ferry group -> {decks: {pos: edge}, seq: [pos ...]}
var _ferry_plain := {}               # round 3: a plain moving-bridge deck (no relay; _ferry_edges -1) -> its clock record


func _setup_proto() -> void:
	_ferry_edges = {}
	_conv_edges = {}
	_belt_edges = {}
	_ferry_plain = {}
	_ferry_groups = {}
	flights = []
	_ferry_tally = {}
	for i in edge_controller:
		match str(edges[i].get("proto", "")):
			"ferry":
				_ferry_edges[i] = edge_controller[i]
			"conveyor":
				_conv_edges[i] = edge_controller[i]
	for i in range(edges.size()):                     # round 3: the same decks as map pieces on their own (no relay)
		if edge_controller.has(i):
			continue
		match str(edges[i].get("proto", "")):
			"conveyor":
				_belt_edges[i] = 1 if str(edges[i].get("belt", "AB")) == "BA" else 0
			"ferry":
				_ferry_edges[i] = -1
				_ferry_plain[i] = {"start": 0.5 if str((edges[i]["ferry"] as Dictionary).get("dock", "A")) == "B" else 0.0}
				var fd: Dictionary = edges[i]["ferry"]
				if fd.has("group"):                       # round R: one ferry over 2-3 bridges (up / mid / down)
					var g := str(fd["group"])
					if not _ferry_groups.has(g):
						_ferry_groups[g] = {"decks": {}}
					_ferry_groups[g]["decks"][int(fd.get("pos", 0))] = i
					_ferry_plain[i]["group"] = g
					_ferry_plain[i]["pos"] = int(fd.get("pos", 0))
	_conv_pieces = {}
	for n in nodes:                                   # round R: a curve (or a Crossing lane) between two speed decks of one relay is part of the lane
		var jn := str(n.get("junction", ""))
		if str(n.get("node_kind", "")) != "junction" or not (jn.begins_with("Curve_") or jn == "Crossing"):
			continue                                  # (a Crossing lane too: R-09 / R-12 run speed lanes / belts over it)
		var es := []
		for i in range(edges.size()):
			if edges[i]["a"] == n["id"] or edges[i]["b"] == n["id"]:
				es.append(i)
		if es.size() != 2:
			continue
		if _conv_edges.has(es[0]) and _conv_edges.has(es[1]) and int(_conv_edges[es[0]]) == int(_conv_edges[es[1]]):
			_conv_pieces[n["id"]] = true
		elif _belt_edges.has(es[0]) and _belt_edges.has(es[1]):
			_conv_pieces[n["id"]] = true
	for g in _ferry_groups:                           # the hull's lane order: 0 1 2 1 0 ... (0 1 0 for two bridges)
		var ps: Array = (_ferry_groups[g]["decks"] as Dictionary).keys()
		ps.sort()
		var seq: Array = ps.duplicate()
		for k in range(ps.size() - 2, 0, -1):
			seq.append(ps[k])
		_ferry_groups[g]["seq"] = seq
	for n in nodes:
		var k: String = n["relay"]
		if not Rules.is_proto(k):
			continue
		var p: Dictionary = n["proto"]
		var mine: Array = controlled_edges(n["id"])
		for i in mine:
			if str(edges[i]["proto"]) != k:
				push_warning("RELAYS 3.0: deck %d names relay %d (%s) but is tagged %s" % [i, n["id"], k, edges[i]["proto"]])
		match k:
			"ferry":
				n["relay_index"] = 0                      # round 2: a clock, not a state (dock B starts half a cycle on)
				p["start"] = 0.5 if str(p.get("dock", "A")) == "B" else 0.0
				if mine.size() != 1:
					push_warning("RELAYS 3.0: ferry %d drives %d decks (wants exactly 1)" % [n["id"], mine.size()])
			"conveyor":
				n["relay_index"] = 1 if str(p.get("dir", "AB")) == "BA" else 0
				if int(p.get("link", -1)) >= 0 and int(p["link"]) < nodes.size():   # round R (Daniele 2026-11-05, R-13: "another
					(nodes[int(p["link"])]["proto"] as Dictionary)["link"] = n["id"]   # speed relay controlling the SAME
																		# speed / slow"): two linked relays share one state
			"lift":
				n["relay_index"] = clampi(int(p.get("level", 0)), 0, 1)   # p.base -1: a lowered lift (levels -1 / 0)
			"tilt":
				var ex := []
				for x in p.get("exits", []):
					if _edge_index(n["id"], int(x)) >= 0 and not int(x) in ex:
						ex.append(int(x))
				if ex.size() < 2 or ex.size() > 4:
					push_warning("RELAYS 3.0: tilt %d has %d usable exits (wants 2-4)" % [n["id"], ex.size()])
				p["exits"] = ex
			"launcher":
				p["target"] = int(p.get("target", -1))
				if p["target"] < 0 or p["target"] >= nodes.size():
					push_warning("RELAYS 3.0: launcher %d has no target" % n["id"])
					p["target"] = -1
				p["targets"] = _launcher_targets(n)
				p["aim0"] = maxi(0, (p["targets"] as Array).find(p["target"]))
				p["aim_t0"] = 0.0


func _proto_states(n: Dictionary) -> Array:
	match str(n["relay"]):
		"ferry":
			return ["fA", "fB"]
		"conveyor":
			return ["cAB", "cBA"]
		"lift":
			return ["l0", "l1"]
		"tilt":
			var out := []
			for k in range((n["proto"].get("exits", []) as Array).size()):
				out.append("t%d" % (k % 4))
			return out
	return ["pad"]                                        # launcher: one state, the arm is its phase


func _proto_edge_open(ei: int) -> bool:
	var ctrl: int = edge_controller.get(ei, -1)
	if ctrl < 0:
		return true
	var n: Dictionary = nodes[ctrl]
	match str(edges[ei]["proto"]):
		"ferry":                                          # round 2: a fixed path - routes always count it (ferry_out drops)
			return true
		"lift":
			if ei in n["moving_edges"]:
				return false
			var held = anchor_state(ei)                  # Anchor / Relay Aegis / Bypass hold a lift like a switch
			if held != null:
				return held
			if is_bypassed(ctrl):
				return true
			return _edge_open_at(ei, n["relay_index"])
	return true


func _platform_range(h: Dictionary, id: int) -> Array:
	## [s0, s1] of the horde's path on node `id`'s platform (the line leaving it, crossing it, or arriving at it), or [].
	var route: Array = h["route"]
	var spans: Array = h["spans"]
	if spans.is_empty():
		return []
	if int(route[0]) == id:
		return [0.0, float(spans[0]["s0"])]
	for ns in h["node_spans"]:
		if int(ns["node"]) == id:
			return [float(ns["s0"]), float(ns["s1"])]
	if int(route[-1]) == id:
		return [float(spans[-1]["s1"]), float(h["L"])]
	return []


func _proto_begin_move(n: Dictionary, old_index: int, new_index: int) -> void:
	## The tick of a ferry / conveyor / launcher / tilt: nothing closes, nothing falls (the ferry's gap is its phase).
	var k: String = n["relay"]
	var cfg: Dictionary = Rules.RELAYS_PROTO[k]
	match k:
		"conveyor":
			n["relay_move"] = float(cfg["move"])
		"launcher":
			n["relay_move"] = launcher_load_s(n)          # LAUNCHER TURRET: loading lasts 2 / 4 / 6 s at most
			n["load"] = {}
			if n.has("misfire_next"):                     # round 3: a rival fired it - it misfires instead of arming
				n["relay_move"] = float(cfg["misfire"])
				_misfire_start(n, str(n["misfire_next"]))
		"tilt":
			n["relay_move"] = float(cfg["hold"])          # round 2: it stays tipped (the tip itself is cfg.move in the view)
			var exits: Array = n["proto"].get("exits", [])
			n["tilt_exit"] = int(exits[old_index % exits.size()]) if not exits.is_empty() else -1
			_tilt_slide(n, int(n["tilt_exit"]))
	n["relay_index"] = new_index
	var lk := int((n["proto"] as Dictionary).get("link", -1))
	if lk >= 0 and lk < nodes.size():                 # a linked speed relay (R-13): its twin flips with it and waits too
		var o: Dictionary = nodes[lk]
		o["relay_index"] = new_index
		if o["relay_phase"] == "warning":
			o["relay_phase"] = ""                      # (its own pending flip would undo this one)
		o["relay_cd"] = maxf(float(o["relay_cd"]), float(n["relay_move"]) + Rules.relay_cooldown(k))
	n["moving_edges"] = []
	n["relay_anim"] = {"delta": 0.0, "closing": [], "opening": [], "pairs": {}, "progress": 0.0, "from": old_index, "to": new_index}
	n["relay_phase"] = "moving"
	n["relay_t"] = n["relay_move"]
	events.append({"t": time, "type": "relay_tick", "node": n["id"], "seat": n["owner"], "index": new_index})
	fx_events.append({"type": "relay_tick", "node": n["id"]})


# FERRY (round 2, Daniele 2026-11-01: "a fixed path where the bridge keeps moving, so if you send 50 troops only ~25
# survive"): the gap's deck slides sideways out of line and back on a clock nobody controls - in line `open` s, `slide`
# out to one side, `away`, `slide` back, in line again, then out to the other side. Routes always count it; the moment it
# starts to slide out whatever is on it falls, and a line reaching the lip while it is out pours into the void (the
# missing-deck rule, _check_missing_decks). `open` is worked out per gap: open - crossing = survive x the half cycle.
func _ferry_rec(ei: int) -> Dictionary:
	## The clock record of moving-bridge deck `ei`: its relay node's proto, or (round 3) the plain piece's own.
	var id: int = int(_ferry_edges.get(ei, -1))
	return nodes[id]["proto"] if id >= 0 else _ferry_plain.get(ei, {})


func _ferry_edge_of(id: int) -> int:
	var mine: Array = controlled_edges(id)
	return int(mine[-1]) if not mine.is_empty() else -1


func ferry_cycle(id: int) -> Dictionary:
	## {open, slide, away, half, period, cross, gap} in seconds (gap in m) for ferry node `id` (cached in its proto).
	return ferry_cycle_e(_ferry_edge_of(id))


func ferry_cycle_e(ei: int) -> Dictionary:
	## ferry_cycle for moving-bridge deck `ei` (relay or plain piece).
	var p: Dictionary = _ferry_rec(ei)
	if p.has("cycle"):
		return p["cycle"]
	var cfg: Dictionary = Rules.RELAYS_PROTO["ferry"]
	var gap := 8.0
	if ei >= 0:
		gap = deck_length(ei)
	var cross: float = gap / Rules.move_speed()
	var sv: float = clampf(float(cfg["survive"]), 0.05, 0.9)
	var away: float = float(cfg["away"])
	if cfg.has("out"):                                # Daniele 2026-11-06: a fixed time out of line (slide out + away + slide back)
		away = maxf(float(cfg["out"]) - 2.0 * float(cfg["slide"]), 0.0)
	var moving: float = 2.0 * float(cfg["slide"]) + away
	var open: float = float(cfg["open"]) if cfg.has("open") else (cross + sv * moving) / (1.0 - sv)
	var c := {"open": open, "slide": float(cfg["slide"]), "away": away, "half": open + moving,
			"period": 2.0 * (open + moving), "cross": cross, "gap": gap}
	p["cycle"] = c
	return c


func ferry_phase(id: int) -> Dictionary:
	## Where the moving bridge is now: {part: "open" | "out" | "away" | "back", left: s in that part, side: +1 / -1 (the
	## side it slides to this half), off: 0 in line .. 1 fully out (the view), next_open: s until it is in line again,
	## held: s left of the owner's HOLD (round 3; 0 when not held)}.
	return ferry_phase_e(_ferry_edge_of(id))


func ferry_clock(ei: int) -> float:
	## The moving bridge's own time: the match clock minus every second it was HELD in line (round 3); stopped while held.
	var p: Dictionary = _ferry_rec(ei)
	var t: float = float(p["held_from"]) if p.has("held_from") else time
	return t - float(p.get("frozen", 0.0))


func ferry_phase_e(ei: int) -> Dictionary:
	## ferry_phase for moving-bridge deck `ei` (relay or plain piece).
	var c := ferry_cycle_e(ei)
	var p: Dictionary = _ferry_rec(ei)
	if p.has("group"):
		return _ferry3_phase(ei, p)
	if p.has("held_from"):                            # round 3: held in line by its owner
		var id: int = int(_ferry_edges.get(ei, -1))
		var held: float = float(nodes[id]["relay_t"]) if id >= 0 else 0.0
		var t_h: float = fposmod(ferry_clock(ei) + float(p.get("start", 0.0)) * float(c["period"]), float(c["half"]))
		return {"part": "open", "left": maxf(float(c["open"]) - t_h, 0.0) + held, "side": 1.0, "off": 0.0, "next_open": 0.0,
				"held": held}
	var t: float = fposmod(ferry_clock(ei) + float(p.get("start", 0.0)) * float(c["period"]), float(c["period"]))
	var side := 1.0
	if t >= float(c["half"]):
		t -= float(c["half"])
		side = -1.0
	var o: float = c["open"]
	var sl: float = c["slide"]
	var aw: float = c["away"]
	if t < o:
		return {"part": "open", "left": o - t, "side": side, "off": 0.0, "next_open": 0.0, "held": 0.0}
	t -= o
	if t < sl:
		return {"part": "out", "left": sl - t, "side": side, "off": smoothstep(0.0, 1.0, t / sl), "next_open": sl - t + aw + sl, "held": 0.0}
	t -= sl
	if t < aw:
		return {"part": "away", "left": aw - t, "side": side, "off": 1.0, "next_open": aw - t + sl, "held": 0.0}
	t -= aw
	return {"part": "back", "left": sl - t, "side": side, "off": 1.0 - smoothstep(0.0, 1.0, t / sl), "next_open": sl - t, "held": 0.0}


# 3-POSITION FERRY (round R, Daniele 2026-11-04: "a ferry for up to 3 bridges alternating between the 3 positions (up mid
# down), units need to time it"): ONE hull serves 2-3 parallel bridges; it sits in line on one of them `open` s (worked out
# from the longest gap, like the 1-bridge ferry), then travels to the next lane in the order up, mid, down, mid, up ...
# (2 x slide + away s). Only the lane the hull sits on is walkable; the others are out of line (whatever is on a lane when
# the hull leaves falls; a line reaching an empty lane's lip pours into the void - the 1-bridge ferry's rules).
func ferry3_slot(g: String) -> Dictionary:
	## {open, move, slot, period} of ferry group `g` (cached).
	var grp: Dictionary = _ferry_groups[g]
	if grp.has("slot"):
		return grp["slot"]
	var cfg: Dictionary = Rules.RELAYS_PROTO["ferry"]
	var open := 0.0
	for pos in grp["decks"]:
		var ei: int = grp["decks"][pos]
		var gap := deck_length(ei)
		var cross: float = gap / Rules.move_speed()
		var sv: float = clampf(float(cfg["survive"]), 0.05, 0.9)
		var mv: float = 2.0 * float(cfg["slide"]) + float(cfg["away"])
		open = maxf(open, (cross + sv * mv) / (1.0 - sv))
	if cfg.has("open"):                               # Daniele 2026-11-06: 10 s on each lane
		open = float(cfg["open"])
	var move: float = 2.0 * float(cfg["slide"]) + float(cfg["away"])
	var s := {"open": open, "move": move, "slot": open + move, "period": (open + move) * float((grp["seq"] as Array).size())}
	grp["slot"] = s
	return s


func ferry3_lane(g: String) -> Dictionary:
	## Where the hull is: {at: lane pos it sits on or -1 while travelling, from, to, left: s in this part, moving: bool}.
	var s := ferry3_slot(g)
	var seq: Array = _ferry_groups[g]["seq"]
	var t: float = fposmod(time, float(s["period"]))
	var k: int = int(floor(t / float(s["slot"])))
	var u: float = t - float(k) * float(s["slot"])
	var here: int = seq[k % seq.size()]
	var nxt: int = seq[(k + 1) % seq.size()]
	if u < float(s["open"]):
		return {"at": here, "from": here, "to": nxt, "left": float(s["open"]) - u, "moving": false, "u": u}
	return {"at": -1, "from": here, "to": nxt, "left": float(s["slot"]) - u, "moving": true, "u": u - float(s["open"])}


func _ferry3_phase(ei: int, p: Dictionary) -> Dictionary:
	var g: String = p["group"]
	var pos: int = p["pos"]
	var s := ferry3_slot(g)
	var cfg: Dictionary = Rules.RELAYS_PROTO["ferry"]
	var sl: float = float(cfg["slide"])
	var aw: float = float(cfg["away"])
	var L := ferry3_lane(g)
	var seq: Array = _ferry_groups[g]["seq"]
	# seconds until this lane is in line again (0 while it is)
	var nxt_open := 0.0
	if not (L["at"] == pos):
		var t: float = fposmod(time, float(s["period"]))
		var k: int = int(floor(t / float(s["slot"])))
		var acc: float = float(s["slot"]) * float(k + 1) - t
		for j in range(1, seq.size() + 1):
			if seq[(k + j) % seq.size()] == pos:
				break
			acc += float(s["slot"])
		nxt_open = acc
	var side := 1.0 if int(L["to"]) > int(L["from"]) else -1.0
	if L["at"] == pos:
		return {"part": "open", "left": L["left"], "side": side, "off": 0.0, "next_open": 0.0, "held": 0.0}
	if L["moving"] and int(L["from"]) == pos and float(L["u"]) < sl:
		return {"part": "out", "left": sl - float(L["u"]), "side": side, "off": smoothstep(0.0, 1.0, float(L["u"]) / sl),
				"next_open": nxt_open, "held": 0.0}
	if L["moving"] and int(L["to"]) == pos and float(L["u"]) >= sl + aw:
		return {"part": "back", "left": L["left"], "side": -side, "off": 1.0 - smoothstep(0.0, 1.0, (float(L["u"]) - sl - aw) / sl),
				"next_open": nxt_open, "held": 0.0}
	return {"part": "away", "left": nxt_open, "side": side, "off": 1.0, "next_open": nxt_open, "held": 0.0}


# FERRY HOLD (round 3, Daniele 2026-11-02 "maybe tweak the timing or how it is used"): a relay ferry's owner double-taps it
# while the bridge is IN LINE: it stays in line RELAYS_PROTO.ferry.hold s (its clock stops), then runs on from where it was;
# RELAYS_PROTO.ferry.cooldown after. No warning (nothing moves, nobody falls). hold 0 = round 2 (nobody fires it).
func relay_fixed(id: int) -> bool:
	## A relay that runs on its own and is never fired: a ferry without the hold, a conveyor whose map says "switch": false.
	var n: Dictionary = nodes[id]
	match str(n["relay"]):
		"ferry":
			return float(Rules.RELAYS_PROTO["ferry"].get("hold", 0.0)) <= 0.0
		"conveyor":
			return n["proto"].get("switch", true) == false
		"laser_relay":
			return true                               # LASER RELAY: never fired
	return false


func ferry_hold_refusal(id: int) -> String:
	## "" if the ferry can be held now, else why not (the HUD's message).
	var n: Dictionary = nodes[id]
	if relay_fixed(id):
		return "The moving bridge runs on its own - time your send"
	if n["relay_phase"] != "":
		return "The bridge is already held"
	if n["relay_cd"] > 0.0:
		return "Hold on cooldown"
	if ferry_phase(id)["part"] != "open":
		return "The bridge is out - hold it once it is back in line"
	return ""


func _ferry_hold(n: Dictionary, seat: String) -> bool:
	if ferry_hold_refusal(n["id"]) != "":
		return false
	var hold: float = float(Rules.RELAYS_PROTO["ferry"]["hold"])
	n["proto"]["held_from"] = time
	n["relay_by"] = seat
	n["relay_move"] = hold
	n["relay_t"] = hold
	n["relay_anim"] = {"progress": 0.0}
	n["relay_phase"] = "moving"
	events.append({"t": time, "type": "relay_fired", "node": n["id"], "seat": seat, "index": n["relay_index"]})
	events.append({"t": time, "type": "ferry_hold", "node": n["id"], "seat": seat})
	fx_events.append({"type": "ferry_hold", "node": n["id"], "seat": seat})
	return true


func _ferry_unhold(n: Dictionary) -> void:
	var p: Dictionary = n["proto"]
	if p.has("held_from"):
		p["frozen"] = float(p.get("frozen", 0.0)) + (time - float(p["held_from"]))
		p.erase("held_from")


func proto_tag(id: int) -> String:
	## The node tag's state text for a prototype relay (HUD): round 2's clocks (the ferry, the launcher's aim, the tilt's
	## hold), Rules.proto_tag for the rest.
	var n: Dictionary = nodes[id]
	match str(n["relay"]):
		"ferry":
			if n["relay_phase"] == "moving":
				return "HOLD %d" % int(ceil(float(n["relay_t"])))
			var fp := ferry_phase(id)
			return "OPEN %d" % int(ceil(float(fp["left"]))) if fp["part"] == "open" else "SHUT %d" % int(ceil(float(fp["next_open"])))
		"launcher":
			if n["relay_phase"] == "moving":
				if n.get("misfire", "") != "":
					return "MISFIRE %d" % int(ceil(float(n["relay_t"])))
				return "LOAD %d/%d" % [Rules.shown(launcher_loaded(n)), Rules.shown(launcher_load(n))]   # TURRET
			if n["relay_phase"] == "warning":
				return "LOCK"
			var left := launcher_aim_left(id)
			return "AIM" if left == INF else "AIM %d" % int(ceil(left))
		"tilt":
			if n["relay_phase"] == "moving":
				return "SLIDE %d" % int(ceil(float(n["relay_t"])))
	return Rules.proto_tag(str(n["relay"]), relay_state_key(n, n["relay_index"]), str(n["relay_phase"]))


func ferry_out(id: int) -> bool:
	## The moving bridge is not in line (sliding out, away, or sliding back): no floor.
	return ferry_phase(id)["part"] != "open"


func ferry_edge_out(ei: int) -> bool:
	## ferry_out for moving-bridge deck `ei` (relay or plain piece).
	return ferry_phase_e(ei)["part"] != "open"


func _ferry_note(h: Dictionary, ei: int, what: String, units: float) -> void:
	## The FERRY readout: units of this line that made it past the far end ("ok") or fell off it / at its lip ("fell").
	if units <= 0.0:
		return
	var hid: int = h["id"]
	if not _ferry_tally.has(hid):
		_ferry_tally[hid] = {"node": _ferry_edges[ei], "edge": ei, "seat": h["owner"], "ok": 0.0, "fell": 0.0, "shown": [-1, -1],
				"decoy": h.get("decoy", false)}
	_ferry_tally[hid][what] = float(_ferry_tally[hid][what]) + units


func _ferry_tail_cut(h: Dictionary, r0: float, r1: float) -> void:
	## The bridge slid out from under a line's tail (its head past the far end): those bodies fall like anywhere, but the
	## order stands - a line still leaving its vat (its tail still at the door) splits at the far
	## end: what is past it made it, and the vat goes on feeding the lip, where it pours into the void until the bridge
	## is back (the plain missing-deck rule would cut the order and reroute the rest).
	_cut_range(h, r0, r1, false)
	if h in hordes and h["streaming"] and float(h["s"]) > r1 and float(h["units"]) >= 0.5:
		_split_front(h, float(h["units"]))
		h["units"] = 0.0
		h["s"] = r0
		h["state"] = "move"


func _ferry_past(h: Dictionary) -> Dictionary:
	## Ferry deck edge -> the units of the line already past its far end.
	var out := {}
	var len := chain_length(h)
	var tail: float = float(h["s"]) - len
	for sp in h["spans"]:
		if _ferry_edges.has(sp["edge"]):
			out[sp["edge"]] = h["units"] * clampf((float(h["s"]) - maxf(float(sp["s1"]), tail)) / maxf(len, 0.001), 0.0, 1.0)
	return out


func _ferry_count(h: Dictionary, s_was: float) -> void:
	## The bodies that walked past a ferry deck's far end this step (head from s_was to s; the bodies trail it evenly).
	var len := chain_length(h)
	for sp in h["spans"]:
		if not _ferry_edges.has(sp["edge"]):
			continue
		var s1: float = sp["s1"]
		var k0: float = maxf(s_was - s1, 0.0)
		var k1: float = minf(float(h["s"]) - s1, len)
		if k1 > k0:
			_ferry_note(h, sp["edge"], "ok", h["units"] * (k1 - k0) / maxf(len, 0.001))


func _ferry_tally_step() -> void:
	## Sends the readout (fx "ferry_tally": shown crossed / shown sent) when it changes, and closes it (done) once the
	## line is past the ferry or gone; a closed tally is also an event ("ferry_cross", sim units) for the tests.
	for hid in _ferry_tally.keys():
		var t: Dictionary = _ferry_tally[hid]
		var h := _horde(hid)
		var done := h.is_empty()
		if not done:
			var sp := {}
			for x in h["spans"]:
				if x["edge"] == int(t["edge"]):
					sp = x
			done = sp.is_empty() or (not h["streaming"] and float(h["s"]) - chain_length(h) >= float(sp["s1"]) - 0.01)
		var ok := Rules.shown(float(t["ok"]))
		var sent := Rules.shown(float(t["ok"]) + float(t["fell"]))
		var small: bool = float(t["ok"]) + float(t["fell"]) < 1.0   # (a split-off front's rounding at the far end)
		if (done or [ok, sent] != t["shown"]) and not small:
			t["shown"] = [ok, sent]
			if not t["decoy"]:
				fx_events.append({"type": "ferry_tally", "node": t["node"], "edge": t["edge"], "seat": t["seat"], "hid": hid,
						"ok": ok, "sent": sent, "done": done})
		if done:
			if not t["decoy"] and not small:
				events.append({"t": time, "type": "ferry_cross", "node": t["node"], "seat": t["seat"], "hid": hid,
						"ok": float(t["ok"]), "fell": float(t["fell"])})
			_ferry_tally.erase(hid)


# CONVEYOR (round 2, Daniele: "the effect must apply to all troops on it"): the whole line is pushed while any of its
# bodies stands on a belt - more of its length with the flow: x RELAYS_PROTO.conveyor.with, more against: x .against
# (a line is one chain, its speed one number). A line still leaving its vat is fed out of the door that much faster
# (door_mult), so a belt next to the vat is felt at once.
#
# CONVEYOR CARRY (Daniele 2026-11-10: "once a column passes on it, it accelerates / decelerates and goes at that speed until
# it meets the destination node, they fall, or another reverse conveyor (the slow)"): a moving line that a belt pushes keeps
# that push after it leaves the belt - h["conv_carry"] = 1 (x .with) / -1 (x .against) - until (a) it reaches its target
# (cleared where it turns "absorb"), (b) any of it falls (_cut_range), or (c) a belt pushes it the other way, which
# replaces the carry with its own. A line still on a belt moves at that belt's factor as before.
func conveyor_mult(h: Dictionary) -> float:
	## Also leaves h["conv"] = 1 (with) / -1 (against) / 0 for the view's speed tag (on a belt now) and h["conv_carry"]
	## (the push it keeps off the belt; see CONVEYOR CARRY).
	var sense := conveyor_sense(h)
	h["conv"] = sense[0]
	var push: int = sense[0]
	if h["state"] == "move":
		if push != 0:
			h["conv_carry"] = push                    # (c): a belt the other way replaces the carry
		else:
			push = int(h.get("conv_carry", 0))
	return conv_factor(push)


static func conv_factor(push: int) -> float:
	## The speed factor of a belt push: 1 with (x RELAYS_PROTO.conveyor.with), -1 against (x .against), 0 none (x1).
	var cfg: Dictionary = Rules.RELAYS_PROTO["conveyor"]
	return 1.0 if push == 0 else (float(cfg["with"]) if push > 0 else float(cfg["against"]))


static func carry_mult(h: Dictionary) -> float:
	## The belt factor this line moves at now (its belt, else the push it carries), from the last step - for ETAs
	## (SeatAI) and the view's carried-speed trail.
	var push := int(h.get("conv", 0))
	if push == 0:
		push = int(h.get("conv_carry", 0))
	return conv_factor(push)


func conveyor_sense(h: Dictionary) -> Array:
	## [1 more of the line with a belt's flow / -1 more against / 0 (no body on a belt, or it is flipping), the belt's
	## conveyor node id or -1].
	var head: float = h["s"]
	var tail: float = head - chain_length(h)
	var with_m := 0.0
	var against_m := 0.0
	var id := -1
	for sp in h["spans"]:
		if head < sp["s0"] or tail > sp["s1"] or not (_conv_edges.has(sp["edge"]) or _belt_edges.has(sp["edge"])):
			continue
		var flow := 0
		if _conv_edges.has(sp["edge"]):
			id = _conv_edges[sp["edge"]]
			var n: Dictionary = nodes[id]
			if n["relay_phase"] == "moving":
				continue                                  # flipping: no flow
			flow = int(n["relay_index"])
		else:
			flow = int(_belt_edges[sp["edge"]])           # round 3: a plain belt (no relay) always runs
		var on: float = maxf(minf(head, sp["s1"]) - maxf(tail, sp["s0"]), 0.01)
		if (flow == 0) == bool(sp["forward"]):
			with_m += on
		else:
			against_m += on
	if not _conv_pieces.is_empty():                   # round R: a speed curve - the line keeps the push of the deck it came off
		for ns in h.get("node_spans", []):
			if head < ns["s0"] or tail > ns["s1"] or not _conv_pieces.has(ns["node"]):
				continue
			for sp in h["spans"]:
				if absf(float(sp["s1"]) - float(ns["s0"])) > 0.01:
					continue
				var f2 := 0
				if _conv_edges.has(sp["edge"]):
					id = _conv_edges[sp["edge"]]
					if nodes[id]["relay_phase"] == "moving":
						break
					f2 = int(nodes[id]["relay_index"])
				elif _belt_edges.has(sp["edge"]):
					f2 = int(_belt_edges[sp["edge"]])
				else:
					break
				var on2: float = maxf(minf(head, ns["s1"]) - maxf(tail, ns["s0"]), 0.01)
				if (f2 == 0) == bool(sp["forward"]):
					with_m += on2
				else:
					against_m += on2
				break
	if with_m <= 0.0 and against_m <= 0.0:
		return [0, id]
	return [1 if with_m >= against_m else -1, id]


# LAUNCHER TURRET (Daniele 2026-11-06; Desk dec-launcher-turret): loading, every line whose head enters the node's platform
# - own, allied and enemy alike, not a decoy, not a line leaving the node - parks there and pours into the cannon at the
# arrival rate (x RELAYS_PROTO.launcher.pour) until the load holds launcher_load(n) or launcher_load_s(n) s have passed;
# the rest of a parked line walks on when it ends. Then _launcher_release fires the whole load at the frozen target: one
# throw per seat, RELAYS_PROTO.launcher.flight s in the air (immune), all landing together over .land s as normal arrivals
# (the existing node combat with every faction's totals; Desk answer 4). Loaded units still count as their seat's.
static func launcher_load(n: Dictionary) -> float:
	## The most this launcher's salvo holds (sim units; shown 50 / 100 / 150 at T1 / T2 / T3).
	var t: int = clampi(int(n["tier"]), 1, Rules.LAUNCHER_MAX_TIER)
	return float(Rules.LAUNCHER_LOAD.get(t, Rules.LAUNCHER_LOAD.get(str(t), 250)))


static func launcher_load_s(n: Dictionary) -> float:
	## The longest this launcher loads (s; 2 / 4 / 6 at T1 / T2 / T3).
	var t: int = clampi(int(n["tier"]), 1, Rules.LAUNCHER_MAX_TIER)
	return float(Rules.LAUNCHER_LOAD_S.get(t, Rules.LAUNCHER_LOAD_S.get(str(t), 2.0)))


static func launcher_loaded(n: Dictionary) -> float:
	## Units in the cannon now (every seat, sim units).
	var t := 0.0
	for k in n.get("load", {}):
		t += float(n["load"][k]["units"])
	return t


func _launcher_catch(n: Dictionary, dt: float) -> void:
	var id: int = n["id"]
	var tgt: int = int(n["proto"].get("target", -1))
	var ok: bool = n["owner"] != "" and tgt >= 0 and not collapsed.get(tgt, false)
	var cfg: Dictionary = Rules.RELAYS_PROTO["launcher"]
	var room: float = launcher_load(n) - launcher_loaded(n)
	for h in hordes.duplicate():
		if not (h in hordes):
			continue
		if h.has("launch"):
			if int(h["launch"]) != id:
				continue
			if not ok or room <= 0.0001:
				h.erase("launch")                        # full (or nothing to aim at): it walks on
				continue
		else:
			if not ok or room <= 0.0001 or h.get("decoy", false) or int(h["route"][0]) == id:
				continue
			var pr := _platform_range(h, id)
			if pr.is_empty() or h["s"] < pr[0] or h["s"] > pr[1]:
				continue
			h["launch"] = id
			h["s"] = pr[0]
			h["state"] = "move"
			fx_events.append({"type": "launch_catch", "node": id, "hid": h["id"], "seat": h["owner"]})
		var len := chain_length(h)
		var rate: float = Rules.move_speed() * Rules.platform_mult() * h["units"] / maxf(len, 0.5)
		var x: float = minf(minf(h["units"], room), maxf(rate, Rules.POUR_MIN_RATE) * float(cfg.get("pour", 1.0)) * dt)
		if x > 0.0:
			h["units"] -= x
			room -= x
			var seat: String = h["owner"]
			if not n["load"].has(seat):
				n["load"][seat] = {"units": 0.0, "faction": h["faction"]}
			n["load"][seat]["units"] = float(n["load"][seat]["units"]) + x
		if h["units"] <= 0.001 and not h["streaming"]:
			hordes.erase(h)
	if ok and room <= 0.0001:
		n["relay_t"] = 0.0                               # full: the salvo goes now (_step_relays applies it this step)


func _launcher_release(n: Dictionary) -> void:
	for h in hordes:
		if int(h.get("launch", -1)) == n["id"]:
			h.erase("launch")
	if n.get("misfire", "") != "":
		n.erase("misfire")
		fx_events.append({"type": "launch_misfire_end", "node": n["id"]})
	_launcher_salvo(n)
	var p: Dictionary = n["proto"]                    # round 2: the aim moves on from the locked target
	p["aim0"] = maxi(0, (p.get("targets", []) as Array).find(int(p.get("target", -1))))
	p["aim_t0"] = time


func _launcher_salvo(n: Dictionary) -> void:
	## Fires the whole load at the frozen target: one throw per seat, all leaving now and landing together.
	var load: Dictionary = n.get("load", {})
	n["load"] = {}
	if load.is_empty():
		return
	var cfg: Dictionary = Rules.RELAYS_PROTO["launcher"]
	var tgt: int = int(n["proto"].get("target", -1))
	var land: float = time + float(cfg["flight"])
	var total := 0.0
	var seats := load.keys()
	seats.sort()                                      # (deterministic: host and replay land them in the same order)
	for seat in seats:
		var u: float = float(load[seat]["units"])
		if u <= 0.0001:
			continue
		total += u
		var f := {"seat": seat, "faction": load[seat]["faction"], "units": u, "left": u, "from": n["id"], "to": tgt,
				"t0": time, "land": land, "end": land + float(cfg["land"]), "salvo": true}
		if tgt < 0 or collapsed.get(tgt, false):        # nothing left to land on: into the void
			f["void"] = true
			f["heading"] = rng.randf_range(-PI, PI)
			f["to"] = -1
		flights.append(f)
	events.append({"t": time, "type": "launch_salvo", "node": n["id"], "seat": n["owner"], "to": tgt, "units": total,
			"seats": seats})
	fx_events.append({"type": "launch_salvo", "node": n["id"], "to": tgt, "units": total, "shown": Rules.shown(total)})


# LAUNCHER AIM (round 2, Daniele: "it switches its target on its own every 10 s, the player locks it and fires with a
# double tap"): proto.targets in order (the map's `launcher.targets`, else its `target` and the nodes as many
# bridges away but the seats' homes, round the pad by angle); the aim steps every RELAYS_PROTO.launcher.cycle s, a fire
# locks it (warning + arm).
func _launcher_targets(n: Dictionary) -> Array:
	var id: int = n["id"]
	var p: Dictionary = n["proto"]
	var out := []
	if p.get("targets") is Array:
		for x in p["targets"]:
			if int(x) >= 0 and int(x) < nodes.size() and int(x) != id and not int(x) in out:
				out.append(int(x))
	if out.is_empty() and int(p.get("target", -1)) >= 0:
		var hops := _hops_from(id)
		var want: int = int(hops.get(int(p["target"]), -1))
		for m in nodes:
			var keep: bool = not m["id"] in homes.values() or m["id"] == int(p["target"])   # (a seat's home only as the map's own target)
			if want >= 1 and int(hops.get(m["id"], -1)) == want and m["node_kind"] != "junction" and keep:
				out.append(m["id"])
		var c: Vector3 = n["pos"]
		out.sort_custom(func(x, y): return _angle_from(c, nodes[x]["pos"]) < _angle_from(c, nodes[y]["pos"]))
	if out.is_empty() and int(p.get("target", -1)) >= 0:
		out = [int(p["target"])]
	return out


func _hops_from(id: int) -> Dictionary:
	## Bridges from node `id` to every node (any relay state).
	var d := {id: 0}
	var q := [id]
	while not q.is_empty():
		var cur: int = q.pop_front()
		for link in adj[cur]:
			if not d.has(int(link[0])):
				d[int(link[0])] = int(d[cur]) + 1
				q.append(int(link[0]))
	return d


func launcher_aim(id: int) -> int:
	## The node the launcher aims at now (-1: none): locked while it warns / is armed, else where the cycle is.
	var n: Dictionary = nodes[id]
	var p: Dictionary = n["proto"]
	var tg: Array = p.get("targets", [])
	if n["relay_phase"] != "" or tg.is_empty():
		return int(p.get("target", -1))
	var step := int(floor((time - float(p.get("aim_t0", 0.0))) / float(Rules.RELAYS_PROTO["launcher"]["cycle"])))
	return int(tg[(int(p.get("aim0", 0)) + step) % tg.size()])


func launcher_aim_left(id: int) -> float:
	## Seconds until the aim steps on (INF while locked or with one target).
	var n: Dictionary = nodes[id]
	if n["relay_phase"] != "" or (n["proto"].get("targets", []) as Array).size() < 2:
		return INF
	var cyc := float(Rules.RELAYS_PROTO["launcher"]["cycle"])
	return cyc - fposmod(time - float(n["proto"].get("aim_t0", 0.0)), cyc)


func _launcher_track(n: Dictionary) -> void:
	var aim := launcher_aim(n["id"])
	if aim != int(n["proto"].get("target", -1)):
		n["proto"]["target"] = aim
		fx_events.append({"type": "launch_aim", "node": n["id"], "target": aim})


func _step_flights(dt: float) -> void:
	if flights.is_empty():
		return
	var land_s: float = float(Rules.RELAYS_PROTO["launcher"]["land"])
	for f in flights.duplicate():
		if time < float(f["land"]):
			continue
		var amt: float = float(f["left"]) if time >= float(f["end"]) else minf(float(f["left"]), float(f["units"]) * dt / land_s)
		f["left"] = float(f["left"]) - amt
		if not f.get("landed", false):
			f["landed"] = true
			if f.get("void", false):
				if not f.get("decoy", false):
					events.append({"t": time, "type": "launch_lost", "node": f["from"], "seat": f["seat"], "units": float(f["units"]),
							"by": str(f.get("by", ""))})
			else:
				fx_events.append({"type": "launch_land", "node": f["to"], "seat": f["seat"]})
		if amt > 0.0 and f.get("void", false):        # round 3: a misfire's throw - lost
			if not f.get("decoy", false):
				fall_losses[f["seat"]] = fall_losses.get(f["seat"], 0.0) + amt
		elif amt > 0.0:
			var to: int = int(f["to"])
			if collapsed.get(to, false):              # the target dropped meanwhile: into the void
				fall_losses[f["seat"]] = fall_losses.get(f["seat"], 0.0) + amt
			else:
				_arrive(nodes[to], {"id": -1, "owner": f["seat"], "faction": f["faction"]}, amt)
		if float(f["left"]) <= 0.0001:
			flights.erase(f)


func flight_units(seat: String) -> float:
	## Units of `seat` in the air (still theirs).
	var t := 0.0
	for f in flights:
		if f["seat"] == seat and not f.get("void", false):   # (round 3: a misfire's throw is lost)
			t += float(f["left"])
	for n in nodes:                                   # LAUNCHER TURRET: loaded in a cannon, waiting for the salvo
		if not (n.get("load", {}) as Dictionary).is_empty() and n["load"].has(seat):
			t += float(n["load"][seat]["units"])
	return t


# LAUNCHER MISFIRE (round 3, Daniele 2026-11-02: "if it is hit by Rewire or similar, it throws units into the void at
# random, as if it tilted"): fired by a rival's Relay Hack / Rewire (after the usual warning) or jammed by Relay Hack (at
# once), the pad is scrambled RELAYS_PROTO.launcher.misfire s: every line stepping on it - any owner, the owner's armed
# lines included; not the garrison or a line leaving it - is thrown at a random heading off the map and lost (it counts as
# a fall for its owner; credit: the caster). Then the usual cooldown.
func _launcher_hostile(n: Dictionary, seat: String) -> bool:
	return n["owner"] == "" or (seat != n["owner"] and not allied(seat, n["owner"]))


func launcher_misfire(id: int, seat: String) -> void:
	## Scrambles launcher `id` now (Relay Hack's jam): a misfire for RELAYS_PROTO.launcher.misfire s whatever it was doing.
	var n: Dictionary = nodes[id]
	if n["relay"] != "launcher" or collapsed.get(id, false):
		return
	if n["relay_phase"] == "warning":
		n["misfire_next"] = seat                      # it will misfire instead of arming
		return
	var mis: float = float(Rules.RELAYS_PROTO["launcher"]["misfire"])
	if n["relay_phase"] == "":
		n["relay_anim"] = {"progress": 0.0}
		n["relay_phase"] = "moving"
		n["relay_move"] = mis
		n["relay_t"] = mis
	else:                                             # armed: the rest of the arm (at least the misfire) goes wrong
		n["relay_t"] = maxf(float(n["relay_t"]), mis)
		n["relay_move"] = maxf(float(n["relay_move"]), float(n["relay_t"]))
	_misfire_start(n, seat)


func _misfire_start(n: Dictionary, seat: String) -> void:
	var load: Dictionary = n.get("load", {})           # LAUNCHER TURRET: what it had loaded goes into the void with it
	n["load"] = {}
	var cfg: Dictionary = Rules.RELAYS_PROTO["launcher"]
	for k in load:
		var u: float = float(load[k]["units"])
		if u > 0.0001:
			var land: float = time + float(cfg["flight"])
			flights.append({"seat": k, "faction": load[k]["faction"], "units": u, "left": u, "from": n["id"], "to": -1,
					"t0": time, "land": land, "end": land + float(cfg["land"]), "void": true, "by": seat,
					"heading": rng.randf_range(-PI, PI)})
	n["misfire"] = seat
	n.erase("misfire_next")
	n["relay_by"] = seat
	events.append({"t": time, "type": "launch_misfire", "node": n["id"], "seat": n["owner"], "by": seat})
	fx_events.append({"type": "launch_misfire", "node": n["id"], "seat": n["owner"], "by": seat})


func _launcher_misfire_catch(n: Dictionary, dt: float) -> void:
	var id: int = n["id"]
	var cfg: Dictionary = Rules.RELAYS_PROTO["launcher"]
	for h in hordes.duplicate():
		if not (h in hordes) or int(h["route"][0]) == id:
			continue
		if int(h.get("launch", -1)) != id:
			var pr := _platform_range(h, id)
			if pr.is_empty() or h["s"] < pr[0] or h["s"] > pr[1]:
				continue
			h["launch"] = id
			h["s"] = pr[0]
			h["state"] = "move"
			fx_events.append({"type": "launch_catch", "node": id, "hid": h["id"], "seat": h["owner"], "misfire": true})
		var len := chain_length(h)
		var rate: float = Rules.move_speed() * Rules.platform_mult() * h["units"] / maxf(len, 0.5)
		var x: float = minf(h["units"], maxf(rate, Rules.POUR_MIN_RATE) * float(cfg.get("pour", 1.0)) * dt)
		if x > 0.0:
			h["units"] -= x
			var last: Dictionary = flights[-1] if not flights.is_empty() else {}
			if not last.is_empty() and last.get("void", false) and last["seat"] == h["owner"] and int(last["from"]) == id \
					and time - float(last["t0"]) < 0.25:
				last["units"] = float(last["units"]) + x
				last["left"] = float(last["left"]) + x
			else:                                     # a random heading off the map, into the void
				var land: float = time + float(cfg["flight"])
				flights.append({"seat": h["owner"], "faction": h["faction"], "units": x, "left": x, "from": id, "to": -1,
						"void": true, "heading": rng.randf_range(-PI, PI), "decoy": h.get("decoy", false), "by": str(n["misfire"]),
						"t0": time, "land": land, "end": land + float(cfg["land"])})
		if h["units"] <= 0.001 and not h["streaming"]:
			hordes.erase(h)


# LIFT: a switch whose decks are tagged by level; the lines whose head is on the platform when it moves ride it - one
# heading for a deck that closes takes the open way on from the lift (or stops there: it lands / goes back in).
func _lift_riders(n: Dictionary, closing: Array) -> void:
	var id: int = n["id"]
	for h in hordes.duplicate():
		if not (h in hordes):
			continue
		var route: Array = h["route"]
		var k := route.find(id)
		if k < 0 or k == route.size() - 1:
			continue                                      # arriving at the lift: it lands as usual
		var pr := _platform_range(h, id)
		if pr.is_empty() or h["s"] < pr[0] or h["s"] > pr[1]:
			continue
		if not _edge_index(id, int(route[k + 1])) in closing:
			continue
		var rest: Array = find_route(id, int(h["target"]))
		var new_route: Array = route.slice(0, k + 1) + (rest.slice(1) if rest.size() >= 2 else [])
		if new_route.size() < 2:                          # an order leaving the lift with no way on: it goes back in
			if h["owner"] == n["owner"]:
				n["units"] += h["units"]
				h["units"] = 0.0
				_kill_horde(h, "absorbed")
			continue
		_reroute_keep(h, new_route)
		var pr2 := _platform_range(h, id)
		if not pr2.is_empty():
			h["s"] = clampf(h["s"], pr2[0], pr2[1])
		fx_events.append({"type": "lift_ride", "node": id, "hid": h["id"], "seat": h["owner"]})


# TILT (round 3, Daniele 2026-11-02, Hub Desk tilt-what = "redirect"): while the platform is tipped (RELAYS_PROTO.tilt.hold
# s) every unit that steps on it is sent to the node it points at (its exit neighbour), whoever owns it - only the units on
# the platform while it is tipped; the rest of the line keeps its way. A line whose head is on the platform is held at its
# edge and pours down the exit at the platform's rate into a redirected line (one per line, "tilt_by" = the tilt's owner);
# when the hold ends what is left walks on as ordered. Into a friendly node the redirected units reinforce, into an enemy
# node they attack: the tilt owner's (and allies') redirected units attack x RELAYS_PROTO.tilt.own (1.1), rival units
# redirected into a node the tilt owner (or an ally) holds attack x .rival (0.9). The garrison stays.
func _tilt_slide(n: Dictionary, ex: int, dt := 0.0) -> void:
	if ex < 0:
		return
	var id: int = n["id"]
	var by: String = str(n["owner"])
	for h in hordes.duplicate():
		if not (h in hordes) or h.has("launch") or h.has("tilt_of"):
			continue
		var route: Array = h["route"]
		var k := route.find(id)
		if k < 0:
			continue
		if k + 1 < route.size() and int(route[k + 1]) == ex and route.size() == k + 2:
			h["tilt_by"] = by                           # already going there: sent there all the same
			continue
		if not h.has("tilt_catch"):
			var pr := _platform_range(h, id)
			if pr.is_empty() or h["s"] < pr[0] or h["s"] > pr[1]:
				continue
			h["tilt_catch"] = id                         # held at the platform's edge while it is tipped
			h["s"] = pr[0] if int(route[0]) != id else h["s"]
			h["state"] = "move"
		if dt <= 0.0:
			continue
		var len := chain_length(h)
		var rate: float = Rules.move_speed() * Rules.platform_mult() * h["units"] / maxf(len, 0.5)
		var x: float = minf(h["units"], maxf(rate, Rules.POUR_MIN_RATE) * dt)
		if x <= 0.0:
			continue
		var c := _horde(int(h.get("tilt_child", -1)))
		if c.is_empty():
			c = _tilt_child(h, n, ex)
		h["units"] -= x
		c["units"] = float(c["units"]) + x
		c["ordered"] = float(c["ordered"]) + x
		c["start_units"] = maxf(float(c["start_units"]), float(c["units"]))
		if h["units"] <= 0.001 and not h["streaming"]:
			hordes.erase(h)


func _tilt_child(h: Dictionary, n: Dictionary, ex: int) -> Dictionary:
	## The redirected part of line `h`: a new line on h's way up to the tilt node, then down the exit to `ex`.
	var id: int = n["id"]
	var route: Array = h["route"]
	var f: Dictionary = h.duplicate()
	f["id"] = _next_id
	_next_id += 1
	f["units"] = 0.0
	f["ordered"] = 0.0
	f["start_units"] = 1.0
	f["streaming"] = false
	f["fcut"] = 0.0
	f["pour"] = false
	f["pour_lip"] = -1.0
	f["pour_k"] = 0.0
	for key in ["pending_loss", "tilt_catch", "tilt_child", "launch", "conv"]:
		f.erase(key)
	if f.has("ghost_left"):
		f["ghost_left"] = 0.0
	_set_route(f, route.slice(0, route.find(id) + 1) + [ex])
	var pr := _platform_range(f, id)
	f["s"] = float(pr[0]) if not pr.is_empty() else float(h["s"])
	f["state"] = "move"
	f["tilt_of"] = id
	f["tilt_by"] = str(n["owner"])
	f["slid"] = time
	hordes.append(f)
	h["tilt_child"] = f["id"]
	fx_events.append({"type": "tilt_slide", "node": id, "exit": ex, "hid": f["id"], "seat": h["owner"]})
	events.append({"t": time, "type": "tilt_slide", "node": id, "seat": h["owner"], "units": h["units"],
			"by": str(n.get("relay_by", n["owner"]))})
	return f


func _tilt_release(n: Dictionary) -> void:
	## The hold is over: what is left of the held lines walks on as ordered; the redirected lines go on to their node.
	for h in hordes:
		if int(h.get("tilt_catch", -1)) == n["id"]:
			h.erase("tilt_catch")
			h.erase("tilt_child")
		if int(h.get("tilt_of", -1)) == n["id"]:
			h.erase("tilt_of")


func tilt_mult(h: Dictionary, n: Dictionary) -> float:
	## Round 3: the attack multiplier of a redirected line arriving at node n (1.0 for any other line).
	var by := str(h.get("tilt_by", ""))
	if by == "":
		return 1.0
	var cfg: Dictionary = Rules.RELAYS_PROTO["tilt"]
	if h["owner"] == by or allied(h["owner"], by):
		return float(cfg["own"])
	if n["owner"] != "" and (n["owner"] == by or allied(n["owner"], by)):
		return float(cfg["rival"])
	return 1.0


func tilt_next_exit(id: int) -> int:
	## The neighbour the tilt tips toward on its next fire (-1: not a tilt).
	var n: Dictionary = nodes[id]
	var exits: Array = n["proto"].get("exits", []) if n["relay"] == "tilt" else []
	return -1 if exits.is_empty() else int(exits[int(n["relay_index"]) % exits.size()])
