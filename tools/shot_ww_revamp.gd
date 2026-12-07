extends SceneTree
## Pictures of THE WORLD WAR REVAMP (docs/world_war_revamp.md): the map with settlements and army banners, an army
## picked with its movement range and route, a region's panel with its building slots, the building browser (the
## Crown, the Clockwork, the Brood), the turn summary, a war some years on (zoomed in: buildings on the map), and the
## icon sheet. The war is written as "shot_revamp" and removed.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_ww_revamp.gd -- <outdir> [pc|mobile] [lang]
var main
var out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = a[1] if a.size() > 1 else "pc"
	Settings.apply()
	if a.size() > 2:
		Loc.set_lang(a[2])
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	await create_timer(0.5).timeout
	var dev := String(Settings.device)
	var w := WWWar.make({"players": {"crown": "you", "clockwork": "normal", "brood": "normal"}, "seed": 4, "name": "shot_revamp"})
	var p := WWPage.show_war(main, w)
	await _snap("%s_1_turn_summary" % dev, 1.0)
	p._close_overlay()
	p._select("", "")
	await create_timer(0.4).timeout
	p.map.focus("rome", 4.0)
	await _snap("%s_2_map_banners" % dev)
	var cap: Array = w.armies_at("rome", "crown")
	p._select(String(cap[0]["id"]), "rome")
	await create_timer(0.4).timeout
	p.map.selected_region = "lyon"
	p.map.focus("milan", 5.0)
	await _snap("%s_3_army_range" % dev, 0.8)
	p._select("", "rome")
	await create_timer(0.4).timeout
	p.map.focus("rome", 5.0)
	await _snap("%s_4_region_panel" % dev)
	p._open_browser("rome")
	await _snap("%s_5_browser_crown" % dev)
	p._close_overlay()
	# the computers play some years; the Crown's turn again, zoomed in
	w.d["factions"]["crown"]["who"] = "normal"
	for i in 30:
		WWAI.play_turn(w)
		w.end_turn()
		if String(w.d["winner"]) != "":
			break
	while w.current() != "crown" and String(w.d["winner"]) == "":
		WWAI.play_turn(w)
		w.end_turn()
	w.d["factions"]["crown"]["who"] = "you"
	w.d.erase("seen_crown")
	p = WWPage.show_war(main, w)
	await create_timer(1.0).timeout
	await _snap("%s_6_summary_later" % dev, 0.2)
	p._close_overlay()
	p._select("", "")
	await create_timer(0.4).timeout
	p.map.focus(w.capital("crown") if w.alive("crown") else "rome", 6.0)
	await _snap("%s_7_zoomed_buildings" % dev)
	var mine := w.regions_of("crown")
	if not mine.is_empty():
		p._select("", String(mine[0]))
		await _snap("%s_8_panel_later" % dev)
	# the other sides' browsers (their turn, played by a person for the picture)
	for f in ["clockwork", "brood"]:
		if not w.alive(f):
			continue
		w.d["factions"][f]["who"] = "you"
		w.d["turn"] = (w.d["order"] as Array).find(f)
		p = WWPage.show_war(main, w, " ")
		await create_timer(0.6).timeout
		p._close_overlay()
		p._select("", w.capital(f))
		await create_timer(0.4).timeout
		p.map.focus(w.capital(f), 4.0)
		await _snap("%s_9_panel_%s" % [dev, f])
		p._open_browser(w.capital(f))
		await _snap("%s_10_browser_%s" % [dev, f])
		p._close_overlay()
	# the icon sheet
	if dev == "pc":
		p.queue_free()
		var sheet := Control.new()
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = UiStyle.BG
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.add_child(bg)
		main.ui_layer.add_child(sheet)
		var ids: Array = WWBuild.all_ids() + ["gold", "income", "upkeep", "unrest", "order", "defence", "raise", "mend", "build", "time", "move", "lock", "slot", "siege", "slots"]
		var i := 0
		for id in ids:
			var ic := WWIcons.Icon.new(String(id), 64.0)
			ic.position = Vector2(20 + (i % 14) * 88, 20 + (i / 14) * 100)
			sheet.add_child(ic)
			var l := Label.new()
			l.text = String(id)
			l.add_theme_font_size_override("font_size", 11)
			l.position = ic.position + Vector2(0, 66)
			sheet.add_child(l)
			i += 1
		for k in 3:
			var f: String = WWRules.FACTIONS[k]
			var em := Control.new()
			em.custom_minimum_size = Vector2(64, 64)
			em.position = Vector2(20 + k * 88, 20 + ((i + 13) / 14) * 100)
			em.draw.connect(func() -> void:
				em.draw_rect(Rect2(Vector2.ZERO, Vector2(64, 64)), WWRules.COLOUR[f])
				WWIcons.emblem(em, f, Vector2(32, 32), 26.0, Color(1, 0.93, 0.75)))
			sheet.add_child(em)
		await _snap("pc_11_icon_sheet", 0.5)
	WWWar.delete_war("shot_revamp")
	quit()
