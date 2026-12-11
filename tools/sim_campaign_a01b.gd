extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a01b_marseille.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Marseille Docks" (docs/campaign_a01b_marseille_build.md) with the mission's pilot and prints, every
## minute, how it goes: the part, the guns landed, the depots found and burned, the leads, the garrison, the porters out.
## A balance check: a player who plays it wins on NORMAL in a sensible time; a player who does nothing loses when the
## Assembly is armed.
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a01b.gd -- [active] [layout=north|south|east]
##        [saved=few|some|many|none] [diff=easy|normal|hard] [until=<seconds>] [save_at=<s>]
## The prologues' flags are written into the progress file for the run (p01 families left; c01 saved as given) and the
## player's own progress put back after.
var main: Node
var until := 1800.0
var active := false
var diff := "normal"
var layout := ""
var saved := "some"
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
		elif a.begins_with("saved="):
			saved = a.substr(6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var done := {"p01_leaf": {"won_by": "crown", "side": "crown", "flags": {"families": "leave"}}}
	if saved != "none":
		done["c01_thirteenth"] = {"won_by": "", "side": "guild", "flags": {"saved": saved}}
	Campaign.save_progress({"reached": ["a01b_marseille"], "done": done, "difficulty": diff})
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a01b_marseille", "solo", "p1", false))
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
	pilot.prepare(g, r)
	print("SIM diff=%s saved=%s version=%s active=%s layout=%s" % [diff, saved, r.flags.get("version", "?"), active, layout])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 1.0
			pilot.think(g, r)
			if not r.choice_open.is_empty() and String(r.choice_open.get("side", "")) == "crown":
				r.choose(String(r.choice_open["id"]), String(r.choice_open.get("default", "")))
		if g.clock >= next:
			next += 60.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			print("SIM t=%4d part=%s layout=%s guns=%d closed=%d found=%d leads=%d stirred=%d garrison=%d porters=%d assembly=%d tomasz=%s" % [
				g.clock, part, r.flags.get("layout", "?"), int(r.counters["guns"]), int(r.counters["closed"]),
				range(1, 5).filter(func(i): return r.unmasked.has("depot_%d" % i)).size(), int(r.counters["leads"]), int(r.counters["stirred"]),
				r.count({"team": "garrison"}), r.tagged("porter").size(), r.count({"team": "assembly"}),
				"ok" if not r.tagged("tomasz").is_empty() else "DEAD"])
			var pm: Array = r.tagged("paymaster")
			if not pm.is_empty():
				print("SIM      paymaster at %s hp %d %s" % [g.cell_of(pm[0].position), int(pm[0].hp), "TAKEN" if pm[0].has_meta("mission_captured") else ""])
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.obj])
	var idle: Dictionary = r.longest_idle()
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()
