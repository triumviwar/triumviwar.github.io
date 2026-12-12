extends SceneTree
## Pictures of the FRENZY (scripts/frenzy_look.gd, docs/frenzy_look.md): a Tyrant Challenger before, mid-bite on a Raptor,
## frenzied with its red eye wide open, the eye half shut near the end, shut at the end, then gone; and the eye alone, big.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 --script res://tools/shot_frenzy_look.gd -- <outdir>
var g: Game
var out := ""


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


## The picture: w x h around `at` (a world point; the middle of the screen if none).
func _snap(name: String, w := 640, h := 400, at := Vector2.INF) -> void:
	await process_frame
	await process_frame
	var full: Image = root.get_viewport().get_texture().get_image()
	var vs := Vector2i(full.get_width(), full.get_height())
	var c := Vector2(vs) * 0.5
	if at != Vector2.INF:
		# (the canvas is in the project's base size, the picture in the window's: scale between them)
		c = g.get_viewport().get_canvas_transform() * at * (Vector2(vs) / root.get_viewport().get_visible_rect().size)
	var x := clampi(int(c.x) - w / 2, 0, vs.x - w)
	var y := clampi(int(c.y) - h / 2, 0, vs.y - h)
	var img: Image = full.get_region(Rect2i(x, y, w, h))
	img.save_png("%s/%s.png" % [out, name])
	print("saved ", name)


## The game stopped where it is (the marks too) for a picture, around `focus` (a little over its feet).
func _frozen(name: String, focus: Unit = null, w := 640, h := 400) -> void:
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var up: float = focus.bar_top() if focus else 0.0
	await _snap(name, w, h, focus.position + Vector2(0, up * 0.55) if focus else Vector2.INF)
	g.process_mode = Node.PROCESS_MODE_INHERIT


func _wait(cond: Callable, limit: float) -> void:
	var w := 0.0
	while not cond.call() and w < limit:
		await process_frame
		w += 1.0 / 30.0


func _dummy(kind: String, t: int, p: Vector2) -> Unit:
	var u: Unit = g._add_unit(kind, t, p)
	u.max_hp = 99999.0
	u.hp = 99999.0
	u.auto_work = false
	u.hold_fire = true
	u.cmd_hold()
	return u


func _away(us: Array) -> void:
	for u in us:
		if is_instance_valid(u):
			u.cmd_stop()
			u.position = Vector2(-3000, -3000)
			u.visible = false


## A sandbox game (no fog, no HUD, the starting workers out of the way); returns open ground by side 0's hall.
func _game(facs: Array) -> Vector2:
	if g != null:
		g.queue_free()
		await process_frame
	g = Game.new()
	g.map_id = "ashford_crossing"
	g.demo = true
	g.factions = facs
	g.sides = [0, 1]
	root.add_child(g)
	for i in 10:
		await process_frame
	g.reveal = true
	for c in root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var h: Building = null
	for b in g.buildings:
		if b.team == 0 and b.kind == g.faction_hall(0):
			h = b
	var at := h.center() + Vector2(0, h.rect().size.y * 0.5 + 110.0)
	for u in g.units.duplicate():
		u.auto_work = false
		u.cmd_stop()
		u.position = at + Vector2(900, 900)
	g.camera.zoom = Vector2(2.4, 2.4)
	return at



## The eye alone, big: open, half shut, nearly shut (a sheet).
class EyeSheet:
	extends Node2D
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 480, 120), Color(0.32, 0.36, 0.22))
		var ks := [1.0, 0.75, 0.5, 0.25, 0.08]
		for i in ks.size():
			draw_set_transform(Vector2(48 + i * 96, 60), 0.0, Vector2(4, 4))
			FrenzyLook.draw_eye(self, Vector2.ZERO, ks[i], 1.0, 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _run() -> void:
	var at: Vector2 = await _game(["crown", "brood"])
	at += Vector2(0, 120)
	var tc := _dummy("tyrant_challenger", 1, at)
	var rap := _dummy("raptor", 1, at + Vector2(30, 6))
	rap.max_hp = 38.0
	rap.hp = 38.0
	g.camera.position = at + Vector2(10, -20)
	await create_timer(0.4).timeout
	await _frozen("1_before", tc, 360, 240)
	BroodSpells.frenzy(g, tc, rap)
	await create_timer(0.25).timeout
	await _frozen("2_the_bite", tc, 360, 240)
	await _wait(func() -> bool: return BroodSpells.frenzied(tc), 3.0)
	await create_timer(0.08).timeout
	await _frozen("3_the_crunch", tc, 360, 240)
	await create_timer(1.0).timeout
	await _frozen("4_frenzied_eye_open", tc, 360, 240)
	# near the end: move the clock of its frenzy on (the look reads only the clock)
	var t0 := float(tc.nb["fz0"])
	var tot := float(tc.nb["fz_t"]) - t0
	tc.nb["fz_t"] = g.clock + tot * FrenzyLook.CLOSE_SHARE * 0.5
	tc.nb["fz0"] = float(tc.nb["fz_t"]) - tot
	await process_frame
	await process_frame
	await _frozen("5_eye_half_shut", tc, 360, 240)
	tc.nb["fz_t"] = g.clock + tot * FrenzyLook.CLOSE_SHARE * 0.12
	tc.nb["fz0"] = float(tc.nb["fz_t"]) - tot
	await process_frame
	await process_frame
	await _frozen("6_eye_nearly_shut", tc, 360, 240)
	await _wait(func() -> bool: return not BroodSpells.frenzied(tc), 3.0)
	await create_timer(0.2).timeout
	await _frozen("7_frenzy_over_eye_gone", tc, 360, 240)
	# the eye alone, big
	for c in root.get_children():
		if c is Node2D or c is Control:
			c.visible = false
	g.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 100
	root.add_child(cl)
	var es := EyeSheet.new()
	cl.add_child(es)
	await process_frame
	await process_frame
	var full: Image = root.get_viewport().get_texture().get_image()
	var sc := Vector2(full.get_width(), full.get_height()) / root.get_viewport().get_visible_rect().size
	full.get_region(Rect2i(0, 0, int(480 * sc.x), int(120 * sc.y))).save_png(out + "/8_eye_open_to_shut.png")
	print("saved eye sheet")
	quit()
