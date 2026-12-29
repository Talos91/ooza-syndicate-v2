extends SceneTree
## SOUND PASS: the event log of a real match, for the offline listening sample (tools/sound/mix.py). Headless, no sound, no view:
##   Godot --headless --path . --script res://tests/sound_log.gd -- [map=X-02-rotor-medium] [lvl=Veteran] [seed=1] [until=330] out=<file.jsonl>
## Every seat is the AI; the listener is seat A. One JSON line per thing a player could hear, read from the sim's events and
## states only (what Sfx reads in the game), with "side": mine / theirs / none, seen from seat A.

const ME := "A"
var _f: FileAccess
var _sim: Sim


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with(key + "="):
			return str(a).substr(key.length() + 1)
	return fallback


func _side(seat: String) -> String:
	return "none" if seat == "" else ("mine" if _sim.allied(seat, ME) else "theirs")


func _log(e: String, d := {}) -> void:
	d["t"] = snappedf(_sim.time, 0.001)
	d["e"] = e
	_f.store_line(JSON.stringify(d))


func _on_going_deck(n: Dictionary) -> bool:
	## One of my lines has bodies on a deck this relay is about to take away.
	var full: bool = int(n["relay_pending"]) == int(n["relay_index"])
	for i in _sim.controlled_edges(n["id"]):
		if not _sim._edge_open_at(i, int(n["relay_index"])) or (_sim._edge_open_at(i, int(n["relay_pending"])) and not full):
			continue
		for h in _sim.hordes:
			if _sim.allied(str(h["owner"]), ME):
				for sp in h["spans"]:
					if int(sp["edge"]) == i and _sim._overlap(h, sp["s0"], sp["s1"]) > 0.0:
						return true
	return false


func _run() -> void:
	_f = FileAccess.open(_arg("out", "user://sound_log.jsonl"), FileAccess.WRITE)
	var m := MapBuilder.load_map("res://maps4/%s.json" % _arg("map", "X-02-rotor-medium"))
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	Rules.abilities_on = true
	_sim = Sim.new()
	_sim.setup(m, MapBuilder.layout(m), seats, {}, int(_arg("seed", "1")))
	var ais := []
	for seat in seats.values():
		ais.append(SeatAI.new(seat, 2.5, _arg("lvl", "Veteran")))
	var until := float(_arg("until", "330"))
	var dt := 1.0 / 30.0
	var lines := {}                 # hid -> [state, s, L, hostile, side]
	var owners := {}
	var builds := {}
	var rockets := {}               # rocket id -> side of the one who fired
	var laser := {}                 # node -> [burst, cd]
	var ready := {}
	var building := {}
	for n in _sim.nodes:
		owners[n["id"]] = str(n["owner"])
		builds[n["id"]] = [str(n["structure"]), int(n["tier"])]
	while not _sim.over and _sim.time < until:
		for ai in ais:
			ai.think(_sim, dt)
		_sim.step(dt)
		var gone := {}
		var fell := false
		for ev in _sim.fx_events:
			var ty := str(ev.get("type", ""))
			if ty in ["recall", "ghost_end"]:
				gone[int(ev.get("hid", -1))] = true
			fell = fell or ty in ["fall", "fling"]
			if ev.has("private") and str(ev["private"]) != ME:
				continue
			var d := {}
			if ev.has("seat"):
				d["side"] = _side(str(ev["seat"]))
			if ev.has("id"):
				d["id"] = str(ev["id"])
			if ev.has("back"):
				d["back"] = bool(ev["back"])
			if ev.has("node") and typeof(ev["node"]) in [TYPE_INT, TYPE_FLOAT]:
				var n: Dictionary = _sim.nodes[int(ev["node"])]
				d["node"] = int(ev["node"])
				d["was"] = _side(str(owners.get(n["id"], "")))
				d["own"] = _side(str(n["owner"]))
				d["kind"] = str(n["relay"])
				if ty == "relay_warning":
					d["by"] = _side(str(n.get("relay_by", "")))
					d["under_me"] = _on_going_deck(n)
				if ty == "build_done":
					var b: Array = builds[n["id"]]
					d["up"] = str(b[0]) == str(n["structure"]) and int(n["tier"]) > int(b[1])
			_log(ty, d)
		_sim.fx_events.clear()
		var now := {}
		for h in _sim.hordes:
			var to := int(h.get("target", -1))
			if to >= 0 and str(h["state"]) == "absorb":
				to = _sim.pours_at(h)
			var tn: Dictionary = _sim.nodes[to] if to >= 0 else {}
			var hostile: bool = str(h["state"]) == "absorb" and float(h["units"]) > 0.0 and not tn.is_empty() \
					and not _sim.collapsed.get(tn["id"], false) and not _sim.allied(str(tn["owner"]), str(h["owner"]))
			var was: Array = lines.get(h["id"], [])
			var side := _side(str(h["owner"]))
			var at_me: bool = not tn.is_empty() and _side(str(tn["owner"])) == "mine"
			if was.is_empty():
				_log("send", {"side": side, "at_me": at_me})
			elif (str(h["state"]) == "fight" and str(was[0]) != "fight") or (hostile and not bool(was[3])):
				_log("fight", {"side": side, "at_me": at_me, "door": hostile, "node": to})
			now[h["id"]] = [str(h["state"]), float(h["s"]), float(h["L"]), hostile, side]
		for id in lines:
			var w: Array = lines[id]
			if not now.has(id) and not gone.has(id) and (str(w[0]) == "fight" or (str(w[0]) == "move" and float(w[1]) < float(w[2]) - 1.0 and not fell)):
				_log("hit", {"side": w[4]})
		lines = now
		var air := {}
		for r in _sim.rockets:
			air[r["id"]] = _side(str(r["seat"]))
			if not rockets.has(r["id"]):
				_log("rocket", {"side": air[r["id"]], "node": int(r["node"]), "in": snappedf(float(r["t0"]) - _sim.time, 0.001)})
		for id in rockets:
			if not air.has(id):
				_log("rocket_hit", {"side": rockets[id]})
		rockets = air
		for n in _sim.nodes:
			var id: int = n["id"]
			var side := _side(str(n["owner"]))
			if str(n["structure"]) == "laser":
				var l: Array = laser.get(id, [0.0, 0.0])
				if float(l[1]) > 0.8 and float(n["cannon_cd"]) <= 0.8:
					_log("laser_charge", {"side": side, "node": id})
				if float(l[1]) > 0.0 and float(n["cannon_cd"]) <= 0.0:
					_log("laser_ready", {"side": side, "node": id})
				laser[id] = [float(n["cannon_burst"]), float(n["cannon_cd"])]
			if str(n["build_kind"]) != "" and not building.get(id, false):
				_log("build_start", {"side": side, "node": id})
			building[id] = str(n["build_kind"]) != ""
			owners[id] = str(n["owner"])
			builds[id] = [str(n["structure"]), int(n["tier"])]
		for slot in ["active", "map", "ultimate"]:
			var ok: bool = _sim.charge(ME) >= 1.0 if slot == "ultimate" else float(_sim.skill_cd.get(ME, {}).get(slot, 1.0)) <= 0.0
			if ok and ready.get(slot, false) == false:
				_log("ready", {"slot": slot, "side": "mine"})
			ready[slot] = ok
	if _sim.over:
		_log("end", {"side": _side(str(_sim.winner))})
	_f.close()
	print("sound_log: %s seed %s, %.0f s, over %s, winner '%s'" % [_arg("map", "X-02"), _arg("seed", "1"), _sim.time, _sim.over, _sim.winner])
	quit(0)
