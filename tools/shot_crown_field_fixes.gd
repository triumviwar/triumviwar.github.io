extends SceneTree
## CROWN FIELD FIXES pictures (docs/crown_field_fixes.md, docs/shots/crown_field_fixes/):
##  musket: a Musketeer on HOLD aims at a Brute that steps out of his reach mid-shot; 2 s later (frozen in his shot with
##          `-- cffphase:off`, standing easy with the fix)
##  guns:   the Crown computer's siege push falls back with 14 Raptors on it; 6 s later (the guns walking away limbered
##          with `-- cffback:off`, set up and firing with the fix)
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 960x600 --fixed-fps 30 --script res://tools/shot_crown_field_fixes.gd -- <outdir> <musket|guns> <name>
var main: Node
var g
var out := ""
var what := "musket"
var name_ := "shot"
var t := 0.0
var started := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	what = a[1]
	name_ = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		var me := {"who": "you", "faction": "crown", "colour": 0, "side": 0} if what == "musket" else \
				{"who": "hard", "faction": "crown", "colour": 0, "side": 0, "strategy": "siege"}
		seed(5501)
		main.start({"map": "greenhold", "seed": 5501, "slots": [me,
			{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 0.8:
		started = true
		for ai in g.ais:
			if ai.team != 0:
				ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func _wait(s: float, cond := Callable()) -> bool:
	var end: float = g.clock + s
	while g.clock < end:
		await physics_frame
		if cond.is_valid() and cond.call():
			return true
	return false


func _spawn(kind: String, tm: int, p: Vector2) -> Unit:
	var c: Vector2i = g.nearest_free(g.cell_of(g.on_map(p)), 6)
	return g._add_unit(kind, tm, g.cell_center(c))


func _shot(p: Vector2, z: float) -> void:
	g.camera.position = p
	g.camera.zoom = Vector2(z, z)
	g.camera.reset_smoothing()
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])


func _run() -> void:
	var home: Vector2 = Vector2(g.starts[0]) * Defs.TILE
	var mid := Vector2(Game.W, Game.H) * Defs.TILE * 0.5
	if g.get("fog_on") != null:
		g.fog_on = false
	if what == "musket":
		var at: Vector2 = mid.lerp(home, 0.5)
		var line: Array = []
		for i in 8:
			var m := _spawn("musketeer", 0, at + Vector2((i % 4) * 26 - 40, (i / 4) * 26))
			line.append(m)
		await _wait(0.3)
		for m in line:
			m.cmd_hold()
		var u: Unit = line[1]
		var foe := _spawn("brute", 1, at + Vector2(170, -10))
		foe.process_mode = Node.PROCESS_MODE_DISABLED
		await _wait(12.0, func() -> bool: return u.phase == "strike")
		foe.position = at + Vector2(1600, 0)
		g.note_move(foe)
		await _wait(2.0)
		await _shot(at + Vector2(0, 10), 3.0)
	else:
		var ai = null
		for a in g.ais:
			if a.team == 0:
				ai = a
		var s = ai.siege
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
		var away: Vector2 = (at - home).normalized()
		for i in 14:
			var r := _spawn("raptor", 1, at + away * 420.0 + Vector2((i % 7) * 26 - 80, (i / 7) * 26))
			r.cmd_move(at, true)
		s._retreat("the picture")
		await _wait(6.0)
		var c := Vector2.ZERO
		for gu in guns:
			c += gu.position
		await _shot(c / 3.0, 1.6)
	quit(0)
