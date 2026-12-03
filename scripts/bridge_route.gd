class_name BridgeRoute
## ROUTED BRIDGES (0.30.7, bridges-0307; Daniele 2026-12-02: mockup B for all maps, "Keep travel times"). A baked 3.0 map's deck
## may carry a route (References/Ooze Syndicate maps 3.0/generator/route3.py): it leaves its platform RADIALLY at a port, bends
## only on the bridge kit's radii and plugs radially into the other rim. Layout edge fields: route {start, h, segs, portA, portB},
## path [[x, y] ...] rim to rim (0.5 m samples; Sim walks it), L = the route's length, nomL / nomDeck = the link's NOMINAL metres
## (the 0.30.6 rim-to-rim / deck length, kept as data and for test_maps4 tier honesty). BRIDGE SPEED (Daniele 2026-12-03): Sim
## times a crossing by the DRAWN length at the one Rules.deck_speed(), so a longer route takes longer (no warp).
## Layout (x, y) = Godot (x, z); layout headings are degrees CCW in that (x, y) frame; segs ["line", m] / ["arc", r, deg].
## The bridge kit sweeps in its own frame: a layout point (x, y) is kit (x, -y), headings and turns change sign.

const BKit := preload("res://scripts/bridge_kit.gd")
const RELAY_PIECE := 3.84            # a relay deck is laid in pieces of about one kit tile (retract slides them, ghosts follow)


static func routed(g: Dictionary) -> bool:
	return g.has("route") and g.has("path")


static func frame(g: Dictionary, s: float) -> Array:
	## [Vector3 position (y 0), float layout heading deg] at arc length s from the route's start (A); beyond either end the
	## path carries on straight along its end heading (a retracting deck slides into the platform that way).
	var r: Dictionary = g["route"]
	var x: float = float(r["start"][0])
	var y: float = float(r["start"][1])
	var h: float = float(r["h"])
	if s <= 0.0:
		return [Vector3(x + cos(deg_to_rad(h)) * s, 0.0, y + sin(deg_to_rad(h)) * s), h]
	var left := s
	for sg in r["segs"]:
		if str(sg[0]) == "line":
			var L: float = float(sg[1])
			var t := minf(left, L)
			x += cos(deg_to_rad(h)) * t
			y += sin(deg_to_rad(h)) * t
			left -= t
		else:
			var rad: float = float(sg[1])
			var a: float = float(sg[2])
			var L2 := rad * deg_to_rad(absf(a))
			var t2 := minf(left, L2)
			var da := a * (t2 / maxf(L2, 1e-6))
			var sgn := 1.0 if a > 0.0 else -1.0
			var cx := x - sin(deg_to_rad(h)) * rad * sgn
			var cy := y + cos(deg_to_rad(h)) * rad * sgn
			h += da
			x = cx + sin(deg_to_rad(h)) * rad * sgn
			y = cy - cos(deg_to_rad(h)) * rad * sgn
			left -= t2
		if left <= 1e-6:
			return [Vector3(x, 0.0, y), h]
	return [Vector3(x + cos(deg_to_rad(h)) * left, 0.0, y + sin(deg_to_rad(h)) * left), h]


static func xf(g: Dictionary, s: float, reverse := false) -> Transform3D:
	## The deck frame at s: origin on the centre line, +X along the path (toward B, or toward A when reverse).
	var f := frame(g, s)
	var hd: float = float(f[1]) + (180.0 if reverse else 0.0)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-hd)), f[0])


static func length(g: Dictionary) -> float:
	var t := 0.0
	for sg in g["route"]["segs"]:
		t += float(sg[1]) if str(sg[0]) == "line" else float(sg[1]) * deg_to_rad(absf(float(sg[2])))
	return t


static func split(segs: Array, s0: float, s1: float) -> Array:
	## The part of a seg list between arc lengths s0 and s1, as its own seg list (layout frame).
	var out := []
	var at := 0.0
	for sg in segs:
		var is_line := str(sg[0]) == "line"
		var L: float = float(sg[1]) if is_line else float(sg[1]) * deg_to_rad(absf(float(sg[2])))
		var lo := maxf(s0, at)
		var hi := minf(s1, at + L)
		if hi - lo > 1e-5:
			if is_line:
				out.append(["line", hi - lo])
			else:
				out.append(["arc", float(sg[1]), float(sg[2]) * (hi - lo) / L])
		at += L
	return out


static func pieces(sim: Sim, ei: int, piece_len: float) -> Array:
	## The routed deck of edge ei as bridge-kit sweeps: one piece (piece_len <= 0) or pieces of about piece_len m. Each piece is a
	## Pier_Bridge3 root (MapBatch: merged while still, polled on a relay) with origin = its start on the centre line, +X along the
	## path there; meta deck_len (its length: RelayView's ghosts), route_s0 / route_s1 (where it lies on the path). The first and the
	## last piece are cut on their platform's rim.
	var e: Dictionary = sim.edges[ei]
	var g: Dictionary = e["geo"]
	var L := length(g)
	var n := 1 if piece_len <= 0.0 else maxi(1, roundi(L / piece_len))
	var out := []
	var ca: Vector3 = sim.nodes[e["a"]]["pos"]
	var cb: Vector3 = sim.nodes[e["b"]]["pos"]
	for k in range(n):
		var s0 := L * k / n
		var s1 := L * (k + 1) / n
		var root := BKit._root("route")
		root.name = "Pier_Route_%d_%d" % [ei, k]
		root.transform = xf(g, s0)
		var inv := root.transform.affine_inverse()
		var segs := []
		for sg in split(g["route"]["segs"], s0, s1):     # layout -> kit: turns change sign
			segs.append(["line", float(sg[1])] if str(sg[0]) == "line" else ["arc", float(sg[1]), -float(sg[2])])
		var cap_a = null
		var cap_b = null
		if k == 0:
			var c := inv * Vector3(ca.x, 0.0, ca.z)
			cap_a = [Vector2(c.x, -c.z), BKit.rim_r()]
		if k == n - 1:
			var c2 := inv * Vector3(cb.x, 0.0, cb.z)
			cap_b = [Vector2(c2.x, -c2.z), BKit.rim_r()]
		BKit._art(root, BKit.sweep(Vector2.ZERO, 0.0, segs, cap_a, cap_b))
		root.set_meta("deck_len", s1 - s0)
		root.set_meta("route_s0", s0)
		root.set_meta("route_s1", s1)
		out.append(root)
	return out


static func slide_xf(g: Dictionary, base: Transform3D, s0: float, shift: float) -> Transform3D:
	## A deck piece laid at s0 (base = its build transform) moved `shift` m along the path (negative: toward A): the same piece
	## re-placed on the path frame there (rigid; beyond an end it carries straight on into the platform).
	return xf(g, s0 + shift) * xf(g, s0).affine_inverse() * base
