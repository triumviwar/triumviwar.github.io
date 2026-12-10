extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/e01_brazil.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 3's "Brazil After the Fires" (docs/campaign_e01_build.md) as the army of Brazil with a simple bot and
## prints, every 30 seconds, how it goes: the part, the army, the people walking / aboard, the danger on the map, the
## clocks. A balance check (THE THREE RULES' NO WAITING is measured: the longest stretch with nothing new):
##   - `careful` (the default player): the line and the guns at the ford, then down the road with the people (the line
##     between them and the forest, the riders on whatever comes near them), the DRUMMER walked to the group that lags
##     most, then the bluff; Musketeers at the harbour's Barracks. Should win at every difficulty, most aboard;
##   - `late`: holds the ford a minute after the front breaks and never moves the Drummer: fewer aboard;
##   - `passive`: never gives an order: the people walk alone at a walk and the danger catches them: LOST (too few).
##   - `side=fire`: the fire played (the mirror) by a bot that sends everything at the people on the road.
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_e01.gd -- [careful|late|passive] [side=fire]
##        [diff=easy|normal|hard|brutal] [first=brood|clockwork] [jungle=thin] [siege=close] [fields=burned] [barra=burned]
##        [families=leave] [colonists=fought] [until=<s>] [save_at=<s>] [shots=<dir>]
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1100.0
var side := ""
var diff := "normal"
var shots := ""
var _shot_n := 0
var _shot_done := {}
var _saved_progress := ""
var fl := {
	"p01_leaf": ["crown", {"families": "save"}],
	"d04_concordia": ["guild", {"colonists": "parley"}],
	"d05_aldeia": ["crown", {"fields": "left"}],
	"d07_spring": ["guild", {"spring": "running", "honest": "some"}],
	"d08_rivers": ["barra", {"barra": "held", "nazare": "some", "lure": "burned"}],
	"d09_crossroads": ["crown", {"first": "brood", "fort": "held", "sertao": "some"}],
	"d10_jungle": ["crown", {"jungle": "held", "island": "burned", "inacio": "joined"}],
	"d11_siege": ["crown", {"siege": "held_off"}],
}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["careful", "late", "passive"]:
			pilot.mode = a
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("first="):
			fl["d09_crossroads"][1]["first"] = a.substr(6)
		elif a.begins_with("jungle="):
			fl["d10_jungle"][1]["jungle"] = a.substr(7)
		elif a.begins_with("siege="):
			fl["d11_siege"][1]["siege"] = a.substr(6)
		elif a.begins_with("fields="):
			fl["d05_aldeia"][1]["fields"] = a.substr(7)
		elif a.begins_with("barra="):
			fl["d08_rivers"][1]["barra"] = a.substr(6)
		elif a.begins_with("families="):
			fl["p01_leaf"][1]["families"] = a.substr(9)
		elif a.begins_with("colonists="):
			fl["d04_concordia"][1]["colonists"] = a.substr(10)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["e01_brazil"], "done": {}, "difficulty": diff}
	for mid in fl:
		p["done"][mid] = {"won_by": fl[mid][0], "side": fl[mid][0], "flags": fl[mid][1]}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("e01_brazil"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("e01_brazil", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM mode=%s side=%s diff=%s version=%s map=%s human=%d people=%d" % [pilot.mode, side, diff, str(r.flags.get("version", "-")), g.map_id, g.human,
		r.tagged("people").size()])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if shots != "":
			await _shots(g, r)
		if pilot.mode != "passive" and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			print("SIM t=%4d part=%s army=%d hp=%d people=%d g1=%d g2=%d g3=%d aboard=%d/%d fire=%d front=%s ships=%s gold=%d fort=%s" % [
				g.clock, part, pilot._team(g, r, "column").size(), pilot._team_hp(g, r, "column"), pilot._alive(r, "people"), pilot._alive(r, "g1"), pilot._alive(r, "g2"),
				pilot._alive(r, "g3"), int(r.counters.get("aboard", 0)), int(r.counters.get("people_n", 0)), pilot._team(g, r, "fire").size(),
				pilot._left(g, r, "front"), pilot._left(g, r, "ships"), int(g.players[r.team_index("column")]["gold"]), pilot._hp(r, "harbour_fort")])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part (docs/shots/e01_brazil/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 4.0, "fall": g.clock > 30.0, "ford": f.call("fwave_1", 14.0), "ford2": f.call("fwave_3", 12.0),
		"break": f.call("part2", 6.0), "drum": f.call("drum_say", 2.0), "raid": f.call("raid_1", 8.0), "road": f.call("part2", 70.0),
		"port": f.call("part3", 4.0), "assault": f.call("assault_1", 25.0), "quay": f.call("part3", 60.0), "sail": f.call("sail", 2.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start", "ford", "ford2":
				at = pilot._mid(r, "ford")
			"fall":
				at = pilot._mid(r, "ford_far")
			"break", "drum", "raid", "road":
				var l := pilot._laggard(r)
				at = l if l != Vector2.INF else pilot._mid(r, "r3")
			"port", "assault":
				at = pilot._mid(r, "bluff_front")
			"quay", "sail":
				at = pilot._mid(r, "quay")
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s.jpg" % [shots, _shot_n, k], 0.85)
		print("SIM shot %s" % k)
