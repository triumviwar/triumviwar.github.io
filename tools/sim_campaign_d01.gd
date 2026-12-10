extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d01_minas.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "The Gold of Vila Rica" (docs/campaign_d01_build.md) with a simple bot and prints, every 30 seconds,
## how it goes: the part, the town's temper, the quarters calmed, the armouries closed, the agitators, the rising, the
## gold carts on the road and at the coast, Ramos, Tomasz's health. A balance check (the owner's three rules: NO WAITING
## is measured): the player who plays it holds Vila Rica at EASY, NORMAL and HARD; a player who does nothing loses (the
## town rises). At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d01.gd -- [active] [diff=easy|normal|hard]
##        [families=save|leave] [lyon=calm|sullen|risen] [varenne=spared|executed] [rome=few|some|all] [careless]
##        [noledges] [until=<seconds>] [save_at=<s>] [shots=<dir>] (pictures; needs a window: xvfb-run) [debug]
##   careless: Tomasz never goes to the churchyards (the bot fights and searches only)
##   noledges: in Part 3 nobody climbs the ledges (every man escorts the carts)
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 2400.0
var active := false
var diff := "normal"
var p01 := {"families": "save"}
var a01 := {"lyon": "calm", "printer": "taken"}
var a06 := {"varenne": "spared", "paris": "stood"}
var a07 := {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "careless":
			pilot.careless = true
		elif a == "noledges":
			pilot.noledges = true
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.contains("=") and not a.begins_with("save_at") and not a.begins_with("load"):
			var kv := a.split("=")
			for d in [p01, a01, a06, a07]:
				if d.has(kv[0]):
					d[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d01_minas"], "done": {}, "difficulty": diff}
	p["done"]["p01_leaf"] = {"won_by": "crown", "side": "crown", "flags": p01}
	p["done"]["a01_presses"] = {"won_by": "crown" if a01["lyon"] != "risen" else "assembly", "side": "crown", "flags": a01}
	p["done"]["a06_barricades"] = {"won_by": "crown", "side": "crown", "flags": a06}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": a07}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("d01_minas", "solo", "p1", false, ""))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM diff=%s p01=%s a01=%s a06=%s a07=%s active=%s careless=%s noledges=%s" % [diff, p01, a01, a06, a07, active, pilot.careless, pilot.noledges])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if paused:
			paused = false
		if shots != "":
			await _shots(g, r)
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += 30.0
			var part := "1" if not r.fired.has("signal") else ("2" if not r.fired.has("part3") else "3")
			var tz: Array = r.tagged("tomasz")
			var gt := r.team_index("garrison")
			print("SIM t=%4d part=%s gold=%d powder=%d temper=%d/%d calmed=%d closed=%d runners=%d rising=%d miners_home=%d carts=%d out=%d lost=%d taken=%d ledge=%d ramos=%s garrison=%d tomasz=%s hp=%d clocks=%s" % [
				g.clock, part, int(g.players[gt]["gold"]), int(g.players[gt].get("res2", 0)), int(r.counters.get("temper", 0)), int(r.counters.get("temper_top", 0)),
				int(r.counters.get("calmed", 0)), int(r.counters.get("closed", 0)), r.tagged("runner").size(), int(r.counters.get("rising_left", 0)),
				int(r.counters.get("miners_home", 0)), r.tagged("carts").size(), int(r.counters.get("gold_out", 0)), int(r.counters.get("gold_lost", 0)),
				int(r.counters.get("carts_taken", 0)), int(r.counters.get("ledge_left", 0)), "taken" if r.captured.has("ramos") else str(r.tagged("ramos").size()),
				pilot._men(g, gt).size(), str(g.cell_of(tz[0].position)) if not tz.is_empty() else "-", int(tz[0].hp) if not tz.is_empty() else 0, pilot._clocks(g, r)])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM fired ", ["printer_shown", "researched", "calm_all", "closed_all", "signal_soon", "risen", "signal", "band_p", "miners_home", "rising_broken",
		"part3", "ledges_clear", "cart_go", "ambush", "ramos_taken", "ramos_run", "ramos_fled", "road_done", "won", "foundry_lost", "gold_zero"].map(
		func(k): return "%s@%d" % [k, int(r.fired[k])] if r.fired.has(k) else k + "-"))
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d01_minas/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "calm": f.call("calm_pilar", 0.5) or f.call("calm_carmo", 0.5), "found": f.call("first_found", 1.0),
		"runner": f.call("first_runner", 1.0), "signal": f.call("signal", 3.0), "stairs": f.call("band_r", 30.0), "miners": f.call("miners_home", 2.0),
		"ridge": f.call("band_p", 20.0), "dawn": f.call("part3", 3.0), "gorge": f.call("ambush", 4.0), "ramos": f.call("ramos_taken", 0.5) or f.call("ramos_run", 2.0),
		"won": f.call("won", 1.0)}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := r.area_rect("praca").get_center()
		match k:
			"start":
				at = r.area_rect("praca").get_center() + Vector2(0, 160)
			"calm":
				var tz: Array = r.tagged("tomasz")
				if not tz.is_empty():
					at = tz[0].position
			"found":
				var fb: Array = r.tagged("armouries").filter(func(b): return not b.dead and not b.spared)
				if not fb.is_empty():
					at = fb[0].center()
			"runner":
				var rn: Array = r.tagged("runner").filter(func(u): return not u.dead)
				if not rn.is_empty():
					at = rn[0].position
			"stairs":
				at = r.area_rect("sq_s").get_center()
			"miners":
				at = r.area_rect("adro_rosario").get_center()
			"ridge":
				at = r.area_rect("ridge_w").get_center()
			"dawn":
				at = r.area_rect("foundry_door").get_center() + Vector2(0, 100)
			"gorge", "ramos":
				at = r.area_rect("gorge_mid").get_center() + Vector2(-80, 0)
			"won":
				at = r.area_rect("gorge_e").get_center()
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s.jpg" % [shots, _shot_n, k], 0.85)
		print("SIM shot %s" % k)
