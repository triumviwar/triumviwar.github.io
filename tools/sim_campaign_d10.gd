extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d10_jungle.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Jungle Front" (docs/campaign_d10_build.md) from either side with a simple bot and prints, every 30
## seconds, how it goes: the part, the version, the forward Mothers (broken / standing), the wave, the column's men, the
## swarm's creatures, the keep, the island, the clocks. A balance check (the owner's three rules: NO WAITING is measured):
## the column's player sends Father Inácio's balloon west to the island at once, retakes the upriver battery when the
## Barra was lost, holds the west gate in Part 1, then marches the whole column (the balloon over it) from Mother to
## Mother, nearest first, trains Musketeers at Óbidos' Barracks, and in Part 3 crosses the east shallows to the island;
## a player who does nothing loses or holds by luck; the swarm's player lays at its Mothers, defends the nearest one the
## column comes at, and from 16 creatures goes for the keep.
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d10.gd -- [active] [side=column|swarm]
##        [diff=easy|normal|hard] [first=brood|clockwork] [fields=left|burned] [lure=burned|used] [barra=held|burned]
##        [seal=broken] [map=drawn|withheld] [brood_n=few|some|all] [clutch=saved|burned] [noballoon] [until=<s>]
##        [save_at=<s>] [shots=<dir>]
##   first=clockwork: the GROWN version (d11 written as won first); noballoon: the balloon never leaves the fort
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1800.0
var active := false
var side := "column"
var diff := "normal"
var seal := false
var b01 := {"clutch": "saved", "eggs": "left", "pieter": "alive", "rival": "standing", "teles": "quiet", "saved": "some"}
var a03 := {"map": "drawn", "party": "some", "survey": "full", "linnea": "seen", "sire_way": "east"}
var d05 := {"fields": "left", "aldeia": "some"}
var d06 := {"brood_n": "some", "brood_n_n": 4, "pieter": "alive", "lindqvist": "fled", "book": "left", "queen": "grown"}
var d08 := {"lure": "burned", "barra": "held", "nazare": "all"}
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "noballoon":
			pilot.noballoon = true
		elif a == "seal=broken":
			seal = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("first="):
			pilot.first = a.substr(6)
		elif a.begins_with("fields="):
			d05["fields"] = a.substr(7)
		elif a.begins_with("lure="):
			d08["lure"] = a.substr(5)
		elif a.begins_with("barra="):
			d08["barra"] = a.substr(6)
		elif a.begins_with("map="):
			a03["map"] = a.substr(4)
		elif a.begins_with("brood_n="):
			d06["brood_n"] = a.substr(8)
		elif a.begins_with("clutch="):
			b01["clutch"] = a.substr(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	Campaign.save_progress(progress_for(pilot.first, b01, a03, d05, d06, d08, diff, seal))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("d10_jungle"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("d10_jungle", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM side=%s diff=%s first=%s version=%s d05=%s d08=%s seal=%s active=%s human=%d" % [side, diff, pilot.first, r.flags.get("version"),
		str(d05), str(d08), seal, active, g.human])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
			pilot._spot = {}
		if shots != "":
			await _shots(g, r)
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else ("3" if not r.fired.has("ebb") else "E"))
			print("SIM t=%4d part=%s fwd=%d/%d left=%d wave=%d column=%d swarm=%d keep=%s isl=%d lw=%d bat=%d nests=%s ebb=%s dry=%s gold=%d" % [
				g.clock, part, int(r.counters.get("fwd_killed", 0)), int(r.counters.get("fwd_n", 0)), int(r.counters.get("fwd_left", 0)),
				int(r.counters.get("wave_n", 0)), pilot._n(g, r, "column"), pilot._n(g, r, "swarm"), pilot._hp(r, "keep"), r.tagged("isl_ground").size(),
				r.tagged("lw").size(), r.tagged("bat_swarm").size(), pilot._left(g, r, "nests"), pilot._left(g, r, "ebb"), pilot._left(g, r, "dry"),
				int(g.players[g.human]["gold"])])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part (docs/shots/d10_jungle/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "fog": g.clock > 20.0, "raid": f.call("raid_1", 14.0), "balloon": g.clock > 40.0 and not r.fired.has("part2"),
		"reclaim": f.call("reclaim_on", 20.0), "lift": f.call("part2", 1.0), "nest": f.call("part2", 40.0), "wave": f.call("wave_2_go", 16.0),
		"toad": f.call("toad_say", 1.0), "lured": f.call("lured_say", 2.0), "west": f.call("west_seen", 1.0), "island": f.call("part3", 30.0),
		"last": f.call("lw_go", 25.0), "smell": f.call("smell_go", 10.0), "ebb": f.call("ebb", 3.0), "s_attack": g.clock > 400.0 and side == "swarm"}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start", "fog":
				at = pilot._mid(r, "col_start") + Vector2(-8 * Defs.TILE, 0)
			"raid", "wave", "lured", "smell", "s_attack":
				at = pilot._mid(r, "killground")
			"reclaim":
				at = pilot._mid(r, "battery")
			"balloon", "lift":
				var b: Array = r.tagged("inacio")
				at = b[0].position if not b.is_empty() else pilot._mid(r, "lookout")
			"nest", "toad":
				var mo := pilot._nearest(r, "fwd", pilot._mid(r, "m1"))
				at = mo.position if mo else pilot._mid(r, "m1")
			"west":
				at = pilot._mid(r, "m4")
			"island", "ebb":
				at = pilot._mid(r, "isl_ruins")
			"last":
				at = pilot._mid(r, "isl_w")
		if at == Vector2.INF:
			at = pilot._mid(r, "obidos_mid")
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s_%s.jpg" % [shots, _shot_n, side, k], 0.85)
		print("SIM shot %s" % k)


## The progress as if everything up to d09 was won (with these flags); GROWN: d11 won too (the city first).
static func progress_for(fst: String, f_b01: Dictionary, f_a03: Dictionary, f_d05: Dictionary, f_d06: Dictionary, f_d08: Dictionary,
		dif := "normal", broken := false) -> Dictionary:
	var p := {"reached": ["d10_jungle"], "done": {"p01_leaf": {"won_by": "crown", "flags": {"families": "save"}}}, "difficulty": dif}
	p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": f_b01}
	p["done"]["a03_plateau"] = {"won_by": "party", "side": "party", "flags": f_a03}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
	p["done"]["d05_aldeia"] = {"won_by": "crown", "side": "crown", "flags": f_d05}
	p["done"]["d06_queen"] = {"won_by": "brood", "side": "brood", "flags": f_d06}
	p["done"]["d07_spring"] = {"won_by": "guild", "side": "guild", "flags": {"spring": "running", "honest": "some"}}
	p["done"]["d08_rivers"] = {"won_by": "swarm" if broken else "barra", "side": "swarm" if broken else "barra", "flags": f_d08}
	p["done"]["d09_crossroads"] = {"won_by": "crown", "side": "crown", "flags": {"first": fst, "fort": "held", "sertao": "many"}}
	if fst == "clockwork":
		p["done"]["d11_siege"] = {"won_by": "crown", "side": "crown", "flags": {"siege": "close", "jakob": "alive"}}
	return p
