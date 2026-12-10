extends CampaignPilot
## The campaign pilot of b01_specimen (campaign-watch, docs/campaign_watch.md): plays the player's side when the computer
## plays the mission (WATCH, LET THE COMPUTER PLAY, a computer seat). Moved from tools/sim_campaign_b01.gd, which
## drives it too (one copy). think() is called every `every` seconds of match time.

var rush := false
var _go_t := -1.0          # (when the pack set off for the station)
var _maw_sent := false
var _state := "build"       # build (home, rooted), out (to the edge, the roar), clear (the yard's guns), nest, home
var _rebuilds := 0
var _guard := {}           # (pilot-fixes) instance ids of the Raptors left at the den with the Old Mother
const GUARD := 6


func _init() -> void:
	every = 1.0


## One look (the sim's own: the same call every 1.0 s).
func think(g: Game, r: MissionRun) -> void:
	_play(g, r, r.team_index("sire"))


func _hp(r: MissionRun, tag: String) -> String:
	var t := r.tagged(tag)
	return "DEAD" if t.is_empty() else str(int(t[0].hp))


func _army(g: Game, t: int) -> Array:
	return g.units.filter(func(u): return not u.dead and u.team == t and not u.is_worker() and not BroodNew.ROOTERS.has(u.kind) and u.kind != "brood_egg")


func _go(g: Game, us: Array, p: Vector2, fight := true) -> void:
	var idle: Array = us.filter(func(u): return u.position.distance_to(p) > 120.0 and (u.velocity.length() < 5.0 or u.order == "idle"))
	if not idle.is_empty():
		g.group_move(idle, p, fight)


## A spot for `k` round `c` (rings out from `r0` to `r1` tiles) where `u` may root (BroodRoot's own rules).
func _spot(g: Game, t: int, k: String, c: Vector2, u: Unit, r0: int, r1: int) -> Vector2:
	for rad in range(r0, r1 + 1):
		for i in 16:
			var a := TAU * float(i) / 16.0
			var p := BroodRoot.snap(k, c + Vector2(cos(a), sin(a)) * rad * Defs.TILE, 1.0)
			if BroodRoot.place_problem(g, t, k, p, u, false, 1.0) == "":
				return p
	return Vector2.INF


func _play(g: Game, r: MissionRun, me: int) -> void:
	var q := BroodNew.queen(g, me)
	var sire_l: Array = r.tagged("sire")
	if q == null or sire_l.is_empty():
		return
	var sire: Unit = sire_l[0]
	var army := _army(g, me).filter(func(u): return u != sire)
	# (pilot-fixes) THE DEN GUARD: when the pack sets off, six Raptors stay with the Old Mother: the rival's hunters come
	# at the den the moment the Sire leaves it (hunters_0) and chewed her to death while the pack was away
	if _state == "build":
		_guard.clear()
	else:
		var guard := army.filter(func(u): return _guard.has(u.get_instance_id()))
		army = army.filter(func(u): return not _guard.has(u.get_instance_id()))
		_den_guard(g, me, q, guard)
	var grubs: Array = g.units.filter(func(u): return not u.dead and u.team == me and u.kind == "grub" and u.order != "nb_morph")
	var turtles := r.count({"team": "sire", "kind": "mound_turtle"}) + g.units.filter(func(u): return u.team == me and u.order == "nb_morph").size()
	var den := r.area_rect("den").get_center()
	var home_nest := sire.position.distance_to(q.position) < 9.0 * Defs.TILE
	# THE ECONOMY (while she is not out of her pen): grubs to 10, a second Rootmaw, Mound Turtles when the supply runs
	# short, Raptors with the rest (only while the Sire is rooted beside the Old Mother)
	if not r.fired.has("broken"):
		var room := int(g.players[me]["cap"]) - g.supply_used(me)
		var maws := r.count({"team": "sire", "kind": "rootmaw"}) + g.units.filter(func(u): return u.team == me and u.order == "nb_morph" and String(u.nb.get("mk", "")) == "rootmaw").size()
		if room < 4 and turtles < 4 and not grubs.is_empty() and int(g.players[me]["gold"]) >= 100:
			var tp := _spot(g, me, "mound_turtle", q.position, grubs[0], 8, 14)
			if tp != Vector2.INF:
				BroodRoot.start_morph(grubs[0], "mound_turtle", tp)
		elif maws < 2 and g.clock > 40.0 and int(g.players[me]["gold"]) >= 75 and not grubs.is_empty() and not _maw_sent:
			var mp := _spot(g, me, "rootmaw", q.position, grubs[0], 5, 12)
			if mp != Vector2.INF:
				BroodRoot.start_morph(grubs[0], "rootmaw", mp)
				_maw_sent = true
		elif r.count({"team": "sire", "kind": "grub"}) < 10 and int(g.players[me]["gold"]) >= 50:
			BroodNew.lay(g, q, "grub")
		elif BroodNew.rooted(sire) and home_nest:
			BroodNew.lay(g, q, "raptor")
	# 1. ROOT the Sire in the Old Mother's father range (and again whenever he comes home to rebuild)
	var want := 6 if rush else 24
	if _state == "build":
		if not BroodNew.rooted(sire):
			if sire.order != "nb_root":
				var p := _spot(g, me, "tyrannosaur", q.position, sire, 3, 7)
				if p != Vector2.INF:
					sire.give({"o": "nb_root", "p": p}, false)
			return
		_go(g, army, den + Vector2(220, 60))
		if r.fired.has("laid") and (army.size() >= want + (GUARD if not rush else 0) or g.clock > 1200.0):
			_state = "out"
			if _go_t < 0.0:
				_go_t = g.clock
			if not rush:
				var by_mother := army.duplicate()
				by_mother.sort_custom(func(a, b): return a.position.distance_to(q.position) < b.position.distance_to(q.position))
				for u in by_mother.slice(0, mini(GUARD, army.size() - want)):
					_guard[u.get_instance_id()] = true
		return
	# the pack spent: the Sire goes home to rebuild (his nest by the Old Mother) unless she is already out
	if army.size() < 4 and not r.fired.has("broken") and not (BroodNew.rooted(sire) and int(r.counters.get("eggs", 0)) >= 2):
		_state = "build"
		_rebuilds += 1
		if BroodNew.rooted(sire):
			BroodNew.uproot(sire, false)
		return
	if BroodNew.rooted(sire) and _state in ["out", "home"]:
		BroodNew.uproot(sire, false)
		return
	var west := r.area_rect("jar_w").get_center()
	var above := Vector2(62, 47) * Defs.TILE
	if _state == "out":
		# by the west: the forest's edge at the west jar (away from the rival's den), the roar there, then east above the station
		var to := west if not r.fired.has("roar_heard") else above
		_lead(g, sire, army, to)
		if r.fired.has("roar_heard") and sire.position.distance_to(above) < 160.0:
			_state = "clear"
		return
	if r.fired.has("broken"):
		_state = "home"
	if _state == "clear":
		var pen := r.area_rect("pen").get_center()
		var foes := [r.team_index("station"), r.team_index("garrison")]
		var guns: Array = g.units.filter(func(u): return not u.dead and foes.has(u.team) and u.kind in ["musketeer", "dismounted"] and not u.spared and u.position.distance_to(pen) < 560.0)
		if guns.is_empty():
			_state = "nest"
		else:
			for u in army:
				if u.target == null or not is_instance_valid(u.target) or u.target.dead:
					u.cmd_attack(guns[0])
			return
	if _state == "nest":
		var pen := r.area_rect("pen").get_center()
		# the pack keeps round him: anything that comes at the rooted Sire first, then the gate
		# (only what is coming at the pack or close by: a garrison holding in its fort out of reach is not a threat, and
		# chasing it kept the pack off the gate for good: roster-ladder's runs, on main too)
		var threats: Array = g.units.filter(func(u): return _threat(g, u, me, sire))
		if not threats.is_empty():
			threats.sort_custom(func(a, b): return a.position.distance_to(sire.position) < b.position.distance_to(sire.position))
			for u in army:
				if u.target == null or not is_instance_valid(u.target) or u.target.dead or u.target is Building:
					u.cmd_attack(threats[0])
			return
		_go(g, army, pen + Vector2(60, -60))
		if not BroodNew.rooted(sire) and sire.order != "nb_root":
			var p := _spot(g, me, "tyrannosaur", r.area_rect("nest").get_center(), sire, 0, 6)
			if p != Vector2.INF:
				sire.give({"o": "nb_root", "p": p}, false)
			else:
				g.group_move([sire], r.area_rect("nest").get_center(), false)
		var gate: Array = r.tagged("pen_gate")
		if r.obj.get("gate", "") == "active" and not gate.is_empty():
			# (pilot-fixes) the gate is one tile on the pen's WEST side: the pack gathers west of it first (sent straight at
			# it from the nest they crowded the pen's far side and some runs never scratched it), then the near ones bite
			var gc: Vector2 = gate[0].center()
			var muster := gc + Vector2(-3.0 * Defs.TILE, 0)
			for u in army:
				if u.position.distance_to(gc) < 4.0 * Defs.TILE:
					if u.target != gate[0]:
						u.cmd_attack(gate[0])
				elif u.position.distance_to(muster) > 2.0 * Defs.TILE and (u.order_point.distance_to(muster) > Defs.TILE or u.velocity.length() < 5.0):
					g.group_move([u], muster, false)
				elif u.target != gate[0]:
					u.cmd_attack(gate[0])
		return
	if _state == "home":
		# 6. HOME: the Sire up and back to the den by the west; the pack round him. A fight at the den (the rival's push
		# at the Old Mother): the pack goes in first, the Sire waits out of it
		var at_den: Array = g.units.filter(func(u): return not u.dead and g.hostile(u.team, me) and u.position.distance_to(q.position) < 14.0 * Defs.TILE)
		if not at_den.is_empty() and army.size() >= 3:
			_go(g, army, at_den[0].position)
			if sire.position.distance_to(q.position) < 24.0 * Defs.TILE and sire.position.distance_to(at_den[0].position) < 10.0 * Defs.TILE:
				g.group_move([sire], sire.position + (sire.position - at_den[0].position).normalized() * 160.0, false)
			elif sire.position.distance_to(q.position) < 22.0 * Defs.TILE:
				g.group_move([sire], sire.position, false)
			return
		var to := den if sire.position.y < 44.0 * Defs.TILE or sire.position.distance_to(west) < 200.0 else west
		if sire.position.x < 40.0 * Defs.TILE and sire.position.y > 40.0 * Defs.TILE:
			to = Vector2(24, 30) * Defs.TILE if sire.position.y > 32.0 * Defs.TILE else den
		_lead(g, sire, army, to)


## (pilot-fixes) The den guard: anything hostile near the Old Mother first, else stand round her.
func _den_guard(g: Game, me: int, q: Unit, guard: Array) -> void:
	if guard.is_empty():
		return
	var foes: Array = g.units.filter(func(u): return not u.dead and g.hostile(u.team, me) and not u.spared and u.kind != "brood_egg" and u.position.distance_to(q.position) < 14.0 * Defs.TILE)
	if not foes.is_empty():
		foes.sort_custom(func(a, b): return a.position.distance_to(q.position) < b.position.distance_to(q.position))
		for u in guard:
			if u.target == null or not is_instance_valid(u.target) or u.target.dead or u.target is Building:
				u.cmd_attack(foes[0])
		return
	_go(g, guard, q.position + Vector2(3.0 * Defs.TILE, 2.0 * Defs.TILE))


## The Sire walks to `to` with the pack round him (attack-moving), waiting for stragglers.
func _lead(g: Game, sire: Unit, army: Array, to: Vector2) -> void:
	var near := army.filter(func(u): return u.position.distance_to(sire.position) < 260.0).size()
	if near < army.size() / 2 and sire.position.distance_to(to) > 200.0:
		g.group_move([sire], sire.position, false)
		_go(g, army, sire.position)
		return
	if sire.position.distance_to(to) > 90.0 and (sire.order == "idle" or sire.velocity.length() < 5.0 or sire.order_point.distance_to(to) > 60.0):
		g.group_move([sire], to, true)
	_go(g, army, sire.position + (to - sire.position).limit_length(120.0))


## A threat to the rooted Sire (the "nest" step): an enemy within 420 px that is close (200) or going for the pack.
func _threat(g: Game, u: Unit, me: int, sire: Unit) -> bool:
	if u.dead or not g.hostile(u.team, me) or u.spared or u.kind == "brood_egg":
		return false
	var d := u.position.distance_to(sire.position)
	if d >= 420.0:
		return false
	if d < 200.0:
		return true
	return u.target != null and is_instance_valid(u.target) and not u.target.dead and u.target.team == me

