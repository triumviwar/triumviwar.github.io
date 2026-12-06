extends RefCounted
## THE WAR MAP UP CLOSE (docs/war_map_zoom.md): the drawn war map's finer land (Natural Earth 1:10m, about 2 km), in
## tiles of the file campaign/warmap_land_fine.bin (tools/campaign/make_warmap_fine.py). WarMap switches to it once
## zoomed in past FINE_AT pixels a map unit; only the tiles on screen are read, a few milliseconds a frame (want()),
## and kept while the map is open (at most KEEP tiles). Everything is in map units, as WarMapData.to_map.

const FILE := "res://campaign/warmap_land_fine.bin"
const KEEP := 160                  # tiles kept built
const BUDGET_US := 3000            # building time a frame

var tile := 10.0
var q := 100.0
var ok := false
var _bytes := PackedByteArray()
var _index := {}                   # Vector2i -> [offset, packed bytes, raw bytes]
var _built := {}                   # Vector2i -> tile (see _decode)
var _order: Array = []             # built tiles, oldest first
var _queue: Array = []             # tiles asked for, not built yet


func _init() -> void:
	if not FileAccess.file_exists(FILE):
		return
	_bytes = FileAccess.get_file_as_bytes(FILE)
	if _bytes.size() < 16 or _bytes.slice(0, 4).get_string_from_ascii() != "WMF1":
		return
	tile = _bytes.decode_float(4)
	q = _bytes.decode_float(8)
	var n := _bytes.decode_u32(12)
	for i in n:
		var o := 16 + i * 16
		_index[Vector2i(_bytes.decode_s16(o), _bytes.decode_s16(o + 2))] = [_bytes.decode_u32(o + 4), _bytes.decode_u32(o + 8), _bytes.decode_u32(o + 12)]
	ok = true


## The tiles with land, lakes or rivers in a rectangle (map units).
func keys_in(r: Rect2) -> Array:
	var out: Array = []
	if not ok:
		return out
	for ix in range(int(floor(r.position.x / tile)), int(floor(r.end.x / tile)) + 1):
		for iy in range(int(floor(r.position.y / tile)), int(floor(r.end.y / tile)) + 1):
			var k := Vector2i(ix, iy)
			if _index.has(k):
				out.append(k)
	return out


## Ask for these tiles; builds what fits in this frame's budget. True when every one of them is ready.
func want(keys: Array) -> bool:
	var all := true
	for k in keys:
		if not _built.has(k):
			all = false
			if not _queue.has(k):
				_queue.append(k)
	if all:
		return true
	var t0 := Time.get_ticks_usec()
	while not _queue.is_empty() and Time.get_ticks_usec() - t0 < BUDGET_US:
		var k: Vector2i = _queue.pop_front()
		if not keys.has(k) or _built.has(k):
			continue
		_built[k] = _decode(k)
		_order.append(k)
	while _order.size() > KEEP:
		_built.erase(_order.pop_front())
	for k in keys:
		if not _built.has(k):
			return false
	return true


const COARSE := 0.07               # map units between kept points in a thinned line


static func _thin(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() <= 2:
		return pts
	var out := PackedVector2Array([pts[0]])
	var last := pts[0]
	for i in range(1, pts.size() - 1):
		if pts[i].distance_squared_to(last) >= COARSE * COARSE:
			out.append(pts[i])
			last = pts[i]
	out.append(pts[pts.size() - 1])
	return out


func get_tile(k: Vector2i) -> Dictionary:
	return _built.get(k, {})


## A tile: {"fill": [[points, indices, box]], "lakes": [[points, indices, box]], and the lines "coast", "ripple",
## "lake_edge", "rivers": [[ring / rank (0 for the others), points, thinned points, box]]}.
func _decode(k: Vector2i) -> Dictionary:
	var e: Array = _index[k]
	var raw: PackedByteArray = _bytes.slice(int(e[0]), int(e[0]) + int(e[1])).decompress(int(e[2]), FileAccess.COMPRESSION_GZIP)
	var t := {"fill": [], "coast": [], "ripple": [], "lakes": [], "lake_edge": [], "rivers": []}
	var names := ["fill", "coast", "ripple", "lakes", "lake_edge", "rivers"]
	var o := 0
	var ox := float(k.x) * tile * q
	var oy := float(k.y) * tile * q
	var inv := 1.0 / q
	while o + 4 <= raw.size():
		var kind := raw.decode_u8(o)
		var sub := raw.decode_u8(o + 1)
		var n := raw.decode_u16(o + 2)
		o += 4
		var m := 0
		if kind == 0 or kind == 3:
			m = raw.decode_u16(o)
			o += 2
		var pts := PackedVector2Array()
		pts.resize(n)
		var x := ox
		var y := oy
		for i in n:
			x += raw.decode_s16(o)
			y += raw.decode_s16(o + 2)
			o += 4
			pts[i] = Vector2(x * inv, y * inv)
		var name: String = names[kind]
		var bx := Rect2(pts[0] if n > 0 else Vector2.ZERO, Vector2.ZERO)
		for p in pts:
			bx = bx.expand(p)
		if kind == 0 or kind == 3:
			var idx := PackedInt32Array()
			idx.resize(m)
			for i in m:
				idx[i] = raw.decode_u16(o)
				o += 2
			t[name].append([pts, idx, bx])
		else:
			# a line keeps a lighter copy for the middle zooms (a point at least COARSE units from the one before)
			t[name].append([sub, pts, _thin(pts), bx])
	return t
