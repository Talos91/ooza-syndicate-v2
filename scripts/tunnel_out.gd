class_name TunnelOut
## TUNNEL, the way out (Daniele 2026-12-28): units that land at a Tunnel's exit come up out of that platform's floor portals and jump into its
## machine, one body per unit the sim let through (h["thru"], in the snapshot: a guest sees the same). VIEW ONLY. A line that walks on from the
## exit is an ordinary line and comes out by itself (UnitDoors, --units-out).

const RISE_T := 0.3                  # s up out of the floor
const JUMP_T := 0.6                  # s from there into the machine
const GAP_T := 0.06                  # s between two bodies at the least
const MOST := 90                     # bodies on their way at once
const SIDE := 4.87                   # m from the middle: where they come up on a platform without floor portals

static var _seen := {}               # line id -> [exit, bodies started, time of the last]
static var _bodies := []             # [start time, exit, faction, seat, k, ghost, rival]
static var _last := -1.0
static var out_now := 0              # bodies drawn this frame, and started since the match began (tests)
static var started := 0


static func clear() -> void:
	_seen.clear()
	_bodies.clear()
	started = 0


static func step(units: UnitView, sim: Sim, vis: Dictionary, viewer: String, fog: PackedVector3Array) -> void:
	## Once a frame (HordeView.sync), before the irises move (UnitDoors.step).
	if sim.time < _last - 1.0:
		clear()
	_last = sim.time
	out_now = 0
	var alive := {}
	for h in sim.hordes:
		if not h.has("thru") or not h.has("portal"):
			continue
		var id: int = h["id"]
		alive[id] = true
		var ex := sim.pours_at(h)
		if ex < 0 or ex == int(h["target"]):
			continue
		var s: Array = _seen.get(id, [])
		if s.is_empty() or int(s[0]) != ex:
			s = [ex, 0, sim.time - GAP_T]
			_seen[id] = s
		var want := int(ceil(Rules.shown_f(float(h["thru"])) - 0.001))
		while int(s[1]) < want:
			s[2] = maxf(float(s[2]) + GAP_T, sim.time)
			if _bodies.size() < MOST:
				_bodies.append([s[2], ex, str(h["faction"]), str(h["owner"]), int(s[1]), Sim.is_ghost_for(h, viewer),
						viewer != "" and not sim.allied(str(h["owner"]), viewer)])
				started += 1
			s[1] = int(s[1]) + 1
	for id in _seen.keys():
		if not alive.has(id):
			_seen.erase(id)
	var none := PackedVector3Array()
	for i in range(_bodies.size() - 1, -1, -1):
		var b: Array = _bodies[i]
		var age: float = sim.time - float(b[0])
		if age > RISE_T + JUMP_T or sim.collapsed.get(b[1], false):
			_bodies.remove_at(i)
			continue
		if age < 0.0:
			continue
		var n: Dictionary = sim.nodes[b[1]]
		var all: Array = UnitDoors.mouths(n, vis.get(int(b[1]), {}))
		var c: Vector3 = n["pos"]
		var ports := UnitDoors.ports() if UnitDoors.has_ports(n) else PackedVector3Array()
		var to := c + Vector3.UP * 1.2                 # no opening (an empty socket): into the middle
		if not all.is_empty():
			var m: Vector4 = all[int(b[4]) % all.size()]
			to = Vector3(m.x, m.y, m.z)
			if age > RISE_T * 0.5:
				UnitDoors._want(UnitDoors._key(b[1], m.x, m.z), to, m.w * 0.5, b[3], sim.time, true)
		var from: Vector3
		if ports.is_empty():
			var a := TAU * (0.125 + 0.25 * (int(b[4]) % 4))
			from = c + Vector3(cos(a), 0.0, sin(a)) * SIDE
		else:                                          # the floor portals in turn, the ones on its opening's side first
			var near := Array(ports)
			near.sort_custom(func(p, q): return (c + p).distance_squared_to(to) < (c + q).distance_squared_to(to))
			from = c + (near[(int(b[4]) / maxi(all.size(), 1)) % mini(2, near.size())] as Vector3)
			UnitDoors._want(UnitDoors._key(b[1], from.x, from.z), from, UnitDoors._port_r, b[3], sim.time, false)
		var u := clampf((age - RISE_T) / JUMP_T, 0.0, 1.0)
		var rise := clampf(age / RISE_T, 0.0, 1.0)
		var p := UnitDoors._arc(from, to, 1.2, u) if u > 0.0 else from
		p.y += 0.55 * sin(PI * rise) if u <= 0.0 else 0.0
		var size := lerpf(0.35, 1.0, smoothstep(0.0, 0.8, rise)) * lerpf(1.0, 0.3, smoothstep(0.86, 1.0, u))
		units.fog = fog if b[6] else none
		units._ghost = b[5]
		units.add_unit(b[2], b[3], p, Rules.heading(to - from), 0.0, 0.0, 0.0, size)
		out_now += 1
	units._ghost = false
	units.fog = none
