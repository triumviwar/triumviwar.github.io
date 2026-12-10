extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d07_spring.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Council of Gears" (docs/campaign_d07_build.md) with a simple bot and prints, every 30 seconds, how
## it goes: the part, the signs found, the owls, the buildings turned, the masters brought out, the hall and the quarter,
## the works broken, the brake. A balance check (the owner's three rules: NO WAITING is measured): the player who plays
## it holds the hall and reaches the brake at EASY, NORMAL and HARD; a player who does nothing loses (the hall turns).
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d07.gd -- [active] [diff=easy|normal|hard]
##        [saved=few|some|many] [jakob=alive|lost] [gate=pattern|people] [broken=kept|melted] [varenne=spared|executed]
##        [colonists=fought|parley] [stop] [nomasters] [noleap] [until=<seconds>] [none] [save_at=<s>]
##        [every=<s>] (the report's step) [shots=<dir>] (pictures of the parts; needs a window: xvfb-run, not --headless) [debug]
##   stop: the bot picks STOP IT at the brake (else the default, LET IT RUN)
##   nomasters: the bot never goes for the masters; noleap: never jumps (only the stairs)
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 2400.0
var active := false
var diff := "normal"
var c01 := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "pattern"}
var a04 := {"broken": "kept", "lost_to_machine": 0, "stopworks": "found", "jakob": "alive"}
var a06 := {"varenne": "spared", "paris": "stood"}
var d02 := {"exodus": "some", "drawings": "carried", "jakob": "stayed"}
var d04 := {"colonists": "fought", "crates": "opened"}
var no_flags := false
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
var every := 30.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "stop":
			pilot.stop = true
		elif a == "nomasters":
			pilot.nomasters = true
		elif a == "noleap":
			pilot.noleap = true
		elif a == "none":
			no_flags = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("every="):
			every = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.contains("=") and not a.begins_with("save_at") and not a.begins_with("load"):
			var kv := a.split("=")
			for d in [c01, a04, a06, d02, d04]:
				if d.has(kv[0]):
					d[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d07_spring"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if not no_flags:
		p["done"]["c01_thirteenth"] = {"won_by": "guild", "side": "guild", "flags": c01}
		p["done"]["a04_visit"] = {"won_by": "visit", "side": "visit", "flags": a04}
		p["done"]["a06_barricades"] = {"won_by": "crown", "side": "crown", "flags": a06}
		p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
		p["done"]["d02_exodus"] = {"won_by": "exodus", "side": "exodus", "flags": d02}
		p["done"]["d04_concordia"] = {"won_by": "guild", "side": "guild", "flags": d04}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("d07_spring", "solo", "p1", false, ""))
	await process_frame
	await process_frame
	if shots != "":
		RenderingServer.render_loop_enabled = false     # (drawn only for the pictures: a software renderer is slow)
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM diff=%s c01=%s a04=%s a06=%s d04=%s active=%s stop=%s" % [diff, "none" if no_flags else str(c01), str(a04), str(a06), str(d04), active, pilot.stop])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if paused:
			paused = false          # (the vote's mid-match show pauses a solo match under a window: the bot reads it at once)
			if shots != "" and g.hud:
				for n in g.hud.get_parent().get_children():
					if n is StillShow:
						(n as StillShow).finish()     # (the pictures: the show read through, as a player would)
		if shots != "":
			await _shots(g, r)
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += every
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var hw: Array = r.tagged("hollweg")
			var gt := r.team_index("guild")
			var mt := r.team_index("machine")
			print("SIM t=%4d part=%s cogs=%d tension=%d found=%d owls=%d turned=%d honest=%d lost_m=%d broken=%d houses=%d/%d hall=%s guild=%d machine=%d hollweg=%s hp=%d leap=%s clocks=%s" % [
				g.clock, part, int(g.players[gt]["gold"]), int(g.players[gt].get("tension", 0)), int(r.counters.get("found", 0)),
				int(r.counters.get("owls", 0)), int(r.counters.get("turned", 0)), int(r.counters.get("honest_n", 0)), int(r.counters.get("lost_masters", 0)),
				int(r.counters.get("broken_n", 0)), int(r.counters.get("houses", 0)), int(r.counters.get("houses_n", 0)),
				"turned" if r.fired.has("hall_lost") else "ours", pilot._men(g, gt).size(), pilot._men(g, mt).size(),
				str(g.cell_of(hw[0].position)) if not hw.is_empty() else "-", int(hw[0].hp) if not hw.is_empty() else 0,
				str(g.has_tech(gt, "high_leap")), pilot._clocks(g, r)])
			if OS.get_cmdline_user_args().has("debug"):
				print("  ours ", g.units.filter(func(u): return not u.dead and u.team == gt).map(func(u): return "%s%.2f%s hp%d %s" % [u.kind.substr(0, 4), u.wind, str(g.cell_of(u.position)), int(u.hp), u.order]))
				print("  foes ", g.units.filter(func(u): return not u.dead and u.team == mt).map(func(u): return "%s%s hp%d %s" % [u.kind.substr(0, 4), str(g.cell_of(u.position)), int(u.hp), u.order]))
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM fired ", ["vote", "part1", "found_all", "part2", "q_turned_north", "q_turned_forge", "q_turned_mill", "q_turned_market", "broken", "valley",
		"all_turned", "dawn", "part3", "at_brake", "spring_set", "won", "hall_lost", "quarter_lost"].map(func(k): return "%s@%d" % [k, int(r.fired[k])] if r.fired.has(k) else k + "-"))
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d07_spring/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": f.call("part1", 3.0), "find": f.call("find_north", 1.0) or f.call("find_forge", 1.0), "owls": int(r.counters.get("owls", 0)) >= 1,
		"thirteen": f.call("part2", 4.0), "turning": int(r.counters.get("turned", 0)) >= 3, "master": int(r.counters.get("honest_n", 0)) >= 1,
		"hall": f.call("q_turned_forge", 25.0), "dawn": f.call("part3", 6.0), "leap": f.call("part3", 50.0), "brake": f.call("at_brake", 2.0),
		"won": f.call("won", 1.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := pilot._mid(r, "council_sq")
		match k:
			"start":
				at = pilot._mid(r, "camp") + Vector2(160, -60)
			"find":
				at = pilot._mid(r, "n_press") if r.fired.has("find_north") else pilot._mid(r, "f_works")
			"owls":
				var o: Array = g.units.filter(func(u): return not u.dead and u.kind == "ticking_owl")
				at = o[0].position if not o.is_empty() else pilot._mid(r, "camp")
			"thirteen":
				at = pilot._mid(r, "spring_top")
			"turning":
				at = pilot._mid(r, "f_works")
			"master":
				var ms: Array = r.tagged("saved_master")
				at = ms[0].position if not ms.is_empty() else pilot._mid(r, "quarter_in")
			"hall":
				at = pilot._mid(r, "hall_yard")
			"dawn", "leap":
				at = pilot._mid(r, "below_stair_w") + Vector2(120, -40)
			"brake", "won":
				at = pilot._mid(r, "brake")
		g.camera.position = at
		RenderingServer.render_loop_enabled = true
		if g.hud:
			g.hud.paused = false        # (the vote's show left the HUD's pause panel up: the tree runs)
			g.hud.queue_redraw()
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		_shot_n += 1
		img.save_jpg("%s/%d_%s.jpg" % [shots, _shot_n, k], 0.85)
		print("SIM shot %s" % k)
