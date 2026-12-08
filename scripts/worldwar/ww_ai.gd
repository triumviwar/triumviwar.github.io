class_name WWAI
extends RefCounted
## THE WORLD WAR's computer (docs/world_war_mode.md): a simple strategist for one side's turn on the world map. It gives
## its orders one at a time through the same calls a player uses (WWWar.build / recruit / move), so the page can show
## each march and stop when a player's army is attacked (FIGHT IT or AUTO-RESOLVE). Fought battles use the skirmish's
## own computers. Easy wants 1.6 times the enemy's strength before it attacks, Normal 1.25, Hard 1.05 (and Hard earns
## 10% more, Easy 10% less: WWRules.AI_INCOME).


## One order for the current side: {"kind": "build" | "recruit" | "move" | "done", ...the move's result}. "done" when
## the side has nothing more to do this turn.
static func step(w: WWWar) -> Dictionary:
	var f := w.current()
	var lvl := w.who(f)
	var margin := w.numf("AI_MARGIN", lvl, null, 1.25)
	var st: Dictionary = w.d.get("ai_turn", {})
	if int(st.get("s", -1)) != int(w.d["season"]) or String(st.get("f", "")) != f:
		st = {"s": int(w.d["season"]), "f": f, "phase": -1 if w.has_leaders(f) else 0, "done": [], "ldone": []}
		w.d["ai_turn"] = st
	# 0. (rules version 6) the Brood's Mother and Sires: hatch a missing Sire, lead or leave an army, grow, walk
	if int(st["phase"]) == -1:
		var lo := _leaders_one(w, f, st)
		if not lo.is_empty():
			return lo
		st["phase"] = 0
	# 1. an army big enough for its lands first, then buildings, then more soldiers with what is left
	if int(st["phase"]) == 0:
		var want := w.numf("AI_WANT_BASE") + w.numf("AI_WANT_REGION") * w.regions_of(f).size()
		var have := 0.0
		for a in w.armies_of(f):
			have += w.army_value(a)
		if have < want * w.numf("AI_BUILD_AT"):
			var r0 := _recruit_one(w, f, 120)
			if not r0.is_empty():
				return r0
		st["phase"] = 1
	if int(st["phase"]) == 1:
		var b := _build_one(w, f)
		if not b.is_empty():
			return b
		st["phase"] = 2
	if int(st["phase"]) == 2:
		var r := _recruit_one(w, f, -1)
		if not r.is_empty():
			return r
		st["phase"] = 3
	# 2. march: the biggest armies first, each once
	var armies: Array = w.armies_of(f).filter(func(a) -> bool: return not bool(a["moved"]) and not (st["done"] as Array).has(String(a["id"])))
	armies.sort_custom(func(a, b) -> bool: return w.army_value(a) > w.army_value(b))
	for a in armies:
		(st["done"] as Array).append(String(a["id"]))
		var to := _target(w, a, margin)
		if to != "":
			var res := w.move(String(a["id"]), to)
			# (MOVEMENT POINTS: an army that walked on through its own land may go on this season)
			if String(res.get("kind", "")) == "move" and not w.army(String(a["id"])).is_empty() and not bool(a["moved"]):
				(st["done"] as Array).erase(String(a["id"]))
			res["kind_move"] = res.get("kind", "")
			res["kind"] = "move"
			res["army"] = String(a["id"])
			res["to"] = to
			return res
	w.d.erase("ai_turn")
	return {"kind": "done"}


## Play the side's whole turn with every battle auto-resolved (the simulations, tests and computer-only wars).
static func play_turn(w: WWWar) -> void:
	for _i in 200:
		var r := step(w)
		if String(r.get("kind", "")) == "done":
			return
		if String(r.get("kind_move", "")) == "battle":
			w.resolve(r["battle"])


static func _threat(w: WWWar, rid: String, f: String) -> float:
	var t := 0.0
	for n in WWRules.neighbours(rid):
		for a in w.armies_at(n):
			if String(a["f"]) != f:
				t = maxf(t, float(w.army_value(a)) * (1.0 + w.numf("VET_STEP") * int(a["vet"])))
	return t


static func _defence_here(w: WWWar, rid: String, f: String) -> float:
	var D := 0.0
	for a in w.armies_at(rid, f):
		D += w.army_value(a) * (1.0 + w.numf("VET_STEP") * int(a["vet"]))
	D += w.region_guard(rid) if w.owner(rid) == f else 0.0
	return D * (w.numf("DEFEND_CAPITAL") if rid == w.capital(f) else w.numf("DEFEND"))


static func _frontier(w: WWWar, rid: String, f: String) -> bool:
	for n in WWRules.neighbours(rid):
		if w.owner(n) != f:
			return true
	return false


static func _build_one(w: WWWar, f: String) -> Dictionary:
	if w.settled():
		return _build_one4(w, f)
	var gold := w.gold(f)
	var reserve := 100
	var best := ""
	var best_b := ""
	var best_score := -1.0
	for rid in w.regions_of(f):
		if String(w.d["regions"][rid]["build"]) != "":
			continue
		var front := _frontier(w, rid, f)
		var pick := ""
		var score := float(WWRules.worth(rid))
		var unrest := float(w.d["regions"][rid]["unrest"])
		if unrest > 30.0:
			pick = {"crown": "church", "clockwork": "regulator", "brood": "nest"}[f]
			score += 4.0
		elif front and _threat(w, rid, f) > 0.0 and rid != w.capital(f):
			pick = WWRules.BUILDINGS[f][0]["id"]
			score += 3.0
		else:
			pick = {"crown": "market", "clockwork": "trade_post", "brood": "swamp"}[f]
			if f == "brood" and not ["temperate", "wet", "jungle"].has(WWRules.biome(rid)):
				pick = "nest"
			score += 1.0 + w.numf("BIOME_INCOME", f, WWRules.biome(rid), 1.0)
		# a muster place near the front when the only one is far
		if pick != WWRules.BUILDINGS[f][0]["id"] and front and not _has_muster_near(w, f, rid):
			pick = WWRules.BUILDINGS[f][0]["id"]
			score += 2.0
		var cost := int(WWRules.building(f, pick)["cost"])
		if gold - cost < reserve or w.build_problem(rid, pick) != "":
			continue
		if score > best_score:
			best_score = score
			best = rid
			best_b = pick
	if best == "":
		return {}
	w.build(best, best_b)
	return {"kind": "build", "region": best, "build": best_b}


static func _has_muster_near(w: WWWar, f: String, rid: String) -> bool:
	if w.is_muster(rid, f):
		return true
	for n in WWRules.neighbours(rid):
		if w.is_muster(n, f):
			return true
	return false


static func _recruit_one(w: WWWar, f: String, keep_at := -1) -> Dictionary:
	if w.settled():
		return _recruit_one4(w, f, keep_at)
	var regs: Array = WWRules.REGIMENTS[f]
	# where: the muster place under the most threat, else the one nearest the enemy
	var best := ""
	var best_score := -INF
	for rid in w.regions_of(f):
		if not w.is_muster(rid, f):
			continue
		var s := _threat(w, rid, f) - _defence_here(w, rid, f) * 0.5
		if _frontier(w, rid, f):
			s += 300.0
		if rid == w.capital(f):
			s += 100.0
		if s > best_score:
			best_score = s
			best = rid
	if best == "":
		return {}
	# the mix: mostly the first regiment, a second and third kind in turn
	var mates := w.armies_at(best, f)
	var have := {}
	if not mates.is_empty():
		have = mates[0]["units"]
	var pick := String(regs[0]["id"])
	var v0 := 0
	var v1 := 0
	var v2 := 0
	for k in have:
		var v := int(WWRules.UNIT_VALUE[k]) * int(have[k])
		if (regs[0]["units"] as Dictionary).has(k):
			v0 += v
		elif (regs[1]["units"] as Dictionary).has(k):
			v1 += v
		else:
			v2 += v
	if v1 < v0 * 0.35:
		pick = String(regs[1]["id"])
	elif v2 < v0 * 0.25:
		pick = String(regs[2]["id"])
	var keep := 150 if _threat(w, best, f) > _defence_here(w, best, f) else 350
	if keep_at >= 0:
		keep = keep_at
	var r := WWRules.regiment(f, pick)
	if w.gold(f) - WWRules.regiment_cost(r) < keep or w.recruit_problem(best, pick) != "":
		return {}
	w.recruit(best, pick)
	return {"kind": "recruit", "region": best, "regiment": pick}


## Where an army marches, or "" (it stays: guarding, or nothing worth the risk).
static func _target(w: WWWar, a: Dictionary, margin: float) -> String:
	var f := String(a["f"])
	var at := String(a["at"])
	var mine := float(w.army_value(a)) * (1.0 + w.numf("VET_STEP") * int(a["vet"]))
	if not w.heroes_with(String(a["id"])).is_empty():
		mine *= w.numf("HERO_BONUS")
	# a guard at home: the capital's army stays while an enemy next door could take it
	if at == w.capital(f):
		var th := _threat2(w, at, f)
		var without := _defence_here(w, at, f) - mine * w.numf("DEFEND_CAPITAL")
		if th > without * 0.9:
			# (only a part may go: the rest keeps the capital safe; WWWar.split leaves half)
			if mine > th * 2.2 and WWRules.units_count(a["units"]) >= 8:
				w.split(String(a["id"]))
			return ""
	# the climate hurts here: leave
	var hurt := w.numf("ATTRITION", f, w.biome_now(at), 0.0) > 0.0
	var best := ""
	var best_score := 0.5 if hurt else 0.0
	var ed := _enemy_dist(w, f)
	# THE MARCH ON A CAPITAL: a big army (AI_MARCH and more) later in the war heads for the nearest enemy capital
	var march := mine >= w.numf("AI_MARCH") and int(w.d["season"]) >= int(w.numf("AI_MARCH_FROM"))
	var cd := _capital_dist(w, f) if march else {}
	var linked := w.linked(f) if f == "clockwork" and w.link_on() else {}
	for m in w.moves_for(String(a["id"])):
		var to := String(m["to"])
		var own := w.owner(to)
		var bio := w.biome_now(to)
		var climate := w.numf("ATTRITION", f, bio, 0.0)
		var score := 0.0
		if own == f:
			# to a threatened region of its own, or to join a bigger army near the front
			var th := _threat(w, to, f) if to != w.capital(f) else _threat2(w, to, f)
			var dh := _defence_here(w, to, f)
			if th > dh:
				score = 2.0 + (4.0 if to == w.capital(f) else 0.0)
			elif hurt and climate == 0.0:
				score = 1.0
			elif not w.armies_at(to, f).is_empty() and WWRules.units_count(a["units"]) + WWRules.units_count(w.armies_at(to, f)[0]["units"]) <= w.numf("ARMY_CAP") \
					and (mine < 500.0 or _frontier(w, to, f)):
				score = 0.6 if mine < 500.0 else 1.1          # (armies gather into one big enough to take a capital)
			elif march and int(cd.get(to, 99)) < int(cd.get(at, 99)):
				score = 1.3          # (on toward the enemy capital)
			elif mine >= 1200.0 and int(ed.get(to, 99)) < int(ed.get(at, 99)):
				score = 0.9          # (a strong army marches toward the enemy)
			score -= climate * 6.0
		else:
			var b := {"att": String(a["id"]), "region": to, "att_f": f, "def_f": own,
				"defs": w.armies_at(to).filter(func(x) -> bool: return String(x["f"]) != f).map(func(x) -> String: return String(x["id"]))}
			var s := w.strengths(b)
			var need := margin * (w.numf("AI_CAPITAL_MARGIN") if own != "" and w.capital(own) == to else 1.0)
			if float(s["att"]) < float(s["def"]) * need:
				continue
			if f == "brood" and WWRules.biome(to) == "cold" and (b["defs"] as Array).is_empty():
				continue          # (nothing to win there: the cold land can't be held)
			score = float(WWRules.worth(to)) + (3.0 if WWRules.is_key(to) else 0.0)
			if own != "" and w.capital(own) == to:
				score += 20.0
			if not (b["defs"] as Array).is_empty():
				score += 1.5
			if own != "":
				score += 1.0
				var lead := _leader(w, f)
				var real := not w.rule_on("AI_LEADER_REAL") or w.land_worth(lead) > w.land_worth(f)
				if own == lead and real:
					score += w.numf("AI_LEADER")          # (the side with the most land is everyone's first enemy: anti-snowball)
				elif own != lead and lead != "" and real and w.land_worth(lead) >= w.numf("AI_TRUCE_GAP") * w.land_worth(own) \
						and w.capital(own) != to:
					score -= w.numf("AI_TRUCE")          # (THE COALITION: while one side runs ahead, the others leave each other be)
			score -= climate * 8.0
			# THE CLOCKWORK'S CHAIN (rules version 6): land joined to its chain by land, or that joins a cut-off piece
			if f == "clockwork" and w.link_on() and (own == "" or w.capital(own) != to):
				if not _joins(WWRules.land_nb(to), linked):
					score -= 2.5
				if WWRules.land_nb(to).any(func(n) -> bool: return w.owner(n) == f and not linked.has(n)):
					score += 2.0
			if march and int(cd.get(to, 99)) < int(cd.get(at, 99)):
				score += 2.0
			if bool(m["sea"]):
				score -= 1.5
			score -= w.numf("AI_FAR") * maxi(0, int(w.hops(f).get(to, 9)) - 3)          # (far lands cost upkeep and rise: stay near)
			# leaving the capital bare to an enemy next door: not worth it
			if at == w.capital(f) and _threat(w, at, f) > 0.0:
				score -= 2.0
		if score > best_score:
			best_score = score
			best = to
	return best


## Steps from every region to the nearest region an enemy side holds (its capital counts double: half the steps).
static func _enemy_dist(w: WWWar, f: String) -> Dictionary:
	var dist := {}
	var q: Array = []
	for rid in w.d["regions"]:
		var o := w.owner(rid)
		if o != "" and o != f and w.alive(o):
			dist[rid] = 0
			q.append(rid)
	while not q.is_empty():
		var r: String = q.pop_front()
		for n in WWRules.neighbours(r):
			if not dist.has(n):
				dist[n] = int(dist[r]) + 1
				q.append(n)
	return dist


## Steps from every region to the nearest capital of a side still in the war (not f's).
static func _capital_dist(w: WWWar, f: String) -> Dictionary:
	var dist := {}
	var q: Array = []
	for o in w.d["order"]:
		if o != f and w.alive(o):
			dist[w.capital(o)] = 0
			q.append(w.capital(o))
	while not q.is_empty():
		var r: String = q.pop_front()
		for n in WWRules.neighbours(r):
			if not dist.has(n):
				dist[n] = int(dist[r]) + 1
				q.append(n)
	return dist


## The strongest enemy force within two steps of a region (what could reach it in two seasons).
static func _threat2(w: WWWar, rid: String, f: String) -> float:
	var t := _threat(w, rid, f)
	for n in WWRules.neighbours(rid):
		t = maxf(t, _threat(w, n, f) * 0.9)
	return t


## The side (not f) holding the most worth of land.
static func _leader(w: WWWar, f: String) -> String:
	var best := ""
	for o in w.d["order"]:
		if o != f and w.alive(o) and (best == "" or w.land_worth(o) > w.land_worth(best)):
			best = o
	return best



# ------------------------------------------------------------------ the settlements (rules version 4)

## The kind of each side's chains for the computer: its economy, order, defence and first military chain.
const ECO := {"crown": ["farms", "market"], "clockwork": ["cog_press", "trade_post"], "brood": ["rootmaw"]}
const ORDER := {"crown": "church", "clockwork": "regulator", "brood": "egg_bed"}
const DEF := {"crown": "walls", "clockwork": "bastion", "brood": "mound_turtle"}
const MIL := {"crown": ["barracks", "stables", "foundry"], "clockwork": ["light_works", "heavy_works"], "brood": ["tyrant_sire", "venom_sire"]}
const SPECIAL := {"crown": "harbour", "clockwork": "mainspring", "brood": "mist_bed"}
## The army each side aims for (share of its worth by regiment): the computer raises what it lacks most.
const MIX := {"crown": {"foot": 0.5, "horse": 0.18, "guns": 0.2, "dragoons": 0.06, "mortars": 0.06},
	"clockwork": {"soldiers": 0.42, "springers": 0.15, "pendulums": 0.25, "netters": 0.06, "ballistas": 0.12},
	"brood": {"raptors": 0.36, "spitters": 0.28, "brutes": 0.16, "tyrants": 0.1, "venoms": 0.06, "storms": 0.04}}


## One construction: the best thing to build in any region of its own with nothing under way.
static func _build_one4(w: WWWar, f: String) -> Dictionary:
	var reserve := 100
	var best := ""
	var best_b := ""
	var best_score := 0.0
	var musters := 0
	for rid in w.regions_of(f):
		if w.is_muster(rid, f):
			musters += 1
	for rid in w.regions_of(f):
		var reg: Dictionary = w.d["regions"][rid]
		if not (reg.get("cons", {}) as Dictionary).is_empty():
			continue
		var front := _frontier(w, rid, f)
		var threat := _threat(w, rid, f)
		var unrest := float(reg["unrest"])
		var worth := float(WWRules.worth(rid))
		var full := (reg["slots"] as Array).size() >= WWBuild.slots_for(w.tier(rid))
		var cands := {}
		for e in ECO[f]:
			cands[e] = 1.0 + worth * 0.6 + w.numf("BIOME_INCOME", f, WWRules.biome(rid), 1.0) - (0.4 if e != ECO[f][0] else 0.0)
		cands[ORDER[f]] = 4.5 if unrest > 30.0 else (1.5 if unrest > 15.0 else 0.2)
		cands[DEF[f]] = 3.5 if (front and threat > 0.0 and rid != w.capital(f)) else (1.2 if front else 0.1)
		var mil: Array = MIL[f]
		for i in mil.size():
			var m := String(mil[i])
			var have := WWBuild.has(reg, m)
			var sc := 0.3
			if have > 0:
				sc = 1.6 if rid == w.capital(f) else 1.0          # (a building raised a tier raises more and a new kind)
				if int(w.d["season"]) >= 6 and have == 1 and (WWBuild.tier_of(f, m, 2).get("raise", []) as Array).size() > (WWBuild.tier_of(f, m, 1).get("raise", []) as Array).size():
					sc += 3.5          # (a military chain to tier 2 where it brings a new regiment, two a season)
			elif front and musters < 2 + w.regions_of(f).size() / 6 and i == 0:
				sc = 3.0          # (a place to raise soldiers near the front)
			cands[m] = sc
		cands[SPECIAL[f]] = 0.8
		if w.cut_off(rid):
			cands[SPECIAL[f]] = 5.0 + worth          # (a Mainspring joins a region cut off from the chain again)
		cands[WWBuild.main_id(f)] = (2.5 + worth) if full else 0.6 + worth * 0.3
		for b in cands:
			if w.build_problem(rid, b) != "":
				continue
			var cost := w.build_cost(rid, b)
			if w.gold(f) - cost < reserve:
				continue
			var score := float(cands[b]) - cost / 900.0
			# (a new slot filled costs a place: in a full-ish settlement prefer raising what stands)
			if WWBuild.has(reg, b) > 0:
				score += 0.3
			if score > best_score:
				best_score = score
				best = rid
				best_b = b
	if best == "":
		return {}
	w.build(best, best_b)
	return {"kind": "build", "region": best, "build": best_b}


static func _recruit_one4(w: WWWar, f: String, keep_at := -1) -> Dictionary:
	# what the side has, by regiment kind (its share of the army's worth)
	var have := {}
	var total := 1.0
	var unit_reg := {}
	for r in w.regiments(f):
		for k in r["units"]:
			unit_reg[k] = String(r["id"])
	for a in w.armies_of(f):
		for k in a["units"]:
			var v := float(WWRules.UNIT_VALUE.get(k, 0)) * int(a["units"][k])
			have[unit_reg.get(k, "")] = float(have.get(unit_reg.get(k, ""), 0.0)) + v
			total += v
	var best := ""
	var best_g := ""
	var best_score := -INF
	for rid in w.regions_of(f):
		if not w.is_muster(rid, f):
			continue
		var place := _threat(w, rid, f) - _defence_here(w, rid, f) * 0.5
		if _frontier(w, rid, f):
			place += 300.0
		if rid == w.capital(f):
			place += 100.0
		var keep := 150 if _threat(w, rid, f) > _defence_here(w, rid, f) else 350
		if keep_at >= 0:
			keep = keep_at
		for g in w.raises_at(rid, f):
			if w.recruit_problem(rid, g) != "" or w.gold(f) - w.recruit_cost(rid, g) < keep:
				continue
			var lack := float(MIX[f].get(g, 0.05)) - float(have.get(g, 0.0)) / total
			var score := place / 400.0 + lack * 10.0
			if score > best_score:
				best_score = score
				best = rid
				best_g = g
	if best == "":
		return {}
	w.recruit(best, best_g)
	return {"kind": "recruit", "region": best, "regiment": best_g}



static func _joins(regions: Array, linked: Dictionary) -> bool:
	for n in regions:
		if linked.has(n):
			return true
	return false


# ------------------------------------------------------------------ the Brood's leaders (rules version 6)

## A Sire leads the Brood's biggest army on a frontier once it is worth LEAD_AT (from season LEAD_FROM), and leaves it
## when it falls under LEAD_LEAVE (lower, so it does not flip every season).
const LEAD_AT := 1500
const LEAD_LEAVE := 900
const LEAD_FROM := 8
## Its Rootmaws come first: it grows a leader only from GROW_FROM with GROW_SPARE gold left over, and hatches the Storm
## Sire from STORM_FROM with STORM_SPARE left over (measured: growing early starved its economy against the Clockwork).
const GROW_FROM := 10
const GROW_SPARE := 800
const STORM_FROM := 14
const STORM_SPARE := 1000


## One order for the Brood's Mother and Sires, or {}: a missing Sire hatched at the Mother, a Sire leaving an army back
## home, a Sire leading the big march, a Sire grown, a free Sire walked to where the Brood gathers its armies.
static func _leaders_one(w: WWWar, f: String, st: Dictionary) -> Dictionary:
	var season := int(w.d["season"])
	# a missing Sire (killed, or the Storm Sire later on)
	for kind in ["tyrant", "venom", "storm"]:
		var want_gold := WWBuild.LEADER_HATCH + (STORM_SPARE if kind == "storm" else 150)
		if kind == "storm" and season < STORM_FROM:
			continue
		if w.hatch_leader_problem(kind) == "" and w.gold(f) >= want_gold:
			var nl := w.hatch_leader(kind)
			return {"kind": "leader", "what": "hatch", "leader": String(nl["id"])}
	var done: Array = st["ldone"]
	var big := 0
	for a in w.armies_of(f):
		big = maxi(big, w.army_value(a))
	for l in w.leaders_of(f):
		var lid := String(l["id"])
		if done.has(lid):
			continue
		done.append(lid)
		var aid := String(l.get("army", ""))
		# leading: it comes home when its army is no longer the big march
		if aid != "":
			var a := w.army(aid)
			if not a.is_empty() and w.army_value(a) < LEAD_LEAVE and w.unlead_problem(lid) == "":
				w.unlead(lid)
				return {"kind": "leader", "what": "unlead", "leader": lid}
			continue
		if String(l["kind"]) == "mother":
			if season >= GROW_FROM and w.leader_grow_problem(lid) == "" and w.gold(f) >= w.leader_grow_cost(lid) + GROW_SPARE:
				w.leader_grow(lid)
				return {"kind": "leader", "what": "grow", "leader": lid}
			continue
		# THE OWNER'S OPTION: a Sire leads the big march (only while another fighting Sire stays free to hatch)
		if season >= LEAD_FROM and w.leaders_leading_any(f).is_empty() and _frontier(w, String(l["at"]), f):
			var others: Array = w.leaders_of(f).filter(func(x) -> bool: return String(x["id"]) != lid and String(x["kind"]) != "mother" and String(x.get("army", "")) == "")
			for a in w.armies_at(String(l["at"]), f):
				if w.army_value(a) >= LEAD_AT and w.army_value(a) >= big and not others.is_empty() and w.lead_problem(lid, String(a["id"])) == "":
					w.lead(lid, String(a["id"]))
					return {"kind": "leader", "what": "lead", "leader": lid, "army": String(a["id"])}
		# grow: one more regiment a season and the new kinds
		if season >= GROW_FROM and w.leader_grow_problem(lid) == "" and w.gold(f) >= w.leader_grow_cost(lid) + GROW_SPARE:
			w.leader_grow(lid)
			return {"kind": "leader", "what": "grow", "leader": lid}
		# walk toward the front: a safe region of its own near the enemy, where its armies gather
		var to := _leader_spot(w, f, l)
		if to != "" and w.leader_move(lid, to):
			return {"kind": "leader", "what": "walk", "leader": lid, "to": to}
	return {}


## Where a free Sire walks this season ("" = it stays): the own region in its range (or where it stands) nearest the
## enemy that is safe (no enemy next door stronger than what holds it), more so where the Brood's armies stand.
static func _leader_spot(w: WWWar, f: String, l: Dictionary) -> String:
	var at := String(l["at"])
	var ed := _enemy_dist(w, f)
	var best := at
	var best_s := _spot_score(w, f, at, ed)
	for rid in w.leader_reach(String(l["id"])):
		var sc := _spot_score(w, f, rid, ed)
		if sc > best_s + 0.5:
			best_s = sc
			best = rid
	return "" if best == at else best


static func _spot_score(w: WWWar, f: String, rid: String, ed: Dictionary) -> float:
	var sc := -float(ed.get(rid, 9))
	if _threat(w, rid, f) > _defence_here(w, rid, f) * 0.9:
		sc -= 10.0          # (a Sire left alone where the enemy is stronger is killed)
	for a in w.armies_at(rid, f):
		sc += minf(3.0, w.army_value(a) / 800.0)
	if rid == w.capital(f):
		sc += 0.5
	return sc
