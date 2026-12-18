extends SceneTree
## 12-19 (staging 0.31.19, Daniele + a second phone): one phone sat on "WAITING FOR EVERY PLAYER TO LOAD" for good while the
## other played the round. A loaded guest only starts on the host's "begin"; a guest whose round has not started skips the
## host-silence check, so a lost "loaded" or "begin" left it waiting with no word. Through test_net's fake transport:
##   A  "begin" never reaches the guest: the host's snapshots start it.
##   B  the guest's first "loaded" never reaches the host: the guest says it again and both begin.
##   C  "begin" lost and the host's snapshots held back: the guest's "loaded" again makes the host answer "begin".
##   D  the host never answers at all: the guest gives up after Net.LOAD_WAIT_MAX with a RECONNECT message (no reload in a test).
##   Godot --headless --path . --script res://tests/test_net_begin.gd        Exit 0 = all passed.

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

const DT := 0.05
var failures := 0
var host: Node
var guest: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _new_net() -> Node:
	var n: Node = load("res://scripts/net.gd").new()
	n.no_reload = true
	n.bridge = FakeBridge.new()
	root.add_child(n)
	return n


static func _kind(raw: String) -> String:
	var e = JSON.parse_string(raw)
	return str(e.get("kind", "")) if e is Dictionary else ""


func _deliver(drop_to_guest: Array = [], drop_to_host: Array = []) -> void:
	## Host -> guest and guest -> host; packets whose kind (host) / op (guest) is listed are lost on the way.
	for i in range(3):
		var out: Array = host.bridge.sent
		host.bridge.sent = []
		for p in out:
			if p[0] == "g1" and not _kind(p[1]) in drop_to_guest:
				guest._guest_receive(p[1])
		var back: Array = guest.bridge.sent
		guest.bridge.sent = []
		for q in back:
			var m = JSON.parse_string(q[1])
			if m is Dictionary and str(m.get("op", "")) in drop_to_host:
				continue
			host._host_receive("g1", q[1])


func _build_sim(info: Dictionary) -> Sim:
	var map := MapBuilder.load_map(info["map"])
	var seats := {}
	for s in map["seats"][info["mode"]]:
		seats[int(s["node"])] = s["seat"]
	var s := Sim.new()
	s.setup(map, MapBuilder.layout(map), seats, info["players"], int(info["seed"]), info.get("loadouts", {}))
	return s


func _fake_main(s: Sim) -> Node3D:
	var m: Node3D = load("res://scripts/main.gd").new()
	m.sim = s
	return m


func _room() -> Array:
	## A fresh host + guest, both launched; returns [host sim, guest sim] (world not reported ready yet).
	for n in [host, guest]:
		if n != null:
			n.queue_free()
	host = _new_net()
	host.hosting = true
	host.connected = true
	host.room_code = "AB7K"
	host.mode = "1v1"
	host.map_path = "res://maps4/Z-03-relay-gap.json"
	host.roster = {1: {"faction": "vex", "slot": 0}}
	host.room_owner = 1
	guest = _new_net()
	guest.remote_host = "host"
	guest.room_code = "AB7K"
	host.links["g1"] = host.next_peer
	host.next_peer += 1
	host._host_receive("g1", JSON.stringify({"op": "register", "version": host.version(), "faction": "vex"}))
	_deliver()
	guest.set_ready(true)
	_deliver()
	host.start_match()
	_deliver()
	return [_build_sim(host.match_info), _build_sim(guest.match_info)]


func _tick(secs: float, hs: Sim, drop_to_guest: Array, drop_to_host: Array) -> void:
	var t := 0.0
	while t < secs:
		if host.started:
			hs.step(DT)
			hs.fx_events.clear()
		host._process(DT)
		_deliver(drop_to_guest, drop_to_host)
		guest._process(DT)
		_deliver(drop_to_guest, drop_to_host)
		t += DT


func _run() -> void:
	# A: "begin" lost
	var sims := _room()
	check(guest.active and guest.match_round == host.match_round, "A: the guest got the launch")
	host.world_ready(sims[0], _fake_main(sims[0]))
	guest.world_ready(sims[1], _fake_main(sims[1]))
	_deliver(["begin"])
	check(host.started and not guest.started, "A: the host began, the guest's \"begin\" was lost")
	_tick(3.0, sims[0], ["begin"], [])
	check(guest.started, "A: the guest begins anyway once the host's snapshots arrive")

	# B: the guest's first "loaded" lost
	sims = _room()
	host.world_ready(sims[0], _fake_main(sims[0]))
	guest.world_ready(sims[1], _fake_main(sims[1]))
	_deliver([], ["loaded"])
	check(not host.started and not guest.started, "B: the guest's \"loaded\" was lost, nobody began")
	_tick(3.0, sims[0], [], [])
	check(host.started and guest.started, "B: the guest says \"loaded\" again and both begin")

	# C: "begin" lost and no snapshots reach the guest: the "loaded" again brings a "begin"
	sims = _room()
	host.world_ready(sims[0], _fake_main(sims[0]))
	guest.world_ready(sims[1], _fake_main(sims[1]))
	_deliver(["begin"])
	check(host.started and not guest.started, "C: the host began, the guest's \"begin\" was lost")
	_tick(1.0, sims[0], ["begin", "state", "effects", "ghosts"], [])
	_tick(2.5, sims[0], ["state", "effects", "ghosts"], [])
	check(guest.started, "C: the guest's \"loaded\" again brings the host's \"begin\"")

	# D: a host that never answers: the guest leaves with a word instead of waiting for ever
	sims = _room()
	guest.world_ready(sims[1], _fake_main(sims[1]))
	var waited := 0.0
	while guest.active and waited < 130.0:
		guest._process(DT)
		if guest.bridge != null:
			guest.bridge.sent = []                     # nothing reaches the host
		waited += DT
	check(not guest.active and "RECONNECT" in str(guest.status) and waited > 115.0,
			"D: a silent host - the guest gives up after %.0f s with \"%s\"" % [waited, str(guest.status)])

	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
