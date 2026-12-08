extends SceneTree
## THE COMPUTERS PLAY BY THEIR FOG (ai-fog-check, scripts/ai_fog.gd, docs/ai_fog_audit.md). Two computers play; the test
## watches every order the computers give and checks:
##  1. ORDERS ON THE UNSEEN: a computer's unit newly ordered to attack an enemy unit its side cannot see (now or at the
##     look before), or an enemy building its side has never seen. With the fog rules on there must be none.
##  2. THE DECOY HALL: an enemy Town Hall is put on a free hall spot on the computer's own half of the map, out of its
##     sight. Before any of its units has seen it, no unit of it (its scout aside) may be ordered at it or marched to it.
##     With `fogfair:off` (the old computers) the waves go straight for it: printed, not failed, to show the old map hack.
##   godot --headless --fixed-fps 30 --path . --script res://tools/test_ai_fog.gd [-- end:540 map:greenhold fac:crown fac2:crown arm:fair|old|both decoy_at:300]
## Prints PASS / FAIL lines and "done"; exit code 1 on a FAIL.
var fails := 0
var end_t := 600.0
var map := "greenhold"
var fac := "crown"
var fac2 := "crown"
var decoy_at := 300.0         # the decoy hall goes up at this clock (s), on a spot out of sight then
var arm := "fair"            # fair / old / both (one match a process is lighter on memory; old only shows the old map hack)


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
			"arm": arm = kv[1]
			"decoy_at": decoy_at = float(kv[1])
	_run.call_deferred()


func _run() -> void:
	if arm != "old":
		var fair: Dictionary = await _match(false)
		print("fog rules ON : ", fair)
		check(int(fair["unseen_orders"]) == 0, "no order at an enemy the side could not see (%d orders checked)" % int(fair["checked"]))
		check(not bool(fair.get("wave_target_is_decoy", false)) and not bool(fair.get("hunt_target_is_decoy", false)),
				"the unseen decoy hall is not its wave's or hunt's target")
		check(int(fair["decoy_aimed"]) == 0, "nobody went for the decoy hall before it was seen (seen at %s)" % str(fair["decoy_seen"]))
	if arm != "fair":
		var old: Dictionary = await _match(true)
		print("fog rules OFF: ", old)
		print("(old computers: %d orders at unseen enemies, %d units sent at the unseen decoy hall, wave target = decoy: %s, hunt target = decoy: %s)" % [
				int(old["unseen_orders"]), int(old["decoy_aimed"]), str(old.get("wave_target_is_decoy")), str(old.get("hunt_target_is_decoy"))])
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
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
	var decoy: Building = null
	var last := {}            # unit -> [order, order_target]
	var seen_prev := {}       # enemy unit -> seen at the look before
	var out := {"unseen_orders": 0, "checked": 0, "decoy_aimed": 0, "decoy_seen": -1.0, "examples": []}
	var t := 0.0
	while t < end_t and not g.over:
		for i in 8:
			await physics_frame
		t = g.clock
		if decoy == null and t >= decoy_at and not out.has("placed"):
			out["placed"] = snappedf(t, 1.0)
			decoy = _place_decoy(g)
			out["decoy"] = decoy.cell if decoy != null else Vector2i(-1, -1)
			var a0 = _ai_of(g, 0)
			if decoy != null and a0 != null:
				# what the computer's own targeting says the moment the unseen hall stands (its wave target, the hunt's)
				var near := 4.0 * Defs.TILE
				out["wave_target_is_decoy"] = a0._enemy_base().distance_to(decoy.center()) < near
				out["hunt_target_is_decoy"] = AIHunt._target(g, 1, g.start_mid(0), 0).distance_to(decoy.center()) < near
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
				# (an attack on it, or an attack-move to it; a plain move there can be its own expansion's guard: the decoy
				# stands on one of the computer's own free hall spots)
				var at: bool = u.order_target == decoy or (u.order in ["amove", "d_amove"] and u.order_point.distance_to(decoy.center()) < 6.0 * Defs.TILE)
				if at and not scout and not u.is_worker():
					out["decoy_aimed"] = int(out["decoy_aimed"]) + 1
					if (out["examples"] as Array).size() < 8:
						(out["examples"] as Array).append("decoy %.0fs %s %s (%s)" % [t, u.kind, u.order, u.src])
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


## The decoy: an enemy (team 1) Town Hall on a free hall spot nearer team 0's start than team 1's, out of team 0's
## sight now (the Brood has no hall: none then).
func _place_decoy(g: Game) -> Building:
	if g.faction_of(1) == "brood":
		return null
	var s0 := g.start_mid(0)
	var s1 := g.start_mid(1)
	var best := INF
	var spot := Vector2i(-1, -1)
	for c in g.base_sites + g.expansions:
		if not (c is Vector2i) or c.x < 0:
			continue
		var p := (Vector2(c) + Vector2(MapGen.HALL) * 0.5) * Defs.TILE
		var d0 := p.distance_to(s0)
		if d0 < 22.0 * Defs.TILE or d0 > p.distance_to(s1) or g.side_sees(0, p):
			continue
		if g.buildings.any(func(b: Building) -> bool: return not b.dead and b.center().distance_to(p) < 10.0 * Defs.TILE):
			continue
		if d0 < best:
			best = d0
			spot = c
	if spot.x < 0:
		return null
	return g._add_building(g.faction_hall(1), 1, spot, true)


func _ai_of(g: Game, t: int):
	for a in g.ais:
		if a.team == t:
			return a
	return null
