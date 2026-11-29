extends SceneTree
## Pictures for docs/icons_team_colour.md (job icons-team-colour):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 --script res://tools/shot_icons_team_colour.gd -- OUT_DIR
## 1. every portrait as the game paints it, written to OUT_DIR/icons/<cb>/<kind>__<variant>.png (variant: painted, blue,
##    yellow, faction) with OUT_DIR/icons/kinds.json (kind -> faction); tools/icons/team_sheets.py lays them out as the
##    contact sheets in docs/shots/icons_team_colour/
## 2. the HUD before (as painted) and after, desktop (1600 x 900) and a phone held sideways (Settings.device "mobile"),
##    in each colour-blind mode: OUT_DIR/hud_<device>_<cb>_<before|after>.jpg (the bottom of the screen)

const CB := ["off", "rg", "by"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://icons_team_colour"
	DirAccess.make_dir_recursive_absolute(out + "/icons")
	Settings.load_all()
	var cb0 := Settings.cb_mode
	var dev0 := Settings.device
	var fix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/icons/team_mask_fix.json"))
	var kinds := {}
	for k in fix["kinds"]:
		var f := "crown"
		if Defs.UNITS.has(k):
			f = String(Defs.UNITS[k].get("faction", "crown"))
		elif Defs.BUILDINGS.has(k):
			f = String(Defs.BUILDINGS[k].get("faction", "crown"))
		elif String(k).begins_with("brood_mother") or k in ["broodmound"]:
			f = "brood"
		kinds[k] = Defs.base_faction(f) if f != "" else "crown"
	var jf := FileAccess.open(out + "/icons/kinds.json", FileAccess.WRITE)
	jf.store_string(JSON.stringify(kinds))
	jf.close()
	for m in 3:
		Settings.cb_mode = m
		ColourAccess.changed()
		var d: String = out + "/icons/" + String(CB[m])
		DirAccess.make_dir_recursive_absolute(d)
		for k in kinds:
			var p := "res://assets/icons/%s.png" % k
			if not ResourceLoader.exists(p):
				continue
			var base: Texture2D = load(p)
			var vs := {"painted": base, "blue": TeamIcon.tinted(base, ColourAccess.team(0)),
				"yellow": TeamIcon.tinted(base, ColourAccess.team(3)), "faction": TeamIcon.of_faction(base, kinds[k])}
			for v in vs:
				var im: Image = (vs[v] as Texture2D).get_image()
				im.save_png("%s/%s__%s.png" % [d, k, v])
	# --- the HUD
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for device in ["pc", "mobile"]:
		Settings.device = device
		root.size = Vector2i(1600, 900) if device == "pc" else Vector2i(1600, 720)
		for m in 3:
			Settings.cb_mode = m
			ColourAccess.changed()
			main.start({"map": "greenhold", "seed": 5, "slots": [
				{"who": "you", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
				{"who": "hard", "faction": "brood", "colour": 3, "side": 1, "strategy": "balanced"}]})
			await process_frame
			await process_frame
			var g: Game = main.game
			g.hud.countdown = 0.0
			paused = false
			for ai in g.ais:
				ai.process_mode = Node.PROCESS_MODE_DISABLED
			var c: Vector2 = g.halls_of(0)[0].center() + Vector2(0, 160)
			var sel: Array = []
			for i in 3:
				sel.append(g._add_unit("musketeer", 0, c + Vector2(i * 26, 0)))
				sel.append(g._add_unit("labourer", 0, c + Vector2(i * 26, 30)))
			sel.append(g._add_unit("cuirassier", 0, c + Vector2(90, 0)))
			sel.append(g._add_unit("cannon", 0, c + Vector2(120, 0)))
			sel.append(g._add_unit("band", 0, c + Vector2(150, 0)))
			g.set_selection(sel)
			for i in 10:
				await process_frame
			for on in [false, true]:
				if m > 0 and not on:
					continue
				TeamIcon.on = on
				g.hud.queue_redraw()
				g.hud._ci.queue_redraw()
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				var h := im.get_height()
				var crop := im.get_region(Rect2i(0, int(h * 0.62), im.get_width(), h - int(h * 0.62)))
				crop.save_jpg("%s/hud_%s_%s_%s.jpg" % [out, device, CB[m], "after" if on else "before"], 0.85)
			TeamIcon.on = true
			await process_frame
	Settings.cb_mode = cb0
	Settings.device = dev0
	ColourAccess.changed()
	print("DONE  pictures in ", out)
	quit()
