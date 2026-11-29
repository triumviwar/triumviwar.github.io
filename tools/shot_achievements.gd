extends SceneTree
## Pictures of the ACHIEVEMENTS page and the banner for docs/achievements.md (a few earned, in a test file only).
##   xvfb-run -s "-screen 0 1920x1080x24" godot --script res://tools/shot_achievements.gd -- --resolution 1280x720
## Writes docs/shots/achievements/page_<device>.png and banner.png.
var main: Node
const OUT := "res://docs/shots/achievements"


func _initialize() -> void:
	Settings.load_all()
	Loc.set_lang("en")
	Achievements.reset_for_test("user://achievements_shot.json")
	Achievements.test_args = []
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(ProjectSettings.globalize_path(OUT + "/" + name + ".png"))
	print("saved ", name)


func _run() -> void:
	await process_frame
	Achievements.quiet = true
	for id in ["canister", "surrender", "softly", "two_fires", "last_stroke"]:
		Achievements.unlock(id)
	Achievements._set_prog("nine", ["crown>brood", "crown>clockwork", "brood>crown"])
	for dev in ["pc", "mobile"]:
		Settings.device = dev
		Settings.apply()
		main.show_achievements()
		await _shot("page_" + dev)
	Achievements.quiet = false
	main.show_menu()
	Achievements.unlock("hydra")
	await create_timer(1.0).timeout
	await _shot("banner")
	Achievements.reset_for_test("user://achievements_shot.json")
	quit(0)
