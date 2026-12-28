class_name TurningPoint
extends RefCounted
## The result screen's one line on what decided the match (Daniele 2026-12-28, PLAN-NEXT-1228 section 5: "love the idea"): counted from Sim.events,
## never a guess. Every fact is about the winner W and the beaten side L; its weight = its number / the number from which it stands out (NEED).
## The heaviest fact with a weight of 1 or more is the line, the first in the list on a tie; none = no line. An online guest receives the host's
## events with the last snapshot and the weights do not look at who reads, so both players get the same fact, each from their own side.

const LAST := 60.0                                    # s: "the last minute"
const NEED := {"minute": 3.0,                         # platforms L lost to W in the last minute and did not get back
		"behind": 3.0,                                # platforms L was ahead at its best moment before Collection Day
		"relay": 40.0, "own_relay": 40.0,             # units (shown) a relay threw off
		"fell": 60.0,                                 # units (shown) that walked off by themselves
		"skill": 40.0}                                # units (shown) one kind of skill killed
const SHARE := 0.2                                    # units must also be this share of everything L lost
const FIXED := {"launch": 2.0, "home": 1.0}           # facts without a number of their own
const HOME_EARLY := 30.0                              # s before the end: a home lost in the final rush is only the end itself


static func line(sim: Sim, viewer: String) -> String:
	var f := facts(sim, viewer)
	return "" if f.is_empty() else str(f[0]["text"])


static func facts(sim: Sim, viewer: String) -> Array:
	## Every fact that stands out, the heaviest first: {kind, value, weight, text}.
	if not sim.over or sim.winner == "":
		return []
	var w := sim.winner
	var won := sim.allied(w, viewer)
	var beaten := []                                   # you when you lost, else every rival
	for s in sim.factions.keys():
		if not sim.allied(str(s), w) and (won or str(s) == viewer):
			beaten.append(str(s))
	if beaten.is_empty():
		return []
	var end := sim.time
	var own := {}                                      # node -> seat, played through again from the homes
	for s in sim.homes:
		own[int(sim.homes[s])] = str(s)
	var taken := {}                                    # node -> true: W took it from L in the last minute
	var ahead := 0
	var ahead_t := 0.0
	var relay := {}                                    # kind of relay -> units W's shots threw off L
	var own_relay := 0.0
	var fell := 0.0
	var skill := {}                                    # skill -> units of L it killed
	var home_t := -1.0
	var w_home := false
	var score := {}                                    # QUOTA: side -> points, and how it stood before the last launch
	var before := {}
	var launch_t := -1.0
	var early := true                                  # before Collection Day: after it a platform leaves by scoring, not by being lost
	for e in sim.events:
		var t := float(e.get("t", 0.0))
		var seat := str(e.get("seat", ""))
		match str(e.get("type", "")):
			"last_stand":
				early = false
			"capture", "collapse":
				var id := int(e.get("node", -1))
				var from := str(e.get("from", ""))
				if e["type"] == "collapse":
					own.erase(id)
					continue
				own[id] = seat
				taken.erase(id)
				if from in beaten and sim.allied(seat, w):
					if t >= end - LAST:
						taken[id] = true
					if home_t < 0.0 and int(sim.homes.get(from, -1)) == id:
						home_t = t
				elif seat in beaten and int(sim.homes.get(seat, -1)) == id:
					home_t = -1.0                      # (won back)
				if int(sim.homes.get(w, -1)) == id and seat != w:
					w_home = true
				var d := 0
				for k in own:
					d += 1 if own[k] in beaten else (-1 if own[k] == w else 0)
				if early and d > ahead:
					ahead = d
					ahead_t = t
			"fall":
				if seat in beaten:
					var u := float(e.get("units", 0.0))
					var by := str(e.get("by", ""))
					if str(e.get("why", "")) == "relay":
						if by == seat:
							own_relay += u
						elif sim.allied(by, w):
							var n := int(e.get("relay", -1))
							var kind := str(sim.nodes[n]["relay"]) if n >= 0 and n < sim.nodes.size() else ""
							relay[kind] = float(relay.get(kind, 0.0)) + u
					elif str(e.get("why", "")) == "":
						fell += u
			"skill_end", "meltdown":
				var u := float(e.get("kills", e.get("killed", 0.0)))
				if u > 0.0 and sim.allied(seat, w):
					var id := "core_meltdown" if e["type"] == "meltdown" else str(e.get("id", ""))
					skill[id] = float(skill.get(id, 0.0)) + u
			"launch":
				if t > launch_t:
					before = score.duplicate()
					launch_t = t
				if seat != "":
					score[seat] = int(score.get(seat, 0)) + int(e.get("points", 0))
	var lost := 0.0
	for s in beaten:
		lost += float(sim.combat_losses.get(s, 0.0)) + float(sim.fall_losses.get(s, 0.0))
	var out := []
	var add := func(kind: String, value: float, mine: String, theirs: String) -> void:
		var weight: float = FIXED[kind] if FIXED.has(kind) else value / float(NEED[kind])
		if weight >= 1.0:
			out.append({"kind": kind, "value": value, "weight": weight, "text": theirs if won else mine})
	var units := func(kind: String, u: float, mine: String, theirs: String) -> void:
		if u >= lost * SHARE:
			add.call(kind, float(Rules.shown(u)), mine % Rules.shown(u), theirs % Rules.shown(u))
	if not before.is_empty() and sim.last_stand_active and str(sim.end_reason) in ["quota", "time"]:   # (a knockout is not decided by points)
		var best := func(s: Dictionary) -> int: return beaten.map(func(b): return int(s.get(b, 0))).max()
		if int(before.get(w, 0)) <= best.call(before) and int(score.get(w, 0)) > best.call(score):
			add.call("launch", 0.0, "The last launch cost you the lead.", "The last launch gave you the lead.")
	add.call("minute", float(taken.size()), "You lost %d platforms in the last minute." % taken.size(), "You took %d platforms in the last minute." % taken.size())
	for k in relay:
		var name := "rotor" if k == "rotation" else "relay"
		units.call("relay", relay[k], "The rival's " + name + " threw %d of your units off.", "Your " + name + " threw %d rival units off.")
	units.call("own_relay", own_relay, "Your own relay threw %d of your units off.", "The rival's own relay threw off %d of its units.")
	for k in skill:
		var name := str((Rules.SKILLS.get(k, {}) as Dictionary).get("name", ""))
		if name != "":
			units.call("skill", skill[k], "The rival's " + name + " killed %d of your units.", "Your " + name + " killed %d rival units.")
	units.call("fell", fell, "%d of your units fell off the bridges.", "%d rival units fell off the bridges.")
	add.call("behind", float(ahead), "You were %d platforms ahead at %s." % [ahead, _clock(ahead_t)], "You came back from %d platforms behind." % ahead)
	if home_t >= 0.0 and end - home_t >= HOME_EARLY and not w_home:
		add.call("home", 0.0, "You lost your home at %s." % _clock(home_t), "You took the rival's home at %s." % _clock(home_t))
	var order := range(out.size())
	order.sort_custom(func(a, b): return out[a]["weight"] > out[b]["weight"] if out[a]["weight"] != out[b]["weight"] else a < b)
	return order.map(func(i): return out[i])


static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
