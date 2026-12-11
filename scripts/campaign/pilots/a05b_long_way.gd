extends CampaignPilot
## The campaign pilot of a05b_long_way (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). tools/sim_campaign_a05b.gd drives it too (one
## copy). The play is a05_specimens' pilot's, plus THE RUNNER: one porter (else a hired gun) goes ahead from the start
## to each village's square in turn and stands there until the village has answered, then rejoins the carts.
## think() is called every `every` seconds of match time.

var until := 1500.0
var _bed := 0
var _beds: Array = []
var _runner: Unit = null
var ask := true             # (the sim's "noask": nobody goes ahead to the villages)


func _init() -> void:
	sides = ["expedition", "creatures"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	var et := r.team_index("expedition")
	var ct := r.team_index("creatures")
	if side_of(r) == "creatures":
		_play_creatures(g, r, et, ct)
	else:
		_play_expedition(g, r, et, ct)


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _men(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind in ["musketeer", "labourer"])


func _nearest_foe(g: Game, p: Vector2, sides: Array, reach: float, r: MissionRun) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.kind == "horse" or f.spared or f.has_meta("mission_asleep") or f.kind == "brood_egg" or not sides.has(r.side_of_team(f.team)):
			continue
		var d := p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


func _go(g: Game, u: Unit, p: Vector2) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, false)


## The expedition's player: Lindqvist to the egg bed alone (the men wait at the camp: far from the nest), then the men
## to each bed of young in turn until it is caged; on the trail the guns keep round the carts and fight what comes at
## them, the porters mend a hurt cart, Lindqvist walks behind the carts; at the river he goes onto the quay once the
## carts are in (or the canoes are about to leave).
func _play_expedition(g: Game, r: MissionRun, et: int, ct: int) -> void:
	var lq: Array = r.tagged("lindqvist")
	if lq.is_empty():
		return
	var doc: Unit = lq[0]
	var guns: Array = r.tagged("guns") + r.tagged("nazare")      # (the FRESH version's two Nazaré hunters escort too)
	var porters: Array = r.tagged("porters") + r.tagged("pieter")
	_run_ahead(g, r)
	if _runner != null:
		porters.erase(_runner)
		guns.erase(_runner)
	if _beds.is_empty():
		for w in ["w", "m", "e"]:
			if not r.tagged("young_" + w).is_empty():
				_beds.append(w)
	if not r.fired.has("part2"):
		# PART 1
		if not r.fired.has("eggs_taken"):
			var bed := r.area_rect("egg_bed").get_center()
			if doc.position.distance_to(bed) > 40.0:
				_go(g, doc, bed)
		else:
			_go(g, doc, r.area_rect("camp").get_center())
		while _bed < _beds.size() and r.fired.has("load_" + String(_beds[_bed])):
			_bed += 1
		if _bed < _beds.size():
			var at := r.area_rect("young_" + String(_beds[_bed])).get_center()
			for u in guns.slice(0, 3):
				_go(g, u, at)
		return
	# PART 2 / 3: the carts
	var carts: Array = r.tagged("carts")
	var loaded_or_gone := carts.is_empty() or r.cond({"cargo": {"tag": "carts", "below": 1}})
	var i := 0
	for u in guns:
		if carts.is_empty():
			_go(g, u, r.area_rect("quay").get_center())
			continue
		var c: Unit = carts[i % carts.size()]
		i += 1
		var f := _nearest_foe(g, c.position, ["creatures"], 7.0 * Defs.TILE, r)
		if f and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(f)
		elif f == null and u.position.distance_to(c.position) > 3.0 * Defs.TILE:
			_go(g, u, c.position + Vector2(randf_range(-50, 50), randf_range(-50, 50)))
	for u in porters:
		var hurt: Unit = null
		for c in carts:
			if c.hp < c.max_hp * 0.8 and (hurt == null or c.hp < hurt.hp):
				hurt = c
		if hurt and u.kind == "labourer" and u.order != "repair":
			u.cmd_repair(hurt)
		elif hurt == null and not carts.is_empty() and u.position.distance_to(carts[0].position) > 3.0 * Defs.TILE:
			_go(g, u, carts[0].position)
	var quay := r.area_rect("quay").get_center()
	if r.fired.has("part3") and (loaded_or_gone or r.fired.has("room_full") or r.cond({"clock_left": {"name": "canoes", "below": 40.0}})):
		_go(g, doc, quay)
	elif not carts.is_empty():
		var back: Unit = carts[carts.size() - 1]
		if doc.position.distance_to(back.position) > 2.5 * Defs.TILE:
			_go(g, doc, back.position)


## The creatures' player: asleep in Part 1 (GROW the Mother if she is rooted); from Part 2 every hunter and the Sire at
## the nearest cart with a cage (the nearest of the men when they are in the way).
func _play_creatures(g: Game, r: MissionRun, et: int, ct: int) -> void:
	var q: Array = r.tagged("mother")
	if not q.is_empty() and BroodNew.grow_problem(g, q[0]) == "":
		BroodNew.grow(g, q[0])
	if not r.fired.has("part2_go"):
		return
	var targets: Array = r.tagged("carts").filter(func(c): return c.has_meta("cage_cargo"))
	for u in g.units:
		if u.dead or u.team != ct or u.has_meta("mission_asleep") or u.has_meta("mission_caged") or u.kind in ["brood_mother", "grub", "rootmaw", "mound_turtle", "brood_egg", "food_pile"]:
			continue
		var best: Unit = null
		for c in targets:
			if best == null or u.position.distance_to(c.position) < u.position.distance_to(best.position):
				best = c
		if best == null:
			best = _nearest_foe(g, u.position, ["expedition"], 60.0 * Defs.TILE, r)
		var near := _nearest_foe(g, u.position, ["expedition"], 2.0 * Defs.TILE, r)
		if near and near.kind == "musketeer":
			best = near
		if best and (u.target == null or not is_instance_valid(u.target) or u.target.dead or u.target != best):
			u.cmd_attack(best)


## THE RUNNER: the next village not yet answered (asked, refused, or reached by the carts); "" when none is left.
func _next_square(r: MissionRun) -> String:
	for i in [1, 2, 3]:
		if r.fired.has("ask%d" % i) or r.fired.has("arrive%d" % i) or (i == 3 and r.fired.has("ask3_no")) or (i == 1 and r.fired.has("kin1")):
			continue
		return "sq%d" % i
	return ""


func _run_ahead(g: Game, r: MissionRun) -> void:
	if not ask:
		return
	if _runner != null and (not is_instance_valid(_runner) or _runner.dead):
		_runner = null
	var sq := _next_square(r)
	if sq == "":
		_runner = null      # (done: back with the others, who take it in as one of theirs)
		return
	if _runner == null:
		var pool: Array = r.tagged("porters")
		if pool.is_empty():
			pool = r.tagged("guns")
		if pool.is_empty():
			return
		_runner = pool[pool.size() - 1]
	var c := r.area_rect(sq).get_center()
	if _runner.position.distance_to(c) > 20.0:
		_go(g, _runner, c)
