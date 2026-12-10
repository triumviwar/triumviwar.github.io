extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a06_barricades.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Barricades of Paris" (docs/campaign_a06_build.md) with a simple bot and prints, every minute, how
## it goes: the part, the barricades taken, the bridges, Notre-Dame's health, the army, the Assembly's men, Varenne. A
## balance check: a player who plays it wins on NORMAL in a sensible time; a player who does nothing does not win (the
## Assembly holds its barricades: the mission waits, as the plan's "take them with lines and guns" asks; it is lost only
## if the Field Marshal or the priest walk into them).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a06.gd -- [active] [families=save|leave]
##        [lyon=calm|sullen|risen] [diff=easy|normal|hard] [verdict=spared|executed] [until=<seconds>]
## The flags are written into the progress file for the run (and the player's own progress put back after).
## The bot: the guns set up out of musket reach before each barricade (the mortar on its men, the cannons on its
## palisades, canister when they rush), the line behind the guns, in when the barricade's men are down; then the
## bridges and the parvis (riders and muskets for the torches); then the guns on the hall's palisade, everyone in, the
## riders after Varenne; the choice answered at once.
var main: Node
var until := 1800.0
var active := false
var families := "save"
var lyon := "calm"
var verdict := "spared"
var _saved_progress := ""
var _seen_dead := {}
var _deaths := {}
var _watch: Array = []
var _nd_hp := 900.0
var _p3 := 0.0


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
		elif a.begins_with("verdict="):
			verdict = a.substr(8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	Campaign.save_progress({"reached": ["a06_barricades"], "done": {
		"p01_leaf": {"won_by": "crown", "side": "crown", "flags": {"families": families}},
		"a01_presses": {"won_by": "crown", "side": "crown", "flags": {"lyon": lyon, "printer": "taken"}}}, "difficulty": pilot.diff})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a06_barricades", "solo", "p1", false))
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
		if active and g.clock >= think:
			think = g.clock + 1.0
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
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
		var ndl: Array = r.tagged("notre_dame")
		if not ndl.is_empty() and ndl[0].hp < _nd_hp:
			_nd_hp = ndl[0].hp
			var key := "ND hit by %s/t%d" % [ndl[0].last_hit_by, ndl[0].last_hit_team]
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
			var nd: Array = r.tagged("notre_dame")
			var va: Array = r.tagged("varenne")
			print("SIM t=%4d part=%s taken=%d bridges=%d nd=%s army=%d (muskets %d, guns %d) assembly=%d torches=%d gold=%d varenne=%s fairleigh=%s tomasz=%s" % [
				g.clock, part, int(r.counters["taken"]), int(r.counters["bridges"]), "BURNT" if nd.is_empty() else str(int(nd[0].hp)),
				r.count({"team": "army"}), pilot._of(g, gt, ["musketeer"]).size(), pilot._of(g, gt, ["cannon", "mortar"]).size(),
				r.count({"team": "assembly"}), r.tagged("torches").size(), int(g.players[gt]["gold"]),
				"taken" if r.captured.has("varenne") else ("-" if va.is_empty() else "%d hp at %s" % [int(va[0].hp), g.cell_of(va[0].position)]),
				"ok" if not r.tagged("fairleigh").is_empty() else "DEAD", "ok" if not r.tagged("tomasz").is_empty() else "DEAD"])
			print("SIM      walls left %s, ring %d" % [["bar_1", "bar_2", "bar_3"].map(func(b): return r.tagged(b + "_wall").size()), r.tagged("ring").size()])
	if not _deaths.is_empty():
		print("SIM      deaths: %s" % _deaths)
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.obj])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

