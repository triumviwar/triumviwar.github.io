extends CampaignPilot
## The campaign pilot of d09_crossroads (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d09.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

const ROAD := [Vector2i(146, 47), Vector2i(136, 45), Vector2i(128, 43), Vector2i(120, 46), Vector2i(112, 51), Vector2i(104, 55),
	Vector2i(96, 57), Vector2i(88, 53), Vector2i(76, 50), Vector2i(62, 49), Vector2i(54, 48)]


var _wp := 0
var _trained := 0


func _init() -> void:
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r)


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	return "-" if l.is_empty() else "%d" % int(l[0].hp)


func _army(g: Game, r: MissionRun) -> Array:
	var t := r.team_index("army")
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind != "horse")


func _army_hp(g: Game, r: MissionRun) -> int:
	var s := 0.0
	for u in _army(g, r):
		s += u.hp
	return int(s)


func _n(g: Game, r: MissionRun, team: String) -> int:
	var t := r.team_index(team)
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind != "horse").size()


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
	if u.kind == "powder_wagon" or u.kind == "missionary" or u.kind == "band":      # (the Drummer: never in the fight)
		if u.position.distance_to(p) > 2.0 * Defs.TILE:
			_go(g, u, p)
		return
	var foe := _nearest_foe(g, t, u.position, reach * Defs.TILE)
	if foe:
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			u.cmd_attack(foe)
	elif u.position.distance_to(p) > 2.5 * Defs.TILE:
		_go(g, u, p, true)


func _cell(g: Game, c: Vector2i) -> Vector2:
	return g.cell_center(c)


## THE OWLS FIRST (pilot-fixes, docs/campaign_pilot_fixes.md): the Ticking Owl is a bomber now (clockwork-rework): it
## drops its weight on the nearest building, so over the fort it bombs the magazine (600 hp, ~95 a bomb) and the mission
## was lost at ~1:57. Every musket and gun within reach of an owl shoots it before anything else.
func _owls(g: Game, r: MissionRun, at: int, men: Array) -> Array:
	var owls: Array = g.units.filter(func(u): return not u.dead and u.kind == Defs.OWL and g.hostile(u.team, at))
	var busy: Array = []
	if owls.is_empty():
		return busy
	for o in owls:
		var near := men.filter(func(u): return u.kind in ["musketeer", "dragoon", "cannon", "dismounted"] and not busy.has(u) and u.position.distance_to(o.position) < 12.0 * Defs.TILE)
		near.sort_custom(func(a, b): return a.position.distance_to(o.position) < b.position.distance_to(o.position))
		for u in near.slice(0, 8):
			busy.append(u)
			if u.kind == "cannon":
				u.set_canister(true)
			if u.target != o:
				u.cmd_attack(o)
	return busy


## The army's player.
func _play(g: Game, r: MissionRun) -> void:
	var at := r.team_index("army")
	var men: Array = _army(g, r)
	if men.is_empty():
		return
	var on_owls := _owls(g, r, at, men)
	men = men.filter(func(u): return not on_owls.has(u))
	var sum := Vector2.ZERO
	for u in men:
		sum += u.position
	var mid := sum / float(men.size())
	if not r.fired.has("part2"):
		# PART 1: march the road as one body; the next waypoint once the body's middle is near the current one
		var wp: Vector2 = _cell(g, ROAD[mini(_wp, ROAD.size() - 1)])
		if _wp < ROAD.size() - 1 and mid.distance_to(wp) < 5.0 * Defs.TILE:
			_wp += 1
			wp = _cell(g, ROAD[_wp])
		# (the column's people follow Tomasz: he walks with the body; the slowest (guns, wagons) set the pace)
		var slow := mid.lerp(wp, 0.35)
		var i := 0
		for u in men:
			var goal := wp
			if u.kind in ["cannon", "mortar", "powder_wagon", "missionary"]:
				goal = slow
			if u.kind == "band" and not r.tagged("tomasz").is_empty():
				goal = r.tagged("tomasz")[0].position      # (THE DRUMMER walks beside the people: they follow Tomasz)
			var off := Vector2(cos(i * 1.7), sin(i * 1.7)) * (1.5 + float(i % 3)) * Defs.TILE
			_fight_or_go(g, u, at, goal + off, 8.0)
			i += 1
		return
	# PART 2 and the NIGHT: split between the gates; the night: everyone at the gate it comes to
	var gate_n := _mid(r, "north_in") + Vector2(0, -2 * Defs.TILE)
	var gate_s := _mid(r, "south_in") + Vector2(0, 2 * Defs.TILE)
	var night_gate := Vector2.INF
	if r.fired.has("night"):
		night_gate = gate_n if str(r.flags.get("first", "")) == "clockwork" else gate_s
		# the pay chest: Guardsmen at the fort's Barracks
		if int(g.players[at]["gold"]) >= 120 and _trained < 8:
			for b in r.tagged("f_barracks"):
				if g.train(b, "musketeer") == "":
					_trained += 1
	var i := 0
	for u in men:
		var goal: Vector2 = night_gate if night_gate != Vector2.INF else (gate_n if i % 2 == 0 else gate_s)
		if u.kind == "powder_wagon" or u.kind == "missionary" or u.kind == "band":      # (the Drummer: never in the fight)
			goal = _mid(r, "fort_mid")
		var off := Vector2(cos(i * 1.3), sin(i * 1.3)) * (1.0 + float(i % 3)) * Defs.TILE
		_fight_or_go(g, u, at, goal + off, 9.0)
		i += 1
