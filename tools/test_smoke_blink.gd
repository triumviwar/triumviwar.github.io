extends SceneTree
## THE SMOKE MUST NOT BLINK (docs/smoke_blink.md): the powder haze and every shot's quick puff, stepped frame by frame as
## a device would draw them (60, 24 and 15 frames a second), measured as drawn (the haze: what the shader shows: alpha +
## rate x since). Fails if:
##   - a haze puff's drawn alpha changes by more than JUMP in one frame,
##   - a haze puff dips (falls by over 0.03 and comes back by over 0.03) more than DIPS times in the whole firefight,
##   - the cloud over a 64 px square (each puff shared between the nearest squares) thickens and thins (or the other
##     way) by over 0.05 and 8% within three frames more than CELLS times a second,
##   - a quick puff is removed while it still shows more than VANISH, or steps by more than FX_STEP in one frame.
##   godot --headless --script res://tools/test_smoke_blink.gd [-- legacy]
## (legacy: the rules before smoke-blink; it should fail.)
var main: Node
var g: Game
var t := 0.0
var started := false
var fails := 0

const JUMP := {60: 0.05, 24: 0.09, 15: 0.13}
const DIPS := 25
const CELLS := 3.0
const VANISH := 0.12
const FX_STEP := {60: 0.12, 24: 0.25, 15: 0.36}


func _initialize() -> void:
	if "legacy" in OS.get_cmdline_user_args():
		PowderSmoke.legacy = true
		Effect.legacy = true
	PowderSmoke.force = 2
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	paused = false
	if not started and t > 1.0:
		started = true
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _run() -> void:
	g.reveal = true
	for lv in [PowderSmoke.THICK, 1]:
		for fps in [60, 24, 15]:
			_haze(lv, fps)
	_heavy()
	for fps in [60, 24, 15]:
		_quick(fps)
	g.reveal = false
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


## A firefight: 30 muskets and 4 cannons a side firing in turn (a volley every 2.5 s, a ragged line in between) for 20 s.
func _haze(lv: int, fps: int) -> void:
	var ps := PowderSmoke.new()          # (not in the tree: stepped by hand, as _process would be)
	ps.setup(g, lv)
	var at: Vector2 = Vector2(g.starts[0]) * Defs.TILE + Vector2(160, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var dt := 1.0 / float(fps)
	var la := {}            # slot -> [id, last drawn, mode, peak, trough]
	var c1 := {}
	var c2 := {}
	var jump := 0.0
	var dips := 0
	var cells := 0
	var e := 0.0
	var next_vol := 0.0
	var us := 0
	var nf := 0
	while e < 26.0:
		if e < 20.0:
			if e >= next_vol:
				next_vol += 2.5
				for i in 30:
					ps.puff("musket", at + Vector2(-(i / 15) * 26, -210 + (i % 15) * 30), Vector2.RIGHT)
					ps.puff("musket", at + Vector2(260 + (i / 15) * 26, -210 + (i % 15) * 30), Vector2.LEFT)
				for i in 4:
					ps.puff("cannon", at + Vector2(-100, -150 + i * 100), Vector2.RIGHT)
			elif rng.randf() < 12.0 * dt:
				ps.puff("musket", at + Vector2(rng.randf_range(-30, 290), rng.randf_range(-210, 210)), Vector2.RIGHT)
		var u0 := Time.get_ticks_usec()
		ps._process(dt)
		us += Time.get_ticks_usec() - u0
		nf += 1
		e += dt
		var cl := {}
		for j in ps.cap:
			if ps._life[j] <= 0.0:
				if la.has(j):
					la.erase(j)
				continue
			var a := clampf(ps._al[j] + ps._dal[j] * ps._since, 0.0, 1.0) if ps._seen[j] > 0.0 else 0.0
			_splat(cl, ps._pos[j] + ps._vv[j] * ps._since, a)
			var id := ps._life[j]
			if la.has(j) and la[j][0] == id:
				var h: Array = la[j]
				jump = maxf(jump, absf(a - float(h[1])))
				if int(h[2]) >= 0:
					h[3] = maxf(float(h[3]), a)
					if a < float(h[3]) - 0.03:
						h[2] = -1
						h[4] = a
				else:
					h[4] = minf(float(h[4]), a)
					if a > float(h[4]) + 0.03:
						dips += 1
						h[2] = 1
						h[3] = a
				h[1] = a
			else:
				jump = maxf(jump, a)          # (new: from nothing)
				la[j] = [id, a, 0, a, a]
		var ks := cl.duplicate()
		ks.merge(c1)
		for ck in ks:
			var d1: float = float(c1.get(ck, 0.0)) - float(c2.get(ck, 0.0))
			var d2: float = float(cl.get(ck, 0.0)) - float(c1.get(ck, 0.0))
			var lim := maxf(0.05, 0.08 * float(c1.get(ck, 0.0)))
			if (d1 > lim and d2 < -lim) or (d1 < -lim and d2 > lim):
				cells += 1
		c2 = c1
		c1 = cl
	var name := "THICK" if lv == PowderSmoke.THICK else "LIGHT"
	var cps := float(cells) / 26.0
	print("HAZE %s %d fps: made %d, biggest step %.3f, dips %d, flickering squares %.2f a second, smoke work %.3f ms a frame" % [name, fps, ps.made, jump, dips, cps, float(us) / 1000.0 / float(nf)])
	check(jump <= float(JUMP[fps]), "%s at %d fps: no haze puff steps by more than %.2f in a frame (%.3f)" % [name, fps, JUMP[fps], jump])
	check(dips <= DIPS, "%s at %d fps: haze puffs don't dip and come back (%d, at most %d)" % [name, fps, dips, DIPS])
	check(cps <= CELLS, "%s at %d fps: the cloud doesn't flicker square by square (%.2f a second, at most %.1f)" % [name, fps, cps, CELLS])
	ps.free()


## A big battle on LIGHT (the phone's smoke): 80 shots a second (a tenth of them cannons) over the whole field for 20 s. While slots are free every
## shot makes its puffs (before smoke-blink a new puff waited for the ring's next slot, and one long-lived puff there
## stopped every shot's smoke: whole volleys made none, then it came all at once).
func _heavy() -> void:
	var ps := PowderSmoke.new()
	ps.setup(g, 1)
	var at: Vector2 = Vector2(g.starts[0]) * Defs.TILE + Vector2(160, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dt := 1.0 / 30.0
	var e := 0.0
	var tried := 0
	var lost := 0
	while e < 20.0:
		for i in int(80.0 * dt + rng.randf()):
			var m0 := ps.made
			var free := ps.alive < ps.cap
			ps.puff("musket" if rng.randf() < 0.9 else "cannon", at + Vector2(rng.randf_range(-600, 600), rng.randf_range(-400, 400)), Vector2.RIGHT)
			tried += 1
			if free and ps.made == m0:
				lost += 1
		ps._process(dt)
		e += dt
	print("HEAVY LIGHT: %d shots, %d made no smoke while the cap had room" % [tried, lost])
	check(lost <= tried / 50, "a big battle on LIGHT: shots make their smoke while there is room (%d of %d lost)" % [lost, tried])
	ps.free()


## The cloud measured over 64 px squares: each puff's alpha shared between the four nearest squares' centres by how near
## it is (a puff drifting from one square to the next moves its share smoothly, not all at once).
func _splat(cl: Dictionary, p: Vector2, a: float) -> void:
	var q := p / 64.0 - Vector2(0.5, 0.5)
	var x0 := int(floor(q.x))
	var y0 := int(floor(q.y))
	var fx := q.x - float(x0)
	var fy := q.y - float(y0)
	for k in 4:
		var dx := k % 2
		var dy := k / 2
		var w := (fx if dx == 1 else 1.0 - fx) * (fy if dy == 1 else 1.0 - fy)
		var ck := Vector2i(x0 + dx, y0 + dy)
		cl[ck] = float(cl.get(ck, 0.0)) + a * w


## A shot's quick puff at each speed the game uses, stepped at fps.
func _quick(fps: int) -> void:
	var dt := 1.0 / float(fps)
	var step := 0.0
	var vanish := 0.0
	for sp in [0.6, 0.8, 0.9, 1.0, 1.2, 1.6]:
		for a0 in [1.0, 0.6]:
			var e := Effect.new()
			e.setup("smoke", sp)
			e.modulate.a = a0
			g.add_child(e)
			var last := e.shown_alpha() if e.has_method("shown_alpha") else e.modulate.a
			var k := 0
			while is_instance_valid(e) and not e.is_queued_for_deletion() and k < 200:
				e._process(dt)
				k += 1
				if e.is_queued_for_deletion():
					vanish = maxf(vanish, last)
					break
				var a := e.shown_alpha() if e.has_method("shown_alpha") else e.modulate.a
				step = maxf(step, absf(a - last))
				last = a
			if is_instance_valid(e):
				e.free()
	print("QUICK %d fps: biggest step %.3f, removed while showing %.3f" % [fps, step, vanish])
	check(vanish <= VANISH, "quick puffs at %d fps: none removed while it still shows over %.2f (%.3f)" % [fps, VANISH, vanish])
	check(step <= float(FX_STEP[fps]), "quick puffs at %d fps: no step over %.2f in a frame (%.3f)" % [fps, FX_STEP[fps], step])
