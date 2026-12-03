extends SceneTree
## THE TERRITORY MAP (ai-strays, scripts/ai_territory.gd, docs/ai_strays.md). For a Brood v Crown and a Clockwork v Crown
## game of two computers, after 40 s of play:
##  - one map for the whole match (AITerritory.of(game) twice gives the same object),
##  - each side's hall / Mother is home (home_dist 0..a few tiles, at_home true, its cell MINE),
##  - the Brood has a home at all (AI._home_dist was INF for it before: no buildings),
##  - the enemy's start, never seen yet, is not THEIRS (no knowledge through the fog),
##  - AI._home_dist agrees with the territory map for the Crown (the same buildings as before),
##  - the map's middle is OPEN or FRONT, not MINE.
##   godot --headless --fixed-fps 30 --script res://tools/test_ai_territory.gd
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _home(g: Game, t: int) -> Vector2:
	if BroodNew.on(g, t) and BroodNew.queen(g, t) != null:
		return BroodNew.queen(g, t).position
	var halls := g.halls_of(t)
	return (halls[0] as Building).center() if not halls.is_empty() else g.start_mid(t)


func _case(fac: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": "greenhold", "seed": 11, "slots": [
		{"who": "hard", "faction": fac, "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "crown", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	for i in 1200:
		await physics_frame
	var tm := AITerritory.of(g)
	check(tm == AITerritory.of(g), "%s: one territory map for the match" % fac)
	for t in 2:
		var h := _home(g, t)
		check(tm.at_home(t, h) and tm.home_dist(t, h) < 4.0 * Defs.TILE, "%s: side %d's home is home (%.0f px)" % [fac, t, tm.home_dist(t, h)])
		check(tm.mark(t, h) == AITerritory.MINE or tm.mark(t, h) == AITerritory.FRONT, "%s: side %d's home cell is its own (%s)" % [fac, t, AITerritory.word(tm.mark(t, h))])
	var foe_home := _home(g, 1)
	var seen := g.is_visible_to(0, foe_home)
	var m := tm.mark(0, foe_home)
	check(seen or m != AITerritory.THEIRS, "%s: the enemy's home, unseen, is not marked theirs (%s, seen %s)" % [fac, AITerritory.word(m), seen])
	var mid := (_home(g, 0) + _home(g, 1)) * 0.5
	check(tm.mark(0, mid) != AITerritory.MINE and tm.mark(1, mid) != AITerritory.MINE, "%s: the middle is nobody's home (%s / %s)" % [fac, AITerritory.word(tm.mark(0, mid)), AITerritory.word(tm.mark(1, mid))])
	for a in g.ais:
		if a.team == 1:
			var p := mid
			var old := INF
			for b in g.buildings:
				if b.team == 1 and not b.dead and not b.ghost:
					old = minf(old, b.center().distance_to(p))
			check(absf(a._home_dist(p) - old) < 1.0, "%s: the Crown's _home_dist is the old one (%.0f v %.0f)" % [fac, a._home_dist(p), old])
		if a.team == 0 and fac == "brood":
			check(a._home_dist(_home(g, 0)) < 100.0, "brood: the Brood computer has a home now (%.0f)" % a._home_dist(_home(g, 0)))
	main.queue_free()
	await process_frame


func _run() -> void:
	if not AITerritory.on:
		print("SKIP: strays:off")
		quit(0)
		return
	await _case("brood")
	await _case("clockwork")
	print("ALL PASS" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails > 0 else 0)
