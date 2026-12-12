extends RefCounted
## WORKER DEFENCE (the owner's game 2026-12-11: a Hard Crown computer lost three Labourers, one after another, to ONE Brood
## grub by its Town Hall while its seven soldiers stood elsewhere: "a single grub killed 3 workers because the AI player
## focused on building instead of surviving"; job ai-worker-defence, docs/ai_worker_defence.md).
##
## Why it could happen: workers never hit back by themselves (Unit: "idle workers never pick fights"), and every computer
## rule that pulls hands saw no danger in an enemy WORKER: AI._worker_safety counts only armed soldiers as raiders
## (AI._armed leaves workers out), its "unarmed intruder" rule only runs with fewer than 3 soldiers, the scout-deny sends
## workers only before 7:00, and the unit manager's answer only counts soldiers and waits 12 s. A biting grub was nobody's.
##
## What a good player does, every LOOK s for one computer (the Crown's, the Clockwork's, the Brood's; Normal and Hard):
##  - an enemy unit AT one of our workers (its target is that worker) while that worker is at work (on our ground, or at its
##    farm, site, press or Rootmaw; not our scout on its trip), with a SMALL group round it (worth at most SMALL_V, workers
##    counted; only workers and light biters such as a Raptor, no shooter, flyer, rider or armoured soldier): the worker it is
##    at hits back and the nearest hands join until they are
##    RATIO times as strong (Lanchester: health x damage a second; MIN_OK will do when every hand near is in), MIN_HANDS at
##    least, MAX_HANDS at most; the rest work on;
##  - if the hands that are near can't win it (a Raptor pack, riders), nobody is sent to die: the shared computer's worker
##    safety (AI._raid_workers) still runs them out of reach, and the Brood's grubs keep their own rules (riders are left
##    to its anti-rider doctrine: the Brood never chases riders);
##  - an ARMED soldier killing our workers (whatever its worth) also gets one soldier of ours that can hit it, the nearest
##    free one within SOLDIER_R tiles (not on a wave, a raid or another part's job: a unit-manager job "units/wd" with the
##    intruder as its end), unless one is already on it;
##  - the hands go back to their work (their farm, their site, their Rootmaw) when it is dead, when it is LEASH tiles from
##    where the hand was pulled, when they are LEASH tiles from where they started, or after FIGHT_T s; never a chase out of the base.
## THE SWITCH: `-- workerdef:off` plays as before. Easy keeps the old way (it is meant to be beaten: a sloppy economy is
## part of how easy it is).

static var on := not OS.get_cmdline_user_args().has("workerdef:off")

const LOOK := 0.5
const RATIO := 3.0              # the hands fight only this much stronger than the attackers (AI.FIGHT_RATIO)
const MIN_OK := 1.5             # ... but with every hand near counted, this much stronger will do (a sure win, a costlier one)
const MIN_HANDS := 2            # the worker hit and one more at least
const MAX_HANDS := 5
const HANDS_R := 7.0            # (tiles) hands come from within this of the attacker
const GROUP_R := 450.0          # (px) enemies this near the attacker are one group (was AI.CLUSTER_R 300: a pack chasing
                                # fleeing workers strings out further, more so with the Raptor at x1.2 since 0.38.479)
const SMALL_V := 120.0          # a group worth at most this (about two workers and a Raptor pair) is the hands' business
const LIGHT_HP := 60.0          # a soldier this frail (and unarmoured, melee) is still the hands' business
const LEASH := 8.0              # (tiles) a hand goes back this far from where it was pulled
const FIGHT_T := 25.0           # (s) a hand's fight at most
const SOLDIER_T := 30.0         # (s) the soldier's job at most
const SOLDIER_R := 30.0         # (tiles) the soldier comes from within this

var ai = null
var game: Game = null
var men := {}                   # our worker -> {"prey": Unit, "t0", "from": Vector2, "site", "build"}
var _next := 0.0
var _killed := {}               # prey already counted
var _sent := {}                 # enemy Unit -> our soldier sent at it
## counters for the study (tools/qa_match.gd writes them into result.json "worker_def")
var n := {"fights": 0, "hands": 0, "kills": 0, "soldiers": 0, "too_strong": 0, "hands_lost": 0, "broke_off": 0}
var said: Array = []


func _init(a) -> void:
	ai = a
	game = a.game


static func on_for(a) -> bool:
	return on and a.difficulty >= 1 and a.bench == null and not a.peaceful and a.game != null and a.game.mission == null


func has(w: Unit) -> bool:
	return men.has(w)


func _brood() -> bool:
	return ai is AIBroodNew


func tick() -> void:
	if game.over or game.clock < _next:
		return
	_next = game.clock + LOOK
	var src: String = game.ai_src
	game.ai_src = "workerdef"
	_tidy()
	var mine: Array = game.workers(ai.team).filter(func(w: Unit) -> bool: return w.team == ai.team and not w.dead and not w.off_field and w.aboard == null)
	var mine_set := {}
	for w in mine:
		mine_set[w] = true
	var tm := AITerritory.of(game) if AITerritory.on else null
	for o in game.ai_units(ai.team):
		if o.dead or o.off_field or o.team < 0 or not game.hostile(o.team, ai.team) or not _bites(o):
			continue
		var at = o.target if o.target != null else o.order_target
		if not (at is Unit and mine_set.has(at)):
			continue
		var why := ""
		if not game.is_visible_to(ai.team, o.position):
			why = "unseen"
		elif not _at_work(at, tm):
			why = "not at work"
		elif _brood() and AIBroodNew.is_rider(o):
			why = "rider"           # (the Brood's anti-rider doctrine: grubs_vs_riders)
		if why == "":
			_answer(o, at, mine)
	game.ai_src = src


## The worker it is at is at work (on our ground, or at its farm, site, press or Rootmaw wherever that is), not our scout
## out on its trip (that one runs: AIScout).
func _at_work(w: Unit, tm) -> bool:
	if (ai.scout != null and ai.scout.is_scout(w)) or ("_scout" in ai and w == ai._scout):
		return false
	if tm != null and tm.at_home(ai.team, w.position):
		return true
	return w.order in ["gather", "build", "harvest", "repair"] or men.has(w)


func _tidy() -> void:
	for w in men.keys():
		if not is_instance_valid(w) or w.dead:
			n["hands_lost"] += 1
			men.erase(w)
			continue
		var e: Dictionary = men[w]
		var o = e["prey"]
		var why := ""
		if o == null or not is_instance_valid(o) or o.dead:
			why = "dead"
			if not _killed.has(o):
				_killed[o] = true
				n["kills"] += 1
		elif o.position.distance_to(e["from"]) > LEASH * Defs.TILE:
			why = "gone"
		elif w.position.distance_to(e["from"]) > LEASH * Defs.TILE or game.clock - float(e["t0"]) > FIGHT_T:
			why = "leash"
		if why == "":
			if w.order != "attack" or w.target == null or w.target.dead:
				w.cmd_attack(o)         # (another part moved it, or it lost its target: back at it)
			continue
		men.erase(w)
		_resume(w, e)
	for o in _sent.keys():
		if not is_instance_valid(o) or o.dead or not is_instance_valid(_sent[o]) or _sent[o].dead:
			_sent.erase(o)


func _resume(w: Unit, e: Dictionary) -> void:
	if _brood():
		w.auto_work = true
		var m = e.get("site")
		if m != null and is_instance_valid(m) and m is Unit and not (m as Unit).dead and BroodNew.rooted(m):
			w.cmd_gather(m)
		else:
			w.cmd_stop()
		return
	ai._resume(w, {"site": e.get("site"), "build": e.get("build")})


## Something hands can fight: a worker, or a light biter on foot (a Raptor: LIGHT_HP health or less, no armour, melee).
## A Clock Soldier (75, a shield), a rider or a shooter is left to the soldiers and the worker safety: in the first games
## the hands at Clock Soldiers lost six for one kill.
static func _light(f: Unit) -> bool:
	if f.is_air() or float(f.d.get("range", 0)) > 60.0:
		return false
	return f.is_worker() or (float(f.max_hp) <= LIGHT_HP and float(f.d.get("armor", 0)) <= 0.0)


## Can it hurt? (a soldier with an attack, or a worker that can hit: Unit.has_attack leaves workers out)
static func _bites(u: Unit) -> bool:
	return u.has_attack() or (u.is_worker() and float(u.d.get("damage", 0)) > 0.0)


func _power(list: Array, armor: float) -> float:
	var hp := 0.0
	var dps := 0.0
	for u in list:
		hp += maxf(u.hp, 1.0)
		var dmg := float(u.d.get("damage", 0))
		if dmg > 0.0:
			dps += maxf(dmg - armor, 1.0) / maxf(float(u.d.get("cooldown", 1.0)), 0.3)
	return hp * dps


## May this worker be pulled to fight? (not carrying a keg or a battery, not another part's: the scout, the scout-deny's
## hunters, a wall's repairer, a Brood grub on its way to morph or at a gate)
func _free_hand(w: Unit) -> bool:
	if w.dead or w.keg or float(w.d.get("damage", 0)) <= 0.0 or (w.kind == "winder" and w.carrying > 0):
		return false
	if ai.sd != null and ai.sd.has(w):
		return false
	if ai.scout != null and ai.scout.is_scout(w):
		return false
	if "_scout" in ai and w == ai._scout:
		return false
	if w.order == "nb_morph" or w.has_meta("ai_gate") or w.order == "repair":
		return false
	return true


func _answer(o: Unit, victim: Unit, mine: Array) -> void:
	var grp: Array = []
	var gv := 0.0
	var armed := false
	var armor := 0.0
	for f in game.ai_units_near(ai.team, o.position, GROUP_R):
		if f.dead or f.off_field or f.team < 0 or not game.hostile(f.team, ai.team) or not _bites(f):
			continue
		grp.append(f)
		gv += float(Game.unit_value(f))
		armor += float(f.d.get("armor", 0))
		if not f.is_worker():
			armed = true
	if grp.is_empty():
		return
	armor /= grp.size()
	if armed:
		_soldier(o)
	if gv > SMALL_V or not grp.all(func(f: Unit) -> bool: return _light(f)):
		n["too_strong"] += 1
		for w in men.keys():            # (hands already sent at one of this group: it turned out a pack, so they break off)
			if grp.has(men[w]["prey"]):
				var e: Dictionary = men[w]
				men.erase(w)
				n["broke_off"] = int(n.get("broke_off", 0)) + 1
				_resume(w, e)
		return                          # (the worker safety's business: run, the defence comes)
	var strength := _power(grp, 0.0)
	var have: Array = []
	for w in men:
		if grp.has(men[w]["prey"]):
			have.append(w)
	var cands: Array = mine.filter(func(w: Unit) -> bool: return not men.has(w) and w.position.distance_to(o.position) <= HANDS_R * Defs.TILE and _free_hand(w))
	cands.sort_custom(func(a: Unit, b: Unit) -> bool:
		if (a == victim) != (b == victim):
			return a == victim
		if (a.target == o) != (b.target == o):
			return a.target == o
		return a.position.distance_to(o.position) < b.position.distance_to(o.position))
	var pick: Array = []
	for w in cands:
		if have.size() + pick.size() >= MIN_HANDS and _power(have + pick, armor) >= RATIO * strength:
			break
		if have.size() + pick.size() >= MAX_HANDS:
			break
		pick.append(w)
	var need := MIN_OK if not armed else RATIO        # (a soldier, even a light one: only a clear win)
	if pick.is_empty() or have.size() + pick.size() < MIN_HANDS or _power(have + pick, armor) < need * strength:
		if not pick.is_empty():
			n["too_strong"] += 1
		return                          # (the hands near can't win it: nobody is sent to die)
	if have.is_empty():
		n["fights"] += 1
		_say("%d hands hit back at a %s at its workers" % [pick.size(), String(Defs.UNITS[o.kind]["name"])])
	for w in pick:
		var tgt: Unit = o
		for f in grp:
			if f.position.distance_to(w.position) < tgt.position.distance_to(w.position) - 40.0:
				tgt = f
		men[w] = {"prey": tgt, "t0": game.clock, "from": w.position, "site": w.home_mine,
			"build": w.order_target if w.order == "build" else null}
		if _brood():
			w.auto_work = false
		w.cmd_attack(tgt)
		n["hands"] += 1


## One soldier of ours that can hit it, for an armed enemy at our workers (not for the Brood against riders).
func _soldier(o: Unit) -> void:
	if _sent.has(o):
		return
	for u in game.ai_units_near(ai.team, o.position, 4.0 * Defs.TILE):
		if u.team == ai.team and not u.dead and AIUnits.fighter(u) and (u.target == o or u.order_target == o):
			return                      # (one is on it already)
	var mgr = ai.um() if AIUnits.on_for(ai) else null
	var best: Unit = null
	var bd := SOLDIER_R * Defs.TILE
	for u in game.army(ai.team):
		if u.dead or not AIUnits.fighter(u) or not u.can_hit(o) or u.order == "attack" or u.target != null:
			continue
		if mgr != null and (mgr.busy(u) or mgr._held_by_part(u)):
			continue
		var d: float = u.position.distance_to(o.position)
		if d < bd:
			bd = d
			best = u
	if best == null:
		return
	game.ai_src = "units/wd"
	best.cmd_attack(o)
	game.ai_src = "workerdef"
	_sent[o] = best
	if mgr != null:
		mgr.take(best, "units/wd", {"target": o, "until": game.clock + SOLDIER_T, "leash": LEASH})
	n["soldiers"] += 1


func _say(msg: String) -> void:
	said.append([game.clock, msg])
	if game.mlog != null and (said.size() < 2 or game.clock - float(said[-2][0]) > 20.0):
		game.mlog.add("%s %s" % [game.mlog.who(ai.team), msg])


func report() -> Dictionary:
	return n.duplicate()
