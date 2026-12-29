extends SceneTree
## SOUND: the lean rules on a real AI match, headless (no player, no audio): Godot --headless --path . --script res://tests/test_sfx.gd -- [map=] [seed=] [until=]
## Drives Sfx.hear with the Sim's own events and board, the clock being the match's. Checks: every file exists; the match stays calm (at most
## MOST_MIN sounds in any minute, SOUND_MOST in any window but for the top ranks); voices keep their distance; the losses, the end and the relays come through.

const MOST_MIN := 24
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with(key + "="):
			return str(a).substr(key.length() + 1)
	return fallback


func _run() -> void:
	var missing := []
	for f in Sfx.files() + Sfx.UI_FILES.values():
		if Sfx._stream(f) == null:
			missing.append(f)
	check(missing.is_empty(), "every sound file loads (%d) %s" % [Sfx.files().size() + Sfx.UI_FILES.size(), missing])
	check(Rules.SOUND_UI_VOL.keys().all(func(k): return Sfx.UI_FILES.has(k)) and Sfx.UI_FILES.keys().all(func(k): return Rules.SOUND_UI_VOL.has(k)), "every menu sound has a level")
	_check_rules()
	var m := MapBuilder.load_map("res://maps4/%s.json" % _arg("map", "X-02-rotor-medium"))
	var seats := {}
	for s in m["seats"]["1v1"]:
		seats[int(s["node"])] = s["seat"]
	Rules.abilities_on = true
	var sim := Sim.new()
	sim.setup(m, MapBuilder.layout(m), seats, {}, int(_arg("seed", "1")))
	var ais := []
	for seat in seats.values():
		ais.append(SeatAI.new(seat, 2.5, "Veteran"))
	var sfx := Sfx.new()
	var got := []                                      # [t, event, rank]
	var says := []
	var asked := {}
	var lost := 0
	var taken := 0
	var until := float(_arg("until", "330"))
	var dt := 1.0 / 30.0
	while not sim.over and sim.time < until:
		for ai in ais:
			ai.think(sim, dt)
		sim.step(dt)
		for ev in sim.fx_events:
			sfx.pending.append(ev)
		sim.fx_events.clear()
		var before := sfx.last_say
		var n := 0 if sfx.log_played.is_empty() else int(sfx.log_played[-1][0])
		sfx.hear(sim, int(sim.time * 1000.0))
		for w in sfx.wants:
			asked[w[0]] = int(asked.get(w[0], 0)) + 1
			if w[0] in ["leaving", "lift_mine", "last_stand", "very_last_stand"]:
				print("  %.2f %s asked; in this frame %s; last sound %s" % [sim.time, w[0], sfx.wants, sfx.log_played.slice(-2)])
		if not sfx.log_played.is_empty() and int(sfx.log_played[-1][0]) != n:
			if not got.is_empty() and sim.time - float(got[-1][0]) < Rules.SOUND_SOON:
				got.pop_back()                             # replaced: it faded out under this one
			got.append([sim.time, sfx.log_played[-1][1], sfx.log_played[-1][2]])
		if sfx.last_say != before:
			says.append(sfx.last_say / 1000.0)
	var flips := {}                                    # "time node" -> [first from, last seat]: several captures in one step are one
	for ev in sim.events:
		if str(ev["type"]) == "capture":
			var k := "%.3f %d" % [ev["t"], ev["node"]]
			flips[k] = [flips[k][0] if flips.has(k) else str(ev.get("from", "")), str(ev["seat"])]
	for k in flips:
		if flips[k][0] == "A" and flips[k][1] != "A":
			lost += 1
		elif flips[k][0] != "A" and flips[k][1] == "A":
			taken += 1
	var most := 0
	var tight := 0
	for g in got:
		most = maxi(most, got.filter(func(x): return x[0] >= g[0] and x[0] < g[0] + 60.0).size())
		if float(g[2]) < Rules.SOUND_KEEP and got.filter(func(x): return x[0] <= g[0] and x[0] > g[0] - Rules.SOUND_WINDOW).size() > Rules.SOUND_MOST:
			tight += 1
	print("SFX: %s, %.0f s, winner '%s': %d sounds (%.1f a minute, most in one minute %d), %d voices, played %s, asked %s" % [_arg("map", "X-02"), sim.time, sim.winner, got.size(),
			got.size() * 60.0 / maxf(sim.time, 1.0), most, says.size(), Sfx.played, asked])
	check(got.size() >= 8 and most <= MOST_MIN, "calm: at most %d sounds in any minute (%d)" % [MOST_MIN, most])
	check(tight == 0, "no crowding")
	check(int(asked.get("lost", 0)) == lost, "every platform lost asks for its sound (%d of %d)" % [int(asked.get("lost", 0)), lost])
	check(int(asked.get("capture", 0)) == taken, "every platform taken asks for its sound (%d of %d)" % [int(asked.get("capture", 0)), taken])
	if sim.over:
		check(str(got[-1][1]) == ("win" if sim.winner == "A" else "defeat"), "the end speaks: %s" % got[-1][1])
	sfx.free()
	print("test_sfx: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


func _check_rules() -> void:
	var s := Sfx.new()
	check(s._decide("gooket", 1.0, 0) and not s._decide("ready", 1.0, 500), "a clash: the same or a lower rank is dropped")
	check(s._decide("lost", 7.0, 600) and s.log_played.size() == 1, "a higher rank right behind replaces it")
	check(s._decide("win", 9.0, 1500) and s.log_played.size() == 2, "a higher rank a little later follows")
	check(not s._decide("lost", 7.0, 3500) and s._decide("lost", 7.0, 5700), "the same event waits for its gap")
	check(s.last_say == 1500 and int(s.take.get("lost", 0)) == 1, "voices keep %.0f s apart" % Rules.SOUND_SAY_GAP)
	check(s._decide("skill", 3.0, 7300) and not s._decide("capture", 4.0, 9000), "at most %d in %.0f s for the lower ranks" % [Rules.SOUND_MOST, Rules.SOUND_WINDOW])
	s.free()
	Sfx.played = {}
