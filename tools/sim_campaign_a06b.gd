extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a06b_pulpits.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Paris Pulpits" (a06b_pulpits, docs/campaign_a06b_pulpits_build.md) with its pilot and prints, every
## minute, how it goes: the part, the squares won, the people turned, the army, the Assembly's men, Varenne. A balance
## check: a player who plays it wins on NORMAL in a sensible time; a player who does nothing loses to the King's patience.
## Also the NO WAITING measure: the longest stretch with nothing said and no trigger fired.
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a06b.gd -- [active] [families=save|leave]
##        [lyon=calm|sullen|risen] [diff=easy|normal|hard] [verdict=spared|executed] [until=<seconds>] [late=<seconds>]
## The flags are written into the progress file for the run (and the player's own progress put back after).
## The bot (scripts/campaign/pilots/a06b_pulpits.gd): a06's play for the barricade and the hall; between them the
## squares one at a time, the priest walked on once each is clear; the choice answered at once.
var main: Node
var until := 1800.0
var active := false
var late := 0.0          # (late=<s>: the bot stands still that long after Part 2 begins: a slower player, the turning measured)
var families := "save"
var lyon := "calm"
var verdict := "spared"
var _saved_progress := ""
var _seen_dead := {}
var _deaths := {}
var _watch: Array = []
var _p3 := 0.0
var _last_event := 0.0
var _longest_quiet := 0.0
var _events := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			pilot.diff = a.substr(5)
		elif a.begins_with("families="):
			families = a.substr(9)
		elif a.begins_with("lyon="):
			lyon = a.substr(5)
		elif a.begins_with("late="):
			late = float(a.substr(5))
		elif a.begins_with("verdict="):
			verdict = a.substr(8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	Campaign.save_progress({"reached": ["a06b_pulpits"], "done": {
		"p01_leaf": {"won_by": "crown", "side": "crown", "flags": {"families": families}},
		"a01_presses": {"won_by": "crown", "side": "crown", "flags": {"lyon": lyon, "printer": "taken", "presses": "seized"}}}, "difficulty": pilot.diff})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a06b_pulpits", "solo", "p1", false))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 2.0
	var gt := r.team_index("army")
	var at := r.team_index("assembly")
	print("SIM diff=%s families=%s lyon=%s active=%s verdict=%s" % [pilot.diff, families, lyon, active, verdict])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		var waiting := late > 0.0 and r.fired.has("part2") and g.clock < float(r.fired["part2"]) + late
		if active and g.clock >= think and not waiting:
			think = g.clock + 1.0
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		var ev := r.said_ids.size() + r.fired.size()
		if ev != _events:
			_events = ev
			_last_event = g.clock
		_longest_quiet = maxf(_longest_quiet, g.clock - _last_event)
		if active and String(r.choice_open.get("id", "")) == "varenne":
			r.choose("varenne", verdict)
		for u in g.units:
			if not u.dead and u.team == gt and not _watch.has(u):
				_watch.append(u)
		for u in _watch.duplicate():
			if not is_instance_valid(u):
				_watch.erase(u)
				_deaths["(freed)"] = int(_deaths.get("(freed)", 0)) + 1
				continue
			if u.dead:
				_watch.erase(u)
				var who := "%s/t%d" % [u.last_hit_by, u.last_hit_team]
				if u.kind == "dismounted" or u.kind == "missionary":
					print("SIM      %s down at %s by %s, t=%d" % [String(u.get_meta("rebel_role", u.kind)), g.cell_of(u.position), who, g.clock])
				var key := "%s/t%d by %s" % [u.kind, u.team, who]
				_deaths[key] = int(_deaths.get(key, 0)) + 1
		if g.clock >= next and not _deaths.is_empty():
			print("SIM      deaths: %s" % _deaths)
			_deaths.clear()
		if r.fired.has("part3") and not r.captured.has("varenne") and g.clock >= _p3:
			_p3 = g.clock + 5.0
			var va3: Array = r.tagged("varenne")
			print("SIM   p3 t=%d breached=%s stormed=%s flight=%s varenne=%s riders=%s ring=%d hall_men=%d" % [g.clock, r.fired.has("breached"), r.fired.has("stormed"), r.fired.has("flight_" + pilot.diff),
				"-" if va3.is_empty() else "%d hp at %s" % [int(va3[0].hp), g.cell_of(va3[0].position)],
				pilot._of(g, gt, ["cuirassier"]).map(func(u): return [g.cell_of(u.position), u.target.kind if u.target and is_instance_valid(u.target) else "-"]),
				r.tagged("ring").size(), r.tagged("hall_men").size()])
			print("SIM        muskets %s" % [pilot._of(g, gt, ["musketeer"]).map(func(u): return [g.cell_of(u.position), u.ammo_shots(), u.order])])
		if g.clock >= next:
			next += 20.0 if g.clock < 120.0 else 60.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var va: Array = r.tagged("varenne")
			print("SIM t=%4d part=%s won=%d turned=%d army=%d (muskets %d, guns %d) assembly=%d gold=%d varenne=%s fairleigh=%s tomasz=%s idle=%d" % [
				g.clock, part, int(r.counters["won"]), int(r.counters["turned"]),
				r.count({"team": "army"}), pilot._of(g, gt, ["musketeer"]).size(), pilot._of(g, gt, ["cannon", "mortar"]).size(),
				r.count({"team": "assembly"}), int(g.players[gt]["gold"]),
				"taken" if r.captured.has("varenne") else ("-" if va.is_empty() else "%d hp at %s" % [int(va[0].hp), g.cell_of(va[0].position)]),
				"ok" if not r.tagged("fairleigh").is_empty() else "DEAD", "ok" if not r.tagged("tomasz").is_empty() else "DEAD", int(_longest_quiet)])
	if not _deaths.is_empty():
		print("SIM      deaths: %s" % _deaths)
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s longest_quiet=%d s (version %s)" % [g.clock, g.over, r.winner_side, r.flags, r.obj, int(_longest_quiet), r.flags.get("version", "")])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

