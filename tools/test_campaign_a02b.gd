extends SceneTree
## Act 1's "The Refugee Road" (docs/campaign_a02b_refugee_road_build.md), the other branch of slot a02:
##   - the data checks out, every text has pt and es, "branch_of" a02_furth, "next" by THE LINE (fell back = the barges),
##     the seats for solo (either side), co-op and versus, the map and the stills load, the pilot plays both sides;
##   - THE VERSIONS (c01 `bells` x `cut`): trusted / watched, one bank / two, each laid out as it says (the Crown's escort,
##     the commissary, the third copy on the north bank, the second gate moved by version_data), c01's `saved` (2 / 3 / 4
##     camps) and `jakob`;
##   - THE GUILD played through: the camps woken (a STAY), the road, the rest, the line dug, THE LINE (the same choice as
##     a02), the win, the flags kept and read under a02's id (branch_of); the loss (the people under half);
##   - THE MACHINE (the solo side pick): its start, its income, the win (the column broken);
##   - a02's own versions (the same four) and its "next" by THE LINE.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a02b.gd [-- only=data,versions,guild,lost,machine,a02]
## Prints CHECK lines, then "campaign_a02b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a02b_refugee_road"
const A02 := "a02_furth"
const C01 := "c01_thirteenth"
const DEFAULTS := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "people"}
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
	print("campaign_a02b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


func _progress(flags: Dictionary, diff := "normal", mid := MID) -> void:
	var p := {"reached": [mid], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	var f: Dictionary = DEFAULTS.duplicate()
	f.merge(flags, true)
	p["done"][C01] = {"won_by": "guild", "side": "guild", "flags": f}
	Campaign.save_progress(p)


func _start(side := "", mode := "solo", mid := MID) -> Game:
	if main.game:
		main._to_menu()
		await process_frame
	for n in main.ui_layer.get_children():
		if n.name == "MissionEnd" or n is StillShow:
			n.queue_free()
	main.start(Campaign.make_cfg(mid, mode, "p1", false, side))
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


func _put(g: Game, us: Array, at: Rect2) -> void:
	var i := 0
	for u in us:
		u.position = at.get_center() + Vector2((i % 4) * 14 - 21, (i / 4) * 14 - 14)
		u.velocity = Vector2.ZERO
		i += 1
	g._rebuild_hash()


func _n(g: Game, t: int, kind: String) -> int:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind == kind).size()


## `-- only=data,versions,guild,lost,machine,a02` runs only those parts (a machine short of memory can run them apart).
func _run() -> void:
	await process_frame
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	if only.is_empty() or only.has("data"):
		_data()
	if only.is_empty() or only.has("versions"):
		await _versions()
	if only.is_empty() or only.has("guild"):
		await _guild_play()
	if only.is_empty() or only.has("lost"):
		await _lost()
	if only.is_empty() or only.has("machine"):
		await _machine_play()
	if only.is_empty() or only.has("a02"):
		await _a02_versions()
	_finish()


# ================================================================== the data

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a02b: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for s in Campaign.strings_of(m) + Campaign.strings_of(Campaign.mission(A02)):
		if not LangPt.T.has(s) or not LangEs.T.has(s):
			miss.append(String(s).left(50))
	check("every text of the mission (and a02's versions) has pt and es", miss.is_empty(), " | ".join(miss.slice(0, 6)))
	check("branch_of a02_furth", String(m.get("branch_of", "")) == A02)
	check("next by THE LINE: fell back = the barges, else a04", Campaign.next_of(MID, "guild", {"line": "fell_back"}) == "a04b_barges"
		and Campaign.next_of(MID, "guild", {"line": "held"}) == "a04_visit" and Campaign.next_of(MID, "machine") == "")
	check("a02's next by THE LINE too (both branches lead the same way)", Campaign.next_of(A02, "guild", {"line": "fell_back"}) == "a04b_barges"
		and Campaign.next_of(A02, "guild", {"line": "held"}) == "a04_visit" and Campaign.next_of(A02, "guild") == "a04_visit")
	check("the four versions on both branches", (m["versions"]["labels"] as Dictionary).keys().size() == 4
		and Campaign.mission(A02)["versions"]["labels"].keys() == m["versions"]["labels"].keys())
	check("solo sides: the guild (default) and the machine", Campaign.solo_sides(m) == ["guild", "machine"])
	var c := Campaign.make_cfg(MID, "solo", "p1", false, "guild")
	check("solo as the guild: you; the Crown, the people and the machine scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "solo", "p1", false, "machine")
	check("solo as the machine: you are red", c["slots"].map(func(s): return s["who"]) == ["script", "script", "script", "you"] and int(c["slots"][3]["colour"]) == 1)
	c = Campaign.make_cfg(MID, "coop", "p1", true, "")
	check("co-op online: the friend is the Crown", c["slots"].map(func(s): return s["who"]) == ["you", "remote", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true, "")
	check("versus online: the friend is the machine", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "remote"])
	var md: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://campaign/maps/regnitz_road.json"))
	check("the map is the Regnitz road, in snow, 128 x 80", String(m["map"]) == "campaign:regnitz_road" and String(md.get("biome", "")) == "snow"
		and int(md["size"][0]) == 128 and int(md["size"][1]) == 80)
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	var pil: Variant = load("res://scripts/campaign/pilots/%s.gd" % MID)
	check("its pilot plays both sides", pil != null and pil.new().plays(m, "guild") and pil.new().plays(m, "machine"))
	check("THE LINE: the same choice as a02 (id, options, default)", _choice_of(m) == _choice_of(Campaign.mission(A02)), str(_choice_of(m)))


func _choice_of(m: Dictionary) -> Array:
	for t in m["triggers"]:
		for a in t.get("do", []):
			if a is Dictionary and a.has("choice"):
				var ch: Dictionary = a["choice"]
				return [ch["id"], ch["side"], ch["default"], ch["options"].map(func(o): return o["id"]), ch["title"]]
	return []


# ================================================================== the versions at the start

func _versions() -> void:
	# watched, two banks (c01's defaults)
	_progress({})
	var g := await _start()
	var r := g.mission
	var at := r.team_index("army")
	var mt := r.team_index("machine")
	_step(g, 1.0)
	check("defaults: WATCHED, TWO BANKS", String(r.flags.get("version", "")) == "watched_two")
	check("watched: the commissary and two riders, no lieutenant", r.tagged("commissary").size() == 1 and r.tagged("lieutenant").is_empty()
		and r.tagged("crown_escort").filter(func(u): return u.kind == "cuirassier").size() == 2 and r.tagged("guns").is_empty())
	check("two banks: the third copy on the north bank", r.tagged("copies").size() == 3 and r.tagged("copy_n").size() == 1)
	check("two banks: the second gate is the west gate (version_data)", r.area_rect("second_gate") == r.area_rect("west_gate"))
	check("some saved: three camps of six", r.tagged("people").size() == 18 and int(r.counters["groups_n"]) == 3)
	check("the copies are half grown", r.tagged("copy_a")[0].hp < r.tagged("copy_a")[0].max_hp * 0.6)
	check("Jakob is there, his objective shown", r.tagged("jakob").size() == 1 and r.obj["jakob"] == "active")
	check("the spring cart winds the guild (its brass ground)", r.tagged("spring_cart").size() == 1 and r.tagged("spring_cart")[0].spared)
	check("nothing is built on the road", g.requirement_text(r.team_index("guild"), "movement_works") != "")
	check("the machine scripted: a garrison at the south gate", r.tagged("gate_guard").size() == 3 and r.tagged("m_start").is_empty() and _n(g, mt, "winder") == 0)
	# trusted, one bank, many saved, Jakob lost
	_progress({"bells": "rung", "cut": "yes", "saved": "many", "jakob": "lost"})
	g = await _start()
	r = g.mission
	at = r.team_index("army")
	_step(g, 1.0)
	check("rung + cut: TRUSTED, ONE BANK", String(r.flags.get("version", "")) == "trusted_one")
	check("trusted: the lieutenant, six musketeers and two riders; a gun at Fürth", r.tagged("lieutenant").size() == 1 and r.tagged("commissary").is_empty()
		and r.tagged("crown_escort").filter(func(u): return u.kind == "musketeer").size() == 6 and r.tagged("guns").size() == 1)
	check("one bank: two copies, the second gate is the south gate", r.tagged("copies").size() == 2 and r.area_rect("second_gate") == r.area_rect("south_gate"))
	check("many saved: four camps", r.tagged("people").size() == 24 and int(r.counters["groups_n"]) == 4)
	check("Jakob lost: not on the road", r.tagged("jakob").is_empty() and r.obj["jakob"] == "hidden")
	# the other two versions
	_progress({"bells": "rung", "cut": "no", "saved": "few"})
	g = await _start()
	r = g.mission
	_step(g, 1.0)
	check("rung, not cut: TRUSTED, TWO BANKS; few saved: two camps", String(r.flags.get("version", "")) == "trusted_two" and r.tagged("people").size() == 12
		and r.tagged("copy_n").size() == 1)
	_progress({"bells": "quiet", "cut": "yes"})
	g = await _start()
	r = g.mission
	_step(g, 1.0)
	check("quiet + cut: WATCHED, ONE BANK", String(r.flags.get("version", "")) == "watched_one" and r.tagged("copy_n").is_empty() and r.tagged("commissary").size() == 1)


# ================================================================== the guild, played through

func _guild_play() -> void:
	_progress({})
	var g := await _start()
	var r := g.mission
	var gt := r.team_index("guild")
	_step(g, 2.0)
	check("the intro: wake the camps, the copies' countdown", r.said_ids.has("h_1") and r.obj["wake"] == "active" and r.obj["copies_clock"] == "active")
	var soldiers := g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "clock_soldier")
	_put(g, [soldiers[0]], r.area_rect("camp_1"))
	_walk(g, 4.0)
	check("a camp: not yet woken after a second", not r.fired.has("wake_1"))
	_walk(g, 6.5)
	check("a soldier stayed 3 s in camp 1: woken, its people walk to the muster", r.fired.has("wake_1") and int(r.counters["woken"]) == 1
		and r.objective_text(r.objective("wake")).begins_with("Wake the camps: 1 of 3"))
	_put(g, [soldiers[1]], r.area_rect("camp_2"))
	_put(g, [soldiers[2]], r.area_rect("camp_3"))
	_walk(g, 10.0)
	check("every camp woken", int(r.counters["woken"]) == 3 and not r.fired.has("part2"))
	_walk(g, 31.0)
	check("PART 2: the road (18 people on it, half needed)", r.fired.has("part2") and r.obj["people"] == "active" and int(r.counters["people_n"]) == 18
		and int(r.counters["need"]) == 9 and r.obj["wake"] == "done")
	_walk(g, 85.0)
	check("the first hunters out of the south gate", r.fired.has("hunt_1") and not r.tagged("hunt1").is_empty())
	check("the copies send hunters while they stand", r.fired.has("copy_a"))
	_kill(r, "copy_a")
	_kill(r, "copy_b")
	_kill(r, "copy_n")
	_walk(g, 87.0)
	check("the copies burnt: their objective done", r.obj["copies"] == "done")
	_kill(r, "hunters")
	# the column walks: put it at the burnt farm (the route's first leg done), then on to Fürth
	_put(g, r.tagged("column"), r.area_rect("r3"))
	r.route_done["road1"] = g.clock          # (the route's first leg walked: the test moves nobody)
	_walk(g, g.clock + 1.0)
	check("THE REST at the burnt farm", r.fired.has("rest") and r.said_ids.has("e_rest"))
	_walk(g, g.clock + 31.0)
	check("...half a minute, then on", r.fired.has("rest_over"))
	_put(g, r.tagged("column"), r.area_rect("road_west"))
	_walk(g, g.clock + 3.0)
	check("PART 3: the gap, the dig's countdown (watched: nothing dug yet but half)", r.fired.has("part3") and r.obj["gap"] == "active"
		and r.obj["dig_clock"] == "active" and r.said_ids.has("col_3w"))
	var walls_w := r.tagged("line_works").size()
	_kill(r, "hunters")
	# the people go into Fürth (the exit counts them)
	_put(g, r.tagged("people"), r.area_rect("furth_in"))
	_walk(g, g.clock + 2.0)
	check("the people in Fürth are safe (the exit)", int(r.counters["safe"]) == 18 and r.said_ids.has("n_safe"))
	_walk(g, g.clock + 95.0)
	check("the watched line: the second half dug half way", r.tagged("line_works").size() > walls_w)
	_kill(r, "hunters")
	_walk(g, g.clock + 75.0)
	check("THE LINE CLOSED: the gate set, the gap held", r.fired.has("closed") and r.obj["gap"] == "done"
		and r.tagged("line_works").filter(func(b): return b.kind == "gate").size() >= 1)
	_walk(g, g.clock + 16.0)
	check("the counts: `road` many, `furth` by the Crown's men, Jakob alive", r.flags.get("road", "") == "many" and r.flags.get("jakob", "") == "alive"
		and r.flags.get("furth", "") in ["strong", "thin"], str(r.flags))
	for i in 40:
		if r.fired.has("line_ask"):
			break
		_walk(g, g.clock + 1.0)
	check("THE LINE: the choice offered to the guild (default HELD)", String(r.choice_open.get("id", "")) == "line" and String(r.choice_open.get("default", "")) == "held",
		"%s fired line_ask %s at %s, count_end %s, now %s over %s %s" % [r.choice_open, r.fired.get("line_ask", -1), r.fired.get("closed", -1), r.fired.get("count_end", -1), g.clock, g.over, r.fired.keys().filter(func(k): return float(r.fired[k]) > 270.0)])
	r.choose("line", "fell_back")
	_walk(g, g.clock + 10.0)
	check("the guild wins; THE LINE: fell back", g.over and r.winner_side == "guild" and r.flags.get("line", "") == "fell_back")
	await create_timer(1.8).timeout
	var show: StillShow = null
	for n in main.ui_layer.get_children():
		if n is StillShow:
			show = n
	check("the guild's ending plays", show != null)
	if show:
		for i in 20:
			if is_instance_valid(show) and not show.is_queued_for_deletion():
				show.next()
		check("the ending's lines by the flags", show.shown_ids == ["h_end1", "h_end_many", "h_end_jakob", "h_end_fell", "k_end1", "k_end2"], str(show.shown_ids))
	var p := Campaign.progress()
	check("it counts: done by the guild, its flags kept", (p["done"] as Dictionary).has(MID) and String(p["done"][MID]["side"]) == "guild")
	check("BRANCH_OF: a02's flags read through it (line, furth, road)", str(Campaign.flag(A02, "line")) == "fell_back"
		and str(Campaign.flag(A02, "furth")) in ["strong", "thin"] and str(Campaign.flag(A02, "road")) == "many" and Campaign.is_done(A02))
	check("BRANCH_OF: a past condition on a02 holds", Campaign.cond_before({"past": {"a02_furth.line": "fell_back"}}, "", "normal"))
	check("the next mission reached: the barges", (p["reached"] as Array).has("a04b_barges"))


# ================================================================== the loss: the people under half

func _lost() -> void:
	_progress({"bells": "rung", "cut": "yes"})
	var g := await _start()
	var r := g.mission
	_walk(g, float(r.clocks.get("copies", 180.0)) + 3.0)
	check("nobody woke the camps: they hide, nobody came out, the road is lost", r.fired.has("part2") and int(r.counters["people_n"]) == 0
		and r.fired.has("none_out") and r.obj["people"] == "failed" and g.over and r.winner_side != "guild")
	# a run where they were woken: kill most of them
	_progress({"bells": "rung", "cut": "yes"})
	g = await _start()
	r = g.mission
	for i in [1, 2, 3]:
		r.fired["wake_%d" % i] = true
	r.counters["woken"] = 3
	_walk(g, 26.0)
	check("all woken: the road", r.fired.has("part2") and int(r.counters["people_n"]) == 18)
	var ppl: Array = r.tagged("people")
	for i in 10:
		ppl[i].die()
	_walk(g, g.clock + 2.0)
	check("ten of eighteen dead: under half, the road is lost", r.obj["people"] == "failed" and g.over and r.winner_side != "guild", "winner %s" % r.winner_side)


# ================================================================== the machine (the solo side pick)

func _machine_play() -> void:
	_progress({})
	var g := await _start("machine")
	var r := g.mission
	var mt := r.team_index("machine")
	_step(g, 2.0)
	check("THE MACHINE: its start, its Light Works, its words", r.tagged("m_start").size() == 13 and r.tagged("m_works").size() == 1
		and r.said_ids.has("m_intro") and r.obj["m_catch"] == "active")
	check("the guild scripted: its escort (bigger at NORMAL)", r.tagged("escort").filter(func(u): return u.kind == "clock_soldier").size() == 8)
	_walk(g, 60.0)
	check("its income from the copies", int(g.players[mt]["gold"]) > 400)
	check("the camps get up by themselves", int(r.counters["woken"]) == 3)
	_walk(g, 100.0)
	check("the road sets out", r.fired.has("part2"))
	var ppl: Array = r.tagged("people")
	for i in 10:
		ppl[i].die()
	_walk(g, g.clock + 2.0)
	check("the column broken: the machine wins (furth fallen)", g.over and r.winner_side == "machine" and r.flags.get("furth", "") == "fallen")


# ================================================================== a02's versions

func _a02_versions() -> void:
	_progress({"bells": "rung", "cut": "no", "gate": "pattern"}, "normal", A02)
	var g := await _start("", "solo", A02)
	var r := g.mission
	_step(g, 1.0)
	check("a02: rung, not cut = TRUSTED, TWO BANKS", String(r.flags.get("version", "")) == "trusted_two")
	check("a02: the help post on the road on two banks (version_data)", r.area_rect("help_at") == Rect2(Vector2(50, 15) * Defs.TILE, Vector2(6, 8) * Defs.TILE))
	_progress({"bells": "quiet", "cut": "yes", "gate": "pattern"}, "normal", A02)
	g = await _start("", "solo", A02)
	r = g.mission
	_step(g, 1.0)
	check("a02: quiet + cut = WATCHED, ONE BANK", String(r.flags.get("version", "")) == "watched_one")
	r.fired["part2"] = true
	_walk(g, 35.0)
	check("a02 watched: the commissary's two watchers by the barn", r.tagged("watchers").size() == 2 and r.said_ids.has("com_watch"))
