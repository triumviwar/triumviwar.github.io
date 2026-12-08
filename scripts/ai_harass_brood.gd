extends RefCounted
## AI HARASS BROOD (ai-harass-brood, docs/ai_harass_brood.md; the owner's game 2026-11-29: Crown v the Hard OPTIMAL Brood
## computer, won easily at 11:56 by raiding its grubs again and again). The Brood COMPUTER's play against raids, Normal and
## above, skirmish only (no campaign mission, no benchmark player). No unit or balance number changed. Four fixes, each
## behind its own match switch (`-- ahbr<name>:off` / `:on`; `ahbr:off` all off; `ahbrteam:<t>` only that team plays them,
## for a measured mirror):
##  open    FLEXIBLE OPENING: no build picked before a real scout read (OPTIMAL's "no read by 3:00" pick of the Brute
##          siege or the Spitter timing), and ONE extra switch back to Balanced when the read turns sharply (enemy raiders
##          in its land, an AGGRESSIVE read) while it plays a written build or the Economy race.
##  raid    RAID RESPONSE: a raid on its land gets a squad worth about twice it (not the whole army, not one Raptor); short
##          of warriors for it, the Mother lays warriors first; the grubs right at the raiders run to cover, the rest work
##          on; a site raided twice keeps a picket of two warriors.
##  gather  GATHER BEFORE FIGHTING: a wave waits (up to GATHER_WAIT s) for a big group still on its way to the staging
##          point; fresh creatures join a wave in a fight only as a group worth a share of it.
##  hitback HIT BACK: a small pack of Raptors raids the enemy's workers while it is being raided, or when the enemy's army
##          is seen away from home or small; a scouted weak army lets the first wave go before the plan's time.
## The hooks are small lines in scripts/ai_brood_new.gd and scripts/ai_optimal.gd; everything else is here.

const NAMES := ["open", "raid", "gather", "hitback"]
## (the defaults, from the measurements in docs/ai_harass_brood.md: only GATHER moved its games the right way against both
## the harass player and the computers; the other three are built and left off, `ahbr<name>:on` plays them)
const DEFAULT_ON := {"open": false, "raid": false, "gather": true, "hitback": false}
static var ARGS := OS.get_cmdline_user_args()
static var ONLY_TEAM := _arg_i("ahbrteam:", -1)


static func _arg_i(pre: String, dflt: int) -> int:
	for a in ARGS:
		if a.begins_with(pre):
			return int(a.substr(pre.length()))
	return dflt


## Is fix `n` on for this computer?
static func on(ai, n: String) -> bool:
	if ai == null or ai.game == null or ai.difficulty < 1 or ai.bench != null or ai.game.mission != null:
		return false
	if ONLY_TEAM >= 0 and ai.team != ONLY_TEAM:
		return false
	if ARGS.has("ahbr%s:off" % n):
		return false
	if ARGS.has("ahbr%s:on" % n):
		return true
	if ARGS.has("ahbr:off"):
		return false
	return bool(DEFAULT_ON.get(n, false))


static func _st(ai) -> Dictionary:
	return ai.ahbr


# ================================================================== 1. FLEXIBLE OPENING (open)

## The plans that commit food and time before they pay: picked only on a real read.
const COMMIT := ["brute", "spitter", "economy", "air", "timing"]


## (AIOptimal.tick, the Brood's) no read by DECIDE_BY: it keeps its common opening and waits for its scout's read
## instead of throwing the dice for a build blind. True = the blind pick is skipped.
static func skip_blind_pick(o) -> bool:
	if o.fac != "brood" or not on(o.ai, "open"):
		return false
	var st := _st(o.ai)
	if not st.has("blind_said"):
		st["blind_said"] = true
		o.say("no read yet at %s: keeps the common opening (Balanced) until its scout has seen the enemy" % o.ai._mmss())
	return true


## (AIOptimal.choose, the Brood's) a NORMAL read: a build is picked only with a real look at the enemy base (not the
## lean, not "no read yet"). Kept as it is otherwise.
## The extra switch: from _tick (once a second) while it plays a committing build: enemy raiders in its land or an
## AGGRESSIVE read since the pick turn it back to Balanced, once a game, even when this stage's switch is spent.
static func sharp_turn(ai) -> void:
	var o = ai.opt
	if o == null or not on(ai, "open"):
		return
	var st := _st(ai)
	if st.get("extra_used", false) or not String(o.current) in COMMIT:
		return
	var why := ""
	if ai.riders_about() and ai._rider_land_t > ai.game.clock - 20.0 and ai.game.clock < 480.0:
		why = "enemy riders in its land"
	elif float(st.get("raid_t", -999.0)) > ai.game.clock - 15.0 and float(st.get("raid_v", 0.0)) >= 150.0 and ai.game.clock < 480.0:
		why = "raiders at its grubs"
	elif ai.read == "rush" and ai.read_t > float(st.get("pick_t", -1.0)):
		why = "an aggressive read"
	if why == "":
		return
	st["extra_used"] = true
	var was: String = o.current
	if not ai.opt_switch("balanced"):
		return
	o.current = "balanced"
	o.picks.append([snappedf(ai.game.clock, 0.1), o.stage_of(ai.game.clock), "AGGRESSIVE", "balanced", "the read turned"])
	o.say("the read turned (%s): leaves %s for Balanced (its one extra switch)" % [why, o.plan_name(was)])


## (AIOptimal._go) a pick was made: its time (an aggressive read after it is a turn).
static func picked(o) -> void:
	if o.fac == "brood" and o.ai != null:
		_st(o.ai)["pick_t"] = o.game.clock


# ================================================================== 2. RAID RESPONSE (raid)

const RAID_CAP := 700.0           # a raid worth up to this, and under RAID_SHARE of its warriors at home, is a raid
const RAID_SHARE := 0.6
const SQUAD_K := 2.0              # the squad: worth this many times the raid (and a win on paper)
const SHORT_FOR := 12.0           # s: warriors first after a raid it could not answer in full
const FLEE_R := 4.5               # tiles: grubs this near a raider run to cover (when no squad is on it yet)
const SITE_R := 10.0              # tiles: the raided site (a rooted Rootmaw or turtle) is the nearest within this
const SITE_GAP := 30.0            # s between two raids counted at one site
const PICKET_N := 2
const PICKET_MAX := 2             # sites with a picket at most
const PICKET_FROM := 240.0        # (no picket before 4:00: the opening's warriors are its whole army)


## (_nb_defend, a new squad) the squad for a raid: the nearest creatures until they are worth SQUAD_K times the raid and
## win on paper; [] = not a raid (the old rules decide).
static func raid_squad(ai, q: Unit, avail: Array, group: Array, e: float, at: Vector2, at_mother: bool) -> Array:
	if not on(ai, "raid") or at_mother or group.is_empty():
		return []
	var mine_v: float = ai._value_of(avail)
	if e > RAID_CAP or (mine_v > 0.0 and e > mine_v * RAID_SHARE):
		_note_raid(ai, at, e, mine_v < e * SQUAD_K)
		return []
	var squad: Array = []
	var v := 0.0
	for u in avail:
		if BroodNew.is_father(u.kind) or u.kind == "hatchlings" and not group.any(func(f) -> bool: return (f as Unit).is_air()):
			continue
		squad.append(u)
		v += float(Game.unit_value(u))
		if v >= e * SQUAD_K and ai._fight_wins(squad, group):
			break
	var short: bool = v < e * SQUAD_K or not ai._fight_wins(squad, group)
	_note_raid(ai, at, e, short)
	if short and not ai._fight_wins(squad, group, 1.0):
		return []          # (it can't meet it: the old rules (the Sire, the fall-back to her side) decide)
	return squad


static func _note_raid(ai, at: Vector2, e: float, short: bool) -> void:
	var st := _st(ai)
	var g: Game = ai.game
	if g.clock - float(st.get("raid_t", -999.0)) > WARRIORS_FOR:
		st["raid_max"] = 0.0
	st["raid_t"] = g.clock
	st["raid_v"] = e
	st["raid_max"] = maxf(float(st.get("raid_max", 0.0)), minf(e, RAID_CAP))
	if short:
		st["short_t"] = g.clock
	# the site: the rooted Rootmaw or turtle nearest the raid
	var site: Unit = null
	for u in g.ai_units_near(ai.team, at, SITE_R * Defs.TILE):
		if u.team == ai.team and not u.dead and u.kind in [BroodNew.MAW, BroodNew.TURTLE] and BroodNew.rooted(u):
			if site == null or u.position.distance_to(at) < site.position.distance_to(at):
				site = u
	if site == null:
		return
	var hits: Dictionary = st.get("site_hits", {})
	var h: Array = hits.get(site, [0, -999.0])
	if g.clock - float(h[1]) > SITE_GAP:
		h = [int(h[0]) + 1, g.clock]
		hits[site] = h
		st["site_hits"] = hits
		if int(h[0]) == 2:
			ai.say("its %s at %d,%d was raided twice: a picket of %d warriors stays there" % [String(Defs.UNITS[site.kind]["name"]),
				int(site.position.x / Defs.TILE), int(site.position.y / Defs.TILE), PICKET_N])
	else:
		h[1] = g.clock
		hits[site] = h


## (_nb_lay) WARRIORS FIRST while raided: a raid in the last WARRIORS_FOR s and its warriors at home worth less than
## SQUAD_K times the biggest raid of those seconds (the Balanced Brood had its first Raptor at 5:05 in a traced game
## while the harass player's Raptors raided its Rootmaws from 3:20: the eggs went to grubs, her growth's savings kept).
## The Mother lays warriors before grubs and her growth's savings wait (as against riders).
const WARRIORS_FOR := 60.0


static func warriors_first(ai) -> bool:
	if not on(ai, "raid"):
		return false
	var st := _st(ai)
	var g: Game = ai.game
	if g.clock - float(st.get("raid_t", -999.0)) > WARRIORS_FOR:
		return false
	if g.clock - float(st.get("short_t", -999.0)) < SHORT_FOR:
		return true
	var home := 0.0
	for u in ai._nb_army_units():
		if not ai._wave.has(u) and u.kind != "hatchlings" and not has(ai, u):
			home += float(Game.unit_value(u))
	return home < float(st.get("raid_max", 0.0)) * SQUAD_K


## (stage 1, after the grubs' answer to riders) the grubs right at a raider that is not a rider (Raptors, Clock
## Soldiers, Musketeers...) run to cover while no warrior of its own is on that raider; the rest work on.
static func grubs_vs_raiders(ai, q: Unit) -> void:
	if not on(ai, "raid"):
		return
	var g: Game = ai.game
	var home: Vector2 = ai._qp(q)
	var raiders: Array = []
	for u in g.ai_units_near(ai.team, home, 40.0 * Defs.TILE):
		if g.hostile(u.team, ai.team) and not u.dead and not u.off_field and u.has_attack() and not u.is_worker() and not u.is_air() \
				and not ai.is_rider(u) and g.is_visible_to(ai.team, u.position):
			raiders.append(u)
	if raiders.is_empty() or ai._value_of(raiders) > RAID_CAP * 1.5:
		return          # (none, or an army: the alarm's pull-back answers an army)
	for r in raiders:
		var guarded := false
		for o in g.ai_units_near(ai.team, r.position, 3.0 * Defs.TILE):
			if o.team == ai.team and not o.dead and not o.is_worker() and o.has_attack() and not o._k_nb:
				guarded = true
				break
		if guarded:
			continue
		var safe: Vector2 = ai._nb_safe_for_grubs(q, r.position)
		for u in g.ai_units_near(ai.team, r.position, FLEE_R * Defs.TILE):
			if u.team != ai.team or u.dead or u.kind != "grub" or u == ai._scout or u.order == "nb_morph" or u.has_meta("ai_gate"):
				continue
			if ai._pulled.has(u) and u.order == "move":
				continue
			if u.position.distance_to(safe) < 3.0 * Defs.TILE:
				continue
			ai._pulled[u] = [u.home_mine, g.clock]
			u.auto_work = false
			u.cmd_move(safe)


## (_nb_army) the pickets: PICKET_N warriors posted at each site raided twice (PICKET_MAX sites); they stay out of the
## waves and the squads. Returns the army without them.
static func pickets(ai, q: Unit, army: Array) -> Array:
	if not on(ai, "raid"):
		return army
	var st := _st(ai)
	var g: Game = ai.game
	var posts: Dictionary = st.get("pickets", {})        # site -> [units]
	for s in posts.keys():
		if not is_instance_valid(s) or (s as Unit).dead:
			for u in posts[s]:
				if is_instance_valid(u) and not u.dead:
					u.cmd_move(ai._qp(q))
			posts.erase(s)
	if g.clock >= PICKET_FROM:
		var hits: Dictionary = st.get("site_hits", {})
		for s in hits.keys():
			if not is_instance_valid(s) or (s as Unit).dead:
				hits.erase(s)
				continue
			if int(hits[s][0]) >= 2 and not posts.has(s) and posts.size() < PICKET_MAX:
				posts[s] = []
	var held := {}
	for s in posts:
		var list: Array = (posts[s] as Array).filter(func(u) -> bool: return is_instance_valid(u) and not u.dead)
		var site: Unit = s
		while list.size() < PICKET_N:
			var best: Unit = null
			for u in army:
				if held.has(u) or list.has(u) or ai._wave.has(u) or ai._def.has(u) or u.moult_t >= 0.0 or u.kind != "raptor" and u.kind != "spitter":
					continue
				if best == null or u.position.distance_to(site.position) < best.position.distance_to(site.position):
					best = u
			if best == null:
				break
			list.append(best)
		posts[s] = list
		for u in list:
			held[u] = true
			if u.target == null and u.position.distance_to(site.position) > 4.0 * Defs.TILE:
				u.cmd_move(site.position + (ai._qp(q) - site.position).normalized() * 1.5 * Defs.TILE, true)
	st["pickets"] = posts
	return army.filter(func(u) -> bool: return not held.has(u))


# ================================================================== 3. GATHER BEFORE FIGHTING (gather)

const GATHER_WAIT := 60.0         # s at most a wave waits at the staging point for its big group on the way (was 25)
const WAY_SHARE := 0.25           # a group still on its way worth this share of the army's supply is worth the wait
const FRESH_SHARE := 0.3          # fresh creatures join a wave in a fight only as a group of this share of it


## (_nb_army) the longest a wave waits at the staging point: longer while a big group is still walking there.
static func gather_wait(ai, army: Array, home: Vector2) -> float:
	if not on(ai, "gather"):
		return 25.0
	var sup := 0
	var far := 0
	for u in army:
		sup += int(u.d["supply"])
		if u.position.distance_to(home) >= 9.0 * Defs.TILE and u.moult_t < 0.0:
			far += int(u.d["supply"])
	if far * 1.0 < sup * WAY_SHARE:
		return 25.0
	var st := _st(ai)
	if float(st.get("gw_said", -1.0)) != float(ai._gather_t) and ai.game.clock - float(ai._gather_t) >= 25.0:
		st["gw_said"] = float(ai._gather_t)
		ai.say("its wave waits for %d of %d supply still on the way to the staging point" % [far, sup])
	return GATHER_WAIT


## (_nb_join_fresh) may this fresh group join the wave now? Out of a fight any group of 6 supply goes; in a fight only a
## group worth FRESH_SHARE of the wave (a trickle into a full line is lost on the way).
static func fresh_ok(ai, fresh: Array) -> bool:
	if not on(ai, "gather"):
		return true
	var wave: Array = ai._wave
	if wave.is_empty():
		return true
	var mid := Vector2.ZERO
	for u in wave:
		mid += (u as Unit).position
	mid /= wave.size()
	var g: Game = ai.game
	var ahead := 0.0
	for u in g.ai_units_near(ai.team, mid, 12.0 * Defs.TILE):
		if g.hostile(u.team, ai.team) and not u.dead and u.has_attack() and not u.is_worker() and g.is_visible_to(ai.team, u.position):
			ahead += float(Game.unit_value(u))
	if ahead <= 0.0:
		return true
	return ai._value_of(fresh) >= ai._value_of(wave) * FRESH_SHARE


# ================================================================== 4. HIT BACK (hitback)

const HB_MIN := 4                 # Raptors in the pack at least
const HB_MAX := 8
const HB_GUARD := 4               # Raptors left at home
const HB_GAP := 90.0              # s between two packs
const HB_FROM := 210.0            # (not before 3:30)
const HB_TIME := 60.0             # s out at most
const HB_OUTMATCH := 0.8
const HB_PREY := 9.0              # tiles: workers this near a pack member are bitten
const HB_GUARDED := 140.0         # armed enemies worth this much by a worker: it is left alone
const HB_GUARD_R := 6.0
const PUNISH_FROM := 300.0        # a weak army seen after 5:00 lets the wave go before the plan's time
const PUNISH_K := 0.5             # weak: the enemy army it saw lately under this share of its own


static func _armed_near(ai, p: Vector2, r: float) -> float:
	var g: Game = ai.game
	var v := 0.0
	for o in g.ai_units_near(ai.team, p, r):
		if g.hostile(o.team, ai.team) and not o.dead and o.has_attack() and not o.is_worker() and g.is_visible_to(ai.team, o.position):
			v += float(Game.unit_value(o))
	return v


static func has(ai, u: Unit) -> bool:
	var hb: Dictionary = _st(ai).get("hb", {})
	return hb.has("units") and (hb["units"] as Array).has(u)


## The goal: the enemy's worker site it knows of farthest from where its army was last seen (its economy buildings and
## halls; an enemy Brood's rooted Rootmaws).
static func _goal(ai) -> Vector2:
	var g: Game = ai.game
	var foe: int = ai._foe()
	if foe < 0:
		return Vector2.INF
	var army_at: Vector2 = ai.alarm_at if ai._alarm_on() else (Vector2(g.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE
	var best := Vector2.INF
	var bd := -1.0
	for b in ai._foe_blds:
		if not is_instance_valid(b) or b.dead or not b.kind in ["farm", "powder_mill", "town_hall", "cog_press", "clocktower", "mainspring"]:
			continue
		var p: Vector2 = ai._foe_blds[b]
		if _armed_near(ai, p, HB_GUARD_R * Defs.TILE) >= HB_GUARDED:
			continue
		var d := p.distance_to(army_at) + (200.0 if b.kind in ["farm", "cog_press"] else 0.0)
		if d > bd:
			bd = d
			best = p
	for u in ai._foe_nb_seen:
		if not is_instance_valid(u) or u.dead or u.kind != BroodNew.MAW:
			continue
		var d2: float = u.position.distance_to(army_at) + 200.0
		if d2 > bd:
			bd = d2
			best = u.position
	return best


## The enemy's army seen away from its home (the alarm: an army out of its main) or small next to its own.
static func _weak(ai, mine_v: float) -> String:
	if ai._alarm_on() and ai.alarm_at != Vector2.ZERO:
		return "its army is out of its base"
	if ai.game.clock >= PUNISH_FROM and ai.seen_army > 0.0 and ai.seen_army < mine_v * PUNISH_K and ai.game.clock - ai.read_t < 60.0:
		return "its army is small"
	return ""


## (_nb_army, wave gate) a weak enemy army scouted: the wave may go before the plan's wave time.
static func punish_now(ai, army: Array) -> bool:
	if not on(ai, "hitback") or ai.game.clock < PUNISH_FROM:
		return false
	var mine_v: float = ai._value_of(army)
	var sup := 0
	for u in army:
		sup += int(u.d["supply"])
	if sup < 16 or ai.seen_army <= 0.0 or ai.seen_army >= mine_v * PUNISH_K or ai.game.clock - ai.read_t > 60.0:
		return false          # (a fresh look at its base only: the army it saw fades while nothing is seen)
	var st := _st(ai)
	if not st.get("punish_said", false):
		st["punish_said"] = true
		ai.say("its scouts saw a small enemy army (%d against its %d): its wave goes now" % [int(ai.seen_army), int(mine_v)])
	return true


## (_nb_army) the pack out, or a new one. Returns the army without the pack.
static func hitback_tick(ai, q: Unit, army: Array) -> Array:
	if not on(ai, "hitback"):
		return army
	var g: Game = ai.game
	var st := _st(ai)
	var hb: Dictionary = st.get("hb", {})
	if hb.has("units"):
		var pack: Array = (hb["units"] as Array).filter(func(u) -> bool: return is_instance_valid(u) and not u.dead)
		hb["units"] = pack
		if pack.is_empty():
			ai.say("its raiding pack is gone (killed %d)" % int(float(g.stats[ai.team]["value_killed"]) - float(hb["k0"])))
			st["hb"] = {}
			return army
		var mid := Vector2.ZERO
		for u in pack:
			mid += u.position
		mid /= pack.size()
		if not hb.get("home", false):
			var why := ""
			var away: bool = mid.distance_to(ai._qp(q)) > 26.0 * Defs.TILE      # (raiders at its home are the squads' work)
			if away and _armed_near(ai, mid, 9.0 * Defs.TILE) > ai._value_of(pack) * HB_OUTMATCH:
				why = "an army near"
			elif pack.size() * 2 <= int(hb["n0"]):
				why = "half the pack lost"
			elif g.clock - float(hb["t0"]) > HB_TIME:
				why = "out long enough"
			elif ai._nb_threat_big(q):
				why = "an attack at the Mother"
			if why != "":
				hb["home"] = true
				ai.say("its raiding pack comes home (%s; killed %d)" % [why, int(float(g.stats[ai.team]["value_killed"]) - float(hb["k0"]))])
				for u in pack:
					u.cmd_move(ai._qp(q))
		if hb.get("home", false):
			for u in pack.duplicate():
				if u.position.distance_to(ai._qp(q)) < 14.0 * Defs.TILE:
					pack.erase(u)
			hb["units"] = pack
			if pack.is_empty():
				st["hb"] = {}
		else:
			for u in pack:
				if u.target != null and is_instance_valid(u.target) and u.target is Unit and (u.target as Unit).is_worker():
					continue
				var best: Unit = null
				var bd := HB_PREY * Defs.TILE
				for o in g.ai_units_near(ai.team, u.position, HB_PREY * Defs.TILE):
					if g.hostile(o.team, ai.team) and not o.dead and o.is_worker() and g.is_visible_to(ai.team, o.position):
						var d: float = o.position.distance_to(u.position)
						if d < bd and _armed_near(ai, o.position, HB_GUARD_R * Defs.TILE) < HB_GUARDED:
							bd = d
							best = o
				if best != null:
					u.cmd_attack(best)
				elif u.order == "idle" or u.order == "attack" or (u.target != null and u.target is Building):
					u.cmd_move(hb["goal"])
		return army.filter(func(u) -> bool: return not pack.has(u))
	# a new pack?
	if g.clock < HB_FROM or ai._attacking or g.clock - float(st.get("hb_t", -999.0)) < HB_GAP or ai._nb_threat(q) != Vector2.INF:
		return army
	if ai._bvc() and ai.bvc_raid.has("units"):
		return army          # (the Raptor raid on the Winders is out already)
	var home_r: Array = army.filter(func(u: Unit) -> bool: return u.kind == "raptor" and u.moult_t < 0.0 and not ai._def.has(u) \
		and u.position.distance_to(ai._qp(q)) < 24.0 * Defs.TILE and (u.target == null or not is_instance_valid(u.target)))
	if home_r.size() < HB_MIN + HB_GUARD:
		return army
	var why := ""
	if g.clock - float(st.get("raid_t", -999.0)) < 40.0 and not ai._def_on():
		why = "it was raided"
	if why == "":
		why = _weak(ai, ai._value_of(army))
	if why == "":
		return army
	var goal := _goal(ai)
	if goal == Vector2.INF:
		return army
	if ai._alarm_on() and ai.alarm_at != Vector2.ZERO:
		var cp := Geometry2D.get_closest_point_to_segment(ai.alarm_at, ai._qp(q), goal)
		if cp.distance_to(ai.alarm_at) < 14.0 * Defs.TILE:
			return army          # (the enemy's army stands on the way, or by the goal)
	var pack := home_r.slice(0, mini(HB_MAX, home_r.size() - HB_GUARD))
	st["hb"] = {"units": pack, "t0": g.clock, "goal": goal, "n0": pack.size(), "k0": float(g.stats[ai.team]["value_killed"])}
	st["hb_t"] = g.clock
	for u in pack:
		u.cmd_move(goal)
	ai.say("hits back: %d Raptors raid the enemy's workers (%s; %d tiles out)" % [pack.size(), why, int(ai._qp(q).distance_to(goal) / Defs.TILE)])
	return army.filter(func(u) -> bool: return not pack.has(u))
