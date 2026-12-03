extends RefCounted
## THE STRAY DETECTOR (job ai-strays, docs/ai_strays.md). A measuring tool only: tools/qa_match.gd calls tick() once a
## second and puts report() into result.json "strays". It changes no rule. For every computer side it counts the
## unit-seconds its units spend doing "stray" things, a run counted only once it lasts its kind's least length:
##  idle_open   a fighting unit standing still (idle / hold) out in the open: away from every building or rooted creature
##              of its side (HOME_R) and from any group of ARMY_N of its fighters (ARMY_R), no enemy in reach; 20 s+.
##  lone_far    a fighting unit out alone (at most LONE_N of its side's fighters within LONE_R, itself counted) far from
##              home (FAR_R from every structure of its side), on the move or chasing; 15 s+. The ones whose last order
##              came from a scout part are kept apart ("scout" in the source).
##  ignored     a fighting unit standing (idle / hold / gather) with a ground enemy in its reach and no target; 3 s+.
##  intruder    an enemy fighter (worth at most INTRUDER_MAX together with its friends near) standing on this side's
##              ground (HOME_R of its structures), seen, none of this side's fighters within ANSWER_R, while this side
##              has an army worth 2x it; 20 s+ (counted per intruder).
##  waiting     the side's army is worth 2x the enemy's and 1,500+, after 8:00, and 70% of it (by value) stands still;
##              30 s+ (a side-second, not a unit-second).
##  idle_worker a worker with nothing to do (idle, standing); 10 s+.
## Every run that reaches its length is an "episode": when, where (cell), the unit, and the computer part that gave it
## its last order (Unit.src, the tag Game.ai_src) and how long before. Examples are kept (the first 40 of a kind a side).

const T := float(Defs.TILE)
const HOME_R := 14.0 * T
const ARMY_R := 8.0 * T
const ARMY_N := 4
const LONE_R := 10.0 * T
const LONE_N := 2
const FAR_R := 40.0 * T
const ANSWER_R := 12.0 * T
const INTRUDER_MAX := 400.0
const MIN := {"idle_open": 20.0, "lone_far": 15.0, "ignored": 3.0, "intruder": 20.0, "waiting": 30.0, "idle_worker": 10.0}
const KINDS := ["idle_open", "lone_far", "ignored", "intruder", "waiting", "idle_worker"]
const KEEP := 40

var g: Game
var n := 2
var run := {}                 # "kind:team:id" -> [start clock, seconds, unit kind, cell, src, src age, extra]
var secs := {}                # team -> kind -> unit-seconds in runs that reached their length
var eps := {}                 # team -> kind -> episodes
var minute := {}              # team -> kind -> Array of seconds a minute
var src_s := {}               # team -> kind -> src -> seconds
var examples := {}            # team -> kind -> Array of the first KEEP episodes
var ai_teams := {}            # teams played by a computer


func _init(game: Game, players: int) -> void:
	g = game
	n = players
	for a in g.ais:
		ai_teams[a.team] = true
	for tm in n:
		secs[tm] = {}
		eps[tm] = {}
		minute[tm] = {}
		src_s[tm] = {}
		examples[tm] = {}
		for k in KINDS:
			secs[tm][k] = 0.0
			eps[tm][k] = 0
			var arr: Array = []
			arr.resize(41)
			arr.fill(0.0)
			minute[tm][k] = arr
			src_s[tm][k] = {}
			examples[tm][k] = []


static func fighter(u: Unit) -> bool:
	if u.dead or u.off_field or u.aboard != null or u.is_worker() or not u.has_attack():
		return false
	if u.kind == "horse" or u.kind == "messenger" or u.kind == "gun_crewman":
		return false
	if u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u) or u.kind == "rootmaw" or u.kind == "mound_turtle"):
		return false        # (her and the creatures that root for the economy are the Brood's buildings, rooted or walking)
	return true


func _structures(tm: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for b in g.buildings:
		if b.team == tm and not b.dead:
			out.append(b.center())
	for u in g.units:
		if u.team == tm and not u.dead and u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
			out.append(u.position)
	return out


static func _near(p: Vector2, pts: PackedVector2Array, r: float) -> bool:
	var r2 := r * r
	for q in pts:
		if q.distance_squared_to(p) <= r2:
			return true
	return false


static func _count_near(p: Vector2, pts: PackedVector2Array, r: float) -> int:
	var r2 := r * r
	var c := 0
	for q in pts:
		if q.distance_squared_to(p) <= r2:
			c += 1
	return c


func _still(u: Unit) -> bool:
	return u.velocity.length() < 6.0 and (u.order == "idle" or u.order == "hold")


func _reach(u: Unit) -> float:
	return float(u.d.get("range", 0.0)) + u.radius + 16.0


func tick() -> void:
	var now := g.clock
	var seen := {}
	var fighters := {}        # team -> Array of fighters
	var fpos := {}            # team -> positions
	var value := {}           # team -> army value
	var homes := {}
	for tm in n:
		fighters[tm] = []
		fpos[tm] = PackedVector2Array()
		value[tm] = 0.0
		homes[tm] = _structures(tm)
	for u in g.units:
		if u.team < 0 or u.team >= n or not fighter(u):
			continue
		fighters[u.team].append(u)
		fpos[u.team].append(u.position)
		value[u.team] += float(Game.unit_value(u))
	for tm in n:
		if not ai_teams.has(tm):
			continue
		var home: PackedVector2Array = homes[tm]
		var mine: Array = fighters[tm]
		var my_pos: PackedVector2Array = fpos[tm]
		var foes: Array = []
		var foe_v := 0.0
		for o in n:
			if o != tm and g.hostile(tm, o):
				foes.append_array(fighters[o])
				foe_v += value[o]
		var still_v := 0.0
		for u: Unit in mine:
			var p: Vector2 = u.position
			var at_home := _near(p, home, HOME_R)
			if _still(u):
				still_v += float(Game.unit_value(u))
			# ignored: a ground enemy in reach, no target
			var foe_in := false
			var foe_k := ""
			for f: Unit in foes:
				if not f.is_air() and f.edge_distance(p) <= _reach(u):
					foe_in = true
					foe_k = f.kind
					break
			if foe_in and u.target == null and (u.order == "idle" or u.order == "hold" or u.order == "gather"):
				_on(seen, "ignored", tm, u, now, "%s %s%s" % [u.order, foe_k, " dry" if u.ammo_dry() else ""])      # (the text only)
			if _still(u) and not at_home and not foe_in and _count_near(p, my_pos, ARMY_R) < ARMY_N:
				_on(seen, "idle_open", tm, u, now, "")
			if not _still(u) and not _near(p, home, FAR_R) and _count_near(p, my_pos, LONE_R) <= LONE_N:
				var chase: bool = u.order == "attack" and u.target is Unit
				_on(seen, "lone_far", tm, u, now, "chase" if chase else u.order)
		# intruders: enemy fighters standing on our ground, unanswered while we could answer
		for f: Unit in foes:
			if not _near(f.position, home, HOME_R) or not g.is_visible_to(tm, f.position):
				continue
			var grp := 0.0
			for f2: Unit in foes:
				if f2.position.distance_squared_to(f.position) <= LONE_R * LONE_R:
					grp += float(Game.unit_value(f2))
			if grp > INTRUDER_MAX or value[tm] < 2.0 * grp:
				continue
			if _count_near(f.position, my_pos, ANSWER_R) > 0:
				continue
			_on(seen, "intruder", tm, f, now, "%d" % int(grp))
		# waiting while clearly ahead
		if now >= 480.0 and value[tm] >= 1500.0 and value[tm] >= 2.0 * foe_v and still_v >= 0.7 * value[tm]:
			_on_side(seen, "waiting", tm, now, "%d v %d" % [int(value[tm]), int(foe_v)])
		# idle workers
		for u in g.units:
			if u.team == tm and not u.dead and u.is_worker() and u.aboard == null and u.order == "idle" and u.velocity.length() < 6.0:
				_on(seen, "idle_worker", tm, u, now, "")
	# runs not seen this second end
	for key in run.keys():
		if not seen.has(key):
			_close(key)


func _on(seen: Dictionary, kind: String, tm: int, u: Unit, now: float, extra: String) -> void:
	var key := "%s:%d:%d" % [kind, tm, u.get_instance_id()]
	seen[key] = true
	if not run.has(key):
		var c := Vector2i(int(u.position.x / T), int(u.position.y / T))
		run[key] = [now, 0.0, u.kind, [c.x, c.y], u.src, int(now - u.src_t) if u.src_t >= 0.0 else -1, extra]
	_step(key, kind, tm, now)


func _on_side(seen: Dictionary, kind: String, tm: int, now: float, extra: String) -> void:
	var key := "%s:%d:side" % [kind, tm]
	seen[key] = true
	if not run.has(key):
		run[key] = [now, 0.0, "army", [-1, -1], "", -1, extra]
	_step(key, kind, tm, now)


func _step(key: String, kind: String, tm: int, now: float) -> void:
	var r: Array = run[key]
	r[1] = float(r[1]) + 1.0
	var mn := mini(int(now / 60.0), 40)
	var need: float = MIN[kind]
	if float(r[1]) < need:
		return
	var add := 1.0 if float(r[1]) > need else need          # (the run's first seconds count once it reaches its length)
	secs[tm][kind] += add
	minute[tm][kind][mn] += add
	var s := String(r[4]) if String(r[4]) != "" else "none"
	src_s[tm][kind][s] = float(src_s[tm][kind].get(s, 0.0)) + add


func _close(key: String) -> void:
	var r: Array = run[key]
	run.erase(key)
	var parts := key.split(":")
	var kind := parts[0]
	var tm := int(parts[1])
	if float(r[1]) < float(MIN[kind]):
		return
	eps[tm][kind] += 1
	if examples[tm][kind].size() < KEEP:
		examples[tm][kind].append({"t": int(r[0]), "len": int(r[1]), "unit": r[2], "cell": r[3], "src": r[4], "src_age": r[5], "x": r[6]})


func report() -> Dictionary:
	for key in run.keys():
		_close(key)
	var out := {}
	for tm in n:
		if not ai_teams.has(tm):
			continue
		var m := {}
		for k in KINDS:
			var mins: Array = minute[tm][k]
			m[k] = mins.map(func(x) -> int: return int(x))
		out[str(tm)] = {"secs": secs[tm].duplicate(), "eps": eps[tm].duplicate(), "minute": m, "src": src_s[tm].duplicate(true), "examples": examples[tm].duplicate(true)}
	return out
