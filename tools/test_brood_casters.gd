extends SceneTree
## THE BROOD'S SPELLCASTERS (brood-casters, docs/brood_casters.md; the owner 2026-12-09):
##  [roar]    the Tyrant Sire's ROAR frightens the enemies on the ground round him: they fall back, cannot attack; a gun shrugs it off
##  [acid]    the Venom Sire's ACID CLOUD (cast on a spot) eats at the enemies inside, workers and light units most
##  [gale]    the Storm Sire's GALE blows the enemy flyers away and staggers them
##  [mend]    the Mother's MEND heals her creatures round her (not herself)
##  [swarm]   stage 2: SWARM CALL hatches 6 Raptors at once, no supply, they wither; locked at stage 1
##  [quake]   stage 3: QUAKE slows the enemies round her
##  [bite]    her bite splashes from stage 2, sweeps a cone from stage 3
##  [cd]      a spell cast is on its cooldown
##  [ai]      the Brood computer casts ROAR, MEND, QUAKE, ACID CLOUD by itself; `broodspells:off` (AI_ON false) stops it
##   godot --headless --fixed-fps 30 --script res://tools/test_brood_casters.gd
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


func spawn(k: String, t: int, p: Vector2) -> Unit:
	var u: Unit = g._add_unit(k, t, p)
	return u


func clear_round(p: Vector2, r: float, keep: Array) -> void:
	for u in g.units.duplicate():
		if not u.dead and u.position.distance_to(p) < r and not keep.has(u):
			g.consume_unit(u)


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
		a.set_physics_process(false)
	await wait(1.0)
	var q: Unit = BroodNew.queen(g, 0)
	# a clear stretch of ground away from both starts: the middle of the map
	var mid := Vector2(Game.W, Game.H) * Game.T * 0.5
	mid = g.cell_center(g.nearest_free(g.cell_of(mid), 20))
	clear_round(mid, 600.0, [])

	# ---- [roar]
	var sire := spawn(BroodNew.FATHER, 0, mid)
	var men: Array = []
	for i in 5:
		men.append(spawn("musketeer", 1, mid + Vector2(70 + i * 14, -30 + i * 14)))
	var gun := spawn("cannon", 1, mid + Vector2(-90, 0))
	await wait(0.3)
	var d0: float = men[0].position.distance_to(sire.position)
	check(BroodSpells.problem(g, sire, "roar") == "", "[roar] the Tyrant Sire can roar")
	BroodSpells.cast(g, sire, "roar")
	check(men.all(func(m: Unit) -> bool: return m.fear_t > 0.0), "[roar] every musketeer round him is frightened")
	check(gun.fear_t <= 0.0, "[roar] the field gun shrugs it off")
	await wait(1.5)
	check(men[0].position.distance_to(sire.position) > d0 + 30.0, "[roar] they fall back (%d -> %d px)" % [int(d0), int(men[0].position.distance_to(sire.position))])
	check(men.all(func(m: Unit) -> bool: return m.target == null), "[roar] no attacking while afraid")
	# ---- [cd]
	check(BroodSpells.problem(g, sire, "roar") != "", "[cd] ROAR is on its cooldown (%s)" % BroodSpells.problem(g, sire, "roar"))
	await wait(2.5)
	check(men.all(func(m: Unit) -> bool: return m.fear_t <= 0.0), "[roar] the fear wears off")
	clear_round(mid, 600.0, [])

	# ---- [acid]
	var dilo := spawn(BroodNew.DILO, 0, mid)
	var spot := mid + Vector2(205, 0)      # (beyond his spit's reach: only the cloud hurts them)
	var lab := spawn("labourer", 1, spot + Vector2(-10, 0))
	var mus := spawn("musketeer", 1, spot + Vector2(10, 0))
	lab.auto_work = false
	lab.hold_fire = true
	mus.hold_fire = true
	var lh := lab.hp
	var mh := mus.hp
	g.cast_order([dilo], "acid", spot)
	await wait(1.0)
	dilo.cmd_hold()        # (he stays put: only the cloud hurts them)
	lh = lab.hp
	mh = mus.hp
	await wait(0.5)
	check(g.zones.any(func(z: Dictionary) -> bool: return z["kind"] == "acid"), "[acid] the cloud lies on the spot")
	await wait(3.0)
	var ld := lh - lab.hp
	var md := mh - mus.hp
	check(md > 5.0, "[acid] the musketeer inside takes damage (%.1f)" % md)
	check(ld > md, "[acid] the worker takes more (%.1f v %.1f)" % [ld, md])
	check(BroodSpells.problem(g, dilo, "acid") != "", "[cd] ACID CLOUD is on its cooldown")
	clear_round(mid, 600.0, [])
	g.zones.clear()

	# ---- [gale]
	var ptero := spawn(BroodNew.PTERO, 0, mid)
	var swift := spawn(Defs.CUCKOO, 1, mid + Vector2(60, -20))
	await wait(0.2)
	var g0 := swift.position.distance_to(ptero.position)
	BroodSpells.cast(g, ptero, "gale")
	check(swift.stun_t > 0.0, "[gale] the enemy flyer is staggered")
	await wait(1.0)
	check(swift.position.distance_to(ptero.position) > g0 + 120.0, "[gale] it is blown away (%d -> %d px)" % [int(g0), int(swift.position.distance_to(ptero.position))])
	clear_round(mid, 900.0, [])

	# ---- [mend]
	var qp := q.position
	clear_round(qp, 260.0, [q])
	var raps: Array = []
	for i in 3:
		var r := spawn("raptor", 0, qp + Vector2(90, -40 + i * 30))
		r.hp = r.max_hp * 0.3
		raps.append(r)
	q.hp = q.max_hp * 0.5
	await wait(0.2)        # (new units join the unit grid on the next tick)
	var qhp := q.hp
	check(BroodSpells.problem(g, q, "mend") == "", "[mend] the Mother can MEND at stage 1")
	BroodSpells.cast(g, q, "mend")
	check(raps.all(func(r: Unit) -> bool: return r.hp >= r.max_hp * 0.54), "[mend] her creatures heal 25%")
	check(absf(q.hp - qhp) < 1.0, "[mend] not herself")
	# ---- [swarm]
	check(BroodSpells.problem(g, q, "swarm") != "", "[swarm] locked at stage 1 (%s)" % BroodSpells.problem(g, q, "swarm"))
	q.nb["stage"] = 1
	BroodNew.apply_stage(q)
	var sup := g.supply_used(0)
	var before := g.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.kind == "raptor" and not u.dead).size()
	BroodSpells.cast(g, q, "swarm")
	var called := g.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.kind == "raptor" and not u.dead and u.nb.has("swl"))
	check(called.size() == 6 and g.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.kind == "raptor" and not u.dead).size() == before + 6, "[swarm] 6 Raptors burst out")
	check(g.supply_used(0) == sup, "[swarm] they take no supply")
	# ---- [bite] (stage 2: a splash)
	var tgt := spawn("musketeer", 1, qp + Vector2(0, 120))
	var nb1 := spawn("musketeer", 1, qp + Vector2(20, 125))
	var far := spawn("musketeer", 1, qp + Vector2(0, 250))
	await wait(0.2)
	var h1 := nb1.hp
	var hf := far.hp
	BroodSpells.mother_bite(q, tgt, 40.0)
	check(nb1.hp < h1 and far.hp == hf, "[bite] stage 2: her bite splashes the man beside the target, not the far one")
	await wait(float(Defs.BROOD_SPELLS["swarm"]["life"]) + 0.5)
	check(called.all(func(u) -> bool: return not is_instance_valid(u) or u.dead), "[swarm] they wither after %d s" % int(Defs.BROOD_SPELLS["swarm"]["life"]))
	# ---- [quake] + the cone (stage 3)
	q.nb["stage"] = 2
	BroodNew.apply_stage(q)
	clear_round(qp, 400.0, [q])
	var foes: Array = []
	for i in 4:
		foes.append(spawn("labourer", 1, qp + Vector2(-60 + i * 40, 110)))
	await wait(0.2)
	BroodSpells.cast(g, q, "quake")
	check(foes.all(func(f: Unit) -> bool: return f.slow_t > 3.0), "[quake] the enemies round her are slowed")
	var hs: Array = foes.map(func(f: Unit) -> float: return f.hp)
	BroodSpells.mother_bite(q, foes[1], 40.0)
	var hit := 0
	for i in foes.size():
		if i != 1 and foes[i].hp < hs[i]:
			hit += 1
	check(hit >= 2, "[bite] stage 3: the cone hits the men beside the target (%d)" % hit)
	clear_round(qp, 400.0, [q])

	# ---- [ai]
	BroodSpells.counts.clear()
	var ai = null
	for a in g.ais:
		if a.team == 0:
			ai = a
	if ai == null:
		# both slots are people here: make a Brood computer for team 0 just to call its spell tick
		ai = load("res://scripts/ai_brood_new.gd").new()
		ai.game = g
		ai.team = 0
		ai.difficulty = 2
	q.nb.erase("sp:mend")
	q.nb.erase("sp:quake")
	for i in 3:
		var r2 := spawn("raptor", 0, qp + Vector2(80, -30 + i * 30))
		r2.hp = r2.max_hp * 0.2
	var big := spawn(BroodNew.FATHER, 0, qp + Vector2(-120, 0))
	big.hp = big.max_hp * 0.5
	for i in 6:
		var m := spawn("musketeer", 1, qp + Vector2(-60 + i * 22, 140))
		m.hold_fire = true
	var vd := spawn(BroodNew.DILO, 0, qp + Vector2(40, 60))
	await wait(1.0)
	BroodSpells.ai_tick(ai, 1.0)
	await wait(2.0)
	var c: Dictionary = BroodSpells.counts.get(0, {})
	check(int(c.get("mend", 0)) >= 1, "[ai] the computer's Mother MENDs her hurt creatures")
	check(int(c.get("quake", 0)) >= 1, "[ai] the computer's Mother QUAKEs the enemies round her")
	check(int(c.get("roar", 0)) >= 1, "[ai] the computer's Tyrant Sire ROARs")
	check(int(c.get("acid", 0)) >= 1 or vd.order == "cast", "[ai] the computer's Venom Sire casts ACID CLOUD")
	BroodSpells.counts.clear()
	BroodSpells.AI_ON = false
	q.nb.erase("sp:mend")
	big.nb.erase("sp:roar")
	ai.set_meta("bsp_t", 0.0)
	BroodSpells.ai_tick(ai, 1.0)
	check(BroodSpells.counts.is_empty(), "[ai] broodspells:off: no casting")
	BroodSpells.AI_ON = true
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
