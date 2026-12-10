extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d02_exodus.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Exodus" (docs/campaign_d02_build.md) from either side with a simple bot and prints, every 30
## seconds, how it goes: the part, the carts loaded, on the road, taken and out, the guild's men, the commissary's,
## the machine's, Hollweg's health, the clocks. A balance check (the owner's three rules: NO WAITING is measured):
## the guild's player who plays it gets Hollweg onto the last barge at EASY, NORMAL and HARD with most of the families;
## a player who does nothing loses (the families never loaded, or Hollweg left on the jetty); the commissary's player
## who plays it takes Hollweg alive. At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d02.gd -- [active] [side=exodus|commissary]
##        [diff=easy|normal|hard] [bells=quiet|rung] [saved=few|some|many] [gate=pattern|people] [jakob=alive|lost]
##        [furth=strong|thin|fallen] [broken=kept|melted] [lost=0..] [until=<seconds>] [none] [save_at=<s>]
##        [shots=<dir>] (pictures of the parts; needs a window: xvfb-run, not --headless)
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1800.0
var active := false
var side := "exodus"
var diff := "normal"
var c01 := {"bells": "quiet", "saved": "some", "jakob": "alive", "cut": "no", "gate": "pattern"}
var a02 := {"stopwork": "fitted", "furth": "strong", "jakob": "alive"}
var a04 := {"broken": "kept", "lost_to_machine": 0, "stopworks": "found", "jakob": "alive"}
var no_flags := false
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a == "blob":
			pilot.blob = true
		elif a == "none":
			no_flags = true
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("jakob="):
			c01["jakob"] = a.substr(6)
		elif a.begins_with("lost="):
			a04["lost_to_machine"] = int(a.substr(5))
		elif a.contains("=") and not a.begins_with("save_at") and not a.begins_with("shots") and not a.begins_with("load"):
			var kv := a.split("=")
			if c01.has(kv[0]):
				c01[kv[0]] = kv[1]
			elif a02.has(kv[0]):
				a02[kv[0]] = kv[1]
			elif a04.has(kv[0]):
				a04[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d02_exodus"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if not no_flags:
		p["done"]["c01_thirteenth"] = {"won_by": "guild", "side": "guild", "flags": c01}
		var a02w := "machine" if String(a02["furth"]) == "fallen" else "guild"
		p["done"]["a02_furth"] = {"won_by": a02w, "side": a02w, "flags": a02}
		p["done"]["a04_visit"] = {"won_by": "visit", "side": "visit", "flags": a04}
		p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("d02_exodus", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM side=%s diff=%s c01=%s a02=%s a04=%s active=%s human=%d" % [side, diff, "none" if no_flags else str(c01), str(a02), str(a04), active, g.human])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if shots != "":
			await _shots(g, r)
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += 10.0 if (OS.get_cmdline_user_args().has("debug") and r.fired.has("part3")) else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else "3")
			if OS.get_cmdline_user_args().has("debug") and part == "1":
				for i in 7:
					var bu = pilot._barn_of.get(i, null)
					print("  barn %d loaded=%s unit=%s at %s" % [i + 1, r.fired.has("load_%d" % (i + 1)), bu.kind if bu else "-", str(g.cell_of(bu.position)) if bu else "-"])
			if OS.get_cmdline_user_args().has("debug") and part == "3":
				var foes: Array = g.units.filter(func(u): return not u.dead and (u.team == r.team_index("crown") or u.team == r.team_index("machine")))
				print("  idle now=%d foes=%s quiet=%s" % [int(float(r.a2.st["idle"].get("now", 0.0))), str(foes.map(func(u): return "%s%s%s" % [u.kind.substr(0, 4), str(g.cell_of(u.position)), u.order.substr(0, 3)])), r.fired.has("quiet")])
			var hw: Array = r.tagged("hollweg")
			var carts: Array = r.tagged("convoy").map(func(c): return "%s%s" % [str(g.cell_of(c.position)), "T" if c.team != r.team_index("families") else ""])
			print("SIM t=%4d part=%s loaded=%d/%d carts=%s taken=%d retaken=%d out=%d left=%d guild=%d crown=%d machine=%d hollweg=%s hp=%d riders=%s barge=%s" % [
				g.clock, part, int(r.counters.get("loaded", 0)), int(r.counters.get("carts_n", 0)), str(carts),
				int(r.counters.get("carts_taken", 0)), int(r.counters.get("retaken", 0)), int(r.counters.get("families_out", 0)),
				int(r.counters.get("families_left", 0)), pilot._men(g, r.team_index("guild")).size(), pilot._men(g, r.team_index("crown")).size(),
				pilot._men(g, r.team_index("machine")).size(), str(g.cell_of(hw[0].position)) if not hw.is_empty() else "-",
				int(hw[0].hp) if not hw.is_empty() else 0, pilot._left(g, r, "riders"), pilot._left(g, r, "last_barge")])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d02_exodus/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "load": f.call("load_1", 1.0) or f.call("load_2", 1.0),
		"bridge": f.call("part2", 12.0), "valley": f.call("part2", 45.0), "riders": f.call("riders2", 6.0),
		"taken": int(r.counters.get("carts_taken", 0)) >= 1, "landing": f.call("part3", 8.0), "bank": f.call("part3", 45.0),
		"aboard": f.call("aboard_won", 1.0), "captured": f.call("hollweg_taken", 1.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start", "load", "aboard", "captured", "landing":
				var hw: Array = r.tagged("hollweg")
				if not hw.is_empty():
					at = hw[0].position
			"bridge", "valley", "riders":
				var cs: Array = r.tagged("convoy").filter(func(c): return not c.dead)
				if not cs.is_empty():
					at = Vector2.ZERO
					for c in cs:
						at += c.position
					at /= cs.size()
			"taken":
				var ts: Array = r.tagged("carts").filter(func(c): return not c.dead and c.team == r.team_index("seized"))
				if not ts.is_empty():
					at = ts[0].position
			"bank":
				at = r.area_rect("brook_s").get_center()
		if at == Vector2.INF:
			at = r.area_rect("landing").get_center()
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s_%s.jpg" % [shots, _shot_n, side, k], 0.85)
		print("SIM shot %s" % k)
