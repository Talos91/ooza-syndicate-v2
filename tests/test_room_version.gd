extends SceneTree
## ROOM FULL bug (0.31.4 staging, Daniele 2026-12-07: "we weren't able to enter the same room, it was saying it was full").
## The room server's log that evening: one phone only ever made 0.31.3 rooms (a stale cached build), the other only 0.31.4
## rooms; no room ever held two accounts. A guest of another build was refused with "Room full, match already started,
## or a different game version", which reads as FULL. This checks, with real Net instances through a relay:
##   - a guest of an OLDER build is told both builds and to reload, never "full", and its page is asked to update;
##   - a guest of a NEWER build is told the room's phone must reload, and is not asked to update;
##   - a same-build guest still joins, and a third player in a 1v1 room hears "full" (not "version").
## Run (a local relay; with --godot/--project the room is SERVER-HOSTED, as on staging):
##   python server/relay.py --godot <Godot console exe> --project <this folder> --max-matches 3
##   Godot --headless --path . --script res://tests/test_room_version.gd -- --relay=ws://127.0.0.1:8765
## Exit 0 = all passed, 1 = failures, 2 = no relay (skipped).

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _net(build := "") -> Node:
	## build = "" for this build, else a Net that reports another Rules.VERSION (a subclass overriding version(), so the
	## check needs no hook in net.gd and runs on the old code too).
	var n: Node
	if build == "":
		n = load("res://scripts/net.gd").new()
	else:
		var s := GDScript.new()
		s.source_code = "extends \"res://scripts/net.gd\"\nfunc version() -> String:\n\treturn VERSION_TAG + \"/%s\"\n" % build
		s.reload()
		n = s.new()
	n.no_reload = true
	n.allow_native = true
	n.test_room = true
	root.add_child(n)
	return n


func _wait(cond: Callable, seconds := 15.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _label(v: String) -> String:
	var p := v.split(".")
	return "ALPHA %s.%s" % [p[1], p[2]] if p.size() == 3 else v


func _refused(n: Node) -> bool:
	return n.bridge == null and not n.connected and n.status != ""


func _run() -> void:
	var this := str(Rules.VERSION)
	var p := this.split(".")
	var older := "%s.%s.%d" % [p[0], p[1], int(p[2]) - 1] if int(p[2]) > 0 else "0.0.1"
	var newer := "%s.%s.%d" % [p[0], p[1], int(p[2]) + 1]

	var owner := _net()
	owner.server_rooms = true
	owner.host_room("vex")                              # CREATE ROOM: a server room when the relay has a match server, else this one hosts
	if not await _wait(func(): return owner.room_code != "" and owner.connected or owner.bridge == null, 40.0):
		print("SKIP  relay unreachable: ", owner.status)
		quit(2)
		return
	if owner.room_code == "":
		print("SKIP  no room: ", owner.status)
		quit(2)
		return
	print("room %s, %s, build %s" % [owner.room_code, "SERVER-HOSTED" if owner.server_hosted() else "hosted here", this])
	var code: String = owner.room_code

	# the stale phone (0.31.3 vs 0.31.4 that evening) joins
	var old := _net(older)
	old.join_room(code, "vex")
	check(await _wait(func(): return _refused(old)), "a guest of an older build (%s) is refused" % older)
	print("      older guest sees: ", old.status)
	check(not "full" in old.status.to_lower(), "the older guest is not told the room is full")
	check(_label(older) in old.status and _label(this) in old.status, "the older guest is told both builds (%s, %s)" % [_label(older), _label(this)])
	check("reload" in old.status.to_lower(), "the older guest is told to reload")
	check(old.get("update_requested") == true, "the older guest's page is asked to update itself")

	var new := _net(newer)
	new.join_room(code, "vex")
	check(await _wait(func(): return _refused(new)), "a guest of a newer build (%s) is refused" % newer)
	print("      newer guest sees: ", new.status)
	check(not "full" in new.status.to_lower(), "the newer guest is not told the room is full")
	check(_label(newer) in new.status and _label(this) in new.status, "the newer guest is told both builds")
	check(new.get("update_requested") != true, "the newer guest's page is not asked to update")

	var mate := _net()
	mate.join_room(code, "vex")
	var seated := func(): return mate.connected and mate.roster.size() == 2 and owner.roster.size() == 2
	check(await _wait(seated), "a guest of the same build joins the 1v1 room")

	var third := _net()
	third.join_room(code, "vex")
	check(await _wait(func(): return _refused(third)), "a third player is refused by the 1v1 room")
	print("      third player sees: ", third.status)
	check("full" in third.status.to_lower() and not "version" in third.status.to_lower(), "the third player is told the room is full")

	for n in [third, mate, new, old, owner]:
		n.leave()
	await _wait(func(): return false, 1.0)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(0 if failures == 0 else 1)
