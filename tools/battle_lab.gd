extends SceneTree
## THE BATTLE LAB (job battle-matrix, docs/battle_matrix.md; the owner 2026-11-25: "Forget economy for a while and only do
## a gigantic round of battles... all possible compositions of Crown and Brood armies fighting... We don't even know the
## best possible compositions and what counters what"). A measuring tool: it changes no rule and no number.
##
## One fight: a real match (Crown v Brood, both computers Hard and alive), the economies frozen (no money for either side,
## every think), and two armies placed facing each other away from both bases, at EQUAL VALUE (the game's own prices: gold,
## food, powder and spoils counted one for one; a Crown rider or gun counts its horse, 40; a Crown soldier counts his
## powder load and any refit fees; a Brood young counts its egg's price over the young in it). Each army is handed to its
## own computer as a WAVE, so the fighting is the computers' own: the Crown's line, guns, rider screen, cavalry hit and run
## and kiting (AICrownLine, AICrownGuns, AICrownScreen, AICavMicro, AI._micro), the Brood's wave (no chase of riders, the
## Mist Toads' FOG and TONGUE). Only the retreat is taken away: when a computer pulls its wave back the lab sends it in
## again (counted as "pulls"), so every fight is fought to the end and the trade measures the fight, not the decision to
## leave it. The fight ends when one side has nothing left that fights, or 180 s after first contact.
##
##   godot --headless --fixed-fps 30 --path . --script res://tools/battle_lab.gd -- jobs:/abs/jobs.txt out:/abs/rows.jsonl
##       [map:dune_sea] [shots:/abs/dir] [debug]
##   a job line: <crown comp> <brood comp> <size> <ground> <seed>      e.g.  MCH R1S1 1500 open 2
##   or (battle-matrix-all, any two factions, mirrors too): <faction A> <comp A> <faction B> <comp B> <size> <ground> <seed>
##       e.g.  crown MCH clockwork CW 1500 open 2      clockwork KP clockwork Se 600 open 0
##   Side A is team 0 (the "c_" fields of a row), side B team 1 (the "b_" fields); "score" is side A's share. A five-word
##   line is the old Crown v Brood line and runs exactly as before (crown = A, brood = B).
## THE CLOCKWORK (battle-matrix-all): its army goes out as the computer's PUSH (scripts/ai_cw_push.gd: the block, the
## escort Winders winding and mending, the Ballistas behind, the retreat taken away like any wave's); its flyers attack-move
## at the enemy. Its home Winders are taken off the map at the start (only the army's own Winders wind it). An army out of
## its gear ground RUNS DOWN (~80 s): a run-down army is a real result, counted ("wind_down").
## Grounds: open   both march at each other on flat open ground
##          set    flat open ground; the Crown stands ready (a line two deep, its guns unlimbered behind) and the Brood
##                 comes at it: against open this tells the Crown's fighting from the numbers
##          block  as set, but the Crown's foot in the same close block as on the open field (not a line)
##          choke  a rock wall right across the map with one gap 6 tiles wide; the Crown holds behind the gap (set as on
##                 "set"), the Brood comes through it
##          up     a ramp: the Crown holds the top (set as on "set"), the Brood comes up at it
## On set, choke and up the Crown is SET BY HAND as a careful player sets a line (two deep, guns unlimbered, every man on
## HOLD, riders going at what comes near them): the computer does not move it. Everywhere else the computers fight.
##          down   a ramp: the Brood holds the top, the Crown goes up at it
## Research by size (what each side plausibly has by then): size < 1000 early, < 2500 mid, else late (TECH below).
## A size below 0 is EQUAL SUPPLY: -150 = each side as big as 150 supply allows (late research), the values left unequal.
## One JSON line a fight to out: (python tools/study/battle_lab.py makes the jobs, runs them on every core and the tables).
var main: Node
var g: Game
var args := {}
var _out: FileAccess = null
var shots := ""

## Compositions: share of the army's VALUE by kind.
const CROWN := {
	"M": {"musketeer": 1.0},
	"MC": {"musketeer": 0.75, "cannon": 0.25},
	"MCH": {"musketeer": 0.55, "cannon": 0.3, "cuirassier": 0.15},          # (the computer's wave: line, guns, a screen)
	"MMo": {"musketeer": 0.7, "mortar": 0.3},
	"MCMo": {"musketeer": 0.6, "cannon": 0.2, "mortar": 0.2},
	"MH": {"musketeer": 0.7, "cuirassier": 0.3},
	"H": {"cuirassier": 1.0},
	"D": {"dragoon": 1.0},
	"MD": {"musketeer": 0.7, "dragoon": 0.3},
	"MO": {"musketeer": 0.7, "dismounted": 0.3},
	"MB": {"musketeer": 0.85, "band": 0.05, "band_fifer": 0.05, "band_piper": 0.05},
	"MMi": {"musketeer": 0.9, "missionary": 0.1},
	"CH": {"cannon": 0.6, "cuirassier": 0.4},
}
const BROOD := {
	"R": {"raptor": 1.0},
	"R3S1": {"raptor": 0.75, "spitter": 0.25},
	"R1S1": {"raptor": 0.5, "spitter": 0.5},
	"R1S3": {"raptor": 0.25, "spitter": 0.75},
	"S": {"spitter": 1.0},
	"B": {"brute": 1.0},
	"RSB": {"raptor": 0.35, "spitter": 0.45, "brute": 0.2},
	"TC": {"tyrant_challenger": 1.0},
	"TCS": {"tyrant_challenger": 0.4, "spitter": 0.6},
	"TCR": {"tyrant_challenger": 0.6, "raptor": 0.4},                     # (brood-devour: Challengers with young to FRENZY on)
	"VC": {"venom_challenger": 1.0},
	"StC": {"storm_challenger": 1.0},
	"RSTd": {"raptor": 0.4, "spitter": 0.45, "mist_toad": 0.15},
	"RSy": {"raptor": 0.5, "spitter": 0.5, "tyrannosaur": 0.0},          # (R1S1 led by the Tyrant Sire, counted at his price)
}
## (battle-matrix-all) The Clockwork: Winders (wind and mend: an army without them runs down) are part of a comp's value.
const CLOCKWORK := {
	"K": {"clock_soldier": 1.0},                                            # the soldier line, no Winders
	"KW": {"clock_soldier": 0.85, "winder": 0.15},
	"KN": {"clock_soldier": 0.6, "netter": 0.25, "winder": 0.15},
	"KP": {"clock_soldier": 0.5, "pendulum": 0.35, "winder": 0.15},
	"P": {"pendulum": 0.85, "winder": 0.15},
	"Sp": {"springer": 0.85, "winder": 0.15},
	"KSp": {"clock_soldier": 0.45, "springer": 0.4, "winder": 0.15},
	"KB": {"clock_soldier": 0.5, "ballista": 0.35, "winder": 0.15},
	"Se": {"brass_serpent": 0.85, "winder": 0.15},
	"KSe": {"clock_soldier": 0.45, "brass_serpent": 0.4, "winder": 0.15},
	"O": {"ticking_owl": 0.8, "cuckoo": 0.2},                               # the air: Owls (ground) and Swifts (air)
	"CW": {"clock_soldier": 0.35, "pendulum": 0.2, "ballista": 0.15, "netter": 0.1, "springer": 0.05, "winder": 0.15},   # (the computer's usual push)
	"KGW": {"clock_soldier": 0.7, "great_winder": 0.3},                     # the Great Winder instead of Winders
	"KPN": {"clock_soldier": 0.4, "pendulum": 0.25, "netter": 0.2, "winder": 0.15},
	# (clockwork-rework: the comps each weak unit's new job should win)
	"PN": {"pendulum": 0.5, "netter": 0.35, "winder": 0.15},                # Netters + Pendulums (v riders, Raptors)
	"SeP": {"brass_serpent": 0.4, "pendulum": 0.45, "winder": 0.15},        # the Serpent tanking in front of the Pendulums
	"KSp2": {"clock_soldier": 0.35, "springer": 0.5, "winder": 0.15},       # Springers over the wall, Clock Soldiers at it
}
const COMPS := {"crown": CROWN, "brood": BROOD, "clockwork": CLOCKWORK}
## what each side has researched by then
const TECH := {
	"early": {"crown": ["bayonet"], "brood": [], "clockwork": []},
	"mid": {"crown": ["bayonet", "matchlock", "charge", "charges", "pouch"], "brood": ["nb_pack_hunt", "nb_long_spit"],
		"clockwork": ["shield_wall", "high_leap", "tempered_springs", "tight_winding", "master_keys"]},
	"late": {"crown": ["bayonet", "matchlock", "flintlock", "charge", "charges", "pouch", "armour", "quadrant"],
		"brood": ["nb_pack_hunt", "nb_long_spit", "nb_slither", "nb_battering_horns", "nb_fog", "nb_miasma", "nb_updraft"],
		"clockwork": ["shield_wall", "high_leap", "long_chain", "owl_morph", "tempered_springs", "tight_winding", "master_keys", "long_arms", "heavy_weights"]},
}
const FRONT := ["brute", "tyrant_challenger", "raptor", "storm_challenger", "tyrannosaur", "cuirassier", "dragoon", "dismounted", "musketeer"]
const GUNS := ["cannon", "mortar"]
const RIDERS := ["cuirassier", "dragoon"]
const FIGHT_FOR := 180.0
const APPROACH := 75.0
const CONTACT := 300.0

const NOT_FIGHTING := ["band", "band_fifer", "band_piper", "missionary", "winder", "great_winder"]
const CW_FRONT := ["pendulum", "brass_serpent", "clock_soldier", "springer"]
const CW_BACK := ["netter", "ballista", "great_winder"]
const CW_AIR := ["ticking_owl", "cuckoo"]
var fac := ["crown", "brood"]   # the two sides' factions (team 0 = side A, team 1 = side B)
var _wide := false         # (ground "set": the Crown's foot in a line two deep)
var _setup := false        # (ground "block": set by hand in the open field's close block)
var _orig := {}            # Unit -> [its kind when placed, its value] (a Horseman unhorsed is an Officer, at the Horseman's price)
var _ramp_cache := {}
var _field_cache := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find(":")
		if i > 0:
			args[a.substr(0, i)] = a.substr(i + 1)
		else:
			args[a] = "1"
	if args.has("out"):
		_out = FileAccess.open(String(args["out"]), FileAccess.READ_WRITE if FileAccess.file_exists(String(args["out"])) else FileAccess.WRITE)
		if _out:
			_out.seek_end()
	shots = String(args.get("shots", ""))
	_run.call_deferred()


func _run() -> void:
	if args.has("probe"):
		for m in String(args["probe"]).split(","):
			await _start(1, m)
			_field_cache.clear()
			_ramp_cache.clear()
			print("PROBE %s size %dx%d" % [m, Game.W, Game.H])
			_field()
			_ramp()
			var far := 0
			for i in g.ramp.size():
				if g.ramp[i] != 0:
					var cc := Vector2i(i % Game.W, i / Game.W)
					var dmin := 999.0
					for st in g.starts:
						dmin = minf(dmin, Vector2(st).distance_to(Vector2(cc)))
					if dmin > 24.0:
						far += 1
			print("ramp cells %d far from the starts %d; starts %s" % [g.ramp.count(1) + g.ramp.count(2) + g.ramp.count(3), far, str(g.starts)])
		quit(0)
		return
	if args.has("prices"):
		fac = ["crown", "brood"]
		await _start(1, "dune_sea")
		var out := {}
		for band in TECH:
			for k in TECH[band]["crown"]:
				g.players[0]["tech"][k] = true
			var row := {}
			for k in ["musketeer", "cannon", "mortar", "cuirassier", "dragoon", "dismounted", "band", "band_fifer", "band_piper", "missionary"]:
				row[k] = price(0, k)
			for k in ["raptor", "spitter", "brute", "tyrant_challenger", "venom_challenger", "storm_challenger", "mist_toad", "tyrannosaur"]:
				row[k] = price(1, k)
			out[band] = row
		fac = ["clockwork", "brood"]
		await _start(1, "dune_sea")
		var cw := {}
		for k in ["winder", "clock_soldier", "springer", "netter", "pendulum", "ballista", "brass_serpent", "great_winder", "cuckoo", "ticking_owl"]:
			cw[k] = price(0, k)
		out["clockwork"] = cw
		print("PRICES " + JSON.stringify(out))
		quit(0)
		return
	var jobs: Array = []
	if args.has("jobs"):
		var f := FileAccess.open(String(args["jobs"]), FileAccess.READ)
		while f and not f.eof_reached():
			var ln := f.get_line().strip_edges()
			if ln != "" and not ln.begins_with("#"):
				jobs.append(ln.split(" ", false))
	else:
		if args.has("fa"):
			jobs.append([String(args["fa"]), String(args.get("ca", "")), String(args.get("fb", "brood")), String(args.get("cb", "")),
				String(args.get("size", "1500")), String(args.get("ground", "open")), String(args.get("seed", "0"))])
		else:
			jobs.append([String(args.get("crown", "MCH")), String(args.get("brood", "R1S1")), String(args.get("size", "1500")),
				String(args.get("ground", "open")), String(args.get("seed", "0"))])
	for j in jobs:
		if j.size() == 5:
			j = ["crown", j[0], "brood", j[1], j[2], j[3], j[4]]         # (the old Crown v Brood line)
		fac = [String(j[0]), String(j[2])]
		var r: Dictionary = await _fight(String(j[1]), String(j[3]), int(j[4]), String(j[5]), int(j[6]))
		print("ROW " + JSON.stringify(r))
		if _out:
			_out.store_line(JSON.stringify(r))
			_out.flush()
	if main:
		main.queue_free()
		await process_frame
	quit(0)


# ------------------------------------------------------------------ the match

func _start(sd: int, map: String) -> void:
	if main != null:
		main.queue_free()
		await process_frame
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(sd)
	main.start({"map": map, "seed": 4242, "slots": [
		{"who": "hard", "faction": fac[0], "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": fac[1], "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	g = main.game
	g.path_budget_us = 1 << 40           # (no time limit on the path queue: the same fight every run)
	if g.hud:
		g.hud.countdown = 0.0
		if shots == "":
			g.hud.visible = false
	if shots != "":
		if g.hud:
			g.hud.visible = false
		if g.spectator:
			g.spectator.process_mode = Node.PROCESS_MODE_DISABLED
		if g.controls:
			g.controls.process_mode = Node.PROCESS_MODE_DISABLED
	paused = false
	if Music.me:
		Music.me._faction = ""


func _ai(t: int) -> AI:
	for a in g.ais:
		if a.team == t:
			return a
	return null


func _broke() -> void:
	for t in 2:
		g.players[t]["gold"] = 0
		g.players[t]["res2"] = 0.0


func _wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end and not g.over:
		_broke()
		await physics_frame


func _alive(list: Array) -> Array:
	return list.filter(func(u) -> bool: return is_instance_valid(u) and not u.dead)


func _fighters(list: Array) -> Array:
	return _alive(list).filter(func(u: Unit) -> bool: return not String(_orig.get(u, [u.kind])[0]) in NOT_FIGHTING)


func _centre(list: Array, dflt: Vector2) -> Vector2:
	var a := _alive(list)
	if a.is_empty():
		return dflt
	var c := Vector2.ZERO
	for u in a:
		c += u.position
	return c / a.size()


# ------------------------------------------------------------------ prices

## The value of one unit of a kind for side t at the game's own prices (see the head of the file).
func price(t: int, k: String) -> float:
	var d: Dictionary = Defs.UNITS[k]
	if fac[t] == "brood":
		return (float(d["cost"]) + float(d.get("cost2", 0))) / maxf(1.0, float(d.get("spawn", 1)))
	if fac[t] == "clockwork":
		if k == Defs.SERPENT_KIND and args.has("serpgears"):
			return _serp_price()                 # (serpent-study: a grown Serpent, its gears at their own prices)
		var q: Array = g.unit_price(t, k)          # (cogs and Tension, one for one)
		return (float(q[0]) + float(q[1])) / maxf(1.0, float(d.get("spawn", 1)))
	var p: Array = g.unit_price(t, k)
	var v := float(p[0]) + float(p[1])
	if d.get("needs_horse", false) or k in RIDERS:
		v += float(Defs.UNITS["horse"]["cost"])
	if Defs.AMMO.has(k):
		v += float(Defs.ammo_load(k))
	elif k == "cannon" or k == "mortar":
		v += float(Defs.POWDER[k]) * Defs.ammo_price(k)
	return v


## How many of each kind make `budget` of this composition (whole eggs for the Brood's two-to-an-egg young).
func counts(t: int, mix: Dictionary, budget: float) -> Dictionary:
	var out := {}
	var left := budget
	var kinds: Array = mix.keys()
	kinds.sort_custom(func(a, b) -> bool: return price(t, a) > price(t, b))
	for k in kinds:
		if float(mix[k]) <= 0.0:
			continue
		var n := int(round(budget * float(mix[k]) / price(t, k)))
		if int(Defs.UNITS[k].get("spawn", 1)) > 1:
			n = int(round(n / 2.0)) * 2
		n = maxi(1, n)
		out[k] = n
		left -= n * price(t, k)
	# the cheapest kind takes up (or gives back) what is left, so the total is as near the budget as it goes
	var cheap: String = kinds[kinds.size() - 1]
	for k in kinds:
		if float(mix[k]) > 0.0 and price(t, k) < price(t, cheap):
			cheap = k
	var step := price(t, cheap) * (2.0 if int(Defs.UNITS[cheap].get("spawn", 1)) > 1 else 1.0)
	var guard := 0
	while left >= step * 0.5 and guard < 400:
		out[cheap] = int(out.get(cheap, 0)) + (2 if int(Defs.UNITS[cheap].get("spawn", 1)) > 1 else 1)
		left -= step
		guard += 1
	while left <= -step * 0.5 and int(out.get(cheap, 0)) > (2 if step > price(t, cheap) else 1) and guard < 800:
		out[cheap] = int(out[cheap]) - (2 if int(Defs.UNITS[cheap].get("spawn", 1)) > 1 else 1)
		left += step
		guard += 1
	return out


func value_of(t: int, n: Dictionary) -> float:
	var v := 0.0
	for k in n:
		v += price(t, k) * int(n[k])
	return v


# ------------------------------------------------------------------ the ground

func _free_near(p: Vector2, lv: int) -> Vector2:
	for r in 16:
		for i in maxi(1, r * 6):
			var q: Vector2 = p + Vector2.from_angle(TAU * i / maxf(1.0, r * 6.0)) * r * 9.0
			var c: Vector2i = g.cell_of(q)
			if g.in_map(c) and g._walkable(c) and g.ramp[g.idx(c)] == 0 and (lv < 0 or int(g.height[g.idx(c)]) == lv) and g._clear_at(q, 8.0, 0):
				return q
	return p


func _rect_ok(c: Vector2i, dv: Vector2i, a0: int, a1: int, half: int) -> bool:
	if not g.in_map(c):
		return false
	var lv := int(g.height[g.idx(c)])
	var perp := Vector2i(-dv.y, dv.x)
	for a in range(a0, a1):
		for b in range(-half, half + 1):
			var cc: Vector2i = c + dv * a + perp * b
			if not g.in_map(cc) or not g._walkable(cc) or g.ramp[g.idx(cc)] != 0 or int(g.height[g.idx(cc)]) != lv or g.solid[g.idx(cc)] != 0:
				return false
	return true


## The open field: the flat open rectangle (60 tiles long, 21 wide) nearest the map's middle. [middle, direction]
func _field() -> Array:
	var key := g.map_name if "map_name" in g else "m"
	if _field_cache.has(key):
		return _field_cache[key]
	var best := [Vector2(Game.W, Game.H) * Defs.TILE * 0.5, Vector2.RIGHT]
	var best_d := INF
	var mid := Vector2(Game.W, Game.H) * 0.5
	for half in [10, 8, 6]:
		for y in range(8, Game.H - 8):
			for x in range(8, Game.W - 8):
				var c := Vector2i(x, y)
				var dd: float = Vector2(c).distance_to(mid)
				if dd >= best_d:
					continue
				for dv in [Vector2i(1, 0), Vector2i(0, 1)]:
					if _rect_ok(c, dv, -30, 30, half):
						best_d = dd
						best = [g.cell_center(c), Vector2(dv)]
						break
		if best_d < INF:
			break
	_field_cache[key] = best
	print("LAB field %s dir %s" % [str(best[0]), str(best[1])])
	return best


## THE CHOKE: rock (terrain) right across the map through the field's middle, two tiles thick, with one gap 6 tiles wide.
func _make_choke(mid: Vector2, dir: Vector2) -> void:
	var c0: Vector2i = g.cell_of(mid)
	var dv := Vector2i(int(dir.x), int(dir.y))
	var perp := Vector2i(-dv.y, dv.x)
	for s in range(-200, 201):
		if absi(s) <= 3:
			continue          # (the gap: 6 tiles, -3..3 exclusive of the ends)
		for th in 2:
			var cc: Vector2i = c0 + perp * s + dv * th
			if g.in_map(cc) and g.solid[g.idx(cc)] == 0 and g.cliff[g.idx(cc)] == 0:
				g._mark(cc, Vector2i(1, 1), 1)
	if "_pq_cache" in g:
		g._pq_cache.clear()


## (clockwork-rework) A palisade row of side A's walls across `dir` at `at`, 26 tiles long (no gate).
func _make_palisade(at: Vector2, dir: Vector2) -> void:
	var c0: Vector2i = g.cell_of(at)
	var dv := Vector2i(int(round(dir.x)), int(round(dir.y)))
	var perp := Vector2i(-dv.y, dv.x)
	for s in range(-13, 14):
		var cc: Vector2i = c0 + perp * s
		if g.in_map(cc) and g.solid[g.idx(cc)] == 0 and g.cliff[g.idx(cc)] == 0 and g.water[g.idx(cc)] == 0:
			g._add_building("wall", 0, cc, true)
	if "_pq_cache" in g:
		g._pq_cache.clear()


## THE RAMP: the ramp nearest the map's middle with flat room above it and below it. [top spot, bottom spot, up direction]
func _ramp() -> Array:
	var key := g.map_name if "map_name" in g else "m"
	if _ramp_cache.has(key):
		return _ramp_cache[key]
	var mid := Vector2(Game.W, Game.H) * 0.5
	var cands: Array = []
	for y in range(4, Game.H - 4):
		for x in range(4, Game.W - 4):
			var c := Vector2i(x, y)
			if g.ramp[g.idx(c)] == 0:
				continue
			# the way up: the neighbour step (4 ways, 6 cells out) that ends highest, the way down the lowest
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var hi: Vector2i = c + dv * 6
				var lo: Vector2i = c - dv * 6
				if not g.in_map(hi) or not g.in_map(lo) or g.ramp[g.idx(hi)] != 0 or g.ramp[g.idx(lo)] != 0:
					continue
				if int(g.height[g.idx(hi)]) <= int(g.height[g.idx(lo)]):
					continue
				cands.append([Vector2(c).distance_to(mid), c, dv])
	cands.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	var res := []
	var starts: Array = []
	for st in g.starts:
		starts.append(Vector2(st))
	for cd in cands:
		var c: Vector2i = cd[1]
		var dv: Vector2i = cd[2]
		if starts.any(func(s0: Vector2) -> bool: return s0.distance_to(Vector2(c)) < 24.0):
			continue          # (not a main's own ramp: the bases stay out of it)
		var hi: Vector2i = c
		while g.in_map(hi) and g.ramp[g.idx(hi)] != 0:
			hi += dv
		var lo: Vector2i = c
		while g.in_map(lo) and g.ramp[g.idx(lo)] != 0:
			lo -= dv
		var top: Vector2i = hi + dv * 4
		var bot: Vector2i = lo - dv * 7
		if _rect_ok(hi + dv, dv, 0, 7, 4) and _rect_ok(lo - dv, -dv, 0, 12, 5):
			res = [g.cell_center(top), g.cell_center(bot), Vector2(dv)]
			break
	if res.is_empty():
		res = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	_ramp_cache[key] = res
	print("LAB ramp top %s bottom %s up %s" % [str(res[0]), str(res[1]), str(res[2])])
	return res


# ------------------------------------------------------------------ placing the armies

func _add(k: String, team: int, p: Vector2, lv: int, list: Array, kit: Dictionary) -> Unit:
	var u: Unit = g._add_unit(k, team, _free_near(p, lv))
	u.auto_work = false
	if not kit.is_empty():
		u.set_kit(kit)
	if k == Defs.SERPENT_KIND and args.has("serpgears"):
		u.serp["g"] = _serp_gears()
		BrassSerpent.apply(u)
		u.hp = u.max_hp
		BrassSerpent.reset_trail(u)
	_orig[u] = [k, price(team, k)]
	list.append(u)
	return u


## A block of kinds in rows, `dir` pointing at the enemy, starting `back` px behind `at`.
func _block(kinds: Array, n: Dictionary, team: int, at: Vector2, dir: Vector2, lv: int, list: Array, rng: RandomNumberGenerator, back: float) -> float:
	var perp := Vector2(-dir.y, dir.x)
	var depth := back
	for k in kinds:
		var c: int = int(n.get(k, 0))
		if c <= 0:
			continue
		var sp := 34.0 if k in ["brute", "venom_challenger", "mist_toad", "cuirassier", "dragoon", "tyrannosaur"] else 22.0
		if k in ["pendulum", "ballista", "great_winder", "brass_serpent", "ticking_owl"]:
			sp = 44.0
		if k in GUNS:
			sp = 64.0
		var cols := maxi(1, int(ceil(sqrt(c * 3.0)))) if not k in GUNS else mini(c, 6)
		if _wide and team == 0 and k in ["musketeer", "dismounted", "clock_soldier", "pendulum", "springer", "brass_serpent"]:
			cols = maxi(1, int(ceil(c / 2.0)))       # (the formed line: two ranks)
			sp = maxf(24.0, sp * 0.8)
		var kit: Dictionary = g.kit_all(team, k) if fac[team] == "crown" else {}
		for i in c:
			var row := i / cols
			var col := i % cols
			var p: Vector2 = at - dir * (depth + row * sp) + perp * ((col - (cols - 1) / 2.0) * sp)
			p += Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
			_add(k, team, p, lv, list, kit)
		depth += (int(ceil(float(c) / cols)) + 0.6) * sp
	return depth


func _place(team: int, n: Dictionary, at: Vector2, dir: Vector2, lv: int, rng: RandomNumberGenerator) -> Array:
	var list: Array = []
	var perp := Vector2(-dir.y, dir.x)
	if fac[team] == "clockwork":
		var d := _block(CW_FRONT, n, team, at, dir, lv, list, rng, 0.0)
		d = _block(CW_BACK, n, team, at, dir, lv, list, rng, d + 10.0)
		d = _block(["winder"], n, team, at, dir, lv, list, rng, d + 6.0)
		_block(CW_AIR, n, team, at, dir, lv, list, rng, d + 20.0)
	elif fac[team] == "crown":
		var d := _block(["musketeer", "dismounted"], n, team, at, dir, lv, list, rng, 0.0)
		d = _block(["band", "band_fifer", "band_piper", "missionary"], n, team, at, dir, lv, list, rng, d + 10.0)
		_block(["cannon", "mortar"], n, team, at, dir, lv, list, rng, d + 40.0)
		# the riders on the flanks
		for k in RIDERS:
			var c := int(n.get(k, 0))
			var kit: Dictionary = g.kit_all(team, k)
			for i in c:
				var side := 1.0 if i % 2 == 0 else -1.0
				var p: Vector2 = at + perp * side * (170.0 + float(i / 2 % 4) * 34.0) - dir * (float(i / 8) * 34.0 + 20.0)
				_add(k, team, p, lv, list, kit)
	else:
		var d := _block(["tyrannosaur", "brute", "tyrant_challenger", "storm_challenger", "raptor"], n, team, at, dir, lv, list, rng, 0.0)
		_block(["mist_toad", "venom_challenger", "spitter"], n, team, at, dir, lv, list, rng, d + 10.0)
	return list


# ------------------------------------------------------------------ one fight

func _size_band(size: int) -> String:
	if size < 0:
		return "late"            # (an army at the supply cap: late research)
	return "early" if size < 1000 else ("mid" if size < 2500 else "late")


func supply_of(n: Dictionary) -> int:
	var s := 0
	for k in n:
		s += int(Defs.UNITS[k]["supply"]) * int(n[k])
	return s


## EQUAL SUPPLY (a size below 0: -150 = 150 supply each): the composition's value shares kept, the army made as big as
## `sup` supply allows (the late game at the cap, where supply, not money, is the limit).
func counts_supply(t: int, mix: Dictionary, sup: int) -> Dictionary:
	var b := 4000.0
	var n := counts(t, mix, b)
	for i in 6:
		b *= float(sup) / maxf(1.0, float(supply_of(n)))
		n = counts(t, mix, b)
	return n


func _fight(cc: String, bc: String, size: int, ground: String, sd: int) -> Dictionary:
	var cvb: bool = fac[0] == "crown" and fac[1] == "brood"      # (the old Crown v Brood rows keep their old fields)
	var map := String(args.get("map", "dune_sea"))
	if ground in ["up", "down"]:
		map = String(args.get("rampmap", "jade_wilds"))      # (a ramp out in the open, away from both bases)
	var wall0 := Time.get_ticks_msec()
	await _start(9000 + sd * 7919 + size, map)
	var band := _size_band(size)
	for t in 2:
		for k in TECH[band][fac[t]]:
			g.players[t]["tech"][k] = true
	var ca: AI = _ai(0)
	var ba: AI = _ai(1)
	ca.peaceful = true
	ba.peaceful = true
	for a in [ca, ba]:
		if fac[a.team] == "crown" and a.has_method("line_ai"):
			a.line_ai()
	_broke()
	await _wait(1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + sd * 131 + size
	# where
	var fld := _field()
	var mid: Vector2 = fld[0]
	var dir: Vector2 = fld[1]
	var c_at: Vector2          # side A (team 0)
	var b_at: Vector2          # side B (team 1)
	var c_dir: Vector2         # side A faces this way (at side B)
	var hold := Vector2.INF    # the side holding: its spot
	var holder := -1
	match ground:
		"set":
			# (THE FORMED LINE: side A stands ready as a careful player sets it, a line two deep across the way side B
			# comes, its guns unlimbered behind it; side B comes at it. Against "open" this tells the fighting from the
			# numbers: the same armies, only side A's readiness differs)
			_wide = true
			c_at = mid - dir * 12.0 * Defs.TILE
			b_at = mid + dir * 22.0 * Defs.TILE
			c_dir = dir
			hold = c_at
			holder = 0
		"block":
			_setup = true
			c_at = mid - dir * 12.0 * Defs.TILE
			b_at = mid + dir * 22.0 * Defs.TILE
			c_dir = dir
			hold = c_at
			holder = 0
		"wall":
			# (clockwork-rework) THE WALLED LINE: as "set", with a palisade row two and a half tiles in front of side A
			# (its own, built), right across the way side B comes: Springers jump it, the rest must break it
			_wide = true
			c_at = mid - dir * 12.0 * Defs.TILE
			b_at = mid + dir * 22.0 * Defs.TILE
			c_dir = dir
			hold = c_at
			holder = 0
			_make_palisade(c_at + dir * 2.5 * Defs.TILE, dir)
		"choke":
			_make_choke(mid, dir)
			_wide = true
			c_at = mid - dir * 8.0 * Defs.TILE
			b_at = mid + dir * 26.0 * Defs.TILE
			c_dir = dir
			hold = c_at
			holder = 0
		"up", "down":
			var rp := _ramp()
			if rp[2] == Vector2.ZERO:
				return {"err": "no ramp", "fa": fac[0], "ca": cc, "fb": fac[1], "cb": bc, "size": size, "ground": ground, "seed": sd}
			var top: Vector2 = rp[0]
			var bot: Vector2 = rp[1]
			var up: Vector2 = rp[2]
			if ground == "up":
				_wide = true
				c_at = top
				b_at = bot - up * 4.0 * Defs.TILE
				c_dir = -up
				hold = top
				holder = 0
			else:
				b_at = top
				c_at = bot - up * 4.0 * Defs.TILE
				c_dir = up
				hold = top
				holder = 1
		_:
			c_at = mid - dir * 19.0 * Defs.TILE
			b_at = mid + dir * 19.0 * Defs.TILE
			c_dir = dir
	var lvc := int(g.height[g.idx(g.cell_of(c_at))])
	var lvb := int(g.height[g.idx(g.cell_of(b_at))])
	var cn := _counts_for(0, cc, float(size))
	var cv := value_of(0, cn)
	var bn := _counts_for(1, bc, cv if size > 0 else float(size))
	var bv := value_of(1, bn)
	var cl := _place(0, cn, c_at, c_dir, lvc, rng)
	var bl := _place(1, bn, b_at, -c_dir, lvb, rng)
	var lists := [cl, bl]
	# (`wind:<0..1>`: the Clockwork army starts the fight with this much wind, as one that marched across the map from its
	# gear ground; default full)
	if args.has("wind"):
		for t in 2:
			if fac[t] == "clockwork":
				for u in lists[t]:
					if not u.is_worker() and not u.is_air():
						u.wind = clampf(float(args["wind"]), 0.01, 1.0)
	# (the Clockwork: its home Winders go, so only the army's own Winders wind it)
	for t in 2:
		if fac[t] == "clockwork":
			for u in g.units.duplicate():
				if is_instance_valid(u) and u.team == t and not u.dead and not lists[t].has(u):
					u.die()
	# THE SET SIDE: who stands as set by hand (none on the open field)
	var set_side := -1
	if _wide or _setup:
		set_side = 0
	elif ground == "down" and fac[1] != "brood":
		set_side = 1          # (a Crown or Clockwork on the ramp's top is set by hand; the Brood holds it by its computer)
	var set_at := {}           # (the set side: each man's place)
	if set_side >= 0:
		_wide = false
		_setup = false
		for u in lists[set_side]:
			set_at[u] = u.position
			if fac[set_side] == "crown" and u.kind in GUNS:
				u.cmd_deploy()
			elif u.kind in CW_AIR or u.kind == "winder" or u.kind == "great_winder":
				pass
			else:
				u.cmd_hold()
	await _wait(0.6)
	# hand each army to its computer as a wave
	var cl_t: Vector2 = hold if holder == 0 else _centre(bl, b_at)
	var bl_t: Vector2 = hold if holder == 1 else _centre(cl, c_at)
	var ais := [ca, ba]
	var tgt := [cl_t, bl_t]
	for t in 2:
		if set_side == t:
			ais[t].process_mode = Node.PROCESS_MODE_DISABLED       # (the set side: its computer has no say over it)
		else:
			_send(t, ais[t], lists[t], tgt[t], lists[1 - t])
	var t0: float = g.clock
	var contact := -1.0
	var pulls := [0, 0]
	var gside := 0 if fac[0] == "crown" else (1 if fac[1] == "crown" else -1)      # (the guns counted: side A's if a Crown)
	var guns: Array = [] if gside < 0 else lists[gside].filter(func(u: Unit) -> bool: return u.kind in GUNS)
	var guns_set_contact := -1
	var guns_set_10 := -1
	var guns_fired_20 := -1
	var ffk := {}
	var ffb := {}
	var wind_down := [{}, {}]       # Clockwork units seen run down (wind 0) in the fight
	var wind_low := [{}, {}]        # ... under a quarter
	var shot_n := 0
	var next_shot := 0.0
	var serp := {}                  # (serpent-study) the Brass Serpents' trace: SerpTrace below
	for t in 2:
		if fac[t] == "clockwork":
			for u in lists[t]:
				if u.kind == Defs.SERPENT_KIND:
					serp[u] = {"t": t, "g0": BrassSerpent.gears(u).size(), "life": -1.0, "first": -1.0, "n": 0, "idle": 0,
						"gap": 0.0, "gap_n": 0, "riders": 0, "slowed": 0, "gears_end": 0, "dmg": 0.0, "bites": 0}
	if not serp.is_empty() and args.has("serpcmd"):
		_serp_cmd(serp, lists)
	while not g.over:
		await _wait(0.5)
		if not serp.is_empty():
			_serp_trace(serp, lists, contact, t0)
		var cf := _fighters(cl)
		var bf := _fighters(bl)
		for u in _alive(cl):
			if u.friendly_kills > 0:
				ffk[u] = u.friendly_kills       # (our own men a blow finished off: splash from guns and mortars)
		for u in _alive(bl):
			if u.friendly_kills > 0:
				ffb[u] = u.friendly_kills
		for t in 2:
			if fac[t] == "clockwork":
				for u in _alive(lists[t]):
					if u.powered_down():
						wind_down[t][u] = true
					if u.wind < 0.25 and not u.is_worker() and not u.is_air():
						wind_low[t][u] = true
		if args.has("debug"):
			var st := {}
			for u in _alive(cl):
				var key := "%s/%s/%s/%.1f" % [u.kind, u.order, "T" if u.target else "-", u.wind]
				st[key] = int(st.get(key, 0)) + 1
			var sb := {}
			for u in _alive(bl):
				var key := "%s/%s/%s/%.1f" % [u.kind, u.order, "T" if u.target else "-", u.wind]
				sb[key] = int(sb.get(key, 0)) + 1
			print("t %.1f A %s | B %s | att %s %s | push %s" % [g.clock - t0, str(st), str(sb), ca._attacking, ba._attacking,
				str([_push_phase(ais[0]), _push_phase(ais[1])])])
		if cf.is_empty() or bf.is_empty():
			break
		var cc_p := _centre(cf, c_at)
		var bc_p := _centre(bf, b_at)
		if contact < 0.0:
			var near := false
			for u in cf:
				for o in g.units_near(u.position, CONTACT):
					if o.team == 1 and not o.dead and o.position.distance_to(u.position) <= CONTACT and bl.has(o):
						near = true
						break
				if near:
					break
			if near:
				contact = g.clock
				guns_set_contact = _guns_set(guns)
			elif g.clock - t0 > APPROACH:
				# (nobody met: the holder goes at the other)
				hold = Vector2.INF
				holder = -1
		else:
			if guns_set_10 < 0 and g.clock - contact >= 10.0:
				guns_set_10 = _guns_set(guns)
			if guns_fired_20 < 0 and g.clock - contact >= 20.0:
				guns_fired_20 = guns.filter(func(u) -> bool: return is_instance_valid(u) and float(u.fired_t) >= contact).size()
			if g.clock - contact > FIGHT_FOR:
				break
		if contact < 0.0 and g.clock - t0 > APPROACH + 60.0:
			break
		# the holder keeps to its spot (its men fight whatever comes in reach); the other goes at it
		var goals := [hold if holder == 0 else bc_p, hold if holder == 1 else cc_p]
		for t in 2:
			if set_side == t:
				_keep_set(t, lists[t], lists[1 - t], set_at)
			else:
				pulls[t] += _keep(t, ais[t], lists[t], goals[t], lists[1 - t], holder == t, hold)
		if shots != "" and contact >= 0.0 and g.clock >= next_shot and shot_n < int(args.get("nshots", "6")):
			next_shot = g.clock + float(args.get("shotgap", "6"))
			await _shoot("%s_%s_%s_%s_%d_%s_s%d_%02d.jpg" % [fac[0], cc, fac[1], bc, size, ground, sd, shot_n], (cc_p + bc_p) * 0.5, size)
			shot_n += 1
	# the result
	for t in 2:
		if fac[t] == "clockwork" and ais[t].get("push") is LabPush:
			pulls[t] += int(ais[t].get("push").would)     # (the retreats its push wanted, taken away)
	var r := {}
	if cvb:
		r["crown"] = cc
		r["brood"] = bc
	r.merge({"fa": fac[0], "ca": cc, "fb": fac[1], "cb": bc, "size": size, "ground": ground, "seed": sd, "band": band,
		"crown_n": cn, "brood_n": bn, "crown_value": cv, "brood_value": bv, "crown_supply": supply_of(cn), "brood_supply": supply_of(bn),
		"contact": snappedf(contact - t0, 0.5) if contact >= 0.0 else -1.0,
		"time": snappedf(g.clock - (contact if contact >= 0.0 else t0), 0.5), "pulls": pulls,
		"guns": guns.size(), "guns_set_contact": guns_set_contact, "guns_set_10": guns_set_10, "guns_fired_20": guns_fired_20})
	for side in [["c", cl, 0], ["b", bl, 1]]:
		var lost := 0.0
		var left := 0.0
		var left_hp := 0.0
		var lost_k := {}
		var alive_k := {}
		for u in side[1]:
			var ok: String = _orig[u][0]
			var p: float = _orig[u][1]
			if not is_instance_valid(u) or u.dead:
				lost += p
				lost_k[ok] = int(lost_k.get(ok, 0)) + 1
			else:
				left += p
				left_hp += p * clampf(u.hp / maxf(1.0, u.max_hp), 0.0, 1.0)
				alive_k[ok] = int(alive_k.get(ok, 0)) + 1
		r[side[0] + "_lost"] = lost
		r[side[0] + "_left"] = left
		r[side[0] + "_left_hp"] = snappedf(left_hp, 0.1)
		r[side[0] + "_lost_k"] = lost_k
		r[side[0] + "_alive_k"] = alive_k
	var cfe := _fighters(cl).is_empty()
	var bfe := _fighters(bl).is_empty()
	var wa := "crown" if cvb else "a"
	var wb := "brood" if cvb else "b"
	var w := "draw"
	if bfe and not cfe:
		w = wa
	elif cfe and not bfe:
		w = wb
	elif not cfe and not bfe:
		# time: the side with clearly more left (health counted) is ahead
		var cs: float = r["c_left_hp"] / maxf(1.0, cv)
		var bs: float = r["b_left_hp"] / maxf(1.0, bv)
		w = (wa + "_t") if cs > bs + 0.1 else ((wb + "_t") if bs > cs + 0.1 else "draw")
	r["winner"] = w
	# the score: side A's share of the fight by value (0 = all side A lost, nothing of side B's; 1 = the reverse): what
	# side B lost over what both lost
	r["score"] = snappedf(r["b_lost"] / maxf(1.0, r["b_lost"] + r["c_lost"]), 0.001)
	r["trade"] = snappedf(r["b_lost"] / maxf(1.0, r["c_lost"]), 0.01)       # value side A killed per value it lost
	var lk: Dictionary = r["c_lost_k"] if gside <= 0 else r["b_lost_k"]
	r["riders_lost"] = 0
	for k in RIDERS:
		r["riders_lost"] += int(lk.get(k, 0)) if gside >= 0 else 0
	var ff := 0
	for u in ffk:
		ff += int(ffk[u])
	r["c_friendly_kills"] = ff
	ff = 0
	for u in ffb:
		ff += int(ffb[u])
	r["b_friendly_kills"] = ff
	r["guns_lost"] = (int(lk.get("cannon", 0)) + int(lk.get("mortar", 0))) if gside >= 0 else 0
	if not cvb:
		# (the Clockwork's wind: how many of its constructs ran down, and how many got under a quarter)
		r["wind_down"] = [wind_down[0].size(), wind_down[1].size()]
		r["wind_low"] = [wind_low[0].size(), wind_low[1].size()]
	_orig.clear()
	if args.has("wind"):
		r["wind0"] = float(args["wind"])
	if not serp.is_empty():
		r["serp"] = _serp_sum(serp, contact, t0)
	# (brood-devour: the Brood's casts, bodies eaten and frenzies in this fight, then cleared for the next)
	r["spells"] = BroodSpells.counts.duplicate(true)
	r["devour"] = BroodSpells.devoured.duplicate(true)
	BroodSpells.counts.clear()
	BroodSpells.devoured.clear()
	r["map"] = map
	r["wall_s"] = snappedf((Time.get_ticks_msec() - wall0) / 1000.0, 0.1)
	r["ver"] = String(ProjectSettings.get_setting("application/config/version", ""))
	return r


## How many of each kind side t gets for this comp and budget (the Brood's Tyrant Sire: one, at his price, the rest the
## comp's other kinds).
func _counts_for(t: int, comp: String, budget: float) -> Dictionary:
	var mix: Dictionary = COMPS[fac[t]][comp]
	if budget < 0:     # size -N: the army as big as N supply allows (the battle-matrix's "at the cap")
		var sup := int(-budget)
		if mix.has("tyrannosaur"):
			var rest2 := mix.duplicate()
			rest2.erase("tyrannosaur")
			var n2 := counts_supply(t, rest2, sup - int(Defs.UNITS["tyrannosaur"]["supply"]))
			n2["tyrannosaur"] = 1
			return n2
		return counts_supply(t, mix, sup)
	if mix.has("tyrannosaur"):
		var rest := mix.duplicate()
		rest.erase("tyrannosaur")
		var n := counts(t, rest, budget - price(t, "tyrannosaur"))
		n["tyrannosaur"] = 1
		return n
	return counts(t, mix, budget)


## Hand an army to its computer as a wave.
func _send(t: int, a: AI, list: Array, goal: Vector2, foes: Array) -> void:
	match fac[t]:
		"crown":
			_crown_wave(a, list, goal, true)
		"brood":
			_brood_wave(a, list, goal, true)
		"clockwork":
			_cw_wave(a, list, goal, foes)


## Keep a wave going (the retreat taken away); returns 1 when its computer had pulled it back (a "pull").
func _keep(t: int, a: AI, list: Array, goal: Vector2, foes: Array, holding: bool, hold: Vector2) -> int:
	match fac[t]:
		"crown":
			_dragoons(list, goal)
			if not a._attacking:
				var rest := _alive(list).filter(func(u: Unit) -> bool: return not _is_dragoon(u))
				_crown_wave(a, rest, goal, true)
				return 0 if rest.is_empty() else 1
			a._wave_target = goal
			for u in _alive(list):
				if _is_dragoon(u):
					continue
				a._wave_set[u] = true
				if u.order == "idle" and u.target == null and not u.deploys() and (not holding or u.position.distance_to(hold) > 10.0 * Defs.TILE):
					u.cmd_move(goal, true)
			return 0
		"brood":
			if not a._attacking:
				_brood_wave(a, _alive(list), goal, true)
				return 1
			a._wave_target = goal
			for u in _alive(list):
				if not a._wave.has(u):
					a._wave.append(u)
				if u.order == "idle" and u.target == null:
					u.cmd_move(goal, true)
			return 0
		"clockwork":
			return _cw_keep(a, list, goal, foes)
	return 0


## THE SET SIDE (set, choke, up; down for a Crown or Clockwork on top): it stands as it was set, as a player's line on
## HOLD; nobody walks off (its computer has no say over it). Riders go at whatever comes within 5 tiles of them; the
## Clockwork's Winders wind and mend the line (the lowest wind first), its flyers go at the enemy.
func _keep_set(t: int, list: Array, foes: Array, set_at: Dictionary) -> void:
	var fc := _centre(_fighters(foes), Vector2.INF)
	var nl := {}          # (the enemies within 8 tiles of any of the melee line)
	if fac[t] != "crown":
		for u in _alive(list):
			if float(u.d.get("range", 0)) >= 60.0 or u.is_worker() or u.is_air():
				continue
			for o in g.units_near(u.position, 8.0 * Defs.TILE):
				if o.team != t and not o.dead and foes.has(o) and o.position.distance_to(u.position) < 8.0 * Defs.TILE:
					nl[o] = true
	var near_line: Array = nl.keys()
	for u in _alive(list):
		var sp: Vector2 = set_at.get(u, u.position)
		if u.kind in RIDERS:
			if u.target == null and u.order != "amove":
				for o in g.units_near(u.position, 5.0 * Defs.TILE):
					if o.team != t and not o.dead and foes.has(o) and o.position.distance_to(u.position) < 5.0 * Defs.TILE:
						u.cmd_move(o.position, true)
						break
			continue
		if u.kind in CW_AIR:
			if u.order == "idle" and u.target == null and fc != Vector2.INF:
				u.cmd_move(fc, true)
			continue
		if u.kind == "winder":
			if u.order != "repair":
				var best: Unit = null
				var bs := 0.95
				for o in _alive(list):
					if o == u or o.is_worker() or o.is_air() or String(o.d["faction"]) != "clockwork" or o.kind == "great_winder":
						continue
					var need: float = minf(o.wind, o.hp / maxf(1.0, o.max_hp) + 0.3)
					if need < bs and o.position.distance_to(u.position) < 14.0 * Defs.TILE:
						bs = need
						best = o
				if best != null:
					u.cmd_repair(best)
				elif u.position.distance_to(sp) > 3.0 * Defs.TILE:
					u.cmd_move(sp)
			continue
		if u.kind == "great_winder":
			if u.order == "idle" and u.position.distance_to(sp) > 3.0 * Defs.TILE:
				u.cmd_move(sp)
			continue
		if fac[t] == "crown" and u.deploys():
			if u.tesla_mode == "packed" and u.order == "idle":
				u.cmd_deploy()
			continue
		if fac[t] != "crown" and float(u.d.get("range", 0)) < 60.0:
			# (a MELEE line (the Clockwork's Soldiers, Pendulums, Serpents; the Brood's) set by hand: on HOLD it only
			# strikes what walks into its blade, and shooters and riders shot it to pieces from out of reach (the first
			# run of the Clockwork's set line: 0 of 432). A careful player's melee line goes out TOGETHER at what comes
			# near any of it (8 tiles: beyond a Musketeer's reach), each man at the nearest, never chasing past 14 tiles
			# from his place, and walks back to it when nothing is near.)
			if u.target != null and is_instance_valid(u.target) and not u.target.dead and u.position.distance_to(sp) < 14.0 * Defs.TILE:
				continue
			var near: Unit = null
			var nd := 12.0 * Defs.TILE
			for o in near_line:
				if not is_instance_valid(o) or o.dead or (o.is_air() and not u.can_hit(o)):
					continue
				var dd: float = o.position.distance_to(u.position)
				if dd < nd and o.position.distance_to(sp) < 14.0 * Defs.TILE:
					nd = dd
					near = o
			if near != null:
				if u.order != "attack" or u.target != near:
					u.cmd_attack(near)
				continue
			if u.position.distance_to(sp) > 2.0 * Defs.TILE and u.order != "move":
				u.cmd_move(sp)
			elif u.position.distance_to(sp) <= 2.0 * Defs.TILE and u.order != "hold":
				u.cmd_hold()
			continue
		if u.target == null and u.order != "hold" and u.position.distance_to(sp) > 3.0 * Defs.TILE:
			u.cmd_move(sp)
		elif u.order == "idle":
			u.cmd_hold()


# ------------------------------------------------------------------ the Clockwork's push

const CwPushS := preload("res://scripts/ai_cw_push.gd")


## The lab's push: the computer's own push (scripts/ai_cw_push.gd) with its RETREAT taken away, as the other computers'
## waves have theirs taken away (the lab sends them in again). Sending a retreated push in again made it turn about every
## half second (26 retreats in 24 s: a man walking home does not fight); here it never turns, and the times it WOULD have
## turned are counted ("pulls", as the other sides' pulls).
class LabPush extends "res://scripts/ai_cw_push.gd":
	var would := 0
	var _w_t := -99.0

	func _should_retreat() -> bool:
		# the reasons it weighs, without the turning: counted once per 3 s at most
		var fighters: Array = units.filter(func(u: Unit) -> bool: return u.kind != Defs.GREAT_WINDER_KIND)
		var now := _value(units)
		var fv := _value(_foes_near(_front_centre(), LOOK + 120.0))
		var want: bool = fighters.size() < MIN_LEFT or now < value_in * GRIND or (fv > now * OUTNUMBERED and fv > 300.0) \
			or (now < value_in * (1.0 - LOST_SHARE) and now < fv * RETREAT_K)
		if want and game.clock - _w_t > 3.0:
			_w_t = game.clock
			would += 1
		return false


func _push_phase(a: AI) -> String:
	var p = a.get("push")
	return "-" if p == null else ("<%s %d>" % [p.phase, p.units.size()])


func _cw_ground(list: Array) -> Array:
	return _alive(list).filter(func(u: Unit) -> bool: return not u.is_air() and not u.is_worker())


func _cw_wave(a: AI, list: Array, goal: Vector2, foes: Array) -> void:
	var old = a.get("push")
	var pc: Dictionary = {}
	if old != null:
		pc = (old.cfg as Dictionary).duplicate(true)
	elif a.get("ARMY_PUSH") != null:
		pc = (a.get("ARMY_PUSH") as Dictionary).duplicate(true)
	var push := LabPush.new(a, pc)
	if old != null:
		push.gate = old.gate
	a.set("push", push)
	var ground := _cw_ground(list)
	if not ground.is_empty():
		push._launch(ground)
	_cw_goal(push, foes)
	a.set("_escort", _alive(list).filter(func(u: Unit) -> bool: return u.kind == "winder"))
	for u in _alive(list):
		if u.is_air():
			u.cmd_move(goal, true)
		elif u.kind == "winder":
			u.cmd_move(goal - (goal - u.position).normalized() * 60.0)


func _cw_keep(a: AI, list: Array, goal: Vector2, foes: Array) -> int:
	var push = a.get("push")
	var n := 0
	if push == null or not (push is LabPush):
		_cw_wave(a, list, goal, foes)
		return 1
	var ground := _cw_ground(list)
	if ground.is_empty():
		pass
	elif push.phase == "" or push.phase == "back":
		push._launch(ground)
		n = 1
	else:
		for u in ground:
			if not push.units.has(u):
				push.units.append(u)
	_cw_goal(push, foes)
	a.set("_escort", _alive(list).filter(func(u: Unit) -> bool: return u.kind == "winder"))
	for u in _alive(list):
		if u.is_air() and u.order == "idle" and u.target == null:
			u.cmd_move(goal, true)
	_serp_drive(a.team, list, foes)
	return n


## The push's goal: the nearest enemy of the lab's (the computer's own pick is the enemy's base or a rooted creature, far
## off the field); the path is made again when the enemy moves.
func _cw_goal(push, foes: Array) -> void:
	var fa := _fighters(foes)
	if fa.is_empty():
		fa = _alive(foes)
	if fa.is_empty():
		return
	var from: Vector2 = push.anchor if push.anchor != Vector2.INF else _centre(push.units, Vector2.ZERO)
	var cur = push.goal_e
	if cur == null or not is_instance_valid(cur) or cur.dead or not foes.has(cur):
		var best: Unit = null
		var bd := INF
		for o in fa:
			var dd: float = o.position.distance_to(from)
			if dd < bd:
				bd = dd
				best = o
		push.goal_e = best
		push.goal = best.position
		push.path = PackedVector2Array()
	elif (cur as Unit).position.distance_to(push.goal) > 120.0:
		push.goal = (cur as Unit).position
		push.path = PackedVector2Array()
	push.path_t = g.clock - 1.0


func _guns_set(guns: Array) -> int:
	var n := 0
	for u in guns:
		if is_instance_valid(u) and not u.dead and u.tesla_mode == "deployed":
			n += 1
	return n


func _crown_wave(ca: AI, list: Array, goal: Vector2, send: bool) -> void:
	ca._attacking = true
	ca._wave_target = goal
	ca._wave_set.clear()
	for u in _alive(list):
		if _is_dragoon(u):
			if send:
				u.cmd_move(goal, true)    # (a Dragoon: the lab's, see _dragoons)
			continue
		ca._wave_set[u] = true
		if send and not (u.deploys() and u.tesla_mode != "packed"):
			u.cmd_move(goal, true)        # (a gun set up is left to the computer's gun code)


## THE DRAGOONS (battle-matrix-all, a lab fault found in battle-matrix: Dragoon armies scored 0 in every fight). The
## computer's wave counts only the men in `ready`; a Dragoon getting off his horse to fire drops out of it, the wave falls
## under 6 supply and the computer ends it and sends everyone home (AI._army "a lone survivor rides home"); the lab sent
## them in again: they rode to and fro, dismounting and mounting, and never fired (D: a pull every 1.7 s). The computer
## uses Dragoons only in its Dragoon raid, never in a wave. So the lab keeps them OUT of the computer's wave and drives
## them as a player would: attack-move at the enemy (they ride on, get off to fire at what comes in range, and on again).
func _is_dragoon(u: Unit) -> bool:
	return String(_orig.get(u, [u.kind])[0]) == "dragoon"


func _dragoons(list: Array, goal: Vector2) -> void:
	for u in _alive(list):
		if not _is_dragoon(u):
			continue
		if u.order in ["d_amove", "d_attack", "dismount", "mount", "attack", "hold"] or (u.target != null and is_instance_valid(u.target)):
			continue
		u.cmd_move(goal, true)


func _brood_wave(ba: AI, list: Array, goal: Vector2, send: bool) -> void:
	var al := _alive(list)
	ba._wave = al.duplicate()
	ba._wave_target = goal
	ba._wave_v0 = ba._value_of(al)
	ba._wave_t0 = g.clock
	ba._wave_kills0 = int(g.stats[1]["value_killed"])
	ba._wave_sup = 0
	for u in al:
		ba._wave_sup += int(u.d["supply"])
	ba._attacking = true
	if send:
		for u in al:
			u.cmd_move(goal, true)


# ------------------------------------------------------------------ pictures

func _shoot(file: String, at: Vector2, size: int) -> void:
	var cam: Camera2D = g.camera
	cam.position = at
	var z := 1.0 if size < 1000 else (0.8 if size < 2500 else 0.6)
	if args.has("shotz"):
		z = float(args["shotz"])          # (serpent-study: a wider picture, the Serpents left behind in it)
	cam.zoom = Vector2(z, z)
	cam.reset_smoothing()
	for i in 3:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(shots.path_join(file), 0.72)
	print("SHOT " + file)


# ------------------------------------------------------------------ (serpent-study) the Brass Serpents' trace

## Every half second, each Serpent of a Clockwork side: alive or not, its first target after contact, idle with nothing
## to bite, how far it stands behind its side's other fighters (from the enemy), own units riding its body, enemies slowed
## on it, its bites (metas from BrassSerpent._dealt). A measuring addition: docs/serpent_study.md.
func _serp_trace(serp: Dictionary, lists: Array, contact: float, t0: float) -> void:
	for u in serp.keys():
		var r: Dictionary = serp[u]
		if not is_instance_valid(u):
			continue
		if u.dead:
			if float(r["life"]) < 0.0:
				r["life"] = g.clock - (contact if contact >= 0.0 else t0)
			continue
		r["dmg"] = float(u.get_meta("serp_dmg", 0.0))
		r["bites"] = int(u.get_meta("serp_bites", 0))
		r["gears_end"] = BrassSerpent.gears(u).size()
		if contact < 0.0:
			continue
		r["n"] = int(r["n"]) + 1
		var tg = u.target
		if tg != null and is_instance_valid(tg) and not tg.dead:
			if float(r["first"]) < 0.0:
				r["first"] = g.clock - contact
		elif u.order == "idle":
			r["idle"] = int(r["idle"]) + 1
		var foes := _fighters(lists[1 - int(r["t"])])
		var mates := _fighters(lists[int(r["t"])]).filter(func(o: Unit) -> bool: return o.kind != Defs.SERPENT_KIND and not o.is_air())
		if not foes.is_empty():
			var fc := _centre(foes, u.position)
			if not mates.is_empty():
				var md := 0.0
				for o in mates:
					md += o.position.distance_to(fc)
				md /= mates.size()
				r["gap"] = float(r["gap"]) + (u.position.distance_to(fc) - md)
				r["gap_n"] = int(r["gap_n"]) + 1
		var on_me := 0
		var slowed := 0
		var segs := BrassSerpent.segments(u)
		for o in g.units_near(u.position, BrassSerpent.body_len(u) + 40.0):
			if o == u or o.dead or o.is_air():
				continue
			for sg in segs:
				if o.position.distance_to(sg[0]) <= float(sg[1]) + 4.0:
					if o.team == u.team and not o.is_worker():
						on_me += 1
					elif o.team != u.team:
						slowed += 1
					break
		r["riders"] = int(r["riders"]) + on_me
		r["slowed"] = int(r["slowed"]) + slowed


func _serp_sum(serp: Dictionary, contact: float, t0: float) -> Dictionary:
	var out := {"n": serp.size(), "g0": 0, "dead": 0, "life": 0.0, "never": 0, "first": 0.0, "idle": 0.0, "gap": 0.0,
		"riders": 0.0, "slowed": 0.0, "gears_end": 0, "dmg": 0.0, "bites": 0}
	var nf := 0
	var nn := 0
	var ng := 0
	for u in serp:
		var r: Dictionary = serp[u]
		out["g0"] = int(r["g0"])
		out["dmg"] += float(r["dmg"])
		out["bites"] += int(r["bites"])
		out["gears_end"] += int(r["gears_end"])
		if float(r["life"]) >= 0.0:
			out["dead"] += 1
			out["life"] += float(r["life"])
		if float(r["first"]) < 0.0:
			out["never"] += 1
		else:
			out["first"] += float(r["first"])
			nf += 1
		if int(r["n"]) > 0:
			out["idle"] += float(r["idle"]) / float(r["n"])
			out["riders"] += float(r["riders"]) / float(r["n"])
			out["slowed"] += float(r["slowed"]) / float(r["n"])
			nn += 1
		if int(r["gap_n"]) > 0:
			out["gap"] += float(r["gap"]) / float(r["gap_n"])
			ng += 1
	out["life"] = snappedf(out["life"] / maxf(1.0, out["dead"]), 0.5)
	out["first"] = snappedf(out["first"] / maxf(1.0, nf), 0.5)
	out["idle"] = snappedf(out["idle"] / maxf(1.0, nn), 0.01)
	out["riders"] = snappedf(out["riders"] / maxf(1.0, nn), 0.01)
	out["slowed"] = snappedf(out["slowed"] / maxf(1.0, nn), 0.01)
	out["gap"] = snappedf(out["gap"] / maxf(1.0, ng), 1.0)
	out["dmg"] = snappedf(out["dmg"], 1.0)
	return out


# ------------------------------------------------------------------ (serpent-study) Serpents deployed by hand
## `serpgears:16s` / `6s4b` / `6s10b`: every Serpent placed with these gears (counted at their prices: the head 75 cogs +
## 25 Tension, a small gear 15, a big one 35 + 10 Tension). `serphydra:2|3`: the Serpents placed are linked by twos or
## threes into Hydras before the fight (each Hydra keeps its value: the parts'). `serpcmd:<how>` drives them by hand
## instead of the push (which never orders them: ai_cw_push.gd _front_kind has no Serpent):
##   amove   every half second a Serpent with nothing to bite attack-moves at the enemy's fighters' middle (a player's
##           plain "go")
##   shoot   as amove, but it goes for the nearest enemy that SHOOTS (musket, spit, gun), the line's backs
##   screen  it walks 70 px ahead of its own side's other fighters toward the enemy and stays there (a moving wall);
##           at 120 px from an enemy it bites
##   ride    as screen, and its side's Clock Soldiers walk on its body (wound and carried as they march)
func _serp_gears() -> Array:
	var spec := String(args.get("serpgears", "6s"))
	var out: Array = []
	var num := ""
	for ch in spec:
		if ch >= "0" and ch <= "9":
			num += ch
		else:
			for i in int(num):
				out.append("b" if ch == "b" else "s")
			num = ""
	return out


func _serp_price() -> float:
	var v := float(Defs.SERPENT["head_cost"]) + float(Defs.UNITS[Defs.SERPENT_KIND]["tension"])
	for gg in _serp_gears():
		var d: Dictionary = Defs.UNITS[Defs.SERPENT_GEAR_B if gg == "b" else Defs.SERPENT_GEAR_S]
		v += float(d["cost"]) + float(d.get("tension", 0))
	return v


var _serp_how := ""


func _serp_cmd(serp: Dictionary, lists: Array) -> void:
	_serp_how = String(args.get("serpcmd", ""))
	var hn := int(args.get("serphydra", "0"))
	if hn >= 2:
		for t in 2:
			var ss: Array = lists[t].filter(func(o: Unit) -> bool: return is_instance_valid(o) and o.kind == Defs.SERPENT_KIND)
			var i := 0
			while i + 1 < ss.size():
				var h: Unit = ss[i]
				var n := 1
				while n < hn and i + n < ss.size():
					var o: Unit = ss[i + n]
					var ov: float = float(_orig[h][1]) + float(_orig[o][1])
					BrassSerpent.join(h, o)
					_orig[h] = [Defs.SERPENT_KIND, ov]
					_orig.erase(o)
					lists[t].erase(o)
					serp.erase(o)
					n += 1
				i += n
	for u in serp:
		u.set_meta("lab_serp", true)


## (called every half second from _keep's Clockwork part, after the push has given its orders)
func _serp_drive(t: int, list: Array, foes: Array) -> void:
	if _serp_how == "":
		return
	var ff := _fighters(foes).filter(func(o: Unit) -> bool: return not o.is_air())
	if ff.is_empty():
		return
	var fc := _centre(ff, Vector2.ZERO)
	var mates := _fighters(list).filter(func(o: Unit) -> bool: return o.kind != Defs.SERPENT_KIND and not o.is_air() and o.kind != "winder")
	var mc := _centre(mates, Vector2.INF) if not mates.is_empty() else Vector2.INF
	for u in _alive(list):
		if u.kind != Defs.SERPENT_KIND:
			continue
		var near: Unit = null
		var nd := INF
		for o in ff:
			var dd: float = o.position.distance_to(u.position)
			if dd < nd:
				nd = dd
				near = o
		match _serp_how:
			"amove":
				if u.target == null or not is_instance_valid(u.target) or u.target.dead:
					if u.order != "amove" or g.clock - float(u.get_meta("lab_o", -9.0)) > 2.0:
						u.cmd_move(fc, true)
						u.set_meta("lab_o", g.clock)
			"shoot":
				var best: Unit = null
				var bd := INF
				for o in ff:
					if float(o.d.get("range", 0)) < 60.0:
						continue
					var dd: float = o.position.distance_to(u.position)
					if dd < bd:
						bd = dd
						best = o
				if best == null:
					best = near
				if u.target != best and g.clock - float(u.get_meta("lab_o", -9.0)) > 1.0:
					u.cmd_attack(best)
					u.set_meta("lab_o", g.clock)
			"screen", "ride":
				if nd < 120.0 or mc == Vector2.INF:
					if u.target == null or not is_instance_valid(u.target) or u.target.dead:
						u.cmd_attack(near)
					continue
				var spot: Vector2 = mc + (fc - mc).normalized() * 70.0
				if u.position.distance_to(spot) > 30.0 and g.clock - float(u.get_meta("lab_o", -9.0)) > 1.0:
					u.cmd_move(spot, true)
					u.set_meta("lab_o", g.clock)
	if _serp_how == "ride":
		var ss: Array = _alive(list).filter(func(o: Unit) -> bool: return o.kind == Defs.SERPENT_KIND)
		if ss.is_empty():
			return
		var k := 0
		for u in mates:
			if u.kind != "clock_soldier" or (u.target != null and is_instance_valid(u.target) and not u.target.dead and u.position.distance_to(u.target.position) < 60.0):
				continue
			var s0: Unit = ss[k % ss.size()]
			k += 1
			var segs := BrassSerpent.segments(s0)
			if segs.is_empty():
				continue
			var spot: Vector2 = segs[(k * 3) % segs.size()][0]
			if u.position.distance_to(spot) > 14.0:
				u.cmd_move(spot, false)
