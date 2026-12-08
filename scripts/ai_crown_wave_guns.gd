class_name AICrownWaveGuns
extends RefCounted
## THE WAVE WAITS FOR ITS GUNS, AND NEVER LEAVES THEM ALONE (job crown-wave-guns, docs/crown_wave_guns.md). The owner,
## 2026-12-04 10:07, watching Clockwork (HARD BALANCED) v Crown (HARD TIMING ATTACK) on Cinder Steps, 0.38.351: "Crown
## attempted an attack but they didn't wait for the cannons, they engaged with only infantry and got destroyed. The cannons
## arrived late and were by themselves and Clockwork didn't attack the cannons."
## The Crown computer's FIGHTING only (no unit, price or rule number changed); every part its own switch, `cwg:off` all:
##  keep  (`cwgkeep:off`) THE LINE KEEPS ITS GUNS in every matchup: crown-rule-cleanup cut the whole guns coach against the
##        Clockwork (AICrownRules.CUT "gunscoach"), but crown-micro-2's field line ("fieldline") forms the wave's line there
##        again, so the wave's shared order loop sent the line's guns on with an attack-move: limbered, rolling after the
##        men. Now the guns coach's rule 1 (AICrownGuns.keeps) is on against the Clockwork too.
##  set   (`cwgset:off`) THE GUNS SET IN TIME in every matchup (the guns coach's rule 2, AICrownGuns.line_tick), the same.
##  pace  (`cwgpace:off`) THE WAVE WALKS AT ITS GUNS' PACE in every matchup (the guns coach's rule 5, AICrownGuns.pace):
##        benched on Cinder Steps against Clock Soldiers, the line met them with its guns 400-900 px behind it, 0 of 9 set.
##  wait  (`cwgwait:off`) THE LINE WAITS FOR ITS GUNS: a formed line steps on only once its guns are at their spots behind
##        it (it stepped on as soon as the men stood formed, the guns still rolling far behind); while its guns are more
##        than LAG behind their spots and the enemy is near (within DANGER of the front rank, or closing within FAR), the
##        men fall back to the guns (the front rank laid GUN_BACK ahead of them) instead of standing out alone; and the halt
##        before the enemy's base walks on to it in line with its guns (it gave up after 4 s with no enemy in sight and the
##        wave walked on unformed: the owner's game, 8:25 halt, 8:34 met unformed, 0 of 2 guns set).
##  lone  (`cwglone:off`) NO GUN LEFT ALONE: the wave's strength counts its fighters, not its guns (two Field Cannons are 8
##        supply: the wave of guns alone "lived" and shelled the enemy's base; the owner's picture, 9:05-9:27); and a Crown
##        gun out in the field (OUT_R from its buildings) with no soldier of its own within LONE_R, an enemy near it, for
##        LONE_T s, limbers and goes back to its nearest men (MEN_R, 3 or more), or home, out of the wave.
## Design: docs/design_principles.md 1 (the computer plays the player's own tools well), 4 (battles that carry weight).

static var _args := OS.get_cmdline_user_args()


static func on(name: String) -> bool:
	return not _args.has("cwg:off") and not _args.has("cwg%s:off" % name)


# ------------------------------------------------------------------ the counters (result.json crown_ai "cwg")

static var _n := {}


static func count(team: int, k: String, by := 1) -> void:
	if not _n.has(team):
		_n[team] = {}
	_n[team][k] = int(_n[team].get(k, 0)) + by


static func counters(team: int) -> Dictionary:
	return {"cwg": (_n.get(team, {}) as Dictionary).duplicate()}


# ------------------------------------------------------------------ wait

const LAG := 150.0              # (px) the guns' middle this far behind their spots: they are not with the line
const DANGER := 620.0           # (px) an enemy known this near the front rank: the men fall back to the guns
const FAR := 950.0              # (px) ... or this near and coming on
const CLOSING := 15.0           # (px/s) coming on
const BACK_COOL := 8.0          # (s) between two falls back to the guns
const WAIT_MAX := 25.0          # (s) a line waits for its guns this long at most, then steps on as before


## How far (px) the line's guns are, on the middle, from their spots (0: none, or at them).
static func lag(ln) -> float:
	var s := 0.0
	var k := 0
	for u in ln._spot.keys():
		if ln._ok(u) and AICrownLine.is_gun(u) and u.tesla_mode == "packed":
			s += (u.position as Vector2).distance_to(ln._spot[u])
			k += 1
	return s / k if k > 0 else 0.0


## The middle of the line's guns (INF: none).
static func guns_mid(ln) -> Vector2:
	var c := Vector2.ZERO
	var k := 0
	for u in ln._spot.keys():
		if ln._ok(u) and AICrownLine.is_gun(u):
			c += u.position
			k += 1
	return c / k if k > 0 else Vector2.INF


## The enemy near the front rank: within DANGER, or within FAR and coming on.
static func danger(ln, foes: Array) -> bool:
	for o in foes:
		if not is_instance_valid(o) or o.dead:
			continue
		var p: Vector2 = ln._pos(o)
		var d: float = p.distance_to(ln._c)
		if d < DANGER:
			return true
		if d < FAR and (o.velocity as Vector2).dot((ln._c - p).normalized()) > CLOSING:
			return true
	return false


# ------------------------------------------------------------------ lone

const OUT_R := 900.0            # (px) a gun this far from every building of its own is out in the field
const LONE_R := 600.0           # (px) no armed soldier of its own (not a gun, not a worker) this near: alone
const NEAR_R := 900.0           # (px) an armed enemy soldier this near it, or ...
const BLD_R := 650.0            # (px) ... an enemy building this near: in reach of the enemy
const LONE_T := 4.0             # (s) alone this long: it goes back
const MEN_R := 1600.0           # (px) its men (MEN_N or more together) this near: it goes to them, else home
const MEN_N := 3
const SENT_COOL := 20.0         # (s) a gun sent back is left be this long


static func fighter(o: Unit) -> bool:
	return not o.dead and not o.off_field and not o.is_worker() and o.has_attack() and not AICrownLine.is_gun(o) \
		and o.kind != "powder_wagon" and o.aboard == null


## The wave's strength (AI._army: a wave under 6 supply is over): its fighters, not its guns.
static func wave_supply(list: Array) -> int:
	var n := 0
	for u in list:
		if is_instance_valid(u) and not u.dead and fighter(u):
			n += int(u.d["supply"])
	return n


## Every Crown army think (AICrown._army): a gun alone out in the field with the enemy near goes back to its men, or home.
static func lone_tick(ai) -> void:
	if not on("lone") or ai.difficulty < 1 or ai.peaceful:
		return
	var game: Game = ai.game
	var st: Dictionary = ai.get_meta("cwg_lone", {})
	if not ai.has_meta("cwg_lone"):
		ai.set_meta("cwg_lone", st)
	for u in game.ai_units(ai.team):
		if u.team != ai.team or u.dead or u.off_field or not AICrownLine.is_gun(u):
			continue
		if float((st.get("sent", {}) as Dictionary).get(u, -99.0)) > game.clock - SENT_COOL:
			continue
		if ai._home_dist(u.position) < OUT_R:
			(st.get("since", {}) as Dictionary).erase(u)
			continue
		var friends := false
		var foe := false
		for o in game.ai_units_near(ai.team, u.position, NEAR_R):
			if not fighter(o):
				continue
			if o.team == ai.team:
				if o.position.distance_to(u.position) < LONE_R:
					friends = true
					break
			elif game.hostile(o.team, ai.team) and game.is_visible_to(ai.team, o.position):
				foe = true
		if not friends and not foe:
			for b in game.ai_buildings(ai.team):
				if not b.dead and b.team >= 0 and game.hostile(b.team, ai.team) and b.center().distance_to(u.position) < BLD_R:
					foe = true
					break
		if not st.has("since"):
			st["since"] = {}
		var since: Dictionary = st["since"]
		if friends or not foe:
			since.erase(u)
			continue
		if not since.has(u):
			since[u] = game.clock
			continue
		if game.clock - float(since[u]) < LONE_T:
			continue
		since.erase(u)
		_send_back(ai, u, st)


static func _send_back(ai, u: Unit, st: Dictionary) -> void:
	var game: Game = ai.game
	# its men: the biggest group of its own soldiers within MEN_R (the wave's, else any)
	var best := Vector2.INF
	var bn := 0
	for o in game.ai_units_near(ai.team, u.position, MEN_R):
		if o.team != ai.team or not fighter(o):
			continue
		var k := 0
		var c := Vector2.ZERO
		for p in game.ai_units_near(ai.team, o.position, 300.0):
			if p.team == ai.team and fighter(p):
				k += 1
				c += p.position
		if k > bn:
			bn = k
			best = c / k
	var to: Vector2
	var where := "its men"
	if bn >= MEN_N:
		to = best
	else:
		to = ai._post_spot()
		where = "home"
		if to == Vector2.INF:
			return
	if not st.has("sent"):
		st["sent"] = {}
	st["sent"][u] = game.clock
	ai._wave_set.erase(u)
	if ai.ln != null and ai.ln._spot.has(u):
		ai.ln._spot.erase(u)
	u.siege_t = 0.0
	u.cmd_move(ai._home_spot(to) if where == "home" else to)
	count(ai.team, "lone_back")
	if game.mlog:
		game.mlog.add("%s's Field Cannon out alone by the enemy limbers and goes back to %s" % [game.mlog.who(ai.team), where] \
			if u.kind == "cannon" else "%s's Mortar out alone by the enemy limbers and goes back to %s" % [game.mlog.who(ai.team), where])
