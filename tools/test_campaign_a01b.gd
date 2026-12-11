extends SceneTree
## Act 1's "The Marseille Docks" (a01b_marseille, the Crown line's other branch of slot a01: docs/campaign_act1_tree.md,
## docs/campaign_a01b_marseille_build.md):
##   - the data checks out, every text has pt and es, THE STORY TREE (branch_of a01_presses, only_if p01 families left,
##     next by THE PRESSES), the seats for solo, co-op and versus, the map (the city generator's Marseille) and the stills;
##   - THE VERSIONS by c01 `saved` (few / some / many; missing = some): the refugees, the Nuremberg men, the carter;
##   - WHERE THE DEPOTS STAND (random by the seed; each layout): three DISGUISED depots among the warehouses;
##   - PART 1: the landings (the piers in turn), a porter at a depot = a gun landed, a porter at a plain warehouse = none,
##     the leads (Father Tomasz 15 s at each place: a depot given away), a depot burned (-3 guns), the Watch's hint;
##   - the SOME version: the stirring (two refugees turn porters) and Father Tomasz calming them;
##   - PART 2: the paymaster runs for the berth: taken alive, or he sails (`paymaster` fled);
##   - PART 3: Lyon told, THE PRESSES (the same choice as a01_presses), the win, the flags read under a01_presses' id, the
##     next mission by the choice;
##   - THE DEFEATS (the guns' top, Tomasz killed), VERSUS (the Assembly wins at the top), THE DIFFICULTY.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a01b.gd
## Prints CHECK lines, then "campaign_a01b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a01b_marseille"
const SIB := "a01_presses"
const P01 := "p01_leaf"
const C01 := "c01_thirteenth"
const LAYOUTS := {"north": [1, 3, 5, 10], "south": [2, 6, 7, 12], "east": [3, 8, 9, 11]}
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
	print("campaign_a01b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## The progress: p01 won with the families left, c01's `saved` ("" : c01 not in the progress), a difficulty.
func _progress(saved := "", diff := "normal") -> void:
	var p := {"reached": [MID], "done": {P01: {"won_by": "crown", "side": "crown", "flags": {"families": "leave"}}}, "difficulty": diff}
	if saved != "":
		p["done"][C01] = {"won_by": "", "side": "guild", "flags": {"saved": saved}}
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
	return main.game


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


func _burn(r: MissionRun, tag: String) -> void:
	r.act({"unmask": {"tag": tag}})
	_kill(r, tag)


func _put(g: Game, us: Array, at: Vector2) -> void:
	var i := 0
	for u in us:
		u.position = at + Vector2((i % 4) * 14 - 21, (i / 4) * 14 - 14)
		u.velocity = Vector2.ZERO
		u.cmd_stop()
		i += 1
	g._rebuild_hash()


func _start_layout(lid: String, mode := "solo") -> Game:
	var g: Game = await _start(mode)
	var r: MissionRun = g.mission
	if lid != "":
		r.choose("layout", lid)
	_step(g, 1.0)
	_step(g, 2.0)
	return g


func _cand(n: int) -> Vector2:
	var a: Array = Campaign.mission(MID)["areas"]["cand_%d" % n]
	return Vector2(float(a[0]) + float(a[2]) * 0.5, float(a[1]) + float(a[3]) * 0.5) * Defs.TILE


func _run() -> void:
	await process_frame
	_data()
	await _versions()
	await _layouts()
	await _part1()
	await _stir()
	await _parts23()
	await _fled()
	await _defeats()
	await _versus()
	await _difficulty()
	_finish()


# ================================================================== the data and the story tree

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a01b_marseille: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for t in Campaign.strings_of(m):
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(String(t).left(50))
	check("every text of the mission has pt and es", miss.is_empty(), " | ".join(miss))
	check("THE STORY TREE: a branch of a01_presses", String(m.get("branch_of", "")) == SIB)
	var nx := {"crown": [{"if": {"flag": {"presses": "seized"}}, "id": "a06b_pulpits"}, {"id": "a06_barricades"}], "assembly": ""}
	check("next by THE PRESSES (both branches the same list)", JSON.stringify(m["next"]) == JSON.stringify(nx)
		and JSON.stringify(Campaign.mission(SIB)["next"]) == JSON.stringify(nx))
	check("...seized -> a06b_pulpits, burned -> a06_barricades, the Assembly's win nowhere",
		Campaign.next_of(MID, "crown", {"presses": "seized"}) == "a06b_pulpits" and Campaign.next_of(MID, "crown", {"presses": "burned"}) == "a06_barricades"
		and Campaign.next_of(MID, "assembly", {"presses": "seized"}) == "" and Campaign.next_of(SIB, "crown", {"presses": "seized"}) == "a06b_pulpits")
	Campaign.save_progress({"reached": [MID], "done": {P01: {"won_by": "crown", "flags": {"families": "save"}}}})
	check("only_if: shut when the families were saved", not Campaign.unlocked(MID))
	var p := {"reached": [MID], "done": {P01: {"won_by": "crown", "flags": {"families": "leave"}}}}
	Campaign.save_progress(p)
	check("only_if: open when they were left (and reached)", Campaign.unlocked(MID, p))
	check("no solo side pick (versus only): the Crown", Campaign.solo_sides(m) == ["crown"])
	var c := Campaign.make_cfg(MID, "solo")
	check("solo: you are the garrison; the Watch, the town, the Assembly scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "coop", "p1", true)
	check("co-op online: the friend is the Harbour Watch", c["slots"].map(func(s): return s["who"]) == ["you", "remote", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true)
	check("versus online: the friend is the Free Assembly", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "remote"])
	var md := Campaign.map_data("marseille_docks")
	check("the map is the city generator's Marseille, 128 x 96", String(m["map"]) == "campaign:marseille_docks" and (md.get("size", []) as Array).map(func(x): return int(x)) == [128, 96]
		and (md.get("props", []) as Array).size() > 1000)
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	check("the opening and the ending per side", (m["opening"] as Dictionary).has("crown") and (m["opening"] as Dictionary).has("assembly")
		and (m["ending"] as Dictionary).has("crown") and (m["ending"] as Dictionary).has("assembly"))
	var ros: Dictionary = m["teams"][0]["roster"]
	check("THE ROSTER LADDER: the slot's rung C2 on the garrison (as a01's), the story's deny on top", JSON.stringify(ros.get("new", [])) == JSON.stringify(Campaign.mission(SIB)["teams"][0]["roster"].get("new", []))
		and (ros.get("new", []) as Array).has("cuirassier") and (ros.get("deny", []) as Array).has("barracks"))


# ================================================================== the versions (c01 `saved`)

func _versions() -> void:
	for sv in [["", "some", 12, 0], ["few", "few", 0, 0], ["some", "some", 12, 0], ["many", "many", 8, 4]]:
		_progress(sv[0])
		var g: Game = await _start_layout("north")
		var r: MissionRun = g.mission
		var P := "c01 saved %s: " % (sv[0] if sv[0] != "" else "(none)")
		check(P + "the version " + sv[1], String(r.flags.get("version", "")) == sv[1], str(r.flags.get("version", "")))
		check(P + "%d refugees in the faubourg, spared" % sv[2], r.tagged("refugees").size() == sv[2] and r.tagged("refugees").all(func(u): return u.spared))
		check(P + "%d Nuremberg men with the Watch" % sv[3], r.tagged("nurembergers").size() == sv[3]
			and r.tagged("nurembergers").all(func(u): return u.team == r.team_index("watch")))
		_walk(g, 31.0)
		check(P + "its lines", r.said_ids.has("n_camp") == (sv[1] == "some") and r.said_ids.has("b_many") == (sv[1] == "many") and r.said_ids.has("t_few") == (sv[1] == "few"))
		check(P + "the calm objective only when the refugees are stirred", (r.obj.get("calm", "") == "active") == (sv[1] == "some"))
		if sv[1] == "many":
			_step(g, 121.0)
			check(P + "THE CARTER at 2:00: a depot given away", r.said_ids.has("b_carter") and r.unmasked.has("depots"))
		else:
			_step(g, 121.0)
			check(P + "no carter", not r.said_ids.has("b_carter") and not r.unmasked.has("depots"))


# ================================================================== where the depots stand

func _layouts() -> void:
	_progress("few")
	var g: Game = await _start_layout("")
	var r: MissionRun = g.mission
	check("random layout: one of the three", LAYOUTS.has(String(r.flags.get("layout", ""))), str(r.flags.get("layout", "")))
	for lid in LAYOUTS:
		g = await _start_layout(lid)
		r = g.mission
		var at := r.team_index("assembly")
		var tt := r.team_index("town")
		var deps: Array = r.tagged("depots")
		var cells: Array = deps.map(func(b): return b.cell)
		var want: Array = (LAYOUTS[lid] as Array).map(func(n): return Vector2i(Campaign.mission(MID)["areas"]["cand_%d" % n][0] + 1, Campaign.mission(MID)["areas"]["cand_%d" % n][1] + 1))
		check("layout %s: four depots on its candidates" % lid, deps.size() == 4 and want.all(func(c): return cells.has(c)), str(cells))
		check("layout %s: the Assembly's, disguised as the town's, untouchable" % lid, deps.all(func(b): return b.team == at and b.spared and b.has_meta("disguise_team") and b.cloth_colour() == g.team_colour(tt)))
		check("layout %s: the other eight warehouses are the town's; twelve houses" % lid, r.tagged("stores").filter(func(b): return b.team == tt).size() == 8 and r.tagged("houses").size() == 12)
		check("layout %s: its own exits only (lay_%s fired)" % [lid, lid], r.fired.has("lay_" + lid) and LAYOUTS.keys().filter(func(k): return k != lid).all(func(k): return not r.fired.has("lay_" + k)))
	g = await _start_layout("north")
	r = g.mission
	var d1: Building = r.tagged("depot_1")[0]
	var man: Unit = r.tagged("garrison_men")[0]
	_put(g, [man], d1.center() + Vector2(0, (d1.size.y * 0.5 + 5.5) * Defs.TILE))
	_step(g, 3.0)
	check("a Crown man 5 tiles off: the depot stays hidden", d1.spared and not r.unmasked.has("depot_1"))
	_put(g, [man], d1.center() + Vector2(0, (d1.size.y * 0.5 + 1.2) * Defs.TILE))
	_walk(g, 7.25)
	check("...not after 3 s (a warehouse is searched for 5)", d1.spared and not r.unmasked.has("depot_1"))
	_walk(g, 9.25)
	check("...5 s at its door: UNMASKED, its men come out (3 muskets, a pike)", not d1.spared and r.unmasked.has("depot_1") and r.tagged("depot_men").size() == 4 and r.said_ids.has("d_found"))


# ================================================================== part 1

func _part1() -> void:
	_progress("few")
	var g: Game = await _start_layout("north")
	var r: MissionRun = g.mission
	var gt := r.team_index("garrison")
	check("part 1: the objectives", r.obj["depots"] == "active" and r.obj["guns"] == "active" and r.obj["leads"] == "active" and r.obj["tomasz"] == "active"
		and r.obj["paymaster"] == "hidden")
	_step(g, 36.0)
	check("THE FIRST LANDING at 0:35: two porters at the first pier, a smuggler", r.tagged("porter_1").size() == 2 and r.tagged("smugglers").size() >= 1
		and r.fired.has("land_1_normal") and not r.fired.has("land_1_easy"))
	_step(g, 91.0)
	check("the next pier's landing at 1:30", r.tagged("porter_2").size() == 2)
	# a porter at a plain warehouse: nothing; at a depot: a gun landed
	var ps: Array = r.tagged("porter_1")
	_put(g, [ps[0]], _cand(2))
	_step(g, 91.5)
	check("a porter at a plain warehouse: no gun landed", int(r.counters["guns"]) == 0 and not ps[0].dead)
	_put(g, [ps[0]], _cand(1))
	_step(g, 92.0)
	check("A PORTER AT A DEPOT: off the map, a gun landed", int(r.counters["guns"]) == 1, str(r.counters["guns"]))
	r.act({"counter": {"name": "guns", "set": 6}})
	_step(g, 120.0)
	check("the city pays its garrison at 1:00", int(g.players[gt]["gold"]) == 340, str(g.players[gt]["gold"]))
	# THE LEADS: Father Tomasz 15 s at the harbour office
	_put(g, r.tagged("tomasz"), r.area_rect("capitainerie").get_center())
	_walk(g, 136.0)
	check("FOLLOW THE MONEY: 15 s at the harbour office, a depot given away", int(r.counters["leads"]) == 1 and r.unmasked.has("depot_1") and r.said_ids.has("h_lead"))
	_put(g, r.tagged("tomasz"), r.area_rect("la_loge").get_center())
	_walk(g, 145.0)
	check("...not before 15 s at the Loge", int(r.counters["leads"]) == 1)
	_walk(g, 152.0)
	check("...then the Loge's: the second", int(r.counters["leads"]) == 2 and r.unmasked.has("depot_2"))
	_burn(r, "depot_1")
	_step(g, 152.5)
	_step(g, 152.75)
	check("A DEPOT BURNED: 1 of 3, the guns -3, 60 gold", int(r.counters["closed"]) == 1 and int(r.counters["guns"]) == 3 and r.said_ids.has("d_closed"), str(r.counters))
	_step(g, 359.0)
	check("no Watch's hint before 6:00", not r.unmasked.has("depot_3"))
	_step(g, 361.0)
	check("THE WATCH'S HINT at 6:00: the next depot given away", r.unmasked.has("depot_3") and not r.unmasked.has("depot_4") and r.said_ids.has("w_hint"))
	r.act({"counter": {"name": "guns", "set": 11}})
	_step(g, 362.0)
	r.act({"counter": {"name": "guns", "set": 3}})
	check("the guns at 7 and 11: the lines", r.said_ids.has("n_guns7") and r.said_ids.has("n_guns11"))
	_step(g, 511.0)
	check("...and the next at 8:30", r.unmasked.has("depot_4"))
	r.act({"counter": {"name": "guns", "set": 2}})
	_burn(r, "depot_2")
	_burn(r, "depot_3")
	_burn(r, "depot_4")
	_step(g, 512.0)
	_step(g, 512.25)
	check("four depots burned, the guns never under 0", int(r.counters["closed"]) == 4 and int(r.counters["guns"]) == 0)
	_step(g, 518.5)
	check("PART 2 six seconds after: the paymaster, his guard, the mole's men", r.fired.has("part2") and r.obj["depots"] == "done" and r.obj["paymaster"] == "active"
		and r.tagged("paymaster").size() == 1 and r.tagged("mole_men").size() >= 3)
	_step(g, 600.0)
	check("no more landings in Part 2", not r.fired.has("land_1_normal") or float(r.fired["land_1_normal"]) < 518.0)


# ================================================================== SOME: the stirring

func _stir() -> void:
	_progress("some")
	var g: Game = await _start_layout("east")
	var r: MissionRun = g.mission
	_step(g, 149.0)
	check("SOME: nobody stirred before 2:30", not r.fired.has("stir"))
	_step(g, 151.0)
	check("SOME: two refugees turning at 2:30", r.fired.has("stir") and int(r.counters["stirred"]) == 2 and r.said_ids.has("n_stir"))
	_step(g, 155.0)
	_step(g, 155.5)
	check("...the Assembly's porters now, no longer spared", r.tagged("stirred").size() == 2 and r.tagged("stirred").all(func(u): return u.team == r.team_index("assembly") and not u.spared))
	var st: Unit = r.tagged("stirred")[0]
	_put(g, [st], _cand(LAYOUTS["east"][0]))
	_step(g, 156.0)
	check("a stirred refugee at a depot: a gun landed", int(r.counters["guns"]) == 1, str(r.counters["guns"]))
	_put(g, r.tagged("tomasz"), r.area_rect("faubourg").get_center())
	_walk(g, 177.0)
	check("FATHER TOMASZ CALMS THEM: 20 s among them", r.obj["calm"] == "done" and r.said_ids.has("b_calm"))
	_step(g, 240.0)
	check("...and nobody is stirred after", int(r.counters["stirred"]) == 2)


# ================================================================== parts 2 and 3, and the win

func _to_part2(g: Game, r: MissionRun) -> void:
	_step(g, 30.0)
	for i in [1, 2, 3, 4]:
		_burn(r, "depot_%d" % i)
	_step(g, 31.0)
	_step(g, 31.25)
	_step(g, 37.5)


func _parts23() -> void:
	_progress("many")
	var g: Game = await _start_layout("south")
	var r: MissionRun = g.mission
	await _to_part2(g, r)
	check("run: part 2", r.fired.has("part2"))
	_step(g, 40.0)
	var pm: Unit = r.tagged("paymaster")[0]
	check("THE FLIGHT: the paymaster runs for the berth", r.fired.has("flight") and pm.order_point.distance_to(r.area_rect("berth").get_center()) < 3.0 * Defs.TILE,
		str(pm.order_point))
	check("he can't be killed: down to a quarter", pm.hp_floor > 0.0)
	pm.take_damage(1e6, null)
	var men: Array = r.tagged("garrison_men").slice(0, 2)
	_put(g, [men[0]], pm.position + Vector2(20, 0))
	_step(g, 40.5)
	_step(g, 40.75)
	check("TAKEN ALIVE: the flag `paymaster` taken", r.obj["paymaster"] == "done" and r.flags.get("paymaster", "") == "taken" and r.said_ids.has("pm_taken"))
	r.act({"counter": {"name": "guns", "set": 3}})
	_step(g, 45.0)
	_step(g, 45.25)
	check("PART 3: Lyon, told by the ledger", r.fired.has("part3") and r.said_ids.has("t_ledger") and not r.said_ids.has("t_porter"))
	_step(g, 53.5)
	check("...the house was burning: `port` calm, `lyon` calm", r.fired.has("won") and r.flags.get("port", "") == "calm" and int(r.flags.get("port_n", -1)) == 3
		and r.flags.get("lyon", "") == "calm" and r.said_ids.has("t_lyon"))
	_step(g, 60.0)
	check("THE PRESSES: the same choice as a01 (default BURNED)", String(r.choice_open.get("id", "")) == "presses" and String(r.choice_open.get("default", "")) == "burned")
	check("...not over while it waits", not g.over)
	r.choose("presses", "seized")
	check("SEIZED: the flag, Tomasz's line", r.flags.get("presses", "") == "seized" and r.said_ids.has("t_seized"))
	_walk(g, 69.5)
	check("THE GUNS DID NOT REACH THE ASSEMBLY: the Crown wins", g.over and r.winner_side == "crown")
	await create_timer(1.8).timeout
	var show: StillShow = null
	for n in main.ui_layer.get_children():
		if n is StillShow:
			show = n
	check("the Crown's ending plays", show != null)
	if show:
		for i in 20:
			if is_instance_valid(show) and not show.is_queued_for_deletion():
				show.next()
		check("the ending's lines by the flags", show.shown_ids == ["t_end_taken", "t_end_calm", "t_end_seized", "c_end", "k_end1", "k_end2"], str(show.shown_ids))
	var p := Campaign.progress()
	check("it counts: done, the flags kept", (p["done"] as Dictionary).has(MID) and Campaign.flag(MID, "presses") == "seized" and Campaign.flag(MID, "paymaster") == "taken")
	check("THE STORY TREE: read under a01_presses' id (the branch stands for it)", Campaign.is_done(SIB) and str(Campaign.flag(SIB, "presses")) == "seized"
		and str(Campaign.flag(SIB, "lyon")) == "calm" and Campaign.cond_before({"past": {"a01_presses.presses": "seized"}}, "", "normal"))
	check("...and the next mission is the Paris pulpits", (p["reached"] as Array).has("a06b_pulpits") and not (p["reached"] as Array).has("a06_barricades"))


func _fled() -> void:
	_progress("few")
	var g: Game = await _start_layout("north")
	var r: MissionRun = g.mission
	await _to_part2(g, r)
	_step(g, 40.0)
	var pm: Unit = r.tagged("paymaster")[0]
	_put(g, [pm], r.area_rect("berth").get_center())
	_step(g, 41.0)
	check("the paymaster on the mole: the warning", r.said_ids.has("n_berth"))
	_walk(g, 71.5)
	check("NOT 30 s AT THE BERTH: he sails, `paymaster` fled, the capture failed", r.flags.get("paymaster", "") == "fled" and r.obj["paymaster"] == "failed"
		and r.tagged("paymaster").is_empty() and not g.over)
	r.act({"counter": {"name": "guns", "set": 9}})
	_walk(g, 84.0)
	check("PART 3 goes on: told by a porter, `port` sullen", r.said_ids.has("t_porter") and r.flags.get("port", "") == "sullen")
	_walk(g, 90.5)
	r.choose("presses", "burned")
	_walk(g, 99.5)
	check("burned: the Crown wins; the next mission is the barricades", g.over and r.winner_side == "crown" and r.flags.get("presses", "") == "burned")
	await create_timer(1.8).timeout
	check("...reached: a06_barricades", (Campaign.progress()["reached"] as Array).has("a06_barricades"))


# ================================================================== the defeats

func _defeats() -> void:
	_progress("few")
	var g: Game = await _start_layout("east")
	var r: MissionRun = g.mission
	_step(g, 30.0)
	r.act({"counter": {"name": "guns", "set": 13}})
	_step(g, 31.0)
	check("the guns at 13: not yet", not g.over and r.said_ids.has("n_guns11"))
	r.act({"counter": {"name": "guns", "add": 1}})
	_step(g, 32.0)
	check("THE GUNS AT 14: the Assembly is armed, the Crown loses", g.over and r.winner_side == "assembly" and r.obj["guns"] == "failed" and r.said_ids.has("n_armed"))
	check("...and it does not count", not (Campaign.progress()["done"] as Dictionary).has(MID))
	g = await _start_layout("east")
	r = g.mission
	_step(g, 30.0)
	_kill(r, "tomasz")
	_step(g, 31.0)
	check("Tomasz killed: the Crown loses", g.over and r.winner_side == "assembly" and r.obj["tomasz"] == "failed")


# ================================================================== versus (offline: the Assembly scripted)

func _versus() -> void:
	_progress("few")
	var g: Game = await _start_layout("south", "versus")
	var r: MissionRun = g.mission
	check("versus: the Assembly's objectives", r.objectives_for("assembly").map(func(o): return o["id"]) == ["a_arm", "a_priest"])
	check("versus: the Assembly's own lines name its layout", r.said_ids.has("a_layout_south"))
	_step(g, 30.0)
	r.act({"counter": {"name": "guns", "set": 14}})
	_step(g, 31.0)
	check("versus: the guns' top wins it for the Assembly", g.over and r.winner_side == "assembly" and r.obj["a_arm"] == "done" and r.flags.get("port", "") == "armed")
	await create_timer(1.8).timeout
	var p := Campaign.progress()
	check("versus: the story follows the winner (the Assembly)", (p["done"] as Dictionary).has(MID) and String(p["done"][MID]["won_by"]) == "assembly")


# ================================================================== the difficulty

func _difficulty() -> void:
	for d in [["easy", 105, 330], ["hard", 77, 420]]:
		_progress("few", d[0])
		var g: Game = await _start_layout("north")
		var r: MissionRun = g.mission
		_step(g, 36.0)
		check("%s: the landings on its own timetable" % d[0], r.fired.has("land_1_" + d[0]) and not r.fired.has("land_1_normal"))
		_step(g, float(d[1]) - 1.0)
		check("%s: the second pier not yet" % d[0], r.tagged("porter_2").is_empty())
		_step(g, float(d[1]) + 1.0)
		check("%s: the second pier's landing at %d s" % [d[0], d[1]], r.tagged("porter_2").size() == 2)
		_step(g, float(d[2]) - 1.0)
		check("%s: no hint yet" % d[0], not r.unmasked.has("depots"))
		_step(g, float(d[2]) + 1.0)
		check("%s: the Watch's hint at %d s" % [d[0], d[2]], r.unmasked.has("depots"))
		check("%s: the garrison is the player's: never scaled" % d[0], r.tagged("garrison_men").size() == 12)
	Campaign.set_difficulty("normal")
