extends CampaignPilot
## The campaign pilot of d11_siege (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d11.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var _trained := 0
var _solos := 0           # (campaign-units-earlier: the band's solos played)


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
	var sites: Array = r.tagged("earthworks").filter(func(b): return not b.dead and not b.built)
	var pios: Array = r.tagged("pioneers").filter(func(u): return not u.dead and not u.off_field)
	var p3 := r.fired.has("part3")
	var fresh := str(r.flags.get("version", "")) == "fresh"
	var mouth := _mid(r, "mine_mouth")
	var i := 0
	for u in pios:
		if p3 and fresh and not r.fired.has("sap_said"):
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
	var j := 0
	for u in men:
		if u.kind == "labourer":
			continue
		var goal := bat_w if j % 3 != 0 else (bat_n if j % 2 == 0 else bat_s)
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
		var off := Vector2(cos(j * 1.3), sin(j * 1.3)) * (1.0 + float(j % 3)) * Defs.TILE
		_fight_or_go(g, u, t, goal + off, 9.0)
		j += 1
