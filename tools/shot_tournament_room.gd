extends SceneTree
## Pictures of THE TOURNAMENT ROOM (job tournament-room, docs/tournament_room.md, docs/shots/tournament_room/), walked by
## pressing its buttons like a player: MAKE A TOURNAMENT (the room at once, 8 open seats, the bracket beside), a computer
## and a person put in seats, FILL WITH COMPUTERS, the RULES changed in place (double elimination, round robin, groups,
## Swiss: the bracket redrawn each time), the MAPS, a 2v2, an online room with players joined (and a joiner's read-only
## view), START. Desktop, or a phone held sideways (the sections as tabs, the bracket one of them). Its tournaments are
## deleted after.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_tournament_room.gd -- <outdir> [pc|mobile] [pt|es]
var main
var out := ""
var sfx := ""
var fails := 0
var made: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = a[1] if a.size() > 1 else "pc"
	sfx = "" if Settings.device == "pc" else "_phone"
	if a.size() > 2:
		Settings.set_language(a[2])
		sfx += "_" + a[2]
	else:
		Settings.set_language("en")
	Settings.apply()
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, wait := 0.5) -> void:
	await create_timer(wait).timeout
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [out, name, sfx])
	print("shot ", name)


func _find(name: String) -> Node:
	return main.ui_layer.find_child(name, true, false)


func _press(name: String) -> bool:
	var b := _find(name)
	if b == null or not (b is BaseButton) or (b as BaseButton).disabled:
		print("FAIL no button ", name)
		fails += 1
		return false
	(b as BaseButton).pressed.emit()
	return true


## Choose a value in one of the room's lists (as a tap on the list's item does).
func _choose(name: String, i: int) -> void:
	var o := _find(name) as OptionButton
	if o == null or i >= o.item_count:
		print("FAIL no list or item ", name, " ", i)
		fails += 1
		return
	o.select(i)
	o.item_selected.emit(i)


func _page() -> TournamentPage:
	return _find("TournamentPage")


func _section(s: String) -> void:
	_press("Tour_Room_" + s)


func _run() -> void:
	await create_timer(1.0).timeout
	var pc := Settings.device == "pc"
	main.show_menu()
	var tmb: Button = main.menu_open("tournament")
	if tmb:
		tmb.pressed.emit()
	await process_frame
	_press("Tour_Make")
	await process_frame
	var p := _page()
	if p == null or p.t == null:
		print("FAIL the room did not open")
		quit(1)
		return
	made.append(String(p.t.d["id"]))
	await _snap("01_room_new")
	if not pc:
		_section("bracket")
		await _snap("01b_room_new_bracket")
		_section("entrants")
	# a computer, a person
	_press("Tour_SeatCpu0")
	var nm := _find("Tour_SeatName1") as LineEdit
	if nm:
		nm.text = "Salgarellius"
		_press("Tour_SeatAdd1")
	_press("Tour_SeatCpu2")
	await _snap("02_room_seats")
	_press("Tour_FillComputers")
	await _snap("03_room_full_single")
	# the rules, changed in place: the bracket follows
	_section("rules")
	_choose("Tour_Rule_format", 1)
	await _snap("04_room_double")
	if not pc:
		_section("bracket")
		await _snap("04b_room_double_bracket")
		_section("rules")
	_choose("Tour_Rule_format", 2)
	_page().t.set_size(6)
	_page()._draw_tour()
	await _snap("05_room_robin6")
	_choose("Tour_Rule_format", 4)
	_page().t.set_size(16)
	TournamentRoom.fill_computers(_page().t)
	_page()._draw_tour()
	_choose("Tour_Rule_groups", 1)
	await _snap("06_room_groups16")
	_choose("Tour_Rule_format", 3)
	await _snap("07_room_swiss")
	_choose("Tour_Rule_format", 0)
	_choose("Tour_Rule_seeding", 2)
	_section("entrants")
	await _snap("08_room_rating")
	_section("maps")
	await _snap("09_room_maps")
	# a 2v2: the computers become teams of two
	_section("rules")
	_choose("Tour_Type", 1)
	_page().t.set_size(8)
	_page()._draw_tour()
	_section("entrants")
	await _snap("10_room_2v2")
	if not pc:
		_section("bracket")
		await _snap("10b_room_2v2_bracket")
		_section("entrants")
	# START: the tournament's own page
	_press("Tour_Start")
	await _snap("11_started")
	# an online room with players joined by code (the desk's own rules answer them), then a joiner's view
	var o := TournamentRoom.make_new(true)
	o.d["name"] = "Friday Online"
	o.d["format"] = "double"
	o.set_size(8)
	var dk := TournamentNet.new()
	dk.t = o
	for e in [["Ana", "crown"], ["Bruno", "brood"], ["Carla", "clockwork"]]:
		dk.handle({"t": "tj", "name": e[0], "fac": e[1]})
	TournamentRoom.add_computer(o)
	o.seat_set(7, false)
	dk.free()
	o.save()
	made.append(String(o.d["id"]))
	TournamentPage.show_tournament(main, String(o.d["id"]))
	await process_frame
	_section("entrants")
	await _snap("12_room_online")
	var dk2 = main.get("tour_desk")
	if dk2:
		dk2.close_desk()
		dk2.queue_free()
		main.set("tour_desk", null)
	# a joiner's view: the same room, read-only but its own name and faction
	var ana := o.member_by_key(String(o.players()[0]["key"]))
	TournamentNet.joined_save("J" + String(o.d["id"]).substr(1), {"me": int(ana[0]), "mi": 0, "key": String(o.players()[0]["key"]), "copy": o.public_dict()})
	var jp := TournamentPage._make(main)
	jp.t = Tournament.from_dict(o.public_dict())
	jp.role = "player"
	jp.me = int(ana[0])
	jp._draw_tour()
	await _snap("13_room_joiner")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tournaments/joined/J%s.json" % String(o.d["id"]).substr(1)))
	for id in made:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tournaments/%s.json" % id))
	print("shot_tournament_room: done, %d failures" % fails)
	quit(1 if fails > 0 else 0)
