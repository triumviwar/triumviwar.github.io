extends SceneTree
## THE BROOD'S FINISHER (brood-finish, docs/brood_finish.md; scripts/ai_brood_finish.gd), isolated:
##   godot --headless --fixed-fps 30 --script res://tools/test_brood_finish.gd
## A Hard Brood computer (Spitter timing, the owner's game's plan) against a Hard Clockwork computer (Owl raids) on
## Hollowfen, the owner's map. At 1:00 the Clockwork's army is taken away but for 3 Ticking Owls hovering over the Brood's
## army (the Raptors can't bite them: they pinned the owner's wave), and the Brood is given 70 Raptors and 30 Spitters at
## its staging point (the finisher may start from 1:00 here: `from_t`).
## (a) the finisher starts, on "crush", and takes the army (no guard: nothing came at home);
## (b) its target is a Clocktower or a building that trains the Clockwork's army;
## (c) the body marches on it with the Owls overhead: within 90 s its middle is 600 px nearer, or the target has fallen;
## (d) it goes on: 3 minutes on it is still on, or it broke Clockwork buildings, or the game is over;
## (e) `bfin:off` (AIBroodFinish.on) is the switch: a finisher made with it off never starts (checked on the rule).
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": "hollowfen", "seed": 7, "slots": [
		{"who": "hard", "faction": "brood", "colour": 0, "side": 0, "strategy": "spitter"},
		{"who": "hard", "faction": "clockwork", "colour": 1, "side": 1, "strategy": "owls"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	var ai
	for a in g.ais:
		if a.team == 0:
			ai = a
	ai.bfin = ai.AIBroodFinishS.new(ai)
	ai.bfin.from_t = 60.0
	while g.clock < 58.0:
		await physics_frame
	for u in g.units.duplicate():
		if u.team == 1 and not u.dead and not u.is_worker() and u.has_attack():
			u.die()
	var q: Unit = BroodNew.queen(g, 0)
	var spot: Vector2 = ai._nb_stage_point(q)
	for i in 70:
		g._add_unit("raptor", 0, spot + Vector2(randf_range(-110, 110), randf_range(-110, 110)))
	for i in 30:
		g._add_unit("spitter", 0, spot + Vector2(randf_range(-90, 90), randf_range(60, 140)))
	var owls: Array = []
	for i in 3:
		owls.append(g._add_unit("ticking_owl", 1, spot + Vector2(-80 + 80 * i, -40)))
	g.players[0]["cap"] = maxi(int(g.players[0]["cap"]), g.supply_used(0) + 10)
	var t0 := g.clock
	while g.clock < t0 + 30.0 and not ai.bfin.active and not g.over:
		await physics_frame
	if not ai.bfin.active:
		var pool: Array = ai._nb_army_units().filter(func(u: Unit) -> bool: return ai.bfin._fighter(u))
		print("DEBUG allowed=%s pool=%d value=%d foe=%d halls %d/%d inc %.1f/%.1f ahead='%s' next=%.1f clock=%.1f" % [str(ai.bfin.allowed()), pool.size(),
			int(ai.bfin.value(pool)), int(ai.bfin.foe_reckoned()), ai.bfin.my_halls(), ai.bfin.foe_halls(), ai.bfin._income(0), ai.bfin._income(1),
			ai.bfin._ahead(pool), ai.bfin._next, g.clock])
	check(ai.bfin.active, "the finisher starts with 70 Raptors and 30 Spitters against 3 Owls (%.0f s)" % (g.clock - t0))
	check(ai.bfin.why in ["crush", "edge"], "on \"crush\" or \"edge\" (%s)" % ai.bfin.why)
	check(ai.bfin.men.size() >= 80, "it takes the army (%d creatures)" % ai.bfin.men.size())
	await physics_frame
	var tg = ai.bfin.target
	var ok_t: bool = tg != null and tg is Building and (tg.kind == g.faction_hall(1) or not (tg.d.get("trains", []) as Array).is_empty())
	check(ok_t, "its target is a Clocktower or a building that trains the army (%s)" % (str(tg.kind) if tg != null else "none"))
	var mid0: Vector2 = ai.bfin._middle(ai.bfin.men.keys()) if not ai.bfin.men.is_empty() else Vector2.ZERO
	var d0: float = mid0.distance_to(ai.bfin._pos(tg)) if tg != null else 0.0
	var t1 := g.clock
	var closer := false
	while g.clock < t1 + 90.0 and not g.over:
		await physics_frame
		# (the Owls keep hovering over the body, as in the owner's game)
		if not ai.bfin.men.is_empty():
			var m: Vector2 = ai.bfin._middle(ai.bfin.men.keys())
			for o in owls:
				if is_instance_valid(o) and not o.dead and o.position.distance_to(m) > 160.0 and o.order != "move":
					o.cmd_move(m + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
		if not ai.bfin._alive(tg):
			closer = true
			break
		if not ai.bfin.men.is_empty() and ai.bfin._middle(ai.bfin.men.keys()).distance_to(ai.bfin._pos(tg)) < d0 - 600.0:
			closer = true
			break
	check(closer, "the body marches on it with the Owls overhead (%.0f px off at the start)" % d0)
	var t2 := g.clock
	while g.clock < t2 + 180.0 and ai.bfin.active and not g.over:
		await physics_frame
	check(ai.bfin.active or ai.bfin.broke > 0 or g.over, "3 minutes on it is still on, or it broke buildings (on %s, broke %d, over %s)" % [
		str(ai.bfin.active), ai.bfin.broke, str(g.over)])
	check(ai.AIBroodFinishS.on("") and not ai.AIBroodFinishS._args.has("bfin:off"), "the finisher is on by default (bfin:off turns it off)")
	for n in ai.note:
		if "finisher" in String(n[1]):
			print("NOTE %.0f %s" % [float(n[0]), String(n[1])])
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)
