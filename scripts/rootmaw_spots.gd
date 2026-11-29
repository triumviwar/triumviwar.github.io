class_name RootmawSpots
extends Node2D
## ROOTMAW SPOTS (the owner, 2026-11-15; docs/brood_rootmaw_spots.md). With the other sides back on their original
## economy (2 Farms / 2 Cog Presses a hall, 0.38.12) the Brood keeps the only economy with a radius, made fair and easy:
##  - A COUNT like the others: each swamp holds so many Rootmaws, the Brood Mother's MAWS_QUEEN (3), a rooted Mound
##    Turtle's MAWS_TURTLE (2) (Defs.NB "maws_queen" / "maws_turtle"). A Rootmaw belongs to the swamp it roots on (where
##    swamps overlap, to the one with room: assign()); ROOT and morphing a grub into one are refused on a full swamp
##    (room_problem, from BroodRoot.place_problem). The Mother's and a turtle's card and the bar over them read
##    "ROOTMAWS 2/3" (label()).
##  - THE BEST SPOTS SHOWN (in the style of scripts/expansion_spots.gd: gold on the ground, the best brighter, small
##    squares on the minimap), to a Brood player only and only on his side's swamp: for every swamp with room, the
##    free spots where ALL its missing Rootmaws fit together (their circles clear of each other and of every Rootmaw
##    there), near the Mother or turtle, on open level ground, clear of the ramps and lanes (fit()). Brighter while
##    the player places a Rootmaw. NO SNAPPING (the owner: "I don't think snapping is necessary"): the marks only
##    guide. Settings.rootmaw_spots (SHOW ROOTMAW SPOTS, on by default). The Brood computer roots its Rootmaws on the
##    same spots (ai_brood_new.gd _nb_find_spot_go).
## Code-drawn (docs/art_style_inconsistency.md).

const GOLD := ExpansionSpots.GOLD
const SHADE := ExpansionSpots.SHADE
const CHECK := 0.5                 # seconds between looks for a change (a Rootmaw rooted, a turtle up, the Mother grown)

## (measuring only: tools/measure_rootmaw_fit.gd tries other circle radii without touching Defs.PIT_CLAIM)
static var r_test := 0.0

var game: Game
var shown: Array = []              # [{p: feet, rank: 1 best / 2, src: the Mother or turtle}] drawn now (tests)
var _t := 0.0
var _placing := false
var _key := "-"


# ------------------------------------------------------------------ the count

## How many Rootmaws a swamp source holds.
static func cap_of(u: Unit) -> int:
	return int(Defs.NB["maws_queen"]) if u.kind == BroodNew.QUEEN else int(Defs.NB["maws_turtle"])


## Side t's swamp sources: the Brood Mother and its Mound Turtles that are down (rooting or rooted; not up, not on their
## way up). In g.units order.
static func sources(g: Game, t: int) -> Array:
	var out: Array = []
	if not BroodNew.on(g, t):
		return out
	for u in g.units:
		if u.team != t or u.dead or not (u.kind == BroodNew.QUEEN or u.kind == BroodNew.TURTLE):
			continue
		if u.tesla_mode == "packed" or u.tesla_mode == "packing" or not BroodRoot.has_fp(u):
			continue
		out.append(u)
	return out


## Its swamp at its full reach would lie under a Rootmaw with its feet at p (its footprint's middle column, as
## BroodNew.maw_on_swamp; BroodNew.swamp_full; the swamp's own squashed circle, Game._update_swamp). margin: tiles kept in.
static func covers(g: Game, src: Unit, p: Vector2, margin := 0.0) -> bool:
	return _covers_at(BroodRoot.anchor(g, src) / Defs.TILE, BroodNew.swamp_full(src) - margin, p)


## covers() with the source's anchor (tiles) and reach worked out once (perf-late-brood: candidates() asks it for every
## cell of a swamp's square; the same sums, the two middle cells of the footprint, BroodNew.maw_mid_cells, written out).
static func _covers_at(a: Vector2, r: float, p: Vector2) -> bool:
	var c := BroodRoot.cell_for(BroodNew.MAW, p)
	var sz: Vector2i = BroodRoot.fp(BroodNew.MAW)[0]
	var mx := float(c.x + sz.x / 2) + 0.5 - a.x
	var y0 := c.y + sz.y / 2 - 1
	var dy := (float(y0) + 0.5 - a.y) * 1.15
	if mx * mx + dy * dy <= r * r:
		return true
	dy = (float(y0 + 1) + 0.5 - a.y) * 1.15
	return mx * mx + dy * dy <= r * r


## The Rootmaws side t has or has on the way (rooting, rooted, a cocoon; one walking to root, a grub going to turn into
## one, one the computer got up to fight that keeps its spot): [unit, feet]. Not `skip`, not one on its way up.
static func maws_of(g: Game, t: int, skip: Unit = null) -> Array:
	var out: Array = []
	for u in g.units:
		if u == skip or u.team != t or u.dead:
			continue
		var pl := BroodRoot.plan_of(u)
		if not pl.is_empty():
			if String(pl[0]) == BroodNew.MAW:
				out.append([u, pl[1] as Vector2])
			continue
		if u.kind == BroodNew.MAW and u.tesla_mode != "packed" and u.tesla_mode != "packing":
			out.append([u, u.position])
	return out


## Which swamp each Rootmaw belongs to: {source instance id: [count, cap, source]}, "maw" -> {unit id: source id}.
## A Rootmaw on several swamps belongs to the one with the most room left (then the nearest middle); one on none
## belongs to none. Worked out in the order of g.units (the same on every machine).
static func assign(g: Game, t: int, skip: Unit = null) -> Dictionary:
	# (brood-ai-perf: kept through a memo round, BroodRoot.memo_begin .. memo_end: nothing moves meanwhile, and a look at
	# the marks asked it again for every swamp's candidates, 0.6 ms each in a grown base. Read only)
	if BroodRoot._pp_memo != null:
		if not is_same(_asg_round, BroodRoot._pp_memo):
			_asg_round = BroodRoot._pp_memo
			_asg = {}
		var key := [g.get_instance_id(), t, skip.get_instance_id() if skip != null else 0]
		var got = _asg.get(key)
		if got == null:
			got = _assign(g, t, skip)
			_asg[key] = got
		return got
	return _assign(g, t, skip)


static var _asg_round = null
static var _asg := {}


static func _assign(g: Game, t: int, skip: Unit = null) -> Dictionary:
	var out := {}
	var srcs := sources(g, t)
	for s in srcs:
		out[s.get_instance_id()] = [0, cap_of(s), s]
	var of := {}
	for e in maws_of(g, t, skip):
		var best: Unit = null
		var room := -999
		for s in srcs:
			if not covers(g, s, e[1]):
				continue
			var r: int = int(out[s.get_instance_id()][1]) - int(out[s.get_instance_id()][0])
			if r > room or (r == room and best != null and BroodRoot.anchor(g, s).distance_to(e[1]) < BroodRoot.anchor(g, best).distance_to(e[1])):
				best = s
				room = r
		if best != null:
			out[best.get_instance_id()][0] = int(out[best.get_instance_id()][0]) + 1
			of[(e[0] as Unit).get_instance_id()] = best.get_instance_id()
	out["maw"] = of
	return out


## [count, cap] of the swamp source u (a Mother or a turtle); [0, 0] for anything else.
static func count_at(g: Game, u: Unit) -> Array:
	if u == null or not (u.kind == BroodNew.QUEEN or u.kind == BroodNew.TURTLE):
		return [0, 0]
	var a := assign(g, u.team)
	var e = a.get(u.get_instance_id())
	return [int(e[0]), int(e[1])] if e != null else [0, cap_of(u)]


## "ROOTMAWS 2/3" for the Mother's or a rooted turtle's card and bar ("" for anything else, or a turtle that is up).
static func label(g: Game, u: Unit) -> String:
	if u == null or u.dead or not (u.kind == BroodNew.QUEEN or u.kind == BroodNew.TURTLE) or not BroodNew.on(g, u.team):
		return ""
	if not sources(g, u.team).has(u):
		return ""
	var n := count_at(g, u)
	return Loc.t("ROOTMAWS %d/%d") % [n[0], n[1]]


static var _ac_key: Array = []
static var _ac := {}
static var _as: Array = []          # (the sources with their anchor and reach, for _ac_key)


## Why a Rootmaw of side t can't root with its feet at p for the count ("" = it can): every swamp under it is full.
## Off every source's swamp it says nothing (the swamp rule says why). `me`: the one rooting (it does not count itself).
static func room_problem(g: Game, t: int, p: Vector2, me: Unit = null) -> String:
	var a: Dictionary
	var srcs: Array
	if BroodRoot.in_batch(g, t):
		# (a search batch: nothing changes meanwhile, the count is worked out once per batch and `me`; brood-ai-perf: the
		# sources and each one's anchor and reach too, asked for every spot of a swamp's square, 270 times in one look)
		var key := [BroodRoot._bt_n, me.get_instance_id() if me != null else 0]
		if _ac_key != key:
			_ac_key = key
			_ac = assign(g, t, me)
			_as = []
			for s in sources(g, t):
				_as.append([s, BroodRoot.anchor(g, s) / Defs.TILE, BroodNew.swamp_full(s)])
		a = _ac
		srcs = _as
	else:
		a = assign(g, t, me)
		srcs = []
		for s in sources(g, t):
			srcs.append([s, BroodRoot.anchor(g, s) / Defs.TILE, BroodNew.swamp_full(s)])
	var full: Unit = null
	for e0 in srcs:
		var s: Unit = e0[0]
		if not _covers_at(e0[1], e0[2], p):
			continue
		var e: Array = a[s.get_instance_id()]
		if int(e[0]) < int(e[1]):
			return ""
		if full == null:
			full = s
	if full == null:
		return ""
	if full.kind == BroodNew.QUEEN:
		return Loc.t("Full: the Brood Mother's swamp holds %d Rootmaws (%d/%d). Root a Mound Turtle for more.") % [cap_of(full), cap_of(full), cap_of(full)]
	return Loc.t("Full: a Mound Turtle's swamp holds %d Rootmaws (%d/%d). Root another turtle for more.") % [cap_of(full), cap_of(full), cap_of(full)]


# ------------------------------------------------------------------ the best spots

## The best free spots for the Rootmaws swamp source `src` still has room for, all of them together: [feet, ...], best
## first. Each spot is legal for a Rootmaw now (BroodRoot.place_problem as the computer asks it: the footprint, the
## level, the ramps and the lanes kept clear, clear of every Rootmaw circle and plan) and under the source's swamp at its
## full reach; together they are a circle's width apart (Defs.PIT_CLAIM x 2). Scored for open ground round the spot, the
## source's own level and region, and a short walk to it. When the full number can't fit, as many as fit.
## n < 0: the source's room (cap less the Rootmaws it has). Mirror-fair: the spots are looked for in side t's first-start
## frame (Game.sym_*) and snapped back, as the computer's spot finders do.
## `fixed`: _fixed(g, src.team, skip) if the caller has it already (brood-ai-perf: _spots_for has, for every swamp).
static func fit(g: Game, src: Unit, n := -1, skip: Unit = null, fixed_in = null) -> Array:
	var t := src.team
	if n < 0:
		var c := count_at(g, src)
		n = int(c[1]) - int(c[0])
	if n <= 0:
		return []
	var cands := candidates(g, src, skip)
	var fixed: Array = fixed_in if fixed_in != null else _fixed(g, t, skip)
	# (the candidates are legal for a player's ROOT; the lanes rule the computer keeps too (BroodLayout, through
	# place_problem with ai = true) is the slow part, so it is asked only of the spots a pick lands on: one that fails it
	# is struck off and the pick made again)
	for i in 8:
		var got := pick(cands, n, fixed)
		var bad := -1
		BroodRoot.batch_begin(g, t)
		for j in got.size():
			if BroodRoot.place_problem(g, t, BroodNew.MAW, got[j], skip, true, 1.0, false) != "":
				bad = j
				break
		BroodRoot.batch_end()
		if bad < 0:
			return got
		cands = cands.filter(func(c: Array) -> bool: return c[0] != got[bad])
	return []


## Every Rootmaw circle on the map that a new one must keep clear of (any side's open Rootmaws; side t's plans).
static func _fixed(g: Game, t: int, skip: Unit = null) -> Array:
	var out: Array = []
	for u in g.units:
		if u == skip or u.dead:
			continue
		var pl: Array = BroodRoot.plan_of(u) if u.team == t else []
		if not pl.is_empty():
			if String(pl[0]) == BroodNew.MAW:
				out.append(pl[1] as Vector2)
			continue
		if u.kind == BroodNew.MAW and u.tesla_mode != "packed":
			out.append(u.position)
	return out


## The legal spots under src's swamp, scored: [[feet, score], ...] best first.
static func candidates(g: Game, src: Unit, skip: Unit = null, ai := false) -> Array:
	var t := src.team
	var T := float(Defs.TILE)
	var full := BroodNew.swamp_full(src)
	var ck := BroodRoot.feet_k(g, t, src)          # (its feet in side t's first-start frame)
	var h := int(g.height[g.idx(g.cell_of(BroodRoot.anchor(g, src)))])
	var home := BroodRoot.home_region(g, src.position)
	var mid := BroodRoot.rect_of(src).get_center()          # (her footprint's middle)
	var fs: Vector2i = BroodRoot.fp(BroodNew.MAW)[0]
	var seen := {}
	var out: Array = []
	var ri := int(ceil(full)) + 1
	BroodRoot.batch_begin(g, t)
	# (perf-late-brood: worked out once, not for each of the square's cells: the source's anchor and reach for covers(),
	# the map's inner box, and the open Rootmaws whose circle rules a spot out (place_problem's "Too close to another
	# Rootmaw's ground", asked first here: any answer but "" strikes a spot off, so the order of its rules doesn't matter;
	# in a grown base most cells fail on that rule after the dear footprint and plan checks))
	var ca := BroodRoot.anchor(g, src) / Defs.TILE
	var inner := Rect2(Vector2.ZERO, Vector2(Game.W, Game.H) * T).grow(-T)
	var rr := circle_r() * T * 2.0
	var open_maws := PackedVector2Array()
	for o in g.units:
		if o != skip and not o.dead and o.kind == BroodNew.MAW and o.tesla_mode != "packed":
			open_maws.append(o.position)
	# (brood-ai-perf: the square's spots worked out from its first cell: ck + (dx, dy) tiles snaps to the cell c0 + (dx, dy),
	# carried to side t's frame (Game.sym_rect) and its feet (BroodRoot.feet_at): the same sums as sym_snap for each, and
	# covers() asked of that cell; 2.5 ms a swamp before, most of it these calls for the hundreds of cells that fail. A
	# cell's spot is its own (the mirror is one to one), so `seen` only ever met a spot once)
	var fpm: Array = BroodRoot.fp(BroodNew.MAW)
	var f0: Vector2i = fpm[0]
	var f1: Vector2 = fpm[1]
	var c0 := BroodRoot.cell_for(BroodNew.MAW, ck)
	var flip := g._flip_of(t)
	var GW := Game.W
	var GH := Game.H
	var r2 := full * full
	# (brood-ai-perf: BroodRoot.place_problem's rules for a player's ROOT of a Rootmaw off the swamp rule (its footprint,
	# the plans, the Rootmaw circles, the count) asked here with what they look at worked out once for the square: each
	# cell's footprint test once (_cell_code), the plans' rects and planned Rootmaws once. The same yes and no)
	var lv_sums := {}
	var codes := PackedInt32Array()          # (each cell's _cell_code once asked, -1 not yet; made with the first spot)
	var plan_rects: Array = []
	var plan_maws := PackedVector2Array()
	for o in BroodRoot._bt_plans:
		if o == skip or o.dead or o.team != t:
			continue
		var pl := BroodRoot.plan_of(o)
		if pl.is_empty():
			continue
		plan_rects.append(BroodRoot.rect_for(String(pl[0]), pl[1], BroodRoot.scale_of(o) if o.kind == String(pl[0]) else 1.0))
	for o in BroodRoot._bt_maws:
		if o == skip or o.dead or o.team != t:
			continue
		var pl2 := BroodRoot.plan_of(o)
		if not pl2.is_empty() and String(pl2[0]) == BroodNew.MAW:
			plan_maws.append(pl2[1] as Vector2)
	var rooms: Array = []          # (worked out with the first spot that gets that far)
	# (brood-ai-perf: only the open Rootmaws that could be within a circle of some spot of the square, nearest first: in a
	# grown base each cell tried every one of them. The box of the square's spots, a pixel to spare)
	var pa: Vector2 = Vector2.INF
	var pb: Vector2 = -Vector2.INF
	for cn in [Vector2i(-ri, -ri), Vector2i(ri, ri)]:
		var cc0: Vector2i = c0 + (cn as Vector2i)
		var fcn := Vector2i(GW - cc0.x - f0.x if flip.x == 1 else cc0.x, GH - cc0.y - f0.y if flip.y == 1 else cc0.y)
		var pn: Vector2 = (Vector2(fcn) + Vector2(f0) * 0.5) * T - f1
		pa = pa.min(pn)
		pb = pb.max(pn)
	var sq := Rect2(pa, pb - pa)
	var near_maws: Array = []
	for q in open_maws:
		var cl := q.clamp(sq.position, sq.end)
		if cl.distance_to(q) < rr + 1.0:
			near_maws.append(q)
	var mid_sq := sq.get_center()
	near_maws.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(mid_sq) < b.distance_squared_to(mid_sq))
	open_maws = PackedVector2Array(near_maws)
	var near_r := PackedByteArray()          # (each cell's Game._near_ramp, asked once: 0 not yet, 1 no, 2 yes)
	var passed := 0
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var cx := c0.x + dx
			var cy := c0.y + dy
			var fc0 := Vector2i(GW - cx - f0.x if flip.x == 1 else cx, GH - cy - f0.y if flip.y == 1 else cy)
			# (covers(): _covers_at on the footprint's two middle cells)
			var mx := float(fc0.x + f0.x / 2) + 0.5 - ca.x
			var ym := fc0.y + f0.y / 2 - 1
			var dyc := (float(ym) + 0.5 - ca.y) * 1.15
			if not (mx * mx + dyc * dyc <= r2):
				dyc = (float(ym + 1) + 0.5 - ca.y) * 1.15
				if not (mx * mx + dyc * dyc <= r2):
					continue
			var p: Vector2 = (Vector2(fc0) + Vector2(f0) * 0.5) * T - f1
			if not inner.has_point(p):
				continue
			if seen.has(p):
				continue
			seen[p] = true
			var near := false
			for q in open_maws:
				if q.distance_to(p) < rr:
					near = true
					break
			if near:
				continue
			if ai:
				if BroodRoot.place_problem(g, t, BroodNew.MAW, p, skip, ai, 1.0, false) != "":
					continue
			else:
				if codes.is_empty():
					codes.resize(GW * GH)
					codes.fill(-1)
					var asg := assign(g, t, skip)
					for so in sources(g, t):
						var e: Array = asg[so.get_instance_id()]
						rooms.append([BroodRoot.anchor(g, so) / Defs.TILE, BroodNew.swamp_full(so), int(e[0]) < int(e[1])])
				if not _root_ok(g, t, fc0, f0, p, skip, codes, plan_rects, plan_maws, rr, rooms):
					continue
			if not ai:
				if near_r.is_empty():
					near_r.resize(GW * GH)
				var by_ramp := false          # (_by_ramp on the footprint's cells, fc0)
				for yy in fs.y:
					for xx in fs.x:
						var i2 := g.idx(fc0 + Vector2i(xx, yy))
						if near_r[i2] == 0:
							near_r[i2] = 2 if g._near_ramp(fc0 + Vector2i(xx, yy)) else 1
						if near_r[i2] == 2:
							by_ramp = true
				if by_ramp:
					continue          # (keep the ramps clear, as the computer does: quick; the lanes are asked in fit())
			# (everything measured from the footprints, not the feet: the feet hang below a footprint's middle, so a
			# mirrored start would score its twin spot differently)
			var fc := BroodRoot.cell_for(BroodNew.MAW, p)
			var lv := int(g.height[g.idx(fc)])
			# open ground round it: the cells within 2 tiles of its footprint walkable and on its level (grubs come and
			# go on its flanks) (brood-ai-perf: past the first SUMS_AFTER spots, counted from the square's running sums of
			# such cells, _level_sums: the box round it less the footprint's own box, the same cells as one by one)
			passed += 1
			var room := 0
			if passed <= SUMS_AFTER:
				for ex in range(-2, fs.x + 2):
					for ey in range(-2, fs.y + 2):
						if ex >= 0 and ex < fs.x and ey >= 0 and ey < fs.y:
							continue
						var c2 := fc + Vector2i(ex, ey)
						if g.in_map(c2) and g._walkable(c2) and int(g.height[g.idx(c2)]) == lv:
							room += 1
			else:
				if lv_sums.is_empty():
					lv_sums = _level_sums(g, Rect2i(c0 - Vector2i(ri + 4, ri + 4), Vector2i(2 * ri + 9, 2 * ri + 9) + f0), flip)
				room = _box_count(lv_sums, lv, Rect2i(fc - Vector2i(2, 2), fs + Vector2i(4, 4))) - _box_count(lv_sums, lv, Rect2i(fc, fs))
			var d := BroodRoot.rect_for(BroodNew.MAW, p).get_center().distance_to(mid) / T
			var s := float(room) * 1.0 - d * 0.35
			if lv != h:
				s -= 12.0
			if g.region_of(fc) != home:
				s -= 25.0
			# (a tiny tie-break by the frame's order, the same on both mirrored starts)
			out.append([p, s - float(out.size()) * 0.00001])
	BroodRoot.batch_end()
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	return out


## (brood-ai-perf) BroodRoot.place_problem(g, t, MAW, p, skip, false, 1.0, false) == "" for a spot whose footprint's top-left
## cell is fc, in a search batch, with the plans and planned Rootmaws of side t (not skip's) and the open Rootmaws' circle
## (asked before this by candidates()) given: the footprint's cells each as _cell_code has it, then the plans, the
## planned Rootmaws' circles, the count (room_problem; `rooms`: each swamp source's anchor in tiles, reach, room left).
## A COPY of BroodRoot's placing rules for this one case: change a rule there, change it here too (tools/bench_brood_spots.gd
## dump: and a perf_bench trace: of the two versions must stay the same; docs/brood_ai_perf.md).
static func _root_ok(g: Game, t: int, fc: Vector2i, f0: Vector2i, p: Vector2, skip: Unit, codes: PackedInt32Array, plan_rects: Array, plan_maws: PackedVector2Array, rr: float, rooms: Array) -> bool:
	var GW := Game.W
	var GH := Game.H
	var h := -1
	for y in f0.y:
		var cy := fc.y + y
		for x in f0.x:
			var cx := fc.x + x
			if cx < 0 or cy < 0 or cx >= GW or cy >= GH:          # (Game.in_map)
				return false
			var i := cy * GW + cx
			var v := codes[i]
			if v < 0:
				v = _cell_code(g, t, Vector2i(cx, cy), i, skip)
				codes[i] = v
			if v == 0:
				return false
			if v == 1:
				continue          # (skip's own cell: as place_problem, no more checks on it)
			if h < 0:
				h = v
			elif v != h:
				return false
	var r := Rect2(Vector2(fc) * Defs.TILE, Vector2(f0) * Defs.TILE)
	for pr in plan_rects:
		if (pr as Rect2).intersects(r):
			return false
	for q in plan_maws:
		if q.distance_to(p) < rr:
			return false
	# (room_problem: "" off every swamp, or on one with room left; its sources and counts worked out once, `rooms`;
	# covers() as _covers_at on the footprint's two middle cells, the footprint being fc)
	var on_any := false
	var mxc := float(fc.x + f0.x / 2) + 0.5
	var ym := fc.y + f0.y / 2 - 1
	for e in rooms:
		var a: Vector2 = e[0]
		var rad: float = e[1]
		var mx := mxc - a.x
		var dy := (float(ym) + 0.5 - a.y) * 1.15
		var cov := mx * mx + dy * dy <= rad * rad
		if not cov:
			dy = (float(ym + 1) + 0.5 - a.y) * 1.15
			cov = mx * mx + dy * dy <= rad * rad
		if cov:
			if e[2]:
				return true
			on_any = true
	return not on_any


## A cell under a Rootmaw's footprint as BroodRoot._place_problem tests it (player's ROOT, no ramp allowed): 0 a no, 1
## skip's own cell (passes, no more checks), else its height + 2.
static func _cell_code(g: Game, t: int, cc: Vector2i, i: int, skip: Unit) -> int:
	if g.cliff[i] != 0:
		return 0
	var v := int(g.solid[i])
	if v == 1:
		return 0
	if v != 0:
		if skip != null and BroodRoot.has_fp(skip) and (skip.nb.get("fpc", []) as Array).has(i):
			return 1
		return 0
	if g.side_ghost_at(t, cc) != null:
		return 0
	if g.ramp[i] == 1:
		return 0
	return int(g.height[i]) + 2


## (brood-ai-perf) For each level in a box of cells: the running sums of its walkable cells on that level, {"box": the box,
## level: PackedInt32Array ((w+1) x (h+1), the cells above and left of each corner)}. The box is the candidates' square
## in side t's frame carried to side t's own (`flip`, Game.sym_rect), with room for the rings round its spots.
const SUMS_AFTER := 4          # (brood-ai-perf: spots counted one by one before the running sums pay for themselves)


static func _level_sums(g: Game, box_k: Rect2i, flip: Vector2i) -> Dictionary:
	var x0 := Game.W - box_k.end.x if flip.x == 1 else box_k.position.x
	var y0 := Game.H - box_k.end.y if flip.y == 1 else box_k.position.y
	var box := Rect2i(x0, y0, box_k.size.x, box_k.size.y)
	var w := box.size.x
	var h := box.size.y
	var lv := PackedInt32Array()
	lv.resize(w * h)
	var levels := {}
	var GW := Game.W
	var GH := Game.H
	for y in h:
		var cy := box.position.y + y
		for x in w:
			var cx := box.position.x + x
			var v := -1
			if cx >= 0 and cy >= 0 and cx < GW and cy < GH:          # (Game.in_map and _walkable, written out)
				var i := cy * GW + cx
				if (g.solid[i] == 0 or g.solid[i] == 5) and g.cliff[i] == 0:
					v = int(g.height[i])
					levels[v] = true
			lv[y * w + x] = v
	var out := {"box": box}
	for l in levels:
		var sum := PackedInt32Array()
		sum.resize((w + 1) * (h + 1))
		for y in h:
			var row := 0
			for x in w:
				if lv[y * w + x] == l:
					row += 1
				sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row
		out[l] = sum
	return out


## How many cells of rect r are walkable on level l (by _level_sums; r inside its box).
static func _box_count(sums: Dictionary, l: int, r: Rect2i) -> int:
	var sum = sums.get(l)
	if sum == null:
		return 0
	var box: Rect2i = sums["box"]
	var w := box.size.x + 1
	var x0 := r.position.x - box.position.x
	var y0 := r.position.y - box.position.y
	var x1 := x0 + r.size.x
	var y1 := y0 + r.size.y
	return sum[y1 * w + x1] - sum[y0 * w + x1] - sum[y1 * w + x0] + sum[y0 * w + x0]


static func _by_ramp(g: Game, p: Vector2, fs: Vector2i) -> bool:
	var c := BroodRoot.cell_for(BroodNew.MAW, p)
	for y in fs.y:
		for x in fs.x:
			if g._near_ramp(c + Vector2i(x, y)):
				return true
	return false


## The best set of up to n candidates a circle's width apart (and from the fixed circles): the most spots first, then the
## highest total score. A small exhaustive search over the pool (n is 2 or 3).
static func pick(cands: Array, n: int, fixed: Array) -> Array:
	var apart := circle_r() * 2.0 * Defs.TILE
	var ok: Array = []
	for c in cands:
		if fixed.all(func(f: Vector2) -> bool: return f.distance_to(c[0]) >= apart):
			ok.append(c)
	var best := {"n": 0, "s": -INF, "set": []}
	var sorted := true
	for i in range(1, ok.size()):
		if float(ok[i][1]) > float(ok[i - 1][1]):
			sorted = false
			break
	# (brood-ai-perf: the spots in square bins a quarter of `apart` wide, each with its spots' box and their numbers in
	# order: the next spot that fits beside the chosen ones is looked for bin by bin, _first_fit)
	var bins := {}
	var bw := apart * 0.25
	for i in ok.size():
		var q: Vector2 = ok[i][0]
		var bk := Vector2i(floori(q.x / bw), floori(q.y / bw))
		var b = bins.get(bk)
		if b == null:
			bins[bk] = [Rect2(q, Vector2.ZERO), PackedInt32Array([i])]
		else:
			b[0] = (b[0] as Rect2).expand(q)
			var ix: PackedInt32Array = b[1]          # (a packed array is a value: changed, then put back)
			ix.append(i)
			b[1] = ix
	_dfs(ok, 0, [], 0.0, n, apart, best, sorted, bins.values())
	var out: Array = []
	for i in best["set"]:
		out.append(ok[i][0])
	return out


static func _dfs(ok: Array, from: int, cur: Array, s: float, n: int, apart: float, best: Dictionary, sorted: bool, bins: Array) -> void:
	if cur.size() > int(best["n"]) or (cur.size() == int(best["n"]) and s > float(best["s"])):
		best["n"] = cur.size()
		best["s"] = s
		best["set"] = cur.duplicate()
	if cur.size() >= n:
		return
	# (brood-ai-perf: the spots that fit beside the chosen ones, in order, as the loop over every spot met them; and
	# since the candidates come best first (candidates() sorts them, the filters keep the order), once a full set is
	# found a branch whose best possible full set (this spot and the next best after it) can't beat its total is no
	# better, nor any later one: the same pick without trying every pair of a fresh turtle's 240 spots, 10 ms)
	var i := _first_fit(ok, from, cur, apart, bins)
	while i >= 0:
		if sorted and int(best["n"]) >= n:
			var bound := s + float(ok[i][1])
			for k2 in range(i + 1, mini(i + n - cur.size(), ok.size())):
				bound += float(ok[k2][1])
			if bound <= float(best["s"]):
				break
		cur.append(i)
		_dfs(ok, i + 1, cur, s + float(ok[i][1]), n, apart, best, sorted, bins)
		cur.pop_back()
		i = _first_fit(ok, i + 1, cur, apart, bins)


## The first spot from `from` on that is `apart` or more from every chosen one (-1 none): a bin whose box is that far
## from them all gives its first such spot at once, a bin within it of one of them none, the rest are looked through.
## (A box's nearest and farthest points measured as the spots are: no spot in it is nearer or farther.)
static func _first_fit(ok: Array, from: int, cur: Array, apart: float, bins: Array) -> int:
	if from >= ok.size():
		return -1
	if cur.is_empty():
		return from
	var got := ok.size()
	for b in bins:
		var idx: PackedInt32Array = b[1]
		if idx[idx.size() - 1] < from or idx[0] >= got:
			continue
		var rect: Rect2 = b[0]
		var state := 2          # 2 every spot in it fits, 1 some may, 0 none does
		for c in cur:
			var q: Vector2 = ok[c][0]
			var fx := maxf(absf(q.x - rect.position.x), absf(rect.end.x - q.x))
			var fy := maxf(absf(q.y - rect.position.y), absf(rect.end.y - q.y))
			if Vector2(fx, fy).length() < apart:
				state = 0
				break
			if (q - q.clamp(rect.position, rect.end)).length() < apart:
				state = 1
		if state == 0:
			continue
		var k := idx.bsearch(from)
		if state == 2:
			if k < idx.size():
				got = mini(got, idx[k])
			continue
		for kk in range(k, idx.size()):
			var j := idx[kk]
			if j >= got:
				break
			var p: Vector2 = ok[j][0]
			var fits := true
			for c in cur:
				if (ok[c][0] as Vector2).distance_to(p) < apart:
					fits = false
					break
			if fits:
				got = j
				break
	return got if got < ok.size() else -1


# ------------------------------------------------------------------ the marks

## A Rootmaw's circle (tiles): Defs.PIT_CLAIM.
static func circle_r() -> float:
	return r_test if r_test > 0.0 else float(Defs.PIT_CLAIM)


## Every spot to show for side t now: [{p, rank, src}] (rank 1 for each swamp's first spot, 2 for the rest).
static func spots_for(g: Game, t: int) -> Array:
	# (perf-late-brood: a memo round over the whole look, BroodRoot.memo_begin: the swamps overlap in a grown base, so
	# the sources' squares ask place_problem the same spots again; nothing moves meanwhile. Inside a round already (the
	# Brood computer's morph choice) that one goes on)
	var own := BroodRoot._pp_memo == null
	if own:
		BroodRoot.memo_begin()
	var got := _spots_for(g, t)
	if own:
		BroodRoot.memo_end()
	return got


static func _spots_for(g: Game, t: int) -> Array:
	var out: Array = []
	var a := assign(g, t)
	var fixed := _fixed(g, t)
	for s in sources(g, t):
		if not BroodNew.rooted(s):
			continue          # (its swamp starts once it is rooted)
		var e: Array = a[s.get_instance_id()]
		var n := int(e[1]) - int(e[0])
		if n <= 0:
			continue
		var i := 0
		for p in _fit_kept(g, s, n, fixed):
			if BroodNew.maw_on_swamp(g, t, p) or BroodNew.swamp_coming(g, t, BroodRoot.rect_for(BroodNew.MAW, p).get_center()):
				out.append({"p": p, "rank": 1 if i == 0 else 2, "src": s})
				i += 1
	return out


## A source's fit(), kept while nothing it depends on has changed: where it stands and how far its swamp reaches, how
## many it has room for, the Rootmaw circles and plans near its swamp; and looked at again every KEEP_S seconds (a
## building or a rooted creature put down on a spot meanwhile: the computer checks each spot it uses anyway). Only the
## sources with room cost anything: in a grown base most swamps are full.
const KEEP_S := 15.0
static var _sc := {}
## (perf-late-brood) Each source's KEEP_S look comes at its own moment in the 15 s, not all of them on the same tick: in
## the owner's Highmoor game (2026-11-18) the Brood computer had 17 swamps, and every 15 s all of them were looked at
## again in one think, a 120-250 ms frame each time (ai/brood/rootmaws). The moment is from the source's feet in its
## side's first-start frame (BroodRoot.feet_k: the same for both starts of a mirrored map). Measuring switch
## `mawstagger:off`: all at once, as before.
static var stagger := not OS.get_cmdline_user_args().has("mawstagger:off")


static func _keep_phase(g: Game, src: Unit) -> float:
	if not stagger:
		return 0.0
	var f := BroodRoot.feet_k(g, src.team, src)
	return fposmod(f.x * 0.071 + f.y * 0.113, KEEP_S)


static func _fit_kept(g: Game, src: Unit, n: int, fixed: Array) -> Array:
	var reach := (BroodNew.swamp_full(src) + circle_r() * 2.0 + 1.0) * Defs.TILE
	var key := "%s:%d:%s:%d:%d|" % [str(src.position), int(BroodNew.rooted(src)), str(BroodNew.swamp_full(src)), n, int((g.clock + _keep_phase(g, src)) / KEEP_S)]
	for p in fixed:
		if (p as Vector2).distance_to(src.position) < reach:
			key += str(p)
	var ck := [g.get_instance_id(), src.get_instance_id()]
	var e = _sc.get(ck)
	if e != null and String(e[0]) == key:
		return e[1]
	if _sc.size() > 64:
		_sc.clear()
	var got := fit(g, src, n, null, fixed)
	_sc[ck] = [key, got]
	return got


## The marks of side t now (the marks and the Brood computer ask for the same answer: spots_for with each source's fit
## kept, _fit_kept).
static func spots_cached(g: Game, t: int) -> Array:
	return spots_for(g, t)


## Should the marks show at all: a Brood player (not watching, not the editor), Settings.rootmaw_spots on.
func active() -> bool:
	if not Settings.rootmaw_spots or game == null or game.edit_mode or game.demo or game.replay != null:
		return false
	return game.human >= 0 and game.human < game.n_players() and BroodNew.on(game, game.human)


func _placing_maw() -> bool:
	var ctl = game.controls if game else null
	if ctl == null or game.human < 0:
		return false
	var m := String(ctl.mode)
	return (m == "nb_root" or m == "nb_morph") and String(ctl.place_kind) == BroodNew.MAW


func _process(delta: float) -> void:
	if game == null:
		return
	var p := _placing_maw()
	_t -= delta
	if p != _placing or _t <= 0.0:
		_t = CHECK
		_placing = p
		refresh()


func refresh() -> void:
	var now: Array = []
	if active():
		now = spots_cached(game, game.human)
	var key := str(_placing)
	for e in now:
		key += str(e["p"]) + str(e["rank"])
	if key != _key:
		_key = key
		shown = now
		queue_redraw()


func _draw() -> void:
	var T := float(Game.T)
	var sz: Vector2i = BroodRoot.fp(BroodNew.MAW)[0]
	var k := 1.6 if _placing else 1.0
	for s in shown:
		var best := int(s["rank"]) == 1
		var r := BroodRoot.rect_for(BroodNew.MAW, s["p"])
		var fill := (0.3 if best else 0.2) * k
		var edge := (0.85 if best else 0.6) * minf(k, 1.15)
		for y in sz.y:
			for x in sz.x:
				var cell := Rect2(r.position + Vector2(x, y) * T + Vector2(2, 2), Vector2(T - 4, T - 4))
				draw_rect(cell, Color(SHADE, fill * 0.6))
				draw_rect(cell, Color(GOLD, fill))
		draw_rect(r.grow(-1.0), Color(0, 0, 0, 0.35 * edge), false, 3.5)
		draw_rect(r.grow(-1.0), Color(GOLD, edge), false, 1.75 if best else 1.25)
		if _placing:
			# while placing: the circle it would drink from (no other Rootmaw may root inside it)
			draw_arc(s["p"], float(Defs.PIT_CLAIM) * T, 0, TAU, 72, Color(GOLD, 0.4 if best else 0.28), 2.0)


## The label on each mark (Game's overlay, as ExpansionSpots.draw_labels): zoomed in, or while placing a Rootmaw.
func draw_labels(ci: CanvasItem) -> void:
	if game.camera == null or not active():
		return
	var z := game.camera.zoom.x
	if z < ExpansionSpots.LABEL_ZOOM and not _placing:
		return
	var fs := clampi(int(round(ExpansionSpots.LABEL_PX / maxf(z, 0.3))), 7, 20)
	var font := UiStyle.bold_font()
	if _placing:
		# while placing a Rootmaw: each swamp's count over its Mother or turtle ("ROOTMAWS 2/3")
		for src: Unit in sources(game, game.human):
			var lt := label(game, src)
			if lt == "" or not game.view_rect.grow(200.0).has_point(src.position):
				continue
			var n := count_at(game, src)
			var full := int(n[0]) >= int(n[1])
			var lw := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var lp := src.position + Vector2(-lw * 0.5, float(fs) * 1.6)
			var lpad := float(fs) * 0.35
			var lpill := Rect2(lp + Vector2(-lpad, -float(fs) * 0.85), Vector2(lw + lpad * 2.0, float(fs) * 1.15))
			ci.draw_rect(lpill, Color(0.08, 0.05, 0.0, 0.7))
			ci.draw_rect(lpill, Color(GOLD, 0.6), false, maxf(1.0, float(fs) / 12.0))
			ci.draw_string(font, lp, lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.5, 0.42) if full else GOLD.lightened(0.4))
	var txt := Loc.t("ROOTMAW SPOT")
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for s in shown:
		var r := BroodRoot.rect_for(BroodNew.MAW, s["p"])
		if not game.view_rect.grow(200.0).has_point(r.get_center()):
			continue
		var best := int(s["rank"]) == 1
		var p := Vector2(r.get_center().x - w * 0.5, r.end.y + float(fs) * 0.95)
		var a := 1.0 if _placing else (0.95 if best else 0.8)
		var pad := float(fs) * 0.35
		var pill := Rect2(p + Vector2(-pad, -float(fs) * 0.85), Vector2(w + pad * 2.0, float(fs) * 1.15))
		ci.draw_rect(pill, Color(0.08, 0.05, 0.0, 0.62 * a))
		ci.draw_rect(pill, Color(GOLD, 0.55 * a), false, maxf(1.0, float(fs) / 12.0))
		ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(GOLD.lightened(0.4 if best else 0.2), a))


## The minimap's marks (hud.gd): small gold dots on the spots shown now.
func draw_on_minimap(ci: CanvasItem, m: Rect2) -> void:
	var k := m.size / (Vector2(Game.W, Game.H) * float(Game.T))
	for s in shown:
		var mid: Vector2 = m.position + (s["p"] as Vector2) * k
		var h := 2.0 if int(s["rank"]) == 1 else 1.5
		ci.draw_rect(Rect2(mid - Vector2(h, h), Vector2(h, h) * 2.0), Color(0, 0, 0, 0.6), false, 2.0)
		ci.draw_rect(Rect2(mid - Vector2(h, h), Vector2(h, h) * 2.0), Color(GOLD, 0.95 if int(s["rank"]) == 1 else 0.7), false, 1.0)
