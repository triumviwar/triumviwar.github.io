extends CampaignPilot
## The campaign pilot of a07_council (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_a07.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

const BRIDGE_POST := {"ponte_ripetta": 5, "ponte_sant_angelo": 6, "ponte_sisto": 4}
const TOUR := ["navona", "popolo_square", "campo_fiori"]


var _tomasz_i := 0
var _posted := false


func _init() -> void:
	every = 1.0


## One look (the sim's own: the same call every 1.0 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("guard"))


func _of(g: Game, t: int, kinds: Array) -> Array:
	return g.units.filter(func(u) -> bool: return not u.dead and u.team == t and kinds.has(u.kind))


func _play(g: Game, r: MissionRun, gt: int) -> void:
	var muskets := _of(g, gt, ["musketeer"])
	var guns := _of(g, gt, ["cannon"])
	var riders := _of(g, gt, ["cuirassier"])
	# the guard at the bridges' west feet (once; new muskets go to the post with fewest)
	if not _posted:
		_posted = true
		var i := 0
		for b in BRIDGE_POST:
			var n: int = BRIDGE_POST[b]
			var us: Array = muskets.slice(i, i + n)
			i += n
			for u in us:
				u.set_meta("post", b)
			g.group_move(us, r.area_rect(b + "_w").get_center() + Vector2(-80, 0), true)
		if guns.size() >= 2:
			guns[0].set_meta("post", "ponte_ripetta")
			guns[1].set_meta("post", "ponte_sisto")
			g.group_move([guns[0]], r.area_rect("ponte_ripetta_w").get_center() + Vector2(-150, 0), false)
			g.group_move([guns[1]], r.area_rect("ponte_sisto_w").get_center() + Vector2(-150, 0), false)
	for u in muskets:
		if not u.has_meta("post"):
			var best := "ponte_sant_angelo"
			var bn := 999
			for b in BRIDGE_POST:
				var n := muskets.filter(func(x) -> bool: return String(x.get_meta("post", "")) == b).size()
				if n < bn:
					bn = n
					best = b
			u.set_meta("post", best)
			g.group_move([u], r.area_rect(best + "_w").get_center() + Vector2(-80, 0), true)
	for u in guns:
		if u.tesla_mode == "packed" and u.velocity.length() < 2.0 and u.order != "move":
			u.cmd_deploy()
	# the King stays in the castle's yard
	for k in r.tagged("king"):
		if k.position.distance_to(r.area_rect("castel_yard").get_center()) > 120.0:
			g.group_move([k], r.area_rect("castel_yard").get_center(), false)
	# train Missionaries (two) and Musketeers with the gold
	var p: Dictionary = g.players[gt]
	var church: Array = r.tagged("santo_spirito")
	var barracks: Array = r.tagged("barracks")
	if r.fired.has("part2") and _of(g, gt, ["missionary"]).size() < 3 and not church.is_empty() and church[0].queue.is_empty():
		g.train(church[0], "missionary")
	if int(p["gold"]) >= 120 and not barracks.is_empty() and barracks[0].queue.size() < 2:
		g.train(barracks[0], "musketeer")
	if not r.fired.has("part2"):
		return
	# Father Tomasz's tour with the riders round him
	var tz: Array = r.tagged("tomasz")
	if not tz.is_empty():
		var t: Unit = tz[0]
		var goal := "castel_yard"
		while _tomasz_i < TOUR.size() and _called(r, TOUR[_tomasz_i]):
			_tomasz_i += 1
		if _tomasz_i < TOUR.size():
			goal = TOUR[_tomasz_i]
		var at := r.area_rect(goal).get_center()
		if t.position.distance_to(at) > 60.0:
			g.group_move([t], at, false)
		var home := _tomasz_i >= TOUR.size()
		for rd in riders:
			if home:
				# the tour done: the riders put out the nearest fire on the east bank (they stand by the house)
				var fire: Variant = _nearest_fire(r, rd.position)
				if fire != null:
					var spot: Vector2 = fire.center() + Vector2(0, 40)
					if rd.position.distance_to(spot) > 30.0:
						g.group_move([rd], spot, false)
					continue
			if rd.position.distance_to(t.position) > 140.0:
				g.group_move([rd], t.position, true)
	# the trained Missionaries go to the squares Tomasz will reach last
	var ms := _of(g, gt, ["missionary"]).filter(func(u) -> bool: return not r.tagged("tomasz").has(u))
	var far := ["campo_fiori", "popolo_square"]
	for i in ms.size():
		var sq: String = far[i % far.size()]
		if _called(r, sq):
			sq = "steps"
		var at2 := r.area_rect(sq).get_center()
		if ms[i].position.distance_to(at2) > 60.0:
			g.group_move([ms[i]], at2, false)


func _nearest_fire(r: MissionRun, at: Vector2) -> Variant:
	var best: Variant = null
	var bd := INF
	for b in r.tagged("houses"):
		if r.is_burning(b) and b.center().distance_to(at) < bd:
			bd = b.center().distance_to(at)
			best = b
	return best


func _called(r: MissionRun, square: String) -> bool:
	var q := String({"navona": "parione", "popolo_square": "campo_marzio", "campo_fiori": "regola"}.get(square, ""))
	return q == "" or r.fired.has("call_" + q) or r.fired.has("flee_" + q) or r.fired.has("smoke_" + q) or r.tagged("people_" + q).is_empty()
