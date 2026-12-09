extends SceneTree
## SCOUTING THROUGH THE GAME (ai-scouting, scripts/ai_scout_mid.gd, docs/ai_scouting.md): for each faction's computer
##  - LOOKS: from LOOK_FROM on a fast unit goes to look at the enemy, comes back, and another look follows later;
##    a scout that meets something that can catch it turns home; with `looks_on` off nothing goes;
##  - THE RECKONING counts what the enemy can have rebuilt since the last good look (more economy seen = more);
##  - LOOK FIRST: a push with no fresh look waits and sends a scout, goes after LOOK_WAIT at the latest; a push whose look
##    sees too much is CALLED OFF; with an outlying hall far from that army it is RE-AIMED there.
##   godot --headless --fixed-fps 30 --script res://tools/test_ai_scouting.gd
const SM := preload("res://scripts/ai_scout_mid.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _start(fac: String, foe_fac := "crown") -> Array:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": "greenhold", "seed": 5, "slots": [
		{"who": "human", "faction": foe_fac, "colour": 0, "side": 0, "strategy": "balanced"},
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
	return [main, g, ai]


func _fast(fac: String) -> String:
	return {"crown": "cuirassier", "clockwork": "cuckoo", "brood": "raptor"}[fac]


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	for fac in ["crown", "clockwork", "brood"]:
		await _case_looks(fac)
	await _case_reckon()
	await _case_gate()
	print("RESULT: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)


## Looks through the game: a trip at LOOK_FROM, back home, a second trip later; a danger turns it home; switch off: none.
func _case_looks(fac: String) -> void:
	var r: Array = await _start(fac)
	var main: Node = r[0]
	var g: Game = r[1]
	var ai: AI = r[2]
	var sm = ai.smid()
	var home := g.start_mid(1)
	var u: Unit = g._add_unit(_fast(fac), 1, home + Vector2(40, 40))
	g.clock = SM.LOOK_FROM + 1.0
	sm.main_seen = -999.0
	sm.next_trip = 0.0
	sm.tick(1.0)
	check(not sm.trip.is_empty() and sm.trip["u"] == u, "%s: a look goes out after %d s with its %s" % [fac, int(SM.LOOK_FROM), _fast(fac)])
	check(ai._on_errand(u), "%s: the scout is on an errand (the army leaves it be)" % fac)
	var wps: Array = sm.trip.get("wps", [])
	check(wps.size() >= 2 and (wps[-1] as Vector2).distance_to(home) < 2.0 * Defs.TILE, "%s: the trip ends at home (%d stops)" % [fac, wps.size()])
	var first: Vector2 = wps[0] if not wps.is_empty() else Vector2.ZERO
	check(first.distance_to(g.start_mid(0)) < first.distance_to(home), "%s: its first stop is on the enemy's side" % fac)
	# danger: an enemy Horseman next to it turns it home
	var foe_r: Unit = g._add_unit("cuckoo" if u.is_air() else "cuirassier", 0, u.position + Vector2(60, 0))      # (a flyer: something that hits flyers)
	await _wait(2)
	sm.tick(1.0)
	check(sm.trip.is_empty() or int(sm.trip["i"]) == (sm.trip["wps"] as Array).size() - 1, "%s: a fast enemy that can hit it beside it: the scout turns home" % fac)
	foe_r.dead = true
	g.units.erase(foe_r)
	foe_r.queue_free()
	# the trip ends (simulated: it is home) and the next one is scheduled LOOK_EVERY later
	sm._end_trip("back")
	check(sm.next_trip >= g.clock + SM.LOOK_EVERY - 1.0, "%s: the next look in %d s" % [fac, int(sm.next_trip - g.clock)])
	g.clock = sm.next_trip + 1.0
	sm.main_seen = -999.0
	sm.tick(1.0)
	check(not sm.trip.is_empty(), "%s: a second look goes out later in the game" % fac)
	var n_before: int = sm.n["trips"]
	sm.release_all()
	SM.looks_on = false
	g.clock += 400.0
	sm.next_trip = 0.0
	sm.tick(1.0)
	check(sm.trip.is_empty() and sm.n["trips"] == n_before, "%s: `scoutmid:off`: no look goes" % fac)
	SM.looks_on = true
	main.queue_free()
	await _wait(3)


## The reckoning: alive + what can be rebuilt since the last look; more economy seen = more.
func _case_reckon() -> void:
	var r: Array = await _start("clockwork", "brood")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai: AI = r[2]
	var sm = ai.smid()
	sm.foe = 0
	g.clock = 600.0
	var home := g.start_mid(1)
	var seen: Array = []
	for i in 6:
		seen.append(g._add_unit("raptor", 0, home + Vector2(30 * i, 90)))
	await _wait(3)
	sm._remember()
	var alive: float = sm.alive()
	check(alive > 100.0, "the Raptors seen are remembered (%d)" % int(alive))
	sm.last_look = g.clock
	check(absf(sm.reckon() - alive) < 1.0, "just looked: the reckoning is what was seen (%d)" % int(sm.reckon()))
	sm.last_look = g.clock - 120.0
	var rk1: float = sm.reckon()
	check(rk1 > alive + 500.0, "2 minutes since the last look: the reckoning adds the rebuild (%d = %d seen + %d)" % [int(rk1), int(alive), int(sm.rebuilt())])
	var r0: float = sm.rebuild_rate()
	var dummy: Unit = g._add_unit("raptor", 0, home + Vector2(-400, 90))
	for i in 6:
		sm._bld[9000 + i] = [dummy, "farm", Vector2(100, 100), g.clock]       # (stand-ins for six economy buildings seen)
	var r1: float = sm.rebuild_rate()
	check(r1 >= r0, "more economy seen, a bigger rebuild (%d -> %d a minute)" % [int(r0), int(r1)])
	for i in 6:
		sm._bld.erase(9000 + i)
	# our kills strike them off
	for u in seen:
		u.dead = true
	sm._remember()
	check(sm.alive() < 1.0, "the Raptors killed are struck off the reckoning")
	main.queue_free()
	await _wait(3)


## Look first, call off, re-aim.
func _case_gate() -> void:
	var r: Array = await _start("crown", "clockwork")
	var main: Node = r[0]
	var g: Game = r[1]
	var ai: AI = r[2]
	var sm = ai.smid()
	sm.foe = 0
	g.clock = 700.0
	var target := g.start_mid(0)
	var home := g.start_mid(1)
	# no fresh look: it waits and a scout goes
	var u: Unit = g._add_unit("cuirassier", 1, home + Vector2(50, 50))
	sm.main_seen = -999.0
	sm._bld.clear()
	var ok: bool = sm.go_ok("wave", 1500.0, target, 0.0, [], true)
	check(not ok and not sm.trip.is_empty() and sm.trip["u"] == u, "no fresh look: the wave waits and a Horseman goes to look")
	g.clock += SM.LOOK_WAIT + 1.0
	ok = sm.go_ok("wave", 1500.0, target, 0.0, [], true)
	check(not ok, "the scout is still on its way after %d s: the wave still waits" % int(SM.LOOK_WAIT))
	g.clock += SM.LOOK_WAIT_MAX - SM.LOOK_WAIT
	ok = sm.go_ok("wave", 1500.0, target, 0.0, [], true)
	check(ok and sm.n["look_timeouts"] == 1, "the look takes too long: the wave goes after %d s (nothing known guards it)" % int(SM.LOOK_WAIT_MAX))
	# a fresh look that saw a big army there: called off
	sm.main_seen = g.clock
	for i in 12:
		var e: Unit = g._add_unit("clock_soldier", 0, target + Vector2(20 * i, 0))
		sm._mem[e.get_instance_id()] = [e, 150.0, g.clock, e.position]
	ok = sm.go_ok("wave", 1000.0, target, 0.0, [], false)
	check(not ok and sm.n["calloffs"] == 1, "the look saw %d at the target against 1000: called off" % int(sm.guard_of(target)))
	ok = sm.go_ok("wave", 1100.0, target, 0.0, [], false)
	check(not ok, "called off: not again at once with about the same army")
	# re-aim: an outlying hall far from that army
	sm._off.clear()
	var far := home.lerp(target, 0.5) + Vector2(0, 30 * Defs.TILE)
	sm._bld[7777] = [u, "clocktower", far, g.clock]       # (a stand-in entity for an outlying hall seen)
	ok = sm.go_ok("wave", 1000.0, target, 0.0, [], true)
	var aimed: Vector2 = sm.aim("wave", target)
	check(ok and aimed.distance_to(target) > SM.ALT_FAR * Defs.TILE * 0.9, "re-aimed at an outlying hall instead of the guarded main")
	check(sm.aim("wave", target) == target, "the re-aim is used once")
	# a strong push goes
	ok = sm.go_ok("wave", 5000.0, target, 0.0, [], true)
	check(ok, "a push worth 5000 against 1800 seen goes")
	# the reckoning gate (the counter-attack's): mine under the reckoning x k holds
	sm.last_look = g.clock - 150.0
	ok = sm.go_ok("counter", sm.alive() * 0.9, target, 1.1, [], false)
	check(not ok and sm.n["reckon_holds"] >= 1, "the counter-attack holds under the reckoning (%d)" % int(sm.reckon()))
	SM.reckon_on = false
	SM.lookfirst_on = false
	ok = sm.go_ok("counter", 10.0, target, 1.1, [], false)
	check(ok, "`reckon:off` + `lookfirst:off`: the gate lets everything go")
	SM.reckon_on = true
	SM.lookfirst_on = true
	main.queue_free()
	await _wait(3)
