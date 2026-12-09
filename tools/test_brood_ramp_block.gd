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
##  [scout]    `rampblock:scout`: a grub watches the foot of the Crown's ramp (its own, or the watching grub there)
##  [warn]     riders leave the Crown's main for the Mother: the scout's warning shuts the ramp before they reach it, and
##             they find a grown cocoon (not a 90-hp one), none gets up
##  [lost]     its scout killed: counted, no new one before SCOUT_COOL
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
	await scout_part()
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


## THE SCOUT (rampblock-scout): a grub at the foot of the Crown's ramp warns of riders leaving; the ramp shuts a ride ahead.
func scout_part() -> void:
	RB.on = true
	RB.no_post = true
	RB.scout_on = true
	RB.scout_at = 0.0
	await start(map)
	var ai = brood_ai()
	g.players[0]["gold"] += 800
	var rb = ai.rbk()
	var ok := await wait_for(func() -> bool:
		var w = rb.scout if rb.scout != null else ai._scout
		return rb.post != Vector2.INF and w != null and is_instance_valid(w) and not w.dead \
			and w.position.distance_to(rb.post) < (2.0 if w == rb.scout else 14.0) * Defs.TILE, 90.0)
	var who := "none"
	if rb.scout != null:
		who = "its own grub"
	elif ai._scout != null:
		who = "the watching grub"
	check(ok, "[scout] a grub watches the foot of the Crown's ramp (%s) at %.0f" % [who, g.clock])
	# riders leave the Crown's main for the Mother
	var q := BroodNew.queen(g, 0)
	var cst: Vector2 = (Vector2(g.starts[1]) + Vector2(2.5, 2.0)) * Defs.TILE
	var rs := riders_at(cst, 4)
	for r in rs:
		r.cmd_move(q.position)
	var shut_at := -1.0
	var near_at := -1.0
	var hp_at_near := -1.0
	var end: float = g.clock + 90.0
	var dbg_t := 0.0
	print("  post %s foot(enemy) %s our foot %s crown start %s scout %s" % [str(g.cell_of(rb.post)), str(g.cell_of(ai._foot)), str(g.cell_of(rb.foot)), str(g.starts[1]), str(g.cell_of(rb.scout.position)) if rb.scout else "-"])
	while g.clock < end:
		await physics_frame
		if OS.get_cmdline_user_args().has("dbg") and g.clock > dbg_t:
			dbg_t = g.clock + 1.0
			var r0: Unit = rs[0]
			print("   t %.1f rider %s vis %s d_ourfoot %.1f d_cst %.1f warned %d" % [g.clock, str(g.cell_of(r0.position)), str(g.is_visible_to(0, r0.position)), r0.position.distance_to(rb.foot) / Defs.TILE, r0.position.distance_to(cst) / Defs.TILE, int(rb.n["warned"])])
		if shut_at < 0.0 and (rb.is_shut() or (rb.grub != null and is_instance_valid(rb.grub) and rb.grub.order == "nb_morph")):
			shut_at = g.clock
		if near_at < 0.0:
			for r in rs:
				if not r.dead and r.position.distance_to(rb.foot) < 6.0 * Defs.TILE:
					near_at = g.clock
					if rb.turtle != null and is_instance_valid(rb.turtle):
						hp_at_near = rb.turtle.hp
					break
		if near_at >= 0.0 and g.clock > near_at + 12.0:
			break
	print("  warned %d (first %.1f), shut %.1f, riders at the ramp's foot %.1f, the gate turtle then %.0f hp" % [int(rb.n["warned"]),
		float(rb.n["first_warn"]), shut_at, near_at, hp_at_near])
	check(int(rb.n["warned"]) >= 1, "[warn] the riders leaving were seen and warned of")
	check(shut_at >= 0.0 and (near_at < 0.0 or shut_at < near_at - 10.0), "[warn] the ramp shut at least 10 s before they reached it")
	check(near_at < 0.0 or hp_at_near >= 280.0, "[warn] they found a grown cocoon or turtle (%.0f hp, a fresh cocoon is 90)" % hp_at_near)
	var rin: int = g.region_of(rb.inside)
	var up := 0
	for r in rs:
		if not r.dead and g.region_of(g.cell_of(r.position)) == rin:
			up += 1
	check(up == 0, "[warn] no rider got onto the main (%d did)" % up)
	for r in rs:
		if not r.dead:
			r.die()
	# its own scout killed: counted, none for SCOUT_COOL s
	ai._scout = null
	ai._watch_n = 99          # (the watching grub goes no more: only its own scout)
	ok = await wait_for(func() -> bool: return rb.scout != null and is_instance_valid(rb.scout), 30.0)
	if ok:
		rb.scout.die()
		await wait(2.0)
		var lost: int = int(rb.n["scout_lost"])
		await wait(10.0)
		check(lost >= 1 and rb.scout == null, "[lost] its scout's loss counted (%d), no new one at once" % lost)
	else:
		check(false, "[lost] its own scout went out once the watching grub was gone")
	RB.scout_on = false
	RB.scout_at = 150.0
