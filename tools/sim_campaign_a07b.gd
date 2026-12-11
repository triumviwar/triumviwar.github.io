extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a07b_porta_pia.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Porta Pia" (docs/campaign_a07b_porta_pia_build.md; the a07 sim with the batch at the gate) with a simple bot and prints, every minute, how it
## goes: the part, the dawn clock, the guard, the creatures, the automata, the fires, the houses standing, the people
## saved. A balance check: a player who plays it wins on NORMAL; a player who does nothing loses (the creatures or the
## machines reach Saint Peter's Square).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a07.gd -- [active] [diff=easy|normal|hard]
##        [cages=few|some|all] [map=drawn|withheld] [varenne=spared|executed] [lost=<n>] [until=<seconds>]
## The flags are written into the progress file for the run (and the player's own progress put back after).
## The bot: the guard's muskets and guns split over the three bridges' west feet (Sant'Angelo the strongest), the King
## kept in the castle's yard; in Part 2 Father Tomasz, with the four riders round him, goes over Sant'Angelo to the
## Piazza Navona, the Piazza del Popolo and the Campo de' Fiori in turn to call the people, then home; two Missionaries
## trained at Santo Spirito go to the far squares; the riders put out fires near the squares on the way; the gold buys
## Musketeers for the weakest bridge.
var main: Node
var until := 1500.0
var active := false
var diff := "normal"
var cages := "some"
var broken := "melted"
var mapf := "drawn"
var varenne := "spared"
var lost := 0
var _saved_progress := ""
var _deaths := {}
var _watch: Array = []
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("cages="):
			cages = a.substr(6)
		elif a.begins_with("broken="):
			broken = a.substr(7)
		elif a.begins_with("varenne="):
			varenne = a.substr(8)
		elif a.begins_with("map="):
			mapf = a.substr(4)
		elif a.begins_with("lost="):
			lost = int(a.substr(5))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	Campaign.save_progress({"reached": ["a07b_porta_pia"], "done": {
		"a04_visit": {"won_by": "visit", "side": "visit", "flags": {"broken": broken, "lost_to_machine": lost}},
		"a03_plateau": {"won_by": "party", "side": "party", "flags": {"map": mapf}},
		"a05_specimens": {"won_by": "expedition", "side": "expedition", "flags": {"cages": cages, "eggs": "left"}},
		"a06_barricades": {"won_by": "crown", "side": "crown", "flags": {"varenne": varenne, "paris": "stood"}}}, "difficulty": diff})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a07b_porta_pia", "solo", "p1", false))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 3.0
	var gt := r.team_index("guard")
	print("SIM diff=%s cages=%s broken=%s varenne=%s map=%s lost=%d active=%s version=%s" % [diff, cages, broken, varenne, mapf, lost, active, r.flags.get("version", "")])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if paused:
			paused = false          # (the mid-match show pauses a solo match: the bot reads it at once)
		if active and g.clock >= think:
			think = g.clock + 1.0
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		for u in g.units:
			if not u.dead and u.team == gt and not _watch.has(u):
				_watch.append(u)
		for u in _watch.duplicate():
			if not is_instance_valid(u):
				_watch.erase(u)
				continue
			if u.dead:
				_watch.erase(u)
				var key := "%s by t%d" % [u.kind, u.last_hit_team]
				_deaths[key] = int(_deaths.get(key, 0)) + 1
		if g.clock >= next:
			next += 60.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var dawn := "-" if not r.clocks.has("dawn") else str(int(maxf(0.0, float(r.clocks["dawn"]) - g.clock)))
			print("SIM t=%4d part=%s dawn=%s guard=%d (muskets %d) garrison=%d creatures=%d automata=%d cell=%d burning=%d houses=%d saved=%d king=%s tomasz=%s piazza c=%d m=%d" % [
				g.clock, part, dawn, r.count({"team": "guard"}), pilot._of(g, gt, ["musketeer"]).size(), r.count({"team": "garrison"}),
				r.count({"side": "creatures"}), r.count({"side": "automata"}), r.count({"side": "assembly"}),
				r.burning_count("houses"), r.tagged("houses").size(), int(r.counters["saved"]),
				"ok" if not r.tagged("king").is_empty() else "DEAD", "ok" if not r.tagged("tomasz").is_empty() else "DEAD",
				r.count({"side": "creatures", "area": "piazza_in"}), r.count({"side": "automata", "area": "piazza_in"})])
			if not _deaths.is_empty():
				print("SIM      guard lost: %s" % _deaths)
				_deaths.clear()
	print("SIM end t=%d over=%s winner=%s out=%s flags=%s saved=%d fires_out=%d objectives=%s" % [g.clock, g.over, r.winner_side, r.out_sides, r.flags,
		int(r.counters["saved"]), r.fires_out, r.obj])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.PROGRESS))
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
		f.close()
	quit(0)

