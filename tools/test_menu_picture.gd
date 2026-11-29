extends SceneTree
## MAIN MENU PICTURE (StillGallery): seen stills, the default, random, the cross keep-out, the picker page.
## Run: godot --headless --path . -s tools/test_menu_picture.gd

var fails := 0
var main
var _kept := ""          # (the player's own seen-stills file, put back at the end)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	if FileAccess.file_exists(StillGallery.SEEN_PATH):
		_kept = FileAccess.get_file_as_string(StillGallery.SEEN_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StillGallery.SEEN_PATH))
	StillGallery._seen.clear()
	StillGallery._loaded = false
	Settings.load_all()
	Settings.menu_picture = ""
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var all := StillGallery.all()
	_check(all.size() > 50, "every campaign still listed (%d)" % all.size())
	_check(StillGallery.seen_count() == 0, "nothing seen at the start")
	var s0: String = all[0]
	Settings.menu_picture = s0
	_check(StillGallery.current() == StillGallery.DEFAULT, "an unseen still is refused: the default shows")
	_check(StillGallery.is_default(), "default -> the cross is kept clear")
	StillView.make({"image": s0}, Color.WHITE)
	_check(StillGallery.seen(s0), "a still shown in a mission is marked seen")
	_check(StillGallery.current() == s0, "a seen still is the menu picture")
	_check(not StillGallery.is_default() and main.menu_keepout(Vector2(1600, 900)).size == Vector2.ZERO, "no cross keep-out on a still")
	# (the seen file survives a restart)
	StillGallery._seen.clear()
	StillGallery._loaded = false
	_check(StillGallery.seen(s0), "seen stills kept in their own file")
	Settings.menu_picture = StillGallery.RANDOM
	var pick := StillGallery.current()
	_check(pick == StillGallery.DEFAULT or pick == s0, "random picks the default or a seen still")
	_check(StillGallery.current() == pick, "random keeps its pick for the session")
	main.show_menu()
	await process_frame
	main.show_menu_pictures()
	await process_frame
	var buttons := 0
	var locked := 0
	for n in main.menu.find_children("*", "Button", true, false):
		var b := n as Button
		if b.custom_minimum_size.y > 100:
			buttons += 1
			if b.disabled:
				locked += 1
	_check(buttons == all.size() + 2, "the picker shows DEFAULT, RANDOM and every still (%d)" % buttons)
	_check(locked == all.size() - 1, "unseen stills are locked (%d)" % locked)
	main.show_settings("DISPLAY")
	await process_frame
	Settings.menu_picture = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StillGallery.SEEN_PATH))
	if _kept != "":
		FileAccess.open(StillGallery.SEEN_PATH, FileAccess.WRITE).store_string(_kept)
	print("FAILS ", fails)
	quit(1 if fails else 0)
