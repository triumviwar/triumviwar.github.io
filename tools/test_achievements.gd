extends SceneTree
## ACHIEVEMENTS (scripts/achievements.gd, docs/achievements.md): every rule unlocked by a forced situation and refused
## by the near miss; refused in a demo, a replay, the sandbox and with a command-line switch; the hooks inside a real
## match (canister, the Hydra, the Queen, wind, buildings); saving and loading; the page opens (computer and phone).
##   godot --headless --script res://tools/test_achievements.gd
## Prints PASS / FAIL lines and "DONE  N failure(s)". Writes user://achievements_test.json only (never the real file).
var main: Node
var fails := 0
const TEST_PATH := "user://achievements_test.json"


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	Loc.set_lang("en")
	Achievements.reset_for_test(TEST_PATH)
	Achievements.quiet = true
	Achievements.test_args = []
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func foe(f: String, level := 2, plan := "optimal", human := false) -> Dictionary:
	return {"t": 1, "faction": f, "level": level, "plan": plan, "human": human}


## A won skirmish against one HARD OPTIMAL Brood, nothing special done.
func base(fac := "crown") -> Dictionary:
	return {"live": true, "won": true, "kind": "skirmish", "faction": fac, "foes": [foe("brood")], "allies": 0,
		"clock": 700.0, "bld_lost": 3, "canister": 0, "hydra": 0, "band_dead": 0, "solo_t": -1.0, "run_down": true,
		"dry": true, "swept": 0, "queen_t": -1.0, "halls_first": 2, "resigned": [], "gun_fights": 0, "tyrant": 0,
		"resumed": false, "lost_peers": false}


func got(s: Dictionary) -> Array:
	return Achievements.judge_match(s)["unlock"]


func with(s: Dictionary, k: String, v: Variant) -> Dictionary:
	var c := s.duplicate(true)
	c[k] = v
	return c


func _run() -> void:
	await process_frame
	check(Achievements.LIST.size() == 29, "29 achievements in the list (%d)" % Achievements.LIST.size())
	var ids := {}
	for e in Achievements.LIST:
		ids[e["id"]] = true
	check(ids.size() == 29, "every id is different")
	check(bool(Achievements.entry("last_stroke").get("hidden", false)) and bool(Achievements.entry("kings_pipe").get("hidden", false)), "28 and 29 are hidden")

	# ---- the match rules
	var b := base()
	check(got(b).is_empty(), "a plain win unlocks nothing")
	check(got(with(b, "won", false)).is_empty(), "a loss unlocks nothing")
	check(Achievements.judge_match(b)["nine"] == "crown>brood", "Nine Thrones: a 1v1 win v HARD OPTIMAL counts the matchup")
	var nb := b.duplicate(true)
	nb["foes"] = [foe("brood", 2, "balanced")]
	check(Achievements.judge_match(nb)["nine"] == "", "Nine Thrones: not against another plan")
	nb["foes"] = [foe("brood", 1)]
	check(Achievements.judge_match(nb)["nine"] == "", "Nine Thrones: not against NORMAL")
	var two := b.duplicate(true)
	two["foes"] = [foe("brood"), foe("clockwork", 3)]
	check(got(two).has("two_v_one"), "Two Against One: two HARD+ computers")
	two["foes"] = [foe("brood"), foe("clockwork", 1)]
	check(not got(two).has("two_v_one"), "Two Against One: not with a NORMAL one")
	two["foes"] = [foe("brood"), foe("clockwork")]
	two["allies"] = 1
	check(not got(two).has("two_v_one"), "Two Against One: not with an ally")
	check(got(with(b, "bld_lost", 0)).has("no_building"), "Not a Stone Lost")
	check(not got(with(b, "bld_lost", 1)).has("no_building"), "Not a Stone Lost: one lost")
	check(got(with(b, "queen_t", 530.0)).has("queen"), "Kill the Queen at 8:50")
	check(not got(with(b, "queen_t", 545.0)).has("queen"), "Kill the Queen: not at 9:05")
	var qc := with(b, "queen_t", 300.0)
	qc["foes"] = [foe("clockwork")]
	check(not got(qc).has("queen"), "Kill the Queen: only against the Brood")
	check(got(with(b, "resigned", [{"level": 2, "clock": 590.0}])).has("surrender"), "Surrender Accepted at 9:50")
	check(not got(with(b, "resigned", [{"level": 2, "clock": 610.0}])).has("surrender"), "Surrender Accepted: not at 10:10")
	check(not got(with(b, "resigned", [{"level": 1, "clock": 400.0}])).has("surrender"), "Surrender Accepted: not a NORMAL one")
	check(got(with(b, "halls_first", 4)).has("greed"), "Greed Is Good: four halls")
	check(not got(with(b, "halls_first", 3)).has("greed"), "Greed Is Good: three is not enough")
	check(not got(with(b, "halls_first", -1)).has("greed"), "Greed Is Good: no army unit at all is not it")
	check(got(with(b, "canister", 40)).has("canister") and not got(with(b, "canister", 39)).has("canister"), "Canister! at 40, not 39")
	check(got(with(b, "gun_fights", 10)).has("gun_line") and not got(with(b, "gun_fights", 9)).has("gun_line"), "The Gun Line at 10, not 9")
	check(got(with(b, "solo_t", 680.0)).has("band"), "Play Them Home: a full band's solo in the last minute")
	check(not got(with(b, "solo_t", 500.0)).has("band"), "Play Them Home: not a solo long before the end")
	var bd := with(b, "solo_t", 690.0)
	bd["band_dead"] = 1
	check(not got(bd).has("band"), "Play Them Home: not with a musician lost")
	var cw := base("clockwork")
	check(got(with(cw, "hydra", 30)).has("hydra") and not got(with(cw, "hydra", 29)).has("hydra"), "The Hydra at 30")
	check(got(with(cw, "run_down", false)).has("wound"), "Never Run Down")
	check(not got(with(with(cw, "run_down", false), "clock", 500.0)).has("wound"), "Never Run Down: not a win under 10:00")
	check(not got(with(b, "run_down", false)).has("wound"), "Never Run Down: the Clockwork only")
	check(got(with(base("brood"), "tyrant", 50)).has("old_man") and not got(with(base("brood"), "tyrant", 49)).has("old_man"), "The Old Man of the Forest at 50")
	check(got(with(cw, "swept", 3000)).has("wasted") and not got(with(cw, "swept", 2999)).has("wasted"), "Nothing Wasted at 3,000")
	check(got(with(b, "dry", false)).has("dry_powder"), "Dry Powder")
	check(not got(with(cw, "dry", false)).has("dry_powder"), "Dry Powder: the Crown only")
	var easy := with(b, "dry", false)
	easy["foes"] = [foe("brood", 0)]
	check(not got(easy).has("dry_powder"), "Dry Powder: not against EASY")
	check(got(with(b, "resumed", true)).is_empty() and got(with(with(b, "resumed", true), "canister", 50)).is_empty(), "a continued match whose counts were lost counts nothing")
	var on := base()
	on["kind"] = "online"
	on["foes"] = [foe("brood", -1, "", true)]
	check(Achievements.judge_match(on)["banner"] == "crown", "Three Banners: an online win v a person")
	var onb := on.duplicate(true)
	onb["foes"] = [foe("brood", -1, "", true), foe("brood", 2)]
	check(Achievements.judge_match(onb)["banner"] == "", "Three Banners: not with a computer against you")
	check(Achievements.judge_match(with(on, "lost_peers", true))["banner"] == "", "Three Banners: not after a player dropped")
	check(Achievements.judge_match(b)["banner"] == "", "Three Banners: not offline")
	var gst := with(with(on, "puppet", true), "dry", false)
	check(Achievements.judge_match(gst)["banner"] == "crown" and not got(gst).has("dry_powder"), "an online guest: its win counts for Three Banners, not for the feats (its counts are the host's)")

	# ---- recording: refused when not live, counted, saved and loaded
	check(Achievements.record_match(with(with(b, "canister", 50), "live", false)).is_empty(), "a match that isn't real (demo, replay...) records nothing")
	check(Achievements.record_match(with(b, "canister", 41)) == ["canister"] and Achievements.unlocked("canister"), "Canister! unlocked")
	check(Achievements.record_match(with(b, "canister", 41)).is_empty(), "an achievement is unlocked once")
	for f in ["crown", "clockwork", "brood"]:
		for o in ["crown", "clockwork", "brood"]:
			var m := base(f)
			m["foes"] = [foe(o)]
			Achievements.record_match(m)
	check(Achievements.unlocked("nine_thrones") and Achievements.progress("nine_thrones") == [9, 9], "Nine Thrones after all nine")
	for f in ["crown", "clockwork", "brood"]:
		for i in 5:
			Achievements.record_match(with(with(on, "faction", f), "won", true))
	check(Achievements.unlocked("banners") and Achievements.progress("banners") == [15, 15], "Three Banners after five wins each")
	var when := Achievements.earned_at("canister")
	Achievements._loaded = false
	Achievements._d = {}
	check(Achievements.unlocked("canister") and Achievements.earned_at("canister") == when and Achievements.unlocked("nine_thrones"), "saved and loaded again")

	# ---- the campaign
	var c := {"live": true, "won": true, "id": "c01_thirteenth", "side": "guild", "hard": true, "ironman": false,
		"flags": {"drawings": "taken", "jakob": "alive"}, "counters": {"townsfolk": 80, "saved": 80}, "cmax": {}, "fired": []}
	check((Achievements.judge_mission(c)["unlock"] as Array).has("none_left"), "Not One Left Behind")
	var c2 := c.duplicate(true)
	c2["counters"]["saved"] = 79
	check(not (Achievements.judge_mission(c2)["unlock"] as Array).has("none_left"), "Not One Left Behind: one townsman short")
	c2 = c.duplicate(true)
	c2["hard"] = false
	check(not (Achievements.judge_mission(c2)["unlock"] as Array).has("none_left"), "Not One Left Behind: not on NORMAL")
	c2 = c.duplicate(true)
	c2["flags"]["jakob"] = "lost"
	check(not (Achievements.judge_mission(c2)["unlock"] as Array).has("none_left"), "Not One Left Behind: not without Jakob")
	c2 = c.duplicate(true)
	c2["fired"] = ["stroke"]
	check((Achievements.judge_mission(c2)["unlock"] as Array).has("last_stroke"), "The Last Stroke: Hollweg at the gate when the clock runs out")
	check(not (Achievements.judge_mission(c)["unlock"] as Array).has("last_stroke"), "The Last Stroke: not without it")
	var a6 := {"live": true, "won": true, "id": "a06_barricades", "side": "crown", "hard": true, "flags": {"varenne": "spared"}, "counters": {}, "cmax": {}, "fired": ["captured"]}
	check((Achievements.judge_mission(a6)["unlock"] as Array).has("quay"), "Thirty Seconds at the Quay")
	var a6b := a6.duplicate(true)
	a6b["fired"] = ["captured", "at_quay"]
	check(not (Achievements.judge_mission(a6b)["unlock"] as Array).has("quay"), "the Quay: not once he reached it")
	a6b["fired"] = ["captured", "nd_fire_1"]
	check(not (Achievements.judge_mission(a6b)["unlock"] as Array).has("quay"), "the Quay: not with Notre-Dame set burning")
	var d4 := {"live": true, "won": true, "id": "d04_concordia", "side": "guild", "hard": false, "flags": {"colonists": "parley"},
		"counters": {"temper": 2, "temper_top": 8}, "cmax": {"temper": 4, "temper_top": 8}, "fired": []}
	check((Achievements.judge_mission(d4)["unlock"] as Array).has("no_stone"), "No Stone Thrown: temper 4 of 8 at its highest")
	var d4b := d4.duplicate(true)
	d4b["cmax"]["temper"] = 5
	check(not (Achievements.judge_mission(d4b)["unlock"] as Array).has("no_stone"), "No Stone Thrown: not once it passed half")
	d4b = d4.duplicate(true)
	d4b["flags"]["colonists"] = "fought"
	check(not (Achievements.judge_mission(d4b)["unlock"] as Array).has("no_stone"), "No Stone Thrown: not when it came to blows")
	var a5 := {"live": true, "won": true, "id": "a05_specimens", "side": "expedition", "hard": false, "flags": {"cages": "all", "eggs": "taken"},
		"counters": {}, "cmax": {}, "fired": ["softly_kept"]}
	check((Achievements.judge_mission(a5)["unlock"] as Array).has("softly"), "Walk Softly")
	var a5b := a5.duplicate(true)
	a5b["fired"] = ["woke_early", "softly_kept"]
	check(not (Achievements.judge_mission(a5b)["unlock"] as Array).has("softly"), "Walk Softly: not once the nest woke")
	a5b = a5.duplicate(true)
	a5b["flags"]["cages"] = "some"
	check(not (Achievements.judge_mission(a5b)["unlock"] as Array).has("softly"), "Walk Softly: every young caged")
	var mir := {"live": true, "won": true, "id": "a02_furth", "side": "machine", "hard": true, "flags": {}, "counters": {}, "cmax": {}, "fired": []}
	check((Achievements.judge_mission(mir)["unlock"] as Array).has("not_how"), "That Is Not How It Went: the Fürth Line as the Machine on HARD")
	check(Achievements.judge_mission(mir)["king"] == "a02_furth:machine", "the King's Pipe counts the correction")
	mir["hard"] = false
	check(not (Achievements.judge_mission(mir)["unlock"] as Array).has("not_how"), "That Is Not How It Went: not on NORMAL")
	var rome := {"live": true, "won": true, "id": "e20_rome", "side": "crown", "hard": true, "flags": {"ending": "rome_holds"}, "counters": {}, "cmax": {}, "fired": []}
	check((Achievements.judge_mission(rome)["unlock"] as Array).has("rome_holds"), "Rome Holds")
	rome["flags"]["ending"] = "rome_falls"
	check(not (Achievements.judge_mission(rome)["unlock"] as Array).has("rome_holds"), "Rome Holds: not when it falls")
	for v in ["fresh", "grown"]:
		for mid in ["d10_jungle", "d11_siege"]:
			Achievements.record_mission({"live": true, "won": true, "id": mid, "side": "crown", "hard": false, "flags": {"version": v}, "counters": {}, "cmax": {}, "fired": []})
	check(Achievements.unlocked("two_fires"), "Between Two Fires, Twice after both versions of both")
	check(not Achievements.unlocked("iron_crown"), "the Iron Crown not yet")
	for mid in Achievements.campaign_ids():
		Achievements.record_mission({"live": true, "won": true, "id": mid, "side": "x", "hard": true, "ironman": true, "flags": {}, "counters": {}, "cmax": {}, "fired": []})
	check(Achievements.unlocked("iron_crown"), "the Iron Crown after every mission on HARD in IRONMAN (%d)" % Achievements.campaign_ids().size())
	check(not (Achievements.judge_mission({"won": true, "id": "p01_leaf", "hard": true, "ironman": false})["iron"]), "the Iron Crown: not without IRONMAN")
	for mid in Achievements.KINGS:
		Achievements.record_mission({"live": true, "won": true, "id": mid, "side": Achievements.KINGS[mid][0], "hard": false, "flags": {}, "counters": {}, "cmax": {}, "fired": []})
	check(Achievements.unlocked("kings_pipe"), "The King's Pipe after every correction")

	# ---- world war, tournaments
	var w := {"live": true, "sides": 3, "humans": ["crown"], "hard": true, "winner": "crown", "by_capitals": true,
		"fell_by": {"brood": "crown", "clockwork": "crown"}, "home_lost": {}, "has_home": true, "order": ["crown", "clockwork", "brood"]}
	check(Achievements.judge_ww(w)["world"] == "crown" and (Achievements.judge_ww(w)["unlock"] as Array).has("no_capital"), "The World Is Ours (crown) and Not One Capital")
	var w2 := w.duplicate(true)
	w2["fell_by"]["brood"] = "clockwork"
	check(Achievements.judge_ww(w2)["world"] == "", "The World Is Ours: both capitals by the winner")
	w2 = w.duplicate(true)
	w2["home_lost"] = {"crown": true}
	check(not (Achievements.judge_ww(w2)["unlock"] as Array).has("no_capital"), "Not One Capital: a home region lost")
	w2 = w.duplicate(true)
	w2["hard"] = false
	check(Achievements.judge_ww(w2)["unlock"].is_empty() and Achievements.judge_ww(w2)["world"] == "", "World War: not below HARD")
	w2 = w.duplicate(true)
	w2["humans"] = ["crown", "brood"]
	check(Achievements.judge_ww(w2)["world"] == "", "World War: not hot-seat")
	w2 = w.duplicate(true)
	w2["sides"] = 2
	check(Achievements.judge_ww(w2)["world"] == "", "World War: three sides only")
	for f in ["crown", "clockwork", "brood"]:
		var wf := w.duplicate(true)
		wf["humans"] = [f]
		wf["winner"] = f
		var fb := {}
		for o in wf["order"]:
			if o != f:
				fb[o] = f
		wf["fell_by"] = fb
		Achievements.record_ww(wf)
	check(Achievements.unlocked("world_ours") and Achievements.unlocked("no_capital"), "The World Is Ours with all three")
	var tt := {"live": true, "format": "double", "mode": "online", "humans": 8, "all_humans": true, "me": 3, "champion": 3, "lost": true}
	check((Achievements.judge_tour(tt)["unlock"] as Array).has("losers"), "From the Losers' Bracket")
	for k in [["lost", false], ["humans", 7], ["all_humans", false], ["me", 2], ["format", "single"], ["mode", "offline"]]:
		check(Achievements.judge_tour(with(tt, k[0], k[1]))["unlock"].is_empty(), "the Losers' Bracket refused: %s = %s" % [k[0], str(k[1])])

	# ---- the stills
	check(not Achievements.unlocked("every_road") or StillGallery.seen_count() >= StillGallery.all().size(), "Every Road Taken only with every picture seen")

	# ---- real matches: counted, refused, the hooks
	Achievements.reset_for_test(TEST_PATH)
	main.start({"map": "greenhold", "seed": 11, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "optimal"}]})
	await process_frame
	var g = main.game
	g.hud.countdown = 0.0
	paused = false
	for i in 3:
		await physics_frame
	check(g.has_meta("ach"), "a skirmish against the computer is counted")
	var tr: Dictionary = g.get_meta("ach")
	check(tr["foes"].size() == 1 and int(tr["foes"][0]["level"]) == 2 and tr["foes"][0]["plan"] == "optimal", "the foe read as HARD OPTIMAL")
	var at: Vector2 = g.halls_of(0)[0].center() + Vector2(200, 200)
	var gun = g._add_unit("cannon", 0, at)
	gun.set_canister(true)
	for i in 3:
		var e = g._add_unit("raptor", 1, at + Vector2(40, 0))
		e.take_damage(99999, gun)
	check(int(tr["canister"]) == 3, "canister kills counted by the real hook (%d)" % int(tr["canister"]))
	var q = BroodNew.queen(g, 1)
	if q != null:
		q.take_damage(999999, gun)
		check(float(tr["queen_t"]) >= 0.0, "the Brood Mother's death by the player is noted")
	var hb = g.halls_of(0)[0]
	hb.last_hit_team = 1
	var lost0 := int(tr["bld_lost"])
	hb.take_damage(999999, null)
	await physics_frame
	check(int(tr["bld_lost"]) > lost0, "a building the enemy brought down counts as lost")
	main._to_menu()
	await process_frame

	# a demo (computers only), the sandbox and a command-line switch count nothing
	main.start({"map": "greenhold", "seed": 12, "slots": [
		{"who": "hard", "faction": "crown", "colour": 0, "side": 0},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]})
	await process_frame
	check(not main.game.has_meta("ach"), "computers only: nothing counted")
	main._to_menu()
	await process_frame
	main.start({"map": "greenhold", "seed": 13, "sandbox": true, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]})
	await process_frame
	check(not main.game.has_meta("ach"), "the sandbox: nothing counted")
	main._to_menu()
	await process_frame
	Achievements.test_args = ["farmaw:2.0"]
	main.start({"map": "greenhold", "seed": 14, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]})
	await process_frame
	check(not main.game.has_meta("ach"), "a command-line switch: nothing counted")
	check(Achievements.cheats(), "a switch reads as cheats")
	Achievements.test_args = ["ranked_dev", "dev_sid:123"]
	check(not Achievements.cheats(), "the ranked DEV sign-in is no cheat")
	Achievements.test_args = []
	main._to_menu()
	await process_frame
	var fake := Game.new()
	fake.replay = ReplayPlayer.new()
	check(not Achievements.real_game(fake), "a replay is no real game")
	fake.free()

	# ---- the page
	Achievements.unlock("canister")
	check(main.menu_open("achievements") != null, "OFFLINE > ACHIEVEMENTS is on the main menu")
	main.show_achievements()
	await process_frame
	var list = main.ui_layer.find_child("AchievementList", true, false)
	check(list != null and list.get_child_count() == 29, "the page lists all 29")
	var row = main.ui_layer.find_child("Ach_last_stroke", true, false)
	check(row != null and _has_text(row, "???"), "a hidden one not earned shows ???")
	var row2 = main.ui_layer.find_child("Ach_canister", true, false)
	check(row2 != null and _has_text(row2, "EARNED"), "an earned one shows its date")
	var row3 = main.ui_layer.find_child("Ach_nine_thrones", true, false)
	check(row3 != null and _has_text(row3, "0 of 9"), "progress shown (0 of 9)")
	check(main.menu_back(), "BACK (Esc) leaves the page")
	Settings.device = "mobile"
	Settings.apply()
	main.show_achievements(true)
	await process_frame
	check(main.ui_layer.find_child("AchievementList", true, false) != null, "the page opens on a phone too")
	Settings.device = "pc"
	Settings.apply()
	main.show_settings("OTHER")
	await process_frame
	Achievements.reset_for_test(TEST_PATH)
	DirAccess.remove_absolute(TEST_PATH)
	print("DONE  %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)


func _has_text(n: Node, s: String) -> bool:
	if n is Label and String((n as Label).text).contains(s):
		return true
	for c in n.get_children():
		if _has_text(c, s):
			return true
	return false
