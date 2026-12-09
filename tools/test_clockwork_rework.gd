extends SceneTree
## THE CLOCKWORK REWORK (job clockwork-rework, docs/clockwork_rework.md; scripts/cw_rework.gd): the five new researches,
## the weak units' jobs (the Springer's SPRING SHOCK, the Netter's hold on fast units and its spreading net, the Brass
## Serpent's SOAK), the Ticking Owl as a slow bomber, the computer's research and the switches.
##   godot --headless --fixed-fps 30 --path . --script res://tools/test_clockwork_rework.gd
const U := preload("res://tools/gear_test_util.gd")
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-78s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _open(g: Game, p: Vector2) -> Vector2:
	return g.cell_center(g.nearest_free(g.cell_of(g.on_map(p)), 10))


func _clear(g: Game) -> void:
	for u in g.units.duplicate():
		if is_instance_valid(u) and not u.is_worker():
			g.units.erase(u)
			u.queue_free()


func _run() -> void:
	# ---- the numbers
	var cw: Array = []
	for k in Defs.RESEARCH:
		if String(Defs.RESEARCH[k]["faction"]) == "clockwork":
			cw.append(k)
	check("the Clockwork has 10 researches now (was 5)", cw.size() == 10, str(cw))
	var where := {}
	for k in CwRework.NEW_RESEARCH:
		var info: Dictionary = Defs.RESEARCH.get(k, {})
		check("%s: costs cogs and Tension, takes 40-50 s" % k, int(info.get("cost", 0)) >= 100 and Defs.tension_cost(info) >= 25 \
				and float(info.get("time", 0)) >= 40.0 and float(info.get("time", 0)) <= 50.0)
		where[String(info.get("at", ""))] = true
		check("%s: its stand-in icon is drawn" % k, CwArt.icon(String(info.get("icon", ""))) != null)
	check("spread over 4 buildings (Light Works, Clocktower, Heavy Works, Aviary)", where.size() == 4, str(where.keys()))
	var g := U.make(root)
	await process_frame
	await process_frame
	var hall := U.hall(g, 0)
	g.players[0]["gold"] = 50000
	g.players[0]["tension"] = 5000.0
	g.explored.fill(1)
	var spot := hall.center() + Vector2(0, 320)
	# ---- 1. the researches on units
	var cs: Unit = g._add_unit("clock_soldier", 0, _open(g, spot))
	var bal: Unit = g._add_unit("ballista", 0, _open(g, spot + Vector2(60, 0)))
	var pen: Unit = g._add_unit("pendulum", 0, _open(g, spot + Vector2(120, 0)))
	var win: Unit = g._add_unit("winder", 0, _open(g, spot + Vector2(-60, 0)))
	check("before: Clock Soldier swings every 1.2 s, Ballista 7 s, Pendulum reach 62", is_equal_approx(cs._cooldown(), 1.2) \
			and is_equal_approx(float(bal.d["cooldown"]), 7.0) and is_equal_approx(CwRework.pendulum_reach(pen), 62.0))
	check("before: a Winder winds at x1", is_equal_approx(CwRework.wind_k(win), 1.0))
	for k in ["tempered_springs", "tight_winding", "long_arms", "master_keys", "heavy_weights"]:
		g.players[0]["tech"][k] = true
	for u in [cs, bal, pen, win]:
		g.apply_drills(u)
	check("TEMPERED SPRINGS: the Clock Soldier swings every 0.96 s", is_equal_approx(cs._cooldown(), 0.96), "%.2f" % cs._cooldown())
	check("TIGHT WINDING: the Ballista reloads in 5 s", is_equal_approx(float(bal.d["cooldown"]), 5.0))
	check("LONG ARMS: the Pendulum reaches 80 and starts from 46", is_equal_approx(CwRework.pendulum_reach(pen), 80.0) and is_equal_approx(pen._range(), 46.0))
	check("MASTER KEYS: a Winder winds and mends x1.5", is_equal_approx(CwRework.wind_k(win), 1.5))
	var bn: Array = CwRework.bomb_numbers(g, 0)
	check("HEAVY WEIGHTS: the bomb 60 x1.35 on buildings, burst 40 x1.25", is_equal_approx(float(bn[0]), 81.0) and is_equal_approx(float(bn[1]), 50.0), str(bn))
	check("Defs untouched (the drills are on the units' own copies)", is_equal_approx(float(Defs.UNITS["clock_soldier"]["cooldown"]), 1.2) \
			and is_equal_approx(float(Defs.UNITS["ballista"]["cooldown"]), 7.0))
	# winding: a run-down Clock Soldier next to the Winder
	cs.wind = 0.2
	var w0 := cs.wind
	for i in 30:
		win._repair_step(cs, 1.0 / 30.0)
	check("MASTER KEYS: one second's winding gives 0.225 (was 0.15)", is_equal_approx(cs.wind - w0, 0.225), "%.3f" % (cs.wind - w0))
	# ---- the switch
	var esc := U.put(g, 0, Defs.CW_TECH, hall.cell)
	var works := U.put(g, 0, Defs.CW_WORKS, hall.cell)
	g.players[0]["tech"].erase("tempered_springs")
	CwRework.force("up", false)
	if works != null:
		check("cwrwup:off: the Light Works refuses TEMPERED SPRINGS", g.research_problem(works, "tempered_springs") == "Not in this match.", g.research_problem(works, "tempered_springs"))
	g.apply_drills(cs)
	check("cwrwup:off: researched or not, the Clock Soldier swings as before", is_equal_approx(cs._cooldown(), 1.2))
	CwRework.force("up", true)
	g.apply_drills(cs)
	# ---- 2a. the Springer's landing
	_clear(g)
	var land := spot + Vector2(0, 40)
	var foes: Array = []
	for i in 4:
		var m: Unit = g._add_unit("musketeer", 1, _open(g, land + Vector2((i - 1.5) * 22.0, 0)))
		m.auto_work = false
		m.cmd_hold()
		foes.append(m)
	var sp: Unit = g._add_unit(Defs.SPRINGER, 0, _open(g, land + Vector2(0, -140)))
	var l := Springer.landing(sp, land)
	check("(the Springer has a landing among them)", l.has("at"), str(l))
	var hp0: Array = foes.map(func(m: Unit) -> float: return m.hp)
	if l.has("at"):
		Springer.start(sp, l["at"])
		var stunned := 0
		for i in 45:
			U.step(g, 1.0 / 30.0)
			for m in foes:
				if is_instance_valid(m) and m.stun_t > 0.3:
					stunned = maxi(stunned, foes.filter(func(x: Unit) -> bool: return is_instance_valid(x) and x.stun_t > 0.3).size())
		var hurt := 0
		for i in foes.size():
			if not is_instance_valid(foes[i]) or foes[i].dead or foes[i].hp < float(hp0[i]) - 10.0:
				hurt += 1
		check("SPRING SHOCK: the men round its landing are hurt", hurt >= 3, "%d of 4" % hurt)
		check("SPRING SHOCK: and stunned a moment", stunned >= 3, "%d" % stunned)
		check("TOP OF THE SPRING: its screws hit x1.5 just after", is_equal_approx(CwRework.springer_shot_k(sp), 1.5))
		U.step(g, 5.0)
		check("... for 4 s only", is_equal_approx(CwRework.springer_shot_k(sp), 1.0))
	# the computer jumps IN at a group behind a wall
	_clear(g)
	var sp2: Unit = g._add_unit(Defs.SPRINGER, 0, _open(g, spot))
	var grp: Array = []
	for i in 4:
		var m2: Unit = g._add_unit("musketeer", 1, _open(g, spot + Vector2((i - 1.5) * 20.0, 130)))
		m2.auto_work = false
		m2.cmd_hold()
		grp.append(m2)
	U.step(g, 0.3)
	sp2.jump_cd = 0.0
	sp2.cmd_stop()
	var jumped := CwRework.ai_jump(sp2)
	check("the computer's Springer jumps in at a group of 4 within its reach", jumped and not sp2.jump.is_empty())
	# ---- 2b. the Netter
	_clear(g)
	var rider: Unit = g._add_unit("cuirassier", 1, _open(g, spot))
	var musk: Unit = g._add_unit("musketeer", 1, _open(g, spot + Vector2(24, 0)))
	for x in [rider, musk]:
		x.auto_work = false
		x.cmd_hold()
	var net: Unit = g._add_unit(Defs.NETTER, 0, _open(g, spot + Vector2(0, -120)))
	U.step(g, 0.1)
	check("the Netter picks the fast rider first", Netter.danger(rider) > Netter.danger(musk) * 1.4, "%.0f v %.0f" % [Netter.danger(rider), Netter.danger(musk)])
	Netter.catch(rider, net, 4.0)
	check("a rider is held 7 s (fast unit)", is_equal_approx(rider.net_t, 7.0), "%.1f" % rider.net_t)
	check("the net spreads onto the Musketeer beside him (held 4 s)", is_equal_approx(musk.net_t, 4.0), "%.1f" % musk.net_t)
	check("the Netter winds again sooner after a fast catch (7 s at most)", net.cooldown <= 7.0, "%.1f" % net.cooldown)
	var r0 := rider.hp
	rider.take_damage(20.0, net, Entity.BLOW_MELEE)
	check("TANGLED: the netted rider takes 1.5x (20 -> 30, less armour)", is_equal_approx(r0 - rider.hp, 30.0 - rider.armor), "%.1f" % (r0 - rider.hp))
	CwRework.force("jobs", false)
	rider.net_t = 0.0
	musk.net_t = 0.0
	Netter.catch(rider, net, 4.0)
	check("cwrwjobs:off: 4 s and no spread", is_equal_approx(rider.net_t, 4.0) and musk.net_t == 0.0)
	CwRework.force("jobs", true)
	# ---- 2c. the Serpent's soak
	_clear(g)
	var serp: Unit = g._add_unit(Defs.SERPENT_KIND, 0, _open(g, spot))
	BrassSerpent.reset_trail(serp)
	var pen2: Unit = g._add_unit("pendulum", 0, _open(g, spot + Vector2(0, 34)))
	var far: Unit = g._add_unit("pendulum", 0, _open(g, spot + Vector2(400, 0)))
	var shooter: Unit = g._add_unit("musketeer", 1, _open(g, spot + Vector2(0, 200)))
	var s0 := serp.hp
	var p0 := pen2.hp
	pen2.take_damage(100.0, shooter, Entity.BLOW_RANGED)
	var took := p0 - pen2.hp
	var soaked := s0 - serp.hp
	check("SOAK: a Pendulum beside the Serpent takes less of a 100 hit", took < 90.0, "%.1f" % took)
	check("SOAK: the Serpent takes its share (at 3/4, then its coil armour)", soaked > 10.0, "%.1f" % soaked)
	var sv := serp.hp
	serp.take_damage(100.0, shooter, Entity.BLOW_RANGED)
	check("COIL ARMOUR: a shot of 100 does 70 to the Serpent (less armour)", is_equal_approx(sv - serp.hp, 70.0 - serp.armor), "%.1f" % (sv - serp.hp))
	var f0 := far.hp
	far.take_damage(100.0, shooter, Entity.BLOW_RANGED)
	check("SOAK: a Pendulum far from it takes the whole hit (less armour)", is_equal_approx(f0 - far.hp, 98.0), "%.1f" % (f0 - far.hp))
	# ---- 3. the Owl as a bomber
	_clear(g)
	var owl: Unit = g._add_unit(Defs.OWL, 0, _open(g, spot))
	check("the bomber: slower (44) and 240 health", is_equal_approx(owl.speed, 44.0) and is_equal_approx(owl.max_hp, 240.0), "%.0f %.0f" % [owl.speed, owl.max_hp])
	check("the bomber never hits flyers", not owl.can_hit(g._add_unit("cuckoo", 1, _open(g, spot + Vector2(40, 40)))))
	var lone: Unit = g._add_unit("musketeer", 1, _open(g, spot + Vector2(0, 90)))
	lone.auto_work = false
	lone.cmd_hold()
	var pick := CwRework.owl_pick(owl, 300.0)
	check("a lone Musketeer is not worth a bomb", pick != lone and not CwRework.owl_worth(owl, lone))
	var tight: Array = []
	for i in 4:
		var m3: Unit = g._add_unit("musketeer", 1, _open(g, spot + Vector2(-150 + (i % 2) * 22.0, 60 + (i / 2) * 22.0)))
		m3.auto_work = false
		m3.cmd_hold()
		tight.append(m3)
	U.step(g, 0.1)
	pick = CwRework.owl_pick(owl, 400.0)
	check("a tight group of 4 is", pick != null and tight.has(pick), str(pick.kind if pick else "none"))
	var hp1: Array = tight.map(func(m: Unit) -> float: return m.hp)
	owl.cmd_attack(tight[0])
	for i in 300:
		U.step(g, 1.0 / 30.0)
		for c in g.get_children():
			if c is OwlBomb:
				c._physics_process(1.0 / 30.0)      # (U.step does not step the falling weights)
		if g.bombs_landed > 0:
			break
	var bombed := 0
	for i in tight.size():
		if not is_instance_valid(tight[i]) or tight[i].dead or tight[i].hp < float(hp1[i]) - 15.0:
			bombed += 1
	check("its bomb lands on the group and hurts most of them", g.bombs_landed > 0 and bombed >= 3, "bombs %d, hurt %d" % [g.bombs_landed, bombed])
	CwRework.force("owl", false)
	var owl2: Unit = g._add_unit(Defs.OWL, 0, _open(g, spot + Vector2(200, 0)))
	check("owlbomber:off: the old Owl (56, 220 health, talons)", is_equal_approx(owl2.speed, 56.0) and is_equal_approx(owl2.max_hp, 220.0))
	CwRework.force("owl", true)
	# ---- the computer researches
	_clear(g)
	for k in CwRework.NEW_RESEARCH:
		g.players[0]["tech"].erase(k)
	var hw := U.put(g, 0, Defs.CW_HEAVY, hall.cell, true)
	check("(a Heavy Works stands)", hw != null)
	if hw != null and g.gear_net.spring_for(hw) == null and esc != null:
		pass
	var ai := AI.new()
	ai.game = g
	ai.team = 0
	ai.difficulty = 2
	ai.process_mode = Node.PROCESS_MODE_DISABLED
	g.add_child(ai)
	g._add_unit("pendulum", 0, _open(g, spot))
	CwRework.ai_research(ai)
	check("one Pendulum: no LONG ARMS yet", not g.researching(0, "long_arms"))
	g._add_unit("pendulum", 0, _open(g, spot + Vector2(60, 0)))
	CwRework.ai_research(ai)
	var why := g.research_problem(hw, "long_arms") if hw != null else "no works"
	check("two Pendulums: the computer researches LONG ARMS (or waits on the Tension rule)", g.researching(0, "long_arms") or why.find("Mainspring") >= 0, why)
	# ---- the army first while behind (cwrwarmy)
	g.clock = 500.0
	ai.set_meta("cwrw_seen", 5000.0)
	ai.set_meta("cwrw_seen_t", g.clock)
	check("behind: an army of %d against 5,000 seen" % g.army_value(0), CwRework.army_behind(ai))
	g.players[0]["cap"] = g.supply_used(0) + 40
	check("behind with 40 supply room: no Regulator", CwRework.army_first_refuses(ai, Defs.CW_SUPPLY))
	check("behind: no Ratchet Turret", CwRework.army_first_refuses(ai, Defs.CW_TURRET))
	check("behind: a Cog Press and a Clocktower still go up", not CwRework.army_first_refuses(ai, Defs.GEAR_PRESS) and not CwRework.army_first_refuses(ai, "clocktower"))
	g.players[0]["cap"] = g.supply_used(0) + 4
	check("behind with 4 supply room: a Regulator goes up", not CwRework.army_first_refuses(ai, Defs.CW_SUPPLY))
	g.players[0]["tension"] = 400.0
	check("behind with Tension banked: one Pendulum more", CwRework.army_pendulum(ai, 2, 2) == 3)
	ai.set_meta("cwrw_seen", 100.0)
	ai.set_meta("cwrw_seen_t", g.clock)
	check("not behind: nothing held", not CwRework.army_behind(ai) and not CwRework.army_first_refuses(ai, Defs.CW_TURRET))
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
