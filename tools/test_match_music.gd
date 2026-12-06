extends SceneTree
## THE MUSIC PLAYER IN A MATCH (owner 2026-12-06: "the music player during games, both playing and spectating, accessible
## from settings"): the match MENU's MUSIC PLAYER and Settings > SOUND > MUSIC PLAYER open the whole player over the
## match (main.gd open_match_music / show_music), in a match you play, one you watch (computers) and a replay.
## Checks: the button is there; the page opens over the match (the HUD kept); single player is paused under it, a replay
## goes on; PREVIOUS / NEXT, a piece pressed plays as a PICKED piece (Music.picked), the ticks; the overtures are left out;
## BACK (and Esc) go back where it was opened from; the compact column in the MENU has PREVIOUS too.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/test_match_music.gd [-- shots [phone]]
## With "shots" it saves pictures to docs/shots/match_music/ (with "phone": a phone-shaped screen, names end _phone;
## run it with --resolution 1600x720).
var main: Node
var t := 0.0
var busy := false
var fails := 0
var shots := false
var tag := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	shots = args.has("shots")
	if args.has("phone"):
		tag = "_phone"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if busy or t < 0.3:
		return false
	busy = true
	_run()
	return false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	if not shots:
		return
	await _frames(4)
	var dir := ProjectSettings.globalize_path("res://docs/shots/match_music")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_viewport().get_texture().get_image().save_png(dir.path_join(name + tag + ".png"))
	print("shot " + name + tag)


func _node(n: String) -> Node:
	var o: Control = main._match_overlay
	if not is_instance_valid(o):
		return null
	return o.find_child(n, true, false)


func _menu_item(label: String) -> Dictionary:
	for b in main.game.hud._menu_buttons():
		if String(b["label"]) == label:
			return b
	return {}


## The piece rows of the player: {stem title -> its button} (the first button of every row with a tick or not).
func _row_buttons() -> Array:
	var out: Array = []
	var list: Node = _node("List")
	if list == null:
		return out
	for b in list.find_children("*", "Button", true, false):
		if (b as Button).custom_minimum_size.y == 46 and (b as Button).size_flags_horizontal == Control.SIZE_EXPAND_FILL:
			out.append(b)
	return out


## The player opened from the MENU, used, closed. `pauses`: single player (paused under it) or not.
func _use_player(what: String, pauses: bool) -> void:
	var g: Game = main.game
	var hud = g.hud
	hud.toggle_menu(true)
	var it := _menu_item("MUSIC PLAYER")
	check(not it.is_empty(), "%s: the match MENU has MUSIC PLAYER" % what)
	await _shot("1_menu_" + what)
	if it.is_empty():
		return
	it["cb"].call()
	await _frames(2)
	check(main._match_settings and main._match_music and hud.settings_open and is_instance_valid(main._match_overlay),
			"%s: MUSIC PLAYER opens the player over the match" % what)
	check(g.hud == hud and is_instance_valid(hud), "%s: the match is still there" % what)
	if pauses:
		check(hud.paused, "%s: single player, the match is paused under it" % what)
	else:
		check(not main._match_paused_by_us, "%s: the match is not paused by it" % what)
	check(_node("Previous") != null and _node("Next") != null and _node("Controls") != null, "%s: PREVIOUS, play / pause and NEXT" % what)
	check(_node("Ticks_default") != null, "%s: the ticks (RECOMMENDED / ALL / NONE)" % what)
	var rows := _row_buttons()
	var list: Array = Music.me.player_pieces()
	check(rows.size() == list.size() and list.size() > 0, "%s: every match piece listed, no overtures (%d rows, %d pieces)" % [what, rows.size(), list.size()])
	await _shot("2_player_" + what)
	# a piece pressed: a picked piece (PICKED-PIECE RULE)
	var first: String = Music.me.current_stem()
	var want := ""
	for s in list:
		if s != first:
			want = s
			break
	var order: Array = Music.all_pieces("crown") + Music.all_pieces("brood") + Music.all_pieces("clock")    # (the page's columns)
	var idx := order.find(want)
	if idx >= 0 and idx < rows.size():
		(rows[idx] as Button).pressed.emit()
		await _frames(2)
	check(Music.me.current_stem() == want and Music.me.picked, "%s: a pressed piece plays as a picked piece (%s)" % [what, want])
	check(main._match_music and _node("Previous") != null, "%s: the page is built again over the match" % what)
	# PREVIOUS: the piece before
	(_node("Previous") as Button).pressed.emit()
	await _frames(2)
	check(Music.me.current_stem() == first or first == "", "%s: PREVIOUS plays the piece before (%s)" % [what, Music.me.current_stem()])
	# NEXT: back to the match's own music
	(_node("Next") as Button).pressed.emit()
	await _frames(2)
	check(not Music.me.picked and Music.me.current_stem() != "", "%s: NEXT hands back to the match's music (%s)" % [what, Music.me.current_stem()])
	# a tick
	var off0: Array = Music.me.off_list.duplicate()
	(_node("Ticks_none") as Button).pressed.emit()
	await _frames(2)
	check(Music.me.off_list.size() == Music.tickable().size(), "%s: NONE unticks everything" % what)
	(_node("Ticks_default") as Button).pressed.emit()
	await _frames(2)
	var rec_off := Music.tickable().filter(func(x: String) -> bool: return not Music.recommended(x)).size()
	check(Music.me.off_list.size() == rec_off, "%s: RECOMMENDED puts the default ticks back" % what)
	Music.me.off_list = off0.duplicate()      # (the tester's own ticks back)
	Music.me._save()
	# BACK to the match
	var back := _node("Back") as Button
	check(back != null and back.text == "BACK TO THE MATCH", "%s: BACK TO THE MATCH" % what)
	if back:
		back.pressed.emit()
		await _frames(2)
	check(not main._match_settings and not hud.settings_open and not is_instance_valid(main._match_overlay), "%s: BACK closes the player" % what)
	check(hud.menu_open, "%s: back on the match MENU" % what)
	if pauses:
		check(not hud.paused, "%s: the match goes on again" % what)
	# the same from SETTINGS > SOUND
	var st := _menu_item("SETTINGS")
	st["cb"].call()
	await _frames(2)
	main.show_settings("SOUND")
	await _frames(2)
	var row: Control = null
	for n in main._match_overlay.find_children("*", "Control", true, false):
		if n.has_meta("setting") and String(n.get_meta("setting")) == "music_player":
			row = n
	check(row != null, "%s: Settings > SOUND has MUSIC PLAYER" % what)
	await _shot("3_settings_sound_" + what)
	if row:
		for c in row.get_children():
			if c is Button:
				(c as Button).pressed.emit()
				break
		await _frames(2)
	check(main._match_music and _node("Previous") != null, "%s: it opens the player" % what)
	back = _node("Back") as Button
	check(back != null and back.text == "BACK TO SETTINGS", "%s: its BACK says BACK TO SETTINGS" % what)
	# Esc: back to Settings > SOUND
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.get_viewport().push_input(esc)
	await _frames(2)
	check(main._match_settings and not main._match_music and main.settings_tab == "SOUND", "%s: Esc goes back to Settings > SOUND" % what)
	root.get_viewport().push_input(esc)
	await _frames(2)
	check(not main._match_settings and hud.menu_open, "%s: Esc again: back on the match MENU" % what)
	if pauses:
		check(not hud.paused, "%s: unpaused at the end" % what)
	# the compact column (a wide screen): PREVIOUS beside NEXT
	if hud._music_shown():
		hud.music.layout(hud._music_panel_rect())
		check(hud.music.centre_of("prev_piece").x >= 0.0 and hud.music.centre_of("next").x >= 0.0, "%s: the MENU's music column has PREVIOUS and NEXT" % what)
	hud.toggle_menu(false)


func _run() -> void:
	Settings.device = "phone" if tag != "" else "pc"
	# 1. a match you play
	main.start({"map": "hollowfen", "seed": 77, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
	for i in 40:
		await physics_frame
	main.game.hud.countdown = 0.0
	await _use_player("play", true)
	# 2. watching computers
	main._to_menu()
	await _frames(2)
	main.start({"map": "hollowfen", "seed": 78, "slots": [
		{"who": "easy", "faction": "clockwork", "colour": 0, "side": 0},
		{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
	for i in 40:
		await physics_frame
	check(main.game.demo, "watching computers: a demo")
	main.game.hud.countdown = 0.0
	Engine.time_scale = 8.0
	while main.game.clock < 25.0:
		await process_frame
	Engine.time_scale = 1.0
	await _use_player("watch", true)
	# 3. its replay
	var g: Game = main.game
	var rec_file := ""
	if g.rec != null:
		rec_file = g.rec.path
		g.rec.finish(-1)
	main._to_menu()
	await _frames(2)
	check(rec_file != "", "the watched match was recorded")
	if rec_file != "":
		main.start_replay(rec_file)
		await _frames(12)
		check(main.game != null and main.game.replay != null, "the replay plays")
		if main.game and main.game.replay:
			main.game.hud.countdown = 0.0
			await _use_player("replay", false)
		DirAccess.remove_absolute(rec_file)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
