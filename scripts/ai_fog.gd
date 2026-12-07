class_name AIFog
extends RefCounted
## THE COMPUTERS PLAY BY THEIR OWN FOG OF WAR (job ai-fog-check, docs/ai_fog_audit.md; the owner 2026-12-06: "does the
## AI have map hacks?"). Before this the computer players read the whole of Game.units and Game.buildings: their waves
## went for the enemy's nearest Town Hall wherever it stood, seen or not; their raids, drops and hunts picked targets
## nobody on their side had looked at; many "is an enemy near" checks counted creatures hidden in the fog. Now every
## computer reads the world through three doors on Game:
##  - Game.ai_units(t) / Game.ai_units_near(t, p, r): its own and its allies' units, and other units only where its side
##    sees them NOW (a rooted Brood creature, which is a building on the ground, once seen stays known while rooted);
##  - Game.ai_buildings(t): its own and its allies' buildings, neutral ones, and enemy buildings its side has SEEN
##    (Building.seen_mask, kept for every player since this job; enemy sites never);
##  - AIFog.foe_center / foe_alive: where the enemy is, from what it knows (its known buildings, else its start).
## THE SWITCHES (match command line, like the other AI switches): `-- aifog:off` (or the older name `fogfair:off`) all of it (the old all-seeing
## computers); `fogunits:off` units only, `fogbuild:off` buildings only, `fogfoe:off` the direct reads (an enemy's
## centre, research, supply). In a campaign mission the computers keep the old reads (the missions were tuned with
## them) unless `fogfair:mission` is given.

static var _args: PackedStringArray = OS.get_cmdline_user_args()


## Is part `name` ("units", "build", "foe") on for this game?
static func on(g: Game, name: String) -> bool:
	if _args.has("aifog:off") or _args.has("fogfair:off") or _args.has("fog%s:off" % name):
		return false
	if g != null and g.mission != null and not (_args.has("fogfair:mission") or _args.has("aifog:mission")):
		return false
	return true


## Where team t believes its enemy `foe` is: the middle of the enemy buildings t has seen (the Brood: its Mother where
## last seen while rooted, or its rooted creatures), else the enemy's start (known to everyone from the map).
static func foe_center(g: Game, t: int, foe: int) -> Vector2:
	if not on(g, "foe"):
		return g.center_of_team(foe)
	var c := Vector2.ZERO
	var n := 0
	for b in g.ai_buildings(t):
		if b.team == foe and not b.dead and not b.ghost:
			c += b.center()
			n += 1
	if n == 0:
		for u in g.ai_units(t):
			if u.team == foe and not u.dead and u._k_nb and FogMemory.rooted_like(u):
				c += u.position
				n += 1
	return c / n if n > 0 else g.start_mid(foe)


## How big team t believes an enemy is (for picking whom to fight among several): the enemy units it sees now plus its
## known buildings. (Game.supply_used(foe) read the enemy's real supply through the fog.)
static func foe_size(g: Game, t: int, foe: int) -> int:
	if not on(g, "foe"):
		return g.supply_used(foe)
	var n := 0
	for u in g.ai_units(t):
		if u.team == foe and not u.dead:
			n += 1
	for b in g.ai_buildings(t):
		if b.team == foe and not b.dead:
			n += 2
	return n


## Enemy `foe`'s Brood Mother as team t may know her: the unit while t sees her (or she sits rooted where t saw her),
## else null (she is somewhere in the fog: use foe_queen_at for where to look).
static func foe_queen(g: Game, t: int, foe: int) -> Unit:
	var q: Unit = BroodNew.queen(g, foe)
	if q == null or not on(g, "foe"):
		return q
	return q if g.ai_sees_unit(t, q) else null


## Where team t believes enemy `foe`'s Brood Mother is: where she is while seen, else where it last saw her, else her
## start (the map's start spots are known to everyone).
static func foe_queen_at(g: Game, t: int, foe: int) -> Vector2:
	var q: Unit = BroodNew.queen(g, foe)
	if not on(g, "foe"):
		return q.position if q != null else g.start_mid(foe)
	if q != null and g.ai_sees_unit(t, q):
		return q.position
	var m: Dictionary = g.ai_queen_seen.get(t, {})
	if m.has(foe):
		return m[foe]
	return g.start_mid(foe)
