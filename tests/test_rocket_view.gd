extends SceneTree
## GOO ROCKETS, the battery's view on the real models (needs --gat-rockets):
##   Godot --headless --path . --script res://tests/test_rocket_view.gd -- --no-telemetry --no-account --gat-rockets
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(Rules.GAT_ROCKETS, "the switch is on")
	var mesh := GatRockets.missile()
	check(mesh.get_surface_count() == 3, "the rocket: metal, goo and glass (%d surfaces)" % mesh.get_surface_count())
	var top := mesh.get_aabb().end.y
	for t in [1, 2, 3]:
		var vn := Slots3.make("Machinegoon_T%d" % t)
		root.add_child(vn)
		await process_frame
		var rk := GatRockets.rack(vn, t)
		check(rk["tubes"].size() == Rules.GAT_ROCKET_COUNT[t] and rk["size"] == 1.0, "T%d: Astra's model, %d tubes" % [t, rk["tubes"].size()])
		check(vn.find_children("*screen_face*", "MeshInstance3D", true, false).size() == 1, "T%d: its number screen is there" % t)
		var named := {}
		for mi in vn.find_children("*", "MeshInstance3D", true, false):
			for s in range(mi.mesh.get_surface_count()): named[mi.mesh.surface_get_material(s).resource_name.get_slice("_k3", 0)] = true
		check(named.has("OS_Ooze") and named.has("OS_Light"), "T%d: goo and neon take the player's colour" % t)
		var sim := Sim.new()
		var map := MapBuilder.load_map(MapPool.battlefield()[0])
		var seats := {}
		for s in map["seats"]["1v1"]: seats[int(s["node"])] = s["seat"]
		sim.setup(map, MapBuilder.layout(map), seats, {"A": "null", "B": "null"}, 1)
		var v := GatRockets.new()
		var fx := CombatFx.new()
		fx.sim = sim
		v.setup(fx)
		root.add_child(v)
		var n: Dictionary = sim.nodes[0]
		n["owner"] = "A"
		n["structure"] = "machinegoon"
		n["tier"] = t
		n["units"] = 500.0
		var g := {"rack": rk, "yaw": 0.0}
		var shown := []
		for f in [0.0, 0.5, 1.0]:                          # just fired, half way, ready
			n["cannon_cd"] = Rules.GAT_SALVO_S * (1.0 - f)
			for i in range(60 if f > 0.0 else 1): 
				v._count = 0
				v.probe = []
				v.battery(g, n, vn, 0.05)
			shown.append([v._count, v.probe[0][0].origin if v._count else Vector3.ZERO, v.probe[0][1] if v._count else 0.0])
		var mouth: Transform3D = rk["tubes"][0].global_transform
		check(shown[0][0] == 0, "T%d: right after the salvo every tube is empty" % t)
		var y_half: float = (mouth.affine_inverse() * (shown[1][1] as Vector3)).y
		var cut: float = shown[1][2]
		check(shown[1][0] == rk["tubes"].size() and y_half < -0.5 and absf(y_half + cut - float(rk["floors"][0])) < 0.02, "T%d: half way it stands %.2f m down, cut at the tube's floor (%.2f)" % [t, -y_half, rk["floors"][0]])
		check((shown[2][1] as Vector3).distance_to(mouth.origin) < 0.01, "T%d: ready = in the mouth, nose %.2f m out" % [t, top])
		n["units"] = 0.0
		v._count = 0
		v.battery(g, n, vn, 0.05)
		check(v._count == 0, "T%d: a tube nobody can pay for is empty" % t)
		check(rad_to_deg(asin(mouth.basis.y.normalized().y)) > 74.5 and mouth.basis.y.z > 0.2, "T%d: at rest it looks to the front at 75 degrees" % t)
		vn.queue_free()
		v.queue_free()
		fx.free()
	# the flight leaves along the tube and falls from above
	var ax := Vector3(0, sin(deg_to_rad(75.0)), cos(deg_to_rad(75.0)))
	var a := GatRockets.arc(Vector3(0, 6, 0), ax, Vector3(9, 0, 3), 0.0)
	var b := GatRockets.arc(Vector3(0, 6, 0), ax, Vector3(9, 0, 3), 0.02)
	var c := GatRockets.arc(Vector3(0, 6, 0), ax, Vector3(9, 0, 3), 0.98)
	var d := GatRockets.arc(Vector3(0, 6, 0), ax, Vector3(9, 0, 3), 1.0)
	check((b - a).normalized().dot(ax) > 0.99 and (d - c).normalized().y < -0.95, "it leaves along the tube and comes down from above")
	print("ALL PASSED" if fails == 0 else "%d FAILURES" % fails)
	quit(1 if fails else 0)
