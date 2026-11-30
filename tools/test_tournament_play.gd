extends SceneTree
## TOURNAMENTS, PLAYED IN THE GAME (docs/tournament.md): an ALL COMPUTER tournament of two (a Crown and a Brood
## computer, double elimination, best of 1, a short time limit) run from its page with PLAY EVERY GAME QUICKLY: every
## game a real match, played one after another at QUICK_SPEED with the picture covered, ended at the time limit by the
## lead rule (or played again), its result and replay put on the bracket by the game itself, until the champion.
## Then the same for a 2v2 TEAM tournament (job tournament-formats): two computer teams of two, four slots a game, the
## lead rule by team. Then (job tournament-room, docs/tournament_room.md) THE ROOM pressed like a player: MAKE A
## TOURNAMENT, all computer, a format and the size changed in place (the bracket redrawn), FILL WITH COMPUTERS, START, PLAY
## EVERY GAME QUICKLY to the champion (`only:3`); and a person against a computer in an offline tournament, PLAY IT HERE, the
## game's own result in the bracket (`only:4`). `only:1` / `only:2` runs one of the first two.
##   godot --headless --script res://tools/test_tournament_play.gd [-- limit:40 only:2]
var main
var fails := 0
var checks := 0
var limit := 40
var tid := ""
var only := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	print(("CHECK ok   " if c else "CHECK FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("limit:"):
			limit = int(a.substr(6))
		if a.begins_with("only:"):
			only = int(a.substr(5))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await create_timer(0.5).timeout
	for ts in [1, 2]:
		if only == 0 or only == ts:
			await _run_one(ts)
	if only == 0 or only == 3:
		await _run_room()
	if only == 0 or only == 4:
		await _run_local()
	print("tournament play: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _run_one(ts: int) -> void:
	var tag := "1v1" if ts == 1 else "%dv%d" % [ts, ts]
	print("---- %s" % tag)
	var t := Tournament.make("Play Test " + tag, {"mode": "computer", "format": "double", "bo": 1, "bo_final": 1, "time_limit": limit,
		"map_rule": "random", "maps": ["greenhold"], "team_size": ts})
	if ts == 1:
		t.add_player("Crown Optimal", "crown", "hard", "optimal")
		t.add_player("Brood Optimal", "brood", "hard", "optimal")
	else:
		t.add_team("Crown and Brood", [{"name": "Crown Optimal", "faction": "crown", "who": "hard", "plan": "optimal"},
			{"name": "Brood Optimal", "faction": "brood", "who": "hard", "plan": "optimal"}])
		t.add_team("Clockwork and Crown", [{"name": "Clockwork Optimal", "faction": "clockwork", "who": "hard", "plan": "optimal"},
			{"name": "Crown Balanced", "faction": "crown", "who": "hard", "plan": "balanced"}])
	ok(t.start(), "%s: the tournament starts" % tag)
	t.save()
	tid = String(t.d["id"])
	TournamentPage.show_tournament(main, tid)
	await process_frame
	var p: TournamentPage = main.ui_layer.find_child("TournamentPage", true, false)
	ok(p != null and p.t != null, "its page opens")
	var b: Button = main.ui_layer.find_child("Tour_PlayAll", true, false)
	ok(b != null, "PLAY EVERY GAME QUICKLY is on the page")
	b.pressed.emit()
	await process_frame
	ok(main.game != null and not main.tour_game.is_empty(), "a game of the tournament is under way")
	if main.game:
		ok(main.game.n_players() == 2 * ts, "%s: the game has %d players (%d)" % [tag, 2 * ts, main.game.n_players()])
		var sd := {}
		for x in main.game.sides:
			sd[int(x)] = int(sd.get(int(x), 0)) + 1
		ok(sd.size() == 2 and sd.values().all(func(v) -> bool: return int(v) == ts), "%s: two sides of %d" % [tag, ts])
	ok(Engine.time_scale == TournamentPage.QUICK_SPEED, "played quickly (x%d)" % int(Engine.time_scale))
	var t0 := Time.get_ticks_msec()
	var games := 0
	var last_game: Game = null
	while Time.get_ticks_msec() - t0 < 900000:
		await process_frame
		if main.game and main.game != last_game:
			last_game = main.game
			games += 1
		var cur := Tournament.load_from("user://tournaments/%s.json" % tid)
		if cur and cur.done() and main.game == null:
			break
	var fin := Tournament.load_from("user://tournaments/%s.json" % tid)
	ok(fin != null and fin.done(), "the tournament ran to its champion (%s)" % (fin.pname(int(fin.d["champion"])) if fin else "?"))
	var played := fin.all_games() if fin else []
	ok(played.size() >= 2, "%d games are on the bracket (%d matches started)" % [played.size(), games])
	var timed := played.filter(func(g) -> bool: return g["how"] == "time").size()
	ok(timed + played.filter(func(g) -> bool: return g["how"] == "played").size() == played.size(), "each game won by the game or at the time limit (%d at the limit)" % timed)
	var rp := played.filter(func(g) -> bool: return String(g["replay"]) != "" and FileAccess.file_exists(ReplayFile.DIR + "/" + String(g["replay"])))
	ok(rp.size() == played.size(), "every game's replay is kept and linked (%d of %d)" % [rp.size(), played.size()])
	ok(Engine.time_scale == 1.0, "the game's speed is back to normal")
	ok(main.ui_layer.find_child("TournamentPage", true, false) != null, "back on the tournament's page")
	for g in rp:
		ReplayFile.delete(ReplayFile.DIR + "/" + String(g["replay"]))
	if ts > 1 and fin:
		ok(fin.player(int(fin.d["champion"])).has("members"), "%s: the champion is a team" % tag)
		ok(played.all(func(g) -> bool: return String(g["fa"]).split(",").size() == ts), "%s: each game keeps the team's factions" % tag)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tournaments/%s.json" % tid))
	TournamentPage.show_home(main)
	await process_frame


# ================================================================== the room (job tournament-room)

func _btn(nm: String) -> BaseButton:
	return main.ui_layer.find_child(nm, true, false) as BaseButton


func _choose(nm: String, i: int) -> bool:
	var o := main.ui_layer.find_child(nm, true, false) as OptionButton
	if o == null:
		return false
	o.select(i)
	o.item_selected.emit(i)
	return true


func _summary() -> String:
	var l := main.ui_layer.find_child("Tour_RoomSummary", true, false) as Label
	return l.text if l else ""


func _run_room() -> void:
	print("---- the room")
	TournamentPage.show_home(main)
	await process_frame
	var mk := _btn("Tour_Make")
	ok(mk != null, "room: MAKE A TOURNAMENT on the page")
	mk.pressed.emit()
	await process_frame
	var p: TournamentPage = main.ui_layer.find_child("TournamentPage", true, false)
	ok(p != null and p.t != null and p.t.d["state"] == "signup" and p.t.has_seats(), "room: the room opens at once")
	ok(main.ui_layer.find_child("Tour_RoomBracket", true, false) != null, "room: the bracket is there from the start")
	ok(_summary().contains("7"), "room: 8 seats, single elimination: 7 matches (%s)" % _summary())
	var tid2 := String(p.t.d["id"])
	_btn("Tour_Room_rules").pressed.emit()
	await process_frame
	ok(_choose("Tour_Rule_mode", 2), "room: KIND changed in place (all computer)")
	await process_frame
	ok(p.t.d["mode"] == "computer", "room: the tournament is all computer now")
	ok(_choose("Tour_Rule_format", 1), "room: FORMAT changed in place")
	await process_frame
	ok(p.t.d["format"] == "double" and _summary().contains(Loc.t(Tournament.FORMAT_NAME["double"])), "room: the bracket follows (%s)" % _summary())
	_choose("Tour_Rule_bo", 0)
	_choose("Tour_Rule_bo_final", 0)
	_btn("Tour_Room_entrants").pressed.emit()
	await process_frame
	_btn("Tour_RoomSize4").pressed.emit()
	await process_frame
	ok((p.t.d["seats"] as Array).size() == 4, "room: 4 seats now")
	_btn("Tour_FillComputers").pressed.emit()
	await process_frame
	ok(p.t.seat_count("open") == 0 and p.t.players().size() == 4, "room: FILL WITH COMPUTERS fills the 4")
	p.t.d["time_limit"] = limit
	p.t.d["maps"] = ["greenhold"]
	p._save()
	var st := _btn("Tour_Start")
	ok(st != null and not st.disabled, "room: START is ready")
	st.pressed.emit()
	await process_frame
	ok(p.t.d["state"] == "running" and main.ui_layer.find_child("Tour_Bracket", true, false) != null, "room: started, on the tournament's page")
	var b := _btn("Tour_PlayAll")
	ok(b != null, "room: PLAY EVERY GAME QUICKLY")
	if b == null:
		return
	b.pressed.emit()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200000:
		await process_frame
		var cur := Tournament.load_from("user://tournaments/%s.json" % tid2)
		if cur and cur.done() and main.game == null:
			break
	var fin := Tournament.load_from("user://tournaments/%s.json" % tid2)
	ok(fin != null and fin.done(), "room: the room's tournament ran to its champion (%s)" % (fin.pname(int(fin.d["champion"])) if fin else "?"))
	for g in (fin.all_games() if fin else []):
		if String(g["replay"]) != "":
			ReplayFile.delete(ReplayFile.DIR + "/" + String(g["replay"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tournaments/%s.json" % tid2))
	TournamentPage.show_home(main)
	await process_frame


## A person against a computer (offline): PLAY IT HERE plays it on this device; the time limit ends it; the result goes
## into the bracket by itself.
func _run_local() -> void:
	print("---- a person against a computer")
	var t := TournamentRoom.make_new(false)
	t.d.merge({"bo": 1, "bo_final": 1, "time_limit": limit, "map_rule": "random", "maps": ["greenhold"], "seeding": "manual", "factions": "event"}, true)
	t.set_size(2)
	var ana := TournamentRoom.add_person(t, "Ana", "crown")
	TournamentRoom.add_computer(t, -1, "brood", "optimal", "easy")
	ok(t.start(), "local: a person v a computer starts")
	t.save()
	var tid3 := String(t.d["id"])
	TournamentPage.show_tournament(main, tid3)
	await process_frame
	var p: TournamentPage = main.ui_layer.find_child("TournamentPage", true, false)
	p._open_match(int(p.t.ready_matches()[0]["id"]))
	await process_frame
	var ph := _btn("Tour_PlayHere")
	ok(ph != null, "local: the match card offers PLAY IT HERE")
	if ph == null:
		return
	ph.pressed.emit()
	await process_frame
	ok(main.game != null and main.game.human >= 0 and main.game.n_players() == 2, "local: a game with the person in it and the computer")
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600000:
		await process_frame
		var cur := Tournament.load_from("user://tournaments/%s.json" % tid3)
		if cur and not cur.all_games().is_empty() and main.game == null:
			break
	Engine.time_scale = 1.0
	var fin := Tournament.load_from("user://tournaments/%s.json" % tid3)
	var games := fin.all_games() if fin else []
	ok(games.size() >= 1, "local: the game's own result is in the bracket (%d)" % games.size())
	ok(fin != null and (fin.done() or games.size() >= 1), "local: %s" % ("champion " + fin.pname(int(fin.d["champion"])) if fin and fin.done() else "played again at the bell"))
	ok(main.ui_layer.find_child("TournamentPage", true, false) != null, "local: back on the tournament's page")
	for g in games:
		if String(g["replay"]) != "":
			ReplayFile.delete(ReplayFile.DIR + "/" + String(g["replay"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tournaments/%s.json" % tid3))
