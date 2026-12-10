extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a02_furth.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Fürth Line" (docs/campaign_a02_build.md) from either side with a simple bot and prints, every
## minute, how it goes: the part, the guild's army, the Franconian army, the machine's, the palisades left, the sorties
## beaten back, the mill seed, the time left on the machine's clock. A balance check: the guild's player who plays it
## wins on NORMAL in a sensible time; the machine's player who plays it can break the line before the clock; a player who
## does nothing loses (the guild) or runs out the clock (the machine).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a02.gd -- [active] [side=guild|machine]
##        [bells=rung|quiet] [saved=few|some|many] [jakob=alive|lost] [cut=yes|no] [gate=people|pattern]
##        [diff=easy|normal|hard] [until=<seconds>] [none] (none: no c01 flags at all)
## The prologue's flags are written into the progress file for the run (and the player's own progress put back after).
var main: Node
var active := false
var side := "guild"
var diff := "normal"
var c01 := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "pattern"}
var no_flags := false
var _saved_progress := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "none":
			no_flags = true
		elif a.begins_with("until="):
			pilot.until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.contains("="):
			var kv := a.split("=")
			if c01.has(kv[0]):
				c01[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["a02_furth"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if not no_flags:
		p["done"]["c01_thirteenth"] = {"won_by": "guild", "side": "guild", "flags": c01}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a02_furth", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 2.0
	var gt := r.team_index("guild")
	var at := r.team_index("army")
	var mt := r.team_index("machine")
	print("SIM side=%s diff=%s c01=%s active=%s human=%d" % [side, diff, "none" if no_flags else str(c01), active, g.human])
	while g.clock < pilot.until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 1.5
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		for u in g.units:
			if not u.dead and u.team == mt:
				var was: float = u.get_meta("simx", 99999.0)
				if was >= 58.5 * Defs.TILE and u.position.x < 58.5 * Defs.TILE:
					print("SIM crossed the line at %s t=%d walls=%d solid=%s" % [g.cell_of(u.position), g.clock, r.tagged("earthworks").size(), [g.solid[g.idx(Vector2i(58, 16))], g.solid[g.idx(Vector2i(58, 17))], g.solid[g.idx(Vector2i(58, 18))], g.solid[g.idx(Vector2i(58, 19))], g.solid[g.idx(Vector2i(58, 20))]]])
				u.set_meta("simx", u.position.x)
		if g.clock >= next:
			next += 60.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var left := ""
			if r.clocks.has("line"):
				left = "%ds" % int(float(r.clocks["line"]) - g.clock)
			print("SIM t=%4d part=%s gsoldiers=%d cogs=%d guild=%d army=%d machine=%d walls=%d sorties=%d mill=%s hollweg=%s honest=%s line_in=%s" % [g.clock, part, pilot._army(g, gt).size(), int(g.players[gt]["gold"]),
				r.count({"team": "guild"}), r.count({"team": "army"}), r.count({"team": "machine"}), r.tagged("earthworks").size(),
				int(r.counters.get("sorties", 0)), "up" if not r.tagged("seed_mill").is_empty() else "-",
				"ok" if not r.tagged("hollweg").is_empty() else "DEAD", "ok" if not r.tagged("honest").is_empty() else "DOWN", left])
	var hw: Array = r.tagged("hollweg", false)
	if not hw.is_empty() and is_instance_valid(hw[0]):
		var lh = hw[0].get("last_hit_by")
		print("SIM hollweg at cell %s (dead %s), last hit by %s" % [g.cell_of(hw[0].position), hw[0].dead,
			(str(lh.kind) + " team " + str(lh.team) + " at " + str(g.cell_of(lh.position))) if lh is Object and is_instance_valid(lh) else str(lh)])
	print("SIM inside the line: %s" % [g.units.filter(func(u): return not u.dead and u.team == mt and u.position.x < 58 * Defs.TILE).map(func(u): return [u.kind, g.cell_of(u.position)])])
	print("SIM machine supply %d/%d, cogs %d, tension %d, buildings %s" % [g.supply_used(mt), g.max_supply(mt), int(g.players[mt]["gold"]), int(g.tension(mt)),
		g.buildings.filter(func(b): return not b.dead and b.team == mt).map(func(b): return [b.kind, b.cell, b.built, g.can_train(b, "clock_soldier") if b.kind == "movement_works" else ""])])
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.obj])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

