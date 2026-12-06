extends "res://tools/shot_powder_smoke.gd"
## THE BLINK DETECTOR (docs/smoke_blink.md): a big firefight (Musketeers, Dragoons, Field Cannons and Mortars on both
## sides, firing for FIGHT seconds) measured on every RENDERED frame:
##   - every haze puff (PowderSmoke): the alpha and spot it is drawn with this frame (as the shader works them out:
##     colour + rate x since, spot + velocity x since). Flags: a drawn alpha that drops and comes back (DIP), a jump of
##     over 0.06 in one frame (JUMP), a puff gone while it still showed (VANISH), a spot that jumps (MOVE);
##     puffs never made because the ring's next slot was alive while other slots were free (BLOCKED), the cap.
##   - every shot's quick puff (Effect "smoke"): frames skipped between two rendered frames, a frame shown for a single
##     rendered frame, how many rendered frames it lives, gone while showing.
##   - the picture itself (with a display): the screen cut to 160 x 90 greys, a pixel that brightens then darkens (or
##     the other way) by over 6 levels in three rendered frames is a FLICKER; per pixel per second, the scene with the
##     smoke OFF is the baseline (the men, the flashes).
## A slow device: run it with --fixed-fps 15 (each rendered frame is then 1/15 s of game time, as on a phone at 15 fps).
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --script res://tools/smoke_blink_probe.gd -- <outdir> <off|light|full|thick> [frames] [zoom=2] [legacy] [fps=N, matching --fixed-fps] [perfmode:speed]
## Prints one "BLINK {...}" line (JSON).

const FIGHT := 30.0
var fps := 30.0
var frames_out := false
var _m := false
var stats := {}
# haze puffs: slot -> [id (its life), last drawn alpha, the trend (+1 rising, -1 falling, 0), the alpha at the turn, last spot, frames seen]
var _hz := {}
var _c1 := {}
var _c2 := {}
# effects: instance id -> [last frame, last alpha, frames lived, frame shown since]
var _fx := {}
var _prev_l := PackedByteArray()
var _prev_l2 := PackedByteArray()
var _flick := 0
var _flick_frames := 0
var _fi := 0
var _crop := Rect2i()
var zoom := 1.0
var _el := 0.0             # seconds of the fight so far
const FRAMES_FROM := 12.0  # "frames": 45 rendered frames in a row from here are saved (a busy, smoky moment)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	lv = 2
	for a in args:
		match a:
			"off":
				lv = 0
			"light":
				lv = 1
			"full":
				lv = 2
			"thick":
				lv = PowderSmoke.THICK
			"frames":
				frames_out = true
		if a == "legacy":
			PowderSmoke.legacy = true
			Effect.legacy = true
		if a == "interp":
			PowderSmoke.interp_fix = true
		if a.begins_with("zoom="):
			zoom = float(a.substr(5))
		if a.begins_with("fps="):
			fps = float(a.substr(4))
	PowderSmoke.force = lv
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out + "/gif")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for k in ["frames", "puff_frames", "dip", "dip_thin", "dip_seen", "dip_other", "dip_max", "jump", "jump_max", "vanish", "move", "move_max", "fx", "fx_skip",
			"fx_single", "fx_vanish", "fx_frames_sum", "fx_flash_only", "alive_max", "drawn_max", "tick_frames", "tick_snap_max", "cell_flicker", "cell_flicker_max", "fx_step_max"]:
		stats[k] = 0.0


func _process(delta: float) -> bool:
	var r := super._process(delta)
	if _m:
		_measure(delta)
	return r


func _drawn(ps: PowderSmoke, j: int) -> float:
	if ps._life[j] <= 0.0 or ps._seen[j] <= 0.0:
		return 0.0
	return clampf(ps._al[j] + ps._dal[j] * ps._since, 0.0, 1.0)


func _spot(ps: PowderSmoke, j: int) -> Vector2:
	# (the shader: the spot written at the tick + the velocity (with the wind) x since; the script keeps v (damped))
	if "_vv" in ps:
		return ps._pos[j] + ps._vv[j] * ps._since
	var damp := pow(0.35, 1.0 / float(PowderSmoke.HZ[ps.level]))
	return ps._pos[j] + (ps._vel[j] * sqrt(damp) + ps.wind) * ps._since


func _measure(delta: float) -> void:
	stats.frames += 1
	var ps: PowderSmoke = g.powder_smoke
	if ps != null and ps.cap > 0 and ps.level > 0:
		stats.alive_max = maxf(stats.alive_max, ps.alive)
		var ticked: bool = ps._since == 0.0
		if ticked:
			stats.tick_frames += 1
		var seen := {}
		var drawn := 0
		var cells := {}
		for j in ps.cap:
			if ps._life[j] <= 0.0:
				continue
			var id := ps._life[j]
			var a := _drawn(ps, j)
			var p := _spot(ps, j)
			if a > 0.0:
				drawn += 1
				var q := p / 64.0 - Vector2(0.5, 0.5)
				var x0 := int(floor(q.x))
				var y0 := int(floor(q.y))
				var fx := q.x - float(x0)
				var fy := q.y - float(y0)
				for kk in 4:
					var w := (fx if kk % 2 == 1 else 1.0 - fx) * (fy if kk / 2 == 1 else 1.0 - fy)
					var ck := Vector2i(x0 + kk % 2, y0 + kk / 2)
					cells[ck] = float(cells.get(ck, 0.0)) + a * w
			seen[j] = true
			if _hz.has(j) and _hz[j][0] == id:
				var h: Array = _hz[j]
				var la: float = h[1]
				var d := a - la
				var ad := absf(d)
				if ad > 0.06:
					stats.jump += 1
				stats.jump_max = maxf(stats.jump_max, ad)
				if ticked:
					stats.tick_snap_max = maxf(stats.tick_snap_max, ad)
				# a dip: falling by over 0.03 from its last peak, then rising by over 0.03 from that trough
				var th: float = ps._th[j]
				var sn: float = ps._seen[j]
				if int(h[2]) >= 0:
					if a >= float(h[3]):
						h[3] = a
						h[7] = th
						h[8] = sn
					if a < float(h[3]) - 0.03:
						h[2] = -1
						h[5] = a
						h[9] = th
						h[10] = sn
				else:
					h[5] = minf(float(h[5]), a)
					h[9] = minf(float(h[9]), th)
					h[10] = minf(float(h[10]), sn)
					if a > float(h[5]) + 0.03:
						stats.dip += 1
						stats.dip_max = maxf(stats.dip_max, float(h[3]) - float(h[5]))
						if float(h[9]) < float(h[7]) - 0.02:
							stats.dip_thin += 1
						elif float(h[10]) < float(h[8]) - 0.02:
							stats.dip_seen += 1
						else:
							stats.dip_other += 1
						h[2] = 1
						h[3] = a
						h[7] = th
						h[8] = sn
				var mv: float = (p - (h[4] as Vector2)).length()
				var expect := 120.0 * delta + 2.0
				if mv > expect:
					stats.move += 1
				stats.move_max = maxf(stats.move_max, mv)
				h[1] = a
				h[4] = p
			else:
				if _hz.has(j) and float(_hz[j][1]) > 0.03:
					stats.vanish += 1          # (its slot taken by a new puff while the old one still showed)
				_hz[j] = [id, a, 0, a, p, a, 0, ps._th[j], ps._seen[j], ps._th[j], ps._seen[j]]
			stats.puff_frames += 1
		for j in _hz.keys():
			if not seen.has(j):
				if float(_hz[j][1]) > 0.03:
					stats.vanish += 1
				_hz.erase(j)
		stats.drawn_max = maxf(stats.drawn_max, drawn)
		# the cloud over each 64 px square (its puffs' drawn alpha summed): a square that thickens then thins (or the
		# other way) by over 0.05 in three rendered frames flickers
		var ks := cells.duplicate()
		ks.merge(_c1)
		for ck in ks:
			var v0: float = _c2.get(ck, 0.0)
			var v1: float = _c1.get(ck, 0.0)
			var v2: float = cells.get(ck, 0.0)
			var d1 := v1 - v0
			var d2 := v2 - v1
			var lim := maxf(0.05, 0.08 * v1)
			if (d1 > lim and d2 < -lim) or (d1 < -lim and d2 > lim):
				stats.cell_flicker += 1
				stats.cell_flicker_max = maxf(stats.cell_flicker_max, minf(absf(d1), absf(d2)))
		_c2 = _c1
		_c1 = cells
	# the quick puffs
	var now := {}
	for e in g.get_children():
		if e is Effect and (e as Effect).texture and (e as Effect).texture.resource_path.ends_with("smoke.png"):
			var ef: Effect = e
			var id := ef.get_instance_id()
			var a: float = ef.shown_alpha() if ef.has_method("shown_alpha") else (ef.modulate.a if ef.visible else 0.0)
			if _fx.has(id):
				var h: Array = _fx[id]
				stats.fx_step_max = maxf(stats.fx_step_max, absf(a - float(h[1])))
				if ef.frame > int(h[0]) + 1:
					stats.fx_skip += ef.frame - int(h[0]) - 1
				if ef.frame != int(h[0]):
					if int(h[3]) == 1:
						stats.fx_single += 1
					h[3] = 0
				h[0] = ef.frame
				h[1] = a
				h[2] = int(h[2]) + 1
				h[3] = int(h[3]) + 1
			else:
				stats.fx += 1
				_fx[id] = [ef.frame, a, 1, 1]
			now[id] = true
	for id in _fx.keys():
		if not now.has(id):
			var h: Array = _fx[id]
			stats.fx_frames_sum += float(h[2])
			if float(h[1]) > 0.1:
				stats.fx_vanish += 1
			if int(h[0]) == 0:
				stats.fx_flash_only += 1
			_fx.erase(id)
	# the picture
	if DisplayServer.get_name() != "headless":
		var img: Image = root.get_viewport().get_texture().get_image()
		if frames_out and _el >= FRAMES_FROM and _fi < 45:
			var c: Image = img.get_region(Rect2i(_crop.position + _crop.size / 4, _crop.size / 2))
			c.save_png("%s/f%03d.png" % [out, _fi])
			_fi += 1
		img = img.get_region(_crop)
		img.convert(Image.FORMAT_L8)
		img.resize(160, 90, Image.INTERPOLATE_BILINEAR)
		var l := img.get_data()
		if _prev_l2.size() == l.size():
			var n := 0
			for i in l.size():
				var d1 := int(_prev_l[i]) - int(_prev_l2[i])
				var d2 := int(l[i]) - int(_prev_l[i])
				if (d1 > 6 and d2 < -6) or (d1 < -6 and d2 > 6):
					n += 1
			_flick += n
			_flick_frames += 1
		_prev_l2 = _prev_l
		_prev_l = l


func _run() -> void:
	var hall: Building = null
	for b in g.buildings:
		if b.team == g.human and not b.dead and b.kind == "town_hall":
			hall = b
	_ui(false)
	var open := _open_ground(hall)
	for u in g.units.filter(func(u: Unit) -> bool: return not u.dead):
		u.position = hall.center() + Vector2(0, 60)
	var mine: Array = []
	var theirs: Array = []
	for i in 24:
		mine.append(_shooter("musketeer", 0, open + Vector2(-160 + (i % 2) * 14, -260 + i * 22), Vector2.RIGHT))
		theirs.append(_shooter("musketeer", 1, open + Vector2(160 - (i % 2) * 14, -260 + i * 22), Vector2.LEFT))
	var guns: Array = []
	for i in 3:
		guns.append(_shooter("cannon", 0, open + Vector2(-250, -120 + i * 120), Vector2.RIGHT))
		guns.append(_shooter("cannon", 1, open + Vector2(250, -120 + i * 120), Vector2.LEFT))
	for i in 2:
		guns.append(_shooter("mortar", 0, open + Vector2(-320, -60 + i * 120), Vector2.RIGHT))
		guns.append(_shooter("mortar", 1, open + Vector2(320, -60 + i * 120), Vector2.LEFT))
	g.camera.position = open if zoom <= 1.0 else open + Vector2(-120, -40)     # (close up: the left line's muzzles and smoke)
	g.camera.zoom = Vector2(zoom, zoom)
	var vs: Vector2 = root.get_viewport().get_visible_rect().size
	_crop = Rect2i(Vector2i(vs * 0.5) - Vector2i(560, 315), Vector2i(1120, 630))
	for f in 20:
		await process_frame
	for u in mine:
		u.cmd_attack(theirs[mine.find(u)])
	for u in theirs:
		u.cmd_attack(mine[theirs.find(u)])
	for u in guns:
		u.cmd_attack(theirs[12] if u.team == 0 else mine[12])
	var e := 0.0
	_m = true
	while e < FIGHT:
		await process_frame
		e += 1.0 / fps
		_el = e
		if fmod(e, 1.0) < 1.0 / fps:
			for u in mine + theirs + guns:
				if not u.dead and u._pmax > 0.0:
					u.powder = u._pmax
	_m = false
	var ps: PowderSmoke = g.powder_smoke
	var res := stats.duplicate()
	res["fps"] = fps
	res["level"] = lv
	res["made"] = ps.made if ps else 0
	res["merged"] = ps.merged if ps else 0
	res["blocked"] = ps.blocked if ps and "blocked" in ps else -1
	res["blocked_free"] = ps.blocked_free if ps and "blocked_free" in ps else -1
	res["fx_life_frames"] = stats.fx_frames_sum / maxf(stats.fx, 1.0)
	res["flicker_px_s"] = float(_flick) / maxf(float(_flick_frames), 1.0) * fps / (160.0 * 90.0) * 1000.0
	res["prof_smoke_ms"] = float(ps.tick_us) / 1000.0 / maxf(float(stats.frames), 1.0) if ps else 0.0
	print("BLINK " + JSON.stringify(res))
	quit(0)
