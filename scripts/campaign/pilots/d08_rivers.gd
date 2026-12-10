extends CampaignPilot
## The campaign pilot of d08_rivers (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d08.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var nohunt := false
var low := 3          # every low-th man stands in the lower town (low=2: half of them)
var _spot := {}




func _init() -> void:
	sides = ["barra", "swarm"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "swarm":
		_play_swarm(g, r)
	else:
		_play_barra(g, r)


func _choose(r: MissionRun, cid: String, opt: String) -> void:
	# (the choice panel's own answer path: MissionRun.choose)
	if r.has_method("choose"):
		r.choose(cid, opt)


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	if l.is_empty():
		return "-"
	return "%d" % int(l[0].hp)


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


func _mid(r: MissionRun, a: String) -> Vector2:
	return r.area_rect(a).get_center()


## The Barra's player.
func _play_barra(g: Game, r: MissionRun) -> void:
	var bt := r.team_index("barra")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == bt and u.kind != "horse" and u.kind != "labourer")
	var labs: Array = g.units.filter(func(u): return not u.dead and u.team == bt and u.kind == "labourer")
	# the hands: three on each Farm at first, then the hurt palisade and houses mended
	var farms: Array = r.tagged("farms")
	if not _spot.has("farms") and not farms.is_empty():
		_spot["farms"] = true
		for i in labs.size():
			labs[i].cmd_gather(farms[i % farms.size()])
	if r.fired.has("part2"):
		var hurt: Entity = null
		for b in r.tagged("palisade") + r.tagged("quarters"):
			if not b.dead and b.hp < b.max_hp * 0.7 and _nearest_foe(g, bt, b.center(), 4.0 * Defs.TILE) == null:
				hurt = b
				break
		if hurt:
			for u in labs.slice(0, 2):
				if u.order != "repair":
					u.cmd_repair(hurt)
	# the Barracks: Musketeers while the gold lasts
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[bt]["gold"]) >= 120 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	var column: Array = r.tagged("column")
	if not r.fired.has("part2"):
		# PART 1: the riders to the fields, the rest to the chapel then the houses; fight what comes near
		var order := ["g_chapel", "g_houses"]
		for u in column:
			if not _alive(u):
				continue
			var foe := _nearest_foe(g, bt, u.position, 7.0 * Defs.TILE)
			if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
				u.cmd_attack(foe)
				continue
			var goal := "g_fields" if u.kind == "dragoon" else ("g_chapel" if not r.fired.has("call_g_chapel") else ("g_houses" if not r.fired.has("call_g_houses") else "beach"))
			if u.kind == "dragoon" and r.fired.has("call_g_fields"):
				goal = "rapids_e"
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				_go(g, u, _mid(r, goal), true)
		return
	# PART 2 / 3: the column home, the garrison at the west gate and in the lower town, the guns hold
	var home := _mid(r, "west_gate") + Vector2(3.0 * Defs.TILE, 0)
	var lower := _mid(r, "s_e") + Vector2(2.0 * Defs.TILE, 0)
	var hunters: Array = []
	if OS.get_cmdline_user_args().has("debug") and not _spot.has("colk"):
		_spot["colk"] = true
		print("  column kinds ", column.map(func(u): return "%s dead=%s" % [u.kind, u.dead] if is_instance_valid(u) else "freed"))
	if not nohunt:
		for m in ["fwd_m", "fwd_s"]:
			for mo in r.tagged(m):
				if _alive(mo) and not BroodNew.rooted(mo) and not r.fired.has(m + "_root"):
					hunters = column.filter(func(u): return _alive(u) and u.kind != "dismounted")
					for u in hunters:
						if u.position.distance_to(mo.position) < 6.0 * Defs.TILE:
							if u.target != mo:
								u.cmd_attack(mo)
						else:
							_go(g, u, mo.position, false)
	var i := 0
	for u in men:
		if hunters.has(u) or u.kind == "cannon":
			continue
		i += 1
		var foe := _nearest_foe(g, bt, u.position, 8.0 * Defs.TILE)
		if foe:
			if u.target == null or not is_instance_valid(u.target) or u.target.dead:
				u.cmd_attack(foe)
			continue
		var spot := lower if i % low == 0 else home
		if u.position.distance_to(spot) > 3.0 * Defs.TILE:
			_go(g, u, spot + Vector2(float(i % 4) * 20.0 - 30.0, float(i % 5) * 18.0 - 36.0), true)


## The swarm's player.
func _play_swarm(g: Game, r: MissionRun) -> void:
	var st := r.team_index("swarm")
	var moms: Array = r.tagged("fwd").filter(func(u): return _alive(u))
	if moms.is_empty():
		return
	for m in moms:
		if BroodNew.rooted(m):
			BroodNew.lay(g, m, "raptor")
			BroodNew.lay(g, m, "spitter")
	# the second Mother down the far bank to root opposite the Barra
	for m in r.tagged("fwd_m"):
		if not _alive(m) or BroodNew.rooted(m) or m.order == "nb_root":
			continue
		var spot := _mid(r, "fb_s_spot")
		if m.position.distance_to(spot) > 2.0 * Defs.TILE:
			_go(g, m, spot)
		elif m.velocity.length() < 5.0:
			BroodRoot.start_root(m, m.position)
	var army: Array = g.units.filter(func(u): return not u.dead and u.team == st and not (u.kind in BroodNew.ROOTERS) and u.has_attack() and u.kind != "grub")
	var attack: bool = army.size() >= 16 or _spot.has("go")
	if attack:
		_spot["go"] = true
	for u in army:
		if u.target != null and is_instance_valid(u.target) and not u.target.dead:
			continue
		if g.clock < 140.0 and not r.fired.has("part2"):
			# Nazaré's people first: over the rapids
			var vil := _nearest_target(g, r, "villagers", u.position)
			if vil:
				u.cmd_attack(vil)
			else:
				_go(g, u, _mid(r, "nazare"), true)
		elif attack:
			var tgt := _nearest_target(g, r, "guns", u.position)
			if tgt == null:
				tgt = _nearest_target(g, r, "church", u.position)
			if tgt and u.position.distance_to(tgt.position if tgt is Unit else tgt.center()) < 10.0 * Defs.TILE:
				u.cmd_attack(tgt)
			else:
				_go(g, u, _mid(r, "west_gate") if r.tagged("guns").size() > 0 else _mid(r, "church_go"), true)
		else:
			_go(g, u, _mid(r, "fb_s"))


func _nearest_target(g: Game, r: MissionRun, tag: String, p: Vector2) -> Entity:
	var best: Entity = null
	for e in r.tagged(tag):
		if e.dead:
			continue
		var q: Vector2 = e.position if e is Unit else e.center()
		if best == null or q.distance_to(p) < (best.position if best is Unit else best.center()).distance_to(p):
			best = e
	return best
