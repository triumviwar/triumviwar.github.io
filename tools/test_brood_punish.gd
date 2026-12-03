extends SceneTree
## BROOD PUNISH (brood-punish, scripts/ai_brood_punish.gd, scripts/ai_scout_deny.gd `bpair`, docs/brood_punish.md): the
## owner's game 2026-12-03 set up again against the Hard Brood computer:
##  group  two Clock Soldiers walk in and out of the Brood's ground below its home ring (by a rooted Mound Turtle): a squad
##         (not the whole army) hunts them down, then goes back to the rally;
##  air    a Swift circles the Brood Mother while her Venom Sire stands rooted and the army has nothing that hits flyers:
##         the Sire gets up, shoots it (or drives it off), and roots on his nest again;
##  off    with `bpunish:off` / `bpair:off` (AIBroodPunish.on / AIScoutDeny.air_on false) the old play: nothing goes.
##   godot --headless --fixed-fps 30 --script res://tools/test_brood_punish.gd [-- only:group|air|off]
var fails := 0
var T := float(Defs.TILE)
var main: Node
var g: Game
var ai
var q: Unit
var dir := Vector2.ZERO


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func wait(s: float) -> void:
	var t_end := g.clock + s
	while g.clock < t_end:
		await physics_frame


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(5)
	main.start({"map": "greenhold", "seed": 5, "slots": [
		{"who": "human", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "optimal"}]})
	await process_frame
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	for a in g.ais:
		if a.team == 1:
			ai = a
	await wait(20.0)
	q = BroodNew.queen(g, 1)
	dir = (g.center_of_team(0) - q.position).normalized()


func _stop() -> void:
	main.queue_free()
	await process_frame
	await process_frame


## A spot near p where a `k` of the Brood's may root.
func _root_spot(k: String, p: Vector2) -> Vector2:
	for r in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]:
		for i in 16:
			var sp: Vector2 = BroodRoot.snap(k, p + Vector2.from_angle(TAU * i / 16.0) * r * T)
			if BroodRoot.place_problem(g, 1, k, sp, null, false, 1.0, false) == "":
				return sp
	return p


## A walkable point near p.
func _walk(p: Vector2) -> Vector2:
	for r in 12:
		for i in 12:
			var c := p + Vector2.from_angle(TAU * i / 12.0) * r * T * 0.5
			if g.in_map(g.cell_of(c)) and g._walkable(g.cell_of(c)):
				return c
	return p


func _raptors(k: int) -> Array:
	var out: Array = []
	for i in k:
		out.append(g._add_unit("raptor", 1, _walk(q.position + dir * 5.0 * T + Vector2(18 * (i % 7), 18 * (i / 7)))))
	return out


## Two Clock Soldiers wander in and out of the Brood's ground by its turtle, as in the owner's game (5:20-6:10).
func _case_group(on: bool) -> void:
	AIBroodPunish.on = on
	await _start()
	var army := _raptors(14)
	var turtle: Unit = g._add_unit(BroodNew.TURTLE, 1, _root_spot(BroodNew.TURTLE, q.position + dir * 26.0 * T))
	turtle.cmd_deploy()
	await wait(float(Defs.NB["turtle_switch"]) + 1.0)
	var side := dir.orthogonal()
	var a := _walk(turtle.position + dir * 4.0 * T + side * 2.0 * T)
	var b := _walk(turtle.position + dir * 12.0 * T - side * 2.0 * T)
	var cs: Array = []
	for i in 2:
		var s: Unit = g._add_unit("clock_soldier", 0, _walk(b + Vector2(16 * i, 0)))
		s.auto_work = false
		cs.append(s)
	var t0 := g.clock
	var dead_at := -1.0
	var most := 0
	var leg := 0
	while g.clock - t0 < 50.0:
		await wait(0.5)
		var alive := cs.filter(func(s) -> bool: return is_instance_valid(s) and not s.dead)
		if alive.is_empty():
			dead_at = g.clock - t0
			break
		if int((g.clock - t0) / 6.0) != leg:
			leg = int((g.clock - t0) / 6.0)
			for s in alive:
				if (s as Unit).target == null:
					(s as Unit).cmd_move(a if leg % 2 == 1 else b)
		if OS.get_cmdline_user_args().has("debug") and int(g.clock * 2) % 4 == 0:
			var s0: Unit = alive[0]
			print("    dbg t %.1f dQ %.1f vis %s gd %s army %d bp %s" % [g.clock - t0, s0.position.distance_to(q.position) / T, g.is_visible_to(1, s0.position),
				ai.bp.ground_dist(q, s0.position) / T if ai.bp != null else -1, ai._nb_army_units().size(), ai.bp != null])
		if ai.bp != null and not ai.bp.hunt.is_empty():
			most = maxi(most, (ai.bp.hunt["by"] as Array).size())
	var sent: int = ai.bp.n["sent"] if ai.bp != null else 0
	print("  [group %s] soldiers dead after %.1f s, hunts %d, most hunters %d of %d Raptors" % ["on" if on else "off", dead_at, sent, most, army.size()])
	if ai.bp != null:
		for l in ai.bp.said:
			print("    %.1f %s" % [l[0], l[1]])
	if on:
		check(sent >= 1, "group: a hunting squad goes after the two Clock Soldiers on its ground")
		check(dead_at >= 0.0, "group: the two Clock Soldiers are killed within 50 s (%.1f)" % dead_at)
		check(most >= AIBroodPunish.MIN_N and most < army.size(), "group: a squad, not the whole army (%d of %d)" % [most, army.size()])
		await wait(5.0)
		# (the test's Clockwork has no army: the Brood's AIHunt then takes its army to the enemy's buildings, so the squad is
		# checked as handed back to the army, not by where it stands)
		check(ai.bp.hunt.is_empty() and not army.any(func(u) -> bool: return is_instance_valid(u) and ai.bp.has(u)),
			"group: the squad is handed back to the army after the kill")
	else:
		check(sent == 0, "bpunish:off: no squad is sent by this rule")
	AIBroodPunish.on = true
	await _stop()


## A Swift circles the Mother; the Venom Sire stands rooted by her; Spitters and Raptors can't hit flyers.
func _case_air(on: bool) -> void:
	AIScoutDeny.air_on = on
	await _start()
	_raptors(6)
	for i in 3:
		g._add_unit("spitter", 1, _walk(q.position + dir * 4.0 * T + Vector2(0, 20 * i)))
	var sire: Unit = BroodNew.father(g, 1, BroodNew.DILO)
	if sire == null:
		sire = g._add_unit(BroodNew.DILO, 1, _walk(q.position - dir * 3.0 * T))
	var t_end := g.clock + 25.0
	while g.clock < t_end and not BroodNew.rooted(sire):
		await wait(0.5)
	check(BroodNew.rooted(sire), "(set-up) the Venom Sire is rooted by the Mother (%s)" % sire.tesla_mode)
	var s: Unit = g._add_unit("cuckoo", 0, q.position + dir * 14.0 * T)
	s.auto_work = false
	var t0 := g.clock
	var dead_at := -1.0
	var up := false
	var k := 0
	while g.clock - t0 < 45.0:
		await wait(0.5)
		if s.dead:
			dead_at = g.clock - t0
			break
		up = up or not BroodNew.rooted(sire)
		var p := q.position + Vector2.from_angle(dir.angle() + TAU * float(k) / 6.0) * 6.0 * T
		if s.position.distance_to(p) < 40.0 or s.order == "idle":
			k += 1
			p = q.position + Vector2.from_angle(dir.angle() + TAU * float(k) / 6.0) * 6.0 * T
		if s.order != "move" or s.order_point.distance_to(p) > 10.0:
			s.cmd_move(p)
	var fs: int = int(ai.sd.n.get("fathers_sent", 0)) if ai.sd != null else 0
	print("  [air %s] Swift dead after %.1f s, fathers sent %d, Sire got up %s" % ["on" if on else "off", dead_at, fs, up])
	if ai.sd != null:
		print("    sd %s sire %s d %.1f" % [ai.sd.n, sire.tesla_mode, sire.position.distance_to(q.position) / T])
		for l in ai.sd.said:
			print("    %.1f %s" % [l[0], l[1]])
	if on:
		check(fs >= 1 and up, "air: the Venom Sire gets up for the Swift scouting over the Mother")
		check(dead_at >= 0.0, "air: the Swift is shot down within 45 s (%.1f)" % dead_at)
		var t1 := g.clock + 25.0
		while g.clock < t1 and not BroodNew.rooted(sire):
			await wait(0.5)
		check(not sire.dead and BroodNew.rooted(sire) and not ai.sd.has(sire), "air: the Sire roots on his nest again after (%s)" % sire.tesla_mode)
	else:
		check(fs == 0, "bpair:off: no father is sent after an air scout")
	AIScoutDeny.air_on = true
	await _stop()


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
	if only in ["", "group"]:
		await _case_group(true)
	if only in ["", "air"]:
		await _case_air(true)
	if only in ["", "off"]:
		await _case_group(false)
		await _case_air(false)
	print("brood punish: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)
