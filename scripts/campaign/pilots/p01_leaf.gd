extends CampaignPilot
## The campaign pilot of p01_leaf (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). The night was moved from tools/sim_campaign_m1.gd,
## which drives it too (one copy); the day after dawn (pilot-fixes, docs/campaign_pilot_fixes.md): the army marches the
## road, clears the two camps, forms before the fort's gate with the guns behind on canister, breaks the charge.
## think() is called every `every` seconds of match time.



func _init() -> void:
	every = 1.5


## One look (the sim's own: the same call every 1.5 s).
func think(g: Game, r: MissionRun) -> void:
	var gov := r.team_index("governor")
	var reb := r.team_index("rebels")
	if r.fired.has("dawn"):
		every = 1.0
		_day(g, r, gov, reb)
	else:
		_play(g, r, gov, reb)


func _play(g: Game, r: MissionRun, gov: int, reb: int) -> void:
	var T := float(Defs.TILE)
	var zone := r.area_rect("plantation").grow(6 * Defs.TILE)
	var foes: Array = g.units.filter(func(u): return not u.dead and u.team == reb and zone.has_point(u.position))
	var army: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind in ["musketeer", "dismounted"])
	var barns: Array = r.tagged("barns").filter(func(b): return not b.dead)
	# (pilot-fixes) a torch-bearer is scored by how near HE is to a barn, so the one about to set one alight dies first
	if not foes.is_empty():
		for u in army:
			var best: Unit = null
			var bd := INF
			for f in foes:
				var dd: float = u.position.distance_to(f.position)
				if f.has_meta("torch"):
					dd = dd * 0.4 + _to_barn(f.position, barns) * 0.6
				if dd < bd:
					bd = dd
					best = f
			if best and (u.target == null or not is_instance_valid(u.target) or u.target.dead or (best.has_meta("torch") and u.target != best)):
				u.cmd_attack(best)
	else:
		# (pilot-fixes) nothing in the grounds: half the line by the north barns, half by the south ones
		var posts := [Vector2(18, 24) * T, Vector2(11, 46) * T]
		var i := 0
		for u in army:
			var spot: Vector2 = posts[i % 2] + Vector2(float((i / 2) % 4) - 1.5, float(i / 8) - 1.0) * T
			i += 1
			if _idle(u) and u.position.distance_to(spot) > 2.0 * T:
				g.group_move([u], spot, false)
	for b in g.buildings:
		if b.team == gov and not b.dead and b.kind == "barracks" and b.queue.size() < 2 and int(g.players[gov]["gold"]) >= 60:
			g.train(b, "musketeer")
	_night_guns(g, r, gov)
	_menders(g, r, gov, foes)


func _to_barn(p: Vector2, barns: Array) -> float:
	var d := INF
	for b in barns:
		d = minf(d, p.distance_to(b.center()))
	return d


## (pilot-fixes) the two guns stand on the lawn, set up, canister on whatever comes close, round shot further out.
func _night_guns(g: Game, r: MissionRun, gov: int) -> void:
	var T := float(Defs.TILE)
	var guns: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind == "cannon")
	var spots := [Vector2(18, 33) * T, Vector2(17, 42) * T]
	var i := 0
	for u in guns:
		var spot: Vector2 = spots[i % spots.size()]
		i += 1
		var near := _nearest_foe(g, u.position, gov, 170.0)
		u.set_canister(near != null)
		if u.tesla_mode == "packed":
			if u.position.distance_to(spot) > 1.5 * T:
				if _idle(u):
					g.group_move([u], spot, false)
			else:
				u.cmd_deploy()
			continue
		if u.tesla_mode != "deployed":
			continue
		var t: Entity = near if near else _nearest_foe(g, u.position, gov, 420.0)
		if t and u.target != t:
			u.cmd_attack(t)


## (pilot-fixes) the plantation's labourers mend the barns (and the manor) between the waves.
func _menders(g: Game, r: MissionRun, gov: int, foes: Array) -> void:
	var labs: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind == "labourer")
	if labs.is_empty():
		return
	var hurt: Array = (r.tagged("barns") + r.tagged("manor")).filter(func(b): return not b.dead and b.hp < b.max_hp - 1.0)
	hurt = hurt.filter(func(b): return not foes.any(func(f): return f.position.distance_to(b.center()) < 160.0))
	hurt.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
	var i := 0
	for u in labs:
		if hurt.is_empty():
			break
		var b: Building = hurt[mini(i / 2, hurt.size() - 1)]
		i += 1
		if u.order != "repair" or u.order_target != b:
			u.cmd_repair(b)


# ---------------------------------------------------------------- the day (after dawn)

func _idle(u: Unit) -> bool:
	return (u.target == null or not is_instance_valid(u.target) or u.target.dead) and u.velocity.length() < 5.0


func _nearest_foe(g: Game, p: Vector2, t: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for e in g.units:
		if e.dead or e.off_field or not g.hostile(e.team, t) or e.untouchable() or e.kind == "horse":
			continue
		var d: float = e.position.distance_to(p)
		if d < bd:
			bd = d
			best = e
	return best


func _alive(r: MissionRun, tag: String) -> bool:
	for u in r.tagged(tag):
		if not u.dead:
			return true
	return false


## Where the army goes now, and how far it looks for a fight on the way.
func _goal(r: MissionRun) -> Array:
	if _alive(r, "camp1"):
		return [r.area_rect("camp1").get_center(), 260.0, false]
	if _alive(r, "camp2"):
		return [r.area_rect("camp2").get_center(), 260.0, false]
	# before the gate: the line on the west half of the ground before it, out of the fort's muskets' reach
	var bg := r.area_rect("before_gate")
	return [Vector2(bg.position.x + 3.5 * Defs.TILE, bg.get_center().y), 200.0, true]


func _day(g: Game, r: MissionRun, gov: int, reb: int) -> void:
	var T := float(Defs.TILE)
	for b in g.buildings:
		if b.team == gov and not b.dead and b.kind == "barracks" and b.queue.size() < 2 and int(g.players[gov]["gold"]) >= 60:
			g.train(b, "musketeer")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind in ["musketeer", "dismounted"])
	var guns: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind == "cannon")
	if men.is_empty():
		return
	var gl: Array = _goal(r)
	var goal: Vector2 = gl[0]
	var reach: float = gl[1]
	var at_gate: bool = gl[2]
	var c := Vector2.ZERO
	for u in men:
		c += u.position
	c /= men.size()
	# the men: fight what is near; otherwise close up and march as one body (the stragglers catch up first)
	var fighting := 0
	for u in men:
		var f := _nearest_foe(g, u.position, gov, reach)
		if f:
			fighting += 1
			if _idle(u) or u.order == "move":
				u.cmd_attack(f)
	if at_gate and c.distance_to(goal) < 4.0 * T:
		# formed before the gate: hold the line and let them come (the charge comes on Fairleigh's word)
		var i := 0
		for u in men:
			var spot := goal + Vector2(-float(i / 8) * 1.2 * T, (float(i % 8) - 3.5) * 1.1 * T)
			if _nearest_foe(g, u.position, gov, reach) == null and u.position.distance_to(spot) > 1.2 * T and _idle(u):
				g.group_move([u], spot, false)
			i += 1
	elif fighting * 3 < men.size():
		var late := men.filter(func(u): return u.position.distance_to(c) > 7.0 * T)
		var step := goal
		if c.distance_to(goal) > 10.0 * T:
			step = c + (goal - c).normalized() * 8.0 * T      # (short legs: the body keeps together)
		for u in men:
			if _nearest_foe(g, u.position, gov, reach) != null:
				continue
			var p: Vector2 = c if late.has(u) and late.size() * 4 < men.size() else step
			if u.order_point.distance_to(p) > 1.5 * T or _idle(u):
				g.group_move([u], p, true)
	# the guns: behind the body, set up when there is something to shoot (canister when it closes in)
	var back := c + (r.area_rect("manor").get_center() - c).normalized() * 3.0 * T
	if at_gate and c.distance_to(goal) < 6.0 * T:
		back = goal + Vector2(-2.0 * T, 0)
	var gi := 0
	for u in guns:
		var spot := back + Vector2(0, (float(gi) - 0.5) * 2.5 * T)
		gi += 1
		var near := _nearest_foe(g, u.position, gov, 170.0)
		u.set_canister(near != null or (at_gate and r.fired.has("at_gate")))
		var shoot := _nearest_foe(g, u.position, gov, 400.0)
		if u.position.distance_to(spot) > 3.0 * T and shoot == null:
			if u.tesla_mode == "deployed":
				u.cmd_pack()
			elif u.tesla_mode == "packed" and (_idle(u) or u.order_point.distance_to(spot) > 2.0 * T):
				g.group_move([u], spot, false)
			continue
		if u.tesla_mode == "packed":
			u.cmd_deploy()
			continue
		if u.tesla_mode != "deployed":
			continue
		var t: Entity = near if near else shoot
		if t and u.target != t:
			u.cmd_attack(t)
