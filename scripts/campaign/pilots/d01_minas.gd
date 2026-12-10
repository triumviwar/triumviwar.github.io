extends CampaignPilot
## The campaign pilot of d01_minas (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d01.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var careless := false
var noledges := false
var _search := 0               # (the next candidate house the searchers knock at)
var _knocked := {}




func _init() -> void:
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r)


func _clocks(g: Game, r: MissionRun) -> String:
	var out := []
	for cn in r.clocks:
		var left := float(r.clocks[cn]) - g.clock
		if left > 0:
			out.append("%s:%d" % [cn, int(left)])
	return ",".join(out)


func _men(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.has_attack())


func _nearest_foe(g: Game, p: Vector2, me: int, reach: float, buildings := false) -> Entity:
	var best: Entity = null
	var bd := reach
	for f in g.units:
		if f.dead or f.kind == "horse" or f.spared or g.allied(f.team, me):
			continue
		var d := p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	if buildings:
		for b in g.buildings:
			if b.dead or b.spared or g.allied(b.team, me):
				continue
			var d := p.distance_to(b.center())
			if d < bd:
				bd = d
				best = b
	return best


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _busy(u: Unit) -> bool:
	return u.target != null and is_instance_valid(u.target) and not u.target.dead


func _fight_or_go(g: Game, u: Unit, at: Vector2, reach: float) -> void:
	var f := _nearest_foe(g, u.position, u.team, reach, true)
	if f and not _busy(u):
		u.cmd_attack(f)
	elif f == null and u.position.distance_to(at) > 2.5 * Defs.TILE:
		_go(g, u, at)


## The player: the Armoury researches the Matchlock and the Socket Bayonet (AUTO REFIT on); Tomasz walks to each
## quarter's churchyard; the horsemen ride down the agitators; two Musketeers knock at the candidate houses in turn and
## the rest break into any armoury found; at night the men hold the square's two stairs and the ridge, Tomasz goes to
## the Rosário; at dawn a party climbs the gorge's ledges and the rest escort the carts; the horsemen go for Ramos.
func _play(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("garrison")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == gt)
	var muskets: Array = men.filter(func(u): return u.kind == "musketeer")
	var riders: Array = men.filter(func(u): return u.kind == "cuirassier" and not r.tagged("meneses").has(u))
	var guns: Array = men.filter(func(u): return u.kind == "cannon")
	var tz: Array = r.tagged("tomasz")
	# the Armoury: research, AUTO REFIT; the Barracks: Musketeers while there is gold
	for b in r.tagged("armoury"):
		if b is Building and b.built and b.queue.size() < 1:
			for k in ["bayonet", "matchlock"]:
				if not g.has_tech(gt, k) and not g.researching(gt, k):
					var why := g.start_research(b, k)
					if OS.get_cmdline_user_args().has("debug") and why != "":
						print("SIM research: ", why)
					break
			b.auto_refit = true
	for b in r.tagged("barracks"):
		if b is Building and b.built and b.queue.size() < 1 and int(g.players[gt]["gold"]) >= 160 and muskets.size() < 22:
			g.train(b, "musketeer")
	var part1 := not r.fired.has("signal")
	var part3 := r.fired.has("part3")
	# Tomasz
	if not tz.is_empty():
		var t: Unit = tz[0]
		if part1 and not careless:
			var left: Array = ["pilar", "carmo", "rosario", "efigenia"].filter(func(q): return not r.fired.has("calm_" + q))
			left.sort_custom(func(a, b): return t.position.distance_to(r.area_rect("adro_" + a).get_center()) < t.position.distance_to(r.area_rect("adro_" + b).get_center()))
			if not left.is_empty():
				_go(g, t, r.area_rect("adro_" + left[0]).get_center())
		elif r.obj.get("miners", "") == "active" and not r.fired.has("miners_home") and not careless:
			_go(g, t, r.area_rect("adro_rosario").get_center())
		elif part3:
			var cs: Array = r.tagged("carts").filter(func(c): return not c.dead)
			if not cs.is_empty():
				_go(g, t, cs[cs.size() - 1].position + Vector2(-40, 0))
		elif t.position.distance_to(r.area_rect("praca").get_center()) > 5 * Defs.TILE:
			_go(g, t, r.area_rect("praca").get_center())
	# the horsemen: agitators in Part 1, Ramos in Part 3
	var runners: Array = r.tagged("runner").filter(func(u): return not u.dead)
	for i in riders.size():
		var u: Unit = riders[i]
		if part1 and not runners.is_empty():
			runners.sort_custom(func(a, b): return u.position.distance_to(a.position) < u.position.distance_to(b.position))
			if not _busy(u):
				u.cmd_attack(runners[0])
		elif part3 and not r.tagged("ramos").is_empty() and not r.captured.has("ramos") and r.fired.has("ambush"):
			var ra: Unit = r.tagged("ramos")[0]
			if u.target != ra:
				u.cmd_attack(ra)
		elif part3:
			var cs: Array = r.tagged("carts").filter(func(c): return not c.dead)
			_fight_or_go(g, u, cs[i % cs.size()].position if not cs.is_empty() else r.area_rect("gorge_mid").get_center(), 6 * Defs.TILE)
		else:
			_fight_or_go(g, u, r.area_rect("ridge_w").get_center() if not part1 else r.area_rect("praca").get_center(), 7 * Defs.TILE)
	# the Musketeers
	var found: Array = r.tagged("armouries").filter(func(b): return not b.dead and not b.spared)
	for i in muskets.size():
		var u: Unit = muskets[i]
		if part1:
			if not found.is_empty():
				var b: Building = found[i % found.size()]
				if not _busy(u):
					var f := _nearest_foe(g, b.center(), gt, 5 * Defs.TILE)
					u.cmd_attack(f if f else b)
				continue
			if i < 2:
				# the searchers: the next candidate house not yet knocked at
				var cand := "cand_%d" % (_search % 8 + 1)
				var door := r.area_rect(cand).get_center() + Vector2(0, 1.8 * Defs.TILE)
				if u.position.distance_to(door) < 1.2 * Defs.TILE:
					_knocked[cand] = float(_knocked.get(cand, 0.0)) + 0.75
					if float(_knocked[cand]) > 4.0:
						_search += 1
				else:
					_go(g, u, door)
				continue
			_fight_or_go(g, u, r.area_rect("praca").get_center() + Vector2((i % 5) * 30 - 60, 40), 8 * Defs.TILE)
		elif not part3:
			var posts := ["below_sq_s", "below_sq_n", "ridge_w"]
			var at := r.area_rect(posts[i % 3]).get_center()
			if posts[i % 3] == "below_sq_s":
				at = r.area_rect("praca").get_center() + Vector2(0, 5 * Defs.TILE)
			elif posts[i % 3] == "below_sq_n":
				at = r.area_rect("praca").get_center() + Vector2(0, -6 * Defs.TILE)
			_fight_or_go(g, u, at, 7 * Defs.TILE)
		else:
			var ledge_men: Array = r.tagged("ledge_men").filter(func(e): return not e.dead)
			if not noledges and i < 8 and not ledge_men.is_empty():
				# the climbers: four up each ledge by its stairs
				var tgt := "ledge_n" if i < 4 else "ledge_s"
				var on: Array = ledge_men.filter(func(e): return r.area_rect(tgt).grow(2 * Defs.TILE).has_point(e.position))
				if on.is_empty():
					on = ledge_men
				if not _busy(u):
					u.cmd_attack(on[0])
				continue
			var cs: Array = r.tagged("carts").filter(func(c): return not c.dead)
			var at2: Vector2 = cs[i % cs.size()].position if not cs.is_empty() else r.area_rect("coast").get_center()
			_fight_or_go(g, u, at2, 6 * Defs.TILE)
	for u in guns:
		_fight_or_go(g, u, r.area_rect("praca").get_center() if not part3 else r.area_rect("road_mid").get_center(), 12 * Defs.TILE)
