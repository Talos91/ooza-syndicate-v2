extends SceneTree
## NO NODE IS EVER LEFT ISOLATED (Daniele 2026-12-17: "nodes need to never remain unaccessible (except temporarily if bridges
## collapse)"). At every moment every standing node - relays included - can be reached from every other one over decks that are
## open in the relays' resting states. Not counted: a deck an ability brought down (it must come back), a relay's own motion.
## "Reachable once somebody fires a relay" does NOT count. Reads only the map's decks and states; shares no code with
## Sim's own guard (Sim.relay_cut / _loose).
##   1 STATES  every offered map: every combination of resting states the relays can reach by being fired (from the start state,
##             through Sim._fire_relay_by: the owner's tap, Hijack and Blitz all end there).
##   2 LAST STAND  every map x SEEDS: relays taken, fired, hijacked, stripped and lost at random through both Last Stands; the
##             board is whole after every step, and after every launch in every combination still reachable. The match ends on time.
##   3 MATCHES  every map x MATCHES full AI matches (Expert), checked every step.
##   4 DECKS DOWN  Wreck / Tremor / Snip on every deck they can take, before and during the Last Stand: it always comes back.
##   5 HELD    a relay whose next state would cut a node off: the owner's tap, Hijack and Blitz are refused with the reason, the
##             card says HELD, and it fires again once another relay makes it safe.
##   Godot --headless --path . --script res://tests/test_connectivity.gd [-- seeds=N matches=N maps=Y-06,Z-03 table=1 part=1,2]
## Exit code 0 = all passed.

var failures := 0
var checks := 0
var SEEDS := 12
var MATCHES := 1
var ONLY := []
var PARTS := ["1", "2", "3", "4", "5"]
var TABLE := false
var found := {}                                        # code -> {cause line: count}


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if failures <= 200:
			print("FAIL  " + what)


func note(code: String, line: String) -> void:
	if not found.has(code):
		found[code] = {}
	found[code][line] = int(found[code].get(line, 0)) + 1


func _initialize() -> void:
	_run.call_deferred()


# ------------------------------------------------------------------ the strict test, from the decks alone
static func rest_of(sim: Sim) -> Dictionary:
	## relay id -> the state it rests in (a relay in motion: the state it moves to; a warning: the state it is still in).
	var out := {}
	for n in sim.nodes:
		if n["relay"] != "" and not sim.relay_states(n).is_empty():
			out[n["id"]] = int(n["relay_home"]) if int(n.get("relay_home", -1)) >= 0 else int(n["relay_index"])   # (12-28: a switch out for a moment comes back)
	return out


static func cut_off(sim: Sim, rest: Dictionary) -> Array:
	## The standing nodes outside the biggest connected piece, with the relays resting as in `rest` ([] = whole).
	var standing := []
	for n in sim.nodes:
		if not sim.collapsed.get(n["id"], false) and n["node_kind"] != "junction":
			standing.append(n["id"])
	var label := {}
	for n in sim.nodes:
		label[n["id"]] = n["id"]
	var changed := true
	while changed:
		changed = false
		for i in range(sim.edges.size()):
			var e: Dictionary = sim.edges[i]
			var a: int = e["a"]
			var b: int = e["b"]
			if label[a] == label[b] or sim.collapsed.get(a, false) or sim.collapsed.get(b, false):
				continue
			if e["retracts"] or str(e["state"]) != "" or str(e.get("proto", "")) != "":
				if not sim._edge_open_at(i, int(rest.get(sim.edge_controller.get(i, -1), 0))):
					continue
			var lo: int = mini(label[a], label[b])
			label[a] = lo
			label[b] = lo
			changed = true
	var size := {}
	for id in standing:
		size[label[id]] = int(size.get(label[id], 0)) + 1
	var best := -1
	for k in size:
		if best < 0 or size[k] > size[best]:
			best = k
	return standing.filter(func(id): return label[id] != best)


static func state_text(sim: Sim, rest: Dictionary) -> String:
	var out := []
	for id in rest:
		if not sim.collapsed.get(id, false):
			out.append("%d %s:%s" % [id, sim.nodes[id]["relay"], sim.relay_state_key(sim.nodes[id], rest[id])])
	return ", ".join(out)


func reachable_rests(sim: Sim) -> Array:
	## Every combination of resting states the standing relays can be fired into from here, each through the sim's own
	## Sim._fire_relay_by. The sim is put back as it was.
	var ids := []
	for n in sim.nodes:
		if n["relay"] != "" and not sim.collapsed.get(n["id"], false) and sim.relay_states(n).size() > 1 and not sim.relay_fixed(n["id"]) \
				and not Rules.is_proto(n["relay"]):
			ids.append(n["id"])
	var keys := ["relay_index", "relay_phase", "relay_cd", "relay_t", "relay_pending", "owner", "moving_edges", "relay_home"]
	var saved := {}
	for id in ids:
		saved[id] = {}
		for k in keys:
			saved[id][k] = sim.nodes[id].get(k)
	var ev := sim.events.size()
	var fx := sim.fx_events.size()
	var start := rest_of(sim)
	var seen := {str(start): start}
	var open := [start]
	while not open.is_empty():
		var cur: Dictionary = open.pop_back()
		for id in ids:
			for k in ids:
				var n: Dictionary = sim.nodes[k]
				n["relay_index"] = cur[k]
				n["relay_phase"] = ""
				n["relay_cd"] = 0.0
				n["moving_edges"] = []
				n["relay_home"] = -1
			if not sim._fire_relay_by(sim.nodes[id], "A"):
				continue
			var nxt: Dictionary = cur.duplicate()
			var home := int(sim.nodes[id].get("relay_home", -1))   # (12-28: a switch out for a moment comes back by itself: it rests at home)
			nxt[id] = home if home >= 0 else int(sim.nodes[id]["relay_pending"])
			if not seen.has(str(nxt)):
				seen[str(nxt)] = nxt
				open.append(nxt)
	for id in ids:
		for k in keys:
			sim.nodes[id][k] = saved[id][k]
	sim.events.resize(ev)
	sim.fx_events.resize(fx)
	return seen.values()


func _load(path: String, seed: int) -> Sim:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"][m["modes"][0]]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "null", "B": "ember"}, seed)
	return sim


# ------------------------------------------------------------------ 1
func _states(code: String, path: String) -> void:
	var sim := _load(path, 1)
	check(cut_off(sim, rest_of(sim)).is_empty(), "%s: whole at the start" % code)
	var rests := reachable_rests(sim)
	for r in rests:
		var cut := cut_off(sim, r)
		check(cut.is_empty(), "%s: node %s cut off with the relays at [%s]" % [code, str(cut), state_text(sim, r)])
		if not cut.is_empty():
			note(code, "before Last Stand: %s cut off at [%s]" % [str(cut), state_text(sim, r)])
	var all := 1
	var stuck := []
	for n in sim.nodes:
		if n["relay"] == "" or Rules.is_proto(n["relay"]) or sim.relay_states(n).size() < 2 or sim.relay_fixed(n["id"]):
			continue
		all *= sim.relay_states(n).size()
		var used := {}
		for r in rests:
			used[r[n["id"]]] = true
		if used.size() < sim.relay_states(n).size():
			stuck.append(n["id"])
	check(stuck.is_empty(), "%s: every relay can still reach each of its states at some moment (stuck: %s)" % [code, str(stuck)])
	if TABLE:
		print("STATES  %s  %d of %d combinations reachable" % [code, rests.size(), all])


# ------------------------------------------------------------------ 2
func _meddle(sim: Sim, rng: RandomNumberGenerator) -> void:
	## What a match can do to relays: taken by either seat, lost to neutral, stripped of their structure, fired by the owner
	## (two in the same tick too), fired by a rival (Hijack / Blitz).
	for n in sim.nodes:
		if n["relay"] == "" or sim.collapsed.get(n["id"], false):
			continue
		var roll := rng.randf()
		if roll < 0.10:
			n["owner"] = ["A", "B", ""][rng.randi_range(0, 2)]
		elif roll < 0.12:
			n["structure"] = ""
		elif roll < 0.50:
			if n["owner"] != "":
				sim.fire_relay(n["id"])
			else:
				sim._fire_relay_by(n, "B")


func _watch(sim: Sim, code: String, what: String, bad: Array) -> void:
	if sim.over:
		return
	var cut := cut_off(sim, rest_of(sim))
	if not cut.is_empty():
		var phase := "Very Last Stand" if sim.very_last_stand_active else ("Last Stand" if sim.last_stand_active else "before Last Stand")
		note(code, "%s: %s cut off (relay states / launches in play)" % [phase, str(cut)])
		if bad.is_empty():
			bad.append("t %.1f %s: %s cut off at [%s], launched %s" % [sim.time, what, str(cut), state_text(sim, rest_of(sim)), str(sim.collapsed.keys())])


var _rested := 0
var _ended := {}
var _fallen_relays := 0


func _last_stand(code: String, path: String, seed: int, meddle: bool) -> void:
	var sim := _load(path, seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13
	for n in sim.nodes:                                   # both sides hold their half to the end: every platform launches
		if n["node_kind"] == "junction":
			continue
		var da: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["A"]]["pos"])
		var db: float = (n["pos"] as Vector3).distance_to(sim.nodes[sim.homes["B"]]["pos"])
		n["owner"] = "A" if da < db - 0.01 or (absf(da - db) <= 0.01 and n["id"] % 2 == 0) else "B"
		n["units"] = 40.0
	var bad := []
	var seen := 0
	sim.time = Rules.LAST_STAND_TIME - 12.0
	var guard := 0
	while not sim.over and guard < 4000:
		guard += 1
		if meddle and guard % 4 == 0:
			_meddle(sim, rng)
		sim.quota.clear()                                 # (no early end on points: the sweep wants every launch)
		sim.step(0.25)
		_watch(sim, code, "seed %d" % seed, bad)
		if sim.collapsed.size() != seen:
			seen = sim.collapsed.size()
			if sim.over:
				break
			for r in reachable_rests(sim):
				_rested += 1
				var cut := cut_off(sim, r)
				if not cut.is_empty():
					note(code, "%s: %s cut off once a relay moves" % ["Very Last Stand" if sim.very_last_stand_active else "Last Stand", str(cut)])
					if bad.is_empty():
						bad.append("t %.1f seed %d: %s cut off if the relays go to [%s], launched %s" % [sim.time, seed, str(cut), state_text(sim, r), str(sim.collapsed.keys())])
	check(bad.is_empty(), "%s %s" % [code, "" if bad.is_empty() else bad[0]])
	check(sim.over and sim.time <= Rules.MATCH_HARD_END + 0.5, "%s seed %d: over by the hard end (t %.1f)" % [code, seed, sim.time])
	for n in sim.nodes:
		if n["node_kind"] == "relay" and sim.collapsed.get(n["id"], false):
			_fallen_relays += 1
	var why := str(sim.quota_reason) if sim.end_reason == "quota" else str(sim.end_reason)
	_ended[why] = int(_ended.get(why, 0)) + 1
	if why == "final":
		check(sim.quota_left() == 0, "%s seed %d: the last platform launched too" % [code, seed])


# ------------------------------------------------------------------ 3
func _match(code: String, path: String, seed: int) -> void:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"][m["modes"][0]]:
		seats[int(s["node"])] = s["seat"]
	var f := ["vex", "null", "bloom", "ember", "solar"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": f[seed % 5], "B": f[(seed / 5 + seed + 1) % 5]}, seed)
	var ais := {}
	for s in ["A", "B"]:
		ais[s] = SeatAI.new(s, 2.5, "Expert")
	var bad := []
	var tried := 0
	while not sim.over and sim.time < Rules.MATCH_HARD_END + 5.0:
		sim.step(0.1)
		for s in ais:
			if not sim.is_out(s):
				ais[s].think(sim, 0.1)
		_watch(sim, code, "AI match seed %d" % seed, bad)
	for e in sim.events:
		if e["type"] == "relay_fired":
			tried += 1
	check(bad.is_empty(), "%s %s" % [code, "" if bad.is_empty() else bad[0]])
	check(not "relay_refused" in sim or sim.get("relay_refused").is_empty(), "%s AI match seed %d: the AI never fires a held relay (%s)" % [code, seed, str(sim.get("relay_refused"))])
	check(sim.over and sim.time <= Rules.MATCH_HARD_END + 0.5, "%s AI match seed %d: over by the hard end (t %.1f)" % [code, seed, sim.time])
	if TABLE:
		print("MATCH  %s seed %d  %.0f s  %s  relays fired %d" % [code, seed, sim.time, sim.end_reason, tried])


# ------------------------------------------------------------------ 4
func _decks_down(code: String, path: String) -> void:
	for when in [60.0, Rules.LAST_STAND_TIME + 5.0]:
		for id in ["demolish", "quake", "sever"]:
			var sim := _load(path, 3)
			sim.time = when if when < Rules.LAST_STAND_TIME else Rules.LAST_STAND_TIME - 1.0
			while sim.time < when:
				sim.step(0.25)
			var hit := []
			for ei in range(sim.edges.size()):
				if sim._deck_ok(ei):
					hit.append(ei)
					sim._add_effect(id, "A", "edge", ei, float(Rules.SKILLS[id].get("warn", 1.0)), {"phase": "warning"})
			var went := 0
			var t_end: float = sim.time + float(Rules.SKILLS[id].get("warn", 1.0)) + float(Rules.SKILLS[id]["down"]) + 2.0
			while sim.time < t_end and not sim.over:
				sim.step(0.25)
				went = maxi(went, sim.demolished.size())
			check(went > 0, "%s %s at %.0f s took decks down" % [code, id, when])
			check(sim.demolished.is_empty(), "%s %s at %.0f s: every deck came back (still down %s)" % [code, id, when, str(sim.demolished)])
			for ei in hit:
				var e: Dictionary = sim.edges[ei]
				if not e["retracts"] and str(e["state"]) == "" and sim._deck_ok(ei):
					check(sim.is_edge_open(ei), "%s deck %d open again after %s" % [code, ei, id])


# ------------------------------------------------------------------ 5
func _held() -> void:
	## On the EARLIER Y-06 (mirror; the pool's until 2026-12-24), kept as a fixture: its relays 2 and 10 together would cut 2 and 5
	## off. The diagonal Y-06 of the pool has no such state (part 1 walks them all).
	var sim := _load("res://tests/fixtures/Y-06-strait-2-mirror.json", 1)
	if not sim.has_method("relay_cut"):
		check(false, "a relay that would cut a node off is refused")
		return
	for id in [2, 10]:
		sim.nodes[id]["owner"] = "A"
	check(sim.fire_relay(2), "Y-06 mirror: relay 2 retracts")
	check(not sim.fire_relay(10), "Y-06 mirror: relay 10 is refused while 2 is still warning (both in would cut 2 and 5 off)")
	for k in range(12):
		sim.step(0.25)
	check(sim.relay_held(10) and not sim.fire_relay(10) and sim.nodes[10]["relay_phase"] == "", "Y-06 mirror: relay 10 is held once 2 is in")
	sim.nodes[2]["relay_cd"] = 0.0
	check(not sim.relay_held(2), "Y-06 mirror: relay 2 itself may go back out")
	check(sim._target_check("B", "relay_hack", [10, "fire"]) == Sim.RELAY_CUT_WHY, "Y-06 mirror: Hijack is told why")
	check(sim._target_check("B", "relay_hack", [10, "jam"]) == "", "Y-06 mirror: Hijack may still jam it")
	check(sim._check_overdrive_fire("B", 10) == Sim.RELAY_CUT_WHY, "Y-06 mirror: Blitz is told why")
	check(sim.fire_relay(2), "Y-06 mirror: relay 2 goes back out")
	for k in range(12):
		sim.step(0.25)
	check(not sim.relay_held(10) and sim.fire_relay(10), "Y-06 mirror: relay 10 fires again")


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			SEEDS = int(a.substr(6))
		elif a.begins_with("matches="):
			MATCHES = int(a.substr(8))
		elif a.begins_with("maps="):
			ONLY = Array(a.substr(5).split(","))
		elif a.begins_with("part="):
			PARTS = Array(a.substr(5).split(","))
		elif a == "table=1":
			TABLE = true
	Rules.quota = true                                  # the 3.0 defaults (test_rules3._rules3)
	Rules.JOINTS = true
	Rules.RELAY_SET = true
	var maps := 0
	for path in MapPool.all():
		var code: String = str(path).get_file().substr(0, 4)
		if not code in MapPool.POOL3 or (not ONLY.is_empty() and not code in ONLY):
			continue
		maps += 1
		if "1" in PARTS:
			_states(code, path)
		if "2" in PARTS:
			for seed in range(1, SEEDS + 1):
				_last_stand(code, path, seed, seed % 3 != 0)     # every third seed: nobody touches a relay
		if "3" in PARTS:
			for seed in range(1, MATCHES + 1):
				_match(code, path, seed * 31 + maps)
		if "4" in PARTS:
			_decks_down(code, path)
	if "5" in PARTS:
		_held()
	check(maps == (MapPool.POOL3.size() if ONLY.is_empty() else ONLY.size()), "every offered map swept (%d)" % maps)
	for code in found:
		for line in found[code]:
			print("CUT  %s  %s  x%d" % [code, line, found[code][line]])
	print("INFO  %d maps; %d relay combinations checked after launches; Last Stand runs ended %s; relays gone with the platform that held them %d"
			% [maps, _rested, str(_ended), _fallen_relays])
	print("%d checks, %d failed" % [checks, failures])
	print("ALL PASSED" if failures == 0 else "FAILURES")
	quit(0 if failures == 0 else 1)
