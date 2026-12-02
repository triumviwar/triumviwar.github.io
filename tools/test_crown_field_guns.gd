extends SceneTree
## THE GUNS DO NOT RUN FROM FASTER BITERS (crown-field-fixes 2, docs/crown_field_fixes.md; the owner's cannons_in_gate.png):
## the Crown computer's siege push falls back with Raptors on it. Before the fix the guns limbered and walked home at 38
## while the Raptors ran at 92: they were caught on the road one by one.
##  [stand]   as the Raptors come up (within 8 s) every gun with Raptors near is setting up or set, and the muskets near it fight
##  [home]    the push falls back to the home post (behind the natural's gate when there is one), not the main's rally
##  [count]   (printed) guns alive and Raptors killed after 25 s, for `-- cffback:off` against the default
##   godot --headless --fixed-fps 30 --script res://tools/test_crown_field_guns.gd [-- cffback:off]
var main: Node
var g: Game
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(s: float, cond := Callable()) -> bool:
	var end: float = g.clock + s
	while g.clock < end:
		await physics_frame
		if cond.is_valid() and cond.call():
			return true
	return false


func _spawn(kind: String, t: int, p: Vector2) -> Unit:
	var c: Vector2i = g.nearest_free(g.cell_of(g.on_map(p)), 6)
	return g._add_unit(kind, t, g.cell_center(c))


func _run() -> void:
	var off := OS.get_cmdline_user_args().has("cffback:off")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(5501)
	main.start({"map": "greenhold", "seed": 5501, "slots": [
		{"who": "hard", "faction": "crown", "colour": 0, "side": 0, "strategy": "siege"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	await _wait(1.0)
	var ai = null
	for a in g.ais:
		if a.team == 0:
			ai = a
		else:
			a.process_mode = Node.PROCESS_MODE_DISABLED
	var s = ai.siege
	var home: Vector2 = Vector2(g.starts[0]) * Defs.TILE
	var mid := Vector2(Game.W, Game.H) * Defs.TILE * 0.5
	var at: Vector2 = mid.lerp(home, 0.15)
	var guns: Array = []
	var line: Array = []
	for i in 3:
		var gun := _spawn("cannon", 0, at + Vector2(i * 40, 0))
		gun.harnessed = true
		guns.append(gun)
	for i in 10:
		line.append(_spawn("musketeer", 0, at + Vector2((i % 5) * 30 - 60, 50 + (i / 5) * 30)))
	await _wait(0.5)
	for u in guns + line:
		s.men[u] = true
	s.v0 = 9999.0
	s.state = "march"
	s.cur = {"t0": g.clock, "guns": 3, "broke": {}}
	var foes: Array = []
	var away: Vector2 = (at - home).normalized()
	for i in 14:
		var r := _spawn("raptor", 1, at + away * 420.0 + Vector2((i % 7) * 26 - 80, (i / 7) * 26))
		r.cmd_move(at, true)
		foes.append(r)
	s._retreat("test")
	var fought := [0]      # (a box: a lambda keeps its own copy of a plain number)
	var stood: bool = await _wait(8.0, func() -> bool:
		fought[0] = maxi(fought[0], line.filter(func(m: Unit) -> bool: return not m.dead and m.order == "amove").size())
		return guns.all(func(gu: Unit) -> bool: return gu.dead or gu.tesla_mode != "packed"))
	if off:
		print("(off) guns set within 8 s: %s" % stood)
	else:
		check(stood, "[stand] every gun sets up as the Raptors come up (within 8 s) with Raptors on it")
		await _wait(0.5, func() -> bool:
			fought[0] = maxi(fought[0], line.filter(func(m: Unit) -> bool: return not m.dead and m.order == "amove").size())
			return false)
		check(fought[0] >= 3, "[stand] the muskets near the guns turn and fight (%d)" % fought[0])
	var to: Vector2 = preload("res://scripts/crown_field.gd").retreat_to(s)
	var want: Vector2 = ai.ch.home_front(ai._front())
	check(to.distance_to(want) < 1.0, "[home] the push falls back to the home post %s (the main's rally %s)" % [to, ai._front()])
	await _wait(25.0)
	var alive := guns.filter(func(gu: Unit) -> bool: return not gu.dead).size()
	var killed := foes.filter(func(r: Unit) -> bool: return r.dead).size()
	var men := line.filter(func(m: Unit) -> bool: return not m.dead).size()
	print("[count] %s: guns alive %d of 3, Musketeers alive %d of 10, Raptors killed %d of 14" % ["off" if off else "on", alive, men, killed])
	# [walk] a gun on a plain move home, limbered, with Raptors running it down: it stands and fights (rule 4)
	var CFF = preload("res://scripts/crown_field.gd")
	var at2: Vector2 = mid.lerp(home, 0.3) + Vector2(0, 200)
	var g2 := _spawn("cannon", 0, at2)
	g2.harnessed = true
	await _wait(0.3)
	g2.cmd_move(home)
	var foes2: Array = []
	for i in 6:
		var r2 := _spawn("raptor", 1, at2 + (at2 - home).normalized() * 380.0 + Vector2(i * 24, 0))
		r2.cmd_attack(g2)
		foes2.append(r2)
	var stood2: bool = await _wait(8.0, func() -> bool: return g2.dead or g2.tesla_mode != "packed")
	if off:
		print("(off) the walking gun set up: %s" % stood2)
	elif OS.get_cmdline_user_args().has("cffwalk:off"):
		print("(walk off) the walking gun set up: %s" % stood2)
	else:
		check(stood2 and CFF.walk_stands > 0, "[walk] a gun walking home with Raptors on it sets up and fights (stands %d)" % CFF.walk_stands)
	await _wait(20.0)
	print("[walk count] gun alive %s, Raptors killed %d of 6" % [not g2.dead, foes2.filter(func(r: Unit) -> bool: return r.dead).size()])
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
