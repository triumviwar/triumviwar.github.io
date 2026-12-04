class_name AICwLinks
extends RefCounted
## THE CLOCKWORK COMPUTER LINKS ITS BASE (job clockwork-gear-links, docs/clockwork_gear_links.md; the rules: GearLinks).
## Once it holds two Clocktowers whose gear networks are apart, it lays a Regulator (100 cogs, 10 supply it would want
## anyway) where its ring JOINS them: meshing both on one level, or through a CLIFF SHAFT (its own reaching down or up, or a
## waiting one's far gear). When no single Regulator joins them, a STEPPING STONE: a Regulator linked to one network that
## brings it a good step nearer the other (by a shaft's far gear or its ring), on the way. A few at most; never with
## enemies near the spot or while the bank is held for a hall or the tech.
## `-- cwlinks:off` plays as before (the study's switch; `gearlinks:off` turns the rules and so this off too).
const FROM := 150.0             # s: not in the opening
const LOOK := 10.0              # s between looks
const MAX_LINKS := 5            # Regulators laid for links in a match
const BANK := 160               # cogs spare before one is laid (a Regulator is 100)
const FAR := 34.0               # tiles: networks farther apart than this are not chased
const STEP_GAIN := 3.0          # tiles a stepping stone must bring the networks nearer

static var _args: PackedStringArray = OS.get_cmdline_user_args()
static var _next := {}          # ai -> next look
static var _laid := {}          # ai -> Regulators laid for links
static var notes := {}          # ai -> [[clock, text]] (tests, the study)


static func on() -> bool:
	return GearLinks.on() and not _args.has("cwlinks:off")


static func _note(ai, s: String) -> void:
	if not notes.has(ai):
		notes[ai] = []
	(notes[ai] as Array).append([ai.game.clock, s])
	if ai.game.mlog:
		ai.game.mlog.add("%s %s [cwlinks]" % [ai.game.mlog.who(ai.team), s])


## Called from AIClockwork._build_up with the shared rules (Normal and up, gear mode).
static func tick(ai) -> void:
	if ai == null or ai.difficulty < 1 or not on() or ai.game.faction_of(ai.team) != "clockwork":
		return
	var g = ai.game
	if g.clock < FROM or g.clock < float(_next.get(ai, 0.0)):
		return
	_next[ai] = g.clock + LOOK
	if int(_laid.get(ai, 0)) >= MAX_LINKS or ai._busy_building(Defs.CW_SUPPLY):
		return
	var spare: int = ai._gold()
	if ai._keeping():
		spare -= ai._hall_keep()
	spare -= int(ai._reserve)
	if spare < BANK:
		return
	var plan := find(g, ai.team)
	if plan.is_empty():
		return
	var c: Vector2i = plan["cell"]
	if ai._enemy_near(g.cell_center(c), 420.0):
		return
	ai._construct(Defs.CW_SUPPLY, c)
	if ai._busy_building(Defs.CW_SUPPLY):
		_laid[ai] = int(_laid.get(ai, 0)) + 1
		_note(ai, "lays a Regulator to %s (%s)" % ["join two Clocktowers' gear networks" if plan["joins"] else "step toward another Clocktower's network", plan["how"]])


## Where a Regulator of team t would join two of its Clocktowers' gear networks (or step toward that): {"cell", "joins":
## bool, "how": text}; {} when nothing to do. Pure: the tests call it.
static func find(g: Game, t: int) -> Dictionary:
	var net: GearNet = g.gear_net
	# the networks that hold a Clocktower, and their buildings
	var nets := {}
	for b in net.linked:
		if not is_instance_valid(b) or b.dead or b.team != t or not net.net_of.has(b):
			continue
		var id: int = net.net_of[b]
		if int(net.towers_of.get(id, 0)) <= 0:
			continue
		if not nets.has(id):
			nets[id] = []
		(nets[id] as Array).append(b)
	if nets.size() < 2:
		return {}
	# the nearest pair of buildings of two networks
	var best_pair: Array = []
	var bd := INF
	var ids: Array = nets.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			for a in nets[ids[i]]:
				for b2 in nets[ids[j]]:
					var d: float = (a as Building).center().distance_to((b2 as Building).center())
					if d < bd:
						bd = d
						best_pair = [a, b2, ids[i], ids[j]]
	if best_pair.is_empty() or bd > FAR * float(Defs.TILE):
		return {}
	var A: Building = best_pair[0]
	var B: Building = best_pair[1]
	var ida: int = best_pair[2]
	var idb: int = best_pair[3]
	var size: Vector2i = Defs.BUILDINGS[Defs.CW_SUPPLY]["size"]
	var lo := Vector2i(mini(A.cell.x, B.cell.x) - 8, mini(A.cell.y, B.cell.y) - 8)
	var hi := Vector2i(maxi(A.cell.x, B.cell.x) + 8, maxi(A.cell.y, B.cell.y) + 8)
	var join := Vector2i(-1, -1)
	var jd := INF
	var step := Vector2i(-1, -1)
	var sd := bd / float(Defs.TILE) - STEP_GAIN
	var mid := (A.center() + B.center()) * 0.5
	g.econ_spot_begin(t, Defs.CW_SUPPLY)
	# (perf-phone: the box held up to 2,500 cells, each asked placement_problem and nets_joined: 100-300 ms in one tick on a
	# computer, about a second on the owner's phone. The same answer, sooner: the joining spot is the nearest to `mid` (the
	# first in row order among equals), so the cells are asked nearest first and the first that joins is it; only when none
	# joins are the stepping stones looked for, over every cell in row order as before, with the answers already asked kept.)
	var cells: Array = []
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c0 := Vector2i(x, y)
			if not g.in_map(c0) or not g.margin_free(c0, size):
				continue
			cells.append([(g.cell_center(c0)).distance_to(mid), y, x])
	var by_near := cells.duplicate()
	by_near.sort_custom(func(p: Array, q: Array) -> bool:
		if p[0] != q[0]:
			return p[0] < q[0]
		if p[1] != q[1]:
			return p[1] < q[1]
		return p[2] < q[2])
	var asked := {}             # cell -> the nets it joins, or null where placement_problem refuses it
	for e in by_near:
		var c1 := Vector2i(int(e[2]), int(e[1]))
		var j1 = null
		if g.placement_problem(t, Defs.CW_SUPPLY, c1, true) == "":
			j1 = net.nets_joined(t, Defs.CW_SUPPLY, c1, false)
		asked[c1] = j1
		if j1 != null and (j1 as Dictionary).has(ida) and (j1 as Dictionary).has(idb):
			jd = float(e[0])
			join = c1
			break
	for e in (cells if join.x < 0 else []):
		var c := Vector2i(int(e[2]), int(e[1]))
		var jv = asked[c] if asked.has(c) else null
		if not asked.has(c) and g.placement_problem(t, Defs.CW_SUPPLY, c, true) == "":
			jv = net.nets_joined(t, Defs.CW_SUPPLY, c, false)
		if jv == null:
			continue
		var joined: Dictionary = jv
		# a stepping stone: linked to one network, its ring (or its shaft's far gear) nearer the other
		var other: Array = nets[idb] if joined.has(ida) else (nets[ida] if joined.has(idb) else [])
		if other.is_empty():
			continue
		var reach_pt := g.cell_center(c)
		var st := GearLinks.site(g, Defs.CW_SUPPLY, c, false)
		var cand_d := INF
		for o in other:
			cand_d = minf(cand_d, reach_pt.distance_to((o as Building).center()) / float(Defs.TILE))
			if not st.is_empty():
				var f: Vector2 = st["far"]
				cand_d = minf(cand_d, Vector2(f.x, f.y * Game.FIELD_Y).distance_to((o as Building).center()) / float(Defs.TILE) - 2.0)
		if cand_d < sd:
			sd = cand_d
			step = c
	g.econ_spot_end()
	if join.x >= 0:
		var via := "by a cliff shaft" if not net.shaft_link(t, Defs.CW_SUPPLY, join, false).is_empty() or not GearLinks.site(g, Defs.CW_SUPPLY, join, false).is_empty() else "ring to ring"
		return {"cell": join, "joins": true, "how": via}
	if step.x >= 0:
		return {"cell": step, "joins": false, "how": "%.0f tiles left" % sd}
	return {}
