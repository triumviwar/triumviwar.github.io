class_name CwRework
extends RefCounted
## THE CLOCKWORK REWORK (job clockwork-rework, the owner 2026-12-09; docs/clockwork_rework.md). The Clockwork was the short
## faction: 5 researches (the Crown 9, the Brood 12 and spells) and three of its nine units lost to nearly everything at
## equal cost (the Springer, the Netter, the Brass Serpent). Four parts, each behind a measuring switch (match arguments
## after `--`, like every study switch; all ON by default):
##   cwrw:off         all four parts off (the game as before)
##   cwrwup:off       1. THE NEW RESEARCHES (5): TEMPERED SPRINGS (Light Works: Clock Soldiers swing 20% faster), MASTER
##                       KEYS (Clocktower: Winders wind and mend 50% faster), TIGHT WINDING (Heavy Works: the Spring
##                       Ballista reloads in 5 s, was 7), LONG ARMS (Heavy Works: the Pendulum's blades reach 80, was 62),
##                       HEAVY WEIGHTS (Clock Aviary: the Owl's bombs hit 35% harder and burst 25% wider). Off: the
##                       buttons are gone and the computer never queues them.
##   cwrwjobs:off     2. ONE JOB EACH for the weak units:
##                       the SPRINGER lands with a SPRING SHOCK (enemies on the ground round the spot it lands on are hurt
##                       and stunned a moment) and shoots harder for a few seconds after (TOP OF THE SPRING): the wall and
##                       cliff jumper that lands among the men behind a palisade. The computer jumps its Springers in at
##                       enemy clumps, behind walls and up cliffs first.
##                       the NETTER stops fast units cold: its net holds a FAST unit (riders, Raptors: base speed 85+) 7 s
##                       instead of 4, spreads onto a second enemy beside the first, and it picks fast units first.
##                       the BRASS SERPENT is a TANK: its coils take a share of every blow aimed at Clockwork machines
##                       standing beside its body (SOAK: 20% + 1.5% a gear, at most 45%), and take that share at 3/4.
##   owlbomber:off    3. THE TICKING OWL IS A SLOW BOMBER: no talons; it bombs buildings and TIGHT GROUPS of ground units
##                       only (3 or more enemies within its bomb's burst), its bomb hits harder and wider, and it is slower
##                       (44, was 56) and a little tougher (240, was 220). It still never hits flyers. Still made from a
##                       Swift (MORPH TO OWL).
## Everything here reads the switches through on() (read once and kept). No randomness: the same in every replay.

const NEW_RESEARCH := ["tempered_springs", "master_keys", "tight_winding", "long_arms", "heavy_weights"]

# ---- 2. the jobs
## The SPRINGER's SPRING SHOCK (where it lands from a JUMP): every enemy on the ground within `radius` px of its feet (to
## their edge) takes `damage` (x `vs_light` on a light unit) and is stunned `stun` s (the stars show: Unit.stun). Then TOP
## OF THE SPRING: for `top` s its screws do x`top_k`.
const LAND := {"radius": 60.0, "damage": 14.0, "vs_light": 1.3, "stun": 0.9, "top": 4.0, "top_k": 1.5}
## The computer's Springers jump IN (ai_jump): at the densest enemy group on the ground within `reach` px of a landing it
## can make (at least `min_n` enemies within LAND radius of the spot), preferring one behind an enemy wall or up a cliff
## (`walled_k` x its count); not when hurt (below `hp` of its health).
const AI_JUMP := {"min_n": 3, "walled_k": 1.6, "hp": 0.45, "look": 1.0}
## The NETTER: a FAST unit (its base speed `fast` px/s or more) is held `fast_time` s; the net spreads onto the nearest
## other enemy on the ground within `spread` px of the first (not one too big, nor caught already); it picks fast units
## first (danger x `fast_pick`).
const NET_JOB := {"fast": 85.0, "fast_time": 7.0, "spread": 48.0, "fast_pick": 1.8}
## The BRASS SERPENT's SOAK: a Clockwork ground machine within `reach` px of a Serpent's body (to the body's edge) has
## `base` + `per_gear` x the Serpent's gears (at most `max`) of every blow taken off it; the Serpent takes that share x
## `k` (the coils spread it), with its own armour.
const SOAK := {"reach": 30.0, "base": 0.2, "per_gear": 0.015, "max": 0.45, "k": 0.75}

# ---- 3. the bomber
## The OWL as a bomber: its numbers (in place of Defs.UNITS "ticking_owl" and Defs.OWL_BOMB where they differ). `group`:
## enemies on the ground within `unit_radius` px of a unit (that unit too) that make it worth a bomb.
const OWL := {"speed": 44.0, "hp": 240.0, "damage": 60.0, "radius": 40.0, "unit_damage": 26.0, "unit_radius": 46.0,
	"group": 3, "unit_range": 24.0}

# ---- 1. the new researches' numbers (their prices are in Defs.RESEARCH)
const UP := {"tempered_springs": 0.8, "master_keys": 1.5, "tight_winding": 5.0, "long_arms": 18.0, "long_arms_range": 14.0,
	"heavy_weights": 1.35, "heavy_weights_r": 1.25}

static var _sw := {}


## Is this part on? "up", "jobs", "owl" (or "" for the whole rework).
static func on(part := "") -> bool:
	if _sw.is_empty():
		var a := OS.get_cmdline_user_args()
		var all_off := a.has("cwrw:off")
		_sw = {"": not all_off, "up": not all_off and not a.has("cwrwup:off"), "jobs": not all_off and not a.has("cwrwjobs:off"),
			"owl": not all_off and not a.has("owlbomber:off")}
	return bool(_sw.get(part, true))


## Tests: force a part on or off for this run.
static func force(part: String, v: bool) -> void:
	on()
	_sw[part] = v


static func is_new(key: String) -> bool:
	return NEW_RESEARCH.has(key)


## A new research shown and allowed this match?
static func allowed(key: String) -> bool:
	return not is_new(key) or on("up")


# ------------------------------------------------------------------ 1. the researches on a unit (Game.apply_drills)

## On the unit's own copy of its stats: TEMPERED SPRINGS (the Clock Soldier's swing), TIGHT WINDING (the Ballista's
## reload), LONG ARMS (the Pendulum's reach), and the Owl as a bomber. Run on every new unit and when a drill is done.
static func apply(g: Game, u: Unit) -> void:
	if u.team < 0 or u.team >= g.players.size():
		return
	match u.kind:
		"clock_soldier":
			_own(u)
			var k := float(UP["tempered_springs"]) if g.has_tech(u.team, "tempered_springs") and on("up") else 1.0
			u.d["cooldown"] = float(Defs.UNITS["clock_soldier"]["cooldown"]) * k
		"ballista":
			_own(u)
			u.d["cooldown"] = float(UP["tight_winding"]) if g.has_tech(u.team, "tight_winding") and on("up") else float(Defs.UNITS["ballista"]["cooldown"])
		"pendulum":
			_own(u)
			var up := g.has_tech(u.team, "long_arms") and on("up")
			u.d["swing_reach"] = float(Defs.PENDULUM_SWING["reach"]) + (float(UP["long_arms"]) if up else 0.0)
			u.d["range"] = float(Defs.UNITS["pendulum"]["range"]) + (float(UP["long_arms_range"]) if up else 0.0)
		"ticking_owl":
			if not on("owl"):
				return
			_own(u)
			u.d["speed"] = float(OWL["speed"])
			u.speed = float(OWL["speed"])
			if not u.d.has("bomber"):
				u.d["bomber"] = true
				var frac: float = u.hp / maxf(u.max_hp, 1.0)
				u.d["hp"] = float(OWL["hp"])
				u.max_hp = float(OWL["hp"])
				u.hp = maxf(1.0, u.max_hp * frac)


static func _own(u: Unit) -> void:
	if is_same(u.d, Defs.UNITS[u.kind]):
		u.d = u.d.duplicate(true)       # (its own copy: Defs stay as they are)


## MASTER KEYS: how much faster this unit winds and mends (Unit._repair_step).
static func wind_k(u: Unit) -> float:
	if u.kind == "winder" and u.team >= 0 and on("up") and u.game.has_tech(u.team, "master_keys"):
		return float(UP["master_keys"])
	return 1.0


## The Pendulum's reach (px from its feet to the victim's edge): LONG ARMS adds to it.
static func pendulum_reach(u: Unit) -> float:
	return float(u.d.get("swing_reach", Defs.PENDULUM_SWING["reach"]))


# ------------------------------------------------------------------ 2a. the Springer's landing

## The Springer touches down from a JUMP (Springer.tick): the SPRING SHOCK and TOP OF THE SPRING.
static func springer_land(u: Unit) -> void:
	if not on("jobs") or u.dead:
		return
	var g := u.game
	var r := float(LAND["radius"])
	var n := 0
	for o in g.units_near(u.position, r + 40.0):
		if o == u or o.dead or o.off_field or o.is_air() or o.untouchable() or not g.hostile(o.team, u.team):
			continue
		if o.position.distance_to(u.position) - o.radius > r:
			continue
		var dmg := float(LAND["damage"]) * (float(LAND["vs_light"]) if o.has_tag("light") else 1.0)
		o.take_damage(dmg, u, "")
		if not o.dead and not Netter.too_big(o):
			o.stun(float(LAND["stun"]))
		n += 1
	u.set_meta("top_t", g.clock + float(LAND["top"]))
	g.stat_add(u.team, "cwrw_shocks", 1)
	g.stat_add(u.team, "cwrw_shocked", n)
	if u.visible and g.view_rect.has_point(u.position):
		g.area_mark("ring", u.team, u.position, Vector2.ZERO, r, 0.0, "brass")
		if n > 0:
			g.float_text(u.position + Vector2(0, -50), "SPRING SHOCK", Color(1.0, 0.85, 0.4))


## TOP OF THE SPRING: what its screws do now (x top_k for a few seconds after landing).
static func springer_shot_k(u: Unit) -> float:
	if not on("jobs") or not u.has_meta("top_t"):
		return 1.0
	return float(LAND["top_k"]) if u.game.clock < float(u.get_meta("top_t")) else 1.0


## The computer's Springer jumps IN: at the best enemy group on the ground it can land among (see AI_JUMP). A few times a
## second (Springer.ai_tick, after its jump away when hurt). Only what its side sees.
static func ai_jump(u: Unit) -> bool:
	if not on("jobs") or Springer.ready_problem(u) != "" or u.hp < u.max_hp * float(AI_JUMP["hp"]):
		return false
	if u.order == "move" or u.order == "hold" or u.aboard != null:
		return false        # (sent somewhere, or told to stand: the jump waits)
	var g := u.game
	var reach := float(Defs.SPRINGER_JUMP["range"])
	var r := float(LAND["radius"])
	var best := Vector2.INF
	var bs := 0.0
	var foes: Array = []
	for o in g.units_near(u.position, reach + r):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, u.team) or o.untouchable():
			continue
		if not g.side_sees(u.team, o.position):
			continue
		foes.append(o)
	if foes.size() < int(AI_JUMP["min_n"]):
		return false
	for o in foes:
		var c: Vector2 = o.position
		var n := 0
		for o2 in foes:
			if (o2 as Unit).position.distance_to(c) <= r * 0.8:
				n += 1
		if n < int(AI_JUMP["min_n"]):
			continue
		var s := float(n)
		var up := g.level_of(c) > g.level_of(u.position)
		if up or _wall_between(g, u.team, u.position, c):
			s *= float(AI_JUMP["walled_k"])
		if s > bs:
			bs = s
			best = c
	if best == Vector2.INF:
		return false
	var l := Springer.landing(u, best)
	if not l.has("at") or (l["at"] as Vector2).distance_to(best) > r * 0.8:
		return false
	Springer.start(u, l["at"])
	g.stat_add(u.team, "cwrw_ai_jumps", 1)
	return true


## Does an enemy wall or gate stand on the straight line from a to b (of side t's enemies)?
static func _wall_between(g: Game, t: int, a: Vector2, b: Vector2) -> bool:
	g._bw_refresh()
	var steps := maxi(2, int(a.distance_to(b) / 12.0))
	for i in g._bw_list.size():
		var bd: Building = g._bw_list[i]
		if bd.dead or bd.ghost or not g.hostile(bd.team, t):
			continue
		var r: Rect2 = g._bw_rect[i]
		for s in range(1, steps):
			if r.has_point(a.lerp(b, float(s) / float(steps))):
				return true
	return false


# ------------------------------------------------------------------ 2b. the Netter

static func is_fast(o: Unit) -> bool:
	return float(o.d.get("speed", 0.0)) >= float(NET_JOB["fast"]) and not o.is_worker()


## How long a net holds unit o (Netter.catch).
static func net_time(o: Unit) -> float:
	if on("jobs") and is_fast(o):
		return float(NET_JOB["fast_time"])
	return float(Defs.NET["time"])


## The Netter's pick: a fast unit is worth more (Netter.danger).
static func net_pick_k(o: Unit) -> float:
	return float(NET_JOB["fast_pick"]) if on("jobs") and is_fast(o) else 1.0


## The net spreads onto a second enemy beside the first (Netter.catch, after the first is caught): the nearest one on the
## ground within NET_JOB "spread" px that is not caught already nor too big. Null for none.
static func net_spread(o: Unit) -> Unit:
	if not on("jobs"):
		return null
	var g := o.game
	var best: Unit = null
	var bd := float(NET_JOB["spread"])
	for o2 in g.units_near(o.position, bd + 20.0):
		if o2 == o or o2.dead or o2.off_field or o2.is_air() or o2.team != o.team or o2.untouchable():
			continue
		if o2.net_t > 0.3 or Netter.too_big(o2) or o2.aboard != null:
			continue
		var dd: float = o2.position.distance_to(o.position) - o2.radius
		if dd < bd:
			bd = dd
			best = o2
	return best


# ------------------------------------------------------------------ 2c. the Serpent's soak

## A blow on Clockwork unit u (Unit.take_damage, before its armour): a Serpent of its side beside it takes its share.
## Returns what u itself still takes.
static func soak(u: Unit, amount: float, from: Entity, blow: String) -> float:
	if amount <= 0.0 or u._k_serp or u.is_air() or u.dead or u.is_worker() or not on("jobs"):
		return amount
	var g := u.game
	if from == null or not is_instance_valid(from) or not g.hostile(from.team, u.team):
		return amount           # (only an enemy's blow: no source, or friendly fire, is not soaked)
	if not g.has_meta("serpents"):
		return amount
	var best: Unit = null
	var bg := float(SOAK["reach"])
	for s in BrassSerpent.all(g):
		if s.team != u.team or s.dead or s.off_field:
			continue
		if u.position.distance_to(s.position) > BrassSerpent.body_len(s) + bg + 40.0:
			continue
		var gp := BrassSerpent.gap_to(s, u.position) - u.radius
		if gp < bg:
			bg = gp
			best = s
	if best == null:
		return amount
	var share := minf(float(SOAK["base"]) + float(SOAK["per_gear"]) * float(BrassSerpent.gears(best).size()), float(SOAK["max"]))
	var taken := amount * share
	g.stat_add(u.team, "cwrw_soaked", taken * float(SOAK["k"]))
	best.take_damage(taken * float(SOAK["k"]), from, blow)
	return amount - taken


# ------------------------------------------------------------------ 3. the Owl as a bomber

static func owl_bomber(u: Unit) -> bool:
	return u.kind == Defs.OWL and on("owl")


## How many enemies on the ground stand within the bomb's burst round unit o (o too).
static func group_at(g: Game, t: int, p: Vector2) -> int:
	var n := 0
	var r := float(OWL["unit_radius"])
	for o in g.units_near(p, r + 30.0):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, t) or o.untouchable():
			continue
		if o.position.distance_to(p) <= r + o.radius * 0.5:
			n += 1
	return n


## Is enemy unit e worth a bomb by itself (the Owl's own pick)? Only in a tight group.
static func owl_worth(u: Unit, e: Entity) -> bool:
	if not owl_bomber(u) or e == null or not is_instance_valid(e):
		return true
	if e is Building:
		return true
	if (e as Unit).is_air():
		return false
	return group_at(u.game, u.team, e.position) >= int(OWL["group"])


## The bomber's own pick (Unit._pick_target): the enemy building nearest it, or the unit in the tightest enemy group on the
## ground (3 or more in a burst), whichever is nearer counting a group as closer the bigger it is. Only what its side sees.
static func owl_pick(u: Unit, r: float) -> Entity:
	var g := u.game
	var best: Entity = null
	var bs := INF
	for o in g.units_near(u.position, r):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, u.team) or o.untouchable():
			continue
		if not g.side_sees(u.team, o.position):
			continue
		var n := group_at(g, u.team, o.position)
		if n < int(OWL["group"]):
			continue
		var s: float = o.position.distance_to(u.position) - 40.0 * float(n)
		if s < bs:
			bs = s
			best = o
	for b in g.buildings:
		if b.dead or not g.hostile(b.team, u.team) or b.edge_distance(u.position) > r:
			continue
		if not g.side_sees(u.team, b.center()):
			continue
		var s2: float = b.edge_distance(u.position) + (60.0 if b.kind == "wall" else 0.0)
		if s2 < bs:
			bs = s2
			best = b
	return best


## The bomb's numbers for this Owl: [damage on buildings, burst on buildings, damage on units, burst on units].
static func bomb_numbers(g: Game, t: int) -> Array:
	var ob: Dictionary = Defs.OWL_BOMB
	var dmg := float(ob["damage"])
	var rad := float(ob["radius"])
	var ud := float(ob["unit_damage"])
	var ur := float(ob["unit_radius"])
	if on("owl"):
		dmg = float(OWL["damage"])
		rad = float(OWL["radius"])
		ud = float(OWL["unit_damage"])
		ur = float(OWL["unit_radius"])
	if t >= 0 and t < g.players.size() and on("up") and g.has_tech(t, "heavy_weights"):
		dmg *= float(UP["heavy_weights"])
		ud *= float(UP["heavy_weights"])
		rad *= float(UP["heavy_weights_r"])
		ur *= float(UP["heavy_weights_r"])
	return [dmg, rad, ud, ur]


## The computer's Owl told to attack e (the Owl raids, scripts/ai_cw_builds_c.gd): a bomber is sent at a lone unit only as
## an attack-move to it (it bombs what is worth a bomb on the way); a building or a group as an attack.
static func ai_owl_attack(u: Unit, e: Entity) -> void:
	if owl_bomber(u) and e is Unit and not owl_worth(u, e):
		u.cmd_move(e.position, true)
		return
	u.cmd_attack(e)


## The new researches' stand-in icons (CwArt._ability_glyph; docs/art_style_inconsistency.md has their ChatGPT prompts).
const NEW_ICONS := ["research_tempered_springs", "research_master_keys", "research_tight_winding", "research_long_arms",
	"research_heavy_weights"]


# ------------------------------------------------------------------ the computer's new research (AI, every tech think)

## [research, at least this many of these kinds in its army (or workers for MASTER KEYS), the kinds, not before (s)]
const AI_WANT := [["long_arms", 2, ["pendulum"], 0.0], ["tight_winding", 2, ["ballista"], 0.0],
	["tempered_springs", 8, ["clock_soldier"], 300.0], ["heavy_weights", 2, ["ticking_owl"], 0.0],
	["master_keys", 18, ["winder"], 420.0]]


## The Clockwork computer (Normal and Hard) researches the new things it has use for: one wanted at a time, its cogs and
## Tension held back like the Escapement's (AI._research_keep, _research_cogs). After SHIELD WALL, HIGH LEAP and LONG
## CHAIN have had their say on the same think.
static func ai_research(ai) -> void:
	if not on("up") or ai.difficulty < 1:
		return
	var g: Game = ai.game
	var t: int = ai.team
	for w in AI_WANT:
		var key: String = w[0]
		if g.has_tech(t, key) or g.researching(t, key) or g.clock < float(w[3]):
			continue
		var n := 0
		for u in g.units:
			if u.team == t and not u.dead and (w[2] as Array).has(u.kind):
				n += 1
		if n < int(w[1]):
			continue
		var info: Dictionary = Defs.RESEARCH[key]
		if info.has("requires") and not g.has_tech(t, String(info["requires"])):
			continue
		var at := Defs.research_at(key)
		var site: Building = null
		for b in g.buildings:
			if b.team == t and not b.dead and b.built and b.kind == at and (g.research_problem(b, key) == "" or g.research_problem(b, key).begins_with("Not enough")):
				if site == null or b.queue.size() < site.queue.size():
					site = b
		if site == null:
			continue
		ai._research_keep = maxf(ai._research_keep, float(Defs.tension_cost(info)) + 10.0)
		ai._research_cogs(int(info["cost"]))
		if g.research_problem(site, key) == "":
			g.start_research(site, key)
			if g.mlog:
				g.mlog.add("%s researches %s (%d %s)" % [g.mlog.who(t), String(info["label"]), n, String(Defs.UNITS[w[2][0]]["name"])])
		return           # (one wanted at a time)


## The computer's Netters (AI._produce): with 4 or more fast enemies (riders, Raptors) seen lately it keeps up to
## NET_AI_CAP Netters whatever its Springers (its own cap otherwise): the Netter is the answer to them now.
const NET_AI_CAP := 4


static func ai_fast_seen(ai) -> int:
	var g: Game = ai.game
	if float(ai.get_meta("cwrw_fast_t", -99.0)) + 5.0 > g.clock:
		return int(ai.get_meta("cwrw_fast_n", 0))
	var n := 0
	for u in g.ai_units(ai.team):
		if g.hostile(u.team, ai.team) and not u.dead and not u.is_air() and is_fast(u) and u.has_attack() and g.side_sees(ai.team, u.position):
			n += 1
	var keep := int(ai.get_meta("cwrw_fast_n", 0)) if g.clock - float(ai.get_meta("cwrw_fast_seen", -999.0)) < 90.0 else 0
	if n > 0:
		ai.set_meta("cwrw_fast_seen", g.clock)
	ai.set_meta("cwrw_fast_n", maxi(n, keep))
	ai.set_meta("cwrw_fast_t", g.clock)
	return int(ai.get_meta("cwrw_fast_n"))


## [the Netter cap, whether the cap ignores the Springer count]
static func ai_netter_cap(ai, cap: int) -> Array:
	if not on("jobs") or ai_fast_seen(ai) < 4:
		return [cap, false]
	return [maxi(cap, NET_AI_CAP), true]


# ------------------------------------------------------------------ the computer: the army first when behind
## (the coordinator, from the owner's phone game 2026-12-09, Hard OPTIMAL Clockwork v Hard Brood Spitter timing on
## Hollowfen: from 8:00 its army never recovered while its cogs went into buildings: Regulators far ahead of supply, extra
## Regulators to join networks, 6+ Light Works, turrets; Tension banked unused.) Switch `cwrwarmy:off`.
## From ARMY["from"] s, with its army worth under ARMY["behind"] of the biggest enemy army its side has seen lately (that
## fades ARMY["fade"] a second, at least ARMY["min_seen"]), the Clockwork computer builds no Regulator while its supply
## room is ARMY["room"] or more, no Ratchet Turret, no Light Works past ARMY["works"], no second Heavy Works or Clock Aviary;
## halls, presses and Mainsprings still go up. And it makes a Pendulum more whenever its Tension and cogs allow.
const ARMY := {"from": 360.0, "behind": 0.75, "min_seen": 600.0, "fade": 1.0, "room": 14, "works": 3,
	"pend_tension": 150.0, "pend_cogs": 220}


static func army_on() -> bool:
	on()
	if not _sw.has("army"):
		_sw["army"] = bool(_sw[""]) and not OS.get_cmdline_user_args().has("cwrwarmy:off")
	return bool(_sw["army"])


## The biggest enemy army (value) the computer's side has seen lately, fading (looked at every 2 s).
static func ai_seen_army(ai) -> float:
	var g: Game = ai.game
	var last := float(ai.get_meta("cwrw_seen_t", -99.0))
	if g.clock - last < 2.0:
		return float(ai.get_meta("cwrw_seen", 0.0))
	var v := 0.0
	for u in g.ai_units(ai.team):
		if g.hostile(u.team, ai.team) and not u.dead and not u.is_worker() and u.has_attack() and g.side_sees(ai.team, u.position):
			v += float(g.unit_value(u))
	var old := maxf(0.0, float(ai.get_meta("cwrw_seen", 0.0)) - float(ARMY["fade"]) * (g.clock - last))
	ai.set_meta("cwrw_seen", maxf(v, old))
	ai.set_meta("cwrw_seen_t", g.clock)
	return float(ai.get_meta("cwrw_seen"))


## Is the Clockwork computer's army well under the enemy's?
static func army_behind(ai) -> bool:
	if not army_on() or ai.difficulty < 1 or ai.game.faction_of(ai.team) != "clockwork" or ai.game.clock < float(ARMY["from"]):
		return false
	var seen := ai_seen_army(ai)
	if seen < float(ARMY["min_seen"]):
		return false
	return float(ai.game.army_value(ai.team)) < seen * float(ARMY["behind"])


## AI._construct: should this building wait while the army is behind?
static func army_first_refuses(ai, kind: String) -> bool:
	if not army_behind(ai):
		return false
	var g: Game = ai.game
	var t: int = ai.team
	var why := ""
	match kind:
		Defs.CW_SUPPLY:
			if int(g.players[t]["cap"]) - g.supply_used(t) >= int(ARMY["room"]):
				why = "supply room"
		Defs.CW_TURRET:
			why = "turret"
		Defs.CW_WORKS:
			if ai._mine(Defs.CW_WORKS).size() >= int(ARMY["works"]):
				why = "works"
		Defs.CW_HEAVY, Defs.CW_AIR:
			if not ai._mine(kind).is_empty():
				why = "second"
	if why != "":
		g.stat_add(t, "cwrw_army_held", 1)
		return true
	return false


## AI._produce: one Pendulum more while behind, its Tension banked and the cogs there.
static func army_pendulum(ai, cap: int, pends: int) -> int:
	if not army_behind(ai):
		return cap
	if ai.game.tension(ai.team) >= float(ARMY["pend_tension"]) and ai._gold() >= int(ARMY["pend_cogs"]):
		return maxi(cap, pends + 1)
	return cap


# ------------------------------------------------------------------ the computer: a careful counter against the Brood
## (the coordinator, the owner's game 2026-12-09: after its defence killed 1,515 the Clockwork counter-attacked with 2,550
## against "the 463 it had seen alive lately", headed for the Brood Mother deep in her base, ran down off its gears, met
## the whole Brood army (2,160) and came home with 1,455 having killed 145.) Switch `cwrwcounter:off`. Against the Brood the
## COUNTER-PUSH (AICwArmy._counter_ok) also needs: worth COUNTER["peak_k"] times the biggest Brood army it has seen in the
## last COUNTER["peak_t"] s (the wave that just died was that army: the Brood hatches it again in under a minute), and a
## goal OUT of her base: a rooted Rootmaw or Mound Turtle seen at least COUNTER["away"] px from the Brood Mother (else the
## counter would walk into her nest). Without them it waits for the ordinary push rule (clearly ahead).
const COUNTER := {"peak_k": 1.25, "peak_t": 180.0, "away": 700.0}


static func counter_on() -> bool:
	on()
	if not _sw.has("counter"):
		_sw["counter"] = bool(_sw[""]) and not OS.get_cmdline_user_args().has("cwrwcounter:off")
	return bool(_sw["counter"])


## Every army think (AICwArmy._held_note): the biggest enemy army the push remembers, kept COUNTER["peak_t"] s.
static func note_peak(army) -> void:
	if not counter_on() or army.ai.push == null:
		return
	var g: Game = army.game
	var v: float = army.ai.push.foe_mem()
	var pk: float = float(army.get_meta("cwrw_peak", 0.0))
	if v >= pk or g.clock - float(army.get_meta("cwrw_peak_t", -999.0)) > float(COUNTER["peak_t"]):
		army.set_meta("cwrw_peak", v)
		army.set_meta("cwrw_peak_t", g.clock)


## AICwArmy._counter_ok against the Brood: should the counter wait? (and says why)
static func counter_waits(army, mine: float) -> bool:
	if not counter_on() or army.ai.push == null:
		return false
	var g: Game = army.game
	var peak: float = float(army.get_meta("cwrw_peak", 0.0))
	if mine < peak * float(COUNTER["peak_k"]):
		army.say("no counter: worth %d, the Brood's army was %d a moment ago and hatches again fast (it goes at %d)" % [int(mine), int(peak), int(peak * float(COUNTER["peak_k"]))], "cwrwpeak", 30.0)
		g.stat_add(army.ai.team, "cwrw_counter_held", 1)
		return true
	var mother: Vector2 = Vector2.INF
	for id in army.ai.push._brood_seen:
		var e: Dictionary = army.ai.push._brood_seen[id]
		if e["kind"] == "brood_mother":
			mother = e["p"]
	if mother == Vector2.INF:
		return false
	for id in army.ai.push._brood_seen:
		var e2: Dictionary = army.ai.push._brood_seen[id]
		if (e2["kind"] == "rootmaw" or e2["kind"] == "mound_turtle") and is_instance_valid(e2["u"]) and not e2["u"].dead \
				and (e2["p"] as Vector2).distance_to(mother) >= float(COUNTER["away"]):
			return false
	army.say("no counter: nothing of the Brood's seen outside her base, and her nest is no place for it", "cwrwnest", 30.0)
	g.stat_add(army.ai.team, "cwrw_counter_held", 1)
	return true
