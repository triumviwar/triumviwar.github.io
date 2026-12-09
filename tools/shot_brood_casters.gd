extends SceneTree
## Pictures of the Brood's spells (brood-casters, docs/brood_casters.md): the Mother's card at stage 3 (MEND, SWARM CALL,
## QUAKE), the Tyrant Sire's ROAR among musketeers, the Venom Sire's ACID CLOUD, the Storm Sire's GALE, SWARM CALL, QUAKE.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_brood_casters.gd -- <outdir>
var main: Node
var g: Game
var out := ""
var t := 0.0
var started := false


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "you", "faction": "brood", "colour": 0, "side": 0},
			{"who": "ai", "faction": "crown", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	paused = false
	if g.hud:
		g.hud.countdown = 0.0
	if not started and t > 1.5:
		started = true
		for a in g.ais:
			a.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func _look(p: Vector2) -> void:
	g.camera.position = p
	g.camera.reset_smoothing()
	g.camera.force_update_scroll()


func _snap(name: String, wait := 0.4) -> void:
	await create_timer(wait).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	var q: Unit = BroodNew.queen(g, 0)
	q.nb["stage"] = 2
	BroodNew.apply_stage(q)
	var mid := g.cell_center(g.nearest_free(g.cell_of(q.position + Vector2(1100, 700)), 20))
	# the Mother's card
	_look(q.position)
	g.set_selection([q])
	await _snap("mother_card", 0.8)
	# SWARM CALL
	BroodSpells.cast(g, q, "swarm")
	await _snap("swarm_call", 0.5)
	# QUAKE among labourers
	var labs: Array = []
	for i in 6:
		labs.append(g._add_unit("labourer", 1, q.position + Vector2(-100 + i * 40, 130)))
	await create_timer(0.3).timeout
	BroodSpells.cast(g, q, "quake")
	await _snap("quake", 0.3)
	# ROAR
	var sire: Unit = g._add_unit(BroodNew.FATHER, 0, mid)
	for i in 8:
		var m: Unit = g._add_unit("musketeer", 1, mid + Vector2(80 + (i % 4) * 18, -40 + (i / 4) * 30))
		m.hold_fire = true
	_look(mid)
	g.set_selection([sire])
	await create_timer(0.4).timeout
	await _snap("tyrant_card", 0.1)
	BroodSpells.cast(g, sire, "roar")
	await _snap("roar", 0.3)
	await _snap("roar_after", 1.2)
	# ACID CLOUD
	var p2 := mid + Vector2(0, 260)
	var dilo: Unit = g._add_unit(BroodNew.DILO, 0, p2)
	for i in 6:
		var m2: Unit = g._add_unit("musketeer", 1, p2 + Vector2(190 + (i % 3) * 16, -20 + (i / 3) * 24))
		m2.hold_fire = true
	_look(p2 + Vector2(100, 0))
	await create_timer(0.3).timeout
	g.cast_order([dilo], "acid", p2 + Vector2(205, 0))
	await _snap("acid_cloud", 2.0)
	# GALE
	var p3 := mid + Vector2(0, -260)
	var ptero: Unit = g._add_unit(BroodNew.PTERO, 0, p3)
	for i in 4:
		g._add_unit("balloon", 1, p3 + Vector2(60 + i * 20, -30 + i * 10))
	_look(p3)
	await create_timer(0.3).timeout
	BroodSpells.cast(g, ptero, "gale")
	await _snap("gale", 0.4)
	quit()
