class_name BenchRaid
extends RefCounted
## THE HARASS PLAYER'S RAIDS (bench-harass, docs/bench_harass.md). A measuring tool, never in a real match: only the
## benchmark player of strength "harass" (BenchHuman, tools/qa_match.gd slot "<faction>/<plan>/<side>/harass") has one.
##
## It plays like the owner did against the Hard OPTIMAL Brood (Border March, 11:56, 146 kills for 37 losses):
##  - an EARLY RAID SQUAD of the faction's fastest ground units (Crown: Horsemen, later Dragoons too; Clockwork: Springers
##    once the Escapement stands, Clock Soldiers before; Brood: Raptors, with PACK HUNT when the Sire is free), trained on
##    purpose from ~1:45 and sent out together at ~2:30-3:30;
##  - it goes for the LEAST DEFENDED group of enemy workers it knows of (seen now, or remembered), else the outlying
##    economy, and hunts the workers there (AIHarass.steer: past buildings and rooted creatures, kiting slow defenders);
##  - meeting a force bigger than itself it RETREATS home as one, waits to MEND (or for new members), then goes again;
##  - one squad is ALWAYS alive (rebuilt when it dies out); a SECOND squad joins from 6:00 while the army grows;
##  - the main army does not go out piecemeal: its wave waits until it is clearly bigger than the enemy army seen
##    (army_bar), then goes as one (the computer's own wave logic, with a higher bar).
## Orders every RAID_EVERY s (the owner's high APM: the raid is watched every look, not only on army looks).

const RAID_EVERY := 0.5
## per faction: the raid kinds (in the order they are wanted), the squad size, how many make it go, when the first leaves
## at the latest (with whatever it has), and when the first may leave
const KIT := {
	"crown": {"kinds": ["cuirassier", "dragoon"], "train": ["cuirassier"], "size": 4, "go": 2, "first": 150.0, "latest": 225.0},
	"clockwork": {"kinds": ["springer", "clock_soldier"], "train": ["springer", "clock_soldier"], "size": 4, "go": 3, "first": 150.0, "latest": 225.0},
	"brood": {"kinds": ["raptor", "tyrant_challenger"], "train": ["raptor"], "size": 8, "go": 4, "first": 150.0, "latest": 225.0},
}
const SECOND_AT := 360.0        # (s) the second squad from here on
const TRAIN_FROM := 60.0        # (s) raiders are trained on purpose from here on
const HOME_R := 700.0           # (px from our nearest building) a recruit must be this near home
const MEND_MIN := 12.0          # (s) at home at least this long after a retreat
const MEND_MAX := 45.0          # (s) ... and at most this long
const MEND_HP := 0.75           # the squad goes again once its members average this share of their hit points
const DROP_HP := 0.3            # a member this hurt at home leaves the squad (to the army) for a fresh one
const BACK_HOME := 300.0        # (px) a retreating squad is home this near
const ARMY_EDGE := 1.25         # the main wave waits until the army is this much bigger than the enemy army seen

var ai: AI
var game: Game
var fac := ""
var kit: Dictionary
var hz: AIHarass                # its own steering (the computer's harass helpers: prey, kiting, defenders)
var squads: Array = []          # [{"units": Array, "state": "gather"/"out"/"home"/"mend", "t": clock, "goal": Vector2, "e": {}}]
var _t := 0.0
var _enemy_seen := 0.0          # the biggest enemy army seen lately (fades)
var _worker_mem := {}           # enemy worker -> [position, clock] last seen
var _crown_opened := false
var _counted := {}              # the prey already counted as killed
## what it did (result.json "bench" -> "raid"; the test reads it)
var log_lines: Array = []       # [clock, text]
var stats := {"sent": 0, "first_out": -1.0, "retreats": 0, "rebuilt": 0, "trained": 0, "worker_kills": 0, "raider_losses": 0,
	"targets": {}}


func _init(a: AI) -> void:
	ai = a
	game = a.game
	fac = game.faction_of(ai.team)
	kit = KIT.get(fac, KIT["crown"])
	hz = AIHarass.new(a)
	squads.append(_new_squad())


func _new_squad() -> Dictionary:
	return {"units": [], "state": "gather", "t": game.clock, "goal": Vector2.INF, "e": {}, "n": 0}


func has(u: Unit) -> bool:
	for s in squads:
		if (s["units"] as Array).has(u):
			return true
	return false


func _say(msg: String) -> void:
	log_lines.append([snappedf(game.clock, 0.1), msg])
	if game.mlog:
		game.mlog.add("%s's raid %s" % [game.mlog.who(ai.team), msg])


## Every physics tick from BenchHuman.tick (before its own look).
func tick(delta: float) -> void:
	if not _crown_opened and fac == "crown":
		_crown_opened = true
		ai.opening = "breeder"      # (the owner's opening: a Horse Breeder for the raid, whatever the plan or the foe)
	_train()            # (every tick: the raiders' gold is taken the moment it is there, before the rest of the build)
	_t -= delta
	if _t > 0.0:
		return
	_t = RAID_EVERY
	_watch()
	if game.clock >= SECOND_AT and squads.size() < 2:
		squads.append(_new_squad())
		_say("starts a second squad")
	for s in squads:
		_squad_tick(s)
	_army_bar()


# ------------------------------------------------------------------ what it knows

func _watch() -> void:
	var seen := 0.0
	for u in game.units:
		if u.dead or u.off_field or not game.hostile(u.team, ai.team):
			continue
		if not game.is_visible_to(ai.team, u.position):
			continue
		if u.is_worker():
			_worker_mem[u] = [u.position, game.clock]
		elif u.has_attack() and not AIHarass.is_static(u):
			seen += ai._unit_value(u)
	_enemy_seen = maxf(seen, _enemy_seen * 0.995)
	for w in _worker_mem.keys():
		if not is_instance_valid(w) or w.dead or game.clock - float(_worker_mem[w][1]) > 120.0:
			_worker_mem.erase(w)


## The least defended group of enemy workers it knows of (seen now or in the last two minutes), scored by the
## workers there against the armed enemies seen near them; else the computer's worker line (economy buildings, Rootmaws).
func _target(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var bs := -INF
	var used := {}
	for w in _worker_mem.keys():
		if used.has(w):
			continue
		var p: Vector2 = _worker_mem[w][0]
		var n := 0
		for o in _worker_mem.keys():
			if (_worker_mem[o][0] as Vector2).distance_to(p) < 6.0 * Defs.TILE:
				n += 1
				used[o] = true
		var guard := _guard_near(p)
		var s := float(n) * 60.0 - guard - p.distance_to(from) * 0.05
		if ai.raid_spot_bad(p):
			s -= 400.0
		if s > bs:
			bs = s
			best = p
	if best == Vector2.INF:
		best = hz.work_line(from)
	return best


## The armed enemies seen near `p` (their value; the ones not seen lately are not known).
func _guard_near(p: Vector2) -> float:
	var v := 0.0
	for o in game.units_near(p, 9.0 * Defs.TILE):
		if game.hostile(o.team, ai.team) and AIHarass.is_defender(o) and game.is_visible_to(ai.team, o.position):
			v += ai._unit_value(o)
	for b in game.buildings:
		if b.dead or not game.hostile(b.team, ai.team) or not b.built:
			continue
		if float(Defs.BUILDINGS.get(b.kind, {}).get("damage", 0)) > 0.0 and b.center().distance_to(p) < 9.0 * Defs.TILE:
			v += 150.0         # (a turret or a tower there)
	return v


# ------------------------------------------------------------------ training and recruits

func _short() -> int:
	var n := 0
	for s in squads:
		n += maxi(0, int(kit["size"]) - (s["units"] as Array).size())
	return n


func _free_raiders() -> int:
	var n := 0
	for u in game.army(ai.team):
		if (kit["kinds"] as Array).has(u.kind) and not has(u) and home_dist(u.position) < HOME_R:
			n += 1
	return n


## How far `p` is from home: our nearest building, or for the Brood (no buildings) the Mother and our rooted creatures.
func home_dist(p: Vector2) -> float:
	var best: float = ai._home_dist(p)
	if fac == "brood":
		for u in game.units:
			if u.team == ai.team and not u.dead and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
				best = minf(best, u.position.distance_to(p))
	return best


## Gold the computer's own look must leave alone: the next raider's price while the squad is short and a building could
## train it now (BenchHuman hides it during the look, like the computer's own kept gold). The Brood keeps none.
func reserve() -> int:
	if (game.clock < TRAIN_FROM and not (fac == "crown" and game.clock >= BARRACKS_AT - 15.0)) or _short() <= _free_raiders():
		return 0
	match fac:
		"crown":
			if ai._mine("barracks").is_empty():
				return int(Defs.BUILDINGS["barracks"]["cost"]) if game.clock >= BARRACKS_AT - 15.0 and not ai._busy_building("barracks") else 0
			if ai._mine("horse_breeder").is_empty():
				return int(Defs.BUILDINGS["horse_breeder"]["cost"]) if not ai._busy_building("horse_breeder") else 0
			for b in ai._mine("barracks"):
				if b.built and (b.queue as Array).is_empty():
					return 140
		"clockwork":
			for b in ai._mine(Defs.CW_WORKS):
				if b.built and (b.queue as Array).is_empty():
					return 100 if game.can_train(b, "springer") == "" else 70
	return 0


func _train() -> void:
	if fac == "crown" and game.clock >= BARRACKS_AT:
		_breeder()
	if game.clock < TRAIN_FROM or _short() <= _free_raiders():
		return
	match fac:
		"crown":
			for b in ai._mine("barracks"):
				if not b.built or (b.queue as Array).size() >= 1:
					continue
				for k in kit["train"]:
					var key: String = ai._soldier_key(b, k)
					if key == "":
						key = Defs.train_key(k, false)
					var why := game.train(b, key)
					if why == "":
						stats["trained"] += 1
						return
					_why(why)
		"clockwork":
			for b in ai._mine(Defs.CW_WORKS):
				if not b.built or (b.queue as Array).size() >= 1:
					continue
				for k in kit["train"]:
					var why := game.train(b, k)
					if why == "":
						stats["trained"] += 1
						return
					_why(why)
		"brood":
			var q: Unit = null
			for u in game.units:
				if u.team == ai.team and not u.dead and u.kind == BroodNew.QUEEN:
					q = u
					break
			if q != null:
				var why := BroodNew.lay(game, q, "raptor")
				if why == "":
					stats["trained"] += 1
				else:
					_why(why)
			_pack_hunt()


## The Crown: the Horse Breeder right after the first Barracks (the owner's raid opening), laid by the computer's own
## builder.
## (A Crown computer that opens with its economy lays its Barracks at ~3:00: the owner's raid comes from an early Barracks,
## so the harass player lays one from BARRACKS_AT itself.)
const BARRACKS_AT := 50.0


func _breeder() -> void:
	var bar := ai._mine("barracks")
	if bar.is_empty():
		if game.clock >= BARRACKS_AT and not ai._busy_building("barracks") and ai._gold() >= int(Defs.BUILDINGS["barracks"]["cost"]):
			ai._construct("barracks")
			_say("lays an early Barracks for the raid")
		return
	if not ai._mine("horse_breeder").is_empty() or ai._busy_building("horse_breeder"):
		return
	if ai._gold() < int(Defs.BUILDINGS["horse_breeder"]["cost"]):
		return
	ai._construct("horse_breeder")
	_say("lays a Horse Breeder for the raid")


var _why_t := -99.0
var last_why := ""


## Why a raider could not be made (the match log, at most every 20 s).
func _why(why: String) -> void:
	last_why = why
	if game.clock - _why_t > 20.0:
		_why_t = game.clock
		_say("can't train a raider yet: %s" % why)


## The Brood: PACK HUNT at the Tyrant Sire once the raid has its Raptors (they outrun horses only with it).
func _pack_hunt() -> void:
	if game.has_tech(ai.team, "nb_pack_hunt") or BroodResearch.in_hand(game, ai.team, "nb_pack_hunt"):
		return
	if BroodNew.count_of(game, ai.team, "raptor") < 4:
		return
	for u in game.units:
		if u.team == ai.team and not u.dead and u.kind == BroodNew.FATHER:
			if BroodResearch.start(game, u, "nb_pack_hunt") == "":
				_say("researches PACK HUNT")
			return


## Fresh raiders at home join the squad that is gathering (or mending) and short.
func _recruit(s: Dictionary) -> void:
	var us: Array = s["units"]
	if us.size() >= int(kit["size"]) or not (s["state"] in ["gather", "mend"]):
		return
	for k in kit["kinds"]:
		for u in game.army(ai.team):
			if us.size() >= int(kit["size"]):
				return
			if u.kind != k or has(u) or u.off_field or u.hp < u.max_hp * 0.6 or home_dist(u.position) > HOME_R:
				continue
			if ai._on_errand(u):
				continue
			if fac == "crown" and (u.order == "mount" or u.order == "dismount" or ai._horse_coming(u)):
				continue
			us.append(u)


# ------------------------------------------------------------------ the squad

func _alive(s: Dictionary) -> Array:
	var us: Array = s["units"]
	for u in us.duplicate():
		if not is_instance_valid(u) or u.dead:
			us.erase(u)
			stats["raider_losses"] += 1
	return us


func _home() -> Vector2:
	if fac == "brood":
		var q := BroodNew.queen(game, ai.team)
		if q != null:
			return q.position
	var post: Vector2 = ai._post_spot()
	return post if post != Vector2.INF else game.center_of_team(ai.team)


func _centre(us: Array) -> Vector2:
	var c := Vector2.ZERO
	for u in us:
		c += u.position
	return c / maxf(1.0, float(us.size()))


func _squad_tick(s: Dictionary) -> void:
	var us := _alive(s)
	var first := squads.find(s) == 0
	match String(s["state"]):
		"gather", "mend":
			_recruit(s)
			if s["state"] == "mend":
				for u in us.duplicate():
					if u.hp < u.max_hp * DROP_HP and home_dist(u.position) < BACK_HOME * 2.0:
						us.erase(u)        # (too hurt: back to the army; a fresh one takes its place)
				if us.is_empty():
					s["state"] = "gather"
					s["t"] = game.clock
					stats["rebuilt"] += 1
					_say("squad wiped or worn out: building a new one")
					return
			var home := _home()
			for u in us:
				if u.position.distance_to(home) > 160.0 and (u.order != "move" or u.order_point.distance_to(home) > 120.0):
					u.cmd_move(home + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
			if _ready(s, us, first):
				_go(s, us)
		"out":
			if us.is_empty():
				s["state"] = "gather"
				s["t"] = game.clock
				stats["rebuilt"] += 1
				_say("lost its squad: building a new one")
				return
			_out(s, us)
		"home":
			if us.is_empty():
				s["state"] = "gather"
				s["t"] = game.clock
				return
			var home := _home()
			var c := _centre(us)
			for u in us:
				if u.order != "move" or u.order_point.distance_to(home) > 140.0:
					u.cmd_move(home + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
			if c.distance_to(home) < BACK_HOME or home_dist(c) < BACK_HOME:
				s["state"] = "mend"
				s["t"] = game.clock


func _ready(s: Dictionary, us: Array, first: bool) -> bool:
	if us.is_empty():
		return false
	var since := game.clock - float(s["t"])
	if s["state"] == "mend":
		if since < MEND_MIN:
			return false
		var hp := 0.0
		for u in us:
			hp += u.hp / maxf(1.0, u.max_hp)
		hp /= us.size()
		return (hp >= MEND_HP and us.size() >= int(kit["go"])) or since >= MEND_MAX
	if game.clock < float(kit["first"]):
		return false
	if us.size() >= int(kit["size"]):
		return true
	if us.size() >= int(kit["go"]) and (since >= 20.0 or not first):
		return true
	return first and stats["sent"] == 0 and game.clock >= float(kit["latest"])   # (the first raid leaves by ~3:45 anyway)


func _go(s: Dictionary, us: Array) -> void:
	s["state"] = "out"
	s["t"] = game.clock
	s["e"] = {}
	s["goal"] = _target(_centre(us))
	s["n"] = int(s["n"]) + 1
	stats["sent"] += 1
	if float(stats["first_out"]) < 0.0:
		stats["first_out"] = snappedf(game.clock, 0.1)
	var key := "%d,%d" % [int(s["goal"].x / Defs.TILE), int(s["goal"].y / Defs.TILE)]
	stats["targets"][key] = int(stats["targets"].get(key, 0)) + 1
	_say("goes out (%d %s) for the workers at %s" % [us.size(), String(Defs.UNITS[us[0].kind]["name"]), key])


func _out(s: Dictionary, us: Array) -> void:
	var c := _centre(us)
	var foes := hz.defenders_near(c, us)
	var hurt := 0.0
	for u in us:
		hurt += u.hp / maxf(1.0, u.max_hp)
	hurt /= us.size()
	if hz.outmatched(us, foes) or hurt < 0.4 or (fac == "clockwork" and _run_down(us)):
		s["state"] = "home"
		s["t"] = game.clock
		stats["retreats"] += 1
		_say("retreats (%s)" % ("a bigger force" if hz.outmatched(us, foes) else ("hurt" if hurt < 0.4 else "running down")))
		return
	# a new target once the old one is reached and nothing is left to hunt there, or every 25 s
	var goal: Vector2 = s["goal"]
	if c.distance_to(goal) < 150.0 or game.clock - float(s["e"].get("re_t", s["t"])) > 25.0:
		var any_prey := false
		for u in us:
			if hz.pick_prey(u) != null:
				any_prey = true
				break
		if not any_prey:
			s["goal"] = _target(c)
			s["e"]["re_t"] = game.clock
			goal = s["goal"]
	var home := _home()
	for u in us:
		var e: Dictionary = s["e"].get(u, {"t0": game.clock, "back_until": 0.0, "backs": 0, "last_pos": u.position, "still": 0.0})
		s["e"][u] = e
		var prey := hz.pick_prey(u)
		hz.steer(u, us, goal, home, e)
		if prey != null and u.order == "attack" and u.order_target == prey:
			e["prey"] = prey
	_count_kills(s)


func _run_down(us: Array) -> bool:
	for u in us:
		if u.wind < 0.25 and not u.runs_on_spring() and not u._in_field:
			return true
	return false


## Workers its raiders were after that are now dead.
func _count_kills(s: Dictionary) -> void:
	for u in (s["e"] as Dictionary).keys():
		if typeof(u) != TYPE_OBJECT:
			continue                # (the squad's own notes: "re_t")
		if not is_instance_valid(u):
			s["e"].erase(u)         # (a raider gone: its notes go too)
			continue
		var e: Dictionary = s["e"][u]
		var p = e.get("prey")
		if p != null and (not is_instance_valid(p) or p.dead):
			if not _counted.has(p):
				_counted[p] = true
				stats["worker_kills"] += 1
			e.erase("prey")


# ------------------------------------------------------------------ the main army

## The main army's wave waits until it is clearly bigger than the enemy army seen lately, then goes as one: the
## computer's own wave logic with a higher bar (the owner never feeds his army in piecemeal). At the supply cap it goes.
func _army_bar() -> void:
	if ai._attacking or ai.peaceful:
		return
	var mine := 0.0
	var sup := 0
	for u in game.army(ai.team):
		if has(u) or u.is_worker():
			continue
		mine += ai._unit_value(u)
		sup += int(u.d.get("supply", 0))
	if game.supply_used(ai.team) >= game.max_supply(ai.team) - 10:
		return
	if mine < _enemy_seen * ARMY_EDGE:
		ai._attack_at = maxi(ai._attack_at, sup + 4)      # (not yet: the bar stays above the army)
	elif ai._attack_at > sup and ai._attack_at < 900:
		ai._attack_at = maxi(sup, 6)                     # (clearly ahead: the next wave goes now, all of it)


func summary() -> Dictionary:
	return {"first_out": stats["first_out"], "sent": stats["sent"], "retreats": stats["retreats"], "rebuilt": stats["rebuilt"],
		"trained": stats["trained"], "worker_kills": stats["worker_kills"], "raider_losses": stats["raider_losses"],
		"squads": squads.size()}
