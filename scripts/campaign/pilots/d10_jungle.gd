extends CampaignPilot
## The campaign pilot of d10_jungle (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d10.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var noballoon := false
var first := "brood"
var _spot := {}




func _init() -> void:
	sides = ["column", "swarm"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "swarm":
		_play_swarm(g, r)
	else:
		_play_column(g, r)


## The progress as if everything up to d09 was won (with these flags); GROWN: d11 won too (the city first).
static func progress_for(fst: String, f_b01: Dictionary, f_a03: Dictionary, f_d05: Dictionary, f_d06: Dictionary, f_d08: Dictionary,
		dif := "normal", broken := false) -> Dictionary:
	var p := {"reached": ["d10_jungle"], "done": {"p01_leaf": {"won_by": "crown", "flags": {"families": "save"}}}, "difficulty": dif}
	p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": f_b01}
	p["done"]["a03_plateau"] = {"won_by": "party", "side": "party", "flags": f_a03}
	p["done"]["a07_council"] = {"won_by": "crown", "side": "crown", "flags": {"rome": "some", "people": "some", "hollweg": "defied", "lindqvist": "defied"}}
	p["done"]["d05_aldeia"] = {"won_by": "crown", "side": "crown", "flags": f_d05}
	p["done"]["d06_queen"] = {"won_by": "brood", "side": "brood", "flags": f_d06}
	p["done"]["d07_spring"] = {"won_by": "guild", "side": "guild", "flags": {"spring": "running", "honest": "some"}}
	p["done"]["d08_rivers"] = {"won_by": "swarm" if broken else "barra", "side": "swarm" if broken else "barra", "flags": f_d08}
	p["done"]["d09_crossroads"] = {"won_by": "crown", "side": "crown", "flags": {"first": fst, "fort": "held", "sertao": "many"}}
	if fst == "clockwork":
		p["done"]["d11_siege"] = {"won_by": "crown", "side": "crown", "flags": {"siege": "close", "jakob": "alive"}}
	return p


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	return "-" if l.is_empty() else "%d" % int(l[0].hp)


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


func _mid(r: MissionRun, a: String) -> Vector2:
	return r.area_rect(a).get_center()


func _nearest(r: MissionRun, tag: String, p: Vector2) -> Entity:
	var best: Entity = null
	for e in r.tagged(tag):
		if e.dead:
			continue
		var q: Vector2 = e.position if e is Unit else e.center()
		if best == null or q.distance_to(p) < (best.position if best is Unit else best.center()).distance_to(p):
			best = e
	return best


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


## The column's player.
func _play_column(g: Game, r: MissionRun) -> void:
	var ct := r.team_index("column")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == ct and u.kind != "horse" and u.kind != "balloon")
	var balloons: Array = g.units.filter(func(u): return not u.dead and u.team == ct and u.kind == "balloon")
	# the Barracks: Musketeers while the gold lasts
	for b in r.tagged("barracks"):
		if not b.dead and b.queue.size() < 2 and int(g.players[ct]["gold"]) >= 150 and g.can_train(b, "musketeer") == "":
			g.train(b, "musketeer")
	# where the column goes now
	var goal := _mid(r, "killground")
	var attack := true
	if not r.tagged("bat_swarm").is_empty():
		goal = _mid(r, "battery_top")
	elif r.fired.has("part3"):
		goal = _mid(r, "isl_ruins") if not r.tagged("isl_ground").is_empty() else _mid(r, "isl_e")
		if r.fired.has("last_wave") and not r.tagged("lw").is_empty():
			var lw := _nearest(r, "lw", _mid(r, "isl_e"))
			if lw and lw.position.distance_to(_mid(r, "isl_ruins")) < 30.0 * Defs.TILE:
				goal = lw.position
	elif r.fired.has("part2"):
		var c := _centre(men)
		var mo := _nearest(r, "fwd", c)
		if mo:
			goal = mo.position
	var centre := _centre(men)
	for u in men:
		if u.kind in ["cannon", "mortar", "powder_wagon"]:
			# the guns and the wagon keep behind the line
			_go(g, u, centre.lerp(_mid(r, "killground"), 0.15), false)
			continue
		var foe := _nearest_foe(g, ct, u.position, 7.0 * Defs.TILE)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
			continue
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			_go(g, u, goal + Vector2(float(u.get_instance_id() % 5) * 20.0 - 40.0, float(u.get_instance_id() % 7) * 16.0 - 48.0), attack)
	# the balloon: west to the island at once; then over the column (GROWN: first over the west creek)
	for b in balloons:
		if noballoon:
			continue
		var bp := centre + Vector2(0, -2.0 * Defs.TILE)
		if not r.fired.has("part2"):
			bp = _mid(r, "lookout")
		elif r.fired.has("west_say") and not r.fired.has("west_seen"):
			bp = _mid(r, "m4")
		_go(g, b, bp, false)


func _centre(us: Array) -> Vector2:
	var c := Vector2.ZERO
	var n := 0
	for u in us:
		if u.kind in ["cannon", "mortar", "powder_wagon"]:
			continue
		c += u.position
		n += 1
	return c / maxf(1.0, float(n))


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
	var isl: Array = r.tagged("isl_guard")
	var army: Array = g.units.filter(func(u): return not u.dead and u.team == st and not (u.kind in BroodNew.ROOTERS) and u.has_attack() and u.kind != "grub" and not isl.has(u))
	# the Mother the column comes at
	var col: Array = r.tagged("line") + r.tagged("riders")
	var threat: Entity = null
	for m in moms:
		for c in col:
			if _alive(c) and c.position.distance_to(m.position) < 14.0 * Defs.TILE:
				threat = m
	var go: bool = (army.size() >= 24 and g.clock > 540.0) or _spot.has("go")
	if go:
		_spot["go"] = true
	for u in army:
		if u.target != null and is_instance_valid(u.target) and not u.target.dead:
			continue
		if threat:
			_go(g, u, threat.position, true)
		elif go:
			var k := _nearest(r, "keep", u.position)
			if k and u.position.distance_to(k.center()) < 10.0 * Defs.TILE:
				u.cmd_attack(k)
			else:
				_go(g, u, _mid(r, "keep_go"), true)
		else:
			_go(g, u, _mid(r, "m1"))
