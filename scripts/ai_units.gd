class_name AIUnits
extends RefCounted
## THE UNIT MANAGER (job ai-strays, docs/ai_strays.md). The computers are many parts (waves, defence, the harass, the
## scout-deny, the punish squads, the finishers, the coaching rules...) and each grabs units for itself; nothing owned
## "where is this unit and should it still be there", so a unit a part let go of, or forgot, stood out in the open or
## walked on after a chase. The manager is the one place that answers it, every LOOK s, for one computer:
##  JOBS. A part that takes units for a job tells the manager (take(u, part, ends)): the job's END is written down with it
##    (a time, a target, a leash past home on the territory map, arrived). When the end comes the manager ends the job
##    itself (the part's release is called) and the unit gets its next job: back to the army / home for a fighter.
##    take() refuses a unit already on another part's job (a unit has ONE job), unless `steal`.
##  NO UNIT WITHOUT A JOB. Every fighter not on a registered job and not with the army is looked at:
##    - STANDING OUT IN THE OPEN (idle or holding, away from home on the territory map, not with ARMY_N of its side's
##      fighters, no enemy in reach) for IDLE_T s: it is sent home, to the army's gathering point (job "home").
##    - A SMALL JOB GONE FAR (alone, LONE_N of its side within LONE_R, chasing a unit, on enemy ground or FAR_R from
##      home), its order from a part that does not own far errands (not a wave, push, raid, harass, scout, finisher, hunt):
##      after CHASE_T s it is called home.
##  ANSWER THE INTRUDER. A small enemy group (INTRUDER_MAX) standing on its ground SEEN for INTRUDER_T s with none of its
##    fighters near and no part after it: the nearest free fighters at home worth ANSWER_K of it go (job "answer", ends
##    when the group is dead, off its ground, or after ANSWER_T s), then home.
##  IDLE HANDS. A worker idle and standing IDLE_W s with no enemy near, out of the alarm: back to work (the side's own
##    rule for an idle worker, AI.idle_worker_job, or the nearest work site).
## It never touches a campaign mission's scripted units, a benchmark player, Easy, or a peaceful computer. THE SWITCH:
## `-- strays:off` (AITerritory.on) plays as before.

const LOOK := 1.0
const IDLE_T := 12.0             # (s) standing out in the open this long: home
const CHASE_T := 8.0             # (s) a small job this far this long: home
const ARMY_N := 4
const ARMY_R := 8.0              # (tiles)
const LONE_N := 2
const LONE_R := 10.0             # (tiles)
const FAR_R := 40.0              # (tiles) from home
const INTRUDER_MAX := 400.0
const INTRUDER_T := 12.0         # (s)
const ANSWER_K := 1.5
const ANSWER_T := 45.0
const ANSWER_R := 4.0            # (tiles) one of ours this near (or one with it as its target) is an answer already
const IDLE_W := 12.0             # (s) an idle worker
const MAX_JOB := 180.0          # (s) a job given with no time of its own ends at the latest after this
const HOME_T := 60.0             # (s) the walk home ends at the latest after this (or arrived)
const ARRIVED := 5.0             # (tiles)
## The parts whose orders send units far on purpose (their own risk, their own end): the sweep's chase rule leaves them.
const FAR_PARTS := ["army/wave", "army/harass", "army/finish", "army/hunt", "raid", "scout", "crown_hold", "crown/siege",
	"crown/mirror", "crown/harass", "cw/push", "cw/raid", "cw/bta", "cw/btc", "cw/harass", "cw/hunt", "brood/wave",
	"brood/finish", "brood/hitback", "brood/vcw_raid", "brood/scout", "brood/hunt", "transition", "units/answer"]
## ... and the ones that leave a unit standing far on purpose (a sentry, a picket, a scout's lookout).
const POST_PARTS := ["scout", "crown_hold", "brood/scout", "brood/pickets", "army/screen", "army/r5"]

var ai
var game: Game
var tm: AITerritory
var jobs := {}                    # Unit -> {"part", "t0", "until", "leash", "target", "goal", "release": Callable}
var _out := {}                    # Unit -> clock it was first seen standing out in the open / chasing far
var _chase := {}
var _wk := {}                     # worker -> clock first seen idle
var _intr := {}                   # enemy Unit -> clock first seen standing unanswered on our ground
var _t := 0.0
var n := {"home_idle": 0, "home_chase": 0, "ended": 0, "answers": 0, "answer_units": 0, "workers": 0, "refused": 0, "short": 0}
var _said := {}


func _init(a) -> void:
	ai = a
	game = a.game
	tm = AITerritory.of(game)


static func on_for(a) -> bool:
	return AITerritory.on and a.difficulty >= 1 and a.bench == null and not a.peaceful and a.game != null and a.game.mission == null


# ------------------------------------------------------------------ the parts ask

## A part takes a unit for a job. `ends`: "until" (clock), "target" (an Entity: the job ends with it), "leash" (tiles past
## home: the job ends when the unit is that far out), "goal" (a point: the job ends when it is there and standing),
## "release" (Callable(u) the part's own let-go), "holds" (Callable(u) -> bool: does the part still have it? when not, the
## job is struck off quietly: the part moved it on itself). Every job ends after MAX_JOB s at the latest. False if the unit is on another part's job (unless `steal`).
func take(u: Unit, part: String, ends := {}, steal := false) -> bool:
	if jobs.has(u) and String(jobs[u]["part"]) != part and not steal:
		n["refused"] += 1
		return false
	var j := {"part": part, "t0": game.clock, "until": game.clock + MAX_JOB}
	j.merge(ends, true)
	jobs[u] = j
	_out.erase(u)
	_chase.erase(u)
	return true


## The part is done with the unit: the manager gives it its next job (home, unless it is with the army or at home).
func drop(u: Unit, part := "") -> void:
	if not jobs.has(u) or (part != "" and String(jobs[u]["part"]) != part):
		return
	jobs.erase(u)
	if is_instance_valid(u) and not u.dead and not _with_army(u) and not tm.at_home(ai.team, u.position):
		_send_home(u, "%s let it go" % part)


## The part is done with the unit and has sent it on its way itself: the job is struck off, nothing more.
func forget(u: Unit, part := "") -> void:
	if jobs.has(u) and (part == "" or String(jobs[u]["part"]) == part):
		jobs.erase(u)


## May `part` take this unit? (not while another part has it on the manager's books)
func free_for(u: Unit, part: String) -> bool:
	return not jobs.has(u) or String(jobs[u]["part"]) == part


func job_of(u: Unit) -> String:
	return String(jobs[u]["part"]) if jobs.has(u) else ""


## A unit the manager is walking home (the parts that pick up idle units leave it be).
func returning(u: Unit) -> bool:
	return jobs.has(u) and String(jobs[u]["part"]) == "units/home"


func busy(u: Unit) -> bool:
	return jobs.has(u)


# ------------------------------------------------------------------ every look

func tick() -> void:
	if game.clock - _t < LOOK:
		return
	_t = game.clock
	game.ai_src = "units"
	var mine: Array = []
	var my_pos := PackedVector2Array()
	for u in game.ai_units(ai.team):
		if u.team == ai.team and AIUnits.fighter(u):
			mine.append(u)
			my_pos.append(u.position)
	_jobs_tick()
	_sweep(mine, my_pos)
	_intruders(mine, my_pos)
	_workers_tick()


static func fighter(u: Unit) -> bool:
	if u.dead or u.off_field or u.aboard != null or u.is_worker() or not u.has_attack():
		return false
	if u.kind == "horse" or u.kind == "messenger" or u.kind == "gun_crewman" or u.kind == Defs.GREAT_WINDER_KIND:
		return false
	if u._k_nb and (BroodNew.ROOTERS.has(u.kind) and (BroodNew.rooted(u) or u.kind == BroodNew.QUEEN or u.kind == BroodNew.MAW or u.kind == BroodNew.TURTLE)):
		return false
	return true


func _jobs_tick() -> void:
	for u in jobs.keys():
		if not is_instance_valid(u) or u.dead:
			jobs.erase(u)
			continue
		var j: Dictionary = jobs[u]
		if j.has("holds") and (j["holds"] as Callable).is_valid() and not bool((j["holds"] as Callable).call(u)):
			jobs.erase(u)          # (the part gave the unit to another of its own: a wave, the defence; not ours to send)
			continue
		var why := ""
		if j.has("until") and game.clock >= float(j["until"]):
			why = "its time is up"
		elif j.has("target") and (j["target"] == null or not is_instance_valid(j["target"]) or j["target"].dead):
			why = "its target is gone"
		elif j.has("leash") and tm.home_dist(ai.team, u.position) > float(j["leash"]) * Defs.TILE + AITerritory.MINE_R * Defs.TILE:
			why = "past its leash"
		elif j.has("goal") and u.position.distance_to(j["goal"]) <= ARRIVED * Defs.TILE and u.velocity.length() < 6.0:
			why = "arrived"
		if why == "":
			continue
		jobs.erase(u)
		n["ended"] += 1
		var part := String(j["part"])
		if j.has("release") and (j["release"] as Callable).is_valid():
			(j["release"] as Callable).call(u)
		if part == "units/home" or part == "units/work":
			continue
		if not _with_army(u) and not tm.at_home(ai.team, u.position):
			_send_home(u, "%s: %s" % [part, why])


func _count_near(p: Vector2, pts: PackedVector2Array, r: float) -> int:
	var r2 := r * r
	var c := 0
	for q in pts:
		if q.distance_squared_to(p) <= r2:
			c += 1
	return c


var _army_pos := PackedVector2Array()


func _with_army(u: Unit) -> bool:
	return _count_near(u.position, _army_pos, ARMY_R * Defs.TILE) >= ARMY_N


func _foe_in_reach(u: Unit, extra := 48.0) -> bool:
	for o in game.ai_units_near(ai.team, u.position, float(u.d.get("range", 40.0)) + u.radius + extra + 40.0):
		if not o.dead and game.hostile(o.team, ai.team) and not o.off_field and o.edge_distance(u.position) <= float(u.d.get("range", 40.0)) + u.radius + extra:
			return true
	return false


func _src_in(u: Unit, list: Array) -> bool:
	var s: String = u.src
	for p in list:
		if s == p or s.begins_with(p + "/"):
			return true
	return false


## Where a unit sent home goes: the army's gathering point when it has one at home, else its nearest home point pulled
## a few tiles in.
func rally(from: Vector2) -> Vector2:
	var r := Vector2.INF
	if "_rally" in ai and ai._rally != Vector2.INF:
		r = ai._rally
	elif ai.has_method("_post_spot"):
		r = ai._post_spot()
	var h := tm.nearest_home(ai.team, from)
	if r == Vector2.INF or (h != Vector2.INF and r.distance_to(from) < ARRIVED * Defs.TILE):
		r = h
	if r == Vector2.INF:
		r = game.center_of_team(ai.team)
	return r


func _send_home(u: Unit, why: String) -> void:
	var to := rally(u.position)
	game.ai_src = "units/home"
	u.cmd_move(to + Vector2(randf_range(-40, 40), randf_range(-40, 40)), false)
	game.ai_src = "units"
	jobs[u] = {"part": "units/home", "t0": game.clock, "until": game.clock + HOME_T, "goal": to}
	_say("sends a %s home (%s)" % [String(Defs.UNITS[u.kind]["name"]), why], why.get_slice(" ", 0))


func _sweep(mine: Array, my_pos: PackedVector2Array) -> void:
	_army_pos = my_pos
	var keep_out := {}
	var keep_ch := {}
	for u: Unit in mine:
		if jobs.has(u) or _held_by_part(u):
			continue
		var p: Vector2 = u.position
		var home := tm.at_home(ai.team, p)
		var still := u.velocity.length() < 6.0 and (u.order == "idle" or u.order == "hold")
		if still and not home and not _with_army(u) and not _src_in(u, POST_PARTS) and not _foe_in_reach(u):
			keep_out[u] = true
			if not _out.has(u):
				_out[u] = game.clock
			elif game.clock - float(_out[u]) >= IDLE_T:
				_out.erase(u)
				n["home_idle"] += 1
				_send_home(u, "out alone in the open")
			continue
		if not still and u.order == "attack" and u.target is Unit and not _src_in(u, FAR_PARTS) \
				and _count_near(p, my_pos, LONE_R * Defs.TILE) <= LONE_N \
				and (tm.mark(ai.team, p) == AITerritory.THEIRS or tm.home_dist(ai.team, p) > FAR_R * Defs.TILE):
			keep_ch[u] = true
			if not _chase.has(u):
				_chase[u] = game.clock
			elif game.clock - float(_chase[u]) >= CHASE_T:
				_chase.erase(u)
				n["home_chase"] += 1
				_send_home(u, "a chase too far")
	for u in _out.keys():
		if not keep_out.has(u):
			_out.erase(u)
	for u in _chase.keys():
		if not keep_ch.has(u):
			_chase.erase(u)


## A unit a part holds right now by its own books (the parts not yet asking the manager): left alone by the sweep.
func _held_by_part(u: Unit) -> bool:
	if ai.scout != null and (u == ai.scout.unit or u == ai.scout.sentry):
		return true
	if "_scout" in ai and u == ai._scout:
		return true
	if ai.sd != null and (ai.sd.has(u) or ai.sd.returning(u)):
		return true
	if ai.harass != null and ai.harass.has(u):
		return true
	if ai._raiders.has(u) or ai._det.has(u):
		return true
	if ai._attacking and (ai._wave_set.has(u) or ("_wave" in ai and (ai._wave as Array).has(u))):
		return true
	if "bp" in ai and ai.bp != null and ai.bp.has(u):
		return true
	if "bfin" in ai and ai.bfin != null and ai.bfin.active and ai.bfin.men.has(u):
		return true
	if "push" in ai and ai.push != null and ai.push.has(u):
		return true
	if ai._on_errand(u):
		return true
	return false


# ------------------------------------------------------------------ intruders

var _foe_seen_v := 0.0


func _intruders(mine: Array, my_pos: PackedVector2Array) -> void:
	var foes: Array = []
	for o in game.ai_units(ai.team):
		if o.team >= 0 and game.hostile(o.team, ai.team) and AIUnits.fighter(o) and tm.at_home(ai.team, o.position) and game.is_visible_to(ai.team, o.position):
			foes.append(o)
	var keep := {}
	for o: Unit in foes:
		if _count_near(o.position, my_pos, ANSWER_R * Defs.TILE) > 0 or _targeted(o, mine):
			continue
		if (ai.sd != null and ai.sd.hunted(o)) or ("bp" in ai and ai.bp != null and ai.bp.hunted(o)):
			continue
		keep[o] = true
		if not _intr.has(o):
			_intr[o] = game.clock
	for o in _intr.keys():
		if not keep.has(o) or not is_instance_valid(o) or o.dead:
			_intr.erase(o)
	for o in _intr.keys():
		if not _intr.has(o) or game.clock - float(_intr[o]) < INTRUDER_T:
			continue
		var grp: Array = []
		var gv := 0.0
		for f in foes:
			if f.position.distance_to(o.position) <= LONE_R * Defs.TILE:
				grp.append(f)
				gv += float(Game.unit_value(f))
		if gv > INTRUDER_MAX:
			_intr[o] = game.clock          # (no small group: look again later)
			continue
		var free: Array = mine.filter(func(u: Unit) -> bool: return not jobs.has(u) and not _held_by_part(u) and tm.at_home(ai.team, u.position) and u.target == null and u.order != "attack")
		free.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_squared_to(o.position) < b.position.distance_squared_to(o.position))
		var squad: Array = []
		var sv := 0.0
		for u in free:
			if sv >= gv * ANSWER_K:
				break
			squad.append(u)
			sv += float(Game.unit_value(u))
		for f in grp:
			_intr.erase(f)
		if sv < gv * ANSWER_K:
			n["short"] += 1        # (not enough free fighters at home to answer it)
			continue
		game.ai_src = "units/answer"
		for u in squad:
			u.cmd_move(o.position, true)
			jobs[u] = {"part": "units/answer", "t0": game.clock, "until": game.clock + ANSWER_T, "target": o}
		game.ai_src = "units"
		n["answers"] += 1
		n["answer_units"] += squad.size()
		_say("answers %d of the enemy on its ground with %d" % [grp.size(), squad.size()], "answer")


func _targeted(o: Unit, mine: Array) -> bool:
	for u in mine:
		if u.target == o or u.order_target == o:
			return true
	return false


# ------------------------------------------------------------------ idle hands

func _workers_tick() -> void:
	if not ai.has_method("idle_worker_job"):
		return
	var seen := {}
	for w in game.ai_units(ai.team):
		if w.team != ai.team or w.dead or not w.is_worker() or w.aboard != null or w.order != "idle" or w.velocity.length() >= 6.0:
			continue
		if w.src.ends_with("alarm") or w.src.ends_with("safety") or w.src.ends_with("grubs_vs_riders") or _foe_in_reach(w, 200.0):
			continue
		seen[w] = true
		if not _wk.has(w):
			_wk[w] = game.clock
		elif game.clock - float(_wk[w]) >= IDLE_W:
			_wk.erase(w)
			game.ai_src = "units/work"
			if ai.idle_worker_job(w):
				n["workers"] += 1
			game.ai_src = "units"
	for w in _wk.keys():
		if not seen.has(w):
			_wk.erase(w)


func _say(msg: String, key: String) -> void:
	if game.mlog == null or game.clock - float(_said.get(key, -999.0)) < 20.0:
		return
	_said[key] = game.clock
	game.mlog.add("%s %s" % [game.mlog.who(ai.team), msg])


func report() -> Dictionary:
	return n.duplicate()
