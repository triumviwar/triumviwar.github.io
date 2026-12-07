extends RefCounted
## WALLS CLOSE UP (docs/wall_gaps.md; the owner's playtest 2026-12-06: "making a wall leaves these gaps"). A palisade
## dragged up to a building, a cliff, another wall or the map's edge often stopped one cell short of it: a building's
## roof stands up to two cells above its footprint, so the pointer let go "on the building" was really on open ground
## above it, and the last post stood a cell away with a walkable hole beside it. The line now runs on by itself to
## close against what it was aimed at:
##   - from each end of the path, forward along its last stretch (an exact diagonal too), when the next cell is free
##     and the one after it closes (a building, a gate, a wall, rocks or a cliff, the map's edge, a planned piece or
##     building of the player's own, another piece of the same path), the free cell is laid as well: the hole was
##     one cell wide and a unit could walk through it;
##   - up to MAX_FILL cells when the extra cells all lie under a building's roof (the picture over the footprint), the
##     cells the player could not see or point at;
##   - "closes" counts the cell straight ahead and the two forward corners (a post that touches a building only at a
##     corner leaves no way through: paths never cut a corner between two blocked cells);
##   - a cell is only added if a piece could be laid there anyway (placement_problem), so ramps, fields, cliffs and
##     sites stay as before, and a deliberate opening of two cells or more in the open is left alone.
## The computer's walls (AIExpandWall, the ramp band) are planned by flooding the ground and
## close by construction (they never lay a dragged line); their end pieces join a building in the picture too.

const MAX_FILL := 3          # cells at most at one end (the 2nd and 3rd only under a roof)
static var enabled := true   # (off only for tools/test_wall_gaps.gd's "before" checks and pictures)


## The cells of a palisade path through `pts` (wall_path_cells), with the closing cells added at its two ends: the
## start's before the first cell (in the order a builder walks them), the end's after the last.
static func path_cells(g: Game, t: int, k: String, pts: Array) -> Array:
	var cells: Array = g.wall_path_cells(pts)
	if not enabled or k != "wall" or pts.size() < 2 or cells.size() < 2:
		return cells
	var own := {}
	for c in cells:
		own[c] = true
	var a: Vector2i = pts[0]
	var a2: Vector2i = pts[1]
	var b: Vector2i = pts[pts.size() - 1]
	var b2: Vector2i = pts[pts.size() - 2]
	var head := fill(g, t, a, _dir(a2, a), own)
	for c in head:
		own[c] = true
	var tail := fill(g, t, b, _dir(b2, b), own)
	var out: Array = []
	for i in range(head.size() - 1, -1, -1):
		out.append(head[i])
	out.append_array(cells)
	out.append_array(tail)
	return out


## The step from `from` toward `to` (one of the 8 ways; zero when they are the same cell).
static func _dir(from: Vector2i, to: Vector2i) -> Vector2i:
	return Vector2i(signi(to.x - from.x), signi(to.y - from.y))


## The free cells beyond the end `e` (going `d`) that close the line against what lies ahead; [] when it already
## touches something, when nothing closes within reach, or when a cell on the way can't take a piece.
static func fill(g: Game, t: int, e: Vector2i, d: Vector2i, own: Dictionary) -> Array:
	if d == Vector2i.ZERO:
		return []
	var unk: PackedByteArray = g._unknown_grid(t) if g._plans_by_sight(t) else PackedByteArray()
	var out: Array = []
	var p := e
	for i in MAX_FILL + 1:
		if touches(g, t, p, d, own, unk):
			# (the owner 2026-12-06: "if I leave 1 square gap, it's a gap; what was not supposed to happen is gaps when
			# 2 buildings meet": only a line that meets a building is closed up; one stopped short of a wall, a cliff,
			# rocks or the map's edge keeps its gap)
			return out if out.is_empty() or _faces_building(g, t, p, d) else []
		if i == MAX_FILL:
			break
		var n := p + d
		if not g.in_map(n) or own.has(n) or g.placement_problem(t, "wall", n) != "":
			return []
		if i >= 1 and not under_roof(g, n):
			return []
		out.append(n)
		p = n
	return []


## Does a piece at p close against something ahead of it (going d): the cell straight on, or a forward corner.
static func touches(g: Game, t: int, p: Vector2i, d: Vector2i, own: Dictionary, unk: PackedByteArray) -> bool:
	var ahead: Array
	if d.x != 0 and d.y != 0:
		ahead = [p + d, p + Vector2i(d.x, 0), p + Vector2i(0, d.y)]
	else:
		var s := Vector2i(d.y, d.x)          # (across the run)
		ahead = [p + d, p + d + s, p + d - s]
	for c in ahead:
		if closes(g, t, c, own, unk):
			return true
	return false


## A cell a line can close against: off the map, taken (anything but open ground or a Farm's rows and a Mill's yard,
## which men walk), a site planned by the player's side, or a piece of the same path.
static func closes(g: Game, t: int, c: Vector2i, own: Dictionary, unk: PackedByteArray) -> bool:
	if not g.in_map(c):
		return true
	if own.has(c):
		return true
	var i := g.idx(c)
	var s: int = g.solid[i]
	if s != 0 and s != 5 and (unk.is_empty() or unk[i] == 0):
		return true
	var gh := g.side_ghost_at(t, c)
	return gh != null and not gh.dead


## A cell the player can't see the ground of: under the picture of a building standing just below it (its roof
## reaches over the cells above its footprint), not in its footprint.
static func under_roof(g: Game, c: Vector2i) -> bool:
	var cr := Rect2(Vector2(c) * Game.T, Vector2(Game.T, Game.T))
	for b in g.buildings:
		if b.dead or b.kind == "wall" or b.kind == "gate":
			continue
		var r: Rect2 = b.rect()
		if c.x < b.cell.x - 1 or c.x > b.cell.x + b.size.x or c.y >= b.cell.y or c.y < b.cell.y - MAX_FILL - 1:
			continue
		var sr: Rect2 = b.sprite_rect()
		var hit := sr.intersection(cr)
		if hit.get_area() >= cr.get_area() * 0.5 and not r.intersects(cr.grow(-1.0)):
			return true
	return false


## Does the cell n (the one a line would add, going d) sit right against a building (or a building of the side's own
## plan) ahead of it: straight on or at a forward corner. Walls, gates, rocks, cliffs and the map's edge don't count:
## a one-cell gap left beside those is an opening on purpose.
static func _faces_building(g: Game, t: int, n: Vector2i, d: Vector2i) -> bool:
	var ahead: Array
	if d.x != 0 and d.y != 0:
		ahead = [n + d, n + Vector2i(d.x, 0), n + Vector2i(0, d.y)]
	else:
		var s := Vector2i(d.y, d.x)
		ahead = [n + d, n + d + s, n + d - s]
	for c in ahead:
		for b in g.buildings:
			if b.dead or b.kind == "wall" or b.kind == "gate":
				continue
			if Rect2i(b.cell, b.size).has_point(c):
				return true
		var gh := g.side_ghost_at(t, c)
		if gh != null and not gh.dead and gh.kind != "wall" and gh.kind != "gate":
			return true
	return false
