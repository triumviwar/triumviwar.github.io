extends SceneTree
## Pictures of THE WORLD WAR's painted maps (owner 2026-12-03): the King's map when a person plays the Crown, the brass
## map for the Clockwork, the Naturalist's chart for the Brood (WWMap.SKIN_OF), the whole world and zoomed on Rome.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_ww_skins.gd -- <outdir>
var main
var out := ""


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	await create_timer(0.5).timeout
	for f in ["crown", "clockwork", "brood"]:
		var pl := {"crown": "normal", "clockwork": "normal", "brood": "normal"}
		pl[f] = "you"
		var w := WWWar.make({"players": pl, "seed": 4, "name": "shot_war"})
		var t0 := Time.get_ticks_msec()
		var p := WWPage.show_war(main, w)
		await process_frame
		p._close_overlay()
		p._select("", "")
		print("%s: skin '%s', built in %d ms" % [f, p.map.skin, Time.get_ticks_msec() - t0])
		p.map.show_rect(p.map.world_rect())
		await _snap("%s_world" % f)
		p.map.focus(w.capital(f), 3.0)
		await _snap("%s_capital" % f)
		p.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://worldwar/shot_war.json"))
	quit()
