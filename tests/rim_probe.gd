extends SceneTree
## RIM PROBE (0.30.7 rims-0307; Daniele 2026-12-02 "Rims glow owner colour"). Builds every map of MapPool.POOL3 (1v1 seats) and
## checks: every platform body, relay pedestal body and bridge trim / deck in the match draws the DARK rim paint (the *_rim.png
## derivatives of tools/kit3/mat_pass.py step 4, no gold rim left); every owned platform's rim light = its owner's seat colour
## (slot_platform.gd), every neutral platform's rim has no light.
## Headless:  Godot --headless --path . --script res://tests/rim_probe.gd
const RIMMED := ["PLATFORM_ATLAS", "RELAYPED_BODY", "BRIDGEKIT_trim", "BRIDGE11_BODY"]

var fails := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  " + what)


func _initialize() -> void:
	var dir := DirAccess.open(MapPool.DIR)
	for code in MapPool.POOL3:
		for f in dir.get_files():
			if f.begins_with(code + "-") and f.ends_with(".json"):
				_map(code, "%s/%s" % [MapPool.DIR, f])
	print("RIM PROBE: %d maps, %d checks, %d fails" % [MapPool.POOL3.size(), checks, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


func _map(code: String, path: String) -> void:
	var m := MapBuilder.load_map(path)
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {"A": "vex", "B": "ember"}, 1)
	var holder := Node3D.new()
	root.add_child(holder)
	var vis := MapBuilder.build3(holder, sim, m)
	for n in sim.nodes:
		MapBuilder.apply_owner(vis[n["id"]]["parts"], n["owner"])
	var count := {}
	var bad := []
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in range(mesh.get_surface_count()):
			var mat := mesh.surface_get_material(i)
			if not mat is StandardMaterial3D:
				continue
			for k in RIMMED:
				if mat.resource_name.begins_with(k):
					count[k] = int(count.get(k, 0)) + 1
					var t: Texture2D = (mat as StandardMaterial3D).albedo_texture
					if t == null or not t.resource_path.ends_with("_rim.png"):
						bad.append("%s %s" % [k, t.resource_path if t else "-"])
	check(bad.is_empty(), "%s: every rimmed surface draws the dark paint (%d not: %s)" % [code, bad.size(), bad.slice(0, 3)])
	check(int(count.get("PLATFORM_ATLAS", 0)) > 0, "%s: platforms found (%d)" % [code, int(count.get("PLATFORM_ATLAS", 0))])
	check(int(count.get("BRIDGEKIT_trim", 0)) + int(count.get("BRIDGE11_BODY", 0)) > 0, "%s: bridge trim / decks found" % code)
	var owned := 0
	var neutral := 0
	for n in sim.nodes:
		for p in vis[n["id"]]["parts"]:
			if not is_instance_valid(p) or not (p as Node).has_method("_rim_surfaces"):
				continue
			for e in p.call("_rim_surfaces"):
				var o := (e[0] as MeshInstance3D).get_surface_override_material(e[1]) as StandardMaterial3D
				if n["owner"] != "":
					owned += 1
					check(o != null and o.emission_enabled and o.emission.is_equal_approx(Rules.seat_color(n["owner"])) and o.emission_texture != null and o.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY,
							"%s node %d owned by %s: rim light = seat colour" % [code, n["id"], n["owner"]])
				else:
					neutral += 1
					check(o == null, "%s node %d neutral: rim dark (no light)" % [code, n["id"]])
	check(owned >= 2, "%s: both home platforms rim-lit (%d)" % [code, owned])
	print("%s: platforms %d, pedestals %d, bridge trim %d, r8 decks %d, owned rims %d, neutral rims %d" % [code,
			int(count.get("PLATFORM_ATLAS", 0)), int(count.get("RELAYPED_BODY", 0)), int(count.get("BRIDGEKIT_trim", 0)),
			int(count.get("BRIDGE11_BODY", 0)), owned, neutral])
	holder.free()
