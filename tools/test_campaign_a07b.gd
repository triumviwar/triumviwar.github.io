extends SceneTree
## Act 1's "The Porta Pia" (a07b_porta_pia, docs/campaign_a07b_porta_pia_build.md), the other branch of Rome's slot, and
## THE VERSIONS both Rome branches share (a06 `varenne` x a03 `map`):
##   - the data checks out, every text has pt and es, "branch_of" a07_council, the same "needs" and "next", "only_if":
##     a07b opens only when a04's broken ones were MELTED and a07_council only when they were KEPT; its flags read
##     under a07_council's id once won;
##   - the start: no demonstration in the exhibition hall, three houses by the walls, the versions picked by the flags
##     (in both branches), Valadares' hunters when the plateau was drawn;
##   - Part 1 (Hollweg humbled), Part 2 (the first fire at the walls, the batch through the Porta Pia with the fire running
##     into Parione, the Machine's own, the divided cell's two who turn, the surprise from the stables), Part 3 (the
##     batch's waves from the gate), THE BRIDGES (the reserve and Ferrer to Ponte Sisto), DAWN (six quarters counted,
##     THE MARTYR, the ending, the progress);
##   - the creatures' / machines' win still works (more than two sides).
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a07b.gd
## Prints CHECK lines, then "campaign_a07b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a07b_porta_pia"
const SIB := "a07_council"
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
	print("campaign_a07b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## The progress as if the three lines had been played up to Rome (a04's broken ones melted unless given).
func _progress(fl := {}, diff := "normal") -> void:
	var f2 := fl.duplicate()
	if not f2.has("broken"):
		f2["broken"] = "melted"
	var p := {"reached": [MID, SIB], "done": {}, "difficulty": diff}
	var by := {"c01_thirteenth": ["guild", ["gate", "bells", "jakob"]], "a03_plateau": ["party", ["map"]],
		"b01_specimen": ["sire", ["clutch", "teles"]], "a04_visit": ["visit", ["broken", "lost_to_machine"]],
		"a05_specimens": ["expedition", ["cages", "eggs"]], "a06_barricades": ["crown", ["varenne"]]}
	for mid in by:
		var f := {}
		for k in by[mid][1]:
			if f2.has(k):
				f[k] = f2[k]
		p["done"][mid] = {"won_by": by[mid][0], "side": by[mid][0], "flags": f}
	Campaign.save_progress(p)


func _start(id := MID, mode := "solo", pick := "") -> Game:
	if main.game:
		main._to_menu()
		await process_frame
	for n in main.ui_layer.get_children():
		if n.name == "MissionEnd" or n is StillShow:
			n.queue_free()
	main.start(Campaign.make_cfg(id, mode, "p1", false, pick))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	_step(g, 1.0)
	return g


func _step(g: Game, to: float) -> void:
	g.clock = to
	var r := g.mission
	r._tick_turning()
	r._tick_exits()
	r._tick_held()
	r._tick_auto_tags()
	r._tick_routes()
	r._run_triggers()
	r._check_objectives()


func _walk(g: Game, to: float) -> void:
	var t := g.clock
	while t < to and not g.over:
		t = minf(to, t + 0.25)
		_step(g, t)


func _kill(r: MissionRun, tag: String) -> void:
	for e in r.tagged(tag):
		e.spared = false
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


func _kinds(r: MissionRun, tag: String) -> Dictionary:
	var out := {}
	for u in r.tagged(tag):
		out[u.kind] = int(out.get(u.kind, 0)) + 1
	return out


func _lines(r: MissionRun, what: String, side: String) -> Array:
	var out: Array = []
	for pg in r.pages_now(Campaign.show_pages(r.data, what, side)):
		for l in pg.get("lines", []):
			out.append(String(l))
	return out


func _run() -> void:
	await process_frame
	_data()
	await _versions()
	await _night()
	await _dawn()
	await _sides()
	_finish()


# ================================================================== the data and the tree

func _data() -> void:
	var m := Campaign.mission(MID)
	var s := Campaign.mission(SIB)
	var pr := Campaign.problems(m)
	check("a07b_porta_pia: data checks out", pr.is_empty(), "; ".join(pr))
	check("a07_council: data checks out (with its versions)", Campaign.problems(s).is_empty(), "; ".join(Campaign.problems(s)))
	var miss: Array = []
	for t in Campaign.strings_of(m) + Campaign.strings_of(s):
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(String(t).left(50))
	check("every text of both branches has pt and es", miss.is_empty(), " | ".join(miss))
	check("branch_of a07_council, the same needs and the same next", String(m.get("branch_of", "")) == SIB
		and m["needs"] == s["needs"] and m["next"] == s["next"])
	check("the same map (Rome), its own stills load", String(m["map"]) == "campaign:rome_council"
		and ["furnace", "porta", "martyr"].all(func(k): return ResourceLoader.exists(String(m["stills"][k]["image"]))))
	check("the same rung of the ladder (C4: the Church, the Missionary)", (m["teams"][0]["roster"]["new"] as Array) == ["church", "missionary"])
	check("solo: the guard is yours, the rest scripted", Campaign.make_cfg(MID, "solo")["slots"].map(func(x): return x["who"]) == ["you", "script", "script", "script", "script", "script"])
	check("THE VERSUS PICK kept: the friend may lead the automata", Campaign.seat_side(m, "versus", "p2", "automata") == "automata")
	# only_if: the branches by a04's broken ones
	for a in [["melted", true, false], ["kept", false, true]]:
		var p := {"reached": [MID, SIB], "done": {
			"a04_visit": {"won_by": "visit", "side": "visit", "flags": {"broken": a[0]}},
			"a05_specimens": {"won_by": "expedition", "side": "expedition", "flags": {}},
			"a06_barricades": {"won_by": "crown", "side": "crown", "flags": {}}}}
		Campaign.save_progress(p)
		check("a04 broken %s: the Porta Pia %s, the Council %s" % [a[0], "open" if a[1] else "shut", "open" if a[2] else "shut"],
			Campaign.unlocked(MID, p) == a[1] and Campaign.unlocked(SIB, p) == a[2])
	var p2 := {"reached": [MID], "done": {"a04_visit": {"won_by": "visit", "side": "visit", "flags": {"broken": "melted"}},
		"a05_specimens": {"won_by": "expedition", "side": "expedition", "flags": {}}}}
	Campaign.save_progress(p2)
	check("...still shut with a06 not won (the crossing's needs)", not Campaign.unlocked(MID, p2))
	# its flags under a07_council's id
	Campaign.save_progress({"reached": [], "done": {MID: {"won_by": "crown", "side": "crown", "flags": {"bridge": "sisto", "martyr": "ferrer", "rome": "some"}}}})
	check("won: Rome's slot counts as done, its flags read under a07_council's id", Campaign.is_done(SIB)
		and str(Campaign.flag(SIB, "bridge")) == "sisto" and str(Campaign.flag(SIB, "martyr")) == "ferrer"
		and Campaign.cond_before({"past": {"a07_council.rome": "some"}}, "", "normal"))
	check("next after it (crown): the same as the Council's", Campaign.next_of(MID, "crown", {"bridge": "sisto"}) == Campaign.next_of(SIB, "crown", {"bridge": "sisto"}))


# ================================================================== the versions (both branches)

func _versions() -> void:
	for id in [MID, SIB]:
		for v in [[{}, "spared_drawn", 3], [{"map": "withheld"}, "spared_withheld", 0], [{"varenne": "executed"}, "executed_drawn", 3],
				[{"varenne": "executed", "map": "withheld"}, "executed_withheld", 0]]:
			var fl: Dictionary = v[0].duplicate()
			if id == SIB:
				fl["broken"] = "kept"
			_progress(fl)
			var g: Game = await _start(id)
			var r: MissionRun = g.mission
			check("%s, %s: version %s, %d hunters at Ripetta" % [id, str(v[0]), v[1], v[2]], String(r.flags.get("version", "")) == v[1]
				and r.tagged("hunters").size() == int(v[2]), "%s %d" % [r.flags.get("version", ""), r.tagged("hunters").size()])
	# the start of the Porta Pia: no demonstration, three houses at the walls, the specimens caged
	_progress({})
	var g2: Game = await _start()
	var r2: MissionRun = g2.mission
	check("no demonstration in the exhibition hall, no automata at the start", r2.tagged("demo").is_empty() and r2.count({"side": "automata"}) == 0)
	check("three houses by the walls (tag q_porta, houses)", r2.tagged("q_porta").size() == 3 and r2.tagged("q_porta").all(func(b): return r2.tagged("houses").has(b)))
	check("the specimens caged and spared (as a07: canon some)", _kinds(r2, "specimens") == {"raptor": 4, "spitter": 2}
		and r2.tagged("specimens").all(func(u): return u.has_meta("mission_caged") and u.spared))
	var op := _lines(r2, "opening", "crown")
	check("the opening: Ferrer tells of the furnace at Fürth, Hollweg humbled", op.has("f_furnace") and op.has("k_hollweg_humbled") and op.has("f_quarrel")
		and not op.has("f_pattern"), str(op))
	check("the automata's opening: the crates never melted", _lines(r2, "opening", "automata").has("au_1"))


# ================================================================== the night

func _night() -> void:
	_progress({"lost_to_machine": 3, "map": "withheld"})
	var g: Game = await _start()
	var r: MissionRun = g.mission
	_walk(g, 2.5)
	check("PART 1: the verdict, Hollweg's defiance humbled (h_defy_b)", r.shows.size() == 1 and (r.shows[0][1]["lines"] as Array).has("h_defy_b"), str(r.shows))
	_walk(g, 50.5)
	check("PART 2: the first fire at the walls (by the Porta Pia), not in the Campo Marzio", r.fired.has("part2")
		and r.burning_count("q_porta") == 1 and r.burning_count("q_campo_marzio") == 0 and _said(r, "n_fire_walls"))
	_walk(g, 50.0 + 39.0)
	check("...no machines before the gate opens", r.count({"side": "automata"}) == 0)
	_walk(g, 50.0 + 40.5)
	var bk := _kinds(r, "batch")
	check("+0:40: the batch through the Porta Pia (4 Clock Soldiers, 4 Springers with the Machine's own, a Pendulum, a Winder)",
		r.fired.has("gate_in") and bk == {"clock_soldier": 4, "springer": 4, "pendulum": 1, "winder": 1}, str(bk))
	check("...the fire runs inward: Parione alight, Hollweg asks who kept them", r.burning_count("q_parione") >= 1 and _said(r, "h_batch") and _said(r, "n_gate"))
	check("...the batch is on its way (not caged, wound)", r.tagged("batch").all(func(u): return not u.has_meta("mission_caged")))
	_walk(g, 50.0 + 51.0)
	check("the Machine's own among them (lost 3): the King's line", _said(r, "k_machine_own"))
	check("a divided cell (spared): two of it turn and help the garrison", r.fired.has("ver_turned") and r.tagged("turned").size() == 2
		and r.tagged("turned").all(func(u): return u.team == r.team_index("garrison")) and _said(r, "t_turned"))
	_walk(g, 50.0 + 71.0)
	check("+1:10 the specimens loose; taken by surprise (withheld): two more beasts", r.fired.has("loose") and r.tagged("surprise").size() == 2 and _said(r, "k_surprise"))
	_walk(g, 50.0 + 70.0 + 60.5)
	check("PART 3 a minute after both: the bridges, the dawn clock", r.fired.has("part3") and r.obj["bridges"] == "active" and r.clocks.has("dawn"))
	_walk(g, g.clock + 4.5)
	check("THE BRIDGES offered to the Crown (default Sant'Angelo)", String(r.choice_open.get("id", "")) == "bridge" and String(r.choice_open.get("default", "")) == "sant_angelo")
	r.choose("bridge", "sisto")
	_step(g, g.clock + 0.25)
	check("Ponte Sisto: the reserve and Father Ferrer go there", r.flags.get("bridge") == "sisto" and r.tagged("reserve").size() == 4
		and r.tagged("ferrer_bridge").size() == 1 and _said(r, "k_sisto"))
	_walk(g, g.clock + 50.0)
	check("Part 3's machines come through the gate (the batch's carts)", r.fired.has("aut_wave_b") and r.tagged("aut_wave_b").size() == 4)


# ================================================================== dawn

func _dawn() -> void:
	_progress({})
	var g: Game = await _start()
	var r: MissionRun = g.mission
	while g.clock < 50.0 + 112.0:
		_walk(g, minf(g.clock + 5.0, 50.0 + 112.0))
		r.act({"douse": {"tag": "houses"}})
	_walk(g, 50.0 + 70.0 + 61.0)
	check("PART 3 (canon)", r.fired.has("part3"))
	_kill(r, "specimens")
	_kill(r, "batch")
	_kill(r, "q_regola")        # (a quarter burned down: it did not stand)
	_kill(r, "q_porta")         # (and the walls' houses)
	_put(g, r.tagged("people_parione") + r.tagged("people_regola").slice(0, 2), r.area_rect("steps").get_center())
	_walk(g, g.clock + 4.5)
	r.choose("bridge", String(r.choice_open.get("default", "")))      # (the pilot / the clock take the default)
	_step(g, g.clock + 0.25)
	var dawn := float(r.clocks["dawn"])
	while g.clock < dawn - 1.0 and not g.over:
		_walk(g, minf(g.clock + 10.0, dawn - 1.0))
		for t in ["cre_wave_a", "cre_wave_b", "aut_wave_a", "aut_wave_b", "cell", "torches", "bridge_cell"]:
			_kill(r, t)
		r.act({"douse": {"tag": "houses"}})
	check("THE BRIDGES, the default: Sant'Angelo, Ferrer with the reserve", r.flags.get("bridge") == "sant_angelo" and r.tagged("ferrer_bridge").size() == 1, "%s %d %s" % [r.flags.get("bridge"), r.tagged("ferrer_bridge").size(), r.choice_open])
	_walk(g, dawn + 9.0)
	check("DAWN: the bridges held, the Crown wins", g.over and r.winner_side == "crown" and r.obj["bridges"] == "done")
	check("six quarters counted (the walls too): 4 stood: `rome` some", int(r.flags.get("rome_n", -1)) == 4 and r.flags.get("rome") == "some", str(r.flags))
	check("THE MARTYR: Ferrer dies at the bridge at dawn (flag, line, unit gone)", r.flags.get("martyr") == "ferrer" and _said(r, "t_martyr")
		and r.tagged("ferrer_bridge").is_empty())
	var en := _lines(r, "ending", "crown")
	check("the ending: Ferrer named, the batch's crates, Sant'Angelo", en.has("k_end_ferrer") and en.has("k_end_batch") and en.has("k_end_angelo")
		and en.has("k_end_defiance_b") and not en.has("k_end_defiance"), str(en))
	await create_timer(1.8).timeout
	var p := Campaign.progress()
	check("the progress: the Porta Pia won by the Crown, its flags read as Rome's", (p["done"] as Dictionary).has(MID)
		and String(p["done"][MID]["won_by"]) == "crown" and str(Campaign.flag(SIB, "martyr")) == "ferrer" and Campaign.is_done(SIB))


# ================================================================== more than two sides

func _sides() -> void:
	_progress({})
	var g: Game = await _start()
	var r: MissionRun = g.mission
	_walk(g, 50.0 + 41.0)
	_put(g, r.tagged("batch").slice(0, 3), r.area_rect("piazza_in").get_center())
	_step(g, g.clock + 0.25)
	_step(g, g.clock + 1.5)
	check("three of the batch in Saint Peter's Square: the automata win (the Crown out)", g.over and r.winner_side == "automata"
		and r.out_sides.has("crown"), "%s %s" % [r.winner_side, r.out_sides])
	g = await _start(MID, "versus", "automata")
	r = g.mission
	check("versus on the automata: the friend's team has nothing caged at the start (the batch comes at the gate)", r.count({"side": "automata"}) == 0 and not g.over)
