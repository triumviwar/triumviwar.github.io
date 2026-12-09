extends RefCounted
## SCOUTING THROUGH THE WHOLE GAME (job ai-scouting, docs/ai_scouting.md). The owner, 2026-12-09, after his game where the
## Hard Clockwork, having won a defence, counter-attacked 2,550 worth into the Brood's base because it had "seen" only 463 of
## Brood army lately, and met 2,160 hatched in the meantime: "Isn't that a lack of scouting? I think all factions' AI should
## scout more during the game to make better decisions." One part for the three computers (Normal and up; Easy as before),
## made on first use (AI.smid()), ticked from AI._physics_process. Three things, each with its own match switch:
##  1. LOOKS (`scoutmid:off`): from LOOK_FROM on, a regular look at the enemy's bases, expansions and army with a cheap or
##     fast unit (Crown: a Horseman, a Dragoon, a Messenger, the Observation Balloon, early a Labourer; Clockwork: a Swift,
##     early a Winder; Brood: Hatchlings, a Raptor, a Skywing, a Storm Challenger, early a grub), and WATCHERS posted outside
##     the enemy's natural and on the path into its own base. A scout backs off from what can catch or shoot it (the enemy's
##     scout-deny hunts scouts: it does not stay to be killed); a lost scout makes the next trip wait longer.
##  2. THE RECKONING (`reckon:off`): every armed enemy unit seen is remembered for MEM_FOR s (alive: our kills strike it off),
##     with what the enemy can have REBUILT since the last look at its main (its production in sight): its income seen (Farms, Cog Presses, Rootmaws) and its
##     production seen (Barracks, Foundry, Works; the Brood is bounded by its food only), at most REBUILD_MAX s of it.
##     A counter-attack and a Brood wave weigh that, not only "seen alive lately".
##  3. LOOK BEFORE A PUSH (`lookfirst:off`): a push with no fresh look at where it goes sends a scout (or its fastest unit)
##     ahead and waits for it LOOK_WAIT s at most; if what it sees there is too strong the push is CALLED OFF, or RE-AIMED at
##     an outlying hall or Rootmaw the strong army is far from.
## design_principles.md section 3 (scouting and counter-scouting reveal strategy fairly) and section 2 (a winner must still
## be able to finish: the look never holds a push longer than LOOK_WAIT, and an army at the supply cap is never held).
## It only uses what its own side sees (Game.is_visible_to / ai_units: the fog of war).

const ARGS_KEY := "ai-scouting"
static var looks_on := not OS.get_cmdline_user_args().has("scoutmid:off")
static var reckon_on := not OS.get_cmdline_user_args().has("reckon:off")
static var lookfirst_on := not OS.get_cmdline_user_args().has("lookfirst:off")

const TICK := 0.5
# ---- the reckoning
const MEM_FOR := 300.0           # (s) an armed enemy unit seen counts this long (alive)
const ECON_RATE := 400.0         # value a minute one worked economy building pays (a Farm 570, a Cog Press ~430, a Rootmaw ~350)
const ARMY_SHARE := 0.55         # the share of its income an enemy puts into its army
const PROD_RATE := 260.0         # value a minute one production building turns out while busy
const REBUILD_MAX := 180.0       # (s) the rebuild since the last good look counts this long at most
const NEAR_MAIN := 22.0          # (tiles) a production building this near the enemy's start, in sight: a look at its main
const ECON := ["farm", "cog_press", "rootmaw"]
const PROD := ["barracks", "foundry", "horse_breeder", "movement_works", "heavy_works", "cuckoo_house", "escapement", "assembly_works"]
const HALLS := ["town_hall", "clocktower"]
# ---- looks
const LOOK_FROM := 210.0         # (s) the first look of this part (the opening's scout has its own)
const LOOK_EVERY := 70.0         # (s) Hard; Normal LOOK_EVERY_N
const LOOK_EVERY_N := 100.0
const FRESH_SKIP := 45.0         # (s) a look at the enemy's main this fresh: no trip needed
const TRIP_MAX := 160.0          # (s) a trip ends after this at the latest
const STANDOFF := 8.0            # (tiles) a scout looks at a hall from this far (toward home)
const DANGER_R := 8.0            # (tiles)
const BAD_FOR := 90.0            # (s) a spot the scout was chased off is skipped this long
const WORKER_UNTIL := 540.0      # (s) a worker may be the scout until then (no fast unit)
const WATCH_FROM := 300.0
const WATCH_BACK := 40.0         # (s) a watcher driven off comes back after this
const WATCH_LOSSES := 3          # a post lost this often is given up
# ---- look first
const LOOK_FRESH := 35.0         # (s) a look at the target this fresh will do
const LOOK_WAIT := 20.0          # (s) a push waits for its look this long ...
const LOOK_WAIT_MAX := 45.0      # (s) ... or this long while the scout is still on its way there (study round 1: most looks
                                 # came in after 20 s, so the gate was mostly a 20 s wait)
const AWAY_K := 0.5              # (the guard) an enemy unit last seen elsewhere over AWAY_T s ago counts this share at its home
const AWAY_T := 60.0
const NEAR_R := 20.0             # (tiles) the enemy army seen this near the target guards it
const SEEN_FOR := 45.0           # (s) ... seen this lately
const TOO_STRONG := 1.0          # seen there worth this share of the push or more: off (or elsewhere)
const TOO_STRONG_MAIN := 0.8     # ... at the enemy's main (the defender's advantage: rooted creatures, walls, its production)
const ALT_WEAK := 0.5            # an outlying target with less than this share of the push seen near it
const ALT_FAR := 25.0            # (tiles) ... and this far from the target
const OFF_FOR := 45.0            # (s) a push called off waits this long (unless 25% bigger)

var ai
var game: Game
var team := 0
var foe := -1
var _t := 0.0
# the reckoning
var _mem := {}                  # id -> [Unit, value, clock seen, position]
var _bld := {}                  # id -> [Entity, kind, position, clock]
var last_look := -999.0         # a good look at the enemy (its main's production in sight, or most of its army)
var main_seen := -999.0         # the enemy's main in sight
var peak := 0.0
var peak_t := 0.0
# looks
var trip := {}                  # {"u", "wps", "i", "t0", "best", "best_t", "why"}
var next_trip := LOOK_FROM
var lost_streak := 0
var _bad := {}                  # Vector2i cell -> clock until
var watch := {}                 # post name -> {"u", "pt", "back_until", "losses", "next"}
# look first
var _ask := {}                  # key -> clock the look was asked for
var _off := {}                  # key -> [until, value]
var _reaim := {}                # key -> [point, clock]
var n := {"trips": 0, "trips_back": 0, "trips_chased": 0, "scouts_lost": 0, "workers_used": 0, "watch_posts": 0,
	"watchers_lost": 0, "looks_asked": 0, "look_timeouts": 0, "calloffs": 0, "reaims": 0, "reckon_holds": 0, "gate_go": 0,
	"probes": 0}
var log_lines: Array = []       # [clock, text]
var calls: Array = []           # [clock, key, verdict, mine, seen/reckon]


func _init(a) -> void:
	ai = a
	game = a.game
	team = a.team


static func on_for(a) -> bool:
	return a.difficulty >= 1 and not a.peaceful and a.bench == null and a.game != null and a.game.mission == null \
			and not a.game.over


func _say(s: String) -> void:
	log_lines.append([game.clock, s])
	ai.say(s)


func report() -> Dictionary:
	var r := n.duplicate()
	r["calls"] = calls.duplicate()
	r["pushes"] = push_log.duplicate()
	if _push_on and foe >= 0:          # (a push still out at the end counts to the end)
		(r["pushes"] as Array).append([int(_push0[0]), int(game.clock), int(float(game.stats[team]["value_killed"]) - float(_push0[1])),
				int(float(game.stats[foe]["value_killed"]) - float(_push0[2]))])
	r["reckon_end"] = int(reckon())
	r["mem_end"] = int(alive())
	return r


# ================================================================== the tick

func tick(delta: float) -> void:
	_t += delta
	if _t < TICK:
		return
	_t = 0.0
	foe = ai._foe()
	if foe < 0:
		return
	_remember()
	_count_pushes()
	if looks_on:
		var src: String = game.ai_src
		game.ai_src = "scout"
		_trip_tick()
		_watch_tick()
		game.ai_src = src


## (measuring) every push out: what it killed and lost while out, kept in
## `push_log` [start, end, killed, lost]; read by tools/qa_match.gd in both arms.
var _push_on := false
var _push0 := [0.0, 0.0, 0.0]
var push_log: Array = []


func _out_now() -> bool:
	if ai._attacking:
		return true
	var push = ai.get("push")
	if push != null and String(push.phase) in ["march", "fight", "siege"]:
		return true
	var sg = ai.get("siege")
	return sg != null and String(sg.state) in ["march", "set"]


func _count_pushes() -> void:
	var out := _out_now()
	var k := float(game.stats[team]["value_killed"])
	var l := float(game.stats[foe]["value_killed"])
	if out and not _push_on:
		_push_on = true
		_push0 = [game.clock, k, l]
	elif not out and _push_on:
		_push_on = false
		push_log.append([int(_push0[0]), int(game.clock), int(k - float(_push0[1])), int(l - float(_push0[2]))])


func has(u) -> bool:
	if trip.has("u") and trip["u"] == u:
		return true
	for k in watch:
		if watch[k].get("u") == u:
			return true
	return false


# ================================================================== the reckoning

func _armed_foe(o: Unit) -> bool:
	if o.dead or o.off_field or o.team != foe or o.is_worker() or o.aboard != null:
		return false
	if BroodNew.is_nb(o.kind) and not BroodNew.is_father(o.kind):
		return false            # (the Mother, Rootmaws, turtles, eggs: not army)
	return ai._armed(o)


func _remember() -> void:
	var seen_now := 0.0
	var fs := Vector2(game.starts[foe]) * Defs.TILE if game.starts.size() > foe else Vector2.INF
	for o in game.ai_units(team):
		if o.team != foe or o.dead or o.off_field:
			continue
		if not game.is_visible_to(team, o.position):
			continue
		if _armed_foe(o):
			var v: float = ai._unit_value(o)
			_mem[o.get_instance_id()] = [o, v, game.clock, o.position]
			seen_now += v
		elif o.kind == "rootmaw" or o.kind == "mound_turtle" or o.kind == "brood_mother":
			_bld[o.get_instance_id()] = [o, o.kind, o.position, game.clock]
			if o.kind == "brood_mother":
				main_seen = game.clock
				last_look = game.clock
	for b in game.ai_buildings(team):
		if b.team != foe or b.dead or b.ghost:
			continue
		if not (ECON.has(b.kind) or PROD.has(b.kind) or HALLS.has(b.kind)):
			continue
		if not game.is_visible_to(team, b.center()):
			continue
		_bld[b.get_instance_id()] = [b, b.kind, b.center(), game.clock]
		if fs != Vector2.INF and b.center().distance_to(fs) < NEAR_MAIN * Defs.TILE:
			main_seen = game.clock
			if PROD.has(b.kind) or HALLS.has(b.kind):
				last_look = game.clock
	for id in _mem.keys():
		var e: Array = _mem[id]
		if not is_instance_valid(e[0]) or e[0].dead or e[0].team != foe or game.clock - float(e[2]) > MEM_FOR:
			_mem.erase(id)
	for id in _bld.keys():
		var e2: Array = _bld[id]
		if not is_instance_valid(e2[0]) or e2[0].dead or e2[0].team != foe:
			_bld.erase(id)
	var a := alive()
	# (an army seen at OUR door is no look at what hatches / trains at THEIR home: only their main's production resets the
	# rebuild; the army seen is in alive() already)
	if a > peak or game.clock - peak_t > MEM_FOR:
		peak = a
		peak_t = game.clock


## The enemy's armed units seen in the last MEM_FOR s that still live (value).
func alive() -> float:
	var v := 0.0
	for id in _mem:
		var e: Array = _mem[id]
		if is_instance_valid(e[0]) and not e[0].dead:
			v += float(e[1])
	return v


func _count(kinds: Array) -> int:
	var c := 0
	for id in _bld:
		var e: Array = _bld[id]
		if kinds.has(String(e[1])):
			if String(e[1]) == "rootmaw" and not BroodNew.rooted(e[0]):
				continue
			c += 1
	return c


## What the enemy can put into its army in a minute, from what was seen of it (unknown: a modest guess by the clock).
func rebuild_rate() -> float:
	var econ := _count(ECON)
	if econ == 0:
		econ = 2 if game.clock < 360.0 else 4
	var r := float(econ) * ECON_RATE * ARMY_SHARE
	if game.faction_of(foe) != "brood":
		var prod := _count(PROD)
		r = minf(r, maxf(1.0, float(prod)) * PROD_RATE + 120.0)
	return r


## THE RECKONING: the enemy's army seen (alive, MEM_FOR s) plus what it can have rebuilt since the last good look.
func reckon() -> float:
	var dt := clampf(game.clock - last_look, 0.0, REBUILD_MAX)
	return alive() + rebuild_rate() * dt / 60.0


func rebuilt() -> float:
	return rebuild_rate() * clampf(game.clock - last_look, 0.0, REBUILD_MAX) / 60.0


# ================================================================== the enemy's places

func _main_pt() -> Vector2:
	for id in _bld:
		var e: Array = _bld[id]
		if String(e[1]) == "brood_mother":
			return e[2]
	return game.start_mid(foe)


func _home_pt() -> Vector2:
	return game.start_mid(team)


## The enemy's halls known (and Brood turtles / Rootmaws away from the Mother): outlying targets and trip stops.
func _outposts() -> Array:
	var main := _main_pt()
	var out: Array = []
	for id in _bld:
		var e: Array = _bld[id]
		var k := String(e[1])
		if not (HALLS.has(k) or k == "mound_turtle" or k == "rootmaw"):
			continue
		var p: Vector2 = e[2]
		if p.distance_to(main) < 14.0 * Defs.TILE:
			continue
		if out.any(func(q: Vector2) -> bool: return q.distance_to(p) < 10.0 * Defs.TILE):
			continue
		out.append(p)
	return out


## Free hall sites nearer the enemy's start than ours (where it would expand), nearest its start first.
func _foe_sites() -> Array:
	var T := float(Defs.TILE)
	var fs := game.start_mid(foe)
	var hs := _home_pt()
	var out: Array = []
	for s in game.base_sites:
		var c: Vector2i = s
		if game.starts.has(c):
			continue
		var p: Vector2 = (Vector2(c) + Vector2(MapGen.HALL) * 0.5) * T
		if p.distance_to(fs) < p.distance_to(hs):
			out.append(p)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(fs) < b.distance_to(fs))
	return out


func _open_near(p: Vector2) -> Vector2:
	var c0: Vector2i = game.cell_of(p)
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c: Vector2i = c0 + Vector2i(dx, dy)
				if game.in_map(c) and game.open_cell(c) and game.in_open_map(c):
					return game.cell_center(c)
	return Vector2.INF


func _toward_home(p: Vector2, tiles: float) -> Vector2:
	var h := _home_pt()
	var d := h - p
	if d.length() < 1.0:
		return p
	return p + d.normalized() * minf(tiles * Defs.TILE, d.length() * 0.5)


# ================================================================== 1. the looks

func _fast_kinds() -> Array:
	match game.faction_of(team):
		"crown":
			return ["cuirassier", "dragoon", "messenger", "balloon"]
		"clockwork":
			return ["cuckoo"]
		"brood":
			return ["hatchlings", "raptor", "skywing", "storm_challenger"]
	return []


func _free(u: Unit) -> bool:
	if u == null or u.dead or u.off_field or u.aboard != null or u.hp < u.max_hp * 0.7:
		return false
	if has(u):
		return false
	if ai.units_mgr != null and not ai.units_mgr.free_for(u, "scout_mid"):
		return false
	if ai.scout != null and (ai.scout.is_scout(u) or ai.scout.sentry == u):
		return false
	if ai.in_wave(u) or ai._raiders.has(u) or ai._det.has(u) or ai._on_errand(u):
		return false
	if ai.harass != null and ai.harass.has(u):
		return false
	if ai.sd != null and ai.sd.has(u):
		return false
	var push = ai.get("push")
	if push != null and push.has(u):
		return false
	if "_def" in ai and ai._def is Dictionary and (ai._def as Dictionary).has(u):
		return false
	if "_def" in ai and ai._def is Array and (ai._def as Array).has(u):
		return false
	if u.is_worker():
		return u.order != "build" and u.order != "repair"
	return u.target == null and u.order in ["idle", "move", "amove", "hold"]


## The scout for a trip: the faction's fast or cheap units (the cheapest free one), else (early) a worker.
func _pick(near: Vector2, workers_ok: bool) -> Unit:
	var kinds := _fast_kinds()
	var best: Unit = null
	var bk := 999
	for u in game.army(team):
		var k := kinds.find(u.kind)
		if k < 0 or not _free(u):
			continue
		if k < bk or (k == bk and best != null and u.position.distance_to(near) < best.position.distance_to(near)):
			best = u
			bk = k
	if best != null:
		return best
	if not workers_ok:
		return null
	var wk := ""
	match game.faction_of(team):
		"crown": wk = "labourer"
		"clockwork": wk = "winder"
		"brood": wk = "grub"
	var ws: Array = game.workers(team).filter(func(w: Unit) -> bool: return w.kind == wk and _free(w))
	if ws.size() < 8:
		return null             # (not the last hands)
	ws.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_to(near) < b.position.distance_to(near))
	return ws[0]


func _take(u: Unit, secs: float) -> void:
	if ai.units_mgr != null and AIUnits.on_for(ai):
		ai.um().take(u, "scout_mid", {"until": game.clock + secs, "holds": Callable(self, "has")})


func _let_go(u) -> void:
	if ai.units_mgr != null:
		ai.units_mgr.forget(u, "scout_mid")
	if is_instance_valid(u) and not u.dead:
		u.cmd_move(_home_pt())


func _bad_at(p: Vector2) -> bool:
	var c: Vector2i = game.cell_of(p) / 6
	return float(_bad.get(c, -1.0)) > game.clock


func _mark_bad(p: Vector2) -> void:
	_bad[game.cell_of(p) / 6] = game.clock + BAD_FOR


func _every() -> float:
	var e := LOOK_EVERY if ai.difficulty >= 2 else LOOK_EVERY_N
	return e * minf(2.5, 1.0 + 0.5 * float(lost_streak))


## A trip's stops: the enemy's outposts and likely expansion sites (two at most, the nearest to us first), then its main
## from STANDOFF tiles, then home. `goal` (a push's look): straight to it, then home.
func _route(goal := Vector2.INF) -> Array:
	var pts: Array = []
	if goal != Vector2.INF:
		pts.append(_toward_home(goal, STANDOFF))
	else:
		var cand: Array = _outposts()
		for s in _foe_sites().slice(0, 2):
			if not cand.any(func(q: Vector2) -> bool: return q.distance_to(s) < 10.0 * Defs.TILE):
				cand.append(s)
		var hp := _home_pt()
		cand.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(hp) < b.distance_to(hp))
		for p in cand:
			if pts.size() >= 2:
				break
			if not _bad_at(p):
				pts.append(_toward_home(p, 4.0))
		var m := _toward_home(_main_pt(), STANDOFF)
		if not _bad_at(m) or pts.is_empty():
			pts.append(m)
	var out: Array = []
	for p in pts:
		var q := _open_near(p)
		if q != Vector2.INF:
			out.append(q)
	out.append(_home_pt())
	return out


func _start_trip(u: Unit, wps: Array, why: String) -> void:
	trip = {"u": u, "wps": wps, "i": 0, "t0": game.clock, "best": INF, "best_t": game.clock, "why": why}
	n["trips"] += 1
	if u.is_worker():
		n["workers_used"] += 1
	_take(u, TRIP_MAX)
	u.cmd_move(wps[0])
	_say("sends a %s to look at the enemy (%s; %d stops)" % [String(u.d.get("name", u.kind)), why, wps.size() - 1])


func _end_trip(how: String) -> void:
	var u = trip.get("u")
	match how:
		"back":
			n["trips_back"] += 1
			lost_streak = 0
		"chased":
			n["trips_chased"] += 1
			lost_streak = 0
		"lost":
			n["scouts_lost"] += 1
			lost_streak += 1
	trip = {}
	next_trip = game.clock + _every()
	if how != "lost":
		_let_go(u)
	elif ai.units_mgr != null and u != null:
		ai.units_mgr.forget(u, "scout_mid")


func _trip_tick() -> void:
	if trip.is_empty():
		if game.clock < maxf(LOOK_FROM, next_trip):
			return
		if game.clock - main_seen < FRESH_SKIP:
			next_trip = game.clock + 15.0
			return
		if ai._attacking:
			next_trip = game.clock + 15.0     # (a wave out sees for itself)
			return
		var wps := _route()
		var u := _pick(wps[0] if not wps.is_empty() else _home_pt(), game.clock < WORKER_UNTIL)
		if u == null:
			next_trip = game.clock + 20.0
			return
		_start_trip(u, wps, "a regular look")
		return
	var u: Unit = trip["u"]
	if not is_instance_valid(u) or u.dead:
		_say("lost its scout")
		_end_trip("lost")
		return
	var wps: Array = trip["wps"]
	var i: int = trip["i"]
	if game.clock - float(trip["t0"]) > TRIP_MAX:
		_end_trip("back")
		return
	if i < wps.size() - 1 and _danger(u):
		_mark_bad(wps[i])
		trip["i"] = wps.size() - 1
		u.cmd_move(wps[-1])
		trip["chased"] = true
		return
	var wp: Vector2 = wps[i]
	var d := u.position.distance_to(wp)
	if d < 3.0 * Defs.TILE or game.clock - float(trip["best_t"]) > 12.0:
		if i >= wps.size() - 1:
			_end_trip("chased" if trip.get("chased", false) else "back")
			return
		trip["i"] = i + 1
		trip["best"] = INF
		trip["best_t"] = game.clock
		u.cmd_move(wps[i + 1])
		return
	if d < float(trip["best"]) - 20.0:
		trip["best"] = d
		trip["best_t"] = game.clock
	if u.order != "move" or u.order_point.distance_to(wp) > 40.0:
		u.cmd_move(wp)


## Something that can hit it and catch it (or shoot it from where it stands) is near.
func _danger(u: Unit) -> bool:
	for o in game.ai_units_near(team, u.position, DANGER_R * Defs.TILE):
		if o.team != foe or o.dead or o.off_field or o.is_worker() or not o.has_attack():
			continue
		if not game.is_visible_to(team, o.position) or not o.can_hit(u):
			continue
		var rng := float(o.d.get("range", 0))
		if o.speed >= u.speed * 0.85 or o.position.distance_to(u.position) < rng + 70.0:
			return true
	return false


# ---- the watchers

func _watch_pts() -> Dictionary:
	var out := {}
	var sites := _outposts()
	if sites.is_empty():
		sites = _foe_sites()
	if not sites.is_empty():
		var hp := _home_pt()
		sites.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(game.start_mid(foe)) < b.distance_to(game.start_mid(foe)))
		var nat: Vector2 = sites[0]
		var q := _open_near(nat + (hp - nat).normalized() * 16.0 * Defs.TILE)
		if q != Vector2.INF:
			out["door"] = q
	if game.faction_of(team) == "crown":
		return out              # (the Crown's rider picket already watches the way in: AICrownScreen)
	var a := _home_pt()
	var b := game.start_mid(foe)
	var q2 := _open_near(a.lerp(b, 0.35))
	if q2 != Vector2.INF:
		out["path"] = q2
	return out


func _watch_pick(pt: Vector2) -> Unit:
	var fac := game.faction_of(team)
	var kinds: Array = []
	match fac:
		"crown":
			var riders := 0
			for u in game.army(team):
				if u.kind in ["cuirassier", "dragoon"]:
					riders += 1
			kinds = ["messenger"] + (["dragoon", "cuirassier"] if riders >= 3 else [])
		"clockwork":
			kinds = ["cuckoo"]
		"brood":
			kinds = ["raptor", "hatchlings"]
	var best: Unit = null
	for u in game.army(team):
		if kinds.has(u.kind) and _free(u) and (best == null or u.position.distance_to(pt) < best.position.distance_to(pt)):
			best = u
	if best != null:
		return best
	var wk: String = {"crown": "labourer", "clockwork": "winder", "brood": "grub"}.get(fac, "")
	var ws: Array = game.workers(team).filter(func(w: Unit) -> bool: return w.kind == wk and _free(w))
	if ws.size() < 14:
		return null
	ws.sort_custom(func(x: Unit, y: Unit) -> bool: return x.position.distance_to(pt) < y.position.distance_to(pt))
	return ws[0]


func _watch_tick() -> void:
	if game.clock < WATCH_FROM:
		return
	var pts := _watch_pts()
	for k in pts:
		if not watch.has(k):
			watch[k] = {"u": null, "pt": pts[k], "back_until": 0.0, "losses": 0, "next": 0.0, "took": 0.0}
		var w: Dictionary = watch[k]
		w["pt"] = pts[k]
		var u = w["u"]
		if u != null and (not is_instance_valid(u) or u.dead):
			w["u"] = null
			w["losses"] = int(w["losses"]) + 1
			w["next"] = game.clock + 60.0
			n["watchers_lost"] += 1
			if ai.units_mgr != null and u != null:
				ai.units_mgr.forget(u, "scout_mid")
			u = null
		if u == null:
			if int(w["losses"]) >= WATCH_LOSSES or game.clock < float(w["next"]) or ai._attacking:
				continue
			u = _watch_pick(w["pt"])
			if u == null:
				w["next"] = game.clock + 30.0
				continue
			w["u"] = u
			w["took"] = game.clock
			n["watch_posts"] += 1
			_take(u, 120.0)
			u.cmd_move(w["pt"])
			_say("posts a %s to watch %s" % [String(u.d.get("name", u.kind)), "outside the enemy's natural" if k == "door" else "the way into its base"])
			continue
		if game.clock - float(w["took"]) > 60.0:
			w["took"] = game.clock
			_take(u, 120.0)       # (the manager's books: a job lasts 3 minutes at most)
		if _danger(u):
			w["back_until"] = game.clock + WATCH_BACK
			var away := _open_near(_toward_home(u.position, 10.0))
			if away != Vector2.INF and (u.order != "move" or u.order_point.distance_to(away) > 60.0):
				u.cmd_move(away)
			continue
		if game.clock < float(w["back_until"]):
			continue
		var pt: Vector2 = w["pt"]
		if u.position.distance_to(pt) > 2.0 * Defs.TILE and (u.order != "move" or u.order_point.distance_to(pt) > 40.0):
			u.cmd_move(pt)
		elif u.position.distance_to(pt) <= 2.0 * Defs.TILE and u.order == "idle" and u.has_method("cmd_hold"):
			u.cmd_hold()


## Let every scout and watcher go (the match is over for this part, or a test).
func release_all() -> void:
	if not trip.is_empty():
		_let_go(trip.get("u"))
		trip = {}
	for k in watch:
		if watch[k].get("u") != null:
			_let_go(watch[k]["u"])
			watch[k]["u"] = null


# ================================================================== 3. look before a push

## Is there a fresh look at `target` (seen within LOOK_FRESH s, or in sight now)?
func fresh_at(target: Vector2) -> bool:
	if game.is_visible_to(team, target):
		return true
	if target.distance_to(_main_pt()) < 14.0 * Defs.TILE and game.clock - main_seen < LOOK_FRESH:
		return true
	for id in _bld:
		var e: Array = _bld[id]
		if (e[2] as Vector2).distance_to(target) < 12.0 * Defs.TILE and game.clock - float(e[3]) < LOOK_FRESH:
			return true
	return false


## The enemy army seen near a point lately (value).
func seen_near(p: Vector2, r_tiles: float, secs: float) -> float:
	var v := 0.0
	for id in _mem:
		var e: Array = _mem[id]
		if game.clock - float(e[2]) <= secs and (e[3] as Vector2).distance_to(p) < r_tiles * Defs.TILE:
			v += float(e[1])
	return v


## THE GUARD at a target: the enemy army remembered (alive) last seen within NEAR_R of it, plus AWAY_K of what was last seen
## anywhere else over AWAY_T s ago (it has had time to go home).
func guard_of(p: Vector2) -> float:
	var v := 0.0
	for id in _mem:
		var e: Array = _mem[id]
		if not is_instance_valid(e[0]) or e[0].dead:
			continue
		if (e[3] as Vector2).distance_to(p) < NEAR_R * Defs.TILE:
			v += float(e[1])
		elif game.clock - float(e[2]) > AWAY_T:
			v += float(e[1]) * AWAY_K
	return v


## The scout sent for this look is alive and still on its way to it.
func _look_on_way(target: Vector2) -> bool:
	if trip.is_empty() or trip.get("why", "") != "a look before a push":
		return false
	var u = trip.get("u")
	if not is_instance_valid(u) or u.dead or int(trip.get("i", 0)) != 0:
		return false
	var wps: Array = trip.get("wps", [])
	return not wps.is_empty() and (wps[0] as Vector2).distance_to(target) < 12.0 * Defs.TILE


## Ask for a look at `target` now: the trip scout turns there, else a new scout, else the push's fastest unit (a probe).
func ask_look(target: Vector2, list: Array = []) -> void:
	var wps := _route(target)
	if not trip.is_empty():
		var u: Unit = trip["u"]
		if is_instance_valid(u) and not u.dead and trip.get("why", "") != "a look before a push":
			trip["wps"] = wps
			trip["i"] = 0
			trip["why"] = "a look before a push"
			trip["best"] = INF
			trip["best_t"] = game.clock
			u.cmd_move(wps[0])
		return
	var s := _pick(target, false)
	if s == null:
		var fast: Unit = null
		for u in list:
			if is_instance_valid(u) and not u.dead and not u.is_worker() and u.has_attack() and not ai._is_gun(u) \
					and (fast == null or u.speed > fast.speed):
				fast = u
		if fast == null:
			return
		s = fast
		n["probes"] += 1
	_start_trip(s, wps, "a look before a push")


## THE GATE before a push / wave / counter-attack (`key`). `mine`: what would go; `target`: where; `reckon_k` > 0: the push
## also needs `mine` >= reckon() x reckon_k (the reckoning, part 2); `list`: the units (a probe may be taken from it);
## `reaim`: may go elsewhere (then ask aim(key, p) for the point). True = go.
func go_ok(key: String, mine: float, target: Vector2, reckon_k := 0.0, list: Array = [], reaim := false) -> bool:
	if foe < 0 or (not reckon_on and not lookfirst_on):
		return true
	var off: Array = _off.get(key, [])
	if not off.is_empty() and game.clock < float(off[0]) and mine < float(off[1]) * 1.25:
		return false
	if reckon_on and reckon_k > 0.0:
		var rk := reckon()
		if mine < rk * reckon_k:
			n["reckon_holds"] += 1
			_note(key, "reckon", mine, rk)
			_say_once(key + "rk", "holds its %s: worth %d against the %d it reckons the enemy has (%d seen alive, %d it can have rebuilt since its last look %d s ago)" \
					% [key, int(mine), int(rk), int(alive()), int(rebuilt()), int(minf(999.0, game.clock - last_look))])
			if lookfirst_on and not fresh_at(target) and not _ask.has(key):
				_ask[key] = game.clock
				n["looks_asked"] += 1
				ask_look(target, [])
			return false
	if not lookfirst_on or target == Vector2.INF:
		n["gate_go"] += 1
		return true
	if not fresh_at(target):
		if not _ask.has(key):
			_ask[key] = game.clock
			n["looks_asked"] += 1
			ask_look(target, list)
			_say("looks before its %s goes: a scout goes ahead to %s" % [key, _where(target)])
		var waited := game.clock - float(_ask[key])
		if waited < LOOK_WAIT or (waited < LOOK_WAIT_MAX and _look_on_way(target)):
			return false
		_ask.erase(key)
		n["look_timeouts"] += 1
		var g0 := guard_of(target)       # (no look in time: what it knows stands in for it)
		var k0 := TOO_STRONG_MAIN if target.distance_to(_main_pt()) < 16.0 * Defs.TILE else TOO_STRONG
		if g0 >= mine * k0 and g0 >= 200.0:
			_off[key] = [game.clock + OFF_FOR, mine]
			n["calloffs"] += 1
			_note(key, "off_known", mine, g0)
			_say("calls its %s off: no look in time, and the %d it knows guards %s is too much for its %d" % [key, int(g0), _where(target), int(mine)])
			return false
		n["gate_go"] += 1
		_note(key, "timeout", mine, g0)
		return true
	_ask.erase(key)
	var seen := guard_of(target)
	var k := TOO_STRONG_MAIN if target.distance_to(_main_pt()) < 16.0 * Defs.TILE else TOO_STRONG
	if seen >= mine * k and seen >= 200.0:
		if reaim:
			var alt := _outlying(target, mine)
			if alt != Vector2.INF:
				_reaim[key] = [alt, game.clock]
				n["reaims"] += 1
				n["gate_go"] += 1
				_note(key, "reaim", mine, seen)
				_say("its look saw %d by %s against its %d: the %s goes for an outlying target at %s instead" % [int(seen), _where(target), int(mine), key, _where(alt)])
				return true
		_off[key] = [game.clock + OFF_FOR, mine]
		n["calloffs"] += 1
		_note(key, "off", mine, seen)
		_say("calls its %s off: its look saw %d by %s against its %d" % [key, int(seen), _where(target), int(mine)])
		return false
	n["gate_go"] += 1
	_note(key, "go", mine, seen)
	return true


## Where the push goes after the gate (a re-aim given in the last 5 s), else `p`.
func aim(key: String, p: Vector2) -> Vector2:
	var r: Array = _reaim.get(key, [])
	if r.is_empty() or game.clock - float(r[1]) > 5.0:
		return p
	_reaim.erase(key)
	return r[0]


func _outlying(target: Vector2, mine: float) -> Vector2:
	var best := Vector2.INF
	var hp := _home_pt()
	for p in _outposts():
		if p.distance_to(target) < ALT_FAR * Defs.TILE:
			continue
		if seen_near(p, 12.0, 60.0) >= mine * ALT_WEAK:
			continue
		if best == Vector2.INF or p.distance_to(hp) < best.distance_to(hp):
			best = p
	return best


func _note(key: String, verdict: String, mine: float, other: float) -> void:
	calls.append([int(game.clock), key, verdict, int(mine), int(other)])


var _said := {}


func _say_once(k: String, s: String) -> void:
	if game.clock - float(_said.get(k, -999.0)) < 45.0:
		return
	_said[k] = game.clock
	_say(s)


func _where(p: Vector2) -> String:
	if p.distance_to(_main_pt()) < 16.0 * Defs.TILE:
		return "the enemy's main"
	return "(%d, %d)" % [int(p.x / Defs.TILE), int(p.y / Defs.TILE)]
