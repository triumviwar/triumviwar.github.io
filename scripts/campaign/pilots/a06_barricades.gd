extends CampaignPilot
## The campaign pilot of a06_barricades (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_a06.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var diff := "normal"


func _init() -> void:
	every = 1.0


## One look (the sim's own: the same call every 1.0 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("army"), r.team_index("assembly"))


func _friends_near(g: Game, t: int, p: Vector2, d: float) -> int:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind != "horse" and u.position.distance_to(p) < d).size()


func _of(g: Game, t: int, kinds: Array) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind in kinds)


func _idle(u: Unit) -> bool:
	return (u.target == null or not is_instance_valid(u.target) or u.target.dead) and u.velocity.length() < 5.0


func _nearest_foe(g: Game, p: Vector2, t: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.team != t or f.kind == "horse" or f.spared:
			continue
		var d := p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


## Soldiers: fight what comes within reach, else go to `home` (spread round it). With no reach (the heroes, the wagon):
## a plain move, never an attack-move into a fight.
func _hold(g: Game, us: Array, at: int, home: Vector2, reach := 230.0, spread := 60.0) -> void:
	for i in us.size():
		var u: Unit = us[i]
		var foe := _nearest_foe(g, u.position, at, reach)
		if foe:
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
			continue
		var spot := home + Vector2(((i % 5) - 2) * spread * 0.5, ((i / 5) % 4 - 1.5) * spread * 0.5)
		if u.position.distance_to(spot) > spread and (_idle(u) or (reach <= 0.0 and u.order == "amove")):
			g.group_move([u], spot, reach > 0.0)


## The muskets as one body: they march together (an attack-move, the slowest's pace) to `goal`; whoever has a foe in
## reach fights it.
func _body(g: Game, us: Array, at: int, goal: Vector2, reach: float) -> void:
	if us.is_empty():
		return
	var c := Vector2.ZERO
	for u in us:
		c += u.position
	c /= us.size()
	var fighting := us.filter(func(u): return _nearest_foe(g, u.position, at, reach) != null)
	for u in fighting:
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			u.cmd_attack(_nearest_foe(g, u.position, at, reach))
	if fighting.size() * 3 >= us.size():
		return          # (a third of them at it: the rest close up and join)
	var idle := us.filter(func(u): return _idle(u) or u.order == "move")
	if c.distance_to(goal) > 90.0 and not idle.is_empty():
		g.group_move(idle, goal, true)


## A gun: to its spot (packed), set up there, then its target (or canister on whoever closes in).
func _gun(g: Game, u: Unit, at: int, spot: Vector2, tgt: Entity) -> void:
	var near := _nearest_foe(g, u.position, at, 170.0)
	if u.kind == "cannon":
		u.set_canister(near != null)
	if u.position.distance_to(spot) > 48.0 and near == null:
		if _idle(u) or u.order != "move":
			g.group_move([u], spot, false)
		return
	if u.tesla_mode == "packed":
		u.cmd_deploy()
		return
	if u.tesla_mode != "deployed":
		return
	var t: Entity = near if near else tgt
	if t and (u.target != t or u.target == null) and is_instance_valid(t) and not t.dead:
		u.cmd_attack(t)


func _play(g: Game, r: MissionRun, gt: int, at: int) -> void:
	var muskets: Array = _of(g, gt, ["musketeer"])
	var riders: Array = _of(g, gt, ["cuirassier"])
	var guns: Array = _of(g, gt, ["cannon", "mortar"])
	var heads: Array = r.tagged("fairleigh") + r.tagged("tomasz") + r.tagged("ruggieri") + r.tagged("wagon")
	var T := float(Defs.TILE)
	# the camp: the Foundry casts a mortar (then another), the Barracks trains Musketeers with the rest
	for b in r.tagged("foundry"):
		if not b.dead and b.queue.is_empty() and _of(g, gt, ["mortar"]).size() < 3 and int(g.players[gt]["gold"]) >= 200 and g.can_train(b, "mortar") == "":
			g.train(b, "mortar")
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 260 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	# the powder wagon keeps with the muskets (their shots), and the dry ones walk back to it
	var wag: Array = r.tagged("wagon")
	if not wag.is_empty() and not muskets.is_empty():
		var c := Vector2.ZERO
		for u in muskets:
			c += u.position
		c /= muskets.size()
		var back := c + (Vector2(r.area_rect("camp_yard").get_center()) - c).normalized() * 2.5 * T
		var mag: Array = r.tagged("magazine") + r.tagged("mill")
		if wag[0].powder < 25.0 and not mag.is_empty():
			mag.sort_custom(func(a, b): return a.center().distance_to(wag[0].position) < b.center().distance_to(wag[0].position))
			back = mag[0].center() + Vector2(0, 2.5 * T)
		if wag[0].position.distance_to(back) > 90.0 and _idle(wag[0]):
			g.group_move(wag, back, false)
		for u in muskets:
			if u.ammo_shots() == 0 and u.position.distance_to(wag[0].position) > 3.0 * T and _nearest_foe(g, u.position, at, 120.0) == null:
				g.group_move([u], wag[0].position, false)
	heads = heads.filter(func(u): return u.kind != "powder_wagon")
	# ---------------- part 1: the barricade still standing nearest the camp
	if not r.fired.has("part2"):
		var cur := ""
		for b in ["bar_1", "bar_2", "bar_3"]:
			if not r.tagged(b + "_men").is_empty():
				cur = b
				break
		if cur == "":
			return
		var bar := r.area_rect(cur)
		var by := bar.get_center().y
		var bx := bar.position.x
		var walls: Array = r.tagged(cur + "_wall")
		var men: Array = r.tagged(cur + "_men")
		# the guns 7-8 tiles east of the barricade's line (the men behind it 2-5 tiles west: inside the mortar's 5-11)
		for i in guns.size():
			var u: Unit = guns[i]
			var spot := Vector2(bx + (7.0 + (i % 2)) * T, by + ((i % 3) - 1) * 1.3 * T)
			var tgt: Entity = null
			if u.kind == "mortar":
				# (the mortar on the men behind: never where our own men are, its shell hurts friends too)
				for m in men:
					if m.kind != "cannon" and _friends_near(g, gt, m.position, 3.0 * T) == 0:
						tgt = m
						break
				if tgt == null and u.target is Unit:
					u.cmd_stop()
			else:
				tgt = walls[0] if not walls.is_empty() else (men[0] if not men.is_empty() else null)
			_gun(g, u, at, spot, tgt)
		var line := Vector2(bx + 8.0 * T, by)
		var go_in := walls.size() <= 4 and (men.size() <= 2 or g.clock > float(r.fired.get("breach_" + cur, INF)) + 60.0)
		if go_in:
			_body(g, muskets + riders, at, Vector2(bx - 2.0 * T, by), 230.0)
		else:
			_body(g, muskets, at, line, 150.0)
			_hold(g, riders, at, line + Vector2(3.0 * T, 0), 120.0)
		_hold(g, heads, at, r.area_rect("camp_yard").get_center(), 0.0)
		return
	# ---------------- part 2: the bridges and the parvis
	if not r.fired.has("part3"):
		var nb := r.area_rect("north_bank_bridges").get_center()
		var parvis := r.area_rect("parvis").get_center()
		var torches: Array = r.tagged("torches")
		var bridge_men: Array = r.tagged("bridge_nd_men") + r.tagged("bridge_ch_men")
		for i in guns.size():
			_gun(g, guns[i], at, nb + Vector2((i - 1.5) * 2.0 * T, -4.0 * T), bridge_men[0] if not bridge_men.is_empty() else null)
		if not bridge_men.is_empty():
			_body(g, muskets, at, bridge_men[0].position, 260.0)
		else:
			_body(g, muskets, at, parvis, 260.0)
		# the riders go for the torch-bearers (over a bridge once one is taken)
		for u in riders:
			var best: Unit = null
			var bd := INF
			for t in torches:
				var d: float = t.position.distance_to(u.position)
				if d < bd:
					bd = d
					best = t
			if best and (u.target != best):
				u.cmd_attack(best)
			elif best == null:
				_hold(g, [u], at, parvis if r.counters["bridges"] >= 1 else nb, 200.0)
		_hold(g, heads, at, nb + Vector2(0, -6.0 * T), 0.0)
		return
	# ---------------- part 3: the whole army round to the WEST side of the hall's ring (his way to the boats), the guns
	# open the palisade there, everyone in once it is open; whoever is near goes for Varenne when he runs
	var ring: Array = r.tagged("ring")
	var va: Array = r.tagged("varenne")
	var west := r.area_rect("greve_west").get_center()
	var piece: Building = null
	var pd := INF
	for b in ring:
		var d: float = b.center().distance_to(west)
		if d < pd:
			pd = d
			piece = b
	for i in guns.size():
		_gun(g, guns[i], at, west + Vector2(-6.0 * T, ((i % 3) - 1) * 1.5 * T), piece)
	var there := muskets.filter(func(u): return u.position.distance_to(west) < 7.0 * T).size()
	var hunting := not va.is_empty() and not r.captured.has("varenne") and r.fired.has("flight_" + diff)
	if hunting:
		for u in muskets + riders:
			if u.target != va[0]:
				u.cmd_attack(va[0])
	elif r.fired.has("breached") and there * 2 >= muskets.size():
		_body(g, muskets + riders, at, r.area_rect("hall_square").get_center(), 280.0)
	else:
		_body(g, muskets, at, west, 200.0)
		_hold(g, riders, at, west + Vector2(-3.0 * T, 4.0 * T), 150.0)
	_hold(g, heads, at, west + Vector2(-9.0 * T, 0), 0.0)
