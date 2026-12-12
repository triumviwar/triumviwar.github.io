extends SceneTree
## PLAN GHOSTS (job plan-ghosts, docs/plan_ghosts.md; the owner's BUILDING GHOSTS, 2026-12-06):
##   godot --headless --fixed-fps 30 --script res://tools/test_plan_ghosts.gd
## What tools/test_building_ghosts.gd does not already cover:
##  1. the Crown: a plan is the finished picture, see-through, walk-through; a second plan over it is refused; ABANDON
##     gives back ALL of it and frees its cells; a started site is solid and ABANDON gives back 75%
##  2. the Clockwork: a plan waiting for its crate is the finished picture, see-through, walk-through, kept out of the
##     gear network; it turns solid when its crate lands
##  3. two computers (Crown v Clockwork, Normal) play 4 minutes: both still build, no plan is left standing for long,
##     every started site is solid
## Prints PASS / FAIL per check and "plan ghosts: PASS" at the end (exit 1 on a failure).
var main: Node
var g
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _start(cfg: Dictionary, quiet: bool) -> void:
	if main:
		main.queue_free()
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(int(cfg["seed"]))
	main.start(cfg)
	await process_frame
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if quiet:
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end and not g.over:
		await physics_frame


func wait_for(cond: Callable, sec: float) -> bool:
	var end: float = g.clock + sec
	while g.clock < end:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func _passable(b: Building, team: int) -> bool:
	for y in b.size.y:
		for x in b.size.x:
			if not g.passable(b.cell + Vector2i(x, y), team):
				return false
	return true


## Solid where the finished building is solid (a Farm's crop rows and a Mill's yard are walked by design: field_cells).
func _solid(b: Building) -> bool:
	var open: Array = Building.field_cells(b.kind)
	for y in b.size.y:
		for x in b.size.x:
			if open.has(Vector2i(x, y)):
				continue
			if g.passable(b.cell + Vector2i(x, y), b.team):
				return false
	return true


func _tex(b: Building) -> String:
	return b.sprite.texture.resource_path.get_file() if b.sprite and b.sprite.texture else ""


func _send_away(u: Unit, home: Vector2) -> void:
	var away := Vector2(Game.W, Game.H) * Game.T - home
	u.give({"o": "move", "p": g.cell_center(g.nearest_free(g.cell_of(away), 10))})


func _walks_through(b: Building, team: int, kind: String) -> bool:
	var r := b.rect()
	var from := Vector2(r.position.x - 70.0, r.get_center().y)
	var to := Vector2(r.end.x + 70.0, r.get_center().y)
	var m: Unit = g._add_unit(kind, team, from)
	await wait(0.2)
	m.give({"o": "move", "p": to})
	var inside := [false]
	var got := await wait_for(func() -> bool:
		if r.grow(-6.0).has_point(m.position):
			inside[0] = true
		return m.position.distance_to(to) < 24.0 or not b.ghost, 20.0)
	var ok: bool = got and inside[0] and b.ghost
	g.consume_unit(m)
	return ok


func _run() -> void:
	await _crown()
	await _clockwork()
	await _computers()
	print("plan ghosts: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(1 if fails > 0 else 0)


# ---- 1: the Crown
func _crown() -> void:
	await _start({"map": "greenhold", "seed": 4243, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]}, true)
	g.explored.fill(1)
	await wait(1.0)
	g.players[0]["gold"] = 5000
	var hall: Building = g.halls_of(0)[0]
	var home: Vector2 = hall.center() + Vector2(0, hall.rect().size.y * 0.5 + 40.0)
	g._add_building("cottage", 0, g.find_spot(0, "cottage", hall, 5, 12, "far"), true)
	var spot: Vector2i = g.find_spot(0, "barracks", hall, 5, 10, "near")
	var far: Unit = g._add_unit("labourer", 0, home + Vector2(0, 60))
	_send_away(far, home)
	var g0 := int(g.players[0]["gold"])
	var b: Building = g.place_building(0, "barracks", spot, [far], true)
	check(b != null and b.ghost, "crown: placed Barracks is a plan")
	if b == null:
		return
	await wait(0.3)
	check(_tex(b) == "barracks_built.png" and b.sprite.modulate.a < 0.6,
		"crown: drawn as the finished building, see-through (%s, alpha %.2f)" % [_tex(b), b.sprite.modulate.a])
	check(_passable(b, 0) and _passable(b, 1), "crown: no collider (its cells are passable for both sides)")
	check(await _walks_through(b, 0, "musketeer"), "crown: a Musketeer walks straight through the plan")
	# a second plan over it: refused
	var lab2: Unit = g._add_unit("labourer", 0, home + Vector2(30, 60))
	var b2: Building = g.place_building(0, "barracks", spot + Vector2i(1, 0), [lab2], true)
	check(b2 == null, "crown: a second plan overlapping the first is refused")
	if b2:
		g.abandon(b2)
	# abandon the plan: ALL of the price back, the cells free
	var gb := int(g.players[0]["gold"])
	g.abandon(b)
	await wait(0.2)
	check(int(g.players[0]["gold"]) == gb + int(Defs.BUILDINGS["barracks"]["cost"]) and int(g.players[0]["gold"]) == g0,
		"crown: abandoning a plan gives ALL its price back (%d -> %d)" % [gb, int(g.players[0]["gold"])])
	check(g.side_ghost_at(0, spot) == null and g.placement_problem(0, "barracks", spot) == "",
		"crown: the abandoned plan's footprint is free again")
	# a started site: solid, construction picture, abandoning gives 75%
	var lab: Unit = g._add_unit("labourer", 0, g.cell_center(spot) + Vector2(-80, 0))
	var s: Building = g.place_building(0, "barracks", spot, [lab])
	check(s != null and s.ghost, "crown: placed again, a plan until its Labourer gets there")
	if s == null:
		return
	var began := await wait_for(func() -> bool: return not s.ghost or s.dead, 40.0)
	await wait(0.3)
	check(began and not s.dead and _solid(s), "crown: the Labourer starts it: solid (collider on)")
	check(_tex(s) == "barracks_construction.png" and s.sprite.modulate.a > 0.8,
		"crown: started: the construction picture, nearly opaque (%s, alpha %.2f)" % [_tex(s), s.sprite.modulate.a])
	var gs := int(g.players[0]["gold"])
	g.abandon(s)
	await wait(0.2)
	check(int(g.players[0]["gold"]) == gs + int(s.price() * 0.75), "crown: abandoning a started site gives 75% back")


# ---- 2: the Clockwork
func _clockwork() -> void:
	await _start({"map": "greenhold", "seed": 4244, "slots": [
		{"who": "you", "faction": "clockwork", "colour": 0, "side": 0},
		{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]}, true)
	g.explored.fill(1)
	await wait(1.0)
	g.players[0]["gold"] = 5000
	var hall: Building = g.halls_of(0)[0]
	var kind: String = Defs.FACTIONS["clockwork"]["supply"]
	var spot: Vector2i = g.find_spot(0, kind, hall, 4, 12, "near")
	check(spot.x >= 0, "clockwork: a spot for a %s" % kind)
	var winders: Array = g.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.kind == "winder" and not u.dead)
	check(not winders.is_empty(), "clockwork: a Winder to build it")
	if spot.x < 0 or winders.is_empty():
		return
	var w: Unit = winders[0]
	var b: Building = g.place_building(0, kind, spot, [w])
	check(b != null and b.ghost, "clockwork: placed %s is a plan" % kind)
	if b == null:
		return
	await wait(0.2)
	if b.ghost:
		check(_tex(b) == "%s_built.png" % kind and b.sprite.modulate.a < 0.6,
			"clockwork: drawn as the finished building, see-through (%s, alpha %.2f)" % [_tex(b), b.sprite.modulate.a])
		check(_passable(b, 0) and _passable(b, 1), "clockwork: no collider while its crate is on its way")
		check(b.untouchable() and g.hidden_ghost(b, 1), "clockwork: untouchable and unseen by the enemy")
	var landed := await wait_for(func() -> bool: return not b.ghost or b.dead, 90.0)
	await wait(0.5)
	check(landed and not b.dead and _solid(b), "clockwork: the crate lands: a real site, solid")
	check(b.sprite.modulate.a > 0.8 or b.unfold_t >= 0.0, "clockwork: no longer drawn as a plan (alpha %.2f)" % b.sprite.modulate.a)


# ---- 3: two computers play 4 minutes
func _computers() -> void:
	await _start({"map": "greenhold", "seed": 4245, "slots": [
		{"who": "normal", "faction": "crown", "colour": 0, "side": 0},
		{"who": "normal", "faction": "clockwork", "colour": 1, "side": 1}]}, false)
	var start_n := [0, 0]
	for b in g.buildings:
		if b.team < 2 and not b.dead and b.built:
			start_n[b.team] += 1
	var bad_site := [0]
	var bad_kinds: Array = []
	var max_plan_age := [0.0]
	while g.clock < 240.0 and not g.over:
		for _i in 15:
			await physics_frame
		for b in g.buildings:
			if b.dead or b.built:
				continue
			if b.ghost:
				max_plan_age[0] = maxf(max_plan_age[0], g.clock - b.placed_clk)
			elif b.kind != "wall" and b.kind != "gate" and not _solid(b):
				bad_site[0] += 1
				if not bad_kinds.has(b.kind):
					bad_kinds.append(b.kind)
	var n := [0, 0]
	for b in g.buildings:
		if b.team < 2 and not b.dead and b.built:
			n[b.team] += 1
	check(n[0] >= start_n[0] + 4, "computers: the Crown builds in 4 minutes (%d -> %d buildings)" % [start_n[0], n[0]])
	check(n[1] >= start_n[1] + 4, "computers: the Clockwork builds in 4 minutes (%d -> %d buildings)" % [start_n[1], n[1]])
	check(bad_site[0] == 0, "computers: every started site is solid (%d looks at a walk-through site: %s)" % [bad_site[0], str(bad_kinds)])
	check(max_plan_age[0] < 120.0, "computers: no plan stands unstarted for long (oldest %.0f s)" % max_plan_age[0])
