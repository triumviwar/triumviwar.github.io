extends SceneTree
## Act 1's "The Barge Workshops" (a04b_barges, the story tree's other a04; docs/campaign_a04b_build.md):
##   - the data checks out, every text has pt and es, it stands for a04_visit ("branch_of"), its "next" by THE BROKEN
##     ONES (melted: the Porta Pia, kept: the Council) like a04's, the seats, the map (Bamberg) and the stills load, K3;
##   - THE VERSIONS (c01 `jakob` x c01 `gate`): who is at the barges (Jakob, Greta Lanz, Nuremberg's people) and where the
##     meshing is (version_data: the timber yard on the island or the salvage quay);
##   - PART 1 aboard: the six STAYs, THE CRAMPED DECKS (five aboard: nothing counts), the signs, Hollweg called away,
##     Jakob's bilge / Greta's / the log in the cabin, the dusk;
##   - PART 2 along the banks: the night Winder's route over the bridges, too close / too far, the reveal by version;
##   - PART 3: the convert, the waves to the south gate, the exit counted, the sortie, the riot over; THE CHOICE (a04's
##     id and options) both ways and its default; the flags under a04_visit's id; the win, the ending, the debrief;
##   - the defeats, VERSUS, the DIFFICULTY.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a04b.gd
## Prints CHECK lines, then "campaign_a04b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a04b_barges"
const A04 := "a04_visit"
const A02 := "a02_furth"
const C01 := "c01_thirteenth"
const C01_DEF := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "pattern"}
var main: Node
var fails := 0
var _kept := ""


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-74s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	if FileAccess.file_exists(Campaign.PROGRESS):
		_kept = FileAccess.get_file_as_string(Campaign.PROGRESS)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.PROGRESS))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.PROGRESS))
	if _kept != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_kept)
		f.close()
	print("campaign_a04b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## The progress as if c01 and a02 were won by the guild, a02's THE LINE fell back (c01's flags merged over its defaults;
## a02's `jakob` too), at a difficulty; a01: {} not played.
func _progress(c01 := {}, a02 := {}, a01 := {}, diff := "normal") -> void:
	var p := {"reached": [MID], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	var f: Dictionary = C01_DEF.duplicate()
	f.merge(c01, true)
	p["done"][C01] = {"won_by": "guild", "side": "guild", "flags": f}
	var f2 := {"stopwork": "fitted", "furth": "strong", "jakob": "alive", "line": "fell_back"}
	f2.merge(a02, true)
	p["done"][A02] = {"won_by": "guild", "side": "guild", "flags": f2}
	if not a01.is_empty():
		p["done"]["a01_presses"] = {"won_by": "crown", "side": "crown", "flags": a01}
	Campaign.save_progress(p)


func _start(mode := "solo") -> Game:
	if main.game:
		main._to_menu()
		await process_frame
	for n in main.ui_layer.get_children():
		if n.name == "MissionEnd" or n is StillShow:
			n.queue_free()
	main.start(Campaign.make_cfg(MID, mode, "p1", false))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	_step(g, 1.0)
	_step(g, 2.0)
	return g


func _step(g: Game, to: float) -> void:
	g.clock = to
	var r := g.mission
	r._tick_turning()
	r._tick_exits()
	r._tick_held()
	r._tick_routes()
	r._tick_disguise()
	if not r.choice_open.is_empty() and g.clock >= float(r.choice_open.get("until", INF)):
		r.choose(String(r.choice_open["id"]), String(r.choice_open.get("default", "")))
	r._run_triggers()
	r._check_objectives()


func _walk(g: Game, to: float) -> void:
	var t := g.clock
	while t < to and not g.over:
		t = minf(to, t + 0.25)
		_step(g, t)


func _kill(r: MissionRun, tag: String) -> void:
	for e in r.tagged(tag):
		if e is Building:
			e.take_damage(1e9, null)
		else:
			e.die()


func _put(g: Game, us: Array, at: Vector2) -> void:
	var i := 0
	for u in us:
		u.position = at + Vector2((i % 4) * 14 - 21, (i / 4) * 14 - 14)
		u.velocity = Vector2.ZERO
		i += 1
	g._rebuild_hash()


func _mid(r: MissionRun, area: String) -> Vector2:
	return r.area_rect(area).get_center()


## A pier's free corner (by the quay): where the Father stands aboard barge n (1..6).
func _deck(r: MissionRun, n: int) -> Vector2:
	var a := r.area_rect("ws_%d" % n)
	return Vector2(a.end.x - 1.5 * Defs.TILE, a.end.y - 0.5 * Defs.TILE)


func _said(r: MissionRun, id: String) -> bool:
	return r.said_ids.has(id)


func _inspect(g: Game, r: MissionRun) -> void:
	var fe: Unit = r.tagged("ferrer")[0]
	for i in 6:
		_put(g, [fe], _deck(r, i + 1))
		_walk(g, g.clock + 10.75)
		if i == 2:
			_walk(g, g.clock + 4.5)
			for who in ["jakob", "greta"]:
				if not r.tagged(who).is_empty():
					_put(g, r.tagged(who), fe.position + Vector2(20, 0))
					_walk(g, g.clock + 0.5)
	if String(r.obj.get("log", "")) == "active":
		_put(g, [fe], _mid(r, "cabin"))
		_walk(g, g.clock + 10.75)


## Part 2: the night, the Winder walked along its way with the party behind, the meshing, the reveal.
func _night(g: Game, r: MissionRun) -> void:
	_walk(g, g.clock + 6.5)
	_walk(g, g.clock + 20.5)
	_put(g, r.tagged("escort") + r.tagged("brothers"), r.tagged("ferrer")[0].position + Vector2(0, 3 * Defs.TILE))
	_walk(g, g.clock + 8.5)
	var w: Array = r.tagged("night_winder")
	for leg in [["w_a", "w_b"], ["w_c", "w_d"], ["w_e", "bank"]]:
		for wp in leg:
			_put(g, w, _mid(r, wp))
			_step(g, g.clock + 0.25)
			_step(g, g.clock + 0.25)
		_walk(g, g.clock + 10.5)
	_put(g, r.tagged("ferrer"), _mid(r, "bank_watch"))
	_walk(g, g.clock + 3.5)


func _run() -> void:
	await process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)      # (one part alone: only=play, play_greta, play_log, night_rules, versions, versus, ...)
	if only != "":
		await call("_" + only)
		_finish()
		return
	_data()
	await _versions()
	await _play()
	await _play_greta()
	await _play_log()
	await _night_rules()
	await _defeats()
	await _versus()
	await _difficulty()
	_finish()


# ================================================================== the data

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a04b: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for t in Campaign.strings_of(m) + ["The night Winder", "Gear ground", "Greta Lanz"]:
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(String(t).left(50))
	check("every text of the mission has pt and es", miss.is_empty(), " | ".join(miss))
	check("it stands for a04_visit (branch_of)", String(m.get("branch_of", "")) == A04)
	for mid in [MID, A04]:
		check("%s: melted leads to the Porta Pia, kept (and no flag) to the Council, the machine nowhere" % mid,
			Campaign.next_of(mid, "visit", {"broken": "melted"}) == "a07b_porta_pia" and Campaign.next_of(mid, "visit", {"broken": "kept"}) == "a07_council"
			and Campaign.next_of(mid, "visit") == "a07_council" and Campaign.next_of(mid, "machine") == "")
	for mid in [MID, A04]:
		var vs: Dictionary = Campaign.mission(mid)["versions"]
		check("%s: the four versions, jakob x gate, the canon the default" % mid, String(vs["default"]) == "jakob_pattern"
			and (vs["labels"] as Dictionary).keys().size() == 4 and (Campaign.mission(mid)["version_data"] as Dictionary).has("lost_people"))
	check("the choice is a04's: THE BROKEN ONES, melted / kept, default kept", _choice(m) == _choice(Campaign.mission(A04)) and _choice(m)[0] == "broken")
	check("no solo side pick (versus only): the visit", Campaign.solo_sides(m) == ["visit"])
	var c := Campaign.make_cfg(MID, "solo")
	check("solo: you are Ferrer's party; the guild, the works and the machine scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "coop", "p1", true)
	check("co-op online: the friend is the guild", c["slots"].map(func(s): return s["who"]) == ["you", "remote", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true)
	check("versus online: the friend is the machine", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "remote"])
	var md := Campaign.map_data("bamberg_barges")
	check("the map is Bamberg: autumn, 112 x 72, the river everywhere", String(m["map"]) == "campaign:bamberg_barges" and String(md.get("biome", "")) == "autumn"
		and (md.get("size", []) as Array).map(func(x): return int(x)) == [112, 72] and String(md["cells"]).count("w") > 500)
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	var guild: Dictionary = {}
	for tm in m["teams"]:
		if tm["id"] == "guild":
			guild = tm
	check("the roster ladder's K3 as a04: the Heavy Works and the Pendulum are NEW", guild["roster"]["new"] == ["heavy_works", "pendulum"])
	# the story tree: a04b won stands for a04 (done, its flags)
	Campaign.save_progress({"reached": [], "done": {MID: {"won_by": "visit", "flags": {"broken": "melted", "lost_to_machine": 2}}}})
	check("a04b won: a04_visit counts as done, its flags read under a04's id", Campaign.is_done(A04) and str(Campaign.flag(A04, "broken")) == "melted")


func _choice(m: Dictionary) -> Array:
	for t in m["triggers"]:
		for a in t["do"]:
			if a is Dictionary and a.has("choice") and String(a["choice"]["id"]) == "broken":
				var ch: Dictionary = a["choice"]
				return [ch["id"], ch["side"], ch["default"], ch["options"].map(func(o): return o["id"])]
	return []


# ================================================================== the versions

func _versions() -> void:
	for it in [["jakob_pattern", {}, true, false, false, 45], ["jakob_people", {"gate": "people"}, true, false, true, 82],
			["lost_pattern", {"jakob": "lost"}, false, false, false, 45], ["lost_people", {"jakob": "lost", "gate": "people"}, false, true, true, 82]]:
		_progress(it[1])
		var g := await _start()
		var r: MissionRun = g.mission
		var P := "version %s: " % it[0]
		check(P + "picked from c01", String(r.flags.get("version", "")) == it[0], str(r.flags.get("version", "")))
		check(P + "Jakob at the barges %s" % it[2], r.tagged("jakob").size() == (1 if it[2] else 0))
		check(P + "Greta Lanz %s" % it[3], r.tagged("greta").size() == (1 if it[3] else 0))
		check(P + "Nuremberg's people on the barges %s" % it[4], r.tagged("nurembergers").size() == (4 if it[4] else 0))
		check(P + "the meshing's quay (version_data)", int(r.area_rect("bank").position.x / Defs.TILE) == int(it[5]), str(r.area_rect("bank")))
		check(P + "Ferrer, two brothers, 7 musketeers, the watch", r.tagged("ferrer").size() == 1 and r.tagged("brothers").size() == 2
			and r.tagged("escort").size() == 7 and r.tagged("gap_men").size() == 4 and r.tagged("gate_men").size() == 3)
		check(P + "the six barges (spared), the Honest One, the Pendulum, the winding pair", r.tagged("shops").size() == 6
			and r.tagged("shops").all(func(b): return b.spared) and r.tagged("honest").size() == 1 and r.tagged("g_pendulum").size() == 1 and r.tagged("pair").size() == 3)
	# a02's Jakob lost reads as lost too
	_progress({}, {"jakob": "lost"})
	var g2 := await _start()
	check("a02's Jakob lost: the version without Jakob", String(g2.mission.flags.get("version", "")) == "lost_pattern")


# ================================================================== played through: Jakob and the drawings (a01 played)

func _play() -> void:
	_progress({}, {}, {"lyon": "calm", "printer": "taken"})
	var g := await _start()
	var r: MissionRun = g.mission
	var fe: Unit = r.tagged("ferrer")[0]
	var mt := r.team_index("machine")
	check("intro: Ferrer, Hollweg and the brother's tip", _said(r, "f_1") and _said(r, "h_1") and _said(r, "b_tip1"))
	# ---- THE CRAMPED DECKS: the Father and five musketeers aboard
	var esc: Array = r.tagged("escort")
	_put(g, [fe], _deck(r, 1))
	_put(g, esc.slice(0, 5), _mid(r, "ws_1") + Vector2(Defs.TILE, 0))
	_walk(g, g.clock + 11.0)
	check("p1: six aboard the first barge: nothing counts, the bargemaster's word", int(r.counters["inspected"]) == 0 and _said(r, "b_crowd"),
		"%d in ws_1" % r.count({"team": "party", "area": "ws_1"}))
	_put(g, esc, Vector2(87, 14) * Defs.TILE)
	_walk(g, g.clock + 0.75)
	check("p1: the musketeers off: barge 1 seen", int(r.counters["inspected"]) == 1 and _said(r, "f_ws1"))
	_put(g, [fe], _deck(r, 2))
	_walk(g, g.clock + 10.75)
	check("p1: the Escapement barge: a Winder winding another", int(r.counters["inspected"]) == 2 and _said(r, "f_wind"))
	_put(g, [fe], _deck(r, 3))
	_walk(g, g.clock + 10.75)
	check("p1: three seen: Hollweg called away (a barge slipped)", r.fired.has("called_away") and _said(r, "j_call"))
	_walk(g, g.clock + 4.5)
	check("p1: Jakob wants a word", r.obj["jakob_bin"] == "active" and _said(r, "j_word"))
	_put(g, r.tagged("jakob"), fe.position + Vector2(20, 0))
	_walk(g, g.clock + 0.5)
	check("p1: Jakob's bilge: the stop-works taken out", r.obj["jakob_bin"] == "done" and _said(r, "j_bin") and r.flags.get("stopworks", "") == "found")
	_put(g, [fe], _deck(r, 5))
	_walk(g, g.clock + 10.75)
	_walk(g, g.clock + 8.5)
	check("p1: the press barge's pamphlets, on the Lyon type (a01 played)", _said(r, "f_print") and _said(r, "f_type") and not _said(r, "f_type_no"))
	for n in [4, 6]:
		_put(g, [fe], _deck(r, n))
		_walk(g, g.clock + 10.75)
	check("p1: six of six, no log needed", int(r.counters["inspected"]) == 6 and r.obj["inspect"] == "done" and r.obj["log"] != "active")
	# ---- PART 2
	_walk(g, g.clock + 6.5)
	check("p2: dusk; the dusk clock stopped", r.fired.has("part2") and not r.clocks.has("dusk"))
	_walk(g, g.clock + 20.5)
	check("p2: night: 15 broken ones (10 in the timber yard, 5 off the press barge), the night Winder", r.tagged("broken").size() == 15
		and r.tagged("shift").size() == 5 and r.tagged("night_winder").size() == 1)
	check("p2: the gear ground in the timber yard on the island (the pattern's)", r.tagged("mesh").size() == 1 and r.area_rect("bank").has_point(r.tagged("mesh")[0].center()))
	_put(g, r.tagged("escort") + r.tagged("brothers"), fe.position + Vector2(0, 3 * Defs.TILE))
	_walk(g, g.clock + 8.5)
	var w: Array = r.tagged("night_winder")
	check("p2: the Winder sets out (leg 1, to the upper bridge)", r._routes.any(func(rt): return String(rt["name"]) == "leg1"))
	for leg in [["w_a", "w_b"], ["w_c", "w_d"], ["w_e", "bank"]]:
		for wp in leg:
			_put(g, w, _mid(r, wp))
			_step(g, g.clock + 0.25)
			_step(g, g.clock + 0.25)
		_walk(g, g.clock + 10.5)
	check("p2: over the bridge (the brother says), at the timber yard: followed", _said(r, "b_bridge") and r.fired.has("at_bank") and _said(r, "b_bank"),
		"%s %s %s %s spotted=%d" % [_said(r, "b_bridge"), r.obj["follow"], _said(r, "b_bank"), r.route_done.keys(), int(r.counters["spotted"])])
	_put(g, [fe], _mid(r, "bank_watch"))
	_walk(g, g.clock + 3.5)
	check("p2: THE REVEAL", r.fired.has("reveal") and _said(r, "n_mesh"))
	_walk(g, g.clock + 1.5)
	check("p2: the pattern", _said(r, "f_pattern") and not _said(r, "f_people"))
	# ---- PART 3
	var broken: Array = r.tagged("broken").duplicate()
	_walk(g, g.clock + 6.5)
	check("p3: the warning, the countdown, the gate", r.fired.has("riot_warn") and r.obj["gather"] == "active" and _said(r, "b_gather"))
	_put(g, r.tagged("escort") + r.tagged("gap_men"), _mid(r, "gap_post"))
	_walk(g, g.clock + 1.0)
	check("p3: the Father's men at the gate: the Pendulum and the line come down", r.fired.has("g_to_gap") and _said(r, "h_pend"))
	_walk(g, g.clock + 35.0)
	check("p3: the riot (15)", r.fired.has("riot") and int(r.counters["riot"]) == 15)
	_walk(g, g.clock + 4.5)
	check("p3: they turn RED and are the rioters", broken.all(func(u): return u.team == mt) and r.tagged("rioters").size() == 15)
	_walk(g, g.clock + 1.0)
	check("p3: the first wave marches for the gate", r.fired.has("riot_march") and _said(r, "b_wave"))
	var rio: Array = r.tagged("rioters")
	_put(g, rio.slice(0, 2), _mid(r, "meadow_ground"))
	_step(g, g.clock + 0.25)
	check("p3: two out of the gate: lost_to_machine 2", int(r.counters["lost_to_machine"]) == 2 and r.tagged("rioters").size() == 13)
	_walk(g, g.clock + 10.0)
	check("p3: the machine's sortie", r.tagged("sortie").size() == 8)
	_walk(g, g.clock + 31.0)
	check("p3: the press barge's shift last", r.fired.has("riot_march3") and _said(r, "b_wave3"))
	_kill(r, "rioters")
	_walk(g, g.clock + 3.5)
	check("p3: the riot over, most kept", r.obj["riot"] == "done" and _said(r, "f_some") and int(r.flags.get("lost_to_machine", -1)) == 2)
	_walk(g, g.clock + 6.5)
	check("THE CHOICE: THE BROKEN ONES", String(r.choice_open.get("id", "")) == "broken" and String(r.choice_open.get("default", "")) == "kept")
	r.choose("broken", "melted")
	_walk(g, g.clock + 1.5)
	check("melted: the flag and the lines; Jakob alive", r.flags.get("broken", "") == "melted" and _said(r, "f_melted") and r.flags.get("jakob", "") == "alive")
	_walk(g, g.clock + 12.0)
	check("THE VISIT ENDS: a win", g.over and r.winner_side == "visit")
	var ids: Array = []
	for pg in r.pages_now(r.data["ending"]["visit"]):
		ids.append_array(pg["lines"])
	check("the ending: melted, the lost, Jakob's word (not Greta's); the King", ids.has("f_end_melted") and ids.has("f_end_lost") and ids.has("f_end_jakob")
		and not ids.has("f_end_greta") and ids.has("k_end_melted"), str(ids))
	await create_timer(1.8).timeout
	var p := Campaign.progress()
	check("the progress: done by the visit; a04_visit's flag reads melted; the Porta Pia reached", (p["done"] as Dictionary).has(MID)
		and str(Campaign.flag(A04, "broken")) == "melted" and (p["reached"] as Array).has("a07b_porta_pia"))


# ================================================================== the people without Jakob: Greta Lanz, the salvage quay

func _play_greta() -> void:
	_progress({"jakob": "lost", "gate": "people"})
	var g := await _start()
	var r: MissionRun = g.mission
	var fe: Unit = r.tagged("ferrer")[0]
	_inspect(g, r)
	check("greta: a boatman calls Hollweg away; Greta found the stop-works", _said(r, "n_call") and _said(r, "g_word") and _said(r, "g_bin")
		and r.obj["greta_bin"] == "done" and r.flags.get("stopworks", "") == "found" and r.obj["log"] != "active")
	_walk(g, g.clock + 6.5)
	check("greta: Part 2", r.fired.has("part2"))
	_walk(g, g.clock + 20.5)
	check("greta: 17 broken (two salvaged), the gear ground on the salvage quay", r.tagged("broken").size() == 17 and r.tagged("salvaged").size() == 2
		and r.area_rect("bank").has_point(r.tagged("mesh")[0].center()) and r.area_rect("bank").position.y < 8 * Defs.TILE)
	_put(g, r.tagged("escort") + r.tagged("brothers"), fe.position + Vector2(0, 3 * Defs.TILE))
	_walk(g, g.clock + 8.5)
	var w: Array = r.tagged("night_winder")
	for leg in [["w_a", "w_b"], ["w_c", "w_d"], ["w_e", "bank"]]:
		for wp in leg:
			_put(g, w, _mid(r, wp))
			_step(g, g.clock + 0.25)
			_step(g, g.clock + 0.25)
		_walk(g, g.clock + 10.5)
	check("greta: at the salvage quay", _said(r, "b_bank_s") and not _said(r, "b_bank"))
	_put(g, [fe], r.tagged("mesh")[0].center() + Vector2(0, 40))
	_walk(g, g.clock + 3.0)
	check("greta: the reveal: salvaged red parts", r.fired.has("reveal") and _said(r, "f_people") and not _said(r, "f_pattern"))
	_walk(g, g.clock + 90.0)
	_kill(r, "rioters")
	_walk(g, g.clock + 10.0)
	check("greta: none lost", _said(r, "f_none") and int(r.flags.get("lost_to_machine", -1)) == 0)
	_walk(g, g.clock + 121.0)
	check("greta: the choice unanswered: KEPT; Jakob lost carried", r.flags.get("broken", "") == "kept" and r.flags.get("jakob", "") == "lost")
	_walk(g, g.clock + 12.0)
	check("greta: the visit wins", g.over and r.winner_side == "visit")
	var ids: Array = []
	for pg in r.pages_now(r.data["ending"]["visit"]):
		ids.append_array(pg["lines"])
	check("greta: the ending names her, not Jakob; kept", ids.has("f_end_greta") and not ids.has("f_end_jakob") and ids.has("f_end_kept"), str(ids))


# ================================================================== the drawings without Jakob: the log in the cabin

func _play_log() -> void:
	_progress({"jakob": "lost"})
	var g := await _start()
	var r: MissionRun = g.mission
	var fe: Unit = r.tagged("ferrer")[0]
	for i in 6:
		_put(g, [fe], _deck(r, i + 1))
		_walk(g, g.clock + 10.75)
	check("log: no Greta, no Jakob; the log in the cabin asked for", not r.fired.has("greta_comes") and not r.fired.has("jakob_comes") and r.obj["log"] == "active")
	_walk(g, g.clock + 8.0)
	check("log: no Part 2 before it", not r.fired.has("part2"))
	_put(g, [fe], _mid(r, "cabin"))
	_walk(g, g.clock + 10.75)
	check("log: read; stopworks logged", r.obj["log"] == "done" and r.flags.get("stopworks", "") == "logged")
	_walk(g, g.clock + 6.5)
	check("log: Part 2", r.fired.has("part2"))


# ================================================================== the night Winder's rules

func _night_rules() -> void:
	_progress()
	var g := await _start()
	var r: MissionRun = g.mission
	_inspect(g, r)
	_walk(g, g.clock + 6.5)
	_walk(g, g.clock + 20.5)
	_walk(g, g.clock + 8.5)
	var w: Unit = r.tagged("night_winder")[0]
	var esc: Array = r.tagged("escort")
	_put(g, r.tagged("ferrer") + r.tagged("brothers") + esc, Vector2(10, 50) * Defs.TILE)
	_put(g, r.tagged("gap_men") + r.tagged("gate_men"), Vector2(12, 60) * Defs.TILE)
	_put(g, [w], _mid(r, "w_a"))
	_walk(g, g.clock + 11.5)
	check("night: lost from sight 10 s: the brother says where it went", _said(r, "b_lost"))
	_put(g, [esc[0]], w.position + Vector2(Defs.TILE * 2, 0))
	_walk(g, g.clock + 1.25)
	check("night: too close: it stops", r.fired.has("spotted") and int(r.counters["turning"]) == 1 and _said(r, "n_spotted"))
	_put(g, [esc[0]], Vector2(10, 50) * Defs.TILE)
	_walk(g, g.clock + 13.0)
	check("night: backed off: it goes on", r.fired.has("resume_1") and int(r.counters["turning"]) == 0)
	_walk(g, g.clock + 420.0)
	check("night: dawn with nothing seen: lost", g.over and r.winner_side == "machine" and r.obj["follow"] == "failed")


# ================================================================== defeats

func _defeats() -> void:
	for who in ["ferrer", "hollweg"]:
		_progress()
		var g := await _start()
		var r: MissionRun = g.mission
		_step(g, 20.0)
		_kill(r, who)
		_step(g, 21.0)
		check("%s killed: the visit is lost" % who, g.over and r.winner_side == "machine" and r.obj[who] == "failed")
	_progress()
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 300.0)
	check("passive: nothing at 5:00", not g.over)
	_step(g, 542.0)
	_step(g, 542.5)
	check("passive: the guild ties up at dusk (9:00): lost", g.over and r.winner_side == "machine" and r.obj["inspect"] == "failed" and _said(r, "n_dusk"))


# ================================================================== versus

func _versus() -> void:
	_progress()
	if main.game:
		main._to_menu()
		await process_frame
	for n in main.ui_layer.get_children():
		if n.name == "MissionEnd" or n is StillShow:
			n.queue_free()
	var cfg := Campaign.make_cfg(MID, "versus", "p1", false)
	cfg["slots"][3]["who"] = "remote"
	main.start(cfg)
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	_step(g, 1.0)
	_step(g, 2.0)
	var mt := r.team_index("machine")
	check("versus: the machine's objective, army and works", r.objectives_for("machine").map(func(o): return o["id"]) == ["m_take"]
		and r.tagged("m_start").size() == 11 and r.tagged("m_works").size() == 1 and r.tagged("m_guard").is_empty())
	check("versus: its seed in the valley is not spared", not r.tagged("seed_meadow")[0].spared)
	_inspect(g, r)
	await _night(g, r)
	_walk(g, g.clock + 42.5)
	_walk(g, g.clock + 5.5)
	check("versus: no scripted sortie", not r.fired.has("m_sortie"))
	var rio: Array = r.tagged("rioters")
	check("versus: the rioters are the machine player's", rio.size() == 15 and rio.all(func(u): return u.team == mt))
	_put(g, rio.slice(0, 6), _mid(r, "meadow_ground"))
	_step(g, g.clock + 0.25)
	_step(g, g.clock + 0.25)
	check("versus: six through the gate: the machine wins", g.over and r.winner_side == "machine" and r.obj["m_take"] == "done")


# ================================================================== the difficulty

func _difficulty() -> void:
	for d in [["easy", 10, 3, 675.0], ["hard", 19, 5, 459.0]]:
		_progress({}, {}, {}, d[0])
		var g: Game = await _start()
		var r: MissionRun = g.mission
		check("%s: the machine's garrison scaled (%d)" % [d[0], d[2]], r.tagged("m_guard").size() == int(d[2]), str(r.tagged("m_guard").size()))
		check("%s: the party never scaled" % d[0], r.tagged("escort").size() == 7 and r.tagged("gap_men").size() == 4)
		check("%s: the dusk clock %d s" % [d[0], int(d[3])], absf(float(r.clocks.get("dusk", 0.0)) - 1.0 - float(d[3])) < 2.0, str(r.clocks))
		_inspect(g, r)
		_walk(g, g.clock + 6.5)
		_walk(g, g.clock + 20.5)
		check("%s: the riot is %d strong" % [d[0], d[1]], r.tagged("broken").size() == int(d[1]), str(r.tagged("broken").size()))
