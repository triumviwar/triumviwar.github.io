extends SceneTree
## NO CHASE INTO ENEMY GROUND (clockwork-scout-chase, docs/clockwork_scout_chase.md; the owner 2026-12-03: two Hard
## Clockwork Clock Soldiers followed one Brood grub scout from their base into the Brood's, "It's a mistake").
## For each faction's Hard computer: a lone enemy scout (a tough one, so the chase is not ended by its death) walks into
## the computer's base, then runs home across the map with two of the computer's fit soldiers next to it. Checks:
##  - they are sent after it (the scout-deny hunt still happens),
##  - nobody of the computer's army follows it far: no soldier gets more than MAX_PAST tiles past the computer's base
##    (AIScoutDeny.LEASH 6 + slack for the turn), and none reaches the enemy's half of the map,
##  - they are back at the base within BACK_S s of the scout's escape and the harass never adopts them.
## The same case with `AIScoutDeny.rein_on = false` (as 0.38.336) is run once for the Clockwork and printed (INFO), not
## checked: it shows how far the soldiers went before.
##   godot --headless --fixed-fps 30 --script res://tools/test_scout_chase.gd [-- only:clockwork|crown|brood]
var fails := 0
const MAX_PAST := 10.0          # (tiles) past the base edge (ZONE_R) a chaser may get at most (LEASH 6 + the turn)
const RUN_S := 70.0             # (s) watched after the scout starts home
const BACK_S := 30.0            # (s) after it left the leash, the chasers are home (within the base)


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _start(fac: String, scout_fac: String, plan: String, map := "hollowfen", seed_ := 7) -> Array:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": map, "seed": seed_, "slots": [
		{"who": "human", "faction": scout_fac, "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": fac, "colour": 1, "side": 1, "strategy": plan}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	var ai: AI
	for a in g.ais:
		if a.team == 1:
			ai = a
	return [main, g, ai]


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _home(g: Game, t: int) -> Vector2:
	if BroodNew.on(g, t) and BroodNew.queen(g, t) != null:
		return BroodNew.queen(g, t).position
	var halls := g.halls_of(t)
	return (halls[0] as Building).center() if not halls.is_empty() else g.start_mid(t)


## A walkable point this many tiles from team 1's home toward team 0's.
func _toward(g: Game, tiles: float) -> Vector2:
	var h := _home(g, 1)
	var dir := (_home(g, 0) - h).normalized()
	for k in 30:
		var p := h + dir.rotated(0.15 * (k % 2 * 2 - 1) * (k / 2)) * tiles * Defs.TILE
		if g.in_map(g.cell_of(p)) and g._walkable(g.cell_of(p)):
			return p
	return h + dir * tiles * Defs.TILE


func _case(fac: String, scout_kind: String, scout_fac: String, hunter: String, plan: String, rein := true) -> void:
	AIScoutDeny.rein_on = rein
	var r := await _start(fac, scout_fac, plan)
	var main: Node = r[0]
	var g: Game = r[1]
	var ai: AI = r[2]
	var tag := "%s v %s%s" % [fac, scout_kind, "" if rein else " (rein-in off, as 0.38.336)"]
	await _wait(600)            # (20 s: the computer is going)
	# two fit soldiers of the computer's, standing at the edge of its base toward the enemy
	var mine: Array = []
	var edge := _toward(g, 7.0)
	for i in 2:
		mine.append(g._add_unit(hunter, 1, edge + Vector2(0, 24 * i)))
	await _wait(30)
	# the scout: tough (it must not die and end the chase), into the base, then home across the map
	var s: Unit = g._add_unit(scout_kind, 0, _toward(g, 14.0))
	s.max_hp = 6000.0
	s.hp = 6000.0
	s.auto_work = false
	s.cmd_move(_toward(g, 4.0))
	var mid := (_home(g, 0) + _home(g, 1)) * 0.5
	var my_side := (_home(g, 1) - mid).normalized()      # (a point p is on our half when (p - mid).dot(my_side) > 0)
	var sent := false
	var started := false
	var t_run := -1.0
	var t_out := -1.0           # (the scout first past base + LEASH)
	var worst := 0.0            # (tiles past the base edge, the farthest any of our army got after the scout started home)
	var crossed := false
	var adopted := false
	var chasers := {}           # (every unit of ours that hunted or went after the scout)
	var hunted_by := {}         # (... of which AIScoutDeny's hunters: these must be home in time)
	var home_at := -1.0
	var t0 := g.clock
	while g.clock - t0 < 30.0 + RUN_S:
		await _wait(15)
		var sd: AIScoutDeny = ai.sd
		if sd == null:
			continue
		if not started and (sd.hunts.has(s) or s.position.distance_to(_toward(g, 4.0)) < 60.0 or g.clock - t0 > 20.0):
			started = true
			t_run = g.clock
			s.cmd_move(_home(g, 0))
		if started and not s.dead and (s.order != "move" or s.order_point.distance_to(_home(g, 0)) > 10.0):
			s.cmd_move(_home(g, 0))
		if sd.hunts.has(s):
			sent = true
		if started and t_out < 0.0 and sd.base_dist(s.position) > AIScoutDeny.LEASH * Defs.TILE:
			t_out = g.clock
		if not started:
			continue
		for u in g.army(1):
			if u.dead or u.is_air():
				continue
			if sd.hunters.has(u) or u.target == s or u.order_target == s:
				chasers[u] = true
			if sd.hunters.has(u):
				hunted_by[u] = true
			if not chasers.has(u):
				continue
			if not (sd.hunters.has(u) or sd.returning(u) or u.target == s or u.order_target == s or ai.harass != null and ai.harass.has(u)):
				continue                # (done with the scout: whatever the computer does with it now is not this chase)
			worst = maxf(worst, sd.base_dist(u.position) / Defs.TILE)
			if (u.position - mid).dot(my_side) < 0.0:
				crossed = true
			if ai.harass != null and ai.harass.has(u):
				adopted = true
		if t_out >= 0.0 and home_at < 0.0:
			var all_home := true
			for u in hunted_by:
				if is_instance_valid(u) and not u.dead and (sd.base_dist(u.position) > 1.0 * Defs.TILE or u.target == s):
					all_home = false
			if all_home:
				home_at = g.clock
	var said := []
	if ai.sd != null:
		for l in ai.sd.said:
			said.append("%d:%02d %s" % [int(l[0]) / 60, int(l[0]) % 60, l[1]])
	print("  %s: sent %s, scout past the leash at %s, worst %.1f tiles past the base, crossed %s, adopted %s, home %s s after" % [
		tag, sent, "%.0f" % t_out if t_out >= 0 else "never", worst, crossed, adopted,
		"%.0f" % (home_at - t_out) if home_at >= 0 and t_out >= 0 else "-"])
	for l in said.slice(maxi(0, said.size() - 6)):
		print("    ", l)
	if rein:
		check(sent or not chasers.is_empty(), "%s: the computer goes after the scout (hunt %s, chasers %d)" % [tag, sent, chasers.size()])
		check(t_out >= 0.0, "%s: the scout got out past the leash (the case ran)" % tag)
		check(worst <= MAX_PAST, "%s: no chaser more than %.0f tiles past its base (%.1f)" % [tag, MAX_PAST, worst])
		check(not crossed, "%s: no chaser in the enemy's half of the map" % tag)
		check(not adopted, "%s: the harass does not adopt the chasers" % tag)
		check(t_out < 0.0 or hunted_by.is_empty() or (home_at >= 0.0 and home_at - t_out <= BACK_S), "%s: the chasers are home within %.0f s" % [tag, BACK_S])
	else:
		print("INFO  %s: worst %.1f tiles past the base, crossed %s, adopted %s" % [tag, worst, crossed, adopted])
	main.queue_free()
	await process_frame
	AIScoutDeny.rein_on = true


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("only:"):
			only = String(a).substr(5)
	if only == "" or only == "clockwork":
		await _case("clockwork", "grub", "brood", "clock_soldier", "owls")
	if only == "" or only == "crown":
		await _case("crown", "grub", "brood", "cuirassier", "balanced")
	if only == "" or only == "brood":
		await _case("brood", "labourer", "crown", "raptor", "optimal")
	if only == "" or only == "clockwork":
		await _case("clockwork", "grub", "brood", "clock_soldier", "owls", false)
	print("TOTAL: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
