extends SceneTree
## Screenshots of GEAR LINKS (THE GEAR TOWER since 2026-12-09: shaft_*_close / _far / _closest at three zooms; reference crops
## docs/redraw_refs/gear_links/ref_tower_*.png for the tower's ChatGPT prompts) (docs/clockwork_gear_links.md): a skirmish on Ashford Crossing, the Clockwork the player's.
## A Regulator's ghost at the main's cliff edge with nothing below (its shaft WAITS, a dashed far gear) and with a building
## below (green, SHAFT LINKS); the shaft built and turning; rising (the building below still a site); the ghost of a
## building below taking a waiting shaft (LINKS BY SHAFT); a broken shaft (LINK BROKEN); two Clocktowers linked in the GEAR
## VIEW (+10% · 2 TOWERS LINKED) and a Cog Press's card (LINKED +10%). Also the reference pictures for the ChatGPT prompts.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 --path . --script res://tools/shot_gear_links.gd -- <outdir>
var main: Node
var g: Game
var out := ""
var t := 0.0
var started := false
const REG := "regulator"


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "ashford_crossing", "seed": 7, "gear_links": true, "slots": [
			{"who": "you", "faction": "clockwork", "colour": 0, "side": 0},
			{"who": "easy", "faction": "crown", "colour": 1, "side": 1, "strategy": "balanced"}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
		g.hud.visible = true
	paused = false
	if not started and t > 1.5:
		started = true
		_run()
	return false


func _snap(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.resize(1200, 675, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/%s.jpg" % [out, name], 0.86)
	print("shot ", name)


func _crop(name: String, centre: Vector2, half: Vector2) -> void:
	# (a reference picture for the ChatGPT prompts: a square crop of the screen round a world point)
	for i in 20:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	var vp := Vector2(img.get_size())
	var sp := vp * 0.5          # (the camera is on `centre`: the screen's middle)
	var r := Rect2i(Vector2i(sp - half), Vector2i(half * 2.0)).intersection(Rect2i(Vector2i.ZERO, Vector2i(vp)))
	var c := img.get_region(r)
	c.save_png("%s.png" % name)
	print("ref ", name)


func _look(p: Vector2, zoom: float) -> void:
	g.camera.position = p
	g.camera.zoom = Vector2(zoom, zoom)


func _hall() -> Building:
	for b in g.buildings:
		if b.team == g.human and b.kind == "clocktower" and not b.dead:
			return b
	return null


func _run() -> void:
	for c in g.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer == 40:
			c.visible = false
	g.players[g.human]["gold"] = 50000
	for a in g.ais:
		a.set_process(false)
	var hall := _hall()
	var net: GearNet = g.gear_net
	net.solve()
	# a Regulator spot linked on the main's level with a shaft site, and a Regulator spot below in reach of its far gear
	var pair := _pair(hall)
	var grow := 0
	while pair.is_empty() and grow < 10:
		_grow_to_cliff(hall)          # (the main's field must reach the cliff edge first: a chain of Regulators)
		net.solve()
		grow += 1
		pair = _pair(hall)
	print("pair ", pair, " after ", grow, " Regulators")
	if pair.is_empty():
		quit(1)
		return
	var hc: Vector2i = pair[0]
	var lc: Vector2i = pair[1]
	var st := GearLinks.site(g, REG, hc)
	var mid: Vector2 = (Vector2((st["rim"] as Vector2).x, (st["rim"] as Vector2).y * Game.FIELD_Y) + Vector2((st["far"] as Vector2).x, (st["far"] as Vector2).y * Game.FIELD_Y)) * 0.5
	_look(mid, 1.5)
	g.controls.begin_place(REG)
	g.controls.ghost_cell = hc
	await _snap("ghost_shaft_waits")
	await _crop("docs/redraw_refs/gear_links/ref_tower_ghost_waits", mid, Vector2(260, 220))
	var hi := g._add_building(REG, g.human, hc, true)
	net.solve()
	g.controls.begin_place(REG)
	g.controls.ghost_cell = lc
	await _snap("ghost_below_takes_waiting_shaft")
	g.controls.cancel_mode()
	await _snap("shaft_waiting_port")
	var site := g._add_building(REG, g.human, lc, false)
	net.solve()
	await _snap("shaft_rising")
	_look(mid, 2.4)
	await _snap("shaft_rising_close")
	await _crop("docs/redraw_refs/gear_links/ref_tower_rising", mid, Vector2(200, 200))
	_look(mid, 1.5)
	site.hp = 0.0
	site.die()
	var lo := g._add_building(REG, g.human, lc, true)
	net.solve()
	await _snap("shaft_built", 45)
	_look(mid, 2.4)
	await _snap("shaft_built_close", 45)
	await _crop("docs/redraw_refs/gear_links/ref_tower_built", mid, Vector2(200, 200))
	_look(mid, 1.0)
	await _snap("shaft_built_far", 30)
	_look(mid, 3.5)
	await _snap("shaft_built_closest", 30)
	_look(mid, 1.5)
	# the ghost of the same building on the high ground with one below: SHAFT LINKS (green)
	g._remove_quietly(hi)
	net.solve()
	g.controls.begin_place(REG)
	g.controls.ghost_cell = hc
	await _snap("ghost_shaft_links")
	_look(mid, 2.4)
	await _snap("ghost_shaft_links_close")
	_look(mid, 1.5)
	g.controls.cancel_mode()
	hi = g._add_building(REG, g.human, hc, true)
	net.solve()
	# a second Clocktower on the low ground meshing the Regulator below: LINKED CLOCKTOWERS
	var t2 := _tower_by(lo)
	if t2.x >= 0:
		var tw2 := g._add_building("clocktower", g.human, t2, true)
		net.solve()
		var pc := _spot_by(hall, Defs.GEAR_PRESS)
		if pc.x >= 0:
			var press := g._add_building(Defs.GEAR_PRESS, g.human, pc, true)
			net.solve()
			g.set_selection([press])
			_look(press.center(), 1.2)
			await _snap("card_linked_press", 45)
			g.set_selection([])
		g.toggle_gear_view()
		_look((hall.center() + tw2.center()) * 0.5, 0.6)
		await _snap("gear_view_two_towers_linked", 150)
		g.toggle_gear_view()
	# break it: the Regulator below destroyed
	lo.hp = 0.0
	lo.die()
	net.solve()
	_look(mid, 1.6)
	await _snap("link_broken", 20)
	_look(mid, 2.4)
	await _snap("link_broken_close", 10)
	await _crop("docs/redraw_refs/gear_links/ref_tower_broken", mid, Vector2(200, 200))
	quit(0)


## [high cell, low cell]: a Regulator spot near the hall on its level that links, with a shaft site, and a Regulator spot
## on the other level whose ring reaches the far gear.
func _pair(hall: Building) -> Array:
	var rs: Vector2i = Defs.BUILDINGS[REG]["size"]
	var lv := GearNet.b_level(hall)
	var best: Array = []
	var bd := INF
	var n := [0, 0, 0]
	for y in range(hall.cell.y - 34, hall.cell.y + 35):
		for x in range(hall.cell.x - 34, hall.cell.x + 35):
			var c := Vector2i(x, y)
			if not g.in_map(c) or GearNet.foot_level(g, c, rs) != lv or not g.margin_free(c, rs):
				continue
			n[0] += 1
			if g.gear_net.candidate(g.human, REG, c)["state"] != "ok":
				continue
			n[1] += 1
			var st := GearLinks.site(g, REG, c)
			if not st.is_empty():
				n[2] += 1
			if st.is_empty() or Vector2(c - hall.cell).length() >= bd:
				continue
			var far: Vector2 = st["far"]
			var fc := g.cell_of(Vector2(far.x, far.y * Game.FIELD_Y))
			if not _inside(fc, 5) or (st["u"] as Vector2).y < 0.3:
				continue          # (a picture: well inside the map, the shaft going down a south wall)
			var why := {}
			for yy in range(fc.y - 5, fc.y + 5):
				for xx in range(fc.x - 5, fc.x + 5):
					var lc := Vector2i(xx, yy)
					if not g.in_map(lc) or GearNet.foot_level(g, lc, rs) == lv:
						why["lv"] = int(why.get("lv", 0)) + 1
						continue
					if not GearLinks.ring_reaches(g, st, REG, lc):
						why["reach"] = int(why.get("reach", 0)) + 1
						continue
					if Rect2i(lc, rs).grow(1).intersects(Rect2i(c, rs)):
						why["near"] = int(why.get("near", 0)) + 1
						continue
					var ok := true
					for yy2 in rs.y:
						for xx2 in rs.x:
							var cc := lc + Vector2i(xx2, yy2)
							if not g.is_free(cc) or g.ramp[g.idx(cc)] == 1 or g.cliff[g.idx(cc)] == 1:
								ok = false
					if ok:
						best = [c, lc]
						bd = Vector2(c - hall.cell).length()
					else:
						why["ground"] = int(why.get("ground", 0)) + 1
			print("  site at %s far cell %s: %s" % [str(c), str(fc), str(why)])
	print("pair search: free %d, links %d, with a site %d; hall level %d at %s" % [n[0], n[1], n[2], lv, str(hall.cell)])
	return best


## One Regulator more on the hall's level, linked, as near the cliff below the main as may be.
func _grow_to_cliff(hall: Building) -> void:
	var rs: Vector2i = Defs.BUILDINGS[REG]["size"]
	var lv := GearNet.b_level(hall)
	var cl := Vector2i(-1, -1)
	var cd := INF
	for y in range(hall.cell.y - 30, hall.cell.y + 31):
		for x in range(hall.cell.x - 30, hall.cell.x + 31):
			var c := Vector2i(x, y)
			if g.in_map(c) and g.cliff[g.idx(c)] == 1 and g.ramp[g.idx(c)] == 0 and _inside(c, 6) and g.in_map(c + Vector2i(0, 1)) \
					and int(g.height[g.idx(c + Vector2i(0, 1))]) == 0 and g.ramp[g.idx(c + Vector2i(0, 1))] == 0:
				var d := Vector2(c - hall.cell).length()
				if d < cd:
					cd = d
					cl = c
	var best := Vector2i(-1, -1)
	var bd := INF
	for y in range(hall.cell.y - 30, hall.cell.y + 31):
		for x in range(hall.cell.x - 30, hall.cell.x + 31):
			var c := Vector2i(x, y)
			if not g.in_map(c) or GearNet.foot_level(g, c, rs) != lv or not g.margin_free(c, rs):
				continue
			if g.gear_net.candidate(g.human, REG, c)["state"] != "ok" or g.placement_problem(g.human, REG, c) != "":
				continue
			var d := Vector2(c - cl).length()
			if d < bd:
				bd = d
				best = c
	if best.x >= 0:
		g._add_building(REG, g.human, best, true)


func _inside(c: Vector2i, m: int) -> bool:
	return c.x >= m and c.y >= m and c.x < Game.W - m and c.y < Game.H - m


func _tower_by(b: Building) -> Vector2i:
	var ts: Vector2i = Defs.BUILDINGS["clocktower"]["size"]
	var rt := GearNet.ring_r("clocktower", ts, false)
	var lv := GearNet.b_level(b)
	for y in range(b.cell.y - 14, b.cell.y + 14):
		for x in range(b.cell.x - 14, b.cell.x + 14):
			var c := Vector2i(x, y)
			if not g.in_map(c) or GearNet.foot_level(g, c, ts) != lv:
				continue
			var free := true
			for yy in ts.y:
				for xx in ts.x:
					var cc := c + Vector2i(xx, yy)
					if not g.in_map(cc) or not g.is_free(cc) or g.ramp[g.idx(cc)] == 1 or g.cliff[g.idx(cc)] == 1 or int(g.height[g.idx(cc)]) != lv:
						free = false
			if not free:
				continue
			var gc := GearNet.gpos(Vector2(c) * Defs.TILE + Vector2(ts) * Defs.TILE * 0.5)
			var gap := gc.distance_to(GearNet.b_c(b)) - rt - GearNet.b_r(b)
			if gap < -8.0 or gap > float(Defs.GEAR["slack"]) * Defs.TILE:
				continue
			var clash := false
			for o in g.buildings:
				if o != b and not o.dead and GearNet.has_gear(o) and gc.distance_to(GearNet.b_c(o)) - rt - GearNet.b_r(o) < -8.0:
					clash = true
			if not clash and GearNet.joint_ok(g, gc, rt, GearNet.b_c(b), GearNet.b_r(b), lv):
				return c
	return Vector2i(-1, -1)


func _spot_by(hall: Building, kind: String) -> Vector2i:
	for y in range(hall.cell.y - 14, hall.cell.y + 15):
		for x in range(hall.cell.x - 14, hall.cell.x + 15):
			var c := Vector2i(x, y)
			if g.in_map(c) and g.placement_problem(g.human, kind, c, true) == "" and g.margin_free(c, Defs.BUILDINGS[kind]["size"]):
				return c
	return Vector2i(-1, -1)
