extends SceneTree
## THE RAMP BLOCK in pictures (brood-ramp-block, docs/brood_ramp_block.md):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --script res://tools/shot_brood_ramp_block.gd -- \
##       [mode:staged|ready|game] [map:greenhold] [seed:1208001] [out:res://docs/shots/brood_ramp_block]
## staged (`rampblock:post`): the Brood's Hard computer v a Crown that does nothing; Horsemen put below its ramp: the grub on
##   post (1_post), shut when the riders come (2_shut: the cocoon), the riders kill the 90-hp cocoon and ride up
##   (3_cocoon_killed), another turtle later, opened (4_open), shut again (5_reshut).
## ready: the same with `rampblock:ready` (the turtle grown across the ramp before the riders come): 1_ready, 2_shut
##   (riders at the ramp, 12 s on), 3_open, 4_reshut.
## game: Brood OPTIMAL v Crown OPTIMAL (the Crown's Horseman rush): the ramp at the first shut (+2 s, +8 s) and at 6:00.
const RB := preload("res://scripts/ai_brood_ramp_block.gd")
var main: Node
var g: Game
var mode := "staged"
var map := "greenhold"
var seed_ := 7
var out := "res://docs/shots/brood_ramp_block"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"mode": mode = kv[1]
			"map": map = kv[1]
			"seed": seed_ = int(kv[1])
			"out": out = kv[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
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


func brood_ai():
	for a in g.ais:
		if g.faction_of(a.team) == "brood":
			return a
	return null


func shot(name: String, at: Vector2) -> void:
	if g.hud:
		g.hud.visible = false
	var cam: Camera2D = g.camera
	cam.position = at
	cam.zoom = Vector2(1.6, 1.6)
	cam.reset_smoothing()
	for f in 12:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var p := ProjectSettings.globalize_path(out).path_join("%s_%s_%s.png" % [mode, map, name])
	img.save_png(p)
	print("SHOT ", p)


func _run() -> void:
	await process_frame
	if mode == "game":
		await _game()
	elif mode == "ready":
		await _ready_turtle()
	else:
		await _staged()
	quit(0)


func _staged() -> void:
	main.start({"map": map, "seed": seed_, "slots": [
		{"who": "hard", "faction": "brood", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	if g.spectator:
		g.spectator.process_mode = Node.PROCESS_MODE_DISABLED
	if g.controls:
		g.controls.process_mode = Node.PROCESS_MODE_DISABLED
	g.reveal = true
	var ai = brood_ai()
	RB.on = true
	RB.no_post = false
	RB.grub_at = 0.0
	g.players[0]["gold"] += 600
	await wait(3.0)
	var rb = ai.rbk()
	if rb.spot == Vector2.INF:
		print("no spot")
		return
	var mid: Vector2 = (rb.spot + rb.foot) * 0.5
	await wait_for(func() -> bool: return rb.grub != null and rb.grub.position.distance_to(rb.spot) < 12.0, 40.0)
	await shot("1_post", mid)
	var dir: Vector2 = (rb.foot - rb.top).normalized()
	var rs: Array = []
	for i in 4:
		rs.append(g._add_unit("cuirassier", 1, rb.foot + dir * 24.0 * Defs.TILE + Vector2(i * 22.0, (i % 2) * 22.0)))
	var q := BroodNew.queen(g, 0)
	for r in rs:
		r.cmd_move(q.position)
	var t0 := g.clock
	await wait_for(func() -> bool: return rb.is_shut(), 8.0)
	print("SHUT after %.2f s, gate cell %s inside %s foot %s" % [g.clock - t0, str(rb.cell), str(rb.inside), str(g.cell_of(rb.foot))])
	await wait(6.0)
	await shot("2_shut", mid)
	var lastc := {}
	for k in 50:
		await wait(0.2)
		for r in rs:
			if r.dead:
				continue
			var c := g.cell_of(r.position)
			if lastc.get(r, Vector2i(-9, -9)) != c:
				if OS.get_cmdline_user_args().has("trace"):
					print("TRACE %.1f rider %d cell %s h %d order %s solid %d" % [g.clock, r.get_instance_id() % 1000, str(c), g.height[g.idx(c)], r.order, g.solid[g.idx(c)]])
				lastc[r] = c
		if OS.get_cmdline_user_args().has("trace") and k % 5 == 0:
			print("GATE %.1f shut %s turtle %s mode %s coc %s solid(15,22) %d said %s" % [g.clock, str(rb.is_shut()), str(rb.turtle != null), rb.turtle.tesla_mode if rb.turtle else "-", str(rb.turtle.nb.has("coc")) if rb.turtle else "-", g.solid[g.idx(rb.cell + Vector2i(1, 1))], str(rb.said.slice(-2))])
	await shot("3_cocoon_killed", mid)
	for r in rs:
		if not r.dead:
			var c := g.cell_of(r.position)
			print("RIDER cell %s h %d ramp %d region %d inside-region %d foot-region %d shut %s" % [str(c), g.height[g.idx(c)], g.ramp[g.idx(c)], g.region_of(c), g.region_of(rb.inside), g.region_of(g.cell_of(rb.foot)), str(rb.is_shut())])
	for r in rs:
		if not r.dead:
			r.die()
	var rap: Unit = g._add_unit("raptor", 0, g.cell_center(rb.inside) + (rb.top - rb.foot).normalized() * 3.0 * Defs.TILE)
	ai.held.append(rap)
	rap.cmd_move(rb.foot + dir * 4.0 * Defs.TILE)
	await wait_for(func() -> bool: return not rb.is_shut(), RB.CALM + 40.0)
	await wait(4.0)
	await shot("4_open", mid)
	var rs2: Array = []
	for i in 3:
		rs2.append(g._add_unit("cuirassier", 1, rb.foot + dir * 5.0 * Defs.TILE + Vector2(i * 22.0, 0)))
	await wait_for(func() -> bool: return rb.is_shut(), 6.0)
	await wait(1.0)
	await shot("5_reshut", mid)


func _game() -> void:
	main.start({"map": map, "seed": seed_, "slots": [
		{"who": "hard", "faction": "brood", "colour": 0, "side": 0, "strategy": "optimal"},
		{"who": "hard", "faction": "crown", "colour": 1, "side": 1, "strategy": "optimal"}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	if g.spectator:
		g.spectator.process_mode = Node.PROCESS_MODE_DISABLED
	if g.controls:
		g.controls.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 4.0
	RB.on = true
	var ai = brood_ai()
	await wait(5.0)
	var rb = ai.rbk()
	if rb.spot == Vector2.INF:
		print("no spot")
		return
	var mid: Vector2 = (rb.spot + rb.foot) * 0.5
	var shut := await wait_for(func() -> bool: return rb.is_shut(), 420.0)
	Engine.time_scale = 1.0
	if shut:
		await wait(2.0)
		await shot("shut_%d" % int(g.clock), mid)
		await wait(6.0)
		await shot("shut_%d" % int(g.clock), mid)
	Engine.time_scale = 4.0
	await wait(maxf(1.0, 360.0 - g.clock))
	Engine.time_scale = 1.0
	await shot("at_%d" % int(g.clock), mid)


func _ready_turtle() -> void:
	main.start({"map": map, "seed": seed_, "slots": [
		{"who": "hard", "faction": "brood", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	if g.spectator:
		g.spectator.process_mode = Node.PROCESS_MODE_DISABLED
	if g.controls:
		g.controls.process_mode = Node.PROCESS_MODE_DISABLED
	g.reveal = true
	var ai = brood_ai()
	RB.on = true
	RB.no_post = true
	RB.ready = true
	RB.grub_at = 0.0
	g.players[0]["gold"] += 600
	await wait(3.0)
	var rb = ai.rbk()
	if rb.spot == Vector2.INF:
		print("no spot")
		return
	var mid: Vector2 = (rb.spot + rb.foot) * 0.5
	var ok := await wait_for(func() -> bool: return rb.turtle != null and BroodNew.rooted(rb.turtle), 60.0)
	print("READY ", ok, " at %.1f" % g.clock)
	await shot("1_ready", mid)
	var dir: Vector2 = (rb.foot - rb.top).normalized()
	var rs: Array = []
	for i in 4:
		rs.append(g._add_unit("cuirassier", 1, rb.foot + dir * 12.0 * Defs.TILE + Vector2(i * 22.0, (i % 2) * 22.0)))
	var q := BroodNew.queen(g, 0)
	for r in rs:
		r.cmd_move(q.position)
	await wait(12.0)
	await shot("2_shut", mid)
	var rin: int = g.region_of(rb.inside)
	var inn := 0
	for r in rs:
		if not r.dead and g.region_of(g.cell_of(r.position)) == rin:
			inn += 1
	print("RIDERS IN %d of %d, shut %s, turtle hp %d" % [inn, rs.size(), str(rb.is_shut()), int(rb.turtle.hp) if rb.turtle else -1])
	for r in rs:
		if not r.dead:
			r.die()
	var rap: Unit = g._add_unit("raptor", 0, g.cell_center(rb.inside) + (rb.top - rb.foot).normalized() * 3.0 * Defs.TILE)
	ai.held.append(rap)
	rap.cmd_move(rb.foot + dir * 4.0 * Defs.TILE)
	await wait_for(func() -> bool: return not rb.is_shut(), RB.CALM + 40.0)
	await wait(4.0)
	if not rap.dead:
		rap.cmd_move(rb.foot + dir * 4.0 * Defs.TILE)
	await wait(3.0)
	await shot("3_open", mid)
	for i in 3:
		g._add_unit("cuirassier", 1, rb.foot + dir * 6.0 * Defs.TILE + Vector2(i * 22.0, 0))
	await wait_for(func() -> bool: return rb.is_shut(), 8.0)
	await wait(1.0)
	await shot("4_reshut", mid)
