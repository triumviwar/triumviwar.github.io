extends SceneTree
## Pictures of a language (job more-languages, docs/more_languages.md, docs/shots/more_languages/): the main menu with
## the language picker closed and open, Settings, the patch notes, a match HUD with a unit card and its tooltip, and a
## campaign still and a mission's dialogue. A picture tool, not a test.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --resolution 1600x900 \
##       --script res://tools/shot_more_languages.gd -- <outdir> <pc|mobile> <lang>
##   (a phone held sideways: --resolution 1560x720 ... mobile zh)
## Leaves user://campaign.json as it was.
var main
var out := ""
var dev := "pc"
var lang := "zh"
var _kept := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	dev = a[1]
	lang = a[2] if a.size() > 2 else "zh"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	if FileAccess.file_exists(Campaign.PROGRESS):
		_kept = FileAccess.get_file_as_string(Campaign.PROGRESS)
	Settings.load_all()
	Settings.device = dev
	Settings.set_language(lang)
	Settings.apply()
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s_%s.png" % [out, lang, dev, name])
	print("shot ", name)


func _find(n: Node, cls) -> Node:
	if is_instance_of(n, cls) and n is CanvasItem and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var r = _find(c, cls)
		if r != null:
			return r
	return null


func _run() -> void:
	await create_timer(0.8).timeout
	main.show_menu()
	await _snap("1_menu")
	var p: LangPicker = _find(main, LangPicker)
	if p != null:
		p.open()
		await _snap("2_menu_picker_open")
		p.close()
	main.show_settings()
	await _snap("3_settings")
	main.show_patch_notes()
	await _snap("4_patch_notes")
	# a match: a Barracks and Musketeers selected, a card button's tooltip
	main.start({"map": "greenhold", "seed": 7, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	var hud = g.hud
	hud.countdown = 0.0
	for ai in g.ais:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	g.players[0]["gold"] = 1500
	g.players[0]["res2"] = 300
	var hall: Building = g.halls_of(0)[0]
	var men: Array = []
	var at: Vector2 = hall.center() + Vector2(220, 200)
	for i in 6:
		men.append(g._add_unit("musketeer", 0, at + Vector2((i % 3) * 30, (i / 3) * 30)))
	g._recount_supply(0)
	g.camera.position = at
	g.set_selection(men)
	hud._card_fresh = true
	await _snap("5_match_units", 1.2)
	g.set_selection([hall])
	hud._card_fresh = true
	await create_timer(0.4).timeout
	for b in hud._card_buttons:
		hud._tip = hud._tip_of({"item": b["item"]})
		hud._tip_at = (b["rect"] as Rect2).get_center()
		hud._tip_ms = Time.get_ticks_msec()
		hud._sig.erase("tooltip")
		break
	await _snap("6_match_hall_card_tooltip", 0.4)
	hud._tip = {}
	main.show_menu()
	await create_timer(0.5).timeout
	# the campaign: the prologue's opening still with its line, then a line of dialogue in the mission
	var m := Campaign.mission("p01_leaf")
	var sh := StillShow.play(main.ui_layer, m, Campaign.show_pages(m, "opening"), func() -> void: pass)
	sh.auto = false
	for i in 2:
		sh.next()
	await _snap("7_campaign_still", 1.0)
	sh.finish()
	main.start(Campaign.make_cfg("p01_leaf", "solo"))
	await create_timer(1.0).timeout
	var shown := false
	for i in 40:
		await create_timer(0.5).timeout
		var mui: MissionUi = _find(main.ui_layer, MissionUi)
		if mui != null and mui.has_method("dialogue_open") and mui.dialogue_open():
			shown = true
			break
		if i == 12:
			shown = true
			break
	await _snap("8_campaign_dialogue", 0.3)
	main.show_menu()
	if _kept != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_kept)
	quit()
