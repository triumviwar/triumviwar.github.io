extends CampaignPilot
## The campaign pilot of d05_aldeia (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_d05.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

const TRAIL := ["trail_1", "trail_2", "trail_3", "trail_4", "trail_5", "trail_6", "trail_7", "fort_gate", "fort_in"]


var fields := ""
var _job := {}          # unit -> its job ("field_w" ...)
var _wp := 0            # Tomasz's waypoint on the trail


func _init() -> void:
	sides = ["crown", "swarm"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	if side_of(r) == "swarm":
		_play_swarm(g, r)
	else:
		_play_crown(g, r)


func _hp(r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	if l.is_empty():
		return "-"
	return "%d" % int(l[0].hp)


func _where(g: Game, r: MissionRun, tag: String) -> String:
	var l: Array = r.tagged(tag)
	return "-" if l.is_empty() else str(g.cell_of(l[0].position))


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


func _fight_or_go(g: Game, u: Unit, t: int, p: Vector2, reach := 7.0) -> void:
	var foe := _nearest_foe(g, t, u.position, reach * Defs.TILE)
	if foe:
		if u.target == null or not is_instance_valid(u.target) or u.target.dead:
			u.cmd_attack(foe)
	elif u.position.distance_to(p) > 2.5 * Defs.TILE:
		_go(g, u, p, true)


## The mission's player.
func _play_crown(g: Game, r: MissionRun) -> void:
	var mt := r.team_index("mission")
	var heroes: Array = r.tagged("tomasz") + r.tagged("tiago")
	var men: Array = g.units.filter(func(u): return not u.dead and u.team == mt and u.kind != "horse" and not heroes.has(u))
	var tz: Array = r.tagged("tomasz")
	if not r.fired.has("part2"):
		# PART 1: one soldier to each field (two to the west, where the first wave comes), the rest on the bluff
		var fields_out := {"field_w": "folk_w", "field_n": "folk_n", "field_r": "folk_r"}
		var sent := {}
		for u in men:
			if _job.has(u):
				sent[_job[u]] = int(sent.get(_job[u], 0)) + 1
		for fa in fields_out:
			var want := 2
			while int(sent.get(fa, 0)) < want:
				var free: Array = men.filter(func(u): return not _job.has(u))
				if free.is_empty():
					break
				_job[free[0]] = fa
				sent[fa] = int(sent.get(fa, 0)) + 1
		for u in men:
			var j: String = String(_job.get(u, ""))
			if j != "" and r.tagged(fields_out[j]).any(func(p): return not r.area_rect("church_yard").has_point(p.position)):
				# escort the field's people in: stand by the last of them
				var last: Unit = null
				for p in r.tagged(fields_out[j]):
					if not r.area_rect("church_yard").has_point(p.position) and (last == null or p.position.distance_to(_mid(r, "church_yard")) > last.position.distance_to(_mid(r, "church_yard"))):
						last = p
				_fight_or_go(g, u, mt, last.position if last else _mid(r, j), 6.0)
			else:
				_fight_or_go(g, u, mt, _mid(r, "bluff_s"), 8.0)
		return
	if not r.fired.has("part3"):
		# PART 2: the relief and four militia ride to the hamlet; the Charge drilled; the rest hold the churchyard
		if not g.has_tech(mt, "charge") and not g.researching(mt, "charge"):
			for b in r.tagged("breeder"):
				g.start_research(b, "charge")
		var hamlet_party: Array = men.filter(func(u): return r.tagged("relief_men").has(u))
		var militia: Array = men.filter(func(u): return not r.tagged("relief_men").has(u))
		hamlet_party += militia.slice(0, 4)
		for u in men:
			if hamlet_party.has(u):
				var goal := _mid(r, "hamlet") if not r.fired.has("hamlet_free") else _mid(r, "causeway")
				if r.fired.has("hamlet_free"):
					# walk back beside the hamlet's people
					var hf: Array = r.tagged("hamlet_folk").filter(func(p): return not r.area_rect("church_yard").has_point(p.position))
					if not hf.is_empty():
						goal = hf[0].position
					else:
						goal = _mid(r, "church_yard")
				_fight_or_go(g, u, mt, goal, 7.0)
			else:
				_fight_or_go(g, u, mt, _mid(r, "church_yard"), 9.0)
		return
	# PART 3: Tomasz walks the trail a little ahead of the people; the soldiers round the column
	if tz.is_empty():
		return
	var t0: Unit = tz[0]
	var ppl: Array = r.tagged("people")
	var back := t0.position
	if not ppl.is_empty():
		var sum := Vector2.ZERO
		for p in ppl:
			sum += p.position
		back = sum / float(ppl.size())
	if _wp < TRAIL.size() and t0.position.distance_to(_mid(r, TRAIL[_wp])) < 2.0 * Defs.TILE:
		_wp += 1
	var wp: Vector2 = _mid(r, TRAIL[mini(_wp, TRAIL.size() - 1)])
	# (wait for the people when they fall behind: 7 tiles)
	if t0.position.distance_to(back) < 7.0 * Defs.TILE or _wp >= TRAIL.size() - 1:
		_go(g, t0, wp)
	elif t0.velocity.length() > 5.0:
		t0.cmd_stop()
	var i := 0
	for u in men:
		var off := Vector2(cos(i * 1.3), sin(i * 1.3)) * (2.0 + float(i % 3)) * Defs.TILE
		_fight_or_go(g, u, mt, back.lerp(t0.position, 0.4) + off, 8.0)
		i += 1
	for ti in r.tagged("tiago"):
		_go(g, ti, back)


func _mid(r: MissionRun, area: String) -> Vector2:
	return r.area_rect(area).get_center()


## The swarm's player: Raptors laid, the pack at the fields at night, the bluff, then the column.
func _play_swarm(g: Game, r: MissionRun) -> void:
	var st := r.team_index("swarm")
	var mom: Array = r.tagged("fwd_mother")
	if mom.is_empty():
		return
	var q: Unit = mom[0]
	if int(g.players[st]["gold"]) >= 160:
		BroodNew.lay(g, q, "raptor")
	var pack: Array = g.units.filter(func(u): return not u.dead and u.team == st and u != q and not (u.kind in BroodNew.ROOTERS) and u.has_attack())
	var prey: Array = r.tagged("people").filter(func(p): return not p.untouchable())
	for u in pack:
		if u.target != null and is_instance_valid(u.target) and not u.target.dead:
			continue
		var best: Unit = null
		for p in prey:
			if best == null or p.position.distance_to(u.position) < best.position.distance_to(u.position):
				best = p
		if best and pack.size() >= 6:
			u.cmd_attack(best)
		elif u.position.distance_to(_mid(r, "mud_bank")) > 6.0 * Defs.TILE and pack.size() < 6:
			_go(g, u, _mid(r, "mud_bank"))
