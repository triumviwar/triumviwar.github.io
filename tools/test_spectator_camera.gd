extends SceneTree
## THE SPECTATOR'S CAMERA AND VISION (owner 2026-12-06; scripts/spectator.gd): watching computers,
##  - the cursor is the menus' neutral one (Cursors.set_for), and the Brood's cursors have no red barbs left (forbidden
##    keeps its red X);
##  - CAMERA (free / locked on the player) and VISION (everything / only what they see) are two choices: all four
##    combinations, from set_view, the VIEW list's rows (pick) and the keys (0, 1-8, L, V);
##  - locked: a drag, a pan, a minimap jump or a Space jump is refused (the camera goes back), the arrows and the screen's
##    edges don't pan, zoom works and keeps the director's aim; L, the same number again or Camera: free unlocks it;
##  - the director never uses what the followed player can't see: an enemy in its fog by its hall is no raider, a busy
##    enemy in its fog is no part of its fights (it followed an enemy grub through the fog before).
##   godot --headless --fixed-fps 30 --script res://tools/test_spectator_camera.gd
var main: Node
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-70s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _red_pixels(path: String) -> int:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.3 and c.g < c.r * 0.5 and c.b < c.r * 0.5:
				n += 1
	return n


func _run() -> void:
	await process_frame
	# ---- the Brood's cursors are green, not red (forbidden's X stays red)
	for n in Cursors.NAMES:
		for big in ["", "_48"]:
			var red := _red_pixels("res://assets/ui/cursors/brood/%s%s.png" % [n, big])
			if n == "forbidden":
				check("brood cursor %s%s keeps its red X" % [n, big], red > 10, str(red))
			else:
				check("brood cursor %s%s: no red barbs" % [n, big], red <= 2, str(red))
	Spectator.last_locked = false
	Spectator.last_all = true
	main.start({"map": "twin_crowns", "seed": 5, "slots": [
		{"who": "hard", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await _frames(3)
	var g: Game = main.game
	paused = false
	var sp: Spectator = g.spectator
	check("watching: a spectator", g.spectating() and sp != null)
	# ---- the cursor: neutral (the menus' set), not player 1's faction
	check("cursor: watching shows the menus' set", Cursors.set_for(g) == "crown", Cursors.set_for(g))
	check("cursor: the menus' set (no match)", Cursors.set_for(null) == "crown")
	await _frames(20)
	# ---- the four views
	var seen := {}
	for lk in [false, true]:
		for all in [true, false]:
			sp.set_view(lk, all, 0, true)
			check("view locked=%s all=%s: kept" % [lk, all], sp.locked == lk and sp.see_all == all and sp.team == 0)
			check("view locked=%s all=%s: the fog" % [lk, all], g.view_team == (-1 if all else 0), str(g.view_team))
			seen[sp.label()] = true
	check("four views, four labels", seen.size() == 4, str(seen.keys()))
	# ---- the VIEW list's rows change one choice each
	sp.set_view(false, true, 0, true)
	var opts: Array = sp.options()
	check("VIEW list: 2 camera + 2 vision + 2 players", opts.size() == 6, str(opts.size()))
	sp.pick("team", 1)
	check("pick a player: the camera and vision stay", sp.team == 1 and not sp.locked and sp.see_all)
	sp.pick("cam", 1)
	check("pick Camera: locked", sp.locked and sp.see_all and sp.team == 1 and g.view_team == -1)
	sp.pick("vis", 0)
	check("pick Vision: only what they see", sp.locked and not sp.see_all and g.view_team == 1)
	sp.pick("cam", 0)
	check("pick Camera: free (vision kept)", not sp.locked and not sp.see_all and g.view_team == 1)
	var cur := opts.filter(func(o: Array) -> bool: return sp.is_current(o))
	check("VIEW list: one row current in each of the three", cur.size() == 3, str(cur))
	# ---- the keys
	sp.hotkey(0)
	check("key 0: free camera, all vision", not sp.locked and sp.see_all)
	sp.hotkey(2)
	check("key 2: locked on P2 (vision kept)", sp.locked and sp.team == 1 and sp.see_all)
	sp.hotkey(2)
	check("key 2 again: unlocked", not sp.locked and sp.team == 1)
	sp.key(KEY_L)
	check("key L: locked", sp.locked)
	sp.key(KEY_V)
	check("key V: their vision", not sp.see_all and g.view_team == 1)
	sp.key(KEY_L)
	check("key L again: unlocked, their vision kept", not sp.locked and not sp.see_all)
	# ---- locked: the camera can't be moved
	sp.set_view(true, false, 0, true)
	await _frames(40)
	var at: Vector2 = g.camera.position
	g.camera.position += Vector2(900, 500)
	g.controls._user_cam()
	check("locked: a drag is refused (the camera goes back)", g.camera.position.distance_to(at) < 0.01, str(g.camera.position, " ", at))
	g.hud._jump(Vector2(100, 100))
	check("locked: a minimap jump is refused", g.camera.position.distance_to(at) < 0.01)
	var z0: float = g.camera.zoom.x
	g.controls._zoom_at(Vector2(40, 40), 1.2)
	check("locked: zoom works", not is_equal_approx(g.camera.zoom.x, z0))
	check("locked: zoom keeps the director's aim", g.camera.position.distance_to(at) < 0.01)
	check("locked: still locked after all that", sp.locked)
	sp.set_view(false, false, 0, true)
	var free_at: Vector2 = g.camera.position
	g.camera.position += Vector2(300, 0)
	g.controls._user_cam()
	check("free: a drag moves it", g.camera.position.distance_to(free_at) > 250.0)
	# ---- the director sees only what the followed player sees
	sp.set_view(true, false, 0, true)
	var hall: Building = g._own_hall(0)
	check("P1 has a hall", hall != null)
	if hall:
		var spot: Vector2 = hall.center() + Vector2(120, 0)
		var foe: Unit = g._add_unit("raptor", 1, spot)
		await _frames(2)
		foe.position = spot
		g.note_move(foe)          # (moved by hand: the unit grid must know, or units_near misses it)
		await _frames(6)          # (the grid is rebuilt on the game's tick: a new unit is in it only after one)
		foe.position = spot
		foe.hit_clock = g.clock          # (busy: as in a fight)
		g.refresh_fog()
		check("an enemy by the hall, in sight: a raider", sp.sees(foe.position) and sp._threat() != Vector2.INF)
		# blind P1 for this look (the fog is worked out again a quarter second later)
		var keep: PackedByteArray = g.vis[0]
		var blind := PackedByteArray()
		blind.resize(keep.size())
		g.vis[0] = blind
		check("blinded: the enemy is not seen", not sp.sees(foe.position))
		check("blinded: no raider for the director", sp._threat() == Vector2.INF, str(sp._threat()))
		var c: Array = sp._candidate()
		check("blinded: the director doesn't go to the unseen enemy", c.is_empty() or (c[1] as Vector2).distance_to(foe.position) > 60.0, str(c))
		var hits := sp._fights().filter(func(f: Array) -> bool: return (f[0] as Vector2).distance_to(foe.position) < 80.0)
		check("blinded: the unseen enemy is in no fight", hits.is_empty(), str(hits))
		g.vis[0] = keep
	main._to_menu()
	await _frames(3)
	Spectator.last_locked = false
	Spectator.last_all = true
	print("RESULT %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
