extends RefCounted
## THE BALLOON HARASS (the owner, 2026-11-03: "Dragoon raids are one thing, balloon harass is another"; branch
## crown-builds-c, docs/crown_builds_c.md): the Crown computer's own plan of Observation Balloons from the Foundry carrying
## Musketeers over cliffs and water to strike where the enemy is not. Run by AICrown (scripts/ai_crown.gd) for its
## Balloon harass plan (`bl`, made only on that plan); the rest of the computer plays as Balanced (the main army holds the
## ramp post on HOLD at home, or goes out on its own waves at the same time).
##  - A PARTY is one balloon and up to four Musketeers from home (never the last HOME_KEEP of them). Each party goes to its
##    own TARGET, as far as it can from the other parties' targets and from the spots struck lately: several small strikes
##    at once at different places, to split the enemy's attention.
##  - TARGETS are the enemy's economy as its side has seen it: its workers (grubs, Winders, Labourers), the Brood's rooted
##    Rootmaws and its Mother's nest, the Clockwork's Mainspring, Cog Presses and Clocktowers, a Crown's Farms and Mills;
##    the enemy's start when nothing is known yet. Rated by the workers seen there lately and what the building feeds,
##    against the enemy army and the anti-air seen near it.
##  - ANTI-AIR is remembered where it was seen (AA_MEM s; a Ratchet Turret until seen gone): every unit that can hit a
##    flyer (Swifts, Springers, Ratchet Turrets, Skywings, Hatchlings, the Storm and Venom Challengers and Sires, Musketeers,
##    Cannon on canister). The flight goes round it (one waypoint to the side with the least of it on the way) and a
##    balloon backs off from it, unless its basket outguns it (a lone Swift or two: the basket shoots them down).
##  - Over the target: with no anti-air near, it HOVERS and the Musketeers fire from the basket (35% further, refilled from
##    the balloon's store) at the workers below, keeping the prey nearest so the basket picks it; with anti-air near, it
##    DROPS them on open ground by the workers and pulls back out of its reach, then LIFTS them out when the defence comes,
##    they are hurt, or the prey is gone. Then the next target, or home to RESTOCK powder (the pilot hauls kegs at a Mill,
##    Barracks or Town Hall) and out again.
##  - At home under attack, a loaded balloon near home hovers over the fight behind our line: the basket fires down too.
##  - The balloons' sight (14 tiles) is the scouting: every flight looks at the enemy's land; an empty balloon with no men
##    to carry floats out to watch the enemy's next hall sites from the safe side.
## Telegraphed and fair: a balloon is slow (46), big and seen from far; it sees only what its side sees (Game.side_sees);
## it knows where the enemy started (every computer does).

const HOME_KEEP := 2             # Musketeers kept at home at least (the ramp post) when a party is formed
const HOME_KEEP_BROOD := 5       # ... against the Brood (round A: its Timing attack at 5:45-6:30 took every main that sent
                                 # eight of its Musketeers away on two balloons)
const PARTY_MIN := 3             # a party goes with this many Musketeers or more
const PARTY_MAX := 4             # (Defs.DROPSHIP capacity)
const AA_MEM := 75.0             # (s) an anti-air unit seen this long ago is still feared where it was
const AA_MARGIN := 110.0         # (px) kept beyond an anti-air unit's reach
const HOVER_D := 170.0           # (px) the balloon hovers this far from its prey (the basket reaches 256)
const BASKET_R := 250.0
const FLEE_K := 1.0              # anti-air near worth more than this share of the party: back off
const STRIKE_MAX := 90.0         # (s) at one target at most
const NO_PREY := 14.0            # (s) nothing to shoot this long: the next target
const DROP_MAX := 40.0           # (s) on the ground at most before the lift
const LIFT_T := 22.0             # (s) the men walking to the balloon at most
const LOW_SHOTS := 14.0          # the basket's shots (store + men) under this: home to restock
const HURT := 0.45               # a balloon under this share of its health goes home and lets its men off
const SPOT_GAP := 650.0          # (px) the parties' targets this far apart at least (else rated down)
const USED_GAP := 360.0          # (px) a spot struck lately is rated down within this
const USED_FOR := 100.0          # (s) ... for this long
const DEFEND_R := 45.0           # (tiles) a loaded party this near home helps defend it
const FIRST_AT := 0.0            # (s) no strike before this (the plan's first balloon decides it)

var ai = null
var game: Game = null
var team := 0
var parties: Array = []          # [{b, men, phase, since, at, mode, wp, id, t0}]
var aa := {}                     # enemy anti-air (Unit or Building) -> [position, clock, value, reach]
var econ := {}                   # enemy economy seen (Building or rooted Unit) -> [position, clock, kind]
var prey_seen := {}              # enemy worker -> [position, clock]
var used: Array = []             # [position, clock] of the spots struck
var watched := {}                # enemy unit near a party -> true (its death is counted if a party killed it)
var log_lines: Array = []        # [clock, text] (the coach and the test read it)
# the numbers the coach and the doc report
var first_strike := -1.0         # the first shot from a basket at a target, or the first men on the ground there
var first_kill := -1.0
var strikes := 0                 # targets struck (hover or drop)
var drops := 0
var lifts := 0
var killed_value := 0
var killed_workers := 0
var lost_balloons := 0
var lost_men := 0
var trained := 0
var _seen_t := -99.0
var _next_id := 1
var _scout_b: Unit = null
var bad: Array = []              # [position, clock] where anti-air chased a party off
const BAD_R := 520.0
const BAD_FOR := 150.0
const EVADE_T := 7.0             # (s) a party flies away from anti-air this long (or till clear), then picks again
const DEFEND_MIN := 180.0        # an attack at home worth this much (seen) is helped from the air

## THE PARTY WAITS FOR ITS MEN (crown-coach-balloon, docs/crown-coach-balloon.md; the owner's Hollowfen game 2026-11-15:
## "Crown made a balloon but didn't load musketeers on it. Sent the balloon out without anyone, and then, scouted an attack
## from clockwork, sent musketeers on move command to die to the attack"). What was wrong: an empty balloon floated out
## 60-80 tiles toward the enemy to look (_watch); a party formed while it was out there, the men were ordered aboard
## after 20 s wherever the balloon was (they walked out toward it, into the enemy's push), and after 40 s the party ended
## "too few aboard" and the balloon floated out again alone. Now (switch `blfix:off` plays as before):
##  - an empty balloon WAITS AT HOME over its boarding spot (the side of the hall away from the enemy); never out alone;
##  - a party forms only while home is quiet (no armed enemy at our buildings, none seen near home lately) and the
##    balloon is home; the men walk to the spot on ATTACK-MOVE and board only once the balloon is over it;
##  - trouble at home while it loads calls the party off: the men stay with the army, the balloon stays home;
##  - it never leaves with fewer than PARTY_MIN - 1 aboard (and none left walking after it);
##  - on the way, a balloon that is hit (HIT_K of its health since it left) or under HURT turns back;
##  - the enemy's army is REMEMBERED where it was seen (ARMY_MEM s): targets near it rate down (strike where it is not,
##    e.g. while it is out pushing), and no drop beside it;
##  - the Clock Aviary is feared like anti-air (it makes the Swifts).
var fix_on := not OS.get_cmdline_user_args().has("blfix:off")
const ARMY_MEM := 50.0           # (s) an enemy soldier seen this long ago is still feared where it was
const QUIET_R := 20.0            # (tiles) an enemy army (seen lately) this near the MAIN hall keeps the party at home (one at
                                 # the natural does not: its own base is empty then, the best time to raid; the main's ramp holds)
const QUIET_V := 150.0           # ... worth this much
const LOAD_MAX := 45.0           # (s) the men boarding at most once the balloon is over the spot
const HIT_K := 0.2               # a balloon that has lost this share of its health since it left turns back
const AVIARY_R := 10.0           # (tiles) the Clock Aviary feared this far (its Swifts)
var army_seen := {}              # enemy soldier -> [position, clock, value]
var _quiet_since := 0.0
const QUIET_FOR := 20.0          # (s) home quiet this long before a party forms (no forming and calling off every few seconds)
const DEF_GAP := 25.0            # (s) after a party leaves a defence it does not take one up again for this long
var _spot := Vector2.INF
var _spot_t := -99.0


func _init(a) -> void:
	ai = a
	game = a.game
	team = a.team


func has(u) -> bool:
	if u == _scout_b:
		return true
	for p in parties:
		if p["b"] == u or (p["men"] as Array).has(u):
			return true
	return false


func say(s: String) -> void:
	log_lines.append([game.clock, s])
	ai.say(s)


## How many balloons the plan keeps: its "balloons" (2), one more on two halls with LABS_3 labourers (at most 3).
const LABS_3 := 26


func want() -> int:
	var n := int(ai.plan.get("balloons", 2))
	if ai._halls().size() >= 2 and game.workers(team).size() >= LABS_3:
		n += 1
	return mini(n, 3)


## The men in the baskets (Game.army leaves out the men aboard): the army the size of the economy counts them
## (round B: without them the plan trained soldiers before labourers, 15-16 labourers at 6:00-7:00 against Balanced's 21-28).
func aboard_supply() -> int:
	var n := 0
	for b in balloons():
		n += (b.passengers as Array).size()
	return n


func balloons() -> Array:
	return game.ai_units(team).filter(func(u: Unit) -> bool: return u.team == team and not u.dead and u.kind == "balloon")


func queued() -> int:
	var n := 0
	for f in ai._mine("foundry"):
		n += (f.queue as Array).count("balloon")
	return n


## The Foundry rigs the plan's balloons (before its cannon: the shared _produce may queue those behind).
func produce(upto := -1) -> void:
	var w := want() if upto < 0 else upto
	if balloons().size() + queued() >= w:
		return
	for f in ai._mine("foundry"):
		if not f.built or (f.queue as Array).size() >= 1:
			continue
		if game.can_train(f, "balloon") != "":
			continue
		if game.train(f, "balloon") == "":
			trained += 1
			say("the Foundry rigs a balloon (%d of %d)" % [balloons().size() + queued(), w])
			return


# ------------------------------------------------------------------ what the side sees

func _foe() -> int:
	return ai._foe()


func _aa_of(o) -> float:
	## its reach against a flyer (px), 0: none
	if o is Unit:
		var u: Unit = o
		if u.dead or u.off_field:
			return 0.0
		if u.kind == "cannon":
			return float(u.d.get("range", 0.0)) if u.mode == "canister" else 0.0
		if u.d.get("anti_air", false) or u.d.get("air_only", false):
			return maxf(float(u.d.get("range", 0.0)), 60.0)
		return 0.0
	if o is Building:
		var b: Building = o
		if b.dead or not b.built:
			return 0.0
		if b.d.get("anti_air", false):
			return maxf(float(b.d.get("range", 0.0)), 8.0 * Defs.TILE)
		if fix_on and b.kind == "cuckoo_house":
			return AVIARY_R * Defs.TILE        # (crown-coach-balloon: its Swifts come out of it)
	return 0.0


func _look() -> void:
	if game.clock - _seen_t < 1.0:
		return
	_seen_t = game.clock
	var foe := _foe()
	if foe < 0:
		return
	for u in game.ai_units(team):
		if u.team != foe or u.dead or u.off_field:
			continue
		if not game.side_sees(team, u.position):
			continue
		var r := _aa_of(u)
		if r > 0.0:
			aa[u] = [u.position, game.clock, float(Game.unit_value(u)), r]
		if u.is_worker():
			prey_seen[u] = [u.position, game.clock]
		elif u.has_attack() and not u.d.get("air_only", false) and not AIHarass.is_static(u):
			army_seen[u] = [u.position, game.clock, float(Game.unit_value(u))]
		elif BroodNew.is_nb(u.kind) and (u.kind == BroodNew.MAW or u.kind == BroodNew.QUEEN):
			econ[u] = [u.position, game.clock, u.kind]
	for b in game.ai_buildings(team):
		if b.team != foe or b.dead or b.ghost:
			continue
		if not game.side_sees(team, b.center()):
			continue
		var r2 := _aa_of(b)
		if r2 > 0.0:
			aa[b] = [b.center(), game.clock, float(int(b.d.get("cost", 100))), r2]
		if Defs.is_econ(b.kind) or b.kind == game.faction_hall(foe):
			econ[b] = [b.center(), game.clock, b.kind]
	# forget the dead, the old and what is seen gone
	for k in aa.keys():
		var e: Array = aa[k]
		var gone: bool = not is_instance_valid(k) or k.dead
		if gone or (k is Unit and game.clock - float(e[1]) > AA_MEM):
			aa.erase(k)
	for k in econ.keys():
		if not is_instance_valid(k) or k.dead:
			econ.erase(k)
	for k in prey_seen.keys():
		if not is_instance_valid(k) or k.dead or game.clock - float(prey_seen[k][1]) > 60.0:
			prey_seen.erase(k)
	for k in army_seen.keys():
		if not is_instance_valid(k) or k.dead or game.clock - float(army_seen[k][1]) > ARMY_MEM:
			army_seen.erase(k)


## Anti-air near a point: the value of what could hit a balloon there (seen lately).
func aa_at(p: Vector2, extra := 0.0) -> float:
	var v := 0.0
	for k in aa:
		var e: Array = aa[k]
		var pos: Vector2 = k.position if (k is Unit and is_instance_valid(k) and game.side_sees(team, k.position)) else e[0]
		if pos.distance_to(p) < float(e[3]) + AA_MARGIN + extra:
			v += float(e[2])
	return v


## Anti-air along a flight (sampled every 3 tiles).
func aa_line(a: Vector2, b: Vector2) -> float:
	var n := maxi(1, int(a.distance_to(b) / (3.0 * Defs.TILE)))
	# (ai-perf-all, docs/ai_perf_all.md: where each anti-air unit is and how far it reaches, once for the whole line, not
	# again at every point of it: the same sums, in the same order, as aa_at point by point; a balloon's route asked
	# for a hundred lines of a dozen points, 1,300 looks over the whole list, 48 ms)
	var ps: Array = []
	for k in aa:
		var e: Array = aa[k]
		var pos: Vector2 = k.position if (k is Unit and is_instance_valid(k) and game.side_sees(team, k.position)) else e[0]
		ps.append([pos, float(e[3]) + AA_MARGIN + 0.0, float(e[2])])
	var v := 0.0
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		var w := 0.0
		for q in ps:
			if (q[0] as Vector2).distance_to(p) < float(q[1]):
				w += float(q[2])
		v += w
	return v


## The enemy army seen near a point (armed, mobile, not workers).
func army_at(p: Vector2, r := 420.0) -> float:
	var foe := _foe()
	var v := 0.0
	for u in game.ai_units_near(team, p, r):
		if u.team == foe and not u.dead and not u.off_field and not u.is_worker() and u.has_attack() and not u.d.get("air_only", false) \
				and game.side_sees(team, u.position) and not AIHarass.is_static(u):
			v += float(Game.unit_value(u))
	return v


## (crown-coach-balloon) The enemy army near a point as last seen (ARMY_MEM s): the ones in sight where they are, the
## others where they were seen.
func army_mem(p: Vector2, r := 420.0) -> float:
	if not fix_on:
		return army_at(p, r)
	var v := 0.0
	for k in army_seen:
		var e: Array = army_seen[k]
		var pos: Vector2 = k.position if (is_instance_valid(k) and game.side_sees(team, k.position)) else e[0]
		if pos.distance_to(p) < r:
			v += float(e[2])
	return maxf(v, army_at(p, r))


## (crown-coach-balloon) Is home quiet enough to send men away? No armed enemy at our buildings, none seen near home lately.
func home_quiet() -> bool:
	if not fix_on:
		return true
	var home := _home()
	for thr in ai._threats():
		if thr.distance_to(home) < QUIET_R * Defs.TILE and army_at(thr, 450.0) >= 100.0:
			return false
	return army_mem(home, QUIET_R * Defs.TILE) < QUIET_V


func _party_value(p: Dictionary) -> float:
	var v := 0.0
	var b: Unit = p["b"]
	if is_instance_valid(b) and not b.dead:
		v += float(Game.unit_value(b)) * b.hp / b.max_hp
	for m in p["men"]:
		if is_instance_valid(m) and not m.dead:
			v += float(Game.unit_value(m)) * m.hp / m.max_hp
	return v


# ------------------------------------------------------------------ targets

func _targets() -> Array:
	## [position, base score, what]
	var out: Array = []
	var foe := _foe()
	if foe < 0:
		return out
	for k in econ:
		var e: Array = econ[k]
		var kind := String(e[2])
		var s := 15.0
		match kind:
			"mainspring": s = 45.0
			"rootmaw": s = 30.0
			"brood_mother": s = 20.0
			"cog_press", "farm", "powder_mill": s = 20.0
		out.append([e[0], s, kind])
	if out.size() < 3:
		# little seen yet: their start, and its flanks 13 tiles out (where a worker line or the next hall may be)
		var st: Vector2 = (Vector2(game.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE
		out.append([st, 12.0, "their start"])
		var size := Vector2(Game.W, Game.H) * Defs.TILE
		for k in 4:
			var q: Vector2 = st + Vector2.RIGHT.rotated(TAU * k / 4.0 + 0.4) * 13.0 * Defs.TILE
			if q.x > 64 and q.y > 64 and q.x < size.x - 64 and q.y < size.y - 64:
				out.append([q, 9.0, "the flank of their main"])
	return out


func _prey_near(p: Vector2, r := 420.0) -> int:
	var n := 0
	for k in prey_seen:
		if (prey_seen[k][0] as Vector2).distance_to(p) < r:
			n += 1
	return n


func _pick_target(party: Dictionary) -> Vector2:
	var b: Unit = party["b"]
	var best := Vector2.INF
	var bs := -INF
	var val := _party_value(party)
	for t in _targets():
		var p: Vector2 = t[0]
		var s: float = float(t[1]) + 8.0 * float(mini(_prey_near(p), 5))
		var aav := aa_at(p)
		s -= aav / maxf(val, 1.0) * 60.0
		if aav >= val * FLEE_K:
			s -= 80.0               # (too much anti-air to hover there: only a drop would do)
		s -= army_mem(p, 500.0) / maxf(val, 1.0) * 25.0
		for o in parties:
			if o != party and o["at"] != Vector2.INF and (o["at"] as Vector2).distance_to(p) < SPOT_GAP:
				s -= 60.0 if (o["at"] as Vector2).distance_to(p) < 200.0 else 25.0     # (another party is there)
		for u in used:
			if (u[0] as Vector2).distance_to(p) < USED_GAP and game.clock - float(u[1]) < USED_FOR:
				s -= 25.0
		for x in bad:
			if (x[0] as Vector2).distance_to(p) < BAD_R and game.clock - float(x[1]) < BAD_FOR:
				s -= 60.0           # (anti-air chased a party off near there lately)
		var w := _route(b.position, p)
		var line := aa_line(b.position, p) if w == Vector2.INF else aa_line(b.position, w) + aa_line(w, p)
		s -= minf(line / maxf(val, 1.0) * 10.0, 60.0)
		s -= b.position.distance_to(p) / 160.0
		if s > bs:
			bs = s
			best = p
	return best


## The way there: straight, or by one waypoint to the side with the least anti-air on the way.
func _route(a: Vector2, b: Vector2) -> Vector2:
	var straight := aa_line(a, b)
	if straight <= 0.0:
		return Vector2.INF
	var mid := (a + b) * 0.5
	var perp := (b - a).orthogonal().normalized()
	var best := Vector2.INF
	var bv := straight
	var size := Vector2(Game.W, Game.H) * Defs.TILE
	for k in [400.0, -400.0, 800.0, -800.0, 1200.0, -1200.0]:
		var w: Vector2 = (mid + perp * k).clamp(Vector2(64, 64), size - Vector2(64, 64))
		var v := aa_line(a, w) + aa_line(w, b) + absf(k) * 0.02
		if v < bv:
			bv = v
			best = w
	return best


# ------------------------------------------------------------------ the parties

func _home() -> Vector2:
	var halls: Array = ai._halls()
	var st := (Vector2(game.starts[team]) + Vector2(2.5, 2.0)) * Defs.TILE
	var best: Vector2 = st
	var bd := INF
	for h in halls:
		if h.built and h.center().distance_to(st) < bd:
			bd = h.center().distance_to(st)
			best = h.center()
	return best


## A spot for boarding: open ground by the hall, on the side away from the ramp... the hall's own side is good enough.
func _board_spot() -> Vector2:
	if fix_on:
		return _safe_spot()
	var home := _home()
	var reg := game.region_of(game.cell_of(home + Vector2(0, 90)))
	for r in [100.0, 140.0, 180.0, 230.0, 290.0]:
		for k in 12:
			var p: Vector2 = home + Vector2.RIGHT.rotated(TAU * k / 12.0) * r
			var c := game.cell_of(p)
			if game._clear_at(p, 16.0, team) and game.passable(c, team) and (reg < 0 or game.region_of(c) == reg):
				return p
	return home + Vector2(0, 110)


## (crown-coach-balloon) The boarding spot: open ground by the main hall on the side AWAY from the enemy (and its
## threats), on the hall's own level. Kept 5 s.
## (crown-coach-balloon) An attack on the main now (seen): what calls off a party that is loading (the memory of an army
## near home only keeps one from forming).
func _home_attacked() -> bool:
	var home := _home()
	for thr in ai._threats():
		if thr.distance_to(home) < QUIET_R * Defs.TILE and army_at(thr, 450.0) >= 100.0:
			return true
	return army_at(home, QUIET_R * Defs.TILE * 0.75) >= QUIET_V


func _safe_spot() -> Vector2:
	if _spot != Vector2.INF and game.clock - _spot_t < 5.0:
		return _spot
	var home := _home()
	var foe := _foe()
	var away: Vector2 = Vector2.ZERO
	if foe >= 0:
		away = (home - (Vector2(game.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE).normalized()
	var reg := game.region_of(game.cell_of(home + Vector2(0, 90)))
	var best := home + Vector2(0, 110)
	var bv := -INF
	for r in [110.0, 160.0, 220.0]:
		for k in 16:
			var dir := Vector2.RIGHT.rotated(TAU * k / 16.0)
			var p: Vector2 = home + dir * r
			var c := game.cell_of(p)
			if not (game._clear_at(p, 16.0, team) and game.passable(c, team) and (reg < 0 or game.region_of(c) == reg)):
				continue
			var v: float = dir.dot(away) * 100.0 - r * 0.1 - army_mem(p, 500.0) * 0.2
			if v > bv:
				bv = v
				best = p
	_spot = best
	_spot_t = game.clock
	return best


func _free_men() -> Array:
	var home := _home()
	var all: Array = game.army(team).filter(func(u: Unit) -> bool: return u.kind == "musketeer" and not u.dead and not has(u))
	var pool: Array = all.filter(func(u: Unit) -> bool:
		return u.hp >= u.max_hp * 0.7 and u.position.distance_to(home) < 30.0 * Defs.TILE and u.order in ["idle", "amove", "hold", "move"] \
			and u.target == null and not ai._raiders.has(u) and not ai._det.has(u) and not (ai._attacking and ai._wave_set.has(u)) \
			and not (ai.harass != null and ai.harass.has(u)) and not ai._on_errand(u))
	pool.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_to(home) < b.position.distance_to(home))
	var room := all.size() - home_keep()
	return pool.slice(0, clampi(room, 0, PARTY_MAX))


func home_keep() -> int:
	return HOME_KEEP_BROOD if ai._foe_is("brood") else HOME_KEEP


## A big attack at home (worth more than the army there): a loaded party comes back from anywhere to fire down on it.
func _big_threat(thr: Vector2) -> bool:
	return thr != Vector2.INF and army_at(thr, 450.0) > maxf(float(ai.ch.home_value()), DEFEND_MIN)


var _trace_t := 0.0
static var TRACE := OS.get_cmdline_user_args().has("bltrace:1")      # (crown-coach-balloon: a line every 3 s per balloon)


var _sum_t := 0.0


func _trace() -> void:
	if not TRACE or game.clock - _trace_t < 3.0:
		return
	_trace_t = game.clock
	if game.clock - _sum_t >= 60.0:
		_sum_t = game.clock
		print("BLSUM %d %s | parties %d" % [int(game.clock), summary(), _next_id - 1])
	for b in balloons():
		var ph := "-"
		var men := 0
		for p in parties:
			if p["b"] == b:
				ph = String(p["phase"])
				men = (p["men"] as Array).size()
		print("BLTRACE %d b%d %s phase=%s men=%d aboard=%d at=%s order=%s hp=%d net=%s home=%d thr=%s" % [int(game.clock), b.get_instance_id() % 1000,
			"scout" if b == _scout_b else "", ph, men, (b.passengers as Array).size(), str(Vector2i(b.position / Defs.TILE)), b.order,
			int(b.hp), str(snappedf(b.net_t, 0.1)), int(b.position.distance_to(_home()) / Defs.TILE), str(not home_quiet())])


func tick() -> void:
	if ai.difficulty < 1 or ai.peaceful:
		return
	_trace()
	_look()
	if fix_on and not home_quiet():
		_quiet_since = game.clock
	if fix_on:
		_mend()
	_count_kills()
	if not ai.bo_owns():
		produce()           # (in the opening its "balloons" steps rig them, their gold set aside)
	parties = parties.filter(func(p: Dictionary) -> bool: return _alive(p))
	# a new party for every balloon not in one
	for b in balloons():
		if has(b) and b != _scout_b:
			continue
		if b.hp < b.max_hp * (GO_HP if fix_on else HURT):
			_rest(b)
			continue
		var men := _free_men()
		if men.size() < PARTY_MIN or game.clock < FIRST_AT or ai.party_wait() or (fix_on and (game.clock - _quiet_since < QUIET_FOR or b.position.distance_to(_board_spot()) > 12.0 * Defs.TILE)):     # (crown-coach-defence: not while a push comes)
			_watch(b)
			continue
		if b == _scout_b:
			_scout_b = null
		var p := {"b": b, "men": men.duplicate(), "phase": "", "since": game.clock, "at": Vector2.INF, "mode": "", "wp": Vector2.INF,
			"id": _next_id, "t0": game.clock, "prey_t": game.clock, "struck": false}
		_next_id += 1
		parties.append(p)
		_phase(p, "load")
		var spot := _board_spot()
		b.cmd_move(spot)
		for m in men:
			m.cmd_move(spot + Vector2(randf_range(-30, 30), randf_range(-30, 30)), fix_on)     # (attack-move: they fight on the way)
		say("party %d forms: a balloon and %d Musketeers" % [p["id"], men.size()])
	for p in parties:
		_party(p)


func _alive(p: Dictionary) -> bool:
	if p["phase"] == "done":
		return false
	var b: Unit = p["b"]
	p["men"] = (p["men"] as Array).filter(func(u) -> bool:
		if is_instance_valid(u) and not u.dead:
			return true
		lost_men += 1
		return false)
	if not is_instance_valid(b) or b.dead:
		lost_balloons += 1
		say("party %d: its balloon is down%s" % [p["id"], (" (by a %s, in its %s)" % [p.get("by", "?"), p["phase"]]) if fix_on else ""])
		for m in p["men"]:
			if is_instance_valid(m) and not m.dead and not m.off_field:
				m.cmd_move(_home())
		return false
	if (p["men"] as Array).is_empty() and p["phase"] != "home":
		_home_flight(p)
	return true


func _phase(p: Dictionary, ph: String) -> void:
	p["phase"] = ph
	p["since"] = game.clock


func _aboard(p: Dictionary) -> Array:
	return (p["men"] as Array).filter(func(u: Unit) -> bool: return u.aboard == p["b"])


func _on_ground(p: Dictionary) -> Array:
	return (p["men"] as Array).filter(func(u: Unit) -> bool: return u.aboard == null and not u.off_field)


func _shots(p: Dictionary) -> float:
	var b: Unit = p["b"]
	var n := b.powder
	for m in p["men"]:
		n += m.powder
	return n


func _party(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	if b.last_hit_by != "":
		p["by"] = b.last_hit_by
	if fix_on and _shaken(b) and p["phase"] in ["strike", "drop", "ground", "evade"]:
		bad.append([b.position, game.clock])
		if p["phase"] == "ground" or (p["phase"] == "drop" and not _on_ground(p).is_empty() and b.order != "unload"):
			_phase(p, "lift")       # (men on the ground are lifted out, never left behind: a drop under fire left 4 once)
			b.cmd_move(_lift_spot(p))
			say("party %d lifts its men out (the balloon is under fire)" % p["id"])
			return
		if p["phase"] == "drop" and b.order == "unload" and not _aboard(p).is_empty() and (p["men"] as Array).size() > _aboard(p).size():
			pass        # (half of them down already: let the rest off)
		else:
			_home_flight(p)
			say("party %d pulls back home (the balloon is under fire)" % p["id"])
			return
	# home under attack: a loaded party near home fires down on the attackers from behind our line
	if p["phase"] in (["fly", "home", "strike", "evade"] if fix_on else ["fly", "home", "load", "strike", "evade"]) and not _aboard(p).is_empty():
		var thr: Vector2 = ai._threat()
		if thr != Vector2.INF and (b.position.distance_to(_home()) < DEFEND_R * Defs.TILE or _big_threat(thr)) and aa_at(thr) < _party_value(p) * FLEE_K \
				and army_at(thr, 450.0) >= DEFEND_MIN and _defend_ok(p, thr):
			_phase(p, "defend")
			p["at"] = thr
			say("party %d hovers over the attack at home: the basket fires down" % p["id"])
	match String(p["phase"]):
		"load":
			if fix_on:
				_load(p)
				return
			var walking: Array = (p["men"] as Array).filter(func(u: Unit) -> bool: return u.aboard == null)
			var spot := _board_spot()
			if (b.position.distance_to(spot) < 60.0 and (b.order == "idle" or b.velocity.length() < 10.0)) or t > 20.0:
				for m in walking:
					if m.order != "board":
						game.load_order([m], [b])
			elif b.order != "move" or (b.order_point as Vector2).distance_to(spot) > 30.0:
				b.cmd_move(spot)
			if walking.is_empty() or t > 40.0:
				var ab := _aboard(p)
				for m in walking:
					if is_instance_valid(m):
						m.cmd_stop()
				p["men"] = ab
				if ab.size() < 2:
					_release(p, "too few aboard")
					return
				_go(p)
		"fly":
			_fly(p)
		"strike":
			_strike(p)
		"drop":
			_drop(p)
		"ground":
			_ground(p)
		"lift":
			_lift(p)
		"defend":
			_defend(p)
		"evade":
			_evading(p)
		"home":
			_go_home(p)


## (crown-coach-balloon) Loading: the balloon over the boarding spot, the men walking to it on attack-move, boarding only
## once it is there; trouble at home calls it off; it goes with PARTY_MIN - 1 aboard at least, never with men walking after it.
func _load(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var spot := _board_spot()
	if _home_attacked():
		_release(p, "trouble at home: the men stay with the army")
		return
	if game.clock - float(p["t0"]) > 100.0:
		_release(p, "the balloon could not reach its boarding spot")
		return
	var walking: Array = (p["men"] as Array).filter(func(u: Unit) -> bool: return u.aboard == null)
	var over := b.position.distance_to(spot) < 60.0 and (b.order == "idle" or b.velocity.length() < 10.0)
	if not over:
		if b.order != "move" or (b.order_point as Vector2).distance_to(spot) > 30.0:
			b.cmd_move(spot)
		p["since"] = game.clock          # (the boarding clock starts once it is over the spot)
	for m in walking:
		if over and m.position.distance_to(b.position) < 14.0 * Defs.TILE:
			if m.order != "board":
				game.load_order([m], [b])
		elif m.order not in ["move", "amove"] or (m.order_point as Vector2).distance_to(spot) > 90.0:
			if m.target == null:
				m.cmd_move(spot, true)
	var t := game.clock - float(p["since"])
	if walking.is_empty() or (over and t > LOAD_MAX):
		var ab := _aboard(p)
		for m in walking:
			if is_instance_valid(m):
				m.cmd_stop()
		p["men"] = ab
		if ab.size() < maxi(2, PARTY_MIN - 1):
			_release(p, "too few could board")
			return
		_go(p)


## Off to the next target (or home when the basket is low or the balloon hurt).
func _go(p: Dictionary) -> void:
	var b: Unit = p["b"]
	if b.hp < b.max_hp * (GO_HP if fix_on else HURT) or _shots(p) < LOW_SHOTS:
		_home_flight(p)
		return
	var at := _pick_target(p)
	if at == Vector2.INF:
		_home_flight(p)
		return
	p["at"] = at
	p["struck"] = false
	p["wp"] = _route(b.position, at)
	p["hp0"] = b.hp
	_phase(p, "fly")
	b.cmd_move(p["wp"] if p["wp"] != Vector2.INF else _approach(p, at))
	say("party %d flies to %s (%d tiles%s)" % [p["id"], _what_at(at), int(b.position.distance_to(at) / Defs.TILE), ", round the anti-air" if p["wp"] != Vector2.INF else ""])


func _what_at(p: Vector2) -> String:
	for t in _targets():
		if (t[0] as Vector2).distance_to(p) < 4.0:
			var k := String(t[2])
			if Defs.BUILDINGS.has(k):
				return "the " + String(Defs.BUILDINGS[k]["name"])
			if Defs.UNITS.has(k):
				return "the " + String(Defs.UNITS[k]["name"])
			return k
	return "a spot"


## The hover point: HOVER_D from the target on the side away from the enemy army and its anti-air.
func _approach(p: Dictionary, at: Vector2) -> Vector2:
	var b: Unit = p["b"]
	var best := at
	var bv := INF
	for k in 8:
		var q: Vector2 = at + Vector2.RIGHT.rotated(TAU * k / 8.0) * HOVER_D
		var v := aa_at(q) * 3.0 + army_at(q, 300.0) + q.distance_to(b.position) * 0.05
		if v < bv:
			bv = v
			best = q
	return best


func _danger(p: Dictionary) -> bool:
	var b: Unit = p["b"]
	var v := aa_at(b.position, 40.0)
	return v > _party_value(p) * (FLEE_K_FIX if fix_on else FLEE_K) * (1.0 if not _aboard(p).is_empty() else 0.3)


## (crown-coach-balloon) Under fire and hurt: a balloon that has lost SHAKEN of its health and is being hit now leaves
## (0.45 was too late: at 46 px a second a hurt balloon died on the way home three times in four).
const SHAKEN := 0.7
const GO_HP := 0.6               # (crown-coach-balloon) under this share of its health a balloon does not set out again
const FLEE_K_FIX := 0.6


func _shaken(b: Unit) -> bool:
	return b.hp < b.max_hp * SHAKEN and game.clock - b.hit_clock < 3.0


func _fly(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var at: Vector2 = p["at"]
	if _danger(p):
		_evade(p, "anti-air on the way")
		return
	if fix_on and (b.hp < b.max_hp * HURT or b.hp < float(p.get("hp0", b.max_hp)) - b.max_hp * HIT_K):
		bad.append([b.position, game.clock])
		_home_flight(p)
		say("party %d turns back: the balloon was hit on the way" % p["id"])
		return
	if p["wp"] != Vector2.INF:
		if b.position.distance_to(p["wp"]) < 80.0:
			p["wp"] = Vector2.INF
			b.cmd_move(_approach(p, at))
		elif b.order != "move":
			b.cmd_move(p["wp"])
		return
	if b.position.distance_to(at) < HOVER_D + 140.0:
		strikes += 1
		used.append([at, game.clock])
		p["prey_t"] = game.clock
		var aa_near := aa_at(at)
		if aa_near > 0.0 and army_mem(at, 520.0) < _party_value(p) * 0.6:
			_phase(p, "drop")
			var spot := _drop_spot(p, at)
			b.cmd_unload(spot)
			say("party %d drops its men by %s (anti-air near: %d)" % [p["id"], _what_at(at), int(aa_near)])
		elif aa_near > _party_value(p) * FLEE_K:
			_evade(p, "too much anti-air and an army by " + _what_at(at))       # (round B, b06: a drop among Clock Soldiers)
		else:
			_phase(p, "strike")
			say("party %d hovers over %s: the basket fires" % [p["id"], _what_at(at)])
		return
	if b.order != "move" or game.clock - float(p["since"]) > 4.0 and b.velocity.length() < 2.0:
		b.cmd_move(_approach(p, at))


## Where the basket's fire picks the workers first: the basket shoots the NEAREST enemy it sees, so the balloon hovers
## right over a worker on the side away from anything else (the Mother, a rooted creature, a soldier), out of the
## anti-air's reach.
func _hover_at(p: Dictionary, prey: Array) -> Vector2:
	var b: Unit = p["b"]
	var foe := _foe()
	var others: Array = []
	for u in game.ai_units_near(team, b.position, BASKET_R + 500.0):
		if u.team == foe and not u.dead and not u.off_field and not u.is_worker() and not u.is_air() and game.side_sees(team, u.position):
			others.append(u.position)
	var best: Vector2 = (prey[0] as Unit).position
	var bv := INF
	var list := prey.duplicate()
	list.sort_custom(func(a: Unit, c: Unit) -> bool: return a.position.distance_to(b.position) < c.position.distance_to(b.position))
	for u in list.slice(0, 6):
		for k in 8:
			var q: Vector2 = (u as Unit).position + Vector2.RIGHT.rotated(TAU * k / 8.0) * 45.0
			var dp: float = q.distance_to((u as Unit).position)
			var v := aa_at(q) * 4.0 + army_at(q, BASKET_R) * 0.5 + q.distance_to(b.position) * 0.08
			for o in others:
				var dd: float = (o as Vector2).distance_to(q)
				if dd < dp + 60.0:
					v += 300.0          # (it would shoot that instead)
				elif dd < BASKET_R:
					v += 20.0
			if v < bv:
				bv = v
				best = q
	return best


func _prey(at: Vector2, r := 520.0) -> Array:
	var foe := _foe()
	var out: Array = []
	for u in game.ai_units_near(team, at, r):
		if u.team == foe and not u.dead and not u.off_field and u.is_worker() and game.side_sees(team, u.position):
			out.append(u)
	return out


func _strike(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	if _danger(p):
		_evade(p, "anti-air over " + _what_at(p["at"]))
		return
	if b.hp < b.max_hp * HURT:
		say("party %d pulls back from %s (the balloon is hurt)" % [p["id"], _what_at(p["at"])])
		_go(p)
		return
	var prey := _prey(b.position, 420.0)
	if prey.is_empty():
		prey = _prey(p["at"])
	if not prey.is_empty():
		p["prey_t"] = game.clock
		if not p["struck"]:
			p["struck"] = true
			if first_strike < 0.0:
				first_strike = game.clock
				say("the first strike: party %d over %s" % [p["id"], _what_at(p["at"])])
		var hv := _hover_at(p, prey)
		if b.position.distance_to(hv) > 40.0:
			b.cmd_move(hv)
		for u in prey:
			watched[u] = true
	else:
		# nothing in sight here: the nearest workers seen lately near the target (a grub line, a Winder at a press)
		var near := Vector2.INF
		var nd := 900.0
		for k in prey_seen:
			var pp: Vector2 = prey_seen[k][0]
			if pp.distance_to(p["at"]) < nd and aa_at(pp) < _party_value(p) * FLEE_K:
				nd = pp.distance_to(p["at"])
				near = pp
		if near != Vector2.INF and b.position.distance_to(near) > HOVER_D:
			if b.order != "move" or (b.order_point as Vector2).distance_to(near) > 120.0:
				b.cmd_move(b.position.move_toward(near, b.position.distance_to(near) - HOVER_D * 0.7))
		elif b.order != "move" or b.velocity.length() < 2.0:
			b.cmd_move(_approach(p, p["at"]))
	if game.clock - float(p["prey_t"]) > NO_PREY or t > STRIKE_MAX or _shots(p) < LOW_SHOTS:
		_go(p)


## A drop spot: open ground beside the prey, on the side away from the anti-air.
func _drop_spot(p: Dictionary, at: Vector2) -> Vector2:
	var prey := _prey(at)
	var c := at
	if not prey.is_empty():
		c = Vector2.ZERO
		for u in prey:
			c += u.position
		c /= float(prey.size())
	var best := c
	var bv := INF
	for k in 8:
		var q: Vector2 = c + Vector2.RIGHT.rotated(TAU * k / 8.0) * 90.0
		if not game._clear_at(q, 14.0, team):
			continue
		var v := aa_at(q) + army_at(q, 260.0) * 2.0
		if v < bv:
			bv = v
			best = q
	return best


func _drop(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	if b.hp < b.max_hp * HURT and b.work != "dropping":
		b.cmd_unload(b.position)
	if _aboard(p).is_empty():
		drops += 1
		if first_strike < 0.0:
			first_strike = game.clock
			say("the first strike: party %d's men on the ground by %s" % [p["id"], _what_at(p["at"])])
		p["struck"] = true
		_phase(p, "ground")
		p["prey_t"] = game.clock
		b.cmd_move(_wait_spot(p))
		return
	if t > 25.0 and b.order != "unload":
		b.cmd_unload(b.position)


## The balloon waits out of the anti-air's reach, near the men.
func _wait_spot(p: Dictionary) -> Vector2:
	var men := _on_ground(p)
	var c: Vector2 = p["at"]
	if not men.is_empty():
		c = Vector2.ZERO
		for m in men:
			c += m.position
		c /= float(men.size())
	var best := c
	var bv := INF
	for k in 8:
		for r in [220.0, 340.0]:
			var q: Vector2 = c + Vector2.RIGHT.rotated(TAU * k / 8.0) * r
			var v: float = aa_at(q) * 5.0 + army_at(q, 300.0) + r * 0.2
			if v < bv:
				bv = v
				best = q
	return best


func _ground(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	var men := _on_ground(p)
	if men.is_empty():
		_go(p)
		return
	var c := Vector2.ZERO
	var hurt := 0
	for m in men:
		c += m.position
		if m.hp < m.max_hp * 0.5:
			hurt += 1
	c /= float(men.size())
	var mv := 0.0
	for m in men:
		mv += float(Game.unit_value(m)) * m.hp / m.max_hp
	var prey := _prey(c, 360.0)
	if not prey.is_empty():
		p["prey_t"] = game.clock
		for m in men:
			if m.target == null or not (m.target is Unit) or not (m.target as Unit).is_worker():
				var best: Unit = null
				var bd := INF
				for u in prey:
					var dd: float = u.position.distance_to(m.position)
					if dd < bd:
						bd = dd
						best = u
				if best:
					m.cmd_attack(best)
			if m.target is Unit:
				watched[m.target] = true
		for u in prey:
			watched[u] = true
	var threat := army_at(c, 330.0)
	if threat > mv * 1.1 or hurt * 2 > men.size() or t > DROP_MAX or game.clock - float(p["prey_t"]) > 10.0:
		_phase(p, "lift")
		b.cmd_move(_lift_spot(p))
		say("party %d lifts its men out (%s)" % [p["id"], "the defence comes" if threat > mv * 1.1 else ("they are hurt" if hurt * 2 > men.size() else "nothing left to shoot")])
		return
	if b.position.distance_to(_wait_spot(p)) > 120.0 and (b.order != "move" or b.velocity.length() < 2.0):
		b.cmd_move(_wait_spot(p))


func _lift_spot(p: Dictionary) -> Vector2:
	var men := _on_ground(p)
	if men.is_empty():
		return (p["b"] as Unit).position
	var c := Vector2.ZERO
	for m in men:
		c += m.position
	c /= float(men.size())
	var reg := game.region_of(game.cell_of(men[0].position))
	for r in [0.0, 40.0, 70.0, 110.0, 160.0]:
		for k in (1 if r == 0.0 else 8):
			var q: Vector2 = c + Vector2.RIGHT.rotated(TAU * k / 8.0) * r
			var qc := game.cell_of(q)
			if game._clear_at(q, 14.0, team) and game.passable(qc, team) and game.region_of(qc) == reg:
				return q
	return c


func _lift(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	var men := _on_ground(p)
	if men.is_empty() or t > LIFT_T:
		for m in men:
			m.cmd_move(_home())          # (the ones left behind walk home)
		p["men"] = _aboard(p)
		lifts += 1
		_go(p)
		return
	var spot := _lift_spot(p)
	if b.position.distance_to(spot) > 30.0:
		if b.order != "move" or (b.order_point as Vector2).distance_to(spot) > 60.0:
			b.cmd_move(spot)
		for m in men:
			if m.order != "move":
				m.cmd_move(spot)
	else:
		for m in men:
			if m.order != "board":
				game.load_order([m], [b])


## (crown-coach-balloon) A defence from the air only near home (a raid far out keeps raiding: the enemy's army at our door
## is the time its own base is empty), over an attack with next to no anti-air (a big army with Springers or Netters in
## it shot the hovering balloon down), and not again within DEF_GAP s of leaving one.
func _defend_ok(p: Dictionary, thr: Vector2) -> bool:
	if not fix_on:
		return true
	var b: Unit = p["b"]
	if game.clock - float(p.get("def_off", -99.0)) < DEF_GAP:
		return false
	if b.position.distance_to(_home()) > DEFEND_R * Defs.TILE * 0.6:
		return false
	return aa_at(thr, 60.0) < _party_value(p) * 0.3 and not _shaken(b)


func _defend(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var thr: Vector2 = ai._threat()
	if thr == Vector2.INF or _danger(p) or b.hp < b.max_hp * HURT or army_at(thr, 450.0) < DEFEND_MIN * 0.4 \
			or (fix_on and (_shaken(b) or aa_at(thr, 60.0) >= _party_value(p) * 0.3)):
		p["def_off"] = game.clock
		_go(p)
		return
	# over the attackers, a little behind our side of them
	var q: Vector2 = thr + (_home() - thr).normalized() * 110.0
	if b.position.distance_to(q) > 50.0 and (b.order != "move" or (b.order_point as Vector2).distance_to(q) > 80.0):
		b.cmd_move(q)
	for u in game.ai_units_near(team, b.position, BASKET_R):
		if game.hostile(u.team, team) and not u.dead:
			watched[u] = true


## Home: straight, or (crown-coach-balloon) round the anti-air by one waypoint (a balloon pulled back under fire was shot
## down by a Ratchet Turret on its straight way home).
func _home_flight(p: Dictionary) -> void:
	var b: Unit = p["b"]
	_phase(p, "home")
	p["hwp"] = _route(b.position, _home()) if fix_on else Vector2.INF
	b.cmd_move(p["hwp"] if p["hwp"] != Vector2.INF else _home())


func _go_home(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var home := _home()
	var hwp: Vector2 = p.get("hwp", Vector2.INF)
	if hwp != Vector2.INF:
		if b.position.distance_to(hwp) < 80.0:
			p["hwp"] = Vector2.INF
			b.cmd_move(home)
		elif b.order != "move" or b.velocity.length() < 2.0:
			b.cmd_move(hwp)
		p["since"] = game.clock
		return
	if b.position.distance_to(home) > 220.0 and b.order != "restock":
		if b.order != "move" or b.velocity.length() < 2.0:
			b.cmd_move(home)
		p["since"] = game.clock
		return
	if b.hp < b.max_hp * (GO_HP if fix_on else HURT) or (p["men"] as Array).is_empty():
		_release(p, "home")
		return
	# (the pilot hauls kegs at the Mill, the Barracks or the hall: the men aboard refill from the store)
	var low: bool = b.powder < b._pmax * 0.75
	if low and game.clock - float(p["since"]) < 45.0:
		if b.order != "restock" and (b.order == "idle" or b.velocity.length() < 2.0):
			b.cmd_restock()
		return
	_go(p)


## The party is over: the men get off at home and go back to the army; the balloon waits.
func _release(p: Dictionary, why: String) -> void:
	var b: Unit = p["b"]
	if is_instance_valid(b) and not b.dead:
		if not b.passengers.is_empty():
			b.cmd_unload(_board_spot())
		else:
			b.cmd_move(_board_spot())
	for m in p["men"]:
		if is_instance_valid(m) and not m.dead and m.aboard == null:
			m.cmd_stop()
	_phase(p, "done")
	say("party %d is over (%s)" % [p["id"], why])


## (crown-coach-balloon) A hurt balloon at home is mended by a labourer (the Crown's machines are labourers' work; the
## computer never did it, so a balloon hit once flew on hurt or rested for good). One hand a balloon, sent home when it
## leaves or is whole.
var _menders := {}               # balloon -> labourer
const MEND_BELOW := 0.95


func _mend() -> void:
	for b in _menders.keys():
		var w = _menders[b]
		var keep: bool = is_instance_valid(b) and not b.dead and is_instance_valid(w) and not w.dead and w.order == "repair" \
			and b.hp < b.max_hp and b.position.distance_to(_board_spot()) < 260.0
		if keep:
			for p in parties:
				if p["b"] == b and String(p["phase"]) not in ["load", "done"]:
					keep = false
		if not keep:
			if TRACE:
				print("BLMEND drop %d order=%s hp=%d d=%d" % [int(game.clock), w.order if is_instance_valid(w) else "-", int(b.hp) if is_instance_valid(b) else -1, int(b.position.distance_to(_board_spot())) if is_instance_valid(b) else -1])
			if is_instance_valid(w) and not w.dead and w.order == "repair":
				w.cmd_stop()
			_menders.erase(b)
	if ai._gold() < 2 or _home_attacked():
		return
	for b in balloons():
		if _menders.has(b) or b.hp >= b.max_hp * MEND_BELOW or b.position.distance_to(_board_spot()) > 200.0:
			continue
		var busy := false
		for p in parties:
			if p["b"] == b and String(p["phase"]) not in ["load", "done"]:
				busy = true
		if busy:
			continue
		var best: Unit = null
		var bd := 640.0
		for u in game.workers(team):
			if u.dead or u.order in ["build", "repair"] or u.keg or u.carrying > 0 or ai._escort.has(u) or ai._fled.has(u) \
					or ai._fighters.has(u) or (ai.scout != null and ai.scout.is_scout(u)) or not u.can_repair(b):
				continue
			var dd: float = u.position.distance_to(b.position)
			if dd < bd:
				bd = dd
				best = u
		if best != null:
			best.cmd_repair(b)
			_menders[b] = best
			if TRACE:
				print("BLMEND send %d order=%s" % [int(game.clock), best.order])


func _rest(b: Unit) -> void:
	if not b.passengers.is_empty():
		if b.order != "unload":
			b.cmd_unload(_board_spot())
		return
	if fix_on:
		var spot := _board_spot()      # (crown-coach-balloon: it rests over its boarding spot, where a labourer mends it)
		if b.position.distance_to(spot) > 60.0 and (b.order != "move" or (b.order_point as Vector2).distance_to(spot) > 60.0):
			b.cmd_move(spot)
		return
	if b.position.distance_to(_home()) > 220.0 and b.order != "move":
		b.cmd_move(_home())


## A balloon with no men: it floats out to look at the enemy's land from the safe side (its sight is the scouting), and
## comes home when anti-air is near or when men are ready for it.
func _watch(b: Unit) -> void:
	if not b.passengers.is_empty():
		if b.order != "unload":
			b.cmd_unload(_board_spot())
		return
	if fix_on:
		# (crown-coach-balloon: an empty balloon waits over its boarding spot at home; never out alone)
		if _scout_b == b:
			_scout_b = null
		var spot := _board_spot()
		if b.position.distance_to(spot) > 60.0 and (b.order != "move" or (b.order_point as Vector2).distance_to(spot) > 60.0):
			b.cmd_move(spot)
		return
	var foe := _foe()
	if foe < 0:
		return
	if aa_at(b.position, 60.0) > 0.0:
		b.cmd_move(_home())
		return
	if _scout_b != null and _scout_b != b and is_instance_valid(_scout_b) and not _scout_b.dead:
		if b.position.distance_to(_board_spot()) > 120.0 and b.order != "move":
			b.cmd_move(_board_spot())
		return
	_scout_b = b
	if b.order == "move" and b.velocity.length() > 2.0:
		return
	# a look-out point: between the two bases, toward the enemy, two thirds of the way, off the line with the least anti-air
	var a := _home()
	var e: Vector2 = (Vector2(game.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE
	var best := a.lerp(e, 0.55)
	var bv := INF
	for k in [0.0, 500.0, -500.0, 900.0, -900.0]:
		var q: Vector2 = a.lerp(e, 0.62) + (e - a).orthogonal().normalized() * k
		q = q.clamp(Vector2(64, 64), Vector2(Game.W, Game.H) * Defs.TILE - Vector2(64, 64))
		var v := aa_at(q, 100.0) * 4.0 + army_at(q, 400.0) + absf(k) * 0.05
		if v < bv:
			bv = v
			best = q
	if b.position.distance_to(best) > 60.0:
		b.cmd_move(best)


# ------------------------------------------------------------------ the count

func _count_kills() -> void:
	var mine := {}
	for p in parties:
		mine[p["b"]] = true
		for m in p["men"]:
			mine[m] = true
	for u in watched.keys():
		if not is_instance_valid(u):
			watched.erase(u)
			continue
		if not (u is Unit):
			watched.erase(u)
			continue
		if u.dead:
			var by = u.last_hitter
			var ours: bool = by != null and is_instance_valid(by) and (mine.has(by) or (by is Unit and (by as Unit).aboard != null and mine.has((by as Unit).aboard)))
			if not ours and by is Unit and is_instance_valid(by) and (by as Unit).team == team and (by as Unit).kind == "musketeer" and (by as Unit).aboard != null:
				ours = true
			if ours:
				killed_value += Game.unit_value(u)
				if u.is_worker():
					killed_workers += 1
				if first_kill < 0.0:
					first_kill = game.clock
					say("the first kill of the balloon harass: %s" % String(u.d["name"]))
			watched.erase(u)


func summary() -> String:
	return "strikes %d (drops %d, lifts %d), first strike %s, first kill %s, killed %d (%d workers), lost %d balloons and %d men" % [
		strikes, drops, lifts, _mmss(first_strike), _mmss(first_kill), killed_value, killed_workers, lost_balloons, lost_men]


func _mmss(t: float) -> String:
	if t < 0.0:
		return "-"
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


## Anti-air near: fly straight away from it (toward home), then pick the next target with that place rated down.
func _evade(p: Dictionary, why: String) -> void:
	var b: Unit = p["b"]
	var c := Vector2.ZERO
	var n := 0.0
	for k in aa:
		var e: Array = aa[k]
		var pos: Vector2 = k.position if (k is Unit and is_instance_valid(k)) else e[0]
		if pos.distance_to(b.position) < float(e[3]) + AA_MARGIN + 200.0:
			c += pos * float(e[2])
			n += float(e[2])
	var away := (_home() - b.position).normalized()
	if n > 0.0:
		c /= n
		away = ((b.position - c).normalized() * 2.0 + away).normalized()
		bad.append([c, game.clock])
	if p["at"] != Vector2.INF:
		used.append([p["at"], game.clock])
	var size := Vector2(Game.W, Game.H) * Defs.TILE
	b.cmd_move((b.position + away * 420.0).clamp(Vector2(64, 64), size - Vector2(64, 64)))
	_phase(p, "evade")
	say("party %d backs off: %s (%d of it)" % [p["id"], why, int(aa_at(b.position, 40.0))])


func _evading(p: Dictionary) -> void:
	var b: Unit = p["b"]
	var t := game.clock - float(p["since"])
	if t > EVADE_T and not _danger(p) or t > EVADE_T * 3.0:
		_go(p)
	elif b.order != "move" or b.velocity.length() < 2.0:
		var away := (_home() - b.position).normalized()
		b.cmd_move(b.position + away * 300.0)
