class_name WWBuild
extends RefCounted
## THE WORLD WAR's SETTLEMENTS AND BUILDING CHAINS (docs/world_war_revamp.md, rules version 4 and newer; a war of an
## older version keeps its one building a region: WWRules.BUILDINGS).
##
## Every region has a SETTLEMENT with a TIER (1-4) and BUILDING SLOTS (tier + 1). Its holder fills the slots from its
## side's CHAINS (economy, military, defence, order, special): each chain has three tiers, built one after another, each
## taking gold and seasons; a region builds one thing at a time. The settlement's own tier is a chain too (MAIN): it
## raises the income, the defence and the number of slots. The Brood has NO BUILDINGS: its "chains" are creatures that
## root (the Brood Mother's swamp is its settlement; Rootmaws, Mound Turtles, rooted Sires, egg beds fill the slots).
## Regiments are raised only where a building (or a rooted Sire) that raises them stands.
##
## A region's state (rules version 4): "tier", "slots": [{"b": chain id, "t": tier}], "cons": {"b", "t", "left"} (one
## construction under way, or {}), "raised": {chain id: regiments raised there this season}.

## THE SETTLEMENT (MAIN chain) of each side: the names of its four tiers (the tier's number is the same for every side,
## so a region taken keeps its size, one tier less).
const MAIN := {
	"crown": {"id": "town", "names": ["Village", "Town", "City", "Great City"]},
	"clockwork": {"id": "clocktower", "names": ["Clock Hamlet", "Works Town", "Gear City", "Great Mechanism"]},
	"brood": {"id": "swamp", "names": ["Damp Ground", "Swamp", "Deep Swamp", "Brood Mire"]},
	"": {"id": "free", "names": ["Free Village", "Free Town", "Free City", "Free City"]},
}
## Upgrading the settlement to tier n: [gold, seasons] (index = the tier it becomes).
const MAIN_COST := [[0, 0], [0, 0], [300, 1], [600, 2], [1000, 3]]
## What a settlement's tier gives: its region's income x TIER_INCOME, its guard + TIER_DEFENCE, TIER + 1 slots.
const TIER_INCOME := [1.0, 1.0, 1.15, 1.3, 1.45]
const TIER_DEFENCE := [0, 0, 50, 150, 250]
const TIER_CALM := [0.0, 0.0, 1.0, 2.0, 3.0]          # (a bigger town keeps better order)
const SLOTS_EXTRA := 1                                  # slots = tier + this
## How big a settlement may grow: by the region's worth (1-3) and a capital.
const TIER_MAX := {1: 2, 2: 3, 3: 4}
const TIER_MAX_CAPITAL := 4
const CAPITAL_TIER := {"crown": 3, "clockwork": 3, "brood": 3}     # a side's capital starts this big
## A free region's settlement when the war begins (by worth) and a region left free again.
const FREE_TIER := {1: 1, 2: 1, 3: 2}
const CAPTURE_DROP := 1                                 # a region taken (or risen) loses this many tiers (never under 1)

## The CATEGORIES of chains (the browser's groups, the icons' backgrounds).
const CATS := ["eco", "mil", "def", "order", "special"]
const CAT_NAME := {"eco": "Economy", "mil": "Military", "def": "Defence", "order": "Order", "special": "Special"}
const CAT_COLOUR := {"eco": Color("#c9a24a"), "mil": Color("#b24a3a"), "def": Color("#6f7f8f"), "order": Color("#5b8fc9"), "special": Color("#7fae5a")}

## THE CHAINS. Each tier: "name", "cost" (gold), "turns" (seasons to build), and what it does:
##   "income" region income x (1 + this)   "gold" flat gold a season   "defence" guard added   "calm" unrest off a season
##   "mend" armies here get back this share a season   "raise" regiment ids raised here   "raise_n" regiments a season
##   "cheap" regiments raised here cost this much less   "seat" unrest counts from here (a province held from it)
##   "wet" the land becomes wet (the Brood's swamp: the Clockwork rusts in it)   "norust" Clockwork armies here never rust
##   "trade" +TRADE_LINK income for each neighbouring region of its side with the same chain   "upkeep" armies here cost
##   this much less upkeep   "hide" the region's armies' strength is hidden from the enemy (shown as "?")
## "biomes": the lands it may be built in (all when missing).  "port": only in a port.
const CHAINS := {
	"crown": [
		{"id": "farms", "cat": "eco", "tiers": [
			{"name": "Farms", "cost": 150, "turns": 1, "income": 0.25},
			{"name": "Estates", "cost": 350, "turns": 2, "income": 0.5},
			{"name": "Great Estates", "cost": 650, "turns": 3, "income": 0.8}]},
		{"id": "market", "cat": "eco", "tiers": [
			{"name": "Market", "cost": 200, "turns": 1, "income": 0.15, "gold": 15},
			{"name": "Trade Hall", "cost": 400, "turns": 2, "income": 0.3, "gold": 30},
			{"name": "Royal Exchange", "cost": 700, "turns": 3, "income": 0.45, "gold": 60}]},
		{"id": "barracks", "cat": "mil", "tiers": [
			{"name": "Barracks", "cost": 200, "turns": 1, "raise": ["foot"], "raise_n": 1},
			{"name": "Drill Yard", "cost": 400, "turns": 2, "raise": ["foot"], "raise_n": 2},
			{"name": "Royal Barracks", "cost": 700, "turns": 3, "raise": ["foot"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "stables", "cat": "mil", "tiers": [
			{"name": "Horse Breeder", "cost": 200, "turns": 1, "raise": ["horse"], "raise_n": 1},
			{"name": "Stud Farm", "cost": 400, "turns": 2, "raise": ["horse", "dragoons"], "raise_n": 2},
			{"name": "Royal Stud", "cost": 700, "turns": 3, "raise": ["horse", "dragoons"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "foundry", "cat": "mil", "tiers": [
			{"name": "Foundry", "cost": 250, "turns": 1, "raise": ["guns"], "raise_n": 1},
			{"name": "Gun Foundry", "cost": 450, "turns": 2, "raise": ["guns", "mortars"], "raise_n": 2},
			{"name": "Royal Arsenal", "cost": 750, "turns": 3, "raise": ["guns", "mortars"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "walls", "cat": "def", "tiers": [
			{"name": "Palisade", "cost": 150, "turns": 1, "defence": 250, "calm": 3, "seat": true},
			{"name": "Fort", "cost": 400, "turns": 2, "defence": 550, "calm": 5, "mend": 0.1, "seat": true},
			{"name": "Star Fort", "cost": 750, "turns": 3, "defence": 900, "calm": 7, "mend": 0.15, "seat": true}]},
		{"id": "church", "cat": "order", "tiers": [
			{"name": "Chapel", "cost": 150, "turns": 1, "calm": 10, "income": 0.05},
			{"name": "Church", "cost": 350, "turns": 2, "calm": 18, "income": 0.1, "mend": 0.1},
			{"name": "Cathedral", "cost": 700, "turns": 3, "calm": 28, "income": 0.15, "mend": 0.15}]},
		{"id": "harbour", "cat": "special", "port": true, "tiers": [
			{"name": "Quay", "cost": 150, "turns": 1, "gold": 25},
			{"name": "Harbour", "cost": 350, "turns": 2, "gold": 50, "storm": 0.5},
			{"name": "Naval Yard", "cost": 650, "turns": 3, "gold": 80, "storm": 0.0}]},
	],
	"clockwork": [
		{"id": "cog_press", "cat": "eco", "tiers": [
			{"name": "Cog Press", "cost": 150, "turns": 1, "income": 0.25},
			{"name": "Press Line", "cost": 350, "turns": 2, "income": 0.5},
			{"name": "Stamping Mill", "cost": 650, "turns": 3, "income": 0.8}]},
		{"id": "trade_post", "cat": "eco", "tiers": [
			{"name": "Trade Post", "cost": 200, "turns": 1, "income": 0.15, "trade": true},
			{"name": "Counting House", "cost": 400, "turns": 2, "income": 0.3, "trade": true},
			{"name": "Guild Exchange", "cost": 700, "turns": 3, "income": 0.45, "trade": true}]},
		{"id": "light_works", "cat": "mil", "tiers": [
			{"name": "Light Works", "cost": 200, "turns": 1, "raise": ["soldiers", "springers"], "raise_n": 1},
			{"name": "Assembly Line", "cost": 400, "turns": 2, "raise": ["soldiers", "springers", "netters"], "raise_n": 2},
			{"name": "Grand Works", "cost": 700, "turns": 3, "raise": ["soldiers", "springers", "netters"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "heavy_works", "cat": "mil", "tiers": [
			{"name": "Heavy Works", "cost": 250, "turns": 1, "raise": ["pendulums"], "raise_n": 1},
			{"name": "Machine Hall", "cost": 450, "turns": 2, "raise": ["pendulums", "ballistas"], "raise_n": 2},
			{"name": "Titan Forge", "cost": 750, "turns": 3, "raise": ["pendulums", "ballistas"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "bastion", "cat": "def", "tiers": [
			{"name": "Ratchet Turrets", "cost": 150, "turns": 1, "defence": 250, "seat": true},
			{"name": "Gear Bastion", "cost": 400, "turns": 2, "defence": 550, "seat": true},
			{"name": "Clockwork Citadel", "cost": 750, "turns": 3, "defence": 900, "seat": true}]},
		{"id": "regulator", "cat": "order", "tiers": [
			{"name": "Regulator", "cost": 150, "turns": 1, "calm": 10, "defence": 100},
			{"name": "Escapement Hall", "cost": 350, "turns": 2, "calm": 18, "defence": 200},
			{"name": "Grand Governor", "cost": 700, "turns": 3, "calm": 28, "defence": 300}]},
		{"id": "mainspring", "cat": "special", "tiers": [
			{"name": "Mainspring", "cost": 200, "turns": 1, "mend": 0.1, "norust": true, "source": true},
			{"name": "Spring Vault", "cost": 400, "turns": 2, "mend": 0.15, "norust": true, "upkeep": 0.1, "source": true},
			{"name": "Great Spring", "cost": 700, "turns": 3, "mend": 0.2, "norust": true, "upkeep": 0.2, "source": true}]},
	],
	"brood": [
		{"id": "rootmaw", "cat": "eco", "biomes": ["temperate", "wet", "jungle", "desert"], "tiers": [
			{"name": "Rootmaw", "cost": 150, "turns": 1, "income": 0.25},
			{"name": "Rootmaw Pair", "cost": 350, "turns": 2, "income": 0.5},
			{"name": "Rootmaw Grove", "cost": 650, "turns": 3, "income": 0.8}]},
		{"id": "egg_bed", "cat": "order", "tiers": [
			{"name": "Egg Bed", "cost": 150, "turns": 1, "calm": 10, "mend": 0.1},
			{"name": "Clutch Field", "cost": 350, "turns": 2, "calm": 18, "mend": 0.15},
			{"name": "Great Clutch", "cost": 650, "turns": 3, "calm": 26, "mend": 0.2}]},
		{"id": "tyrant_sire", "cat": "mil", "tiers": [
			{"name": "Rooted Tyrant Sire", "cost": 200, "turns": 1, "raise": ["raptors", "brutes"], "raise_n": 1},
			{"name": "Old Tyrant", "cost": 400, "turns": 2, "raise": ["raptors", "brutes", "tyrants"], "raise_n": 2},
			{"name": "Tyrant Lair", "cost": 700, "turns": 3, "raise": ["raptors", "brutes", "tyrants"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "venom_sire", "cat": "mil", "tiers": [
			{"name": "Rooted Venom Sire", "cost": 200, "turns": 1, "raise": ["spitters"], "raise_n": 1},
			{"name": "Old Venom", "cost": 400, "turns": 2, "raise": ["spitters", "venoms"], "raise_n": 2},
			{"name": "Venom Lair", "cost": 700, "turns": 3, "raise": ["spitters", "venoms"], "raise_n": 3, "cheap": 0.15}]},
		{"id": "mound_turtle", "cat": "def", "tiers": [
			{"name": "Mound Turtle", "cost": 150, "turns": 1, "defence": 250, "seat": true},
			{"name": "Turtle Mound", "cost": 400, "turns": 2, "defence": 550, "seat": true},
			{"name": "Turtle Shoal", "cost": 750, "turns": 3, "defence": 900, "seat": true}]},
		{"id": "mist_bed", "cat": "special", "biomes": ["wet", "jungle", "temperate"], "tiers": [
			{"name": "Mist Toads", "cost": 150, "turns": 1, "hide": true, "calm": 4},
			{"name": "Fog Marsh", "cost": 350, "turns": 2, "hide": true, "calm": 6, "defence": 200},
			{"name": "Endless Fog", "cost": 650, "turns": 3, "hide": true, "calm": 8, "defence": 400}]},
	],
}
const TRADE_LINK := 0.1

## What each side's capital holds when the war begins (so every first regiment can be raised there, as before).
const CAPITAL_BUILT := {
	"crown": [["barracks", 1], ["stables", 1], ["foundry", 1], ["farms", 1]],
	"clockwork": [["light_works", 1], ["heavy_works", 1], ["cog_press", 1]],
	"brood": [["tyrant_sire", 1], ["venom_sire", 1], ["rootmaw", 1]],
}
## The other start regions (and the extra ones of a three- or two-side war) hold one of these (by the side, then worth).
const START_BUILT := {"crown": ["farms", 1], "clockwork": ["cog_press", 1], "brood": ["rootmaw", 1]}

## THE BROOD'S LEADERS (rules version 6, WWRules.LEADERS; docs/world_war_revamp.md): the Brood Mother and the Sires are
## PIECES that walk the map through the Brood's own land. The Brood's regiments are hatched WHERE THEY STAND: the Mother
## the basics (Raptors), each Sire its own kind. A leader has a tier (1-3) like a building: it hatches "n" regiments a
## season, more kinds at tier 2, 15% cheaper at tier 3. "unit": the skirmish unit it is (its portrait; a Sire leading
## an army fights in FIGHT IT). One of each kind; the Mother and the Tyrant and Venom Sires from the start, the Storm
## Sire is hatched at the Mother (LEADER_HATCH), as is a Sire that was killed.
const LEADERS := {
	"mother": {"unit": "brood_mother", "names": ["Brood Mother", "Great Mother", "Brood Queen"],
		"raise": [["raptors"], ["raptors"], ["raptors"]]},
	"tyrant": {"unit": "tyrannosaur", "names": ["Tyrant Sire", "Old Tyrant", "Ancient Tyrant"],
		"raise": [["raptors", "brutes"], ["raptors", "brutes", "tyrants"], ["raptors", "brutes", "tyrants"]]},
	"venom": {"unit": "dilophosaurus", "names": ["Venom Sire", "Old Venom", "Ancient Venom"],
		"raise": [["spitters"], ["spitters", "venoms"], ["spitters", "venoms"]]},
	"storm": {"unit": "pterodactyl", "names": ["Storm Sire", "Old Storm", "Ancient Storm"],
		"raise": [["storms"], ["storms"], ["storms"]]},
}
const LEADER_ORDER := ["mother", "tyrant", "venom", "storm"]
const LEADER_START := ["mother", "tyrant", "venom"]
## A leader growing to tier n: [gold, seasons] (index = the tier it becomes); a new Sire hatched at the Mother.
const LEADER_COST := [[0, 0], [0, 0], [400, 2], [700, 3]]
const LEADER_HATCH := 300
const LEADER_CHEAP := 0.15                              # regiments hatched by a tier-3 leader cost this much less
## The Brood's chains that are NOT built in a war with the leaders (the Sires walk instead of rooting for good).
const WALKING := ["tyrant_sire", "venom_sire"]
## ...and what its capital holds then (its Sires stand there as pieces).
const CAPITAL_BUILT_LEADERS := [["rootmaw", 1], ["egg_bed", 1]]

## SIEGE: an army's guns break walls. The DEFENCE that buildings give is counted x (1 - SIEGE_K x the share of the
## attacking army's worth in siege units), never under SIEGE_FLOOR of it.
const SIEGE_UNITS := ["cannon", "mortar", "pendulum", "ballista", "brute"]
const SIEGE_K := 2.0
const SIEGE_FLOOR := 0.25


# ------------------------------------------------------------------ the data

static func chains(f: String) -> Array:
	return CHAINS.get(f, [])


static func chain(f: String, id: String) -> Dictionary:
	for c in chains(f):
		if String(c["id"]) == id:
			return c
	return {}


## A chain's tier (1-3) of a side, or {}.
static func tier_of(f: String, id: String, t: int) -> Dictionary:
	if id == String(MAIN.get(f, {}).get("id", "-")):
		return {"name": main_name(f, t), "cost": int(MAIN_COST[clampi(t, 0, 4)][0]), "turns": int(MAIN_COST[clampi(t, 0, 4)][1])}
	var c := chain(f, id)
	if c.is_empty() or t < 1 or t > (c["tiers"] as Array).size():
		return {}
	return c["tiers"][t - 1]



static func main_name(f: String, t: int) -> String:
	var names: Array = MAIN.get(f, MAIN[""])["names"]
	return String(names[clampi(t, 1, 4) - 1])


static func main_id(f: String) -> String:
	return String(MAIN.get(f, MAIN[""])["id"])


static func max_tier(rid: String, capital: bool) -> int:
	return TIER_MAX_CAPITAL if capital else int(TIER_MAX.get(WWRules.worth(rid), 2))


static func slots_for(tier: int) -> int:
	return tier + SLOTS_EXTRA


## Every chain id of every side (for the icons and the texts).
static func all_ids() -> Array:
	var out: Array = []
	for f in CHAINS:
		for c in CHAINS[f]:
			out.append(String(c["id"]))
	for f in MAIN:
		out.append(String(MAIN[f]["id"]))
	return out


## The side a chain belongs to ("" for none).
static func side_of(id: String) -> String:
	for f in CHAINS:
		if not chain(f, id).is_empty():
			return f
	for f in MAIN:
		if String(MAIN[f]["id"]) == id:
			return f
	return ""


# ------------------------------------------------------------------ a region's settlement (rules version 4)

## A region's settlement when the war begins (free land; WWWar.make then gives the sides their starts).
static func init_region(reg: Dictionary, rid: String) -> void:
	reg["tier"] = int(FREE_TIER.get(WWRules.worth(rid), 1))
	reg["slots"] = []
	reg["cons"] = {}
	reg["raised"] = {}


## A side's start region: its capital big and holding its first military buildings, the others a farm-like building.
static func init_start(reg: Dictionary, rid: String, f: String, is_capital: bool) -> void:
	if is_capital:
		reg["tier"] = int(CAPITAL_TIER.get(f, 3))
		reg["slots"] = []
		for it in CAPITAL_BUILT.get(f, []):
			(reg["slots"] as Array).append({"b": String(it[0]), "t": int(it[1])})
	else:
		reg["tier"] = maxi(int(reg.get("tier", 1)), mini(2, max_tier(rid, false)))
		reg["slots"] = [{"b": String(START_BUILT[f][0]), "t": int(START_BUILT[f][1])}]
	reg["cons"] = {}
	reg["raised"] = {}


## The tier of a chain in a region (0 = not there).
static func has(reg: Dictionary, id: String) -> int:
	for s in reg.get("slots", []):
		if String(s["b"]) == id:
			return int(s["t"])
	return 0


## Every built tier's numbers in a region, for its holder: [tier dicts].
static func built(reg: Dictionary, f: String) -> Array:
	var out: Array = []
	for s in reg.get("slots", []):
		var td := tier_of(f, String(s["b"]), int(s["t"]))
		if not td.is_empty():
			out.append(td)
	return out


## A sum of one number over a region's buildings (income, gold, defence, calm, upkeep).
static func total(reg: Dictionary, f: String, key: String) -> float:
	var v := 0.0
	for td in built(reg, f):
		v += float(td.get(key, 0.0))
	return v


## The best of one number (mend, cheap).
static func best(reg: Dictionary, f: String, key: String) -> float:
	var v := 0.0
	for td in built(reg, f):
		v = maxf(v, float(td.get(key, 0.0)))
	return v


static func any_flag(reg: Dictionary, f: String, key: String) -> bool:
	for td in built(reg, f):
		if bool(td.get(key, false)):
			return true
	return false


## The regiments a region can raise for its holder: {regiment id: the chain that raises it}.
static func raises(reg: Dictionary, f: String) -> Dictionary:
	var out := {}
	for s in reg.get("slots", []):
		var td := tier_of(f, String(s["b"]), int(s["t"]))
		for g in td.get("raise", []):
			out[String(g)] = String(s["b"])
	return out


## How many regiments a building may still raise this season.
static func raise_left(reg: Dictionary, f: String, chain_id: String) -> int:
	var t := has(reg, chain_id)
	if t == 0:
		return 0
	return int(tier_of(f, chain_id, t).get("raise_n", 0)) - int((reg.get("raised", {}) as Dictionary).get(chain_id, 0))


## What a region can do with a chain now: {"t": the tier it would build (0 = nothing more), "upgrade": bool}.
static func next_of(reg: Dictionary, f: String, id: String) -> int:
	if id == main_id(f):
		return int(reg.get("tier", 1)) + 1
	var c := chain(f, id)
	if c.is_empty():
		return 0
	var t := has(reg, id)
	return t + 1 if t < (c["tiers"] as Array).size() else 0


## A sea crossing's storm chance from a port with a Harbour (x0.5) or a Naval Yard (none).
static func storm_mult(reg: Dictionary, f: String) -> float:
	var m := 1.0
	for td in built(reg, f):
		if td.has("storm"):
			m = minf(m, float(td["storm"]))
	return m


# ------------------------------------------------------------------ the Brood's leaders (rules version 6)

static func leader_name(kind: String, t: int) -> String:
	return String((LEADERS.get(kind, {}).get("names", [kind, kind, kind]) as Array)[clampi(t, 1, 3) - 1])


## The regiments a leader of this kind and tier hatches.
static func leader_raise(kind: String, t: int) -> Array:
	var r: Array = LEADERS.get(kind, {}).get("raise", [])
	return r[clampi(t, 1, 3) - 1] if not r.is_empty() else []


## The leader that hatches a regiment: [kind, the tier it needs] (["", 0]: none; the Sire first, the Mother last).
static func leader_for(reg_id: String) -> Array:
	for kind in ["tyrant", "venom", "storm", "mother"]:
		for t in [1, 2, 3]:
			if leader_raise(kind, t).has(reg_id):
				return [kind, t]
	return ["", 0]
