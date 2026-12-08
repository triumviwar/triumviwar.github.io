extends RefCounted
## AI HARASS, THE CLOCKWORK (job ai-harass-clockwork, docs/ai_harass_clockwork.md). The owner's game (Crown v the Hard
## OPTIMAL Brood, won at 11:56 by raiding its workers early and often) gave five lessons for every computer; this is the
## CLOCKWORK computer's share of them (Normal and up, skirmish play only: no unit, building or balance number changed).
## Four fixes, each behind its own match switch `ahcw<name>:on/off` (`ahcw:off` = all off), each measured against the
## harass practice player (scripts/bench_raid.gd, docs/bench_harass.md) and the Hard OPTIMAL computers; DEFAULT says which
## are on by default (the measured ones that helped):
##  - `flex`   FLEXIBLE OPENING (ai_optimal.gd): with no real read when the pick is due, the shared safe opening (Balanced)
##             is kept, not a blind dice throw at an expensive build; and once in the opening a sharp change of read
##             (AGGRESSIVE: raiders at its workers, a rush) turns a build it switched to (Owls, Pendulums, Heavy Works,
##             Springers, Economy) back to Balanced even though it switched once already.
##  - `raid`   RAID RESPONSE (ai_cw_army.gd): a small raid is met by a group worth twice it against every faction (ai-fixes-a's
##             answer, on against the Crown only before), and a hall raided twice gets one Ratchet Turret by it.
##  - `gather` GATHER BEFORE FIGHTING (ai_clockwork.gd / ai_cw_push.gd): the push does not leave while a big part of the
##             army is still walking to the gathering point (30 s at most, never while home is attacked), and fresh units
##             join a push out only as a real group (a quarter of the push or more) from the gathering point.
##  - `hitback` HIT BACK (ai_clockwork.gd): raided at home (or the enemy army at our door) from 4:00, up to three wound
##             Clock Soldiers or Springers go for the enemy's workers with the computer's own harass steering (AIHarass).
##             v2 (the default form): only from 5:00 and only what it can spare (the army at home worth 2.5 times the
##             enemies at our buildings, 700 at least, and not behind the enemy army it reckons); `ahcwhitback:v1` the first.
## MEASURED (12 games an arm v the harass player to 15:00, 12 v the Hard OPTIMAL computers to 20:00, two base runs): flex,
## raid and gather each a little better on both sets, none beyond the noise: ON. Hit back worse in both forms: OFF.

const DEFAULT := {"flex": true, "raid": true, "gather": true, "hitback": false}

static var _args := OS.get_cmdline_user_args()
static var _team_only := _team_arg()


static func _team_arg() -> int:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("ahcwteam:"):
			return int(String(a).substr(9))
	return -1


## Is fix `name` on for this computer? (Clockwork, Normal and up, not in a story mission.)
static func on(ai, name: String) -> bool:
	if ai == null or ai.difficulty < 1:
		return false
	if ai.game == null or ai.game.faction_of(ai.team) != "clockwork":
		return false
	if ai.game.get("mission") != null:
		return false
	if ai.get("bench") != null and ai.bench != null:
		return false            # (the benchmark players keep their own play)
	if _team_only >= 0 and ai.team != _team_only:
		return false            # (studies: `ahcwteam:<n>` holds the fixes to one team, the mirror's measured side)
	if _args.has("ahcw:off"):
		return false
	if _args.has("ahcw%s:off" % name):
		return false
	if _args.has("ahcw%s:on" % name) or _args.has("ahcw%s:v1" % name) or _args.has("ahcw:on"):
		return true
	return bool(DEFAULT.get(name, false))


static func _log(ai, s: String) -> void:
	if ai.game.mlog:
		ai.game.mlog.add("%s %s" % [ai.game.mlog.who(ai.team), s])


# ------------------------------------------------------------------ 1. flexible opening (hooks in ai_optimal.gd)

const FLEX_FROM := ["owls", "pendulum", "heavy", "springer", "economy", "cs_rush", "rush"]

## tick(): the pick is due with no real read: keep the safe opening.
static func blind_pick(opt) -> Array:
	if not on(opt.ai, "flex"):
		return []
	return ["balanced", "a normal game"]


## _go(): may this switch go through although the stage's one switch is used? (once a game)
static func extra_switch(opt, read: String, plan: String) -> bool:
	if not on(opt.ai, "flex") or opt.get_meta("ahcw_flex", false):
		return false
	if read != "AGGRESSIVE" or plan != "balanced" or not FLEX_FROM.has(opt.current):
		return false
	if opt.stage_of(opt.game.clock) == "late":
		return false
	opt.set_meta("ahcw_flex", true)
	_log(opt.ai, "turns back to Balanced: the read changed sharply (%s, while it played %s)" % [read, opt.plan_name(opt.current)])
	return true


# ------------------------------------------------------------------ 2. raid response (hooks: ai_cw_army.sized_on, tick)

const RAID_R := 480.0           # px round a hall: armed enemies here are a raid at it
const RAID_GAP := 25.0          # s with no enemy at the hall before the next raid there counts as a new one
const TURRET_AT := 2            # raids at one hall before its turret
const TURRET_FREE := 330.0      # px: a turret of ours this near the hall already covers it

static func raid_on(ai) -> bool:
	return on(ai, "raid")


class State:
	var halls := {}             # Building -> {"n": raids, "last": clock enemies were last seen there, "turret": bool}
	var raided_t := -99.0       # the last clock any hall of ours had a raid at it
	var next_t := 0.0
	var hb_next := 0.0          # (hit back) not before this
	var hb_sent := 0
	var hb_units: Array = []
	var wait_from := -1.0       # (gather) the push has waited since
	var wait_said := -99.0


static func st(ai) -> State:
	if not ai.has_meta("ahcw_state"):
		ai.set_meta("ahcw_state", State.new())
	return ai.get_meta("ahcw_state")


## Every army think (AIClockwork._army_one): raids counted at each hall, the turret, the hit back.
static func tick(ai) -> void:
	if not (on(ai, "raid") or on(ai, "hitback")):
		return
	var s := st(ai)
	if ai.game.clock < s.next_t:
		return
	s.next_t = ai.game.clock + 2.0
	_count_raids(ai, s)
	if on(ai, "raid"):
		_turret(ai, s)
	if on(ai, "hitback"):
		_hit_back(ai, s)


static func _count_raids(ai, s: State) -> void:
	var g = ai.game
	for h in s.halls.keys():
		if not is_instance_valid(h) or h.dead:
			s.halls.erase(h)
	for h in ai._halls():
		if not h.built:
			continue
		var foes := 0
		for o in g.ai_units_near(ai.team, h.center(), RAID_R):
			if g.hostile(o.team, ai.team) and not o.dead and not o.off_field and not o.is_air() and ai._armed(o) and ai._sighted(o):
				foes += 1
		if foes == 0:
			continue
		var e: Dictionary = s.halls.get(h, {"n": 0, "last": -99.0, "turret": false})
		if g.clock - float(e["last"]) > RAID_GAP:
			e["n"] = int(e["n"]) + 1
		e["last"] = g.clock
		s.halls[h] = e
		s.raided_t = g.clock


static func _turret(ai, s: State) -> void:
	var k := Defs.CW_TURRET
	if not ai.game.requirement_met(ai.team, k) or ai._busy_building(k):
		return
	for h in s.halls.keys():
		var e: Dictionary = s.halls[h]
		if bool(e["turret"]) or int(e["n"]) < TURRET_AT:
			continue
		var covered := false
		for b in ai._mine(k):
			if b.center().distance_to(h.center()) < TURRET_FREE:
				covered = true
				break
		if covered:
			e["turret"] = true
			continue
		if ai._gold() < int(Defs.BUILDINGS[k]["cost"]):
			return
		var spot: Vector2i = GearEcon.room_spot(ai.game, ai.team, k, [h])
		if spot.x < 0:
			e["turret"] = true          # (no room by it: not asked again)
			continue
		ai._construct(k, spot)
		if ai._busy_building(k):
			e["turret"] = true
			_log(ai, "lays a Ratchet Turret by a hall raided %d times" % int(e["n"]))
		return


# ------------------------------------------------------------------ 3. gather before fighting (hooks: _army_gate, _join)

const GATHER_NEAR := 560.0      # px from the gathering point: a unit here is gathered
const GATHER_SHARE := 0.8       # this share of the army's value gathered, or it waits
const GATHER_MAX := 30.0        # s at most it waits
const JOIN_SHARE := 0.25        # fresh units join a push out as a group of this share of its supply or more

## True: the push waits (a big part of the army is still on its way to the gathering point).
static func gather_wait(ai, home: Array) -> bool:
	if not on(ai, "gather") or ai.army_g == null:
		return false
	var s := st(ai)
	var gp: Vector2 = ai.army_g.gather_pt
	if gp == Vector2.INF or ai._threat() != Vector2.INF:
		s.wait_from = -1.0
		return false
	var all := 0.0
	var near := 0.0
	for u in home:
		var v: float = ai._unit_value(u)
		all += v
		if u.position.distance_to(gp) < GATHER_NEAR:
			near += v
	if all <= 0.0 or near >= GATHER_SHARE * all:
		s.wait_from = -1.0
		return false
	if s.wait_from < 0.0:
		s.wait_from = ai.game.clock
	if ai.game.clock - s.wait_from >= GATHER_MAX:
		return false
	if ai.game.clock - s.wait_said > 40.0:
		s.wait_said = ai.game.clock
		_log(ai, "holds its push: %d of %d of its army has gathered, it waits for the rest" % [int(near), int(all)])
	return true


## The fresh units that may join a push out now ([] = not yet): from the gathering point, as a real group.
static func joiners(ai, push, home: Array) -> Array:
	if not on(ai, "gather") or ai.army_g == null:
		return home
	var gp: Vector2 = ai.army_g.gather_pt
	var at: Array = home if gp == Vector2.INF else home.filter(func(u) -> bool: return u.position.distance_to(gp) < GATHER_NEAR)
	var need := maxi(push.JOIN_SUPPLY, int(ceil(JOIN_SHARE * float(ai._army_supply(push.units)))))
	if ai._army_supply(at) < need:
		return []
	return at


# ------------------------------------------------------------------ 4. hit back

const HB_FROM := 240.0          # s: not before this
const HB_RAID_T := 60.0         # a raid at one of our halls this recently is pressure
const HB_DOOR := 400.0          # or the enemy's armed units at our buildings worth this much
const HB_N := 3                 # the most units sent (AIHarass.MAX_UNITS)
const HB_GAP := 70.0            # s between two hit-backs
const HB_WIND := 0.8
const HB_KINDS := ["clock_soldier", "springer"]
const HB_FROM2 := 300.0         # (v2) s: not before this
const HB_SPARE := 2.5           # (v2) the army at home worth this many times the enemies at our buildings
const HB_MIN_HOME := 700.0      # (v2) ... and at least this much
static var HB_V1 := OS.get_cmdline_user_args().has("ahcwhitback:v1")     # (the first version, measured: see the doc)


static func _hit_back(ai, s: State) -> void:
	var g = ai.game
	if g.clock < HB_FROM or g.clock < s.hb_next or ai.peaceful or ai._foe() < 0:
		return
	s.hb_units = s.hb_units.filter(func(u) -> bool: return is_instance_valid(u) and not u.dead and ai.hz().has(u))
	if not s.hb_units.is_empty():
		return
	var why := ""
	var door := 0.0
	for b in g.ai_buildings(ai.team):
		if b.team != ai.team or b.dead:
			continue
		for o in g.ai_units_near(ai.team, b.center(), 330.0):
			if g.hostile(o.team, ai.team) and not o.dead and not o.off_field and ai._armed(o) and ai._sighted(o):
				door += ai._unit_value(o)
		if door >= HB_DOOR:
			break
	if g.clock - s.raided_t < HB_RAID_T:
		why = "raided at home"
	elif door >= HB_DOOR:
		why = "the enemy is at our door"
	if why == "":
		return
	if not HB_V1 and g.clock < HB_FROM2:
		return
	var home_v := 0.0
	if not HB_V1:
		# (v2: only what it can spare: the army at home worth HB_SPARE times what is at our buildings, and not behind the
		# enemy army it reckons. v1 sent them whatever: against the harass player it lost more than it took)
		for u in g.army(ai.team):
			if ai._armed(u) and not u.is_air() and not (ai.push != null and ai.push.has(u)) and not ai.hz().has(u):
				home_v += ai._unit_value(u)
		if home_v < HB_SPARE * door or home_v < HB_MIN_HOME:
			return
		if ai.army_g != null and home_v < ai.army_g.reckon():
			return
	var gp: Vector2 = ai.army_g.gather_pt if ai.army_g != null else Vector2.INF
	var cands: Array = []
	for u in g.army(ai.team):
		if not HB_KINDS.has(u.kind) or u.dead or u.off_field or u.powered_down() or float(u.wind) < HB_WIND:
			continue
		if u.hp < u.max_hp * 0.7 or ai.hz().has(u) or ai._on_errand(u) or ai._raiders.has(u) or ai.bench_raider(u):
			continue
		if ai.push != null and ai.push.has(u):
			continue
		if ai.army_g != null and ai.army_g.defenders.has(u):
			continue
		if ai.scout != null and (u == ai.scout.unit or u == ai.scout.sentry):
			continue
		cands.append(u)
	if cands.size() < 2:
		return
	var c: Vector2 = gp if gp != Vector2.INF else g.center_of_team(ai.team)
	cands.sort_custom(func(a, b) -> bool: return a.position.distance_to(c) < b.position.distance_to(c))
	var sent: Array = []
	for u in cands.slice(0, HB_N):
		if ai.hz().add(u, "hits back: " + why):
			sent.append(u)
	if sent.is_empty():
		return
	s.hb_units = sent
	s.hb_sent += 1
	s.hb_next = g.clock + HB_GAP
	_log(ai, "hits back (%s): %d units go for the enemy's workers" % [why, sent.size()])
