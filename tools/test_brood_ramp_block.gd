extends SceneTree
## THE RAMP BLOCK (brood-ramp-block, docs/brood_ramp_block.md): the Brood computer shuts its main's ramp with a Mound
## Turtle when riders come, and opens it when they are gone and its own want through.
##  [spot]     the gate spot is found (one turtle footprint that cuts the main off from the ramp's foot)
##  [post]     v the Crown a grub leaves work and waits on the spot
##  [shut]     riders seen: the grub turns into a Mound Turtle there: the ramp's cells are solid at once
##  [blocked]  the riders sent up to the Mother can't get onto the main
##  [pocket]   the shut main is no pocket (BroodLayout: its creatures are not walked out through the turtle)
##  [open]     riders gone, CALM s, a grub sent out: the turtle uproots and the grub gets out
##  [reshut]   riders again: the gate turtle roots where it stands, at once
##  [nopost]   on, as `rampblock:on` plays it: no grub waits; riders come, the nearest grub runs to the ramp and shuts it
##  [off]      as by default (AIBroodRampBlock.on false; `rampblock:on` turns it on): no post, no shut
##   godot --headless --fixed-fps 30 --script res://tools/test_brood_ramp_block.gd -- [map:greenhold]
const RB := preload("res://scripts/ai_brood_ramp_block.gd")
var main: Node
var g: Game
var fails := 0
var map := "greenhold"


func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("map:"):
			map = a.substr(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	var n := 0
	while g.clock < end and n < int(sec * 60) + 300:
		await physics_frame
		n += 1


func wait_for(f: Callable, sec: float) -> bool:
	var end: float = g.clock + sec
	var n := 0
	while g.clock < end and n < int(sec * 60) + 300:
		if f.call():
			return true
		await physics_frame
		n += 1
	return f.call()


func start(m: String) -> void:
	main.start({"map": m, "seed": 7, "slots": [
		{"who": "hard", "faction": "brood", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false


func brood_ai():
	for a in g.ais:
		if a.team == 0:
			return a
	return null


func riders_at(p: Vector2, k: int) -> Array:
	var out: Array = []
	for i in k:
		var u := g._add_unit("cuirassier", 1, p + Vector2(i * 20.0, (i % 2) * 20.0))
		out.append(u)
	return out


func _run() -> void:
	await process_frame
	await start(map)
	var ai = brood_ai()
	RB.on = true          # (off by default: rampblock:on)
	RB.no_post = false    # (the grub on post: rampblock:post)
	RB.grub_at = 0.0
	g.players[0]["gold"] += 600
	await wait(3.0)
	var rb = ai.rbk()
	check(rb.spot != Vector2.INF, "[spot] the gate spot on %s: cell %s" % [map, str(rb.cell)])
	if rb.spot == Vector2.INF:
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	var ok := await wait_for(func() -> bool: return rb.grub != null and is_instance_valid(rb.grub) \
		and rb.grub.position.distance_to(rb.spot) < 12.0, 40.0)
	check(ok, "[post] a grub waits on the gate spot")
	# riders come: just below the ramp, where the grub on the ramp sees them
	var dir: Vector2 = (rb.foot - rb.top).normalized()
	var rs := riders_at(rb.foot + dir * 3.0 * Defs.TILE, 4)
	ok = await wait_for(func() -> bool: return rb.is_shut(), 5.0)
	check(ok, "[shut] the grub turned into a Mound Turtle across the ramp at %.1f" % g.clock)
	var fc := 0
	for y in 3:
		for x in 3:
			if g.solid[g.idx(rb.cell + Vector2i(x, y))] == 2:
				fc += 1
	check(fc == 9, "[shut] its 9 cells are solid (%d)" % fc)
	var q := BroodNew.queen(g, 0)
	for r in rs:
		if not r.dead:
			r.cmd_move(q.position)
	await wait(14.0)
	var rin: int = g.region_of(rb.inside)
	var up := 0
	for r in rs:
		if not r.dead and g.region_of(g.cell_of(r.position)) == rin:
			up += 1
	check(up == 0, "[blocked] no rider got onto the main (%d did)" % up)
	check(not BroodLayout.own_pocket(g, rb.inside, 0) and BroodLayout.gate_region(g, 0) == rin, "[pocket] the shut main is no pocket")
	# riders leave; a grub is sent out
	for r in rs:
		if not r.dead:
			r.die()
	var out_g: Unit = g._add_unit("raptor", 0, g.cell_center(rb.inside) + (rb.top - rb.foot).normalized() * 3.0 * Defs.TILE)
	ai.held.append(out_g)
	out_g.cmd_move(rb.foot + dir * 4.0 * Defs.TILE)
	ok = await wait_for(func() -> bool: return not rb.is_shut(), RB.CALM + 40.0)
	check(ok, "[open] the gate turtle got up (%.1f)" % g.clock)
	await wait(3.0)
	var sc := 0
	for y in 3:
		for x in 3:
			sc += 1 if g.solid[g.idx(rb.cell + Vector2i(x, y))] != 0 else 0
	print("  after open: solid cells %d, tmode %s, region in %d foot %d" % [sc, rb.turtle.tesla_mode, g.region_of(rb.inside), g.region_of(g.cell_of(rb.foot))])
	if out_g != null and not out_g.dead:
		out_g.cmd_move(rb.foot + dir * 4.0 * Defs.TILE)          # (its order ran out at the shut gate: sent again)
	var goal_out: Vector2 = rb.foot + dir * 4.0 * Defs.TILE
	ok = await wait_for(func() -> bool: return out_g != null and out_g.position.distance_to(goal_out) < 2.0 * Defs.TILE, 25.0)
	check(ok, "[open] the Raptor sent out got out")
	if not ok:
		print("  raptor: ", "none" if out_g == null else "%s order %s at %s goal %s turtle %s" % [str(out_g.dead), out_g.order, str(g.cell_of(out_g.position)), str(g.cell_of(out_g.path_goal)), str(g.cell_of(rb.turtle.position)) if rb.turtle else "-"])
	check(rb.turtle != null and rb.turtle.position.distance_to(rb.spot) < 40.0, "[open] the gate turtle stands by its spot, walking")
	await wait(3.0)
	var rs2 := riders_at(rb.foot + dir * 3.0 * Defs.TILE, 3)
	ok = await wait_for(func() -> bool: return rb.is_shut(), 5.0)
	check(ok, "[reshut] riders again: it roots at once (%.1f)" % g.clock)
	check(int(rb.n["reshut"]) >= 1, "[reshut] counted")
	# off
	RB.on = false
	await start(map)
	ai = brood_ai()
	g.players[0]["gold"] += 600
	await wait(3.0)
	var rs3 := riders_at(Vector2(g.starts[0]) * Defs.TILE, 1)
	await wait(6.0)
	check(ai.rb == null or (ai.rb.grub == null and not ai.rb.is_shut()), "[off] by default: no post, no shut")
	# the default when on: no grub waits; riders come, the nearest grub runs to the ramp and turns into the turtle
	for r in rs3:
		if not r.dead:
			r.die()
	RB.on = true
	RB.no_post = true
	var rb2 = ai.rbk()
	await wait(1.0)
	var dir2: Vector2 = (rb2.foot - rb2.top).normalized()
	check(rb2.grub == null, "[nopost] no grub waits on the ramp before riders come")
	riders_at(rb2.foot + dir2 * 6.0 * Defs.TILE, 3)
	var shut2 := await wait_for(func() -> bool: return rb2.is_shut(), 25.0)
	check(shut2, "[nopost] riders coming: a grub ran to the ramp and shut it (%.1f)" % g.clock)
	RB.no_post = false
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)
