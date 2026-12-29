class_name Rules
extends RefCounted
## Every tunable number of the prototype in one place.
## Kit sizes match Models/2.0/build_kit_2_0.py. Army numbers follow Alpha 11's logic scaled by
## SCALE (PARAMETERS.md: army scale ~5x; vat caps are still an open question) - change here only.
##
## SIEGE was deactivated in 0.18.7 (Daniele: "brawl is our game") and DELETED from the code 2026-11-23 (owner
## decision), with the 5-6 seat modes (FFA5, 3v3, 2v2v2); 2v2 (teams, allies, EJECT) and FFA 3 / 4 were deleted 2026-11-27 (Daniele, 3.0 plan:
## "Modes: BRAWL 1v1 only").
## Both come back from git tag archive-2026-11-23 (SIEGE_ON, bridge_combat, the deck / platform / door /
## platform-fight tunables, recall, tug-of-war, sieges, goo-patch lines).

# Bump this with every published playtest build (Daniele, 2026-09-25: "start versioning and have
# it in the interface and a changelog") - shown in the HUD; see CHANGELOG.md for what changed.
const VERSION := "0.36.0"   # 0.36.0 = the new interface in match and menus, no orphan bridges (rotor full turn, switch away 5 s), Gooket hits thin a line and its rockets split, Snip / Tremor / Tunnel new, vats T2 and T3, 13 maps with switch bridges, test map MILL; 0.35.1 = no stop on the first big column at a machine (unit shapes worked out beforehand, view only); 0.35.0 = the Gooket Launcher (rockets) on by default, lower armour shown as shields, units come out with the order, desktop as bright as a phone, machine tanks inward; 0.34.0 = the machine family (nine new machines with irises); units go in and out through openings and floor portals; goo rockets trial (off by default); 0.33.0 = new menus: units first and alive, lobby choose panel, painted VERSUS room, VICTORY / DEFEAT screens; a laser burst starts only on a line its beam can hit; 0.32.2 = calmer copper on the machines (version B) + a laser burst stays on the one bridge its beam is on; 0.32.1 = match bar: no AI screens, bigger unit portraits that react to the match and wear the player's colour (presentation only); 0.32.0 = the new look: painted arena, cartoon rock, repainted machines and units, low VatT4 / Laser / Juicer, hovering platforms with goo currents; relays wait +50 % (7.5 s, rotation 21 s), laser reload 2.6 s (Daniele 12-25); Y-06 has a new layout (the room server must match); 0.31.21 = lobby: in a room only LEAVE ROOM leaves (HOME / ARMIES tabs no longer drop you out); the old arena SETTING selector is gone; 0.31.20 = online: a phone that missed the round start no longer waits for ever (re-asks every 2 s, starts on the first snapshot, RECONNECT after 120 s); 0.31.19 = no node is ever cut off (relay guard, Last Stand picks, fixed bridges Y-03/Y-04/Y-05/Z-06); 0.31.18 = Rush speed 2.0x -> 1.8x (VEX speed passive x Rush stacked too strong, Daniele 12-16); 0.31.17 = balance pass (VEX speed 1.10, BLOOM speed 0.95, EMBER attack 1.07, AEGIS production 0.94; Burnout 8 kills per unit, Blitz charge 90 / 75 s, Echoes 12 s, Demote 110 s, Overtime 40 s, Rush x2.0, Evict 26 s / 75 %) + match telemetry records ability casts, loadout and opponent faction; 0.31.16 = HOME shows the version again + animation pass slice 5 idle life (vat breathing, head-of-line hop, retract dock dust, forge embers; presentation only); 0.31.15 = animation pass slice 4 (menu page fade + rise, sheet rise, stepper ticks; off under reduced motion; presentation only); 0.31.14 = animation pass slice 3 (juice.gd, fx.gd, HUD; presentation only); 0.31.13 = animation polish: capture burst, VICTORY entrance, result keys (presentation only); 0.31.12 = smooth curved switch bridges on every map (one continuous routed curve for the relay pieces; presentation only); 0.31.11 = no unbuilt relay at match start: Y-07 Ferry / Z-03 Relay Gap / Z-06 Relay Clusters relays start with a neutral Juicer (maps data + test_map_pool check); 0.31.10 = animation pass slice 2 (J4): capture sparks back (they draw on Web), tier-up pop, build thunk, laser squat, hit knock + flashes, Googatling recoil, skill-plate squeeze, status slide, result entrance, hex-chip tween (presentation only); 0.31.9 = animation pass slice 1 (J4): small responsive taps, capture squash, launch / arrival, HUD ticks (presentation only, scripts/juice.gd); 0.31.8 = foldable phones: one viewport scaling rule for HUD + map (Fold6/7 inner + cover, Flip6/7); 0.31.7 = curved bridges + switch animations (relay pieces follow the routed curve; test_crooked 2953 checks); 0.31.6 = end rules 12-11: a wiped-out player loses at once (knockout, Last Stand included); a player with only laser towers loses when the rival quota reaches 3; 0.31.5 = online: a room refused for a different build now says so and the older tab reloads itself (room-full fix); 0.31.4 = decks and bridges darker slate so the map no longer reads pale on phones (option B, scene light unchanged); 0.31.3 = crooked platforms fixed (relay honeycomb bent along routed bridges, mirror-exact bridges on Y-07 / Y-11 / Y-14); 0.31.2 = approved skill names + COLLECTION DAY / FINAL NOTICE (names-apply); 0.31.1 = constant bridge speed (4.27 m/s after the trial ended), balance 12-04 (Last Stand 5:00 / 7:00 / 8:00), pck 62.5 MB (lossy WebP colour maps), vat screens 10 states, 20 old screens on the 44 pt kit, one in-game HUD (P1) + slim bezels, SETTINGS coming soon; 0.31.0 = painted pit background, light + ONE MAIN COLOUR + rims, send ring, Last Stand rule A, routed bridges, 44 pt menu + life pass, skins out; 0.30.6 = vat-screen safe margins, FACTION default colour, player zoom off, lighting + r8 material fix (UV1 paint on vats/drill, metal cap 0.3), neutral vat goo grey; 0.30.5 = conveyor curves, bridge kit r2 + mid-deck fix, skill goo fix, AI vat screens on the model glass; 0.30.4 = painted structures (export r8 + relays r1 as kit3, 512 px) + Web pack cleanup; 0.30.3 = send ring art (style r01) on the target vat; 0.30.2 = hotfix: the send ring opens on the TARGET vat (the lab's gesture); 0.30.1 = Ooze 3.0 staging round 2 (branch ooze3): no-left-HUD UI round 12 + maps re-baked and centred; history in CHANGELOG.md
const WORLD_PIC_FLOOR := true   # the demo's lab5 floor on every map (the fog / tube work was tuned on it); was Rules.demo only
const LOOK_LAB2 := true   # the lab2 world look (cream decks, owner rim band, lab floor + surround) is the default (Daniele 2026-11-12: "the new status quo"); dev --look-old = the 0.24.1 look, --look=lab = test v1
const HUD_LAB := true    # hud-lab (2026-11-13): the round-29/30 lab HUD pack (HudLab) is THE in-match HUD (false = the pre-lab HUD)
const VERSION_NAME := "Alpha 23"


static func version_label() -> String:
	## What the screens show (Daniele, 2026-09-29: "shouldn't it be just alpha 22.0x"): "ALPHA 22.2" from VERSION 0.22.2 - the
	## internal VERSION stays x.y.z (pack URLs ?v=, the exact-match rule online).
	var parts := VERSION.split(".")
	if parts.size() == 3 and parts[0] == "0":
		return "ALPHA %s.%s" % [parts[1], parts[2]]
	if parts.size() == 4 and parts[0] == "0":   # hotfix form 0.x.y.z (0.24.3.1 -> "ALPHA 24.3.1")
		return "ALPHA %s.%s.%s" % [parts[1], parts[2], parts[3]]
	return "%s v%s" % [VERSION_NAME.to_upper(), VERSION]

# kit geometry (metres)
# OOZE 3.0 SIZES (Daniele 2026-11-27, Hub Desk: "platform r 6 -> 7.6 without the pier connector"; plan 3.0-ARCHITECTURE-PLAN
# 2026-11-27 sec 2.1): the platform swallows the pier, so R + PIER stays 7.6 and every deck keeps its end point (span() unchanged).
# Radii that belong to the PLATFORM scale with R (ratio from R 6 kept); radii that belong to the centre STRUCTURE (EXIT_R, the
# door at the tank) stay, because structures are not scaled in this build. Was R 6.0, PIER 1.6.
const R := 7.6                       # platform radius
const PIER := 0.0                    # connector length beyond the rim (none in 3.0)
const R_SCALE := R / 6.0             # platform radius against the 2.0 platform (6.0 m): scales the platform-bound radii below
const S := 4.0                       # one deck module (short bridge)
# OOZE 3.0 WP2c (Daniele 2026-11-27: "they should be larger but here it seems you're still using the bridges in old width"):
# DECK_W = the 3.0 bridge deck's full width across, from bridge kit r1 (Models/2.0/bridge-kit-r1/bridgekit.py HALF_W 2.244 =
# 4.488 m; README "a deck 4.488 m wide"; relay bridges v3 use the same HW). THE one deck-width number: the map tools read it
# from here (Tools/MapBuilder/mb/kit.py DECK_W -> planner HW / D_PHYS, rulebook G11 / G13, gmaps3 CLEAR), the game widens the
# kit deck pieces by DECK_SCALE (MapBuilder.build3) and test_maps4 checks clashes at DECK_W / 2. Was the kit Deck_S's 3.48 m.
const DECK_W := 4.488               # m: deck width across the bridge (3.0 bridge kit r1)
const KIT_DECK_W := 3.48            # m: the kit Deck_S / relay v2 deck pieces as modelled (the 2.0 width)
const DECK_SCALE := DECK_W / KIT_DECK_W   # 1.29: the kit deck pieces' scale across the bridge
const W := 2.8 * DECK_SCALE         # walkable deck width (2.8 of the 3.48 m kit deck; 3.61 of 4.488)
# OVERPASS (GAME-RULES sec 7: "overpasses cross at different heights without joining"): an L deck
# built as ramp up + raised span on pylons + ramp down (kit Deck_Overpass_*, OVER_H in
# build_kit_2_0.py). Hordes follow the rise; a line on an overpass never touches another deck's line.
# legacy maps/ only - maps 3.0 use MapBuilder.OVER_H levels
const OVERPASS_H := 2.6

# legacy maps/ routing cost per deck module (Sim.edge_cost, non-v3 only); maps 3.0 route by
# drawn length / move_speed()
const MODULE_SECONDS := 2.0          # routing cost per module only (relative); real speed below
const ROUTE_NODE_SECONDS := 1.0      # routing: what crossing a node adds to a route (Sim.find_route; relative)
# the pour (a line walking off a missing deck's lip, Sim._cut_range / step): a head at most POUR_STEP m past the
# lip walked off it this step (view only); a line pouring into its target enters at least POUR_MIN_RATE units/s
const POUR_STEP := 1.0
const POUR_MIN_RATE := 4.0
const ARC_R := 3.8 * R_SCALE         # (4.81 m; 3.8 at R 6) hordes flow around a node's centre structure at this radius
const EXIT_R := 2.2                  # hordes leave from the tank bottoms (sends start at the tower); structure-bound, not scaled
const PATCH_SPACING := 1.8           # metres between sample points along a line (Sim cuts, probes)

# UNITS LEAVE THE VAT ONLY AS THEY ARE EMITTED (Daniele, 2026-09-25): a send is an order; the door
# emits units into the line at exit_rate(). Units still inside stay in the vat's count and can be
# re-ordered - a new send takes over the previous order's not-yet-emitted part.

# BRAWL MOVES LIKE ALPHA 11 (Daniele, Alpha 16: "same exit and entrance speed and deck and platform
# speed of units as Alpha 11 ... the feel exactly the same"). Alpha 11: 115 px/s everywhere (no
# platform difference), one unit leaves every 12 px (0.104 s), each lands on arrival at that spacing.
# Its mean hop is 284 px centre to centre; 2.0's is 21.9 m over the 99 maps (1.68 modules), so one
# Alpha 11 px = 0.077 m: 115 px/s = 8.9 m/s, the same 2.5 s per hop, and 12 px = 0.93 m per shown
# unit. Exit = entrance = 9.6 shown units/s (x SCALE internally).
# (Those figures predate Alpha 17's and Alpha 18's -20 % each: 5.7 m/s, ~0.59 m per shown unit; the 2026-11-01 staging
# trial took another 15 % off speed and vat production: 4.84 m/s, ~0.50 m per shown unit, door rate unchanged.)
# Daniele 2026-12-04 (Desk bal-trial-15 = b): the 15 % trial is OVER; this one knob for unit movement (BRAWL_SPEED) and vat
# production (PROD) is back at 1.0. Left as a knob, not a rule: change it and speed, bridge speed and production follow.
const BRAWL_TRIAL_15 := 1.0
const BRAWL_SPEED := 8.9 * 0.8 * 0.8 * BRAWL_TRIAL_15      # m/s, decks and platforms alike (Daniele, Alpha 17: "20% slower";
                                                           # 0.18.4: "deck speed on brawl a bit slower ... reduce by 20%";
                                                           # Daniele 2026-12-04: the 2026-11-01 15 % trial ended -> 5.69 m/s before UNIT_SPEED)
const BRAWL_DOOR_RATE := 115.0 / 12.0 * 5.0               # internal units/s out of the door (and in)
# Alpha 11's route (simulation.gd route/arc): out of the vat's FRONT (the side facing the camera),
# round the platform on its route ring to the bridge, and at the target round the ring back to the
# front and in. Its ring is 122 px (~ the platform edge); here 4.8 m inside the 6 m platform.
const BRAWL_RING := 4.8 * R_SCALE    # (6.08 m; 4.8 at R 6) the route ring stays at the same share of the platform
const BRAWL_SPACING := BRAWL_SPEED / BRAWL_DOOR_RATE * 5.0   # metres between bodies: speed / Alpha 11 rate (the door rate is not
                                                             # production and stays: bodies walk slower out of the same door, so
                                                             # they stand 15 % closer, 0.50 m per shown unit - speed-15 trial)
const BRAWL_EXPAND := 85.0 * 21.9 / 284.0                 # 6.6 m: columns widen from single file (85 px)


static func front_dir() -> Vector3:
	## The side of every platform that faces the camera (every structure faces the viewer).
	return Vector3(0, 0, 1).rotated(Vector3.UP, view_yaw)


static func move_speed() -> float:
	return BRAWL_SPEED * unit_speed()


static func deck_speed() -> float:
	## BRIDGE SPEED (Daniele 2026-12-03: "units on bridges move based on length of bridge while the speed at which units move
	## should be consistent"): ONE speed on every bridge, whatever its length or curve; crossing time = drawn length / this.
	## It is the Alpha 11 line speed (BRAWL_SPEED x UNIT_SPEED = 4.27 m/s since the trial ended, 2026-12-04), the speed the honest 4 / 8 / 12 m decks of 0.30.6
	## were timed at (1.10 / 2.20 / 3.31 s, shown x5 like every Alpha 11 number), so a straight deck keeps its tier seconds and a
	## routed one takes longer by exactly its extra metres. Platforms walk at the same speed (platform_mult 1.0).
	return move_speed()


static func unit_speed() -> float:
	## OOZE 3.0 UNIT_SPEED (was LAB option unit_speed, lab4 job 2): x BRAWL unit speed and door rate together, so a line keeps
	## its spacing (metres_per_unit).
	return UNIT_SPEED


static func platform_mult() -> float:
	return 1.0                                       # one speed everywhere (Alpha 11)


static func exit_rate() -> float:
	return BRAWL_DOOR_RATE * unit_speed()


static func metres_per_unit() -> float:
	## Line density: Alpha 11's column spacing (speed / rate).
	return BRAWL_SPEED / BRAWL_DOOR_RATE


static func max_chain() -> float:
	return 100000.0                                  # Alpha 11 columns are as long as the send
# LAST STAND toggle (Daniele: "add a toggle for Last Stand on or off in the match settings").
# Off: no ring collapse; the Very Last Stand still runs at 6:00 and the 7:00 end still decides.
static var last_stand: bool = true
# CAMERA (Daniele, Alpha 14 playtest: "map size should be fixed, no zoom... too vertical"; "vats and
# buildings should all face the viewer on every map"). The camera is fitted once per screen size
# (the player may zoom in from that fit since 0.23.6, below); VIEW_YAW is set per map before it is built so every structure faces it.
const CAM_PITCH := 41.0              # Daniele (2026-09-30): "camera angle too low, raise of 20%" (34 -> 41; 58 until 0.22.3)
const CAM_PITCH_LARGE := 58.0        # LARGE maps (tags.size "L"): the original pitch (Daniele 2026-09-30: the tilt made them "very hard to play")
const CAM_LARGE_SIZES := ["L", "XL"]
# 0.23.13 (Daniele 2026-10-12: "for big maps the camera is too tilted, adjust the camera default angle based on map size"):
# the pitch steps up with the map's size tag (tags.size) - tiny maps keep the low 41 deg diagonal, the bigger the map
# the more top-down. A map without a size tag keeps CAM_PITCH. Each step re-checked with tests/phone_fit.tscn.
const CAM_PITCH_BY_SIZE := {"XS": 41.0, "S": 45.0, "M": 50.0, "L": 62.0, "XL": 66.0}
                                     # "too vertical" at 55 on the deep maps 3.0; Alpha 18, maps 4.0: "a bit more
                                     # from the top" - each map gets its own pitch, 58 on every maps 4.2 map, see MapCamera;
                                     # Daniele, 2026-09-29, Map Lab: "34deg is best" - lower, more diagonal, every map, no per-map overrides)
static var view_yaw := 0.0
# Player zoom - OFF since 0.30.6 (Daniele 2026-12-02: "need to remove ability to zoom"): pinch and the wheel do nothing in
# a match; the view is the per-map framing (MapCamera / Board3) and the Last Stand's own close-in (main._collapse_zoom).
# When on (Daniele 2026-09-30: "zoom, use 2 fingers to zoom"): pinch on phones, the wheel on desktop, around the fingers'
# midpoint / the pointer; never wider than the fitted whole-map view, never closer than CAM_ZOOM_MIN of it; the view's centre
# may stray from the fit's by up to (1 - zoom) of the map's half size. Lessons keep the fixed camera either way.
const PLAYER_ZOOM := false
const CAM_ZOOM_MIN := 0.35
const CAM_WHEEL_STEP := 1.12          # one wheel notch
# LOW DETAIL (Debug panel / options): half the river ring and no outer ring, one resident per tank,
# no surface normal maps (for materials built after it is set) - to test whether the build is what
# makes a machine "run like crazy" (Daniele, Alpha 13 playtest).
static var low_detail: bool = false
# WORLD LAYER (Daniele, 2026-11-06): the floor under the decks, a goo tube per node, capture push, fall splats and goo
# crawling back to the tubes (world_layer.gd). View only - the Sim and the protocol never read it. --no-world turns it off.
static var world_layer: bool = true
# HIDE ENEMY COUNTS (Daniele, Alpha 16: a toggle in the options and Debug). On: no unit numbers on any
# enemy node (badges show the seat letter). Off: every count shows, as Alpha 11 did.
static var hide_enemy_counts: bool = false
# DEBUG TOOLS (Daniele, 0.18.7: "we are past debug tools ... you can hide them (in case we want to reactivate
# them later maybe put in options)"): the in-match Debug button and panel, off unless switched on in OPTIONS.
static var debug_tools: bool = false
# PROTO DEBUG (Daniele, 2026-11-02: "for proto add debug features like speed up player production and speed up time so
# I can test fast"): GAME SPEED and MY PRODUCTION in the Debug panel, plus refill / +100 / Last Stand now. On only in a
# proto build (VERSION "...-proto<n>"), so the real game never reaches it; offline matches only (online the host's sim
# must stay in sync). The panel sets the two values below; Sim.debug_prod holds the production multiplier per seat.
static var proto_debug: bool = VERSION.contains("-proto") or VERSION.contains("-demo") or VERSION.contains("-lab")   # demo / lab are test lines too
# DEMO BUILD (Daniele 2026-11-07: "put somewhere else where there's just a playable demo of this"): VERSION "...-demo<n>" =
# the picker offers MapPool.DEMO only (R-01 STRAIT) and the world layer starts with the lab picture floor (no URL flags).
static var demo: bool = VERSION.contains("-demo")
# LAB BUILD (Daniele 2026-11-23: "build the lab with all the test so we test and tweak the game"; 05 Handoff/handoffs/LAB-BUILD-PLAN
# 2026-11-23.md): VERSION "...-lab<n>" = grey-box test cards at oozesyndicate.com/lab/. Turns on proto_debug, NOT demo or quota.
# OOZE 3.0 (plan 3.0-ARCHITECTURE-PLAN sec 2.2): the lab rules ARE the game now. The lab build, its cards, the lab option shim and
# the lab-prefixed names were deleted in WP6 (2026-11-27; tag ooze3-pre-wp6 / lab4-final keep them). A VERSION "-lab<n>" only keeps
# proto_debug on.
# ---- OOZE 3.0 RULES (Daniele 2026-11-27, Hub Desk answers). Static vars, so old tests can run the legacy game (comments say what
# the 0.25 game did).
static var JOINTS := true            # joint edges (clusters): no deck, unbreakable, vat-to-vat path (0.25: no joints)
static var RELAY_SET := true         # RELAY_ARCHIVED kinds (lift, tilt, remote, laser_relay) play as plain nodes (0.25: all kinds)
static var GAT_REACH: float = R      # Googatling reach from its node centre = its own platform, 7.6 m (0.25: MACHINEGOON_RANGE 10 m)
static var GAT_POWER := 1.0          # x Googatling fire rate (MACHINEGOON_RATE[tier] x this)
static var GAT_AMMO := 1.0 / 3.0     # own garrison units spent per unit killed: 1 unit per 3 kills (0.25: 1.0, one per kill)
# GOO ROCKET BATTERY (ON since 0.35, Daniele 2026-12-26 "Yes, rockets next"; --gat-rockets=0 = the stream again; Daniele 2026-12-25: "increase area of effect of googatling to 1.5 platforms,
# rockets actually destroy an area of enemies where they land t1 1 rocket t2 2 rockets t3 4 rockets, rockets shoot in the air and then go
# hit the attacking columns", "damage wise the same", rockets that "follow targets"). The Googatling fires salvos instead of its stream.
# RELOAD is the balance lever (Daniele 2026-12-25: "we can balance spawn kill with the reload time"). One rocket's load =
# MACHINEGOON_RATE[tier] x GAT_LOAD_S / rockets: with GAT_LOAD_S = the reload the kills per second on ONE line stay the stream's; the gain
# is the circle: every enemy line in it loses up to the load. Paid at launch: load x GAT_AMMO own units (1 per 3 kills, as today).
static var GAT_ROCKETS_FLAG := not "--gat-rockets=0" in OS.get_cmdline_user_args()   # this device's switch; an online round takes the host's
static var GAT_ROCKETS := GAT_ROCKETS_FLAG
static var GAT_ROCKET_REACH := 1.5 * R                    # 11.4 m from the node centre (the stream: GAT_REACH 7.6; laser 12)
static var GAT_ROCKET_COUNT := {1: 1, 2: 2, 3: 4, 4: 6}   # rockets a salvo, by tier (T4: a T4 vat turned by Pivot / Halo only, never built)
const GAT_RELOAD := 3.0              # the reload and the load in play (chosen from the AI matches of 2026-12-26)
const GAT_LOAD := 3.0
static var GAT_SALVO_S := _gat_arg("--gat-reload=", GAT_RELOAD)  # s of reload after a salvo, targets or not (trial: --gat-reload=<s>)
static var GAT_LOAD_S := _gat_arg("--gat-load=", GAT_LOAD)   # s of the stream's kills one salvo carries (--gat-load=<s>)
static var GAT_ROCKET_FLIGHT := 1.2                       # s from launch to landing, whatever the distance
static var GAT_ROCKET_RADIUS := 3.0                       # m: the circle a landing rocket hits (6 m of column in it = 50 sim units, over any load here)
static var GAT_ROCKET_STAGGER := 0.12                     # s between the rockets of one salvo
# AEGIS PASSIVE (Daniele 2026-12-28: "17 24 31%"): its Gookets reach further, by tier; also vats turned by Pivot or Halo. T4: a proposal.
const AEGIS_GAT_REACH := {1: 1.17, 2: 1.24, 3: 1.31, 4: 1.38}
const GAT_HIT_SEEN := 1.5                               # s a line remembers where a rocket hit it (for the view: UnitView closes the gap)
static func _gat_arg(key: String, def: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key):
			return clampf(float(a.substr(key.length())), 0.5, 30.0)
	return def


static var UNIT_SPEED := 0.75        # x BRAWL unit speed and door rate: DECIDED, Daniele 11-27 x0.75 (tried as "(try)", kept; status-031 §8) (0.25: 1.0)


# RELAY SET (3.0 rule, was the lab option relay_set; Daniele 2026-11-23: "keep rotate, retract, switch and launcher; turn ferry and conveyor to hazard
# only; replace laser relay with simply nodes starting at googatling T3 and archive the rest"): the relay kinds a lab match never
# creates nor offers (Sim.setup turns such a node into a plain one while RELAY_SET is on; tests/test_rules3.gd checks no 3.0 map
# uses them). Their code stays for the old maps.
const RELAY_ARCHIVED := ["lift", "tilt", "remote", "laser_relay"]


# LAST STAND = QUOTA (Daniele 2026-11-15, the demo prototype bd016a0d in ooze-wt/demo-river-quota; ported to the lab by WP4 with
# Daniele's 2026-11-23 changes: "launch i agree should be 1 point per tier" and "relays shouldn t launch (as some pas break if
# they do)"). A platform's Last Stand drop is a LAUNCH: it pays its NODE TIER (T1 1 ... T4 4; a tower / forge node its node tier)
# to its owner's side at liftoff (neutral: nobody). Relay nodes never launch (nor fall) and junctions never score. The Very
# Last Stand runs down to the last platform. The match ends on elimination, on a lead nobody can catch (lead > the points still
# on the board) or after the last launch: most quota wins, a tie goes to the side that held the last
# platform (neutral: DRAW). A map's lastStand.quota block (rings + orders) is its launch order.
# OOZE 3.0: the quota IS the Last Stand (Daniele 11-27 "Last Stand = the quota"); false = the 0.25 ring collapse (old tests).
static var quota: bool = true
const QUOTA_END_SPARE := 1.0         # s: the Very Last Stand's last launch lands this long before the hard end (Sim._vls_queue_next)
const QUOTA_LAUNCH_TIME := 1.5       # s: the platform's flight to orbit (Fx._launch; Daniele 11-15 "straight up, leaves the screen")
const QUOTA_LAUNCH_RISE := 70.0      # m it climbs in that time (past the top edge at the phone camera)
# END RULES (Daniele 2026-12-11). KNOCKOUT: "a game disappearing is a hard loss" - a seat with no node, no line, no throw and no
# monster left loses at once, Last Stand (quota) included. TOWERS ONLY: "if a player is still alive but only holds a laser tower that
# player cannot win, hence when the quota of the adversary is 3 or more game should conclude" - a seat whose every node is a tower
# (TOWER_STRUCTURES: no vat, nothing building, no relay or special) and with no unit out loses once the rival's quota reaches
# TOWERS_ONLY_QUOTA (quota points, the tier points the HUD shows). Sim.end_reason names how a match ended (the end screen's line).
const TOWERS_ONLY_QUOTA := 3
const TOWER_STRUCTURES := ["machinegoon", "laser"]   # Googatling, Laser tower: they shoot, they never produce a line
const QUOTA_AI_BONUS := 30.0        # AI target-score bonus for a doomed (warned) T2 platform it can take before liftoff (x tier / 2)
const QUOTA_AI_ARRIVE := 2.0         # s: the AI's line must land at least this long before the liftoff
const QUOTA_AI_KEEP := 3.0           # shown units the AI leaves on its own doomed platform when it evacuates (to hold it)


# KIT2 at drill node SIZE D (Daniele 2026-11-18 "also in staging gogogogo"; kit2-staging, from bg-44b4 ea662788 / demo2-kit 24c346f):
# the platform + vats baked from Models/2.0/kit-v2-detail at x0.68 (bake_demo2.py) and the full-size column (r 1.088) with its
# wine bands (bake_demo2_D.py) in assets/kit/kit2/. VIEW ONLY and STATIC on staging: no launcher, no QUOTA, no river (the collar,
# bit and legs sit under the 0:00 goo in the demo, so they are not ported). Lasers, machinegoon, bridges, pillars stay the current kit.
# The --no-kit2 fallback (the 0.25.0 lab platform + vats) was deleted 2026-11-23 (tag archive-2026-11-23); labkit/Platform_Standard
# + Vat_T1_capneon stay: MapBuilder._warm_kit2 seeds the deck materials from them.
static var kit2: bool = true
const DEBUG_SPEEDS := [1, 2, 4, 8]           # x whole sim time (production, movement, cooldowns, relays, the clock)
const DEBUG_PRODS := [1.0, 2.0, 5.0, 10.0]   # x the human seat's production only
const DEBUG_ADD_UNITS := 100                 # shown units (x SCALE in the sim) added to the selected own node
const DEBUG_SUBSTEP := 0.1                   # sped-up frames step the sim in chunks of at most this (as --ff does)
static var debug_speed: int = 1
static var debug_prod: float = 1.0          # the human seat's (copied into Sim.debug_prod at each match start)
# TERRITORY LOOK (Daniele, 0.18.7: "the lane fight chat did some try with goo instead of neons, can you
# try adding it so i can get the feel of it and add it as a toggle (could be a cosmetic later on)").
# false = NEON (today's owner-colour neon trims, pier stripes and rims); true = GOO: owned platforms and
# deck halves under goo in the player colour, units in their race colour with a player-colour rim
# (GooTerritory, UnitView). Pure view.
static var goo_territory: bool = false


static func goo_look() -> bool:
	return goo_territory

# CONTACT (Alpha 12, Daniele: "whenever an enemy crosses the hitbox of a unit they fight... a unit
# crossing an enemy unit should always start a combat to death"): contact is geometric, anywhere -
# decks, piers, platform arcs - a horde's head within CONTACT_R of any patch of an enemy line
# engages it; the fight then lasts until one side is gone.
const CONTACT_R := 2.1               # metres: about one deck width across, one patch along

# RELAYS (GAME-RULES sec8): player-fired; the warning previews the outcome (the deck is still there and
# walkable: lines on it have RELAY_WARNING s to clear it), then the authoritative tick takes the going
# decks away at once - every body still on one falls, whatever the kind (Daniele, 0.18.7: "no bridge =
# bridge down") - while RELAY_MOVE seconds of visible motion play (rotation pivots and flings, retract
# slides in, switch/remote dissolve); an appearing deck is walkable once its motion ends; then
# RELAY_COOLDOWN before the next fire.
const RELAY_WARNING := 1.0          # Daniele (0.18.6): "bridge alert ... just 1 sec" (was 3 s)
const RELAY_COOLDOWN := 7.5        # Daniele 2026-12-25: +50 % ("increase relays shooting time of 50%"); was 5.0 (Alpha 13 playtest)
# Daniele (2026-09-28): rotors can be used as "meat grinders" (always connected, dropping what is on their decks) -> a longer
# cooldown for ROTATION relays ("10 is fine for now"); other kinds keep RELAY_COOLDOWN.
# Daniele (2026-11-03): rotor cooldown up by 7/5 ("5 -> 7" quoted on the base; rotors were at 10).
# Daniele (2026-12-25): +50 % here too, 14 -> 21.
const RELAY_COOLDOWN_BY_KIND := {"rotation": 21.0}
# ROTOR TEST MAPS X-01..X-03 (Daniele 2026-12-28): the running map's own rotor wait ("rotorWait": 11), 0 = the rule above. Set by Sim.setup.
static var rotor_wait := 0.0


static func relay_cooldown(kind: String) -> float:
	if kind == "rotation" and rotor_wait > 0.0:
		return rotor_wait
	if RELAYS_PROTO.has(kind):
		return float(RELAYS_PROTO[kind]["cooldown"])
	return float(RELAY_COOLDOWN_BY_KIND.get(kind, RELAY_COOLDOWN))


static func secs(s: float) -> String:
	## Seconds for a readout: "21", "7.5" (int() showed 7.5 s as 7).
	return str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s


# RELAYS 3.0 PROTOTYPES (01 Rules/RELAYS-3.0-PROTOTYPES.md, spec v1 2026-10-27; map schema 01 Rules/relays-proto-schema.md):
# five relay-like mechanics on the test maps P-01..P-05 only - a kind exists only where a map uses it, the pool maps are
# untouched. Common rules as today's relays: the owner fires (double-tap / SWITCH), RELAY_WARNING s with a ghost of the
# outcome, the motion, then the kind's cooldown. Conservative first readings; every open point is in OPEN-QUESTIONS.
#   ferry     a deck that carries everything on it across a gap: travel = secs_per_8m per 8 m of the gap; the hull is
#             `hull` of the deck long; lines reaching an empty pier queue at its lip (no waterfall)
#   conveyor  a deck with a direction: lines with the flow x`with`, against it x`against`; fire flips it (`move` s, x1)
#   launcher  fire = ARMED `armed` s: every own line entering the node is thrown at the target (`flight` s in the air,
#             immune), landing over `land` s like a normal arrival; `reach` = the most bridges to the target
#   lift      the node is a platform at level 0 / 1: only its decks at the current level are open; the move takes
#             `move` s, the closing decks drop what is on them, lines on the platform ride (`rise` m per level, view)
#   tilt      the node tips toward its next exit (`move` s): every line on the platform (not the garrison) slides out that
#             deck as a new order to that neighbour, enemy lines too
# ROUND 2 (Daniele's verdict 2026-11-01; RELAYS-3.0-PROTOTYPES.md "Round 2") - replaces the readings above where they differ:
#   ferry     MOVING BRIDGE, nobody fires it: the gap's deck keeps sliding sideways out of line and back on a fixed
#             cycle - in line (walkable) `open` s, `slide` s out, `away` s out of line, `slide` s back, then the same to
#             the other side. Routes always count it as a way across; whatever is on it when it starts to slide out
#             falls, and a line reaching the lip while it is out pours into the void (no queue). `open` is worked out per
#             gap so that `survive` of a long stream makes it across: open - crossing = survive x the half cycle
#   conveyor  the WHOLE line is pushed while any of its bodies stands on a belt (more of it with the flow: x`with`,
#             more against: x`against`); a line still leaving its vat is fed out of the door that much faster
#   launcher  the aim steps to the next of its targets every `cycle` s on its own; the owner's fire LOCKS the current
#             target and arms the pad (the throw rules are unchanged)
#   lift      rules unchanged; round 2 is its look (`rise` 2.6 view m, the closed level dimmed and sunk, an UP / DOWN badge)
#   tilt      the platform stays tipped `hold` s: every line on it or walking onto it meanwhile (any owner, arrivals too)
#             slides out down the lit exit as a new order to that neighbour; the garrison stays
# Round 3 (Daniele's proto4 verdict, 2026-11-02; tests/relays_v3_probe.gd):
#   ferry     "amazing" - kept; its OWNER may HOLD it in line `hold` s (double-tap while in line; its clock stops), then
#             `cooldown`; hold 0 = round 2. Also a plain map piece: a "proto": "ferry" deck with no relay (always running)
#   conveyor  x`with` 2.25 / x`against` 0.3 (was 2.0 / 0.5); also a plain map piece (deck "belt": "AB" / "BA", no relay)
#             or a relay whose map sets "switch": false (it never flips)
#   launcher  faster: lines pour into the air x`pour`, `flight` 2.0 -> 1.1 s, `land` 1.5 -> 0.5 s, the aim steps every
#             `cycle` 10 -> 4 s; a rival's Relay Hack / Rewire makes it MISFIRE `misfire` s (throws into the void, lost)
#   tilt      REDIRECT (Daniele, Hub Desk tilt-what): units stepping on it while tipped go to the node it points at, the rest
#             of the line keeps its way; the owner's redirected units attack x`own` 1.1, rivals sent into the owner's node
#             x`rival` 0.9. The lag fixed (the platform left MapBatch's static slots)
const RELAYS_PROTO := {
	"ferry": {"cooldown": 20.0, "survive": 0.3, "slide": 0.4, "away": 0.2, "side": 7.5, "hold": 4.0, "open": 20.0, "out": 10.0},   # open 10 -> 20 (Daniele 2026-11-09, proto25 review: "ferry too fast -> connected time ~15/20 s"; conservative = 20, OPEN-QUESTIONS)   # open / out (Daniele 2026-11-06, proto21: "increase time per position to 10 seconds, 10 in 10 out"): every ferry stays in line 10 s, a 1-bridge ferry 10 s out of line (the 3-way hull keeps its quick lane change); survive no longer sets the open time; side: the view's metres out of line; slide / away 1.0 / 0.6 -> 0.4 / 0.2 (Daniele 2026-11-06: "ferries need to be faster"; then "yes, go faster": survive 0.5 -> 0.3)
	"conveyor": {"cooldown": 5.0, "with": 2.25, "against": 0.3, "move": 1.4},
	"launcher": {"cooldown": 30.0, "armed": 8.0, "flight": 1.1, "land": 0.5, "reach": 3, "cycle": 4.0, "pour": 3.0, "misfire": 6.0},
	"lift": {"cooldown": 10.0, "move": 1.4, "rise": 2.6},   # rise: the view's metres per level (🎨's model: 2.6)
	"tilt": {"cooldown": 10.0, "move": 1.4, "hold": 6.0, "own": 1.1, "rival": 0.9},   # round 3: redirect (own / rival attack)
}
# LAUNCHER TURRET (Daniele 2026-11-06, rule change: "a 3-tier loading cannon turret"; Desk dec-launcher-turret answered
# 2026-11-06): the owner's tap freezes the aim and starts LOADING at once (no warning). Every line whose head enters the
# platform meanwhile - own, allied AND enemy, not decoys, not a line leaving the node - is loaded into the cannon until it
# holds LAUNCHER_LOAD[tier] or LAUNCHER_LOAD_S[tier] s have passed; then the whole load is fired at the frozen target as
# one salvo (one throw per seat, RELAYS_PROTO.launcher.flight s in the air, landing together over .land s as a normal
# arrival: the existing node combat with every faction's totals). Then RELAYS_PROTO.launcher.cooldown. Shown units: loads
# 50 / 100 / 150; upgrade cost = the Alpha cannon prices 15 / 25 / 35 shown (T1 is the map's, so a T2 costs 25, a T3 35).
# Not indestructible (his note): it falls in the Last Stand like any node, but nothing takes it below T1 - a capture costs a
# tier (min T1, like a vat), a Sinkhole drops a T2 / T3 a tier and is refused on a T1. Nothing else is built on its slot.
static var LAUNCHER_COST := {1: 75, 2: 125, 3: 175}        # shown 15 / 25 / 35 (T1 = the map's own; upgrades to T2 / T3)
static var LAUNCHER_LOAD := {1: 250, 2: 500, 3: 750}       # shown 50 / 100 / 150: the most a salvo holds
static var LAUNCHER_LOAD_S := {1: 2.0, 2: 4.0, 3: 6.0}     # seconds of loading at most
const LAUNCHER_MAX_TIER := 3


# TWO DOORS (Daniele, 2026-11-02: "a success, promote it to the main game"; tried on proto3/4 since 2026-11-01): every BRAWL
# platform has a second door opposite the front one (the camera-far / top side). An ARRIVING line goes round the ring to
# whichever door is nearer from the deck it arrives on (ties: the front door), then in; a LEAVING line likewise comes out
# of the door nearer its bridge (DOOR_EXITS). Only doors in AND out keep the half-turn maps exactly even (N-11 / 14 / 20 /
# 22 / 24 / 28: seat A vs B 0.00 s, tests/door_probe.gd). Readout: a floor arrow at each door that lights while a line uses
# it (DoorView). Static vars so test_sim can measure every reading; false = Alpha 11's single front door.
static var TWO_DOORS := true


# Lines also LEAVE by the nearer of the two doors toward their bridge; false = entry-only (exits by the front door).
# No effect without TWO_DOORS.
static var DOOR_EXITS := true


static func exit_angle(a_out: float) -> float:
	## BRAWL: the angle of the door a line leaves by toward the ring point at a_out. The front door unless both switches.
	if TWO_DOORS and DOOR_EXITS:
		return entry_angle(a_out)
	var front := front_dir()
	return atan2(front.z, front.x)


static func entry_angle(a_in: float) -> float:
	## BRAWL: the angle (round the platform centre) of the door an arriving line walks to from the ring point at a_in.
	## One door: the front. TWO_DOORS: the nearer of front / back along the ring, ties to the front.
	var front := front_dir()
	var a_front := atan2(front.z, front.x)
	if not TWO_DOORS:
		return a_front
	var a_back := wrapf(a_front + PI, -PI, PI)
	if absf(wrapf(a_back - a_in, -PI, PI)) < absf(wrapf(a_front - a_in, -PI, PI)) - 0.001:
		return a_back
	return a_front


static func is_proto(kind: String) -> bool:
	## A Relays 3.0 prototype kind (test maps only).
	return RELAYS_PROTO.has(kind)


static func proto_tag(kind: String, state: String, phase: String) -> String:
	## The node tag's state text for a prototype relay (HUD): OPEN n / SHUT n, A>B / B>A, UP / DOWN, EXIT n, AIM / LOCK / ARMED.
	match kind:
		"ferry":
			return state                                    # round 2: OPEN n / SHUT n (Sim.proto_state_text)
		"conveyor":
			return state.substr(1, 1) + ">" + state.substr(2, 1)
		"lift":
			return "UP" if state == "l1" else "DOWN"
		"tilt":
			return "EXIT %d" % (int(state.substr(1)) + 1)
		"launcher":
			return "ARMED" if phase == "moving" else ("LOCK" if phase == "warning" else "AIM")
	return state

# A FULL TURN (Daniele 2026-12-28: "the rotator instead of turning 90/180 like it usually does it turns 360 so, no bridge
# remains orphan but rotator retain a function of metatgrinder"): a relay of these kinds whose next position would split the
# standing map goes all the way round and ends where it was (Sim.relay_full); the other kinds are still refused (relay_held).
const RELAY_FULL_TURN := ["rotation"]
const RELAY_BRIEF := ["switch"]      # a switch cuts the way only for a moment instead: it goes, and comes back by itself after
const RELAY_AWAY := 5.0              # this many s (Daniele 2026-12-28); its usual wait starts when it is back
const RELAY_FULL_MOVE := 1.4         # s it takes (its bridges are gone that long); a normal turn is RELAY_MOVE
const RELAY_FULL_RISE := 3.0         # m its bridges lift over the platforms they pass on the way round (view only)
const RELAY_MOVE := 1.4              # seconds the deck visibly moves/dissolves (its troops fell when it started)
# RELAY V2 (the relay redo, Alpha 22 - Daniele 2026-09-28 "they good"; Models/2.0/structures_2_1/relay_v2.json +
# build_relay_v2.py): one standard BUTTON PLATFORM per relay off the rim (Relay_Button_<Kind>_v2, the tap target),
# a MECHANISM on the pier of every relay bridge, marked relay decks and violet GHOSTS of where the bridge will be.
# The node centre holds the structure (laser / forge / monster hub); a double-tap on the button or the node fires it.
const RELAY_RIM_DIST := R + 2.0 + 0.45   # json RIM_DIST: the pad centre from the node centre (R + pad + 0.45; 10.05 m, was 8.45)
const RELAY_PAD_R := 2.0             # json pad_radius
const RELAY_BUTTON_Y := 0.22         # json buttons[*][2]: the "Button" empty (tap target) above the pad
const RELAY_BUTTON_CLEAR := RELAY_PAD_R + W / 2.0 + 0.3   # pad radius + half a deck + 0.3 m: pad and bridge never touch
const RELAY_MIN_SEP := 21.60         # json min_separation_deg_from_any_bridge = asin(CLEAR / RIM_DIST) = asin(3.7 / 10.05) (25.97 at
                                     # RIM_DIST 8.45): a node needs a 43.2 deg gap (51.9 at R 6) between two bridges (json node_needs_a_gap_of_deg; test_maps4 checks it);
                                     # a smaller gap moves the pad out to CLEAR / sin(gap / 2) and stretches its Strut
const RELAY_HIT_PT := 44.0           # the button's tap disc on a phone, points across (Apple's minimum; tests/phone_fit)
const RELAY_HIT_PAD := 1.15          # the disc is at least the pad's projected radius x this (desktop / close-ups)
# SEND GESTURE (Daniele, 2026-11-03, relay review item 19): drag from your vat; the target snaps to the best reachable node in
# the drag direction (main._send_pick), is ringed live, and release ANYWHERE sends. Release inside the dead zone without having
# left it = no order (the phone's escape); dragged out and back onto the origin = HOLD (queued units stop, the bridge is committed).
const SEND_CONE_DEG := 30.0          # half-angle of the aim cone from the origin's centre (+-30 deg)
const SEND_DEAD_ZONE_PT := 24.0      # release within this radius of the press point, never left: the gesture is cancelled
const SEND_FLICK_SECONDS := 0.25     # a release this soon after the press ...
const SEND_FLICK_PT := 10.0          # ... after this much travel is a FLICK: it sends the current share in its direction
const SEND_RING_PT := 40.0           # the live target ring, points across on a phone (>= 33 pt readable; tests/send_aim_check)
const SEND_FAIL_LOG_KEPT := 200      # user://telemetry/send_failed.json keeps the newest this many failed sends
const DECK_HIT_PT := 44.0            # a deck's tap band for the deck skills on a phone, points across (SkillDock._deck_at; 2026-11-01,
                                     # Daniele: "bridges are sometimes hard to click"); invisible - the deck keeps its look
# DEMOLISH-TAP (Daniele 2026-11-15: "if lets say bridge X is destructable and has at its edge connectors A and B the area
# that is marked for destruction is the whole AXB and when clicked it destroys all 3 starting from X and then AB (in 1
# second)"). The bridge-dropping skills (Demolish, Sever) aim at the whole span rim to rim: deck X plus its connectors A, B.
const DROP_SPAN_W := W + 1.2         # m across: the AXB span's tap / highlight band on the ground (deck width W + a margin)
const DROP_CONN_LAG := 0.4           # s after X goes: A and B go (X -> A, B well inside Daniele's 1 s)
const DROP_SPAN_SKILLS := ["demolish", "sever"]   # the skills aimed at a deck that bring it down
const RELAY_GHOST := Color(0.85, 0.78, 1.0, 0.28)       # OS_Ghost: the neutral violet floor (the Pier_Ghost_v2 fallback)
const RELAY_GHOST_EDGE := Color(0.92, 0.88, 1.0)        # OS_Ghost_Edge: its bright frame
# v2g (Daniele: "the ghost should have also different colour so even as ghost you can see what is switch and what is
# rotation"): each kind's ghost in its own hue (relay_v2.json ghost_colors; OS_Ghost_<Kind> floor + OS_Ghost_<Kind>_Edge)
const RELAY_GHOST_COLORS := {"rotation": Color("#4f8bff"), "switch": Color("#ffb238"), "remote": Color("#5cffb0"),
		"retract": Color("#ff6a5a"), "ferry": Color("#4fd8ff"), "conveyor": Color("#7dff6a"), "launcher": Color("#ffd23f"),
		"lift": Color("#ffe066"), "tilt": Color("#ff8c2a"), "laser_relay": Color("#ff4f6a")}         # switch = Hud.RELAY_ACCENT
const RELAY_GHOST_ALPHA := 0.45      # json: the kind ghosts' floor alpha (see-through; the edges are emissive)
const RELAY_GHOST_WARN := 2.4        # x the ghost's brightness while its relay's warning runs (it is about to be real)
# The remote's LINK (Daniele 2026-09-28: "the cable looks too weird, time to improve its look"): a thin glowing arc in
# the relay's state colour from its button up over the map to the receiver masts of the Relay_Gate_Remote_v2 on the
# far bridge (RelayView.add_link). Faint at rest; small pulses run button -> gate while the relay is ready; a quick
# bright blink along it while it fires; dim on cooldown; hidden once an end has dropped.
const RELAY_LINK_MAST := Vector3(7.3, 3.15, 0.0)   # gate local point between the receiver dishes (json: pylons x 7.3, masts 3.27)
const RELAY_LINK_W := 0.3            # m ribbon width (soft edges)
const RELAY_LINK_RISE := 0.28        # apex height x the link's length ...
const RELAY_LINK_RISE_MIN := 5.0     # ... at least (m; over every structure on the way) ...
const RELAY_LINK_RISE_MAX := 16.0    # ... at most
const RELAY_LINK_REST := 0.22        # alpha at rest (ready, or firing)
const RELAY_LINK_DIM := 0.12         # alpha on cooldown / neutral
const RELAY_LINK_PULSE := 0.75       # pulse brightness while ready
const RELAY_LINK_GAP := 7.0          # m between two pulses
const RELAY_LINK_SPEED := 9.0        # m/s the pulses travel
const RELAY_LINK_NEAR := 16.0        # m: a remote bridge whose gate is this close to the button needs no link
# AI relay sense (0.18.7 - Daniele: "the ai tends to avoid relay bridges all together and almost never
# build structure on relays"). From Standard up (AI_LEVELS "relays" >= 1) an order crosses a relay deck
# unless somebody hostile can change that deck before the whole line is over it (estimated crossing
# x AI_RELAY_SLACK + AI_RELAY_PAD s, the door's emission included); a safe detour is taken when it costs
# at most AI_RELAY_DETOUR s (or doubles the trip), otherwise the risky route is priced at AI_RELAY_RISK.
const AI_RELAY_SLACK := 1.25
const AI_RELAY_PAD := 1.0
const AI_RELAY_DETOUR := 8.0
const AI_RELAY_RISK := 14.0          # target-score penalty for a plan whose only route is at risk
const AI_EVAC_MARGIN := 6.0          # s: a warned ring platform empties when its drop is this much beyond trip + one think
const AI_RELAY_VALUE := 10.0         # target-score bonus for a relay node (control of shortcuts), + its traffic
# (0.18.10: the fixed 6-unit relay garrison AI_RELAY_HOLD is gone - Daniele, 2026-09-27: relay nodes are held and
# built on like any node; the AI garrisons them by threat like its other nodes, knowing they produce nothing.)
# AI STRUCTURES 2.1 (0.18.10): a machinegoon goes on a frontline common node that keeps taking small raids - at
# least AI_TRICKLE_RAIDS hostile lines of at most AI_TRICKLE_UNITS sim units in the last AI_TRICKLE_WINDOW s - and
# never on its home or its only vats (it needs AI_MACHINEGOON_VATS vats). Monsters: Veteran / Expert launch at the
# best target worth AI_MONSTER_VALUE sim units (garrison taken + hostile bodies kicked); the lower levels launch
# rarely (AI_MONSTER_CHANCE per think with a ready hub) at any hostile node in reach.
const AI_TRICKLE_UNITS := 100.0
const AI_TRICKLE_RAIDS := 2
const AI_TRICKLE_WINDOW := 60.0
const AI_MACHINEGOON_VATS := 4
const AI_MONSTER_VALUE := 60.0
const AI_MONSTER_CHANCE := {"Training": 0.05, "Casual": 0.08, "Standard": 0.12}
const AI_GUARD_LATE := 4.0             # s: a node is reinforced only if help lands at most this long after the threat

# LAST STAND (GAME-RULES sec10; Daniele 2026-09-25: 2:00 "seems ok" for now, not 3:00). The method
# (inward / outward / chaos, from the map's eligible list) is hidden until the start, then the
# whole order is revealed; every node gets a 10 s warning before it falls; everything on a falling
# node or its decks dies. The final node is never dropped. Wave interval per map so the collapse
# is over well before the hard end.
const LAST_STAND_TIME := 300.0       # Daniele (2026-12-04, Desk bal-ls-timing = c): Last Stand 5:00, Very Last Stand 7:00, end 8:00 (was 4:00 / 6:00 / 7:00)
const LAST_STAND_WARNING := 10.0
const LAST_STAND_WAVE_MIN := 12.0
const LAST_STAND_WAVE_MAX := 30.0
const LAST_STAND_WAVE_SPARE := 90.0  # s before the hard end the ring waves' spacing leaves free (Sim.last_stand_wave)
const LAST_STAND_FIT_SPARE := 3.0    # s of slack the adaptive ring gap keeps before the Very Last Stand (Sim._fit_gap)
# A ring falls platform by platform (Daniele, 0.18.4: "don't make all outward rings fall at the same time but one
# after the other ... following the rule we set for falling bridges"): after the ring's 10 s warning its platforms
# drop one at a time, never leaving the rest of the map cut off, the rings back to back.
# ADAPTIVE GAP (Daniele, 2026-09-27: "instead of a platform every 5 seconds, we do every 20; I think it makes it
# more fair" - "Aim for 20 s, fit the time"): the gap between drops is fixed per match at the Last Stand's start
# (Sim.last_stand_gap) - as slow as possible up to LAST_STAND_DROP_GAP_MAX, never under _MIN, sized so every wave's
# warning and drops end before the Very Last Stand (VERY_LAST_STAND_TIME). If even _MIN can't fit, _MIN it is and
# the leftovers go to the Very Last Stand.
const LAST_STAND_DROP_GAP_MAX := 20.0
const LAST_STAND_DROP_GAP_MIN := 6.0    # Daniele (2026-09-29, Decisions "ls-big-maps = gap6"): 6 s so big maps' ring collapse fits the 5:00-7:00 window (was 8)
const LAST_STAND_DROP_GAP := 5.0     # the old fixed ring gap - no longer the rule (see Sim.last_stand_gap); the
                                     # tutorial's staged Very Last Stand (tutorial.gd vls_gap "warning+gap") reads it
const MATCH_HARD_END := 480.0        # 8:00 end: the side owning the Very Last Stand's last platform wins (Sim._force_end)
# THE WAVE (Daniele, 2026-09-29: "when a node drops sockets and bridges don't fall all at the same time but starting from
# the node ... they break as if in a wave starting from the node every 1/2 sec (I let you decide) so gives a few sec more
# for troops to reach the end and not all instantly die"): a dropped platform goes at once (its garrison and stored
# troops with it); every deck on it then breaks OUTWARD from that end, one segment every LAST_STAND_WAVE_STEP s (the
# first with the platform), LAST_STAND_WAVE_SEGMENT m per segment (Sim.breaking / _step_breaks). Bodies fall only
# when THEIR segment breaks. 2 m every 0.5 s = 4 m/s, slower than a line (BRAWL_SPEED 4.84 m/s since the speed-15 trial; 5.7 before): a line walking away
# from the node always outruns the break and is safe once past the far pier; one walking toward the node meets the
# break and pours off it segment by segment. A deck whose both ends dropped breaks from both ends.
const LAST_STAND_WAVE_STEP := 0.5
const LAST_STAND_WAVE_SEGMENT := 2.0   # half a kit module (S); the view drops a module once the break passes its middle
# 7:00 DRAW (Daniele, 2026-09-27: "I d say DRAW and we say something funny ... for no one to have it means they
# didn t even tried ... we can kinda call them out"): a still-neutral last platform is a draw with one of these
# call-out lines (picked by the match seed; Sim.draw_line, the {"type": "draw", "line"} event).
const DRAW_LINES := [
	"DRAW - nobody even tried for the last platform.",
	"DRAW - the last vat sat there. Alone. Waiting.",
	"DRAW - bold strategy: let the neutrals win.",
	"DRAW - the neutrals held the last platform. Against everyone.",
	"DRAW - seven minutes, and the last vat never met a single one of you.",
]

# VERY LAST STAND (Daniele, 0.18.9: "Very Last Stand: at 6 every 10 sec a node with 2 or 1
# connection falls randomly until only 1 node is left"; a stalemate breaker for whatever the ring
# Last Stand left standing, which used to stall matches to the 7:00 hard end (26% of Standard AI
# matches). Follow-up: "whatever the number of nodes left, they drop one by one in the same time
# span until one is left at 7; the time between falls is due to the number of nodes" - so the
# interval is derived at 6:00 from how many platforms survive (Sim.very_last_stand_gap), not a fixed
# number: it spreads the drops evenly so the last one lands exactly at MATCH_HARD_END. Tweak only
# this start time for a shorter/longer window (Daniele: "only tweak if we want them to be 1 min or
# 1.5 min").
const VERY_LAST_STAND_TIME := 420.0   # runs on every map, LAST STAND ON or OFF (Daniele, 2026-09-27: "Very Last Stand anyway")

# economy - Alpha 11 logic x SCALE (Daniele, Alpha 12: "start from the logic of Alpha 11... upgrades
# are free" - they are not any more). Alpha 11: caps 30/40/80/160, upgrades 10/20/30 units paid from
# the vat, cannon tiers 15/25/35, forge 20 (single tier here), 5 s builds (10 s here: PARAMETERS).
# The economy numbers are static vars (0.18.7) so a balance preset or the balance probe can change
# them (apply_balance below); these values are the default game and nothing changes them by default.
const SCALE := 5.0
# 0.18.10 (Daniele, 2026-09-27: "30 40 80 160 is good but i d change them slightly: 30/60/120/200"): owned
# caps 30 / 60 / 120 / 200 shown; production unchanged.
static var CAPS := {1: 150, 2: 300, 3: 600, 4: 1000}      # shown 30 / 60 / 120 / 200
static var PROD := {1: 5.0 * BRAWL_TRIAL_15, 2: 8.0 * BRAWL_TRIAL_15, 3: 12.0 * BRAWL_TRIAL_15, 4: 17.5 * BRAWL_TRIAL_15}
    # Alpha 11 1.0/1.6/2.4/3.5 units/s x5 = 5/8/12/17.5; Daniele 2026-11-01: 15 % slower, staging trial -> 4.25/6.8/10.2/14.875
    # (shown 0.85/1.36/2.04/2.98 units/s). Neutral regen below reads PROD, so villages regrow at the new vat rate too.
# NEUTRAL REGEN (Daniele, 0.18.9: "make neutral villages regenerate at the speed of their vat"): a chipped
# neutral vat node grows back at its tier's PROD (no faction bonus), up to its starting garrison NEUTRAL_UNITS.
# NEUTRAL REGEN OFF (Daniele 2026-11-11: "neutral nodes stop regenerating troops, and locals don't march to them until a
# player captured it"): a neutral garrison (vat or GooGat ammo) beaten down stays down until someone captures the node;
# WorldLocals sends no Local to a neutral node (its line and its match-start march wait for the capture).
const NEUTRAL_REGEN := false
# CATCH-UP (Daniele, 2026-10-27: "include both in 0.23.15: the +15 % catch-up for the trailing side"; balance study: the node
# leader at 2:00 won 77 %): while a side (a seat) holds fewer than CATCHUP_NODE_RATIO of the leading
# side's nodes, its vats produce x CATCHUP_PRODUCTION (vats only: not forges, not neutral regen). Strictly under half: exactly
# half gets nothing. Re-checked every step (Sim._catchup); lessons and campaign missions keep it off (Sim.catchup_on).
const CATCHUP_PRODUCTION := 1.15
const CATCHUP_NODE_RATIO := 0.5
# HOMES (Daniele, 2026-09-27: "T1 like the packs", "they start at 1" - Alpha 11's start): T1 with 1 unit shown.
static var HOME_TIER := 1
static var HOME_UNITS := 5
# OWNED VATS STOP AT T3 (Daniele, 2026-09-27: "Map-placed only"): no T3 -> T4 upgrade; a T4 exists only where a
# map places it (special nodes), and conquest never downgrades it ("Keeps T4").
const VAT_MAX_UPGRADE := 3
static var VAT_COST := {1: 50, 2: 100, 3: 150}            # tier t -> t+1 (3 -> 4 is never offered)
static var BUILD_SECONDS := 10.0          # every build / upgrade / swap takes this long (GAME-RULES sec6)
# VAT COLUMN (Daniele, 2026-11-07, approved rule change): while a vat upgrade runs, the whole column is a blueprint
# hologram filling bottom to top and the vat is PAUSED - it makes nothing until the fill reaches the top (BUILD_SECONDS),
# then it produces at the new tier. Its garrison still defends and can still be sent (only production stops).
# Entrances per tier (T1 front, T2 + back, T3 + both sides) are VISUAL ONLY. false = the old rule (produce while upgrading).
# OOZE 3.0 (Daniele 2026-11-27, Desk: "vats produce while upgrading, upgrade anim on the structure only"): false = the vat
# keeps producing during its upgrade. true = the 0.25 rule above (old tests).
static var VAT_UPGRADE_PAUSES := false
static var SWAP_COOLDOWN := 10.0          # after a structure swap completes, before the next swap
# STRUCTURES 2.1 (Daniele, 2026-09-27; OPEN-QUESTIONS "Structures 2.1 numbers"). What a node can hold:
#   common (normal vat node): a vat T1-T3 OR a Machinegoon T1-T3 in its place (swapping = a BUILD_SECONDS build,
#       then SWAP_COOLDOWN; the tier carries over);
#   relay: one of Laser tower / Forge / Monster hub (single tier, swappable like the old attachments);
#   special (strategic nodes, T4 neutrals): only its vat (no machinegoon, no relay structure).
# OOZE 3.0 NODE CATEGORIES (Daniele 2026-11-27, Desk; Sim.node_category): NORMAL ("common": a vat OR a Googatling, T1-T3, never
# T4); SPECIAL (a T4 vat: always T4, only its vat, indestructible - no power lowers or removes it - and irreplaceable); RELAY (a
# laser OR a juicer - "juicer" is the forge's new name; the id stays "forge" in data and protocol); RELAY SPECIAL (the launcher
# relay: a category slot only, no launcher in 0.30.0). 0.25 relays also took a monster hub (players built none since 11-13).
static var NODE_BUILDS := {"common": ["vat", "machinegoon"], "relay": ["laser", "forge"], "special": ["vat"]}   # (0.25 relay: + "monster_hub")
const NODE_CATEGORIES := ["normal", "special", "relay", "relay_special"]
# THE SHOOTING STRUCTURE'S SHOWN NAME, the one place (Daniele picks it; the internal id stays "machinegoon"): lessons, build button,
# node card, cosmetics, campaign goal, refusals, skill texts. A new name = these four lines ("a" stands before it in some texts).
const GAT_NAME := "Gooket Launcher"
const GAT_CAPS := "GOOKET LAUNCHER"
const GAT_TILE := "GOOKET"            # the cosmetics' small tile
const GAT_SHORT := "GOOKET"           # the build triangle
const JUICER := "Juicer"              # the forge's shown name in 3.0 (Sim.STRUCTURE_NAMES, refusals, build lines)
# MACHINEGOON: a continuous goo stream at the nearest enemy line whose head is within MACHINEGOON_RANGE of the node
# centre, 2 / 3.5 / 5 kills/s shown; body kills bypass combat math like the laser; the node produces nothing
# while it holds one (it keeps and can be reinforced its garrison). Build 15, upgrades 20 / 30 shown.
static var MACHINEGOON_COST := {1: 75, 2: 100, 3: 150}     # build (T1), then upgrade to T2, T3
static var VAT_RESTORE_COST := 75         # machinegoon -> vat, 15 shown (Daniele, 2026-09-27: "cost price of a tier 1 vat ... maybe 15")
# 2026-12-28 (Daniele: "goket seems weak, i d push all number up a bit"): +25 / 19 / 25 %, so a salvo (GAT_LOAD 3 s of it) kills 6 / 10 / 15 shown
# on one long line. It was 8 / 14 / 20 (salvos of 4.8 / 8.4 / 12). Only the Gooket reads it (the laser has LASER_KILL).
static var MACHINEGOON_RATE := {1: 10.0, 2: 50.0 / 3.0, 3: 25.0, 4: 100.0 / 3.0} # kills/s, sim units (shown 2 / 3.3 / 5; T4 6.7 = 20 a salvo, a turned T4 vat only)
static var MACHINEGOON_RANGE := 10.0
# GOOGAT / GOOGATLING (Daniele, 2026-11-06: "machinegoon should be called googatling should produce units till its cap at 0.5
# speed per tier and shoots goo until it finish it and then each time its produced"; Desk dec-googatling answered 2026-11-06:
# "0.5x = half the vat rate of the same tier", "ammo cap = the node's own cap", short name "GooGat", and "it produces but half
# speed of a vat same tier ... a column of enemies attack eventually the googat will run out of ammunition if there are no new
# units entering it ... if it has lots of units inside it can shoot"). Internal id stays "machinegoon". THE AMMO IS THE
# GARRISON: the node grows its own units at GOOGATLING_PROD x the same-tier vat's rate (x the faction's production and the
# usual production skills; an Echo jam stops it) up to the node's cap (CAPS[tier]); with an enemy line in MACHINEGOON_RANGE it
# fires its garrison at MACHINEGOON_RATE[tier] (one unit per kill) until it is empty, then each unit as soon as it is made.
# Units walking in (own lines, reinforcements) are more ammo. Fire 8 / 14 / 20 > regrow 1.06 / 1.7 / 2.55 sim units/s (x0.25, below).
# A neutral map-placed one fires its neutral garrison; it regrows nothing while neutral (NEUTRAL_REGEN off, Daniele 2026-11-11).
# Daniele 2026-11-09 (Desk googat-unlimited = c, "slower regrow"; his 2026-11-06 words: "a column of enemies attack eventually the
# googat will run out of ammunition"): 0.5 -> 0.25 - a GooGat regrows at a QUARTER of the same-tier vat's rate (T1 1.06 / T2 1.7 /
# T3 2.55 sim u/s = 0.21 / 0.34 / 0.51 shown/s) against fire 8 / 14 / 20; from empty, a neutral T2 refills its 30 shown in ~88 s (was ~44 s)
# and an owned T2 its 60 shown in ~176 s (was ~88 s; tests/gat_regrow_probe.gd).
# play-fixes 2026-11-14 (Daniele, playing 0.24.3.2: "the googatling doesn't generate troops while we said it should at a rate of 0.5
# equivalent vat tier"): back to 0.5 - the 2026-11-09 0.25 made an owned T1 GooGat gain 0.21 shown/s (a unit every ~5 s), which
# read as "no troops". Owned: T1 0.42 / T2 0.68 / T3 1.02 shown/s up to the cap; fire 1.6 / 2.8 / 4 shown/s stays above it.
static var GOOGATLING_PROD := 0.5
# LASER TOWER (replaces the three cannon tiers; Daniele: "give or take half way between current t2 and t3"):
# a LASER_BURST s burst killing at most LASER_KILL bodies split across the lines in range (the cannon's code
# path), then LASER_RECHARGE s. ~4.2 kills/s shown over a full cycle (19.2 per 4.6 s), below the door's 9.6/s.
static var LASER_COST := 200              # 40 shown
static var LASER_KILL := 96.0             # 19 shown per burst (-40 %, Daniele 2026-09-28: "laser tower is waaaay too powerful"; was 160)
static var LASER_BURST := 2.0
static var LASER_RECHARGE := 2.6          # Daniele 2026-12-25: +30 % ("too strong right now"); was 2.0
static var LASER_RANGE := 12.0            # metres from the node's centre: covers its piers + first module
# FORGE: +50 % attack to everything its owner deals AND the defence half (Daniele, 2026-09-27: "Attack +
# defence", "All garrisons -20 %"): while the owner holds a completed forge every one of its garrisons takes
# 20 % less damage (incoming / FORGE_DEFENCE). Forges do not stack.
static var FORGE_COST := 200              # 40 shown (Daniele 2026-10-27, Ooze Desk: "Forge cost 20 -> 40"; was 100)
const FORGE_DEFENCE := 1.25
# VAT ARMOUR (Daniele, 2026-11-03): an owned vat's garrison takes ARMOUR_TIER[tier] times less damage (multiplied with
# Fortify / Aegis and the forge, Sim.garrison_div). Capture (and an upgrade, a swap back to a vat) starts it at 1.0 and it
# regains ARMOUR_REGAIN_PER_S up to the tier's value: T2 in 10 s, T3 20 s, T4 30 s. A captured T4 stays T4, armour 1.0.
# 0.35.0 (Daniele, 2026-12-26): "lower it as right now T4 fully stacked is foundamentally impossible to take" (was 1.0 / 1.2 / 1.4 / 1.6),
# and the Gooket Launcher has it too: "10/20/30 at t1/2/3 so it offset the super low production with a bit more defense". Relay nodes,
# the laser, the juicer and neutral nodes: 1.0. Dimensionless, so the x5 shown scale does not apply. (static: the AI study sets them)
static var ARMOUR_TIER := {1: 1.0, 2: 1.1, 3: 1.2, 4: 1.3}
static var ARMOUR_GAT := {1: 1.1, 2: 1.2, 3: 1.3, 4: 1.4}
const ARMOUR_REGAIN_PER_S := 0.01
const FORGE_BONUS_DEFAULT := 0.5
static var forge_bonus: float = FORGE_BONUS_DEFAULT  # live-tunable (Alpha 11: +50 on the 100 attack scale)
# MONSTER HUB (one per player): a monster costs MONSTER_COST units of the hub's garrison, then MONSTER_COOLDOWN s
# (charging from the hub's completion); it walks the fastest route to a node up to MONSTER_REACH bridges away at
# MONSTER_SPEED of the BRAWL unit speed, kicks every unit on its decks off the bridge (friend or foe), passes
# through the nodes on the way (their garrisons untouched; lines crossing those platforms are kicked too) and takes the end node empty (a friendly end node loses a tier instead). Nothing
# can shoot it; only a fall kills it. MONSTER_TAKE_MAX (Daniele 2026-10-27, Ooze Desk: "a monster kills up to 40 defenders"): at
# the end node it kicks off at most this many defenders (its garrison); a node holding
# more keeps its owner and the rest of its troops. The decks on the way are not capped.
const MONSTER_TAKE_MAX := 200.0           # 40 shown
static var MONSTER_HUB_COST := 150        # 30 shown
static var MONSTER_COST := 100            # 20 shown
static var MONSTER_COOLDOWN := 40.0          # Daniele, 2026-09-27: "change charge to 40 seconds" (was 90)
static var MONSTER_SPEED := 0.6           # x BRAWL_SPEED (~2.9 m/s since the speed-15 trial; ~3.4 before)
static var MONSTER_REACH := 1             # bridges (plaza links don't count); Daniele 2026-09-28: "attack radius limited to 1 node" (was 3)
const MONSTER_R := 1.4                    # metres: the monster's reach along the deck (half a deck width)
const MONSTER_PLATFORM_R := 2.0           # metres: on a platform it crosses, bodies of lines in transit this close to its path are kicked
const MONSTER_FALL_TIME := 1.2            # seconds a falling monster tumbles before it is gone
const MONSTER_GONE := 0.5                 # seconds a "done" monster stays listed for the views, then goes
# LEGACY ALIASES (read-only, for scripts not yet on Structures 2.1 - tests/balance_probe.gd and old HUD
# lines): the one-tier laser seen through the old cannon names. Nothing in the rules reads them.
static var CANNON_COST := {1: 200, 2: 0, 3: 0}
static var CANNON_STATS := {1: {"recharge": 2.0, "kill": 160.0}, 2: {"recharge": 2.0, "kill": 160.0},
		3: {"recharge": 2.0, "kill": 160.0}}
static var CANNON_BURST := 2.0
static var CANNON_RANGE := 12.0
# NEUTRAL GARRISONS = half their tier's cap (Daniele, 2026-09-27: "neutral start at half their tier cap and
# refill up to that"): 15 / 30 / 60 / 100 shown, derived from CAPS (apply_balance re-derives them unless a
# preset names its own NEUTRAL_UNITS).
static var NEUTRAL_UNITS := neutral_from_caps(CAPS)
# OOZE 3.0 SPECIAL T4 HOTSPOT (Daniele 2026-11-27: "T4 are special nodes we want player to fight for as they start with huge neutral
# garrrison but once conquered offere the most production in the game, so they are perfect hotspot"; never a home node). He gave
# no numbers: these are PLACEHOLDERS FOR DANIELE TO TUNE, set to today's T4 vat values (the most conservative reading). Sim reads
# them for every SPECIAL node (Sim.is_special): its neutral start garrison, its cap and its production (above every T1-T3 vat).
static var SPECIAL_GARRISON: int = NEUTRAL_UNITS[4]   # 500 = 100 shown (a neutral T1 starts with 75 = 15 shown, T3 300 = 60)
static var SPECIAL_CAP: int = CAPS[4]                 # 1000 = 200 shown
static var SPECIAL_PROD: float = PROD[4]              # 14.875 units/s = 2.98 shown/s, the game's highest (a T3 vat 10.2 = 2.04)


static func neutral_from_caps(caps: Dictionary) -> Dictionary:
	var out := {}
	for t in caps:
		out[t] = int(caps[t] / 2)
	return out


# frontline combat - PROVISIONAL: each side loses BASE + K * enemy units per second
static var FIGHT_RATE_BASE := 12.0
static var FIGHT_RATE_K := 0.08

const SEATS := {
	"A": Color("#2ee6ff"), "B": Color("#7dff5a"), "C": Color("#b48cff"),
	"D": Color("#ff5a5a"), "E": Color("#ffd23f"), "F": Color("#ff8fc8"),
}
const NEUTRAL := Color("#a9b8c8")
# relay state colours - the roster legend (BUILDING-PIECES.md B): the deck a state controls carries
# its colour on its edge lights, the relay tower's symbol glows in the current state's colour
# Relay states up to six a relay (Daniele 2026-09-28: states 4-6 fell back to white). The new ones (and s3, which read as s2
# for colour-blind players: dE 1.8) were picked so every state stays apart from the others of its relay kind under normal
# vision, protanopia, deuteranopia and tritanopia (Machado 2009 + CIEDE2000: >= 8.7 against its kind, 🧩 UI's
# states_search.py) and as far as a light can from the 20 seat colours (both palettes, COLOUR-BLIND's too: >= 5).
const STATE_COLORS := {
	"r1": Color("#ffd23f"), "r2": Color("#ff8c2a"), "r3": Color("#ff4f9a"), "retract": Color("#ff5a5a"),
	"r4": Color("#b88ae6"), "r5": Color("#ebff99"), "r6": Color("#bfffd9"),
	"s1": Color("#ffffff"), "s2": Color("#8fb3ff"), "s3": Color("#ffab73"),
	"s4": Color("#bfffd2"), "s5": Color("#ffbfd2"), "s6": Color("#e0ff99"),
	"m1": Color("#ff9ecf"), "m2": Color("#9be7c4"),
	"m3": Color("#cae68a"), "m4": Color("#ffbfff"), "m5": Color("#ae8ae6"), "m6": Color("#ff824d"),
	"warn": Color("#ff5a5a"), "build": Color("#ffd23f"),
	# RELAYS 3.0 PROTOTYPES: ferry docked at A / B, conveyor flowing A->B / B->A, lift level 0 / 1, tilt's next exit,
	# the launcher's pad (its armed look is the warning / moving phase)
	"fA": Color("#4fd8ff"), "fB": Color("#ffb238"), "cAB": Color("#7dff6a"), "cBA": Color("#ff6ad5"),
	"l0": Color("#8fb3ff"), "l1": Color("#ffe066"), "t0": Color("#ff8c2a"), "t1": Color("#5cffb0"),
	"t2": Color("#b88ae6"), "t3": Color("#ff4f9a"), "pad": Color("#ffd23f"),
}
const RELAY_GLYPH := {"rotation": "↻", "retract": "⇤", "switch": "⇄", "remote": "⌁",
		"ferry": "⇋", "conveyor": "⇉", "launcher": "➶", "lift": "⇅", "tilt": "⇲",
		"laser_relay": "⊛"}   # LASER RELAY (2026-11-09): the laser burst   # (⛴ / ⟋ are not in DejaVu Sans Mono; ◮ read as a hazard sign)
const RELAY_GLYPH_EMISSION_MAX := 3.2   # 0.22.4 playtest (Daniele's cousins): the ready-breathing relay glyph
# (Fx._relay_beacon / RelayView's "Glyph") saturated to white in close-ups at its uncapped peak (~5.8); capped
# here so it keeps its state colour (Rules.state_color) instead of blowing out.
# texture hue of each Alpha 11 creature map, and the race accent colour
const FACTIONS := {
	"vex": [0.518, Color("#19e5ff")], "null": [0.894, Color("#ff19ab")],
	"bloom": [0.236, Color("#6fff2a")], "ember": [0.085, Color("#ff3b1f")],
	"solar": [0.12, Color("#ffbe19")],
}
# FACTION LOOK (Daniele, 2026-11-02: "add a per faction size factor ... bloom could be smaller and in more lines ...
# to add variety to how the race appears"). Looks only, no rule: "size" multiplies a body's width (UnitView.UNIT_SIZE,
# the flung bodies, Scenery.RESIDENT_SIZE), "across" is the lanes of a column (Alpha 11: 3); the lane spacing scales with
# size, so a smaller race in more lanes keeps about the same column width. The models are fitted by width, so a tall model
# stays tall (the v3 Solar egg). Daniele picks the values (2026-11-02: Bloom 0.75 x 4 lanes). Debug: --look=bloom:0.75:4
static var FACTION_LOOK := {
	"vex": {"size": 0.95, "across": 3}, "null": {"size": 0.84, "across": 3}, "bloom": {"size": 0.82, "across": 4},
	"ember": {"size": 1.17, "across": 3}, "solar": {"size": 1.02, "across": 3},
}
# OOZE MODELS 2026-11-17 (Daniele: "make ooze size as per the direction mockup"): sizes set so the in-game heights keep the
# locked lineup's ratios (FINAL-LINEUP-LOCKED-2026-11-16, measured px: VEX 358, EMBER 310, AEGIS 397, BLOOM 298, NULL 265),
# VEX anchored at its 0.95. size = width factor, so size = VEX height x ratio / (1.3 x model h/w).


static func look_size(faction: String) -> float:
	return float(FACTION_LOOK.get(faction, {}).get("size", 1.0))


static func look_across(faction: String) -> int:
	return maxi(1, int(FACTION_LOOK.get(faction, {}).get("across", 3)))


# FACTION STAT PROFILES - Alpha 11's provisional tuning (faction_balance.gd), the GAME-RULES sec3
# leans: one readable strength, one readable weakness each. speed = travel speed, health = damage
# a horde takes (divides it), attack = damage dealt, production = vat output, garrison = damage a
# garrison takes (divides it). Baseline 1.0 everywhere.
static var FACTION_STATS := {
	"vex": {"speed": 1.10, "garrison": 0.93},   # speed 1.15 -> 1.10 (0.31.17 balance pass: VEX led every study at 56-62 %); garrison 0.90 -> 0.95 (bal-02321-c2) -> 0.93 with vat armour (Daniele 2026-11-03; 6-shard study VEX 56.5 -> 51.3 %)
	"null": {"production": 1.03},
	"bloom": {"speed": 0.95, "production": 1.00},   # speed 0.90 -> 0.95 (0.31.17 balance pass); production 1.06 -> 1.00 (0.23.21 balance, Daniele 2026-11-01 Hub Desk bal-abilities (a): set R1)
	"ember": {"attack": 1.07, "production": 0.90},   # attack 1.10 -> 1.07 (0.31.17: pays for the stronger Burnout); 1.02 -> 1.10 (0.23.21, set R1; reverses Daniele's 0.23.15 EMBER attack, accepted via (a))
	"solar": {"health": 1.10, "garrison": 1.05, "speed": 0.90, "production": 0.94},   # production 0.915 -> 0.94 (0.31.17 balance pass: AEGIS was last at Expert); 0.93 -> 0.915 (bal-02321-c2 proposal: SOLAR 58 -> 50 %)
}

# BALANCE PRESETS (0.18.7 balance study - Daniele: "another thing we should revisit is balancing ... vat
# power up cost, production speed etc we need to balance better"). A preset is a PROPOSAL: OFF by default
# (BALANCE_PRESET ""), switched on only from the Debug panel or by tests/balance_probe.gd, and it travels
# with an online room's rules. Values are internal units (shown x SCALE). Only BALANCE_KEYS can change.
const BALANCE_KEYS := ["CAPS", "PROD", "HOME_TIER", "HOME_UNITS", "NEUTRAL_UNITS", "VAT_COST", "BUILD_SECONDS",
		"SWAP_COOLDOWN", "MACHINEGOON_COST", "MACHINEGOON_RATE", "MACHINEGOON_RANGE", "GOOGATLING_PROD", "LAUNCHER_COST", "LAUNCHER_LOAD", "LAUNCHER_LOAD_S", "LASER_COST", "LASER_KILL",
		"LASER_BURST", "LASER_RECHARGE", "LASER_RANGE", "FORGE_COST", "MONSTER_HUB_COST", "MONSTER_COST",
		"MONSTER_COOLDOWN", "MONSTER_SPEED", "MONSTER_REACH", "VAT_RESTORE_COST", "FIGHT_RATE_BASE", "FIGHT_RATE_K", "FACTION_STATS",
		"forge_bonus"]
const BALANCE_PRESETS := {
	# The 0.18.7 balance study (tests/balance_probe.gd, BRAWL) proposed b187: neutrals 12/16/32/64 shown, Ember
	# attack 1.07, Bloom production 1.05, Vex garrison 0.95. Daniele (0.18.9) took the neutrals, set Ember and
	# Bloom to 1.10 and kept Vex. "legacy" restores the pre-0.18.9 numbers for comparison (Debug: Balance
	# DEFAULT / LEGACY): caps 30/40/80/160, T2 homes with 16, neutrals 6/12/24/40 and the 1.15 faction leans.
	"legacy": {
		"CAPS": {1: 150, 2: 200, 3: 400, 4: 800},
		"HOME_TIER": 2,
		"HOME_UNITS": 80,
		"NEUTRAL_UNITS": {1: 30, 2: 60, 3: 120, 4: 200},
		"FACTION_STATS": {"ember": {"attack": 1.15}, "bloom": {"production": 1.15}},
	},
}
static var BALANCE_PRESET := ""
static var _balance_base := {}                 # the default numbers, captured before the first change


static func apply_balance(preset: String, overrides: Dictionary = {}) -> void:
	## Back to the default numbers, then the named preset ("" = none), then `overrides` on top (the
	## balance probe's A/B cells). Dictionaries merge key by key (JSON "1" keys become tier ints), so
	## {"VAT_COST": {"1": 75}} changes only T1's upgrade. NEUTRAL_UNITS follows CAPS (half of each tier's
	## cap) unless the preset or the overrides name it.
	if _balance_base.is_empty():
		for k in BALANCE_KEYS:
			_balance_base[k] = _balance_get(k).duplicate(true) if _balance_get(k) is Dictionary else _balance_get(k)
		_balance_base["forge_bonus"] = FORGE_BONUS_DEFAULT   # not whatever the Debug slider holds now
	for k in BALANCE_KEYS:
		_balance_set(k, _balance_base[k].duplicate(true) if _balance_base[k] is Dictionary else _balance_base[k])
	BALANCE_PRESET = preset if BALANCE_PRESETS.has(preset) else ""
	var own_neutrals := false
	for layer in [BALANCE_PRESETS.get(BALANCE_PRESET, {}), overrides]:
		for k in layer:
			if k in BALANCE_KEYS:
				_balance_set(k, _balance_merge(_balance_get(k), layer[k]))
				own_neutrals = own_neutrals or k == "NEUTRAL_UNITS"
			else:
				push_warning("Rules.apply_balance: %s is not a balance key" % k)
	if not own_neutrals:
		NEUTRAL_UNITS = neutral_from_caps(CAPS)


static func _balance_merge(base, over):
	if base is Dictionary and over is Dictionary:
		var out: Dictionary = base.duplicate(true)
		for k in over:
			var key = int(k) if k is String and k.is_valid_int() and base.has(int(k)) else k
			out[key] = _balance_merge(base.get(key), over[k]) if base.has(key) else over[k]
		return out
	if base is int and (over is float or over is int):
		return int(round(over))
	if base is float and (over is float or over is int):
		return float(over)
	return over


static func _balance_get(k: String):
	match k:
		"CAPS": return CAPS
		"PROD": return PROD
		"HOME_TIER": return HOME_TIER
		"HOME_UNITS": return HOME_UNITS
		"NEUTRAL_UNITS": return NEUTRAL_UNITS
		"VAT_COST": return VAT_COST
		"BUILD_SECONDS": return BUILD_SECONDS
		"SWAP_COOLDOWN": return SWAP_COOLDOWN
		"MACHINEGOON_COST": return MACHINEGOON_COST
		"MACHINEGOON_RATE": return MACHINEGOON_RATE
		"MACHINEGOON_RANGE": return MACHINEGOON_RANGE
		"GOOGATLING_PROD": return GOOGATLING_PROD
		"LAUNCHER_COST": return LAUNCHER_COST
		"LAUNCHER_LOAD": return LAUNCHER_LOAD
		"LAUNCHER_LOAD_S": return LAUNCHER_LOAD_S
		"LASER_COST": return LASER_COST
		"LASER_KILL": return LASER_KILL
		"LASER_BURST": return LASER_BURST
		"LASER_RECHARGE": return LASER_RECHARGE
		"LASER_RANGE": return LASER_RANGE
		"FORGE_COST": return FORGE_COST
		"MONSTER_HUB_COST": return MONSTER_HUB_COST
		"MONSTER_COST": return MONSTER_COST
		"MONSTER_COOLDOWN": return MONSTER_COOLDOWN
		"MONSTER_SPEED": return MONSTER_SPEED
		"MONSTER_REACH": return MONSTER_REACH
		"VAT_RESTORE_COST": return VAT_RESTORE_COST
		"FIGHT_RATE_BASE": return FIGHT_RATE_BASE
		"FIGHT_RATE_K": return FIGHT_RATE_K
		"FACTION_STATS": return FACTION_STATS
		"forge_bonus": return forge_bonus
	return null


static func _balance_set(k: String, v) -> void:
	match k:
		"CAPS": CAPS = v
		"PROD": PROD = v
		"HOME_TIER": HOME_TIER = v
		"HOME_UNITS": HOME_UNITS = v
		"NEUTRAL_UNITS": NEUTRAL_UNITS = v
		"VAT_COST": VAT_COST = v
		"BUILD_SECONDS": BUILD_SECONDS = v
		"SWAP_COOLDOWN": SWAP_COOLDOWN = v
		"MACHINEGOON_COST": MACHINEGOON_COST = v
		"MACHINEGOON_RATE": MACHINEGOON_RATE = v
		"MACHINEGOON_RANGE": MACHINEGOON_RANGE = v
		"GOOGATLING_PROD": GOOGATLING_PROD = v
		"LAUNCHER_COST": LAUNCHER_COST = v
		"LAUNCHER_LOAD": LAUNCHER_LOAD = v
		"LAUNCHER_LOAD_S": LAUNCHER_LOAD_S = v
		"LASER_COST": LASER_COST = v
		"LASER_KILL": LASER_KILL = v
		"LASER_BURST": LASER_BURST = v
		"LASER_RECHARGE": LASER_RECHARGE = v
		"LASER_RANGE": LASER_RANGE = v
		"FORGE_COST": FORGE_COST = v
		"MONSTER_HUB_COST": MONSTER_HUB_COST = v
		"MONSTER_COST": MONSTER_COST = v
		"MONSTER_COOLDOWN": MONSTER_COOLDOWN = v
		"MONSTER_SPEED": MONSTER_SPEED = v
		"MONSTER_REACH": MONSTER_REACH = v
		"VAT_RESTORE_COST": VAT_RESTORE_COST = v
		"FIGHT_RATE_BASE": FIGHT_RATE_BASE = v
		"FIGHT_RATE_K": FIGHT_RATE_K = v
		"FACTION_STATS": FACTION_STATS = v
		"forge_bonus": forge_bonus = v
const FACTION_NAMES := {"vex": ["VEX", "R&D"], "null": ["NULL", "FINANCE"], "bloom": ["BLOOM", "PEOPLE & CULTURE"],
		"ember": ["EMBER", "OPERATIONS"], "solar": ["AEGIS", "COMPLIANCE"]}   # departments: WORLD-LORE-2026-11 §5
const FACTION_TAGLINES := {"vex": "ADAPT. CONNECT. REDIRECT.", "null": "SAME SIGNAL. DIFFERENT TRUTH.",
		"bloom": "A WILDER TOMORROW.", "ember": "PRESSURE BREEDS PROGRESS.", "solar": "HOLD THE LIGHT."}
# ARMIES trait (Daniele 2026-10-27, Ooze Desk: "faction trait text rewritten to describe the real stat leans (no new
# passives)"): the name here, the line written from FACTION_STATS by faction_trait(), so it follows every balance pass.
const FACTION_TRAIT_NAMES := {"vex": "Swift lines", "null": "Steady vats", "bloom": "Rich vats", "ember": "Hard hitters",
		"solar": "Long reach"}   # (AEGIS: AEGIS_GAT_REACH; was "Tough shells", Daniele 2026-12-29)


static func faction_trait(faction: String) -> Array:
	## [name, line] for the ARMIES / HOME card: the faction's FACTION_STATS leans in words, strengths first
	## ("Lines travel 15 % faster; garrisons take 11 % more damage."). health / garrison divide damage taken.
	var good := []
	var bad := []
	for key in ["speed", "attack", "health", "garrison", "production"]:
		var v := stat(faction, key)
		if absf(v - 1.0) < 0.001:
			continue
		var up := v > 1.0
		var pct := int(round(absf(v - 1.0) * 100.0))
		if key in ["health", "garrison"]:
			pct = int(round(absf(1.0 - 1.0 / v) * 100.0))
		var words := ""
		match key:
			"speed": words = "lines travel %d %% %s" % [pct, "faster" if up else "slower"]
			"attack": words = "lines deal %d %% %s damage" % [pct, "more" if up else "less"]
			"health": words = "lines take %d %% %s damage" % [pct, "less" if up else "more"]
			"garrison": words = "garrisons take %d %% %s damage" % [pct, "less" if up else "more"]
			"production": words = "vats produce %d %% %s" % [pct, "more" if up else "less"]
		(good if up else bad).append(words)
	var parts := []
	for g in [good, bad]:
		if not g.is_empty():
			parts.append(", ".join(g))
	if faction == "solar":                             # its passive first, whatever the reach is now
		var far := AEGIS_GAT_REACH.values().map(func(v): return roundi((float(v) - 1.0) * 100.0))
		parts.push_front("%ss reach %d-%d %% further" % [GAT_NAME, far.min(), far.max()])
	var line := "; ".join(parts)
	line = (line.substr(0, 1).to_upper() + line.substr(1) + ".") if line != "" else "No stat leans."
	return [FACTION_TRAIT_NAMES.get(faction, ""), line]
# the approved ultimates (SKILLS-2.0-DRAFT sec5 / sec5.2, Daniele 2026-09-26); [name, one short line]
const FACTION_ULTIMATE := {"vex": ["Blitz", "every line 2x speed, fire any 3 relays"],
		"null": ["Echoes", "moving lines spawn jamming decoys"],
		"bloom": ["Bonanza", "every vat 2x for 12 s"],
		"ember": ["Burnout", "sacrifice part of a line to gut a garrison"],
		"solar": ["Halo", "vats around a node become " + GAT_NAME + "s for 15 s"]}

# ------------------------------------------------------------------ SKILLS 2.0 (0.18.7)
# Daniele (0.18.7): "time to add armies presets and skills (its own new menu item where you select
# what skill each of your factions will use, follow the skill file from faction ultimates and ability
# pool)". Source: Docs/Game Design/Ooze Syndicate 2.0/01 Rules/SKILLS-2.0-DRAFT.md (draft 2, approved):
# 5 shared active skills + 5 shared map skills + one ultimate per faction. A loadout = the faction
# (fixes the ultimate) + 1 active + 1 map skill; everything unlocked for now.
# UNITS: the draft's numbers are SHOWN (Alpha 11 scale). Keys ending in "_shown" hold shown units; the
# Sim multiplies them by SCALE (sim units = shown x 5, as Rules.shown divides by 5). Seconds, speed and
# damage multipliers are scale-free. Every value is provisional (draft sec5.2: measure, then retune).
# "target" kinds (what the dock asks the player to tap):
#   own_line    one of your lines (horde id)            own_vat   one of your vat nodes (node id)
#   own_node    one of your nodes (node id)             deck      any deck, relay decks too (edge index)
#   fixed_deck  a deck no relay moves (edge index)      relay     any relay node (node id)
#   enemy_relay an enemy or neutral relay (node id)     vat_to_node [source node id, destination node id]
#   none        no target (cast at once)
# POWERS (0.22.2, NEW-POWERS-2026-09-28.md):
#   own_platform  a platform of yours, home too (node id) enemy_structure  an enemy node with a structure (node id)
#   point       the node at the centre of the circle    node_pair  [entrance node id, exit node id]
#   enemy_node  a rival's node (node id; Emergency Evac, offensive since 2026-10-07)
# 0.23.14 balance pass (proposal, 2026-10-27; tests/balance_study.gd, Expert 1v1 1400 + power swap 4760). Was: ember attack 1.10; bloom production 1.10; null {} (no stats); solar production 0.90;
# core_meltdown kills_per 4 cap 90; sinkhole cd 50; sever cd 45 down 10; quake cd 60; evac cd 40 share 0.5; ghost_line cd 32; surge cd 28; portal cd 70; backwash cd 40.
const SKILLS := {
	# ---- active pool (combat), every map
	# 0.19.2 (Daniele, 2026-09-27): +75 % speed (was +50 %) and its units leave and enter doors twice as fast
	# ("door": the door-rate multiplier, Sim.door_mult)
	# balance pass: mult 1.75 -> 2.0 (0.31.17) -> 1.8: speed passive x Rush multiply; a VEX line under Rush peaks at 1.98x (it was 2.01x when Daniele
	# called that stack too strong, 2.20x in 0.31.17). Lift +7, VEX wins the same (2x2 study, balance-0317-report.md)
	"surge": {"name": "Rush", "slot": "active", "cd": 22.0, "target": "own_line",
			"desc": "One of your lines moves 80 % faster for 8 s, and pours out of and into doors twice as fast.",
			"mult": 1.8, "door": 2.0, "dur": 8.0},
	# 0.23.21 (set R1, Daniele 2026-11-01): mult 1.8 -> 1.5 (AI lift +22 -> +17, bal-audit)
	# 0.31.17 balance pass: cd 35 -> 40 (lift +16, second of the pool, and the cast a person times best)
	"spore_burst": {"name": "Overtime", "slot": "active", "cd": 40.0, "target": "own_vat",
			"desc": "One vat produces 1.5x for 10 s, within its cap.", "mult": 1.5, "dur": 10.0},
	"fortify": {"name": "Brace", "slot": "active", "cd": 35.0, "target": "own_node",
			"desc": "One node's garrison takes 1.65x less damage for 10 s.", "div": 1.65, "dur": 10.0},
	# PIVOT (Daniele 2026-12-28, in Brace's place: "turn vat into goket of same level instantly"; name proposed, cd = Brace's until the AI study)
	"pivot": {"name": "Pivot", "slot": "active", "cd": 35.0, "target": "own_vat",
			"desc": "One vat becomes a " + GAT_NAME + " of its level at once, for 15 s. It makes no units meanwhile.", "dur": 15.0},
	# Alpha 11 Scorch: 25 HP/s per unit caught (100 HP a unit), at most 1000 HP (10 units) per cast
	# 0.23.21 (set R1): cd 32 -> 45 (lift +20 -> +13)
	"scorch": {"name": "Torch", "slot": "active", "cd": 45.0, "target": "deck",
			"desc": "A deck burns for 5 s: enemy lines on it lose units (up to 10).", "dur": 5.0,
			"rate": 0.25, "cap_shown": 10.0},
	# the decoy's length is the send fraction of the source vat (the fraction the player has set); no units spent
	"ghost_line": {"name": "Decoy", "slot": "active", "cd": 24.0, "target": "vat_to_node",
			"desc": "A decoy line that looks real and draws Laser tower and " + GAT_NAME + " fire, but never fights.", "fraction": 0.5},
	# ---- map pool (network skills)
	# 0.23.21 (set R1): cd 60 -> 80 (lift +25 -> +16)
	"demolish": {"name": "Wreck", "slot": "map", "cd": 80.0, "target": "fixed_deck",
			"desc": "A bridge and both its connectors collapse after 1.5 s; lines pour off it; it rebuilds after 20 s.", "warn": 1.5, "down": 20.0},   # warn 1.5 s: 0.19.2 (was 3 s)
	# speed x0.6 = 40 % slower
	"mire": {"name": "Mire", "slot": "map", "cd": 32.0, "target": "deck",
			"desc": "Enemy lines on one deck are 40 % slower for 8 s.", "slow": 0.6, "dur": 8.0},
	"anchor": {"name": "Anchor", "slot": "map", "cd": 45.0, "target": "deck",
			"desc": "A deck is locked for 10 s: no relay moves it, Wreck fails, half the Laser tower and " + GAT_NAME + " kills on your lines.",
			"dur": 10.0, "cannon_mult": 0.5},
	"bypass": {"name": "Bypass", "slot": "map", "cd": 45.0, "target": "relay", "needs_relays": true,
			"desc": "A relay holds both of its states for 8 s.", "dur": 8.0},
	# target: the relay id fires it once (its normal warning); [relay id, "jam"] adds `jam` s to its cooldown
	"relay_hack": {"name": "Hijack", "slot": "map", "cd": 45.0, "target": "enemy_relay", "needs_relays": true,
			"desc": "Fire an enemy or neutral relay once, or jam it (+10 s cooldown).", "jam": 10.0},
	# ---- POWERS (0.22.2, Daniele 2026-09-28: "we need more powers like demolish as its very fun and very op";
	# spec + first numbers: 01 Rules/NEW-POWERS-2026-09-28.md, all to tune by play). "warn": the Demolish-style
	# warning before a deck goes (the spec is silent; 1.5 s like Demolish, so a deck never vanishes unannounced).
	# 0.23.21 (set R1): cd 90 -> 105 (lift +17 -> +14); Sever cd 70 -> 90 (+21 -> +12)
	# THREE MOMENTS (Daniele 2026-12-27, "Yes, build it"; 01 Rules/PROPOSAL-bridge-skills-2026-12.md): Wreck is the wall (unchanged),
	# Tremor the moat of your OWN platform, home included (was: any platform but a home, down 6, cd 105), Snip the quick trap
	# (was: warn 1.5, down 6, cd 90).
	# 2026-12-28 (Daniele: "Yes, change both"): Snip cd 45 -> 65 (lift +21.5), Tremor cd 90 -> 70 (lift +4.6); target +8 to +16
	"quake": {"name": "Tremor", "slot": "map", "cd": 70.0, "target": "own_platform",
			"desc": "Defend one of your platforms, home too: every bridge to it falls after 1.5 s with all on it, yours too. Back after 8 s.",
			"warn": 1.5, "down": 8.0},
	"sever": {"name": "Snip", "slot": "map", "cd": 65.0, "target": "deck",
			"desc": "A quick trap: any bridge, relay bridges too, drops after 0.5 s with all on it. Back after 1 s, so wait for a full bridge.",
			"warn": 0.5, "down": 1.0},
	"backwash": {"name": "Bounce", "slot": "map", "cd": 32.0, "target": "deck",
			"desc": "A wave shoves every enemy line on a deck back to the end it came from. No losses."},
	# a vat / Machinegoon drops one tier; a T1 or single-tier structure (Laser, Forge, Monster hub) is destroyed.
	# Like a capture it never touches a T4, and a home keeps at least a T1 vat (conservative readings, OPEN-QUESTIONS).
	# 0.31.17 balance pass: cd 75 -> 110 (lift +26, twice any other ability)
	"sinkhole": {"name": "Demote", "slot": "active", "cd": 110.0, "target": "enemy_structure",
			"desc": "An enemy structure sinks one tier; a T1 or single-tier one is destroyed."},
	# every seat outside the caster's side sees nothing inside the circle (radius_m around the tapped node):
	# nodes, counts, lines, structures (client-side hiding for now; online the data still travels)
	"fog": {"name": "Smog", "slot": "map", "cd": 60.0, "target": "point",
			"desc": "A dark goo cloud hides everything in a circle from your enemies for 15 s.",
			"radius_m": 24.0, "dur": 15.0},   # 24 m (~1.5 nodes): 32 m darkened nearly all of a small map (A-01, Orbital Nexus)
	# any player's line that enters one end comes out of the other and walks on to its target - both ways (Daniele,
	# 2026-09-29, Decisions page: "twoway")
	"portal": {"name": "Tunnel", "slot": "map", "cd": 55.0, "target": "node_pair",
			"desc": "Link two nodes up to 3 bridges apart for 12 s: every line entering one comes out of the other, also one already landing.",
			"dur": 12.0, "reach": 3},
	# share of the garrison leaves at once (door rate x burst) for the nearest own node not under attack, by route.
	# No immunity (Daniele, 2026-09-29: "no immunity at all, just let's make sure it's not OP"): towers, Scorch,
	# monsters and falls hit it like any line.
	# OFFENSIVE (Daniele, 2026-10-07: "emergency evac isn't a defensive power but an offensive one so that the defender has
	# his troops force evac"): cast on a rival's node, its owner's garrison is forced out toward THEIR nearest safe node.
	# 0.31.17 balance pass: cd 32 -> 26, share 0.65 -> 0.75 (lift +2 even when the attack is planned around it)
	"evac": {"name": "Evict",   # (shown name: Daniele 11-18 "change emergency evac to evac so it fits in 1 line")
				 "slot": "active", "cd": 26.0, "target": "enemy_node",
			"desc": "Three quarters of an enemy node's garrison is forced out at once and runs for their nearest safe node.",
			"share": 0.75, "burst": 8.0},
	# ---- ultimates (one per faction; "cd" is the natural charge time, see ULT_CHARGE_TIME)
	# Overdrive (was Rewire; renamed by Daniele, 2026-11-01, Hub Desk bal-rewire (a)): while it lasts, the ultimate slot
	# fires any relay once (target = relay id), `fires` at most.
	# ULTIMATES REWORK (proposal, 2026-10-27; was dur 10, mult 1.5, no door): every line gets Surge's speed and doors, longer
	# 0.23.21 (bal-rewire (a)): dur 12 -> 15, mult 1.75 -> 2.0, door 2 -> 3, and its own charge: "charge" 75 s natural
	# (ULT_CHARGE_TIME 120 for the others), "charge_min" 60 s (ULT_MIN_TIME 90). AI lift +5 -> +17 (bal-audit).
	# 0.31.17 balance pass: charge 75 -> 90, charge_min 60 -> 75 (the strongest ultimate, and 5 casts a match to the others' 3)
	"overdrive": {"name": "Blitz", "slot": "ultimate", "faction": "vex", "cd": 90.0, "target": "none",
			"desc": "15 s: all your lines move twice as fast and pour through doors 3x as fast; fire up to 3 relays anywhere, enemy ones too.",
			"dur": 15.0, "mult": 2.0, "door": 3.0, "fires": 3, "charge": 90.0, "charge_min": 75.0},
	"echo_split": {"name": "Echoes", "slot": "ultimate", "faction": "null", "cd": 120.0, "target": "none",
			"desc": "Up to 3 moving lines spawn decoy echoes; an echo landing on an enemy node stops its vat, Laser tower and " + GAT_NAME + " for 12 s.",
			"echoes": 3, "disrupt": 12.0},   # disrupt 8 -> 12 (0.31.17 balance pass)
	# Daniele (0.18.7): "i don't like that super bloom can be casted only under attack but i like the cap"
	# ULTIMATES REWORK (proposal, 2026-10-27; was mult 1.5, cap_shown 40, no stacking): double, uncapped (cap_shown 0 = no
	# cap), and on top of Spore Burst / Relay Aegis ("stack": the multipliers multiply)
	"superbloom": {"name": "Bonanza", "slot": "ultimate", "faction": "bloom", "cd": 120.0, "target": "none",
			"desc": "Every vat produces 2x for 12 s, on top of Overtime.", "mult": 2.0, "dur": 12.0, "cap_shown": 0.0,
			"stack": true},
	# sacrifice `share` of the line (at least min_shown, no upper cap), kills_per defenders each (at most
	# cap_shown); a garrison at zero -> the rest of the line captures. The line must be attacking: headed for
	# a node that isn't yours or an ally's. POWERS (0.22.2, Daniele 2026-09-28): 4 per unit (was 3), cap 90 (was
	# 60), castable from the START of the trip - the line is armed and it goes off when the head is within
	# `range` metres of the target (or pouring in); a line that dies, falls or loses its target first wastes it.
	# 0.31.17 balance pass: kills_per 4 -> 8: the average cast killed 13 units every 2 minutes, so the 90 cap never mattered
	"core_meltdown": {"name": "Burnout", "slot": "ultimate", "faction": "ember", "cd": 120.0, "target": "own_line",
			"desc": "Arm an attacking line: on arrival 25 % of it melts down, 8 defenders die per unit; a garrison at zero is captured.",
			"share": 0.25, "min_shown": 4.0, "kills_per": 8.0, "cap_shown": 90.0, "range": 12.0},   # 0.23.21 (set R1): 3 / 70 -> 4 / 90 (the 0.23.14 numbers)
	# the node + its adjacent own nodes: garrison damage / div, production x prod, the decks between them anchored
	# and any relay among them locked (nobody can fire it)
	# ULTIMATES REWORK (proposal, 2026-10-27; was div 1.8, prod 1.2, 12 s). "rings" = how many bridges out it reaches (1; 2 rings
	# was measured and lost value: it also locks more of your own relays and decks)
	"relay_aegis": {"name": "Halo", "slot": "ultimate", "faction": "solar", "cd": 120.0, "target": "own_node",
			"desc": "A node and its neighbours for 15 s: vats become " + GAT_NAME + "s and keep making units, 2.5x less garrison damage, decks locked.",
			"div": 2.5, "dur": 15.0, "rings": 1},
}
const ACTIVE_SKILLS := ["surge", "spore_burst", "pivot", "scorch", "ghost_line", "sinkhole", "evac"]   # POWERS: 5 -> 7
const MAP_SKILLS := ["demolish", "relay_hack", "quake", "sever", "backwash", "fog", "portal"]   # POWERS: 5 -> 10; 0.23.21: 10 -> 7
# ARCHIVED (Daniele, 2026-11-01, Hub Desk bal-abilities: "archive Bypass, Anchor and Mire for now"; the AI found no use for them,
# bal-audit lift -0.4 / 0 / +0.5): out of MAP_SKILLS, so out of every loadout, the ARMIES picker, the shop, the AI builds and
# the tutorial. Their SKILLS entries, Sim code, FX, icons and AI branches stay: to bring one back, move its id into MAP_SKILLS.
const ARCHIVED_SKILLS := ["mire", "anchor", "bypass"]
const ARCHIVED_ACTIVE := {"fortify": "pivot"}   # Brace -> Pivot (Daniele 2026-12-28): a saved or sent loadout with the old one gets the new one
# The flag behind them: off in the game; tests that still exercise their code switch it on (then map_pool() lets them into
# a loadout). The ARMIES picker and the shop read MAP_SKILLS and never show them.
static var archived_on := false
# Cosmetic families out of the game (Daniele 2026-11-05: "monster is archived so make sure that when [it] will be archived it
# won't be shown anymore"): a family listed here leaves ARMIES > CUSTOMIZE (its rail tile and looks). Archiving the monster
# = add "monster"; the monster hub leaves with it (Daniele 2026-11-05: "Hide both").
# Empty until that change lands.
const ARCHIVED_FAMILIES: Array[String] = []


static func active_id(id: String) -> String:
	## The active skill a loadout really holds: an archived one gives way to its successor.
	return id if archived_on else str(ARCHIVED_ACTIVE.get(id, id))


static func active_pool() -> Array:
	return ACTIVE_SKILLS + ARCHIVED_ACTIVE.keys() if archived_on else ACTIVE_SKILLS


static func map_pool() -> Array:
	## The map skills a loadout may hold: MAP_SKILLS, plus ARCHIVED_SKILLS while archived_on.
	return MAP_SKILLS + ARCHIVED_SKILLS if archived_on else MAP_SKILLS
const FACTION_ULTIMATE_ID := {"vex": "overdrive", "null": "echo_split", "bloom": "superbloom", "ember": "core_meltdown", "solar": "relay_aegis"}
# default loadouts per faction - a seat without a chosen loadout (and every AI seat) gets its faction's;
# between them the five cover every shared skill. "map_no_relays" replaces a relay skill on a map without
# relays (the Ooze Factory greys Bypass / Relay Hack out there, draft sec4).
# POWERS (0.22.5, Daniele 2026-09-29, Decisions page "approve"): the best-fit default per faction - what a player gets on
# picking it (until they change it in ARMIES). VEX redirects (Portal), NULL hides (Fog of War), BLOOM grows and pushes
# back (Backwash), EMBER pressures defended structures (Sinkhole), SOLAR holds (unchanged).
const FACTION_LOADOUT := {
	"vex": {"active": "surge", "map": "portal", "map_no_relays": "portal"},
	"null": {"active": "ghost_line", "map": "fog", "map_no_relays": "fog"},
	"bloom": {"active": "spore_burst", "map": "backwash", "map_no_relays": "backwash"},
	"ember": {"active": "sinkhole", "map": "demolish", "map_no_relays": "demolish"},
	"solar": {"active": "pivot", "map": "backwash", "map_no_relays": "backwash"},   # 0.23.21: Anchor archived -> Backwash
}
# ...and the AI mixes it up (same decision: "for AI do the same but mix it up, and don't repeat builds"): an AI seat with
# no loadout of its own gets one of its faction's builds, picked by the match seed (the same on every screen online), and
# two AI seats of one faction in a match never share a build. A relay skill on a map without relays falls back to the
# faction's "map_no_relays" (Sim._setup_skills). Only when Sim.ai_builds is on (real matches; tests keep the defaults).
const AI_LOADOUTS := {
	"vex": [{"active": "surge", "map": "portal"}, {"active": "surge", "map": "relay_hack"}, {"active": "evac", "map": "sever"}],
	"null": [{"active": "ghost_line", "map": "fog"}, {"active": "ghost_line", "map": "sever"}, {"active": "evac", "map": "portal"}],
	"bloom": [{"active": "spore_burst", "map": "backwash"}, {"active": "spore_burst", "map": "portal"}, {"active": "pivot", "map": "quake"}],
	"ember": [{"active": "sinkhole", "map": "demolish"}, {"active": "scorch", "map": "quake"}, {"active": "scorch", "map": "sever"}],
	"solar": [{"active": "pivot", "map": "backwash"}, {"active": "evac", "map": "backwash"}, {"active": "pivot", "map": "fog"}],
}
# 0.23.21 (archive): Bypass -> Portal (NULL), Mire -> Portal (BLOOM), Anchor -> Backwash / Mire -> Fog of War (SOLAR) - conservative
# picks from skills each faction already had in its builds or the pool (OPEN-QUESTIONS, 2026-11-02).
# SKILLS START ON COOLDOWN (0.19.2, Daniele 2026-09-27: every active and map skill is on its full cooldown at the
# match start "as if they just got used" - otherwise e.g. the production skill is overpowered at second 1). The
# ultimate still charges from 0 (below).
const SKILLS_START_ON_COOLDOWN := true
# ULTIMATE CHARGE (draft sec1, locked): ~120 s of natural charge; enemy combat kills speed it up, but a
# charge never completes sooner than ULT_MIN_TIME after the match start or the last cast. No charge from
# neutrals, friendly fire, sacrifices, decoys, ultimate kills or falls. Each SHOWN enemy unit your troops,
# cannons or Scorch kill adds ULT_KILL_SECONDS of charge.
const ULT_CHARGE_TIME := 120.0
const ULT_MIN_TIME := 90.0
const ULT_KILL_SECONDS := 0.3


static func ult_charge_time(id: String) -> float:
	## An ultimate's natural charge (s): its own "charge" (Overdrive 90) or ULT_CHARGE_TIME.
	return float(SKILLS.get(id, {}).get("charge", ULT_CHARGE_TIME))


static func ult_min_time(id: String) -> float:
	## The least time between two casts of that ultimate: its own "charge_min" (Overdrive 75) or ULT_MIN_TIME.
	return float(SKILLS.get(id, {}).get("charge_min", ULT_MIN_TIME))
# Superbloom variant (Daniele, 0.18.7, "cap" chosen): "cap" = castable any time, extra production capped
# at SKILLS.superbloom.cap_shown; "under_attack" = no cap, castable only while one of your nodes is under
# attack (a hostile line headed for it, or hostile units on its platform).
static var SUPERBLOOM_MODE := "cap"
# ABILITIES ON/OFF (draft sec1, Alpha 11's match setting). Off: nothing casts. Default ON now that the skill
# dock, targeting and ARMIES menu ship; the switch is in 03 SETUP (offline) and the room lobby (the host's).
static var abilities_on := true
# AI casting rhythm: the least time between two of its casts, per level (it also only looks at its skills
# when it thinks, every Rules.AI_LEVELS period)
const AI_SKILL_GAP := {"Training": 24.0, "Casual": 16.0, "Standard": 9.0, "Veteran": 6.0, "Expert": 4.0}


static func skill_slot_id(faction: String, loadout: Dictionary, slot: String) -> String:
	## The skill id in `slot` ("active" / "map" / "ultimate") of a loadout for this faction.
	if slot == "ultimate":
		return FACTION_ULTIMATE_ID.get(faction, "echo_split")
	var d: Dictionary = FACTION_LOADOUT.get(faction, FACTION_LOADOUT["null"])
	var id := str(loadout.get(slot, d[slot]))
	var pool: Array = active_pool() if slot == "active" else map_pool()
	return id if id in pool else str(d[slot])
# AI levels - Alpha 11's five (ai_balance.gd PROFILES, Daniele Alpha 17: "5 levels of difficulty with
# scaling aggressiveness"). Identical economy and combat at every level: only reaction time, how many
# nodes join an attack, how wrong its garrison estimates are and how often they refresh, the grace
# before it attacks players, the gap between offensives, how far ahead it forecasts growth, how
# randomly it picks among its best plans, how often it invests, the margin it wants, and relays:
# 0 never, 1 reacts to enemies on its decks, 2 also fires ahead (where lines will be when the deck
# moves), 3 also opens shorter routes to its targets. intel (0.18.10, Daniele 2026-09-27: "Veteran + Expert only"):
# 1 = its garrison estimates count the defender's forge (attack and the -20 % defence), Fortify / Aegis and faction
# stats (health, garrison, attack); 0 keeps the blind spot (the defender's health only).
# Expert's coordination is 2 since 0.21.5 (Daniele 2026-09-28: the five levels must be "a nice scale for a new
# player"): a third, farther node in each offensive left it thin and made Expert win less vs Standard than
# Veteran (67 vs 72 %); with 2 the curve is strictly monotonic (tests/test_ai_curve.gd).
# Expert's margin 1.1 -> 1.2 (0.23.15, with the catch-up and N-24 / N-04 out of 1v1): Expert beat Veteran only 50 % head to
# head; asking 20 % over its garrison estimate before attacking puts it at 63 % (vs Standard 73 -> 79 %, Veteran 62 %).
# HOME DEFENCE (ai-retune-prep, 2026-09-29; POWERS' approved defaults left EMBER's AI without a defensive active skill,
# and a Veteran EMBER kept sending out of its home while a line that would take it was landing - B-02 fell at 113 s):
# a reflex that needs no skill (SeatAI._guard). "guard": 0 off; 1 a key node under a live attack that would take it
# takes no new order out (nothing leaves the home while it is threatened); 2 also brings the shortfall in from the
# nearest own nodes, only when what can land in time saves it (else the troops stay where they are); 3 also lets those
# donors go below their own reserve (down to AI_GUARD_FLOOR) and supersedes a donor's order still pouring out of its
# door - BRAWL commits a line once sent (there is no recall), so the "recall" is the part still in the vat.
# "guard_share": besides the home, a node holding at least this share of the seat's troops is a key node (1.0: home
# only). "guard_ahead": a line counts as live when it lands within this many seconds (0 = only lines already landing).
# SHORTCUTS (ai-retune-prep, 2026-09-29; 🗺️ on N-04 Console: the remote decks are optional shortcuts beside fixed slower
# routes, and the AI never fired the console): "shortcut" = the seconds a route that one of its own ready relays would
# open must save over the way in it has now for the AI to fire that relay for it (SeatAI._open_route, relays 2+; the
# levels below never open routes, the knob is unused there). The deck is walkable RELAY_WARNING + RELAY_MOVE s after
# the fire and the line leaves on the next think, so the saving must be clearly above 2.4 s. Was a fixed 3.0 s.
const AI_GUARD_FLOOR := 2.0                  # x SCALE: what a guard 3 donor always keeps
const AI_GUARD_COVER := 0.8                  # guard 2+: reinforce only if the help in time covers this share of the shortfall
const AI_LEVELS := {
	"Training": {"period": 5.0, "coordination": 1, "error": 0.40, "observe": 10.0, "grace": 75.0, "attack_gap": 22.0,
			"forecast": 0.0, "choice": 4, "invest": 26.0, "margin": 1.5, "relays": 0, "intel": 0,
			"guard": 0, "guard_share": 1.0, "guard_ahead": 0.0,
			"shortcut": 0.0},
	"Casual": {"period": 4.0, "coordination": 1, "error": 0.32, "observe": 8.0, "grace": 50.0, "attack_gap": 17.0,
			"forecast": 0.2, "choice": 3, "invest": 22.0, "margin": 1.35, "relays": 0, "intel": 0,
			"guard": 1, "guard_share": 1.0, "guard_ahead": 12.0,
			"shortcut": 0.0},
	"Standard": {"period": 2.5, "coordination": 2, "error": 0.27, "observe": 7.0, "grace": 45.0, "attack_gap": 15.0,
			"forecast": 0.4, "choice": 3, "invest": 18.0, "margin": 1.2, "relays": 1, "intel": 0,
			"guard": 2, "guard_share": 0.5, "guard_ahead": 20.0,
			"shortcut": 0.0},
	"Veteran": {"period": 1.8, "coordination": 2, "error": 0.18, "observe": 4.0, "grace": 20.0, "attack_gap": 9.0,
			"forecast": 0.6, "choice": 2, "invest": 15.0, "margin": 1.1, "relays": 2, "intel": 1,
			"guard": 3, "guard_share": 0.4, "guard_ahead": 25.0,
			"shortcut": 3.0},
	"Expert": {"period": 1.3, "coordination": 2, "error": 0.12, "observe": 3.0, "grace": 12.0, "attack_gap": 6.5,
			"forecast": 0.9, "choice": 1, "invest": 12.0, "margin": 1.2, "relays": 3, "intel": 1,
			"guard": 3, "guard_share": 0.35, "guard_ahead": 30.0,
			"shortcut": 2.5},
}


# NUMBERS ON SCREEN (Daniele, Alpha 12 playtest: "big numbers don't look good - back to what Alpha 11
# had, with Alpha 12's amount of troops"): the sim runs at SCALE x Alpha 11 so hordes stay long, but
# every number the player sees is divided by SCALE - caps read 30/40/80/160, upgrades 10/20/30.
static func shown(units: float) -> int:
	return int(round(units / SCALE))


static func shown_f(units: float) -> float:
	return units / SCALE


static func stat(faction: String, key: String) -> float:
	## A faction's stat (1.0 when unknown) - no default dictionary per call (audit B3: called per unit per step).
	var fs = FACTION_STATS.get(faction)
	return float(fs.get(key, 1.0)) if fs != null else 1.0


# SEAT COLOURS for the current match (Daniele, Alpha 14: "implement faction colour selection").
# Filled by assign_colors() at match start: your pick, the rest from the palette; "faction" mode uses
# each seat's faction colour (Alpha 11 style).
static var seat_colors: Dictionary = SEATS.duplicate()


static func seat_color(seat: String) -> Color:
	return seat_colors.get(seat, SEATS.get(seat, NEUTRAL))


# Player colours, Alpha 16 (Daniele: "the colours very different - green, red, blue, purple"): each seat
# takes the next far-apart hue of FFA_ORDER (BRAWL is 1v1 only since 2026-11-27: the rival takes the first
# hue far from yours; the name FFA_ORDER stays from the free-for-all days).
const HUES := {
	"red": Color("#ff4545"), "green": Color("#6dff4a"), "blue": Color("#4a78ff"), "gold": Color("#ffd23f"),
	"purple": Color("#b36bff"), "cyan": Color("#2ee6ff"), "rose": Color("#ff5ab8"), "orange": Color("#ff9a2e"),
}
const FFA_ORDER := ["red", "green", "blue", "gold", "purple", "cyan", "rose", "orange"]


# ONLINE ROOM COLOURS (Daniele, 0.18.7: "my gf saw herself blue in her game and me i saw myself blue";
# his decision: the same colours on every screen). Every player picks a hue (a HUES key) in the room
# lobby, unique in the room. The host sends the seat -> hue map with the launch (Net.room_colours) and every
# browser applies it with use_colours, so nobody is recoloured on their own screen.
static func use_colours(keys: Dictionary) -> void:
	seat_colors = {}
	for s in keys:
		seat_colors[s] = HUES.get(str(keys[s]), SEATS.get(s, NEUTRAL))


static func _hue_gap(a: Color, b: Color) -> float:
	var d := absf(a.h - b.h)
	return minf(d, 1.0 - d)


static func assign_colors(seats: Array, factions: Dictionary, human: String, choice: String) -> void:
	## choice: a palette key ("A".."F") for your colour, "faction", or (screenshots) a HUES key.
	seat_colors = {}
	var mine: Color = FACTIONS[factions.get(human, "null")][1] if choice == "faction" else SEATS.get(choice, HUES.get(choice, SEATS["A"]))
	var used := [mine]
	seat_colors[human] = mine
	for s in seats:
		if s == human:
			continue
		var c: Color = HUES["red"]
		var want: Color = FACTIONS[factions.get(s, "null")][1] if choice == "faction" else Color(0, 0, 0, 0)
		if choice == "faction" and used.all(func(u): return _hue_gap(u, want) > 0.07):
			c = want
		else:
			var picked := false
			for k in FFA_ORDER:
				if used.all(func(u): return _hue_gap(u, HUES[k]) > 0.12):
					c = HUES[k]
					picked = true
					break
			if not picked:
				c = (HUES[FFA_ORDER[used.size() % FFA_ORDER.size()]] as Color).darkened(0.35)
		seat_colors[s] = c
		used.append(c)


# COLOUR-BLIND MODE (Daniele 2026-09-28: "yes add color blind mode in settings"; SETTINGS > DISPLAY, saved on the
# device). At match start every seat takes its colour from these palettes instead - on your screen only (an online
# room still sends the same hue keys to everyone). Picked so every pair a mode puts on one board stays apart under
# protanopia, deuteranopia and tritanopia (Machado 2009 simulation, CIEDE2000; 🧩 UI's cvd.py): every pair
# >= 15 (the default palette's worst: 1.1, blue / purple). You take the first colour, the rival the next.
const CB_FFA := [Color("#ff4019"), Color("#8cbcff"), Color("#ffd400"), Color("#d977a8"), Color("#19ffb2"), Color("#a666ff")]
static var settings_path := "user://settings.cfg"   # tests point this elsewhere ([display] colour_blind)
static var _colour_blind := -1                        # -1 until read


static func colour_blind() -> bool:
	if _colour_blind < 0:
		var c := ConfigFile.new()
		_colour_blind = 1 if c.load(settings_path) == OK and bool(c.get_value("display", "colour_blind", false)) else 0
		if "--colour-blind" in OS.get_cmdline_user_args():   # screenshots: on for this run, nothing saved
			_colour_blind = 1
	return _colour_blind == 1


# COUNT SIZE (Ooze 3.0 WP4, Daniele 2026-11-27: "OPTIONS stepper, 5 sizes (lab 3 + 2 smaller), default 1.0"): the size of the
# unit count on each node's AI screen (the structure model's glass, VatCount). A client setting saved with the others, never sent
# over the net. x1.0 = VatCount.DIGIT_H (digits >= 12.5 pt on an 812 x 375 pt phone at the Board3 camera, tests/count_probe.gd).
const COUNT_SIZES := [0.7, 0.85, 1.0, 1.15, 1.3]
const COUNT_SIZE_NAMES := ["XS", "S", "M", "L", "XL"]
const COUNT_SIZE_DEFAULT := 2
static var _count_size := -1                          # index into COUNT_SIZES; -1 until read


static func count_size() -> int:
	if _count_size < 0:
		var c := ConfigFile.new()
		_count_size = clampi(int(c.get_value("display", "count_size", COUNT_SIZE_DEFAULT)) if c.load(settings_path) == OK else COUNT_SIZE_DEFAULT,
				0, COUNT_SIZES.size() - 1)
		for arg in OS.get_cmdline_user_args():        # probes / shots: --count-size=0..4 for this run, nothing saved
			if arg.begins_with("--count-size="):
				_count_size = clampi(int(arg.substr(13)), 0, COUNT_SIZES.size() - 1)
	return _count_size


static func count_scale() -> float:
	return float(COUNT_SIZES[count_size()])


static func set_count_size(i: int) -> bool:
	## Saved next to the other settings. False when nothing could be saved.
	_count_size = clampi(i, 0, COUNT_SIZES.size() - 1)
	var c := ConfigFile.new()
	c.load(settings_path)
	c.set_value("display", "count_size", _count_size)
	return c.save(settings_path) == OK


static func set_colour_blind(on: bool) -> bool:
	## Saved next to the other settings (PerfProfile / Sfx keep their own sections). False when nothing could be saved.
	_colour_blind = 1 if on else 0
	var c := ConfigFile.new()
	c.load(settings_path)
	c.set_value("display", "colour_blind", on)
	return c.save(settings_path) == OK


static func apply_colour_blind(seats: Array, human: String) -> void:
	## After assign_colors / use_colours: COLOUR-BLIND MODE's palettes for this match's seats (nothing when it's off).
	if not colour_blind():
		return
	var order := [human] if human in seats else []
	for s in seats:
		if not (s in order):
			order.append(s)
	for i in range(order.size()):
		var c: Color = CB_FFA[i % CB_FFA.size()]
		seat_colors[order[i]] = c if i < CB_FFA.size() else c.darkened(0.35)


static func state_color(state: String) -> Color:
	return STATE_COLORS.get(state, Color.WHITE)


static func span(modules: int) -> float:
	## Centre-to-centre distance of an honest edge of `modules` deck modules.
	return 2.0 * (R + PIER) + modules * S


static func heading(d: Vector3) -> float:
	## Kit rotation.y for a piece whose local +X should point along d (kit authored in Blender).
	return atan2(-d.z, d.x)


# ================================================================ PROGRESSION (Leaderboard, progression, and currency session)
# XP / level, the two currencies, unlock prices and the challenge pools (01 Rules/PROGRESSION-DESIGN.md §9;
# Daniele 2026-09-27: SCRAP / SYNDICATE CHIPS, a skill costs 1 250 SCRAP, small chips from weeklies and levels,
# Surge + Demolish free, 140 SCRAP per tutorial lesson, 25 wins for a faction vat, easy AI pays XP only, resets
# 00:00 UTC). Scripts/progression.gd applies them; nothing here changes play.
const CURRENCY_NAMES := {"soft": "SCRAP", "premium": "SYNDICATE CHIPS"}
const CURRENCY_SHORT := {"soft": "SCRAP", "premium": "CHIPS"}
# Everything unlocked while testing (Daniele, 2026-09-27: "all open until lock switch"). false = the locks are live.
# The Graduate vat stays locked until the tutorial is done either way (TUTORIAL-DESIGN §7).
const UNLOCK_ALL_TESTING := true
const PROGRESSION := {
	"finish_soft": 20, "finish_xp": 100,          # any finished match (not left early; tutorial lessons excluded)
	"win_soft": 20, "win_xp": 50,                 # on top of finishing
	"first_win_soft": 100, "first_win_xp": 200,   # the first win of the UTC day
	"full_pay_ai": ["Veteran", "Expert"],         # vs AI below these a match pays XP only (no SCRAP); only these AI wins
	                                              # count toward a faction vat (online wins always count)
	"level_base": 800, "level_step": 100,         # level n -> n + 1 needs level_base + level_step * (n - 1) XP
	"level_soft": 100,                            # every level-up
	"level_premium_every": 5, "level_premium": 25, # every 5th level also pays a few chips
	"daily_count": 3, "daily_soft": 50, "daily_xp": 150,
	"weekly_count": 3, "weekly_soft": 250, "weekly_xp": 500, "weekly_premium": 10,
	"tutorial_lesson": 140,                       # fallback for a tutorial missing from tutorial_scrap
	# per tutorial, first completion (Daniele 2026-10-27, Ooze Desk: "quick start 460 + 4 x 200"): 1 = quick start, 2-5 the
	# advanced ones (TutorialDirector.IDS); 460 + 4 x 200 = 1 260 = a 3rd skill, as before
	"tutorial_scrap": {1: 460, 2: 200, 3: 200, 4: 200, 5: 200},
	# a campaign mission's one-off SCRAP (3 stars + its optional objective in one run), by mission kind (proposal,
	# CAMPAIGN-DESIGN §5a; was Campaign.REWARD)
	"campaign_reward": {"main": 150, "duel": 200, "side": 200, "finale": 300},
	"faction_vat_wins": 25,
	"free_skills": ["surge", "demolish"],         # the two the tutorial teaches; every other shared skill is bought
	"ledger_keep": 200,                           # recent wallet entries kept on the device (the PROFILE history)
}
# TUTORIAL (tutorial.gd, coach_overlay.gd): L9's scripted relay-kill push (TutorialDirector._tick_match) - the opening
# card closes itself after card_close s; the push waits for the rival to hold push_min_shown units (shown); every rival
# garrison of muster_min_shown+ gathers on the muster node, which launches after muster_wait s at the latest (the push
# is given up after launch_wait s); a push not decided after push_wait s is a miss.
const L9_MATCH := {"card_close": 12.0, "push_min_shown": 20.0, "muster_min_shown": 3.0, "muster_wait": 25.0,
		"launch_wait": 40.0, "push_wait": 45.0}
const TUTORIAL_HANDLER_FPS := 20.0   # the coach card's 3D handler renders this often (its own SubViewport; audit B4)
# TUTORIAL REWRITE (TUTORIAL-REWRITE-DESIGN.md, Daniele 2026-09-30): the QUICK START's timings and staging numbers (tutorial.gd).
# Times are match seconds; "shown" numbers are at Alpha 11 scale (x SCALE in the Sim). The relay push and the machinegoon probe
# are scripted rival lines; everything else is the Training AI's own match.
const QUICK_START := {
	"home_shown": 40, "rival_home_shown": 25,      # the staged start: both homes hold this many units (50 % of 40 takes a T1 node)
	"take_send_after": 6.0,                         # s into the take step before its card also explains the SEND panel
	"free_play": 45.0,                              # s of free play (chapter 2); the rival stays passive
	"free_nudge": 10.0,                             # s idle in free play before Dr. Vesk nudges (and the hand shows a move)
	"ls_grace": 6.0,                                # s the first ring's countdown still waits once the move card is up
	"ls_rival_cap_shown": 5,                        # the rival's nodes hold at most this many units from the Last Stand on
	"ls_neutral_cap_shown": 6,                      # ... and a neutral node of the kept ring at most this many (an evacuation can take it)
	"idle_hand": 8.0,                               # free play: s without an order before the hand and spotlight show
	"wrong_hand": 10.0,                             # s the hand stays after a wrong action (a refused order, a short send)
	"note": 3.0,                                    # a transient handler line stays this long on the card
	"tick_note": 2.5,                               # ... a step's "done" line (then the next card)
	"relay_min_drop": 3,                            # shown units the relay must drop to count
	"relay_tries": 3,                               # scripted pushes before "timing takes practice" passes the step
	"relay_retry": 12.0,                            # s between a missed push and the next one
	"push_shown": 22,                               # the scripted push's size (shown units)
	"probe_shown": 16, "probe_delay": 3.0, "probe_gap": 15.0, "probe_tries": 4,   # the rival line that walks onto the Machinegoon
	"mg_salvos": 2,                                 # ... and the salvos it must fire: the second one shows the reload
	"mg_kill_shown": 1,                             # rival units the Machinegoon must kill to count
	"assist_margin": 6.0,                           # shown units a topped-up send wins by
	"slow": 0.25, "slow_lead": 2.0, "slow_max": 18.0,   # the relay moment's slow motion (x speed, s before the deck, real-s cap)
	"line_speed": 0.7,                              # the scripted push walks slower: a generous window
}
# Prices by item kind ({} or a missing currency = not sold for it). Skills never for chips (no power for money).
const PRICES := {
	"skill": {"soft": 1250},
	"vat_faction": {"soft": 4000, "premium": 400},
	"vat_line": {"soft": 3000, "premium": 300},    # Bio-Pod, Crystal, Distillery, Hive, Reactor (all tiers)
	"structure": {"soft": 1500, "premium": 150},   # a Machinegoon / Laser / Forge / Monster hub look
	"monster_alt": {"soft": 2000, "premium": 200},
}
# Challenge pools. stat: what a match adds (Progression.match_stats); target: how much; "faction": true = the text's
# %s is a faction the day's seed picks (win_as). Texts use the tutorial's standard vocabulary (TUTORIAL-SCRIPT.md).
const CHALLENGES := {
	"daily": [
		{"id": "finish3", "stat": "finish", "target": 3, "text": "Finish 3 matches"},
		{"id": "win2", "stat": "win", "target": 2, "text": "Win 2 matches"},
		{"id": "win_as", "stat": "win_as", "target": 1, "faction": true, "text": "Win a match as %s"},
		{"id": "capture15", "stat": "captures", "target": 15, "text": "Capture 15 nodes"},
		{"id": "fire5", "stat": "relay_fires", "target": 5, "text": "Fire relays 5 times"},
		{"id": "drop40", "stat": "void_drops", "target": 40, "text": "Drop 40 enemy units into the void with relays", "short": "Drop 40 enemies into the void"},
		{"id": "kick40", "stat": "monster_kicked", "target": 40, "text": "Kick 40 enemy units off the decks with your monster", "short": "Monster-kick 40 enemies"},
		{"id": "skills8", "stat": "skills", "target": 8, "text": "Use 8 skills"},
		{"id": "win_relay", "stat": "win_relay_map", "target": 1, "text": "Win on a map with relays"},
		{"id": "win_home", "stat": "win_home_kept", "target": 1, "text": "Win without losing your home"},
	],
	"weekly": [
		{"id": "win10", "stat": "win", "target": 10, "text": "Win 10 matches"},
		{"id": "capture80", "stat": "captures", "target": 80, "text": "Capture 80 nodes"},
		{"id": "fire30", "stat": "relay_fires", "target": 30, "text": "Fire relays 30 times"},
		{"id": "drop250", "stat": "void_drops", "target": 250, "text": "Drop 250 enemy units into the void with relays", "short": "Drop 250 enemies into the void"},
		{"id": "kick250", "stat": "monster_kicked", "target": 250, "text": "Kick 250 enemy units off the decks with your monster", "short": "Monster-kick 250 enemies"},
		{"id": "factions3", "stat": "win_factions", "target": 3, "text": "Win with 3 different factions"},
		{"id": "win_home5", "stat": "win_home_kept", "target": 5, "text": "Win 5 matches without losing your home", "short": "Win 5, keeping your home"},
	],
}

# --- PROGRESSION: telemetry, crash reports, privacy (01 Rules/TELEMETRY-PRIVACY-DESIGN.md; Alpha 21) ---
# consent (Daniele, 2026-09-28): "opt_in_eu_uk" = the switch starts OFF for players in the EU / EEA / UK / Switzerland
# (time zone / locale; unsure = EU) and ON elsewhere; "opt_out" = ON for everyone. Nothing leaves the device before the
# privacy notice has been answered, and never while the switch is OFF.
const TELEMETRY := {
	"consent": "opt_in_eu_uk",
	"queue_max": 200,           # events kept on the device (oldest dropped)
	"batch": 50,                # events per upload (the telemetry function's limit)
	"event_bytes": 2048,        # one event's JSON
	"flush_s": 120.0,           # upload every 2 min (and at match end / back in the menu)
	"crashes_per_run": 10,      # distinct crash reports one run may queue
	"match_logs_kept": 20,      # user://telemetry/match_*.json kept on the device
	"menu_perf_s": 60.0,        # phones: one menu perf event per minute in the menu
	"long_frame_ms": 50,        # a frame this long counts as a long frame (heat / stutter proxy)
	"retention_days": 60,       # shown in the notice; the purge is the database's (purge_telemetry)
	"crash_retention_days": 90,
	"contact": "info@oozesyndicate.com",   # Daniele, 2026-09-28 (the domain is to be registered)
	"policy_url": "https://oozesyndicate.com/privacy.html",   # the domain move (2026-09-28)
	"min_age": 13,
}
# --- end PROGRESSION: telemetry ---

# --- Alpha 21 OPT-RENDER: render budget (tests/perf_check.tscn) ---
# The heaviest real map (M-39: 18 nodes, 31 bridges, relays) at a busy moment (AI vs AI, fast-forwarded to
# PERF_CHECK_FF, then PERF_CHECK_SECONDS of real play) in the PHONE profile at 1266x585 must stay under these
# (the frame's draw calls / primitives / objects, 2D HUD included; max over the last 3 s). Before Alpha 21's
# batching M-39 drew ~1,090 draw calls / 655 k primitives / 1,350 objects; batched ~440 / 347 k / 700, of which
# the HUD is ~160 draw calls. The spec's targets (< 400 / < 300 k / < 800) need the lighter kit (OPT-MESH) for
# the primitives and fewer HUD draw calls: lower these as those land.
const PERF_CHECK_MAP := "res://maps4/M-39-circuit-warren.json"
const PERF_CHECK_FF := 120.0
const PERF_CHECK_SECONDS := 10.0
const PERF_BUDGET_DRAW_CALLS := 500
const PERF_BUDGET_PRIMITIVES := 400000
const PERF_BUDGET_OBJECTS := 800
# --- end OPT-RENDER ---

# --- PERF PASS (2026-09-28): view numbers ---
const RELAY_ARC_STEPS := 48.0           # a relay's cooldown / warning arc is rebuilt once per 1/48 of its sweep (Fx._relay)
# tests/perf_check.tscn -- --full: the FULL profile's own budget (desktop: shadows, the HD kit) on the 2v2 map Daniele's
# telemetry drew the most on (0.22.0: M-57 p95 740 draw calls on his desktop), at 1600x900; measured 2026-09-28 at the
# check's moment: ~465 draw calls / 408 k primitives / 1,190 objects (M-57 FULL, the Last Stand: ~590 / 457 k / 1,250).
const PERF_CHECK_FULL_MAP := "res://maps4/M-57-relay-quarry.json"
const PERF_BUDGET_FULL_DRAW_CALLS := 600
const PERF_BUDGET_FULL_PRIMITIVES := 550000
const PERF_BUDGET_FULL_OBJECTS := 1400
# --- end PERF PASS ---

# --- HUD pass (2026-09-28, Daniele's "option A": no notification box - each message where it belongs) ---
# HudCallouts: a short callout at the node / deck / spot it is about (an outlined line + a small icon), one per
# place, an edge arrow when that place is off screen; sizes in canvas units x Hud.ui_scale, phones floored in real
# points (UiKit.pt_per_px). Seconds include the fade.
const HUD_CALLOUT_LIFE := 2.6          # a map callout (monster, forge, a refused order at its node)
const HUD_CALLOUT_POP := 0.16          # pop-in
const HUD_CALLOUT_FADE := 0.45         # fade-out at the end of its life
const HUD_CALLOUT_RISE := 14.0         # canvas units it drifts up over its life
const HUD_CALLOUT_FONT := 21           # desktop font (x ui_scale)
const HUD_CALLOUT_MIN_PT := 14.0       # phones: never smaller than this on the glass
const HUD_CALLOUT_LIFT := 3.0          # m above the node's centre it points at
const HUD_CALLOUT_ARROW := 15.0        # the off-screen edge arrow's length (x ui_scale)
const HUD_REFUSAL_LIFE := 1.5          # a skill-dock refusal, just above the slot that was tapped
const HUD_REFUSAL_FONT := 17
const HUD_REFUSAL_MIN_PT := 12.0
const HUD_BANNER_LIFE := 1.6           # the match-start banner (map, who you are, the dock's start note)
const HUD_BANNER_FONT := 30
const HUD_LINE_LIFE := 2.4             # a line with no place of its own (tutorial / campaign / debug), under the top bar
const HUD_DOCK_MIN_PT := 11.0          # the dock's ACTIVE / MAP / ULTIMATE and status words on a phone (iPhone sweep)
const HUD_DOCK_PHONE_W := 130.0        # Alpha 24: the skill column's width on a phone (desktop: SkillDock.SLOT_W) - its words still fit at HUD_DOCK_MIN_PT
const HUD_NAME_MAX := 12               # characters of a player's name before it is cut with an ellipsis
# --- end HUD pass ---

# --- SOUND (first pass: Set 4 "Mix 2+3", alternate 1 - Daniele's pick in the sound demo, 2026-09-28; sfx.gd) ---
# Started from the numbers the demo (branch sound-demo) was heard with. Throttle: one event type plays at most every
# SOUND_GAP s (real time, so a busy map stays readable and a 2x speed never doubles the noise); the alarms 1 s, the win
# 2 s. Match feel (Daniele's phone test, 2026-09-28: "right now it's obnoxious (but a good starting point)"): the
# frequent battle noise (SOUND_BED) is a soft bed under the cues - one every 0.6-1 s at most (was 0.2-0.45), 4-6 dB
# quieter, a little pitch spread, only for lines of your side or on screen, and held off for SOUND_DUCK s after a cue.
const SOUND_GAP := {"send": 0.8, "fight": 0.9, "hit": 0.7, "capture": 0.2, "node_lost": 0.25, "rival_capture": 0.8, "upgrade": 0.3,
		"build": 0.3, "laser": 0.6, "machinegoon": 1.0, "skill": 0.3, "fall": 0.6, "collapse_warning": 0.3,
		"collapse": 0.3, "last_stand": 1.0, "very_last_stand": 1.0, "eliminated": 0.5, "win": 2.0}
const SOUND_GAP_DEFAULT := 0.3            # an event not listed above (monsters, relays)
const SOUND_VOICES := 12                  # match voices; all busy: a new sound is dropped, except SOUND_PRIORITY's
const SOUND_PRIORITY := ["win", "last_stand", "very_last_stand", "eliminated", "collapse"]   # these take the oldest voice
const SOUND_PRIORITY_VOICES := 2          # spare voices only SOUND_PRIORITY may use (so they rarely have to cut one off)
const SOUND_UI_VOICES := 3                # menu taps (they outlive a scene reload: DEPLOY's confirm keeps playing)
const SOUND_UI_GAP := 0.06                # s between two UI sounds (a double tap is one sound)
# Per event its level in dB (the demo's mix; the VOLUME setting scales them all on the Sfx bus).
# Match feel, with music (Daniele: "the sounds are too overpowering vs the background music, make them less loud and
# that they fade more seamlessly"): the bed 6 dB under the demo's mix, every cue 3 dB under it.
const SOUND_VOL := {"send": -16.0, "fight": -14.0, "hit": -15.0, "capture": -7.0, "node_lost": -7.0, "rival_capture": -18.0, "upgrade": -8.0,
		"build": -9.0, "laser": -14.0, "machinegoon": -22.0, "monster_launch": -7.0, "monster_stomp": -7.0,
		"monster_take": -7.0, "monster_fall": -7.0, "skill": -8.0, "relay_warning": -12.0, "relay_switch": -10.0,
		"fall": -14.0, "collapse_warning": -9.0, "collapse": -6.0, "last_stand": -3.0, "very_last_stand": -3.0,
		"eliminated": -6.0, "win": -3.0}
const SOUND_UI_VOL := {"tap": -14.0, "confirm": -9.0, "back": -12.0, "error": -9.0, "test": -7.0}   # "test": AUDIO DIAG
const SOUND_BED := ["send", "fight", "hit", "machinegoon", "laser", "fall", "rival_capture"]   # the frequent battle noise (the soft bed)
const SOUND_BED_PITCH := 0.06             # +- pitch spread of a bed sound (the same sample never repeats identically)
const SOUND_DUCK := 0.6                   # s the bed stays quiet after one of SOUND_CUES
const SOUND_CUES := ["capture", "node_lost", "last_stand", "very_last_stand", "eliminated", "win", "collapse"]
# The envelope (Sfx._play): every match sound fades in over SOUND_FADE_IN s from SOUND_ATTACK_DB under its level (no click
# on), and its last SOUND_FADE_OUT s fade SOUND_TAIL_DB down (no cut off); a repeat of an event still sounding fades the
# old one out over SOUND_XFADE s on its own voice instead of restarting it.
const SOUND_FADE_IN := 0.02
const SOUND_FADE_OUT := 0.22
const SOUND_XFADE := 0.12
const SOUND_ATTACK_DB := 18.0
const SOUND_TAIL_DB := 40.0
# Buses (Sfx.ensure_buses, made at startup): "Sfx" and "Music" both under Master - every sound plays on Sfx, the
# soundtrack on Music (music.gd). SOUND / VOLUME drive the Sfx bus, MUSIC / MUSIC VOLUME the Music bus (Master stays
# 0 dB), so the two are independent. SOUND_MUSIC_BUS_DB is only the level the bus is made at: Music sets its level.
const SOUND_SFX_BUS := "Sfx"
const SOUND_MUSIC_BUS := "Music"
const SOUND_SFX_BUS_DB := 0.0
const SOUND_MUSIC_BUS_DB := 0.0
# SETTINGS > DISPLAY > AUDIO: VOLUME's choices (percent of full level; silence is SOUND OFF) and the first-run default.
# Match feel: 30 % (-10.5 dB on the Sfx bus; the demo played at 50 %). A level the player already saved is kept.
const SOUND_VOLUME_STEPS := [15, 30, 60, 100]
const SOUND_VOLUME_DEFAULT := 30
const SOUND_ON_DEFAULT := false           # Daniele (2026-09-30, 0.23.5): "default audio to muted even now that it works, both in game and music"
# AUDIO DIAG (branch audio-diag; audio_diag.gd, web/audio-diag.js): SETTINGS > TEST SOUND plays the game's capture chime
# through Sfx, then a raw beep on Godot's own AudioContext, then one on a fresh context, "gap_s" apart; the AUDIO readout
# rides in the telemetry once per session "telemetry_after_s" into it (and once after the first TEST).
const AUDIO_DIAG := {"gap_s": 0.6, "beep_s": 0.3, "beep_hz": 440.0, "beep_gain": 0.25,
		"telemetry_after_s": 60.0}
# --- end SOUND ---

# --- MUSIC (the soundtrack, music.gd: the spectate demo's slots and mix, branch sound-demo 912ee68, Daniele 2026-09-28) ---
# Cyberpunk Music Pack by SmellyCatCafe (smellycatcafe.itch.io; bought, "free and commercial projects, crediting
# appreciated"). The tracks are NOT in git (public repo): tools/copy_music.py copies the ones below into
# assets/audio/music/ before an import / export (BUILD-LOG sec10). Web (0.22.4): no .pck - the browser streams loose
# files beside index.html (web/music.js; copy_music.py --web), the phone set on phones (PerfProfile.is_phone). Slot -> its tracks (file names without .ogg). BATTLE is a playlist (the next track
# each time one ends or a match starts); a one-track slot loops with the playlist crossfade; VICTORY / DEFEAT are
# stingers - the track's first MUSIC_STINGER_LEN s, the last MUSIC_STINGER_FADE of them fading, cut into the file by
# tools/copy_music.py (it reads these numbers from here) - played once at the match's end.
const MUSIC_DIR := "res://assets/audio/music/"
const MUSIC_WEB_DIR := "music/"                  # web: the desktop set beside index.html (stereo 44.1 kHz, MUSIC_ENCODE_KBPS)
const MUSIC_WEB_DIR_PHONE := "music_phone/"      # web, phones: mono MUSIC_PHONE_HZ at MUSIC_PHONE_KBPS (Daniele 2026-09-29, A/B/C test)
const MUSIC_PHONE_HZ := 22050
const MUSIC_PHONE_KBPS := 40
# ALPHA 24 (Daniele 2026-10-12): Daniele's own Suno soundtrack ("Suno ..." names: Art/Audio/Suno/, tools/copy_music.py
# --encode-suno) replaces the pack where it exists - MENU (a playlist of his three), the battle chain BATTLE (calm) ->
# FIGHT -> LAST STAND (one tune, each a Suno cover of the one before, ~MUSIC_BPM). VERY LAST STAND and the stingers stay the
# pack's until his Suno ones come. A slot with more than one track is a playlist (the next track each time it starts).
const MUSIC_TRACKS := {"MENU": ["Suno Menu A", "Suno Menu B", "Suno Menu C"], "BATTLE": ["Suno Battle Calm"],
		"FIGHT": ["Suno Battle Fight"], "LAST STAND": ["Suno Last Stand"], "VERY LAST STAND": ["Boss Battle"],
		"VICTORY": ["Ending Theme (stinger)"], "DEFEAT": ["Game Over (stinger)"]}
# The battle chain plays one tune: moving between these slots starts the new track at the old one's position (snapped to
# the beat at MUSIC_BPM), so the music heats up instead of changing song.
const MUSIC_SYNC_SLOTS := ["BATTLE", "FIGHT", "LAST STAND"]
const MUSIC_BPM := 122.3                         # measured on the three Suno battle tracks (2026-10-12)
# BATTLE -> FIGHT follows the screen: the heat is the lines clashing + the lines pouring into a hostile platform (Music.heat). FIGHT
# smoothed over MUSIC_HEAT_TAU s (an attack pours in for a moment; a fight is a run of them). FIGHT after MUSIC_FIGHT_IN s
# at smoothed heat >= MUSIC_FIGHT_ON; back to BATTLE after MUSIC_FIGHT_OUT s at <= MUSIC_FIGHT_OFF; either way not before
# MUSIC_FIGHT_MIN s in the current one (no flip-flop). Crossfade MUSIC_XFADE_FIGHT s. (An AI FFA4 on M-30 runs at raw heat
# 0-4, mostly 1-2: measured 2026-10-12.)
const MUSIC_HEAT_TAU := 4.0
const MUSIC_FIGHT_ON := 1.5
const MUSIC_FIGHT_OFF := 0.7
const MUSIC_FIGHT_IN := 1.5
const MUSIC_FIGHT_OUT := 10.0
const MUSIC_FIGHT_MIN := 12.0
const MUSIC_XFADE_FIGHT := 2.0
const MUSIC_STINGERS := ["VICTORY", "DEFEAT"]    # played once, never looped
const MUSIC_STINGER_LEN := 7.0                   # s of the source track a stinger keeps (tools/copy_music.py) ...
const MUSIC_STINGER_FADE := 1.5                  # ... its last 1.5 s fading out
const MUSIC_ENCODE_KBPS := 80                    # tools/copy_music.py --encode: Vorbis bitrate for the web (the pack's own copy: 96)
# Crossfades (equal power), s: from silence, MENU <-> BATTLE, into (Very) Last Stand (the alarm leads), BATTLE track to
# track and a slot looping, into a stinger.
const MUSIC_XFADE_START := 0.5
const MUSIC_XFADE_PHASE := 1.5
const MUSIC_XFADE_LAST_STAND := 1.0
const MUSIC_XFADE_PLAYLIST := 2.0
const MUSIC_XFADE_STINGER := 0.4
# The mix: the demo heard the music at 0 dB against the SFX table (Rules.SOUND_VOL) under one master volume. The
# settings are separate now, so the Music bus sits MUSIC_LEVEL_DB under full: at the defaults (SOUND 30 %, MUSIC 60 %)
# the music is exactly where the demo put it against the sounds (30 % vs 60 %: -6 dB).
const MUSIC_LEVEL_DB := -6.0
# Ducking under the big cues (Sfx plays one of these: Music.duck): the music MUSIC_DUCK_DB down over MUSIC_DUCK_IN s,
# held MUSIC_DUCK_HOLD s after the last one, back up over MUSIC_DUCK_OUT s.
const MUSIC_DUCK_EVENTS := ["capture", "last_stand", "very_last_stand", "win"]
const MUSIC_DUCK_DB := -2.0
const MUSIC_DUCK_IN := 0.3
const MUSIC_DUCK_HOLD := 0.5
const MUSIC_DUCK_OUT := 0.8
# SETTINGS > DISPLAY > AUDIO (and PAUSE > SETTINGS): MUSIC ON / OFF and MUSIC VOLUME (percent), user://settings.cfg
# [audio] music_on_v3 / music_volume_v2. First run: ON (0.23.0; OFF 0.22.2-0.22.4), 30 % (0.22.4, Daniele: "default volume needs to be toned down"; was 60).
const MUSIC_VOLUME_STEPS := [15, 30, 60, 100]
const MUSIC_VOLUME_DEFAULT := 30
const MUSIC_ON_DEFAULT := false           # Daniele (2026-09-30): "for 23 put default audio as OFF (I'm remaking all music; we know it's plugged)" - MUTE / SETTINGS turn it on
const MUSIC_CREDIT := "Music: Cyberpunk Music Pack by SmellyCatCafe (smellycatcafe.itch.io)"
# --- end MUSIC ---

# --- MATCH FEEL (2026-09-28, Daniele's phone test; fx.gd, combat_fx.gd, hud.gd, sfx.gd, warmup.gd) ---
# Last Stand ring (Fx._last_stand_warning; "too in your face since we have already the alert tag"): the alert tag
# (HudOverlay's danger symbol + countdown) and the pulsing status line carry the warning; the ring is a thin, faint
# outline breathing slowly round the node that drops NEXT only, and only that node's decks blink.
static var ls_ring_loud := false         # debug: the old ring - thick, bright, blinking faster toward the drop, on every warned node
const LS_RING_ALPHA := 0.3               # the thin ring's peak opacity
const LS_RING_BREATHE := 2.4             # rad/s of its slow breath (0.6..1 of LS_RING_ALPHA; the next node's decks blink with it)
const LS_RING_R := 0.35                  # m beyond the platform radius
const LS_FRAGMENTS := 18                 # fall pieces a dropping node's decks break into (Fx._collapse; at least 1 a module; was 6 a module)
# Under attack (CombatFx._alarm; "we need an animation that shows when a building is under attack"): YOUR node while
# an enemy line pours in at its door - the rim on the side it comes from flickers red and short sparks jump there.
# On the platform's lip, never over the count badge (beside the node).
const ALARM_COLOR := Color("#ff3b30")
const ALARM_ARC := 0.34                  # fraction of the rim lit, centred on the attack's side
const ALARM_R := 1.2                     # m beyond the platform radius: the arc's outer edge (just outside the lip's bumpers)
const ALARM_INNER := 0.9                 # its inner edge, x its outer radius (a band ~0.7 m wide)
const ALARM_POWER := 1.5                 # your node's brightness (additive)
const ALARM_FLICKER := 3.5               # Hz: bright / dim steps while it pours in
const ALARM_DIM := 0.3                   # the dim step's brightness
const ALARM_HOLD := 0.6                  # s the cue fades out after the last unit poured in
const ALARM_SPARK_GAP := 0.45            # s between two spark bursts at one node (the throttle)
const ALARM_SPARKS := 7                  # sparks per burst
# Contest ring (CombatFx._progress, shaders/contest_ring.gdshader; "the ring should give me an idea" of how close the
# attack is, "no exact numbers"): the attacker's colour sweeps clockwise from the top of the ring over the share of the
# fight it is winning - attackers pouring in plus those within CONTEST_REACH m of the door, x the Sim's exchange rate,
# against the garrison left; 0 = holds, 1 = taken. Eased at CONTEST_EASE 1/s so it creeps, never jumps.
const CONTEST_REACH := 16.0
const CONTEST_EASE := 3.0
const CONTEST_TRACK := 0.28              # the garrison's (unswept) track brightness
const CONTEST_TICKS := 4                 # faint marks on the track (quarters; 0 = none)
# First-use hitches ("lags only on first time you send and first time you enter a tower"): Warmup draws every effect
# material once, tiny, at match start (behind the VERSUS card), so the GL shader compiles happen there.
const WARMUP_FRAMES := 3                 # frames the warm-up pieces stay drawn
# STAGED LOAD (0.23.4, Daniele 2026-09-30: "the vs screen should be the loading ... not the frozen deploy screen"): an online
# round's world is built a block per frame under the VERSUS card, each block's meshes (and the warm-up's pieces) revealed a few
# materials at a time. A frame slower than STAGED_LOAD_FRAME_MS halves the next reveal, one under a third of it doubles it;
# STAGED_LOAD_FIRST_GROUPS is where each block starts (main._staged_frame, Warmup).
const STAGED_LOAD_FRAME_MS := 60.0
const STAGED_LOAD_FIRST_GROUPS := 2
# ONLINE VERSUS (0.22.3, Daniele 2026-09-29: "every time you press DEPLOY you can see the map loading"): a room's round
# shows the VERSUS card too (VersusScreen.hold_online), from the launch until this client's world is built and warmed
# and the round runs - the host once the loading barrier passed (Net.started), a guest once its first snapshot is in -
# for at least VERSUS_ONLINE_MIN s so it reads as a screen, never a flash. After VERSUS_ONLINE_MAX s it goes anyway and
# the HUD's waiting text says what is still missing (a silent host: Net.HOST_GRACE).
const VERSUS_ONLINE_MIN := 2.5
const VERSUS_ONLINE_PREDRAW_FRAMES := 2     # frames the online VERSUS card is drawn before the map build starts (0.23.0)
const VERSUS_LOBBY_MAX := 45.0             # s a DEPLOY-raised VERSUS card waits for the launch before giving the lobby back (0.23.2)
const VERSUS_ONLINE_MAX := 20.0
# --- end MATCH FEEL ---
# --- VIEWPORT RULE (📱 foldables worker 2026-12-14; Daniele 12-14: "implement a fix for new foldable phones so its playable especially
# samsung one of the last 2 generations and in general some kind of rule that scales interface and map so its at least playable").
# ONE rule for every screen, read from the screen's size in CSS px (pt) only, never the brand; logic in scripts/view_fit.gd, the
# web overlay mirrors the three numbers marked JS in web/fullscreen-gate.js (tests/test_viewports.gd checks both agree):
#   1. TALL = height / width > VIEW_PORTRAIT_MAX -> "TURN YOUR PHONE SIDEWAYS" (a phone held upright). A book foldable's near-square
#      inner screen (~1.1 : 1, either way up) is NOT tall: it plays as it is held.
#   2. SMALL = width < VIEW_MIN_W_PT or height < VIEW_MIN_H_PT -> "SCREEN TOO SMALL - unfold your phone" (a flip phone's cover screen): below these the
#      HUD cannot stand at VIEW_HUD_K_MIN or the map's taps fall under VIEW_TAP_FLOOR_PT (measured: tests/test_viewports.gd).
#   3. Otherwise PLAY: the HUD (P1) scales by ONE factor k from the screen's SHORT side (UiKit.hud_k_for: 1.0 on phones 375-500 pt,
#      shrinking under 375, growing over 500 up to UiKit.HUD_K_MAX), clamped so the top row (bar + keys) fits the width and the
#      skill rail fits the height (ViewFit.hud_k); the optional AI screens hide when they would touch the keys. The map's start
#      camera (Board3) keeps its locked distance and only moves BACK when the start view would not fit the pit (ViewFit.board_dist),
#      so the reference phones are unchanged and nothing is ever cut off. Resize / fold / unfold re-applies all of it (main._on_resized).
const VIEW_PORTRAIT_MAX := 1.30          # JS: h / w above this = upright phone
const VIEW_MIN_W_PT := 600.0             # JS: narrower than this (CSS px) = too small to play
const VIEW_MIN_H_PT := 300.0             # JS: shorter than this (CSS px) = too small to play
const VIEW_TAP_FLOOR_PT := 33.0          # the phone-fit floor: the smallest node tap target a playable screen may give (pt)
const VIEW_HUD_K_MIN := 0.8              # = UiKit.HUD_K_MIN: the smallest HUD factor (keys 35 pt, plates 66 x 69 pt)
const VIEW_FIT_MARGIN := 0.98            # the start view may fill at most this share of the pit's width / height before the camera backs off
# --- end VIEWPORT RULE ---
