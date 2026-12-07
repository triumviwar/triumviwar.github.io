extends SceneTree
## Pictures of THE WORLD WAR's regions on each painted sheet (docs/ww_fit.md): for every side's sheet, the whole world
## and close-ups (Europe, the Mediterranean, the Caribbean, the Far East, Brazil), as a player sees them.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_ww_fit.gd -- <outdir>
var main
var out := ""
const SPOTS := {"europe": ["paris", 2.4], "mediterranean": ["rome", 4.0], "caribbean": ["caribbean", 3.0],
	"far_east": ["canton", 2.6], "brazil": ["minas", 2.6]}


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
		var p := WWPage.show_war(main, w)
		for i in 80:              # (the computers before this side play first; their reports are closed)
			await create_timer(0.1).timeout
			p._close_overlay()
			if w.current() == f and i > 6:
				break
		await create_timer(0.3).timeout
		p._close_overlay()
		p._select("", "")
		p.map.free_rect = Rect2()
		p.map.show_rect(p.map.world_rect())
		await _snap("%s_world" % f)
		for k in SPOTS:
			p.map.focus(String(SPOTS[k][0]), float(SPOTS[k][1]))
			await _snap("%s_%s" % [f, k])
		p.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://worldwar/shot_war.json"))
	quit()
