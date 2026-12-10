extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d06_queen.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Queen" (docs/campaign_d06_build.md) from either side with a simple bot and prints, every 30
## seconds, how it goes: the part, the young in the big pen, loose ones, the Mothers' health, the creatures on each side,
## the clocks. A balance check (the owner's three rules: NO WAITING is measured): the Brood's player who plays it walks
## the young up with the keepers, keeps the army round its Mother while the other Mothers come, kills them, roots and
## GROWS the Mother into the Queen, lays Brutes and breaks the fazenda: it wins at EASY, NORMAL and HARD; a player who
## does nothing loses (the Mother killed in the fight); the fazenda's player who plays it burns the pens and gets
## Lindqvist out (or not).
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d06.gd -- [active] [side=brood|fazenda]
##        [diff=easy|normal|hard] [hidden=few|some|all] [clutch=saved|burned] [rival=standing|driven]
##        [pieter=alive|lost] [varenne=spared|executed] [cages=some|all] [lazy] [until=<s>] [save_at=<s>] [shots=<dir>]
##   lazy: an active player who leaves the young in the flooded pens (Part 1 not done: they turn to the wild Mother)
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1500.0
var active := false
var diff := "normal"
var b01 := {"clutch": "saved", "eggs": "left", "pieter": "alive", "rival": "standing", "teles": "quiet", "saved": "some"}
var a05 := {"cages": "some", "cages_n": 2, "eggs": "taken", "pieter": "alive", "way": "short", "crates": "seen"}
var a06 := {"varenne": "spared", "paris": "stood"}
var d03 := {"hidden": "some", "hidden_n": 4, "storm": "hatched", "mother": "linnea", "pieter": "alive", "dinner": "given"}
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "lazy":
			pilot.lazy = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("side="):
			pilot.side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("hidden="):
			d03["hidden"] = a.substr(7)
		elif a.begins_with("clutch="):
			b01["clutch"] = a.substr(7)
		elif a.begins_with("rival="):
			b01["rival"] = a.substr(6)
		elif a.begins_with("pieter="):
			d03["pieter"] = a.substr(7)
		elif a.begins_with("varenne="):
			a06["varenne"] = a.substr(8)
		elif a.begins_with("cages="):
			a05["cages"] = a.substr(6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d06_queen"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": b01}
	p["done"]["a05_specimens"] = {"won_by": "expedition", "side": "expedition", "flags": a05}
	p["done"]["a06_barricades"] = {"won_by": "crown", "side": "crown", "flags": a06}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
	p["done"]["d03_fazenda"] = {"won_by": "stock", "side": "stock", "flags": d03}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("d06_queen"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("d06_queen", "solo", "p1", false, pilot.side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM side=%s diff=%s d03=%s b01=%s a06=%s active=%s lazy=%s human=%d" % [pilot.side, diff, str(d03), str(b01), str(a06), active, pilot.lazy, g.human])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
			pilot._spot = {}
		if shots != "":
			await _shots(g, r)
		if OS.get_cmdline_user_args().has("debug") and r.fired.has("part2") and not pilot._spot.has("dbg"):
			pilot._spot["dbg"] = true
			print("SIM DEBUG fired ", r.fired)
			for u in r.tagged("young"):
				print("  young ", u.kind, " ", g.cell_of(u.position), " in big_pen=", r.area_rect("big_pen").has_point(u.position))
		if OS.get_cmdline_user_args().has("debug") and int(g.clock) % 15 == 0 and not pilot._spot.has("d%d" % int(g.clock)):
			pilot._spot["d%d" % int(g.clock)] = true
			if r.fired.has("queen"):
				var kinds := {}
				for u in g.units:
					if u.team == r.team_index("stock") and not u.dead:
						kinds[u.kind] = int(kinds.get(u.kind, 0)) + 1
				print("  t=%d stock kinds %s" % [g.clock, kinds])
				for u in g.units:
					if (u.kind == "brute" or u.team == r.team_index("fazenda")) and not u.dead:
						print("    %s t%d %s hp=%d order=%s tgt=%s" % [u.kind, u.team, g.cell_of(u.position), u.hp, u.order, u.target.kind if u.target and is_instance_valid(u.target) else "-"])
			for tg in ["pen_mother", "pen_pack", "wild_mother"]:
				for u in r.tagged(tg):
					print("  t=%d %s %s %s order=%s team=%d stun=%s caged=%s asleep=%s pace=%.2f" % [g.clock, tg, u.kind, g.cell_of(u.position), u.order, u.team, u.stunned if "stunned" in u else "?", u.has_meta("held"), u.has_meta("asleep"), u.m_pace])
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else ("3" if not r.fired.has("queen") else "Q"))
			print("SIM t=%4d part=%s young=%d in_pen=%d loose=%d broke=%d joined=%d down=%d M=%s W=%s E=%s stock=%d wild=%d pens=%d faz=%d walls=%d house=%s burned=%d fled=%d/%d flood=%s queen=%s gold=%d spent=%d" % [
				g.clock, part, int(r.counters.get("young_n", 0)), int(r.counters.get("in_pen", 0)), r.a2.loose_count("", ""),
				int(r.counters.get("lost_n", 0)), int(r.counters.get("joined", 0)), int(r.counters.get("mothers_down", 0)),
				pilot._hp(r, "mother"), pilot._hp(r, "wild_mother"), pilot._hp(r, "pen_mother"),
				pilot._n(g, r, "stock"), pilot._n(g, r, "wild"), pilot._n(g, r, "pens"), pilot._n(g, r, "fazenda"),
				r.tagged("palisade").size(), pilot._hp(r, "big_house"), int(r.counters.get("burned", 0)),
				int(r.counters.get("fled_l", 0)), int(r.counters.get("fled_p", 0)), pilot._left(g, r, "flood"), pilot._left(g, r, "queen"),
				int(g.players[r.team_index("stock")]["gold"]), int(g.stats[r.team_index("stock")].get("spent", 0))])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d06_queen/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "walk": g.clock > 40.0, "call": f.call("call", 4.0), "in_pen": f.call("all_in", 1.0),
		"wild": f.call("part2", 6.0), "east": f.call("east_go", 5.0), "fight": f.call("fight_say", 3.0), "lost": f.call("lost_say", 1.0),
		"down": f.call("wild_down", 2.0), "joined": f.call("joined_say", 2.0), "part3": f.call("part3", 4.0),
		"queen": f.call("queen", 1.0), "fall": f.call("fall", 20.0), "breach": f.call("breach", 2.0), "run": f.call("run_go", 6.0),
		"house": f.call("house_down", 1.0), "f_burn": f.call("burn_big", 1.0) or f.call("burn_north", 1.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start", "walk", "call":
				var kp: Array = r.tagged("keeper_w")
				if not kp.is_empty():
					at = kp[0].position
			"in_pen", "part3", "queen", "joined":
				at = r.area_rect("big_pen").get_center()
			"wild":
				at = r.area_rect("nw_shore").get_center()
			"east":
				at = r.area_rect("pen_3").get_center()
			"fight", "lost", "down":
				var m: Array = r.tagged("mother")
				if not m.is_empty():
					at = m[0].position
			"fall", "breach", "house":
				at = r.area_rect("house").get_center() + Vector2(-8 * Defs.TILE, 0)
			"run":
				at = r.area_rect("landing").get_center()
			"f_burn":
				at = r.area_rect("big_pen").get_center()
		if at == Vector2.INF:
			at = r.area_rect("big_pen").get_center()
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s_%s.jpg" % [shots, _shot_n, pilot.side, k], 0.85)
		print("SIM shot %s" % k)
