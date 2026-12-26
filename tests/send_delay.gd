extends SceneTree
## SEND DELAY (Daniele 2026-12-26: "units seems to have a delay when sent somewhere"): seconds from the order to the first unit seen, the
## real match scene at 60 fps, headless. Not a pass / fail test.
##   godot --headless --fixed-fps 60 --path . -s res://tests/send_delay.gd -- --no-telemetry --no-account
## Per machine, with the portals and as in 0.32.2: "line" = the sim has the line and it moves; "iris" = the portal starts to open / is
## half open; "drawn" = the first body is drawn at all; "seen" = it is at least half its size AND clear of the machine (beyond 3.9 m from the
## centre, or over 4.5 m high). Then the same order from an online guest: when the line reaches the guest's own Sim, for three links.
const KINDS := [["vat", 1], ["vat", 2], ["vat", 3], ["vat", 4], ["machinegoon", 1], ["machinegoon", 3], ["forge", 1], ["laser", 1]]
var m: Node

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in range(n): await process_frame

func _map() -> String:
	for f in DirAccess.get_files_at("res://maps4/"):
		if f.begins_with("Y-17-") and f.ends_with(".json"): return "res://maps4/" + f
	return ""

func _s(t: float) -> String:
	return "  -  " if t < 0.0 else "%.3f" % t

func _solo() -> void:
	load("res://scripts/main.gd").relaunch = {"faction": "vex", "rival": "null", "mode": "1v1", "map": _map()}
	change_scene_to_file("res://main.tscn")
	await _frames(240)
	m = current_scene
	for k in ["ais", "seat_ais", "bots"]:
		if m.get(k) != null: m.get(k).clear()
	var sim: Sim = m.sim
	for n in sim.nodes:
		n["owner"] = "A"
		n["units"] = 50.0
	var foe: Dictionary = sim.nodes.filter(func(n): return n["relay"] == "" and n["node_kind"] != "junction")[-1]
	foe["owner"] = "B"
	foe["units"] = 9000.0
	var legs := []                                    # one leg per source, from normal platforms and from relay nodes
	var relay := []
	for e in sim.edges:
		for d in [[int(e["a"]), int(e["b"])], [int(e["b"]), int(e["a"])]]:
			if d[0] == int(foe["id"]) or d[1] == int(foe["id"]): continue
			if UnitDoors.has_ports(sim.nodes[d[0]]): legs.append(d)
			elif sim.nodes[d[0]]["relay"] != "": relay.append(d)
	print("way       machine            line   iris-start iris-half drawn  seen   (ports come up at path metre, join)")
	for out in [true, false]:
		UnitDoors.way_out = out
		for ki in range(KINDS.size() + 1):
			var is_relay: bool = ki == KINDS.size()
			var pool: Array = relay if is_relay else legs
			for d in ([] if pool.is_empty() else [pool[0], pool[pool.size() / 2]]):
				var n: Dictionary = sim.nodes[d[0]]
				if not is_relay:
					n["structure"] = KINDS[ki][0]
					n["tier"] = KINDS[ki][1]
				n["units"] = 60.0
				await _frames(150)
				var t0: float = sim.time
				var h: Dictionary = sim.send(d[0], d[1], 1.0)
				if h.is_empty():
					print("no send ", d)
					continue
				var t := {"line": -1.0, "iris": -1.0, "half": -1.0, "drawn": -1.0, "seen": -1.0}
				for i in range(150):
					await process_frame
					var now: float = sim.time - t0
					if t["line"] < 0.0 and h["s"] > 0.0: t["line"] = now
					for key in UnitDoors._use:
						if not UnitDoors._use[key]["top"]:
							if t["iris"] < 0.0 and float(UnitDoors._use[key]["open"]) > 0.0: t["iris"] = now
							if t["half"] < 0.0 and float(UnitDoors._use[key]["open"]) >= 0.5: t["half"] = now
					var u = m.hordes.units
					for key in u._xf:
						if not key.begins_with("vex|A"): continue
						var b = u._xf[key]
						for k in range(b.n):
							var x: Transform3D = b.xf[k]
							var p: Vector3 = x.origin - n["pos"]
							if t["drawn"] < 0.0: t["drawn"] = now
							if t["seen"] < 0.0 and x.basis.y.length() / float(u._scale["vex"]) >= 0.5 and (Vector2(p.x, p.z).length() >= 3.9 or p.y > 4.5): t["seen"] = now
				var w := UnitDoors.way(n, h) if out else {}
				print("%s  %-18s %s  %s      %s     %s  %s   %s" % ["portals" if out else "0.32.2 ", ("relay node" if is_relay else "%s T%d" % KINDS[ki]) + " %d>%d" % d,
						_s(t["line"]), _s(t["iris"]), _s(t["half"]), _s(t["drawn"]), _s(t["seen"]),
						"" if w.is_empty() else "%s, %.2f" % [str((w["ports"] as Array).map(func(q): return "%.1f>%.1f" % [q[1], q[2]])), w["join"]]])
				sim.hordes.clear()
				n["streaming"] = {}
				await _frames(30)
	print("walking speed %.2f m/s, a body every %.2f m = %.2f s" % [Rules.move_speed(), Rules.BRAWL_SPACING, Rules.BRAWL_SPACING / Rules.move_speed()])

# ------------------------------------------------------------------ the online guest: test_net9_match's fake transport with a slow link
class FakeBridge:
	extends RefCounted
	var sent: Array = []
	func start(_host, _code) -> void: pass
	func send(remote, data) -> bool:
		sent.append([str(remote), str(data)])
		return true
	func close() -> void: pass
	func closePeer(_remote) -> void: pass
	func poll() -> String: return "[]"

var host: Node
var guest: Node
var wire := []                                       # [due, to the host?, packet]
var clock := 0.0
var said := ""

func _pump(lag: float) -> void:
	for p in host.bridge.sent:
		if p[0] == "g1": wire.append([clock + lag, false, p[1]])
	for q in guest.bridge.sent: wire.append([clock + lag, true, q[1]])
	host.bridge.sent = []
	guest.bridge.sent = []
	var due := wire.filter(func(w): return w[0] <= clock + 0.0001)
	wire = wire.filter(func(w): return w[0] > clock + 0.0001)
	for w in due:
		if w[1]: host._host_receive("g1", w[2])
		else: guest._guest_receive(w[2])

func _net() -> Node:
	var n: Node = load("res://scripts/net.gd").new()
	n.no_reload = true
	n.bridge = FakeBridge.new()
	root.add_child(n)
	n.set_process(false)
	return n

func _sim_of(info: Dictionary) -> Sim:
	var map := MapBuilder.load_map(info["map"])
	var seats := {}
	for s in map["seats"][info["mode"]]: seats[int(s["node"])] = s["seat"]
	var s := Sim.new()
	s.setup(map, MapBuilder.layout(map), seats, info["players"], int(info["seed"]), info.get("loadouts", {}))
	return s

func _online(server: bool) -> void:
	var dt := 1.0 / 60.0
	host = _net()
	host.hosting = true
	host.connected = true
	host.room_code = "AB7K"
	host.mode = "1v1"
	host.map_path = _map()
	host.roster = {1: {"faction": "vex", "slot": 0}}
	host.room_owner = 1
	guest = _net()
	guest.remote_host = "host"
	guest.room_code = "AB7K"
	host.links["g1"] = host.next_peer
	host.next_peer += 1
	host._host_receive("g1", JSON.stringify({"op": "register", "version": host.version(), "faction": "null"}))
	for i in range(3): _pump(0.0)
	guest.set_ready(true)
	for i in range(3): _pump(0.0)
	host.start_match()
	for i in range(3): _pump(0.0)
	var sims := []
	for n in [host, guest]:
		var s := _sim_of(n.match_info)
		var fake: Node3D = load("res://scripts/main.gd").new()
		fake.sim = s
		n.world_ready(s, fake)
		sims.append(s)
	for i in range(3): _pump(0.0)
	if server:                                           # as a room server: 20 snapshots a second, the guest plays them out smoothly
		host.dedicated = true
		guest.room_owner = 2
	guest.order_feedback.connect(func(x): said = str(x))
	var hs: Sim = sims[0]
	var gs: Sim = sims[1]
	var seat: String = guest.seat_of(guest.assigned_id)
	var home: int = hs.nodes.filter(func(n): return n["owner"] == seat)[0]["id"]
	var to := -1
	for e in hs.edges:
		if int(e["a"]) == home: to = int(e["b"])
		elif int(e["b"]) == home: to = int(e["a"])
	for link in [0.0, 0.03, 0.06, 0.12]:
		var sum := {"host": 0.0, "guest": 0.0, "s": 0.0}
		var n := 0
		for k in range(12):
			hs.nodes[home]["units"] = 60.0
			for i in range(90 + k * 7):                      # orders at all phases of the snapshot clock
				clock += dt
				hs.step(dt)
				host._process(dt)
				_pump(link)
				guest._process(dt)
			var t0 := clock
			host._order_limits.clear()
			host._packet_limits.clear()   # (counted per real second; this runs far faster)
			guest.order("send", home, {"to": to, "fraction": 1.0})
			var at := -1.0
			for i in range(120):
				_pump(link)
				clock += dt
				hs.step(dt)
				host._process(dt)
				_pump(link)
				guest._process(dt)
				if at < 0.0 and not hs.hordes.is_empty(): at = clock - t0
				if not gs.hordes.is_empty() and float(gs.hordes[0]["units"]) > 0.0:
					sum["host"] += at
					sum["guest"] += clock - t0
					sum["s"] += float(gs.hordes[0]["s"])
					n += 1
					break
			if at < 0.0 or clock - t0 > 1.9: print("      order %d not shown: host line after %.3f, over %s, owner %s, units %.0f, host lines %d, guest lines %d, last feedback %s" % [k, at, hs.over, hs.nodes[home]["owner"], hs.nodes[home]["units"], hs.hordes.size(), gs.hordes.size(), said])
			hs.hordes.clear()
			hs.nodes[home]["streaming"] = {}
		print("guest, %s, link %3d ms one way: the host has the line after %.3f s, the guest after %.3f s (its head already %.2f m along), %d of 12 orders"
				% ["room server" if server else "browser host", int(link * 1000.0), sum["host"] / maxi(n, 1), sum["guest"] / maxi(n, 1), sum["s"] / maxi(n, 1), n])
	host.free()
	guest.free()

func _run() -> void:
	root.size = Vector2i(1688, 780)
	await _frames(3)
	await _solo()
	_online(true)
	_online(false)
	quit()
