class_name AIBroodFinish   # (used by preload: the class cache may not know it)
extends RefCounted
## THE BROOD'S FINISHER (brood-finish, the owner 2026-12-03 from a Hard v Hard tournament game; docs/brood_finish.md).
## On Hollowfen at 9:57 the Brood had an army of 4,765 against the Clockwork's 970 (income 1,821 a minute against 809) and
## stood GROUPED IN ONE SPOT instead of finishing: its wave had reached its goal, the Clockwork's second Clocktower, at
## 8:40; the Clocktower fell, and the wave stayed there 3 1/2 minutes, every creature (and every new one from home) on
## the same attack-move point. The wave goes on to its next target only when nothing armed is near it and no enemy
## building is within 9 tiles; two or three Ticking Owls hovered over it the whole time (the Raptors can't bite a flyer)
## and half-burnt buildings stood 5-9 tiles off that the creatures on the point never went for (docs/brood_finish.md
## "Why it stood there"). Nothing in the Brood's waves ever asks "am I winning by a mile?".
##
## Here, like the Crown's finisher (scripts/ai_crown_finish.gd): when the Brood is CLEARLY AHEAD the whole army (but a
## small guard sized to the threat at home) marches as one body on the enemy's halls and production (the Brood: its
## Mother, then its rooted ground), nearest first, attacks each until it falls, re-targets, and keeps going; new creatures
## from home walk out to the body. It stops when the army is lost (under LOST_K of what went out, or a bigger enemy force
## on what is left), when a force it can't leave hits home, or when no enemy building is left. No unit or balance number
## changes.
##
## Clearly ahead (looked at every LOOK s from FROM, Normal and up, skirmish only), against the enemy army it has SEEN
## lately (AIBroodNew.seen_army: the biggest seen, fading 60 a minute; against the Clockwork never under FLOOR_CW of the
## Clockwork computer's table at this minute, AIBroodVCw.table_at, its army sits on its gears out of sight):
##   "edge":  our army worth MIN_ARMY+ and EDGE times the enemy's, with as many halls as the enemy (the Mother and rooted
##            Mound Turtles against its halls) and its own income no smaller than the enemy's;
##   "crush": MIN_ARMY+ and CRUSH times the enemy's, halls or not;
##   "cap":   at the supply cap (CAP_SHORT short at most) with CAP_MIN+ and CAP_EDGE times it: the army never sits.
## Switches: `-- bfin:off` plays as before this job; parts `bfinedge:off`, `bfincrush:off`, `bfincap:off`, `bfinguard:off`;
## by matchup `bfinclock:off`, `bfinmirror:off`, and against the Crown it is OFF unless `bfincrown:on`; `bfinwave:off` leaves the wave's own move-on rule as it
## was (AIBroodNew._nb_wave_tick: flyers it can't hit and buildings it isn't biting no longer pin it).

const FROM := 480.0             # (s) not before 8:00: the openings, the timings and their own rules first
const LOOK := 4.0               # (s) between looks while it is off
const MIN_ARMY := 2000.0
const CAP_MIN := 1500.0
const EDGE := 2.5
const CRUSH := 4.0
const CAP_EDGE := 1.5
const CAP_SHORT := 8
const FLOOR_CW := 0.5           # (against the Clockwork: never reckon less than half its table's army at this minute)
const COOL := 90.0
const COOL_LOST := 150.0
const COOL_HOME := 20.0
const LOST_K := 0.45
const LOST_FOE := 1.3
const HOME_K := 1.3
const HOME_PLUS := 150.0
const HOME_SHARE := 0.4
const GUARD_MAX := 0.2
const GUARD_K := 1.3
const STEP := 420.0
const CLOSE := 520.0
const ORDERS := 2.5

static var _args: PackedStringArray = OS.get_cmdline_user_args()

var ai                          # the AIBroodNew
var game: Game
var active := false
var men := {}                   # Unit -> true
var v0 := 0.0
var t0 := 0.0
var why := ""
var target = null               # the building (or rooted creature) it goes for
var _next := 0.0
var _orders_t := 0.0
var _cool_until := -1.0
var _said_t := -99.0
var _lead := Vector2.INF
# the count, for the study
var starts := {}
var ends := {}
var broke := 0
var on_s := 0.0
var _broke_seen := {}
var _broke0 := 0
var from_t := -1.0              # (tests) the start time instead of FROM


static func _from() -> float:
	for a in _args:
		if a.begins_with("bfinfrom:"):
			return float(a.substr(9))
	return FROM


## Is part `name` on? (all on by default; `bfin:off` all off)
static func on(name: String) -> bool:
	return not _args.has("bfin:off") and not _args.has("bfin%s:off" % name)


func _init(a) -> void:
	ai = a
	game = a.game


func say(s: String) -> void:
	ai.say("finisher: " + s)


func allowed() -> bool:
	if not on("") or ai.difficulty < 1 or ai.peaceful or game.mission != null or ai.bench != null:
		return false
	if ai._foe() < 0:
		return false
	return _matchup_on()


## By matchup: on against the Clockwork and in the mirror; against the Crown OFF by default (measured: the Brood computer
## already finishes the Crown by its own waves, and the finisher's army ran into the Crown's lines and was lost; 9 of 19
## won outright against 15 of 19 without it, docs/brood_finish.md): `bfincrown:on` turns it on there.
func _matchup_on() -> bool:
	if ai._foe_is("clockwork"):
		return on("clock")
	if ai._foe_is("crown"):
		return on("crown") and _args.has("bfincrown:on")
	if ai._foe_is("brood"):
		return on("mirror")
	return true


## The wave's fix (AIBroodNew._nb_wave_tick: flyers it can't hit and buildings it isn't biting no longer pin a wave at its
## goal): on where the finisher plays, `bfinwave:off` turns it off alone.
func wave_on() -> bool:
	return on("wave") and ai._foe() >= 0 and _matchup_on()


static func value(list: Array) -> float:
	var v := 0.0
	for u in list:
		if is_instance_valid(u) and not u.dead:
			v += float(Game.unit_value(u))
	return v


## A creature the finisher may take: a warrior out of its egg and its moult, not a grub, rooted thing, father or scout;
## Hatchlings only once enemy flyers have been seen.
func _fighter(u: Unit) -> bool:
	return is_instance_valid(u) and not u.dead and not u.off_field and u.has_attack() and not u.is_worker() \
		and not BroodNew.is_nb(u.kind) and u.moult_t < 0.0 and (u.kind != "hatchlings" or ai.seen_air > 0) \
		and u != ai._scout and not ai.held.has(u)


## The enemy army it reckons: the biggest it has seen lately (fading), against the Clockwork never under FLOOR_CW of its
## table's army at this minute.
func foe_reckoned() -> float:
	var v := float(ai.seen_army)
	if ai._foe_is("clockwork"):
		v = maxf(v, AIBroodVCw.table_at(game.clock) * FLOOR_CW)
	return v


func my_halls() -> int:
	var n := 0
	for u in game.ai_units(ai.team):
		if u.team == ai.team and not u.dead and (u.kind == BroodNew.QUEEN or u.kind == BroodNew.TURTLE and BroodNew.rooted(u)):
			n += 1
	return n


func foe_halls() -> int:
	var fe: int = ai._foe()
	if fe < 0:
		return 0
	if BroodNew.on(game, fe):
		var n := 0
		for u in game.ai_units(ai.team):
			if u.team == fe and not u.dead and (u.kind == BroodNew.QUEEN or u.kind == BroodNew.TURTLE and BroodNew.rooted(u)):
				n += 1
		return n
	var hk: String = game.faction_hall(fe)
	var n2 := 0
	for b in game.ai_buildings(ai.team):
		if b.team == fe and not b.dead and not b.ghost and b.kind == hk:
			n2 += 1
	return n2


## Income a second over about the last minute (the game's own count: the match's top bar shows it).
func _income(t: int) -> float:
	if t < 0:
		return 0.0
	return game.income_rates(t).x


func _ahead(fighters: Array) -> String:
	var mine := value(fighters)
	var foe := foe_reckoned()
	if on("cap") and game.supply_used(ai.team) >= game.max_supply(ai.team) - CAP_SHORT and mine >= CAP_MIN and mine >= foe * CAP_EDGE:
		return "cap"
	if mine < MIN_ARMY:
		return ""
	if on("crush") and mine >= foe * CRUSH:
		return "crush"
	if on("edge") and my_halls() >= foe_halls() and mine >= foe * EDGE and _income(ai.team) >= _income(ai._foe()):
		return "edge"
	return ""


## Called from AIBroodNew._nb_army with the army it has (scouts, raids and pickets already out). Returns null while off;
## while on, the creatures left to the Brood computer (the guard and anything the finisher does not take).
func take(q: Unit, army: Array) -> Variant:
	if not allowed():
		return null
	for u in men.keys():
		if not is_instance_valid(u) or u.dead or u.off_field:
			men.erase(u)
	var pool: Array = army.filter(func(u: Unit) -> bool: return _fighter(u))
	if not active:
		if game.clock < _next or game.clock < (from_t if from_t >= 0.0 else _from()) or game.clock < _cool_until:
			return null
		_next = game.clock + LOOK
		var w := _ahead(pool + men.keys())
		if w == "":
			return null
		if ai._nb_threat(q) != Vector2.INF and float(ai._foe_near_home) > value(pool) * HOME_SHARE:
			return null           # (a force at home: the defence first)
		_start(q, pool, w)
	return _tick(q, army, pool)


func _start(q: Unit, pool: Array, w: String) -> void:
	active = true
	why = w
	t0 = game.clock
	men.clear()
	target = null
	_lead = Vector2.INF
	_orders_t = 0.0
	starts[w] = int(starts.get(w, 0)) + 1
	_broke0 = broke
	# the wave out ends without walking home: its creatures are the finisher's now
	if ai._attacking:
		ai._closing = false
		if ai.bb != null:
			ai.bb.ended("finisher")
		ai._attacking = false
		ai._nb_hunting = false
		ai._pack_of.clear()
		ai._pack_at.clear()
		ai._wave.clear()
	var guard := _guard(pool)
	for u in pool:
		if not guard.has(u):
			men[u] = true
	v0 = value(men.keys())
	say("the Brood is clearly ahead (%s): %d of army against the %d of the enemy it reckons, %d halls to %d: the whole army goes for the kill (%d stay home)" % [
		w, int(value(pool)), int(foe_reckoned()), my_halls(), foe_halls(), int(value(guard.keys()))])
	if game.mlog:
		game.mlog.add("%s's Brood goes for the kill with %d" % [game.mlog.who(ai.team), int(v0)])


func _guard(fighters: Array) -> Dictionary:
	var out := {}
	if not on("guard"):
		return out
	var want: float = minf(float(ai._foe_near_home) * GUARD_K, value(fighters) * GUARD_MAX)
	if want <= 0.0:
		return out
	var q: Unit = BroodNew.queen(game, ai.team)
	if q == null:
		return out
	var home: Vector2 = q.position
	var by := fighters.duplicate()
	by.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_to(home) < b.position.distance_to(home))
	var v := 0.0
	for u in by:
		if v >= want:
			break
		if men.has(u):
			continue
		out[u] = true
		v += float(Game.unit_value(u))
	return out


func _stop(q: Unit, w: String, cool := true) -> void:
	var key := w.split(":")[0]
	ends[key] = int(ends.get(key, 0)) + 1
	on_s += game.clock - t0
	say("stops (%s) after %d s: %d of the %d that went out is left; %d enemy buildings fell meanwhile" % [
		w, int(game.clock - t0), int(value(men.keys())), int(v0), broke - _broke0])
	if w != "no target":
		var back: Vector2 = ai._nb_stage_point(q)
		for u in men:
			if is_instance_valid(u) and not u.dead:
				u.cmd_move(back + Vector2(randf_range(-70, 70), randf_range(-70, 70)))
	men.clear()
	active = false
	target = null
	if cool:
		_cool_until = game.clock + COOL


func _tick(q: Unit, army: Array, pool: Array) -> Variant:
	var free: Array = pool.filter(func(u: Unit) -> bool: return not men.has(u))
	var guard := _guard(free)
	for u in free:
		if not guard.has(u):
			men[u] = true
			v0 += float(Game.unit_value(u))
	var rest: Array = army.filter(func(u: Unit) -> bool: return not men.has(u))
	var body: Array = men.keys()
	if body.is_empty():
		_stop(q, "the army is gone")
		return rest
	_count_broke()
	var now := value(body)
	var mid := _middle(body)
	var fv := value(_foes_near(mid, 520.0))
	if now < v0 * LOST_K:
		_stop(q, "lost: %d of %d is left" % [int(now), int(v0)])
		_cool_until = game.clock + COOL_LOST
		return army
	if fv > now * LOST_FOE and now < v0 * 0.75:
		_stop(q, "the enemy here (%d) outweighs what is left (%d)" % [int(fv), int(now)])
		_cool_until = game.clock + COOL_LOST
		return army
	var hn := float(ai._foe_near_home)
	if ai._nb_threat(q) != Vector2.INF and hn > (value(guard.keys()) + value(rest.filter(func(u: Unit) -> bool: return _fighter(u)))) * HOME_K + HOME_PLUS \
			and hn > now * HOME_SHARE:
		_stop(q, "an enemy force of %d is at home" % int(hn), false)
		_cool_until = game.clock + COOL_HOME
		return army
	if not _alive(target):
		target = _pick(mid)
		if target == null:
			_stop(q, "no target", false)
			return army
		_lead = Vector2.INF
		_orders_t = 0.0
		if game.clock - _said_t > 15.0:
			_said_t = game.clock
			say("goes for the %s (%d tiles off)" % [_name(target), int(_pos(target).distance_to(mid) / Defs.TILE)])
	if game.clock >= _orders_t:
		_orders_t = game.clock + ORDERS
		_order(body, mid)
	return rest


func _count_broke() -> void:
	for e in _broke_seen.keys():
		if not is_instance_valid(e) or e.dead:
			broke += 1
			_broke_seen.erase(e)
	if _alive(target):
		_broke_seen[target] = true


static func _alive(e) -> bool:
	return e != null and is_instance_valid(e) and not e.dead and not (e is Building and e.ghost)


func _pos(e) -> Vector2:
	return e.center() if e is Building else e.position


func _name(e) -> String:
	return String(e.d["name"]) if e.d.has("name") else String(e.kind)


func _middle(list: Array) -> Vector2:
	var xs: Array = []
	var ys: Array = []
	for u in list:
		xs.append(u.position.x)
		ys.append(u.position.y)
	xs.sort()
	ys.sort()
	return Vector2(xs[xs.size() / 2], ys[ys.size() / 2])


## The enemy fighters near p that the body could fight (flyers count only when it has Hatchlings or shooters).
func _foes_near(p: Vector2, r: float) -> Array:
	var out: Array = []
	for u in game.ai_units_near(ai.team, p, r):
		if not u.dead and not u.off_field and game.hostile(u.team, ai.team) and not u.is_worker() and u.has_attack() \
				and game.is_visible_to(ai.team, u.position):
			out.append(u)
	return out


## The next thing to kill: the enemy's halls and production (the Brood: its Mother, its rooted Mound Turtles and
## Rootmaws), nearest to the body first; else any of its buildings; else nothing (the hunt's rule takes over).
func _pick(mid: Vector2):
	var fe: int = ai._foe()
	if fe < 0:
		return null
	var best = null
	var bd := INF
	if BroodNew.on(game, fe):
		var q: Unit = BroodNew.queen(game, fe)
		for u in game.ai_units(ai.team):
			if u.team == fe and not u.dead and not u.off_field and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u) and (u.kind == BroodNew.TURTLE or u.kind == BroodNew.MAW)):
				var dd: float = u.position.distance_to(mid) * (0.7 if u == q else 1.0)
				if dd < bd:
					bd = dd
					best = u
		return best if best != null else q
	var hk: String = game.faction_hall(fe)
	for b in game.ai_buildings(ai.team):
		if b.team != fe or b.dead or b.ghost:
			continue
		if b.kind != hk and (b.d.get("trains", []) as Array).is_empty():
			continue
		var dd: float = b.center().distance_to(mid)
		if dd < bd:
			bd = dd
			best = b
	if best != null:
		return best
	for b in game.ai_buildings(ai.team):
		if b.team == fe and not b.dead and not b.ghost:
			var dd: float = b.center().distance_to(mid)
			if dd < bd:
				bd = dd
				best = b
	return best


func _order(body: Array, mid: Vector2) -> void:
	var tp := _pos(target)
	var dist := mid.distance_to(tp)
	var dir := (tp - mid).normalized() if dist > 1.0 else Vector2.ZERO
	var close := dist < CLOSE
	if close:
		_lead = tp
	elif _lead == Vector2.INF or mid.distance_to(_lead) < STEP * 0.45 or _lead.distance_to(tp) > dist + 60.0:
		_lead = mid + dir * minf(STEP, dist)
	for u in body:
		var tg = u.target
		if tg != null and is_instance_valid(tg) and not tg.dead and tg is Unit and (tg as Unit).has_attack() \
				and not (tg as Unit).is_air() and u.order in ["attack", "amove", "d_amove"] and u.position.distance_to(mid) < 900.0:
			continue              # (biting an enemy warrior on the way: it finishes it; a flyer overhead is no reason to stop)
		if close and u.position.distance_to(tp) < 400.0:
			if u.order != "attack" or u.order_target != target:
				if u.can_hit(target):
					u.cmd_attack(target)
			continue
		var goal := _lead
		if u.position.distance_to(mid) > 900.0:
			goal = mid            # (a straggler or a creature from home: to the body first)
		if u.order not in ["amove", "d_amove"] or u.order_point.distance_to(goal) > 110.0:
			u.cmd_move(goal + Vector2(randf_range(-55, 55), randf_range(-55, 55)), true)
