class_name WWWar
extends RefCounted
## ONE WORLD WAR (docs/world_war_mode.md): who holds which region, the armies, the treasuries, whose turn and season,
## and every rule that changes them (WWRules has the numbers). Nothing here draws or waits: the page (WWPage) shows
## it and asks, the computers (WWAI) give orders through the same calls a player does. Saved as plain JSON (d).

const DIR := "user://worldwar"

var d := {}                        # the whole war (saved as is)
var rng := RandomNumberGenerator.new()
var _hops := {}                    # faction -> {region: steps from its capital} (worked out once a war)


# ------------------------------------------------------------------ a new war, saving, loading

## setup = {"players": {faction: "you" | "easy" | "normal" | "hard" | "off"}, "win": kind, "heroes": bool, "seed": n,
## "keys": n, "seasons": n}. A side "off" is not in the war (its lands are free).
static func make(setup: Dictionary) -> WWWar:
	var w := WWWar.new()
	var seed := int(setup.get("seed", randi()))
	w.rng.seed = seed
	var players: Dictionary = setup.get("players", {"crown": "you", "clockwork": "normal", "brood": "normal"})
	var order: Array = WWRules.FACTIONS.filter(func(f: String) -> bool: return String(players.get(f, "off")) != "off")
	w.d = {"v": 1, "seed": seed, "season": 0, "order": order, "turn": 0, "next_id": 1, "winner": "", "log": [],
		"win": String(setup.get("win", "capitals")), "keys": int(setup.get("keys", WWRules.KEYS_NEEDED)),
		"seasons": int(setup.get("seasons", WWRules.SEASON_LIMIT)), "heroes_on": bool(setup.get("heroes", true)),
		"storms": -1, "event": "", "factions": {}, "regions": {}, "armies": {}, "heroes": {}, "name": String(setup.get("name", "")),
		"rv": int(setup.get("rv", WWRules.RULES_VERSION)), "tune": WWRules.parse_tune(setup.get("tune", {}))}
	for r in WWRules.region_list():
		var id := String(r["id"])
		d_region(w, id)
		if w.settled():
			WWBuild.init_region(w.d["regions"][id], id)
	for f in order:
		w.d["factions"][f] = {"who": String(players[f]), "gold": int(w.numf("START_GOLD")), "capital": WWRules.CAPITAL[f],
			"out": false, "income_last": 0, "upkeep_last": 0}
		var extra: Array = w.num("START_THIRD", f, null, []) if order.size() == 3 else []
		if order.size() == 2:
			for o in order:
				if o != f:
					extra = extra + (w.num("START_TWO", f, o, []) as Array)
		# (a tuning override adds a start region: "START.<sides>.<side>.<region>:1"; the simulations' tune=)
		for tk in w.d["tune"]:
			var tp := String(tk).split(".")
			if tp.size() == 4 and tp[0] == "START" and tp[1] == str(order.size()) and tp[2] == f and not extra.has(tp[3]):
				extra = extra + [tp[3]]
		for rid in WWRules.START[f] + extra:
			w.d["regions"][rid]["owner"] = f
			w.d["regions"][rid]["unrest"] = 0.0
			if w.settled():
				WWBuild.init_start(w.d["regions"][rid], rid, f, rid == WWRules.CAPITAL[f])
				# (stage 1b: some start regions stand with more built: START_KIT by the number of sides)
				var kit: Dictionary = w.num("START_KIT", str(order.size()), null, {})
				var items: Array = (kit.get(rid, []) as Array).duplicate()
				# (a tuning override names one: "KIT.<sides>.<region>.<chain>:<tier>")
				for tk in w.d["tune"]:
					var p := String(tk).split(".")
					if p.size() == 4 and p[0] == "KIT" and p[1] == str(order.size()) and p[2] == rid:
						items.append([p[3], int(w.d["tune"][tk])])
				for it in items:
					var reg: Dictionary = w.d["regions"][rid]
					if WWBuild.has(reg, String(it[0])) == 0 and (reg["slots"] as Array).size() < WWBuild.slots_for(w.tier(rid)):
						(reg["slots"] as Array).append({"b": String(it[0]), "t": int(it[1])})
		# (achievements: the regions each side started with, and whether it ever lost one: NOT ONE CAPITAL)
		if not w.d.has("home"):
			w.d["home"] = {}
			w.d["home_lost"] = {}
			w.d["fell_by"] = {}
		w.d["home"][f] = (WWRules.START[f] + extra).duplicate()
		var a := w.new_army(f, WWRules.CAPITAL[f], WWRules.START_ARMY[f].duplicate())
		a["mp"] = int(w.numf("MOVE_POINTS", null, null, 1.0))
		if w.d["heroes_on"]:
			for h in WWRules.HEROES.get(f, []):
				w.d["heroes"][String(h["id"])] = {"f": f, "army": String(a["id"]), "back": 0}
	# a side not in the war: its home lands stand as strong free countries (the free land round each start decides a
	# two-side war; this keeps one side from taking the absent one's whole homeland for nothing)
	for f in WWRules.FACTIONS:
		if not order.has(f) and order.size() >= 2:
			for rid in WWRules.START[f]:
				w.d["regions"][rid]["guard"] = int(float(w.d["regions"][rid]["guard"]) * w.numf("ABSENT_GUARD", f, null, 1.0))
	if w.d["name"] == "":
		w.d["name"] = "war_%d" % (Time.get_unix_time_from_system() as int)
	w.log_line(["The war begins: %s.", WWRules.season_name(0)])
	w.d["report"] = w.begin_turn()
	return w


static func d_region(w: WWWar, id: String) -> void:
	w.d["regions"][id] = {"owner": "", "build": "", "unrest": 0.0, "guard": WWRules.worth(id) * w.numf("FREE_GUARD") + w.numf("FREE_GUARD_BASE")}


static func path_of(name: String) -> String:
	return DIR + "/" + name + ".json"


func save(path := "") -> bool:
	if path == "":
		path = path_of(String(d["name"]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	d["rng"] = str(rng.state)          # (as text: a 64-bit number would lose its last digits as a JSON number)
	d["saved"] = Time.get_unix_time_from_system()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "", false))          # (the keys in their own order: the dice fall the same after a load)
	return true


static func load_from(path: String) -> WWWar:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	if not (v is Dictionary) or not (v as Dictionary).has("regions"):
		return null
	return from_dict(v)


static func from_dict(v: Dictionary) -> WWWar:
	var w := WWWar.new()
	w.d = v
	# (JSON gives every number back as a float: the counts are whole again)
	for a in w.d["armies"].values():
		for k in a["units"]:
			a["units"][k] = int(a["units"][k])
		a["vet"] = int(a.get("vet", 0))
		a["peak"] = int(a.get("peak", 0))
	for k in ["season", "turn", "next_id", "storms", "keys", "seasons", "seed"]:
		w.d[k] = int(w.d.get(k, 0))
	for fd in w.d["factions"].values():
		fd["gold"] = int(fd["gold"])
	for r in w.d["regions"].values():
		r["guard"] = int(r.get("guard", 0))
		if r.has("tier"):
			r["tier"] = int(r["tier"])
			for sl in r.get("slots", []):
				sl["t"] = int(sl["t"])
			var c: Dictionary = r.get("cons", {})
			if not c.is_empty():
				c["t"] = int(c["t"])
				c["left"] = int(c["left"])
			for k in r.get("raised", {}):
				r["raised"][k] = int(r["raised"][k])
	for a in w.d["armies"].values():
		if a.has("mp"):
			a["mp"] = int(a["mp"])
	w.rng.seed = int(w.d.get("seed", 0))
	if w.d.get("rng") is String:
		w.rng.state = (w.d["rng"] as String).to_int()
	return w


## Every saved war, newest first: [{"name", "path", "season", "order", "saved", "winner"}].
static func saved_wars() -> Array:
	var out: Array = []
	var da := DirAccess.open(DIR)
	if da == null:
		return out
	for fn in da.get_files():
		if not fn.ends_with(".json"):
			continue
		var w := load_from(DIR + "/" + fn)
		if w == null:
			continue
		out.append({"name": fn.get_basename(), "path": DIR + "/" + fn, "season": int(w.d["season"]), "order": w.d["order"],
			"saved": float(w.d.get("saved", 0)), "winner": String(w.d.get("winner", "")), "players": w.players()})
	out.sort_custom(func(a, b) -> bool: return float(a["saved"]) > float(b["saved"]))
	return out


static func delete_war(name: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_of(name)))


# ------------------------------------------------------------------ the rules' numbers (docs/world_war_tune.md)

## A rule's number for this war: a tuning override (d.tune, "NAME" or "NAME.a.b"), else the war's rules version (a war
## saved before the tuning plays on the old numbers: WWRules.V1), else WWRules' constant. a / b go into a dictionary
## rule (BIOME_INCOME.brood.temperate); dflt when it has no such entry.
func num(k: String, a: Variant = null, b: Variant = null, dflt: Variant = null) -> Variant:
	var t: Dictionary = d.get("tune", {})
	if a != null:
		var ka := k + "." + str(a)
		if b != null and t.has(ka + "." + str(b)):
			return t[ka + "." + str(b)]
		if b == null and t.has(ka):
			return t[ka]
	elif t.has(k):
		return t[k]
	var v: Variant = WWRules.value(k, int(d.get("rv", 1)))
	if a != null:
		v = (v as Dictionary).get(a, null) if v is Dictionary else null
		if b != null:
			v = (v as Dictionary).get(b, null) if v is Dictionary else null
	return dflt if v == null else v


func numf(k: String, a: Variant = null, b: Variant = null, dflt: Variant = 0.0) -> float:
	return float(num(k, a, b, dflt))


## A rule switch (WWRules: true / false; a tuning override 0 / 1).
func rule_on(k: String) -> bool:
	return bool(num(k, null, null, false))


## SETTLEMENTS (rules version 4, docs/world_war_revamp.md): building slots and chains, recruitment from buildings,
## movement points. A war of an older version keeps one building a region (WWRules.BUILDINGS) and one step a season.
func settled() -> bool:
	return rule_on("SETTLEMENTS")


## The regiments a side may raise in this war (more with the settlements: WWRules.REGIMENTS4).
func regiments(f: String) -> Array:
	return WWRules.REGIMENTS4.get(f, []) if settled() else WWRules.REGIMENTS.get(f, [])


## A region's settlement tier (1 in an old war).
func tier(rid: String) -> int:
	return int(d["regions"][rid].get("tier", 1))


## The DEFENCE a region's holder adds to its guard (not its armies): its worth x GUARD, its buildings (walls count
## less against an army with guns: SIEGE), its settlement's size, a capital's fading guard. Free land: its militia.
func region_guard(rid: String, siege := 0.0) -> float:
	var own := owner(rid)
	var reg: Dictionary = d["regions"][rid]
	if own == "":
		return float(reg["guard"])
	var g := float(WWRules.worth(rid) * numf("GUARD"))
	if settled():
		var walls := WWBuild.total(reg, own, "defence")
		g += walls * maxf(WWBuild.SIEGE_FLOOR, 1.0 - WWBuild.SIEGE_K * siege)
		g += float(WWBuild.TIER_DEFENCE[clampi(tier(rid), 0, 4)])
	else:
		g += float(WWRules.building(own, String(reg["build"])).get("defence", 0))
	if capital(own) == rid:
		g += capital_guard(own)
	return g


## The share of an army's worth in siege units (guns, Pendulums, Ballistas, Brutes).
func siege_share(a: Dictionary) -> float:
	var v := float(army_value(a))
	if v <= 0.0:
		return 0.0
	var s := 0.0
	for k in a["units"]:
		if WWBuild.SIEGE_UNITS.has(k):
			s += float(WWRules.UNIT_VALUE.get(k, 0)) * int(a["units"][k])
	return s / v


# ------------------------------------------------------------------ reading the war

func current() -> String:
	return String(d["order"][int(d["turn"])])


func who(f: String) -> String:
	return String(d["factions"].get(f, {}).get("who", "off"))


func is_human(f: String) -> bool:
	return who(f) == "you"


func players() -> Dictionary:
	var out := {}
	for f in d["order"]:
		out[f] = who(f)
	return out


func alive(f: String) -> bool:
	return d["factions"].has(f) and not bool(d["factions"][f]["out"])


func owner(rid: String) -> String:
	return String(d["regions"][rid]["owner"])


func gold(f: String) -> int:
	return int(d["factions"][f]["gold"])


func capital(f: String) -> String:
	return String(d["factions"][f]["capital"])


func regions_of(f: String) -> Array:
	var out: Array = []
	for rid in d["regions"]:
		if owner(rid) == f:
			out.append(rid)
	return out


func armies_at(rid: String, f := "") -> Array:
	var out: Array = []
	for a in d["armies"].values():
		if String(a["at"]) == rid and (f == "" or String(a["f"]) == f):
			out.append(a)
	return out


func armies_of(f: String) -> Array:
	return d["armies"].values().filter(func(a) -> bool: return String(a["f"]) == f)


func army(id: String) -> Dictionary:
	return d["armies"].get(id, {})


func heroes_with(aid: String) -> Array:
	var out: Array = []
	for hid in d["heroes"]:
		if String(d["heroes"][hid]["army"]) == aid:
			out.append(hid)
	return out


func has_hero(aid: String, hid: String) -> bool:
	return d["heroes"].has(hid) and String(d["heroes"][hid]["army"]) == aid


func army_value(a: Dictionary) -> int:
	return WWRules.units_value(a["units"])


## Steps from a side's capital to every region: a land step is 1, a sea lane SEA_HOP (overseas lands are far: their
## upkeep and unrest grow as far lands' do).
func hops(f: String) -> Dictionary:
	if not _hops.has(f):
		_hops[f] = _steps_from([WWRules.CAPITAL[f]])
	return _hops[f]


## Steps from the nearest SEAT of a side (its capital or a muster building: a Fort, a Works, a Nest) to every region:
## with SEATS on, a region's unrest grows with this, not with the way to the capital (a province held from a fort).
func seat_hops(f: String) -> Dictionary:
	if not rule_on("SEATS"):
		return hops(f)
	var seats: Array = []
	for rid in regions_of(f):
		if (settled() and (rid == capital(f) or WWBuild.any_flag(d["regions"][rid], f, "seat"))) \
				or (not settled() and is_muster(rid, f)):
			seats.append(rid)
	if seats.is_empty():
		return hops(f)
	return _steps_from(seats)


func _steps_from(starts: Array) -> Dictionary:
	if true:
		var sea := int(numf("SEA_HOP", null, null, 1.0))
		var dist := {}
		for st in starts:
			dist[st] = 0
		var q: Array = starts.duplicate()
		while not q.is_empty():
			# (the nearest first: a sea lane may cost more than a land step)
			var bi := 0
			for i in q.size():
				if int(dist[q[i]]) < int(dist[q[bi]]):
					bi = i
			var r: String = q[bi]
			q.remove_at(bi)
			for n in WWRules.land_nb(r):
				if not dist.has(n) or int(dist[n]) > int(dist[r]) + 1:
					dist[n] = int(dist[r]) + 1
					q.append(n)
			for n in WWRules.sea_nb(r):
				if not dist.has(n) or int(dist[n]) > int(dist[r]) + sea:
					dist[n] = int(dist[r]) + sea
					q.append(n)
		return dist
	return {}


## SUPPLY LINES: an army fighting far from its capital is weaker: x (1 - SUPPLY_STEP for each step past SUPPLY_FROM),
## never under SUPPLY_FLOOR (a quiet brake on the side that reaches round the world; the region's own guard is not hit).
func supply(f: String, rid: String) -> float:
	var step := numf("SUPPLY_STEP")
	if step <= 0.0 or f == "":
		return 1.0
	var far := maxi(0, int(hops(f).get(rid, 9)) - int(numf("SUPPLY_FROM")))
	return maxf(numf("SUPPLY_FLOOR"), 1.0 - step * far)


## A capital's own guard: strong at first, fading as the war goes on (WWRules.CAPITAL_FADE).
func capital_guard(_f := "") -> float:
	return numf("CAPITAL_GUARD") * maxf(numf("CAPITAL_FLOOR"), 1.0 - int(d.get("season", 0)) / numf("CAPITAL_FADE"))


func is_muster(rid: String, f: String) -> bool:
	if owner(rid) != f:
		return false
	if settled():
		return not WWBuild.raises(d["regions"][rid], f).is_empty()
	if rid == capital(f):
		return true
	return bool(WWRules.building(f, String(d["regions"][rid]["build"])).get("muster", false))


## The income a side would get now, before upkeep: [raw, bent (the total)].
func income(f: String) -> Array:
	var raw := 0.0
	for rid in regions_of(f):
		raw += region_income(rid, f)
	var bent := raw * numf("INCOME_K") / (raw + numf("INCOME_K")) if raw > 0 else 0.0
	return [int(raw), int(round(bent * (numf("AI_INCOME", who(f), null, 1.0))))]


func region_income(rid: String, f: String) -> float:
	if settled():
		var reg: Dictionary = d["regions"][rid]
		var base := float(WWRules.worth(rid) * numf("WORTH_GOLD")) * numf("BIOME_INCOME", f, WWRules.biome(rid), 1.0)
		base *= float(WWBuild.TIER_INCOME[clampi(tier(rid), 0, 4)])
		var m := 1.0 + WWBuild.total(reg, f, "income")
		if WWBuild.any_flag(reg, f, "trade"):
			for n in WWRules.neighbours(rid):
				if owner(n) == f and WWBuild.any_flag(d["regions"][n], f, "trade"):
					m += WWBuild.TRADE_LINK
		return base * m + WWBuild.total(reg, f, "gold")
	var b := WWRules.building(f, String(d["regions"][rid]["build"]))
	var bio := WWRules.biome(rid)
	var g := float(WWRules.worth(rid) * numf("WORTH_GOLD")) * (numf("BIOME_INCOME", f, bio, 1.0))
	var mult := 1.0 + float(b.get("income", 0.0))
	if bool(b.get("trade", false)):
		for n in WWRules.neighbours(rid):
			if owner(n) == f and String(d["regions"][n]["build"]) == String(b["id"]):
				mult += WWRules.TRADE_LINK
	return g * mult


func upkeep(f: String) -> int:
	var u := 0.0
	for a in armies_of(f):
		var off := 0.0
		if settled() and owner(String(a["at"])) == f:
			off = WWBuild.best(d["regions"][String(a["at"])], f, "upkeep")
		u += army_value(a) * (numf("UPKEEP_SIDE", f, null, numf("UPKEEP")) + numf("UPKEEP_VET") * int(a["vet"])) * (1.0 - off)
	var hp := hops(f)
	for rid in regions_of(f):
		u += numf("FAR_GOLD") * maxi(0, int(hp.get(rid, 9)) - int(numf("FAR_HOPS")))
	return int(round(u))


func biome_now(rid: String) -> String:
	if settled():
		# (the Brood's settlement from a Swamp up makes temperate land wet: the Clockwork rusts in it)
		if owner(rid) == "brood" and tier(rid) >= 2 and WWRules.biome(rid) == "temperate":
			return "wet"
		return WWRules.biome(rid)
	return WWRules.biome(rid) if String(d["regions"][rid].get("build", "")) != "swamp" else "wet"


func key_count(f: String) -> int:
	var n := 0
	for rid in WWRules.key_regions():
		if owner(rid) == f:
			n += 1
	return n


func land_worth(f: String) -> int:
	var n := 0
	for rid in regions_of(f):
		n += WWRules.worth(rid)
	return n


# ------------------------------------------------------------------ the log (lines kept as [English template, args...])

func log_line(line: Array) -> void:
	d["log_n"] = int(d.get("log_n", 0)) + 1
	(d["log"] as Array).append({"s": int(d.get("season", 0)), "line": line, "n": int(d["log_n"])})
	while (d["log"] as Array).size() > 80:
		(d["log"] as Array).pop_front()


static func line_text(line: Array) -> String:
	var tpl := Loc.t(String(line[0]))
	var args: Array = []
	for i in range(1, line.size()):
		var a: Variant = line[i]
		args.append(Loc.t(a) if a is String else a)
	if args.is_empty():
		return tpl
	return tpl % args


func rname(rid: String) -> String:
	return String(WWRules.region(rid).get("name", rid))


func fname(f: String) -> String:
	return String(WWRules.NAME.get(f, f))


# ------------------------------------------------------------------ armies

func new_army(f: String, at: String, units: Dictionary) -> Dictionary:
	var id := "a%d" % int(d["next_id"])
	d["next_id"] = int(d["next_id"]) + 1
	var a := {"id": id, "f": f, "at": at, "units": units, "vet": 0, "moved": false, "peak": WWRules.units_value(units)}
	d["armies"][id] = a
	return a


func remove_army(id: String) -> void:
	for hid in heroes_with(id):
		d["heroes"][hid]["army"] = ""
		d["heroes"][hid]["back"] = int(d["season"]) + WWRules.HERO_BACK
		log_line(["%s is wounded and carried back to %s.", WWRules.hero(hid).get("name", hid), rname(capital(String(d["heroes"][hid]["f"])))])
	d["armies"].erase(id)


## Take a share of an army's units (rounded fairly by the war's dice); an army left with nothing is gone.
func lose(a: Dictionary, share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	var ks: Array = a["units"].keys()
	ks.sort()
	for k in ks:
		var n := int(a["units"][k])
		var gone := n * share
		var whole := int(floor(gone))
		if rng.randf() < gone - whole:
			whole += 1
		a["units"][k] = maxi(0, n - whole)
		if int(a["units"][k]) == 0:
			a["units"].erase(k)
	if WWRules.units_count(a["units"]) == 0 and d["armies"].has(String(a["id"])):
		remove_army(String(a["id"]))


func grow(a: Dictionary, share: float) -> void:
	var room := int(a.get("peak", 0)) - army_value(a)
	if room <= 0:
		return
	var added := 0
	for k in a["units"].keys():
		var n := int(a["units"][k])
		var more := maxi(1, int(round(n * share))) if n > 0 else 0
		while more > 0 and added + int(WWRules.UNIT_VALUE[k]) <= room:
			a["units"][k] = int(a["units"][k]) + 1
			added += int(WWRules.UNIT_VALUE[k])
			more -= 1


func add_units(a: Dictionary, units: Dictionary) -> void:
	for k in units:
		a["units"][k] = int(a["units"].get(k, 0)) + int(units[k])
	a["peak"] = maxi(int(a.get("peak", 0)), army_value(a))


## Split an army in two (half of each kind goes to a new one in the same region; heroes stay).
func split(aid: String) -> Dictionary:
	var a := army(aid)
	if a.is_empty() or WWRules.units_count(a["units"]) < 2:
		return {}
	var half := {}
	for k in a["units"]:
		var n := int(a["units"][k]) / 2
		if n > 0:
			half[k] = n
	if half.is_empty():
		var k0: String = a["units"].keys()[0]
		half[k0] = 1
	for k in half:
		a["units"][k] = int(a["units"][k]) - int(half[k])
		if int(a["units"][k]) <= 0:
			a["units"].erase(k)
	var b := new_army(String(a["f"]), String(a["at"]), half)
	b["vet"] = a["vet"]
	b["moved"] = a["moved"]
	if a.has("mp"):
		b["mp"] = a["mp"]
	a["peak"] = army_value(a)
	return b


## Where an army may go this turn: [{"to", "sea"}] (its land and sea neighbours; none once it has moved). With the
## settlements an army has MOVEMENT POINTS (MOVE_POINTS a season): a land step costs 1, a sea crossing SEA_MOVE.
func moves_for(aid: String) -> Array:
	var a := army(aid)
	if a.is_empty() or bool(a["moved"]) or String(a["f"]) != current():
		return []
	var mp := mp_of(a)
	var out: Array = []
	for n in WWRules.land_nb(String(a["at"])):
		if mp >= 1:
			out.append({"to": n, "sea": false})
	for n in WWRules.sea_nb(String(a["at"])):
		if mp >= int(numf("SEA_MOVE", null, null, 1.0)) or not settled():
			out.append({"to": n, "sea": true})
	return out


## An army's movement points left this season (an old war: 1 until it has moved).
func mp_of(a: Dictionary) -> int:
	if bool(a.get("moved", false)):
		return 0
	return int(a.get("mp", int(numf("MOVE_POINTS", null, null, 1.0))))


## THE MOVEMENT RANGE: every region an army can reach this season, {region: {"cost", "prev", "sea", "end"}} ("end":
## the march stops there: a battle, a region taken, a sea crossing, no points left). It walks on only through its own
## side's land with no enemy army in it.
func reach(aid: String) -> Dictionary:
	var a := army(aid)
	var out := {}
	if a.is_empty() or bool(a["moved"]) or String(a["f"]) != current():
		return out
	var f := String(a["f"])
	var mp := mp_of(a)
	var sea_c := int(numf("SEA_MOVE", null, null, 1.0)) if settled() else 1
	var start := String(a["at"])
	var best := {start: 0}
	var q: Array = [start]
	while not q.is_empty():
		var bi := 0
		for i in q.size():
			if int(best[q[i]]) < int(best[q[bi]]):
				bi = i
		var r: String = q[bi]
		q.remove_at(bi)
		if r != start and bool(out[r]["end"]):
			continue
		var steps: Array = []
		for n in WWRules.land_nb(r):
			steps.append([n, 1, false])
		for n in WWRules.sea_nb(r):
			steps.append([n, sea_c, true])
		for st in steps:
			var n: String = st[0]
			var c := int(best[r]) + int(st[1])
			if c > mp or n == start:
				continue
			if best.has(n) and int(best[n]) <= c:
				continue
			best[n] = c
			var foes := armies_at(n).any(func(x) -> bool: return String(x["f"]) != f)
			var end := bool(st[2]) or foes or owner(n) != f or c >= mp
			out[n] = {"cost": c, "prev": r, "sea": bool(st[2]), "end": end}
			q.append(n)
	return out


## The steps of the march to a region in range (each next to the one before), or [].
func path_to(aid: String, to: String) -> Array:
	var rc := reach(aid)
	if not rc.has(to):
		return []
	var path: Array = [to]
	var at := String(army(aid)["at"])
	while String(path[0]) != at:
		var pv := String(rc[path[0]]["prev"])
		if pv == at:
			break
		path.push_front(pv)
	return path


## March (or sail) an army to a neighbouring region. Returns {"kind": "move" | "merge" | "taken" | "fought" | "battle"
## | "refused", "text", "battle": {...} (a battle waiting for the player to choose: fight it or auto-resolve), "result"}.
func move(aid: String, to: String, passing := false) -> Dictionary:
	var a := army(aid)
	var ok := false
	var sea := false
	for m in moves_for(aid):
		if String(m["to"]) == to:
			ok = true
			sea = bool(m["sea"])
	if not ok:
		return {"kind": "refused", "text": "That army can't go there this turn."}
	var f := String(a["f"])
	var from := String(a["at"])
	var mp_left := mp_of(a) - (int(numf("SEA_MOVE", null, null, 1.0)) if sea else 1)
	if sea or not settled():
		mp_left = 0
	a["moved"] = true
	a["mp"] = 0
	if sea:
		var storm := WWRules.STORM * (3.0 if int(d["storms"]) == int(d["season"]) else 1.0)
		if settled() and owner(from) == f:
			storm *= WWBuild.storm_mult(d["regions"][from], f)          # (a Harbour knows the weather)
		if not has_hero(aid, "valadares") and rng.randf() < storm:
			log_line(["A storm at sea: %s's army sailing to %s loses a fifth of its men.", fname(f), rname(to)])
			lose(a, WWRules.STORM_LOSS)
		var sea_loss := numf("SEA_LOSS", f, null, 0.0)
		if sea_loss > 0.0 and not has_hero(aid, "hollweg") and d["armies"].has(aid):
			lose(a, sea_loss)          # (the Clockwork rusts at sea; the Brood's creatures die in the holds)
		if not d["armies"].has(aid):
			return {"kind": "lost", "text": "The army was lost at sea."}
	var foes: Array = armies_at(to).filter(func(x) -> bool: return String(x["f"]) != f)
	var own := owner(to)
	if foes.is_empty() and (own == f or (own == "" and false)):
		# into its own land: join an army there if there is one (and room)
		var mates: Array = armies_at(to, f)
		a["at"] = to
		if mp_left > 0:
			a["mp"] = mp_left          # (marching on through its own land: it may go further this season)
			a["moved"] = false
		if not mates.is_empty() and not passing:
			var m: Dictionary = mates[0]
			if WWRules.units_count(m["units"]) + WWRules.units_count(a["units"]) <= numf("ARMY_CAP"):
				add_units(m, a["units"])
				m["vet"] = int(a["vet"]) if army_value(a) > army_value(m) else int(m["vet"])
				for hid in heroes_with(aid):
					d["heroes"][hid]["army"] = String(m["id"])
				d["armies"].erase(aid)
				return {"kind": "merge", "text": "The armies join.", "army": String(m["id"])}
		return {"kind": "move", "text": "", "army": aid}
	var b := {"att": aid, "region": to, "from": from, "sea": sea, "att_f": f,
		"def_f": String(foes[0]["f"]) if not foes.is_empty() else own,
		"defs": foes.map(func(x) -> String: return String(x["id"]))}
	# THE COMPUTERS' WAY OUT (docs/ww_call_off.md): a hopeless attack is called off, a hopeless defence retreats
	if rule_on("CALL_OFF_AI"):
		if not is_human(f) and odds(b) < int(numf("AI_CALLOFF_AT", who(f), null, -1)):
			var co := call_off(b)
			co["battle"] = b
			return co
		var dfx := String(b["def_f"])
		if not foes.is_empty() and dfx != "" and not is_human(dfx) and retreat_problem(b) == "" \
				and 100 - odds(b) < int(numf("AI_RETREAT_AT", who(dfx), null, -1)) and _ai_may_retreat(b):
			var rt := retreat(b)
			rt["battle"] = b
			return rt
	if ask_offered(b):
		return {"kind": "battle", "battle": b, "text": ""}
	var res := resolve(b)
	return {"kind": "fought", "result": res, "text": String(res.get("text", "")), "battle": b}


## A computer gives a region up only for an army worth keeping (AI_RETREAT_MIN), and a key region only if
## AI_RETREAT_KEYS.
func _ai_may_retreat(b: Dictionary) -> bool:
	var worth := 0
	for did in b.get("defs", []):
		var da := army(String(did))
		if not da.is_empty():
			worth += army_value(da)
	if worth < int(numf("AI_RETREAT_MIN")):
		return false
	return rule_on("AI_RETREAT_KEYS") or not WWRules.is_key(String(b["region"]))


## The battle question is put to a player: a player's army against an army (FIGHT IT when the other side is a
## computer's; in a hot-seat war the attacker may still CALL IT OFF), or a player's march into a region with no army in
## it that it wins fewer than ASK_BELOW times in 100 (CALL IT OFF or AUTO-RESOLVE).
func ask_offered(b: Dictionary) -> bool:
	var af := String(b["att_f"])
	var df := String(b["def_f"])
	if not (b.get("defs", []) as Array).is_empty():
		return is_human(af) or (df != "" and is_human(df))
	return is_human(af) and odds(b) < int(numf("ASK_BELOW"))


## The attacker's chance in 100 to win the battle if it is decided at once (the battle question's line and the
## computers' choices; its own dice, not the war's, so asking never changes what happens).
func odds(b: Dictionary) -> int:
	var s := strengths(b)
	return chance(float(s["att"]), float(s["def"]))


static func chance(A: float, D: float) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var won := 0
	for i in 400:
		if A * (1.0 + r.randf_range(-WWRules.LUCK, WWRules.LUCK)) > D * (1.0 + r.randf_range(-WWRules.LUCK, WWRules.LUCK)):
			won += 1
	return int(round(won / 4.0))


## CALL IT OFF: the attacker turns back before the battle; its army stays where it was, nothing lost (its march this
## season is spent; what the sea took on the way stays lost).
func call_off(b: Dictionary) -> Dictionary:
	var att := army(String(b.get("att", "")))
	var txt := ["%s calls off the attack on %s.", fname(String(b["att_f"])), rname(String(b["region"]))]
	if not att.is_empty():
		att["at"] = String(b["from"])
		att["moved"] = true
	log_line(txt)
	_count_way_out(String(b["att_f"]), "call_off")
	return {"kind": "called_off", "text": WWWar.line_text(txt)}


## How often each side took a way out (kept in the war's file: d.ways_out = {side: {"call_off": n, "retreat": n}}).
func _count_way_out(f: String, kind: String) -> void:
	var wo: Dictionary = d.get("ways_out", {})
	var fo: Dictionary = wo.get(f, {})
	fo[kind] = int(fo.get(kind, 0)) + 1
	wo[f] = fo
	d["ways_out"] = wo


## Why the defender may not RETREAT from this battle ("" = it may): no army to take away, a capital (never given up),
## or NO WAY OUT (no region of its side next door free of the enemy).
func retreat_problem(b: Dictionary) -> String:
	var df := String(b.get("def_f", ""))
	var defs: Array = (b.get("defs", []) as Array).filter(func(x) -> bool: return not army(String(x)).is_empty())
	if df == "" or defs.is_empty():
		return "There is no army here to take away."
	if capital(df) == String(b["region"]):
		return "A capital is never given up: its army must stand and fight."
	if retreat_to(b) == "":
		return "NO WAY OUT: no region of your side next door is free of the enemy. Your army must fight."
	return ""


## Where a retreat goes: a land neighbour the defender holds with no other side's army in it (not the attacker's
## starting place); the safest first (the least enemy strength next to it), then the best defended, then the nearest to
## its capital. "" when there is none.
func retreat_to(b: Dictionary) -> String:
	var df := String(b.get("def_f", ""))
	var to := String(b["region"])
	var attacker := String(b.get("att", ""))
	var hp := hops(df)
	var best := ""
	var best_key: Array = []
	for n in WWRules.land_nb(to):
		if owner(n) != df or not armies_at(n).all(func(x) -> bool: return String(x["f"]) == df):
			continue
		var danger := 0.0
		for m in WWRules.neighbours(n):
			for x in armies_at(m):
				if String(x["f"]) != df and String(x["id"]) != attacker:
					danger += army_value(x)
		var held := float(WWRules.worth(n) * numf("GUARD"))
		for x in armies_at(n, df):
			held += army_value(x)
		var key := [danger, -held, int(hp.get(n, 99)), n]
		if best == "" or _key_less(key, best_key):
			best = n
			best_key = key
	return best


static func _key_less(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] < b[i]
	return false


## RETREAT: the defender's armies fall back to retreat_to (RETREAT_LOSS of their men left behind as the rear guard;
## half with Lord Fairleigh), joining an army there when there is room; the attacker takes the region without a
## battle (its building pulled down). Returns {"kind": "retreated", "text", "to"}.
func retreat(b: Dictionary) -> Dictionary:
	var df := String(b["def_f"])
	var af := String(b["att_f"])
	var to := String(b["region"])
	var dest := retreat_to(b)
	if retreat_problem(b) != "":
		return {"kind": "refused", "text": retreat_problem(b)}
	for did in b.get("defs", []):
		var da := army(String(did))
		if da.is_empty():
			continue
		lose(da, numf("RETREAT_LOSS") * (0.5 if has_hero(String(did), "fairleigh") else 1.0))
		if not d["armies"].has(String(did)):
			continue
		da["at"] = dest
		da["moved"] = true
		for m in armies_at(dest, df):
			if String(m["id"]) != String(did) and WWRules.units_count(m["units"]) + WWRules.units_count(da["units"]) <= numf("ARMY_CAP"):
				add_units(m, da["units"])
				m["vet"] = maxi(int(m["vet"]), int(da["vet"]))
				for hid in heroes_with(String(did)):
					d["heroes"][hid]["army"] = String(m["id"])
				d["armies"].erase(String(did))
				break
	var txt := ["%s's army retreats from %s to %s; %s takes %s.", fname(df), rname(to), rname(dest), fname(af), rname(to)]
	log_line(txt)
	_count_way_out(df, "retreat")
	var att := army(String(b.get("att", "")))
	if not att.is_empty():
		att["at"] = to
		_take(to, af)
	return {"kind": "retreated", "text": WWWar.line_text(txt), "to": dest}


## A battle the player may fight on the field: there is an army on both sides and exactly one side is a player's.
func fight_offered(b: Dictionary) -> bool:
	if (b.get("defs", []) as Array).is_empty():
		return false
	return is_human(String(b["att_f"])) != is_human(String(b["def_f"]))


## The strength each side brings to a battle: [attacker, defender] before the dice (and their parts for the card).
func strengths(b: Dictionary) -> Dictionary:
	var to := String(b["region"])
	var att := army(String(b["att"]))
	var af := String(b["att_f"])
	var df := String(b["def_f"])
	var bio := biome_now(to)
	var A := float(army_value(att)) * (1.0 + numf("VET_STEP") * int(att.get("vet", 0)))
	if not heroes_with(String(att["id"])).is_empty():
		A *= numf("HERO_BONUS")
	A *= (numf("BIOME_FIGHT", af, bio, 1.0))
	if has_hero(String(att["id"]), "valadares") and bio == "jungle":
		A *= 1.1 / (numf("BIOME_FIGHT", af, bio, 1.0))
	if has_hero(String(att["id"]), "ruggieri") and (String(d["regions"][to]["build"]) != "" or (df != "" and capital(df) == to)):
		A *= 1.15
	A *= supply(af, to)
	A *= numf("VS", af, df, 1.0)
	var D := 0.0
	var army_part := 0.0
	var hero_def := false
	var vet_def := 0
	for did in b.get("defs", []):
		var da := army(String(did))
		if da.is_empty():
			continue
		army_part += army_value(da)
		vet_def = maxi(vet_def, int(da.get("vet", 0)))
		if not heroes_with(String(did)).is_empty():
			hero_def = true
	var guard := 0.0
	var own := owner(to)
	if own == df:
		guard = region_guard(to, siege_share(att) if settled() else 0.0)
	D = army_part * (1.0 + numf("VET_STEP") * vet_def) * (numf("HERO_BONUS") if hero_def else 1.0) * (supply(df, to) * numf("VS", df, af, 1.0) if df != "" else 1.0) + guard
	if df != "":
		D *= (numf("BIOME_FIGHT", df, bio, 1.0))
	D *= numf("DEFEND_CAPITAL") if (own != "" and own == df and capital(own) == to) else numf("DEFEND")
	return {"att": A, "def": D, "guard": guard, "army": army_part}


## Auto-resolve a battle now (and apply it). Returns {"won": attacker won, "text", "att_loss", "def_loss"}.
func resolve(b: Dictionary) -> Dictionary:
	var s := strengths(b)
	var A: float = float(s["att"]) * (1.0 + rng.randf_range(-numf("LUCK"), numf("LUCK")))
	var D: float = float(s["def"]) * (1.0 + rng.randf_range(-numf("LUCK"), numf("LUCK")))
	var won := A > D
	var hi := maxf(A, D)
	var lo := minf(A, D)
	var r := lo / maxf(hi, 1.0)
	var win_loss := numf("WIN_LOSS_BASE") + numf("WIN_LOSS_K") * r * r
	if String(b.get("def_f", "")) == "" and (b.get("defs", []) as Array).is_empty():
		win_loss *= numf("FREE_LOSS")          # (a free land's militia: farmers with old muskets, not an army)
	return apply_result(b, won, win_loss, numf("LOSER_LOSS"))


## The battle's outcome on the map: the winner's losses (a share), the loser's (a share; it falls back if it can).
## (A fought battle passes the survivors instead: apply_fought.)
func apply_result(b: Dictionary, att_won: bool, win_loss: float, lose_loss: float) -> Dictionary:
	var att := army(String(b["att"]))
	var to := String(b["region"])
	var af := String(b["att_f"])
	var df := String(b["def_f"])
	var defs: Array = (b.get("defs", []) as Array).map(func(x) -> Dictionary: return army(String(x))).filter(func(x) -> bool: return not x.is_empty())
	if att_won:
		lose(att, win_loss)
		for da in defs:
			_beaten(da, lose_loss, to, af)
		if d["armies"].has(String(att["id"])):
			att["vet"] = mini(WWRules.VET_MAX, int(att["vet"]) + 1)
		var txt := ["%s wins at %s.", fname(af), rname(to)]
		if d["armies"].has(String(att["id"])):
			att["at"] = to
			_take(to, af)
		log_line(txt)
		return {"won": true, "text": WWWar.line_text(txt)}
	# the defender holds
	for da in defs:
		lose(da, win_loss)
		if d["armies"].has(String(da["id"])):
			da["vet"] = mini(WWRules.VET_MAX, int(da["vet"]) + 1)
	if df == "" and defs.is_empty():
		var g := int(d["regions"][to]["guard"])
		d["regions"][to]["guard"] = maxi(int(numf("FREE_GUARD_BASE")), int(g * (1.0 - win_loss * 0.5)))
	var share := lose_loss * (0.5 if has_hero(String(att["id"]), "fairleigh") else 1.0)
	lose(att, share)
	if d["armies"].has(String(att["id"])):
		att["at"] = String(b["from"])
	var txt2 := ["%s holds %s against %s.", fname(df), rname(to), fname(af)]
	log_line(txt2)
	return {"won": false, "text": WWWar.line_text(txt2)}


## A beaten army loses its share and falls back to a neighbouring region of its own with no enemy in it, or is lost.
func _beaten(a: Dictionary, share: float, at: String, foe: String) -> void:
	var f := String(a["f"])
	if has_hero(String(a["id"]), "fairleigh"):
		share *= 0.5
	lose(a, share)
	if not d["armies"].has(String(a["id"])):
		return
	for n in WWRules.land_nb(at):
		if owner(n) == f and armies_at(n).all(func(x) -> bool: return String(x["f"]) == f):
			a["at"] = n
			a["moved"] = true
			log_line(["%s's army falls back to %s.", fname(f), rname(n)])
			return
	log_line(["%s's army has nowhere to fall back to and is lost.", fname(f)])
	remove_army(String(a["id"]))


## A region changes hands after a won battle (the old side's building is pulled down). The Brood can't hold the cold:
## it lays the land waste and leaves it free.
func _take(rid: String, f: String) -> void:
	var old := owner(rid)
	var reg: Dictionary = d["regions"][rid]
	if old != "" and old != f:
		_home_lost(old, rid)
	if f == "brood" and WWRules.biome(rid) == "cold":
		reg["owner"] = ""
		reg["build"] = ""
		reg["guard"] = int(numf("FREE_GUARD_BASE"))
		_raze_all(rid)
		log_line(["The Brood can't live in the cold: %s is laid waste and left free.", rname(rid)])
	else:
		reg["owner"] = f
		if old != f:
			reg["build"] = ""
			reg["unrest"] = 30.0 if old != "" else 15.0
			_raze_all(rid)
	if old != "" and old != f and capital(old) == rid:
		_fall(old, f)


## (achievements) a side lost a region it started the war with.
func _home_lost(f: String, rid: String) -> void:
	if d.has("home") and (d["home"].get(f, []) as Array).has(rid):
		d["home_lost"][f] = true


## A side's capital is taken: it is out of the war; its lands become free, its armies scatter.
func _fall(f: String, by: String) -> void:
	d["factions"][f]["out"] = true
	if d.has("fell_by"):
		d["fell_by"][f] = by          # (achievements: who took its capital, THE WORLD IS OURS)
	if f == "brood":
		log_line(["The Queen is dead: %s took %s and the Brood is broken.", fname(by), rname(capital(f))])
	else:
		log_line(["%s has fallen: %s took %s.", fname(f), fname(by), rname(capital(f))])
	# THE SPOILS (a rule switch): the taker of a capital takes the fallen side's other lands too, restless, their
	# buildings pulled down (the Brood still can't hold the cold); without it they all become free land
	var spoils := rule_on("SPOILS") and by != "" and alive(by)
	for rid in regions_of(f):
		d["regions"][rid]["build"] = ""
		_raze_all(rid)
		if spoils and not (by == "brood" and WWRules.biome(rid) == "cold"):
			d["regions"][rid]["owner"] = by
			d["regions"][rid]["unrest"] = numf("SPOILS_UNREST")
			continue
		d["regions"][rid]["owner"] = ""
		d["regions"][rid]["guard"] = WWRules.worth(rid) * numf("GUARD") + numf("FREE_GUARD_BASE")
	for a in armies_of(f):
		remove_army(String(a["id"]))
	for hid in d["heroes"].keys():
		if String(d["heroes"][hid]["f"]) == f:
			d["heroes"].erase(hid)
	check_win()


## A fought battle (WWBattle) ends: the survivors of each side as counted on the field. The winner keeps its own and
## the region (if it attacked); the loser's survivors fall back (or are lost).
func apply_fought(b: Dictionary, att_won: bool, att_units: Dictionary, def_units: Dictionary) -> Dictionary:
	var att := army(String(b["att"]))
	var defs: Array = (b.get("defs", []) as Array).map(func(x) -> Dictionary: return army(String(x))).filter(func(x) -> bool: return not x.is_empty())
	if not att.is_empty():
		att["units"] = _cap_kinds(att["units"], att_units)
	# the defenders' survivors shared back over their armies (the first takes what is left)
	var left := def_units.duplicate()
	for i in defs.size():
		var da: Dictionary = defs[i]
		var keep := {}
		for k in da["units"]:
			var n := mini(int(da["units"][k]), int(left.get(k, 0))) if i < defs.size() - 1 else int(left.get(k, 0))
			if n > 0:
				keep[k] = n
				left[k] = int(left.get(k, 0)) - n
		da["units"] = keep
	for da in defs:
		if WWRules.units_count(da["units"]) == 0:
			remove_army(String(da["id"]))
	if not att.is_empty() and WWRules.units_count(att["units"]) == 0:
		remove_army(String(att["id"]))
		att = {}
	defs = defs.filter(func(x) -> bool: return d["armies"].has(String(x["id"])))
	b["defs"] = defs.map(func(x) -> String: return String(x["id"]))
	if att.is_empty():
		b["att"] = ""
	return _after_fought(b, att_won)


func _after_fought(b: Dictionary, att_won: bool) -> Dictionary:
	var to := String(b["region"])
	var af := String(b["att_f"])
	var df := String(b["def_f"])
	var att := army(String(b.get("att", "")))
	if att_won:
		for did in b["defs"]:
			var da := army(String(did))
			if not da.is_empty():
				_beaten(da, 0.0, to, af)
		var txt := ["%s wins the battle of %s.", fname(af), rname(to)]
		log_line(txt)
		if not att.is_empty():
			att["vet"] = mini(WWRules.VET_MAX, int(att["vet"]) + 1)
			# the region's own guard (and a capital's walls) still stand against what is left of the army
			if owner(to) == df and df != "":
				var rest := resolve({"att": String(att["id"]), "region": to, "from": String(b["from"]), "sea": false,
					"att_f": af, "def_f": df, "defs": []})
				return {"won": bool(rest["won"]), "text": WWWar.line_text(txt) + " " + String(rest["text"])}
			att["at"] = to
			_take(to, af)
		return {"won": true, "text": WWWar.line_text(txt)}
	for did in b["defs"]:
		var da := army(String(did))
		if not da.is_empty():
			da["vet"] = mini(WWRules.VET_MAX, int(da["vet"]) + 1)
	if not att.is_empty():
		att["at"] = String(b["from"])
	var txt2 := ["%s holds %s in the battle against %s.", fname(df), rname(to), fname(af)]
	log_line(txt2)
	return {"won": false, "text": WWWar.line_text(txt2)}


## Survivors are counted only in the kinds the army brought (units trained during the battle join, up to a quarter
## more of each kind).
func _cap_kinds(had: Dictionary, now: Dictionary) -> Dictionary:
	var out := {}
	for k in had:
		var n := mini(int(now.get(k, 0)), int(ceil(int(had[k]) * 1.25)))
		if n > 0:
			out[k] = n
	return out


# ------------------------------------------------------------------ building and recruiting

## Why a building can't go up there now ("" = it can).
func build_problem(rid: String, bid: String) -> String:
	if settled():
		return _build_problem4(rid, bid)
	var f := current()
	var b := WWRules.building(f, bid)
	if b.is_empty():
		return "Not one of your buildings."
	if owner(rid) != f:
		return "You don't hold this region."
	if String(d["regions"][rid]["build"]) != "":
		return "This region already has a building."
	if bool(d["regions"][rid].get("built_now", false)):
		return "Something was built here this season."
	if bool(b.get("swamp", false)) and not ["temperate", "wet", "jungle"].has(WWRules.biome(rid)):
		return "No swamp grows here (too cold or too dry)."
	if not armies_at(rid).filter(func(x) -> bool: return String(x["f"]) != f).is_empty():
		return "An enemy army stands here."
	if gold(f) < int(b["cost"]):
		return "Not enough gold."
	return ""


func build(rid: String, bid: String) -> bool:
	if build_problem(rid, bid) != "":
		return false
	if settled():
		return _build4(rid, bid)
	var f := current()
	var b := WWRules.building(f, bid)
	d["factions"][f]["gold"] = gold(f) - int(b["cost"])
	d["regions"][rid]["build"] = bid
	d["regions"][rid]["built_now"] = true
	return true


func recruit_problem(rid: String, reg_id: String) -> String:
	if settled():
		return _recruit_problem4(rid, reg_id)
	var f := current()
	var r := WWRules.regiment(f, reg_id)
	if r.is_empty():
		return "Not one of your regiments."
	if not is_muster(rid, f):
		return "Armies are raised only at your capital and your %s." % Loc.t(String(WWRules.BUILDINGS[f][0]["name"]))
	if not armies_at(rid).filter(func(x) -> bool: return String(x["f"]) != f).is_empty():
		return "An enemy army stands here."
	if gold(f) < WWRules.regiment_cost(r):
		return "Not enough gold."
	return ""


## Recruit a regiment at a muster region: it joins the army there (or is a new army, which may march this turn).
func recruit(rid: String, reg_id: String) -> Dictionary:
	if recruit_problem(rid, reg_id) != "":
		return {}
	var f := current()
	var r := WWRules.regiment(f, reg_id)
	d["factions"][f]["gold"] = gold(f) - recruit_cost(rid, reg_id)
	if settled():
		var ch := String(WWBuild.raises(d["regions"][rid], f).get(reg_id, ""))
		var rs: Dictionary = d["regions"][rid].get("raised", {})
		rs[ch] = int(rs.get(ch, 0)) + 1
		d["regions"][rid]["raised"] = rs
	# (it joins the army there with room for it; with none, or all full, it is a new army)
	var mates: Array = armies_at(rid, f).filter(func(x) -> bool: return WWRules.units_count(x["units"]) + WWRules.units_count(r["units"]) <= numf("ARMY_CAP"))
	if mates.is_empty():
		var na := new_army(f, rid, (r["units"] as Dictionary).duplicate())
		na["moved"] = true          # (new soldiers march next season)
		na["mp"] = 0
		return na
	var a: Dictionary = mates[0]
	var before := army_value(a)
	add_units(a, r["units"])
	if WWRules.regiment_cost(r) > before:
		a["vet"] = maxi(0, int(a["vet"]) - 1)          # (more recruits than veterans: the army's rank thins)
	return a


# ------------------------------------------------------------------ the settlements (rules version 4, WWBuild)

## Why a chain (or the settlement, its MAIN id) can't be built or raised a tier in a region now ("" = it can).
func _build_problem4(rid: String, bid: String) -> String:
	var f := current()
	var reg: Dictionary = d["regions"][rid]
	if owner(rid) != f:
		return "You don't hold this region."
	var cons: Dictionary = reg.get("cons", {})
	if not cons.is_empty():
		return "Something is being built here already."
	if not armies_at(rid).filter(func(x) -> bool: return String(x["f"]) != f).is_empty():
		return "An enemy army stands here."
	var t := WWBuild.next_of(reg, f, bid)
	if bid == WWBuild.main_id(f):
		if t > WWBuild.max_tier(rid, rid == capital(f)):
			return "This settlement can grow no bigger here."
	else:
		var c := WWBuild.chain(f, bid)
		if c.is_empty():
			return "Not one of your buildings."
		if t == 0:
			return "Fully built."
		if t == 1 and (reg.get("slots", []) as Array).size() >= WWBuild.slots_for(tier(rid)):
			return "No free building slot: grow the settlement or pull a building down."
		if t > tier(rid):
			return "Needs a bigger settlement first."
		if c.has("biomes") and not (c["biomes"] as Array).has(WWRules.biome(rid)):
			return "It can't be built in this land."
		if bool(c.get("port", false)) and not bool(WWRules.region(rid).get("port", false)):
			return "Only in a port."
	if gold(f) < build_cost(rid, bid):
		return "Not enough gold."
	return ""


## What the next tier of a chain (or the settlement) costs here.
func build_cost(rid: String, bid: String) -> int:
	var f := owner(rid) if owner(rid) != "" else current()
	return int(WWBuild.tier_of(f, bid, WWBuild.next_of(d["regions"][rid], f, bid)).get("cost", 0))


func _build4(rid: String, bid: String) -> bool:
	var f := current()
	var reg: Dictionary = d["regions"][rid]
	var t := WWBuild.next_of(reg, f, bid)
	var td := WWBuild.tier_of(f, bid, t)
	d["factions"][f]["gold"] = gold(f) - int(td.get("cost", 0))
	reg["cons"] = {"b": bid, "t": t, "left": maxi(1, int(td.get("turns", 1)))}
	return true


## PULL A BUILDING DOWN: its slot is free again at once (nothing paid back). Not the one being built.
func raze_problem(rid: String, bid: String) -> String:
	var f := current()
	if owner(rid) != f:
		return "You don't hold this region."
	if WWBuild.has(d["regions"][rid], bid) == 0:
		return "Not here."
	if String(d["regions"][rid].get("cons", {}).get("b", "")) == bid:
		return "It is being built."
	return ""


func raze(rid: String, bid: String) -> bool:
	if not settled() or raze_problem(rid, bid) != "":
		return false
	var reg: Dictionary = d["regions"][rid]
	reg["slots"] = (reg["slots"] as Array).filter(func(x) -> bool: return String(x["b"]) != bid)
	return true


## Every building of a region gone (taken, risen, its side fallen): the settlement one tier smaller.
func _raze_all(rid: String) -> void:
	var reg: Dictionary = d["regions"][rid]
	if not reg.has("tier"):
		return
	reg["slots"] = []
	reg["cons"] = {}
	reg["raised"] = {}
	reg["tier"] = maxi(1, int(reg["tier"]) - WWBuild.CAPTURE_DROP)


## The start of a side's turn: its constructions go on a season (finished ones stand), its buildings may raise again.
## Also writes the TURN SUMMARY (d.summary) the page shows.
func _constructions(f: String, rep: Array) -> void:
	var built: Array = []
	var going: Array = []
	var idle: Array = []
	var restless: Array = []
	for rid in regions_of(f):
		var reg: Dictionary = d["regions"][rid]
		reg["raised"] = {}
		var c: Dictionary = reg.get("cons", {})
		if not c.is_empty():
			c["left"] = int(c["left"]) - 1
			if int(c["left"]) <= 0:
				var bid := String(c["b"])
				var t := int(c["t"])
				if bid == WWBuild.main_id(f):
					reg["tier"] = t
				else:
					var found := false
					for sl in reg["slots"]:
						if String(sl["b"]) == bid:
							sl["t"] = t
							found = true
					if not found:
						(reg["slots"] as Array).append({"b": bid, "t": t})
				reg["cons"] = {}
				built.append([rid, bid, t])
				rep.append(["%s: the %s is finished.", rname(rid), WWBuild.tier_of(f, bid, t).get("name", bid)])
			else:
				going.append([rid, String(c["b"]), int(c["t"]), int(c["left"])])
		if (reg.get("cons", {}) as Dictionary).is_empty() and (reg["slots"] as Array).size() < WWBuild.slots_for(tier(rid)):
			idle.append(rid)
		if rid != capital(f) and float(reg.get("unrest", 0.0)) >= 30.0:
			restless.append(rid)
	d["summary"] = {"f": f, "built": built, "going": going, "idle": idle, "restless": restless}


## A regiment's price in a region (a building's last tier raises it cheaper).
func recruit_cost(rid: String, reg_id: String) -> int:
	var f := owner(rid) if owner(rid) != "" else current()
	var c := WWRules.regiment_cost(WWRules.regiment(f, reg_id))
	if settled():
		var reg: Dictionary = d["regions"][rid]
		var ch := String(WWBuild.raises(reg, f).get(reg_id, ""))
		if ch != "":
			c = int(round(c * (1.0 - float(WWBuild.tier_of(f, ch, WWBuild.has(reg, ch)).get("cheap", 0.0)))))
	return c


func _recruit_problem4(rid: String, reg_id: String) -> String:
	var f := current()
	if not regiments(f).any(func(r) -> bool: return String(r["id"]) == reg_id):
		return "Not one of your regiments."
	if owner(rid) != f:
		return "You don't hold this region."
	var ch := String(WWBuild.raises(d["regions"][rid], f).get(reg_id, ""))
	if ch == "":
		return "No building here raises it."
	if WWBuild.raise_left(d["regions"][rid], f, ch) <= 0:
		return "This building has raised all it can this season."
	if not armies_at(rid).filter(func(x) -> bool: return String(x["f"]) != f).is_empty():
		return "An enemy army stands here."
	if gold(f) < recruit_cost(rid, reg_id):
		return "Not enough gold."
	return ""


## The building of a side that raises a regiment, and the tier it needs: [chain id, tier] (["", 0] for none).
func raised_by(f: String, reg_id: String) -> Array:
	for c in WWBuild.chains(f):
		var ts: Array = c["tiers"]
		for i in ts.size():
			if (ts[i].get("raise", []) as Array).has(reg_id):
				return [String(c["id"]), i + 1]
	return ["", 0]


# ------------------------------------------------------------------ turns and seasons

## The start of the current side's turn: its income and upkeep, the climate on its armies, unrest and risings in its
## lands, heroes back. Returns the report's lines.
func begin_turn() -> Array:
	var f := current()
	var rep: Array = []
	var fd: Dictionary = d["factions"][f]
	for rid in d["regions"]:
		d["regions"][rid].erase("built_now")
	for a in armies_of(f):
		a["moved"] = false
		a["mp"] = int(numf("MOVE_POINTS", null, null, 1.0))
	if settled():
		_constructions(f, rep)
	var inc: Array = income(f)
	var up := upkeep(f)
	var g := gold(f) + int(inc[1]) - up
	fd["income_last"] = int(inc[1])
	fd["upkeep_last"] = up
	rep.append(["Income %d gold, upkeep of armies and far lands %d.", int(inc[1]), up])
	if g < 0:
		g = 0
		rep.append(["The treasury is empty: unpaid soldiers desert (each army loses %d%%).", int(numf("DEBT_LOSS") * 100)])
		for a in armies_of(f):
			lose(a, numf("DEBT_LOSS"))
	fd["gold"] = g
	# the climate
	var winter := int(d["season"]) % 4 == 3
	for a in armies_of(f):
		var bio := biome_now(String(a["at"]))
		var loss := (numf("ATTRITION", f, bio, 0.0))
		if f == "brood" and bio == "cold" and winter:
			loss *= numf("WINTER_COLD")
		if has_hero(String(a["id"]), "hollweg"):
			loss = 0.0
		if settled() and owner(String(a["at"])) == f and WWBuild.any_flag(d["regions"][String(a["at"])], f, "norust"):
			loss = 0.0          # (a Mainspring keeps the army wound)
		if loss > 0.0:
			rep.append(["Rust: the army at %s loses %d%% of its men." if f == "clockwork" else "Cold: the army at %s loses %d%% of its creatures.", rname(String(a["at"])), int(round(loss * 100))])
			lose(a, loss)
	# mending: an army at its capital or at one of its side's mending buildings
	for a in armies_of(f):
		var at := String(a["at"])
		if owner(at) != f:
			continue
		if settled():
			var share := maxf(numf("MEND") if at == capital(f) else 0.0, WWBuild.best(d["regions"][at], f, "mend"))
			if share > 0.0:
				grow(a, share)
		elif at == capital(f) or (WWRules.MEND_AT[f] as Array).has(String(d["regions"][at]["build"])):
			grow(a, numf("MEND"))
	# heroes back from their wounds join an army at the capital
	for hid in d["heroes"]:
		var h: Dictionary = d["heroes"][hid]
		if String(h["f"]) == f and String(h["army"]) == "" and int(d["season"]) >= int(h["back"]):
			var at_cap := armies_at(capital(f), f)
			if not at_cap.is_empty():
				h["army"] = String(at_cap[0]["id"])
				rep.append(["%s is back and leads the army at %s.", WWRules.hero(hid).get("name", hid), rname(capital(f))])
	# unrest and risings
	var hp := seat_hops(f)
	var held := regions_of(f)
	var stretch := numf("UNREST_SIZE") * maxi(0, held.size() - int(numf("UNREST_SIZE_FROM")))
	for rid in held:
		if rid == capital(f):
			continue
		var reg: Dictionary = d["regions"][rid]
		var u := float(reg["unrest"]) + stretch
		u += numf("UNREST_FAR") * maxi(0, int(hp.get(rid, 9)) - 2)
		if (num("HATED", f, null, []) as Array).has(WWRules.biome(rid)):
			u += numf("UNREST_CLIMATE")
		if not armies_at(rid, f).is_empty():
			u -= numf("UNREST_ARMY")
		if settled():
			u -= WWBuild.total(reg, f, "calm") + float(WWBuild.TIER_CALM[clampi(tier(rid), 0, 4)])
		else:
			u -= float(WWRules.building(f, String(reg["build"])).get("calm", 0))
		u -= numf("UNREST_FALL")
		if String(d.get("event", "")) == "council" and f == "crown" and owner("rome") == "crown" and int(d.get("event_s", -1)) == int(d["season"]):
			u -= 20.0
		reg["unrest"] = clampf(u, 0.0, 100.0)
		if float(reg["unrest"]) > numf("REBEL_FROM") and armies_at(rid, f).is_empty():
			var chance := (float(reg["unrest"]) - numf("REBEL_FROM")) / numf("REBEL_DIV")
			if rng.randf() < chance:
				_home_lost(f, rid)
				reg["owner"] = ""
				reg["build"] = ""
				reg["unrest"] = 0.0
				reg["guard"] = WWRules.worth(rid) * 150 + numf("FREE_GUARD_BASE")
				_raze_all(rid)
				rep.append(["%s rises against %s and is free again.", rname(rid), fname(f)])
				log_line(["%s rises against %s and is free again.", rname(rid), fname(f)])
	if settled() and d.has("summary"):
		d["summary"]["restless"] = regions_of(f).filter(func(r) -> bool: return r != capital(f) and float(d["regions"][r]["unrest"]) >= 30.0)
		d["summary"]["idle"] = (d["summary"]["idle"] as Array).filter(func(r) -> bool: return owner(r) == f)
	return rep


## The current side is done: the next one's turn begins (and after the last, a new season: events, the win check).
## Returns the next side's report.
func end_turn() -> Array:
	if String(d["winner"]) != "":
		return []
	var n: int = (d["order"] as Array).size()
	for _i in n:
		d["turn"] = int(d["turn"]) + 1
		if int(d["turn"]) >= n:
			d["turn"] = 0
			_new_season()
			if String(d["winner"]) != "":
				return []
		if alive(current()):
			break
	return begin_turn()


func _new_season() -> void:
	d["season"] = int(d["season"]) + 1
	check_win()
	if String(d["winner"]) != "":
		return
	d["event"] = ""
	if rng.randf() < WWRules.EVENT_CHANCE:
		var ev: String = WWRules.EVENTS[rng.randi() % WWRules.EVENTS.size()]
		d["event"] = ev
		d["event_s"] = int(d["season"])
		match ev:
			"plague":
				log_line(["A plague year: every army in the jungle or the wetlands loses a tenth."])
				for a in d["armies"].values().duplicate():
					if ["jungle", "wet"].has(biome_now(String(a["at"]))):
						lose(a, 0.1)
			"council":
				log_line(["A council meets in Rome: the Crown's lands grow calmer this season." if owner("rome") == "crown" else "A council meets in Rome, but Rome is not the Crown's: nothing comes of it."])
			"storms":
				d["storms"] = int(d["season"])
				log_line(["A season of storms: sea crossings meet storms three times as often."])
			"harvest":
				log_line(["A good harvest: every side gets 100 gold."])
				for f in d["factions"]:
					if alive(f):
						d["factions"][f]["gold"] = gold(f) + 100
	log_line(["%s begins.", WWRules.season_name(int(d["season"]))])


## Is the war won? Sets d.winner (a side) when it is.
func check_win() -> String:
	if String(d["winner"]) != "":
		return String(d["winner"])
	var left: Array = (d["order"] as Array).filter(func(f: String) -> bool: return alive(f))
	if left.size() == 1:
		d["winner"] = left[0]
	elif left.is_empty():
		d["winner"] = "none"
	elif String(d["win"]) == "keys":
		for f in left:
			if key_count(f) >= int(d["keys"]):
				d["winner"] = f
	if String(d["winner"]) == "" and left.size() > 1 and int(d["seasons"]) > 0 and int(d["season"]) >= int(d["seasons"]):
		var best := ""
		for f in left:
			if best == "" or land_worth(f) > land_worth(best):
				best = f
		d["winner"] = best
	if String(d["winner"]) != "":
		Achievements.ww_over(self)      # (once: the war is over; scripts/achievements.gd)
		log_line(["The war is over: %s wins." if String(d["winner"]) != "none" else "The war is over: no one is left.", fname(String(d["winner"]))])
	return String(d["winner"])
