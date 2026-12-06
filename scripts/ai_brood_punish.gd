class_name AIBroodPunish
extends RefCounted
## PUNISH A SMALL GROUP ON ITS GROUND (job brood-punish, docs/brood_punish.md; the owner's Hard v Hard tournament game
## 2026-12-03, Brood P1 v Clockwork P2 on Hollowfen, 5:20-6:10: two Clock Soldiers that had chased a grub stood about the
## Brood's ground below its main, 24-44 tiles from its Mother and 4-25 from its rooted creatures, while its army of 1,665
## (14 Raptors at home) did nothing: "Brood should have destroyed these 2 clock soldiers very easily and didn't").
##
## Why nothing went: the Brood's defence (AIBroodNew._nb_defend) only answers enemies AT HOME (26 tiles of the Mother or 9
## of a rooted creature) and stands down the moment none is in sight there. The two soldiers walked in and out of that
## ring (and in and out of its sight) every few seconds, so a squad was sent and called back before its Raptors got there;
## and AIScoutDeny leaves armed groups to the defence (two soldiers are no scout: slow, and each has an armed friend near).
##
## Now (Normal and up, skirmish only; switch `bpunish:off`): a SMALL enemy group of fighters (MAX_N at most) on its ground (GROUND_R tiles of
## the Mother or SITE_R of a rooted creature), seen by its creatures, worth at most MAX_V and at most MAX_SHARE of its free
## army, gets a HUNTING SQUAD: the nearest free warriors that can hit it, until the squad beats it clearly on paper
## (AIBroodNew._fight_wins at MARGIN) and is worth ODDS times it (at least MIN_N creatures), never more than SQUAD_SHARE
## of the free army. The squad follows the group while it is seen and to where it was last seen for MEMORY s; it gives up
## LEASH tiles past its ground, after CHASE_T s, or when enemy fighters near the group outweigh the squad; then it goes back
## to the rally. Riders are left to the Brood's own anti-rider doctrine (no chase). One hunt at a time. The defence
## leaves a hunted group to the squad (AIBroodNew._nb_home_foes).

static var ARGS := OS.get_cmdline_user_args()
static var on := not (ARGS.has("bpunish:off") or ARGS.has("bp:off"))

const GROUND_R := 40.0          # (tiles) its ground: this near the Mother ...
const SITE_R := 16.0            # (tiles) ... or this near one of its rooted creatures
const GROUP_R := 8.0            # (tiles) enemies this near each other are one group
const LOOSE_R := 18.0           # (tiles) ... and a group is LOOSE (a walker, not the head of an army) with no other enemy
                                # fighter seen this near it
const MAX_V := 400.0            # a group worth at most this is small ...
const MAX_N := 6                # ... of at most this many fighters (more is a push: the defence's)
const MAX_SHARE := 0.5          # ... and worth at most this share of its free army
const ODDS := 1.25              # the squad worth at least this many times the group ...
const MARGIN := 0.35            # ... and winning on paper losing at most this share of its health
const MIN_N := 4                # at least this many creatures (two Raptors chasing two soldiers is a trade, not a kill)
const SQUAD_SHARE := 0.75       # never more than this share of the free army
const MEMORY := 8.0             # (s) out of sight this long: it got away
const LEASH := 14.0             # (tiles) a chase goes on only this far past its ground
const CHASE_T := 45.0           # (s) a hunt at most
const COOL := 15.0              # (s) a group that got away is left alone this long
const EVERY := 0.5              # (s) looked at at most this often
const PAUSE := 60.0             # (s) no new hunt this long after one ran into an army (its friends came)
const MAX_SQUAD := 8            # never more creatures than this in a squad
const FAST := 88.0              # a group mostly this quick (Raptors, riders) is not hunted: it is not caught

var ai = null                   # AIBroodNew
var game: Game = null
var hunt := {}                  # {"foes": [Unit], "by": [Unit], "at": Vector2, "seen", "t0", "v"}
var cool := {}                  # enemy Unit -> clock until which it is left alone
var said: Array = []            # [clock, text]
var n := {"sent": 0, "won": 0, "escaped": 0, "killed": 0, "lost": 0}
var _next := 0.0
var _pause_until := -1.0        # (a hunt ran into the enemy's army: none for a while, a push is about)
var _pts: Array = []


func _init(a) -> void:
	ai = a
	game = a.game


func active() -> bool:
	return on and ai != null and game != null and ai.difficulty >= 1 and not ai.peaceful and ai.bench == null \
		and game.mission == null


func has(u: Unit) -> bool:
	return not hunt.is_empty() and (hunt["by"] as Array).has(u)


## Is this enemy hunted by the squad now? (the defence leaves it to the squad)
func hunted(o: Unit) -> bool:
	return not hunt.is_empty() and (hunt["foes"] as Array).has(o) and not (hunt["by"] as Array).is_empty()


## Each army think (AIBroodNew._nb_army), with the creatures free for it; returns the army without the squad.
func tick(q: Unit, army: Array) -> Array:
	if not active() or game.over:
		return army
	if game.clock >= _next:
		_next = game.clock + EVERY
		_pts = _ground_points(q)
		for o in cool.keys():
			if not is_instance_valid(o) or o.dead or float(cool[o]) <= game.clock:
				cool.erase(o)
		if hunt.is_empty():
			_look(q, army)
		else:
			_follow(q, army)
	if hunt.is_empty():
		return army
	return army.filter(func(u: Unit) -> bool: return not (hunt["by"] as Array).has(u))


func _ground_points(q: Unit) -> Array:
	if AITerritory.on:
		return Array(AITerritory.of(game).points(ai.team))      # (ai-strays: the territory map's home points; the Mother's
	var out: Array = []                                         # own 40 tiles still come first in ground_dist)
	for u in game.ai_units(ai.team):
		if u.team == ai.team and not u.dead and BroodNew.ROOTERS.has(u.kind) and u != q and BroodNew.rooted(u):
			out.append(u.position)
	return out


## How far past its ground a point is (0 or less: on it).
func ground_dist(q: Unit, p: Vector2) -> float:
	var best: float = p.distance_to(q.position) - GROUND_R * Defs.TILE
	for s in _pts:
		best = minf(best, (s as Vector2).distance_to(p) - SITE_R * Defs.TILE)
	return best


static func _fighter(o: Unit) -> bool:
	return not o.dead and not o.off_field and o.aboard == null and not o.is_worker() and o.has_attack() and not o.is_air() \
		and float(o.d.get("speed", 0)) > 0.0 and o.kind != BroodNew.EGG and not BroodNew.ROOTERS.has(o.kind)


func _look(q: Unit, army: Array) -> void:
	var seen: Array = []
	for o in game.ai_units(ai.team):
		if o.team < 0 or not game.hostile(o.team, ai.team) or not _fighter(o):
			continue
		if float(cool.get(o, -1.0)) > game.clock or ground_dist(q, o.position) > 0.0 or not game.is_visible_to(ai.team, o.position):
			continue
		seen.append(o)
	if seen.is_empty() or ai._def_on() or ai._alarm_on() or game.clock < _pause_until:
		return                  # (an attack at home is the defence's; an enemy army on the move (its alarm) or met lately: no
		                        # squad sent out at its van. The first study's losses v the Clockwork came from squads sent at
		                        # 8:00 into the head of its push, called back a second later)
	var free := army.filter(func(u: Unit) -> bool: return _free(u))
	var free_v := 0.0
	for u in free:
		free_v += float(Game.unit_value(u))
	seen.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_squared_to(q.position) < b.position.distance_squared_to(q.position))
	var done := {}
	for o in seen:
		if done.has(o):
			continue
		var group := _group_of(o)
		for g in group:
			done[g] = true
		var v := 0.0
		var riders := 0.0
		var fast := 0.0
		for g in group:
			v += float(Game.unit_value(g))
			if AIBroodNew.is_rider(g):
				riders += float(Game.unit_value(g))
			if float(g.d.get("speed", 0)) >= FAST:
				fast += float(Game.unit_value(g))
		if riders >= v * 0.5 or fast >= v * 0.5:
			continue            # (riders: the Brood's own anti-rider doctrine, no chase: AIBroodNew._nb_defend_riders; and
			                    # quick ones (Raptors) are not caught either: in the mirror 8 hunts of Raptors won none)
		if v > MAX_V or group.size() > MAX_N or v > free_v * MAX_SHARE:
			continue            # (no small group: the defence's, or the army's)
		if not _loose(group):
			continue            # (the head of a bigger push: the defence's)
		var at := AIBroodNew._mid(group)
		var pool := free.filter(func(u: Unit) -> bool: return group.any(func(g) -> bool: return u.can_hit(g)))
		pool.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
		var squad: Array = []
		var sv := 0.0
		var ok := false
		for u in pool:
			if (sv + float(Game.unit_value(u)) > free_v * SQUAD_SHARE and squad.size() >= MIN_N) or squad.size() >= MAX_SQUAD:
				break
			squad.append(u)
			sv += float(Game.unit_value(u))
			if squad.size() >= MIN_N and sv >= v * ODDS and AIBroodNew._fight_wins(squad, group, MARGIN):
				ok = true
				break
		if not ok:
			continue
		_send(group, squad, at, v)
		return


## No other enemy fighter seen within LOOSE_R tiles of the group (a walker, not an army's van).
func _loose(group: Array) -> bool:
	var at := AIBroodNew._mid(group)
	for f in game.ai_units_near(ai.team, at, LOOSE_R * Defs.TILE):
		if f.team >= 0 and game.hostile(f.team, ai.team) and _fighter(f) and not group.has(f) and game.is_visible_to(ai.team, f.position):
			return false
	return true


## The enemy fighters seen within GROUP_R of this one (and of those, a step out).
func _group_of(o: Unit) -> Array:
	var out: Array = [o]
	var i := 0
	while i < out.size() and out.size() < 40:
		for f in game.ai_units_near(ai.team, (out[i] as Unit).position, GROUP_R * Defs.TILE):
			if f.team == o.team and _fighter(f) and not out.has(f) and game.is_visible_to(ai.team, f.position):
				out.append(f)
		i += 1
	return out


## May this creature go? (in the army the think hands over: not on a wave, in the defence, the scout, held, moulting)
func _free(u: Unit) -> bool:
	if u.dead or u.off_field or not u.has_attack() or u.moult_t >= 0.0 or u.order == "sacrifice":
		return false
	if BroodNew.ROOTERS.has(u.kind) or BroodNew.is_father(u.kind) or BroodRoot.in_cocoon(u) or u.kind == "hatchlings":
		return false
	if float(u.d.get("speed", 0)) < 50.0:
		return false
	if u == ai._scout or ai.held.has(u) or ai._def.has(u) or (ai._attacking and ai._wave.has(u)):
		return false
	if ai.sd != null and ai.sd.has(u):
		return false
	if ai.units_mgr != null and not ai.units_mgr.free_for(u, "brood/punish"):
		return false            # (ai-strays: on another part's job on the unit manager's books)
	if ai.has_method("maw_fighting") and ai.maw_fighting(u):
		return false
	return true


func _send(group: Array, squad: Array, at: Vector2, v: float) -> void:
	hunt = {"foes": group.duplicate(), "by": squad.duplicate(), "at": at, "seen": game.clock, "t0": game.clock, "v": v}
	n["sent"] += 1
	for u in squad:
		(u as Unit).cmd_move(at, true)
		if AIUnits.on_for(ai):
			ai.um().take(u, "brood/punish", {"release": release, "holds": has})      # (ai-strays: the hunt's squad on the manager's books)
	var fac := String(game.faction_of((group[0] as Unit).team)).capitalize()
	_say("hunts the %s's %s on its ground with %s (worth %d against %d)" % [fac, _kinds(group), _kinds(squad), int(_value(squad)), int(v)])


func _follow(q: Unit, army: Array) -> void:
	var by: Array = (hunt["by"] as Array).filter(func(u) -> bool: return is_instance_valid(u) and not u.dead)
	n["lost"] += (hunt["by"] as Array).size() - by.size()
	hunt["by"] = by
	var before: int = (hunt["foes"] as Array).size()
	var foes: Array = (hunt["foes"] as Array).filter(func(o) -> bool: return is_instance_valid(o) and not o.dead and not o.off_field)
	n["killed"] += before - foes.size()
	hunt["foes"] = foes
	if foes.is_empty():
		n["won"] += 1
		_say("its hunters killed the group on its ground at %s" % _mmss())
		_end(q)
		return
	# (the rest of the group, seen now near it, joins the hunt: the squad's weighing below sends it home if that is too much)
	for f in game.ai_units_near(ai.team, hunt["at"], GROUP_R * Defs.TILE):
		if f.team >= 0 and game.hostile(f.team, ai.team) and _fighter(f) and not foes.has(f) and game.is_visible_to(ai.team, f.position):
			foes.append(f)
	var vis := foes.filter(func(o) -> bool: return game.is_visible_to(ai.team, (o as Unit).position))
	if not vis.is_empty():
		hunt["seen"] = game.clock
		hunt["at"] = AIBroodNew._mid(vis)
	var at: Vector2 = hunt["at"]
	var why := ""
	if by.is_empty():
		why = "its hunters fell"
	elif ai._def_on():
		why = "the defence at home needs them"
	elif game.clock - float(hunt["seen"]) > MEMORY:
		why = "out of sight"
	elif ground_dist(q, at) > LEASH * Defs.TILE:
		why = "away past the leash"
	elif game.clock - float(hunt["t0"]) > CHASE_T:
		why = "the chase took too long"
	elif not _strong_enough(by, foes, army):
		why = "their friends came"
	if why != "":
		n["escaped"] += 1
		for o in foes:
			cool[o] = game.clock + COOL
		if why == "their friends came":
			_pause_until = game.clock + PAUSE
			for f in game.ai_units_near(ai.team, at, LOOSE_R * Defs.TILE):
				if f.team >= 0 and game.hostile(f.team, ai.team) and _fighter(f):
					cool[f] = game.clock + COOL * 2.0          # (an army about: not again at once)
		_say("calls its hunters back (%s)" % why)
		_end(q)
		return
	for u in by:
		var cu := u as Unit
		var t: Unit = null
		var td := INF
		for o in vis:
			var dd := cu.position.distance_to((o as Unit).position)
			if dd < td and cu.can_hit(o):
				td = dd
				t = o
		if t != null:
			if cu.order_target != t or cu.order != "attack":
				cu.cmd_attack(t)
		elif cu.target == null and (cu.order == "idle" or cu.order == "hold" or (cu.order == "move" and cu.order_point.distance_to(at) > 60.0)):
			cu.cmd_move(at, true)


## Does the squad still beat what it hunts (the rest of the group seen since joined it)? If not, the nearest free warriors
## join it while that stays within SQUAD_SHARE of the free army; past that it is no small group: no chase into an army.
func _strong_enough(by: Array, foes: Array, army: Array) -> bool:
	if AIBroodNew._fight_wins(by, foes, MARGIN * 1.5):
		return true
	if _value(foes) > MAX_V or foes.size() > MAX_N:
		return false
	var at: Vector2 = hunt["at"]
	var free := army.filter(func(u: Unit) -> bool: return _free(u) and not by.has(u) and foes.any(func(g) -> bool: return u.can_hit(g)))
	var cap := (_value(free) + _value(by)) * SQUAD_SHARE
	free.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	for u in free:
		if _value(by) + float(Game.unit_value(u)) > cap or by.size() >= MAX_SQUAD:
			break
		by.append(u)
		(u as Unit).cmd_move(at, true)
		if AIBroodNew._fight_wins(by, foes, MARGIN):
			return true
	return AIBroodNew._fight_wins(by, foes, MARGIN * 1.5)


func _end(q: Unit) -> void:
	var r: Vector2 = ai._rally if ai._rally != Vector2.INF else q.position
	for u in hunt.get("by", []):
		if is_instance_valid(u) and not u.dead:
			(u as Unit).cmd_move(r)
			if ai.units_mgr != null:
				ai.units_mgr.forget(u, "brood/punish")
	hunt = {}


## Let one go at once (a wave or the defence needs it).
func release(u: Unit) -> void:
	if not hunt.is_empty():
		(hunt["by"] as Array).erase(u)


static func _value(list: Array) -> float:
	var v := 0.0
	for u in list:
		v += float(Game.unit_value(u))
	return v


func _kinds(list: Array) -> String:
	var k := {}
	for u in list:
		var nm := String(Defs.UNITS[(u as Unit).kind]["name"]) if Defs.UNITS.has((u as Unit).kind) else (u as Unit).kind
		k[nm] = int(k.get(nm, 0)) + 1
	var parts: Array = []
	for nm in k:
		parts.append("%d %s" % [k[nm], nm])
	return ", ".join(parts)


func _mmss() -> String:
	return "%d:%02d" % [int(game.clock) / 60, int(game.clock) % 60]


func _say(msg: String) -> void:
	said.append([game.clock, msg])
	ai.say(msg)


## (tools/qa_match.gd) what it did, for result.json
func report() -> Dictionary:
	return {"n": n.duplicate(), "said": said.slice(maxi(0, said.size() - 30))}
