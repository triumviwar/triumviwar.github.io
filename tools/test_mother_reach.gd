extends SceneTree
## THE MOTHER'S REACH (docs/brood_mother_reach.md; the owner 2026-12-12 "1+2"): her picture is ~300 px across, the body
## she walks with only radius 40. Her HIT BODY (Defs "hit_body", Unit.has_hit_body / edge_distance / hit_reach / _range):
##  [axes]    her hit body's half-axes follow her stage (x1 / x1.15 / x1.3), her walking radius stays 40 (BroodNew.BODY_R)
##            and her ground body (ground_r) is unchanged;
##  [bite]    a Pikeman standing at the edge of her picture (beyond her old reach from the radius-40 body): she bites it
##            without taking a step;
##  [hit]     a Pikeman on HOLD at the edge of her picture (his feet ~200 px from hers) finds her and hits her;
##  [musket]  a Musketeer on HOLD in musket range of her picture's edge (beyond musket range of her feet) fires on her;
##  [rooted]  rooted, her footprint is her body again (has_hit_body false);
##  [walk]    a Pikeman sent to ATTACK her stops at her picture's edge and strikes from there.
##   godot --headless --fixed-fps 30 --script res://tools/test_mother_reach.gd
var main: Node
var g: Game
var fails := 0


func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	var n := 0
	while g.clock < end and n < int(sec * 60) + 300:
		await physics_frame
		n += 1


func _clear_round(q: Unit, r: float) -> void:
	for u in g.units.duplicate():
		if u != q and not u.dead and u.position.distance_to(q.position) < r:
			u.dead = true
			u.queue_free()
			g.units.erase(u)


func _foe(k: String, at: Vector2) -> Unit:
	var u: Unit = g._add_unit(k, 1, at)
	u.hp = 5000.0
	u.cmd_hold()
	return u


func _run() -> void:
	await process_frame
	main.start({"map": "hollowfen", "seed": 4242, "slots": [
		{"who": "you", "faction": "brood", "colour": 0, "side": 0},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	for a in g.ais:
		a.set_process(false)
	var q: Unit = BroodNew.queen(g, 0)
	await wait(5.0)
	# ---- [rooted]
	check(BroodNew.rooted(q) and not q.has_hit_body(), "[rooted] rooted, her footprint is her body (has_hit_body false)")
	q.cmd_uproot(false)
	await wait(q.switch_time() + 1.5)
	check(q.tesla_mode == "packed" and q.has_hit_body(), "she is up: her hit body is on")
	# ---- [axes]
	var base := Vector2(Defs.UNITS[BroodNew.QUEEN]["hit_body"][0], Defs.UNITS[BroodNew.QUEEN]["hit_body"][1])
	check(q.hit_axes().is_equal_approx(base), "[axes] stage 1: half-axes %s" % str(q.hit_axes()))
	check(is_equal_approx(q.radius, 40.0) and is_equal_approx(float(Defs.UNITS[BroodNew.QUEEN]["radius"]), 40.0),
			"[axes] her walking radius stays 40 (%.0f)" % q.radius)
	var gr: float = q.ground_r()
	check(gr <= BroodNew.GROUND_R + 0.01, "[axes] her ground body unchanged (%.0f)" % gr)
	var st0 := int(q.nb.get("stage", 0))
	for s in [1, 2]:
		q.nb["stage"] = s
		var k := float(BroodNew.stage_def(q)["scale"])
		check(q.hit_axes().is_equal_approx(base * k), "[axes] stage %d: half-axes %s (x%.2f)" % [s + 1, str(q.hit_axes()), k])
	q.nb["stage"] = st0
	# ---- [bite]
	_clear_round(q, 600.0)
	q.cmd_stop()
	q.facing = Vector2.RIGHT
	var A: float = q.hit_axes().x
	var pk: Unit = _foe("pikeman", q.position + Vector2(A + 20.0, 0))
	check(q.edge_distance(pk.position) > 0.0 and pk.position.distance_to(q.position) - q.radius - pk.radius > float(q.d["range"]),
			"[bite] the Pikeman is outside her old reach (%.0f px from her feet)" % pk.position.distance_to(q.position))
	var qp: Vector2 = q.position
	var hp0: float = pk.hp
	await wait(5.0)
	check(pk.hp < hp0, "[bite] she bites him from her picture's edge (%.0f -> %.0f)" % [hp0, pk.hp])
	check(q.position.distance_to(qp) < 8.0, "[bite] without walking (moved %.1f px)" % q.position.distance_to(qp))
	# ---- [hit]
	_clear_round(q, 600.0)
	q.cmd_stop()
	q.facing = Vector2.RIGHT
	pk = _foe("pikeman", q.position + Vector2(A + pk.radius + 30.0, 0))     # (within his reach of 46 of her edge)
	var qhp: float = q.hp
	await wait(5.0)
	check(q.hp < qhp, "[hit] a Pikeman on HOLD at her picture's edge (feet %.0f px apart) hits her (%.0f -> %.0f)"
			% [pk.position.distance_to(q.position), qhp, q.hp])
	# ---- [musket]
	_clear_round(q, 700.0)
	q.cmd_stop()
	q.facing = Vector2.RIGHT
	var mk_rng := float(Defs.UNITS["musketeer"]["range"])
	var mk: Unit = _foe("musketeer", q.position + Vector2(A + 100.0, 0))     # (his feet in sight of hers: 8 tiles)
	check(mk.position.distance_to(q.position) - q.radius - mk.radius > mk_rng, "[musket] beyond musket range of her walking body")
	qhp = q.hp
	await wait(8.0)
	check(q.hp < qhp, "[musket] a Musketeer on HOLD fires on her picture's edge (%.0f -> %.0f)" % [qhp, q.hp])
	# ---- [walk]  a Pikeman sent to ATTACK her stops at her picture's edge, not inside it
	_clear_round(q, 700.0)
	q.cmd_stop()
	q.facing = Vector2.RIGHT
	var w: Unit = g._add_unit("pikeman", 1, q.position + Vector2(420.0, 0))
	w.hp = 5000.0
	w.cmd_attack(q)
	qhp = q.hp
	await wait(10.0)
	var fd: float = w.position.distance_to(q.position)
	check(q.hp < qhp and fd > q.hit_axes().x * 0.85, "[walk] an attacking Pikeman strikes from her edge (feet %.0f px apart, half-length %.0f)" % [fd, q.hit_axes().x])
	# ---- [sires]  the Tyrant Sire bites from his hit body; the Venom Sire (a shooter) keeps his range
	var ts: Unit = g._add_unit("tyrannosaur", 0, q.position + Vector2(0, 300.0))
	var vs: Unit = g._add_unit("dilophosaurus", 0, q.position + Vector2(0, -300.0))
	await wait(0.2)
	check(ts.has_hit_body() and vs.has_hit_body(), "[sires] both walking Sires have a hit body")
	ts.facing = Vector2.RIGHT
	ts.target = null
	check(ts.hit_reach(Vector2.RIGHT) > ts.radius + 40.0, "[sires] the Tyrant Sire's body reaches %.0f ahead (radius %.0f)" % [ts.hit_reach(Vector2.RIGHT), ts.radius])
	vs.target = null
	check(is_equal_approx(vs._range(), float(Defs.UNITS["dilophosaurus"]["range"])), "[sires] the Venom Sire's range unchanged (%.0f)" % vs._range())
	print("DONE: %d failed" % fails)
	quit(1 if fails > 0 else 0)
