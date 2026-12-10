extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/b01_specimen.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays the Naturalist's prologue, "Specimen One", AS THE BROOD (docs/campaign_b01_build.md: the prologue flip), with a
## simple Brood player bot against the rival pack (the Brood computer, Easy) and the scripted station, and prints every
## minute how it goes: the step of the teaching strip, the pack, the rival pack, the station, the eggs, the people saved.
## A balance check: a player who plays the strip wins in a sensible time; the rival pack is a real fight (it costs the
## player creatures); a player who does nothing does not win (the rival comes for the Old Mother, or nothing happens).
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_b01.gd [-- active] [eggs=left|taken] [until=<s>]
##        [rival=easy|normal|hard] [raid] (raid: waves at the rival Mother first)
##        [rush] (rush: go for her as soon as the strip allows, with the starting pack) [speed=<x>]
##        [shots=<dir>] (pictures of the steps; needs a window: xvfb-run, not --headless)
var main: Node
var until := 2400.0
var active := false
var rival_level := ""
var diff := ""             # (campaign-fixes-1121) "diff=easy|normal|hard": the campaign's difficulty for the run (the rival's cap and level)
var _kept_progress := ""
var raid := false          # ("raid": waves at the rival Mother first, the Sire kept home)
var eggs := "left"
var shots := ""
var _shot_n := 0
var _shot_done := {}
var _hits := {}
var _killers := {}
var _dead_seen := {}
var _raid := false        # (a wave out at the rival's den)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		if a == "rush":
			pilot.rush = true
		if a == "raid":
			raid = true
		if a.begins_with("until="):
			until = float(a.substr(6))
		if a.begins_with("rival="):
			rival_level = a.substr(6)
		if a.begins_with("diff="):
			diff = a.substr(5)
		if a.begins_with("eggs="):
			eggs = a.substr(5)
		if a.begins_with("shots="):
			shots = a.substr(6)
		if a.begins_with("speed="):
			Engine.time_scale = float(a.substr(6))
			Engine.max_physics_steps_per_frame = 32
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	if diff != "":
		if FileAccess.file_exists(Campaign.PROGRESS):
			_kept_progress = FileAccess.get_file_as_string(Campaign.PROGRESS)
		Campaign.set_difficulty(diff)
	var cfg := Campaign.make_cfg("b01_specimen", "solo")
	print("SIM diff=%s rival=%s cap=%s" % [Campaign.difficulty(), cfg["slots"][1]["who"], str(Campaign.mission("b01_specimen")["teams"][1].get("supply_cap"))])
	if rival_level != "":
		cfg["slots"][1]["who"] = rival_level        # (the rival computer's level: easy as written, "rival=normal" to try)
	main.start(cfg)
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 2.0
	var me := r.team_index("sire")
	var rv := r.team_index("rival")
	var made := 0
	var seen := {}
	while g.clock < until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if not r.choice_open.is_empty() and String(r.choice_open["id"]) == "eggs":
			r.choose("eggs", eggs)
		for u in g.units:
			if u.team == me and not seen.has(u.get_instance_id()):
				seen[u.get_instance_id()] = u
				made += 1
		if int(g.clock * 30.0) % 15 == 0:
			for id in seen:
				var su = seen[id]
				if not _dead_seen.has(id) and (not is_instance_valid(su) or su.dead):
					_dead_seen[id] = true
					var why: String = su.last_hit_by if is_instance_valid(su) else "?"
					_killers[why] = int(_killers.get(why, 0)) + 1
		var sl: Array = r.tagged("sire")
		if not sl.is_empty() and sl[0].last_hit_by != "":
			_hits[sl[0].last_hit_by] = int(_hits.get(sl[0].last_hit_by, 0)) + 1
			sl[0].last_hit_by = ""
		if active and g.clock >= think:
			think = g.clock + 1.0
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if shots != "":
			await _shots(g, r)
		if g.clock >= next:
			next += 60.0
			var step := "root"
			for o in ["root", "lay", "roar", "nest", "gate", "home"]:
				if r.obj.get(o, "") == "active":
					step = o
			var sire: Array = r.tagged("sire")
			print("SIM t=%4d %-5s step=%-5s hunters=%2d pack=%2d raptors=%2d grubs=%d turtles=%d food=%4d supply=%d/%d | rival=%2d rival_army=%2d | station=%2d garrison=%2d folk=%2d | eggs=%d jars=%d saved=%d/%d heroes=%d | sire=%s mother=%s" % [g.clock, pilot._state, step, r.count({"team": "hunters"}),
				pilot._army(g, me).size(), r.count({"team": "sire", "kind": "raptor"}), r.count({"team": "sire", "kind": "grub"}), r.count({"team": "sire", "kind": "mound_turtle"}),
				int(g.players[me]["gold"]), g.supply_used(me), int(g.players[me]["cap"]),
				r.count({"team": "rival"}), pilot._army(g, rv).size(), r.count({"team": "station"}), r.count({"team": "garrison"}), r.tagged("folk").size(),
				int(r.counters.get("eggs", 0)), int(r.counters.get("jars", 0)), int(r.counters.get("saved", 0)), int(r.counters.get("people", 0)), int(r.counters.get("heroes", 0)),
				(("rooted" if BroodNew.rooted(sire[0]) else "up") + " %d" % sire[0].hp) if not sire.is_empty() else "DEAD", pilot._hp(r, "old_mother")])
	var lost := made - g.units.filter(func(u): return not u.dead and u.team == me).size()
	print("SIM end t=%d over=%s winner=%s went=%s rebuilds=%d flags=%s" % [g.clock, g.over, r.winner_side, ("%d" % pilot._go_t) if pilot._go_t >= 0.0 else "-", pilot._rebuilds, r.flags])
	print("SIM player creatures made=%d lost=%d (some lost to sacrifice/morph count as lost) rival alive=%d rival_mother=%s" % [made, lost, r.count({"team": "rival"}), pilot._hp(r, "rival_mother")])
	print("SIM objectives %s" % r.obj)
	for h in ["sire", "old_mother"]:
		var hs: Array = r.tagged(h, false)
		if not hs.is_empty() and is_instance_valid(hs[0]) and hs[0].dead:
			print("SIM %s died at cell %s (state %s)" % [h, g.cell_of(hs[0].position), pilot._state])
	print("SIM the Sire was hit by (kind, samples) %s" % _hits)
	print("SIM the pack's dead, by the last hit's kind %s" % _killers)
	if diff != "":
		if _kept_progress != "":
			var kf := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
			kf.store_string(_kept_progress)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.PROGRESS))
	quit()


## Pictures of the steps (with a window): the den, the Sire rooted, the pack out, the roar, the Sire by her pen, the
## clutch, the pen broken, the way home, home.
func _shots(g: Game, r: MissionRun) -> void:
	var f := func(t: String, d: float) -> bool: return r.fired.has(t) and g.clock > float(r.fired.get(t, 0)) + d
	var want := {"den": g.clock > 3.0, "rooted": f.call("rooted_1", 3.0), "roar": f.call("roar_heard", 2.0),
		"breakin": f.call("turn", 6.0), "nest": f.call("sire_rooted", 4.0), "clutch": f.call("eggs", 50.0),
		"broken": f.call("broken", 3.0), "fire": f.call("broken", 20.0), "home": f.call("home", 1.0)}
	var where := {"den": "den", "rooted": "den", "roar": "edge", "breakin": "nest_wide", "nest": "nest", "clutch": "pen",
		"broken": "pen", "fire": "yard", "home": "den"}
	for k in want:
		if want[k] and not _shot_done.has(k):
			_shot_done[k] = true
			g.camera.position = r.area_rect(where[k]).get_center()
			for i in 4:
				await process_frame
			var img := root.get_viewport().get_texture().get_image()
			_shot_n += 1
			img.save_jpg("%s/%d_%s.jpg" % [shots, _shot_n, k], 0.85)
			print("SIM shot %s" % k)

