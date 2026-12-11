extends CampaignPilot
## The campaign pilot of a01_presses (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_a01.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var _tour: Array = []
var _tour_i := 0




func _init() -> void:
	every = 1.0


## The riders' round: every house lot, nearest first from the garrison, then on from each.
func prepare(_g: Game, r: MissionRun) -> void:
	_tour.clear()
	var lots: Array = []
	for nm in r.data["areas"]:
		if String(nm).begins_with("cand_") or String(nm).begins_with("home_"):
			lots.append(String(nm))
	var at_p := r.area_rect("garrison_yard").get_center()
	while not lots.is_empty():
		lots.sort_custom(func(a, b): return r.area_rect(a).get_center().distance_to(at_p) < r.area_rect(b).get_center().distance_to(at_p))
		_tour.append(lots[0])
		at_p = r.area_rect(lots[0]).get_center()
		lots.remove_at(0)


## One look (the sim's own: the same call every 1.0 s).
func think(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("garrison")
	_play(g, r, gt, r.team_index("assembly"))


func _idle(u: Unit) -> bool:
	return (u.target == null or not is_instance_valid(u.target) or u.target.dead) and u.velocity.length() < 5.0


func _fight(g: Game, us: Array, foe_t: int, reach: float, home: Vector2, spread := 70.0) -> void:
	for u in us:
		var foe := _nearest_foe(g, u, foe_t, reach)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
		elif foe == null and u.position.distance_to(home) > spread * 1.6 and _idle(u):
			g.group_move([u], home + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)) * 0.5, true)


func _play(g: Game, r: MissionRun, gt: int, at: int) -> void:
	var muskets: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "musketeer")
	var riders: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind in ["cuirassier", "dismounted"])
	var tom: Array = r.tagged("tomasz")
	var found: Array = r.tagged("presses").filter(func(b): return not b.has_meta("disguise_team"))
	# the powder wagon keeps to the middle of the squares (Jacobins), the muskets' refill
	for w in r.tagged("wagon"):
		if w.position.distance_to(r.area_rect("jacobins").get_center()) > 120.0 and _idle(w):
			g.group_move([w], r.area_rect("jacobins").get_center(), false)
	# the garrison's barracks trains Musketeers with the city's money
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 75 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	# ---------------- part 1: muskets keep the squares; riders go round the houses; a found press: everyone near breaks it
	if not r.fired.has("part2"):
		var squares := ["terreaux", "jacobins", "cordeliers", "bellecour", "saint_jean"]
		# (a strike group: the riders and the first four muskets go for a found press; the rest keep the squares)
		var strike: Array = riders + muskets.slice(0, 4)
		var keep: Array = muskets.slice(4)
		var tgt0: Building = null
		var bd := INF
		for b in found:
			var dd: float = b.center().distance_to(r.area_rect("garrison_yard").get_center()) * 0.0 + (b.center().distance_to(strike[0].position) if not strike.is_empty() else 0.0)
			if dd < bd:
				bd = dd
				tgt0 = b
		if tgt0:
			for u in strike:
				var foe := _nearest_foe(g, u, at, 220.0)
				if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
					u.cmd_attack(foe)
				elif foe == null and u.target != tgt0:
					u.cmd_attack(tgt0)
			riders = []
			muskets = keep
		for i in muskets.size():
			var u: Unit = muskets[i]
			var near_press: Building = null
			for b in found:
				if b.center().distance_to(u.position) < 9 * Defs.TILE:
					near_press = b
			if near_press and _nearest_foe(g, u, at, 200.0) == null:
				if u.target != near_press:
					u.cmd_attack(near_press)
				continue
			_fight(g, [u], at, 260.0, r.area_rect(squares[i % squares.size()]).get_center())
		# (THE VERSIONS: with Nuremberg's refugees stirred on Fourvière (SOME), he calms them first: 20 s among them)
		var preach := "fourviere_square" if r.obj.get("calm", "") == "active" else "bellecour"
		if not tom.is_empty() and tom[0].position.distance_to(r.area_rect(preach).get_center()) > 60.0 and _idle(tom[0]):
			g.group_move(tom, r.area_rect(preach).get_center(), false)
		var tgt: Building = found[0] if not found.is_empty() else null
		for u in riders:
			var foe := _nearest_foe(g, u, at, 180.0)
			if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
				u.cmd_attack(foe)
			elif tgt and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
				u.cmd_attack(tgt)
			elif tgt == null and _idle(u):
				# the round: stop at a house's door 4 s (to see in), then the next house on it
				if not u.has_meta("dwell"):
					u.set_meta("dwell", g.clock + 4.0)
				elif g.clock >= float(u.get_meta("dwell")):
					u.remove_meta("dwell")
					_tour_i = (_tour_i + 1) % _tour.size()
					g.group_move([u], r.area_rect(_tour[_tour_i]).get_center(), true)
		return
	# ---------------- part 2: everyone up the hill, Tomasz to the hall's square once the men are there
	if not r.fired.has("part3"):
		var top := r.area_rect("hall_square").get_center()
		var army: Array = muskets + riders
		for i in army.size():
			var post := top + Vector2(((i % 6) - 2.5) * 40.0, 120.0 + (i / 6) * 30.0)
			_fight(g, [army[i]], at, 280.0, post, 50.0)
		var there: int = army.filter(func(u): return u.position.distance_to(top) < 300.0).size()
		if not tom.is_empty() and r.obj.get("speech", "") == "done":
			# (he has spoken: behind the hall, the soldiers between him and the stairs)
			var back := r.area_rect("hall_square").position + Vector2(2.5, 1.5) * Defs.TILE
			if tom[0].position.distance_to(back) > 50.0 and _idle(tom[0]):
				g.group_move(tom, back, false)
		elif not tom.is_empty() and (there >= 4 or g.clock > float(r.fired["part2"]) + 40.0) and tom[0].position.distance_to(top) > 80.0 and _idle(tom[0]):
			g.group_move(tom, top + Vector2(0, 40), false)
		return
	# ---------------- part 3: the yard through the south traboule; the printer worn down and taken; the press broken
	var yard := r.area_rect("yard").get_center()
	var pr: Array = r.tagged("printer")
	var gp: Array = r.tagged("great_press")
	for i in (muskets + riders).size():
		var u: Unit = (muskets + riders)[i]
		var foe := _nearest_foe(g, u, at, 220.0)
		if foe and String(foe.get_meta("rebel_role", "")) != "printer":
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
			continue
		if not pr.is_empty() and not pr[0].has_meta("mission_captured") and u.position.distance_to(yard) < 260.0:
			if u.target != pr[0]:
				u.cmd_attack(pr[0])
			continue
		if not gp.is_empty() and not gp[0].has_meta("disguise_team") and u.position.distance_to(yard) < 300.0:
			if u.target != gp[0]:
				u.cmd_attack(gp[0])
			continue
		if u.position.distance_to(yard) > 120.0 and _idle(u):
			g.group_move([u], yard, true)
	# (Tomasz stays up on the hall's square, where the hill is held)


func _nearest_foe(g: Game, u: Unit, t: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.team != t or f.kind == "horse" or f.spared:
			continue
		var d := u.position.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best
