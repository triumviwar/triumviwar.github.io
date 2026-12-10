extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d05_aldeia.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Mission of São Rafael" (docs/campaign_d05_build.md) from either side with a simple bot and prints,
## every 30 seconds, how it goes: the part, the people (in the churchyard, at the fort, alive), the waves, the relief, the
## clocks. A balance check (the owner's three rules: NO WAITING is measured):
##   - the mission's player who plays it sends a soldier to each field, holds the bluff, rides to the hamlet with the
##     relief and some militia, drills the Charge, then walks Tomasz down the trail a little ahead of the people with the
##     soldiers round the column: it wins at EASY, NORMAL and HARD;
##   - a player who does nothing (`lazy`): the people in the fields die in the night, the hamlet falls, nobody walks the
##     road (the gate shuts at dusk): lost or `aldeia` few;
##   - the swarm's player (side=swarm) who plays it lays Raptors, raids the fields at night and the column on the road.
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d05.gd -- [active] [side=crown|swarm]
##        [diff=easy|normal|hard] [people=some|many] [brood_n=few|some|all] [gold=few|some|all] [cages=some|all]
##        [minas=quiet|restless] [fields=burned|left] [lazy] [until=<s>] [save_at=<s>] [shots=<dir>]
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1500.0
var active := false
var lazy := false
var side := "crown"
var diff := "normal"
var a05 := {"cages": "some", "cages_n": 2, "eggs": "taken", "pieter": "alive", "way": "short", "crates": "seen"}
var a07 := {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}
var d01 := {"minas": "quiet", "gold": "some", "conspirator": "taken"}
var d06 := {"brood_n": "some", "pieter": "alive", "lindqvist": "fled", "book": "left", "queen": "grown"}
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "lazy":
			lazy = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("fields="):
			pilot.fields = a.substr(7)
		elif a.begins_with("people="):
			a07["people"] = a.substr(7)
		elif a.begins_with("brood_n="):
			d06["brood_n"] = a.substr(8)
		elif a.begins_with("gold="):
			d01["gold"] = a.substr(5)
		elif a.begins_with("minas="):
			d01["minas"] = a.substr(6)
		elif a.begins_with("cages="):
			a05["cages"] = a.substr(6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d05_aldeia"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	p["done"]["a05_specimens"] = {"won_by": "expedition", "side": "expedition", "flags": a05}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": a07}
	p["done"]["d01_minas"] = {"won_by": "crown", "side": "crown", "flags": d01}
	p["done"]["d06_queen"] = {"won_by": "brood", "side": "brood", "flags": d06}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("d05_aldeia"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("d05_aldeia", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM side=%s diff=%s a07=%s d01=%s d06=%s a05=%s active=%s lazy=%s fields=%s human=%d" % [side, diff, str(a07), str(d01), str(d06),
		str(a05["cages"]), active, lazy, pilot.fields, g.human])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
			pilot._job = {}
		if shots != "":
			await _shots(g, r)
		if active and g.clock >= think:
			think = g.clock + 0.75
			if side == "swarm" or not lazy:      # (lazy: the Crown does nothing)
				pilot.think(g, r)
		if pilot.fields != "" and r.fired.has("fields_ask") and not r.flags.has("fields") and side == "crown":
			r.choose("fields", pilot.fields)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			print("SIM t=%4d part=%s people=%d/%d church=%s sheltered=%d/%d hamlet=%d/%d fort=%d dead=%d swarm=%d mission=%d relief=%d hatch=%d fwd=%s waves=%d night=%s hamlet=%s column=%s gold=%d fed=%d tomasz=%s" % [
				g.clock, part, r.tagged("people").size(), int(r.counters.get("people_n", 0)), pilot._hp(r, "church"),
				int(r.counters.get("sheltered", 0)), int(r.counters.get("field_n", 0)), int(r.counters.get("hamlet_in", 0)), int(r.counters.get("hamlet_n", 0)),
				int(r.counters.get("at_fort", 0)), int(r.counters.get("dead_p", 0)), pilot._n(g, r, "swarm"), pilot._n(g, r, "mission"), r.tagged("relief_men").size(),
				r.tagged("hatch").size(), pilot._hp(r, "fwd_mother"), r.fired.keys().filter(func(k): return String(k).begins_with("w")).size(),
				pilot._left(g, r, "night"), pilot._left(g, r, "hamlet"), pilot._left(g, r, "column"), int(g.players[r.team_index("mission")]["gold"]), int(r.counters.get("fed", 0)),
				pilot._where(g, r, "tomasz")])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d05_aldeia/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "field": f.call("call_field_w", 3.0), "wave1": f.call("w1", 6.0), "push": f.call("w_push", 8.0),
		"relief": f.call("part2", 3.0), "hatch": f.call("hatch", 4.0), "hamlet": f.call("hamlet_free", 2.0), "flank": f.call("w_flank", 5.0),
		"part3": f.call("part3", 6.0), "mother": f.call("fwd_root", 3.0), "road": f.call("w_road_1", 6.0), "choice": f.call("fields_ask", 2.0),
		"burn": r.flags.get("fields", "") == "burned" and f.call("fields_ask", 30.0), "fort": f.call("fort_first", 2.0), "end": f.call("road_done", 1.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start", "push":
				at = pilot._mid(r, "church_yard")
			"field", "wave1":
				at = pilot._mid(r, "field_w")
			"relief":
				at = pilot._mid(r, "relief_in")
			"hatch":
				var hs: Array = r.tagged("hatch")
				at = hs[0].position if not hs.is_empty() else pilot._mid(r, "village")
			"hamlet", "flank":
				at = pilot._mid(r, "hamlet") + Vector2(6 * Defs.TILE, -4 * Defs.TILE)
			"mother":
				at = pilot._mid(r, "mud_bank")
			"burn":
				at = pilot._mid(r, "granary")
			"part3", "road", "choice", "fort", "end":
				var tz: Array = r.tagged("tomasz")
				at = tz[0].position if not tz.is_empty() else pilot._mid(r, "trail_3")
		if at == Vector2.INF:
			at = pilot._mid(r, "village")
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s_%s.jpg" % [shots, _shot_n, side, k], 0.85)
		print("SIM shot %s" % k)
