extends SceneTree
## HORSES INSIDE THE BREEDER (breeder-horses, docs/breeder_horses.md). The owner (2026-12-06): haulers and recruits
## couldn't reach a horse when buildings were crammed round the Horse Breeder; finished horses stay INSIDE it, and when
## whoever comes for one touches the breeder the horse comes out to him.
## 1. a horse bred with no rally waits inside: hidden, can't be picked or hurt, the card and the paddock count it;
## 2. a free horse left by the breeder walks back in (the sweep);
## 3. the breeder BOXED IN on three sides (a Cottage, a Barracks, a palisade), the open side away from the Foundry: a gun
##    crewman goes round to the open side, the horse comes out there beside him, and the Field Cannon comes out on it;
## 4. a hauler fetches one for a Powder Wagon the same way;
## 5. a Horseman (Cuirassier) trained at the Barracks: on foot he walks to the breeder and rides out on its horse;
## 6. a right-click on the breeder with a Musketeer: he takes a horse from inside and gets on (a Dragoon);
## 7. a save: the horse inside is saved "stab" and is inside again after a load; an old save's loose horse by the
##    breeder goes in at the load; the breeder destroyed: its horses come out.
##   godot --headless --fixed-fps 30 --script res://tools/test_breeder_horses.gd   (SHOTS=1 under xvfb: pictures)
var main: Node
var t := 0.0
var g
var started := false
var fails := 0
var origin := Vector2i(-1, -1)
var hall: Building
var fdy: Building
var bar: Building
var br: Building
var shots := OS.get_environment("SHOTS") == "1"
var shot_dir := "res://docs/shots/breeder_horses/"


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	t += _delta
	if t > 0.2 and main.game == null:
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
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


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end:
		await physics_frame


func wait_for(cond: Callable, sec: float) -> bool:
	var end: float = g.clock + sec
	while g.clock < end:
		if cond.call():
			return true
		await physics_frame
	return cond.call()


func at(dx: float, dy: float) -> Vector2:
	return Vector2(origin) * Defs.TILE + Vector2(dx, dy)


func _open_area(w: int, h: int) -> Vector2i:
	var starts: Array = []
	for b in g.buildings:
		starts.append(b.center())
	for y in range(4, g.H - h - 4):
		for x in range(4, g.W - w - 4):
			var ok := true
			var h0: int = g.height[g.idx(Vector2i(x, y))]
			for yy in h:
				for xx in w:
					var c := Vector2i(x + xx, y + yy)
					if g.solid[g.idx(c)] != 0 or g.ramp[g.idx(c)] != 0 or g.height[g.idx(c)] != h0:
						ok = false
						break
				if not ok:
					break
			if not ok:
				continue
			var p: Vector2 = g.cell_center(Vector2i(x + w / 2, y + h / 2))
			for s in starts:
				if p.distance_to(s) < 700.0:
					ok = false
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func shot(name: String, focus: Vector2) -> void:
	if not shots:
		return
	g.camera.position = focus
	g.camera.zoom = Vector2(1.6, 1.6)
	for i in 4:
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shot_dir))
	var img: Image = root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(shot_dir + name + ".png"))
	print("shot " + name)


func inside() -> Array:
	return BreederHorses.inside(g, br)


func kind_of(k: String) -> Array:
	return g.units.filter(func(u: Unit) -> bool: return u.team == 0 and not u.dead and u.kind == k)


## Breed one horse at the breeder, its time cut short.
func breed() -> void:
	check(g.train(br, "horse") == "", "a horse queued at the breeder")
	br.prod_t = maxf(br.prod_t, br.entry_time("horse") - 0.3)
	await wait_for(func() -> bool: return br.queue.is_empty(), 5.0)
	await physics_frame


func _run() -> void:
	origin = _open_area(26, 20)
	if origin.x < 0:
		print("FAIL: no open ground for the test")
		quit(1)
		return
	g.reveal = true
	g.players[0]["gold"] = 50000
	g.players[0]["res2"] = 5000
	g.players[0]["cap"] = 200
	for u in g.units.duplicate():
		if u.position.distance_to(at(540, 340)) < 1300.0:
			g.consume_unit(u)
	await physics_frame
	# the breeder (4 x 3) at (14, 6): boxed in on its top (a Cottage row), left (the Barracks) and right (a palisade); the
	# only open side is the bottom, while the Foundry stands up and to the left of it
	g._add_building("cottage", 0, origin + Vector2i(1, 18), true)
	hall = g._add_building("town_hall", 0, origin + Vector2i(1, 1), true)
	fdy = g._add_building("foundry", 0, origin + Vector2i(14, 0), true)
	br = g._add_building("horse_breeder", 0, origin + Vector2i(14, 6), true)
	bar = g._add_building("barracks", 0, origin + Vector2i(10, 5), true)
	g._add_building("cottage", 0, origin + Vector2i(14, 4), true)
	g._add_building("cottage", 0, origin + Vector2i(16, 4), true)
	g._add_building("wall", 0, origin + Vector2i(13, 8), true)
	for y in range(4, 10):
		g._add_building("wall", 0, origin + Vector2i(18, y), true)
	for b in g.buildings:
		if b.team == 0:
			b.supply()
	g._astar_dirty = true
	await physics_frame
	await physics_frame
	var r: Rect2 = br.rect()
	var open_side := func(p: Vector2) -> bool: return p.y > r.end.y - 4.0
	print("breeder rect %s; cells round it: top free %s, bottom free %s" % [r, g.is_free(g.cell_of(Vector2(r.get_center().x, r.position.y - 16))), g.is_free(g.cell_of(Vector2(r.get_center().x, r.end.y + 16)))])
	check(g.haulers_of(0).is_empty(), "no haulers")

	# ---- 1. a horse bred with no rally waits inside
	await breed()
	check(inside().size() == 1, "the new horse is inside the breeder (%d inside)" % inside().size())
	var h: Unit = inside()[0] if not inside().is_empty() else null
	if h:
		check(not h.visible and h.stable == br and h.order == "stabled", "hidden, its order 'stabled'")
		check(h.untouchable(), "nobody can hit it in there")
		g.set_selection([h])
		check(not g.selection.has(h) and g.selection.has(br), "picking it picks the breeder")
		g.set_selection([])
		check(g.entity_at(h.position + Vector2(0, -12)) != h, "a click there doesn't find it")
		check(r.has_point(h.position), "it stands inside the footprint")
	br.life.check()
	check(br.life.horses_shown() == 1, "the paddock draws one horse (%d)" % br.life.horses_shown())
	await breed()
	br.life.check()
	check(inside().size() == 2 and br.life.horses_shown() == 2, "a second: two inside, two in the paddock")
	g.set_selection([br])      # (the card: "Horses in the paddock: 2")
	await shot("1_two_inside", br.center())
	g.set_selection([])

	# ---- 2. a free horse left by the breeder walks back in
	var stray: Unit = g._add_unit("horse", 0, Vector2(r.get_center().x, r.end.y + 22.0))
	stray.graze_at = stray.position
	var ok: bool = await wait_for(func() -> bool: return stray.stable == br, 4.0)
	check(ok, "a horse left by the breeder goes back in")
	check(kind_of("horse").all(func(x: Unit) -> bool: return x.stable == br), "no horse standing outside")

	# ---- 3. boxed in: a gun crewman comes round to the open side and the horse comes out there
	check(g.train(fdy, "cannon") == "", "Field Cannon queued at the Foundry")
	var rid := int(fdy.kit_at(0).get("rid", 0))
	var kept: Unit = g.reserved_horse(0, rid)
	check(kept != null and kept.stable == br, "a horse inside is kept for it and stays inside")
	ok = await wait_for(func() -> bool: return not kind_of("gun_crewman").is_empty(), 3.0)
	check(ok, "a gun crewman comes out of the Foundry")
	var seen := {"out": Vector2.INF, "crew": Vector2.INF}       # (a lambda can't set the caller's locals)
	ok = await wait_for(func() -> bool:
		if kept != null and kept.stable == null and seen["out"] == Vector2.INF:
			seen["out"] = kept.position
			var cs: Array = kind_of("gun_crewman")
			if not cs.is_empty():
				seen["crew"] = cs[0].position
		return kept != null and kept.leader != null, 60.0)
	var came_out: Vector2 = seen["out"]
	var crew_at: Vector2 = seen["crew"]
	check(ok, "he takes it on the leash")
	check(came_out != Vector2.INF and open_side.call(came_out), "it came out on the open side (%s)" % came_out)
	check(crew_at != Vector2.INF and came_out.distance_to(crew_at) < 50.0, "beside him (%.0f px)" % (came_out.distance_to(crew_at) if crew_at != Vector2.INF else -1.0))
	check(crew_at != Vector2.INF and br.edge_distance(crew_at) < 40.0, "where he touched the breeder (%.0f px from it)" % (br.edge_distance(crew_at) if crew_at != Vector2.INF else -1.0))
	await shot("2_out_to_crewman", came_out if came_out != Vector2.INF else br.center())
	ok = await wait_for(func() -> bool: return kept.hitch_p != Vector2.INF and kept.into == fdy, 60.0)
	check(ok, "led round and hitched by the Foundry")
	fdy.prod_t = maxf(fdy.prod_t, fdy.entry_time("cannon") - 0.5)
	ok = await wait_for(func() -> bool: return kind_of("cannon").size() == 1, 15.0)
	check(ok, "the Field Cannon comes out on it")

	# ---- 4. a hauler fetches one for a Powder Wagon
	var w: Unit = g._add_unit("labourer", 0, hall.center() + Vector2(0, 90))
	w.auto_work = false
	g.smart_command([w], hall.center())
	await wait(1.0)
	check(hall.haulers().size() == 1, "one hauler")
	check(g.train(fdy, "powder_wagon") == "", "Powder Wagon queued")
	var rid2 := int(fdy.kit_at(fdy.queue.size() - 1).get("rid", 0))
	var kept2: Unit = g.reserved_horse(0, rid2)
	check(kept2 != null and kept2.stable == br, "the last horse inside is kept for it")
	ok = await wait_for(func() -> bool: return kept2 != null and kept2.leader == w, 60.0)
	check(ok, "the hauler takes it out on the leash")
	ok = await wait_for(func() -> bool: return kept2.hitch_p != Vector2.INF and kept2.into == fdy, 60.0)
	check(ok, "and hitches it by the Foundry")
	fdy.prod_t = maxf(fdy.prod_t, fdy.entry_time("powder_wagon") - 0.5)
	ok = await wait_for(func() -> bool: return kind_of("powder_wagon").size() == 1, 15.0)
	check(ok, "the Powder Wagon comes out")
	g.consume_unit(w)
	await wait(0.5)

	# ---- 5. a Horseman trained at the Barracks rides out on a horse from inside
	await breed()
	var n_in := inside().size()
	check(n_in >= 1, "horses inside again (%d)" % n_in)
	var why: String = g.train(bar, "horseman")
	check(why == "", "a Horseman queued at the Barracks (%s)" % why)
	bar.prod_t = maxf(bar.prod_t, bar.entry_time("cuirassier") - 0.3)
	ok = await wait_for(func() -> bool: return kind_of("cuirassier").size() == 1, 60.0)
	check(ok, "he walks over on foot and rides out on it (%d inside left)" % inside().size())
	check(inside().size() == n_in - 1, "one horse fewer inside (%d)" % inside().size())

	# ---- 6. a right-click on the breeder with a Musketeer: he takes one and gets on
	await breed()
	var m: Unit = g._add_unit("musketeer", 0, at(300, 520))
	await physics_frame
	g.set_selection([m])
	g.smart_command([m], br.center())
	ok = await wait_for(func() -> bool: return kind_of("dragoon").size() == 1, 40.0)
	check(ok, "the Musketeer took a horse from inside and is a Dragoon")
	g.set_selection([])

	# ---- 7. saves, an old save, the breeder destroyed
	await breed()
	var hin: Unit = inside()[0] if not inside().is_empty() else null
	var n_now := inside().size()
	var data: Dictionary = SaveGame.capture(g, {})
	var stab := 0
	for ud in data.get("units", []):
		if String(ud.get("k", "")) == "horse" and int(ud.get("stab", 0)) == 1:
			stab += 1
	check(stab == n_now and stab > 0, "the horses inside are saved as inside (%d of %d)" % [stab, n_now])
	if hin:
		# an old save had it grazing outside: a load puts it inside (what SaveGame.restore ends with)
		BreederHorses.leave(g, hin)
		hin.position = Vector2(r.get_center().x, r.end.y + 20.0)
		hin.graze_at = hin.position
		BreederHorses.sweep(g, true)
		check(hin.stable == br, "an old save's loose horse by the breeder goes in at the load")
		# a save's "stab" horse: put back in whatever the order a keyframe says
		hin.order = "stabled"
		hin.stable = null
		await physics_frame
		await physics_frame
		check(hin.stable == br, "a horse loaded as 'stabled' finds its breeder again")
	await breed()
	var all_in: Array = inside()
	check(all_in.size() >= 2, "%d inside" % all_in.size())
	br.take_damage(99999.0, null)
	await wait(0.5)
	check(all_in.all(func(x: Unit) -> bool: return is_instance_valid(x) and not x.dead and x.stable == null and x.visible), "the breeder destroyed: its horses come out")
	check(all_in.all(func(x: Unit) -> bool: return is_instance_valid(x) and not r.grow(-10.0).has_point(x.position)), "out of its footprint (%s; rect %s)" % [all_in.map(func(x: Unit) -> Vector2: return x.position), r])
	await shot("3_breeder_gone", r.get_center())

	print("breeder horses: " + ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
