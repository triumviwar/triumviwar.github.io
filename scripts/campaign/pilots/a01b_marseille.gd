extends CampaignPilot
## The campaign pilot of a01b_marseille (campaign-watch, docs/campaign_watch.md; the mission:
## docs/campaign_a01b_marseille_build.md): plays the Crown's garrison when the computer plays the mission (WATCH, LET THE
## COMPUTER PLAY, a computer seat). tools/sim_campaign_a01b.gd drives it too (one copy). think() every `every` s.
## It plays fair: it does not know which warehouses are depots. Its riders go round the warehouses and houses (every lot,
## nearest first) stopping 4 s at each door; four Musketeers break any depot found; the other Musketeers keep the three
## piers and shoot the porters; Father Tomasz calms the refugees (the SOME version) and follows the money (the harbour
## office, the Loge, the chandler's). Part 2: everyone after the paymaster, worn down and taken.

var _tour: Array = []
var _tour_i := 0
const PIERS := ["pier_1_tip", "pier_2_tip", "pier_3_tip"]
const LEADS := [["lead_harbour", "capitainerie"], ["lead_loge", "la_loge"], ["lead_chandler", "chandler"]]


func _init() -> void:
	every = 1.0


## The riders' round: every warehouse and house lot, nearest first from the fort, then on from each.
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


func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("garrison"), r.team_index("assembly"))


func _idle(u: Unit) -> bool:
	return (u.target == null or not is_instance_valid(u.target) or u.target.dead) and u.velocity.length() < 5.0


func _busy(u: Unit) -> bool:
	return u.target != null and is_instance_valid(u.target) and not u.target.dead


func _fight(g: Game, us: Array, foe_t: int, reach: float, home: Vector2, spread := 60.0) -> void:
	for u in us:
		var foe := _nearest_foe(g, u, foe_t, reach)
		if foe and not _busy(u):
			u.cmd_attack(foe)
		elif foe == null and u.position.distance_to(home) > spread * 1.6 and _idle(u):
			g.group_move([u], home + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)) * 0.5, true)


## Where Father Tomasz should be now: the refugees' camp while it needs calming, then each place the money passed.
func _tomasz_goal(r: MissionRun) -> String:
	if r.obj.get("calm", "") == "active":
		return "faubourg"
	for l in LEADS:
		if not r.fired.has(l[0]):
			return l[1]
	return "pier_2"


func _play(g: Game, r: MissionRun, gt: int, at: int) -> void:
	var muskets: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "musketeer")
	var riders: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind in ["cuirassier", "dismounted"])
	var tom: Array = r.tagged("tomasz")
	var found: Array = r.tagged("depots").filter(func(b): return not b.has_meta("disguise_team"))
	for w in r.tagged("wagon"):
		if w.position.distance_to(r.area_rect("pier_2").get_center()) > 140.0 and _idle(w):
			g.group_move([w], r.area_rect("pier_2").get_center() + Vector2(0, -60), false)
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 75 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	# ---------------- part 1
	if not r.fired.has("part2"):
		var strike: Array = riders + muskets.slice(0, 4)
		var keep: Array = muskets.slice(4)
		var tgt: Building = null
		var bd := INF
		for b in found:
			var dd: float = b.center().distance_to(strike[0].position) if not strike.is_empty() else 0.0
			if dd < bd:
				bd = dd
				tgt = b
		if tgt:
			for u in strike:
				var foe := _nearest_foe(g, u, at, 220.0)
				if foe and not _busy(u):
					u.cmd_attack(foe)
				elif foe == null and u.target != tgt:
					u.cmd_attack(tgt)
		else:
			# the round: riders stop 4 s at each lot's door; the strike's muskets keep behind them at the middle pier
			for u in riders:
				var foe := _nearest_foe(g, u, at, 160.0)
				if foe and not _busy(u):
					u.cmd_attack(foe)
				elif _idle(u):
					if not u.has_meta("dwell"):
						u.set_meta("dwell", g.clock + 4.0)
					elif g.clock >= float(u.get_meta("dwell")):
						u.remove_meta("dwell")
						_tour_i = (_tour_i + 1) % _tour.size()
						g.group_move([u], r.area_rect(_tour[_tour_i]).get_center(), true)
			keep = keep + muskets.slice(0, 4)
		# the piers: the porters shot as they land
		for i in keep.size():
			_fight(g, [keep[i]], at, 300.0, r.area_rect(PIERS[i % PIERS.size()]).get_center() + Vector2(0, -50))
		if not tom.is_empty():
			var goal := r.area_rect(_tomasz_goal(r)).get_center()
			if tom[0].position.distance_to(goal) > 50.0 and _idle(tom[0]):
				g.group_move(tom, goal, false)
		return
	# ---------------- part 2: the paymaster, worn down and taken
	var pm: Array = r.tagged("paymaster")
	if pm.is_empty():
		return
	var p: Unit = pm[0]
	if p.has_meta("mission_captured"):
		return
	for u in muskets + riders:
		var foe := _nearest_foe(g, u, at, 200.0)
		if foe and foe != p and u.position.distance_to(p.position) > 140.0 and not _busy(u):
			u.cmd_attack(foe)
			continue
		if u.target != p:
			u.cmd_attack(p)
	if not tom.is_empty() and _idle(tom[0]) and tom[0].position.distance_to(r.area_rect("pier_2").get_center()) > 80.0:
		g.group_move(tom, r.area_rect("pier_2").get_center(), false)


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
