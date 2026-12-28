extends Sim
## The Gooket as it was before 2026-12-28 (9c9160d1), for old-against-new measurements only: a salvo on the nearest line, close together, a hit
## pulls the line's front back or splits it. Never used by the game.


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
	var targets := _hordes_in_range(n, gat_reach())
	if targets.is_empty():
		return
	var c: Vector3 = n["pos"]
	targets.sort_custom(func(a, b):
		var da := _body_dist2(a, c)
		var db := _body_dist2(b, c)
		return int(a["id"]) < int(b["id"]) if da == db else da < db)
	var tubes := rocket_count(n)
	var k := 0
	for h in targets:
		var mult := _cannon_mult(h)
		if mult <= 0.0:
			continue
		var need: float = h["units"]                      # what the rockets already in the air will not have taken
		for r in rockets:
			if int(r["hid"]) == int(h["id"]) and str(r["seat"]) == str(n["owner"]):
				need -= float(r["load"]) * mult
		var slot := 0
		while k < tubes and need > 0.0001 and float(n["units"]) + 0.0001 >= price:
			n["units"] = maxf(0.0, float(n["units"]) - price)
			var t0 := time + k * Rules.GAT_ROCKET_STAGGER
			rockets.append({"id": _next_rocket, "node": n["id"], "seat": n["owner"], "tier": clampi(int(n["tier"]), 1, 3), "hid": h["id"],
					"slot": slot, "tube": k, "load": kills, "t0": t0, "land": t0 + Rules.GAT_ROCKET_FLIGHT, "at": _aim_old(n, h, kills, slot)})
			_next_rocket += 1
			need -= kills * mult
			slot += 1
			k += 1
	if k == 0:
		return
	n["cannon_cd"] = Rules.GAT_SALVO_S + minf(0.0, float(n["cannon_cd"]))
	n["shot"] = {"t": time, "target_horde": int(rockets[-k]["hid"]), "kills": 0.0, "pos": rockets[-k]["at"], "trickle": false}


func _step_rockets() -> void:
	## Rockets in the air follow their line; at its landing time each one hits every enemy line in its circle.
	for r in rockets.duplicate():
		var h := _horde(int(r["hid"]))
		if h.is_empty() or h["units"] <= 0.0:
			r["hid"] = -1                                 # target gone: it falls where the line last was
		else:
			var ahead := 0                             # the salvo's earlier rockets still in the air on this line
			for q in rockets:
				if int(q["hid"]) == int(r["hid"]) and int(q["node"]) == int(r["node"]) and int(q["id"]) < int(r["id"]):
					ahead += 1
			r["at"] = _aim_old(nodes[int(r["node"])], h, float(r["load"]), ahead)
		if time >= float(r["land"]) - 0.0001:
			rockets.erase(r)
			_rocket_land(r)


func _rocket_kill(r: Dictionary, h: Dictionary, want: float) -> float:
	## Up to `want` units of this line die, all of them bodies standing in the rocket's circle; nothing of the line outside it
	## (Daniele, 2026-12-26, as the laser). Returns the units killed.
	if want <= 0.0:
		return 0.0
	var at: Vector3 = r["at"]
	var rad: float = Rules.GAT_ROCKET_RADIUS
	var length := chain_length(h)
	var kill: float
	if length < 0.05:                                  # a line just leaving its door: all in one spot
		if (sample(h, h["s"])[0] as Vector3).distance_to(at) > rad:
			return 0.0
		kill = minf(want, h["units"])
		_cut_front(h, kill)
		_bodies.erase(h["id"])
	else:
		var blast := _near_stretch(h, 0.0, INF, at, rad)
		if blast.is_empty():
			return 0.0
		var head: Vector3 = sample(h, h["s"])[0]
		var tail: Vector3 = sample(h, h["s"] - length)[0]
		kill = _kill_stretch(h, blast, want, head.distance_squared_to(at) <= tail.distance_squared_to(at) + 0.01)[0]
	if not h.get("decoy", false):
		combat_losses[h["owner"]] = combat_losses.get(h["owner"], 0.0) + kill
		_credit(r["seat"], h["owner"], kill)
	if h["units"] <= 0.0001:
		_kill_horde(h, "machinegoon")
	return kill


func _aim_old(n: Dictionary, h: Dictionary, kills: float, ahead: int) -> Vector3:
	## Where a rocket following this line would land now: the middle of the stretch it will kill, from the line's end nearest the
	## battery, behind the stretches of the `ahead` rockets landing before it;
	## a line only passing by is hit at its nearest point.
	var length := chain_length(h)
	var head := _hit_head(n, h)
	var c: Vector3 = n["pos"]
	var end: Vector3 = sample(h, h["s"] if head else h["s"] - length)[0]
	if end.distance_to(c) > gat_reach():
		return sample(h, _body_nearest_s(h, c))[0]
	var part: float = minf(kills * length / maxf(float(h["units"]), 0.001), length)
	var off: float = minf(part * (ahead + 0.5), length - part * 0.5)
	return sample(h, h["s"] - off if head else h["s"] - length + off)[0]
