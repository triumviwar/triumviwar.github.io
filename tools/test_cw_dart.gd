extends SceneTree
## SWIFT DARTS (cw-dart, the owner 2026-12-09; scripts/swift_dart.gd, Defs.DART, docs/cw_dart.md): the research at the
## Clock Aviary (needs a Heavy Works), LOAD DART (a Swift flies to a Spring Ballista and lies in its bow: off the field, in
## supply), THROW DART (the cast: the Swift is spent, the dart flies and bursts: enemies hurt, own units not), AUTO DART
## (a clump round its target), UNLOAD DART and the Ballista's death (the Swift flies out alive), a save keeps the dart,
## the Owl's morph refuses a loaded Swift, the Clockwork computer (research, Swifts for darts, loading; `cwdart:off`).
##   godot --headless --fixed-fps 30 --script res://tools/test_cw_dart.gd
const U := preload("res://tools/gear_test_util.gd")
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-76s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## U.step, plus the darts in flight (their own nodes), with the enemy's muskets held (cooldown kept full: no shots).
func _step(g: Game, secs: float) -> void:
	var n := int(secs * 30.0)
	for i in n:
		for u in g.units:
			if u.team == 1:
				u.cooldown = 99.0
		U.step(g, 1.0 / 30.0 + 0.0001)
		for c in g.get_children():
			if c is SwiftDart and is_instance_valid(c):
				c._physics_process(1.0 / 30.0)


func _open(g: Game, p: Vector2) -> Vector2:
	return g.cell_center(g.nearest_free(g.cell_of(g.on_map(p)), 10))


func _run() -> void:
	var r: Dictionary = Defs.RESEARCH["swift_dart"]
	check("SWIFT DARTS is researched at the Clock Aviary", String(r["at"]) == Defs.CW_AIR)
	check("it needs a Heavy Works standing", String(r.get("needs", "")) == Defs.CW_HEAVY)
	check("it costs cogs and Tension", int(r["cost"]) > 0 and Defs.tension_cost(r) > 0)
	check("its stand-in icons are drawn (CwArt)", CwArt.icon("research_swift_dart") != null and CwArt.icon("ab_throw_dart") != null \
			and CwArt.icon("ab_load_dart") != null and CwArt.icon("ab_unload_dart") != null and CwArt.icon("ab_auto_dart") != null)
	var g := U.make(root)
	await process_frame
	await process_frame
	var hall := U.hall(g, 0)
	g.players[0]["gold"] = 50000
	g.players[0]["tension"] = 5000.0
	g.players[0]["cap"] = 200
	g.explored.fill(1)
	var spot := _open(g, hall.center() + Vector2(0, 320))
	# ---- the research's rule
	var av := g._add_building(Defs.CW_AIR, 0, g.cell_of(hall.center() + Vector2(-260, 0)), true)
	if av != null:
		var w := g.research_problem(av, "swift_dart")
		check("with no Heavy Works the Aviary refuses SWIFT DARTS", w.find("Heavy Works") >= 0, w)
	# ---- loading
	var b: Unit = g._add_unit(Defs.BALLISTA_KIND, 0, spot)
	var s: Unit = g._add_unit(Defs.CUCKOO, 0, _open(g, spot + Vector2(-200, -40)))
	check("before the research LOAD DART is refused", g.dart_load_order([b]) != "")
	g.players[0]["tech"]["swift_dart"] = true
	var sup0 := g.supply_used(0)
	var w2 := g.dart_load_order([b])
	check("LOAD DART calls the nearest free Swift", w2 == "" and s.order == "dart_load" and s.order_target == b, w2)
	_step(g, 6.0)
	check("the Swift reached the Ballista and lies in its bow", SwiftDart.has_dart(b) and s.aboard == b and s.off_field and not s.visible)
	check("a loaded Swift is still counted in supply", g.supply_used(0) == sup0, "%d v %d" % [g.supply_used(0), sup0])
	check("a loaded Swift is not in the army list", not g.army(0).has(s))
	check("a second LOAD DART is refused (one a Ballista)", SwiftDart.load_problem(b) != "")
	check("a loaded Swift can't be morphed into an Owl", CwAir.morph_problem(s).find("dart") >= 0, CwAir.morph_problem(s))
	_step(g, 1.0)
	check("the dart rides with the Ballista", s.position.distance_to(b.position) < 1.0)
	SwiftDart.look(b)
	check("the dart is drawn in its bow", b.has_meta("dart_mark") and (b.get_meta("dart_mark") as Node2D).visible)
	# ---- a save keeps it
	g.demo = false
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.capture(g, {})))
	g.demo = true
	SaveGame.restore(g, d)
	await process_frame
	var bs: Array = g.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.kind == Defs.BALLISTA_KIND)
	check("loaded: the Ballista still holds its dart", bs.size() == 1 and SwiftDart.has_dart(bs[0]))
	b = bs[0]
	g.players[0]["tech"]["swift_dart"] = true
	g.players[0]["gold"] = 50000
	g.explored.fill(1)
	# ---- the throw: a clump of enemies with one of ours in it
	var at := b.position + Vector2(240, 0)
	var foes: Array = []
	for i in 5:
		var m: Unit = g._add_unit("musketeer", 1, at + Vector2((i % 3 - 1) * 16.0, (i / 3) * 18.0 - 9.0))
		m.auto_work = false
		m.hold_fire = true
		m.cmd_hold()
		foes.append(m)
	var mine: Unit = g._add_unit("clock_soldier", 0, at + Vector2(0, 26))
	mine.cmd_hold()
	var far: Unit = g._add_unit("musketeer", 1, at + Vector2(0, 140))
	far.cmd_hold()
	var hp0: Array = foes.map(func(u: Unit) -> float: return u.hp)
	var mine0 := mine.hp
	var far0 := far.hp
	var lost0 := int(g.stats[0]["lost"])
	b.cooldown = 0.0
	b.loaded = true
	var dart_swift := SwiftDart.dart_of(b)
	g.cast_order([b], "dart", at)
	_step(g, 2.5)
	check("THROW DART: the Swift is spent (gone from the game)", not is_instance_valid(dart_swift) or not g.units.has(dart_swift))
	check("THROW DART: the spent Swift is not counted as a loss", int(g.stats[0]["lost"]) == lost0, "%d -> %d" % [lost0, int(g.stats[0]["lost"])])
	check("THROW DART: the dart burst", int(g.get_meta("darts_landed", 0)) >= 1)
	var hurt := 0
	var dmg := 0.0
	for i in foes.size():
		var u: Unit = foes[i]
		var now := u.hp if is_instance_valid(u) and not u.dead else 0.0
		if now < float(hp0[i]) - 1.0:
			hurt += 1
			dmg += float(hp0[i]) - now
	check("THROW DART: every enemy in the clump is hurt", hurt == foes.size(), "%d of %d, %.0f damage in all" % [hurt, foes.size(), dmg])
	check("THROW DART: no friendly fire (our Clock Soldier in the blast unhurt)", is_equal_approx(mine.hp, mine0), "%.1f -> %.1f" % [mine0, mine.hp])
	check("THROW DART: an enemy out of the blast unhurt", is_equal_approx(far.hp, far0))
	check("THROW DART: the spring must be wound again", b.cooldown > 0.0 and not b.loaded)
	check("THROW DART: no dart left in the bow", not SwiftDart.has_dart(b))
	# ---- AUTO DART
	var s2: Unit = g._add_unit(Defs.CUCKOO, 0, _open(g, b.position + Vector2(-60, 0)))
	SwiftDart.dock(b, s2)
	var alive: Array = foes.filter(func(u: Unit) -> bool: return is_instance_valid(u) and not u.dead)
	if alive.size() >= 3:
		check("AUTO DART: a clump round its target: the dart", SwiftDart.auto_spot(b, alive[0]) != Vector2.INF)
	check("AUTO DART: a lone enemy: the bolt", SwiftDart.auto_spot(b, far) == Vector2.INF)
	b.auto_work = false
	if alive.size() >= 3:
		check("AUTO DART off: never by itself", SwiftDart.auto_spot(b, alive[0]) == Vector2.INF)
	b.auto_work = true
	# ---- UNLOAD DART and the Ballista's death
	g.dart_unload_order([b])
	check("UNLOAD DART: the Swift flies out alive", is_instance_valid(s2) and not s2.dead and s2.aboard == null and not s2.off_field and g.units.has(s2))
	SwiftDart.dock(b, s2)
	b.take_damage(99999.0, null)
	_step(g, 0.2)
	check("the Ballista destroyed: its dart flies out alive", is_instance_valid(s2) and not s2.dead and s2.aboard == null and not s2.off_field)
	# ---- the computer
	var b2: Unit = g._add_unit(Defs.BALLISTA_KIND, 0, spot + Vector2(0, 60))
	var s3: Unit = g._add_unit(Defs.CUCKOO, 0, _open(g, spot + Vector2(-120, 60)))
	var ai := AI.new()
	ai.game = g
	ai.team = 0
	ai.difficulty = 2
	ai.process_mode = Node.PROCESS_MODE_DISABLED
	g.add_child(ai)
	check("the computer wants a Swift for its Ballista", SwiftDart.ai_swifts(ai) >= 1, str(SwiftDart.ai_swifts(ai)))
	s2.cmd_stop()
	SwiftDart.ai_tick(ai)
	check("the computer sends a free Swift to its Ballista", SwiftDart.coming(b2) != null, "s2 %s s3 %s" % [s2.order, s3.order])
	check("the computer's Ballistas have AUTO DART on", b2.auto_work)
	_step(g, 6.0)
	check("the computer's Ballista loads it (and, enemies in reach, throws it by itself)", SwiftDart.has_dart(b2) or int(b2.get_meta("darts_thrown", 0)) > 0, "thrown %d" % int(b2.get_meta("darts_thrown", 0)))
	# the research
	g.players[0]["tech"].erase("swift_dart")
	if av != null:
		var hw := U.put(g, 0, Defs.CW_HEAVY, hall.cell)
		if hw != null:
			hw.built = true
		var mp := GearNet.ring_spot(g, 0, "mainspring", av, 0.0)
		if mp.x >= 0:
			g._add_building("mainspring", 0, mp, true)
			g.gear_net.solve()
		var why := g.research_problem(av, "swift_dart")
		var busy := SwiftDart.ai_research(ai, av)
		check("the computer with a Ballista researches SWIFT DARTS at its Aviary", busy and (av.queue.has("@swift_dart") or why != ""), why)
		check("... and holds the Owl's research back meanwhile", not av.queue.has("@owl_morph"))
	_end()


func _end() -> void:
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
