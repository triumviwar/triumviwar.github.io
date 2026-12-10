extends CampaignPilot
## The campaign pilot of a04_visit (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_a04.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var careless := false
var idle3 := false        # (campaign-fixes-1121) plays parts 1 and 2, then gives no order in the riot: a passive player
var late3 := false        # (campaign-fixes-1121) does not heed the warning: moves only once they march (the old bot)


func _init() -> void:
	every = 1.0


## One look (the sim's own: the same call every 1.0 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("party"), r.team_index("machine"))


func _ours(g: Game, t: int, tag_list: Array, r: MissionRun) -> Array:
	var out: Array = []
	for tg in tag_list:
		out.append_array(r.tagged(tg).filter(func(u): return u is Unit and u.team == t))
	return out


func _idle(u: Unit) -> bool:
	return (u.target == null or not is_instance_valid(u.target) or u.target.dead) and u.velocity.length() < 5.0


func _go(g: Game, us: Array, p: Vector2, attack := false, slack := 48.0) -> void:
	var far := us.filter(func(u): return u.position.distance_to(p) > slack and _idle(u))
	if not far.is_empty():
		g.group_move(far, p, attack)


func _play(g: Game, r: MissionRun, pt: int, mt: int) -> void:
	var fe: Array = r.tagged("ferrer")
	if fe.is_empty():
		return
	var ferrer: Unit = fe[0]
	var esc: Array = _ours(g, pt, ["escort", "brothers"], r)
	if not r.fired.has("part2"):
		# ---- PART 1: Ferrer to the next workshop (the log in the barn when asked), the escort round him
		var goal := Vector2.INF
		if String(r.obj.get("log", "")) == "active":
			goal = r.area_rect("barn").get_center()
		else:
			for i in 6:
				if not r.fired.has("ws_%d" % (i + 1)):
					goal = r.area_rect("ws_%d" % (i + 1)).get_center()
					break
		if goal != Vector2.INF and ferrer.position.distance_to(goal) > 20.0:
			g.group_move([ferrer], goal, false)
		_go(g, esc, ferrer.position + Vector2(0, 3 * Defs.TILE), false, 3.0 * Defs.TILE)
		return
	if not r.fired.has("riot") and (late3 or not r.fired.has("riot_warn")):
		# ---- PART 2: shadow the Winder 5 tiles behind; at the bank, Ferrer to the watch
		var w: Array = r.tagged("night_winder")
		if r.fired.has("at_bank"):
			var bw := r.area_rect("bank_watch")
			var spot := bw.position + Vector2(2, 2) * Defs.TILE
			if ferrer.position.distance_to(spot) > 20.0:
				g.group_move([ferrer], spot, false)
			# (idle3 / late3: only the Father goes to watch; his men wait in the town, as in the playtest's games)
			_go(g, esc, r.area_rect("town").get_center() if (idle3 or late3) else spot + Vector2(-2, -2) * Defs.TILE, false, 3.0 * Defs.TILE)
			return
		if w.is_empty():
			return
		var wp: Vector2 = w[0].position
		var party := [ferrer] + esc
		var c := Vector2.ZERO
		for u in party:
			c += u.position
		c /= float(party.size())
		var keep := (2.0 if careless else 5.5) * Defs.TILE
		var spot2 := wp + (c - wp).normalized() * keep if c.distance_to(wp) > 1.0 else wp + Vector2(keep, 0)
		for u in party:
			if u.position.distance_to(spot2) > 1.5 * Defs.TILE:
				g.group_move([u], spot2, false)
		return
	if idle3:
		return
	# ---- PART 3 (from the warning: the brother says where they will go): the escort at the bridge and the south bank (attack-moving the rioters), Ferrer back by the chapel
	var rio: Array = r.tagged("rioters")
	var muskets := _ours(g, pt, ["escort"], r)
	if not rio.is_empty():
		var c3 := Vector2.ZERO
		for u in rio:
			c3 += u.position
		c3 /= float(rio.size())
		# (get ahead of them: the escort to the gap, the line's men already there; whoever is left behind chases)
		var gap := r.area_rect("gap").get_center()
		_go(g, muskets, gap if c3.x < gap.x - 2 * Defs.TILE else c3, true, 2.0 * Defs.TILE)
		_go(g, _ours(g, pt, ["gate_men", "gap_men"], r), gap, true, 3.0 * Defs.TILE)
	var safe := r.area_rect("yard").get_center()
	if ferrer.position.distance_to(safe) > 3.0 * Defs.TILE:
		g.group_move([ferrer] + _ours(g, pt, ["brothers"], r), safe, false)
