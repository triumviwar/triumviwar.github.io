extends SceneTree
## Pictures of the main menu's scheme of 2026-12-03 (PLAY, MULTIPLAYER, EXTRAS) and the UNRANKED page.
##   xvfb-run -a godot --resolution 1600x900 --script res://tools/shot_menu_scheme.gd -- <outdir> [lang] [pc|mobile]
var main
var out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	Settings.load_all()
	if a.size() > 1:
		Settings.language = a[1]
		Loc.set_lang(a[1])      # (Settings.apply leaves the words as they were: set them too)
	Settings.device = a[2] if a.size() > 2 else "pc"
	Settings.apply()
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String) -> void:
	await create_timer(0.8).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	await create_timer(0.5).timeout
	for g in ["", "play", "multi", "extras", "camp", "ww"]:
		main.menu_group = g
		main.show_menu()
		await _snap("menu_" + (g if g != "" else "top"))
	main.show_online()
	await _snap("unranked")
	CampaignMenu.friend = true
	main.show_campaign()
	await _snap("campaign_friend")
	CampaignMenu.friend = false
	quit()
