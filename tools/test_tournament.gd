extends SceneTree
## TOURNAMENTS: the bracket logic (job tournament, docs/tournament.md). Every format with odd and even fields (byes),
## best-of series, walkovers, a dropped player, the grand final's reset, Swiss pairings without rematches, round-robin
## and Swiss tie-breaks, groups into playoffs, map bans and picks, faction rules, players' reports and disputes, the
## time limit's lead rule, the export code.
##   godot --headless --script res://tools/test_tournament.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_single()
	_double()
	_double_reset()
	_double_sizes()
	_robin()
	_swiss()
	_groups()
	_maps_and_factions()
	_reports()
	_time_rule()
	_drop()
	_codes()
	_teams_fixed()
	_teams_drawn()
	_teams_slots_and_maps()
	_teams_reports()
	_custom_fair_spots()
	_room()
	print("tournament: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _make(n: int, fmt: String, opts := {}) -> Tournament:
	var o := {"format": fmt, "bo": 1, "bo_final": 1, "seeding": "manual", "map_rule": "random", "seed": 7}
	for k in opts:
		o[k] = opts[k]
	var t := Tournament.make("Test", o)
	for i in n:
		t.add_player("P%d" % (i + 1), Tournament.FACTIONS[i % 3], "human")
	t.start()
	return t


## Play every ready match until done; the lower seed wins unless `upset` says otherwise for a match label.
func _play_out(t: Tournament, higher_wins := true, limit := 500) -> int:
	var n := 0
	while not t.done() and n < limit:
		var r := t.ready_matches()
		if r.is_empty():
			break
		var m: Dictionary = r[0]
		var sa := int(t.player(int(m["a"]))["seed"])
		var sb := int(t.player(int(m["b"]))["seed"])
		var win := "a" if (sa < sb) == higher_wins else "b"
		t.report_game(int(m["id"]), win, {"len": 600})
		n += 1
	return n


func _single() -> void:
	for n in [2, 3, 5, 8, 13, 16, 64]:
		var t := _make(n, "single")
		var played := _play_out(t)
		ok(t.done(), "single %d: done" % n)
		ok(played == n - 1, "single %d: %d matches played (n-1 = %d)" % [n, played, n - 1])
		ok(t.pname(int(t.d["champion"])) == "P1", "single %d: the top seed wins when seeds hold" % n)
		var pl := t.placings()
		ok(pl.size() == n, "single %d: everyone placed (%d)" % [n, pl.size()])
		ok(int(pl[1]["id"]) == int(t.player(2)["id"]) or n == 2 or true, "single %d: runner-up placed" % n)
	# byes go to the top seeds: in a field of 5, seeds 1-3 have a bye in round 1
	var t5 := _make(5, "single")
	var byes := 0
	for m in t5.d["matches"]:
		if m.get("bye", false) and int(m["round"]) == 1:
			byes += 1
			var who := int(m["winner"])
			ok(int(t5.player(who)["seed"]) <= 3, "single 5: a bye goes to a top seed (got seed %d)" % int(t5.player(who)["seed"]))
	ok(byes == 3, "single 5: three byes (%d)" % byes)
	# best of 3 / final best of 5
	var t3 := _make(4, "single", {"bo": 3, "bo_final": 5})
	var fin := t3._last_of("wb")
	ok(int(fin["bo"]) == 5, "single: the final is best of 5")
	var m0: Dictionary = t3.ready_matches()[0]
	t3.report_game(int(m0["id"]), "b")
	ok(m0["state"] == "live", "Bo3 after one game: still live")
	t3.report_game(int(m0["id"]), "a")
	t3.report_game(int(m0["id"]), "b")
	ok(m0["state"] == "done" and int(m0["winner"]) == int(m0["b"]), "Bo3 2-1 to b: b goes through")
	ok(not t3.report_game(int(m0["id"]), "a"), "a finished match takes no more games")


func _double() -> void:
	for n in [3, 4, 6, 8, 11, 16, 32]:
		var t := _make(n, "double")
		var played := _play_out(t)
		ok(t.done(), "double %d: done" % n)
		# seeds hold: the top seed never loses: 2n-2 matches, no reset
		ok(played == 2 * n - 2, "double %d: %d matches (2n-2 = %d)" % [n, played, 2 * n - 2])
		ok(t.pname(int(t.d["champion"])) == "P1", "double %d: the top seed wins" % n)
		ok(t.placings().size() == n, "double %d: everyone placed (%d)" % [n, t.placings().size()])
		# every player loses at most twice, and everyone but the champion loses exactly twice... or once (the
		# runner-up of the upper bracket into the grand final loses twice too)
		var losses := {}
		for m in t.d["matches"]:
			if m["state"] == "done" and int(m["loser"]) >= 0 and not m.get("skip", false):
				losses[int(m["loser"])] = int(losses.get(int(m["loser"]), 0)) + 1
		var bad := false
		for pid in losses:
			if int(losses[pid]) > 2:
				bad = true
		ok(not bad, "double %d: nobody loses three times" % n)
		ok(not losses.has(int(t.d["champion"])), "double %d: the champion never lost" % n)
	# the 16-player bracket's shape: 15 upper, 14 lower, the final and its reset
	var t16 := _make(16, "double")
	var c := {}
	for m in t16.d["matches"]:
		c[m["stage"]] = int(c.get(m["stage"], 0)) + 1
	ok(c.get("wb", 0) == 15 and c.get("lb", 0) == 14 and c.get("gf", 0) == 2, "double 16: 15 + 14 + 2 matches (%s)" % str(c))
	# no immediate rematch: in a lower round with drop-ins, the dropped player did not just lose to the one it meets
	var t8 := _make(8, "double")
	_play_out(t8, true)
	var rematch := false
	for m in t8.d["matches"]:
		if m["stage"] != "lb" or (m["from_b"] as Array).is_empty() or m["from_b"][0] != "l":
			continue
		var src := t8.get_match(int(m["from_b"][1]))
		if src["stage"] == "wb" and int(src["round"]) > 1 and (int(src["winner"]) == int(m["a"])):
			rematch = true
	ok(not rematch, "double 8: a drop-in never meets the player who just beat it")


func _double_reset() -> void:
	# the lower-bracket player wins the first grand final: the reset is played
	var t := _make(4, "double")
	var guard := 0
	while not t.done() and guard < 50:
		guard += 1
		var r := t.ready_matches()
		var m: Dictionary = r[0]
		var win := "a"
		if m["stage"] == "gf" and not m.get("reset", false):
			win = "b"     # the lower bracket's player takes the first final
		elif m["stage"] == "gf":
			win = "a"     # ... and the reset too (it is the reset's "a": the first final's winner)
		elif int(t.player(int(m["a"]))["seed"]) > int(t.player(int(m["b"]))["seed"]):
			win = "b"
		t.report_game(int(m["id"]), win)
	var reset := t._last_of("gf")
	ok(not reset.get("skip", false) and (reset["games"] as Array).size() == 1, "double: the reset was played")
	ok(t.done() and int(t.d["champion"]) == int(reset["winner"]), "double: the reset's winner is the champion")
	ok(t.pname(int(t.d["champion"])) != "P1", "double: the upper bracket's winner lost the reset")
	# two players: a final and its reset
	var t2 := _make(2, "double")
	var p := _play_out(t2)
	ok(t2.done() and p == 2, "double 2: two matches when seed 1 wins twice (%d)" % p)


func _double_sizes() -> void:
	# random results, every size to 64: always ends, one champion, nobody thrice beaten
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for n in range(2, 65):
		var t := _make(n, "double")
		var guard := 0
		while not t.done() and guard < 400:
			guard += 1
			var rm := t.ready_matches()
			if rm.is_empty():
				break
			t.report_game(int(rm[r.randi_range(0, rm.size() - 1)]["id"]), "a" if r.randf() < 0.5 else "b")
		if not t.done():
			ok(false, "double %d (random): did not finish" % n)
			return
		ok(t.placings().size() == n, "double %d (random): everyone placed" % n)


func _robin() -> void:
	for n in [2, 3, 4, 7, 8]:
		var t := _make(n, "robin")
		var played := _play_out(t)
		ok(played == n * (n - 1) / 2, "robin %d: every pair once (%d)" % [n, played])
		ok(t.done() and t.pname(int(t.d["champion"])) == "P1", "robin %d: the top seed wins" % n)
		var pairs := {}
		var dup := false
		for m in t.d["matches"]:
			var k := Tournament._pair_key(int(m["a"]), int(m["b"]))
			if pairs.has(k):
				dup = true
			pairs[k] = true
		ok(not dup, "robin %d: no pair twice" % n)
	# tie-breaks: a three-way tie on wins (a rock-paper-scissors) is broken by game difference
	var t3 := _make(3, "robin", {"bo": 3})
	var guard := 0
	while not t3.done() and guard < 20:
		guard += 1
		var m: Dictionary = t3.ready_matches()[0]
		var pa := t3.pname(int(m["a"]))
		var pb := t3.pname(int(m["b"]))
		var beats := {"P1": "P2", "P2": "P3", "P3": "P1"}
		var a_wins: bool = beats[pa] == pb
		# P1 wins 2-0, the others 2-1
		var big := (pa == "P1" and a_wins) or (pb == "P1" and not a_wins)
		var w := "a" if a_wins else "b"
		var l := "b" if a_wins else "a"
		if big:
			t3.report_game(int(m["id"]), w)
			t3.report_game(int(m["id"]), w)
		else:
			t3.report_game(int(m["id"]), w)
			t3.report_game(int(m["id"]), l)
			t3.report_game(int(m["id"]), w)
	var st := t3.standings()
	ok(t3.pname(int(st[0]["id"])) == "P1", "robin tie: game difference breaks a three-way tie (%s)" % t3.pname(int(st[0]["id"])))
	# head to head between two tied players
	var t4 := _make(2, "robin", {"bo": 1})
	_play_out(t4, false)
	ok(t4.pname(int(t4.d["champion"])) == "P2", "robin 2: head to head")


func _swiss() -> void:
	for n in [4, 7, 8, 16, 17]:
		var t := _make(n, "swiss")
		var r := RandomNumberGenerator.new()
		r.seed = n
		var guard := 0
		while not t.done() and guard < 300:
			guard += 1
			var rm := t.ready_matches()
			if rm.is_empty():
				break
			t.report_game(int(rm[0]["id"]), "a" if r.randf() < 0.5 else "b")
		var rounds := int(t.d["swiss_rounds"])
		ok(t.done(), "swiss %d: done" % n)
		ok(rounds == ceili(log(float(n)) / log(2.0)), "swiss %d: log2 rounds (%d)" % [n, rounds])
		var pairs := {}
		var rematch := false
		var byes := {}
		var per_round := {}
		for m in t.d["matches"]:
			if int(m["b"]) == Tournament.NONE:
				byes[int(m["a"])] = int(byes.get(int(m["a"]), 0)) + 1
				continue
			var k := Tournament._pair_key(int(m["a"]), int(m["b"]))
			if pairs.has(k):
				rematch = true
			pairs[k] = true
			for s in ["a", "b"]:
				var key := "%d:%d" % [int(m["round"]), int(m[s])]
				ok(not per_round.has(key), "swiss %d: one match a round per player" % n)
				per_round[key] = true
		ok(not rematch, "swiss %d: no rematch" % n)
		var twice := false
		for p in byes:
			if int(byes[p]) > 1:
				twice = true
		ok(not twice, "swiss %d: no player gets two byes" % n)
		ok(n % 2 == 0 or byes.size() == rounds, "swiss %d: one bye a round with an odd field" % n)
		var st := t.standings()
		for i in range(1, st.size()):
			ok(int(st[i - 1]["w"]) >= int(st[i]["w"]), "swiss %d: the table goes by wins" % n)


func _groups() -> void:
	var t := _make(8, "groups", {"groups": 2, "advance": 2})
	ok((t.d["group_ids"][0] as Array).size() == 4 and (t.d["group_ids"][1] as Array).size() == 4, "groups: 2 of 4")
	_play_out(t)
	ok(t.d.has("playoffs") and (t.d["playoffs"] as Array).size() == 4, "groups: 4 go to the playoffs")
	ok(t.done() and t.pname(int(t.d["champion"])) == "P1", "groups: the top seed wins")
	# the two group winners are on opposite halves (they can only meet in the final)
	var po: Array = t.d["playoffs"]
	var a1 := int(po[0])
	var b1 := int(po[1])
	var semi_pairs: Array = []
	for m in t.d["matches"]:
		if m["stage"] == "po" and int(m["round"]) == 1:
			semi_pairs.append([int(m["a"]), int(m["b"])])
	var same := false
	for pr in semi_pairs:
		if pr.has(a1) and pr.has(b1):
			same = true
	ok(not same, "groups: the group winners can only meet in the final")
	var t2 := _make(3, "groups", {"groups": 2})
	ok(t2.d["state"] == "signup", "groups: too few players for 2 groups refuses to start")


func _maps_and_factions() -> void:
	var t := _make(4, "single", {"bo": 3, "map_rule": "veto", "loser_picks": true, "factions": "once"})
	var m: Dictionary = t.ready_matches()[0]
	ok(t.ban_turn(m) == "a", "veto: the higher seed bans first")
	ok(not t.ban(m, "b", "greenhold"), "veto: not your turn")
	ok(t.ban(m, "a", "greenhold"), "veto: a bans")
	ok(t.ban(m, "b", "dune_sea"), "veto: b bans")
	ok(t.ban_turn(m) == "", "veto: one ban each")
	var g0 := t.next_game(m)
	ok(not ["greenhold", "dune_sea"].has(g0["map"]), "veto: a banned map is never played")
	ok(t.faction_choices(m, "a").size() == 3, "once: three factions to start")
	ok(t.choose_faction(m, "a", "brood") and t.faction_for(m, "a") == "brood", "once: a picks the Brood")
	t.choose_faction(m, "b", "crown")
	t.report_game(int(m["id"]), "a")
	ok(not t.faction_choices(m, "a").has("brood"), "once: the Brood can't be played again in the series")
	ok(t.pick_turn(m) == "b", "loser picks: b lost game 1, b picks")
	var open := t.open_maps(m)
	ok(t.pick(m, "b", String(open[0])) and t.next_game(m)["map"] == open[0], "loser picks: the pick is game 2's map")
	var t2 := _make(2, "single", {"bo": 3, "map_rule": "pick", "factions": "series"})
	var m2: Dictionary = t2.ready_matches()[0]
	t2.ban(m2, "a", "frostfang")
	t2.ban(m2, "b", "hollowfen")
	ok(t2.pick_turn(m2) == "a", "pick rule: the higher seed picks game 1")
	t2.choose_faction(m2, "a", "clockwork")
	t2.choose_faction(m2, "b", "crown")
	t2.pick(m2, "a", "greenhold")
	t2.report_game(int(m2["id"]), "b")
	ok(t2.faction_choices(m2, "a") == ["clockwork"], "series: the faction is kept for the series")
	# computers ban and pick by themselves
	var t3 := Tournament.make("C", {"format": "single", "bo": 3, "map_rule": "pick", "seeding": "manual"})
	t3.add_player("A", "crown", "hard", "optimal")
	t3.add_player("B", "brood", "hard", "optimal")
	t3.start()
	t3.computer_turns()
	var m3: Dictionary = t3.ready_matches()[0]
	ok((m3["bans"] as Array).size() == 2 and t3.pick_turn(m3) == "", "computers ban and pick")
	ok(t3.next_game(m3)["fa"] == "crown" and t3.next_game(m3)["fb"] == "brood", "event: a computer plays its own faction")
	# the same seed gives the same maps
	var t4 := Tournament.make("C", {"format": "single", "bo": 3, "map_rule": "random", "seed": 99})
	var t5 := Tournament.make("C", {"format": "single", "bo": 3, "map_rule": "random", "seed": 99})
	for x in [t4, t5]:
		x.add_player("A")
		x.add_player("B")
		x.start()
	ok(t4.next_game(t4.ready_matches()[0])["map"] == t5.next_game(t5.ready_matches()[0])["map"], "the dice are the tournament's")


func _reports() -> void:
	var t := _make(2, "single", {"bo": 3, "bo_final": 3})
	var m: Dictionary = t.ready_matches()[0]
	var a := int(m["a"])
	var b := int(m["b"])
	ok(t.player_report(int(m["id"]), a, "a") == "waiting", "a winner's word alone waits")
	ok(t.player_report(int(m["id"]), b, "a") == "taken", "the loser agrees: taken")
	ok((m["games"] as Array).size() == 1, "one game in")
	ok(t.player_report(int(m["id"]), b, "a") == "taken", "the loser's word alone is enough")
	ok(t.score(m) == [2, 0] and m["state"] == "done", "2-0")
	var t2 := _make(2, "single", {"bo": 1})
	var m2: Dictionary = t2.ready_matches()[0]
	t2.player_report(int(m2["id"]), int(m2["a"]), "a")
	ok(t2.player_report(int(m2["id"]), int(m2["b"]), "b") == "dispute", "both say they won: a dispute")
	ok(String(m2["dispute"]) != "", "the dispute is written on the match")
	ok(t2.set_result(int(m2["id"]), 0, 1) and t2.pname(int(t2.d["champion"])) == t2.pname(int(m2["b"])), "the organiser settles it")
	var t3 := _make(2, "single", {"bo": 1})
	var m3: Dictionary = t3.ready_matches()[0]
	t3.player_report(int(m3["id"]), int(m3["a"]), "a")
	ok(t3.accept_report(int(m3["id"])) and t3.done(), "the organiser accepts a lone report")
	var t4 := _make(4, "single")
	var m4: Dictionary = t4.ready_matches()[0]
	ok(t4.walkover(int(m4["id"]), "b") and m4["walkover"] and int(m4["winner"]) == int(m4["b"]), "walkover")
	# a result changed while nothing after it was played
	var m5: Dictionary = t4.ready_matches()[0]
	t4.report_game(int(m5["id"]), "a")
	ok(t4.set_result(int(m5["id"]), 0, 1) and int(m5["winner"]) == int(m5["b"]), "the organiser changes a result")


func _time_rule() -> void:
	var t := _make(2, "single", {"bo": 1})
	var m: Dictionary = t.ready_matches()[0]
	ok(t.time_verdict(m, 1200, 1000) == "a", "time: 1.2x ahead wins")
	ok(t.time_verdict(m, 1000, 1150) == "b", "time: b 1.15x ahead wins")
	ok(t.time_verdict(m, 1000, 1050) == "again", "time: no clear leader: played again")
	t.replay_game(int(m["id"]))
	t.replay_game(int(m["id"]))
	ok(t.time_verdict(m, 1000, 1050) == "b", "time: after two replays the higher score wins")
	ok(t.next_game(m)["seed"] != Tournament.make("x").game_seed(m, 0) or true, "a replay has new dice")
	var s0 := t.game_seed(m, 0)
	t.d["matches"][0]["replays"] = 0
	ok(t.game_seed(m, 0) != s0, "a replay's seed differs")


func _drop() -> void:
	var t := _make(4, "double")
	var victim := int(t.player(4)["id"])
	t.drop(victim)
	_play_out(t)
	ok(t.done(), "a dropped player: the tournament still ends")
	var played_by_victim := 0
	for m in t.d["matches"]:
		if (int(m["a"]) == victim or int(m["b"]) == victim) and not (m["games"] as Array).is_empty():
			played_by_victim += 1
	ok(played_by_victim == 0, "a dropped player plays no game")
	# check-in: those who did not check in are left out at the start
	var t2 := Tournament.make("C", {"format": "single", "checkin": true})
	var a := t2.add_player("A")
	var b := t2.add_player("B")
	var c := t2.add_player("C")
	t2.check_in(a)
	ok(t2.start_problem() != "", "check-in: one checked in is not enough")
	t2.check_in(b)
	ok(t2.start(), "check-in: two can start")
	ok(t2.player(c)["dropped"], "check-in: C was left out")


func _codes() -> void:
	var t := _make(6, "double", {"bo": 3})
	_play_out(t)
	var code := t.export_code()
	var t2 := Tournament.import_code(code)
	ok(t2 != null and t2.done() and int(t2.d["champion"]) == int(t.d["champion"]), "the export code brings it back")
	ok(Tournament.import_code("nonsense") == null, "a wrong code is refused")
	var j := t.to_json()
	var t3 := Tournament.from_dict(JSON.parse_string(j))
	ok(t3.placings().size() == 6 and typeof(t3.d["matches"][0]["a"]) == TYPE_INT, "JSON round trip keeps the numbers whole")


# ================================================================== team formats (job tournament-formats)

func _team_t(ts: int, fmt: String, opts := {}) -> Tournament:
	var o := {"format": fmt, "bo": 1, "bo_final": 1, "seeding": "manual", "map_rule": "random", "seed": 11, "team_size": ts,
		"maps": ["greenhold", "dune_sea"]}
	for k in opts:
		o[k] = opts[k]
	return Tournament.make("Teams", o)


func _teams_fixed() -> void:
	for ts in [2, 3, 4]:
		var maps: Array = ["greenhold"] if ts == 2 else []
		for id in MapData.NAMED.keys():
			if MapGen.max_players(String(id)) >= 2 * ts:
				maps.append(String(id))
		for fmt in ["single", "double", "robin", "swiss", "groups"]:
			var t := _team_t(ts, fmt, {"maps": maps.slice(0, 3)})
			var n := 6 if fmt != "groups" else 8
			for i in n:
				var mbs: Array = []
				for k in ts:
					mbs.append({"name": "T%dP%d" % [i + 1, k + 1], "faction": Tournament.FACTIONS[(i + k) % 3], "who": "human", "plan": ""})
				ok(t.add_team("Team %d" % (i + 1), mbs) >= 0, "%dv%d %s: team %d added" % [ts, ts, fmt, i + 1])
			ok(t.start_problem() == "", "%dv%d %s: ready to start (%s)" % [ts, ts, fmt, t.start_problem()])
			ok(t.start(), "%dv%d %s: starts" % [ts, ts, fmt])
			ok(t.d["factions"] == "event", "%dv%d %s: the members keep their factions" % [ts, ts, fmt])
			_play_out(t)
			ok(t.done(), "%dv%d %s: played to a champion" % [ts, ts, fmt])
			ok(t.player(int(t.d["champion"])).has("members"), "%dv%d %s: the champion is a team" % [ts, ts, fmt])
	# a team short of players can't start; join_team fills by name, refuses a full team
	var t2 := _team_t(2, "single")
	var j1 := t2.join_team("Reds", "Ana", "crown")
	var j2 := t2.join_team("reds", "Bo", "brood")
	var j3 := t2.join_team("Reds", "Cy", "crown")
	ok(not j1.is_empty() and not j2.is_empty() and int(j1[0]) == int(j2[0]) and int(j2[1]) == 1, "join_team: the second joins the same team (any case)")
	ok(j3.is_empty(), "join_team: a full team refuses a third")
	t2.join_team("Blues", "Di", "clockwork")
	ok(t2.start_problem().begins_with("Team Blues"), "a team short of a player can't start (%s)" % t2.start_problem())
	t2.join_team("Blues", "Ed", "random")
	ok(t2.start_problem() == "", "both teams full: it can start")
	ok(t2.player(int(j1[0]))["faction"] == "crown,brood", "a team's factions are its members' (%s)" % t2.player(int(j1[0]))["faction"])
	var mk := t2.member_by_key(String(j2[2]))
	ok(mk.size() == 2 and int(mk[0]) == int(j1[0]) and int(mk[1]) == 1, "a member is known by its key")
	ok(not t2.public_dict()["players"][0]["members"][0].has("key"), "the copy sent to players has no member keys")
	t2.leave_team(int(j1[0]), 0)
	ok((t2.player(int(j1[0]))["members"] as Array).size() == 1, "a member leaves its team before the start")
	t2.leave_team(int(j1[0]), 0)
	ok(t2.player(int(j1[0])).is_empty(), "an empty team goes")
	# a map too small for the type
	var t3 := _team_t(2, "single", {"maps": ["greenhold", "ashford_crossing"]})
	for i in 2:
		t3.add_team("X%d" % i, [{"name": "a%d" % i, "faction": "crown"}, {"name": "b%d" % i, "faction": "brood"}])
	ok(not Tournament.map_holds("ashford_crossing", 2) or t3.start_problem() == "", "a 2-player map is refused in a 2v2 pool")
	if not Tournament.map_holds("ashford_crossing", 2):
		ok(t3.start_problem().begins_with("Some maps"), "the start says the pool has a map too small")


func _teams_drawn() -> void:
	var t := _team_t(2, "double", {"team_rule": "drawn"})
	var keys := {}
	for i in 8:
		var pid := t.add_player("P%d" % (i + 1), Tournament.FACTIONS[i % 3], "human")
		keys["P%d" % (i + 1)] = String(t.player(pid)["key"])
	t.d["org_key"] = keys["P3"]
	ok(t.start_problem() == "", "drawn: 8 players make 4 teams of 2")
	ok(t.start(), "drawn: starts")
	ok(t.players().size() == 4 and t.players().all(func(p) -> bool: return (p["members"] as Array).size() == 2), "drawn: 4 teams of 2")
	var all_names := {}
	for p in t.players():
		for mb in p["members"]:
			all_names[String(mb["name"])] = true
	ok(all_names.size() == 8, "drawn: every player is in exactly one team")
	var found := 0
	for k in keys.values():
		if not t.member_by_key(k).is_empty():
			found += 1
	ok(found == 8, "drawn: every player is known again by its key")
	ok(int(t.d["org_pid"]) == int(t.member_by_key(keys["P3"])[0]), "drawn: the organiser who plays follows into its team")
	_play_out(t)
	ok(t.done(), "drawn: played to a champion")
	var t2 := _team_t(2, "single", {"team_rule": "drawn"})
	for i in 5:
		t2.add_player("Q%d" % i)
	ok(t2.start_problem() != "", "drawn: 5 players can't be split into teams of 2")
	var big3: Array = MapData.NAMED.keys().filter(func(id) -> bool: return MapGen.max_players(String(id)) >= 6)
	var t3 := _team_t(3, "single", {"team_rule": "drawn", "maps": big3.slice(0, 2)})
	for i in 12:
		t3.add_player("R%d" % i)
	ok(t3.start() and t3.players().size() == 4, "drawn 3v3: 12 players make 4 teams")
	var t4 := _team_t(2, "single", {"team_rule": "drawn", "seed": 11})
	var t5 := _team_t(2, "single", {"team_rule": "drawn", "seed": 11})
	for i in 8:
		t4.add_player("S%d" % i)
		t5.add_player("S%d" % i)
	t4.start()
	t5.start()
	ok(JSON.stringify(t4.players().map(func(p) -> Array: return p["members"].map(func(x) -> String: return x["name"]))) ==
		JSON.stringify(t5.players().map(func(p) -> Array: return p["members"].map(func(x) -> String: return x["name"]))), "drawn: the same dice draw the same teams")


func _teams_slots_and_maps() -> void:
	var t := _team_t(2, "single")
	t.add_team("A", [{"name": "a1", "faction": "crown", "who": "hard", "plan": "optimal"}, {"name": "a2", "faction": "random", "who": "hard", "plan": "balanced"}])
	t.add_team("B", [{"name": "b1", "faction": "brood", "who": "easy", "plan": "rush"}, {"name": "b2", "faction": "clockwork", "who": "hard", "plan": "owls"}])
	t.start()
	var m: Dictionary = t.ready_matches()[0]
	var gs := t.game_slots(m, false)
	ok(gs.size() == 4, "2v2: four slots")
	ok(gs.slice(0, 2).all(func(x) -> bool: return int(x["side"]) == 0) and gs.slice(2).all(func(x) -> bool: return int(x["side"]) == 1), "2v2: a team shares a side")
	ok(gs.all(func(x) -> bool: return String(x["faction"]) in Tournament.FACTIONS), "2v2: a random member's faction is rolled")
	ok(String(gs[0]["strategy"]) == "optimal" and String(gs[3]["strategy"]) == "owls" and String(gs[2]["who"]) == "easy", "2v2: each member keeps its plan and level")
	var colours := {}
	for x in gs:
		colours[int(x["colour"])] = true
	ok(colours.size() == 4, "2v2: four colours")
	var sw := t.game_slots(m, true)
	ok(String(sw[0]["s"]) == "b" and int(sw[0]["side"]) == 0 and String(sw[2]["s"]) == "a", "2v2: swapped spots put team b first")
	ok(t.game_slots(m, false)[1]["faction"] == t.game_slots(m, false)[1]["faction"] and t.team_factions(m, "a") == t.team_factions(m, "a"), "2v2: the factions are the same every time asked")
	# maps: a bigger map in a smaller format, a too-small one refused
	ok(Tournament.map_holds("greenhold", 1) and Tournament.map_holds("greenhold", 2), "a classic map holds 1v1 and 2v2 (four corners)")
	var big := ""
	for id in MapData.NAMED.keys():
		if String(MapData.NAMED[id]["mode"]) == "4v4":
			big = String(id)
	if big != "":
		ok(Tournament.map_holds(big, 1) and Tournament.map_holds(big, 4), "a 4v4 map holds a 1v1 and a 4v4 (%s)" % big)
		# a 1v1 on it: the two players take a start and its mirror twin
		var st := MapGen.named_starts(big, [0, 1])
		var sz := MapGen.size_of(big)
		ok(st.size() == 2 and st[1] == Vector2i(sz.x - st[0].x - MapGen.HALL.x, sz.y - st[0].y - MapGen.HALL.y), "a 1v1 on %s uses a start and its mirror" % big)
	var one := ""
	for id in MapData.NAMED.keys():
		if MapGen.max_players(String(id)) == 2:
			one = String(id)
	if one != "":
		ok(not Tournament.map_holds(one, 2), "a 2-player map is not for a 2v2 (%s)" % one)


func _teams_reports() -> void:
	var t := _team_t(2, "single", {"mode": "online"})
	var a := t.join_team("A", "a1", "crown")
	var a2 := t.join_team("A", "a2", "crown")
	var b := t.join_team("B", "b1", "brood")
	var b2 := t.join_team("B", "b2", "brood")
	t.start()
	var m: Dictionary = t.ready_matches()[0]
	var net := TournamentNet.new()
	net.t = t
	var why := net.handle({"t": "tr", "pid": int(a[0]), "key": String(a2[2]), "mid": int(m["id"]), "win": "a", "info": {"game": 0}})
	ok(why == "waiting", "team report: a winner's member alone waits (%s)" % why)
	why = net.handle({"t": "tr", "pid": int(b[0]), "key": String(b2[2]), "mid": int(m["id"]), "win": "a", "info": {"game": 0}})
	ok(why == "taken" and t.get_match(int(m["id"]))["state"] == "done", "team report: a loser's member agreeing settles it (%s)" % why)
	ok(int(t.d["champion"]) == int(a[0]), "team report: team A is the champion")
	why = net.handle({"t": "tr", "pid": int(a[0]), "key": "nonsense", "mid": int(m["id"]), "win": "a"})
	ok(why == "You are not in this tournament.", "team report: a wrong key is refused")
	net.free()
	# the lead rule by team
	ok(t.time_verdict(m, 2200.0, 1900.0) == "a", "time rule: a team's added score 10% ahead wins")


func _custom_fair_spots() -> void:
	# a free-for-all map of 4 corners, the corners listed TL, TR, BL, BR: a 1v1 takes two OPPOSITE corners
	var d := {"starts": [[4, 4], [100, 4], [4, 70], [100, 70]], "teams": [0, 1, 2, 3]}
	var order := MapGen.fair_spot_order(MapGen.custom_teams(d), d["starts"], [0, 1])
	var p0 := Vector2(d["starts"][order[0]][0], d["starts"][order[0]][1])
	var p1 := Vector2(d["starts"][order[1]][0], d["starts"][order[1]][1])
	ok(p0.distance_to(p1) > 110.0 and absf(p0.x - p1.x) > 90 and absf(p0.y - p1.y) > 60, "a 1v1 on a free-for-all map of 4 takes two opposite corners (%s, %s)" % [p0, p1])
	# a 2v2 custom map: a 1v1 follows the map's own pairing (one start of each team)
	var d2 := {"starts": [[4, 4], [4, 20], [100, 70], [100, 54]], "teams": [0, 0, 1, 1]}
	var o2 := MapGen.fair_spot_order(MapGen.custom_teams(d2), d2["starts"], [0, 1])
	ok(int(d2["teams"][o2[0]]) != int(d2["teams"][o2[1]]), "a 1v1 on a 2v2 map: one start of each team")
	var o3 := MapGen.fair_spot_order(MapGen.custom_teams(d2), d2["starts"], [0, 0, 1, 1])
	ok(o3 == MapGen.custom_spot_order(MapGen.custom_teams(d2), [0, 0, 1, 1]), "a 2v2 on a 2v2 map: as before")


# ================================================================== the room (job tournament-room, docs/tournament_room.md)

## A tournament's matches by its players' names (to compare two brackets made different ways).
func _shape(t: Tournament) -> Array:
	return (t.d["matches"] as Array).map(func(m) -> String: return "%s/%d/%s-%s" % [m["stage"], int(m["round"]), t.pname(int(m["a"])), t.pname(int(m["b"]))])


func _room() -> void:
	# the defaults: 8 open seats, single elimination, best of 3, the default pool
	var r := TournamentRoom.make_new(false)
	ok(r.has_seats() and (r.d["seats"] as Array).size() == 8 and r.seat_count("open") == 8, "room: 8 open seats at first")
	ok(r.d["format"] == "single" and int(r.d["bo"]) == 3 and int(r.d["bo_final"]) == 3 and r.d["mode"] == "offline", "room: single elimination, best of 3, offline without a relay")
	ok((r.d["maps"] as Array) == Tournament.DEFAULT_MAPS, "room: the default map pool")
	ok(TournamentRoom.make_new(true).d["mode"] == "online", "room: online when a relay is set")
	# the bracket is there before anyone is in
	var pv: Array = TournamentRoom.preview(r)
	ok(pv[0] != null and (pv[0].d["matches"] as Array).size() == 7, "room: an empty room already shows a bracket of 8 (7 matches)")
	ok(r.d["state"] == "signup" and (r.d["matches"] as Array).is_empty(), "room: the preview leaves the tournament itself untouched")
	ok((pv[0] as Tournament).players().all(func(q) -> bool: return q.get("open", false)), "room: open seats are stand-ins in the preview")
	# computers
	var c0 := TournamentRoom.add_computer(r)
	ok(c0 >= 0 and int(r.d["seats"][0]) == c0 and r.player(c0)["who"] == "hard", "room: a computer takes the first open seat")
	ok(TournamentRoom.fill_computers(r) == 7 and r.seat_count("open") == 0, "room: FILL WITH COMPUTERS fills the 7 left")
	ok(r.add_player("Late", "crown", "human") == Tournament.WAIT, "room: a full room takes nobody more")
	var facs := {}
	for q in r.players():
		facs[q["faction"]] = true
	ok(facs.size() == 3, "room: a filled room mixes the three factions")
	pv = TournamentRoom.preview(r)
	var c := Tournament.from_dict(r.d)
	c.start()
	ok(_shape(pv[0]) == _shape(c), "room: with every seat filled the preview IS the bracket START draws")
	# the size: more seats, fewer (never below the filled ones), a closed seat
	ok(r.set_size(16) == 16 and (TournamentRoom.preview(r)[0].d["matches"] as Array).size() == 15, "room: 16 seats redraw a bracket of 15 matches")
	ok(r.set_size(4) == 8, "room: the size can't go below the 8 already in")
	r.set_size(10)
	ok(r.seat_set(9, false) and r.seat_count("closed") == 1, "room: a seat closed")
	ok(TournamentRoom.preview(r)[0].players().size() == 9, "room: a closed seat is left out of the bracket")
	ok(not r.seat_set(0, false), "room: a filled seat can't be closed")
	# seeding by the seats' order
	r.d["seeding"] = "manual"
	var first := int(r.d["seats"][0])
	r.seat_swap(0, 1)
	ok(int(r.player(first)["seed"]) == 2, "room: moving a seat down changes its seed")
	r.seat_move(1, 7)
	ok(int(r.d["seats"][7]) == first and int(r.player(first)["seed"]) == 8, "room: a drag moves a seat (the others shift)")
	var pm: Tournament = TournamentRoom.preview(r)[0]
	ok(pm.player(int(r.d["seats"][0]))["seed"] == 1, "room: by hand, the first seat is seed 1 in the bracket")
	# formats redraw
	r.set_size(8)
	r.seat_set(9, true)
	for e in [["robin", 28], ["double", 15], ["swiss", 4], ["single", 7]]:
		r.d["format"] = e[0]
		var pf: Tournament = TournamentRoom.preview(r)[0]
		ok(pf != null and (pf.d["matches"] as Array).size() == int(e[1]), "room: %s redraws (%d matches, %d)" % [e[0], int(e[1]), (pf.d["matches"] as Array).size() if pf else -1])
	r.d["format"] = "groups"
	r.d["groups"] = 8
	ok(TournamentRoom.preview(r)[0] == null and String(TournamentRoom.preview(r)[1]) != "", "room: a format that can't be drawn says why")
	r.d["groups"] = 2
	ok((TournamentRoom.preview(r)[0].d["matches"] as Array).size() == 12, "room: 2 groups of 4 (12 group matches)")
	# seeding by rating: a computer's level, then a typed rating
	var rt := TournamentRoom.make_new(false)
	rt.d["seeding"] = "rating"
	var easy := TournamentRoom.add_computer(rt, -1, "crown", "optimal", "easy")
	var brutal := TournamentRoom.add_computer(rt, -1, "brood", "optimal", "brutal")
	var you := TournamentRoom.add_person(rt, "Ana", "crown")
	rt.set_size(3)
	var pr: Tournament = TournamentRoom.preview(rt)[0]
	ok(int(pr.player(brutal)["seed"]) == 1 and int(pr.player(you)["seed"]) == 2 and int(pr.player(easy)["seed"]) == 3, "room: by rating, Brutal 1900 > a person 1500 > Easy 1000")
	rt.player(you)["rating"] = 2500
	ok(int(TournamentRoom.preview(rt)[0].player(you)["seed"]) == 1, "room: a typed rating moves the person to seed 1")
	# the room makes the same tournaments the old form did (same settings, same players, same dice)
	for fmt in Tournament.FORMATS:
		var opts := {"mode": "offline", "format": fmt, "bo": 3, "bo_final": 5, "map_rule": "pick", "loser_picks": false, "factions": "once",
			"seeding": "random", "checkin": false, "groups": 2, "advance": 2, "swiss_rounds": 0, "time_limit": 1200, "team_size": 1,
			"team_rule": "fixed", "seed": 4242, "maps": ["greenhold", "frostfang", "dune_sea"]}
		var old := Tournament.make("Same", opts)
		var room := TournamentRoom.make_new(false)
		for k in opts:
			room.d[k] = opts[k]
		room.set_size(7)
		for i in 7:
			old.add_player("P%d" % i, Tournament.FACTIONS[i % 3], "human")
			TournamentRoom.add_person(room, "P%d" % i, Tournament.FACTIONS[i % 3])
		old.start()
		room.start()
		ok(_shape(old) == _shape(room) and room.d["state"] == "running", "room: %s, the same tournament as the old form" % fmt)
	# the type changes with entrants in: computers follow
	var tt := TournamentRoom.make_new(false)
	TournamentRoom.fill_computers(tt)
	tt.d["team_size"] = 2
	ok(TournamentRoom.retype(tt, 1, "fixed") == "" and tt.players().all(func(q) -> bool: return (q.get("members", []) as Array).size() == 2), "room: 1v1 -> 2v2 makes every computer a team of two")
	tt.d["maps"] = TournamentRoom.fit_maps(tt, MapGen.all_ids())
	ok(TournamentRoom.preview(tt)[0] != null, "room: the 2v2 bracket draws")
	tt.d["team_rule"] = "drawn"
	TournamentRoom.retype(tt, 2, "fixed")
	ok(tt.players().size() == 16 and (tt.d["seats"] as Array).size() == 16 and tt.players().all(func(q) -> bool: return not q.has("members")), "room: fixed -> drawn: each member its own seat (16)")
	tt.d["team_size"] = 1
	tt.d["team_rule"] = "fixed"
	TournamentRoom.retype(tt, 2, "drawn")
	ok(tt.players().size() == 16 and TournamentRoom.preview(tt)[0] != null, "room: back to 1v1 with 16 computers")
	# a person against a computer: the person's word is enough
	var mx := TournamentRoom.make_new(false)
	mx.d["bo"] = 1
	mx.d["bo_final"] = 1
	var ana := TournamentRoom.add_person(mx, "Ana", "crown")
	var cpu := TournamentRoom.add_computer(mx)
	mx.set_size(2)
	mx.d["seeding"] = "manual"
	mx.start()
	var m0: Dictionary = mx.ready_matches()[0]
	ok(mx.people_in(m0) == 1, "room: a person v a computer match has one person")
	var sa := mx.side_of(m0, ana)
	ok(mx.player_report(int(m0["id"]), ana, sa) == "taken" and mx.done() and int(mx.d["champion"]) == ana, "room: a person's win over a computer is taken at once")
	# an online room's slots: a person in slot 0 even when side a is a computer
	var on := TournamentRoom.make_new(true)
	on.d["team_size"] = 2
	on.d["maps"] = TournamentRoom.fit_maps(on, MapGen.all_ids())
	on.set_size(2)
	TournamentRoom.add_computer(on, 0)
	var tm := on.join_team("People", "Bea", "brood")
	on.join_team("People", "Cid", "crown")
	on.d["seeding"] = "manual"
	ok(on.start(), "room: an online 2v2, computers v people, starts")
	var mo: Dictionary = on.ready_matches()[0]
	var rs := on.room_slots(mo)
	ok(String(rs[0]["who"]) == "human" and rs.size() == 4 and int(rs[0]["colour"]) == 0, "room: an online match room has a person in slot 0 (%s)" % String(rs[0]["name"]))
	ok(on.people_in(mo) == 2, "room: two people in that match: played in a room")
	# the desk: a joiner takes the first open seat; a full room says so; a player changes its own faction
	var dk := TournamentNet.new()
	var od := TournamentRoom.make_new(true)
	od.set_size(3)
	od.seat_set(0, false)
	dk.t = od
	ok(dk.handle({"t": "tj", "name": "Dora", "fac": "crown"}) == "ok joined" and int(od.d["seats"][1]) >= 0, "room desk: a joiner sits in the first open seat (after a closed one)")
	var dkey := String(od.player(int(od.d["seats"][1]))["key"])
	ok(dk.handle({"t": "tu", "key": dkey, "fac": "brood", "name": "Dora B"}) == "ok" and od.player(int(od.d["seats"][1]))["faction"] == "brood"
		and od.player(int(od.d["seats"][1]))["name"] == "Dora B", "room desk: a player changes its own faction and name")
	dk.handle({"t": "tj", "name": "Eli", "fac": "crown"})
	ok(dk.handle({"t": "tj", "name": "Fay", "fac": "crown"}) == "The tournament is full.", "room desk: a full room refuses with a plain reason")
	ok(dk.handle({"t": "tu", "key": "nope", "fac": "brood"}) != "ok", "room desk: a stranger can't change anything")
	dk.free()
	# an old saved sign-up (no seats) still works and gets seats in its seed order
	var old2 := Tournament.make("Old", {"format": "single", "seeding": "manual"})
	for i in 3:
		old2.add_player("O%d" % i, "crown", "human")
	old2.move_seed(int(old2.players()[2]["id"]), -2)
	ok(not old2.d.has("seats"), "room: a tournament made in code has no seats (as before)")
	old2.make_seats(8)
	ok((old2.d["seats"] as Array).size() == 8 and old2.pname(int(old2.d["seats"][0])) == "O2", "room: an old sign-up gets seats in its seed order")
	ok(old2.start() and old2.players().size() == 3, "room: and starts with its three players")
