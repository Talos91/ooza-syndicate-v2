extends SceneTree
## BAKE of UnitDoors.SHAPES: every machine's shape, and for every faction's body size how near it walks and where it can jump in from, worked out by
## UnitDoors itself in the real match scene. Without it the first column at a machine stops the game for up to a second on a phone (2026-12-27).
##   godot --headless --path . -s res://tests/bake_unit_shapes.gd -- --no-telemetry --no-account
## Run it again after any change of a machine, of the screens or of UnitDoors' walk, land or jump numbers; tests/test_unit_doors.gd fails if it is stale.
const MAPS := ["Y-17", "Y-07", "A-01", "A-03", "E-09", "G-03", "G-04", "G-07", "G-09", "G-11", "P-02", "P-04"]   # every kind of relay
var out := {}
func _initialize() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in range(n): await process_frame
func _run() -> void:
	await _frames(3)
	UnitDoors.fresh = true
	for code in MAPS:
		var path := ""
		for f in DirAccess.get_files_at("res://maps4/"):
			if f.begins_with(code + "-") and f.ends_with(".json"): path = "res://maps4/" + f
		if path == "": continue
		load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": path}
		UnitDoors._shapes.clear()
		change_scene_to_file("res://main.tscn")
		await _frames(60)
		var m := current_scene
		for k in ["ais", "seat_ais", "bots"]:
			if m.get(k) != null: m.get(k).clear()
		for kind in [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 2], ["machinegoon", 3], ["laser", 1], ["forge", 1], ["", 1]]:
			for i in range(50):
				for n in m.sim.nodes:
					n["owner"] = "A" if n["id"] != m.sim.homes["B"] else "B"
					if n["node_kind"] == "junction" or int(n["plaza"]) >= 0 or n["relay"] != "" and not kind[0] in ["laser", "forge", ""] or n["relay"] == "" and kind[0] == "": continue
					n["structure"] = kind[0]
					n["tier"] = kind[1]
					Sim._sync_legacy(n)
				await process_frame
			for n in m.sim.nodes:
				if n["node_kind"] == "junction" or int(n["plaza"]) >= 0: continue
				_take(n, m.vis[n["id"]], code)
		print("MAP %s: %d platforms, relays %s, %d shapes met here, %d so far" % [code, m.sim.nodes.size(), str(m.sim.nodes.map(func(n): return n["relay"]).filter(func(r): return r != "")), UnitDoors._shapes.size(), out.size()])
	var res := Resource.new()
	res.set_meta("shapes", out)
	var err := ResourceSaver.save(res, UnitDoors.SHAPES, ResourceSaver.FLAG_COMPRESS)
	print("BAKED %d shapes, error %d, %d bytes" % [out.size(), err, FileAccess.get_file_as_bytes(UnitDoors.SHAPES).size()])
	quit(err)
func _take(n: Dictionary, entry: Dictionary, code: String) -> void:
	var sh := UnitDoors.shape_of(n, entry)
	if sh.is_empty(): return
	var key: String = UnitDoors._shapes.find_key(sh)
	if out.has(key): return
	out[key] = sh
	complete(n, entry, sh)
	print("  ", code, "  ", n["relay"], "  ", key, "  free jumps ", sh["arcs"].values().map(func(x): return x.size()))
static func complete(n: Dictionary, entry: Dictionary, sh: Dictionary) -> void:
	## every faction's body size
	var o: Vector3 = n["pos"]
	var local := UnitDoors.mouths(n, entry).map(func(v): return Vector4(v.x - o.x, v.y - o.y, v.z - o.z, v.w))
	for f in Rules.FACTION_LOOK:
		UnitDoors._walk(sh, UnitDoors.half_width(f))
		if not local.is_empty(): UnitDoors._arcs(sh, local, UnitDoors.half_width(f))
