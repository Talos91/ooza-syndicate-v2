class_name UnitDoors
## HOW UNITS ARE SEEN GOING IN AND COMING OUT (Daniele, 2026-12-26). VIEW ONLY: the sim, its timing and the network know nothing of it. A line
## still walks its path to the machine's door; only its last metres (in) and first metres (out) are drawn elsewhere, and every
## body is gone, or in its true place, at the very moment the sim has it there.
##   --units-in=B   the same big jump into every machine (the default, Daniele 2026-12-26)
##   --units-in=A   as 0.32.2: the jump into the juicer only (LowStructures)
##   --units-in=C   a short quick hop into the others, the big jump stays the juicer's
##   --units-out=1  out of the platform's floor portals, two at once (the default; 0 = as 0.32.2)
## WHERE THE OPENINGS ARE comes from the model: nodes mouth_1..n (scale = inner diameter; the juicer's is `bowl`). A model without them
## (the family of 2026-12-26: Family.mouth, whose irises Family.open_iris turns)
## uses MEASURED (tools/units_in/measure.py): data per machine, nothing in the code below is fitted to a model.

const MODES := ["A", "B", "C"]
static var way_in := _arg("--units-in=", "B")
static var way_out := _arg("--units-out=", "1") == "1"

# the old machines' lids (not the pipe on top of them), for builds without the family: x, height, z, inner diameter
const MEASURED := {
	"VatT1": [Vector4(2.11, 5.5, -1.23, 1.7)],
	"VatT2": [Vector4(-2.11, 5.5, -1.23, 1.7), Vector4(2.11, 5.5, -1.23, 1.7)],
	"VatT3": [Vector4(-2.4, 3.1, 1.08, 1.6), Vector4(2.4, 3.1, 1.08, 1.6), Vector4(-2.11, 5.5, -1.23, 1.7), Vector4(2.11, 5.5, -1.23, 1.7)],
	"VatT4": [Vector4(-2.46, 4.1, 1.47, 1.5), Vector4(2.46, 4.1, 1.47, 1.5), Vector4(-2.48, 4.9, -1.66, 1.5), Vector4(2.48, 4.9, -1.66, 1.5)],
	"GooGatling_T1": [Vector4(2.41, 5.5, -1.23, 1.7)],
	"GooGatling_T2": [Vector4(-2.41, 5.5, -1.23, 1.7), Vector4(2.41, 5.5, -1.23, 1.7)],
	"GooGatling_T3": [Vector4(-2.3, 3.1, 1.08, 1.6), Vector4(2.3, 3.1, 1.08, 1.6), Vector4(-2.41, 5.5, -1.23, 1.7), Vector4(2.41, 5.5, -1.23, 1.7)],
	"Laser": [Vector4(-2.69, 2.95, 0.0, 1.6), Vector4(2.69, 2.95, 0.0, 1.6)],
}
const BREATH := 0.1                  # how far from its full size a machine may be and still count as standing
const ROW := 1.5                     # m: the openings a door uses are the nearest one and those this little deeper
# per setting: [metres of path the jump takes, how far it rises over the opening]
const JUMP := {"B": [3.2, 1.2], "C": [1.7, 0.45]}
const WIDE := 3.7                    # B: metres aside at take-off by the front door (past the number screen)
const FOOT := 4.4                    # C: they run on past the screen to here, beside the machine, and hop from there
const FAN := 6.8                     # they leave the column this far before the path's end
const OPEN_LEAD := 1.6               # m of path before the first body lands: the opening starts to open
const OPEN_T := 0.22
const SHUT_T := 0.35
const SPLASH_T := 0.3
# out
const PORTS := 2                     # portals at once: the two that can start first
const RISE_T := 0.3                  # s a body takes to come up
const RUN := 1.2                     # how much faster than the column a body from a portal may walk
const SLOW := 0.75                   # and how much slower
const CLEAR := 3.95                  # m from the machine's centre they keep
const TURN := 0.2                    # cosine: they join the line going its way, not against it
const ASIDE := 1.7                   # m: behind the machine they step this far out past its tanks first, so that they are seen
const SNAP_T := 0.07                 # s a portal takes to open: the body is already rising
const EARLY := Vector2(1.7, 6.0)      # a relay node has no portals: its bodies start this many metres along (clear of the machine), true from the second on
const JOIN := 0.4                    # m before the bridge every body is in its true place

static var _cache := {}              # node id -> {"vn", "all": [world Vector4], doors: {0|1: row}}
static var _ports := PackedVector3Array()   # the platform's floor portals (from its model), deck centre = origin
static var _port_r := 0.74
static var _use := {}                # "node:in:k" / "node:out:k" -> {"t": last wanted, "pos", "r", "seat", "open", "mi", "mat", "collar"}
static var _ways := {}               # line id -> [its points, way()]
static var _sp := []                 # splashes [time, pos, seat]
static var _disc: ArrayMesh
static var _shader: Shader
static var _last := -1.0
static var _fam: Script = null       # scripts/family.gd, if this build has it
static var _fam_seen := false
static var landed := 0               # bodies gone in through an opening, and come up a portal (tests)
static var risen := 0


static func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name):
			return a.substr(name.length())
	return def


static func next_in() -> void:
	way_in = MODES[(MODES.find(way_in) + 1) % MODES.size()]


# ------------------------------------------------------------------ where the openings are
static func mouths(n: Dictionary, entry: Dictionary) -> Array:
	## This node's openings [Vector4(world x, y, z, diameter)], [] = none (being built, a socket, a skin without data): the old way in.
	var vn = entry.get("vat_node")
	if not is_instance_valid(vn) or n.get("build_kind", "") != "" or n.get("structure", "") == "forge":
		return []
	var c: Dictionary = _cache.get(int(n["id"]), {})
	if c.is_empty() or c["vn"] != vn:
		var node := vn as Node3D
		if not node.is_inside_tree() or not node.visible or (node.scale - Vector3.ONE).length() > BREATH:
			return []                                 # (rising / sinking: not yet)
		# a vat with units in it breathes (its size swings a few percent, always): the openings are kept as at rest
		var rest := (node.get_parent() as Node3D).global_transform if node.get_parent() is Node3D else Transform3D()
		rest *= Transform3D(Basis(node.quaternion), node.position)
		var now := node.global_transform.affine_inverse()
		var all := _read(node, str(entry.get("model_key", ""))).map(func(m):
			var p: Vector3 = rest * (now * Vector3(m.x, m.y, m.z))
			return Vector4(p.x, p.y, p.z, m.w))
		c = {"vn": vn, "all": all}
		_cache[int(n["id"])] = c
	return c["all"]


static func _read(node: Node3D, key: String) -> Array:
	var out := []
	var fam := _family(node)
	if fam != null:
		for i in range(fam.mouths(node)):
			out.append(fam.mouth(node, i))
		return out
	for m in node.find_children("mouth_*", "Node3D", true, false):
		var x := (m as Node3D).global_transform
		out.append(Vector4(x.origin.x, x.origin.y, x.origin.z, x.basis.x.length()))
	if not out.is_empty():
		return out
	var piece := Slots3.kit3_piece(Slots3.slot_of(key), key)
	for v in MEASURED.get(piece, []):
		var p: Vector3 = node.global_transform * Vector3(v.x, v.y, v.z)
		out.append(Vector4(p.x, p.y, p.z, v.w))
	return out


static func row(n: Dictionary, entry: Dictionary, out: Vector3) -> Array:
	## The openings a line coming to the door on side `out` uses, left and right in turn.
	var all := mouths(n, entry)
	if all.is_empty():
		return all
	var c: Dictionary = _cache[int(n["id"])]
	var back := 1 if out.dot(Rules.front_dir()) < 0.0 else 0
	if not c.has(back):
		var o: Vector3 = n["pos"]
		var deep := func(m: Vector4) -> float: return (Vector3(m.x, m.y, m.z) - o).dot(out)
		var best: float = all.map(deep).max()
		var side := Vector3.UP.cross(out)
		var use := all.filter(func(m): return deep.call(m) > best - ROW)
		var l := use.filter(func(m): return (Vector3(m.x, m.y, m.z) - o).dot(side) < 0.0)
		var r := use.filter(func(m): return not m in l)
		var mix := []
		for i in range(maxi(l.size(), r.size())):
			if i < r.size(): mix.append(r[i])
			if i < l.size(): mix.append(l[i])
		c[back] = mix
	return c[back]


# ------------------------------------------------------------------ in
static func into(node: int, seat: String, centre: Vector3, door: Vector3, openings: Array, j: int, lane: float, left: float, walk: Vector3, time: float) -> Array:
	## Body j with `left` metres of path to go: [feet, size, stretch, heading], [] = it still walks in the column at `walk`.
	if left >= FAN:
		return []
	var k := j % openings.size()
	var m: Vector4 = openings[k]
	var out := door - centre
	out.y = 0.0
	out = out.normalized()
	var side := Vector3.UP.cross(out)
	var rel := Vector3(m.x, 0.0, m.z) - Vector3(centre.x, 0.0, centre.z)
	var mx := rel.dot(side)
	var mz := rel.dot(out)
	var s := signf(mx) if absf(mx) > 0.3 else (1.0 if (j / openings.size()) % 2 == 0 else -1.0)   # a middle tank: from both sides in turn
	var front := out.dot(Rules.front_dir()) > 0.0
	var hop := way_in == "C"
	var w: float = JUMP[way_in][0]
	var from: Vector3                                   # take-off
	if hop:
		from = centre + side * (s * maxf(FOOT, absf(mx) + 1.6) if front else mx + s * 0.4) + out * (mz + 0.8 if front else mz + 2.9)
	else:
		from = centre + side * (s * WIDE if front else mx + s * 0.3) + out * (w + Rules.EXIT_R)
	from += side * lane * 0.25
	from.y = door.y
	if left - w < OPEN_LEAD:
		_want(_key(node, m.x, m.z), Vector3(m.x, m.y, m.z), m.w * 0.5, seat, time, true)
	if left >= w:                                       # on the deck: out of the column to the take-off, round the corner of the screen
		var g := smoothstep(FAN, w + (0.6 if hop else 0.0), left)
		var via := centre + side * (s * maxf(absf((from - centre).dot(side)), WIDE if front else 0.0)) + out * (w + Rules.EXIT_R if not hop else 5.0)
		via.y = door.y
		var p := walk.lerp(via, g).lerp(via.lerp(from, g), g) if hop else walk.lerp(from, g)
		return [p, 1.0, 0.0, from - walk]
	var u := clampf(1.0 - left / w, 0.0, 1.0)
	var to := Vector3(m.x, m.y, m.z) + side * lane * m.w * 0.16
	var via2 := centre + side * (s * maxf(absf(mx) + 0.8, absf((from - centre).dot(side)) * 0.95)) + out * lerpf((from - centre).dot(out), mz, 0.55)
	var a := Vector3(from.x, 0, from.z).lerp(Vector3(via2.x, 0, via2.z), u)
	var b := Vector3(via2.x, 0, via2.z).lerp(Vector3(to.x, 0, to.z), u)
	var q := a.lerp(b, u)
	var h := to.y - from.y
	var top := h + float(JUMP[way_in][1])
	var tt := 1.0 / (1.0 + sqrt(maxf(0.0, 1.0 - h / top)))
	q.y = from.y + top * (1.0 - pow((u - tt) / tt, 2.0))
	return [q, lerpf(1.0, 0.3, smoothstep(0.86, 1.0, u)), 0.2 * absf(1.0 - u / tt) * smoothstep(0.0, 0.15, u), b - a]


static func in_now(seat: String, openings: Array, j: int, time: float) -> void:
	## Body j has gone in (the moment it used to vanish at the door).
	landed += 1
	if Juice.reduced():
		return
	var m: Vector4 = openings[j % openings.size()]
	if _sp.size() < 32:
		_sp.append([time, Vector3(m.x, m.y, m.z), seat, m.w])


# ------------------------------------------------------------------ out
static func has_ports(n: Dictionary) -> bool:
	return n["relay"] == "" and n["node_kind"] != "junction" and int(n["plaza"]) < 0 and n.get("structure", "") != "forge"


static func ports() -> PackedVector3Array:
	if _ports.is_empty():
		var art := Slots3.kit3_art("Platform")
		var k := Slots3.k(true)
		for m in art.find_children("*PORTIRIS*", "MeshInstance3D", true, false):
			var x := Slots3._xf_to_root(m)
			_ports.append((x.origin * Vector3(1, 0, 1)) * k)
			_port_r = (m as MeshInstance3D).get_aabb().size.x * 0.5 * x.basis.x.length() * k
		art.free()
	return _ports


static func way_of(n: Dictionary, h: Dictionary) -> Dictionary:
	## way(), worked out once per line (again if its path changes).
	var c: Array = _ways.get(h["id"], [])
	if c.is_empty() or c[2] != n["id"] or c[0] != h["pts"]:
		if _ways.size() > 256:
			_ways.clear()
		c = [h["pts"], way(n, h), n["id"]]
		_ways[h["id"]] = c
	return c[1]


static func way(n: Dictionary, h: Dictionary) -> Dictionary:
	## How a line leaves this node: {"join": metres of path where every body is in its true place, "ports": [[world pos, path metre it comes up at, metre it joins at]]},
	## {} = the old way (no portals here, or a path that does not start at the door).
	var spans: Array = h["spans"]
	if spans.is_empty() or not has_ports(n) or ports().is_empty():
		return {}
	var o: Vector3 = n["pos"]
	var p0: Vector3 = (h["pts"] as PackedVector3Array)[0]
	if absf(Vector2(p0.x - o.x, p0.z - o.z).length() - Rules.EXIT_R) > 0.05:
		return {}
	var last: float = float(spans[0]["s0"]) - JOIN
	if last < 2.0:
		return {}
	# WHERE EACH PORTAL'S BODIES JOIN THE LINE (Daniele 2026-12-26: "they don t immediately start to get out"): the sim walks the line from
	# the door round the ring, so a portal beside the bridge had to wait 2 s for it. Now: the join with which a body can come up soonest,
	# at once if there is one, at about the walking speed, not turning back on itself and clear of the machine.
	var list := []
	for p in ports():
		var w := Vector3(o.x + p.x, p0.y, o.z + p.z)
		var best := []
		var s := 1.0
		while s <= last + 0.001:
			var e: Vector3 = Sim.sample(h, s)[0]
			var go := (e - w) * Vector3(1, 0, 1)
			var d := go.length()
			var on := ((Sim.sample(h, s + 0.3)[0] as Vector3) - (Sim.sample(h, s - 0.3)[0] as Vector3)) * Vector3(1, 0, 1)
			var near := Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.z), Vector2(w.x, w.z), Vector2(e.x, e.z)).distance_to(Vector2(o.x, o.z))
			if d > 0.5 and d <= s * RUN and near > CLEAR and go.normalized().dot(on.normalized()) > TURN:
				var up := maxf(0.0, s - d / SLOW)
				var off := absf(d / (s - up) - 1.0)
				if best.is_empty() or up < best[1] - 0.05 or (up < best[1] + 0.05 and off < best[3]):
					best = [w, up, s, off]
			s += 0.2
		if not best.is_empty():
			var cam := Rules.front_dir()
			var rel := (w - o) * Vector3(1, 0, 1)
			var wide := rel - cam * rel.dot(cam)
			best.append(wide.normalized() * ASIDE if rel.dot(cam) < 0.0 else Vector3.ZERO)
			list.append(best)
	if list.is_empty():
		return {}
	list.sort_custom(func(x, y): return x[1] < y[1] if absf(x[1] - y[1]) > 0.05 else x[3] < y[3])
	list = list.slice(0, PORTS)
	var cam := Rules.front_dir()                          # the first body comes up on the side the camera sees, if both can start together
	if list.size() > 1 and list[1][1] < list[0][1] + 0.05 and ((list[1][0] as Vector3) - (list[0][0] as Vector3)).dot(cam) > 0.1:
		list.reverse()
	return {"join": list.map(func(x): return x[2]).max(), "ports": list, "node": n["id"]}


static func early(n: Dictionary, h: Dictionary) -> bool:
	## A line out of a relay node's machine by its door: drawn from beside the machine at once, not from inside it.
	if n["relay"] == "" or int(n["plaza"]) >= 0 or n["node_kind"] == "junction" or n.get("structure", "") == "forge":
		return false
	var p := ((h["pts"] as PackedVector3Array)[0] - (n["pos"] as Vector3)) * Vector3(1, 0, 1)
	return absf(p.length() - Rules.EXIT_R) < 0.05 and not (h["spans"] as Array).is_empty() and float(h["spans"][0]["s0"]) > EARLY.y


static func join_of(w: Dictionary, j: int) -> float:
	## The path metre at which body j is in its true place.
	return w["ports"][j % (w["ports"] as Array).size()][2]


static func out_of(w: Dictionary, seat: String, j: int, travel: float, place: Vector3, time: float) -> Array:
	## Body j, `travel` metres along its path (before the join): [feet, size, heading], [] = still below. `place` = where it will join.
	var k: int = j % (w["ports"] as Array).size()
	var port: Vector3 = w["ports"][k][0]
	var up: float = w["ports"][k][1]
	var lead := travel - up
	if lead > -OPEN_LEAD:
		_want(_key(w["node"], port.x, port.z), port, _port_r, seat, time, false)
	if lead < 0.0:
		return []
	var g := clampf(lead / maxf(float(w["ports"][k][2]) - up, 0.01), 0.0, 1.0)
	var rise := clampf(lead / (RISE_T * Rules.move_speed()), 0.0, 1.0)
	var p := port.lerp(place, g)
	p += (w["ports"][k][4] as Vector3) * smoothstep(0.0, 0.25, g) * (1.0 - smoothstep(0.25, 1.0, g))
	p.y = lerpf(port.y, place.y, g) + 0.55 * sin(PI * rise)            # a hop up out of the hole
	return [p, lerpf(0.35, 1.0, smoothstep(0.0, 0.8, rise)), place - port]


# ------------------------------------------------------------------ the irises (one flat disc each, shown only while open)
static func _key(node: int, x: float, z: float) -> Vector3i:
	return Vector3i(node, roundi(x * 5.0), roundi(z * 5.0))


static func _want(key: Vector3i, pos: Vector3, r: float, seat: String, time: float, top: bool) -> void:
	var u: Dictionary = _use.get(key, {})
	if u.is_empty():
		u = {"open": 0.0, "mi": null, "top": top}
		_use[key] = u
	u["t"] = time
	u["pos"] = pos
	u["r"] = r
	u["seat"] = seat


static func _family(vn) -> Script:
	## The machine family's script when `vn` is one of its machines (its irises are part of the model), else null. Looked up, not named:
	## this file also stands without that branch.
	if not _fam_seen:
		_fam_seen = true
		_fam = load("res://scripts/family.gd") if ResourceLoader.exists("res://scripts/family.gd") else null
	return _fam if _fam != null and is_instance_valid(vn) and _fam.machine(vn) != "" else null


static func step(host: Node3D, units: UnitView, sim: Sim, vis: Dictionary, dt: float) -> void:
	## Once a frame (HordeView.sync), after the lines are drawn.
	if sim.time < _last - 1.0:
		clear()
	_last = sim.time
	for key in _use.keys():
		var u: Dictionary = _use[key]
		var on: bool = sim.time - float(u["t"]) < 0.12
		u["open"] = move_toward(float(u["open"]), 1.0 if on else 0.0, dt / ((OPEN_T if u["top"] else SNAP_T) if on else SHUT_T))
		var mi = u["mi"]
		if mi != null and (not is_instance_valid(mi) or (mi as Node).get_parent() != host):
			mi = null                                   # (a new match's scene)
		var real := false                                # the machine's own iris
		var c: Dictionary = _cache.get(key.x, {}) if u["top"] else {}
		if not c.is_empty():
			var fam := _family(c["vn"])
			if fam != null:
				real = true
				for i in range((c["all"] as Array).size()):
					var m: Vector4 = c["all"][i]
					if _key(key.x, m.x, m.z) == key:
						fam.open_iris(c["vn"], i, smoothstep(0.0, 1.0, float(u["open"])))
		if float(u["open"]) <= 0.0 or real:
			if mi != null:
				(mi as Node3D).visible = false
			continue
		if mi == null:
			if _disc == null:
				_disc = _disc_mesh()
				_shader = load("res://shaders/iris.gdshader")
			mi = MeshInstance3D.new()
			mi.mesh = _disc
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = _shader
			mi.material_override = mat
			host.add_child(mi)
			u["mi"] = mi
		mi.visible = true
		mi.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * float(u["r"])), (u["pos"] as Vector3) + Vector3.UP * 0.03)
		var sm := mi.material_override as ShaderMaterial
		sm.set_shader_parameter("open", smoothstep(0.0, 1.0, float(u["open"])))
		if u.get("lit", "?") != u["seat"]:
			u["lit"] = u["seat"]
			sm.set_shader_parameter("glow", Rules.seat_color(u["seat"]))
	for i in range(_sp.size() - 1, -1, -1):
		var s: Array = _sp[i]
		var age: float = sim.time - float(s[0])
		if age < 0.0 or age > SPLASH_T:
			_sp.remove_at(i)
			continue
		var k := age / SPLASH_T
		units.add_blob(s[2], (s[1] as Vector3) + Vector3.UP * (0.1 + 1.6 * k - 1.7 * k * k), Vector3(0.55, 0.3, 0.55) * (1.0 - 0.8 * k) * float(s[3]) * 0.6)


static func _disc_mesh() -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	for i in range(24):
		v.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)))
		ix.append_array([0, 1 + i, 1 + (i + 1) % 24])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func clear() -> void:
	for u in _use.values():
		if u["mi"] != null and is_instance_valid(u["mi"]):
			(u["mi"] as Node).queue_free()
	for c in _cache.values():
		var fam := _family(c["vn"])
		if fam != null:
			for i in range((c["all"] as Array).size()):
				fam.open_iris(c["vn"], i, 0.0)
	_use.clear()
	_cache.clear()
	_ways.clear()
	_sp.clear()
