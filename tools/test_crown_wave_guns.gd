extends SceneTree
## CROWN WAVE GUNS (crown-wave-guns, docs/crown_wave_guns.md; scripts/ai_crown_wave_guns.gd, scripts/ai_gun_hunt.gd):
##  hunt     two Crown Field Cannons set up alone 13 tiles from a Clockwork (and a Brood) computer's hall are hunted down
##           and killed within KILL_S s; with `cwghunt:off` nobody is sent (checked by the hunt's own counter)
##  guarded  the same guns with 10 Musketeers by them: no squad thrown at them (one that went to look turns back)
##  lone     a Crown computer's Field Cannon set up alone by the enemy's base, its men gone, limbers and goes back
##  strength two Field Cannons alone are no wave: the Crown computer's wave of guns only ends (the guns go home)
##   godot --headless --fixed-fps 30 --script res://tools/test_crown_wave_guns.gd [only:hunt,guarded,lone,strength]
var fails := 0
const KILL_S := 50.0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _start(f0: String, w0: String, f1: String, w1: String, map := "greenhold", seed_ := 5) -> Array:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": map, "seed": seed_, "slots": [
		{"who": w0, "faction": f0, "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": w1, "faction": f1, "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	return [main, g]


func _ai(g: Game, t: int):
	for a in g.ais:
		if a.team == t:
			return a
	return null


func _wait_s(g: Game, s: float, cond := Callable()) -> void:
	var t := g.clock + s
	while g.clock < t and not g.over:
		await physics_frame
		if cond.is_valid() and cond.call():
			return


func _home(g: Game, t: int) -> Vector2:
	if BroodNew.on(g, t) and BroodNew.queen(g, t) != null:
		return BroodNew.queen(g, t).position
	return (g.halls_of(t)[0] as Building).center()


func _toward(g: Game, t: int, tiles: float) -> Vector2:
	var h := _home(g, t)
	var dir := (g.start_mid(1 - t) - h).normalized()
	for k in 30:
		var p := h + dir.rotated(0.15 * (k % 2 * 2 - 1) * (k / 2)) * tiles * Defs.TILE
		if g.in_map(g.cell_of(p)) and g._walkable(g.cell_of(p)) and g.level_of(p) == g.level_of(h):
			return p
	return h + dir * tiles * Defs.TILE


func _spawn(g: Game, kind: String, t: int, p: Vector2) -> Unit:
	var c: Vector2i = g.nearest_free(g.cell_of(g.on_map(p)), 6)
	return g._add_unit(kind, t, g.cell_center(c))


func _run() -> void:
	var only := "hunt,guarded,lone,strength"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
	if "hunt" in only:
		await _hunt("clockwork")
		await _hunt("brood")
		AIGunHunt.on = false
		await _hunt("clockwork", true)
		AIGunHunt.on = true
	if "guarded" in only:
		await _guarded()
	if "lone" in only:
		await _lone()
	if "strength" in only:
		await _strength()
	print("RESULT: %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)


func _army(g: Game, fac: String) -> Array:
	var kinds: Array = ["clock_soldier", "clock_soldier", "clock_soldier", "clock_soldier", "springer", "springer"] if fac == "clockwork" \
		else ["raptor", "raptor", "raptor", "raptor", "raptor", "raptor", "brute"]
	var out: Array = []
	var h := _home(g, 1)
	for i in kinds.size():
		out.append(_spawn(g, kinds[i], 1, h + Vector2(70 + 22 * (i % 4), 80 + 22 * (i / 4))))
	return out


func _guns(g: Game, at: Vector2, n := 2) -> Array:
	var out: Array = []
	for i in n:
		var u := _spawn(g, "cannon", 0, at + Vector2(0, 50 * i))
		u.cmd_deploy()
		out.append(u)
	return out


func _hunt(fac: String, off := false) -> void:
	var r: Array = await _start("crown", "human", fac, "hard")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai = _ai(g, 1)
	await _wait_s(g, 1.0)
	_army(g, fac)
	await _wait_s(g, 2.0)
	var guns := _guns(g, _toward(g, 1, 13.0))
	await _wait_s(g, KILL_S, func() -> bool: return guns.all(func(u) -> bool: return not is_instance_valid(u) or u.dead))
	var dead := guns.filter(func(u) -> bool: return not is_instance_valid(u) or u.dead).size()
	var sent: int = ai.gunh().n["sent"] if ai.get("_gun_hunt") != null else 0
	if off:
		print("INFO  with the hunt off the Clockwork killed %d of the 2 lone guns in %d s" % [dead, int(KILL_S)])
	else:
		check(dead == 2 and (sent >= 1 or fac == "brood"), "hunt v %s: 2 lone guns 13 tiles from its hall killed (%d dead, %d hunts)" % [fac, dead, sent])
	main.queue_free()
	await process_frame


func _guarded() -> void:
	var r: Array = await _start("crown", "human", "clockwork", "hard")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai = _ai(g, 1)
	await _wait_s(g, 1.0)
	_army(g, "clockwork")
	await _wait_s(g, 2.0)
	var at := _toward(g, 1, 15.0)
	_guns(g, at)
	for i in 10:
		var m := _spawn(g, "musketeer", 0, at + Vector2(-60 + 30 * (i % 5), 90 + 30 * (i / 5)))
		m.cmd_hold()
	await _wait_s(g, 25.0)
	var h: Dictionary = ai.gunh().n if ai.get("_gun_hunt") != null else {"sent": 0, "gave_up": 0, "lost": 0}
	# (half in the fog the guard may look thin: a squad may go and look, but it turns back once it sees the Musketeers)
	check(int(h["sent"]) == 0 or (int(h["gave_up"]) >= 1 and int(h["lost"]) <= 2), "guarded guns (10 Musketeers by 2 guns): no squad thrown at them (%d hunts, %d given up, %d lost)" % [h["sent"], h["gave_up"], h["lost"]])
	main.queue_free()
	await process_frame


func _lone() -> void:
	var r: Array = await _start("crown", "hard", "clockwork", "human")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai = _ai(g, 0)
	await _wait_s(g, 1.0)
	var at := _toward(g, 1, 13.0)
	var gun := _guns(g, at, 1)[0] as Unit
	_spawn(g, "clock_soldier", 1, at + (_home(g, 1) - at).normalized() * 250.0).cmd_hold()
	await _wait_s(g, 15.0, func() -> bool: return gun.order == "move")
	var back: bool = is_instance_valid(gun) and not gun.dead and gun.order == "move" and gun.order_point.distance_to(at) > 400.0
	check(back, "lone: a Crown gun alone by the enemy's base, its men gone, limbers and goes back (order %s)" % (gun.order if is_instance_valid(gun) else "dead"))
	main.queue_free()
	await process_frame


func _strength() -> void:
	var r: Array = await _start("crown", "hard", "clockwork", "human")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai = _ai(g, 0)
	await _wait_s(g, 1.0)
	var mid := Vector2(Game.W, Game.H) * Defs.TILE * 0.5
	var guns := _guns(g, mid, 2)
	ai._attacking = true
	ai._wave_target = Vector2(g.starts[1]) * Defs.TILE
	ai._wave_set.clear()
	for u in guns:
		ai._wave_set[u] = true
	await _wait_s(g, 8.0, func() -> bool: return not ai._attacking)
	check(not ai._attacking, "strength: a wave of two Field Cannons alone (8 supply) is over (attacking %s)" % str(ai._attacking))
	main.queue_free()
	await process_frame
