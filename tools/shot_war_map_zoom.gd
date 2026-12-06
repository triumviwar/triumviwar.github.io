extends SceneTree
## Pictures of THE WAR MAP and THE WORLD WAR's map zoomed in (docs/war_map_zoom.md): each skin's painted sheet at 1x,
## 2x, 4x and the most it zooms, on one place, plus the drawn map (no painting) the same way. Keeps
## user://campaign.json as it was. Prints the frame time of each picture (the map redrawn 3 times).
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1920x1080 --script res://tools/shot_war_map_zoom.gd -- <outdir> [pc|mobile] [quick]
var main
var out := ""
var _kept := ""
var quick := false
var only := ""                     # "camp" or "ww": one half only


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	quick = a.has("quick")
	only = "camp" if a.has("camp") else "ww" if a.has("ww") else ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	if FileAccess.file_exists(Campaign.PROGRESS):
		_kept = FileAccess.get_file_as_string(Campaign.PROGRESS)
	Settings.load_all()
	Settings.device = a[1] if a.size() > 1 else "pc"
	Settings.apply()
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, node: CanvasItem, wait := 0.4) -> void:
	await create_timer(wait).timeout
	await process_frame
	# the frame time: the map redrawn and rendered 3 times (software rendering here: compare before and after, not with a phone)
	var t0 := Time.get_ticks_usec()
	for i in 3:
		node.queue_redraw()
		await process_frame
	var ms := float(Time.get_ticks_usec() - t0) / 3000.0
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot %s  %.1f ms a frame" % [name, ms])


func _zooms(m: Control, at: Vector2, name: String) -> void:
	for z in ([1.0, 2.0, 4.0, 0.0] if not quick else [1.0, 4.0, 0.0]):
		var zz: float = m.max_zoom() if z == 0.0 else m.min_zoom() * z
		m.zoom = clampf(zz, m.min_zoom(), m.max_zoom())
		m.center = at
		m._clamp()
		m.queue_redraw()
		# (the drawn map's finer land is read a few tiles a frame in the game; here all at once, so the picture has it)
		if m.has_method("_fine_tiles"):
			var vis := Rect2(m.to_mapp(Vector2.ZERO), m.size / m.zoom).grow(2.0)
			var got := 0
			for i in 4000:
				if m.zoom < m.FINE_AT:
					break
				got = m._fine_tiles(vis).size()
				if got > 0:
					break
			print("zoom %.1f (fine from %.1f), fine tiles %d" % [m.zoom, m.FINE_AT, got])
		await _snap("%s_%s" % [name, "max" if z == 0.0 else "%dx" % int(z)], m)


func _run() -> void:
	await create_timer(0.5).timeout
	var dev := String(Settings.device)
	var pro := {"reached": [], "done": {
		"p01_leaf": {"won_by": "crown", "side": "crown", "flags": {"families": "save"}},
		"a02_furth": {"won_by": "guild", "side": "guild", "flags": {"furth": "thin"}}}}
	Campaign.save_progress(pro)
	# the campaign's map: every skin, the world sheet on Europe and the Europe sheet on the Alps
	var views := [["world", Vector2(-1, 0)], ["europe", Vector2(-1, 0)], ["drawn", Vector2.ZERO]]
	if only == "ww":
		views = []
	for skin in (["parchment", "brass", "chart"] if not quick else ["parchment"]):
		for v in views:
			var page := Control.new()
			page.set_anchors_preset(Control.PRESET_FULL_RECT)
			main.ui_layer.add_child(page)
			var wm := WarMap.make(skin)
			wm.set_anchors_preset(Control.PRESET_FULL_RECT)
			if String(v[0]) == "drawn":
				wm.pending_cam = {"c": WarMapData.to_map(10.0, 46.0), "z": 1.0, "v": "none"}
			page.add_child(wm)
			await process_frame
			await process_frame
			if String(v[0]) != "drawn":
				wm.show_view(String(v[0]), false)
			await process_frame
			var at: Vector2 = wm.geo([11.0, 46.5]) if String(v[0]) != "drawn" else WarMapData.to_map(11.0, 46.5)
			if String(v[0]) == "world":
				at = wm.geo([4.0, 47.0])
			await _zooms(wm, at, "%s_camp_%s_%s" % [dev, skin, v[0]])
			page.queue_free()
			await process_frame
			if skin != "parchment" and String(v[0]) == "drawn":
				break
	if _kept != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_kept)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Campaign.PROGRESS))
	# THE WORLD WAR: each side's sheet on Rome
	for f in (["crown", "clockwork", "brood"] if not quick else ["crown"]) if only != "camp" else []:
		var pl := {"crown": "normal", "clockwork": "normal", "brood": "normal"}
		pl[f] = "you"
		var w := WWWar.make({"players": pl, "seed": 4, "name": "shot_zoom"})
		var p := WWPage.show_war(main, w)
		await process_frame
		p._close_overlay()
		p._select("", "")
		await process_frame
		await _zooms(p.map, p.map.to_map(12.5, 42.0), "%s_ww_%s" % [dev, f])
		p.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://worldwar/shot_zoom.json"))
	quit()
