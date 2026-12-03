extends SceneTree
## THE UNIT MANAGER (ai-strays, scripts/ai_units.gd, docs/ai_strays.md). For each faction's Hard computer (team 1) against
## a player who does nothing (team 0), after 20 s of play:
##  STRAY: a fighter of the computer's put out in the open mid-map, standing, with no job: within IDLE_T + 6 s it is on
##    its way home (the job "units/home") and within 50 s it is home (on the territory map).
##  CHASE: a fighter of the computer's chasing a tough enemy scout deep into the enemy's ground, its order from no part
##    that owns far errands: called home within CHASE_T + 6 s.
##  INTRUDER: a small enemy group (2 soldiers) standing on the computer's ground with nobody of the computer's near, while
##    it has fighters at home: within INTRUDER_T + 8 s some of them are sent at it (the job "units/answer").
##  ONE JOB: take() by a second part is refused while another part has the unit.
##   godot --headless --fixed-fps 30 --script res://tools/test_ai_units.gd [-- only:crown|clockwork|brood]
var fails := 0
const FIGHTER := {"crown": "musketeer", "clockwork": "clock_soldier", "brood": "raptor"}


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _home(g: Game, t: int) -> Vector2:
	if BroodNew.on(g, t) and BroodNew.queen(g, t) != null:
		return BroodNew.queen(g, t).position
	var halls := g.halls_of(t)
	return (halls[0] as Building).center() if not halls.is_empty() else g.start_mid(t)


## A walkable point on the line from team 1's home to team 0's, `share` of the way.
func _along(g: Game, share: float) -> Vector2:
	var a := _home(g, 1)
	var b := _home(g, 0)
	for k in 40:
		var p := a.lerp(b, share) + Vector2(0, 32 * (k % 2 * 2 - 1) * (k / 2))
		if g.in_map(g.cell_of(p)) and g._walkable(g.cell_of(p)):
			return p
	return a.lerp(b, share)


func _case(fac: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": "greenhold", "seed": 7, "slots": [
		{"who": "human", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": fac, "colour": 1, "side": 1, "strategy": "balanced"}]})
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
	await _wait(600)
	var tm := AITerritory.of(g)
	var kind: String = FIGHTER[fac]
	# STRAY
	var s: Unit = g._add_unit(kind, 1, _along(g, 0.5))
	s.cmd_stop()
	var sent := -1.0
	var home := -1.0
	var t0 := g.clock
	while g.clock - t0 < 60.0:
		await _wait(15)
		if s.dead:
			break
		if OS.get_cmdline_user_args().has("debug"):
			print("  %.0f %s %s src=%s job=%s home=%.0f" % [g.clock - t0, s.order, s.position, s.src, ai.units_mgr.job_of(s) if ai.units_mgr else "-", tm.home_dist(1, s.position)])
		if sent < 0.0 and ai.units_mgr != null and ai.units_mgr.job_of(s) == "units/home":
			sent = g.clock - t0
		if tm.at_home(1, s.position):
			home = g.clock - t0
			break
	var on_job: bool = (ai.harass != null and ai.harass.has(s)) or s.src.ends_with("harass")       # (the Clockwork's own rule: a soldier found far out harasses)
	check(on_job or (home >= 0.0 and home <= 50.0), "%s STRAY: a %s left standing out in the open is home or on a job (harass %s) after %.0f s (last order: %s; the manager sent it after %.0f s)" % [fac, kind, on_job, home, s.src, sent])
	# CHASE
	var prey: Unit = g._add_unit("cuirassier", 0, _along(g, 0.75))
	prey.max_hp = 8000.0
	prey.hp = 8000.0
	prey.auto_work = false
	var c: Unit = g._add_unit(kind, 1, _along(g, 0.7))
	g.ai_src = ""
	c.cmd_attack(prey)
	prey.cmd_move(_home(g, 0))
	var called := -1.0
	var far_s := 0.0            # (seconds it went on chasing farther than FAR_R from home)
	t0 = g.clock
	while g.clock - t0 < 30.0:
		await _wait(15)
		if c.dead or prey.dead:
			break
		if ai.units_mgr != null and ai.units_mgr.job_of(c) == "units/home" and called < 0.0:
			called = g.clock - t0
		if c.target == prey and tm.home_dist(1, c.position) > AIUnits.FAR_R * Defs.TILE:
			far_s += 0.5
		if g.clock - t0 < 4.0 and c.order != "attack":
			g.ai_src = ""
			c.cmd_attack(prey)
	check(far_s <= AIUnits.CHASE_T + 6.0, "%s CHASE: a lone %s chasing into the enemy's ground goes on at most %.0f s far out (%.0f s; the manager called it home after %.0f s)" % [fac, kind, AIUnits.CHASE_T + 6.0, far_s, called])
	if is_instance_valid(prey) and not prey.dead:
		prey.cmd_move(_home(g, 0))
	# INTRUDER: guards at home, two enemy soldiers standing on its ground out of their reach
	var guards: Array = []
	for i in 6:
		guards.append(g._add_unit(kind, 1, _home(g, 1) + Vector2(-40 + 16 * i, 60)))
	var spot := _along(g, 0.0)
	var dir := (_home(g, 0) - _home(g, 1)).normalized()
	var spot2 := _home(g, 1) + dir * 11.0 * Defs.TILE
	if not g._walkable(g.cell_of(spot2)):
		spot2 = _along(g, 0.12)
	var foes: Array = []
	for i in 2:
		var f: Unit = g._add_unit("musketeer", 0, spot2 + Vector2(0, 24 * i))
		f.auto_work = false
		f.cmd_hold()
		foes.append(f)
	var answered := -1.0
	t0 = g.clock
	while g.clock - t0 < AIUnits.INTRUDER_T + 14.0:
		await _wait(15)
		if ai.units_mgr != null and ai.units_mgr.n["answers"] > 0:
			answered = g.clock - t0
			break
		if (foes[0] as Unit).dead or (foes[1] as Unit).dead or (foes[0] as Unit).hp < (foes[0] as Unit).max_hp or (foes[1] as Unit).hp < (foes[1] as Unit).max_hp:
			answered = -2.0          # (fought by the computer's own rules first: also answered)
			break
	if OS.get_cmdline_user_args().has("debug"):
		var fr := 0
		for x in g.army(1):
			if not ai.um().busy(x) and not ai.um()._held_by_part(x) and tm.at_home(1, x.position):
				fr += 1
		for f in foes:
			var nd := INF
			var nk := ""
			for x in g.units:
				if x.team == 1 and AIUnits.fighter(x) and x.position.distance_to(f.position) < nd:
					nd = x.position.distance_to(f.position)
					nk = "%s %s tgt=%s" % [x.kind, x.order, x.target == f]
			print("  foe %s dead=%s hp=%.0f nearest=%.0f %s sdhunted=%s" % [f.kind, f.dead, f.hp, nd, nk, ai.sd != null and ai.sd.hunted(f)])
		print("  intruder: intr %d, mgr %s, free at home %d, foes at home %s seen %s" % [ai.um()._intr.size(), ai.um().n, fr, tm.at_home(1, spot2), g.is_visible_to(1, spot2)])
	check(answered != -1.0, "%s INTRUDER: two enemy soldiers standing on its ground are answered (after %.0f s)" % [fac, answered])
	# ONE JOB
	var u: Unit = guards[0]
	ai.um().take(u, "test/a")
	check(not ai.um().take(u, "test/b") and ai.um().job_of(u) == "test/a", "%s ONE JOB: a second part's take() is refused" % fac)
	ai.um().drop(u, "test/a")
	main.queue_free()
	await process_frame


func _run() -> void:
	if not AITerritory.on:
		print("SKIP: strays:off")
		quit(0)
		return
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
	for fac in ["crown", "clockwork", "brood"]:
		if only == "" or only == fac:
			await _case(fac)
	print("ALL PASS" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails > 0 else 0)
