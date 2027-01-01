extends SceneTree
## THE NUMBER FOLLOWS THE UNITS (scripts/vat_forecast.gd, view only):
##   godot --headless --path . -s res://tests/test_vat_forecast.gd -- --no-telemetry --no-account
## 1. what it says of units already in = what the sim makes of them when it lands them (own, neutral, enemy; every army, armour, a capture);
## 2. it changes nothing in the sim; 3. a capture is shown early only with more units over than the defender can make meanwhile.
const Forecast := preload("res://scripts/vat_forecast.gd")
var bad := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		bad += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var path := ""
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-17-") and f.ends_with(".json"):
			path = "res://maps4/" + f
	var map := MapBuilder.load_map(path)
	var seats := {}
	for s in map["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var armies := ["vex", "null", "bloom", "ember", "solar"]
	var off := 0.0
	var wrong := 0
	var early := 0
	var touched := 0
	var kinds := {"own": 0, "neutral": 0, "enemy": 0, "taken": 0}
	for i in range(600):
		var sim := Sim.new()
		sim.setup(map, MapBuilder.layout(map), seats, {"A": armies[i % 5], "B": armies[(i / 5) % 5]}, 7, {})
		var e: Dictionary = sim.edges[rng.randi_range(0, sim.edges.size() - 1)]
		var n: Dictionary = sim.nodes[int(e["b"])]
		n["owner"] = ["A", "", "B"][i % 3]
		n["tier"] = rng.randi_range(1, 4)
		n["units"] = rng.randf_range(0.0, 200.0)
		n["armour"] = 1.0 if n["owner"] == "" else rng.randf_range(1.0, 1.3)
		var h: Dictionary = sim._new_horde("A", 400.0, [int(e["a"]), int(e["b"])])
		if not h in sim.hordes:
			sim.hordes.append(h)
		var x := rng.randf_range(0.5, 90.0)
		var was := var_to_str([n, h["units"], sim.time, sim.combat_losses])
		var said: Dictionary = Forecast.of(sim, n, {h["id"]: x})
		touched += int(was != var_to_str([n, h["units"], sim.time, sim.combat_losses]))
		var spare := sim.production(n) * Forecast.HOLDS if n["owner"] != "" else 0.0
		var before: String = n["owner"]
		for k in range(10):                            # the sim lands them step by step
			sim._arrive(n, h, x / 10.0)
		kinds["own" if before == "A" else ("neutral" if before == "" else "enemy")] += 1
		if n["owner"] != said["owner"]:                # not shown yet: only when it was that close
			early += int(said["owner"] != before)
			if float(n["units"]) > maxf(spare, Rules.SCALE * 0.5) + 0.01 or float(said["units"]) > 0.01:
				wrong += 1
		else:
			kinds["taken"] += int(before != n["owner"])
			off = maxf(off, absf(float(said["units"]) - float(n["units"])))
	check(kinds.values().min() > 50, "600 landings: %s" % str(kinds))
	check(off < 0.02, "the number said is the number the sim comes to (furthest off: %.4f units shown)" % (off / Rules.SCALE))
	check(wrong == 0 and early == 0, "the owner said is the owner it gets; a narrow capture waits for the sim (%d wrong, %d too early)" % [wrong, early])
	check(touched == 0, "asking changes nothing in the sim")
	print("ALL PASSED" if bad == 0 else "FAILURES (%d)" % bad)
	quit(0 if bad == 0 else 1)
