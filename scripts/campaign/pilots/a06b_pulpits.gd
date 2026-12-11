extends "res://scripts/campaign/pilots/a06_barricades.gd"
## The campaign pilot of a06b_pulpits (campaign-watch, docs/campaign_watch.md; the mission: docs/campaign_a06b_pulpits_build.md).
## a06's pilot plays Part 1 (the one barricade is a06's second, the same tags) and Part 3 (the same hall, ring and
## flight); Part 2 is the pulpits: the army clears one square at a time (the Place Royale, the parvis, the Place Maubert),
## then walks Father Tomasz onto it and keeps him there until it is won. tools/sim_campaign_a06b.gd drives it too.

const SQUARES := ["royale", "parvis", "maubert"]


func _play(g: Game, r: MissionRun, gt: int, at: int) -> void:
	if not r.fired.has("part2") or r.fired.has("part3"):
		super._play(g, r, gt, at)
		return
	_pulpits(g, r, gt, at)


func _square_now(r: MissionRun) -> String:
	for sq in SQUARES:
		if not r.fired.has("won_" + sq):
			return sq
	return ""


func _foes_in(g: Game, rect: Rect2, at: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == at and u.kind != "horse" and rect.has_point(u.position))


func _pulpits(g: Game, r: MissionRun, gt: int, at: int) -> void:
	var T := float(Defs.TILE)
	var muskets: Array = _of(g, gt, ["musketeer"])
	var riders: Array = _of(g, gt, ["cuirassier"])
	var guns: Array = _of(g, gt, ["cannon", "mortar"])
	var tom: Array = r.tagged("tomasz")
	var stay: Array = r.tagged("fairleigh") + r.tagged("ruggieri")
	# the camp: Musketeers with the treasury's money (the guns stay as they are: no shells on the squares' people)
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 260 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	# the powder wagon with the muskets, to the magazine when it runs low (as a06's)
	var wag: Array = r.tagged("wagon")
	var c := Vector2.ZERO
	for u in muskets:
		c += u.position
	if not muskets.is_empty():
		c /= muskets.size()
	if not wag.is_empty() and not muskets.is_empty():
		var back := c + Vector2(0, -2.5 * T)
		var mag: Array = r.tagged("magazine")
		if wag[0].powder < 25.0 and not mag.is_empty():
			back = mag[0].center() + Vector2(0, 2.5 * T)
		if wag[0].position.distance_to(back) > 90.0 and _idle(wag[0]):
			g.group_move(wag, back, false)
		for u in muskets:
			if u.ammo_shots() == 0 and u.position.distance_to(wag[0].position) > 3.0 * T and _nearest_foe(g, u.position, at, 120.0) == null:
				g.group_move([u], wag[0].position, false)
	var sq := _square_now(r)
	if sq == "":
		return
	var rect := r.area_rect(sq)
	var goal := rect.get_center()
	# on the way to the parvis and the Place Maubert: the bridges' men first
	var way: Array = []
	if sq == "parvis":
		way = r.tagged("bridge_nd_men")
	elif sq == "maubert":
		way = r.tagged("bridge_nd_men") + r.tagged("petit_men")
	var foes := _foes_in(g, rect, at)
	var target := goal
	if not way.is_empty():
		target = way[0].position
	elif not foes.is_empty():
		target = foes[0].position
	_body(g, muskets, at, target, 260.0)
	for u in riders:
		var f := _nearest_foe(g, u.position, at, 400.0)
		if f and u.target != f:
			u.cmd_attack(f)
		elif f == null:
			_hold(g, [u], at, goal + Vector2(0, 3.0 * T), 200.0)
	for i in guns.size():
		_gun(g, guns[i], at, c + Vector2((i - 1) * 1.6 * T, -3.0 * T), _nearest_foe(g, c, at, 400.0))
	# the priest: onto the square once nobody of the Assembly is on it and the line is there; else behind the line
	if not tom.is_empty():
		var t: Unit = tom[0]
		var near := muskets.filter(func(u): return u.position.distance_to(goal) < 9.0 * T).size()
		var safe := foes.is_empty() and way.is_empty() and near * 3 >= muskets.size()
		var spot := goal if safe else c + (Vector2(r.area_rect("bastille").get_center()) - c).normalized() * 3.0 * T
		if t.position.distance_to(spot) > (24.0 if safe else 60.0) and (_idle(t) or t.order != "move"):
			g.group_move([t], spot, false)
	_hold(g, stay, at, r.area_rect("bastille_yard").get_center(), 0.0)
