class_name BroodLayout
extends RefCounted
## THE BROOD COMPUTER'S BASE LAYOUT (the owner, 2026-11-04 19:57: "Brood bad base design: the turtle-locked units are
## stuck inside"; docs/brood_layout.md). A rooted creature takes a building's footprint on the grid (BroodRoot), so the
## computer's Mound Turtles, Rootmaws, Sires and the Mother's nest, with the cliffs and the map's edge, could close a
## pocket its own grubs and warriors could not walk out of. Here:
##  - closes(): before the computer roots a creature (BroodRoot.place_problem with ai = true, for every spot finder),
##    would that footprint cut any ground off from the open map? The ground is looked at in LANES TWO TILES WIDE (a
##    2x2 block of free cells is a "node": a corridor narrower than 2 tiles is no lane), in a window round the spot,
##    before and after; any piece of open ground that loses its way out is a "no" (a nook of up to TINY nodes against a
##    cliff with none of its side in it is let be). exact() does the same on the whole map, for the spot finally picked.
##  - feeds_maws(): the live rooted Rootmaws whose only swamp a source (a Mound Turtle) spreads: the alarm never gets
##    such a turtle up (the owner's Thornwood log 2026-11-04 3:23-3:42: its own Rootmaws went dry and uprooted).
##  - pockets() / blocker() / exit_cell(): a safety net for what still gets shut in (the Mother rooting back on her
##    home, a creature rooted before the rule): its own units in a pocket bordered by its own rooted creatures; the
##    creature that shuts it (not the Mother) uproots and goes elsewhere, else they walk out through their own
##    creatures (BroodRoot's pass).
## Nothing here changes a unit's numbers: only where the computer roots and what it gets up.

const T := Defs.TILE
const MARGIN := 16           # cells round a footprint the quick check looks at
const TINY := 4              # 2x2 nodes: a nook cut off this small, with none of its side in it, is let be
const RING := 2              # a footprint with this many free cells all round can't cut anything off
static var off := OS.get_environment("BROOD_LAYOUT_OFF") == "1"      # (the computer as it was before, for the numbers:
                                                                      # tools/study_brood_layout.gd off:1, or BROOD_LAYOUT_OFF=1 for any tool)


# ------------------------------------------------------------------ the whole map, in 2-wide lanes (cached)

static var _g: Game = null
static var _ver := -1
static var _free := PackedByteArray()      # 1: a free cell (free_i)
static var _open := PackedByteArray()       # 1: the 2x2 block of cells with this top-left cell is all free
static var _inmain := PackedByteArray()     # 1: the block is in the biggest piece of open ground (4-way through open blocks): the open map
static var _solid := PackedByteArray()      # the grid as it was at the last _sync
static var _ones := PackedByteArray()
static var _zeros := PackedByteArray()
static var _rver := -1
static var _rg: Game = null
static var _rmain := -1                     # the biggest walkable area of Game's own regions (1-wide)


## Free ground for the lanes: open ground, crop rows, gates (as Game's regions count it).
static func free_i(g: Game, i: int) -> bool:
	var v := int(g.solid[i])
	return v == 0 or v == 3 or v == 5


static func _sync(g: Game) -> void:
	var ver := g.solid_log.size()
	var W := Game.W
	var H := Game.H
	var n := W * H
	if _g == g and _ver == ver and _inmain.size() == n:
		return
	# (brood-ai-perf: the whole map was read again and its pieces flooded block by block each time the grid changed, 9 ms
	# in GDScript, and the Brood computer's spot searches ran into it several times a minute. Now only the cells the log
	# names are read again (a copy of the grid says if anything else changed: then all of it, as before), and the pieces
	# come from the rows' runs of open blocks: the same open blocks, the same biggest piece)
	var full := _g != g or _free.size() != n or _solid.size() != n or ver < _ver
	if not full:
		for r in g.solid_log.slice(_ver, ver):
			var rc := (r as Rect2i).intersection(Rect2i(0, 0, W, H))
			for y in range(rc.position.y, rc.end.y):
				for x in range(rc.position.x, rc.end.x):
					var i := y * W + x
					var v := int(g.solid[i])
					_solid[i] = v
					_free[i] = 1 if v == 0 or v == 3 or v == 5 else 0
			for y in range(maxi(rc.position.y - 1, 0), mini(rc.end.y, H - 1)):
				for x in range(maxi(rc.position.x - 1, 0), mini(rc.end.x, W - 1)):
					var i := y * W + x
					_open[i] = 1 if _free[i] == 1 and _free[i + 1] == 1 and _free[i + W] == 1 and _free[i + W + 1] == 1 else 0
		if _solid != g.solid:
			full = true          # (a change the log did not name)
	if full:
		_solid = g.solid.duplicate()
		_free.resize(n)
		for i in n:
			var v := int(_solid[i])
			_free[i] = 1 if v == 0 or v == 3 or v == 5 else 0
		_open.resize(n)
		_open.fill(0)
		for y in H - 1:
			for x in W - 1:
				var i := y * W + x
				if _free[i] == 1 and _free[i + 1] == 1 and _free[i + W] == 1 and _free[i + W + 1] == 1:
					_open[i] = 1
	_g = g
	_ver = ver
	_pieces(W, H)


## The pieces of open ground (4-way through open blocks) from each row's runs of open blocks, and the biggest: the most
## blocks, of equal ones the one whose first block comes first row by row (the order the block-by-block flood numbered
## them in). _inmain: 1 for the biggest piece's blocks.
static func _pieces(W: int, H: int) -> void:
	var n := W * H
	var rr := _runs(_open, W, H)
	var rs: PackedInt32Array = rr[0]
	var re: PackedInt32Array = rr[1]
	var root: PackedInt32Array = rr[2]
	# (the root of a piece is its earliest run: the union keeps the lower number, and runs are numbered in scan order)
	var cnt := {}
	for m in rs.size():
		cnt[root[m]] = int(cnt.get(root[m], 0)) + re[m] - rs[m]
	var best := -1
	var best_n := 0
	for rt in cnt:
		if int(cnt[rt]) > best_n or (int(cnt[rt]) == best_n and rt < best):
			best_n = int(cnt[rt])
			best = rt
	_inmain = PackedByteArray()
	if best < 0:
		_inmain.resize(n)
		_inmain.fill(1)          # (no open block at all: as the flood's numbers had it, every block "in" a piece -1)
		return
	if _ones.size() < n:
		_ones.resize(n)
		_ones.fill(1)
		_zeros.resize(n)
		_zeros.fill(0)
	var at := 0
	for m in rs.size():
		if root[m] == best:
			if rs[m] > at:
				_inmain.append_array(_zeros.slice(0, rs[m] - at))
			_inmain.append_array(_ones.slice(0, re[m] - rs[m]))
			at = re[m]
	if at < n:
		_inmain.append_array(_zeros.slice(0, n - at))


## The pieces of a grid of blocks (1 open), ww a row, 4-way: [each run's first block, the block after its last, its piece
## (the number of the piece's first run: runs are numbered row by row, left to right), each row's first run (wh + 1)].
static func _runs(grid: PackedByteArray, ww: int, wh: int) -> Array:
	var rs := PackedInt32Array()
	var re := PackedInt32Array()
	var up := PackedInt32Array()
	var row0 := PackedInt32Array()
	row0.resize(wh + 1)
	for y in wh:
		row0[y] = rs.size()
		var r := grid.slice(y * ww, y * ww + ww)
		var x := 0
		while x < ww:
			var a := r.find(1, x)
			if a < 0:
				break
			var b := r.find(0, a)
			if b < 0:
				b = ww
			rs.append(y * ww + a)
			re.append(y * ww + b)
			up.append(up.size())
			x = b
		if y > 0:
			var k := row0[y - 1]
			var k1 := row0[y]
			for m in range(row0[y], rs.size()):
				var a2 := rs[m] - ww
				var b2 := re[m] - ww
				while k < k1 and re[k] <= a2:
					k += 1
				var kk := k
				while kk < k1 and rs[kk] < b2:
					var ra := _find(up, m)
					var rb := _find(up, kk)
					if ra != rb:
						if ra < rb:
							up[rb] = ra
						else:
							up[ra] = rb
					kk += 1
	row0[wh] = rs.size()
	var root := PackedInt32Array()
	root.resize(rs.size())
	for m in rs.size():
		root[m] = _find(up, m)
	return [rs, re, root, row0]


## The piece (_runs) of open block j, -1 for a shut one.
static func _root_at(rr: Array, j: int, ww: int) -> int:
	var rs: PackedInt32Array = rr[0]
	var re: PackedInt32Array = rr[1]
	var row0: PackedInt32Array = rr[3]
	var y := j / ww
	var lo := row0[y]
	var hi := row0[y + 1] - 1
	while lo <= hi:
		var mid := (lo + hi) / 2
		if re[mid] <= j:
			lo = mid + 1
		elif rs[mid] > j:
			hi = mid - 1
		else:
			return (rr[2] as PackedInt32Array)[mid]
	return -1


static func _find(up: PackedInt32Array, m: int) -> int:
	var r := m
	while up[r] != r:
		r = up[r]
	while up[m] != r:          # (path compression)
		var nx := up[m]
		up[m] = r
		m = nx
	return r


## Game's biggest walkable area (its regions: 1-wide, 4-way): where a unit has a way out to the rest of the map.
static func main_region(g: Game) -> int:
	var ver := g.solid_log.size()
	if _rver == ver and _rg == g and _rmain >= 0 and not g._region_dirty:
		return _rmain
	g.region_of(Vector2i.ZERO)          # (works the regions out if they changed)
	var best := -1
	var bn := -1
	for r in g._region_size.size():
		if int(g._region_size[r]) > bn:
			bn = int(g._region_size[r])
			best = r
	_rmain = best
	_rver = ver
	_rg = g
	return best


# ------------------------------------------------------------------ would this footprint close a pocket?

## The cells planned for side t's other creatures (each one's plan: BroodRoot.plan_of), blocked in both pictures.
static func _plan_cells(g: Game, t: int, me: Unit) -> Dictionary:
	var out := {}
	for o in (BroodRoot._bt_plans if BroodRoot.in_batch(g, t) else g.units):
		if o == me or o.dead or o.team != t:
			continue
		var pl := BroodRoot.plan_of(o)
		if pl.is_empty():
			continue
		var k := String(pl[0])
		var sc: float = BroodRoot.scale_of(o) if o.kind == k else 1.0
		var c := BroodRoot.cell_for(k, pl[1], sc)
		var sz: Vector2i = BroodRoot.fp(k, sc)[0]
		for y in sz.y:
			for x in sz.x:
				var cc := c + Vector2i(x, y)
				if g.in_map(cc):
					out[g.idx(cc)] = true
	# HER NEST GROWS (the Cinder Steps study game, Economy against the Crown, seed 11: at 8:08 her stage 3 nest closed
	# the gap between a Rootmaw, a turtle and the cliff, and 95 units were shut in): the ground her last stage's nest will
	# take round her rooted feet is kept as taken
	var q := BroodNew.queen(g, t)
	if q != null and q != me and BroodNew.rooted(q):
		var st: Array = Defs.NB["stages"]
		var sc := float((st[st.size() - 1] as Dictionary)["scale"])
		var c := BroodRoot.cell_for(q.kind, q.position, sc)
		var sz: Vector2i = BroodRoot.fp(q.kind, sc)[0]
		for y in sz.y:
			for x in sz.x:
				var cc := c + Vector2i(x, y)
				if g.in_map(cc):
					out[g.idx(cc)] = true
	return out


static func _mine(me: Unit) -> Dictionary:
	var out := {}
	if me != null and BroodRoot.has_fp(me):
		for i in me.nb.get("fpc", []):
			out[int(i)] = true
	return out


## Why a `k` of side t rooted with its feet at p would shut ground off from the open map ("" = it would not). The
## quick check (a window round the spot). me: the one rooting (its own cells count as free: it gets up from them).
static func closes(g: Game, t: int, k: String, p: Vector2, me: Unit = null, sc := 1.0) -> String:
	return _check(g, t, k, p, me, sc, false)


## The same on the whole map: for the spot the computer finally picked.
static func exact(g: Game, t: int, k: String, p: Vector2, me: Unit = null, sc := 1.0) -> String:
	return _check(g, t, k, p, me, sc, true)


static func _check(g: Game, t: int, k: String, p: Vector2, me: Unit, sc: float, whole: bool) -> String:
	if off:
		return ""
	_sync(g)
	var W := Game.W
	var H := Game.H
	p = BroodRoot.snap(k, p, sc)
	var c := BroodRoot.cell_for(k, p, sc)
	var sz: Vector2i = BroodRoot.fp(k, sc)[0]
	var foot := Rect2i(c, sz)
	var plan := _plan_cells(g, t, me)
	var mine := _mine(me)
	if _lc_g != g or _lc.size() > LC_MAX:
		_lc.clear()
		_lc_g = g
	# (brood-ai-perf: kept answers first, by the grid's version and the plans and its own cells, as cheap to ask as can
	# be (only a spot the quick yes below turned down was ever kept); on the whole map that is the key; in a window, on
	# a miss, by what the window holds (the grid changed somewhere else since), further down)
	var vkey: Array = [_ver, whole, c, sz, plan.keys(), mine.keys()]
	var got = _lc.get(vkey)
	if got != null:
		return _verdict(g, t, me, foot, sz, whole, got)
	# the quick yes: free ground two cells wide all round it, so every lane round it stays
	var ring := Rect2i(c - Vector2i(RING, RING), sz + Vector2i(RING, RING) * 2)
	var all_free := true
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			if foot.has_point(Vector2i(x, y)):
				continue
			if x < 0 or y < 0 or x >= W or y >= H:
				all_free = false
				break
			var i := y * W + x
			if not ((free_i(g, i) or mine.has(i)) and not plan.has(i)):
				all_free = false
				break
		if not all_free:
			break
	if all_free:
		return ""
	# (brood-ai-perf: the pieces of ground this footprint would cut off depend only on the free cells under the window
	# and, round the window, which blocks are the open map; on the whole map on the grid (the same while g.solid_log
	# is), the plans' cells and its own cells. Kept by those (_lc), so the same spot asked again (a Sire with no nest
	# asked the same 20 spots every think, 12 ms) is only the units' count, _verdict)
	# the window (block coordinates, inclusive), or the whole map; and the free cells under it (the grid's, its own cells
	# free, the plans' shut), cw a row
	var mkey: Array
	var x0 := 0
	var y0 := 0
	var x1 := W - 2
	var y1 := H - 2
	if not whole:
		x0 = maxi(0, c.x - MARGIN)
		y0 = maxi(0, c.y - MARGIN)
		x1 = mini(W - 2, c.x + sz.x - 1 + MARGIN)
		y1 = mini(H - 2, c.y + sz.y - 1 + MARGIN)
	var cw := W if whole else x1 - x0 + 2
	var cells: PackedByteArray
	if whole:
		cells = _free.duplicate()
	else:
		cells = PackedByteArray()
		for y in range(y0, y1 + 2):
			cells.append_array(_free.slice(y * W + x0, y * W + x1 + 2))
	var ch := cells.size() / cw
	var changed := PackedInt32Array()          # (the cells changed, in the window's numbering)
	for pass_i in 2:
		var src: Dictionary = mine if pass_i == 0 else plan
		var v := 1 if pass_i == 0 else 0
		for i0 in src:
			var cx := int(i0) % W - x0
			var cy := int(i0) / W - y0
			if cx < 0 or cy < 0 or cx >= cw or cy >= ch:
				continue
			cells[cy * cw + cx] = v
			changed.append(cy * cw + cx)
	if whole:
		mkey = vkey
	else:
		# (round the window: which blocks are the open map, where its ways out are looked for)
		var edge := PackedByteArray()
		if y0 > 0:
			edge.append_array(_inmain.slice((y0 - 1) * W + x0, (y0 - 1) * W + x1 + 1))
		if y1 < H - 2:
			edge.append_array(_inmain.slice((y1 + 1) * W + x0, (y1 + 1) * W + x1 + 1))
		for y in range(y0, y1 + 1):
			edge.append(_inmain[y * W + x0 - 1] if x0 > 0 else 2)
			edge.append(_inmain[y * W + x1 + 1] if x1 < W - 2 else 2)
		mkey = [c, sz, cells, edge]
	got = _lc.get(mkey) if not whole else null
	if got == null:
		got = _cut_off(c, sz, foot, cells, cw, changed, x0, y0, x1, y1, whole)
		_lc[mkey] = got
	_lc[vkey] = got
	return _verdict(g, t, me, foot, sz, whole, got)


## The pieces of open ground a footprint `foot` would cut off from the open map (_check's sums): [x0, y0, ww, wh, piece
## of each window block (-1 none), [blocks of each piece, in the scan order]], or [] for none.
static func _cut_off(c: Vector2i, sz: Vector2i, foot: Rect2i, cells: PackedByteArray, cw: int, changed: PackedInt32Array, x0: int, y0: int, x1: int, y1: int, whole: bool) -> Array:
	var W := Game.W
	var H := Game.H
	var ww := x1 - x0 + 1
	var wh := y1 - y0 + 1
	var n := ww * wh
	var ob := PackedByteArray()          # open before
	var oa: PackedByteArray              # open after
	# (brood-ai-perf: the blocks open before are the grid's own open blocks (_open, the same test on _free) but for the
	# blocks with a cell of its own or of a plan in them, tested again on the window's cells; the blocks open after are
	# those, less the blocks touching the footprint. The same as testing every block, without a loop over all of them)
	for ly in wh:
		var st := (y0 + ly) * W + x0
		ob.append_array(_open.slice(st, st + ww))
	for i0 in changed:
		var cx := i0 % cw
		var cy := i0 / cw
		for by in range(maxi(cy - 1, 0), mini(cy, wh - 1) + 1):
			for bx in range(maxi(cx - 1, 0), mini(cx, ww - 1) + 1):
				var i := by * cw + bx
				ob[by * ww + bx] = 0 if cells[i] == 0 or cells[i + 1] == 0 or cells[i + cw] == 0 or cells[i + cw + 1] == 0 else 1
	oa = ob.duplicate()
	for by in range(maxi(foot.position.y - 1, y0), mini(foot.end.y - 1, y1) + 1):
		for bx in range(maxi(foot.position.x - 1, x0), mini(foot.end.x - 1, x1) + 1):
			oa[(by - y0) * ww + (bx - x0)] = 0          # (a block touching the footprint is shut after)
	# where the ways out are: a window's edge block with an open block of the open map just outside it; on the whole
	# map, the open map's blocks far from the spot (the biggest piece, before)
	var seeds_b := PackedInt32Array()
	var seeds_a := PackedInt32Array()
	if whole:
		var far := Rect2i(c - Vector2i(MARGIN, MARGIN), sz + Vector2i(MARGIN, MARGIN) * 2)
		var got := false
		for ly in wh:
			for lx in ww:
				var j := ly * ww + lx
				if ob[j] == 1 and oa[j] == 1 and _inmain[ly * W + lx] == 1 and not far.has_point(Vector2i(lx, ly)):
					seeds_b.append(j)
					seeds_a.append(j)
					got = true
					break
			if got:
				break
		if not got:
			return []          # (no open map away from it to speak of)
	else:
		for ly in wh:
			for lx in ww:
				if lx != 0 and ly != 0 and lx != ww - 1 and ly != wh - 1:
					continue
				var j := ly * ww + lx
				if ob[j] == 0:
					continue
				var x := x0 + lx
				var y := y0 + ly
				var outside := false
				for dv in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var ox: int = x + dv.x
					var oy: int = y + dv.y
					if ox < x0 or oy < y0 or ox > x1 or oy > y1:
						if ox >= 0 and oy >= 0 and ox <= W - 2 and oy <= H - 2 and _inmain[oy * W + ox] == 1:
							outside = true
							break
				if outside:
					seeds_b.append(j)
					if oa[j] == 1:
						seeds_a.append(j)
	# the ground that had a way out and lost it (still open: not under the footprint), in pieces (4-way), in the order
	# the scan comes on them. (brood-ai-perf: from the pieces of open ground before and after (_runs: each row's runs of
	# open blocks joined to the runs they touch above), not two floods block by block: a block had a way out before if
	# its piece before holds a way-out block (seeds_b), and has one after the same way; ground that lost it is a whole
	# piece after (the pieces after lie inside the pieces before), so the pieces lost are those)
	var rb_ := _runs(ob, ww, wh)
	var ra_ := _runs(oa, ww, wh)
	var out_b := {}
	for sj in seeds_b:
		out_b[_root_at(rb_, sj, ww)] = true
	var out_a := {}
	for sj in seeds_a:
		out_a[_root_at(ra_, sj, ww)] = true
	var rs: PackedInt32Array = ra_[0]
	var re: PackedInt32Array = ra_[1]
	var root: PackedInt32Array = ra_[2]
	var pid := PackedInt32Array()
	var pieces: Array = []
	var piece_of := {}          # a lost piece's root run -> its number
	for m in rs.size():
		var rt := root[m]
		if out_a.has(rt):
			continue
		var id = piece_of.get(rt)
		if id == null:
			if rt != m or not out_b.has(_root_at(rb_, rs[m], ww)):
				continue          # (its first run is the root: not lost there, not lost at all)
			id = pieces.size()
			piece_of[rt] = id
			pieces.append(0)
			if pid.is_empty():
				pid.resize(n)
				pid.fill(-1)
		pieces[id] = int(pieces[id]) + re[m] - rs[m]
		for jj in range(rs[m], re[m]):
			pid[jj] = id
	if pieces.is_empty():
		return []
	return [x0, y0, ww, wh, pid, pieces]


## The answer from the cut-off pieces (_cut_off): its own units in a piece (a grub, a warrior: the creature rooting
## itself is a footprint after), else a piece too big; a piece in the scan order decides, as before.
static func _verdict(g: Game, t: int, me: Unit, foot: Rect2i, sz: Vector2i, whole: bool, got: Array) -> String:
	if got.is_empty():
		return ""
	var x0: int = got[0]
	var y0: int = got[1]
	var ww: int = got[2]
	var wh: int = got[3]
	var pid: PackedInt32Array = got[4]
	var pieces: Array = got[5]
	var units := PackedInt32Array()
	units.resize(pieces.size())
	for u in g.units_near(Vector2(foot.get_center()) * T, (MARGIN + maxi(sz.x, sz.y)) * T * 1.5) if not whole else g.units:
		if u == me or u.dead or u.team != t or u.is_air() or u._k_still or BroodRoot.has_fp(u) or u.off_field:
			continue
		var uc := g.cell_of(u.position)
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var bc: Vector2i = uc + d - Vector2i(x0, y0)
			if bc.x < 0 or bc.y < 0 or bc.x >= ww or bc.y >= wh:
				continue
			var id := pid[bc.y * ww + bc.x]
			if id >= 0:
				units[id] += 1
				break
	for i in pieces.size():
		if units[i] > 0:
			return "It would shut %d of its own in." % units[i]
		if int(pieces[i]) > TINY:
			return "It would close a pocket (keep a way out two tiles wide)."
	return ""


## (brood-ai-perf) _cut_off's answers, by what they depend on (_check).
const LC_MAX := 3000
static var _lc := {}
static var _lc_g: Game = null


# ------------------------------------------------------------------ the swamp a source holds

## The rooted Rootmaws of src's side that stand on src's swamp and on no other source's: they go dry (and uproot) if
## src gets up. Swamp as Game._update_swamp lays it (an oval, 1.15 tall), at the radius each source has reached.
static func feeds_maws(g: Game, src: Unit) -> Array:
	var out: Array = []
	if src == null or src.dead or not BroodNew.rooted(src):
		return out
	var srcs := BroodNew.swamp_sources(g, src.team)
	var mine := [BroodRoot.anchor(g, src) / T, minf(BroodNew.swamp_full(src), float(src.nb.get("swr", 0.0)))]       # (start-spots-fix: as swamp_sources)
	for m in g.units:
		if m.dead or m.team != src.team or m.kind != BroodNew.MAW or m.tesla_mode == "packed":
			continue
		var mc := Vector2(g.cell_of(m.position)) + Vector2(0.5, 0.5)
		if not _in_swamp(mc, mine):
			continue
		var other := false
		for s in srcs:
			if ((s[0] as Vector2) - (mine[0] as Vector2)).length() < 0.01:
				continue          # (src itself)
			if _in_swamp(mc, s):
				other = true
				break
		if not other:
			out.append(m)
	return out


static func _in_swamp(cell_mid: Vector2, src: Array) -> bool:
	var dx: float = cell_mid.x - (src[0] as Vector2).x
	var dy: float = (cell_mid.y - (src[0] as Vector2).y) * 1.15
	var r: float = src[1]
	return dx * dx + dy * dy <= r * r


# ------------------------------------------------------------------ the safety net: its own shut in

## Is this a unit of side t that can be shut in (on foot, not rooted, not an egg or a pile)?
static func walker(u: Unit, t: int) -> bool:
	return not u.dead and u.team == t and not u.is_air() and not u._k_still and not u.off_field \
			and not BroodRoot.has_fp(u) and not BroodRoot.in_cocoon(u) and u.nb_pass <= 0.0


## Region id -> its units: side t's walkers in a walkable area other than the open map that borders one of side t's
## rooted creatures (shut in by its own: pockets the enemy's walls make are not counted).
static func pockets(g: Game, t: int) -> Dictionary:
	var main := main_region(g)
	var out := {}
	var by_region := {}
	var gr := gate_region(g, t)
	for u in g.units:
		if not walker(u, t):
			continue
		var r := g.region_of(g.cell_of(u.position))
		if r < 0 or r == main or r == gr:
			continue
		if not by_region.has(r):
			by_region[r] = []
		by_region[r].append(u)
	if by_region.is_empty():
		return out
	var touch := _touching(g, t)
	for r in by_region:
		if touch.has(r):
			out[r] = by_region[r]
	return out


## Is cell c in a walkable area shut in by side t's own rooted creatures (not the open map)?
static func own_pocket(g: Game, c: Vector2i, t: int) -> bool:
	if off:
		return false
	var r := g.region_of(c)
	if r < 0 or r == main_region(g) or r == gate_region(g, t):
		return false
	return _touching(g, t).has(r)


## THE RAMP GATE (brood-ramp-block, scripts/ai_brood_ramp_block.gd): the Mound Turtle a side's computer roots across its
## main's ramp on purpose to shut riders out. While it stands there the main it shuts is no pocket: its creatures there
## are not walked out through it (a hatchling, a unit pushed aside) and it is not uprooted to let them out.
static var _gates := {}          # team -> [Game, Unit, inside cell]


static func set_gate(g: Game, t: int, u: Unit, inside: Vector2i) -> void:
	if u == null:
		_gates.erase(t)
	else:
		_gates[t] = [g, u, inside]


## The region the side's shut ramp gate keeps (-1: none).
static func gate_region(g: Game, t: int) -> int:
	var e = _gates.get(t)
	if e == null or e[0] != g:
		return -1
	var u = e[1]
	if not is_instance_valid(u) or (u as Unit).dead or not BroodRoot.has_fp(u):
		return -1
	return g.region_of(e[2])


## Out on the open map for a unit of side t walking out through its own creatures (BroodRoot.pass_move, exit_point).
static func out_ok(g: Game, c: Vector2i, t: int) -> bool:
	return g.in_open_map(c) and not own_pocket(g, c, t)


static var _tg: Game = null
static var _tver := -1
static var _tt := -1
static var _tfp := -1
static var _tcache := {}


## Region id -> the rooted creatures of side t whose footprints border it.
static func _touching(g: Game, t: int) -> Dictionary:
	g.region_of(Vector2i.ZERO)
	if _tg == g and _tver == g.solid_log.size() and _tt == t and _tfp == g.nb_fp.size():
		return _tcache
	_tg = g
	_tver = g.solid_log.size()
	_tt = t
	_tfp = g.nb_fp.size()
	var out := {}
	_tcache = out
	for f in g.nb_fp:
		if not is_instance_valid(f) or f.dead or f.team != t or not BroodRoot.has_fp(f):
			continue
		var r := BroodRoot.rect_of(f)
		var c0 := Vector2i(int(r.position.x / T), int(r.position.y / T))
		var sz := Vector2i(int(round(r.size.x / T)), int(round(r.size.y / T)))
		for y in range(c0.y - 1, c0.y + sz.y + 1):
			for x in range(c0.x - 1, c0.x + sz.x + 1):
				var inside := x >= c0.x and x < c0.x + sz.x and y >= c0.y and y < c0.y + sz.y
				if inside or not g.in_map(Vector2i(x, y)):
					continue
				var rg := g.region_of(Vector2i(x, y))
				if rg < 0:
					continue
				if not out.has(rg):
					out[rg] = []
				if not (out[rg] as Array).has(f):
					out[rg].append(f)
	return out


## The creature to get up so pocket r opens onto the open map: one of side t's rooted creatures bordering both (not the
## Mother; not one in its cocoon or busy with research; a Rootmaw first, then a Sire, then a Mound Turtle that feeds no
## Rootmaw, then any turtle). null if none: they walk out through their own creatures instead.
static func blocker(g: Game, t: int, r: int) -> Unit:
	var main := main_region(g)
	var touch := _touching(g, t)
	if not touch.has(r) or not touch.has(main):
		return null
	var best: Unit = null
	var bs := 99
	for f in touch[r]:
		if not (touch[main] as Array).has(f):
			continue
		var u := f as Unit
		if u.kind == BroodNew.QUEEN or BroodRoot.in_cocoon(u) or BroodResearch.busy(u) or u.tesla_mode != "deployed":
			continue
		var s := 9
		if u.kind == BroodNew.MAW:
			s = 0
		elif BroodNew.is_father(u.kind):
			s = 1
		elif u.kind == BroodNew.TURTLE:
			s = 2 if feeds_maws(g, u).is_empty() else 3
		if s < bs:
			bs = s
			best = u
	return best


## The nearest cell of the open map (Game's biggest walkable area) reached from p through free ground and side t's own
## rooted creatures. Vector2.INF if none near.
static func exit_cell(g: Game, p: Vector2, t: int) -> Vector2:
	var main := main_region(g)
	var start := g.cell_of(p)
	if not g.in_map(start):
		return Vector2.INF
	g.region_of(start)          # (the regions worked out first: region_of below reads them as they are)
	var W := Game.W
	var seen := PackedByteArray()
	seen.resize(W * Game.H)
	var q := PackedInt32Array([g.idx(start)])
	seen[q[0]] = 1
	var head := 0
	while head < q.size() and head < 6000:
		var i := q[head]
		head += 1
		var v := int(g.solid[i])
		var free := (v == 0 or v == 5) and g.cliff[i] == 0
		if head > 1 and free and g._region[i] == main:
			return g.cell_center(Vector2i(i % W, i / W))
		var x := i % W
		for ni in [i - 1 if x > 0 else -1, i + 1 if x < W - 1 else -1, i - W, i + W]:
			if ni < 0 or ni >= seen.size() or seen[ni] == 1:
				continue
			seen[ni] = 1
			var nv := int(g.solid[ni])
			if ((nv == 0 or nv == 5) and g.cliff[ni] == 0) or BroodRoot.own_cell(g, ni, t):
				q.append(ni)
	return Vector2.INF


## How many of side t's units stand shut in by its own rooted creatures (the study's "stuck unit seconds", sampled
## once a second).
static func stuck_count(g: Game, t: int) -> int:
	var n := 0
	var p := pockets(g, t)
	for r in p:
		n += (p[r] as Array).size()
	return n
