extends SceneTree
## Accounts check:  Godot --headless --path . --script res://tests/test_account.gd [-- --live]
## Offline (always): the redirect fragment parser; the cloud save packs the device's save files and restores them
## (account wins), on scratch paths. --live also signs a real guest in on Supabase, renames it, pushes and reads back
## its cloud save and reads the leaderboard - it creates one anonymous user (the printed id) to delete afterwards.
## Exit 0 = passed.

var failures := 0
const PATHS := {"progress": "user://test_account_progress.cfg", "armies": "user://test_account_armies.cfg",
		"tutorial": "user://test_account_tutorial.cfg", "campaign": "user://test_account_campaign.cfg", "account": "user://test_account_session.cfg"}


func check(cond: bool, what: String) -> void:
	if not cond:
		print("FAIL  " + what)
		failures += 1
	else:
		print("PASS  " + what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Progression.path = PATHS["progress"]
	ArmyPresets.path = PATHS["armies"]
	OldProgress.tutorial_path = PATHS["tutorial"]
	OldProgress.campaign_path = PATHS["campaign"]
	Account.path = PATHS["account"]
	_wipe()
	_fragment()
	_save_round_trip()
	await _backoff()
	if "--live" in OS.get_cmdline_user_args():
		await _live()
	_wipe()
	print("test_account: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)


func _wipe() -> void:
	for p in PATHS.values():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	Progression.reload_all()
	ArmyPresets.reload_presets()


func _backoff() -> void:
	## Code audit A4: offline (or Supabase down) near token expiry, the refresh backs off 5 s, 10 s ... instead of retrying
	## every frame, and a repeat of the same failure doesn't redraw the open page.
	var was := Account.enabled
	Account.enabled = false                         # every call fails at once as "offline" (code 0), no network
	var a := Account.new()
	a.refresh_token = "offline-test"
	var now := Time.get_unix_time_from_system()
	a.expires_at = int(now) + 60                    # inside REFRESH_EARLY
	check(a.refresh_due(now), "a token about to expire is due for a refresh")
	var emits := [0]
	a.changed.connect(func(): emits[0] += 1)
	check(not await a.refresh(), "offline: the refresh fails")
	var t := Time.get_unix_time_from_system()
	check(not a.refresh_due(t) and not a.refresh_due(t + 4.0) and a.refresh_due(t + 5.5), "then it waits 5 s, not a frame")
	await a.refresh()
	t = Time.get_unix_time_from_system()
	check(not a.refresh_due(t + 9.0) and a.refresh_due(t + 10.5), "the wait doubles (10 s)")
	for i in range(10):
		await a.refresh()
	check(a._retry_wait == Account.RETRY_MAX, "and stops at %d s" % int(Account.RETRY_MAX))
	check(emits[0] == 1, "only the first failure redraws the page (%d)" % emits[0])
	check(a.refresh_token == "offline-test", "an offline failure keeps the session (no new guest)")
	a.free()
	Account.enabled = was


func _fragment() -> void:
	var d := Account.parse_fragment("#access_token=abc.def&refresh_token=r1&expires_in=3600&token_type=bearer&type=magiclink")
	check(d.get("access_token") == "abc.def" and d.get("refresh_token") == "r1" and d.get("expires_in") == 3600,
			"the redirect fragment gives the session: %s" % str(d))
	var e := Account.parse_fragment("#error=access_denied&error_description=Email+link+is+invalid")
	check(e.get("error_description") == "Email link is invalid", "an error fragment is read too (+ decodes as a space)")
	check(Account.parse_fragment("").is_empty(), "no fragment, no session")
	# Google sign-in comes back to the page the game runs on (the domain move keeps working on both addresses)
	check(Account.site_from("https://talos91.github.io", "/ooza-syndicate-v2/") == "https://talos91.github.io/ooza-syndicate-v2/",
			"site: the github.io page")
	check(Account.site_from("https://oozesyndicate.com", "/") == "https://oozesyndicate.com/", "site: the domain's root")
	check(Account.site_from("https://oozesyndicate.com", "/index.html") == "https://oozesyndicate.com/", "site: index.html dropped")
	check(Account.site_from("http://127.0.0.1:8060", "/index.html") == "http://127.0.0.1:8060/", "site: a local test server")
	check(Account.site_from("null", "") == Account.SITE, "site: no usable origin falls back to SITE")


func _save_round_trip() -> void:
	Progression.grant("tutorial:1", 140)
	Progression.unlock("vat:faction:vex", "campaign:vex")
	ArmyPresets.set_pick("vex", "active", "sinkhole")
	var old := ConfigFile.new()                       # what the old tutorial and campaign left on the device
	old.set_value("progress", "completed_v2", OldProgress.LESSONS)
	old.set_value("progress", "offered", true)
	old.save(OldProgress.tutorial_path)
	var camp := {"version": 1, "progress": {"vex:01": {"stars": 3, "won": true, "best_time": 81.5}}, "unlocks_pending": {"vat:faction:null": "campaign:null"},
			"seen": {"collapse:docks": true}}
	OldProgress.put_campaign(camp)
	var pack := Account.pack_save()
	check(pack.get("v") == 1 and str(pack["files"]["progress"]).contains("tutorial:1"), "the pack carries the progress file")
	var text := JSON.stringify(pack)
	_wipe()
	check(Progression.balance() == 0 and not Progression.has_granted("tutorial:1"), "a fresh device has nothing")
	check(Account.restore_save(JSON.parse_string(text)), "a restore from the JSON copy works")
	check(Progression.balance() == 140 and Progression.owns("vat:faction:vex") and Progression.has_granted("tutorial:1"),
			"wallet, unlocks and grants come back")
	check(ArmyPresets.loadout_for("vex", true)["active"] == "sinkhole", "ARMIES picks come back")
	check(OldProgress.tutorial_done() and Progression.is_unlocked("vat:graduate"), "the old tutorial's progress comes back")
	check(JSON.parse_string(JSON.stringify(OldProgress.campaign())) == JSON.parse_string(JSON.stringify(camp)) and pack["campaign"] == camp, "the old campaign's progress travels in the cloud save and comes back")
	check(not Account.restore_save({"v": 2}), "an unknown save version is refused")


func _live() -> void:
	var a := Account.get_instance()
	await process_frame
	await a.start(true)
	check(a.signed_in() and a.is_anonymous and a.user_id != "", "a guest account signs in (%s)" % a.user_id)
	print("LIVE test user: ", a.user_id, "  (delete it afterwards)")
	check(a.player_name.begins_with("SLIME-"), "its profile has the default name (%s)" % a.player_name)
	check(await a.rename("test slime"), "rename works")
	check(a.player_name == "TEST SLIME", "names come back upper case")
	check(not await a.rename("x"), "a too-short name is refused (%s)" % a.last_error)
	Progression.grant("live:test", 77)
	check(await a.push_save(), "the cloud save uploads")
	var r := await a._call("GET", "/rest/v1/cloud_saves?select=save,build&user_id=eq." + a.user_id, null, true)
	check(r["ok"] and r["json"] is Array and (r["json"] as Array).size() == 1
			and str(r["json"][0]["save"]["files"]["progress"]).contains("live:test"), "the cloud copy holds this device's progress")
	var hist := await a.match_history()
	check(hist is Array and hist.is_empty(), "MATCH HISTORY answers: a new account has no server rounds")
	var mine := await a.my_season_wins()
	check(int(mine.get("wins", -1)) == 0 and mine.get("rank") == null and str(mine.get("name", "")) == a.player_name,
			"YOU line: a new account has 0 wins, no rank (%s)" % str(mine))
	var board := await a.leaderboard()
	check(board is Array, "the season board answers (%d rows)" % board.size())
	var t := a.access_token
	check(await a.refresh() and a.access_token != "" and a.user_id != "", "the session refreshes")
	var other := await a._call("GET", "/rest/v1/cloud_saves?select=user_id", null, true)
	check(other["ok"] and (other["json"] as Array).all(func(row): return row["user_id"] == a.user_id),
			"RLS: a player reads only their own cloud save")
	var forged := await a._call("POST", "/rest/v1/match_seats", {"match_id": "x", "seat": "A", "won": true}, true)
	check(not forged["ok"], "RLS: a player can't write match results (%d)" % int(forged["code"]))
	# "account wins": account 1 saved above; a device that is account 2 with its own progress signs into account 1
	var first_id := a.user_id
	var first_refresh := a.refresh_token
	a._clear()
	_wipe()
	Progression.grant("device:two", 999)
	check(await a.sign_in_guest() and a.user_id != first_id, "a second guest account (%s)" % a.user_id)
	print("LIVE test user: ", a.user_id, "  (delete it afterwards)")
	check(Progression.has_granted("device:two"), "account 2 keeps this device's progress (a brand-new account)")
	a.refresh_token = first_refresh
	check(await a.refresh() and a.user_id == first_id, "signing back into account 1")
	check(Progression.has_granted("live:test") and not Progression.has_granted("device:two"),
			"account 1's cloud progress replaced the device's (account wins)")
	# a stored session the server refuses (expired / removed): start() falls back to a new guest, not offline
	var old_id := a.user_id
	a.access_token = ""
	a.refresh_token = "refused-token"
	a.user_id = old_id
	a._save()
	await a.start(true)
	check(a.signed_in() and a.state == "guest" and a.user_id != old_id, "a refused session becomes a new guest (%s)" % a.user_id)
	print("LIVE test user: ", a.user_id, "  (delete it afterwards)")
