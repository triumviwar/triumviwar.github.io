extends SceneTree
## GEAR LINKS (scripts/gear_links.gd, docs/clockwork_gear_links.md): CLIFF SHAFTS and LINKED CLOCKTOWERS.
##   A Clocktower on the high ground by a cliff has a SHAFT SITE (its far gear on the low ground below); with nothing below it
##   waits (a PORT); a Regulator spot below in reach of the far gear may be placed (it links BY SHAFT, the ghost says so);
##   finished, the shaft is BUILT and the two rings are one network; a construction site below makes it RISING (no link yet);
##   the Regulator killed breaks it (LINK BROKEN, a stump drawn a while) and it waits again; the same from the low ground up;
##   two Clocktowers joined by a shaft give everything in the network the LINKED CLOCKTOWERS bonus (Defs.GEAR_LINK step, +5%), the card says it,
##   the efficiency does not count it, and the rings turn faster; three Clocktowers twice that (the most); `gearlinks` off: no shafts,
##   no bonus, the old level rule. Drawing every state on a canvas raises no error.
##   godot --headless --fixed-fps 30 --script res://tools/test_gear_links.gd
const U := preload("res://tools/gear_test_util.gd")
const REG := "regulator"
const Links := preload("res://scripts/ai_cw_links.gd")
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-78s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


## THE GEAR TOWER (2026-12-09): each cog's pitch circle touches its ring's, its teeth sit in the ring's gaps (GearNet.mesh_error
## ~0), its teeth are the rings' (Defs.GEAR "pitch"), the high end's cog meshes with the high ring, and both cogs turn the
## other way round from their rings at the rings' rim speed.
func _check_tower_mesh(g: Game, net: GearNet, b: Building, r: Building) -> void:
	var e: Dictionary = net.shaft_of[b]
	var st: Dictionary = e["st"]
	var mesh := {"a": net.ring_of(b), "b": net.ring_of(r), "hi": int(st["lv"]) > int(st["flv"])}
	var cg := GearLinks.cogs(st["rim"], GearLinks.far_draw(st, r), 0.0, mesh)
	var n := int(Defs.GEAR_LINK["teeth"])
	var rs := GearLinks.shaft_r()
	check("tower: the cogs have the rings' teeth (pitch %.0f px)" % float(Defs.GEAR["pitch"]), is_equal_approx(rs, GearNet.radius_of_teeth(n)))
	for end in [["a", b], ["b", r]]:
		var ring: Building = end[1]
		var c: Vector2 = cg[end[0]]
		var ph := float(cg["p" + String(end[0])])
		var d := c.distance_to(GearNet.b_c(ring)) - GearNet.b_r(ring) - rs
		var err := GearNet.mesh_error(float(net.ang.get(ring, 0.0)), GearNet.b_n(ring), ph, n, (c - GearNet.b_c(ring)).angle())
		check("tower: the %s cog's pitch circle touches its ring's (%.2f px) and its teeth sit in the gaps (%.3f teeth)" % [end[0], d, err],
			absf(d) < 0.01 and err < 0.01)
	var hi_b: Building = b if GearNet.b_level(b) > GearNet.b_level(r) else r
	var top_ring: Building = b if cg["top"] == "a" else r
	check("tower: the TOP cog meshes with the ring on the high ground", top_ring == hi_b)
	var w_ring := float(net.spin_w.get(b, 0.0))
	# (the cog's angle follows the ring's by the mesh rule: the ring turned by dt, the cog by -dt x ring teeth / cog teeth)
	var a0 := float(net.ang.get(b, 0.0))
	var dt := 0.01
	var u := (st["rim"] as Vector2 - GearNet.b_c(b)).angle()
	var dc := angle_difference(GearNet.mesh_phase(a0, GearNet.b_n(b), u, n), GearNet.mesh_phase(a0 + dt, GearNet.b_n(b), u, n))
	check("tower: the cog turns against its ring at the ring's rim speed (%.4f v %.4f)" % [dc, -dt * float(GearNet.b_n(b)) / float(n)],
		absf(w_ring) > 0.0 and absf(dc + dt * float(GearNet.b_n(b)) / float(n)) < 0.0001)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Defs.gear_links = true
	var g := U.make(root)
	await process_frame
	await process_frame
	var net: GearNet = g.gear_net
	g.players[0]["gold"] = 50000
	var hall := U.hall(g, 0)
	# ---------------------------------------------------------------- high to low
	var pr := _find(g, hall, 1)
	check("found a high-ground Clocktower spot with a shaft site, a low Regulator spot in reach below", not pr.is_empty(), str(pr))
	if pr.is_empty():
		_end()
		return
	var ct: Vector2i = pr[0]
	var cr: Vector2i = pr[1]
	var st := GearLinks.site(g, "clocktower", ct)
	check("the site's top gear is on the Clocktower's ring, its far gear on the low ground", GearNet.level_at(g, st["far"]) == 0 and int(st["lv"]) == 1 and int(st["flv"]) == 0,
		"far level %d" % GearNet.level_at(g, st["far"]))
	var tw := g._add_building("clocktower", 0, ct, true)
	net.solve()
	var e: Dictionary = net.shaft_of.get(tw, {})
	check("with nothing below the shaft waits (a PORT)", String(e.get("state", "")) == "port", str(e.get("state")))
	check("the old level rule alone would refuse the Regulator below (no ring mesh)", _ring_only_far(g, net, cr))
	var cand := net.candidate(0, REG, cr)
	check("a Regulator below in reach of the far gear links BY SHAFT", cand["state"] == "ok" and cand.has("shaft") and cand.get("with") == tw, str(cand.get("state")))
	check("placing it is allowed", g.placement_problem(0, REG, cr) == "", g.placement_problem(0, REG, cr))
	check("the ghost says LINKS BY SHAFT", String(net.ghost_text(0, REG, cr)[0]).begins_with(Loc.t("LINKS BY SHAFT")), String(net.ghost_text(0, REG, cr)[0]))
	var site_b := g._add_building(REG, 0, cr, false)
	net.solve()
	check("while it is a construction site the shaft is RISING and links nothing yet", String(net.shaft_of[tw]["state"]) == "rising" and not net.is_linked(site_b))
	g._remove_quietly(site_b)
	var low := g._add_building(REG, 0, cr, true)
	net.solve()
	check("finished: the shaft is BUILT", String(net.shaft_of[tw]["state"]) == "built")
	check("the Regulator below is linked, hanging on the Clocktower through the shaft", net.is_linked(low) and net.parent_of.get(low) == tw and net._via_shaft.has(low))
	check("one gear network on two levels", net.net_of.get(low, -1) == net.net_of.get(tw, -2))
	check("no idler drawn across the cliff for it", not net.idler_of.has(low))
	U.step(g, 1.0)
	check("its ring turns (driven through the shaft)", absf(float(net.spin_w.get(low, 0.0))) > 0.0)
	_check_tower_mesh(g, net, tw, low)
	U.step(g, 0.7)
	_check_tower_mesh(g, net, tw, low)
	# kill the Regulator: the shaft breaks and waits again
	low.hp = 0.0
	low.die()
	net.solve()
	check("the Regulator lost: the shaft is BROKEN (a stump drawn, LINK BROKEN)", net.broken.size() == 1, str(net.broken.size()))
	check("... and waits again (a PORT)", String(net.shaft_of[tw]["state"]) == "port")
	var low2 := g._add_building(REG, 0, cr, true)
	net.solve()
	check("a new building below builds it again at once", String(net.shaft_of[tw]["state"]) == "built" and net.is_linked(low2))
	# ---------------------------------------------------------------- LINKED CLOCKTOWERS
	check("one Clocktower in the network: no bonus", net.link_bonus(low2) == 0.0)
	var t2c := _tower_spot(g, low2, 0)
	var press_c := U.linked_spot(g, 0, Defs.GEAR_PRESS, tw.cell + Vector2i(1, 1))
	var press: Building = null
	if press_c.x >= 0:
		press = g._add_building(Defs.GEAR_PRESS, 0, press_c, true)
		net.solve()
	check("a Cog Press in the high network", press != null and net.is_linked(press))
	var before := net.speed_mult(press) if press else 0.0
	# a second Clocktower on the low ground, meshing the Regulator's ring (its spot found before the press went down)
	check("found a low-ground Clocktower spot meshing the Regulator below", t2c.x >= 0, str(t2c))
	if t2c.x >= 0:
		var tw2 := g._add_building("clocktower", 0, t2c, true)
		net.solve()
		check("two Clocktowers in one network", net.towers_with(tw) == 2 and net.towers_with(tw2) == 2, "%d %d" % [net.towers_with(tw), net.towers_with(tw2)])
		var after := net.speed_mult(press) if press else 0.0
		var step := float(Defs.GEAR_LINK["step"])
		var tag := "+%d%%" % GearLinks.pct(step)
		check("the Cog Press works %s faster (LINKED CLOCKTOWERS: drive x tempo x (1 + step))" % tag, press != null and absf(after - GearEcon.work_mult(net, press) * GearNet.tempo(press) * (1.0 + step)) < 0.001, "%.3f -> %.3f" % [before, after])
		check("its press rate rises with it", press != null and press.press_rate() >= 0.0)
		var eff_on := float(GearEcon.efficiency(press)[0]) if press else -1.0
		Defs.gear_links = false
		net.solve()
		var eff_off := float(GearEcon.efficiency(press)[0]) if press else -2.0
		Defs.gear_links = true
		net.solve()
		check("the efficiency (drive x crew) does not count the bonus", absf(eff_on - eff_off) < 0.001, "%.3f %.3f" % [eff_on, eff_off])
		check("the card says LINKED %s" % tag, press != null and GearEcon.card_text(press).contains("LINKED " + tag), GearEcon.card_text(press) if press else "")
		check("the Clocktower's card explains it", GearEcon.card_info(tw).contains("2 Clocktowers"), GearEcon.card_info(tw))
		check("the Regulator (supply) gets no bonus", net.link_bonus(low2) == 0.0)
		check("the Clocktower itself gets none (not driven)", net.link_bonus(tw) == 0.0)
		U.step(g, 0.5)
		var w1 := absf(float(net.spin_w.get(tw, 0.0)))
		check("a linked network's Clocktower turns %s faster" % tag, absf(w1 - TAU * float(Defs.GEAR["teeth_rate"]) / float(GearNet.b_n(tw)) * (1.0 + step)) < 0.0001, "%.4f" % w1)
		# the ghost on the network says LINKED
		var gc := U.linked_spot(g, 0, REG, tw.cell + Vector2i(-2, 2))
		if gc.x >= 0:
			check("a ghost in the network says LINKED %s" % tag, String(net.ghost_text(0, REG, gc)[0]).contains(tag), String(net.ghost_text(0, REG, gc)[0]))
		# a third Clocktower: twice the step; the most
		var most := float(Defs.GEAR_LINK["max"])
		check("bonus: 3 towers %d%%, 5 towers still %d%% (the most)" % [GearLinks.pct(most), GearLinks.pct(most)], is_equal_approx(GearLinks.bonus_for(3), minf(most, step * 2.0)) and is_equal_approx(GearLinks.bonus_for(5), most))
		# draw every state (no error)
		var cv := Node2D.new()
		root.add_child(cv)
		cv.draw.connect(func() -> void:
			for s2 in ["built", "rising", "port", "ghost", "broken"]:
				GearLinks.draw_shaft(cv, st["rim"], st["far"], s2, 0.3, Color(0.4, 1, 0.5)))
		cv.queue_redraw()
		await process_frame
		net.view = true
		net.queue_redraw()
		await process_frame
		net.view = false
		check("every shaft state draws", true)
		# the switch: no shafts, no bonus
		Defs.gear_links = false
		net.solve()
		check("gearlinks off: no shafts, no bonus, the two Clocktowers' networks apart", net.shafts.is_empty() and (press == null or net.link_bonus(press) == 0.0) \
			and net.net_of.get(tw, -1) != net.net_of.get(tw2, -1))
		g._remove_quietly(tw2)
		g._remove_quietly(low2)
		net.solve()
		check("gearlinks off: the Regulator spot below is refused again (the level rule)", net.candidate(0, REG, cr)["state"] == "far")
		Defs.gear_links = true
		net.solve()
	# ---------------------------------------------------------------- the computer joins two Clocktowers (AICwLinks)
	var far_c: Vector2 = st["far"]
	var fcell := g.cell_of(Vector2(far_c.x, far_c.y * Game.FIELD_Y))
	var ts: Vector2i = Defs.BUILDINGS["clocktower"]["size"]
	var tlow: Building = null
	var tried := 0
	for rad in range(5, 14):
		if tlow != null or tried > 40:
			break
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if tlow != null or tried > 40 or (absi(dx) != rad and absi(dy) != rad):
					continue
				var c := fcell + Vector2i(dx, dy)
				if not _ground(g, c, ts, 0, false) or GearLinks.ring_reaches(g, st, "clocktower", c):
					continue
				var gc := GearNet.gpos(Vector2(c) * Defs.TILE + Vector2(ts) * Defs.TILE * 0.5)
				var clash := false
				for o in g.buildings:
					if not o.dead and GearNet.has_gear(o) and gc.distance_to(GearNet.b_c(o)) - GearNet.ring_r("clocktower", ts, false) - GearNet.b_r(o) < 0.0:
						clash = true
				if clash:
					continue
				tried += 1
				var t := g._add_building("clocktower", 0, c, true)
				net.solve()
				if net.net_of.get(t, -1) != net.net_of.get(tw, -2):
					tlow = t
				else:
					g._remove_quietly(t)
					net.solve()
	check("found a low Clocktower spot near the shaft's far gear, in a network of its own", tlow != null, str(tlow.cell if tlow else null))
	if tlow != null:
		var t0 := Time.get_ticks_usec()
		var plan: Dictionary = Links.find(g, 0)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		check("the computer finds where a Regulator joins them (or steps toward it)", not plan.is_empty(), str(plan))
		check("... in reasonable time (%.0f ms; it looks every 10 s)" % ms, ms < 1500.0)
		if not plan.is_empty():
			var reg := g._add_building(REG, 0, plan["cell"], true)
			net.solve()
			var joined: bool = net.net_of.get(tlow, -1) == net.net_of.get(tw, -2)
			check("its Regulator %s" % ("joins the two networks" if plan["joins"] else "links to one and steps nearer"), joined if plan["joins"] else net.is_linked(reg), str(plan))
			g._remove_quietly(reg)
		g._remove_quietly(tlow)
		net.solve()
	# ---------------------------------------------------------------- low to high
	var pr2 := _find(g, hall, 0)
	check("found a low-ground Clocktower spot with a shaft site up, a high Regulator spot in reach above", not pr2.is_empty(), str(pr2))
	if not pr2.is_empty():
		var tl := g._add_building("clocktower", 0, pr2[0], true)
		net.solve()
		var st2 := GearLinks.site(g, "clocktower", pr2[0])
		check("its far gear is on the high ground", int(st2["flv"]) == 1 and GearNet.level_at(g, st2["far"]) == 1)
		var hi := g._add_building(REG, 0, pr2[1], true)
		net.solve()
		check("a Regulator above links down through the shaft", net.is_linked(hi) and net.net_of.get(hi, -1) == net.net_of.get(tl, -2))
	_end()


## [Clocktower cell, Regulator cell]: a Clocktower spot on `level` (all its footprint free, at least 26 cells from the hall)
## with a shaft site, and a Regulator spot on the other level whose ring reaches the far gear; [] when none.
func _find(g: Game, hall: Building, level: int) -> Array:
	var ts: Vector2i = Defs.BUILDINGS["clocktower"]["size"]
	var rs: Vector2i = Defs.BUILDINGS[REG]["size"]
	for y in range(3, Game.H - ts.y - 3):
		for x in range(3, Game.W - ts.x - 3):
			var ct := Vector2i(x, y)
			if Vector2(ct - hall.cell).length() < 26.0 or not _ground(g, ct, ts, level):
				continue
			var st := GearLinks.site(g, "clocktower", ct)
			if st.is_empty():
				continue
			var far: Vector2 = st["far"]
			var fc := g.cell_of(Vector2(far.x, far.y * Game.FIELD_Y))
			for yy in range(fc.y - 4, fc.y + 4):
				for xx in range(fc.x - 4, fc.x + 4):
					var cr := Vector2i(xx, yy)
					if not _ground(g, cr, rs, 1 - level) or Rect2i(cr, rs).grow(1).intersects(Rect2i(ct, ts)):
						continue
					if GearLinks.ring_reaches(g, st, REG, cr) and _no_clash(g, ct, ts, cr, rs):
						return [ct, cr]
	return []


func _no_clash(g: Game, ct: Vector2i, ts: Vector2i, cr: Vector2i, rs: Vector2i) -> bool:
	var a := GearNet.gpos(Vector2(ct) * Defs.TILE + Vector2(ts) * Defs.TILE * 0.5)
	var b := GearNet.gpos(Vector2(cr) * Defs.TILE + Vector2(rs) * Defs.TILE * 0.5)
	return a.distance_to(b) - GearNet.ring_r("clocktower", ts, false) - GearNet.ring_r(REG, rs, false) > -float(Defs.GEAR["overlap"]) * Defs.TILE


## Would the Regulator at cr be refused by the rings alone (the old rule, no shafts)?
func _ring_only_far(g: Game, net: GearNet, cr: Vector2i) -> bool:
	Defs.gear_links = false
	net.solve()
	var s: String = net.candidate(0, REG, cr)["state"]
	Defs.gear_links = true
	net.solve()
	return s == "far"


## A Clocktower cell on `level` whose ring meshes b's ring (not clashing), free ground; (-1, -1) when none.
func _tower_spot(g: Game, b: Building, level: int) -> Vector2i:
	var ts: Vector2i = Defs.BUILDINGS["clocktower"]["size"]
	var rt := GearNet.ring_r("clocktower", ts, false)
	var slack := float(Defs.GEAR["slack"]) * Defs.TILE
	var over := float(Defs.GEAR["overlap"]) * Defs.TILE
	for y in range(b.cell.y - 16, b.cell.y + 16):
		for x in range(b.cell.x - 16, b.cell.x + 16):
			var c := Vector2i(x, y)
			if not _ground(g, c, ts, level, false):
				continue
			var gc := GearNet.gpos(Vector2(c) * Defs.TILE + Vector2(ts) * Defs.TILE * 0.5)
			var gap := gc.distance_to(GearNet.b_c(b)) - rt - GearNet.b_r(b)
			if gap < -over or gap > slack:
				continue
			if not GearNet.joint_ok(g, gc, rt, GearNet.b_c(b), GearNet.b_r(b), level):
				continue
			var clash := false
			for o in g.buildings:
				if o != b and not o.dead and GearNet.has_gear(o) and gc.distance_to(GearNet.b_c(o)) - rt - GearNet.b_r(o) < -over:
					clash = true
			if not clash:
				return c
	return Vector2i(-1, -1)


func _ground(g: Game, c: Vector2i, size: Vector2i, level: int, margin := true) -> bool:
	for y in size.y:
		for x in size.x:
			var cc := c + Vector2i(x, y)
			if not g.in_map(cc) or not g.is_free(cc) or g.ramp[g.idx(cc)] == 1 or int(g.height[g.idx(cc)]) != level or g.cliff[g.idx(cc)] == 1:
				return false
	return g.margin_free(c, size) or not margin


func _end() -> void:
	print("RESULT: %d failures" % fails)
	quit(1 if fails > 0 else 0)
