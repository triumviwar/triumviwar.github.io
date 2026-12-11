extends SceneTree
## Act 1's "The Smugglers' River" (a03b_smugglers, the a03 slot's other branch: docs/campaign_a03b_smugglers_build.md):
##   - the data checks out, every text has pt and es, it is a branch of a03_plateau, its "next" by the map's flag, the
##     seats for solo (either side) and versus, the map and the stills load;
##   - THE VERSIONS by b01 `saved` (no_guide / one_guide / two_guides) and none at all (b01's canon);
##   - THE SENTRIES: asleep, woken by the party, silenced in time (the nest sleeps on) or not (the nest wakes);
##   - THE PARTY played through: the back face, the three marks, THE MAP both ways (next: a05 or a05b), the nest waking,
##     the Sire home, the boat's countdown, the exit counted, the win, the flags kept under a03_plateau's id, the ending;
##     the defeats (Valadares killed, dawn, the boat gone);
##   - THE NEST (the solo side pick): its hunters and sentries asleep, the hunt, the win;
##   - THE DIFFICULTY: the raced clocks on EASY and HARD.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a03b.gd
## Prints CHECK lines, then "campaign_a03b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a03b_smugglers"
const A03 := "a03_plateau"
const B01 := "b01_specimen"
const CANON := {"teles": "quiet", "clutch": "saved", "eggs": "left", "saved": "some", "saved_n": 15, "pieter": "lost",
	"turtle": "late", "rival": "standing"}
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
	print("campaign_a03b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## The progress as if b01 was won by the Sire's pack with these flags ({} none: b01 not in the progress), at a difficulty.
func _progress(flags: Variant, diff := "normal") -> void:
	var p := {"reached": [MID], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if flags is Dictionary:
		var f: Dictionary = CANON.duplicate()
		f.merge(flags, true)
		p["done"][B01] = {"won_by": "sire", "side": "sire", "flags": f}
	Campaign.save_progress(p)


func _start(side := "", mode := "solo") -> Game:
	if main.game:
		main._to_menu()
		await process_frame
	for n in main.ui_layer.get_children():
		if n.name == "MissionEnd" or n is StillShow:
			n.queue_free()
	main.start(Campaign.make_cfg(MID, mode, "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	return main.game


## The clock moved to `to` and one round of the mission's checks (as its 0.25 s tick does).
func _step(g: Game, to: float) -> void:
	g.clock = to
	var r := g.mission
	r._tick_turning()
	r._tick_exits()
	r._tick_held()
	r._tick_routes()
	r._tick_sleep()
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


func _people(g: Game, r: MissionRun) -> Array:
	var pt := r.team_index("party")
	return g.units.filter(func(u): return not u.dead and u.team == pt and u.kind in ["musketeer", "labourer", "dismounted"])


func _run() -> void:
	await process_frame
	_data()
	await _versions()
	await _sentries()
	await _party_play()
	await _defeats()
	await _nest_play()
	await _difficulty()
	_finish()


# ================================================================== the data

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a03b_smugglers: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for t in Campaign.strings_of(m) + Campaign.strings_of(Campaign.mission(A03)):
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(String(t).left(50))
	for t in ["The smugglers' powder", "The Mother", "Young", "Guide", "Smuggler", "Mendonça", "Barra man",
			"No guide from Nazaré", "One guide from Nazaré", "Two guides from Nazaré"]:
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(t)
	check("every text of both branches and their names has pt and es", miss.is_empty(), " | ".join(miss))
	check("a branch of a03_plateau", String(m.get("branch_of", "")) == A03)
	check("next: the map withheld -> a05b_long_way", Campaign.next_of(MID, "party", {"map": "withheld"}) == "a05b_long_way")
	check("next: the map drawn (or none) -> a05_specimens", Campaign.next_of(MID, "party", {"map": "drawn"}) == "a05_specimens" and Campaign.next_of(MID, "party") == "a05_specimens")
	check("next: the nest's win leads nowhere", Campaign.next_of(MID, "nest", {"map": "withheld"}) == "")
	check("a03_plateau has the same next", Campaign.next_of(A03, "party", {"map": "withheld"}) == "a05b_long_way" and Campaign.next_of(A03, "party", {"map": "drawn"}) == "a05_specimens")
	check("solo sides: the party (default) and the nest", Campaign.solo_sides(m) == ["party", "nest"])
	var c := Campaign.make_cfg(MID, "solo")
	check("solo as the party: you; the rest scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "solo", "p1", false, "nest")
	check("solo as the nest: you are green; the party scripted", c["slots"].map(func(s): return s["who"]) == ["script", "you", "script", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true)
	check("versus online: the friend is the nest", c["slots"].map(func(s): return s["who"]) == ["you", "remote", "script", "script", "script", "script"])
	check("the party YELLOW, the nest GREEN, the red pack RED", int(c["slots"][0]["colour"]) == 3 and int(c["slots"][1]["colour"]) == 2 and int(c["slots"][4]["colour"]) == 1)
	var md := Campaign.map_data("smugglers_face")
	check("the map is the mountain's back face, jungle, 128 x 112", String(m["map"]) == "campaign:smugglers_face" and String(md.get("biome", "")) == "jungle"
		and (md.get("size", []) as Array).map(func(x): return int(x)) == [128, 112])
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	check("no creature speaks: the nest's pages are the King's", (m["opening"]["nest"] as Array).all(func(pg): return (pg["lines"] as Array).all(
		func(l): return String(m["lines"][l]["who"]) == "king")) and (m["ending"]["nest"] as Array).all(func(pg): return (pg["lines"] as Array).all(
		func(l): return String(m["lines"][l]["who"]) == "king")))
	check("no line is said to the nest but the NEW cards", (m["lines"] as Dictionary).values().all(func(l): return String(l.get("to", "")) != "nest" or String(l["who"]) == "new"))
	check("THE MAP: the same choice as a03's (id, options, default)", _choice_of(m) == _choice_of(Campaign.mission(A03)), str(_choice_of(m)))


func _choice_of(m: Dictionary) -> Array:
	for t in m["triggers"]:
		if String(t["id"]) == "surveyed":
			for a in t["do"]:
				if (a as Dictionary).has("choice"):
					var ch: Dictionary = a["choice"]
					return [ch["id"], ch["side"], ch["default"], (ch["options"] as Array).map(func(o): return o["id"]), (ch["options"] as Array).map(func(o): return o["about"])]
	return []


# ================================================================== the versions

func _versions() -> void:
	for which in ["canon", "none"]:
		_progress(CANON if which == "canon" else null)
		var g := await _start()
		var r: MissionRun = g.mission
		var nt := r.team_index("nest")
		_step(g, 1.0)
		_step(g, 2.5)
		var P := "%s: " % which
		check(P + "version ONE GUIDE", r.flags.get("version", "") == "one_guide")
		check(P + "Valadares, Mendonça, two men, three smugglers, one guide", r.tagged("valadares").size() == 1 and r.tagged("mendonca").size() == 1
			and r.tagged("men").size() == 2 and r.tagged("smugglers").size() == 3 and r.tagged("guides").size() == 1)
		check(P + "the party counted at the start (8)", int(r.counters["party0"]) == 8, str(r.counters["party0"]))
		check(P + "the guide lights the chimney", r.said_ids.has("g_chimney") and not r.said_ids.has("g_ledge"))
		check(P + "night and a thick mist", is_equal_approx(r.mist_sight, 0.42))
		check(P + "the nest asleep: six Raptors and two Spitters", _n(g, nt, "raptor") == 6 and _n(g, nt, "spitter") == 2
			and r.tagged("nest_guard").all(func(u): return u.has_meta("mission_asleep")))
		check(P + "two sentry pairs asleep on the top", r.tagged("sentry_w").size() == 2 and r.tagged("sentry_e").size() == 2
			and (r.tagged("sentry_w") + r.tagged("sentry_e")).all(func(u): return u.has_meta("mission_asleep")))
		check(P + "the red pack in the forest (the rival stood)", r.tagged("red_pack").size() == 3)
		check(P + "dawn's countdown (13:00)", r.clocks.has("dawn") and is_equal_approx(float(r.clocks["dawn"]) - float(r.fired["start"]), 780.0), str(r.clocks))
		check(P + "the back face's objective, Valadares must live", r.obj["climb"] == "active" and r.obj["valadares"] == "active" and r.obj["survey"] == "hidden")
		check(P + "the party is yours", g.human == r.team_index("party"))
	_progress({"saved": "few"})
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 1.0)
	_step(g, 2.5)
	check("few saved: version NO GUIDE", r.flags.get("version", "") == "no_guide")
	check("few saved: no guide, Mendonça lends two more men", r.tagged("guides").is_empty() and r.tagged("smugglers").size() == 5
		and r.said_ids.has("v_noguide") and r.said_ids.has("m_more") and int(r.counters["party0"]) == 9, str(r.counters["party0"]))
	_progress({"saved": "many"})
	g = await _start()
	r = g.mission
	_step(g, 1.0)
	_step(g, 2.5)
	_step(g, 11.0)
	_step(g, 19.0)
	check("many saved: version TWO GUIDES", r.flags.get("version", "") == "two_guides")
	check("many saved: two guides, both ways lit, the sentries shown", r.tagged("guides").size() == 2 and r.said_ids.has("g_chimney")
		and r.said_ids.has("g_ledge") and r.said_ids.has("g_sentries"))
	_progress({"eggs": "taken", "turtle": "early", "rival": "driven", "pieter": "alive"})
	g = await _start()
	r = g.mission
	_step(g, 1.0)
	check("eggs taken: four young more", _n(g, r.team_index("nest"), "raptor") == 10)
	check("turtle early: two Mound Turtles", r.tagged("turtles").size() == 2)
	check("rival driven: no red pack", r.tagged("red_pack").is_empty())
	_step(g, 4.0)
	_step(g, 30.0)
	check("Pieter alive: his drawings", r.said_ids.has("v_pieter") and not r.said_ids.has("v_pieter_lost"))
	# the same three versions on a03_plateau (the slot's other branch)
	for v in [["few", "no_guide", 0, 8], ["some", "one_guide", 1, 7], ["many", "two_guides", 2, 8]]:
		_progress({"saved": v[0]})
		main.start(Campaign.make_cfg(A03, "solo", "p1", false, ""))
		await process_frame
		await process_frame
		paused = false
		g = main.game
		r = g.mission
		_step(g, 1.0)
		_step(g, 2.5)
		_step(g, 19.0)
		check("a03_plateau, saved %s: version %s, %d guides, %d people" % [v[0], v[1], v[2], v[3]], r.flags.get("version", "") == v[1]
			and r.tagged("guides").size() == int(v[2]) and int(r.counters["party0"]) == int(v[3]), "%s %d %s" % [r.flags.get("version", ""), r.tagged("guides").size(), r.counters["party0"]])
		if v[0] == "few":
			check("a03_plateau no guide: two Barra men", r.tagged("barra_men").size() == 2 and r.said_ids.has("v_barra"))
		if v[0] == "many":
			check("a03_plateau two guides: the patrols' rounds shown", r.said_ids.has("g_rounds"))
		main._to_menu()
		await process_frame


# ================================================================== the sentries

func _sentries() -> void:
	# woken and silenced in time: the nest sleeps on
	_progress(CANON)
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 2.0)
	var sw: Array = r.tagged("sentry_w")
	_put(g, r.tagged("men").slice(0, 1), Rect2(sw[0].position - Vector2(40, 40), Vector2(80, 80)))
	_step(g, 2.5)
	_step(g, 2.75)
	check("sentries: one comes near: the west pair wakes", r.cond({"awake": "sentry_w"}) and sw.all(func(u): return not u.has_meta("mission_asleep")))
	check("sentries: the alarm's objective, walk softly failed", r.said_ids.has("v_sentry") and r.obj["silence"] == "active" and r.obj["softly"] == "failed")
	check("sentries: the east pair sleeps on", r.tagged("sentry_e").all(func(u): return u.has_meta("mission_asleep")))
	_kill(r, "sentry_w")
	_walk(g, 25.0)
	check("sentries: killed in time: quiet again, the nest sleeps on", r.said_ids.has("v_silenced") and r.cond({"asleep": "nest"}) and not r.fired.has("part3"))
	check("sentries: a failed optional objective does not lose", not g.over)
	# woken and left standing: its cry wakes the nest
	_progress(CANON)
	g = await _start()
	r = g.mission
	_step(g, 2.0)
	var se: Array = r.tagged("sentry_e")
	_put(g, r.tagged("men").slice(0, 1), Rect2(se[0].position - Vector2(40, 40), Vector2(80, 80)))
	_step(g, 2.5)
	_step(g, 2.75)
	check("sentries: the east pair wakes", r.cond({"awake": "sentry_e"}))
	_walk(g, 22.0)
	check("sentries: not yet silenced after 19 s: the nest still asleep", r.cond({"asleep": "nest"}))
	_walk(g, 27.0)
	check("sentries: left standing 20 s: the cry wakes the nest, Part 3, the survey cut", r.said_ids.has("n_cry") and r.cond({"awake": "nest"})
		and r.fired.has("part3_party") and r.flags.get("survey", "") == "cut" and r.obj["silence"] == "hidden")


# ================================================================== the party, played through

func _survey(g: Game, r: MissionRun, P: String) -> void:
	_step(g, 2.0)
	check(P + "the intro", r.said_ids.has("v_1") and r.said_ids.has("m_1"))
	_put(g, r.tagged("valadares"), r.area_rect("chimney_top"))
	_step(g, 5.0)
	check(P + "ON THE TOP: the survey's objective, walk softly", r.obj["climb"] == "done" and r.obj["survey"] == "active" and r.obj["softly"] == "active"
		and r.said_ids.has("v_top"))
	var t := 6.0
	for mk in ["watch", "spring", "rim"]:
		_put(g, r.tagged("valadares"), r.area_rect(mk))
		_walk(g, t + 38.0)
		check(P + "the %s: not yet after 38 s" % mk, not r.fired.has("mark_" + mk))
		_walk(g, t + 41.0)
		check(P + "THE %s taken (40 s)" % mk.to_upper(), r.fired.has("mark_" + mk))
		t += 42.0
	check(P + "three marks", int(r.counters["marks"]) == 3 and r.objective_text(r.objective("survey")).contains("3 of 3"))
	_walk(g, t + 6.0)
	check(P + "at the rim: the nest seen, Linnea", r.said_ids.has("v_rim") and r.said_ids.has("v_linnea"))
	check(P + "the nest and the sentries still asleep", r.cond({"asleep": "nest"}) and r.cond({"asleep": "sentry_w"}) and r.cond({"asleep": "sentry_e"}))
	check(P + "THE MAP: the choice is offered", r.fired.has("surveyed") and r.obj["survey"] == "done" and String(r.choice_open.get("id", "")) == "map")


func _party_play() -> void:
	_progress(CANON)
	var g := await _start()
	var r: MissionRun = g.mission
	var nt := r.team_index("nest")
	var P := "party D (drawn): "
	await _survey(g, r, P)
	var t0 := g.clock
	_walk(g, t0 + 31.0)
	check(P + "the default unanswered: DRAWN", r.flags.get("map", "") == "drawn")
	_walk(g, t0 + 34.0)
	check(P + "PART 3: the nest wakes, the Sire comes home up the way nearest Valadares", r.fired.has("part3") and r.cond({"awake": "nest"})
		and r.tagged("sire").size() == 1 and r.tagged("sire")[0].team == nt
		and r.said_ids.has("v_run_e" if r.flags.get("sire_way", "") == "chimney" else "v_run_w"), str(r.flags))
	check(P + "the sentries wake too", r.cond({"awake": "sentry_w"}) and r.cond({"awake": "sentry_e"}))
	check(P + "the flight's objectives, the boat's countdown (4:30)", r.obj["flee"] == "active" and r.obj["boat"] == "active"
		and is_equal_approx(float(r.clocks["boat"]) - float(r.fired["part3_party"]), 270.0) and r.obj["dawn"] == "hidden")
	_step(g, g.clock + 4.0)
	check(P + "the hunters hunt the party", r.tagged("nest_guard").any(func(u): return u.target != null or u.order != "idle"))
	var others := _people(g, r).filter(func(u): return not r.tagged("valadares").has(u))
	_put(g, others, r.area_rect("cove"))
	_step(g, g.clock + 0.5)
	check(P + "the boat takes them (7 down)", int(r.counters["down"]) == 7 and _people(g, r).size() == 1, str(r.counters["down"]))
	_put(g, r.tagged("valadares"), r.area_rect("cove"))
	_walk(g, g.clock + 3.0)
	check(P + "Valadares last: the end, ALL down", r.fired.has("the_end") and r.flags.get("party", "") == "all" and int(r.flags.get("party_n", 0)) == 8)
	_walk(g, g.clock + 6.0)
	check(P + "THE PARTY WINS", g.over and r.winner_side == "party")
	await create_timer(1.8).timeout
	var show: StillShow = null
	for n in main.ui_layer.get_children():
		if n is StillShow:
			show = n
	check(P + "the party's ending plays", show != null)
	if show:
		for i in 20:
			if is_instance_valid(show) and not show.is_queued_for_deletion():
				show.next()
		check(P + "the ending's lines by the flags", show.shown_ids == ["v_end1", "v_end_all", "v_end_drawn", "v_end_linnea", "k_end1", "k_end_drawn"], str(show.shown_ids))
	var p := Campaign.progress()
	check(P + "it counts: done, by the party", (p["done"] as Dictionary).has(MID) and String(p["done"][MID]["side"]) == "party")
	check(P + "the branch stands for a03: done, its flags read under a03's id", Campaign.is_done(A03) and Campaign.flag(A03, "map") == "drawn"
		and Campaign.flag(A03, "party") == "all")
	check(P + "a05_specimens comes next", Campaign.next_of(MID, "party", p["done"][MID].get("flags", {})) == "a05_specimens")
	# ---- the map WITHHELD, men lost
	_progress(CANON)
	g = await _start()
	r = g.mission
	P = "party W (withheld): "
	await _survey(g, r, P)
	r.choose("map", "withheld")
	_step(g, g.clock + 0.5)
	check(P + "WITHHELD", r.flags.get("map", "") == "withheld" and r.said_ids.has("v_withheld"))
	_walk(g, g.clock + 3.0)
	_kill(r, "smugglers")
	_kill(r, "men")
	_put(g, r.tagged("mendonca") + r.tagged("guides"), r.area_rect("cove"))
	_step(g, g.clock + 0.5)
	_put(g, r.tagged("valadares"), r.area_rect("cove"))
	_walk(g, g.clock + 3.0)
	check(P + "five lost: 3 of 8 down, FEW", r.flags.get("party", "") == "few" and int(r.flags.get("party_n", 0)) == 3, str(r.flags))
	_walk(g, g.clock + 6.0)
	check(P + "...still a win", g.over and r.winner_side == "party")
	await create_timer(1.8).timeout
	check(P + "the map withheld kept under a03's id; a05b_long_way comes next", Campaign.flag(A03, "map") == "withheld"
		and Campaign.next_of(MID, "party", {"map": "withheld"}) == "a05b_long_way")


func _defeats() -> void:
	_progress(CANON)
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 30.0)
	_kill(r, "valadares")
	_step(g, 31.0)
	check("Valadares killed: the party loses", g.over and r.winner_side == "nest" and r.obj["valadares"] == "failed")
	g = await _start()
	r = g.mission
	_step(g, 600.0)
	check("a passive party: nothing at 10:00", not g.over)
	var dawn := float(r.clocks["dawn"])
	_step(g, dawn + 0.5)
	_step(g, dawn + 3.0)
	check("...DAWN at 13:00: the survey failed, a loss", g.over and r.winner_side == "nest" and r.said_ids.has("m_dawn"))
	g = await _start()
	r = g.mission
	await _survey(g, r, "boat run: ")
	r.choose("map", "drawn")
	_walk(g, g.clock + 4.0)
	_step(g, float(r.clocks["boat"]) + 0.5)
	check("the boat gone without Valadares: a loss", g.over and r.winner_side == "nest" and r.obj["flee"] == "failed")


# ================================================================== the nest

func _nest_play() -> void:
	_progress(CANON)
	var g := await _start("nest")
	var r: MissionRun = g.mission
	var nt := r.team_index("nest")
	check("nest: you lead the green team", g.human == nt and r.solo_side == "nest")
	_step(g, 0.5)
	_step(g, 1.5)
	check("nest: its objectives, the hunt still hidden", r.obj["n_mother"] == "active" and r.obj["n_sleep"] == "active" and r.obj["n_hunt"] == "hidden")
	check("nest: your hunters and the sentries asleep, the workers awake", r.tagged("nest_guard").all(func(u): return u.has_meta("mission_asleep"))
		and r.tagged("sentry_w").all(func(u): return u.has_meta("mission_asleep"))
		and g.units.filter(func(u): return not u.dead and u.team == nt and u.kind in ["grub", "brood_mother", "rootmaw"]).all(func(u): return not u.has_meta("mission_asleep")))
	check("nest: no Tyrannosaur of your own (the Sire is coming)", r.denied(nt, "tyrannosaur"))
	_step(g, 3.5)
	check("nest: the party climbs by itself (a route)", r._routes.any(func(rt): return String(rt["name"]) == "leg1"))
	for mk in ["watch", "rim", "spring"]:
		_put(g, r.tagged("valadares"), r.area_rect(mk))
		_walk(g, g.clock + 41.0)
	check("nest: the party took its three marks", int(r.counters["marks"]) == 3)
	_walk(g, g.clock + 5.0)
	check("nest: PART 3: the Sire is home (yours), the hunt", r.fired.has("part3") and r.tagged("sire").size() == 1 and r.tagged("sire")[0].team == nt
		and r.obj["n_hunt"] == "active")
	_step(g, g.clock + 2.0)
	check("nest: the party ended at the spring (east): the Sire on the ledge, the party goes back by the chimney",
		r.flags.get("sire_way", "") == "ledge" and r._routes.any(func(rt): return String(rt["name"]) == "down" and (rt["pts"] as Array).has("chimney_top")))
	_kill(r, "valadares")
	_step(g, g.clock + 1.0)
	check("nest: Valadares killed: the nest wins", g.over and r.winner_side == "nest" and r.obj["n_hunt"] == "done")
	await create_timer(1.8).timeout
	check("nest: it counts for the nest's player", Campaign.flag(A03, "plateau") == "kept")


# ================================================================== the difficulty

func _difficulty() -> void:
	for d in [["easy", 975.0, 337.5], ["hard", 702.0, 243.0]]:
		_progress(CANON, d[0])
		var g := await _start()
		var r: MissionRun = g.mission
		_step(g, 1.0)
		check("%s: the party never scaled (2 men, 3 smugglers)" % d[0], r.tagged("men").size() == 2 and r.tagged("smugglers").size() == 3)
		check("%s: dawn's countdown %s" % [d[0], d[1]], is_equal_approx(float(r.clocks["dawn"]) - float(r.fired["start"]), float(d[1])), str(r.clocks["dawn"]))
		await _survey(g, r, "%s: " % d[0])
		r.choose("map", "drawn")
		_walk(g, g.clock + 4.0)
		check("%s: the boat's countdown %s" % [d[0], d[2]], is_equal_approx(float(r.clocks["boat"]) - float(r.fired["part3_party"]), float(d[2])))
	Campaign.set_difficulty("normal")
