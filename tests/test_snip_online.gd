extends SceneTree
## SNIP / TREMOR online (Daniele 2026-12-27): how long an online guest sees the warning before the bridge goes.
##   Godot --headless --path . --script res://tests/test_snip_online.gd -- --no-telemetry --no-account
## A real host Net and a real guest Net (the real envelopes, delta snapshots and playout buffer) with a delay line
## between them: latency, jitter and one held-up packet. The host casts on a fixed clock; the guest is read every frame.

const Base := preload("res://tests/test_net9_match.gd")
const MAP := "res://tests/fixtures/y07_before_0361.json"   # FERRY before 0.36.1: its home had a bridge for Tremor to drop (now it touches its neighbours)

var failures := 0
var host: Node
var guest: Node
var wire: Array = []                               # [due, packet] host -> guest
var clock := 0.0
var last_due := 0.0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _new_net() -> Node:
	var n: Node = load("res://scripts/net.gd").new()
	n.no_reload = true
	n.bridge = Base.FakeBridge.new()
	root.add_child(n)
	return n


func _now() -> void:
	## the lobby: both ways, at once
	for i in range(3):
		for p in _take(host):
			guest._guest_receive(p[1])
		for q in _take(guest):
			host._host_receive("g1", q[1])


func _take(n: Node) -> Array:
	var out: Array = n.bridge.sent
	n.bridge.sent = []
	return out


func _sim(info: Dictionary) -> Sim:
	var map := MapBuilder.load_map(info["map"])
	var seats := {}
	for s in map["seats"][info["mode"]]:
		seats[int(s["node"])] = s["seat"]
	var s := Sim.new()
	s.setup(map, MapBuilder.layout(map), seats, info["players"], int(info["seed"]), info.get("loadouts", {}))
	return s


func _main(s: Sim) -> Node3D:
	var m: Node3D = load("res://scripts/main.gd").new()
	m.sim = s
	return m


func _room(server: bool) -> Array:
	host = _new_net()
	host.hosting = true
	host.connected = true
	host.room_code = "AB7K"
	host.mode = "1v1"
	host.map_path = MAP
	host.roster = {1: {"faction": "vex", "slot": 0}}
	host.room_owner = 1
	guest = _new_net()
	guest.remote_host = "host"
	guest.room_code = "AB7K"
	host.links["g1"] = host.next_peer
	host.next_peer += 1
	host._host_receive("g1", JSON.stringify({"op": "register", "version": host.version(), "faction": "null"}))
	_now()
	guest.set_ready(true)
	_now()
	host.start_match()
	_now()
	var hs := _sim(host.match_info)
	var gs := _sim(guest.match_info)
	host.world_ready(hs, _main(hs))
	guest.world_ready(gs, _main(gs))
	_now()
	host.dedicated = server                        # 20 snapshots a second (else 10)
	guest.room_owner = 2 if server else 1          # a server room: the guest plays through its buffer
	return [hs, gs]


func _measure(id: String, server: bool, lat: float, jitter: float, delay: float, fps: float) -> Array:
	## the shortest and the mean time (s) the guest had the warning on screen, over 12 casts at shifted moments
	var r := _room(server)
	var hs: Sim = r[0]
	var gs: Sim = r[1]
	var ok: bool = host.started and guest.started
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	wire = []
	clock = 0.0
	last_due = 0.0
	hs.loadouts["A"]["map"] = id
	var got := []
	var host_acc := 0.0
	var dt := 1.0 / fps
	var next := 3.0
	var waiting := false
	var seen := -1.0
	while got.size() < 12 and clock < 200.0:
		clock += dt
		host_acc += dt
		while host_acc >= 0.05:                    # the match host steps at 0.05 s
			host_acc -= 0.05
			hs.step(0.05)
			hs.fx_events.clear()
			host._process(0.05)
			for p in _take(host):
				last_due = maxf(last_due, clock + lat + rng.randf() * jitter)   # in order, as the data channel delivers
				wire.append([last_due, p[1]])
			if not waiting and clock >= next:
				hs.skill_cd["A"] = {"active": 0.0, "map": 0.0}
				var t: Array = hs.targets_for("A", "map")
				var target = t[got.size() % t.size()] if not t.is_empty() else null
				if target != null and hs.cast("A", "map", target):
					waiting = true
					seen = -1.0
		while not wire.is_empty() and wire[0][0] <= clock:
			guest._guest_receive(wire.pop_front()[1])
		if server:
			guest._delay = delay
		guest._process(dt)
		_take(guest)
		if waiting:
			var warn: bool = gs.effects.any(func(e): return e["id"] == id and str(e.get("phase", "")) == "warning")
			if warn and seen < 0.0:
				seen = clock
			if not gs.demolished.is_empty() and seen >= 0.0:
				got.append(clock - seen)
				waiting = false
				next = clock + 1.0 + float(Rules.SKILLS[id]["down"]) + rng.randf() * 0.1
			elif clock > next + 6.0:
				got.append(0.0)                    # never seen
				waiting = false
				next = clock + 10.0
	host.queue_free()
	guest.queue_free()
	if not ok or got.is_empty():
		return [0.0, 0.0, 0]
	return [got.min(), got.reduce(func(a, b): return a + b) / got.size(), got.size()]


func _run() -> void:
	for id in ["sever", "quake"]:
		var warn: float = Rules.SKILLS[id]["warn"]
		for c in [["server room, good line", true, 0.05, 0.02, 0.12, 60.0], ["server room, slow phone", true, 0.12, 0.06, 0.12, 30.0],
				["server room, bad line", true, 0.25, 0.15, 0.35, 30.0], ["browser host, good line", false, 0.05, 0.02, 0.0, 60.0],
				["browser host, bad line", false, 0.25, 0.15, 0.0, 30.0]]:
			var g := _measure(id, c[1], c[2], c[3], c[4], c[5])
			check(g[2] == 12 and g[0] >= warn * 0.6, "%s, %s: the guest sees the warning %.2f s at least, %.2f s on average (%d casts, host %.1f s)"
					% [Rules.SKILLS[id]["name"], c[0], g[0], g[1], g[2], warn])
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)
