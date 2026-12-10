extends SceneTree
## campaign-watch (docs/campaign_watch.md): every mission with a pilot (scripts/campaign/pilots/<id>.gd) WATCHED, the
## computer playing the player's side, headless and fast. Checks: the match runs without script errors; the pilot plays
## (the computer has the side, its seconds counted); nothing is recorded (the campaign progress file, the mission's
## saves and checkpoints and the achievements file are the same after as before); TAKE CONTROL / LET THE COMPUTER PLAY
## switch Game.autopilot and the run's count; a run begun with WATCH never counts.
##   godot --headless --fixed-fps 30 --script res://tools/test_campaign_watch.gd -- [full] [only=<id>[,<id>]] [until=<s>]
##   [runs=<n>] [seed=<s>] (each mission watched n times with seeds s, s+1, ...)
##   (default: each mission 240 s of match time; `full`: each to its end, at most 2400 s, the win reported; `strict`
##   with full: a loss fails (the sims' bots are not certain winners: a lost run is worth a rerun before a look))
var main: Node
var until := 240.0
var full := false
var strict := false
var only: Array = []
var runs := 1          # (pilot-fixes: runs=<n> watches each mission n times, seeds seed, seed+1, ...)
var seed0 := 0         # (seed=<s>: the first run's match seed; 0 = a random one)
var _seed := 0
var trace := ""        # (trace=<tag>: print that tag's health every 15 s of a watched run)
var fails := 0
var results: Array = []
## Missions whose watched run is not expected to win yet (said, not failed): why.
const KNOWN := {
}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "strict":
			strict = true
		elif a == "full":
			full = true
			until = 2400.0
		elif a.begins_with("until="):
			until = float(a.substr(6))
		elif a.begins_with("runs="):
			runs = maxi(1, int(a.substr(5)))
		elif a.begins_with("trace="):
			trace = a.substr(6)
		elif a.begins_with("seed="):
			seed0 = int(a.substr(5))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("OK   " if ok else "FAIL ") + what)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_as_text() if f else ""


func _missions() -> Array:
	var out: Array = []
	var d := DirAccess.open("res://scripts/campaign/pilots")
	for f in d.get_files():
		if f.ends_with(".gd"):
			var mid := f.get_basename()
			if only.is_empty() or only.has(mid):
				out.append(mid)
	out.sort()
	return out


func _run() -> void:
	await process_frame
	var kept := _read(Campaign.PROGRESS)
	var ach_path := "user://achievements.json"
	var ach_before := _read(ach_path)
	# a campaign with every mission done once, flags as the canon would have them (none: the missions' defaults)
	Campaign.save_progress({"reached": [], "done": {}, "difficulty": "normal"})
	# ---- the hand-over in the match menu: a quick check on the prologue
	await _hand_over_check()
	for mid in _missions():
		for i in runs:
			_seed = (seed0 + i) if seed0 != 0 else 0
			await _watch(mid, ach_path)
	print("")
	for r in results:
		print("RESULT ", r)
	if _read(ach_path) != ach_before:
		_check(false, "the achievements file is the same as before")
	# the player's own progress back
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
	f.store_string(kept)
	f = null
	print("TEST campaign_watch %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	quit(0 if fails == 0 else 1)


func _start(mid: String, watch: bool) -> Game:
	var cfg := Campaign.make_cfg(mid, "solo", "p1", false)
	if watch:
		cfg["campaign"]["watch"] = true
	if _seed != 0 and watch:
		cfg["seed"] = _seed
		seed(_seed)
	main.start(cfg)
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	return g


func _hand_over_check() -> void:
	var g: Game = await _start("p01_leaf", false)
	var r: MissionRun = g.mission
	_check(not g.autopilot and r.counts(), "p01: a run you play counts")
	CampaignAutopilot.set_mine(g, true)
	_check(g.autopilot and r.autopilot and g.controlled_team() == -1, "p01: LET THE COMPUTER PLAY: the computer has your side, your orders go nowhere")
	_check(not MissionSave.can_save(g), "p01: no saving while the computer plays")
	var t0 := g.clock
	while g.clock < t0 + 30.0 and not g.over:
		await physics_frame
	_check(r.pilot_secs > 20.0, "p01: the computer's seconds are counted (%.1f)" % r.pilot_secs)
	CampaignAutopilot.set_mine(g, false)
	_check(not g.autopilot and g.controlled_team() == g.human, "p01: TAKE CONTROL: your side is yours again")
	_check(not r.counts(), "p01: the computer played over a quarter of the run: it doesn't count")
	while g.clock < 160.0 and not g.over:
		await physics_frame
	_check(r.counts(), "p01: played on by you, the computer's share under a quarter: it counts again (%.0f of %.0f s)" % [r.pilot_secs, g.clock])
	main._to_menu()
	await process_frame


func _watch(mid: String, ach_path: String) -> void:
	var prog_before := _read(Campaign.PROGRESS)
	var saves_before := [MissionSave.has(mid, "auto"), MissionSave.has(mid, "checkpoint"), MissionSave.has(mid, "save")]
	var g: Game = await _start(mid, true)
	var r: MissionRun = g.mission
	_check(r.watch_start and g.autopilot and r.autopilot, "%s: WATCH: the computer plays %s" % [mid, r.my_side()])
	_check(not r.counts(), "%s: a watched run never counts" % mid)
	var orders := 0
	var seen := {}
	var lim := minf(until, 600.0) if (full and KNOWN.has(mid)) else until
	var hp_was := {}
	while g.clock < lim and not g.over:
		await physics_frame
		if trace != "":
			for e in r.tagged(trace):
				var k: int = e.get_instance_id()
				if not e.dead and hp_was.has(k) and e.hp < float(hp_was[k]) - 0.5:
					var near := {}
					for u in g.units:
						if not u.dead and g.hostile(u.team, e.team) and u.position.distance_to(e.position) < 8.0 * Defs.TILE:
							near[u.kind] = int(near.get(u.kind, 0)) + 1
					print("   t=%d %s hit %d -> %d, enemies within 8 tiles %s" % [int(g.clock), trace, int(hp_was[k]), int(e.hp), str(near)])
				hp_was[k] = e.hp
		if trace != "" and int(g.clock) % 15 == 0 and not seen.has(-int(g.clock) - 1):
			seen[-int(g.clock) - 1] = true
			var hp := 0.0
			for e in r.tagged(trace):
				if not e.dead:
					hp += e.hp
			print("   t=%d %s=%d units=%d" % [int(g.clock), trace, int(hp), g.units.filter(func(u): return not u.dead and u.team == g.human).size()])
		if int(g.clock) % 20 == 0 and not seen.has(int(g.clock)):
			seen[int(g.clock)] = true
			for u in g.units:
				if not u.dead and u.team == g.human and (u.target != null or u.velocity.length() > 5.0):
					orders += 1
					break
	var won := r.winner_side != "" and r.winner_side == r.my_side()
	var line := "%s side=%s t=%d over=%s winner=%s pilot=%.0fs seed=%d won=%s" % [mid, r.my_side(), g.clock, g.over, r.winner_side, r.pilot_secs, _seed, won]
	results.append(line)
	print("WATCH ", line)
	if until >= 180.0:      # (a long opening talk keeps some sides still for the first minute)
		_check(orders > 0, "%s: the side moved while watched" % mid)
	_check(r.pilot_secs > minf(lim, g.clock) * 0.8, "%s: the computer had the side all along" % mid)
	if full and KNOWN.has(mid):
		print("NOTE %s: %s (won: %s)" % [mid, KNOWN[mid], won])
	elif full and strict:
		_check(won, "%s: the pilot wins the mission" % mid)
	elif full and not won:
		print("NOTE %s: the pilot lost this run (winner %s) objectives %s" % [mid, r.winner_side, r.obj])
	# let the end panel run (CampaignMenu.mission_end), then nothing may have been written
	for i in 8:
		await process_frame
	var prog_after := _read(Campaign.PROGRESS)
	_check(prog_after == prog_before, "%s: nothing recorded in the campaign progress" % mid)
	if prog_after != prog_before:
		print("   before: %s\n   after:  %s" % [prog_before.replace("\n", " "), prog_after.replace("\n", " ")])
	var saves_after := [MissionSave.has(mid, "auto"), MissionSave.has(mid, "checkpoint"), MissionSave.has(mid, "save")]
	_check(saves_after == saves_before, "%s: no mission save or checkpoint written" % mid)
	main._to_menu()
	await process_frame
	await process_frame

