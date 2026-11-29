extends SceneTree
## THE ICONS' TEAM COLOUR (job icons-team-colour, docs/icons_team_colour.md):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 --script res://tools/test_icons_team_colour.gd | grep -E "FAIL|PASS|DONE"
## (headless works too: the screenshot check is then skipped)
##  1. every unit and building kind's portrait is in tools/icons/team_mask_fix.json "kinds" (so the mask tool sees it)
##     (--list: print the kinds as JSON, to paste there)
##  2. a portrait of team 0 and of team 1 differ in their team-red pixels, by the team colours (the hue of each), and
##     nowhere else; an icon with no mask (a command) comes back as it is
##  3. a faction's page colour is its own palette slot (Crown purple, Clockwork red, Brood green); the sandbox's list
##     of a faction's units shows the faction colour
##  4. COLOUR-BLIND HELP repaints the icons like the sprites (the shown colour of the slot)
##  5. a skirmish's default colour ("Fits map") is the faction's colour when free; a mirror's second player another
##  6. a HUD screenshot of team 0's selection (Blue) holds no team red in the portraits
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func defs_kinds() -> Array:
	var out := {}
	var names: Array = Defs.UNITS.keys() + Defs.BUILDINGS.keys()
	for k in Defs.TEMP_ART:
		var info: Dictionary = Defs.TEMP_ART[k]
		for f in ["portrait", "portrait_armoured", "art", "armoured", "building"]:
			if info.has(f):
				names.append(String(info[f]))
	for k in Defs.TRAIN_AS:
		names.append(String(k))
	for k in Defs.ARMOURED:
		names.append(String(Defs.ARMOURED[k].get("art", "")))
	for n in names:
		var s := String(n)
		if s.begins_with("horse_") and s != "horse_breeder":
			continue        # (TEMP_ART's horse_lead, horse_mount ...: commands)
		if s != "" and ResourceLoader.exists("res://assets/icons/%s.png" % s):
			out[s] = true
	var ks := out.keys()
	ks.sort()
	return ks


func _hue_dist(c: Color, h: float) -> float:
	var d := absf(c.h - h)
	return minf(d, 1.0 - d)


func _run() -> void:
	Settings.load_all()
	var cb0 := Settings.cb_mode
	Settings.cb_mode = 0
	ColourAccess.changed()
	var kinds := defs_kinds()
	if "--list" in OS.get_cmdline_user_args() or "--list" in OS.get_cmdline_args():
		print(JSON.stringify(kinds))
	# --- 1. the mask tool's list
	var fix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/icons/team_mask_fix.json"))
	var listed: Array = fix["kinds"]
	var missing := kinds.filter(func(k: String) -> bool: return not listed.has(k))
	check(missing.is_empty(), "every kind's portrait is in team_mask_fix.json (missing: %s)" % [missing])
	var masked := 0
	for k in listed:
		if ResourceLoader.exists("res://assets/icons/team_mask/%s.png" % k):
			masked += 1
	check(masked >= 80, "%d portraits have a team mask" % masked)

	# --- 2. team 0 v team 1
	var base: Texture2D = load("res://assets/icons/musketeer.png")
	var c0: Color = ColourAccess.team(0)       # Blue
	var c1: Color = ColourAccess.team(2)       # Green
	var t0 := TeamIcon.tinted(base, c0)
	var t1 := TeamIcon.tinted(base, c1)
	check(t0 != base and t1 != base and t0 != t1, "the Musketeer's portrait is repainted per colour")
	check(TeamIcon.tinted(base, c0) == t0, "a repainted icon is kept (made once)")
	var mt: Texture2D = load("res://assets/icons/team_mask/musketeer.png")
	var mi := mt.get_image()
	mi.convert(Image.FORMAT_L8)
	var bi := base.get_image()
	var i0 := t0.get_image()
	var i1 := t1.get_image()
	var keyp := 0
	var good0 := 0
	var good1 := 0
	var other_same := true
	for y in bi.get_height():
		for x in bi.get_width():
			var w := mi.get_pixel(x, y).r
			var a := i0.get_pixel(x, y)
			var b := i1.get_pixel(x, y)
			if w > 0.85:
				var o := bi.get_pixel(x, y)
				if o.s < 0.5 or o.v < 0.3:
					continue
				keyp += 1
				if _hue_dist(a, c0.h) < 0.04 and a.s > 0.3:
					good0 += 1
				if _hue_dist(b, c1.h) < 0.04 and b.s > 0.3:
					good1 += 1
			elif w == 0.0 and not a.is_equal_approx(b):
				other_same = false
	check(keyp > 100, "the Musketeer's coat is masked (%d pixels)" % keyp)
	check(good0 >= keyp * 0.9 and good1 >= keyp * 0.9, "team 0's coat is Blue (%d of %d), team 1's Green (%d)" % [good0, keyp, good1])
	check(other_same, "the pixels outside the mask are the same in both")
	var cmd: Texture2D = load("res://assets/icons/stop.png")
	check(TeamIcon.tinted(cmd, c0) == cmd, "a command icon (STOP, its red is a sign) is not repainted")
	check(TeamIcon.tinted(base, Color.RED) == base, "nobody's (Color.RED): as painted")

	# --- 3. the factions' colours
	check(TeamIcon.faction("crown").is_equal_approx(Defs.PALETTE[4][1]) and Defs.PALETTE[4][0] == "Purple", "the Crown's colour: Purple")
	check(TeamIcon.faction("clockwork").is_equal_approx(Defs.PALETTE[1][1]) and Defs.PALETTE[1][0] == "Red", "the Clockwork's colour: Red")
	check(TeamIcon.faction("brood").is_equal_approx(Defs.PALETTE[2][1]) and Defs.PALETTE[2][0] == "Green", "the Brood's colour: Green")
	var sb_ok := false
	var sb_script: GDScript = load("res://scripts/ui/sandbox.gd")
	if sb_script != null:
		var src := sb_script.source_code
		sb_ok = src.contains("TeamIcon.of_faction(")
	check(sb_ok, "the sandbox's list of a faction's units uses the faction's colour")
	var rap: Texture2D = load("res://assets/icons/raptor.png")
	var rf := TeamIcon.of_faction(rap, "brood").get_image()
	var rb := rap.get_image()
	var greener := 0
	var redder := 0
	for y in rb.get_height():
		for x in rb.get_width():
			var o := rb.get_pixel(x, y)
			if o.s > 0.85 and o.v > 0.4 and (o.h < 0.02 or o.h > 0.98):
				redder += 1
				var n := rf.get_pixel(x, y)
				if _hue_dist(n, Defs.PALETTE[2][1].h) < 0.05:
					greener += 1
	check(redder > 50 and greener >= redder * 0.85, "a Raptor on a faction page: its red crest is the Brood's green (%d of %d)" % [greener, redder])

	# --- 4. colour-blind help
	var off_blue := TeamIcon.tinted(base, ColourAccess.team(0))
	Settings.cb_mode = 1
	ColourAccess.changed()
	var rg := ColourAccess.team(1)        # the RED slot under RED-GREEN is Orange
	var rg_ic := TeamIcon.tinted(base, rg)
	var oi := rg_ic.get_image()
	var orange := 0
	var n2 := 0
	for y in bi.get_height():
		for x in bi.get_width():
			if mi.get_pixel(x, y).r > 0.85 and bi.get_pixel(x, y).s > 0.5 and bi.get_pixel(x, y).v > 0.3:
				n2 += 1
				if _hue_dist(oi.get_pixel(x, y), rg.h) < 0.04:
					orange += 1
	check(n2 > 0 and orange >= n2 * 0.9, "RED-GREEN: the Red player's Musketeer is painted %s (%d of %d)" % [ColourAccess.team_name(1), orange, n2])
	check(TeamIcon.faction("clockwork").is_equal_approx(rg), "RED-GREEN: the Clockwork's page colour follows the shown set")
	Settings.cb_mode = 0
	ColourAccess.changed()
	check(TeamIcon.tinted(base, ColourAccess.team(0)).get_image().get_data() == off_blue.get_image().get_data(), "OFF again: as before")

	# --- 5. the default colours
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var cfgs := [
		[["crown", "brood"], "Crown purple, Brood green"],
		[["clockwork", "crown"], "Clockwork red, Crown purple"],
		[["crown", "crown"], "a Crown mirror"],
	]
	for cf in cfgs:
		var fs: Array = cf[0]
		var cfg := {"map": "greenhold", "seed": 3, "slots": [
			{"who": "you", "faction": fs[0], "colour": Defs.COLOUR_FITS_MAP, "side": 0},
			{"who": "hard", "faction": fs[1], "colour": Defs.COLOUR_FITS_MAP, "side": 1, "strategy": "balanced"}]}
		main._resolve_colours(cfg)
		var a := int(cfg["slots"][0]["colour"])
		var b := int(cfg["slots"][1]["colour"])
		var wa: int = TeamIcon.FACTION_SLOT[fs[0]]
		var wb: int = TeamIcon.FACTION_SLOT[fs[1]]
		if fs[0] == fs[1]:
			check(a == wa and b != wa and b >= 0, "%s: the first gets %s, the second another (%s)" % [cf[1], Defs.PALETTE[a][0], Defs.PALETTE[b][0]])
		else:
			check(a == wa and b == wb, "%s by default (%s, %s)" % [cf[1], Defs.PALETTE[a][0], Defs.PALETTE[b][0]])
	var taken := {"map": "greenhold", "slots": [
		{"who": "you", "faction": "crown", "colour": 4, "side": 0},
		{"who": "hard", "faction": "crown", "colour": Defs.COLOUR_FITS_MAP, "side": 1}]}
	main._resolve_colours(taken)
	check(int(taken["slots"][1]["colour"]) != 4, "a colour picked by hand is not taken again")
	var rnd := {"map": "greenhold", "slots": [{"who": "you", "faction": "brood", "colour": Defs.COLOUR_RANDOM, "side": 0}]}
	main._resolve_colours(rnd)
	check(int(rnd["slots"][0]["colour"]) >= 0, "RANDOM stays a random pick")

	# --- 6. a HUD screenshot
	var dev := Settings.device
	Settings.device = "pc"
	main.start({"map": "greenhold", "seed": 5, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 2, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	var hud = g.hud
	hud.countdown = 0.0
	paused = false
	for ai in g.ais:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	var c: Vector2 = g.halls_of(0)[0].center() + Vector2(0, 160)
	var men: Array = []
	for i in 4:
		men.append(g._add_unit("musketeer", 0, c + Vector2(i * 26, 0)))
		men.append(g._add_unit("labourer", 0, c + Vector2(i * 26, 30)))
	g.set_selection(men)
	for i in 8:
		await process_frame
	check(hud._portraits.size() >= 2, "the group's portraits are drawn")
	if DisplayServer.get_name() == "headless":
		print("(headless: the screenshot check is skipped)")
	else:
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		var xf: Transform2D = root.get_final_transform() * hud._ci.get_global_transform_with_canvas()      # (the window's stretch too)
		var red := 0
		var px := 0
		for pt in hud._portraits:
			var rr: Rect2 = xf * (pt["rect"] as Rect2)
			for y in range(int(rr.position.y), int(rr.end.y)):
				for x in range(int(rr.position.x), int(rr.end.x)):
					if x < 0 or y < 0 or x >= shot.get_width() or y >= shot.get_height():
						continue
					px += 1
					var o := shot.get_pixel(x, y)
					if o.s > 0.8 and o.v > 0.35 and (o.h < 0.03 or o.h > 0.97):
						red += 1
		check(px > 1000 and red < px * 0.01, "no team red left in team 0's portraits on screen (%d of %d pixels)" % [red, px])
		TeamIcon.on = false
		g.set_selection([])
		await process_frame
		g.set_selection(men)
		hud.queue_redraw()
		hud._ci.queue_redraw()
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot2 := root.get_texture().get_image()
		if OS.get_environment("ITC_SHOT") != "":
			shot.save_png(OS.get_environment("ITC_SHOT") + "_after.png")
			shot2.save_png(OS.get_environment("ITC_SHOT") + "_before.png")
			print("rects ", hud._portraits.map(func(pt): return xf * (pt["rect"] as Rect2)))
		var red2 := 0
		for pt in hud._portraits:
			var rr: Rect2 = xf * (pt["rect"] as Rect2)
			for y in range(int(rr.position.y), int(rr.end.y)):
				for x in range(int(rr.position.x), int(rr.end.x)):
					if x < 0 or y < 0 or x >= shot2.get_width() or y >= shot2.get_height():
						continue
					var o := shot2.get_pixel(x, y)
					if o.s > 0.8 and o.v > 0.35 and (o.h < 0.03 or o.h > 0.97):
						red2 += 1
		check(red2 > red + 100, "(the check sees the red: as painted there were %d red pixels)" % red2)
		TeamIcon.on = true
	Settings.device = dev
	Settings.cb_mode = cb0
	ColourAccess.changed()
	TeamIcon.changed()
	print("DONE  %d failed" % fails)
	quit(1 if fails > 0 else 0)
