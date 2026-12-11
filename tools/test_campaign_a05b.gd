extends SceneTree
## Act 1's "The Long Way Down" (a05b_long_way, the other branch of the a05 slot; docs/campaign_a05b_long_way_build.md):
##   - the data checks out, every text has pt and es, it is a05's branch (branch_of: its flags read under a05's id), its
##     next leads to Rome, the seats for solo (either side) and versus, the map and the stills load, THE NIGHT is the same
##     choice as a05's (id, flag, options, default), the creatures bound to B3;
##   - THE VERSIONS (b01's clutch x saved cut to three: stock / fresh / thin), the same pick as a05's;
##   - THE FLAGS READ at the start (stock, fresh, thin, many: Santa Luzia hides the carts unasked);
##   - THE EXPEDITION played through the long way: the taking, THE NIGHT, the carts by the old ramp, a village ASKED hides
##     the carts (healed, the next raid half), a village nobody asked shuts its doors, the raids where the road is open,
##     the landing, the win, the flags (villages, way long) and the ending; asking after the carts came does nothing;
##     THIN: Três Pontes refuses; THE NIGHT rested;
##   - the defeats (Lindqvist killed, dawn with nothing caged);
##   - THE CREATURES (the solo side pick): the villagers spared, no scripted raids, half the cages freed wins;
##   - THE DIFFICULTY: the raids scaled on EASY / HARD, the player's side never.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_a05b.gd [-- only=versions,long_way,thin_and_many,
##        late_ask,night_rested,defeats,creatures,difficulty]
## Prints CHECK lines, then "campaign_a05b: N failures"; exit code 1 on a failure. (Leaves user://campaign.json as it was.)
const MID := "a05b_long_way"
const A05 := "a05_specimens"
const B01 := "b01_specimen"
const A03 := "a03_plateau"
const CANON := {"teles": "quiet", "clutch": "saved", "eggs": "left", "saved": "some", "saved_n": 15, "pieter": "lost",
	"turtle": "late", "rival": "standing"}
const A03_KEPT := {"map": "withheld", "party": "some", "party_n": 4, "survey": "full", "linnea": "seen"}
var main: Node
var fails := 0
var _kept := ""
var night_pick := "pushed"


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
	print("campaign_a05b: %d failures" % fails)
	quit(1 if fails > 0 else 0)


func _progress(b01: Variant, diff := "normal") -> void:
	var p := {"reached": [MID], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if b01 is Dictionary:
		var f: Dictionary = CANON.duplicate()
		f.merge(b01, true)
		p["done"][B01] = {"won_by": "sire", "side": "sire", "flags": f}
		p["done"][A03] = {"won_by": "party", "side": "party", "flags": A03_KEPT.duplicate()}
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


func _step(g: Game, to: float) -> void:
	g.clock = to
	var r := g.mission
	r._tick_turning()
	r._tick_exits()
	r._tick_carts()
	r._tick_held()
	r._tick_routes()
	r._tick_sleep()
	if String(r.choice_open.get("id", "")) == "night":
		r.choose("night", night_pick)
	if not r.choice_open.is_empty() and g.clock >= float(r.choice_open.get("until", INF)):
		r.choose(String(r.choice_open["id"]), String(r.choice_open.get("default", "")))
	r._run_triggers()
	r._check_objectives()
	r._carry_cages()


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


## The raiders spawned now (the old ones killed first, so each raid is counted alone).
func _raid(g: Game, r: MissionRun, area: String) -> Array:
	_kill(r, "raiders")
	_step(g, g.clock + 0.25)
	_put(g, r.tagged("carts"), r.area_rect(area))
	_step(g, g.clock + 0.5)
	return r.tagged("raiders").filter(func(u): return not u.dead)


func _kinds(us: Array) -> Dictionary:
	var out := {}
	for u in us:
		out[u.kind] = int(out.get(u.kind, 0)) + 1
	return out


func _on(part: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			return (a.substr(5).split(",") as Array).has(part)
	return true


## `-- only=versions,long_way,...` runs only those parts (the data checks always).
func _run() -> void:
	await process_frame
	_data()
	if _on("versions"):
		await _versions()
	if _on("long_way"):
		await _long_way()
	if _on("thin_and_many"):
		await _thin_and_many()
	if _on("late_ask"):
		await _late_ask()
	if _on("night_rested"):
		await _night_rested()
	if _on("defeats"):
		await _defeats()
	if _on("creatures"):
		await _creatures()
	if _on("difficulty"):
		await _difficulty()
	_finish()


# ================================================================== the data

func _data() -> void:
	var m := Campaign.mission(MID)
	var pr := Campaign.problems(m)
	check("a05b: data checks out", pr.is_empty(), "; ".join(pr))
	var miss: Array = []
	for t in Campaign.strings_of(m):
		if t != "" and (not LangPt.T.has(t) or not LangEs.T.has(t)):
			miss.append(String(t).left(50))
	for t in ["Nazaré hunter", "Young", "Cage cart", "The young Sire", "Dr. Lindqvist (the eggs)", "The Tyrant Sire", "The Mother"]:
		if not LangPt.T.has(t) or not LangEs.T.has(t):
			miss.append(t)
	check("every text of the mission and its names has pt and es", miss.is_empty(), " | ".join(miss))
	check("a05b is a05's branch (branch_of)", String(m.get("branch_of", "")) == A05)
	check("won by the expedition it leads to Rome; the creatures' win nowhere", Campaign.next_of(MID, "expedition") == "a07_council" and Campaign.next_of(MID, "creatures") == "")
	check("a05 leads the same way", Campaign.next_of(A05, "expedition") == "a07_council" and Campaign.next_of(A05, "creatures") == "")
	check("solo sides: the expedition (default) and the creatures", Campaign.solo_sides(m) == ["expedition", "creatures"])
	var c := Campaign.make_cfg(MID, "solo")
	check("solo as the expedition: you; the convoy, the nest, the pack and the villages scripted", c["slots"].map(func(s): return s["who"]) == ["you", "script", "script", "script", "script"])
	c = Campaign.make_cfg(MID, "solo", "p1", false, "creatures")
	check("solo as the creatures: you are green", c["slots"].map(func(s): return s["who"]) == ["script", "script", "you", "script", "script"])
	c = Campaign.make_cfg(MID, "versus", "p1", true)
	check("versus online: the friend is the creatures", c["slots"].map(func(s): return s["who"]) == ["you", "script", "remote", "script", "script"])
	var md := Campaign.map_data("long_way_down")
	check("the map is the long way down, jungle, 128 x 150", String(m["map"]) == "campaign:long_way_down" and String(md.get("biome", "")) == "jungle"
		and (md.get("size", []) as Array).map(func(x): return int(x)) == [128, 150])
	for k in m["stills"]:
		check("still %s: its picture loads" % k, ResourceLoader.exists(String(m["stills"][k]["image"])))
	# THE NIGHT: the very same choice as a05's (later missions read a05_specimens.night either way)
	var ch := _choice_of(m)
	var ch5 := _choice_of(Campaign.mission(A05))
	check("ONE CHOICE: THE NIGHT, the same id, side, options and default as a05's", (m["triggers"] as Array).filter(func(t): return JSON.stringify(t.get("do", [])).contains("\"choice\"")).size() == 1
		and String(ch.get("id", "")) == "night" and String(ch.get("default", "")) == "pushed" and String(ch.get("side", "")) == "expedition"
		and JSON.stringify(ch) == JSON.stringify(ch5))
	var ros: Dictionary = m["teams"][2].get("roster", {})
	check("the creatures bound to B3 as in a05; the Sire the story's deny", (ros.get("new", []) as Array) == ["stage2", "tyrant_challenger", "venom_challenger"]
		and (ros.get("deny", []) as Array) == ["tyrannosaur"])
	check("no creature speaks", (m["lines"] as Dictionary).values().all(func(l): return String(l.get("to", "")) != "creatures" or String(l["who"]) == "new"))
	# the story tree: a05b done stands for a05 (its flags read under a05's id)
	Campaign.save_progress({"reached": [], "done": {MID: {"won_by": "expedition", "side": "expedition", "flags": {"cages": "some", "night": "rested", "villages": "all"}}}})
	check("story tree: a05b won = a05 done, its flags read as a05's", Campaign.is_done(A05) and str(Campaign.flag(A05, "night")) == "rested"
		and str(Campaign.flag(A05, "villages")) == "all"
		and Campaign.cond_before({"past": {"a05_specimens.cages": "some"}}, "", "normal"))


func _choice_of(m: Dictionary) -> Dictionary:
	for t in m["triggers"]:
		for a in t.get("do", []):
			if a is Dictionary and a.has("choice"):
				return a["choice"]
	return {}


# ================================================================== the versions

func _versions() -> void:
	var m := Campaign.mission(MID)
	var m5 := Campaign.mission(A05)
	for row in [[{}, "stock"], [{"clutch": "burned"}, "fresh"], [{"saved": "few"}, "thin"], [{"clutch": "burned", "saved": "few"}, "fresh"],
			[{"saved": "many"}, "stock"]]:
		_progress(row[0])
		check("version by b01 %s: %s (both branches)" % [str(row[0]), row[1]], MissionAct2.version_of(m) == row[1] and MissionAct2.version_of(m5) == row[1],
			MissionAct2.version_of(m) + " " + MissionAct2.version_of(m5))
	_progress(null)
	check("no b01 at all: the canon, stock", MissionAct2.version_of(m) == "stock")
	# STOCK
	_progress({})
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 0.5)
	_walk(g, 60.0)
	var P := "stock: "
	check(P + "Lindqvist, six guns (no map, no extra), four porters, three carts, no Nazaré hunters", r.tagged("lindqvist").size() == 1
		and r.tagged("guns").size() == 6 and r.tagged("porters").size() == 4 and r.tagged("carts").size() == 3 and r.tagged("nazare").is_empty(), str(r.tagged("guns").size()))
	check(P + "the villagers: three in each village, standing and spared", r.tagged("folk").size() == 9 and r.tagged("folk").all(func(u): return u.spared and u.m_pace == 0.0)
		and r.tagged("folk1").size() == 3 and r.tagged("folk3").size() == 3)
	check(P + "the version flag", r.flags.get("version", "") == "stock")
	check(P + "the canoes hold three; dawn in 10:00", int(r.counters["room"]) == 3 and is_equal_approx(float(r.clocks["dawn"]) - float(r.fired["start"]), 600.0))
	check(P + "the lines: no map, the old ramp, the villages (their squares pinged)", r.said_ids.has("l_way") and r.said_ids.has("tip_villages") and not r.said_ids.has("l_short"))
	check(P + "no version lines", not r.said_ids.has("l_v_fresh") and not r.said_ids.has("b_v_thin") and not r.fired.has("kin1"))
	# FRESH
	_progress({"clutch": "burned"})
	g = await _start()
	r = g.mission
	_step(g, 0.5)
	_walk(g, 60.0)
	P = "fresh: "
	check(P + "two carts, two young, four guns, two porters, TWO NAZARÉ HUNTERS", r.tagged("carts").size() == 2 and r.tagged("young").size() == 2
		and r.tagged("guns").size() == 4 and r.tagged("porters").size() == 2 and r.tagged("nazare").size() == 2 and r.said_ids.has("l_v_fresh"))
	# THIN
	_progress({"saved": "few"})
	g = await _start()
	r = g.mission
	_step(g, 0.5)
	_walk(g, 60.0)
	check("thin: room for two cages, Benedito's warning", int(r.counters["room"]) == 2 and r.said_ids.has("b_v_thin") and r.flags.get("version", "") == "thin")


# ================================================================== the expedition, the long way

func _taking(g: Game, r: MissionRun, beds: Array) -> void:
	_step(g, maxf(g.clock, 2.0))
	for w in beds:
		var men: Array = r.tagged("guns").slice(0, 2)
		_put(g, men, r.area_rect("young_" + w))
		_walk(g, g.clock + 5.0)
		_put(g, r.tagged("cart_" + w), Rect2(r.tagged("young_" + w)[0].position + Vector2(-30, -6), Vector2(4, 4)))
		_step(g, g.clock + 0.5)
		_put(g, men, r.area_rect("camp"))


func _long_way() -> void:
	_progress({})
	var g := await _start()
	var r: MissionRun = g.mission
	var pt := r.team_index("pack")
	var P := "long way: "
	await _taking(g, r, ["w", "m", "e"])
	check(P + "three caged", int(r.counters["caged"]) == 3)
	# a porter runs ahead: asks Santa Luzia and Três Pontes (not Bom Jardim) before the carts come
	var runner: Unit = r.tagged("porters")[0]
	_put(g, [runner], r.area_rect("sq1"))
	_walk(g, g.clock + 3.0)
	check(P + "a village is not asked in 3 s", not r.fired.has("ask1"))
	_walk(g, g.clock + 3.0)
	check(P + "SANTA LUZIA ASKED (5 s in its square): the headman says yes", r.fired.has("ask1") and r.said_ids.has("h1_yes") and int(r.counters["asked"]) == 1)
	_put(g, [runner], r.area_rect("sq3"))
	_walk(g, g.clock + 6.0)
	check(P + "TRÊS PONTES ASKED", r.fired.has("ask3") and r.said_ids.has("h3_yes") and not r.fired.has("ask3_no"))
	_put(g, [runner], r.area_rect("camp"))
	_walk(g, g.clock + 6.0)
	check(P + "PART 2 and THE NIGHT answered (pushed): the carts set off by the long way", r.fired.has("part2_go") and r.flags.get("night", "") == "pushed"
		and r.flags.get("way", "") == "long" and r._routes.any(func(rt): return String(rt["name"]) == "trail" and (rt["pts"] as Array).has("v2")), str(r.flags))
	check(P + "the trail objective", r.obj["trail"] == "active" and r.said_ids.has("l_trail_b"))
	var rd := _raid(g, r, "top_w")
	check(P + "RAID 0 on the top (the nest's hunters): four Raptors", r.fired.has("raid0") and _kinds(rd) == {"raptor": 4} and rd.all(func(u): return u.team == pt)
		and r.said_ids.has("l_raid1"), str(_kinds(rd)))
	rd = _raid(g, r, "l1")
	check(P + "RAID 1 at the old ramp's foot: eight Raptors", r.fired.has("raid1") and _kinds(rd) == {"raptor": 8}, str(_kinds(rd)))
	# Santa Luzia hides them: the carts mended, the pack loses the scent
	var c0: Unit = r.tagged("carts")[0]
	c0.hp = c0.max_hp * 0.4
	_put(g, r.tagged("carts"), r.area_rect("v1"))
	_step(g, g.clock + 0.5)
	_step(g, g.clock + 0.5)
	check(P + "SANTA LUZIA HIDES THE CARTS: mended, counted", r.fired.has("hid1") and c0.hp >= c0.max_hp - 0.5 and int(r.counters["hidden"]) == 1
		and r.said_ids.has("l_hid") and not r.fired.has("shut1"))
	rd = _raid(g, r, "f1")
	check(P + "RAID 2 at the first ford HALVED (the scent lost): 3 Raptors, 1 grown one", _kinds(rd) == {"raptor": 3, "tyrant_challenger": 1} and r.said_ids.has("l_grown"), str(_kinds(rd)))
	# Bom Jardim was not asked: its doors shut
	_put(g, r.tagged("carts"), r.area_rect("v2"))
	_walk(g, g.clock + 2.0)
	check(P + "BOM JARDIM NOT ASKED: its doors shut, nothing mended", r.fired.has("shut2") and not r.fired.has("hid2") and int(r.counters["hidden"]) == 1
		and r.said_ids.has("l_shut"))
	rd = _raid(g, r, "l4")
	check(P + "RAID 3 below Bom Jardim in full: 8 Raptors, 2 grown, 2 Spitters", _kinds(rd) == {"raptor": 8, "tyrant_challenger": 2, "spitter": 2}, str(_kinds(rd)))
	rd = _raid(g, r, "f2")
	check(P + "RAID 4 at the second ford in full: 6, 3 grown, a Venom", _kinds(rd) == {"raptor": 6, "tyrant_challenger": 3, "venom_challenger": 1}, str(_kinds(rd)))
	_put(g, r.tagged("carts"), r.area_rect("v3"))
	_step(g, g.clock + 0.5)
	_step(g, g.clock + 0.5)
	check(P + "TRÊS PONTES HIDES THEM", r.fired.has("hid3") and int(r.counters["hidden"]) == 2)
	rd = _raid(g, r, "l6")
	check(P + "RAID 5 past Três Pontes halved: 4, 2 grown, 1 Spitter", _kinds(rd) == {"raptor": 4, "tyrant_challenger": 2, "spitter": 1}, str(_kinds(rd)))
	_kill(r, "raiders")
	# the landing
	_put(g, [r.tagged("carts")[0]], r.area_rect("landing_near"))
	_step(g, g.clock + 0.5)
	check(P + "PART 3: the landing, the canoes' countdown (3:00), the crates", r.fired.has("part3") and is_equal_approx(float(r.clocks["canoes"]) - float(r.fired["part3"]), 180.0)
		and r.said_ids.has("b_crates"))
	_put(g, r.tagged("carts"), r.area_rect("quay"))
	_step(g, g.clock + 0.5)
	check(P + "the carts loaded (3)", int(r.counters["cages"]) == 3 and r.tagged("carts").is_empty())
	_put(g, r.tagged("lindqvist"), r.area_rect("quay"))
	_walk(g, g.clock + 3.0)
	check(P + "the end: ALL cages, the villages SOME (2 of 3)", r.fired.has("the_end") and r.flags.get("cages", "") == "all"
		and r.flags.get("villages", "") == "some" and int(r.flags.get("villages_n", 0)) == 2 and r.obj["villages"] == "done")
	_walk(g, g.clock + 6.0)
	check(P + "THE EXPEDITION WINS", g.over and r.winner_side == "expedition")
	await create_timer(1.8).timeout
	var show: StillShow = null
	for n in main.ui_layer.get_children():
		if n is StillShow:
			show = n
	check(P + "the ending plays", show != null)
	if show:
		for i in 20:
			if is_instance_valid(show) and not show.is_queued_for_deletion():
				show.next()
		check(P + "the ending's lines by the flags", show.shown_ids == ["l_end_all", "l_end_v_some", "l_end_saved", "k_end1b", "k_end_v", "k_end2"], str(show.shown_ids))
	var p := Campaign.progress()
	check(P + "it counts: done by the expedition, flags kept, read as a05's", (p["done"] as Dictionary).has(MID) and String(p["done"][MID]["side"]) == "expedition"
		and Campaign.flag(A05, "villages") == "some" and Campaign.flag(A05, "night") == "pushed" and Campaign.is_done(A05))


func _thin_and_many() -> void:
	# THIN: Três Pontes will not hide the carts, whoever asks
	_progress({"saved": "few"})
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 2.0)
	_put(g, [r.tagged("porters")[0]], r.area_rect("sq3"))
	_walk(g, g.clock + 6.0)
	check("thin: Três Pontes REFUSES (its men did not come home)", r.fired.has("ask3_no") and r.said_ids.has("h3_no") and not r.fired.has("ask3"))
	await _taking(g, r, ["w", "m", "e"])
	_walk(g, g.clock + 6.0)
	_put(g, r.tagged("carts"), r.area_rect("v3"))
	_walk(g, g.clock + 2.0)
	check("thin: ...so its doors stay shut", r.fired.has("shut3") and not r.fired.has("hid3"))
	_put(g, [r.tagged("carts")[0]], r.area_rect("landing_near"))
	_step(g, g.clock + 0.5)
	check("thin: the canoes leave sooner (2:30)", is_equal_approx(float(r.clocks["canoes"]) - float(r.fired["part3"]), 150.0))
	# MANY: Santa Luzia (Benedito's cousins) hides the carts with no asking
	_progress({"saved": "many"})
	g = await _start()
	r = g.mission
	await _taking(g, r, ["w", "m", "e"])
	_walk(g, 60.0)
	check("many: Santa Luzia needs no asking", r.fired.has("kin1") and r.said_ids.has("h1_kin") and int(r.counters["room"]) == 4)
	_walk(g, g.clock + 4.0)
	_put(g, r.tagged("carts"), r.area_rect("v1"))
	_walk(g, g.clock + 1.0)
	check("many: ...and hides them", r.fired.has("hid1") and not r.fired.has("shut1"))


## Asking once the carts have come does nothing.
func _late_ask() -> void:
	_progress({})
	var g := await _start()
	var r: MissionRun = g.mission
	await _taking(g, r, ["w", "m", "e"])
	_walk(g, g.clock + 6.0)
	_put(g, r.tagged("carts"), r.area_rect("v2"))
	_walk(g, g.clock + 2.0)
	_put(g, [r.tagged("porters")[0]], r.area_rect("sq2"))
	_walk(g, g.clock + 7.0)
	check("asking after the carts came: too late (the doors shut)", r.fired.has("shut2") and not r.fired.has("ask2") and not r.fired.has("hid2"))


func _night_rested() -> void:
	_progress({})
	night_pick = "rested"
	var g := await _start()
	var r: MissionRun = g.mission
	await _taking(g, r, ["w", "m", "e"])
	_walk(g, g.clock + 4.0)
	check("night rested: the carts wait, the grace mark", r.flags.get("night", "") == "rested" and not r.fired.has("part2_go") and r.flags.get("grace_l_rest", "") == "yes")
	var tq := float(r.fired.get("night_ask", g.clock))
	_walk(g, tq + 44.0)
	check("night rested: everyone whole, the carts set off", r.fired.has("night_rest") and r.fired.has("part2_go"))
	_walk(g, tq + 58.0)
	check("night rested: the pack closes in (3 Raptors)", r.fired.has("night_closes") and r.tagged("raiders").size() >= 3)
	night_pick = "pushed"


func _defeats() -> void:
	_progress({})
	var g := await _start()
	var r: MissionRun = g.mission
	_step(g, 2.0)
	_kill(r, "lindqvist")
	_step(g, 3.0)
	check("Lindqvist killed: a loss", g.over and r.winner_side == "creatures" and r.obj["lindqvist"] == "failed")
	await create_timer(1.8).timeout
	check("...it does not count", not (Campaign.progress()["done"] as Dictionary).has(MID))
	_progress({})
	g = await _start()
	r = g.mission
	_step(g, 2.0)
	_walk(g, 607.0)
	check("DAWN with nothing caged: a loss", g.over and r.winner_side == "creatures" and r.obj["take"] == "failed")
	await create_timer(1.8).timeout


func _creatures() -> void:
	_progress({})
	var g := await _start("creatures")
	var r: MissionRun = g.mission
	var ct := r.team_index("creatures")
	check("creatures: you lead the green team", g.human == ct and r.solo_side == "creatures")
	_step(g, 0.5)
	_step(g, 1.5)
	check("creatures: the villagers spared", r.tagged("folk").all(func(u): return u.spared))
	_put(g, r.tagged("lindqvist"), r.area_rect("egg_bed"))
	_walk(g, g.clock + 9.0)
	for w in ["w", "m", "e"]:
		_put(g, r.tagged("lindqvist") + r.tagged("guns").slice(0, 2), r.area_rect("young_" + w))
		_walk(g, g.clock + 5.0)
		_put(g, r.tagged("cart_" + w), Rect2(r.tagged("young_" + w)[0].position + Vector2(-30, -6), Vector2(4, 4)))
		_walk(g, g.clock + 1.5)
	_walk(g, g.clock + 4.0)
	check("creatures: the carts set off the long way", r.fired.has("part2_go") and r.obj["c_free"] == "active" and r.flags.get("way", "") == "long")
	_put(g, r.tagged("carts"), r.area_rect("l1"))
	_walk(g, g.clock + 1.0)
	check("creatures: no scripted raids (the hunt is yours)", r.tagged("raiders").is_empty())
	r.tagged("cart_w")[0].die()
	r.tagged("cart_m")[0].die()
	_walk(g, g.clock + 1.5)
	check("creatures: HALF THE CAGES FREED: you win", g.over and r.winner_side == "creatures")
	await create_timer(1.8).timeout


func _difficulty() -> void:
	for d in [["easy", 6, 3], ["hard", 10, 5]]:
		_progress({}, d[0])
		var g := await _start()
		var r: MissionRun = g.mission
		_step(g, 0.5)
		check("%s: the expedition never scaled (6 guns, 9 villagers)" % d[0], r.tagged("guns").size() == 6 and r.tagged("folk").size() == 9)
		await _taking(g, r, ["w", "m", "e"])
		_walk(g, g.clock + 6.0)
		var rd := _raid(g, r, "top_w")
		check("%s: raid 0 scaled (%d Raptors)" % [d[0], d[2]], rd.size() == int(d[2]), str(rd.size()))
		rd = _raid(g, r, "l1")
		check("%s: raid 1 scaled (%d Raptors)" % [d[0], d[1]], rd.size() == int(d[1]), str(rd.size()))
	Campaign.set_difficulty("normal")
