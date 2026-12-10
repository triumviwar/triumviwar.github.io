extends CampaignPilot
## The campaign pilot of e01_brazil (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_e01.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var mode := "careful"
var _trained := 0
var _late_until := -1.0


func _init() -> void:
	sides = ["column", "fire"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "fire":
		_play_fire(g, r)
	else:
		_play(g, r)


func _alive(r: MissionRun, tag: String) -> int:
	return r.tagged(tag).filter(func(e): return not e.dead and not e.off_field).size()


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag).filter(func(e): return not e.dead)
	return "-" if l.is_empty() else "%d" % int(l[0].hp)


func _team(g: Game, r: MissionRun, team: String) -> Array:
	var t := r.team_index(team)
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind != "horse" and not u.off_field)


func _team_hp(g: Game, r: MissionRun, team: String) -> int:
	var s := 0.0
	for u in _team(g, r, team):
		s += u.hp
	return int(s)


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _mid(r: MissionRun, area: String) -> Vector2:
	return r.area_rect(area).get_center()


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _nearest_foe(g: Game, t: int, p: Vector2, reach: float) -> Entity:
	var best: Entity = null
	var bd := reach
	for e in g.units:
		if e.dead or e.off_field or not g.hostile(e.team, t) or e.untouchable() or e.kind == "horse":
			continue
		var d: float = e.position.distance_to(p)
		if d < bd:
			bd = d
			best = e
	return best


func _fight_or_go(g: Game, u: Unit, t: int, p: Vector2, reach := 7.0) -> void:
	if u.kind == "powder_wagon" or u.kind == "band" or u.kind == "dismounted":
		if u.position.distance_to(p) > 2.0 * Defs.TILE:
			_go(g, u, p)
		return
	# (a line: it fights what comes near its place, it does not run after it across the ford)
	var foe := _nearest_foe(g, t, p, reach * Defs.TILE)
	if foe and u.position.distance_to(p) < (reach + 2.0) * Defs.TILE:
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			u.cmd_attack(foe)
	elif u.position.distance_to(p) > 2.5 * Defs.TILE:
		_go(g, u, p, true)


## The middle of a group still on the road (INF when it is gone or aboard).
func _group_at(r: MissionRun, g: String) -> Vector2:
	var us: Array = r.tagged(g).filter(func(e): return not e.dead and not e.off_field)
	if us.is_empty():
		return Vector2.INF
	var s := Vector2.ZERO
	for u in us:
		s += u.position
	return s / us.size()


## The group farthest from the ships (still walking), its middle.
func _laggard(r: MissionRun) -> Vector2:
	var quay := _mid(r, "quay")
	var best := Vector2.INF
	var bd := -1.0
	for gr in ["g1", "g2", "g3"]:
		var c := _group_at(r, gr)
		if c == Vector2.INF or r.area_rect("port").has_point(c):
			continue
		var d := c.distance_to(quay)
		if d > bd:
			bd = d
			best = c
	return best


## The army of Brazil's player.
func _play(g: Game, r: MissionRun) -> void:
	var t := r.team_index("column")
	var men: Array = _team(g, r, "column")
	if men.is_empty():
		return
	var p2 := r.fired.has("part2")
	var p3 := r.fired.has("part3")
	if p2 and mode == "late" and _late_until < 0.0:
		_late_until = g.clock + 60.0
	var hold := (not p2) or (mode == "late" and g.clock < _late_until)
	# the harbour's Barracks: Musketeers with the treasury
	if p3 and int(g.players[t]["gold"]) >= 150 and _trained < 12:
		for b in r.tagged("port_barracks"):
			if not b.dead and g.train(b, "musketeer") == "":
				_trained += 1
	var lag := _laggard(r)
	var j := 0
	for u in men:
		var goal: Vector2
		if hold:
			goal = _mid(r, "ford_hold")
		elif p3 or lag == Vector2.INF:
			goal = _mid(r, "bluff_front") if j % 3 != 0 else _mid(r, "bluff_mid")
		else:
			goal = lag
		if u.kind == "band":
			if mode == "late":
				continue
			if not hold and lag != Vector2.INF:
				_go(g, u, lag)
			elif u.position.distance_to(goal) > 3 * Defs.TILE:
				_go(g, u, goal)
			continue
		var amb: Array = r.tagged("ambush").filter(func(e): return not e.dead)
		if p2 and not p3 and not hold and not amb.is_empty() and (j % 3 != 0 or u.kind == "dragoon"):
			goal = amb[0].position
		if u.kind == "cannon" and p3:
			goal = _mid(r, "guns_1") if j % 2 == 0 else _mid(r, "guns_2")
		var off := Vector2(cos(j * 1.3), sin(j * 1.3)) * (1.0 + float(j % 3)) * Defs.TILE
		_fight_or_go(g, u, t, goal + off, 8.0)
		j += 1


## The fire played: everything at the people (or the ford while the front holds).
func _play_fire(g: Game, r: MissionRun) -> void:
	var t := r.team_index("fire")
	var lag := _laggard(r)
	for u in _team(g, r, "fire"):
		# a sensible fire player: the outposts' families while they are over the ford, then gather out of the guns'
		# reach and wait for the front to break; then the people
		var goal := _mid(r, "ford_far") if g.clock < 75.0 else _mid(r, "ford_far").lerp(_mid(r, "edge"), 0.4)
		if r.fired.has("part2"):
			goal = lag if lag != Vector2.INF else _mid(r, "bluff_mid")
		var foe := _nearest_foe(g, t, u.position, 6.0 * Defs.TILE)
		if foe:
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
		elif u.position.distance_to(goal) > 2.5 * Defs.TILE:
			_go(g, u, goal, true)
