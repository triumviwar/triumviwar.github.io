extends SceneTree
## THE STILL REVIEW (job still-review, docs/still_review.md): the STILL MARKER, the STILLS VIEWER, the player's flag.
## Run: godot --headless --path . -s tools/test_still_review.gd
##  1. marks drawn (box, oval, lasso) with a kind and a note are saved, loaded back, numbered again after a delete
##  2. the marked picture (PNG) is the still's size with the marks drawn; the text report names every mark
##  3. EXPORT ALL writes one folder with every report, marked picture and the text of them all
##  4. the viewer lists every still; with the switch off its Settings row is gone and the page refuses to open
##  5. the player's flag sits on a real still, opens the marker for that still only, stops the show while open
##  6. no flag when SHOW PICTURE REPORT BUTTON is off, or for the game's picture tools (unless they ask)
##  7. the marker and the viewer never mark a still as seen (the main menu picture rule)

var fails := 0
var main
var _kept := ""


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	if FileAccess.file_exists(StillGallery.SEEN_PATH):
		_kept = FileAccess.get_file_as_string(StillGallery.SEEN_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StillGallery.SEEN_PATH))
	StillGallery._seen.clear()
	StillGallery._loaded = false
	StillReports.dir = "user://still_reports_test"
	_wipe(StillReports.dir)
	Settings.load_all()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _wipe(d: String) -> void:
	if not DirAccess.dir_exists_absolute(d):
		return
	for sub in DirAccess.get_directories_at(d):
		_wipe(d + "/" + sub)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + "/" + f)
	DirAccess.remove_absolute(d)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _markers() -> Array:
	return root.find_children("StillMarker", "", true, false)


func _run() -> void:
	await process_frame
	var all := StillGallery.all()
	check(all.size() > 50, "every campaign still listed (%d)" % all.size())
	var p0: String = all[0]
	var p1: String = all[1]
	var id0 := StillReports.id_of(p0)
	var id1 := StillReports.id_of(p1)

	# 1. marks
	var mk := StillMarker.open(id0, [id0, id1], false)
	await _frames(3)
	check(mk.tex != null and mk.zoom > 0.0, "the marker shows the still (zoom %.2f)" % mk.zoom)
	# a left-button drag on the picture draws a box (on a computer no click becomes a touch)
	var was_em := Input.is_emulating_touch_from_mouse()
	Input.emulate_touch_from_mouse = false
	mk.set_tool("box")
	var cg := mk._canvas.get_global_transform_with_canvas()
	var a := cg * (mk._canvas.size * 0.3)
	var b := cg * (mk._canvas.size * 0.5)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = a
	mk._input(ev)
	for k in 5:
		var mm := InputEventMouseMotion.new()
		mm.position = a.lerp(b, (k + 1) / 5.0)
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mk._input(mm)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = b
	mk._input(up)
	Input.emulate_touch_from_mouse = was_em
	check(mk.marks().size() == 1 and String(mk.marks()[0]["shape"]) == "box", "a mouse drag draws a box (%d marks)" % mk.marks().size())
	mk.delete_mark(0)
	mk.add_mark("box", Rect2(100, 120, 220, 160))
	mk.set_kind("limb")
	mk.set_note("two arms, not three")
	mk.add_mark("ellipse", Rect2(600, 300, 120, 90))
	mk.set_kind("colour")
	mk.add_mark("lasso", Rect2(), [Vector2(900, 500), Vector2(1000, 480), Vector2(1050, 600), Vector2(920, 640)])
	mk.set_kind("text")
	mk.set_note("no lettering")
	mk.save()
	check(FileAccess.file_exists(StillReports.json_path(id0)), "the report is saved as JSON")
	check(FileAccess.file_exists(StillReports.png_path(id0)), "the marked picture is saved as PNG")
	var r := StillReports.load_report(id0)
	var ms: Array = r["marks"]
	check(ms.size() == 3, "three marks loaded back (%d)" % ms.size())
	check(ms.size() == 3 and String(ms[0]["kind"]) == "limb" and String(ms[0]["note"]) == "two arms, not three"
		and String(ms[1]["shape"]) == "ellipse" and String(ms[2]["shape"]) == "lasso" and (ms[2]["points"] as Array).size() == 4,
		"kinds, notes and shapes kept")
	check(ms.size() == 3 and int(ms[0]["rect"][0]) == 100 and int(ms[0]["rect"][2]) == 220, "marks in picture pixels")
	check(String(r["version"]) != "" and String(r["updated"]) != "", "the date and the game version kept")
	# move, then delete the middle one: numbered 1, 2 again
	mk.select(0)
	StillReports.move_mark(mk.marks()[0], Vector2(10, 5))
	check(int(mk.marks()[0]["rect"][0]) == 110 and int(mk.marks()[0]["rect"][1]) == 125, "a mark moves")
	mk.delete_mark(1)
	mk.save()
	r = StillReports.load_report(id0)
	check((r["marks"] as Array).size() == 2 and int(r["marks"][0]["n"]) == 1 and int(r["marks"][1]["n"]) == 2
		and String(r["marks"][1]["kind"]) == "text", "a deleted mark is gone and the rest renumbered")
	check(StillReports.hit(r["marks"][1], Vector2(970, 560)) and not StillReports.hit(r["marks"][1], Vector2(100, 700)), "a tap finds the lasso it is inside")

	# 2. picture and text
	var img := Image.load_from_file(ProjectSettings.globalize_path(StillReports.png_path(id0)))
	var ts: Vector2 = mk.tex.get_size()
	check(img != null and img.get_width() == int(ts.x) and img.get_height() == int(ts.y), "the marked PNG is the still's own size")
	if img:
		var c := img.get_pixel(110 + 110, 125)           # (the top edge of the moved box)
		check(c.r > 0.8 and c.g > 0.6 and c.b < 0.35, "the mark is drawn on the picture (%s)" % str(c))
	var txt := StillReports.report_text(r)
	check(txt.contains("STILL REPORT: " + id0) and txt.contains("1. EXTRA OR MISSING LIMB") and txt.contains("two arms, not three")
		and txt.contains("2. TEXT OR LETTERING"), "the text report names every mark and note")
	mk.copy_report()
	check(DisplayServer.get_name() == "headless" or DisplayServer.clipboard_get().contains(id0), "COPY REPORT puts the report on the clipboard")
	# PREVIOUS / NEXT
	mk.step(1)
	check(mk.still_id() == id1 and mk.marks().is_empty(), "NEXT goes to the next still")
	mk.set_reviewed(true)
	mk.step(-1)
	check(mk.still_id() == id0 and StillReports.reviewed(id1), "REVIEWED is kept when moving on")
	mk.close()
	await _frames(2)
	check(_markers().is_empty(), "CLOSE takes the marker away")

	# 3. export all
	var ex := StillReports.export_all()
	var folder := String(ex["folder"])
	check(int(ex["count"]) == 1, "EXPORT ALL counts the stills with marks (%d)" % int(ex["count"]))
	check(FileAccess.file_exists(folder + "/all_reports.txt") and FileAccess.file_exists(folder + "/" + id0 + "_marked.png")
		and FileAccess.file_exists(folder + "/" + id0 + ".json"), "EXPORT ALL writes the folder")
	check(String(ex["text"]).contains("STILL REPORT: " + id0), "EXPORT ALL's text holds every report")

	# 4. the viewer and its switch
	main.show_settings("OTHER")
	await _frames(2)
	check(_setting_row("still_viewer"), "Settings > OTHER has the STILLS VIEWER")
	var sv: StillViewer = main.show_still_viewer()
	await _frames(2)
	check(sv != null and sv.shown.size() == all.size(), "the viewer lists every still (%d)" % (sv.shown.size() if sv else 0))
	sv.set_filter("marked")
	check(sv.shown == [id0], "the MARKED filter")
	sv.set_filter("reviewed")
	check(sv.shown == [id1], "the REVIEWED filter")
	sv.set_filter("unmarked")
	check(sv.shown.size() == all.size() - 1, "the UNMARKED filter")
	sv.set_filter("all")
	var om := sv.open_still(id1)
	await _frames(2)
	check(om.ids == sv.shown and om.still_id() == id1 and not om.player, "a still opens in the marker with the shown list")
	om.close()
	await _frames(2)
	DevTools.still_viewer_test_off = true
	main.show_settings("OTHER")
	await _frames(2)
	check(not _setting_row("still_viewer"), "the switch off: no STILLS VIEWER in Settings")
	check(main.show_still_viewer() == null, "the switch off: the page refuses to open")
	var off := StillViewer.new()
	root.add_child(off)
	await _frames(1)
	check(off.find_child("Off", true, false) != null and off.find_child("Filter_all", true, false) == null, "the switch off: the viewer shows nothing")
	off.queue_free()
	DevTools.still_viewer_test_off = false

	# 7. (so far: the marker and the viewer only)
	check(not StillGallery.seen(p0) and not StillGallery.seen(p1) and StillGallery.seen_count() == 0, "the viewer and the marker never mark a still as seen")

	# 5. the player's flag
	main.show_settings("DISPLAY")
	await _frames(2)
	check(_setting_row("still_report_btn"), "Settings > DISPLAY has SHOW PICTURE REPORT BUTTON")
	Settings.still_report_btn = true
	StillReportIcon.show_in_shots = false
	var v0 := _view(all[2])
	await _frames(2)
	check(v0.find_child("StillReportIcon", true, false) == null, "no flag for the game's picture tools")
	v0.queue_free()
	StillReportIcon.show_in_shots = true
	var p2: String = all[2]
	var show := StillShow.play(root, {"stills": {"s": {"image": p2, "caption": "x"}}, "lines": {}}, [{"still": "s", "lines": []}], func() -> void: pass)
	show.auto = true
	await _frames(3)
	var icon := show.find_child("StillReportIcon", true, false) as StillReportIcon
	check(icon != null and icon.visible, "a still in a mission's show has the flag")
	if icon:
		var ir := icon.get_global_rect()
		var vr := root.get_visible_rect()
		check(vr.encloses(ir) and ir.position.x > vr.size.x * 0.7 and ir.position.y < vr.size.y * 0.25, "the flag is at the top right, on screen (%s)" % str(ir))
		var band: Control = show._band
		check(not ir.intersects(band.get_global_rect()), "the flag keeps off the lines and the buttons")
		var pm := icon.open_report()
		await _frames(2)
		check(pm != null and pm.player and pm.ids == [StillReports.id_of(p2)], "the flag opens the marker for that still only")
		check(not show.auto, "the show waits while the marker is open")
		check(pm.find_child("Discord", true, false) != null, "the player's marker has the Discord link")
		pm.add_mark("box", Rect2(10, 10, 50, 50))
		pm.save()
		check(pm._thanks.visible, "a thank-you after SAVE")
		pm.close()
		await _frames(2)
		check(show.auto, "the show goes on when the marker closes")
		check(StillReports.has(StillReports.id_of(p2)), "the player's report is kept")
	show.finish()
	Settings.still_report_btn = false
	var v1 := _view(all[3])
	await _frames(2)
	check(v1.find_child("StillReportIcon", true, false) == null, "SHOW PICTURE REPORT BUTTON off: no flag")
	v1.queue_free()
	var v2 := StillView.make({"caption": "placeholder"}, Color.RED)
	root.add_child(v2)
	Settings.still_report_btn = true
	await _frames(1)
	check(v2.find_child("StillReportIcon", true, false) == null, "no flag on a placeholder still")
	v2.queue_free()

	# finish: the player's things put back
	StillReportIcon.show_in_shots = false
	_wipe(StillReports.dir)
	Settings.load_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StillGallery.SEEN_PATH))
	if _kept != "":
		FileAccess.open(StillGallery.SEEN_PATH, FileAccess.WRITE).store_string(_kept)
	print("FAILS ", fails)
	print("DONE")
	quit(1 if fails else 0)


func _view(p: String) -> StillView:
	var v := StillView.make({"image": p}, Color.RED)
	v.position = Vector2(100, 100)
	v.size = Vector2(600, 400)
	root.add_child(v)
	return v


func _setting_row(id: String) -> bool:
	for n in root.find_children("*", "Control", true, false):
		if n.has_meta("setting") and String(n.get_meta("setting")) == id and (n as Control).is_visible_in_tree():
			return true
	return false
