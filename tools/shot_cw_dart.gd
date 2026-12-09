extends SceneTree
## Screenshots of SWIFT DARTS (cw-dart, scripts/swift_dart.gd, docs/cw_dart.md): a Swift flying to a Spring Ballista, the
## Ballista loaded (the dart in its bow) with its command card, THROW DART aimed (the ring), the dart in flight, the burst.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_cw_dart.gd -- <outdir>
var main: Node
var g
var out := ""
var t := 0.0
var started := false


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "greenhold", "seed": 5, "slots": [
			{"who": "you", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
			{"who": "hard", "faction": "crown", "colour": 1, "side": 1, "strategy": "balanced"}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _snap(name: String, wait := 0.4) -> void:
	if wait > 0.0:
		await create_timer(wait).timeout
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _open(p: Vector2) -> Vector2:
	return g.cell_center(g.nearest_free(g.cell_of(g.on_map(p)), 10))


func _run() -> void:
	for ai in g.ais:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	g.explored.fill(1)
	g.players[0]["tech"]["swift_dart"] = true
	g.players[0]["gold"] = 5000
	var hall: Building = g.halls_of(0)[0]
	var spot := _open(hall.center() + Vector2(260, 220))
	var b: Unit = g._add_unit(Defs.BALLISTA_KIND, 0, spot)
	b.facing = Vector2.RIGHT
	var s: Unit = g._add_unit(Defs.CUCKOO, 0, _open(spot + Vector2(-220, -120)))
	g.camera.position = spot + Vector2(120, 0)
	g.dart_load_order([b])
	g.selection = [b, s]
	await _snap("01_swift_flies_to_ballista", 1.0)
	await create_timer(4.0).timeout
	g.selection = [b]
	b.selected = true
	b.facing = Vector2.RIGHT
	await _snap("02_loaded_card", 0.6)
	var at := b.position + Vector2(250, 10)
	var foes: Array = []
	for i in 6:
		var m: Unit = g._add_unit("musketeer", 1, at + Vector2((i % 3 - 1) * 18.0, (i / 3) * 20.0 - 10.0))
		m.max_hp = 9999.0
		m.hp = 9999.0
		m.cmd_hold()
		foes.append(m)
	g.hud.controls.mode = "cast"
	g.hud.controls.cast_spell = "dart"
	var mp: Vector2 = g.get_viewport().get_canvas_transform() * at
	Input.warp_mouse(mp)
	await _snap("03_throw_aimed", 0.5)
	g.hud.controls.mode = ""
	b.cooldown = 0.0
	b.loaded = true
	g.cast_order([b], "dart", at)
	for k in 30:
		await process_frame
		for c in g.get_children():
			if c is SwiftDart:
				await _snap("04_dart_in_flight", 0.12)
				break
		if FileAccess.file_exists(out + "/04_dart_in_flight.png"):
			break
	await _snap("05_burst", 0.45)
	quit(0)
