class_name AITerritory
extends RefCounted
## THE TERRITORY MAP (job ai-strays, docs/ai_strays.md): ONE picture of the map every computer reads, made once for the
## whole match (AITerritory.of(game)) and kept fresh cheaply. Before it each part of the computers had its own idea of
## "my base": AI._home_dist (buildings only, so the Brood, which has none, was never home), the scout-deny's base points
## (buildings, sites, rooted creatures, the Mother), the Brood punish's ground (the Mother 40 tiles, rooted creatures 16),
## the Clockwork army's leash... They disagreed about the same spot, and a unit one part sent "home" another took for a
## stray far out. Now they ask here.
##  - STRUCTURES: a side's home points: its buildings (standing or going up: sites count for the scout-deny only, see
##    `sites`), its rooted Brood creatures and its Brood Mother. Refreshed every POINTS_EVERY s.
##  - home_dist(team, p): how far p is from the nearest of them (exact, as AI._home_dist measured).
##  - THE GRID: cells of CELL tiles, each marked for each side MINE (within MINE_R of its home points), THEIRS (within
##    MINE_R of an enemy structure the side has SEEN: no knowledge through the fog), FRONT (both within FRONT_R), or OPEN.
##    Refreshed every GRID_EVERY s with a two-pass distance transform (cheap: a few thousand cells).
## It decides nothing by itself; the parts and the unit manager (scripts/ai_units.gd) read it.

## THE SWITCH: `-- strays:off` plays every computer as before ai-strays (each part its own distances, no unit manager).
static var on := not OS.get_cmdline_user_args().has("strays:off")

const CELL := 4                  # tiles a cell
const MINE_R := 14.0             # (tiles) home: this near a home point (the stray detector's HOME_R)
const FRONT_R := 24.0            # (tiles) both sides this near their own: the front
const POINTS_EVERY := 0.5
const GRID_EVERY := 2.0
enum { OPEN, MINE, THEIRS, FRONT }

var game: Game
var _pts := {}                   # team -> PackedVector2Array (buildings not going up, rooted creatures, the Mother)
var _pts_sites := {}             # team -> the same with sites going up (the scout-deny's base)
var _pts_t := -999.0
var _seen := {}                  # viewer team -> {enemy building id: [team, centre]} enemy structures it has seen
var _grid := {}                  # team -> PackedByteArray of OPEN / MINE / THEIRS / FRONT
var _gw := 0
var _gh := 0
var _grid_t := -999.0


static func of(g: Game) -> AITerritory:
	if g.has_meta("ai_territory"):
		return g.get_meta("ai_territory")
	var t := AITerritory.new()
	t.game = g
	g.set_meta("ai_territory", t)
	return t


func _teams() -> Array:
	var out: Array = []
	for a in game.ais:
		if not out.has(a.team):
			out.append(a.team)
	return out


func _refresh_points() -> void:
	if game.clock - _pts_t < POINTS_EVERY and _pts_t >= 0.0:
		return
	_pts_t = game.clock
	_pts.clear()
	_pts_sites.clear()
	for b: Building in game.buildings:
		if b.dead or b.team < 0:
			continue
		if not _pts_sites.has(b.team):
			_pts_sites[b.team] = PackedVector2Array()
			_pts[b.team] = PackedVector2Array()
		var c: Vector2 = b.center()
		_pts_sites[b.team].append(c)
		if not b.ghost:
			_pts[b.team].append(c)
	for u: Unit in game.units:
		if u.dead or u.team < 0 or not u._k_nb:
			continue
		if u.kind == BroodNew.QUEEN or (BroodNew.ROOTERS.has(u.kind) and BroodNew.rooted(u)):
			if not _pts.has(u.team):
				_pts[u.team] = PackedVector2Array()
				_pts_sites[u.team] = PackedVector2Array()
			_pts[u.team].append(u.position)
			_pts_sites[u.team].append(u.position)


## The side's home points (buildings standing, rooted creatures, the Mother); `sites` adds the buildings going up.
func points(team: int, sites := false) -> PackedVector2Array:
	_refresh_points()
	var d: Dictionary = _pts_sites if sites else _pts
	return d.get(team, PackedVector2Array())


## How far p is from the side's nearest home point (INF with none): its buildings standing, its rooted creatures, its
## Mother; with `sites` the buildings going up too (the scout-deny's base). For the Crown and the Clockwork the same as
## the old AI._home_dist (they have no creatures); the Brood, which has no buildings, now has a home too.
func home_dist(team: int, p: Vector2, sites := false) -> float:
	var best := INF
	for q in points(team, sites):
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
	return sqrt(best) if best < INF else INF


func at_home(team: int, p: Vector2) -> bool:
	return home_dist(team, p) <= MINE_R * Defs.TILE


## The nearest home point to p (Vector2.INF with none).
func nearest_home(team: int, p: Vector2) -> Vector2:
	var best := INF
	var out := Vector2.INF
	for q in points(team):
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			out = q
	return out


# ------------------------------------------------------------------ the grid

func _note_seen() -> void:
	for t in _teams():
		if not _seen.has(t):
			_seen[t] = {}
		var mem: Dictionary = _seen[t]
		for id in mem.keys():
			var b = instance_from_id(id)
			if b == null or not is_instance_valid(b) or b.dead:
				mem.erase(id)          # (a building it saw is gone: the parts learn of a kill anyway)
		for b: Building in game.buildings:
			if b.dead or b.team < 0 or b.team == t or not game.hostile(t, b.team):
				continue
			var id := b.get_instance_id()
			if not mem.has(id) and game.is_visible_to(t, b.center()):
				mem[id] = [b.team, b.center()]
		for u: Unit in game.units:
			if u.dead or u.team < 0 or u.team == t or not u._k_nb or not game.hostile(t, u.team):
				continue
			if u.kind == BroodNew.QUEEN or (BroodNew.ROOTERS.has(u.kind) and BroodNew.rooted(u)):
				var id := u.get_instance_id()
				if game.is_visible_to(t, u.position):
					mem[id] = [u.team, u.position]


## Distances in cells (x10: a 10 / 14 chamfer) from every cell to the nearest source cell.
func _dist(src: PackedVector2Array) -> PackedInt32Array:
	var n := _gw * _gh
	var d := PackedInt32Array()
	d.resize(n)
	d.fill(1 << 28)
	var cs := float(CELL * Defs.TILE)
	for p in src:
		var cx := clampi(int(p.x / cs), 0, _gw - 1)
		var cy := clampi(int(p.y / cs), 0, _gh - 1)
		d[cy * _gw + cx] = 0
	for y in _gh:
		for x in _gw:
			var i := y * _gw + x
			var v := d[i]
			if x > 0: v = mini(v, d[i - 1] + 10)
			if y > 0:
				v = mini(v, d[i - _gw] + 10)
				if x > 0: v = mini(v, d[i - _gw - 1] + 14)
				if x < _gw - 1: v = mini(v, d[i - _gw + 1] + 14)
			d[i] = v
	for y in range(_gh - 1, -1, -1):
		for x in range(_gw - 1, -1, -1):
			var i := y * _gw + x
			var v := d[i]
			if x < _gw - 1: v = mini(v, d[i + 1] + 10)
			if y < _gh - 1:
				v = mini(v, d[i + _gw] + 10)
				if x < _gw - 1: v = mini(v, d[i + _gw + 1] + 14)
				if x > 0: v = mini(v, d[i + _gw - 1] + 14)
			d[i] = v
	return d


func _refresh_grid() -> void:
	if game.clock - _grid_t < GRID_EVERY and _grid_t >= 0.0:
		return
	_grid_t = game.clock
	_gw = int(ceil(float(Game.W) / CELL))
	_gh = int(ceil(float(Game.H) / CELL))
	_note_seen()
	var mine_c := int(MINE_R / CELL * 10.0)
	var front_c := int(FRONT_R / CELL * 10.0)
	for t in _teams():
		var own := _dist(points(t))
		var theirs := PackedVector2Array()
		for id in _seen.get(t, {}):
			theirs.append(_seen[t][id][1])
		var foe := _dist(theirs)
		var g := PackedByteArray()
		g.resize(_gw * _gh)
		for i in g.size():
			var a := own[i]
			var b := foe[i]
			if a <= front_c and b <= front_c and absi(a - b) <= front_c / 2:
				g[i] = FRONT
			elif a <= mine_c and a <= b:
				g[i] = MINE
			elif b <= mine_c:
				g[i] = THEIRS
			else:
				g[i] = OPEN
		_grid[t] = g


## The side's mark for the cell under p: AITerritory.OPEN / MINE / THEIRS / FRONT.
func mark(team: int, p: Vector2) -> int:
	_refresh_grid()
	if not _grid.has(team):
		return OPEN
	var cs := float(CELL * Defs.TILE)
	var cx := clampi(int(p.x / cs), 0, _gw - 1)
	var cy := clampi(int(p.y / cs), 0, _gh - 1)
	return (_grid[team] as PackedByteArray)[cy * _gw + cx]


static func word(m: int) -> String:
	return ["open", "mine", "theirs", "front"][clampi(m, 0, 3)]
