extends SceneTree
## Pictures of the still review's screens (job still-review, docs/still_review.md; kept in docs/shots/still_review/):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1920x1080 --script res://tools/shot_still_review.gd -- <outdir> pc
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x720 --script res://tools/shot_still_review.gd -- <outdir> mobile
## writes <device>_viewer.png, <device>_marker.png, <device>_marker_zoomed.png, <device>_show_flag.png,
## <device>_player_marker.png, <device>_player_thanks.png, <device>_settings_*.png, <device>_marked_export.png
## (kept in the repo as .jpg: converted after, to keep docs small).
var main
var out := "/tmp"
var dev := "pc"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	dev = a[1] if a.size() > 1 else "pc"
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = dev
	Settings.apply()
	StillReports.dir = "user://still_reports_shots"
	StillReportIcon.show_in_shots = true          # (these pictures are about the flag)
	Settings.still_report_btn = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + dev + "_" + name + ".png")
	print("shot ", name)


func _wipe(d: String) -> void:
	if not DirAccess.dir_exists_absolute(d):
		return
	for sub in DirAccess.get_directories_at(d):
		_wipe(d + "/" + sub)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + "/" + f)
	DirAccess.remove_absolute(d)


func _run() -> void:
	_wipe(StillReports.dir)
	var all := StillGallery.all()
	var id_a := StillReports.id_of(all[0])
	# a few reports made beforehand, so the viewer has marks and ticks to show
	for k in [[3, 2, false], [7, 1, true], [12, 0, true]]:
		var r := StillReports.blank(StillReports.id_of(all[int(k[0])]))
		for j in int(k[1]):
			r["marks"].append({"n": j + 1, "shape": "box", "rect": [200 + j * 300, 200, 180, 220], "kind": "limb", "note": "x"})
		r["reviewed"] = k[2]
		StillReports.save_report(r, "designer")
	main.show_settings("OTHER")
	await _snap("settings_other")
	main.show_settings("DISPLAY")
	await process_frame
	# (the new row may be far down the page: scroll to it)
	for n in root.find_children("*", "Control", true, false):
		if n.has_meta("setting") and String(n.get_meta("setting")) == "still_report_btn":
			var sc := (n as Control).get_parent()
			while sc and not (sc is ScrollContainer):
				sc = sc.get_parent()
			if sc:
				await process_frame
				(sc as ScrollContainer).ensure_control_visible(n)
	await _snap("settings_display")
	var sv: StillViewer = main.show_still_viewer()
	await _snap("viewer")
	var mk := sv.open_still(id_a)
	await process_frame
	await process_frame
	mk.add_mark("box", Rect2(330, 250, 210, 260))
	mk.set_kind("limb")
	mk.set_note("the musketeer has three arms: two, the left hand on the stock")
	mk.add_mark("ellipse", Rect2(760, 120, 220, 150))
	mk.set_kind("colour")
	mk.set_note("the flag must be Crown purple, not blue")
	mk.add_mark("lasso", Rect2(), [Vector2(900, 560), Vector2(1040, 520), Vector2(1120, 640), Vector2(1010, 760), Vector2(880, 700)])
	mk.set_kind("text")
	mk.set_note("no lettering on the crate")
	mk.select(0)
	mk.set_tool("select")
	await _snap("marker")
	mk.zoom_at(mk._canvas.size * 0.4, 2.2)
	mk.select(2)
	await _snap("marker_zoomed")
	mk.save()
	var img := Image.load_from_file(ProjectSettings.globalize_path(StillReports.png_path(id_a)))
	if img:
		img.save_png(out + "/" + dev + "_marked_export.png")
	mk.close()
	await process_frame
	# the player's side: a mission's opening show with the flag, then the marker for that one still
	main.show_settings("OTHER")
	await process_frame
	var p := String(all[20])
	var show := StillShow.play(main.ui_layer, {"stills": {"s": {"image": p, "caption": "The first light over the plantation"}},
		"lines": {"l1": {"who": "king", "text": "It began, as these things do, with a fire in the night."}},
		"speakers": {"king": {"name": "The King"}}}, [{"still": "s", "lines": ["l1"]}], func() -> void: pass)
	show.auto = false
	await _snap("show_flag")
	var icon := show.find_child("StillReportIcon", true, false) as StillReportIcon
	var pm := icon.open_report()
	await process_frame
	pm.add_mark("box", Rect2(500, 300, 200, 200))
	pm.set_kind("hands")
	pm.set_note("six fingers on his right hand")
	await _snap("player_marker")
	pm.save()
	await _snap("player_thanks")
	pm.close()
	show.finish()
	_wipe(StillReports.dir)
	quit()
