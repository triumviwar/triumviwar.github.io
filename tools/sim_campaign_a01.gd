extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a01_presses.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Printing Houses" (docs/campaign_a01_build.md) with a simple bot and prints, every minute, how it
## goes: the part, the city's temper, the presses closed and found, the garrison, the runners out, the Assembly's men. A
## balance check: a player who plays it wins on NORMAL in a sensible time; a player who does nothing loses when the
## city rises.
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a01.gd -- [active] [layout=old_town|river|hill]
##        [families=save|leave] [diff=easy|normal|hard] [until=<seconds>]
## The prologue's flag is written into the progress file for the run (and the player's own progress put back after).
## The bot plays fair: it does not know which houses print; its riders go round the houses (the lots: the twelve
## candidates and the town's own, in one order) and every musketeer it has keeps a square.
var main: Node
var until := 1800.0
var active := false
var diff := "normal"
var layout := ""
var families := "save"
var _saved_progress := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("layout="):
			layout = a.substr(7)
		elif a.begins_with("families="):
			families = a.substr(9)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	Campaign.save_progress({"reached": ["a01_presses"], "done": {"p01_leaf": {"won_by": "crown", "side": "crown", "flags": {"families": families}}},
		"difficulty": diff})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a01_presses", "solo", "p1", false))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	if layout != "":
		r.choose("layout", layout)
	var next := 0.0
	var think := 2.0
	var gt := r.team_index("garrison")
	var at := r.team_index("assembly")
	pilot.prepare(g, r)      # (the riders' round: CampaignPilot a01_presses)
	print("SIM diff=%s families=%s active=%s layout=%s" % [diff, families, active, layout])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 1.0
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += 60.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			print("SIM t=%4d part=%s layout=%s temper=%d closed=%d found=%d garrison=%d runners=%d assembly=%d weavers_turned=%d home=%d tomasz=%s" % [
				g.clock, part, r.flags.get("layout", "?"), int(r.counters["temper"]), int(r.counters["closed"]),
				range(1, 7).filter(func(i): return r.unmasked.has("press_%d" % i)).size(), r.count({"team": "garrison"}),
				r.tagged("runner").size(), r.count({"team": "assembly"}), int(r.counters["weavers"]), int(r.counters["home"]),
				"ok" if not r.tagged("tomasz").is_empty() else "DEAD"])
			print("SIM      found presses standing: %s; riders at %s" % [r.tagged("presses").filter(func(b): return not b.has_meta("disguise_team")).map(func(b): return [b.cell, int(b.hp)]),
				g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "cuirassier").map(func(u): return [g.cell_of(u.position), u.target.kind if u.target and is_instance_valid(u.target) else "-"])])
			var gp: Array = r.tagged("great_press")
			print("SIM      great press %s, printer %s, hall %s" % ["-" if gp.is_empty() else ("hidden" if gp[0].has_meta("disguise_team") else "found %d" % int(gp[0].hp)),
				"taken" if r.captured.has("printer") else str(r.tagged("printer").size()), "up" if not r.tagged("weavers_hall").is_empty() else "BURNT"])
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.obj])
	var tw: Array = r.tagged("tomasz", false)
	if not tw.is_empty() and is_instance_valid(tw[0]) and tw[0].dead:
		var lh = tw[0].get("last_hit_by")
		print("SIM tomasz died at %s, last hit by %s" % [g.cell_of(tw[0].position), (str(lh.kind) + " " + String(lh.get_meta("rebel_role", "")) + " team " + str(lh.team)) if lh is Object and is_instance_valid(lh) else str(lh)])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

