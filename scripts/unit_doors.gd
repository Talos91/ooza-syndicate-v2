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
## THE CIRCLE RULE (Daniele 2026-12-26: "units walk and jump through the tanks"; every machine stands inside the platform's dark inner circle):
## walking bodies keep to the slabs round it; they cross its edge only in the air, on the jump, above whatever the machine has there. Where a
## machine is and how high comes from its own triangles (shape()), so a changed model needs nothing here. tests/unit_clip.gd counts the overlaps.

const SHAPES := "res://assets/family/unit_shapes.res"    # written by tests/bake_unit_shapes.gd: again after any change of a machine or of the way in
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
	"GooGatling_T4": [Vector4(-2.3, 3.1, 1.08, 1.6), Vector4(2.3, 3.1, 1.08, 1.6), Vector4(-2.41, 5.5, -1.23, 1.7), Vector4(2.41, 5.5, -1.23, 1.7)],
	"Laser": [Vector4(-2.69, 2.95, 0.0, 1.6), Vector4(2.69, 2.95, 0.0, 1.6)],
}
const BREATH := 0.1                  # how far from its full size a machine may be and still count as standing
# per setting: [metres of path the jump takes, how far it rises over the opening]
const JUMP := {"B": [3.2, 1.2], "C": [2.4, 0.6]}
const INNER := 4.37                  # m: the platform's dark inner circle (measured with the machines' builder; the portals sit at 4.87)
const RIM := 7.6                     # m: the platform's edge
const FINE := 0.25                   # m: cell of a machine's height map
const HALF := 26                     # cells from its middle to its side
const SECT := 72                     # directions round it
const EDGE := 360                    # directions its outermost low parts are kept in
const TURNS := 36                    # take-off places tried round the circle
const FAR := 14.0                    # m of path before the end they may leave the column at the earliest
const SCREEN := 3.0                  # m: half the number screen and some: no jump crosses in front of it
const ABREAST := 0.5                # m between the lanes at the take-off, side by side as they walk
const OPENINGS := {20: 2, 40: 3, 70: 99}    # column size (units as shown) from which it goes in by so many openings at once; below = 1, 99 = all it has (Daniele 2026-12-27: "under 20 1, 20 - 40 2, 40 - 70 3, 70 + all")
const STROLL := 0.85                  # how slow they may walk to a near opening, times the column's speed; time still left over: they jump in early
const ASIDE := 2.0                   # m of way a jump clear of the screen is worth
const WAYS := 2                      # places a line takes off from at once, at least (two into the same opening if it uses one)
const HASTE := 1.6                   # the fastest they may walk to the take-off, times the column's speed
const OPEN_LEAD := 1.6               # m of path before the first body lands: the opening starts to open
const OPEN_T := 0.22
const SHUT_T := 0.35
const SPLASH_T := 0.3
# out
const PORTS := 2                     # portals at once: the two that can start first
const RISE_T := 0.3                  # s a body takes to come up
const RUN := 1.2                     # how much faster than the column a body from a portal may walk
const HURRY := 2.2                   # ... and at the most, if the bridge starts right at the door
const SLOW := 0.75                   # and how much slower
const TURN := 0.35                    # rad they may go against the line's way round the ring to join it
const SNAP_T := 0.07                 # s a portal takes to open: the body is already rising
const EARLY := 6.0      # a relay node has no portals: its bodies start this many metres along (clear of the machine), true from the second on
const JOIN := 0.4                    # m before the bridge every body is in its true place

static var _cache := {}              # node id -> {"vn", "all": [world Vector4], doors: {0|1: row}}
static var _ports := PackedVector3Array()   # the platform's floor portals (from its model), deck centre = origin
static var _port_r := 0.74
static var _use := {}                # "node:in:k" / "node:out:k" -> {"t": last wanted, "pos", "r", "seat", "open", "mi", "mat", "collar"}
static var _ways := {}               # line id -> [its points, way()]
static var _plans := {}              # "line id:in / out" -> [its points, machine, plan()]
static var _shapes := {}             # machine and how it stands -> shape()
static var _baked = null             # the same, worked out beforehand (SHAPES), so that no frame of a match waits for it
static var fresh := false            # tests, bake: work every shape out from its model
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
	if not is_instance_valid(vn) or n.get("build_kind", "") != "" or (n.get("structure", "") == "forge" and not LowStructures.on):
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
		var still := rest * now
		var all := _read(node, str(entry.get("model_key", ""))).map(func(m):
			var p: Vector3 = rest * (now * Vector3(m.x, m.y, m.z))
			return Vector4(p.x, p.y, p.z, m.w))
		c = {"vn": vn, "all": all, "shape": shape(node, str(entry.get("model_key", "")), still, n["pos"])}
		_cache[int(n["id"])] = c
	return c["all"]


static func _read(node: Node3D, key: String) -> Array:
	var out := []
	var fam := _family(node)
	if fam != null:
		for i in range(fam.mouths(node)):
			out.append(fam.mouth(node, i))
		if out.is_empty() and fam.is_juicer(node):           # its bowl: they land on the goo
			var b: Array = fam.bowl()
			var p: Vector3 = Slots3.art(node).global_transform * Vector3(b[0], float(b[1]) + 0.45, b[2])
			out.append(Vector4(p.x, p.y, p.z, b[3]))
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


# ------------------------------------------------------------------ the machine's shape
static func shape(node: Node3D, key: String, still: Transform3D, centre: Vector3) -> Dictionary:
	## A machine's shape, once per machine and way of standing on its platform: from SHAPES, or worked out here (measure()) if it is not there.
	key = shape_key(node, key, still, centre)
	if not _shapes.has(key):
		var had: Dictionary = {} if fresh else baked()
		_shapes[key] = had[key] if had.has(key) else measure(node, still, centre)
	return _shapes[key]


static func shape_key(node: Node3D, key: String, still: Transform3D, centre: Vector3) -> String:
	var fam := _family(node)
	key += "|" + (str(fam.machine(node)) if fam != null else "")
	var x := still * node.global_transform               # how it stands: turned with the view, or beside its platform's middle
	var p := x.origin - centre
	return key + "|%d|%.2f,%.2f,%.2f" % [posmod(roundi(rad_to_deg(x.basis.get_euler().y)), 360), p.x + 0.0001, p.y + 0.0001, p.z + 0.0001]


static func baked() -> Dictionary:
	if _baked == null:
		_baked = load(SHAPES).get_meta("shapes") if ResourceLoader.exists(SHAPES) else {}
	return _baked


static func measure(node: Node3D, still: Transform3D, centre: Vector3) -> Dictionary:
	## {"h": height map (FINE cells round the node), "reach": its outermost point a walking body can touch, per direction (feet, and the screen leaning out over the deck), "walk" / "arcs": worked out from
	## them per body size}. From the model's triangles, once per machine. (0.121 and 0.004: a point right on the cut or on a cell's line must fall the same way every time.)
	var h := PackedFloat32Array()
	h.resize(4 * HALF * HALF)
	var reach := PackedVector2Array()
	reach.resize(EDGE)
	var art := Slots3.art(node)
	for mi in (art if art != null else node).find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		if mesh == null or not (mi as MeshInstance3D).is_visible_in_tree():
			continue
		var x := Transform3D(Basis(), -centre) * still * (mi as MeshInstance3D).global_transform
		var f := x * mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := f[i]
			var ab := f[i + 1] - a
			var ac := f[i + 2] - a
			if maxf(a.y, a.y + maxf(ab.y, ac.y)) < 0.121:
				continue                              # (its floor plate)
			var k := int(ceil(sqrt(maxf(ab.length_squared(), maxf(ac.length_squared(), (ac - ab).length_squared()))) / FINE))
			for u in range(k + 1):
				for v in range(k + 1 - u):
					var p := a + ab * (float(u) / maxi(k, 1)) + ac * (float(v) / maxi(k, 1))
					var cx := int(floor(p.x / FINE + 0.004)) + HALF
					var cz := int(floor(p.z / FINE + 0.004)) + HALF
					if cx < 0 or cz < 0 or cx >= 2 * HALF or cz >= 2 * HALF or p.y < 0.121:
						continue
					h[cz * 2 * HALF + cx] = maxf(h[cz * 2 * HALF + cx], p.y)
					var r := Vector2(p.x, p.z).length()
					if r > INNER - 0.5 and p.y < 1.2:
						var t := posmod(roundi(atan2(p.z, p.x) / TAU * EDGE), EDGE)
						if r > reach[t].length():
							reach[t] = Vector2(p.x, p.z)
	return {"h": h, "reach": reach, "walk": {}, "arcs": {}}


static func _over(h: PackedFloat32Array, x: float, z: float, r: float) -> float:
	## The machine's highest point under a body of half width r.
	var top := 0.0
	for o in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7),
			Vector2(-0.7, -0.7), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
		var cx := int(floor((x + o.x * r) / FINE)) + HALF
		var cz := int(floor((z + o.y * r) / FINE)) + HALF
		if cx >= 0 and cz >= 0 and cx < 2 * HALF and cz < 2 * HALF:
			top = maxf(top, h[cz * 2 * HALF + cx])
	return top


static func half_width(faction: String) -> float:
	return 0.5 * UnitView.UNIT_SIZE * Rules.look_size(faction)


static func _walk(sh: Dictionary, b: float) -> PackedFloat32Array:
	## Per direction: the nearest a body of half width b walks past this machine ({} = no machine: the circle).
	var kb := roundi(b * 100.0)
	if not sh.is_empty() and sh["walk"].has(kb):
		return sh["walk"][kb]
	var w := PackedFloat32Array()
	w.resize(SECT)
	for i in range(SECT):
		w[i] = INNER + b
		if sh.is_empty():
			continue
		var out := Vector2.from_angle(i * TAU / SECT)
		for d in range(-45, 46):
			var e: Vector2 = sh["reach"][posmod(i * (EDGE / SECT) + d, EDGE)]
			var off := absf(out.cross(e))
			if e != Vector2.ZERO and off < b:
				w[i] = maxf(w[i], out.dot(e) + sqrt(b * b - off * off) + 0.05)
	if not sh.is_empty():
		var hard := w.duplicate()
		for i in range(SECT):                        # no corners: they swing out before it and back in after
			for d in range(-12, 13):
				w[i] = maxf(w[i], hard[posmod(i + d, SECT)] - absf(float(d)) * TAU / SECT * 2.0)
		sh["walk"][kb] = w
	return w


static func _near(w: PackedFloat32Array, a: float) -> float:
	var t := fposmod(a / TAU, 1.0) * SECT
	return lerpf(w[int(t) % SECT], w[(int(t) + 1) % SECT], t - floorf(t))


static func shape_of(n: Dictionary, entry: Dictionary) -> Dictionary:
	mouths(n, entry)
	return _cache.get(int(n["id"]), {}).get("shape", {})


static func rings(sim: Sim, h: Dictionary, vis: Dictionary) -> Array:
	## The platforms on a line's way: [centre, the nearest it walks per direction].
	var b := half_width(h["faction"])
	var out := []
	for id in h["route"]:
		var n: Dictionary = sim.nodes[int(id)]
		if int(n["plaza"]) >= 0 or n["node_kind"] == "junction":
			continue
		out.append([n["pos"], _walk(shape_of(n, vis.get(int(id), {})), b)])
	return out


static func on_slabs(all: Array, p: Vector3, fwd: Vector3, b: float, half: float) -> Vector3:
	## A body of the column at p: on a platform's ring its lanes move out from the circle and in from the edge (half = the outer lanes' distance
	## from the middle one).
	for c in all:
		var d := Vector2(p.x - (c[0] as Vector3).x, p.z - (c[0] as Vector3).z)
		var r := d.length()
		if r > RIM or r < 0.5:
			continue
		var along := smoothstep(0.4, 0.9, absf(fwd.x * -d.y + fwd.z * d.x) / r)
		var lo := _near(c[1], atan2(d.y, d.x))
		var least := maxf(r, lo)                         # a bridge right at the door: they come straight at the machine, and stop short of it all the same
		if along <= 0.0 and r >= lo:
			return p
		var hi := RIM - b
		var k := clampf((hi - lo) / maxf(2.0 * half, 0.01), 0.3, 1.0)
		var mid := clampf(Rules.BRAWL_RING, lo + half * k, maxf(lo + half * k, hi - half * k))
		var to := maxf(mid + (r - Rules.BRAWL_RING) * k, minf(r, lo)) if r > Rules.EXIT_R + 1.0 else r
		to = lerpf(least, maxf(to, lo), along)
		return Vector3(p.x + d.x * (to / r - 1.0), p.y, p.z + d.y * (to / r - 1.0))
	return p


static func _deck(w: PackedFloat32Array, a: float, r: float, b: float) -> Vector3:
	r = maxf(minf(r, RIM - b), _near(w, a))
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


# ------------------------------------------------------------------ in (and out of the juicer, the same way backwards)
static func _arc(from: Vector3, to: Vector3, rise: float, u: float) -> Vector3:
	var q := from.lerp(to, pow(u, 1.1))
	var h := to.y - from.y
	var top := h + rise
	var tt := 1.0 / (1.0 + sqrt(maxf(0.0, 1.0 - h / top)))
	q.y = from.y + top * (1.0 - pow((u - tt) / tt, 2.0))
	return q


static func _land(m: Vector4, a: float, lane: float) -> Vector3:
	## Where in opening m (from the node's middle) a body coming from direction a goes in: a wide one (the bowl) on their side of it.
	var out := Vector3(cos(a), 0.0, sin(a))
	var aside := Vector3(-out.z, 0.0, out.x)
	return Vector3(m.x, m.y, m.z) + (out * (m.w * 0.5 - 1.3) + aside * lane * 0.5 if m.w > 3.0 else out * m.w * 0.15 + aside * lane * m.w * 0.16)


static func _arcs(sh: Dictionary, all: Array, b: float) -> Array:
	## Every free way through the air: [opening, direction of the take-off, its distance from the middle, rise]; free = no part of the machine is
	## higher than the body's feet anywhere under it. (None free: the least bad.)
	var kb := roundi(b * 100.0) + (0 if way_in == "B" else 1000)
	if sh["arcs"].has(kb):
		return sh["arcs"][kb]
	var peak: float = Array(sh["h"]).max()
	var w := _walk(sh, b)
	var out := []
	for i in range(all.size()):
		var m: Vector4 = all[i]
		var least := INF
		var bad := []
		var had := false
		for t in range(TURNS):
			var a := t * TAU / TURNS
			var r := minf(_near(w, a) + 0.15 + ABREAST, RIM - b - 0.1)
			var out_a := Vector3(cos(a), 0.0, sin(a))
			var mid := _land(m, a, 0.0)
			if Vector2(out_a.x * r - mid.x, out_a.z * r - mid.z).length() > 7.5:
				continue
			for rise in [float(JUMP[way_in][1]), float(JUMP[way_in][1]) + 0.9]:
				var hit := 0.0
				for lane: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:   # the middle lane and the outer ones, either way round
					var from: Vector3 = out_a * (r + lane.x * ABREAST)
					var to := _land(m, a, lane.y)
					for s in range(1, 15):
						var p := _arc(from, to, rise, s * 0.06)
						if p.y < peak:
							hit += maxf(0.0, _over(sh["h"], p.x, p.z, b + 0.1) - p.y)
						if hit > least:
							break
					if hit > least:
						break
				if hit <= 0.02:
					out.append([i, a, r, rise])
					had = true
					least = 0.02                      # (one is free: the others are left at their first touch)
					break
				if hit < least:
					least = hit
					bad = [i, a, r, rise]
		if not had and not bad.is_empty():
			bad.append(least)
			out.append(bad)
	if out.any(func(x): return x.size() == 4):
		out = out.filter(func(x): return x.size() == 4)
	sh["arcs"][kb] = out
	return out


static func plan_of(n: Dictionary, entry: Dictionary, h: Dictionary, inward: bool) -> Dictionary:
	## plan(), worked out once per line and machine.
	var all := mouths(n, entry)
	if all.is_empty():
		return {}
	var key := "%d:%s" % [int(h["id"]), "in" if inward else "out"]
	var c: Array = _plans.get(key, [])
	if c.is_empty() or c[0] != h["pts"] or not is_same(c[1], _cache[int(n["id"])]):
		if inward and float(h["L"]) - float(h["s"]) > _comes_on(h) + 4.0:
			return {}                                 # (not there yet: it may still grow or shrink)
		if _plans.size() > 256:
			_plans.erase(_plans.keys()[0])
		# how many openings: from its size as it arrives, kept to its last body
		var many: int = c[3] if not c.is_empty() and c[0] == h["pts"] else (openings(h) if inward else 1)
		var in_already: Dictionary = c[2].get("done", {}) if not c.is_empty() and c[0] == h["pts"] else {}
		c = [h["pts"], _cache[int(n["id"])], near(n, all, h, many) if inward else plan(n, all, h), many]
		if inward and not c[2].is_empty():
			c[2]["done"] = in_already                 # (bodies that are in)
		_plans[key] = c
	return c[2]


static func openings(h: Dictionary) -> int:
	## How many openings a column of this size goes in by (OPENINGS); units still coming out of its vat count.
	var size := Rules.shown(maxf(h["units"], h["ordered"]) if h["streaming"] else h["units"])
	var many := 1
	for from in OPENINGS:
		if size >= from: many = OPENINGS[from]
	return many


static func _comes_on(h: Dictionary) -> float:
	## Metres before its end at which a line comes onto its last platform.
	var spans: Array = h["spans"]
	return (float(h["L"]) * 0.5 if spans.is_empty() else float(h["L"]) - float(spans[-1]["s1"])) + 0.6


static func near(n: Dictionary, all: Array, h: Dictionary, many: int) -> Dictionary:
	## How a line goes in: {"node", "c", "b", "w": metres of path in the air, "legs": [{"m": opening, "f": metres before the end they leave the column at,
	## "a0", "r0": where that is, "da", "r": how far round and where they take off, "rise", "e": metres before the end they are in}]}: body j takes
	## leg j % legs. The `many` openings closest to where the line comes onto the platform (Daniele 2026-12-27: "they should always enter from the
	## closest one"), nearest first, each from the nearest free side of its rim.
	var o: Vector3 = n["pos"]
	var L: float = h["L"]
	var b := half_width(h["faction"])
	var sh: Dictionary = _cache[int(n["id"])]["shape"]
	var w: float = JUMP[way_in][0]
	var f := _comes_on(h)
	var p3: Vector3 = Sim.sample(h, L - f)[0]
	var p := Vector2(p3.x - o.x, p3.z - o.z)
	var a0 := p.angle()
	var local := all.map(func(m): return Vector4(m.x - o.x, m.y - o.y, m.z - o.z, m.w))
	var ways := _arcs(sh, local, b)
	var order := range(all.size())
	order.sort_custom(func(x, y): return _off(p, local[x]) < _off(p, local[y]))
	many = mini(many, all.size())
	var legs := []
	var used := 0
	for k: int in order + order.slice(0, 1):         # (last: a second place to jump from, if it uses one opening only)
		var again: bool = legs.any(func(g): return g["k"] == k)
		if used >= many and not again or again and legs.size() >= WAYS:
			continue
		var pick := {}
		for x in ways:
			if x[0] != k:
				continue
			var da := wrapf(float(x[1]) - a0, -PI, PI)
			var m: Vector4 = local[k]
			var d := Vector2(da * 6.0, p.length() - float(x[2])).length()     # the way on the deck
			var pace := d / maxf(f - w, 0.3)
			var cost := d + Vector2(cos(x[1]) * x[2] - m.x, sin(x[1]) * x[2] - m.z).length() + (10.0 + pace if pace > HASTE else 0.0) \
					+ (ASIDE if _hides(m, float(x[1]), float(x[2])) else 0.0)
			for g in legs:                               # (not where others jump already)
				cost += 1.5 * maxf(0.0, 1.0 - absf(wrapf(float(x[1]) - float(g["a"]), -PI, PI)) / 0.5)
			if pick.is_empty() or cost < pick["cost"]:
				pick = {"k": k, "a": float(x[1]), "cost": cost, "pace": pace, "m": m, "f": f, "a0": a0, "r0": p.length(), "da": da, "r": float(x[2]),
						"rise": float(x[3]), "e": maxf(0.0, f - w - maxf(d, 0.6) / STROLL)}
		if pick.is_empty() or (not legs.is_empty() and pick["pace"] > HASTE) or (again and pick["cost"] > legs[0]["cost"] + 2.0):
			many = used                               # (it cannot be reached in time: no farther one instead of it)
			continue
		legs.append(pick)
		if not again:
			used += 1
	if legs.is_empty():
		return {}
	return {"node": int(n["id"]), "c": Vector3(o.x, 0.0, o.z), "b": b, "w": w, "legs": legs, "walk": _walk(sh, b), "in": true,
			"y": (h["pts"] as PackedVector3Array)[-1].y, "from": p}


static func _off(p: Vector2, m: Vector4) -> float:
	return p.distance_to(Vector2(m.x, m.z))


static func plan(n: Dictionary, all: Array, h: Dictionary) -> Dictionary:
	## How a line leaves the juicer: near()'s way backwards, from the openings and take-offs it leaves at about its own walking speed.
	var o: Vector3 = n["pos"]
	var L: float = h["L"]
	var spans: Array = h["spans"]
	var b := half_width(h["faction"])
	var sh: Dictionary = _cache[int(n["id"])]["shape"]
	var w: float = JUMP[way_in][0]
	var last := minf(FAR, L * 0.5 if spans.is_empty() else float(spans[0]["s0"]) + 0.6)
	var at := func(left: float) -> Vector2:
		var p: Vector3 = Sim.sample(h, left)[0]
		return Vector2(p.x - o.x, p.z - o.z)
	var local := all.map(func(m): return Vector4(m.x - o.x, m.y - o.y, m.z - o.z, m.w))
	var ways := _arcs(sh, local, b)
	var best := {}
	var f := last
	while f > w + 0.6:
		var p: Vector2 = at.call(f)
		var a0 := p.angle()
		var on := wrapf((at.call(f - 0.4) as Vector2).angle() - a0, -PI, PI)
		var dir := signf(on) if absf(on) > 0.02 else 0.0
		for x in ways:
			var da := wrapf(float(x[1]) - a0, -PI, PI)
			var back := maxf(0.0, -dir * da)
			var pace: float = Vector2(da * 6.0, p.length() - float(x[2])).length() / (f - w)
			var m: Vector4 = local[x[0]]
			var cost := absf(log(maxf(pace, 0.2))) + maxf(0.0, pace - HASTE) * 6.0 + back * 4.0 + m.y * 0.08 \
					+ Vector2(cos(x[1]) * x[2] - m.x, sin(x[1]) * x[2] - m.z).length() * 0.08 + f * 0.02 + (3.0 if _hides(m, float(x[1]), float(x[2])) else 0.0)
			var id := Vector2i(x[0], roundi(float(x[1]) * 100.0))
			if not best.has(id) or cost < best[id]["cost"]:
				best[id] = {"k": x[0], "a": float(x[1]), "cost": cost, "m": m, "e": 0.0, "f": f, "a0": a0, "r0": p.length(), "da": da, "r": float(x[2]), "rise": float(x[3])}
		f -= 0.5
	if best.is_empty():
		return {}
	# WAYS at once, each from a place of its own, so that they do not stand on each other: the best, then the next best far enough from it
	var rest := best.values()
	var legs := []
	var first := INF
	while legs.size() < WAYS:
		var pick := {}
		var least := INF
		for x in rest:
			var cost: float = x["cost"]
			for y in legs:
				cost += 1.5 * maxf(0.0, 1.0 - absf(wrapf(x["a"] - y["a"], -PI, PI)) / 0.5)
				if x["k"] == y["k"]:
					cost += 0.5 if (x["m"] as Vector4).w < 3.0 else 0.1
			if cost < least:
				least = cost
				pick = x
		first = minf(first, least)
		if pick.is_empty() or least > first + 1.0:
			break
		legs.append(pick)
		rest.erase(pick)
	return {"node": int(n["id"]), "c": Vector3(o.x, 0.0, o.z), "b": b, "w": w, "legs": legs, "walk": _walk(sh, b), "in": false,
			"y": (h["pts"] as PackedVector3Array)[0].y}


static func _hides(m: Vector4, a: float, r: float) -> bool:
	## The jump from direction a goes over the machine's front, where its screen shows the number.
	var cam := Rules.front_dir()
	var side := Vector3.UP.cross(cam)
	var from := Vector3(cos(a) * r, 0.0, sin(a) * r)
	var to := _land(m, a, 0.0)
	for u in [0.1, 0.3, 0.5]:
		var p := from.lerp(to, u)
		if p.dot(cam) > 1.0 and absf(p.dot(side)) < SCREEN:
			return true
	return false


static func far(p: Dictionary, j: int) -> float:
	return p["legs"][j % (p["legs"] as Array).size()]["f"]


static func into(p: Dictionary, seat: String, j: int, lane: float, lane_w: float, left: float, walk: Vector3, time: float) -> Array:
	## Body j with `left` metres of path to go (out: come): [feet, size (0 = it is in), stretch, heading, in the air], [] = it still walks in the
	## column at `walk`.
	var g: Dictionary = p["legs"][j % (p["legs"] as Array).size()]
	if left >= float(g["f"]):
		return []
	var f: float = float(g["f"]) - float(g["e"])
	left -= float(g["e"])                               # (they are in that much before the line's end)
	var w: float = p["w"]
	var c: Vector3 = p["c"] + Vector3.UP * float(p["y"])
	var m: Vector4 = g["m"]
	if left < 0.0:
		return [c + _land(m, float(g["a0"]) + float(g["da"]), lane), 0.0, 0.0, Vector3.FORWARD, true]
	if left - w < OPEN_LEAD and m.w < 3.0:
		_want(_key(p["node"], c.x + m.x, c.z + m.z), Vector3(c.x + m.x, m.y + c.y, c.z + m.z), m.w * 0.5, seat, time, true)
	var way := 1.0 if p["in"] else -1.0
	if left >= w:                                       # on the deck: round the circle to the take-off, the lanes side by side
		var q := _to(p, g, lane, lane_w, left)
		var on := (_to(p, g, lane, lane_w, maxf(left - 0.2, w)) - _to(p, g, lane, lane_w, left + 0.2)) * way
		return [walk.lerp(c + q, smoothstep(f, lerpf(f, w, 0.3), left)), 1.0, 0.0, on, false]
	var u := clampf(1.0 - left / w, 0.0, 1.0)
	var from := _to(p, g, lane, lane_w, w)
	var to := _land(m, float(g["a0"]) + float(g["da"]), lane)
	return [c + _arc(from, to, g["rise"], u), lerpf(1.0, 0.3, smoothstep(0.86, 1.0, u)), 0.2 * absf(1.0 - u / 0.7) * smoothstep(0.0, 0.15, u), (to - from) * way, true]


static func _to(p: Dictionary, g: Dictionary, lane: float, lane_w: float, left: float) -> Vector3:
	var k := clampf((float(g["f"]) - float(g["e"]) - left) / maxf(float(g["f"]) - float(g["e"]) - float(p["w"]), 0.01), 0.0, 1.0)
	var a: float = float(g["a0"]) + float(g["da"]) * k
	var turn: float = signf(g["da"]) * (1.0 if p["in"] else -1.0)
	var r := lerpf(g["r0"], g["r"], smoothstep(0.0, 1.0, k)) - turn * lane * lerpf(lane_w, ABREAST, k)
	return _deck(p["walk"], a, r, p["b"])


static func landing(p: Dictionary, j: int, lane: float) -> Vector3:
	var g: Dictionary = p["legs"][j % (p["legs"] as Array).size()]
	return (p["c"] as Vector3) + Vector3.UP * float(p["y"]) + _land(g["m"], float(g["a0"]) + float(g["da"]), lane)


static func in_now(seat: String, p: Dictionary, j: int, lane: float, time: float) -> void:
	## Body j has gone in (the moment it used to vanish at the door).
	landed += 1
	if Juice.reduced():
		return
	if _sp.size() < 32:
		_sp.append([time, landing(p, j, lane), seat, float(p["legs"][j % (p["legs"] as Array).size()]["m"].w)])


# ------------------------------------------------------------------ out
static func has_ports(n: Dictionary) -> bool:
	if RelayLook.handles(n) and int(n["plaza"]) < 0:       # (a Dynamo relay stands on the normal platform: its units use the portals, its juicer's too)
		return true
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


static func way_of(n: Dictionary, entry: Dictionary, h: Dictionary) -> Dictionary:
	## way(), worked out once per line (again if its path changes).
	var c: Array = _ways.get(h["id"], [])
	if c.is_empty() or c[2] != n["id"] or c[0] != h["pts"]:
		if _ways.size() > 256:
			_ways.clear()
		c = [h["pts"], way(n, h, shape_of(n, entry)), n["id"]]
		_ways[h["id"]] = c
	elif not (c[1] as Dictionary).is_empty():            # the machine may have changed, or not have stood yet when the line was sent
		c[1]["walk"] = _walk(shape_of(n, entry), c[1]["b"])
	return c[1]


static func way(n: Dictionary, h: Dictionary, sh := {}) -> Dictionary:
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
	var b := half_width(h["faction"])
	var walk := _walk(sh, b)
	var at := func(s: float) -> Vector2:
		var e: Vector3 = Sim.sample(h, s)[0]
		return Vector2(e.x - o.x, e.z - o.z)
	var list := []
	for run in [RUN, HASTE, HURRY]:                       # a bridge right at the door: two portals at once, if need be at a run
		list = _ups(n, sh, at, walk, b, last, p0.y, run)
		if list.size() >= PORTS and list.map(func(x): return x[1]).min() < 0.1:
			break
	if list.is_empty():
		return {}
	list.sort_custom(func(x, y): return x[1] < y[1] if absf(x[1] - y[1]) > 0.05 else x[3] < y[3])
	list = list.slice(0, PORTS)
	var cam := Rules.front_dir()                          # the first body comes up on the side the camera sees, if both can start together
	if list.size() > 1 and list[1][1] < list[0][1] + 0.05 and ((list[1][0] as Vector3) - (list[0][0] as Vector3)).dot(cam) > 0.1:
		list.reverse()
	return {"join": list.map(func(x): return x[2]).max(), "ports": list, "node": n["id"], "c": Vector3(o.x, p0.y, o.z), "walk": walk, "b": b}


static func _ups(n: Dictionary, sh: Dictionary, at: Callable, walk: PackedFloat32Array, b: float, last: float, y: float, run: float) -> Array:
	## way(): every portal whose bodies reach the line in time at `run` times its speed: [where, path metre it comes up at, joins at, off the pace].
	var o: Vector3 = n["pos"]
	var list := []
	for tight in [false, true]:                          # a portal the machine stands on only if there is no other
		for p in ports():
			if not sh.is_empty() and (_over(sh["h"], p.x, p.z, b * 0.85) > 0.15) != tight:
				continue
			var a := atan2(p.z, p.x)
			var best := []
			var s := minf(INNER + b - Rules.EXIT_R, last)  # (nearer the door the line is still inside the circle)
			while s <= last + 0.001:
				var e: Vector2 = at.call(s)
				var da := wrapf(e.angle() - a, -PI, PI)
				var on := wrapf((at.call(s + 0.3) as Vector2).angle() - (at.call(s - 0.3) as Vector2).angle(), -PI, PI)
				var pr := Vector2(p.x, p.z).length()
				var d := Vector2(da * maxf(0.5 * (e.length() + pr), INNER + b), e.length() - pr).length()
				if d > 0.5 and d <= s * run and da * signf(on) > -TURN:
					var up := maxf(0.0, s - d / SLOW)
					var off := absf(d / (s - up) - 1.0)
					if best.is_empty() or up < best[1] - 0.05 or (up < best[1] + 0.05 and off < best[3]):
						best = [Vector3(o.x + p.x, y, o.z + p.z), up, s, off]
				s += 0.2
			if not best.is_empty():
				list.append(best)
		if not list.is_empty():
			break
	return list


static func early(n: Dictionary, entry: Dictionary, h: Dictionary) -> Vector2:
	## A line out of a relay node's machine by its door: drawn from beside the machine at once, not from inside it:
	## (the path metre its bodies start at, the one from which that is true), ZERO = not such a line.
	if n["relay"] == "" or int(n["plaza"]) >= 0 or n["node_kind"] == "junction" or n.get("structure", "") == "forge":
		return Vector2.ZERO
	var p := ((h["pts"] as PackedVector3Array)[0] - (n["pos"] as Vector3)) * Vector3(1, 0, 1)
	if absf(p.length() - Rules.EXIT_R) > 0.05 or (h["spans"] as Array).is_empty():
		return Vector2.ZERO
	var from := _near(_walk(shape_of(n, entry), half_width(h["faction"])), atan2(p.z, p.x)) - Rules.EXIT_R
	var to := minf(EARLY, float(h["spans"][0]["s0"]))   # (a bridge right at the door: by the time they are on it)
	return Vector2(from, to) if to > from + 0.5 else Vector2.ZERO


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
	var p := _round(w, port, place, g)
	var on := _round(w, port, place, minf(g + 0.04, 1.0)) - _round(w, port, place, maxf(g - 0.04, 0.0))
	p.y = lerpf(port.y, place.y, g) + 0.55 * sin(PI * rise)            # a hop up out of the hole
	return [p, lerpf(0.35, 1.0, smoothstep(0.0, 0.8, rise)), on]


static func _round(w: Dictionary, port: Vector3, place: Vector3, g: float) -> Vector3:
	## From a portal out onto the slabs and round the circle to `place`.
	var c: Vector3 = w["c"]
	var p := Vector2(port.x - c.x, port.z - c.z)
	var e := Vector2(place.x - c.x, place.z - c.z)
	var a := p.angle() + wrapf(e.angle() - p.angle(), -PI, PI) * lerpf(g * g, g, smoothstep(0.0, 0.5, g))   # (outwards first, then round)
	var r := lerpf(p.length(), e.length(), smoothstep(0.0, 0.6, g))
	var clear := minf(_near(w["walk"], a), RIM - float(w["b"]))
	r = lerpf(r, maxf(minf(r, RIM - float(w["b"])), clear), smoothstep(0.0, 0.15, g) * (1.0 - smoothstep(0.85, 1.0, g)))
	if g > 0.15:                                         # clear of the machine to the last step (its place at the join is)
		r = maxf(r, clear)
	return Vector3(c.x + cos(a) * r, port.y, c.z + sin(a) * r)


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
	_plans.clear()
	_sp.clear()
