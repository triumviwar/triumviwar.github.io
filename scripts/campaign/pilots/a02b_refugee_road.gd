extends CampaignPilot
## The campaign pilot of a02b_refugee_road (campaign-watch, docs/campaign_watch.md): plays the guild (wake the camps,
## guard the column, hold the gap) or the machine (the mirror: hunt the column). tools/sim_campaign_a02b.gd drives it.
## think() is called every `every` seconds of match time.

var until := 1800.0


func _init() -> void:
	sides = ["guild", "machine"]
	every = 1.5


func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "machine":
		_play_machine(g, r)
	else:
		_play_guild(g, r)


func _army(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and not u.off_field and u.team == t and u.kind in ["clock_soldier", "springer", "netter", "pendulum"])


func _people(_g: Game, r: MissionRun) -> Array:
	return r.tagged("people").filter(func(u): return not u.dead and not u.off_field)


func _middle(list: Array) -> Vector2:
	var s := Vector2.ZERO
	for u in list:
		s += u.position
	return s / maxf(1.0, float(list.size()))


func _free(u: Unit) -> bool:
	return u.target == null or not is_instance_valid(u.target) or u.target.dead


func _nearest(list: Array, p: Vector2, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in list:
		var d: float = p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


func _go(g: Game, u: Unit, p: Vector2, slack: float) -> void:
	if u.position.distance_to(p) > slack and u.velocity.length() < 5.0:
		g.group_move([u], p, false)


## The guild: a soldier into each camp in Part 1; then everyone round the column (fighting what comes within reach of
## the people), Hollweg and the Winders by the spring cart; in Part 3 the gap.
func _play_guild(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var mt := r.team_index("machine")
	var army := _army(g, gt)
	var foes: Array = g.units.filter(func(u): return not u.dead and not u.off_field and u.team == mt)
	var cart: Array = r.tagged("spring_cart")
	var hol: Array = r.tagged("hollweg")
	var people := _people(g, r)
	if not r.fired.has("part2"):
		# PART 1: one man into each camp not yet woken; the rest at the muster (fighting the first hunters)
		var sent := 0
		for i in range(1, 5):
			var tg := "group_%d" % i
			if r.tagged(tg).is_empty() or r.fired.has("wake_" + str(i)):
				continue
			var camp := "camp_%d" % i
			if sent < army.size():
				var u: Unit = army[sent]
				_go(g, u, r.area_rect(camp).get_center(), 1.5 * Defs.TILE)
			sent += 1
		for j in range(sent, army.size()):
			var u2: Unit = army[j]
			var foe := _nearest(foes, u2.position, 14.0 * Defs.TILE)
			if foe and _free(u2):
				u2.cmd_attack(foe)
			elif foe == null:
				_go(g, u2, r.area_rect("muster").get_center(), 4.0 * Defs.TILE)
		return
	var centre: Vector2
	if r.fired.has("part3"):
		centre = r.area_rect("line_gate").get_center() + Vector2(0.5 * Defs.TILE, 0)
	elif not people.is_empty():
		# (the column's head and middle: stand a little ahead of the middle, toward Fürth)
		centre = _middle(people)
	elif not cart.is_empty():
		centre = cart[0].position
	else:
		centre = r.area_rect("line_gate").get_center()
	for i in army.size():
		var u: Unit = army[i]
		# a hunter near any of the people, or near this soldier: go for it
		var foe: Unit = null
		for p in people:
			var f := _nearest(foes, p.position, 7.0 * Defs.TILE)
			if f and (foe == null or u.position.distance_to(f.position) < u.position.distance_to(foe.position)):
				foe = f
		if foe == null:
			foe = _nearest(foes, u.position, 8.0 * Defs.TILE)
		if foe and _free(u):
			u.cmd_attack(foe)
			continue
		if foe == null:
			var off := Vector2(cos(i * 1.7), sin(i * 1.7)) * 2.5 * Defs.TILE
			_go(g, u, centre + off, 3.5 * Defs.TILE)
	# Hollweg and the Winders by the spring cart (the cart walks with the people)
	var by: Vector2 = cart[0].position if not cart.is_empty() else centre
	if r.fired.has("part3"):
		by = r.area_rect("furth_in").get_center()
	for u in hol + r.tagged("jakob"):
		_go(g, u, by, 2.0 * Defs.TILE)
	for u in g.units:
		if not u.dead and u.team == gt and u.kind == "winder":
			_go(g, u, by if not r.fired.has("part3") else centre, 3.0 * Defs.TILE)


## The machine (the mirror): Clock Soldiers out of its Light Works by the south gate; every construct goes for the
## nearest of the people within reach, else at the column; Meister Hollweg when he is close.
func _play_machine(g: Game, r: MissionRun) -> void:
	var mt := r.team_index("machine")
	for b in g.buildings:
		if b.team == mt and not b.dead and b.built and b.kind == "movement_works" and b.queue.size() < 2:
			var k := "springer" if g.tension(mt) >= 30.0 and randf() < 0.3 else "clock_soldier"
			if int(g.players[mt]["gold"]) >= 80 and g.can_train(b, k) == "":
				g.train(b, k)
	var army := _army(g, mt)
	var people := _people(g, r)
	var hol: Array = r.tagged("hollweg")
	var centre: Vector2 = _middle(people) if not people.is_empty() else r.area_rect("r3").get_center()
	# PART 3: through the gap into Fürth (four inside the line for 8 s win it), everyone at once
	if r.fired.has("part3"):
		var inside := r.area_rect("furth").get_center()
		for u in army:
			if _free(u) or u.position.x > r.area_rect("line").position.x + 4 * Defs.TILE:
				_go(g, u, inside, 3.0 * Defs.TILE)
		return
	# (gather a pack of 10 at the road's middle before going in; then everyone hunts the people)
	var gather := r.area_rect("flank_m").get_center()
	var go := army.size() >= 10
	for u in army:
		if not _free(u):
			continue
		if not hol.is_empty() and u.position.distance_to(hol[0].position) < 5.0 * Defs.TILE:
			u.cmd_attack(hol[0])
			continue
		var p := _nearest(people, u.position, 16.0 * Defs.TILE)
		if p and go:
			u.cmd_attack(p)
		elif go:
			_go(g, u, centre, 4.0 * Defs.TILE)
		else:
			_go(g, u, gather, 4.0 * Defs.TILE)
