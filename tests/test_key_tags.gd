extends "res://tests/hud_i5_shots.gd"
## THE TAGS OF THE BUILD KEYS (Daniele 2027-01-02: "GOOKET, JUICER not goket and juice"): every key a machine or a relay can offer is opened
## in the real match; the word really drawn (TextProbe) must be the full name, inside its box, above the 12.5 pt floor, with air between the
## letters of GOOKET and JUICER; the Gooket key and card show the missile; no key touches another or leaves the screen.
##   Godot --headless --path . --script res://tests/test_key_tags.gd -- --hud-i5 --mobile --no-notice --no-telemetry --no-account --pt-height=393 size=916x393
const FULL := {"VAT": "VAT", "MACHINEGOON": "GOOKET", "LASER": "LASER", "FORGE": "JUICER", "JUICER": "JUICER", "UPGRADE": "UPGRADE"}
var seen := {}


func _drawn(ci: CanvasItem) -> Array:
	return (TextProbe.items.get(ci.get_instance_id(), {}) as Dictionary).get("list", []).filter(func(d): return d.has("t"))   # (the frames are notes too)


func _keys(where: String) -> void:
	var vp: Vector2 = root.get_visible_rect().size
	var k := Hud12.px(vp)
	var rects := []
	for a in m.hud.inspector_actions:
		var w: Control = a["button"]
		w.queue_redraw()
	(m.hud.inspector.get_meta("card") as Control).queue_redraw()
	await process_frame
	await process_frame
	for a in m.hud.inspector_actions:
		var w: Control = a["button"]
		var r: Rect2 = w.bbox_global()
		_say(Rect2(Vector2.ZERO, vp).grow(0.6).encloses(r), "%s: key %s on the screen" % [where, w.kind])
		for o in rects:
			_say(not r.grow(-1.0).intersects(o), "%s: key %s touches no other key" % [where, w.kind])
		rects.append(r)
		if not FULL.has(w.kind):
			continue
		var l := _drawn(w)
		_say(not l.is_empty(), "%s: key %s is drawn" % [where, w.kind])
		if l.is_empty():
			continue
		var t: Dictionary = l[0]
		var u: float = w.size.x / HudI5.KEY_SZ.x
		var box := HudI5.slot(HudI5.ACTION_NAME[0], HudI5.ACTION_NAME[1], HudI5.ACTION_NAME[2], HudI5.ACTION_NAME[3], u)
		seen[w.kind] = t["t"]
		_say(t["t"] == FULL[w.kind], "%s: key %s says %s (drawn: %s)" % [where, w.kind, FULL[w.kind], t["t"]])
		_say(t["r"].position.x >= box.position.x - 0.5 and t["r"].end.x <= box.end.x + 0.5, "%s: %s is %.0f px wide in a box of %.0f" % [where, t["t"], t["r"].size.x, box.size.x])
		_say(int(t["fs"]) >= int(12.5 * k), "%s: %s stands at %d px, floor %d" % [where, t["t"], t["fs"], int(12.5 * k)])
		if t["t"] in ["GOOKET", "JUICER"]:
			var tight := HudP1.RUSSO.get_string_size(t["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, t["fs"]).x
			_say(t["r"].size.x >= tight + 0.9 * k * (str(t["t"]).length() - 1), "%s: %s has air between its letters (%.0f px, tight %.0f)" % [where, t["t"], t["r"].size.x, tight])


func _run() -> void:
	tag = _arg("size", "916x393")
	var pt := Vector2(float(tag.get_slice("x", 0)), float(tag.get_slice("x", 1)))
	root.size = Vector2i((pt * 2.75).round())
	TextProbe.on = true
	var map := ""
	for f in DirAccess.get_files_at("res://maps4"):
		if f.begins_with("Y-07") and f.ends_with(".json"):
			map = "res://maps4/" + f
	load("res://scripts/main.gd").relaunch = {"faction": "null", "rival": "ember", "mode": "1v1", "map": map, "colour": "faction"}
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await _wait(4.0)
	m.ais.clear()
	m.paused = true
	var vp: Vector2 = root.get_visible_rect().size
	print("TAGS %s: %s px = %.0f x %.0f pt, i5 %s" % [tag, vp, vp.x * UiKit.pt_per_px(vp), vp.y * UiKit.pt_per_px(vp), HudI5.on()])
	for n in m.sim.nodes:
		if n.get("node_kind", "") == "junction" or Sim.node_category(n) == "special" or str(n["relay"]) == "launcher":
			continue
		if str(n["owner"]) not in ["", m.HUMAN]:                # (taking the rival's only machine ends the match)
			continue
		var relay := str(n["relay"]) != ""
		for st in (["", "laser", "forge"] if relay else ["vat", "machinegoon"]):
			var was := [n["structure"], n["owner"], n["units"]]
			n["structure"] = st
			n["owner"] = m.HUMAN
			n["units"] = 90.0
			m.paused = false
			m.hud.inspect(n["id"], m.cam)
			await _wait(0.5)
			m.paused = true
			var where := "node %d %s %s" % [n["id"], n["relay"], st]
			_say(m.hud.inspector_id == n["id"], where + ": its menu is open")
			await _keys(where)
			if st == "machinegoon":
				var l := _drawn(m.hud.inspector.get_meta("card"))
				_say(not l.is_empty() and str(l[0]["t"]).begins_with("GOOKET"), where + ": its card is headed %s" % ("-" if l.is_empty() else l[0]["t"]))
			m.hud.close_inspector()
			n["structure"] = was[0]
			n["owner"] = was[1]
			n["units"] = was[2]
	for k in ["MACHINEGOON", "VAT", "LASER", "UPGRADE"]:
		_say(seen.has(k), "a %s key was seen" % k)
	_say(seen.has("FORGE") or seen.has("JUICER"), "a JUICER key was seen")
	for ic in [HudP1.STRUCT_ICON["machinegoon"], str(UiTheme.DATA.ICONS["F2"]["file"])]:
		_say("F2_missile" in str(ic), "the Gooket's icon is the missile (%s)" % ic)
	_say(HudP1.icon("F2_missile") != null, "the missile picture loads")
	print("test_key_tags: %s (%d failed)" % ["PASS" if bad == 0 else "FAILED", bad])
	quit(0 if bad == 0 else 1)
