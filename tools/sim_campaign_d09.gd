extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d09_crossroads.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's second crossing, "Between Two Fires" (docs/campaign_d09_build.md), as the Crown with a simple bot and prints,
## every 30 seconds, how it goes: the part, the army, the people (with the column, in the fort, alive), the raids, the
## siege, the night, the clocks. A balance check (the owner's three rules: NO WAITING is measured):
##   - the army's player who plays it marches the road as one body (the wagons behind the line, Tomasz in the middle so the
##     villagers follow him), fights each raid where it comes, splits the army between the two gates at the fort, answers
##     the choice (first=brood|clockwork, else the seed's pick), trains Guardsmen at the fort's Barracks with the pay chest
##     and holds the night's gate: it wins at EASY, NORMAL and HARD;
##   - a player who does nothing (`lazy`): the army stands on the road; the fort's clock runs out and the siege begins
##     without it; the magazine should go up (lost) or the villagers never come in (`sertao` few).
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d09.gd -- [active] [lazy] [diff=easy|normal|hard]
##        [first=brood|clockwork] [families=save|leave] [fields=left|burned] [spring=running|stopped] [brood_n=few|some|all]
##        [varenne=spared|executed] [until=<s>] [save_at=<s>] [shots=<dir>] [ignore_owls] [late=<s>]
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1500.0
var active := false
var lazy := false
var diff := "normal"
var first := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
var _saved_progress := ""
var _events := {}
var late := 0.0
var fl := {
	"p01_leaf": ["crown", {"families": "save"}],
	"a06_barricades": ["crown", {"varenne": "spared", "paris": "stood"}],
	"a07_council": ["crown", {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}],
	"d01_minas": ["crown", {"minas": "quiet", "gold": "some", "conspirator": "taken"}],
	"d06_queen": ["brood", {"brood_n": "some", "pieter": "alive", "lindqvist": "fled"}],
	"d05_aldeia": ["crown", {"fields": "left", "aldeia": "some", "forward": "rooted"}],
	"d07_spring": ["guild", {"spring": "running", "honest": "some"}],
	"d08_rivers": ["barra", {"lure": "burned", "barra": "held", "nazare": "some"}],
}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "lazy":
			lazy = true
		elif a.begins_with("late="):
			late = float(a.substr(5))      # (d09-owls: the player starts playing only then: a slower march, as a person's)
		elif a == "ignore_owls":
			pilot.ignore_owls = true      # (d09-owls: plays everything but never answers the owls)
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("first="):
			first = a.substr(6)
		elif a.begins_with("families="):
			fl["p01_leaf"][1]["families"] = a.substr(9)
		elif a.begins_with("fields="):
			fl["d05_aldeia"][1]["fields"] = a.substr(7)
		elif a.begins_with("spring="):
			fl["d07_spring"][1]["spring"] = a.substr(7)
		elif a.begins_with("brood_n="):
			fl["d06_queen"][1]["brood_n"] = a.substr(8)
		elif a.begins_with("varenne="):
			fl["a06_barricades"][1]["varenne"] = a.substr(8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d09_crossroads"], "done": {}, "difficulty": diff}
	for mid in fl:
		p["done"][mid] = {"won_by": fl[mid][0], "side": fl[mid][0], "flags": fl[mid][1]}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("d09_crossroads"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("d09_crossroads", "solo", "p1", false, ""))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM diff=%s first=%s active=%s lazy=%s flags=%s human=%d" % [diff, first, active, lazy, str(fl.values().map(func(x): return x[1])), g.human])
	var mag_hp := -1.0
	while g.clock < until and not g.over:
		await physics_frame
		# (d09-owls: the owls' flight and the magazine's hits, so the warning's time can be read)
		for tid in ["owls", "night_owls", "mag_gone", "relief", "lost_mag"]:
			var key := "%s@%.1f" % [tid, float(r.fired.get(tid, -1.0))]
			if r.fired.has(tid) and not _events.has(key):
				_events[key] = true
				print("SIM event %s t=%.1f" % [tid, float(r.fired[tid])])
		var mags: Array = r.tagged("magazine")
		var mh: float = mags[0].hp if not mags.is_empty() else 0.0
		if mag_hp >= 0.0 and mh < mag_hp - 0.5:
			print("SIM magazine hit t=%.1f hp=%d" % [g.clock, int(mh)])
		mag_hp = mh
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if shots != "":
			await _shots(g, r)
		if active and not lazy and g.clock >= think and g.clock >= late:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if first != "" and not r.choice_open.is_empty() and String(r.choice_open.get("id", "")) == "first":
			r.choose("first", first)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			print("SIM t=%4d part=%s army=%d hp=%d people=%d/%d column=%d fort=%d creatures=%d machines=%d siege_left=%d wagons=%d magazine=%s fort=%s siege=%s dawn=%s gold=%d first=%s" % [
				g.clock, part, pilot._army(g, r).size(), pilot._army_hp(g, r), r.tagged("people").size(), int(r.counters.get("people_n", 0)), r.tagged("column").size(),
				int(r.counters.get("in_fort", 0)), pilot._n(g, r, "creatures"), pilot._n(g, r, "automata"), int(r.counters.get("siege_left", 0)),
				r.tagged("wagons").size(), pilot._hp(r, "magazine"), pilot._left(g, r, "fort"), pilot._left(g, r, "siege"), pilot._left(g, r, "dawn"),
				int(g.players[r.team_index("army")]["gold"]), str(r.flags.get("first", "-"))])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d09_crossroads/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "skies": f.call("skies", 9.0), "village": f.call("join_folk_v1", 2.0), "raid1": f.call("r1", 5.0),
		"machines": f.call("m1", 6.0), "owls": f.call("owls", 4.0), "raid3": f.call("r2", 5.0), "fort": f.call("part2", 4.0),
		"ford": f.call("ford_fight", 1.0), "siege": f.call("siege_c2", 8.0), "council": f.call("part3", 0.5), "choice": f.call("first_ask", 0.5),
		"night": f.call("night", 12.0), "night2": f.call("night", 75.0), "dawn": f.call("dawn", 2.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"skies":
				var sk: Array = r.tagged("sky_c") + r.tagged("sky_m")
				at = sk[0].position if not sk.is_empty() else pilot._mid(r, "sky_meet")
			"village":
				at = pilot._mid(r, "riacho")
			"raid1":
				at = pilot._mid(r, "riacho")
			"machines", "owls":
				at = pilot._mid(r, "lagoa")
			"raid3":
				at = pilot._mid(r, "road_west")
			"fort", "siege", "council", "choice", "dawn":
				at = pilot._mid(r, "fort") + Vector2(2 * Defs.TILE, 0)
			"ford":
				at = pilot._mid(r, "ford_east")
			"night", "night2":
				at = pilot._mid(r, "north_gate") if str(r.flags.get("first", "")) == "clockwork" else pilot._mid(r, "south_gate")
		if at == Vector2.INF:
			var men := pilot._army(g, r)
			at = men[0].position if not men.is_empty() else pilot._mid(r, "road_start")
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s.jpg" % [shots, _shot_n, k], 0.85)
		print("SIM shot %s" % k)
