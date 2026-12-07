extends SceneTree
## Pictures of the spectator's camera and vision (spectator-camera, owner 2026-12-06): a computer match watched to `at`
## seconds, then the four views (free / locked x all vision / theirs), each with the VIEW list open.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --script res://tools/shot_spectator_camera.gd -- \
##       out:/abs/dir [at:300] [lang:en]
## Writes <out>/view_free_all.png, view_free_theirs.png, view_locked_all.png, view_locked_theirs.png (kept in
## docs/shots/spectator_camera/ as .jpg, with cursors.png: the Brood cursors before / after and the watching set).
var main: Node
var out := "/tmp/spectator_camera_shots"
var at := 300.0
var lang := "en"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"out": out = kv[1]
			"at": at = float(kv[1])
			"lang": lang = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	Loc.set_lang(lang)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	await process_frame
	Spectator.last_locked = false
	Spectator.last_all = true
	main.start({"map": "twin_crowns", "seed": 7, "slots": [
		{"who": "hard", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	paused = false
	if g.ai_story and g.ai_story.narrator:
		g.ai_story.narrator.fake = true
		g.ai_story.narrator.available = true
	while g.clock < at:
		await process_frame
	var h: Building = g._own_hall(0)
	for v in [[false, true, "free_all"], [false, false, "free_theirs"], [true, true, "locked_all"], [true, false, "locked_theirs"]]:
		g.spectator.set_view(v[0], v[1], 0, true)
		if not v[0]:
			g.camera.position = h.global_position + Vector2(500, 300) if h else g.camera.position
		g.hud.view_open = true
		for i in 60:
			await process_frame          # (locked: the director has a second to reach its point)
		await _shot(g, "view_%s.png" % v[2])
	g.hud.view_open = false
	main._to_menu()
	quit(0)


func _shot(g: Game, file: String) -> void:
	g.hud._sig.clear()
	g.hud._redraw_t = 0.0
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out.path_join(file))
	print("SHOT ", file)
	RenderingServer.render_loop_enabled = false
