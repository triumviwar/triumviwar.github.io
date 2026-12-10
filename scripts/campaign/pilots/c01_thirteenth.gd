extends CampaignPilot
## The campaign pilot of c01_thirteenth (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_c01.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var gate := "pattern"


func _init() -> void:
	every = 1.5


## One look (the sim's own: the same call every 1.5 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("guild"), r.team_index("machine"))


func _army(g: Game, gt: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == gt and u.kind in ["clock_soldier", "springer", "netter", "pendulum"])


func _play(g: Game, r: MissionRun, gt: int, mt: int) -> void:
	var hall: Building = r.tagged("perpetual")[0] if not r.tagged("perpetual").is_empty() else null
	var winders: Array = g.units.filter(func(u): return not u.dead and u.team == gt and u.kind == "winder")
	# build: a Light Works, then a Regulator, then a second Light Works when rich
	var have := func(k: String) -> int: return g.buildings.filter(func(b): return not b.dead and b.team == gt and b.kind == k).size()
	if hall and not winders.is_empty() and not r.fired.has("lost"):
		for k in ["movement_works", "regulator", "regulator", "movement_works"]:
			var want := ["movement_works", "regulator", "regulator", "movement_works"].count(k)
			if have.call(k) >= want:
				continue
			if int(g.players[gt]["gold"]) < int(Defs.BUILDINGS[k]["cost"]) + 10 or g.requirement_text(gt, k) != "":
				break
			var c: Vector2i = g.find_spot(gt, k, hall, 4, 14)
			if c.x >= 0:
				g.place_building(gt, k, c, [winders[0]])
			break
	for b in g.buildings:
		if b.team == gt and not b.dead and b.built and b.kind == "movement_works" and b.queue.size() < 2 and int(g.players[gt]["gold"]) >= 80:
			g.train(b, "clock_soldier")
	var army := _army(g, gt)
	var jak: Array = r.tagged("jakob")
	var hol: Array = r.tagged("hollweg")
	if not r.fired.has("dusk"):
		# part 1: six to the wagons
		if r.obj.get("order", "") == "active" and army.size() >= 6:
			g.group_move(army.slice(0, 6), r.area_rect("wagons").get_center(), false)
		return
	if not r.fired.has("lost"):
		# part 2: Jakob and the army to the mill bank, then the island and its seed
		if r.obj.get("look", "") == "active":
			if not jak.is_empty():
				g.group_move(jak, r.area_rect("mill_bank").get_center(), false)
			g.group_move(army, r.area_rect("mill_bank").get_center(), true)
		elif not r.tagged("seed_mill").is_empty():
			var seed: Building = r.tagged("seed_mill")[0]
			for u in army:
				if u.target == null or not is_instance_valid(u.target) or u.target.dead:
					var foe := _nearest_foe(g, u, mt, 260.0)
					if foe:
						u.cmd_attack(foe)
					else:
						u.cmd_attack(seed)
			if not jak.is_empty():
				g.group_move(jak, r.area_rect("yard").get_center(), false)
		else:
			g.group_move(army, r.area_rect("bridge_w_s").get_center(), true)
		return
	# part 3: Hollweg to the gate; Jakob fetches the drawings, then follows; the army guards the road west
	if not hol.is_empty() and not r.area_rect("gate_in").has_point(hol[0].position) and hol[0].velocity.length() < 5.0:
		g.group_move(hol, r.area_rect("gate_in").get_center(), false)
	if not jak.is_empty():
		var j: Unit = jak[0]
		var to := "guildhouse" if r.obj.get("drawings", "") == "active" else "gate_in"
		if not r.area_rect(to).has_point(j.position) and j.velocity.length() < 5.0:
			g.group_move(jak, r.area_rect(to).get_center(), false)
	var guard := r.area_rect("road_w").grow(4 * Defs.TILE)
	if not hol.is_empty() and hol[0].hp < hol[0].max_hp * 0.7:
		# (Hollweg hurt: half the army goes to him)
		for i in range(0, army.size(), 2):
			var foe := _nearest_foe(g, hol[0], mt, 360.0)
			if foe:
				army[i].cmd_attack(foe)
			else:
				g.group_move([army[i]], hol[0].position, true)
	for u in army:
		var foe := _nearest_foe(g, u, mt, 300.0)
		if foe and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(foe)
		elif foe == null and not guard.has_point(u.position) and u.velocity.length() < 5.0:
			g.group_move([u], r.area_rect("road_w").get_center() + Vector2(randf_range(-200, 300), randf_range(-60, 60)), true)


func _nearest_foe(g: Game, u: Unit, mt: int, reach: float) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.team != mt:
			continue
		var d := u.position.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best
