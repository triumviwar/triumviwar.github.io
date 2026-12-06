class_name AIGunHunt
extends RefCounted
## LONE GUNS ARE PUNISHED (job crown-wave-guns, docs/crown_wave_guns.md). The owner, 2026-12-04 10:07, Clockwork (HARD
## BALANCED) v Crown (HARD TIMING ATTACK) on Cinder Steps, 0.38.351: "The cannons arrived late and were by themselves and
## Clockwork didn't attack the cannons." Two Field Cannons stood alone by the Clockwork's base for ~20 s (9:05-9:27) and
## shelled two unfinished Light Works while its army walked back to rest on its gears and pushed elsewhere.
## Why nothing went: a raid at the base is an enemy within 330 px of one of its buildings (AI._threats), and a Field Cannon
## shells from 430: guns standing off out of that ring were no raid at all; the push meets guns only on its own road
## (AICwGuns, the push's and the whole army's gun rush); and a raid is weighed by its units' price, so two guns alone were
## "a raid worth 340", the price of a squad of soldiers.
## Now (Normal and up; the Clockwork and the Brood): enemy guns (Field Cannons, Mortars) the side sees within NEAR_HOME of
## its buildings or NEAR_ARMY of its free army, with a THIN guard (the armed enemy soldiers within GUARD_R of them, worth
## at most GUARD_SHARE of the guns' own price: a gun's real worth against an escort is a slow thing that loses a melee, not
## its shelling range), get a HUNTING SQUAD: the fastest free units that can hit them first (the nearest among equals),
## until it is worth K times the guard plus half the guns (canister as it closes), at least MIN_N units (the whole free
## army if that is what it takes: the guard is thin); it rushes the guns (AICwGuns.rush: spread over the guns, a guard in the way cut down first),
## follows them while seen, and gives up past LEASH from its buildings, after CHASE_T s, out of sight MEMORY s, or when the
## guard grows past what it is worth / GIVE_K; then it goes back to the army. Switch `cwghunt:off`.

static var _args := OS.get_cmdline_user_args()
static var on := not (_args.has("cwghunt:off") or _args.has("cwg:off"))

const NEAR_HOME := 760.0        # (px) guns this near one of our buildings (a Field Cannon reaches 430) ...
const NEAR_ARMY := 900.0        # (px) ... or this near our free army's middle
const GROUP_R := 450.0          # (px) guns this near each other are one battery
const GUARD_R := 350.0          # (px) armed enemy soldiers (not guns) this near a gun guard it
const GUARD_SHARE := 1.0        # the guard worth at most this share of the guns: thin
const K := 1.6                  # the squad worth this many times the guard + half the guns ...
const MIN_V := 220.0            # ... and at least this
const MIN_N := 4                # at least this many units (or all the free army has)
const GIVE_K := 1.2             # the guard (as seen now) worth more than the squad / GIVE_K: it gives up
const LEASH := 1500.0           # (px) from our buildings
const CHASE_T := 45.0           # (s)
const MEMORY := 8.0             # (s)
const COOL := 15.0              # (s) a battery given up on is left this long
const EVERY := 1.0
const Guns := preload("res://scripts/ai_cw_guns.gd")

var ai = null
var game: Game = null
var hunt := {}                  # guns, by, t0, seen, at
var cool := {}                  # gun -> clock until
var _next := 0.0
var _mem := {}                  # gun -> [clock, position]
var n := {"sent": 0, "won": 0, "guns_killed": 0, "lost": 0, "gave_up": 0}


func _init(owner) -> void:
	ai = owner
	game = owner.game


func active() -> bool:
	return on and ai.difficulty >= 1 and not ai.peaceful and (game.mission == null)


func has(u: Unit) -> bool:
	return not hunt.is_empty() and (hunt["by"] as Array).has(u)


func _say(s: String) -> void:
	if game.mlog:
		game.mlog.add("%s%s" % [game.mlog.who(ai.team), s])


static func is_gun(o: Unit) -> bool:
	return o.kind == "cannon" or o.kind == "mortar"


## Every army think: `army` the free army (not on an errand, the push, a wave); returns it less the squad.
func tick(army: Array) -> Array:
	if not active() or game.over:
		return army
	if game.clock >= _next:
		_next = game.clock + EVERY
		for o in cool.keys():
			if not is_instance_valid(o) or o.dead or float(cool[o]) <= game.clock:
				cool.erase(o)
		if hunt.is_empty():
			_look(army)
		else:
			_follow()
	if hunt.is_empty():
		return army
	return army.filter(func(u: Unit) -> bool: return not (hunt["by"] as Array).has(u))


func _free(u: Unit) -> bool:
	if u.dead or u.off_field or u.is_worker() or not u.has_attack() or u.is_air() or u.aboard != null:
		return false
	if u.kind == Defs.GREAT_WINDER_KIND or u.kind == "powder_wagon" or u.order == "sacrifice":
		return false
	if float(u.d.get("speed", 0)) < 30.0:
		return false
	if u.get("wind") != null and not u.runs_on_spring() and float(u.wind) < 0.35:
		return false            # (the Clockwork: run down, it stays on its gears)
	if String(game.faction_of(ai.team)) == "brood":
		if BroodNew.ROOTERS.has(u.kind) or BroodNew.is_father(u.kind) or BroodRoot.in_cocoon(u) or u.moult_t >= 0.0:
			return false
		if u == ai.get("_scout") or (ai.get("held") != null and ai.held.has(u)):
			return false
	if ai.get("units_mgr") != null and ai.units_mgr != null and not ai.units_mgr.free_for(u, "gunhunt"):
		return false
	return true


func _visible_guns() -> Array:
	var out: Array = []
	for o in game.ai_units(ai.team):
		if o.team < 0 or o.dead or o.off_field or not is_gun(o) or not game.hostile(o.team, ai.team):
			continue
		if game.is_visible_to(ai.team, o.position):
			_mem[o] = [game.clock, o.position]
			out.append(o)
		elif _mem.has(o) and game.clock - float(_mem[o][0]) < MEMORY:
			out.append(o)
	for o in _mem.keys():
		if not is_instance_valid(o) or o.dead or game.clock - float(_mem[o][0]) > MEMORY:
			_mem.erase(o)
	return out


func _gpos(o: Unit) -> Vector2:
	if game.is_visible_to(ai.team, o.position) or not _mem.has(o):
		return o.position
	return _mem[o][1]


func _guard(guns: Array) -> Array:
	var out: Array = []
	for g in guns:
		for o in game.ai_units_near(ai.team, _gpos(g), GUARD_R):
			if out.has(o) or o.dead or o.off_field or not game.hostile(o.team, ai.team) or is_gun(o) or o.is_worker():
				continue
			if not o.has_attack() or not ai._sighted(o):
				continue          # (seen now, or a moment ago: AI._sighted's memory)
			out.append(o)
	return out


func _value(list: Array) -> float:
	var v := 0.0
	for u in list:
		if is_instance_valid(u) and not u.dead:
			v += float(Game.unit_value(u))
	return v


func _mid(list: Array) -> Vector2:
	var c := Vector2.ZERO
	for u in list:
		c += _gpos(u)
	return c / maxf(1.0, float(list.size()))


static var dbg := _args.has("gunhdbg")


func _look(army: Array) -> void:
	var guns: Array = _visible_guns().filter(func(o) -> bool: return not cool.has(o))
	if dbg:
		print("[gunh %.0f] t%d guns %d army %d free %d" % [game.clock, ai.team, guns.size(), army.size(), army.filter(func(u: Unit) -> bool: return _free(u)).size()])
	if guns.is_empty():
		return
	var free: Array = army.filter(func(u: Unit) -> bool: return _free(u))
	if free.is_empty():
		return
	var fc := Vector2.ZERO
	for u in free:
		fc += u.position
	fc /= free.size()
	var near: Array = guns.filter(func(o: Unit) -> bool: return ai._home_dist(_gpos(o)) < NEAR_HOME or _gpos(o).distance_to(fc) < NEAR_ARMY)
	if near.is_empty():
		return
	near.sort_custom(func(a: Unit, b: Unit) -> bool: return ai._home_dist(_gpos(a)) < ai._home_dist(_gpos(b)))
	var first: Unit = near[0]
	var battery: Array = guns.filter(func(o: Unit) -> bool: return _gpos(o).distance_to(_gpos(first)) < GROUP_R)
	var guard := _guard(battery)
	var gv := _value(battery)
	var dv := _value(guard)
	if dv > gv * GUARD_SHARE:
		return                  # (a real army with its guns: the defence's, the push's)
	var cost: float = dv + 0.5 * gv
	var need: float = maxf(MIN_V, K * cost)
	var at := _mid(battery)
	var pool: Array = free.filter(func(u: Unit) -> bool: return battery.any(func(g) -> bool: return u.can_hit(g)))
	pool.sort_custom(func(a: Unit, b: Unit) -> bool:
		var sa := float(a.d.get("speed", 60))
		var sb := float(b.d.get("speed", 60))
		if absf(sa - sb) > 8.0:
			return sa > sb
		return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	var squad: Array = []
	var sv := 0.0
	for u in pool:
		if sv >= need and squad.size() >= MIN_N:
			break
		squad.append(u)
		sv += float(Game.unit_value(u))
	if dbg:
		print("   battery %d gv %d guard %d dv %d need %d sv %d squad %d pool %d" % [battery.size(), gv, guard.size(), dv, need, sv, squad.size(), pool.size()])
	if sv < need or squad.size() < mini(MIN_N, pool.size()) or squad.is_empty():
		if game.clock - float(hunt.get("_said", -99.0)) > 30.0:
			pass
		return
	hunt = {"guns": battery, "by": squad, "t0": game.clock, "seen": game.clock, "at": at}
	n["sent"] += 1
	if ai.get("units_mgr") != null and ai.units_mgr != null and AIUnits.on_for(ai):
		for u in squad:
			ai.um().take(u, "gunhunt", {"release": release, "holds": has})
	Guns.rush(ai, squad, battery, guard)
	_say(" hunts %d enemy gun%s (%d) with a thin guard (%d) at %s: %d units (%d), the fastest first" % [battery.size(),
		"" if battery.size() == 1 else "s", int(gv), int(dv), _where(at), squad.size(), int(sv)])


func _where(p: Vector2) -> String:
	return "(%d, %d)" % [int(p.x / Defs.TILE), int(p.y / Defs.TILE)]


func release(u: Unit) -> void:
	if hunt.is_empty():
		return
	(hunt["by"] as Array).erase(u)


func _follow() -> void:
	var by: Array = (hunt["by"] as Array).filter(func(u) -> bool: return is_instance_valid(u) and not u.dead)
	n["lost"] += (hunt["by"] as Array).size() - by.size()
	hunt["by"] = by
	var before: int = (hunt["guns"] as Array).size()
	var guns: Array = (hunt["guns"] as Array).filter(func(o) -> bool: return is_instance_valid(o) and not o.dead and not o.off_field)
	n["guns_killed"] += before - guns.size()
	hunt["guns"] = guns
	if guns.is_empty():
		n["won"] += 1
		_say("'s hunters killed the enemy guns")
		_end("")
		return
	var vis: Array = guns.filter(func(o: Unit) -> bool: return game.is_visible_to(ai.team, o.position))
	for o in vis:
		_mem[o] = [game.clock, o.position]
	if not vis.is_empty():
		hunt["seen"] = game.clock
		hunt["at"] = _mid(vis)
	var guard := _guard(guns)
	var why := ""
	if by.is_empty():
		why = "its hunters fell"
	elif game.clock - float(hunt["seen"]) > MEMORY:
		why = "out of sight"
	elif ai._home_dist(hunt["at"]) > LEASH:
		why = "past the leash"
	elif game.clock - float(hunt["t0"]) > CHASE_T:
		why = "too long"
	elif not guard.is_empty() and ((_value(guard) * GIVE_K > _value(by) and not Guns.at_guns(by, guns)) \
			or _value(by) < Guns.K_CONTACT * (_value(guard) + 0.5 * _value(guns))):
		why = "their guard is too strong now"          # (guns alone never: turning round in their canister is the worst)
	if why != "":
		n["gave_up"] += 1
		for o in guns:
			cool[o] = game.clock + COOL
		_end(why)
		return
	Guns.rush(ai, by, guns, guard)


func _end(why: String) -> void:
	var by: Array = hunt.get("by", [])
	hunt = {}
	if dbg:
		print("[gunh %.0f] t%d end: %s" % [game.clock, ai.team, why])
	if why != "":
		_say(" gives up its hunt of the enemy guns: %s" % why)
	var to: Vector2 = ai._post_spot()
	for u in by:
		if not is_instance_valid(u) or u.dead:
			continue
		if ai.get("units_mgr") != null and ai.units_mgr != null and AIUnits.on_for(ai):
			ai.um().drop(u, "gunhunt")
		if to != Vector2.INF:
			u.cmd_move(ai._home_spot(to), true)


static func counters(list: Array) -> Dictionary:
	var out := {}
	for h in list:
		for k in h.n:
			out[k] = int(out.get(k, 0)) + int(h.n[k])
	return out
