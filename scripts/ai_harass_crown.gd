class_name AIHarassCrown
extends RefCounted
## THE CROWN COMPUTER AGAINST HARASS (ai-harass-crown, docs/ai_harass_crown.md). The owner beat the Hard OPTIMAL computer
## by raiding its workers early and again and again; the harass practice player (scripts/bench_raid.gd, docs/bench_harass.md)
## showed the Crown computer bleeding most of all: against it the Crown had half the labourers at 8:00 (24 against 42 v the
## Crown raids, 21 against 34 v the Raptors) though the raiders killed only a few: a raid near the workers turned off its
## economy rules (_raided, _posts_threat), held the whole army at home (AI._army's threat branch) and sent the hands to sit
## at a hall for up to a minute. Four fixes, the Crown COMPUTER only (Normal and up, never a benchmark player, no game number
## changed), each with its switch (`-- ahcr<name>:on/off`; `-- ahcr:off` all off; `-- ahcrteam:<n>` only that team, for
## the study's mirror games):
##  1. open   THE FLEXIBLE OPENING: no blind lean to the Horseman rush before the scout's read (the common opening until
##            then). `openx`: one extra pick of the plan when the read turns sharply (GREEDY/NORMAL -> AGGRESSIVE: raiders
##            at the workers) after the stage's switch is used (measured with open; left off: see the doc).
##  2. raid   THE RAID ANSWER SIZED TO THE RAID: a raid (fast units, or RAID_FEW armed units at most) worth at most
##            RAID_SHARE of the army at home and RAID_MAX is a small raid: a squad worth RAID_K times it goes to it (the nearest men, riders first against riders), the rest
##            of the army plays on (waves, the post); the economy keeps going (labourers trained, the free-post rules on);
##            the hands that ran go to a safe post after REPOST_AFTER s instead of waiting; a hall raided GUARD_RAIDS times
##            keeps GUARD_N Musketeers by it.
##  3. gather THE WAVE GOES TOGETHER: a wave leaves the rally only when GATHER_SHARE of its value is there (GATHER_MAX s
##            at most), unless home is attacked.
##  4. hit    HIT BACK: raided, its own riders' raid forms at once (the raid block lifted); a scouted weakness (the enemy
##            army reckoned at most WEAK_SHARE of ours) sends the wave now.
## DEFAULTS: see ON (what was measured to help stays on; docs/ai_harass_crown.md has the numbers).

const NAMES := ["open", "openx", "raid", "gather", "hit"]
const ON := {"open": true, "openx": false, "raid": true, "gather": false, "hit": false}

const RAID_SHARE := 0.45         # a raid worth at most this share of the army at home ...
const RAID_MAX := 650.0          # ... and at most this much is a small raid
const RAID_FAST := 85.0         # a raid: fast units (riders, Raptors) ...
const RAID_FEW := 4              # ... or this few armed units
const RAID_K := 2.0              # the squad sent is worth this many times the raid
const RAID_MIN_N := 2            # ... and at least this many men
const RAID_LEASH := 520.0        # a squad man this far from our nearest building comes back
const REPOST_AFTER := 7.0        # a hand that ran goes to a safe post after this long (AI.FLEE_MAX is 60)
const HOT_R := 650.0             # a post this near a raider seen lately is no safe post ...
const HOT_T := 25.0              # ... for this long
const REPOST_GAP := 30.0         # a hand is sent to a new post at most once in this long
const POST_R := 520.0            # the squad stands at our work site this near the raid (else at the raid)
const GUARD_MAX := 4             # guards a hall is given in a game at most (the dead are replaced up to this)
const GUARD_RAIDS := 2           # a hall raided this many times (at least RAID_GAP apart) keeps a guard
const RAID_GAP := 40.0
const GUARD_N := 2
const GATHER_SHARE := 0.8
const GATHER_R := 520.0
const GATHER_MAX := 40.0
const WEAK_SHARE := 0.45         # the enemy army reckoned at most this share of ours: go now
const WEAK_MIN := 700.0          # ... our army worth this much at least
const WEAK_FROM := 300.0         # ... from 5:00
const RAIDED_RECENT := 60.0      # raided in the last this many seconds: its own riders go out

static var _args: PackedStringArray = OS.get_cmdline_user_args()


## Is fix `name` switched on (the command line over ON)?
static func sw(name: String) -> bool:
	if _args.has("ahcr:off"):
		return false
	if _args.has("ahcr%s:on" % name):
		return true
	if _args.has("ahcr%s:off" % name):
		return false
	if _args.has("ahcr:on"):
		return true
	return bool(ON.get(name, false))


var ai = null                    # the AICrown
var game: Game = null
var team := 0
var _team_ok := true
var squad: Dictionary = {}       # Unit -> {"spot": Vector2, "t0": float}: the men sent to a small raid
var guards: Dictionary = {}      # Unit -> hall (Building): the hall guards
var _raids_at: Dictionary = {}   # hall -> [clock of each raid seen near it]
var _given: Dictionary = {}      # hall -> guards given so far
var _seen: Array = []            # [position, clock] of the raids at home lately (the hands keep away)
var _small_t := -1.0             # (cache) the clock _small was worked out
var _small := false
var raid_peak := 0.0             # the biggest raid at home lately (worth), and when
var raid_peak_t := -100.0
const PEAK_FOR := 90.0
var raided_t := -100.0           # the last time workers were raided (an armed enemy near them)
var _gather_t := -1.0            # the clock a wave first stood ready
var extra_used := false
var last_read := ""
var stats := {"small_raids": 0, "squads_sent": 0, "reposted": 0, "guards_set": 0, "waves_held": 0, "weak_go": 0,
		"raid_lifted": 0, "extra_pick": 0, "lean_skipped": 0}
var _said := {}


func _init(a) -> void:
	ai = a
	game = a.game
	team = a.team
	for s in _args:
		if s.begins_with("ahcrteam:"):
			_team_ok = int(s.substr(9)) == team


func on(name: String) -> bool:
	if not _team_ok or ai == null or game == null or ai.bench != null or ai.difficulty < 1 or ai.peaceful or game.mission != null:
		return false
	if not ai.on:
		return false
	return sw(name)


func _say(key: String, msg: String, gap := 45.0) -> void:
	if game.clock - float(_said.get(key, -999.0)) < gap:
		return
	_said[key] = game.clock
	ai.say(msg)


# ------------------------------------------------------------------ 1. the flexible opening

## (ai_optimal.lean_now) no lean before the scout: the common opening until a read.
func lean_blocked() -> bool:
	if on("open"):
		stats["lean_skipped"] += 1
		return true
	return false


## (ai_optimal._go) the stage's switch is used; a sharp change of read earns one more.
func extra_switch(read: String) -> bool:
	var prev := last_read
	if not on("openx") or extra_used:
		return false
	if read == "AGGRESSIVE" and prev in ["GREEDY", "NORMAL", "DEFENSIVE", ""]:
		extra_used = true
		stats["extra_pick"] += 1
		_say("open", "its read turned (%s to %s): it may pick again once" % [prev if prev != "" else "none", read], 0.0)
		return true
	return false


func note_read(read: String) -> void:
	last_read = read


# ------------------------------------------------------------------ 2. the raid answer

## The value of the armed enemies at the spots (AI._assess).
func _raid_value(spots: Array) -> float:
	var v := 0.0
	for sp in spots:
		v += float(ai._assess(sp)["value"])
	return v


## The army at home: the men not in a wave, the squads already out at raids counted too (else sending a squad made the
## same raid look big on the next think and the answer flipped back to the whole army).
func _home_value(army: Array) -> float:
	var v := 0.0
	for u in army:
		if not ai._wave_set.has(u) and not squad.has(u):
			v += ai._unit_value(u)
	for u in squad:
		if is_instance_valid(u) and not u.dead:
			v += ai._unit_value(u)
	return v


## A raid small enough for a squad (worked out once a second).
func small_raid(army: Array, spots: Array) -> bool:
	if not on("raid") or spots.is_empty():
		return false
	if game.clock - _small_t < 1.0:
		return _small
	_small_t = game.clock
	_small = false
	var raid := 0.0
	var n := 0
	var fast := true
	for sp in spots:
		var a: Dictionary = ai._assess(sp)
		raid += float(a["value"])
		n += int(a["count"])
		fast = fast and float(a["speed"]) >= RAID_FAST
	if raid <= 0.0:
		return false
	if not fast and n > RAID_FEW:
		return false            # (a force of slow soldiers is no raid: the shared defence and its line meet it)
	if raid >= raid_peak or game.clock - raid_peak_t > PEAK_FOR:
		raid_peak = raid
		raid_peak_t = game.clock
	var home := _home_value(army)
	if raid > RAID_MAX or raid > home * RAID_SHARE:
		return false
	for h in ai._halls():
		if h.built and float(h.hp) < float(h.max_hp) * 0.5 and game.ai_units_near(team, h.center(), 260.0).any(func(o: Unit) -> bool: return game.hostile(o.team, team) and not o.dead and not o.is_worker()):
			return false        # (a hall about to fall gets the whole answer)
	_small = true
	return true


## (AICrown._defend) answer each small raid with a squad worth RAID_K times it. true = handled.
func defend(army: Array, spots: Array) -> bool:
	if not small_raid(army, spots):
		_release_all()
		return false
	raided_t = game.clock
	stats["small_raids"] += 1
	_note_hall_raids(spots)
	_note_seen(spots)
	# the squad men: dead or too far are let go; the rest follow their raid
	var asses: Array = []
	for sp in spots:
		asses.append(ai._assess(sp))
	for u in squad.keys():
		if not is_instance_valid(u) or u.dead:
			squad.erase(u)
			continue
		var e: Dictionary = squad[u]
		var a: Dictionary = {}
		for x in asses:
			if (x["spot"] as Vector2).distance_to(e["spot"]) < 400.0:
				a = x
				break
		if a.is_empty() or ai._home_dist(u.position) > RAID_LEASH or game.clock - float(e["t0"]) > 45.0:
			_release(u)
			continue
		e["spot"] = a["spot"]
		# (it stands at the work site the raid came for: no chase of riders round the base)
		var post: Vector2 = e["post"]
		if u.order == "idle" and u.target == null and u.position.distance_to(post) > 120.0:
			u.cmd_move(post + Vector2(randf_range(-30, 30), randf_range(-30, 30)), true)
	for a in asses:
		var spot: Vector2 = a["spot"]
		var need: float = maxf(float(a["value"]) * RAID_K, 1.0)
		var got := 0.0
		var n := 0
		for u in squad:
			if (squad[u]["spot"] as Vector2).distance_to(spot) < 400.0:
				got += ai._unit_value(u)
				n += 1
		if got >= need and n >= RAID_MIN_N:
			continue
		var fast: bool = float(a["speed"]) >= AI.FAST_SPEED
		var pool: Array = army.filter(func(u: Unit) -> bool:
			return not squad.has(u) and not guards.has(u) and not ai._wave_set.has(u) and not u.is_air() \
					and not ai._is_gun(u) and u.kind != "powder_wagon" and (not a["air_only"] or ai._hits_air(u)))
		pool.sort_custom(func(x: Unit, y: Unit) -> bool:
			# (against riders and Raptors the riders first, then the shooters; then the nearest)
			if fast:
				var xr: bool = float(x.d.get("speed", 60)) >= AI.FAST_SPEED * 0.85
				var yr: bool = float(y.d.get("speed", 60)) >= AI.FAST_SPEED * 0.85
				if xr != yr:
					return xr
			return x.position.distance_to(spot) < y.position.distance_to(spot))
		var sent := 0
		var post := _work_post(spot)
		for u in pool:
			if got >= need and n >= RAID_MIN_N:
				break
			squad[u] = {"spot": spot, "t0": game.clock, "post": post}
			u.cmd_move(post + Vector2(randf_range(-30, 30), randf_range(-30, 30)), true)
			got += ai._unit_value(u)
			n += 1
			sent += 1
		if sent > 0:
			stats["squads_sent"] += 1
			_say("raid", "meets a raid worth %d at its workers with %d soldiers worth %d; the rest of its army plays on" % [int(a["value"]), n, int(got)], 30.0)
	return true


## Our work site (a Farm, Mill or hall) nearest the raid, between it and the raid: where the squad stands.
func _work_post(spot: Vector2) -> Vector2:
	var best: Building = null
	var bd := POST_R
	for b in game.ai_buildings(team):
		if b.team != team or b.dead or not b.built or b.crew_max() == 0:
			continue
		var d: float = b.center().distance_to(spot)
		if d < bd:
			bd = d
			best = b
	if best == null:
		return spot
	return best.center().lerp(spot, 0.35)


func _note_seen(spots: Array) -> void:
	for sp in spots:
		_seen.append([sp, game.clock])
	while not _seen.is_empty() and game.clock - float(_seen[0][1]) > HOT_T:
		_seen.pop_front()


func _hot(p: Vector2) -> bool:
	for e in _seen:
		if game.clock - float(e[1]) <= HOT_T and (e[0] as Vector2).distance_to(p) < HOT_R:
			return true
	return false


func has(u: Unit) -> bool:
	return squad.has(u) or guards.has(u)


func _release(u: Unit) -> void:
	squad.erase(u)
	if is_instance_valid(u) and not u.dead and not ai._attacking:
		var post: Vector2 = ai._post_spot()
		if post != Vector2.INF:
			u.cmd_move(post, true)


func _release_all() -> void:
	for u in squad.keys():
		_release(u)
	squad.clear()


## (AICrown._army_first) a "rush" read that is only raiders its army can meet twice over does not hold the labourers
## back till 6 Musketeers stand (AI._army_first, the first 7 minutes).
func raid_only() -> bool:
	if not on("raid") or raid_peak <= 0.0 or game.clock - raid_peak_t > PEAK_FOR:
		return false
	var mine := 0.0
	for u in game.army(team):
		mine += ai._unit_value(u)
	if mine >= raid_peak * RAID_K and mine >= 200.0:
		stats["labs_kept"] = int(stats.get("labs_kept", 0)) + 1
		return true
	return false


## (AICrown._raided / _posts_threat) a small raid answered by its squad keeps the economy going.
func economy_on() -> bool:
	if not on("raid") or squad.is_empty():
		return false
	return _small and game.clock - _small_t < 2.0


func note_raided() -> void:
	raided_t = game.clock


## (AICrown._fled_back) the hands that ran from a raid go to a safe post after REPOST_AFTER s.
func repost(fled: Dictionary) -> void:
	if not on("raid"):
		return
	for w in fled.keys():
		if not is_instance_valid(w) or w.dead:
			continue
		var e: Dictionary = fled[w]
		if game.clock - float(e["since"]) < REPOST_AFTER or w.order == "build":
			continue
		if game.clock - float(w.get_meta("ahcr_rp", -999.0)) < REPOST_GAP:
			continue
		var site := _safe_post(w)
		if site == null:
			continue
		fled.erase(w)
		w.set_meta("guard", false)
		w.set_meta("ahcr_rp", game.clock)
		w.cmd_gather(site)
		stats["reposted"] += 1


func _safe_post(w: Unit) -> Building:
	var best: Building = null
	var bd := INF
	for b in game.ai_buildings(team):
		if b.team != team or b.dead or not b.built or b.crew_max() == 0 or b.haul_cap() > 0 or b.barren():
			continue
		if b.crew.size() >= b.crew_max():
			continue
		if ai._unsafe(b.center(), w.position) or _hot(b.center()):
			continue
		var d: float = b.center().distance_to(w.position)
		if d < bd:
			bd = d
			best = b
	return best


## Count the raids near each hall; a hall raided GUARD_RAIDS times keeps GUARD_N Musketeers.
func _note_hall_raids(spots: Array) -> void:
	for h in ai._halls():
		if not h.built:
			continue
		if not spots.any(func(sp: Vector2) -> bool: return sp.distance_to(h.center()) < 520.0):
			continue
		var l: Array = _raids_at.get(h, [])
		if l.is_empty() or game.clock - float(l[-1]) > RAID_GAP:
			l.append(game.clock)
			_raids_at[h] = l


func guard_tick(army: Array) -> void:
	if not on("raid"):
		return
	for u in guards.keys():
		var h = guards[u]
		if not is_instance_valid(u) or u.dead or not is_instance_valid(h) or h.dead:
			guards.erase(u)
	for h in _raids_at.keys():
		if not is_instance_valid(h) or h.dead:
			_raids_at.erase(h)
			continue
		if (_raids_at[h] as Array).size() < GUARD_RAIDS:
			continue
		var have := guards.values().filter(func(x) -> bool: return x == h).size()
		if have >= GUARD_N or int(_given.get(h, 0)) >= GUARD_MAX:
			_post_guards(h)
			continue
		var pool: Array = army.filter(func(u: Unit) -> bool: return u.kind == "musketeer" and not squad.has(u) and not guards.has(u) and not ai._wave_set.has(u))
		pool.sort_custom(func(x: Unit, y: Unit) -> bool: return x.position.distance_to(h.center()) < y.position.distance_to(h.center()))
		for u in pool.slice(0, mini(GUARD_N - have, GUARD_MAX - int(_given.get(h, 0)))):
			guards[u] = h
			_given[h] = int(_given.get(h, 0)) + 1
			stats["guards_set"] += 1
			_say("guard%d" % h.get_instance_id(), "keeps %d Musketeers by a Town Hall raided %d times" % [GUARD_N, (_raids_at[h] as Array).size()], 9999.0)
		_post_guards(h)


func _post_guards(h: Building) -> void:
	# (between the hall and its Farms: where the raiders come for the hands)
	var c := h.center()
	var farms: Array = ai._mine("farm").filter(func(f: Building) -> bool: return f.center().distance_to(c) < 420.0)
	var p := c
	if not farms.is_empty():
		var fc := Vector2.ZERO
		for f in farms:
			fc += f.center()
		p = c.lerp(fc / farms.size(), 0.6)
	for u in guards:
		if guards[u] == h and u.order == "idle" and u.target == null and u.position.distance_to(p) > 90.0:
			u.cmd_move(p + Vector2(randf_range(-40, 40), randf_range(-40, 40)), true)


## (AICrown._army, before the shared army think) the squads come home once the raid is gone; the guards; hitting back.
func army_tick() -> void:
	if not (on("raid") or on("hit")):
		return
	if on("raid") and not squad.is_empty() and ai._threat() == Vector2.INF:
		_release_all()
	var army: Array = game.army(team).filter(func(u: Unit) -> bool:
		return not ai._raiders.has(u) and not ai._on_errand(u) and u.kind != "powder_wagon" and not u.is_air())
	guard_tick(army)
	hit_tick(army.filter(func(u: Unit) -> bool: return not ai._horse_coming(u)))


# ------------------------------------------------------------------ 3. the wave goes together

## (AICrown._wave_worth) false = the wave waits for its men at the rally.
func gather_wait(ready: Array) -> bool:
	if not on("gather") or ai._threat() != Vector2.INF and not ai._threat_minor(ready, ai._threats()):
		_gather_t = -1.0
		return false
	var hall: Array = ai._halls()
	if hall.is_empty() or ready.is_empty():
		return false
	var front: Vector2 = ai.ch.home_front(ai._rally_front(hall[0]))
	var all := 0.0
	var at := 0.0
	for u in ready:
		var v: float = ai._unit_value(u)
		all += v
		if u.position.distance_to(front) < GATHER_R:
			at += v
	if all <= 0.0 or at >= all * GATHER_SHARE:
		_gather_t = -1.0
		return false
	if _gather_t < 0.0:
		_gather_t = game.clock
	if game.clock - _gather_t > GATHER_MAX:
		_gather_t = -1.0
		return false
	stats["waves_held"] += 1
	_say("gather", "its wave waits at the rally for its men (%d of %d there)" % [int(at), int(all)], 30.0)
	return true


# ------------------------------------------------------------------ 4. hit back

func hit_tick(ready: Array) -> void:
	if not on("hit"):
		return
	# its own riders' raid at once while its workers are raided
	if game.clock - raided_t < RAIDED_RECENT and ai._raiders.is_empty() and ai._raid_block > game.clock:
		ai._raid_block = game.clock
		stats["raid_lifted"] += 1
		_say("lift", "raided at home: its own riders go for the enemy's workers", 60.0)
	# a scouted weakness: the wave goes now
	if ai._attacking or game.clock < WEAK_FROM:
		return
	var mine := 0.0
	for u in ready:
		mine += ai._unit_value(u)
	if mine < WEAK_MIN:
		return
	var est: float = ai.foe_reckon()
	if est <= 0.0 or est > mine * WEAK_SHARE:
		return
	var sup: int = ai._army_supply(ready)
	if sup < ai._attack_at:
		ai._attack_at = sup
		stats["weak_go"] += 1
		_say("weak", "its army (%d) is more than twice what it reckons the enemy has (%d): it goes now" % [int(mine), int(est)], 60.0)


func summary() -> Dictionary:
	var out := stats.duplicate()
	var fixes := []
	for n in NAMES:
		if on(n):
			fixes.append(n)
	out["on"] = ",".join(fixes)
	return out
