extends CampaignPilot
## The campaign pilot of a03b_smugglers (campaign-watch, docs/campaign_watch.md): plays the player's side when the
## computer plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Made from a03_plateau's pilot; the sim
## tools/sim_campaign_a03b.gd drives it too (one copy). think() is called every `every` seconds of match time.

var until := 1500.0
var answer := "drawn"
var route := "chimney"
var _leg := 0
var _plan: Array = []
var _hunt_from := -1.0




func _init() -> void:
	sides = ["party", "nest"]
	every = 0.75


## One look (the sim's own: the same call every 0.75 s).
func think(g: Game, r: MissionRun) -> void:
	var pt := r.team_index("party")
	var nt := r.team_index("nest")
	if side_of(r) == "nest":
		_play_nest(g, r, pt, nt)
	else:
		_play_party(g, r, pt, nt)


func _left(g: Game, r: MissionRun, cn: String) -> String:
	return "%ds" % int(float(r.clocks[cn]) - g.clock) if r.clocks.has(cn) else "-"


func _people(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind in ["musketeer", "labourer", "dismounted"])


func _hunters(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and u.kind in ["raptor", "spitter", "tyrannosaur", "dilophosaurus"])


func _nearest_foe(g: Game, u: Unit, sides: Array, reach: float, r: MissionRun) -> Unit:
	var best: Unit = null
	var bd := reach
	for f in g.units:
		if f.dead or f.kind == "horse" or f.spared or f.has_meta("mission_asleep") or not sides.has(r.side_of_team(f.team)):
			continue
		var d := u.position.distance_to(f.position)
		if d < bd:
			bd = d
			best = f
	return best


## The party's player: up the chimney (or the ledge), the three marks with the men round Valadares (fighting what comes
## near him; the sleeping sentries are not foes, so they are passed by), the map answered, then down the other way to the
## boat with everyone; Mendonca waits at the cove.
func _play_party(g: Game, r: MissionRun, pt: int, nt: int) -> void:
	var v: Array = r.tagged("valadares")
	if v.is_empty():
		return
	var val: Unit = v[0]
	if not r.choice_open.is_empty() and String(r.choice_open.get("id", "")) == "map":
		r.choose("map", answer)
	var escort: Array = _people(g, pt).filter(func(u): return u != val and u.kind != "labourer")
	var others: Array = _people(g, pt).filter(func(u): return u != val and u.kind == "labourer")
	if _plan.is_empty():
		var up := ["trail_w", "chimney_foot", "chimney_in", "chimney_top"] if route == "chimney" else ["trail_e", "ledge_foot", "ledge_top"]
		var marks := ["watch", "rim", "spring"] if route == "chimney" else ["spring", "rim", "watch"]
		_plan = up + marks
		_leg = 0
	if r.fired.has("part3") and _hunt_from < 0.0 and r.flags.has("sire_way"):
		_hunt_from = g.clock
		# (down the way the Sire did NOT come up: across the top)
		if String(r.flags.get("sire_way", "chimney")) == "chimney":
			_plan = ["mid_top", "ledge_top", "ledge_foot", "trail_e", "cove"]
		else:
			_plan = ["mid_top", "chimney_top", "chimney_in", "chimney_foot", "trail_w", "cove"]
		_leg = 0
		print("SIM part 3 at %d: the Sire up the %s, down by %s (Valadares at %s, sire_w at %s, sire at %s)" % [g.clock, r.flags.get("sire_way", "?"), _plan[1],
			g.cell_of(val.position), r.fired.get("sire_w", -1), g.cell_of(r.tagged("sire")[0].position) if not r.tagged("sire").is_empty() else "-"])
	var goal := r.area_rect(String(_plan[_leg]))
	var here := goal.grow(-8).has_point(val.position)
	if here:
		var wp := String(_plan[_leg])
		if wp in ["spring", "rim", "watch"] and not r.fired.has("mark_" + wp):
			pass        # (he stays until the mark is taken)
		elif _leg + 1 < _plan.size():
			_leg += 1
			goal = r.area_rect(String(_plan[_leg]))
			here = false
	# the hero walks; the escort keeps round him and fights what comes near him
	if not here and (val.velocity.length() < 5.0 or val.order_point.distance_to(goal.get_center()) > 40.0):
		g.group_move([val], goal.get_center(), false)
	for u in escort:
		var f := _nearest_foe(g, u, ["nest", "rival"], 6.0 * Defs.TILE, r)
		if f and (u.target == null or not is_instance_valid(u.target) or u.target.dead):
			u.cmd_attack(f)
		elif f == null and u.position.distance_to(val.position) > 3.0 * Defs.TILE:
			g.group_move([u], val.position + Vector2(randf_range(-40, 40), randf_range(-40, 40)), false)
	for u in others:
		if r.tagged("mendonca").has(u):
			if r.fired.has("part3") and not r.area_rect("cove").has_point(u.position) and u.velocity.length() < 5.0:
				g.group_move([u], r.area_rect("cove").get_center(), false)
			continue
		if u.position.distance_to(val.position) > 2.5 * Defs.TILE:
			g.group_move([u], val.position, false)
	# at the landing: everyone in, then Valadares
	if r.fired.has("part3") and r.area_rect("cove").has_point(val.position):
		for u in escort + others:
			if u.velocity.length() < 5.0:
				g.group_move([u], r.area_rect("cove").get_center(), false)


## The nest's player: nothing to do while it sleeps (the grubs gather by themselves); from Part 3 every hunter and the
## Sire at Valadares (the nearest of the party on the way).
func _play_nest(g: Game, r: MissionRun, pt: int, nt: int) -> void:
	if not r.fired.has("part3"):
		return
	var v: Array = r.tagged("valadares")
	for u in _hunters(g, nt):
		if u.has_meta("mission_asleep"):
			continue
		var f := _nearest_foe(g, u, ["party"], 5.0 * Defs.TILE, r)
		if f == null and not v.is_empty():
			f = v[0]
		if f and (u.target == null or not is_instance_valid(u.target) or u.target.dead or u.target != f):
			if u.target == null or not is_instance_valid(u.target) or u.target.dead or u.target == v[0] or f.position.distance_to(u.position) < 3.0 * Defs.TILE:
				u.cmd_attack(f)
