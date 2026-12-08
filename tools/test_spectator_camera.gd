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
		# (our own things the raptor already bit are hit "by something unseen" only because the test blinds P1: in a
		# real game a unit always sees what bites it; clear them so the look is only about the unseen enemy)
		for u0 in g.units:
			if u0.team == 0:
				u0.hit_clock = -99.0
		for b0 in g.buildings:
			if b0.team == 0:
				b0.hit_clock = -99.0
		var keep: PackedByteArray = g.vis[0]
		var blind := PackedByteArray()
		blind.resize(keep.size())
		g.vis[0] = blind
		check("blinded: the enemy is not seen", not sp.sees(foe.position))
		check("blinded: no raider for the director", sp._threat() == Vector2.INF, str(sp._threat(), " foe ", foe.position, " hurt ", sp._home_threat()))
		var c: Array = sp._candidate()
		check("blinded: the director doesn't go to the unseen enemy", c.is_empty() or (c[1] as Vector2).distance_to(foe.position) > 60.0, str(c))
		var hits := sp._fights().filter(func(f: Array) -> bool: return (f[0] as Vector2).distance_to(foe.position) < 80.0)
		check("blinded: the unseen enemy is in no fight", hits.is_empty(), str(hits))
		g.vis[0] = keep
	main._to_menu()
	await _frames(3)
	await _home_first()
	main._to_menu()
	await _frames(3)
	Spectator.last_locked = false
	Spectator.last_all = true
	print("RESULT %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


## THE COMMANDER'S EYE (job ai-camera, docs/ai_camera.md; the owner 2026-12-08: locked on the Brood the camera stayed
## on a Pendulum hitting a building while the Brood's own base was under attack). Locked on the Brood: its army fights
## in the middle of the map; then Clock Soldiers walk in on its Mother. The camera must be home within 2 s, it must never
## sit on an enemy the Brood can't see, and no shot may end before its minimum hold unless home cut in.
func _home_first() -> void:
	main.start({"map": "twin_crowns", "seed": 7, "slots": [
		{"who": "hard", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await _frames(3)
	var g: Game = main.game
	paused = false
	var sp: Spectator = g.spectator
	await _frames(20)
	var mother: Unit = null
	for u in g.units:
		if u.team == 1 and u.kind == BroodNew.QUEEN:
			mother = u
	var cw_hall: Building = g._own_hall(0)
	check("home first: the Brood has a Mother and the Clockwork a hall", mother != null and cw_hall != null)
	if mother == null or cw_hall == null:
		return
	sp.set_view(true, false, 1, true)
	# a fight away from home: halfway between the bases
	var mid: Vector2 = (mother.position + cw_hall.center()) * 0.5
	var fighters: Array = []
	for i in 10:
		fighters.append(g._add_unit("raptor", 1, mid + Vector2(-60 + (i % 5) * 14, (i / 5) * 18)))
		fighters.append(g._add_unit("clock_soldier", 0, mid + Vector2(60 + (i % 5) * 14, (i / 5) * 18)))
	var unseen_frames := 0
	# (looked at once the frame has run, by a node that processes after everything else: SceneTree.process_frame fires
	# BEFORE the nodes' _process and after the game's physics tick has worked out the fog, so a look there reads this
	# frame's fog against the director's point of the frame before)
	var probe := Probe.new()
	probe.sp = sp
	probe.process_priority = 100000
	root.add_child(probe)
	for f in 30 * 8:
		for u in fighters:
			if is_instance_valid(u) and not u.dead:
				u.hit_clock = g.clock
		await process_frame
	unseen_frames = probe.unseen
	probe.queue_free()
	check("home first: watching the fight away from home", sp.poi_kind == "fight" and sp.poi.distance_to(mid) < 450.0,
			"%s %s" % [sp.poi_kind, sp.poi])
	# the raid on the Mother (the Brood's army still fighting in the middle)
	var raid_at: Vector2 = mother.position + (cw_hall.center() - mother.position).normalized() * 150.0
	var raiders: Array = []
	for i in 5:
		raiders.append(g._add_unit("clock_soldier", 0, raid_at + Vector2(i * 16, 0)))
	var t0: float = g.clock
	var reached := -1.0
	for f in 30 * 4:
		for u in fighters:
			if is_instance_valid(u) and not u.dead:
				u.hit_clock = g.clock
		await process_frame
		if reached < 0.0 and sp.poi_kind == "home" and g.camera.position.distance_to(raid_at) < 500.0:
			reached = g.clock - t0
	check("home first: the camera is home within 2 s of the raid", reached >= 0.0 and reached <= 2.0, "%.2f s" % reached)
	check("home first: never a fight shot on an unseen point", unseen_frames == 0, str(unseen_frames))
	# no shot shorter than its minimum hold, except when home cut in
	var short := 0
	var h: Array = sp.history
	for i in range(1, h.size()):
		var kind: String = h[i - 1][1]
		var held: float = float(h[i][4]) - float(h[i - 1][4])
		var mn: float = float(Spectator.SHOTS.get(kind, [0, 0, 0])[1])
		if held + 0.05 < mn * 0.5 and h[i][1] != "home":
			short += 1       # (a shot that ended on its own may go at half its hold: it was over)
	check("home first: no shot cut short (but by home)", short == 0, "%d of %d %s" % [short, h.size(), str(h.map(func(x: Array) -> String: return "%.1f/%.1f %s" % [x[0], x[4], x[1]]))])


## Counts frames, after every other node has run, where the director's fight shot stands on a point its side can't see.
class Probe extends Node:
	var sp: Spectator
	var unseen := 0

	func _process(_d: float) -> void:
		if sp and sp.poi.is_finite() and sp.poi_kind == "fight" and not sp.sees(sp.poi):
			unseen += 1
			print("UNSEEN clock=%.3f poi=%s" % [sp.game.clock, sp.poi])

