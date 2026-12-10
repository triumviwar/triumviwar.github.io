extends CampaignPilot
## The campaign pilot of a02_furth (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_a02.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var until := 1800.0
var _m_push := false




func _init() -> void:
	sides = ["guild", "machine"]
	every = 1.5


## One look (the sim's own: the same call every 1.5 s).
func think(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var mt := r.team_index("machine")
	if side_of(r) == "machine":
		_play_machine(g, r, gt, r.team_index("army"), mt)
	else:
		_play_guild(g, r, gt, mt)


func _army(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind in ["clock_soldier", "springer", "netter", "pendulum"])


func _have(g: Game, t: int, k: String) -> int:
	return g.buildings.filter(func(b): return not b.dead and b.team == t and b.kind == k).size()


func _build(g: Game, t: int, list: Array, near: Building, workers: Array) -> void:
	for k in list:
		if _have(g, t, k) >= list.count(k):
			continue
		if int(g.players[t]["gold"]) < int(Defs.BUILDINGS[k]["cost"]) + 10:
			return
		if g.requirement_text(t, k) != "":
			continue
		var c: Vector2i = g.find_spot(t, k, near, 4, 14)
		if c.x >= 0 and not workers.is_empty():
			if g.place_building(t, k, c, [workers[0]]) == null:
				print("SIM can't build %s: %s" % [k, g.placement_problem(t, k, c)])
		elif c.x < 0:
			print("SIM no spot for %s" % k)
		return


func _train(g: Game, t: int, kinds: Array) -> void:
	for b in g.buildings:
		if b.team == t and not b.dead and b.built and b.kind == "movement_works" and b.queue.size() < 2:
			for k in kinds:
				if int(g.players[t]["gold"]) >= (110 if k == "springer" else 80) and g.can_train(b, k) == "":
					g.train(b, k)
					break


func _fight(g: Game, army: Array, foe_t: int, reach: float, home: Vector2, spread := 160.0) -> void:
	for u in army:
		var foe := _nearest_foe(g, u, foe_t, reach)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
		elif foe == null and u.position.distance_to(home) > spread * 1.5 and u.velocity.length() < 5.0:
			g.group_move([u], home + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)) * 0.5, true)


## The guild's player: Hollweg to the tower, a Light Works and a Regulator, Clock Soldiers and Springers; the army split
## between the two gates in Part 2; in Part 3 everything at the mill seed.
func _play_guild(g: Game, r: MissionRun, gt: int, mt: int) -> void:
	var hall: Building = r.tagged("honest")[0] if not r.tagged("honest").is_empty() else null
	var winders: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "winder")
	var hol: Array = r.tagged("hollweg")
	if not hol.is_empty() and r.obj.get("stopwork", "") == "active" and not r.area_rect("honest_ring").has_point(hol[0].position) and hol[0].velocity.length() < 5.0:
		g.group_move(hol, r.area_rect("honest_ring").get_center(), false)
	elif not hol.is_empty() and r.obj.get("stopwork", "") != "active" and not r.area_rect("barn").has_point(hol[0].position) and hol[0].velocity.length() < 5.0:
		g.group_move(hol, r.area_rect("barn").get_center(), false)      # (the stop-work fitted: the hero back in the barn)
	if hall:
		_build(g, gt, ["movement_works", "regulator", "movement_works", "regulator", "mainspring", "regulator", "heavy_works", "regulator"], hall, winders)
	_train(g, gt, ["springer", "clock_soldier"] if g.tension(gt) >= 30.0 else ["clock_soldier"])
	for b in g.buildings:
		if b.team == gt and not b.dead and b.built and b.kind == "heavy_works" and b.queue.is_empty() and int(g.players[gt]["gold"]) >= 260:
			g.train(b, "pendulum")
	var army := _army(g, gt)
	# anything through the line: everyone goes for it
	var inside: Unit = null
	for u in g.units:
		if not u.dead and u.team == mt and u.position.x < 57 * Defs.TILE:
			inside = u
			break
	if inside:
		for u in army:
			var foe := _nearest_foe(g, u, mt, 900.0)
			if foe and foe.position.x < 60 * Defs.TILE and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
				u.cmd_attack(foe)
		return
	if not r.fired.has("part3"):
		# hold the gate the machine is coming at (as Jakob's warnings say): the bank with most machines west of the
		# old bridge; a quarter of the army stays at the other gate
		var north := 0
		var south := 0
		for u in g.units:
			if not u.dead and u.team == mt and u.position.x < 100 * Defs.TILE:
				if u.position.y < 36 * Defs.TILE:
					north += 1
				else:
					south += 1
		var main_gate := "road_gate" if north > south else "meadow_gate"
		var other := "meadow_gate" if main_gate == "road_gate" else "road_gate"
		for i in army.size():
			var gate := other if i % 4 == 3 else main_gate
			_fight(g, [army[i]], mt, 330.0, r.area_rect(gate).get_center() - Vector2(4 * Defs.TILE, 0))
		return
	# part 3: the mill seed, with everything (a small guard stays at the meadow gate)
	var seed: Array = r.tagged("seed_mill")
	for i in army.size():
		var u: Unit = army[i]
		if i < 6:
			# (a home guard of six stays: three with Hollweg in the barn, three at the gates)
			var post := "barn" if i < 3 else ("inside_s" if i % 2 == 0 else "inside_n")
			_fight(g, [u], mt, 300.0, r.area_rect(post).get_center())
			continue
		var foe := _nearest_foe(g, u, mt, 220.0)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
		elif foe == null and not seed.is_empty() and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			if army.size() >= 10 or u.position.distance_to(seed[0].center()) < 400.0:
				u.cmd_attack(seed[0])


## The machine's player: Clock Soldiers and Springers at its Light Works by the south gate, the army gathered at the
## gate, then a push along the south bank at the meadow gate's palisade and on to the Honest One (Hollweg if in reach).
func _play_machine(g: Game, r: MissionRun, gt: int, at: int, mt: int) -> void:
	var winders: Array = g.units.filter(func(u): return not u.dead and u.team == mt and u.kind == "winder")
	var seed: Array = r.tagged("seed_s")
	if not seed.is_empty():
		_build(g, mt, ["movement_works", "regulator", "regulator", "movement_works", "regulator", "regulator"], seed[0], winders)
	_train(g, mt, ["springer", "clock_soldier"] if g.tension(mt) >= 30.0 else ["clock_soldier"])
	var army := _army(g, mt)
	var gather := r.area_rect("road_mid").get_center()
	# (one big push at a time: gather 30, push until fewer than 18 are left, gather again)
	if not _m_push and army.size() >= 30:
		_m_push = true
		print("SIM machine pushes with %d at %d" % [army.size(), g.clock])
	elif _m_push and army.size() < 18:
		_m_push = false
	var pushing := _m_push
	for u in army:
		var foe := _nearest_foe(g, u, gt, 240.0)
		if foe == null:
			foe = _nearest_foe(g, u, at, 240.0)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
			continue
		if u.target != null and is_instance_valid(u.target) and not u.target.dead:
			continue
		if not pushing:
			if u.position.distance_to(gather) > 260.0 and u.velocity.length() < 5.0:
				g.group_move([u], gather, true)
			continue
		# the push: one breach in the north stretch, by the town where Hollweg is, then Hollweg (a Pendulum the tower)
		var wall: Building = null
		var bd := INF
		for b in r.tagged("earthworks"):
			var d: float = b.center().distance_to(Vector2(58.5, 8.5) * Defs.TILE)
			if d < bd:
				bd = d
				wall = b
		if wall and wall.center().distance_to(Vector2(58.5, 8.5) * Defs.TILE) > 6 * Defs.TILE:
			wall = null          # (the breach is open)
		var hol: Array = r.tagged("hollweg")
		var hon: Array = r.tagged("honest")
		if wall and u.position.x > 56 * Defs.TILE:
			u.cmd_attack(wall)
		elif u.kind == "pendulum" and not hon.is_empty():
			u.cmd_attack(hon[0])
		elif not hol.is_empty():
			u.cmd_attack(hol[0])          # (the tower is tough: the man who made it is the way)


func _nearest_foe(g: Game, u: Unit, t: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.team != t or f.kind == "horse":
			continue
		var d := u.position.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


func _nearest_building(g: Game, u: Unit, t: int, reach: float) -> Building:
	var best: Building = null
	var bd := reach
	for b in g.buildings:
		if b.dead or b.team != t:
			continue
		var d := u.position.distance_to(b.center())
		if d < bd:
			bd = d
			best = b
	return best
