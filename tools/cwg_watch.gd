extends RefCounted
## CROWN WAVE GUNS, the measure (job crown-wave-guns, docs/crown_wave_guns.md). A measuring tool only: tools/qa_match.gd
## calls tick() once a second and puts report() into result.json "cwg". It changes no rule.
##  LONE GUNS: every Crown Field Cannon / Mortar out in the field (more than OUT_R from every building of its own) with no
##    armed Crown soldier (not a gun, not a worker) within LONE_R: a lone gun-second; NEAR when an armed enemy soldier is
##    within NEAR_R of it or an enemy building within BLD_R (the owner's picture: two guns alone by the Clockwork's base).
##    Its runs (start, length, the most it saw near, how it ended: died / joined / home) and the guns that died lone.
##  TRACE (`cwgtrace:<from s>-<to s>`): every 2 s in that window a line per Crown computer: its wave, its line's state, every
##    gun of it (where, set or limbered, its order, its target, the nearest enemy soldier), and every other computer's army
##    state, printed to stdout.

const LONE_R := 350.0
const OUT_R := 900.0
const NEAR_R := 900.0
const BLD_R := 700.0
const GUNS := ["cannon", "mortar"]

var g: Game
var n := 2
var lone_s := {}                # team -> gun-seconds lone in the field
var near_s := {}                # team -> ... with the enemy near
var runs: Array = []            # finished runs: {team, t0, len, near, foe_max, end}
var _run := {}                  # unit id -> run on
var died_lone := {}             # team -> guns that died in a lone run
var guns_lost := {}             # team -> guns that died at all
var _alive := {}                # unit id -> team
var trace_from := -1.0
var trace_to := -1.0
var _next_trace := 0.0


func _init(game: Game, _tree, players: int) -> void:
	g = game
	n = players
	for tm in n:
		lone_s[tm] = 0.0
		near_s[tm] = 0.0
		died_lone[tm] = 0
		guns_lost[tm] = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cwgtrace:"):
			var p: PackedStringArray = a.substr(9).split("-")
			trace_from = float(p[0])
			trace_to = float(p[1]) if p.size() > 1 else 99999.0


func _crown(tm: int) -> bool:
	return tm >= 0 and tm < n and String(g.factions[tm]) == "crown"


func _armed_soldier(o: Unit) -> bool:
	return not o.dead and not o.off_field and not o.is_worker() and o.has_attack() and not GUNS.has(o.kind) \
		and o.kind != "powder_wagon"


func _own_bld_near(tm: int, p: Vector2, r: float) -> bool:
	for b in g.buildings:
		if b.team == tm and not b.dead and b.center().distance_to(p) < r:
			return true
	return false


func _foe_bld_near(tm: int, p: Vector2, r: float) -> bool:
	for b in g.buildings:
		if not b.dead and b.team >= 0 and g.hostile(b.team, tm) and b.center().distance_to(p) < r:
			return true
	return false


func tick() -> void:
	var seen := {}
	for u in g.units:
		if not GUNS.has(u.kind) or not _crown(u.team) or u.dead or u.off_field:
			continue
		var id: int = u.get_instance_id()
		seen[id] = true
		_alive[id] = u.team
		var friends := false
		var foe_v := 0.0
		for o in g.units_near(u.position, NEAR_R):
			if not _armed_soldier(o):
				continue
			if o.team == u.team:
				if o.position.distance_to(u.position) < LONE_R:
					friends = true
			elif g.hostile(o.team, u.team):
				foe_v += float(Game.unit_value(o))
		var lone := not friends and not _own_bld_near(u.team, u.position, OUT_R)
		if lone:
			var near := foe_v > 0.0 or _foe_bld_near(u.team, u.position, BLD_R)
			lone_s[u.team] += 1.0
			if near:
				near_s[u.team] += 1.0
			if not _run.has(id):
				_run[id] = {"team": u.team, "t0": int(g.clock), "len": 0, "near": 0, "foe_max": 0}
			var r: Dictionary = _run[id]
			r["len"] += 1
			if near:
				r["near"] += 1
			r["foe_max"] = maxi(int(r["foe_max"]), int(foe_v))
		elif _run.has(id):
			_close(id, "joined" if friends else "home")
	for id in _alive.keys():
		if seen.has(id):
			continue
		var tm: int = int(_alive[id])
		guns_lost[tm] += 1
		if _run.has(id):
			died_lone[tm] += 1
			_close(id, "died")
		_alive.erase(id)
	if trace_from >= 0.0 and g.clock >= trace_from and g.clock <= trace_to and g.clock >= _next_trace:
		_next_trace = g.clock + 2.0
		_trace()


func _close(id: int, how: String) -> void:
	var r: Dictionary = _run[id]
	_run.erase(id)
	if int(r["len"]) >= 5:
		r["end"] = how
		runs.append(r)


func report() -> Dictionary:
	for id in _run.keys():
		_close(id, "end")
	var out := {}
	for tm in n:
		if not _crown(tm):
			continue
		var rs: Array = runs.filter(func(r) -> bool: return int(r["team"]) == tm)
		out[str(tm)] = {"lone_s": lone_s[tm], "near_s": near_s[tm], "died_lone": died_lone[tm], "guns_lost": guns_lost[tm],
			"runs": rs.size(), "runs_near": rs.filter(func(r) -> bool: return int(r["near"]) > 0).size(), "list": rs}
	return out


static func _mmss(c: float) -> String:
	return "%d:%02d" % [int(c) / 60, int(c) % 60]


func _trace() -> void:
	for a in g.ais:
		if a.team < 0 or a.team >= n:
			continue
		if _crown(a.team):
			var ln = a.get("ln")
			var line := "[cwg %s] P%d crown attacking=%s wave=%d lnst=%s" % [_mmss(g.clock), a.team, str(a._attacking), a._wave_set.size(), ln.st if ln != null else "-"]
			if ln != null and ln._c != Vector2.INF:
				line += " lnc=(%d,%d)" % [int(ln._c.x), int(ln._c.y)]
			print(line)
			for u in g.units:
				if u.team != a.team or u.dead or not GUNS.has(u.kind):
					continue
				var nd := INF
				var men := 0
				for o in g.units_near(u.position, 1200.0):
					if not _armed_soldier(o):
						continue
					if g.hostile(o.team, u.team):
						nd = minf(nd, o.position.distance_to(u.position))
					elif o.team == u.team and o.position.distance_to(u.position) < LONE_R:
						men += 1
				var tg := "-"
				if u.target != null and is_instance_valid(u.target) and not u.target.dead:
					tg = String(u.target.kind) if u.target is Unit else String(u.target.kind)
				print("   gun #%d at (%d,%d) %s order=%s tgt=%s foe=%s men<350=%d wave=%s line=%s" % [u.get_instance_id() % 10000,
					int(u.position.x), int(u.position.y), u.tesla_mode, u.order, tg, "-" if nd == INF else str(int(nd)), men,
					str(a._wave_set.has(u)), str(ln != null and ln._spot.has(u))])
			var men_c := 0
			var mc := Vector2.ZERO
			for u in a._wave_set.keys():
				if is_instance_valid(u) and not u.dead and not GUNS.has(u.kind):
					men_c += 1
					mc += u.position
			if men_c > 0:
				mc /= men_c
				print("   wave men %d at (%d,%d)" % [men_c, int(mc.x), int(mc.y)])
		else:
			var army: Array = g.army(a.team).filter(func(u: Unit) -> bool: return not u.is_worker() and u.has_attack())
			var c := Vector2.ZERO
			for u in army:
				c += u.position
			if not army.is_empty():
				c /= army.size()
			var ph := "-"
			var ag = a.get("army_g")
			if ag != null:
				ph = String(ag.phase)
			var pp := "-"
			var pu = a.get("push")
			if pu != null:
				pp = String(pu.phase)
			print("[cwg %s] P%d %s army %d at (%d,%d) phase=%s push=%s" % [_mmss(g.clock), a.team, String(g.factions[a.team]), army.size(), int(c.x), int(c.y), ph, pp])
