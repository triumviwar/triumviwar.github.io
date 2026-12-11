extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a02b_refugee_road.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Refugee Road" (docs/campaign_a02b_refugee_road_build.md) from either side with the mission's pilot
## and prints, every 30 s, how it goes: the part, the guild's soldiers, the people (on the road, safe, kept, needed),
## the machine's, the copies standing, the dig clock. A balance check: the guild played well wins on every version; a
## guild that does nothing loses the people; the machine played can break the column.
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a02b.gd -- [active] [side=guild|machine]
##        [bells=rung|quiet] [saved=few|some|many] [jakob=alive|lost] [cut=yes|no]
##        [diff=easy|normal|hard] [until=<seconds>] [save_at=<seconds>]
## c01's flags are written into the progress file for the run (gate always people: this branch's own), and the player's
## own progress put back after.
var main: Node
var active := false
var side := "guild"
var diff := "normal"
var c01 := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "people"}
var _saved_progress := ""
var trace := false
const MID := "a02b_refugee_road"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "trace":
			trace = true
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
	var p := {"reached": [MID], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	p["done"]["c01_thirteenth"] = {"won_by": "guild", "side": "guild", "flags": c01}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _trace(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var mt := r.team_index("machine")
	var ppl: Array = r.tagged("people")
	var c := pilot._middle(ppl)
	var army: Array = pilot._army(g, gt)
	var dsum := 0.0
	var wsum := 0.0
	for u in army:
		dsum += u.position.distance_to(c) / Defs.TILE
		wsum += u.wind
	var near := 0
	for u in g.units:
		if not u.dead and u.team == mt:
			for p in ppl:
				if u.position.distance_to(p.position) < 8 * Defs.TILE:
					near += 1
					break
	var cart: Array = r.tagged("spring_cart")
	var cp: Vector2 = cart[0].position if not cart.is_empty() else Vector2.ZERO
	var on_cart := 0
	for u in army:
		if u.position.distance_to(cp) < 6 * Defs.TILE:
			on_cart += 1
	print("TRACE cart at %s, %d of the escort on its plates" % [g.cell_of(cp), on_cart])
	print("TRACE t=%d people=%d at %s escort=%d dist=%.1f wind=%.2f foes_near=%d machine=%d" % [g.clock, ppl.size(), g.cell_of(c), army.size(),
		dsum / maxf(1, army.size()), wsum / maxf(1, army.size()), near, r.count({"team": "machine"})])


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg(MID, "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 2.0
	var tnext := 0.0
	var gt := r.team_index("guild")
	var mt := r.team_index("machine")
	print("SIM side=%s diff=%s c01=%s active=%s version=%s" % [side, diff, str(c01), active, r.flags.get("version", "")])
	while g.clock < pilot.until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 1.5
			if not r.choice_open.is_empty():
				r.choose(String(r.choice_open["id"]), String(r.choice_open.get("default", "")))
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if trace and g.clock >= tnext:
			tnext += 10.0
			_trace(g, r)
		if g.clock >= next:
			next += 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			var dig := ""
			if r.clocks.has("dig"):
				dig = "%ds" % int(float(r.clocks["dig"]) - g.clock)
			print("SIM t=%4d part=%s gsoldiers=%d people=%d woken=%d/%d safe=%d kept=%d need=%d machine=%d copies=%d army=%d dig=%s hollweg=%s" % [g.clock, part,
				pilot._army(g, gt).size(), r.count({"tag": "people"}), int(r.counters.get("woken", 0)), int(r.counters.get("groups_n", 0)),
				int(r.counters.get("safe", 0)), int(r.counters.get("kept", 0)), int(r.counters.get("need", 0)), r.count({"team": "machine"}),
				r.tagged("copies").size(), r.count({"team": "army"}), dig, "ok" if not r.tagged("hollweg").is_empty() else "DEAD"])
	print("SIM end t=%d over=%s winner=%s flags=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.obj])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()
