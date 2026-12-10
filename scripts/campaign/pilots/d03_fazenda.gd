extends CampaignPilot
## The campaign pilot of d03_fazenda (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d03.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var lazy := false
var _groups := {}          # lure unit -> [creatures]
var _target := {}          # lure unit -> pen area
var _home := {}            # creature -> its spot in its pen
var _stage := 0


func _init() -> void:
	sides = ["stock", "commission"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "commission":
		_play_commission(g, r)
	else:
		_play_stock(g, r)


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _alive(u) -> bool:
	return u != null and is_instance_valid(u) and not u.dead


## The stock's groups: each lure (a keeper, Lindqvist) leads its share of the young to its pen; Lindqvist takes the
## Mother (and the Storm Sire) to the nest; Pieter is kept free for the decoy.
func _make_groups(g: Game, r: MissionRun) -> void:
	_groups = {}
	_target = {}
	var lures: Array = r.tagged("keeper").filter(func(u): return _alive(u))
	var lq: Array = r.tagged("lindqvist")
	var pens := ["pen_5", "pen_2", "pen_3", "pen_4", "pen_1"]
	for i in lures.size():
		_groups[lures[i]] = []
		_target[lures[i]] = pens[i % pens.size()]
	if not lq.is_empty():
		_groups[lq[0]] = r.tagged("mother").duplicate()
		_target[lq[0]] = "nest"
	var young: Array = r.tagged("young").filter(func(u): return _alive(u) and u.kind != "brood_mother" and u.kind != "pterodactyl")
	if r.fired.has("part2"):
		# (a game loaded during the search: every one stays where it lies, with the lure nearest it; nobody walks
		# across the island in front of the searchers)
		for l in lures:
			var best := "pen_5"
			for pn in pens:
				if r.area_rect(pn).get_center().distance_to(l.position) < r.area_rect(best).get_center().distance_to(l.position):
					best = pn
			_target[l] = best
		for u in young:
			var near: Unit = lq[0] if not lq.is_empty() else null
			for l in lures:
				if near == null or l.position.distance_to(u.position) < near.position.distance_to(u.position):
					near = l
			if near:
				_groups[near].append(u)
			_home[u] = u.position
		return
	var i := 0
	for u in young:
		if lures.is_empty():
			_groups[lq[0]].append(u)
		else:
			_groups[lures[i % lures.size()]].append(u)
		i += 1


func _spot(r: MissionRun, u: Unit, pen: String, k: int) -> Vector2:
	if not _home.has(u):
		var c := r.area_rect(pen).get_center()
		var a := float(k) * 2.1 + 0.5
		_home[u] = c + Vector2(cos(a), sin(a) * 0.7) * (4.3 + 0.8 * float(k % 2)) * Defs.TILE
	return _home[u]


func _play_stock(g: Game, r: MissionRun) -> void:
	if _groups.is_empty():
		_make_groups(g, r)
	var st := r.team_index("stock")
	var storm: Array = r.tagged("storm_sire").filter(func(u): return _alive(u))
	var lq: Array = r.tagged("lindqvist")
	var mother: Array = r.tagged("mother").filter(func(u): return _alive(u))
	if not storm.is_empty() and not lq.is_empty() and not (_groups[lq[0]] as Array).has(storm[0]):
		_groups[lq[0]].append(storm[0])
	# PART 3: the restless one
	var rest: Array = r.tagged("restless").filter(func(u): return _alive(u))
	if r.fired.has("restless") and not r.fired.has("restless_back") and not rest.is_empty() and not lazy:
		var ru: Unit = rest[0]
		var best: Unit = null
		for l in _groups:
			if _alive(l) and (best == null or l.position.distance_to(ru.position) < best.position.distance_to(ru.position)):
				best = l
		if best:
			if best.position.distance_to(ru.position) > 2.0 * Defs.TILE and not r.fired.has("restless_held"):
				_go(g, best, ru.position)
			elif r.fired.has("restless_held"):
				var to := r.area_rect(String(_target.get(best, "pen_5"))).get_center()
				if best.position.distance_to(ru.position) > 2.0 * Defs.TILE:
					_go(g, best, ru.position)
				else:
					_go(g, best, to)
					_go(g, ru, best.position)
			return
	var in2 := r.fired.has("part2")
	for l in _groups:
		if not _alive(l):
			continue
		var pen := String(_target[l])
		var at := r.area_rect(pen).get_center()
		var grp: Array = (_groups[l] as Array).filter(func(u): return _alive(u))
		# (Lindqvist's errand: the dinner, once his Mother is rooted)
		if l == (lq[0] if not lq.is_empty() else null) and r.obj.get("dinner", "") == "active" and not mother.is_empty() and BroodNew.rooted(mother[0]) \
				and (storm.is_empty() or BroodNew.rooted(storm[0])):
			_go(g, l, r.area_rect("house_door").get_center())
			continue
		if l == (lq[0] if not lq.is_empty() else null) and r.fired.has("dinner") and l.position.distance_to(at) > 3.0 * Defs.TILE:
			_go(g, l, at)
			continue
		var behind := false
		for u in grp:
			if u.position.distance_to(l.position) > 5.0 * Defs.TILE and not BroodNew.rooted(u):
				behind = true
		var there: bool = l.position.distance_to(at) < 2.5 * Defs.TILE
		if not there and not behind:
			_go(g, l, at)
		elif behind and l.velocity.length() > 5.0:
			l.cmd_stop()
		var k := 0
		for u in grp:
			k += 1
			if lazy and rest.has(u):
				continue          # (the lazy player leaves the restless one be)
			if u.kind == "brood_mother":
				if there and not BroodNew.rooted(u) and u.order != "nb_root" and u.position.distance_to(at) < 4.0 * Defs.TILE:
					BroodRoot.start_root(u, at + Vector2(0, -24))
				elif not BroodNew.rooted(u) and u.order != "nb_root" and u.position.distance_to(l.position) > 2.0 * Defs.TILE:
					_go(g, u, l.position)
				continue
			if u.kind == "pterodactyl":
				if not BroodNew.rooted(u) and u.order != "nb_root" and not mother.is_empty() and BroodNew.rooted(mother[0]):
					for off in [Vector2(130, 0), Vector2(-130, 0), Vector2(0, 110), Vector2(0, -110), Vector2(160, 60), Vector2(-160, 60), Vector2(110, -90)]:
						var pp: Vector2 = mother[0].position + off
						if BroodRoot.place_problem(g, u.team, u.kind, pp, u, false, BroodRoot.scale_of(u)) == "":
							BroodRoot.start_root(u, pp)
							break
				elif not BroodNew.rooted(u) and u.order != "nb_root" and u.position.distance_to(l.position) > 2.0 * Defs.TILE:
					_go(g, u, l.position)
				continue
			if there:
				var sp := _spot(r, u, pen, k)
				if u.position.distance_to(sp) > 1.0 * Defs.TILE and not (in2 and u.velocity.length() < 5.0 and u.position.distance_to(at) < 5.0 * Defs.TILE):
					_go(g, u, sp)
			elif u.position.distance_to(l.position) > 2.0 * Defs.TILE:
				_go(g, u, l.position)
	# the Hatchlings: laid as soon as she can; then they fly over the forest
	if not mother.is_empty() and r.obj.get("storm", "") == "active":
		BroodNew.lay(g, mother[0], "hatchlings")
	# Pieter: the decoy at the chapel
	var pt: Array = r.tagged("pieter").filter(func(u): return _alive(u))
	if not pt.is_empty() and r.obj.get("decoy", "") == "active":
		_go(g, pt[0], r.area_rect("chapel").get_center())


## The commission's player: the three parties walk the deep pens in turn; Valadares and the riders with the middle one;
## whatever is found and awake is shot.
func _play_commission(g: Game, r: MissionRun) -> void:
	var ct := r.team_index("commission")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == ct and u.has_attack())
	if men.is_empty():
		return
	var pens := ["pen_5", "pen_1", "pen_2", "pen_6", "pen_3", "pen_4"]
	_stage = int(g.clock / 40.0)
	var i := 0
	for u in men:
		var grp := i % 3
		i += 1
		var pen: String = pens[(_stage + grp * 2) % pens.size()]
		var target: Unit = null
		for e in g.units:
			if e.dead or e.team == ct or not g.hostile(e.team, ct) or e.untouchable() or e.kind == "horse":
				continue
			if e.position.distance_to(u.position) < 9.0 * Defs.TILE:
				target = e
				break
		if target and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(target)
		elif target == null:
			_go(g, u, r.area_rect(pen).get_center(), true)
