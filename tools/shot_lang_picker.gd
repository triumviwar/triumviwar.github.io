extends SceneTree
var main
func _initialize() -> void:
	Settings.load_all()
	Settings.device = OS.get_cmdline_user_args()[0]
	Settings.language = "en"
	Loc.set_lang("en")
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _find(n: Node) -> Node:
	if n is LangPicker and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var r = _find(c)
		if r != null:
			return r
	return null
func _snap(nm: String) -> void:
	await create_timer(0.8).timeout
	root.get_viewport().get_texture().get_image().save_png("res://docs/shots/more_languages/%s_%s.png" % [nm, Settings.device])
func _run() -> void:
	await process_frame
	main.show_menu()
	await _snap("picker_closed")
	var p: LangPicker = _find(main)
	p.open()
	await _snap("picker_open")
	p._pick("pt")
	await create_timer(0.3).timeout
	print("after pick: ", Settings.language, " picker now: ", _find(main).tooltip_text)
	var p2: LangPicker = _find(main)
	p2.open()
	var ev := InputEventAction.new(); ev.action = "ui_cancel"; ev.pressed = true
	Input.parse_input_event(ev)
	await create_timer(0.3).timeout
	print("closed by esc: ", not p2.is_open())
	main.show_settings("GAMEPLAY")
	await _snap("settings")
	Settings.set_language("en")
	quit()
