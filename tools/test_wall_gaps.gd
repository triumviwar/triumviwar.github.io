extends SceneTree
## WALLS CLOSE UP (docs/wall_gaps.md): a palisade dragged up to a building, a wall or a building's roof closes against
## it, so no one-cell hole is left a unit can walk through; a deliberate opening of two cells in the open stays.
## Each case is laid twice, with WallClose off (the old way: the hole is there) and on (closed), on fresh ground.
##   godot --headless --fixed-fps 30 --script res://tools/test_wall_gaps.gd
## With pictures (docs/shots/wall_gaps/before_*.png, after_*.png):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 \
##       --script res://tools/test_wall_gaps.gd -- shots
var main: Node
var t := 0.0
var g
var c
var started := false
var fails := 0
var shots := false
const OUT := "res://docs/shots/wall_gaps"
const WallClose := preload("res://scripts/wall_close.gd")


func _initialize() -> void:
	shots = "shots" in OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


## An open, level field of w x h cells (nothing on it), the nearest one to `near` at least 10 cells from the hall.
func _open_area(w: int, h: int, avoid: Array) -> Vector2i:
	var hall: Building = g.halls_of(0)[0]
	var best := Vector2i(-1, -1)
	var bd := INF
	for y in range(3, g.H - h - 3):
		for x in range(3, g.W - w - 3):
			var cc := Vector2i(x, y)
			var d := Vector2(cc).distance_to(Vector2(hall.cell))
			if d < 10.0 or d > bd:
				continue
			var clash := false
			for r in avoid:
				if (r as Rect2i).intersects(Rect2i(cc - Vector2i(2, 2), Vector2i(w + 4, h + 4))):
					clash = true
			if clash:
				continue
			var h0: int = g.height[g.idx(cc)]
			var ok := true
			for yy in h:
				for xx in w:
					var q := cc + Vector2i(xx, yy)
					if g.solid[g.idx(q)] != 0 or g.ramp[g.idx(q)] != 0 or g.height[g.idx(q)] != h0:
						ok = false
						break
				if not ok:
					break
			if ok:
				best = cc
				bd = d
	return best


## Every planned piece of the player's turned into a finished one (as the labourers would).
func _finish_walls() -> void:
	var cells: Array = []
	for b in g.buildings.duplicate():
		if b.kind == "wall" and b.team == 0 and not b.dead and not b.built:
			cells.append(b.cell)
			g._remove_quietly(b)
	for cc in cells:
		g._add_building("wall", 0, cc, true)
	for cc in cells:
		g.relink_walls(cc)


func _all_count() -> int:
	var n := 0
	for b in g.buildings:
		if b.kind == "wall" and not b.dead and b.team == 0:
			n += 1
	return n


func _wall(cc: Vector2i) -> bool:
	return g._own_wall_at(0, cc) != null


## Can a man walk (by the pathfinder, corners included) from cell a to cell b?
func _walks(a: Vector2i, b: Vector2i) -> bool:
	g._update_regions()
	var p: PackedVector2Array = g.grid_path(-1, a, b, true)
	return not p.is_empty() and g.cell_of(p[p.size() - 1]) == b


## The screen point over a world point.
func _scr_w(p: Vector2) -> Vector2:
	return g.get_viewport().get_canvas_transform() * p


func _mouse(p: Vector2, pressed: bool, motion := false) -> void:
	if motion:
		var m := InputEventMouseMotion.new()
		m.position = _scr_w(p)
		c._on_input(m)
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = _scr_w(p)
	c._on_input(e)


## A drag from world point p to world point q with the palisade (press, move, let go), as the player does.
func _drag(p: Vector2, q: Vector2) -> void:
	c.begin_place("wall")
	_mouse(p, false, true)
	_mouse(p, true)
	_mouse(q, false, true)
	_mouse(q, false)


func _shoot(name: String, at: Vector2, zoom: float) -> void:
	if not shots:
		return
	var cam: Camera2D = g.camera
	cam.position = at
	cam.zoom = Vector2(zoom, zoom)
	cam.reset_smoothing()
	if c != null:
		c.cancel_mode()
		var mm := InputEventMouseMotion.new()
		mm.position = Vector2(1270, 10)          # (the pointer off the field: no tooltip over the picture)
		c._on_input(mm)
	for i in 6:
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.get_viewport().get_texture().get_image().save_png(OUT.path_join(name))
	print("shot ", OUT.path_join(name))


## THE OWNER'S CASE: a pen closed by a Barracks and a Cottage, three walls dragged to them "by eye": the pointer let go
## over the Barracks' roof and the Cottage's roof (on the open cells above their footprints). Returns whether a man
## inside could walk out.
func _pen(a: Vector2i, on: bool, tag: String) -> bool:
	WallClose.enabled = on
	var bar: Building = g._add_building("barracks", 0, a + Vector2i(9, 7), true)       # x 9-12, y 7-9
	var cot: Building = g._add_building("cottage", 0, a + Vector2i(9, 15), true)       # x 9-10, y 15-16
	for i in 3:
		await process_frame
	# west, north and south sides: plain straight runs (the pen: x 2 to 12, y 2 to 20)
	g.place_line(0, "wall", a + Vector2i(2, 2), a + Vector2i(12, 2), [])
	g.place_line(0, "wall", a + Vector2i(2, 2), a + Vector2i(2, 20), [])
	g.place_line(0, "wall", a + Vector2i(2, 20), a + Vector2i(10, 20), [])
	# the east side: the Barracks (x 9-12, y 7-9) and the Cottage (x 9-10, y 15-16) and three drags aimed at them by eye
	var ctop: Rect2 = cot.sprite_rect()
	# 1. down column 12 from the north wall to the Barracks: let go a little over its roof (two cells short)
	var bx: float = g.cell_center(a + Vector2i(12, 0)).x
	_drag(Vector2(bx, g.cell_center(a + Vector2i(12, 3)).y), Vector2(bx, g.cell_center(a + Vector2i(12, 4)).y))
	# 2. down column 10 from under the Barracks toward the Cottage: let go just over its roof (one cell short)
	var cx: float = g.cell_center(a + Vector2i(10, 0)).x
	_drag(Vector2(cx, g.cell_center(a + Vector2i(10, 10)).y), Vector2(cx, ctop.position.y - 20.0))
	# 3. up column 10 from the south wall to the Cottage: one cell short of it
	_drag(Vector2(cx, g.cell_center(a + Vector2i(10, 19)).y), Vector2(cx, g.cell_center(a + Vector2i(10, 18)).y))
	_finish_walls()
	for i in 3:
		await process_frame
	var out := _walks(a + Vector2i(5, 11), a + Vector2i(18, 11))
	await _shoot("%s_pen.png" % tag, g.cell_center(a + Vector2i(9, 13)), 0.85)
	return out


func _clear(r: Rect2i) -> void:
	for b in g.buildings.duplicate():
		if b.team == 0 and not b.dead and r.has_point(b.cell):
			g._remove_quietly(b)
	for i in 3:
		await process_frame


func _run() -> void:
	c = g.controls
	g.explored.fill(1)
	if "reveal" in g:
		g.reveal = true
	Settings.device = "pc"
	g.players[0]["gold"] = 50000
	var avoid: Array = []
	var a := _open_area(22, 24, avoid)
	check(a.x >= 0, "an open field for the pen")
	if a.x < 0:
		quit(1)
		return
	avoid.append(Rect2i(a, Vector2i(22, 24)))
	var labs: Array = g.units.filter(func(u) -> bool: return u.team == 0 and u.kind == "labourer")
	g._add_building("cottage", 0, a + Vector2i(19, 22), true)       # (the palisade needs a Cottage)
	for u in labs:
		u.position = g.cell_center(a + Vector2i(18, 1))
	g.set_selection([])          # (no builders: the planned pieces are finished by the test itself, _finish_walls)
	g.camera.position = g.cell_center(a + Vector2i(10, 11))
	g.camera.zoom = Vector2(1.1, 1.1)
	g.camera.reset_smoothing()
	for i in 3:
		await process_frame
	# --- the owner's pen, before and after
	var leak_before: bool = await _pen(a, false, "before")
	check(leak_before, "before: the pen leaks (the drags stopped a cell short of the Barracks and the Cottage)")
	await _clear(Rect2i(a - Vector2i(1, 1), Vector2i(24, 23)))
	var leak_after: bool = await _pen(a, true, "after")
	check(not leak_after, "after: the pen is closed (no man walks out)")
	check(_wall(a + Vector2i(12, 5)) and _wall(a + Vector2i(12, 6)) and _wall(a + Vector2i(10, 14)) and _wall(a + Vector2i(10, 17)),
			"the closing cells were laid: under the Barracks' roof and both sides of the Cottage")
	var endp: Building = g._own_wall_at(0, a + Vector2i(12, 6))
	check(endp != null and endp.links & 4 != 0, "the end piece joins the Barracks below it (its stakes reach the roof's foot): links %d" % (endp.links if endp else -1))
	await _clear(Rect2i(a - Vector2i(1, 1), Vector2i(24, 23)))
	WallClose.enabled = true
	# --- straight runs aimed at a building from each side: one short (closed), two short in the open (left open)
	var b0: Building = g._add_building("armoury", 0, a + Vector2i(8, 8), true)          # x 8-11, y 8-10
	for i in 2:
		await process_frame
	var cases := [
		["from the west, one short", a + Vector2i(1, 8), a + Vector2i(6, 8), [a + Vector2i(7, 8)], true],
		["from the east, one short", a + Vector2i(18, 9), a + Vector2i(13, 9), [a + Vector2i(12, 9)], true],
		["from the south, one short", a + Vector2i(9, 18), a + Vector2i(9, 12), [a + Vector2i(9, 11)], true],
		["from the north, two short, the second under its roof", a + Vector2i(10, 1), a + Vector2i(10, 5), [a + Vector2i(10, 6), a + Vector2i(10, 7)], true],
		["from the west, two short in the open (an opening kept)", a + Vector2i(1, 10), a + Vector2i(5, 10), [a + Vector2i(6, 10)], false],
		["diagonal, one short of its corner", a + Vector2i(2, 2), a + Vector2i(6, 6), [a + Vector2i(7, 7)], true],
		["diagonal from the south-east, one short", a + Vector2i(17, 16), a + Vector2i(13, 12), [a + Vector2i(12, 11)], true],
	]
	for cs in cases:
		g.place_line(0, "wall", cs[1], cs[2], [])
		var all := true
		for cc in cs[3]:
			all = all and g._own_wall_at(0, cc) != null
		check(all == cs[4], "%s: %s" % [cs[0], "closed" if cs[4] else "left as it was"])
	# a run that ends one short of another wall keeps its gap (owner 2026-12-06); a single piece adds nothing
	g.place_line(0, "wall", a + Vector2i(1, 20), a + Vector2i(8, 20), [])
	g.place_line(0, "wall", a + Vector2i(10, 22), a + Vector2i(10, 22), [])
	check(g._own_wall_at(0, a + Vector2i(10, 21)) == null, "a single piece is just that piece")
	g.place_line(0, "wall", a + Vector2i(12, 20), a + Vector2i(10, 20), [])
	check(not _wall(a + Vector2i(9, 20)), "a run one short of another wall keeps its gap (the owner: a one-cell gap is a gap)")
	# the ghost shows the closing cells before the click
	c.begin_place("wall")
	c.line_from = a + Vector2i(16, 2)
	c.ghost_cell = a + Vector2i(16, 6)
	var shown: Array = WallClose.path_cells(g, 0, "wall", c.wall_path())
	check(shown.size() == 5 and shown.has(a + Vector2i(16, 6)), "a run in the open gets nothing added (%d)" % shown.size())
	c.cancel_mode()
	# diagonals leave no corner a man cuts through
	_finish_walls()
	check(g.grid_path(-1, a + Vector2i(4, 3), a + Vector2i(3, 4), false).size() > 2,
			"no step straight through a diagonal wall's corner (from one side of the diagonal to the other)")
	await _shoot("after_cases.png", g.cell_center(a + Vector2i(10, 11)), 1.1)
	# a man shut in a triangle with a diagonal side, sent straight across the diagonal, stays in (no corner slipped)
	var d := _open_area(19, 19, avoid)      # (inside it 91 cells: a smaller pocket lets a man walk out, Game.POCKET)
	check(d.x >= 0, "an open field for the triangle")
	if d.x >= 0:
		g.place_line(0, "wall", d + Vector2i(1, 1), d + Vector2i(16, 1), [])
		g.place_line(0, "wall", d + Vector2i(1, 1), d + Vector2i(1, 16), [])
		g.place_line(0, "wall", d + Vector2i(16, 1), d + Vector2i(1, 16), [])
		_finish_walls()
		var m: Unit = g._add_unit("musketeer", 0, g.cell_center(d + Vector2i(4, 4)))
		m.give({"o": "move", "p": g.cell_center(d + Vector2i(13, 13))})
		print("triangle: path out by the grid ", _walks(d + Vector2i(4, 4), d + Vector2i(13, 13)), " walls ", _all_count())
		for i in 300:
			await process_frame
		var mc: Vector2i = g.cell_of(m.position) - d
		check(mc.x + mc.y < 17 and mc.x > 1 and mc.y > 1, "a man sent across a diagonal wall stays inside it (at %s)" % str(mc))
		await _shoot("after_diagonal.png", g.cell_center(d + Vector2i(8, 8)), 1.1)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)
