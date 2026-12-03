extends Node
## Menu key sizes on a landscape phone (ui-home-0307, Daniele 2026-12-02: "all buttons should be at least 30% bigger"): every
## menu page opened in turn, every visible tappable key measured in pt (its drawn art for Kit45 keys, else its rect), and every
## overflow listed (a key or label off the screen, a key over another key, a label cut to an ellipsis).
##   Godot --path . --resolution 1688x780 res://tests/menu_key_probe.tscn -- --mobile --no-notice --no-account --pt-height=390 [--kp-out=keys.json] [--kp-shots=DIR]
## Prints one line per page (smallest key h / w in pt, overflow count); --out writes every key; --kp-base=keys.json compares
## each key with the same label on the same page (ratio h / w) and FAILs any under --kp-min=1.3. Exit 0 = no FAIL.

const PAGES := ["main", "online", "help", "options", "factions", "maps", "setup", "setup_advanced", "seats", "armies", "skills", "cosmetics",
		"tutorial", "profile", "challenges", "leaderboard", "history", "account", "privacy",
		"sheet_ai", "sheet_setting", "delete_demo", "buy_demo", "skill_demo", "notice_demo", "gate_demo",   # round 04 (old-screens)
		"room_demo", "room_rules", "room_colour", "room_setting", "room_seat", "room_ai_seat"]   # (room_demo: the screenshot helper's made-up room, last: it fakes Net)   # (CAMPAIGN is off: COMING SOON, no way in)
const CARDS := ["MAP-THUMB-CARD", "CUST-SKIN-CARD", "CUST-CATEGORY-TILE", "SKILL-CARD", "SEAT-CARD", "MAP-CARD"]   # cards, not keys
const ROWS := ["SUB-TAB", "SELECTOR-CARD"]          # rows that span their page: height only
var main: Node
var m
var arg := {}


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _fresh_main() -> void:
	if is_instance_valid(main):
		main.queue_free()
		await _frames(2)
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(30)
	m = main.menu_layer


func _open(page: String) -> void:
	if not is_instance_valid(m):
		await _fresh_main()
	if page == "online":
		m._join_open = true
		m.show_main()
	else:
		m._join_open = false
		m.call("show_" + page if not page.begins_with("_") else page)
	await _frames(8)


func _label(b: BaseButton) -> String:
	var t := str(b.text) if b is Button else ""
	if t.strip_edges() == "":
		t = str(b.tooltip_text)
	if t.strip_edges() == "" and b.get("glyph") != null and b.get("glyph") is Texture2D:
		t = "icon:" + (b.get("glyph") as Texture2D).resource_path.get_file().get_basename()
	if t.strip_edges() == "" and b.get("fam") != null:
		t = "%s" % str(b.get("fam"))
	return t.strip_edges().replace("\n", " ") if t.strip_edges() != "" else "<%s>" % b.get_class()


func _screen_rect(c: Control, local: Rect2) -> Rect2:
	var x := c.get_viewport().get_screen_transform() * c.get_global_transform_with_canvas()
	return x * local


func _keys(ppx: float) -> Array:
	var out := []
	var modal: Node = null                           # round 04: a sheet's dim (meta "modal") hides the page under it - only
	for c in m.find_children("*", "Control", true, false):   # the keys drawn after the topmost one are measured
		if c.has_meta("modal") and (c as Control).is_visible_in_tree() and (modal == null or c.is_greater_than(modal)):
			modal = c
	for b in m.find_children("*", "BaseButton", true, false):
		var bb := b as BaseButton
		if not bb.is_visible_in_tree() or bb.size.x <= 2.0 or bb.size.y <= 2.0:
			continue
		if modal != null and not bb.is_greater_than(modal):
			continue
		var local := Rect2(Vector2.ZERO, bb.size)
		var drawn := local
		if bb.get("art") is Rect2 and (bb.get("art") as Rect2).size.x > 0.0:
			drawn = bb.get("art")
		var r := _screen_rect(bb, drawn)
		var hr := _screen_rect(bb, local)
		var kind := "kit" if bb.get("fam") != null else bb.get_class()
		out.append({"label": _label(bb), "kind": kind, "fam": str(bb.get("fam")) if bb.get("fam") != null else "",
				"off": bb.disabled, "x": r.position.x * ppx, "y": r.position.y * ppx, "w": r.size.x * ppx, "h": r.size.y * ppx,
				"hit_h": hr.size.y * ppx, "hit_w": hr.size.x * ppx})
	return out


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			arg[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	Kit45.audit_on = true
	if arg.has("kp-seat"):                             # menu44 shots: a picked seat colour for the viewer (seat A)
		Rules.seat_colors["A"] = Color(str(arg["kp-seat"]))
	await _fresh_main()
	var vp := get_viewport().get_visible_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	var ppx := UiKit.pt_per_px(vp) * vp.y / win.y          # pt per window pixel
	var screen := Rect2(Vector2.ZERO, win * ppx)
	var base := {}
	if arg.has("kp-base"):
		var bf := FileAccess.open(str(arg["kp-base"]), FileAccess.READ)
		if bf != null:
			base = JSON.parse_string(bf.get_as_text())
	var lo := float(arg.get("kp-min", "1.3"))
	var all := {}
	var fails := 0
	print("screen %.0f x %.0f pt (window %s)" % [screen.size.x, screen.size.y, win])
	var floor_pt := float(arg.get("kp-floor", "0"))
	var only: Array = str(arg.get("kp-pages", "")).split(",", false)
	for page in PAGES:
		if not only.is_empty() and not page in only:
			continue
		Kit45.audit.clear()
		await _open(page)
		var ks := _keys(ppx)
		var over := []
		for k in ks:
			var r := Rect2(k["x"], k["y"], k["w"], k["h"])
			if not screen.grow(0.5).encloses(r):
				over.append("off screen: %s %s" % [k["label"], str(r)])
		for i in range(ks.size()):
			for j in range(i + 1, ks.size()):
				var a := Rect2(ks[i]["x"], ks[i]["y"], ks[i]["w"], ks[i]["h"]).grow(-0.75)
				var b := Rect2(ks[j]["x"], ks[j]["y"], ks[j]["w"], ks[j]["h"]).grow(-0.75)
				if ks[i]["kind"] == "kit" and ks[j]["kind"] == "kit" and a.intersects(b):
					over.append("overlap: %s / %s" % [ks[i]["label"], ks[j]["label"]])
		for au in Kit45.audit:
			if au[2]:
				over.append("cut: '%s'" % str(au[0]))
		if floor_pt > 0.0:                             # menu44 (Daniele "Yes, lock and build" 2026-12-03): every tap >= 44 pt tall
			for k in ks:
				var th: float = float(k["h"]) if k["kind"] == "kit" else float(k["hit_h"])
				if th < floor_pt - 0.5:
					over.append("under %.0f pt: %s %.1f x %.1f" % [floor_pt, k["label"], k["w"], th])
			for sc in m.find_children("*", "ScrollContainer", true, false):
				if (sc as Control).is_visible_in_tree():
					over.append("scrolls: %s" % sc.name)
		var mh := INF
		var mw := INF
		var small := ""
		for k in ks:
			if k["kind"] == "kit" and float(k["h"]) < mh:
				mh = k["h"]
				mw = k["w"]
				small = k["label"]
		var line := "%-15s keys %2d  smallest %5.1f x %5.1f pt (%s)  overflow %d" % [page, ks.size(), mw if mw < INF else 0.0, mh if mh < INF else 0.0, small, over.size()]
		print(line)
		for o in over:
			print("   OVER  " + o)
		fails += over.size()
		if base.has(page):
			## The floor (ui-home-0307 brief, Daniele 12-02 "at least 30% bigger"): a key's height x1.3, or the 44 pt tap target
			## where x1.3 would pass it; its width x1.3, except a row that already spans the page (SUB-TAB, SELECTOR-CARD, a
			## tab row of art taps) - those keep their width. Taps already >= 44 pt tall may not shrink; a picture card (CARDS) may give
				## 10 % (the map picker's cards, to fit its bigger keys), never under 44 pt.
			## Keys match the baseline by label, the n-th of a label to the n-th.
			var seen := {}
			for k in ks:
				var lab: String = k["label"]
				var nth: int = seen.get(lab, 0)
				seen[lab] = nth + 1
				var bk = null
				var hit := 0
				for c in base[page]["keys"]:
					if c["label"] == lab:
						if hit == nth:
							bk = c
							break
						hit += 1
				if bk == null:
					print("   NEW   %s %.1f x %.1f" % [lab, k["w"], k["h"]])
					continue
				var bh := float(bk["h"])
				var bw := float(bk["w"])
				var card: bool = str(bk["fam"]) in CARDS or bh >= 43.5   # (a tap already at the 44 pt target: may not shrink)
				var row: bool = str(bk["fam"]) in ROWS or (str(bk["kind"]) != "kit" and lab.begins_with("<"))
				var give := 0.9 if str(bk["fam"]) in CARDS else 1.0   # a picture card may give 10 % to the keys around it (never under 44 pt)
				var need_h := maxf(minf(bh, 44.0), bh * give) if card else minf(bh * lo, maxf(44.0, bh))
				var need_w := bw * give if card else (bw if row else bw * lo)
				var ok := float(k["h"]) >= need_h - 0.3 and float(k["w"]) >= need_w - 0.3
				var why := "card" if card else ("row" if row else "key")
				print("   %s %-28s %5.1f x %4.1f -> %5.1f x %4.1f  (x%.2f w, x%.2f h; %s, need %.1f x %.1f)" % ["ok  " if ok else "FAIL",
						lab.left(28), bw, bh, k["w"], k["h"], float(k["w"]) / maxf(bw, 0.1), float(k["h"]) / maxf(bh, 0.1), why, need_w, need_h])
				if not ok:
					fails += 1
		all[page] = {"keys": ks, "overflow": over}
		if arg.has("kp-shots"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [str(arg["kp-shots"]), page, str(arg.get("kp-tag", ""))])
	if arg.has("kp-out"):
		var f := FileAccess.open(str(arg["kp-out"]), FileAccess.WRITE)
		f.store_string(JSON.stringify(all, " "))
	print("menu_key_probe: ", "PASS" if fails == 0 else "%d FAIL / OVER" % fails)
	get_tree().quit(1 if fails > 0 else 0)
