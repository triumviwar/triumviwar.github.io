class_name AIFloat
extends RefCounted
## MONEY LEFT IN THE BANK (job ai-float-posts, docs/ai_float_posts.md). The owner's replay of 2026-12-03 (Hard Brood
## Spitter timing v Hard Clockwork Owl raids, Hollowfen, 0.38.330): from 4:54 to 6:42 the Clockwork's bank climbed from 680
## to 2,220 cogs while it put "idle cogs into 1 Clock Soldier" every 15 s: its written opening waited on Tension for its
## Swifts, its one Light Works trained one soldier at a time, and nothing built a second Works or Regulators ahead.
## ONE SHARED SPEND RULE for every computer (Normal and up; Easy may float on purpose): once the money FREE of every saving
## its plan keeps (a hall, the next step of a written build, a heavy machine, the Mother's growth, a lure, a wall...) has
## stood over level(t) for FLOAT_T s, it spends it, in this order:
##   1. more units from every idle producer, its queue filled to QUEUE (what its army already fields, so the plan's mix
##      holds; the Crown's muskets only with powder for their shots);
##   2. another producer of its usual kind when every one is busy and the bank still grows (at most one going up at a
##      time, one every BUILD_GAP s, up to the cap);
##   3. supply ahead (a Cottage, Regulator or turtle's worth: the faction's own supply building) when within SUP_MARGIN.
## The Brood has no producers: its warriors are the Mother's eggs, laid as they come (AIBroodNew._nb_lay); its floats are
## spent on its own warriors when eggs are in the clutch (step 1) and on a Mound Turtle for room when it is short (step 3).
## MEASURING SWITCH `float:off`: the old behaviour (the counters still run).

static var on := not OS.get_cmdline_user_args().has("float:off")
const WkB := preload("res://scripts/ai_wr1000_clockwork_brood.gd")
const FLOAT_T := 12.0            # s the free money stands over the level before the rule acts
const QUEUE := 2                 # a producer's queue is filled to this
const BUILD_GAP := 45.0          # s between two new producers
const GROW_T := 30.0             # s over which "the bank still grows" is judged
const MATURE_N := 4             # the Brood: young matured a think at most while it floats
const SUP_MARGIN := 6            # supply: a supply building goes up within this (plus 2 a producer) of the cap
const PROD_CAP := {"barracks": 8, "foundry": 3, "movement_works": 8, "heavy_works": 2}
## Kinds never trained by this rule (a plan's own pieces: musicians, wagons, balloons, the big machines and their gears).
const SKIP := ["band", "fifer", "piper", "powder_wagon", "balloon", "great_winder", "gun_crewman", "horse", "brass_serpent"]


## The sensible bank for the game time: 400 at 4:00, 50 more a minute, at most 1,000 (a hall's price and a round of
## units). Before 3:00 nothing (the openings are written to the coin).
static func level(clock: float) -> int:
	if clock < 180.0:
		return 1 << 30
	return clampi(400 + int((clock - 240.0) / 60.0 * 50.0), 400, 1000)


static func _st(ai) -> Dictionary:
	if not ai.has_meta("ai_float"):
		ai.set_meta("ai_float", {"over": -1.0, "hist": [], "built_t": -999.0, "acts": 0, "units": 0, "built": 0, "supply": 0,
			"first": -1.0})
	return ai.get_meta("ai_float")


## What the plan keeps now: the money no one else may spend (a hall, a step, a machine, the Mother's growth...).
static func keep(ai) -> int:
	var k := 0
	var g = ai.game
	var hall_cost := int(Defs.BUILDINGS[ai._f()["hall"]]["cost"]) if ai._f().has("hall") and Defs.BUILDINGS.has(ai._f()["hall"]) else 400
	if ai._saving or ai._hall_reserve:
		k = maxi(k, hall_cost)
	if ai.has_method("_keeping") and not ai is AIBroodNew and ai._keeping():
		k = maxi(k, ai._hall_keep())
	k += maxi(0, int(ai._reserve))
	if "_hold" in ai:
		k += maxi(0, int(ai._hold))           # (the Clockwork's written build: the steps waiting have put their cogs by)
	if "bo_reserve" in ai and ai.has_method("bo_owns") and ai.bo_owns():
		k += maxi(0, int(ai.bo_reserve))      # (the Crown's written build: its next step)
	if "siege" in ai and ai.siege != null and ai.siege.has_method("gun_due"):
		k += maxi(0, int(ai.siege.gun_due()))
	if "xw" in ai and ai.xw != null and ai.xw.has_method("keep"):
		k += maxi(0, int(ai.xw.keep()))       # (a new hall's wall pieces)
	if ai is AIBroodNew:
		var q := BroodNew.queen(g, ai.team)
		k += maxi(0, int(ai._morph_keep))
		if q != null:
			k += maxi(0, ai._nb_growth_keep(q))
		if BroodNew.count_of(g, ai.team, BroodNew.FATHER) == 0:
			k += int(Defs.UNITS[BroodNew.FATHER]["cost"])
	return k


static func tick(ai) -> void:
	if ai == null or ai.game == null or ai.peaceful or ai.difficulty < 1 or ai.bench != null:
		return
	var g = ai.game
	if g.mission != null:
		return          # (campaign missions are tuned as they are)
	if ai is AIBroodNew and on and not WkB._moved.is_empty():
		WkB._release(ai)          # (a turtle moved for a Sire's nest is let go after its time: _sire_nest)
	var st := _st(ai)
	var bank := int(g.players[ai.team]["gold"])
	var hist: Array = st["hist"]
	hist.append([g.clock, bank])
	while hist.size() > 2 and g.clock - float(hist[0][0]) > GROW_T:
		hist.pop_front()
	var lvl := level(g.clock)
	var free := bank - keep(ai)
	if free <= lvl:
		st["over"] = -1.0
		return
	if float(st["over"]) < 0.0:
		st["over"] = g.clock
	if g.clock - float(st["over"]) < FLOAT_T or not on:
		return
	if float(st["first"]) < 0.0:
		st["first"] = g.clock
	st["acts"] = int(st["acts"]) + 1
	var floor_ := int(lvl * 0.6)          # (it spends down to this: the bank keeps a round's worth)
	if ai is AIBroodNew:
		_brood(ai, st, free, floor_)
		return
	var made := _fill(ai, st, free, floor_)
	free -= made
	var prods := _producers(ai)
	var basic: String = BASIC.get(g.faction_of(ai.team), "")
	var mains: Array = prods.filter(func(b) -> bool: return b.kind == basic)      # (the soldiers' buildings the rule fills)
	var busy: bool = not mains.is_empty() and mains.all(func(b) -> bool: return not (b.queue as Array).is_empty() or not b.built)
	var grows: bool = hist.size() >= 2 and bank > int(hist[0][1]) and g.clock - float(hist[0][0]) >= GROW_T * 0.8
	if busy and grows and free > floor_:
		_more_producers(ai, st, prods, free > 2 * lvl)
	_supply_ahead(ai, st, prods.size())
	if made > 0 and g.mlog and g.clock - float(st.get("said", -99.0)) > 30.0:
		st["said"] = g.clock
		g.mlog.add("%s float: %d free over a level of %d: %d into units from its producers" % [g.mlog.who(ai.team), free + made, lvl, made])


## The buildings that train its army (built or going up), not the halls.
static func _producers(ai) -> Array:
	var out: Array = []
	var g = ai.game
	var hall: String = ai._f().get("hall", "")
	for b in g.ai_buildings(ai.team):
		if b.team != ai.team or b.dead or b.ghost or b.kind == hall:
			continue
		var tr: Array = Defs.BUILDINGS[b.kind].get("trains", [])
		for k in tr:
			if not Defs.is_worker(String(k)) and not SKIP.has(String(k)) and Defs.UNITS.has(String(k)) and int(Defs.UNITS[String(k)].get("supply", 0)) > 0:
				out.append(b)
				break
	return out


## Step 1: every idle producer's queue filled to QUEUE with what the army already fields there (the most of), spending
## down to `floor_`. Returns the money spent.
static func _fill(ai, st: Dictionary, free: int, floor_: int) -> int:
	var g = ai.game
	var counts := {}
	for u in g.army(ai.team):
		counts[u.kind] = int(counts.get(u.kind, 0)) + 1
	var spent := 0
	var prods := _producers(ai).filter(func(b) -> bool: return b.built)
	prods.sort_custom(func(a, b) -> bool: return (a.queue as Array).size() < (b.queue as Array).size())
	for round_ in QUEUE:
		for b in prods:
			if (b.queue as Array).size() > round_:
				continue
			var k := _pick(ai, b, counts)
			if k == "":
				continue
			var price: Array = g.unit_price(ai.team, k)
			if free - spent - int(price[0]) < floor_:
				return spent
			if g.train(b, k) == "":
				spent += int(price[0])
				counts[k] = int(counts.get(k, 0)) + 1
				st["units"] = int(st["units"]) + 1
	return spent


## What this producer trains for the rule: of the kinds it may train now, the one the army has most of (the plan's own
## mix); none fielded yet: its cheapest soldier. "" = nothing (no powder for muskets, Tension short, a kind it never fields).
static func _pick(ai, b, counts: Dictionary) -> String:
	var g = ai.game
	var best := ""
	var bn := -1
	var cheap := ""
	var cc := 1 << 30
	for k0 in Defs.BUILDINGS[b.kind].get("trains", []):
		var k := String(k0)
		if Defs.is_worker(k) or SKIP.has(k) or not Defs.UNITS.has(k) or int(Defs.UNITS[k].get("supply", 0)) <= 0:
			continue
		if g.can_train(b, k) != "":
			continue
		var u: Dictionary = Defs.UNITS[k]
		if g.faction_of(ai.team) == "crown" and int(u.get("range", 0)) > 0 and not u.get("needs_horse", false) and ai._res2() < 20.0:
			continue          # (a musket man with no powder in the bank comes out with the bayonet only)
		var price: Array = g.unit_price(ai.team, k)
		if Defs.tension_cost(u) > 0:
			continue          # (the Clockwork's Tension is its plan's own (Swifts and Owls, Springers, the heavy machines): the
			                  # float is cogs, and the first measured round's Swifts from the Aviaries ate the Owl raids' Tension)
		if int(price[1]) > 0 and Defs.tension_cost(u) <= 0 and g.faction_of(ai.team) != "clockwork" and ai._res2() < float(price[1]):
			continue
		var n := int(counts.get(k, 0))
		if n > bn:
			bn = n
			best = k
		if int(price[0]) < cc:
			cc = int(price[0])
			cheap = k
	return best if bn > 0 else cheap


## Step 2: another producer when every one is busy and the bank still grows: the faction's own soldiers' building (the
## Crown's Barracks, the Clockwork's Light Works: what the float is spent on), or for the Clockwork short of Tension with
## a Clocktower that has no Mainspring yet, a Mainspring (its cogs pile up because its plan waits on Tension: the owner's
## replay, "waits on Tension with 1,093 cogs free").
const BASIC := {"crown": "barracks", "clockwork": "movement_works"}


static func _more_producers(ai, st: Dictionary, prods: Array, rich := false) -> void:
	var g = ai.game
	# (rich: over twice the level, two may go up at once, one every BUILD_GAP / 2 s: one Light Works trains a Clock
	# Soldier in 15 s, 280 cogs a minute, against an income of 1,000 and more)
	if g.clock - float(st["built_t"]) < (BUILD_GAP * 0.5 if rich else BUILD_GAP):
		return
	var going := 0
	for b in prods:
		if not b.built:
			going += 1
	if going >= (2 if rich else 1):
		return          # (one going up already; two when rich)
	var fac: String = g.faction_of(ai.team)
	if fac == "clockwork" and g.tension(ai.team) < 150.0 and g.econ_count(ai.team, "mainspring") < g.econ_limit(ai.team, "mainspring") \
			and not ai._busy_building("mainspring"):
		st["built_t"] = g.clock
		ai._construct("mainspring")
		st["built"] = int(st["built"]) + 1
		if g.mlog:
			g.mlog.add("%s float: cogs pile up while Tension is short: a Mainspring" % g.mlog.who(ai.team))
		return
	var kind: String = BASIC.get(fac, "")
	var most := 0
	for b in prods:
		if b.kind == kind:
			most += 1
	if kind == "" or most == 0 or most >= int(PROD_CAP.get(kind, 6)):
		return
	if g.supply_used(ai.team) >= g.max_supply(ai.team) - 4:
		return          # (at the real cap more production would stand idle)
	st["built_t"] = g.clock
	ai._construct(kind)
	st["built"] = int(st["built"]) + 1
	if g.mlog:
		g.mlog.add("%s float: the bank keeps growing with every producer busy: another %s" % [g.mlog.who(ai.team), Defs.BUILDINGS[kind]["name"]])


## Step 3: supply ahead.
static func _supply_ahead(ai, st: Dictionary, nprod: int) -> void:
	var g = ai.game
	var cap: int = int(g.players[ai.team]["cap"])
	if cap >= g.max_supply(ai.team):
		return
	var sup: String = ai._sup()
	if sup == "" or not Defs.BUILDINGS.has(sup) or ai._busy_building(sup):
		return
	if cap - g.supply_used(ai.team) > SUP_MARGIN + 2 * nprod:
		return
	ai._construct(sup)
	st["supply"] = int(st["supply"]) + 1


## The Brood: its warriors are eggs (the Mother lays them as they come in AIBroodNew._nb_lay, the food kept for her growth,
## a lure, a morph). Over the level with eggs in the clutch, warriors from them; no eggs: nothing to make here (its own
## rules grow the Mother and the clutch).
static func _brood(ai, st: Dictionary, free: int, floor_: int) -> void:
	var g = ai.game
	var q := BroodNew.queen(g, ai.team)
	if q == null:
		return
	var spent := 0
	_sire_home(ai, st, q)
	_sire_nest(ai, st, q)
	for i in 4:
		if int(q.nb.get("eggs", 0)) <= 0:
			break
		var k: String = ai._nb_warrior(free - spent - floor_)
		if k == "" or BroodNew.lay_problem(g, q, k) != "":
			break
		var price: Array = g.unit_price(ai.team, k)
		if free - spent - int(price[0]) < floor_:
			break
		var before := int(g.players[ai.team]["gold"])
		if BroodNew.lay(g, q, k) != "":
			break
		var paid := before - int(g.players[ai.team]["gold"])
		spent += paid
		st["units"] = int(st["units"]) + 1
	# (egg-bound: no egg left, the food piles. The young at home MATURE (Defs.NB "mature": a Raptor to a Tyrant Challenger...),
	# past the computer's own half-and-half cap (AIBroodNew._nb_mature): MATURE_N a think, the spoils it keeps kept)
	var used: int = g.supply_used(ai.team)
	var keep_sp: float = ai._nb_spoils_keep(q)
	var n := 0
	for yk in Defs.NB["mature"]:
		var mk := String(Defs.NB["mature"][yk])
		if BroodNew.stage(q) < BroodNew.unit_stage(mk):
			continue
		if yk == "hatchlings" and ai.seen_air > 0:
			continue          # (against flyers the Hatchlings stay young: AIBroodNew._nb_mature keeps half)
		for u in ai._nb_mine(String(yk)):
			if n >= MATURE_N:
				break
			if u.moult_t >= 0.0 or (u.target != null and is_instance_valid(u.target)) or ai.in_wave(u) \
					or u.position.distance_to(q.position) > 22.0 * Defs.TILE:
				continue
			var p: Array = BroodMature.price(g, ai.team, u.kind)
			if free - spent - int(p[0]) < floor_ or ai._spoils() - float(p[1]) < keep_sp:
				continue
			if BroodMature.problem(u, used) != "":
				continue
			var before := int(g.players[ai.team]["gold"])
			BroodMature.start(u)
			spent += maxi(0, before - int(g.players[ai.team]["gold"]))
			used = g.supply_used(ai.team)
			keep_sp = ai._nb_spoils_keep(q)
			n += 1
			st["units"] = int(st["units"]) + 1
	# (still over with her clutch empty: what makes more eggs, her own and not a Sire's (a Sire researching fathers no
	# eggs): her next stage (more eggs, laid faster) out of the plan's time, else a research of hers)
	if int(q.nb.get("eggs", 0)) <= 0 and n == 0 and ai._nb_threat(q) == Vector2.INF and not BroodResearch.busy(q) \
			and BroodNew.count_of(g, ai.team, BroodNew.FATHER) > 0:
		var sts: Array = Defs.NB["stages"]
		var stg := BroodNew.stage(q)
		if stg < sts.size() - 1 and BroodNew.grow_problem(g, q) == "" and free - spent - int(sts[stg + 1]["cost"]) >= floor_ \
				and ai._spoils() >= float(sts[stg + 1].get("cost2", 0)):
			if BroodNew.grow(g, q) == "":
				spent += int(sts[stg + 1]["cost"])
				st["built"] = int(st["built"]) + 1
				if g.mlog:
					g.mlog.add("%s float: her clutch empty and food piling up: the Mother grows to stage %d" % [g.mlog.who(ai.team), stg + 2])
		elif float(q.nb.get("grow_t", 0.0)) <= 0.0:
			var best := ""
			var bc := 1 << 30
			for key in BroodResearch.keys_at(BroodNew.QUEEN):
				var c := int(Defs.RESEARCH[key]["cost"])
				if c < bc and BroodResearch.problem(g, q, key) == "" and free - spent - c >= floor_:
					bc = c
					best = key
			if best != "" and BroodResearch.start(g, q, best) == "":
				spent += bc
				st["built"] = int(st["built"]) + 1
	if spent > 0 and g.mlog and g.clock - float(st.get("said", -99.0)) > 30.0:
		st["said"] = g.clock
		g.mlog.add("%s float: %d food free over a level of %d: %d into eggs, maturing and her growth" % [g.mlog.who(ai.team), free, level(g.clock), spent])


## EGGS WAITING ON A FATHER (found in the measured games: Brood mirror, Hollowfen, 12:30-15:00: 20 of 20 eggs in her clutch,
## 3,600 to 8,300 food, the supply at 100-140 of 200, and every egg refused "needs the Tyrant Sire rooted beside the Brood
## Mother": he had gone out with a wave). With her clutch at least SIRE_EGGS full, room under the supply cap and no father
## by her, a father out with the wave and not in a fight comes home (he roots by her by the computer's own rule,
## AIBroodNew._nb_one_father); at most one call a SIRE_GAP s.
const SIRE_EGGS := 6
const SIRE_GAP := 60.0


static func _sire_home(ai, st: Dictionary, q) -> void:
	var g = ai.game
	if int(q.nb.get("eggs", 0)) < SIRE_EGGS or g.supply_used(ai.team) >= g.max_supply(ai.team) - 6:
		return
	if g.clock - float(st.get("sire_t", -999.0)) < SIRE_GAP:
		return
	for fk in BroodNew.FATHERS:
		if BroodNew.father_near(g, ai.team, fk):
			return          # (a father by her: eggs of his line can be laid)
	for fk in BroodNew.FATHERS:
		var f = BroodNew.father(g, ai.team, fk)
		if f == null or f.dead or not ai._wave.has(f):
			continue
		if f.target != null and is_instance_valid(f.target) and not f.target.dead and f.position.distance_to(f.target.position) < 320.0:
			continue          # (in a fight: he finishes it)
		ai._wave.erase(f)
		f.cmd_move(q.position)
		st["sire_t"] = g.clock
		st["sires"] = int(st.get("sires", 0)) + 1
		if g.mlog:
			g.mlog.add("%s float: %d eggs wait for a father and %d food is banked: the %s leaves the wave to father them" % [
				g.mlog.who(ai.team), int(q.nb.get("eggs", 0)), int(g.players[ai.team]["gold"]), f.d["name"]])
		return


## A FATHER WITH NO NEST (found in the measured games: Brood mirror and Brood v Crown, 8:00-12:30: the Tyrant Sire uprooted
## and idle 7-10 tiles from the Mother for minutes, her clutch full, 2,000-8,700 food banked, every egg refused "needs the
## Tyrant Sire rooted beside the Brood Mother"): every nest in his range was taken by the Mound Turtles rooted round her for
## supply (the fault wr1000-clockwork-brood found against the Clockwork, its `wkbsire` left off). While the food piles up and
## her eggs wait, its cure runs in every matchup: after WkB.SIRE_WAIT s with no nest, the supply turtle nearest his best ring
## gets up and walks out a while, and he nests where it stood.
static func _sire_nest(ai, st: Dictionary, q) -> void:
	var g = ai.game
	if int(q.nb.get("eggs", 0)) < SIRE_EGGS or g.clock - float(st.get("nest_t", -99.0)) < 4.0:
		return
	st["nest_t"] = g.clock          # (a nest search is dear: one look every 4 s)
	for fk in BroodNew.FATHERS:
		var f = BroodNew.father(g, ai.team, fk)
		if f == null or f.dead or f.tesla_mode != "packed" or ai._wave.has(f) or ai._def.has(f) or f.target != null:
			continue
		if f.position.distance_to(q.position) > 14.0 * Defs.TILE or f.order == "nb_root" or BroodNew.father_near(g, ai.team, fk):
			continue
		if ai._nb_father_spot(q, f, f.kind) != null:
			continue          # (a nest is there: the computer's own rule roots him)
		var n0: int = WkB._moved.size()
		WkB.sire_room(ai, q, f, true)
		if WkB._moved.size() > n0:
			st["nests"] = int(st.get("nests", 0)) + 1
		return


## (the study tools, result.json "float_ai") what the rule did.
static func report(ai) -> Dictionary:
	if ai == null or not ai.has_meta("ai_float"):
		return {}
	var st: Dictionary = ai.get_meta("ai_float")
	return {"acts": st["acts"], "units": st["units"], "built": st["built"], "supply": st["supply"], "first": int(st["first"]),
		"sires": int(st.get("sires", 0)), "nests": int(st.get("nests", 0))}


# ------------------------------------------------------------------ the FLOAT COUNTER (tools/qa_match.gd)

const COUNT_AT := [500, 1000, 2000]


static func count_new() -> Dictionary:
	return {"s500": 0.0, "s1000": 0.0, "s2000": 0.0, "slvl": 0.0, "s1000nc": 0.0, "peak": 0, "peak_t": 0}


## Called every `dt` s: the seconds with the bank over 500 / 1,000 / 2,000, over level(t), over 1,000 while not at the
## supply cap ("s1000nc": units could be made), from 3:00; and its peak.
static func count_add(c: Dictionary, g, tm: int, dt: float) -> void:
	if g.clock < 180.0:
		return
	var bank := int(g.players[tm]["gold"])
	for x in COUNT_AT:
		if bank > x:
			c["s%d" % x] = float(c["s%d" % x]) + dt
	if bank > level(g.clock):
		c["slvl"] = float(c["slvl"]) + dt
	if bank > 1000 and g.supply_used(tm) < g.max_supply(tm) - 4:
		c["s1000nc"] = float(c.get("s1000nc", 0.0)) + dt      # (over 1,000 and not at the supply cap: units could be made)
	if bank > int(c["peak"]):
		c["peak"] = bank
		c["peak_t"] = int(g.clock)
