extends CampaignPilot
## The campaign pilot of d11_siege (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d11.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var _trained := 0
var _solos := 0
var _bat := "bat_w"       # (pilot-fixes) GROWN, Part 2: the battery the whole army stands at           # (campaign-units-earlier: the band's solos played)


func _init() -> void:
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r)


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
	if u.kind == "powder_wagon" or u.kind == "missionary" or u.kind == "labourer" or MarchingBand.is_musician(u):   # (the band: never in the fight)
		if u.position.distance_to(p) > 2.0 * Defs.TILE:
			_go(g, u, p)
		return
	var foe := _nearest_foe(g, t, u.position, reach * Defs.TILE)
	if foe:
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			u.cmd_attack(foe)
	elif u.position.distance_to(p) > 2.5 * Defs.TILE:
		_go(g, u, p, true)


## The column's player.
func _play(g: Game, r: MissionRun) -> void:
	var t := r.team_index("column")
	var men: Array = _team(g, r, "column")
	if men.is_empty():
		return
	# the Armoury: the charges, then the quadrant; the Barracks: Musketeers with what is left over
	for b in r.tagged("c_armoury"):
		if b.dead:
			continue
		for k in ["charges", "quadrant"]:
			if not g.has_tech(t, k) and not g.researching(t, k):
				g.start_research(b, k)
	if int(g.players[t]["gold"]) >= 150 and _trained < 16:
		for b in r.tagged("c_barracks"):
			if not b.dead and g.train(b, "musketeer") == "":
				_trained += 1
	# (pilot-fixes) THE OWLS FIRST: the bomber owls of the great sortie (g4) go for the siege park's magazine; and the
	# diggers under the camp (GROWN) are shot before their mine goes up under the park
	var on_owls := shoot_owls(g, t, men, 14.0)
	var dig: Array = r.tagged("diggers").filter(func(u): return not u.dead and not u.off_field and g.hostile(u.team, t))
	if not dig.is_empty() and not r.fired.has("dig_up"):
		var pn := _mid(r, "park_near")
		var free := men.filter(func(u): return not on_owls.has(u) and u.kind in ["musketeer", "dragoon", "cuirassier", "musketeer_armoured"] and u.position.distance_to(pn) < 16.0 * Defs.TILE)
		free.sort_custom(func(a, b): return a.position.distance_to(pn) < b.position.distance_to(pn))
		for u in free.slice(0, 10):
			on_owls.append(u)
			dig.sort_custom(func(a, b): return a.position.distance_to(u.position) < b.position.distance_to(u.position))
			if u.target != dig[0]:
				u.cmd_attack(dig[0])
	men = men.filter(func(u): return not on_owls.has(u))
	var sites: Array = r.tagged("earthworks").filter(func(b): return not b.dead and not b.built)
	var pios: Array = r.tagged("pioneers").filter(func(u): return not u.dead and not u.off_field)
	var p3 := r.fired.has("part3")
	var fresh := str(r.flags.get("version", "")) == "fresh"
	var mouth := _mid(r, "mine_mouth")
	var i := 0
	# (pilot-fixes) GROWN: the pioneers mend the siege park's magazine (the diggers' mine takes ~220 off it, then the
	# sortie's Pendulums chew it): a player's first thought, and the pilot never did it
	var park_hurt: Array = r.tagged("park").filter(func(b): return not b.dead and b.hp < b.max_hp - 1.0)
	for u in pios:
		if p3 and not fresh and not park_hurt.is_empty():
			if u.order != "repair" or u.order_target != park_hurt[0]:
				u.cmd_repair(park_hurt[0])
		elif p3 and fresh and not r.fired.has("sap_said"):
			_go(g, u, mouth + Vector2((i % 2) * 20 - 10, 0))
		elif not sites.is_empty() and not p3:
			var s: Building = sites[i % sites.size()]
			if u.target != s:
				u.cmd_build(s)
		elif u.position.distance_to(_mid(r, "camp_mid")) > 3 * Defs.TILE:
			_go(g, u, _mid(r, "camp_mid"))
		i += 1
	# the army: the west battery (two thirds) and the north; Part 3: the mine's mouth (FRESH) or the camp (GROWN)
	var bat_w := _mid(r, "bat_w") + Vector2(-2 * Defs.TILE, 0)
	var bat_n := _mid(r, "bat_n") + Vector2(-2 * Defs.TILE, 0)
	var bat_s := _mid(r, "bat_s") + Vector2(-2 * Defs.TILE, 0)
	if p3 and not fresh:
		_hold_park(g, r, t, men)
		return
	# (pilot-fixes) GROWN, THE SORTIES: one body, not three. Split two thirds / a sixth / a sixth, the small parties at the
	# north and south batteries were run over by their sorties and the west one bombed by the six owls of the first: the
	# army fell from ~37 to ~15 before the great sortie, which then took the park. The whole army stands at one battery:
	# the west one, or the one with clearly more of the city's men at it.
	var one_body := not fresh and r.fired.has("part2") and not p3
	if one_body:
		var cnt := {}
		for k in ["bat_w", "bat_n", "bat_s"]:
			var c := _mid(r, k)
			cnt[k] = g.units.filter(func(e): return not e.dead and not e.off_field and g.hostile(e.team, t) and not e.is_air() and e.position.distance_to(c) < 12.0 * Defs.TILE).size()
		for k in cnt:
			if int(cnt[k]) >= int(cnt[_bat]) + 3 or (int(cnt[_bat]) == 0 and int(cnt[k]) >= 2):
				_bat = k
	var focus: Entity = null
	var pend: Entity = null
	if one_body:
		var body := men.filter(func(u): return u.kind in ["musketeer", "musketeer_armoured", "dragoon", "cuirassier", "cannon", "mortar"])
		if not body.is_empty():
			var c := Vector2.ZERO
			for u in body:
				c += u.position
			c /= body.size()
			focus = _nearest_foe(g, t, c, 10.0 * Defs.TILE)
			var ps: Array = g.units.filter(func(e): return not e.dead and not e.off_field and e.kind == "pendulum" and g.hostile(e.team, t) and e.position.distance_to(c) < 13.0 * Defs.TILE)
			if not ps.is_empty():
				pend = ps[0]
	var j := 0
	for u in men:
		if u.kind == "labourer":
			continue
		var goal := bat_w if j % 3 != 0 else (bat_n if j % 2 == 0 else bat_s)
		if one_body:
			goal = _mid(r, _bat) + Vector2(-2 * Defs.TILE, 0)
		if u.kind == "missionary" or u.kind == "dismounted":
			goal = _mid(r, "camp_mid")
		elif MarchingBand.is_musician(u):
			# THE BAND (campaign-units-earlier): together just behind the west battery (Part 3 behind the army), and a SOLO
			# each when the city's machines come within 8 tiles
			goal = (bat_w + Vector2(-3 * Defs.TILE, 0)) if not p3 else (_mid(r, "camp_mid") + Vector2(3 * Defs.TILE, 0))
			if _nearest_foe(g, t, u.position, 8.0 * Defs.TILE) != null and MarchingBand.solo_problem(u) == "":
				MarchingBand.solo(u)
				_solos += 1
			_fight_or_go(g, u, t, goal + Vector2(0, (j % 3) * 16 - 16), 0.0)
			j += 1
			continue
		elif p3 and fresh and not r.fired.has("spring_down"):
			goal = mouth + Vector2(4 * Defs.TILE, 2 * Defs.TILE)
		elif p3 and not fresh:
			goal = _mid(r, "park_near") if j % 3 == 0 and not r.fired.has("dig_up") else _mid(r, "camp_mid") + Vector2(6 * Defs.TILE, 0)
		var off := _spread(j)
		if one_body and focus != null and u.kind != "powder_wagon" and u.position.distance_to(focus.position) < 11.0 * Defs.TILE:
			# (one body, one target: the enemy nearest the body's middle; a cannon takes a Pendulum first)
			var tg: Entity = pend if (u.kind == "cannon" and pend != null) else focus
			if u.target != tg:
				u.cmd_attack(tg)
			j += 1
			continue
		_fight_or_go(g, u, t, goal + off, 9.0)
		j += 1


## (pilot-fixes) GROWN, THE GREAT SORTIE. Measured in watched runs from an empty campaign (docs/campaign_pilot_fixes.md):
## - THE PENDULUMS FIRST: with its building bonus a Pendulum chews the park's magazine 15 a blow: every musket and rider
##   shoots the Pendulum nearest the park while one is within 15 tiles of it (then the Serpent);
## - OUR GUNS NEVER SHELL BESIDE THE PARK: the pilot's attack orders made the mortars fire on sortie men standing at the
##   magazine and their shells (~220 on a building) finished it: a gun only takes a target 6+ tiles from the park and is
##   stopped when its target walks up to it;
## - the men otherwise as before: a third at the park, the rest east of the camp's middle (one tight body by the park
##   was worse: the Pendulums' sweep and the owls' bombs fall on groups).
func _hold_park(g: Game, r: MissionRun, t: int, men: Array) -> void:
	var T := float(Defs.TILE)
	var park: Array = r.tagged("park").filter(func(b): return not b.dead)
	var pc: Vector2 = park[0].center() if not park.is_empty() else _mid(r, "park_near")
	var pends: Array = g.units.filter(func(e): return not e.dead and not e.off_field and g.hostile(e.team, t) and e.kind in ["pendulum", "brass_serpent"] and e.position.distance_to(pc) < 15.0 * T)
	pends.sort_custom(func(a, b): return (0.0 if a.kind == "pendulum" else 100000.0) + a.position.distance_to(pc) < (0.0 if b.kind == "pendulum" else 100000.0) + b.position.distance_to(pc))
	var j := 0
	for u in men:
		if u.kind == "labourer":
			continue
		if u.kind in ["cannon", "mortar"]:
			_park_gun(g, r, t, u, pc)
			continue
		var goal := _mid(r, "park_near") if j % 3 == 0 and not r.fired.has("dig_up") else _mid(r, "camp_mid") + Vector2(6 * T, 0)
		if u.kind == "missionary" or u.kind == "dismounted":
			goal = _mid(r, "camp_mid")
		elif MarchingBand.is_musician(u):
			goal = _mid(r, "camp_mid") + Vector2(3 * T, 0)
			if _nearest_foe(g, t, u.position, 8.0 * T) != null and MarchingBand.solo_problem(u) == "":
				MarchingBand.solo(u)
				_solos += 1
			_fight_or_go(g, u, t, goal + Vector2(0, (j % 3) * 16 - 16), 0.0)
			j += 1
			continue
		elif not pends.is_empty() and u.kind in ["musketeer", "musketeer_armoured", "dragoon", "cuirassier"]:
			if u.target != pends[0]:
				u.cmd_attack(pends[0])
			j += 1
			continue
		var off := _spread(j)
		_fight_or_go(g, u, t, goal + off, 9.0)
		j += 1


func _park_gun(g: Game, r: MissionRun, t: int, u: Unit, pc: Vector2) -> void:
	var T := float(Defs.TILE)
	var spot := _mid(r, "camp_mid") + Vector2(2.0 * T, float(u.get_instance_id() % 5 - 2) * 1.5 * T)
	# (a cannon's round shot may take a Pendulum anywhere: it flies on through it, not into the park's walls)
	var big: bool = u.kind == "cannon" and u.target is Unit and u.target.kind == "pendulum"
	if not big and u.target != null and is_instance_valid(u.target) and not u.target.dead and u.target.position.distance_to(pc) < 6.0 * T:
		u.cmd_stop()
	if u.tesla_mode == "packed" and u.position.distance_to(spot) > 2.0 * T and _nearest_foe(g, t, u.position, 10.0 * T) == null:
		_go(g, u, spot)
		return
	var best: Entity = null
	var bd := 13.0 * T
	for e in g.units:
		if e.dead or e.off_field or not g.hostile(e.team, t) or e.untouchable() or e.kind == "horse":
			continue
		if e.position.distance_to(pc) < 6.0 * T and not (u.kind == "cannon" and e.kind == "pendulum"):
			continue
		var d: float = e.position.distance_to(u.position) * (0.5 if e.kind == "pendulum" and u.kind == "cannon" else 1.0)
		if d < bd:
			bd = d
			best = e
	if best and (u.target == null or not is_instance_valid(u.target) or u.target.dead or (best.kind == "pendulum" and u.target != best)):
		u.cmd_attack(best)


## (pilot-fixes) A man's place round his post: a grid two tiles apart. The bomber owls (six in the first sortie) drop
## their weight on any three men within 46 px of one another; the old spiral packed them one tile apart.
func _spread(j: int) -> Vector2:
	var k := j / 3      # (the posts take every third man in turn)
	return Vector2(float(k % 4) - 1.5, float((k / 4) % 4) - 1.5) * 2.0 * Defs.TILE
