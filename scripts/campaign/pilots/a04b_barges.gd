extends CampaignPilot
## The campaign pilot of a04b_barges, "The Barge Workshops" (the story tree's other a04, docs/campaign_a04b_build.md):
## plays the player's side when the computer plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). The sim
## tools/sim_campaign_a04b.gd drives it too (one copy). think() is called every `every` seconds of match time.
## Part 1: Ferrer aboard each barge in turn (only his brothers go with him: a barge holds four), the escort waits on the
## quay; the log in Hollweg's cabin when asked. Part 2: the party shadows the night Winder 5.5 tiles behind it; at the
## meshing, Ferrer to the watch. Part 3: every musket to the south gate, Ferrer back in the gardens.

var careless := false     # the party walks right up to the night Winder (it turns back every time)
var crowd := false        # the whole escort follows the Father aboard (the bargemaster puts them off)
var idle3 := false        # plays parts 1 and 2, then gives no order in the riot


func _init() -> void:
	every = 1.0


func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("party"))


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


func _play(g: Game, r: MissionRun, pt: int) -> void:
	var fe: Array = r.tagged("ferrer")
	if fe.is_empty():
		return
	var ferrer: Unit = fe[0]
	var esc: Array = _ours(g, pt, ["escort"], r)
	var bro: Array = _ours(g, pt, ["brothers"], r)
	if not r.fired.has("part2"):
		# ---- PART 1: Ferrer to the next barge (the cabin when the log is asked for); the brothers with him, the escort on the quay
		var goal := Vector2.INF
		if String(r.obj.get("log", "")) == "active":
			goal = r.area_rect("cabin").get_center()
		else:
			for i in 6:
				if not r.fired.has("ws_%d" % (i + 1)):
					var a := r.area_rect("ws_%d" % (i + 1))
					goal = Vector2(a.end.x - 1.5 * Defs.TILE, a.end.y - 0.5 * Defs.TILE)      # (the pier's free corner, by the quay)
					break
		if goal != Vector2.INF and ferrer.position.distance_to(goal) > 16.0:
			g.group_move([ferrer], goal, false)
		_go(g, bro, ferrer.position + Vector2(0, -Defs.TILE), false, 2.0 * Defs.TILE)
		var wait := Vector2(87.0 * Defs.TILE, clampf(ferrer.position.y, 8.0 * Defs.TILE, 44.0 * Defs.TILE))
		_go(g, esc, ferrer.position if crowd else wait, false, 3.0 * Defs.TILE)
		return
	if not r.fired.has("riot_warn"):
		# ---- PART 2: shadow the Winder; at the meshing, Ferrer to the watch
		var party := [ferrer] + esc + bro
		var w: Array = r.tagged("night_winder")
		if r.fired.has("at_bank"):
			var bw := r.area_rect("bank_watch")
			var spot := bw.get_center()
			if ferrer.position.distance_to(spot) > 20.0:
				g.group_move([ferrer], spot, false)
			_go(g, esc + bro, spot + Vector2(0, 2) * Defs.TILE, false, 3.0 * Defs.TILE)
			return
		if w.is_empty():
			return
		var wp: Vector2 = w[0].position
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
	# ---- PART 3 (from the warning): every musket to the south gate; whoever is left behind chases; Ferrer in the gardens
	var gap := r.area_rect("gap").get_center()
	var hold := gap + Vector2(0, -1.5 * Defs.TILE)
	var rio: Array = r.tagged("rioters")
	var target := hold
	if not rio.is_empty():
		var c3 := Vector2.ZERO
		for u in rio:
			c3 += u.position
		c3 /= float(rio.size())
		target = hold if c3.y < gap.y - 2.0 * Defs.TILE else c3
	_go(g, esc, target, true, 2.0 * Defs.TILE)
	_go(g, _ours(g, pt, ["gate_men", "gap_men"], r), hold, true, 3.0 * Defs.TILE)
	var safe := Vector2(100.0, 20.0) * Defs.TILE
	if ferrer.position.distance_to(safe) > 3.0 * Defs.TILE:
		g.group_move([ferrer] + bro, safe, false)
