extends SceneTree
## BUILDING GHOSTS (owner 2026-12-06, docs/building_ghosts.md):
##   godot --headless --fixed-fps 30 --script res://tools/test_building_ghosts.gd
## A placed building nobody has started is a PLAN: the finished building's picture, see-through, no collider (units
## walk through it, its cells are passable), untouchable and unseen by the enemy, its footprint still reserved for
## placement. When its builder gets there the units on it are told off it and it turns into a real site: solid, the
## construction picture. Palisade pieces the same, each one. A save keeps plans as plans and sites as sites.
var main: Node
var t := 0.0
var g
var started := false
var fails := 0
const CFG := {"map": "greenhold", "seed": 4243, "slots": [
	{"who": "you", "faction": "crown", "colour": 0, "side": 0},
	{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]}


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	t += _delta
	if t > 0.2 and main.game == null and not started:
		main.start(CFG.duplicate(true))
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		_quiet()
		_run()
	return false


func _quiet() -> void:
	for ai in g.ais:
		ai.process_mode = Node.PROCESS_MODE_DISABLED


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end:
		await physics_frame


func wait_for(cond: Callable, sec: float) -> bool:
	var end: float = g.clock + sec
	while g.clock < end:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _cells_ok(b: Building, team: int) -> bool:
	for y in b.size.y:
		for x in b.size.x:
			if not g.passable(b.cell + Vector2i(x, y), team):
				return false
	return true


func _tex_name(b: Building) -> String:
	return b.sprite.texture.resource_path.get_file() if b.sprite and b.sprite.texture else ""


## A straight run of `n` free cells on the main (left to right), clear of the hall.
func _row(n: int, hall: Building) -> Array:
	for dy in [8, -7, 10, -9, 12]:
		for dx in range(-14, 6):
			var c0: Vector2i = g.cell_of(hall.center()) + Vector2i(dx, dy)
			var ok := true
			for i in n:
				if g.placement_problem(0, "wall", c0 + Vector2i(i, 0)) != "" or not g._on_ground(c0 + Vector2i(i, -1), Vector2i(1, 3), int(g.height[g.idx(g.cell_of(hall.center()))])):
					ok = false
					break
			if ok:
				return [c0, c0 + Vector2i(n - 1, 0)]
	return []


func _run() -> void:
	g.explored.fill(1)
	for u in g.units.duplicate():
		if u.team == 0 and u.is_worker():
			g.consume_unit(u)
	await wait(1.0)
	g.players[0]["gold"] = 5000
	var hall: Building = g.halls_of(0)[0]
	var home: Vector2 = hall.center() + Vector2(0, hall.rect().size.y * 0.5 + 40.0)
	g._add_building("cottage", 0, g.find_spot(0, "cottage", hall, 5, 12, "far"), true)     # (a Barracks needs a Cottage)
	var spot: Vector2i = g.find_spot(0, "barracks", hall, 5, 10, "near")
	check(spot.x >= 0, "a spot for a Barracks")
	var cost := int(Defs.BUILDINGS["barracks"]["cost"])

	# ---- 1: the plan
	# (a Labourer sent on a long walk first, the plan Shift-queued behind it: the plan stays a plan for the checks)
	var far: Unit = g._add_unit("labourer", 0, home + Vector2(0, 60))
	var away := Vector2(Game.W, Game.H) * Game.T - home
	far.give({"o": "move", "p": g.cell_center(g.nearest_free(g.cell_of(away), 10))})
	var g0 := int(g.players[0]["gold"])
	var b: Building = g.place_building(0, "barracks", spot, [far], true)
	check(b != null and b.ghost and int(g.players[0]["gold"]) == g0 - cost, "placed: a plan, its price (%d) paid at once" % cost)
	await wait(0.3)
	check(_tex_name(b) == "barracks_built.png", "the plan shows the FINISHED building (%s)" % _tex_name(b))
	check(b.sprite.modulate.a < 0.6, "see-through (alpha %.2f)" % b.sprite.modulate.a)
	check(_cells_ok(b, 0) and _cells_ok(b, 1), "its cells are passable for both sides (no collider)")
	check(g.placement_problem(0, "cottage", b.cell) != "", "nothing else can be planned over it (%s)" % g.placement_problem(0, "cottage", b.cell))
	check(b.untouchable() and g.hidden_ghost(b, 1) and not g.hidden_ghost(b, 0), "the enemy can't touch it or see it; its own side sees it")

	# a soldier walks straight through it
	var r := b.rect()
	var from := Vector2(r.position.x - 70.0, r.get_center().y)
	var to := Vector2(r.end.x + 70.0, r.get_center().y)
	var m: Unit = g._add_unit("musketeer", 0, from)
	await wait(0.2)
	m.give({"o": "move", "p": to})
	var inside := [false]
	var got := await wait_for(func() -> bool:
		if r.grow(-6.0).has_point(m.position):
			inside[0] = true
		return m.position.distance_to(to) < 24.0 or not b.ghost, 20.0)
	check(got and inside[0] and b.ghost, "a Musketeer walks straight through the plan (inside %s)" % str(inside[0]))

	# an enemy next to it finds nothing to attack
	var foe: Unit = g._add_unit("musketeer", 1, r.get_center() + Vector2(0, r.size.y * 0.5 + 30.0))
	await wait(1.0)
	var tg = g.find_target(foe, 400.0)
	check(tg != b, "find_target never gives the plan (%s)" % (str(tg.kind) if tg else "nothing"))
	foe.give({"o": "attack", "e": b})
	await wait(1.5)
	check(not b.dead and b.ghost and b.progress == 0.0, "ordered to attack it: nothing happens to the plan")
	g.consume_unit(foe)

	# ---- 2: save and load with the plan standing, a soldier on it
	m.position = r.get_center()
	g.note_move(m)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.capture(g, main.last_cfg)))
	var cfg2 := CFG.duplicate(true)
	cfg2["resume"] = d
	main.start(cfg2)
	await physics_frame
	await physics_frame
	g = main.game
	_quiet()
	await wait(0.3)
	var lb: Array = g.buildings.filter(func(x: Building) -> bool: return x.kind == "barracks" and x.team == 0 and not x.dead)
	check(lb.size() == 1 and lb[0].ghost, "loaded: the plan is still a plan")
	if lb.is_empty():
		_end()
		return
	b = lb[0]
	r = b.rect()
	check(_cells_ok(b, 0) and _tex_name(b) == "barracks_built.png", "loaded: passable, the finished picture")
	var lm: Array = g.units.filter(func(x: Unit) -> bool: return x.kind == "musketeer" and x.team == 0 and not x.dead and r.has_point(x.position))
	check(lm.size() == 1, "loaded: the Musketeer still stands on it (not pushed out)")
	var labs: Array = g.units.filter(func(x: Unit) -> bool: return x.kind == "labourer" and x.team == 0 and not x.dead \
		and (x.order_target == b or x.queue.any(func(o: Dictionary) -> bool: return o.get("e") == b)))
	check(labs.size() == 1, "loaded: the Labourer still has the plan in his orders (%d)" % labs.size())
	await wait(1.0)
	check(not b.dead and b.ghost, "loaded: the plan is not dropped as abandoned")
	if labs.is_empty():
		_end()
		return
	# (bring him near to start it)
	var lab: Unit = labs[0]
	lab.position = r.get_center() + Vector2(-r.size.x * 0.5 - 50.0, 0)
	g.note_move(lab)
	lab.give({"o": "build", "e": b})

	# ---- 3: the builder arrives: units told off it, then solid, the site's picture
	var began := await wait_for(func() -> bool: return not b.ghost or b.dead, 60.0)
	check(began and not b.dead, "the Labourer gets there and starts it")
	await wait(0.3)
	check(not _cells_ok(b, 0), "started: its cells are solid")
	check(_tex_name(b) == "barracks_construction.png", "started: the construction picture (%s)" % _tex_name(b))
	check(b.sprite.modulate.a > 0.8, "started: no longer see-through (alpha %.2f)" % b.sprite.modulate.a)
	var on_it: Array = g.units.filter(func(x: Unit) -> bool: return not x.dead and not x.is_air() and x.order_target != b \
		and r.grow(-2.0).has_point(x.position))
	check(on_it.is_empty(), "nobody but its builders is left standing inside it (%s)" % str(on_it.map(func(x: Unit) -> String: return x.kind)))
	check(not b.untouchable() and not g.hidden_ghost(b, 1), "a started site can be seen and attacked")
	d = JSON.parse_string(JSON.stringify(SaveGame.capture(g, main.last_cfg)))
	var row_b: Array = Array(d["buildings"]).filter(func(x) -> bool: return String(x["k"]) == "barracks" and int(x["t"]) == 0)
	check(row_b.size() == 1 and not bool(row_b[0]["ghost"]), "a save keeps a started site as a site")

	# ---- 4: a palisade line: each piece a plan until its builder starts it
	g.players[0]["gold"] = 5000
	hall = g.halls_of(0)[0]
	var row := _row(8, hall)
	check(not row.is_empty(), "a row of 8 free cells for a palisade")
	if not row.is_empty():
		var mason: Unit = g._add_unit("labourer", 0, g.cell_center(row[0]) + Vector2(-40, 50))
		var n: int = g.place_line(0, "wall", row[0], row[1], [mason])
		var pieces: Array = g.buildings.filter(func(x: Building) -> bool: return x.kind == "wall" and x.team == 0 and not x.dead)
		check(n == 8 and pieces.all(func(x: Building) -> bool: return x.ghost), "8 pieces laid, all plans")
		await wait(0.2)
		check(pieces.all(func(x: Building) -> bool: return _tex_name(x).ends_with("_built.png") and x.sprite.modulate.a < 0.6), "each piece shows the finished palisade, see-through")
		var some := await wait_for(func() -> bool: return pieces.any(func(x: Building) -> bool: return not x.ghost), 30.0)
		var solid_n := pieces.filter(func(x: Building) -> bool: return not x.ghost).size()
		var plans := pieces.filter(func(x: Building) -> bool: return x.ghost)
		check(some and solid_n >= 1 and plans.size() >= 5, "the first piece started is solid, the rest still plans (%d solid, %d plans)" % [solid_n, plans.size()])
		check(plans.all(func(x: Building) -> bool: return g.passable(x.cell, 0) and g.passable(x.cell, 1)), "the planned pieces block nobody")
		# a soldier crosses the planned part of the line
		var px: Building = plans[plans.size() - 2]
		var a := px.rect().get_center() + Vector2(0, -60)
		var z := px.rect().get_center() + Vector2(0, 60)
		var s2: Unit = g._add_unit("musketeer", 0, a)
		await wait(0.2)
		s2.give({"o": "move", "p": z})
		var crossed := await wait_for(func() -> bool: return s2.position.y > px.rect().end.y + 4.0, 8.0)
		check(crossed, "a Musketeer crosses the palisade where it is only planned (y %.0f > %.0f)" % [s2.position.y, px.rect().end.y])
	_end()


func _end() -> void:
	print("building ghosts: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails > 0 else 0)
