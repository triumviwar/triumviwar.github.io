extends SceneTree
## Screenshots of BUILDING GHOSTS (docs/building_ghosts.md): a Crown Barracks and a Clockwork Light Works placed as
## PLANS (the finished building, see-through) with soldiers walking through them, then the same once their builders
## have started them (solid, the first stage of construction):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_building_ghosts.gd -- /abs/prefix
## writes <prefix>_1_plan.png, <prefix>_2_started.png, <prefix>_3_clockwork_plan.png, <prefix>_4_clockwork_started.png.
var main


func _initialize() -> void:
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap() -> Image:
	paused = false
	await create_timer(0.6).timeout
	return root.get_viewport().get_texture().get_image()


func _wait_for(g, cond: Callable, sec: float) -> bool:
	var end: float = g.clock + sec
	while g.clock < end:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


## A plan of `kind` near the hall, one worker sent from `far` px away, a file of soldiers walking across it.
func _plan_and_walkers(g, t: int, kind: String, worker: String, soldier: String, far: float) -> Array:
	var hall = g.halls_of(t)[0]
	if kind == "barracks":
		g._add_building("cottage", t, g.find_spot(t, "cottage", hall, 5, 12, "far"), true)     # (a Barracks needs a Cottage)
	var spot: Vector2i = g.find_spot(t, kind, hall, 5, 10, "near")
	var home: Vector2 = hall.center()
	var w = g._add_unit(worker, t, home + Vector2(-far, 0))
	var b = g.place_building(t, kind, spot, [w])
	var r: Rect2 = b.rect()
	var men: Array = []
	for i in 5:
		var m = g._add_unit(soldier, t, Vector2(r.position.x - 60.0 - i * 22.0, r.get_center().y - 30.0 + i * 15.0))
		m.give({"o": "move", "p": Vector2(r.end.x + 120.0, r.get_center().y - 30.0 + i * 15.0)})
		men.append(m)
	return [b, r, men]


func _run() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	await process_frame
	main.start({"map": "greenhold", "seed": 4243, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "easy", "faction": "clockwork", "colour": 1, "side": 1}]})
	await process_frame
	var g = main.game
	g.hud.countdown = 0.0
	paused = false
	for ai in g.ais:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	g.reveal = true
	g.explored.fill(1)
	await create_timer(0.5).timeout
	g.players[0]["gold"] = 5000
	var a: Array = _plan_and_walkers(g, 0, "barracks", "labourer", "musketeer", 520.0)
	var b = a[0]
	var r: Rect2 = a[1]
	g.camera.zoom = Vector2(1.4, 1.4)
	g.camera.position = r.get_center()
	await _wait_for(g, func() -> bool: return a[2][2].position.x > r.get_center().x - 10.0, 12.0)
	var img: Image = await _snap()
	img.save_png(prefix + "_1_plan.png")
	await _wait_for(g, func() -> bool: return not b.ghost, 60.0)
	await _wait_for(g, func() -> bool: return b.progress > 0.08, 20.0)
	img = await _snap()
	img.save_png(prefix + "_2_started.png")

	# the Clockwork: a Light Works planned (its crate on the way) and started
	g.players[1]["gold"] = 5000
	g.players[1]["cogs"] = 5000
	var c: Array = _plan_and_walkers(g, 1, "movement_works", "winder", "clock_soldier", 420.0)
	var cb = c[0]
	var cr: Rect2 = c[1]
	g.camera.position = cr.get_center()
	await _wait_for(g, func() -> bool: return c[2][2].position.x > cr.get_center().x - 10.0, 12.0)
	img = await _snap()
	img.save_png(prefix + "_3_clockwork_plan.png")
	await _wait_for(g, func() -> bool: return cb.dead or not cb.ghost, 60.0)
	await _wait_for(g, func() -> bool: return cb.dead or cb.progress > 0.1, 30.0)
	img = await _snap()
	img.save_png(prefix + "_4_clockwork_started.png")
	quit(0)
