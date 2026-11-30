extends SceneTree
## Round 12 send ring (scripts/send_ring12.gd): the pure geometry - which sector a finger is on round the SOURCE node, which ring
## shape opens where, and the share keys. Headless:  Godot --headless --path . -s tests/test_send_ring12.gd   (exit 0 = all passed)

var failures := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("PASS  " + what)
	else:
		print("FAIL  " + what)
		failures += 1


func at(deg: float, r: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


func _init() -> void:
	var k := 2.0                                       # px per pt
	# circle: 25 upper-left, 50 upper-right, 75 lower-right, ALL lower-left (screen y down), band 62..106 pt
	check(SendRing12.hit("circle", at(-135, 84) * k, k) == "25", "circle: upper-left at r 84 = 25%")
	check(SendRing12.hit("circle", at(-45, 84) * k, k) == "50", "circle: upper-right = 50%")
	check(SendRing12.hit("circle", at(45, 84) * k, k) == "75", "circle: lower-right = 75%")
	check(SendRing12.hit("circle", at(135, 84) * k, k) == "all", "circle: lower-left = ALL")
	check(SendRing12.hit("circle", at(0, 84) * k, k) == "", "circle: straight right (the gap) = no sector")
	check(SendRing12.hit("circle", at(-135, 40) * k, k) == "", "circle: inside the core (r 40) = no sector")
	check(SendRing12.hit("circle", at(-135, 114) * k, k) == "25", "circle: 8 pt past the rim still picks (slack 10 pt)")
	check(SendRing12.hit("circle", at(-135, 130) * k, k) == "", "circle: far outside = no sector")
	# near-top opens down, near-bottom opens up
	check(SendRing12.hit("near-top", at(161.5, 84) * k, k) == "25", "near-top: 25% down-left")
	check(SendRing12.hit("near-top", at(18.5, 84) * k, k) == "all", "near-top: ALL down-right")
	check(SendRing12.hit("near-top", at(-90, 84) * k, k) == "", "near-top: nothing above the source")
	check(SendRing12.hit("near-bottom", at(-161.5, 94) * k, k) == "25", "near-bottom: 25% up-left (r 72..116)")
	check(SendRing12.hit("near-bottom", at(-18.5, 94) * k, k) == "all", "near-bottom: ALL up-right")
	check(SendRing12.hit("near-bottom", at(90, 94) * k, k) == "", "near-bottom: nothing below the source")
	# the shape round a source: circle inside the pit, near-top / near-bottom at the edges
	var pit := Rect2(47, 66, 692, 309)
	check(SendRing12.layout_for(Vector2(400, 220), pit, 1.0) == "circle", "a source mid-pit opens the full circle")
	check(SendRing12.layout_for(Vector2(400, 120), pit, 1.0) == "near-top", "a source near the pit's top opens down")
	check(SendRing12.layout_for(Vector2(400, 330), pit, 1.0) == "near-bottom", "a source near the bottom opens up")
	# share keys
	check(SendRing12.key_of(1.0) == "all" and SendRing12.key_of(0.75) == "75" and SendRing12.key_of(0.5) == "50" \
			and SendRing12.key_of(0.25) == "25", "fractions map to their sector keys")
	# every sector is a >= 44 pt touch target (depth and chord at the middle radius)
	for kind in SendRing12.LAYOUTS:
		var L: Dictionary = SendRing12.LAYOUTS[kind]
		var rr: Vector2 = L["r"]
		var s0: Array = L["sectors"][0]
		var chord := 2.0 * (rr.x + rr.y) / 2.0 * sin(deg_to_rad(float(s0[1]) - float(s0[0])) / 2.0)
		check(rr.y - rr.x >= 44.0 and chord >= 44.0, "%s sectors >= 44 pt (depth %.1f, chord %.1f)" % [kind, rr.y - rr.x, chord])
	print("test_send_ring12: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
