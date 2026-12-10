extends CampaignPilot
## The campaign pilot of d02_exodus (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d02.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var _barn_of := {}
var blob := false          # a careless player: every fighter round the first cart (the convoy's others left alone)




func _init() -> void:
	sides = ["exodus", "commissary"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "commissary":
		_play_commissary(g, r)
	else:
		_play_guild(g, r)


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _men(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.has_attack())


func _nearest_foe(g: Game, p: Vector2, me: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.kind == "horse" or f.spared or f.team == me or g.allied(f.team, me) or not f.has_attack():
			continue
		var d := p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _busy(u: Unit) -> bool:
	return u.target != null and is_instance_valid(u.target) and not u.target.dead


## The guild's player: one man to each barn with a cart (the nearest free one), Hollweg to his barn for the drawings
## and then to Jakob; on the road every fighter keeps by a cart (its share) and fights what comes within 6 tiles of it,
## Hollweg behind the spring cart; at the landing the Winders build the turret, the fighters hold the bridge's foot
## (shields raised), and at the last call Hollweg walks onto the jetty.
func _play_guild(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var hw: Array = r.tagged("hollweg")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind != "missionary")
	var fighters: Array = men.filter(func(u): return u.kind != "winder")
	var winders: Array = men.filter(func(u): return u.kind == "winder")
	if not r.fired.has("part2"):
		# PART 1 (Fürth fallen: everyone at the seed first)
		if r.obj.get("reclaim", "") == "active":
			var seed: Array = r.tagged("seed_works")
			for u in fighters:
				if not seed.is_empty() and not _busy(u):
					u.cmd_attack(seed[0])
		var free: Array = men.duplicate()
		for i in 7:
			var cart: Array = r.tagged("cart_%d" % (i + 1))
			if cart.is_empty() or r.fired.has("load_%d" % (i + 1)):
				continue
			var at := r.area_rect("barn_%d" % (i + 1)).get_center()
			var best: Unit = _barn_of.get(i, null)
			if best == null or not is_instance_valid(best) or best.dead:
				var bd := INF
				for u in free:
					var d: float = u.position.distance_to(at)
					if d < bd:
						bd = d
						best = u
				_barn_of[i] = best
			if best:
				free.erase(best)
				_go(g, best, at)
		if not hw.is_empty():
			var h: Unit = hw[0]
			if r.obj.get("drawings", "") == "active":
				_go(g, h, r.area_rect("barn_1").get_center())
			elif r.obj.get("jakob_bye", "") == "active" and not r.tagged("jakob").is_empty():
				_go(g, h, r.tagged("jakob")[0].position)
		return
	# PART 2 / 3
	var carts: Array = r.tagged("convoy").filter(func(c): return c.team == r.team_index("families") and not c.dead)
	var taken: Array = r.tagged("taken").filter(func(c): return c.team != r.team_index("families") and not c.dead)
	var in3 := r.fired.has("part3")
	var hold := r.area_rect("brook_s").get_center()
	var i := 0
	for u in fighters:
		var anchor: Vector2
		if in3:
			anchor = hold
		elif not taken.is_empty() and i % 3 == 0:
			anchor = taken[0].position
		elif not carts.is_empty():
			anchor = carts[0 if blob else i % carts.size()].position
		else:
			anchor = hold
		i += 1
		if u.kind == "clock_soldier" and ShieldWall.can(u) and not u.shield_up and in3:
			ShieldWall.set_up(u, true)
		var f := _nearest_foe(g, anchor, gt, 6.0 * Defs.TILE)
		if f and not _busy(u):
			u.cmd_attack(f)
		elif f == null and u.position.distance_to(anchor) > 2.5 * Defs.TILE:
			_go(g, u, anchor + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
	var site: Array = r.tagged("turret").filter(func(b): return b is Building and not b.built)
	for w in winders:
		if not site.is_empty():
			if w.order != "build":
				w.cmd_build(site[0])
		elif not carts.is_empty() and w.position.distance_to(carts[0].position) > 3.0 * Defs.TILE:
			_go(g, w, carts[0].position)
		elif carts.is_empty() and w.position.distance_to(hold) > 3.0 * Defs.TILE:
			_go(g, w, hold)
	if not hw.is_empty():
		var h: Unit = hw[0]
		if r.obj.get("aboard", "") == "active":
			_go(g, h, r.area_rect("barges").get_center())
		else:
			var sc: Array = r.tagged("spring_cart")
			var to: Vector2 = sc[0].position + Vector2(-30, -30) if not sc.is_empty() else r.area_rect("landing").get_center()
			if in3:
				to = r.area_rect("barges").get_center() + Vector2(64, 0)
			if h.position.distance_to(to) > 2.0 * Defs.TILE:
				_go(g, h, to)


## The commissary's player: in Part 1 the column rides for the yard; from Part 2 the riders ride for the nearest cart
## (and stand round it), the musketeers and guns go for Hollweg and whatever guards him; once he is down, a man stands by.
func _play_commissary(g: Game, r: MissionRun) -> void:
	var ct := r.team_index("crown")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == ct and u.has_attack())
	var hw: Array = r.tagged("hollweg")
	if not r.fired.has("part2"):
		for u in men:
			_go(g, u, r.area_rect("yard").get_center(), true)
		return
	var carts: Array = r.tagged("carts").filter(func(c): return not c.dead and c.team != ct and c.team != r.team_index("seized"))
	for u in men:
		if u.kind == "cuirassier" and not carts.is_empty() and u != (r.tagged("rauch")[0] if not r.tagged("rauch").is_empty() else null):
			var best: Unit = null
			for c in carts:
				if best == null or u.position.distance_to(c.position) < u.position.distance_to(best.position):
					best = c
			var f := _nearest_foe(g, u.position, ct, 2.0 * Defs.TILE)
			if f and not _busy(u):
				u.cmd_attack(f)
			elif u.position.distance_to(best.position) > 1.2 * Defs.TILE:
				_go(g, u, best.position)
		elif not hw.is_empty():
			var h: Unit = hw[0]
			if h.hp <= h.max_hp * 0.3:
				_go(g, u, h.position)
			elif not _busy(u):
				var f := _nearest_foe(g, h.position, ct, 5.0 * Defs.TILE)
				if f:
					u.cmd_attack(f)
				else:
					u.cmd_attack(h)
