extends CampaignPilot
## The campaign pilot of p01_leaf (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_m1.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.



func _init() -> void:
	every = 1.5


## One look (the sim's own: the same call every 1.5 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("governor"), r.team_index("rebels"))


func _play(g: Game, r: MissionRun, gov: int, reb: int) -> void:
	var zone := r.area_rect("plantation").grow(6 * Defs.TILE)
	var foes: Array = g.units.filter(func(u): return not u.dead and u.team == reb and zone.has_point(u.position))
	var army: Array = g.units.filter(func(u): return not u.dead and u.team == gov and u.kind in ["musketeer", "dismounted"])
	if not foes.is_empty():
		for u in army:
			var best: Unit = null
			var bd := INF
			for f in foes:
				var dd: float = u.position.distance_to(f.position) * (0.4 if f.has_meta("torch") else 1.0)
				if dd < bd:
					bd = dd
					best = f
			if best and (u.target == null or not is_instance_valid(u.target) or u.target.dead or (best.has_meta("torch") and u.target != best)):
				u.cmd_attack(best)
	for b in g.buildings:
		if b.team == gov and not b.dead and b.kind == "barracks" and b.queue.size() < 2 and int(g.players[gov]["gold"]) >= 60:
			g.train(b, "musketeer")
