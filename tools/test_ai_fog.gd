extends SceneTree
## THE COMPUTERS PLAY BY THEIR FOG (ai-fog-check, scripts/ai_fog.gd, docs/ai_fog_audit.md). Two computers play; the test
## watches every order the computers give and checks:
##  1. ORDERS ON THE UNSEEN: a computer's unit newly ordered to attack an enemy unit its side cannot see (now or at the
##     look before), or an enemy building its side has never seen. With the fog rules on there must be none.
##  2. THE DECOY HALL: an enemy Town Hall is put on a free hall spot on the computer's own half of the map, out of its
##     sight. Before any of its units has seen it, no unit of it (its scout aside) may be ordered at it or marched to it.
##     With `fogfair:off` (the old computers) the waves go straight for it: printed, not failed, to show the old map hack.
##   godot --headless --fixed-fps 30 --path . --script res://tools/test_ai_fog.gd [-- end:600 map:greenhold fac:crown]
## Prints PASS / FAIL lines and "done"; exit code 1 on a FAIL.
var fails := 0
var end_t := 540.0
var map := "greenhold"
var fac := "crown"
var fac2 := "crown"


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"end": end_t = float(kv[1])
			"map": map = kv[1]
			"fac": fac = kv[1]
			"fac2": fac2 = kv[1]
	_run.call_deferred()


func _run() -> void:
	var fair: Dictionary = await _match(false)
	print("fog rules ON : ", fair)
	check(int(fair["unseen_orders"]) == 0, "no order at an enemy the side could not see (%d orders checked)" % int(fair["checked"]))
	check(int(fair["decoy_aimed"]) == 0, "nobody went for the decoy hall before it was seen (seen at %s)" % str(fair["decoy_seen"]))
	var old: Dictionary = await _match(true)
	print("fog rules OFF: ", old)
	print("(old computers: %d orders at unseen enemies, %d units sent at the unseen decoy hall)" % [int(old["unseen_orders"]), int(old["decoy_aimed"])])
	print("done")
	quit(1 if fails > 0 else 0)


func _match(off: bool) -> Dictionary:
	AIFog._args = PackedStringArray(["fogfair:off"]) if off else PackedStringArray()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": map, "seed": 3, "slots": [
		{"who": "hard", "faction": fac, "colour": 0, "side": 0, "strategy": "optimal"},
		{"who": "hard", "faction": fac2, "colour": 1, "side": 1, "strategy": "optimal"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	# the decoy: an enemy (team 1) hall on a free spot nearer team 0's start than team 1's, out of team 0's sight
	var decoy: Building = null
	var s0 := g.start_mid(0)
	var s1 := g.start_mid(1)
	var best := INF
	var spot := Vector2i(-1, -1)
	for c in g.expansions:
		var p := (Vector2(c) + Vector2(MapGen.HALL) * 0.5) * Defs.TILE
		var d0 := p.distance_to(s0)
		if d0 < 22.0 * Defs.TILE or d0 > p.distance_to(s1) or g.side_sees(0, p):
			continue
		if d0 < best:
			best = d0
			spot = c
	if spot.x >= 0 and g.faction_of(1) != "brood":
		decoy = g._add_building(g.faction_hall(1), 1, spot, true)
	var last := {}            # unit -> [order, order_target]
	var seen_prev := {}       # enemy unit -> seen at the look before
	var out := {"unseen_orders": 0, "checked": 0, "decoy_aimed": 0, "decoy_seen": -1.0, "decoy": spot, "examples": []}
	var t := 0.0
	while t < end_t and not g.over:
		for i in 8:
			await physics_frame
		t = g.clock
		var seen_now := {}
		for u in g.units:
			if not u.dead and u.team >= 0:
				for tm in [0, 1]:
					if g.hostile(u.team, tm) and g.side_sees(tm, u.position):
						seen_now[[tm, u]] = true
		if decoy != null and float(out["decoy_seen"]) < 0.0 and not decoy.dead and g.target_seen(0, decoy, decoy.center()):
			out["decoy_seen"] = snappedf(t, 0.1)
		for u in g.units:
			if u.dead or u.team < 0:
				continue
			var key := [u.order, u.order_target, u.order_point]
			var was = last.get(u)
			last[u] = key
			if was != null and was == key:
				continue
			# 2. the decoy
			if decoy != null and u.team == 0 and float(out["decoy_seen"]) < 0.0 and not decoy.dead:
				var ai = _ai_of(g, 0)
				var scout: bool = ai != null and ai.scout != null and ai.scout.is_scout(u)
				var at: bool = u.order_target == decoy or (u.order in ["move", "amove", "d_amove"] and u.order_point.distance_to(decoy.center()) < 6.0 * Defs.TILE)
				if at and not scout and not u.is_worker():
					out["decoy_aimed"] = int(out["decoy_aimed"]) + 1
			# 1. a new order at an enemy entity
			var e = u.order_target
			if e == null or not is_instance_valid(e) or e.dead or e.team < 0 or not g.hostile(e.team, u.team):
				continue
			out["checked"] = int(out["checked"]) + 1
			var ok := true
			if e is Building:
				ok = g.ai_knows_building(u.team, e) or g.target_seen(u.team, e, u.position)
			else:
				ok = seen_now.has([u.team, e]) or seen_prev.has([u.team, e])
			if not ok:
				out["unseen_orders"] = int(out["unseen_orders"]) + 1
				if (out["examples"] as Array).size() < 6:
					(out["examples"] as Array).append("%.0fs %s %s -> %s (%s)" % [t, u.kind, u.order, e.kind, u.src])
		seen_prev = seen_now
	out["t"] = snappedf(t, 1.0)
	main.queue_free()
	await process_frame
	await process_frame
	return out


func _ai_of(g: Game, t: int):
	for a in g.ais:
		if a.team == t:
			return a
	return null
