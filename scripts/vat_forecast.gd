extends RefCounted
## THE NUMBER FOLLOWS THE UNITS (Daniele 2026-12-31: "the numbers on screen seem to be delayed"). VIEW ONLY: units jump into a vat up to
## 2.2 s before the sim counts them (UnitDoors: "e"). What the vat holds once the bodies that are already in have been counted, worked out
## with the sim's own exchange (Sim._arrive / _land_classic), read only. The same offline, for a host and for a guest.

const HOLDS := 2.0                    # s of the defender's production a capture must outlast before it is shown early (else it could flip back)


static func of(sim: Sim, n: Dictionary, ahead: Dictionary) -> Dictionary:
	## {"owner", "units"} of node n with the units of `ahead` (UnitView: line id -> units in, not counted) landed in it.
	var owner: String = n["owner"]
	var units := float(n["units"])
	if ahead.is_empty() or sim.over or sim.collapsed.get(n["id"], false):
		return {"owner": owner, "units": units}
	var armed := 1.0 if owner == "" else sim.garrison_div(n)
	var spare := maxf(Rules.SCALE * 0.5, sim.production(n) * HOLDS) if owner != "" else 0.0
	for h in sim.hordes:
		var x := float(ahead.get(h["id"], 0.0))
		if x <= 0.0 or int(h["target"]) != int(n["id"]) or h.get("decoy", false) or h.has("portal"):
			continue
		if h["owner"] == owner:
			units += x
			continue
		var r := ratio(sim, n, h, owner, armed)
		if units > x * r:
			units -= x * r
			continue
		var left := x - units / r
		units = 0.0
		if left > spare:                              # it falls: the rest of them hold it
			owner = h["owner"]
			units = left
			armed = 1.0
			spare = 0.0
	return {"owner": owner, "units": units}


static func ratio(sim: Sim, n: Dictionary, h: Dictionary, owner: String, armed: float) -> float:
	## Defenders one unit of line h takes with it at node n.
	var seat: String = h["owner"]
	var att := sim.attack_of(seat) * (sim.tilt_mult(h, n) if h.has("tilt_by") else 1.0)
	var kill := att / (sim.stat(owner, "health") * sim.stat(owner, "garrison") * armed)
	var cost := (sim.attack_of(owner) if owner != "" else 1.0) / sim.stat(seat, "health")
	return maxf(kill / maxf(cost, 0.0001), 0.0001)
