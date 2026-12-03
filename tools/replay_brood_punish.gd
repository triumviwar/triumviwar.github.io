extends SceneTree
## (brood-punish, docs/brood_punish.md) What the owner's replay of 2026-12-03 shows round the two moments: the enemies on or
## near the Brood's ground, how far from its Mother and its rooted creatures, whether the Brood saw them, and its army.
##   godot --headless --fixed-fps 30 --script res://tools/replay_brood_punish.gd -- [path] [from:secs] [to:secs] [step:secs]
var main
var path := "res://docs/shots/owner_2026_12_03/replay_2026-12-03_00-14-37.hfr"
var t_from := 320.0
var t_to := 400.0
var step := 5.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from:"):
			t_from = float(a.substr(5))
		elif a.begins_with("to:"):
			t_to = float(a.substr(3))
		elif a.begins_with("step:"):
			step = float(a.substr(5))
		else:
			path = a
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start_replay(ProjectSettings.globalize_path(path))
	for i in 10:
		await process_frame
	var g: Game = main.game
	var rp = g.replay
	var bt := -1
	for t in 2:
		if g.faction_of(t) == "brood":
			bt = t
	rp.seek(t_from)
	rp.set_playing(true)
	Engine.time_scale = 4.0
	var next := t_from
	while g.clock < t_to:
		await process_frame
		if g.clock < next:
			continue
		next += step
		var q := BroodNew.queen(g, bt)
		if q == null:
			continue
		var sites: Array = []
		for u in g.units:
			if u.team == bt and not u.dead and BroodNew.ROOTERS.has(u.kind) and BroodNew.rooted(u):
				sites.append(u.position)
		var lines: Array = []
		for u in g.units:
			if u.dead or u.team < 0 or u.team == bt or u.is_worker():
				continue
			var dq: float = u.position.distance_to(q.position) / Defs.TILE
			if dq > 50.0:
				continue
			var ds: float = INF
			for s in sites:
				ds = minf(ds, (s as Vector2).distance_to(u.position) / Defs.TILE)
			lines.append("%s@(%d,%d) dQ %.1f dSite %.1f vis %s order %s" % [u.kind, int(u.position.x), int(u.position.y), dq, ds,
				g.is_visible_to(bt, u.position), u.order])
		var army := {}
		for u in g.army(bt):
			army[u.kind] = int(army.get(u.kind, 0)) + 1
		var sire := BroodNew.father(g, bt, BroodNew.DILO)
		print("t %.1f mother (%d,%d) army %s venom_sire %s" % [g.clock, int(q.position.x), int(q.position.y), army,
			("none" if sire == null else "%s (%d,%d)" % [sire.tesla_mode, int(sire.position.x), int(sire.position.y)])])
		for l in lines:
			print("   ", l)
	quit(0)
