extends CampaignPilot
## The campaign pilot of d04_concordia (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d04.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var careless := false
var noparley := false


func _init() -> void:
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r)


func _built(r: MissionRun) -> String:
	var out := ""
	for t in ["tower", "spring", "aviary", "heavy"]:
		var bs: Array = r.tagged(t)
		out += t.substr(0, 2) + ("+" if not bs.is_empty() and bs[0].built else ("." if not bs.is_empty() else "-"))
	return out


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


## The player: the Winders raise every site there is; the Aviary makes two Swifts and each flies one of the three ways;
## the fighters hold by the quarter and the tower and fight what comes; with a parley Hollweg walks down to the captain;
## at night every free fighter pair stands by a torch-bearer (TURN THEM BACK) and the Winders put out fires; at dawn
## Hollweg walks to the gallery and the fighters hold the tower.
func _play(g: Game, r: MissionRun) -> void:
	var gt := r.team_index("guild")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == gt)
	var fighters: Array = men.filter(func(u): return u.kind in ["clock_soldier", "springer", "netter", "pendulum"])
	var winders: Array = men.filter(func(u): return u.kind == "winder")
	var swifts: Array = men.filter(func(u): return u.kind == "cuckoo")
	var hw: Array = r.tagged("hollweg")
	# the Winders: sites, then fires
	var sites: Array = []
	for t in ["tower", "spring", "aviary", "press", "heavy"]:
		for b in r.tagged(t):
			if b is Building and not b.built and not b.dead:
				sites.append(b)
	var fires: Array = r.tagged("city").filter(func(b): return not b.dead and r.is_burning(b))
	for i in winders.size():
		var w: Unit = winders[i]
		if not fires.is_empty() and i % 2 == 0:
			var fb: Building = fires[i / 2 % fires.size()]
			if w.position.distance_to(fb.center()) > 2.5 * Defs.TILE:
				_go(g, w, fb.center())
		elif not sites.is_empty():
			if w.order != "build":
				w.cmd_build(sites[i % sites.size()])
		elif w.position.distance_to(r.area_rect("west_field").get_center()) > 4 * Defs.TILE:
			_go(g, w, r.area_rect("west_field").get_center() + Vector2(0, 30))
	# the Aviary: two Swifts
	for b in r.tagged("aviary"):
		if b is Building and b.built and swifts.size() < 2 and b.queue.size() < 1:
			var why := g.train(b, "cuckoo")
			if OS.get_cmdline_user_args().has("debug") and why != "":
				print("SIM train: ", why)
	# spare cogs: Clock Soldiers at the Light Works (a player who reads the cards does)
	if swifts.size() >= 2 or r.fired.has("part2"):
		for b in g.buildings:
			if b.team == gt and b.kind == "movement_works" and b.built and b.queue.size() < 1 and int(g.players[gt]["gold"]) >= 100:
				g.train(b, "clock_soldier")
	# the Swifts: one way each, then home
	var ways := ["way_road", "way_path", "way_track"]
	for i in swifts.size():
		var s: Unit = swifts[i]
		var left: Array = ways.filter(func(w): return r.a2.chart_share(w) < 0.6)
		if left.is_empty():
			_go(g, s, r.area_rect("west_field").get_center())
			continue
		var w: String = left[i % left.size()]
		_go(g, s, r.area_rect(w).get_center())
	# Hollweg
	if not hw.is_empty():
		var h: Unit = hw[0]
		if r.obj.get("parley", "") == "active" and not noparley:
			_go(g, h, r.area_rect("parley").get_center())
		elif r.obj.get("crates", "") == "active":
			_go(g, h, r.area_rect("gallery").get_center())
		elif h.position.distance_to(r.area_rect("west_field").get_center()) > 4 * Defs.TILE:
			_go(g, h, r.area_rect("west_field").get_center())
	# the fighters
	var mob: Array = r.tagged("mob").filter(func(u): return not u.dead and u.team == r.team_index("town"))
	var night := r.fired.has("part2") and not r.fired.has("part3")
	var hold := r.area_rect("west_field").get_center()
	if r.obj.get("raid", "") == "active" or night or r.fired.has("attack"):
		hold = g.cell_center(Vector2i(73, 20))     # (by the houses, on the field's west edge: the Regulators' rings)
	for i in fighters.size():
		var u: Unit = fighters[i]
		if u.kind == "clock_soldier" and ShieldWall.can(u) and not u.shield_up and r.fired.has("attack"):
			ShieldWall.set_up(u, true)
		if night and not careless and not mob.is_empty():
			# two by each torch-bearer, nearest the quarter first
			mob.sort_custom(func(a, b): return a.position.distance_to(hold) < b.position.distance_to(hold))
			var m: Unit = mob[(i / 2) % mob.size()]
			if u.position.distance_to(m.position) > 1.2 * Defs.TILE:
				_go(g, u, m.position)
			continue
		var f := _nearest_foe(g, hold, gt, 9.0 * Defs.TILE)
		if f == null:
			f = _nearest_foe(g, u.position, gt, 6.0 * Defs.TILE)
		if f and not _busy(u):
			u.cmd_attack(f)
		elif f == null and u.position.distance_to(hold) > 4 * Defs.TILE:
			_go(g, u, hold + Vector2(randf_range(-50, 50), randf_range(-50, 50)))
