extends CampaignPilot
## The campaign pilot of d07_spring (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d07.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var stop := false
var nomasters := false
var noleap := false
var _chose := false
var _push := false


func _init() -> void:
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r)


func _clocks(g: Game, r: MissionRun) -> String:
	var out := []
	for cn in r.clocks:
		var left := float(r.clocks[cn]) - g.clock
		if left > 0:
			out.append("%s:%d" % [cn, int(left)])
	return ",".join(out)


func _men(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.has_attack())


func _nearest_foe(g: Game, p: Vector2, me: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.kind == "horse" or f.spared or g.allied(f.team, me) or not f.has_attack():
			continue
		var d := p.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


func _go(g: Game, u: Unit, p: Vector2, attack := false) -> void:
	if u.velocity.length() < 5.0 or u.order_point.distance_to(p) > 48.0:
		g.group_move([u], p, attack)


func _busy(u: Unit) -> bool:
	return u.target != null and is_instance_valid(u.target) and not u.target.dead


func _mid(r: MissionRun, a: String) -> Vector2:
	return r.area_rect(a).get_center()


## The player: Part 1 four small groups to the four doors, the Aviary's research and two morphs; Part 2 the fighters
## hold the hall's yard and the quarter's gate, a Springer runs to each master's house, the owls bomb the turned works,
## HIGH LEAP at the Escapement; Part 3 everyone up the west stair (the Springers jump up beside it where an owl sees),
## Hollweg behind them to the brake; at the choice LET IT RUN (or STOP IT with `stop`).
func _play(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == gt)
	var fighters: Array = men.filter(func(u): return u.kind in ["clock_soldier", "springer", "netter", "pendulum"])
	var springers: Array = men.filter(func(u): return u.kind == "springer")
	var swifts: Array = men.filter(func(u): return u.kind == "cuckoo")
	var owls: Array = men.filter(func(u): return u.kind == "ticking_owl")
	var hw: Array = r.tagged("hollweg")
	var p1 := not r.fired.has("part2")
	var p3 := r.fired.has("part3")
	if p3 and not _push:
		var rally := _mid(r, "below_stair_w") + Vector2(-8 * Defs.TILE, 2 * Defs.TILE)
		var there := fighters.filter(func(u): return u.position.distance_to(rally) < 5 * Defs.TILE).size()
		_push = there >= maxi(4, int(fighters.size() * 0.7)) or g.clock > float(r.fired["part3"]) + 45.0
	# the research and the morphs
	for b in r.tagged("aviary"):
		if b is Building and b.built and not g.has_tech(gt, "owl_morph") and not g.researching(gt, "owl_morph") and r.obj.get("owls", "") == "active":
			g.start_research(b, "owl_morph")
	if g.has_tech(gt, "owl_morph"):
		for s in swifts:
			if s.owl_t < 0.0 and CwAir.morph_problem(s) == "":
				CwAir.start_morph(s)
	if r.fired.has("leap_ask") and not g.has_tech(gt, "high_leap") and not g.researching(gt, "high_leap"):
		for b in r.tagged("escapement"):
			if b is Building and b.built:
				var why := g.start_research(b, "high_leap")
				if OS.get_cmdline_user_args().has("debug") and why != "":
					print("SIM research: ", why)
	# spare cogs: Clock Soldiers at the Light Works
	if not p1:
		for b in r.tagged("light_works"):
			if b is Building and b.built and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 120:
				g.train(b, "clock_soldier")
	# the swifts (Part 1: watch the hall) and the owls (bomb the turned works, then over the west stair's top)
	var turned_works: Array = r.tagged("meshed").filter(func(b): return b is Building and not b.dead and b.team == r.team_index("machine"))
	for o in owls + swifts:
		if p3:
			_go(g, o, _mid(r, "upper_w") + Vector2(40, 0))
		elif not turned_works.is_empty() and o.kind == "ticking_owl":
			var t: Building = turned_works[0]
			if o.target != t:
				o.cmd_attack(t)
		else:
			_go(g, o, _mid(r, "hall_yard"))
	# the honest masters: a Springer to each house still the council's
	var runners := {}
	if not nomasters and r.fired.has("part2") and not p3:
		var free: Array = springers.duplicate()
		for q in ["forge", "mill", "market"]:
			var ms: Array = r.tagged("master_" + q).filter(func(u): return u.team == r.team_index("council"))
			if ms.is_empty() or free.is_empty():
				continue
			var s: Unit = free.pop_front()
			runners[s] = true
			_go(g, s, ms[0].position)
	# Hollweg
	if not hw.is_empty():
		var h: Unit = hw[0]
		if p3:
			var near_top := 0
			for u in fighters:
				if g.on_high(u.position):
					near_top += 1
			if near_top >= 3 or r.fired.has("at_brake") or g.on_high(h.position):
				_go(g, h, _mid(r, "brake"))
			else:
				_go(g, h, _mid(r, "below_stair_w") + Vector2(-90, 30))
		elif h.position.distance_to(_mid(r, "camp")) > 4 * Defs.TILE:
			_go(g, h, _mid(r, "camp"))
	if r.fired.has("spring_ask") and not _chose and String(r.choice_open.get("id", "")) == "spring":
		_chose = true
		r.choose("spring", "stopped" if stop else "running")
	# THE GREAT WINDER (NEW K6, campaign-units-earlier): Part 2 it stands behind the hall's yard (it winds and mends the
	# fighters there and, idle, sweeps the wrecks near it into cogs); else at the camp
	for gw in men.filter(func(u): return u.kind == "great_winder"):
		var spot := (_mid(r, "hall_yard") + Vector2(-3 * Defs.TILE, 0)) if (not p1 and not p3) else _mid(r, "camp")
		if gw.position.distance_to(spot) > 3 * Defs.TILE:
			_go(g, gw, spot)
	# the fighters
	var finds := ["n_press", "f_works", "m_press", "k_press"]
	for i in fighters.size():
		var u: Unit = fighters[i]
		if runners.has(u):
			continue
		if u.kind == "clock_soldier" and ShieldWall.can(u) and not u.shield_up and not p1:
			ShieldWall.set_up(u, true)
		if p1 and not r.fired.has("found_all") and r.fired.has("part1"):
			var left: Array = finds.filter(func(a): return not r.fired.has("find_" + {"n_press": "north", "f_works": "forge", "m_press": "mill", "k_press": "market"}[a]))
			if not left.is_empty():
				var a: String = left[i % left.size()]
				var f := _nearest_foe(g, u.position, gt, 5.0 * Defs.TILE)
				if f and not _busy(u):
					u.cmd_attack(f)
				elif f == null:
					_go(g, u, _mid(r, a))
				continue
		var hold := _mid(r, "hall_yard") if i % 2 == 0 else _mid(r, "quarter_gate")
		if p3:
			hold = _mid(r, "below_stair_w") if _push else _mid(r, "below_stair_w") + Vector2(-8 * Defs.TILE, 2 * Defs.TILE)
			if g.on_high(u.position) or r.fired.has("at_brake") or (_push and _nearest_foe(g, _mid(r, "below_stair_w"), gt, 8.0 * Defs.TILE) == null):
				hold = _mid(r, "brake")
			if u.kind == "springer" and not noleap and g.has_tech(gt, "high_leap") and not g.on_high(u.position) \
					and u.position.distance_to(_mid(r, "below_stair_w")) < 7 * Defs.TILE and Springer.ready_problem(u) == "":
				var top := _mid(r, "upper_w") + Vector2(2 * Defs.TILE, 0)
				if Springer.problem(u, top) == "":
					Springer.jump_order(g, [u], top)
					continue
		var f := _nearest_foe(g, hold, gt, 9.0 * Defs.TILE)
		if f == null:
			f = _nearest_foe(g, u.position, gt, 6.0 * Defs.TILE)
		if f and not _busy(u):
			u.cmd_attack(f)
		elif f == null and u.position.distance_to(hold) > 3 * Defs.TILE:
			_go(g, u, hold + Vector2(randf_range(-40, 40), randf_range(-40, 40)), p3)
