extends SceneTree
## (brood-punish, docs/brood_punish.md) THE OWNER'S GAME PLAYED ON: the replay of 2026-12-03 (Hard Brood v Hard Clockwork,
## Hollowfen) is cut at its keyframe at `from:` and played on LIVE from there by both computers (their plans start afresh
## from the keyframe, as from a saved game), to `to:`. Prints the enemies on the Brood's ground every `step:` s, what the
## Brood's punish and scout-deny rules said, and the armies at the end. Pass `bpunish:off` / `bpair:off` / `bp:off` after
## `--` for the old play.
##   godot --headless --fixed-fps 30 --script res://tools/branch_brood_punish.gd -- from:315 to:420 [step:5] [bp:off]
var main
var path := "res://docs/shots/owner_2026_12_03/replay_2026-12-03_00-14-37.hfr"
var t_from := 315.0
var t_to := 420.0
var step := 5.0
var quiet := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from:"):
			t_from = float(a.substr(5))
		elif a.begins_with("to:"):
			t_to = float(a.substr(3))
		elif a.begins_with("step:"):
			step = float(a.substr(5))
		elif a == "quiet":
			quiet = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var d := ReplayPlayer.load_file(ProjectSettings.globalize_path(path))
	var keys: Array = d["keys"]
	var ki := 0
	for i in keys.size():
		if float(keys[i]["t0"]) <= t_from:
			ki = i
	var key := ReplayFile.unpack_key(keys[ki]["data"])
	var cfg: Dictionary = (d["header"]["cfg"] as Dictionary).duplicate(true)
	cfg.erase("replay")
	cfg.erase("tour")
	cfg["resume"] = key.get("save", key)
	print("branch from keyframe at %.1f (%s)" % [float(keys[ki]["t0"]), cfg.get("map", "")])
	main.start(cfg)
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	var bt := -1
	for t in g.n_players():
		if g.faction_of(t) == "brood":
			bt = t
	var bai = null
	for a in g.ais:
		if a.team == bt:
			bai = a
	var v0 := [g.army_value(0), g.army_value(1)]
	var lost0 := [int(g.stats[0].get("value_lost", 0)), int(g.stats[1].get("value_lost", 0))]
	var next := g.clock
	while g.clock < t_to and not g.over:
		await physics_frame
		if g.clock < next:
			continue
		next += step
		var q := BroodNew.queen(g, bt)
		if q == null or quiet:
			continue
		var lines: Array = []
		for u in g.units:
			if u.dead or u.team < 0 or u.team == bt or u.is_worker():
				continue
			var dq: float = u.position.distance_to(q.position) / Defs.TILE
			if dq <= 45.0:
				lines.append("%s dQ %.0f%s" % [u.kind, dq, " seen" if g.is_visible_to(bt, u.position) else ""])
		print("t %s  near the Brood: %s" % [_mmss(g.clock), ", ".join(lines)])
	print("--- said (brood punish)")
	if bai != null and bai.bp != null:
		for l in bai.bp.said:
			print("  %s %s" % [_mmss(l[0]), l[1]])
		print("  ", bai.bp.n)
	print("--- said (scout deny)")
	if bai != null and bai.sd != null:
		for l in bai.sd.said:
			print("  %s %s" % [_mmss(l[0]), l[1]])
		print("  ", bai.sd.n)
	var v1 := [g.army_value(0), g.army_value(1)]
	print("RESULT t %s armies %s -> %s value_lost brood %d clockwork %d over %s" % [_mmss(g.clock), v0, v1,
		int(g.stats[bt].get("value_lost", 0)) - lost0[bt], int(g.stats[1 - bt].get("value_lost", 0)) - lost0[1 - bt], g.over])
	quit(0)


func _mmss(c: float) -> String:
	return "%d:%02d" % [int(c) / 60, int(c) % 60]
