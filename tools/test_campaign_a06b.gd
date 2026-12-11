extends SceneTree
## Act 1's "The Paris Pulpits" (a06b_pulpits, the a06 slot's other branch; docs/campaign_a06b_pulpits_build.md):
##   - the data checks out, every text has pt and es, it is a branch of a06_barricades (its flags read under a06's id),
##     it leads to Rome as a06 does, the seats, the map (paris_pulpits) and the stills, THE ROSTER LADDER's C3;
##   - THE VERSIONS (p01 `families` x a01 `lyon`): the version picked, the volunteers (Tomasz's guard), the Lyon Watch,
##     the Lyon men among the agitators, the powder, the opening's lines;
##   - PART 1: the one barricade, its rush, taken, Part 2 and the Bastille's magazine;
##   - PART 2: the three squares (crowds spared, agitators), the turning (one or two a time by the version, only after
##     its square's clock, never with the priest there), a square won by the priest's 30 s, the squares lost at 12;
##   - PART 3: the walkout (few turned), THE CHOICE (a06's own id and options) both ways, the flags (`varenne`, `paris`,
##     `crowds`) kept under a06's id, the ending; the defeats; versus; the difficulty.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a06b.gd
## Prints CHECK lines, then "campaign_a06b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a06b_pulpits"
const A06 := "a06_barricades"
const A01 := "a01_presses"
const P01 := "p01_leaf"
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
	print("campaign_a06b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## The progress as if p01 and a01 were won by the Crown (a01 with the presses SEIZED) with these flags.
func _progress(families: String, lyon := "calm", diff := "normal") -> void:
	var p := {"reached": [MID], "done": {}, "difficulty": diff}
	if families != "":
		p["done"][P01] = {"won_by": "crown", "side": "crown", "flags": {"families": families}}
	if lyon != "":
		p["done"][A01] = {"won_by": "crown", "side": "crown", "flags": {"lyon": lyon, "printer": "taken", "presses": "seized"}}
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
		u.cmd_stop()
		i += 1
	g._rebuild_hash()


func _said(r: MissionRun, id: String) -> bool:
	return r.said_ids.has(id)


func _to_part2(g: Game, r: MissionRun) -> void:
	_kill(r, "bar_2_men")
	_step(g, g.clock + 0.25)
	_step(g, g.clock + 6.5)


## Part 2 done by the script: each square's agitators down and Father Tomasz 30 s on it.
func _win_square(g: Game, r: MissionRun, sq: String) -> void:
	_kill(r, sq + "_agit")
	for u in r.tagged("mob") + r.tagged("bands"):
		if r.area_rect(sq).has_point(u.position):
			u.die()
	_put(g, r.tagged("tomasz"), r.area_rect(sq).get_center())
	_walk(g, g.clock + 31.0)


func _to_part3(g: Game, r: MissionRun) -> void:
	await _to_part2(g, r)
	for sq in ["royale", "parvis", "maubert"]:
		_win_square(g, r, sq)
	_step(g, g.clock + 6.5)


func _run() -> void:
	await process_frame
	# (-- only=<parts>: just those parts, comma separated, e.g. only=part3,versus; a busy machine runs out of memory on the whole)
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	if only.is_empty() or only.has("data"):
		_data()
	if only.is_empty() or only.has("versions"):
		await _versions()
	if only.is_empty() or only.has("part1"):
		await _part1()
	if only.is_empty() or only.has("part2"):
		await _part2()
	if only.is_empty() or only.has("part3"):
		await _part3()
	if only.is_empty() or only.has("defeats"):
		await _defeats()
	if only.is_empty() or only.has("versus"):
		await _versus()
	if only.is_empty() or only.has("difficulty"):
		await _difficulty()
	_finish()


# ================================================================== the data

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a06b_pulpits: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for t in Campaign.strings_of(m):
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(String(t).left(50))
	check("every text of the mission has pt and es", miss.is_empty(), " | ".join(miss))
	check("a branch of a06_barricades (THE STORY TREE)", String(m.get("branch_of", "")) == A06)
	check("won by the Crown it leads to Rome as a06 does; the Assembly's win nowhere", Campaign.next_of(MID, "crown") == "a07_council" and Campaign.next_of(MID, "assembly") == "")
	check("no solo side pick (versus only): the Crown", Campaign.solo_sides(m) == ["crown"])
	var c := Campaign.make_cfg(MID, "solo")
	check("solo: you are the army; the guns, the town, the Assembly scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "coop", "p1", true)
	check("co-op online: the friend is Ruggieri's guns", c["slots"].map(func(s): return s["who"]) == ["you", "remote", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true)
	check("versus online: the friend is the Free Assembly", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "remote"])
	var md := Campaign.map_data("paris_pulpits")
	check("its own map: the city generator's Paris with the Place Royale, 128 x 96", String(m["map"]) == "campaign:paris_pulpits"
		and (md.get("size", []) as Array).map(func(x): return int(x)) == [128, 96] and (m["areas"] as Dictionary).has("royale"))
	check("the map's picture is bundled", ResourceLoader.exists("res://assets/maps/campaign_paris_pulpits.png"))
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	var army: Dictionary = m["teams"][0]
	check("THE ROSTER LADDER C3 (the slot's rung): the Foundry's Mortar, new here", (army["roster"]["new"] as Array) == ["foundry", "mortar"]
		and (army["roster"]["allow"] as Array).has("mortar") and not (army["roster"]["allow"] as Array).has("church"))
	var a06 := Campaign.mission(A06)
	check("the slot's versions: the same four in both missions", (m["versions"] as Dictionary) == (a06["versions"] as Dictionary)
		and (m["versions"]["labels"] as Dictionary).size() == 4)
	check("a pilot plays it (WATCH)", CampaignPilot.has_pilot(MID, "crown"))


# ================================================================== the versions

func _versions() -> void:
	# [families, lyon, version, volunteers, Lyon Watch, Lyon men, powder]
	for v in [["save", "calm", "volunteers_calm", 6, 4, 0, 300], ["save", "sullen", "volunteers_sullen", 6, 0, 2, 200],
			["leave", "calm", "alone_calm", 0, 4, 0, 300], ["leave", "risen", "alone_sullen", 0, 0, 6, 200], ["", "", "alone_calm", 0, 0, 0, 300]]:
		_progress(v[0], v[1])
		var g: Game = await _start()
		var r: MissionRun = g.mission
		var P := "families %s, lyon %s: " % [v[0] if v[0] != "" else "-", v[1] if v[1] != "" else "-"]
		check(P + "the version " + v[2], String(r.flags.get("version", "")) == v[2], str(r.flags.get("version", "")))
		check(P + "the Hollins volunteers (%d)" % v[3], r.tagged("volunteers").size() == v[3])
		check(P + "the Lyon Watch (%d)" % v[4], r.tagged("lyon_watch").size() == v[4], str(r.tagged("lyon_watch").size()))
		check(P + "Lyon men with the Assembly (%d)" % v[5], r.tagged("lyon_men").size() == v[5], str(r.tagged("lyon_men").size()))
		var pw := int(g.players[r.team_index("army")]["res2"])
		check(P + "the army's powder (%d)" % v[6], absi(pw - int(v[6])) <= 5, str(pw))
		var ids: Array = []
		for pg in r.pages_now(r.data["opening"]["crown"]):
			for l in pg["lines"]:
				ids.append(String(l["id"]) if l is Dictionary else String(l))
		check(P + "the opening's lines", ids.has("f_open_saved") == (v[0] == "save") and ids.has("f_open_left") == (v[0] != "save")
			and ids.has("f_open_sullen") == (String(v[2]).ends_with("sullen")), str(ids))
		check(P + "the agitators on the squares", r.tagged("royale_agit").size() == 3 + (1 if String(v[2]).ends_with("sullen") else 0) + (2 if String(v[2]).ends_with("sullen") else 0)
			and r.tagged("parvis_agit").size() == 2 + (1 if String(v[2]).ends_with("sullen") else 0))
		if v[0] == "save":
			_walk(g, 22.0)
			check(P + "the Hollins boys offer to guard the priest", _said(r, "v_saved") and _said(r, "t_saved"))


# ================================================================== part 1

func _part1() -> void:
	_progress("save")
	var g: Game = await _start()
	var r: MissionRun = g.mission
	var at := r.team_index("assembly")
	check("part 1: the objectives", r.obj["barricade"] == "active" and r.obj["patience"] == "active" and r.obj["pulpits"] == "hidden" and r.obj["varenne"] == "hidden")
	var walls: Array = r.tagged("bar_2_wall")
	check("ONE barricade: ten palisades across the street, the Assembly's", walls.size() == 10 and walls.all(func(w): return w.team == at)
		and r.tagged("bar_1_wall").is_empty() and r.tagged("bar_3_wall").is_empty())
	check("its men: 4 militia and 2 pikes", r.tagged("bar_2_men").size() == 6)
	check("the squares' people, the hall, its ring and men spared until their part", r.tagged("crowds").size() == 24 and r.tagged("crowds").all(func(u): return u.spared)
		and r.tagged("ring").all(func(b): return b.spared) and r.tagged("hall_men").all(func(u): return u.spared) and r.tagged("varenne")[0].spared)
	walls[3].take_damage(1e9, null)
	_step(g, 30.0)
	check("A BREACH: the rush (3 pikes, a militiaman)", r.tagged("rush_bar_2").size() == 4)
	_step(g, 31.25)
	check("...canister", _said(r, "r_rush") and _said(r, "tip_canister"))
	_kill(r, "bar_2_men")
	_step(g, 32.0)
	check("THE BARRICADE TAKEN", _said(r, "f_bar") and not r.fired.has("part2"))
	_step(g, 38.5)
	check("PART 2 six seconds after: the squares shown, the patience stopped", r.fired.has("part2") and r.obj["pulpits"] == "active" and r.obj["turned"] == "active"
		and r.obj["barricade"] == "done")
	check("the Bastille's magazine is the army's", r.tagged("magazine").size() == 1 and r.tagged("magazine")[0].team == r.team_index("army"))


# ================================================================== part 2

func _part2() -> void:
	for lyon in ["calm", "sullen"]:
		_progress("leave", lyon)
		var g: Game = await _start()
		var r: MissionRun = g.mission
		await _to_part2(g, r)
		var t0 := float(r.fired["part2"])
		var n := 1 if lyon == "calm" else 2
		_walk(g, t0 + 59.0)
		check(lyon + ": nobody turned before the Place Royale's clock (1:00)", int(r.counters["turned"]) == 0)
		_walk(g, t0 + 61.0)
		check(lyon + ": THE TURNING at the Place Royale: %d" % n, int(r.counters["turned"]) == n and _said(r, "n_turn"), str(r.counters["turned"]))
		_walk(g, t0 + 65.0)
		check(lyon + ": ...they change side", r.tagged("mob").size() == n and r.tagged("mob").all(func(u): return u.team == r.team_index("assembly")))
		check(lyon + ": ...the parvis not yet stirred", r.tagged("parvis_crowd").size() == 8)
		# the priest on the square: no more turning there, but only the agitators gone wins it
		_put(g, r.tagged("tomasz"), r.area_rect("royale").get_center())
		_walk(g, t0 + 100.0)
		check(lyon + ": the priest there: no turning, and no win while agitators stand on it", int(r.counters["turned"]) == n and not r.fired.has("won_royale"))
		_kill(r, "royale_agit")
		_kill(r, "mob")
		_walk(g, t0 + 102.0)
		_put(g, r.tagged("tomasz"), r.area_rect("royale").get_center())
		_walk(g, t0 + 133.0)
		check(lyon + ": THE PLACE ROYALE WON: the priest 30 s, nobody of the Assembly on it", r.fired.has("won_royale") and int(r.counters["won"]) == 1 and _said(r, "t_won_royale"))
		check(lyon + ": a band came from the Grève", r.fired.has("band_royale") or r.fired.has("band_parvis"))
		if lyon == "sullen":
			# the squares lost: twelve turned
			r.counters["turned"] = 12
			_step(g, g.clock + 0.5)
			check("TWELVE TURNED: the squares lost, the Crown loses", g.over and r.winner_side == "assembly" and r.obj["pulpits"] == "failed" and _said(r, "n_lost"))


# ================================================================== part 3

func _part3() -> void:
	for v in ["spared", "executed"]:
		_progress("save", "calm")
		var g: Game = await _start()
		var r: MissionRun = g.mission
		await _to_part3(g, r)
		check(v + ": PART 3 once the three squares are won", r.fired.has("part3") and r.obj["varenne"] == "active" and r.tagged("ring").all(func(b): return not b.spared))
		check(v + ": `crowds` all (nobody turned)", String(r.flags.get("crowds", "")) == "all")
		_step(g, g.clock + 4.5)
		check(v + ": THE WALKOUT: three of the hall's men go home", r.fired.has("walkout") and r.tagged("walkout").is_empty() and r.tagged("hall_men").size() == 8 and _said(r, "n_walkout"))
		var va: Unit = r.tagged("varenne")[0]
		va.take_damage(1e6, null)
		_put(g, [r.tagged("army_men")[0]], va.position + Vector2(20, 0))
		_step(g, g.clock + 0.5)
		_step(g, g.clock + 0.25)
		check(v + ": TAKEN ALIVE", r.captured.has("varenne") and r.obj["varenne"] == "done")
		_step(g, g.clock + 8.5)
		check(v + ": THE CHOICE: a06's own (id varenne, default spared, the same options)", String(r.choice_open.get("id", "")) == "varenne"
			and String(r.choice_open.get("default", "")) == "spared"
			and (r.choice_open.get("options", []) as Array).map(func(o): return String(o["id"])) == ["spared", "executed"])
		r.choose("varenne", v)
		_step(g, g.clock + 0.5)
		_step(g, g.clock + 1.5)
		check(v + ": the flags", r.flags.get("varenne", "") == v and r.flags.get("paris", "") == "stood")
		_step(g, g.clock + 7.5)
		_step(g, g.clock + 5.5)
		check(v + ": THE CROWN WINS", g.over and r.winner_side == "crown")
		await create_timer(1.8).timeout
		var show: StillShow = null
		for nd in main.ui_layer.get_children():
			if nd is StillShow:
				show = nd
		if show:
			for i in 20:
				if is_instance_valid(show) and not show.is_queued_for_deletion():
					show.next()
			var want := ["f_end1", "f_end_all", "t_end_pulpits", "f_end_" + ("spared" if v == "spared" else "exec"), "f_end_saved", "k_end_books",
				"k_end_" + ("spared" if v == "spared" else "exec"), "k_end2"]
			check(v + ": the ending's lines by the flags", show.shown_ids == want, str(show.shown_ids))
		else:
			check(v + ": the Crown's ending plays", false)
		check(v + ": THE STORY TREE: its flags read under a06's id, a06 counts as done", Campaign.is_done(A06) and str(Campaign.flag(A06, "varenne")) == v
			and str(Campaign.flag(A06, "paris")) == "stood" and str(Campaign.flag(A06, "crowds")) == "all")
	# many turned: no walkout
	_progress("leave", "sullen")
	var g2: Game = await _start()
	var r2: MissionRun = g2.mission
	await _to_part2(g2, r2)
	r2.counters["turned"] = 7
	for sq in ["royale", "parvis", "maubert"]:
		_win_square(g2, r2, sq)
	_step(g2, g2.clock + 6.5)
	_step(g2, g2.clock + 4.5)
	check("seven turned: `crowds` some, the hall's men stay", String(r2.flags.get("crowds", "")) == "some" and not r2.fired.has("walkout") and r2.tagged("walkout").size() == 3
		and _said(r2, "t_no_walkout"))


# ================================================================== the defeats

func _defeats() -> void:
	_progress("leave")
	var g: Game = await _start()
	var r: MissionRun = g.mission
	check("the King's patience: 10:00", absf(float(r.clocks.get("patience", 0.0)) - 601.0) < 2.0, str(r.clocks))
	_step(g, 240.5)
	check("A SORTIE at 4:00 while the barricade stands", r.tagged("sortie").size() == 5 and _said(r, "r_sortie"))
	_step(g, 601.5)
	check("THE KING'S PATIENCE RUNS OUT: the Crown loses", g.over and r.winner_side == "assembly" and r.obj["barricade"] == "failed")
	for who in ["fairleigh", "tomasz"]:
		g = await _start()
		r = g.mission
		_step(g, 20.0)
		_kill(r, who)
		_step(g, 21.0)
		check("%s killed: the Crown loses" % who, g.over and r.winner_side == "assembly" and r.obj[who] == "failed")


# ================================================================== versus

func _versus() -> void:
	_progress("save")
	var g: Game = await _start("versus")
	var r: MissionRun = g.mission
	check("versus: the Assembly's objective", r.objectives_for("assembly").map(func(o): return o["id"]) == ["a_hold"])
	await _to_part2(g, r)
	r.counters["turned"] = 12
	_step(g, g.clock + 0.5)
	check("versus: twelve turned wins it for the Assembly", g.over and r.winner_side == "assembly" and r.obj["a_hold"] == "done")


# ================================================================== the difficulty

func _difficulty() -> void:
	for d in [["easy", 750.0, 25], ["hard", 450.0, 6]]:
		_progress("save", "calm", d[0])
		var g: Game = await _start()
		var r: MissionRun = g.mission
		check("%s: the King's patience %d s" % [d[0], int(d[1])], absf(float(r.clocks.get("patience", 0.0)) - 1.0 - float(d[1])) < 2.0, str(r.clocks))
		check("%s: the army never scaled" % d[0], r.tagged("army_men").size() == 16 and r.tagged("volunteers").size() == 6 and r.tagged("crowds").size() == 24)
		await _to_part3(g, r)
		_put(g, r.tagged("army_men").slice(0, 1), r.area_rect("hall_square").get_center() + Vector2(0, 3 * Defs.TILE))
		_step(g, g.clock + 0.5)
		var tb := float(r.fired.get("stormed", g.clock))
		_step(g, tb + float(d[2]) + 0.5)
		check("%s: Varenne runs %d s after the Crown is in his square" % [d[0], d[2]], r.fired.has("flight_" + d[0]))
	Campaign.set_difficulty("normal")
