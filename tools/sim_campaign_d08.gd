extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/d08_rivers.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 2's "Down the Rivers" (docs/campaign_d08_build.md) from either side with a simple bot and prints, every 30
## seconds, how it goes: the part, Nazaré's people away, the wave, the forward Mothers, the Barra's men and buildings,
## the swarm's creatures, the clocks. A balance check (the owner's three rules: NO WAITING is measured): the Barra's
## player who plays it takes the column up to Nazaré, sends each group to the canoes, comes home, holds the lower town
## and the west gate with the garrison, trains Musketeers, mends the palisade, sends the Dragoons after a walking
## forward Mother, and picks the lure book's choice (`lure=used` or the default: burned); a player who does nothing
## loses (the bluff broken) or holds by luck; the swarm's player lays Raptors, catches Nazaré's people, roots its second
## Mother opposite the Barra and goes for the guns and the church.
## At the end: the mission's longest stretch with nothing to do (target under 45 s).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_d08.gd -- [active] [side=barra|swarm]
##        [diff=easy|normal|hard] [lure=burned|used] [saved=few|some|many] [map=drawn|withheld] [brood_n=few|some|all]
##        [clutch=saved|burned] [book=left|taken] [nohunt] [low=<n>] [until=<s>] [save_at=<s>] [shots=<dir>]
##   low=n: every n-th of the Barra's men stands in the lower town (3: a third, the default; 2: half)
##   nohunt: the Barra's player never sends the Dragoons over the water after a forward Mother
## The earlier missions' flags are written into the progress file for the run (and the player's own progress put back).
var main: Node
var until := 1800.0
var active := false
var side := "barra"
var diff := "normal"
var lure := "burned"
var b01 := {"clutch": "saved", "eggs": "left", "pieter": "alive", "rival": "standing", "teles": "quiet", "saved": "some"}
var a03 := {"map": "drawn", "party": "some", "survey": "full", "linnea": "seen", "sire_way": "east"}
var d06 := {"brood_n": "some", "brood_n_n": 4, "pieter": "alive", "lindqvist": "fled", "book": "left", "queen": "grown"}
var _saved_progress := ""
var shots := ""
var _shot_n := 0
var _shot_done := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "nohunt":
			pilot.nohunt = true
		elif a.begins_with("low="):
			pilot.low = int(a.substr(4))
		elif a.begins_with("shots="):
			shots = a.substr(6)
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("lure="):
			lure = a.substr(5)
		elif a.begins_with("saved="):
			b01["saved"] = a.substr(6)
		elif a.begins_with("clutch="):
			b01["clutch"] = a.substr(7)
		elif a.begins_with("map="):
			a03["map"] = a.substr(4)
		elif a.begins_with("brood_n="):
			d06["brood_n"] = a.substr(8)
		elif a.begins_with("book="):
			d06["book"] = a.substr(5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["d08_rivers"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": b01}
	p["done"]["a03_plateau"] = {"won_by": "party", "side": "party", "flags": a03}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
	p["done"]["d03_fazenda"] = {"won_by": "stock", "side": "stock", "flags": {"hidden": "some", "hidden_n": 4, "storm": "hatched", "pieter": "alive"}}
	p["done"]["d06_queen"] = {"won_by": "brood", "side": "brood", "flags": d06}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var probs := Campaign.problems(Campaign.mission("d08_rivers"))
	if not probs.is_empty():
		print("SIM PROBLEMS ", probs)
	main.start(Campaign.make_cfg("d08_rivers", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	print("SIM side=%s diff=%s lure=%s b01=%s a03=%s d06=%s active=%s human=%d" % [side, diff, lure, str(b01), str(a03), str(d06), active, g.human])
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
			pilot._spot = {}
		if shots != "":
			await _shots(g, r)
		# the lure book's choice: the sim's answer as soon as the panel asks
		if active and side == "barra" and r.fired.has("the_choice") and not r.flags.has("lure") and not pilot._spot.has("chose"):
			pilot._spot["chose"] = true
			pilot._choose(r, "lure", lure)
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += float(OS.get_environment("SIMSTEP")) if OS.get_environment("SIMSTEP") != "" else 30.0
			var part := "1" if not r.fired.has("part2") else ("2" if not r.fired.has("part3") else ("3" if not r.fired.has("dawn") else "D"))
			print("SIM t=%4d part=%s out=%d/%d called=%d wave=%d fwd(k/r)=%d/%d barra=%d swarm=%d hall=%s church=%s quarters=%d walls=%d guns=%d great=%d nazare=%s dawn=%s floods=%s gold=%d" % [
				g.clock, part, int(r.counters.get("out_n", 0)), int(r.counters.get("vill_n", 0)), int(r.counters.get("called", 0)),
				int(r.counters.get("wave_n", 0)), int(r.counters.get("fwd_killed", 0)), int(r.counters.get("fwd_rooted", 0)),
				pilot._n(g, r, "barra"), pilot._n(g, r, "swarm"), pilot._hp(r, "hall"), pilot._hp(r, "church"), r.tagged("quarters").size(),
				r.tagged("palisade").size(), r.tagged("guns").size(), r.tagged("great").size(), pilot._left(g, r, "nazare"), pilot._left(g, r, "dawn"),
				pilot._left(g, r, "floods"), int(g.players[g.human]["gold"])])
			if OS.get_cmdline_user_args().has("debug"):
				for u in r.tagged("riders"):
					print("   rider %s %s order=%s hp=%d" % [u.kind, g.cell_of(u.position), u.order, u.hp])
				for tg in ["great", "fwd_m", "fwd_s", "waves"]:
					for u in r.tagged(tg):
						print("   %s %s %s order=%s hp=%d rooted=%s" % [tg, u.kind, g.cell_of(u.position), u.order, u.hp, BroodNew.rooted(u)])
	var idle: Dictionary = r.longest_idle()
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	print("SIM longest_idle %d s (from %d s)%s" % [int(idle.get("secs", 0.0)), int(idle.get("from", 0.0)), "" if float(idle.get("secs", 0.0)) < 45.0 else "  OVER 45 s"])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()


## CHECK THE FEEL: pictures of each part, the camera on what matters then (docs/shots/d08_rivers/).
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(id: String, after: float) -> bool: return r.fired.has(id) and g.clock > float(r.fired.get(id, 0)) + after
	var want := {"start": g.clock > 3.0, "trail": g.clock > 30.0, "nazare": f.call("call_g_chapel", 3.0), "raid": f.call("raid_1", 12.0),
		"canoes": f.call("first_out", 2.0), "rooted": f.call("rooted_n", 4.0), "part2": f.call("part2", 3.0), "fwd": f.call("fwd_m_walk", 20.0),
		"wave1": f.call("wave_1_go", 18.0), "wave3": f.call("wave_3_go", 20.0), "fwd_root": f.call("fwd_s_root", 3.0),
		"choice": f.call("the_choice", 2.0), "night": f.call("great", 6.0), "lured": f.call("lured_say", 4.0),
		"great": f.call("great_go", 20.0), "dawn": f.call("dawn", 3.0), "s_root": f.call("s_rooted", 2.0), "s_attack": g.clock > 420.0 and side == "swarm"}
	for k in want:
		if not want[k] or _shot_done.has(k):
			continue
		_shot_done[k] = true
		var at := Vector2.INF
		match k:
			"start":
				at = pilot._mid(r, "col_start")
			"trail":
				var v: Array = r.tagged("valadares")
				if not v.is_empty():
					at = v[0].position
			"nazare", "canoes", "raid":
				at = pilot._mid(r, "nazare")
			"rooted":
				at = pilot._mid(r, "fb_n") + Vector2(12 * Defs.TILE, 0)
			"part2", "wave1", "wave3", "great", "dawn", "s_attack":
				at = pilot._mid(r, "s_e") + Vector2(4 * Defs.TILE, 0)
			"fwd":
				var m: Array = r.tagged("fwd_m")
				at = m[0].position if not m.is_empty() else pilot._mid(r, "fb_m")
			"fwd_root", "s_root":
				at = pilot._mid(r, "fb_s")
			"choice", "night", "lured":
				at = pilot._mid(r, "far_point")
		if at == Vector2.INF:
			at = pilot._mid(r, "bluff_mid")
		g.camera.position = at
		for i in 4:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		_shot_n += 1
		img.save_jpg("%s/%d_%s_%s.jpg" % [shots, _shot_n, side, k], 0.85)
		print("SIM shot %s" % k)
