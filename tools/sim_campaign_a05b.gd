extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a05b_long_way.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Long Way Down" (docs/campaign_a05b_long_way_build.md) from either side with the mission's pilot
## and prints, every 30 seconds, how it goes: the part, the caged, the carts and their health, the freed, the loaded,
## the expedition's men, the raiders, the villages that hid the carts, the clocks. A balance check: the expedition's player who plays it wins on NORMAL in a sensible time; the
## creatures' player who plays it frees half the cages or kills the doctor; a player who does nothing loses (the
## expedition at dawn) or lets the cages get away (the creatures).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a05b.gd -- [active] [side=expedition|creatures]
##        [clutch=saved|burned] [saved=few|some|many] [pieter=alive|lost] [eggs=left|taken]
##        [diff=easy|normal|hard] [until=<seconds>] [none] [noask]
## The prologue's and a03's flags are written into the progress file for the run (and the player's own progress put back after).
var main: Node
var active := false
var side := "expedition"
var diff := "normal"
var b01 := {"teles": "quiet", "clutch": "saved", "eggs": "left", "saved": "some", "pieter": "lost", "turtle": "late", "rival": "standing"}
var a03 := {"map": "withheld", "party": "some", "survey": "full", "linnea": "seen"}
var no_flags := false
var _saved_progress := ""
var _eggs_done := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "none":
			no_flags = true
		elif a == "noask":
			pilot.ask = false
		elif a.begins_with("until="):
			pilot.until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.contains("="):
			var kv := a.split("=")
			if b01.has(kv[0]):
				b01[kv[0]] = kv[1]
			elif a03.has(kv[0]):
				a03[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["a05b_long_way"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if not no_flags:
		p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": b01}
		p["done"]["a03_plateau"] = {"won_by": "party", "side": "party", "flags": a03}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a05b_long_way", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	var et := r.team_index("expedition")
	var ct := r.team_index("creatures")
	print("SIM side=%s diff=%s b01=%s a03=%s active=%s human=%d" % [side, diff, "none" if no_flags else str(b01), "none" if no_flags else str(a03), active, g.human])
	while g.clock < pilot.until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var lq: Array = r.tagged("lindqvist")
			var carts: Array = r.tagged("carts").map(func(c): return "%s:%d" % [str(g.cell_of(c.position)), int(c.hp)])
			print("SIM t=%4d part=%s caged=%d carts=%s freed=%d loaded=%d/%d men=%d raiders=%d hid=%d sire=%s lindqvist=%s hp=%d asleep=%s dawn=%s canoes=%s" % [
				g.clock, part, int(r.counters.get("caged", 0)), str(carts), int(r.counters.get("freed", 0)), int(r.counters.get("cages", 0)),
				int(r.counters.get("room", 0)), pilot._men(g, et).size(), r.tagged("raiders").size(), int(r.counters.get("hidden", 0)),
				"yes" if not r.tagged("sire").is_empty() else "-",
				str(g.cell_of(lq[0].position)) if not lq.is_empty() else "DEAD", int(lq[0].hp) if not lq.is_empty() else 0,
				r.cond({"asleep": "nest"}), pilot._left(g, r, "dawn"), pilot._left(g, r, "canoes")])
	if r.fired.has("the_end") or g.over:
		print("SIM version=%s villages=%s" % [r.flags.get("version", "-"), r.flags.get("villages", "-")])
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

