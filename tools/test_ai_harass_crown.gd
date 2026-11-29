extends SceneTree
## AI-HARASS-CROWN (docs/ai_harass_crown.md): the Crown computer's answer to a small raid (scripts/ai_harass_crown.gd "raid").
## A Hard Crown on Greenhold, its enemy's computer off; 8 Musketeers by its hall; 2 enemy Horsemen come at its Farm.
##  - a squad goes to the raid, worth at least twice the raiders, and the rest of the army stays (not the whole army);
##  - the squad is not counted in the army the waves and the post use (AICrown._on_errand);
##  - the economy's raid rules step aside while the squad answers it (_raided false);
##  - once the raiders are gone the squad is let go;
##  - a slow force of 6 Musketeers is no raid (the shared defence meets it: test_crown_line).
## Run: godot --headless --fixed-fps 30 --script res://tools/test_ai_harass_crown.gd
var main: Node
var g: Game
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _until(clock: float, cond := Callable()) -> void:
	while g.clock < clock and not g.over:
		await physics_frame
		if cond.is_valid() and cond.call():
			return


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(4242)
	main.start({"map": "greenhold", "seed": 4242, "slots": [
		{"who": "hard", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "crown", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false


func _ai(t: int):
	for a in g.ais:
		if a.team == t:
			return a
	return null


func _spawn(kind: String, t: int, p: Vector2) -> Unit:
	var c: Vector2i = g.nearest_free(g.cell_of(g.on_map(p)), 6)
	return g._add_unit(kind, t, g.cell_center(c))


func _run() -> void:
	await _start()
	await _until(2.0)
	var ai = _ai(0)
	_ai(1).process_mode = Node.PROCESS_MODE_DISABLED
	check(AIHarassCrown.sw("raid") and ai.hc().on("raid"), "the raid answer is on for the Hard Crown computer")
	var hall: Building = g.halls_of(0)[0]
	var home: Vector2 = hall.center()
	var mine: Array = []
	for i in 8:
		mine.append(_spawn("musketeer", 0, home + Vector2(-60 + (i % 4) * 30, 90 + (i / 4) * 30)))
	var farms: Array = ai._mine("farm")
	var farm: Building = farms[0] if not farms.is_empty() else hall
	var away: Vector2 = farm.center() + (farm.center() - home).normalized() * 90.0
	var raiders: Array = []
	for i in 2:
		var r := _spawn("cuirassier", 1, away + Vector2(i * 30, 0))
		r.cmd_hold()
		raiders.append(r)
	await _until(g.clock + 6.0, func() -> bool: return not ai.ahc.squad.is_empty())
	await _until(g.clock + 2.0)
	print("   threat %s, stats %s, det %d" % [str(ai._threat()), str(ai.ahc.stats), ai._det.size()])
	var squad: Array = ai.ahc.squad.keys()
	var sv := 0.0
	for u in squad:
		sv += ai._unit_value(u)
	var rv := 0.0
	for r in raiders:
		rv += ai._unit_value(r)
	print("   squad %d men worth %d against the raid worth %d" % [squad.size(), int(sv), int(rv)])
	check(squad.size() >= 2 and sv >= rv * 1.9, "a squad worth twice the raid goes (%d men, %d against %d)" % [squad.size(), int(sv), int(rv)])
	check(squad.size() < mine.size(), "not the whole army (%d of %d)" % [squad.size(), mine.size()])
	check(squad.all(func(u: Unit) -> bool: return ai._on_errand(u)), "the squad is out of the army the waves and the post use")
	check(not ai._raided(), "the economy's raid rules step aside while the squad answers the raid")
	for r in raiders:
		r.die()
	await _until(g.clock + 4.0, func() -> bool: return ai.ahc.squad.is_empty())
	check(ai.ahc.squad.is_empty(), "the raid gone, the squad is let go")
	# a slow force: no raid
	var at: Vector2 = farm.center() + (farm.center() - home).normalized() * 120.0
	var foes: Array = []
	for i in 6:
		var f := _spawn("musketeer", 1, at + Vector2((i % 3) * 26, (i / 3) * 26))
		f.cmd_hold()
		foes.append(f)
	await _until(g.clock + 3.0)
	ai.ahc._small_t = -1.0
	check(not ai.ahc.small_raid(ai.game.army(0), ai._threats()), "6 enemy Musketeers are no raid: the shared defence meets them")
	print("test_ai_harass_crown: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)
