extends CampaignPilot
## The campaign pilot of d06_queen (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d06.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var lazy := false
var side := "brood"
var _spot := {}




func _init() -> void:
	sides = ["brood", "fazenda"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "fazenda":
		_play_fazenda(g, r)
	else:
		_play_brood(g, r)


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	if l.is_empty():
		return "-"
	var e = l[0]
	var st := ""
	if e is Unit and e.kind == "brood_mother":
		st = "s%d%s" % [BroodNew.stage(e) + 1, "R" if BroodNew.rooted(e) else ""]
	return "%d%s" % [int(e.hp), st]


func _n(g: Game, r: MissionRun, team: String) -> int:
	var t := r.team_index(team)
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind != "horse").size()


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _alive(u) -> bool:
	return u != null and is_instance_valid(u) and not u.dead


func _nearest_foe(g: Game, t: int, p: Vector2, reach: float, buildings := false) -> Entity:
	var best: Entity = null
	var bd := reach
	for e in g.units:
		if e.dead or e.off_field or not g.hostile(e.team, t) or e.untouchable() or e.kind == "horse":
			continue
		var d: float = e.position.distance_to(p)
		if d < bd:
			bd = d
			best = e
	if buildings:
		for b in g.buildings:
			if b.dead or b.ghost or not g.hostile(b.team, t) or b.untouchable():
				continue
			var d2: float = b.center().distance_to(p)
			if d2 < bd:
				bd = d2
				best = b
	return best


## The Brood's player.
func _play_brood(g: Game, r: MissionRun) -> void:
	var st := r.team_index("stock")
	var mom: Array = r.tagged("mother")
	if mom.is_empty():
		return
	var q: Unit = mom[0]
	var army: Array = g.units.filter(func(u): return not u.dead and u.team == st and u != q and not (u.kind in BroodNew.ROOTERS) and u.has_attack())
	if not r.fired.has("part2"):
		# PART 1: each young walks after the nearest keeper (inside his ring), and into the big pen once he is there
		if lazy:
			return
		var pen := r.area_rect("big_pen")
		for u in r.tagged("young"):
			if not _alive(u):
				continue
			if pen.has_point(u.position):
				continue
			var best: Unit = null
			for k in r.tagged("lure"):
				if _alive(k) and (best == null or k.position.distance_to(u.position) < best.position.distance_to(u.position)):
					best = k
			if best == null:
				continue
			if pen.grow(-32).has_point(best.position):
				_go(g, u, pen.get_center() + Vector2(float(u.get_instance_id() % 7) * 20.0 - 60.0, float(u.get_instance_id() % 5) * 16.0 - 32.0))
			elif best.position.distance_to(u.position) > 1.5 * Defs.TILE:
				_go(g, u, best.position)
		return
	# the Tyrant Sire rooted beside her again if he got up (his line: Raptors, and at her third stage the Brutes)
	for sire in r.tagged("tyrant_sire"):
		if r.fired.has("part3") and not BroodNew.rooted(sire) and sire.order != "nb_root" and BroodNew.rooted(q):
			for off in [Vector2(-180, -60), Vector2(180, 60), Vector2(0, 150), Vector2(-150, 90), Vector2(150, -90), Vector2(0, -160)]:
				var pp: Vector2 = q.position + off
				if BroodRoot.place_problem(g, sire.team, sire.kind, pp, sire, false, BroodRoot.scale_of(sire)) == "":
					BroodRoot.start_root(sire, pp)
					break
	# THE QUEEN: grow her once she is rooted in the big pen
	if r.fired.has("part3") and not r.fired.has("queen"):
		if BroodNew.rooted(q):
			BroodNew.grow(g, q)
		elif q.order != "nb_root":
			BroodRoot.start_root(q, q.position if r.area_rect("big_pen").has_point(q.position) else r.area_rect("mother_spot").get_center())
	if r.fired.has("fall"):
		var why := BroodNew.lay(g, q, "brute")
		if OS.get_cmdline_user_args().has("debug") and why != "" and int(g.clock) % 10 == 0:
			print("  brute: ", why, " sires=", r.tagged("tyrant_sire").map(func(u): return "%s %s" % [g.cell_of(u.position), BroodNew.rooted(u)]))
		# (a player saves the food for Brutes: a Raptor only with a Brute's food to spare)
		if army.size() < 30 and int(g.players[r.team_index("stock")]["gold"]) >= 260:
			BroodNew.lay(g, q, "raptor")
		# THE FALL: the Brutes at the palisade's north side, the rest after them on to the house
		var house: Array = r.tagged("big_house")
		# (the north side of the palisade: the way the Brutes come down from the big pen)
		var hr: Rect2 = r.area_rect("house")
		var gate := Vector2(hr.get_center().x, hr.position.y - 0.5 * Defs.TILE)
		var wall: Entity = null
		for w in r.tagged("palisade"):
			if wall == null or w.center().distance_to(gate) < wall.center().distance_to(gate):
				wall = w
		var breached: bool = r.fired.has("breach")
		# (in waves: four Brutes (the first wave three, after 70 s); a beaten wave gathers again)
		var brutes: int = army.filter(func(u): return u.kind == "brute").size()
		var ready: bool = brutes >= 4 or (brutes >= 3 and not _spot.has("wave") and g.clock > float(r.fired.get("fall", 0)) + 70.0)
		if ready:
			_spot["wave"] = true
		for u in army:
			if u.target != null and is_instance_valid(u.target) and not u.target.dead:
				continue
			var foe := _nearest_foe(g, st, u.position, 5.0 * Defs.TILE)
			if foe and (ready or foe.position.distance_to(r.area_rect("guns_spot").get_center()) > 14.0 * Defs.TILE):
				u.cmd_attack(foe)
			elif not ready:
				_go(g, u, r.area_rect("big_pen_s").get_center())       # (wait for the Brutes out of the guns' reach: 13 tiles)
			elif not breached and wall:
				u.cmd_attack(wall)
			else:
				_go(g, u, (house[0].center() if not house.is_empty() else gate), true)
		return
	# PART 2 / 3: the army keeps round her (her ring) and fights what comes in; the rival Mothers when near
	var foe_m: Entity = null
	for m in r.tagged("rival_mother"):
		if _alive(m) and m.position.distance_to(q.position) < 15.0 * Defs.TILE:
			foe_m = m
	# the Mothers fight: she gets up for a rival Mother near her, and goes back to root once it is over
	if foe_m and foe_m.position.distance_to(q.position) < 13.0 * Defs.TILE:
		if BroodNew.rooted(q):
			BroodNew.uproot(q, false)
		elif q.target != foe_m:
			q.cmd_attack(foe_m)
	elif not BroodNew.rooted(q) and q.order != "nb_root" and q.velocity.length() < 5.0 and not r.fired.has("part3"):
		BroodRoot.start_root(q, r.area_rect("mother_spot").get_center())
	for u in army:
		var foe := _nearest_foe(g, st, u.position, 9.0 * Defs.TILE)
		if foe_m and u.position.distance_to(q.position) < 11.0 * Defs.TILE:
			if u.target != foe_m:
				u.cmd_attack(foe_m)
		elif foe and foe.position.distance_to(q.position) < 11.0 * Defs.TILE:
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
		elif u.position.distance_to(q.position) > 6.0 * Defs.TILE:
			if not _spot.has(u):
				var a := float(_spot.size()) * 0.9
				_spot[u] = Vector2(cos(a), sin(a)) * (3.0 + float(_spot.size() % 3)) * Defs.TILE
			_go(g, u, q.position + _spot[u])
	# her eggs while the fight goes on
	if g.clock > float(r.fired.get("part2", 0)) + 5.0 and army.size() < 24:
		var why := BroodNew.lay(g, q, "raptor")
		if why != "" and OS.get_cmdline_user_args().has("debug") and int(g.clock) % 10 == 0:
			print("  raptor: ", why)


## The fazenda's player: the men and the guns go together pen by pen (the north pen, the big pen, the east pen),
## shoot what wakes, stand in the pen to burn it; then Lindqvist and Pieter to the canoes.
func _play_fazenda(g: Game, r: MissionRun) -> void:
	var ft := r.team_index("fazenda")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == ft and u.kind != "horse")
	if men.is_empty() or not r.fired.has("p2_f"):
		return
	var order := ["pen_2", "burn_big", "pen_3"]
	var done := {"pen_2": r.flags.has("burned_north"), "burn_big": r.flags.has("burned_big"), "pen_3": r.flags.has("burned_east")}
	var target := ""
	for a in order:
		if not done[a]:
			target = a
			break
	if target == "":
		for u in men:
			_go(g, u, r.area_rect("canoes").get_center())
		return
	var at := r.area_rect(target).get_center()
	for u in men:
		var foe := _nearest_foe(g, ft, u.position, (13.0 if u.kind == "cannon" else 7.0) * Defs.TILE)
		if foe and not (foe is Unit and foe.kind == "brood_mother"):
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
		else:
			_go(g, u, at + (Vector2(0, 3.0 * Defs.TILE) if u.kind == "cannon" else Vector2.ZERO))
