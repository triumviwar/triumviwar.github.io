class_name GearLinks
extends RefCounted
## GEAR LINKS (the owner, 2026-12-02; docs/clockwork_gear_links.md). Two rules that make a Clockwork base WANT to connect.
##
## LINKED CLOCKTOWERS. Every Clocktower joined into one gear network (rings meshed in any chain, or a CLIFF SHAFT) makes
## every building in that network work faster: Defs.GEAR_LINK "step" (+10%) for each Clocktower beyond the first, at most
## "max" (+20%, at 3). It speeds the work (cogs, Tension, training, research: GearNet.speed_mult), not what the ground holds
## (a hall's brass and spring life are the same, only drawn sooner). Cut the chain and each part keeps only its own towers.
## Shown on the placing ghost (LINKED +10% / JOINS 2 TOWERS +10%), the building's card and THE GEAR VIEW (the network's
## bonus by each Clocktower); a linked network's rings turn faster too.
##
## CLIFF SHAFTS. A Clockwork building whose ring reaches a cliff edge carries a SHAFT SITE: an upright shaft with a gear at
## the top, biting the ring's rim from above, and a gear at the bottom, lying on the ground of the other level just past the
## cliff (or the other way round, from the foot of the cliff up). The placing ghost shows it. The shaft is BUILT (at once,
## free) only while a finished Clockwork building of the same side stands on the other level with its ring in reach of the
## far gear (within the link gap, Defs.GEAR "slack"); when such a building appears later, it is built then. A built shaft
## meshes the two buildings: their networks become one. High to low and low to high alike. Kill either end and the shaft
## breaks (its stump stays drawn a while, LINK BROKEN); a new building at either end builds it again.
## A building has at most one shaft (the shortest crossing). A new building may be placed where its ring reaches a waiting
## shaft's far gear, or where its own shaft would reach a linked building: it links through the shaft (GearNet.candidate).
##
## All worked out from the buildings (positions, the height map), so an online guest and a replay see the same. Code-drawn
## stand-in art: docs/art_style_inconsistency.md "Cliff shafts".

const T := Defs.TILE
const FY := Game.FIELD_Y
const DIRS := 32
const STEP := 4.0                   # px (gear space) of the walk across the cliff

static var _sites := {}             # "kind|x|y|big" -> site ({} for none): the height map never changes in a match
static var _sites_map := 0          # the map's instance id the cache is for


## The shaft gear's pitch radius (gear space).
static func shaft_r() -> float:
	return GearNet.radius_of_teeth(int(Defs.GEAR_LINK["teeth"]))


static func on() -> bool:
	return Defs.gear_mode and Defs.gear_links


## The ground at gear-space point g: [height (-1 off the map), cliff, ramp, water].
static func _ground(game: Game, g: Vector2) -> Array:
	var c := game.cell_of(Vector2(g.x, g.y * FY))
	if not game.in_map(c):
		return [-1, 0, 0, 0]
	var i := game.idx(c)
	return [int(game.height[i]), int(game.cliff[i]) if not game.cliff.is_empty() else 0,
		int(game.ramp[i]) if not game.ramp.is_empty() else 0, int(game.water[i]) if not game.water.is_empty() else 0]


## THE SHAFT SITE of a building of `kind` at cell c (on its big ring: `big`): {"rim": the top/near gear's centre on the
## ring's rim, "far": the other gear's centre on the other level, "u": the direction (gear space), "lv": the building's
## level, "flv": the other level}, all in gear space; {} where its ring reaches no cliff edge.
static func site(game: Game, kind: String, c: Vector2i, big := false) -> Dictionary:
	if game == null or game.height.is_empty() or game.cliff.is_empty() or not Defs.BUILDINGS.has(kind):
		return {}
	var key := "%s|%d|%d|%d" % [kind, c.x, c.y, int(big or GearNet.big_only(kind))]
	if _sites_map != game.get_instance_id():
		_sites = {}
		_sites_map = game.get_instance_id()
	if _sites.has(key):
		return _sites[key]
	var out := _site(game, kind, c, big)
	_sites[key] = out
	return out


static func _site(game: Game, kind: String, c: Vector2i, big: bool) -> Dictionary:
	var size: Vector2i = Defs.BUILDINGS[kind]["size"]
	var g := GearNet.gpos(Vector2(c) * T + Vector2(size) * T * 0.5)
	var r := GearNet.ring_r(kind, size, big or GearNet.big_only(kind))
	var lv := GearNet.foot_level(game, c, size)
	var flv := 1 - lv
	var reach := float(Defs.GEAR_LINK["reach"]) * T
	var rs := shaft_r()
	var best := {}
	var bd := INF
	for i in DIRS:
		var u := Vector2.from_angle(TAU * float(i) / float(DIRS))
		# (from the centre to the rim the ground stays on the building's level, or the plateau's rim cells: the ring may
		# lie over the lip)
		var ok := true
		var s := r * 0.5
		while s < r:
			var gr := _ground(game, g + u * s)
			if int(gr[0]) < 0 or int(gr[2]) == 1 or int(gr[3]) == 1 or (int(gr[0]) != lv and int(gr[1]) == 0):
				ok = false
				break
			s += STEP * 2.0
		if not ok:
			continue
		var rim := g + u * r
		# walk out from the rim: across at least one cliff cell, then onto the other level's open ground (no ramp: a ramp
		# is a way up, not a cliff; no water)
		var crossed := false
		var far := Vector2.INF
		var d := 0.0
		while d <= reach:
			var p := rim + u * d
			var gr2 := _ground(game, p)
			if int(gr2[0]) < 0 or int(gr2[2]) == 1 or int(gr2[3]) == 1:
				break
			if int(gr2[1]) == 1:
				crossed = true
			elif int(gr2[0]) == flv:
				if crossed:
					far = p
				break
			elif crossed:
				break          # (back onto its own level past a cliff cell: a corner, not a crossing)
			d += STEP
		if far == Vector2.INF:
			continue
		# the far gear lies on the other level, a little past the foot (or the lip) so it sits on that ground
		var fg := far + u * rs * 0.7
		var gr3 := _ground(game, fg)
		if int(gr3[0]) != flv or int(gr3[1]) == 1 or int(gr3[2]) == 1 or int(gr3[3]) == 1:
			fg = far
		var dist := rim.distance_to(fg)
		if dist < bd - 0.5:
			bd = dist
			best = {"rim": rim, "far": fg, "u": u, "lv": lv, "flv": flv}
	return best


## Does b's ring (a building of the same side on the site's other level) reach the site's far gear?
static func reaches(game: Game, st: Dictionary, b: Building) -> bool:
	if st.is_empty() or b == null or not is_instance_valid(b) or b.dead or not GearNet.has_gear(b):
		return false
	if GearNet.b_level(b) != int(st["flv"]):
		return false
	var far: Vector2 = st["far"]
	var gap := far.distance_to(GearNet.b_c(b)) - shaft_r() - GearNet.b_r(b)
	if gap > float(Defs.GEAR["slack"]) * T:
		return false
	return GearNet.joint_ok(game, far, shaft_r(), GearNet.b_c(b), GearNet.b_r(b), int(st["flv"]))


## Would a ring of `kind` at cell c (team's) reach the far gear of the site `st`? (A new building placed below a waiting
## shaft.)
static func ring_reaches(game: Game, st: Dictionary, kind: String, c: Vector2i, big := false) -> bool:
	if st.is_empty():
		return false
	var size: Vector2i = Defs.BUILDINGS[kind]["size"]
	if GearNet.foot_level(game, c, size) != int(st["flv"]):
		return false
	var g := GearNet.gpos(Vector2(c) * T + Vector2(size) * T * 0.5)
	var r := GearNet.ring_r(kind, size, big or GearNet.big_only(kind))
	var far: Vector2 = st["far"]
	var gap := far.distance_to(g) - shaft_r() - r
	return gap <= float(Defs.GEAR["slack"]) * T and GearNet.joint_ok(game, far, shaft_r(), g, r, int(st["flv"]))


## A building's own shaft site ({} for none).
static func site_of(b: Building) -> Dictionary:
	if b == null or not is_instance_valid(b) or not GearNet.has_gear(b):
		return {}
	return site(b.game, b.kind, b.cell, b.gear_big)


## The far gear drawn meshed with the receiver's ring (when that is close to the site's spot), else at the site's spot
## (gear space).
static func far_draw(st: Dictionary, recv: Building) -> Vector2:
	var far: Vector2 = st["far"]
	if recv == null or not is_instance_valid(recv):
		return far
	var rc := GearNet.b_c(recv)
	var d := far.distance_to(rc)
	if d < 0.001:
		return far
	var p := rc + (far - rc) / d * (GearNet.b_r(recv) + shaft_r())
	return p if p.distance_to(far) <= T * 1.2 else far


## The bonus a gear network with `towers` Clocktowers gives (0 for one).
static func bonus_for(towers: int) -> float:
	if not on() or towers <= 1:
		return 0.0
	var step := _step_arg if _step_arg >= 0.0 else float(Defs.GEAR_LINK["step"])
	var most := step * 2.0 if _step_arg >= 0.0 else float(Defs.GEAR_LINK["max"])
	return minf(most, step * float(towers - 1))


## (the study's switch `-- gearlinkstep:0.05`: another step, the most twice it; -1: Defs.GEAR_LINK's)
static var _step_arg := _parse_step()


static func _parse_step() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gearlinkstep:"):
			return float(a.trim_prefix("gearlinkstep:"))
	return -1.0


static func pct(b: float) -> int:
	return int(round(b * 100.0))


# ------------------------------------------------------------------ drawing (stand-in art in code)

const IRON := Color(0.28, 0.25, 0.22)
const BRASS := Color(0.86, 0.66, 0.3)
const DARK := Color(0.07, 0.06, 0.05)


## One shaft on `ci` (world space): `rim` and `far` in gear space. state: "built" (turning, brass), "rising" (scaffold:
## the receiver is still a site), "port" (a waiting site: only the top gear and a dashed outline of the far one), "ghost"
## (the placing ghost: tinted `tint`), "broken" (a snapped stump). `rot` the gears' angle.
static func draw_shaft(ci: CanvasItem, rim: Vector2, far: Vector2, state: String, rot := 0.0, tint := Color(1, 1, 1, 1)) -> void:
	ci.draw_set_transform(Vector2.ZERO)
	var a := Vector2(rim.x, rim.y * FY)
	var b := Vector2(far.x, far.y * FY)
	var rs := shaft_r()
	var n := int(Defs.GEAR_LINK["teeth"])
	var body := Color(BRASS.r * tint.r, BRASS.g * tint.g, BRASS.b * tint.b, tint.a)
	match state:
		"port":
			if _has_art() and _socket_r != null:
				# the painted empty socket waiting at the far end, the top gear on the rim
				_flat_tex(ci, _socket_r, b, rs * 2.3, Color(1, 1, 1, 0.9 * tint.a))
				_dashed_line(ci, a, b, Color(1.0, 0.85, 0.45, 0.4 * tint.a))
				_gear_tex(ci, a, rs * 0.62, rot, Color(1, 1, 1, 0.8 * tint.a))
				return
			_dashed(ci, b, rs, Color(1.0, 0.85, 0.45, 0.55 * tint.a))
			_dashed_line(ci, a, b, Color(1.0, 0.85, 0.45, 0.4 * tint.a))
			_gear(ci, a, rs * 0.62, n, rot, Color(0.75, 0.6, 0.35, 0.75 * tint.a))
			return
		"broken":
			if _has_art() and _stump_r != null and _fallen_r != null:
				# the painted snapped stump standing on the rim, its gear fallen and cracked near the far end
				_flat_tex(ci, _fallen_r, b.lerp(a, 0.1) + Vector2(6, 4), rs * 2.0, Color(0.85, 0.8, 0.75, 0.95))
				var sw := rs * 0.95
				var sh := sw * float(_stump_r.get_height()) / float(_stump_r.get_width())
				ci.draw_texture_rect(_stump_r, Rect2(a - Vector2(sw * 0.5, sh * 0.85), Vector2(sw, sh)), false)
				return
			var mid := a.lerp(b, 0.35)
			ci.draw_line(a, mid, Color(DARK.r, DARK.g, DARK.b, 0.8), 9.0, true)
			ci.draw_line(a, mid, Color(0.5, 0.36, 0.2, 0.9), 5.0, true)
			var perp := (b - a).orthogonal().normalized() * 6.0
			ci.draw_line(mid - perp, mid + perp * 0.4 + (b - a).normalized() * 5.0, Color(0.95, 0.5, 0.2, 0.9), 2.0, true)
			_gear(ci, a, rs * 0.62, n, rot, Color(0.45, 0.32, 0.2, 0.9))
			_gear(ci, b.lerp(a, 0.1) + Vector2(6, 4), rs * 0.8, n, rot + 0.6, Color(0.4, 0.3, 0.2, 0.75))      # (the fallen gear)
			return
	var rod := body if state != "rising" else Color(0.7, 0.6, 0.45, 0.55 * tint.a)
	if _has_art():
		# the painted parts (tools/clockwork/import_link_parts.py): the bottom gear, the shaft, the top gear
		var mod := Color(1, 1, 1, tint.a)
		if state == "rising":
			mod = Color(0.8, 0.75, 0.65, 0.6 * tint.a)
		elif state == "ghost":
			mod = Color(tint.r, tint.g, tint.b, 0.75 * tint.a)
		_gear_tex(ci, b, rs, -rot, mod)
		_shaft_tex(ci, a, b, rs * 0.42, mod)
		if state == "rising":
			var perp3 := (b - a).orthogonal().normalized() * 11.0
			for sgn in [-1.0, 1.0]:
				ci.draw_line(a + perp3 * sgn, b + perp3 * sgn, Color(0.55, 0.4, 0.25, 0.75), 2.0, true)
		_gear_tex(ci, a, rs * 0.62, rot, mod)
		return
	# the bottom gear first (on the far ground), then the shaft, then the top gear biting the rim
	_gear(ci, b, rs, n, -rot, rod if state != "ghost" else Color(tint.r, tint.g, tint.b, 0.75))
	ci.draw_line(a, b, Color(DARK.r, DARK.g, DARK.b, 0.75 * tint.a), 10.0, true)
	ci.draw_line(a, b, rod if state != "ghost" else Color(tint.r, tint.g, tint.b, 0.85), 5.5, true)
	# collars along the shaft (they slide along it as it turns: it reads as turning)
	var L := a.distance_to(b)
	if L > 8.0:
		var dirv := (b - a) / L
		var perp := dirv.orthogonal() * 5.5
		var k := 0.0
		var ph := fposmod(rot * 6.0, 14.0) if state == "built" else 0.0
		while k + ph < L - 6.0:
			var p := a + dirv * (k + ph + 6.0)
			ci.draw_line(p - perp, p + perp, Color(DARK.r, DARK.g, DARK.b, 0.6 * tint.a), 2.0, true)
			k += 14.0
	if state == "rising":
		# scaffold: two poles and cross braces beside the rising shaft
		var perp2 := (b - a).orthogonal().normalized() * 11.0
		for sgn in [-1.0, 1.0]:
			ci.draw_line(a + perp2 * sgn, b + perp2 * sgn, Color(0.55, 0.4, 0.25, 0.75), 2.0, true)
		var m := 4
		for i in m:
			var p0 := a.lerp(b, float(i) / m) + perp2
			var p1 := a.lerp(b, float(i + 1) / m) - perp2
			ci.draw_line(p0, p1, Color(0.55, 0.4, 0.25, 0.6), 1.5, true)
	_gear(ci, a, rs * 0.62, n, rot, rod if state != "ghost" else Color(tint.r, tint.g, tint.b, 0.9))


## A small flat gear lying on the ground (an ellipse at the 3/4 angle) at world point c.
static func _gear(ci: CanvasItem, c: Vector2, r: float, n: int, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var step := TAU / float(n)
	var h := r * 0.22
	for k in n:
		var a := step * float(k) + rot
		for e in [[-0.32, -0.5], [-0.16, 0.5], [0.16, 0.5], [0.32, -0.5]]:
			var rr := r + h * float(e[1])
			var v := Vector2.from_angle(a + step * float(e[0])) * rr
			pts.append(c + Vector2(v.x, v.y * FY))
	ci.draw_colored_polygon(pts, Color(col.r * 0.55, col.g * 0.55, col.b * 0.55, col.a * 0.85))
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, Color(DARK.r, DARK.g, DARK.b, col.a * 0.9), 2.4, true)
	ci.draw_polyline(loop, col, 1.2, true)
	var hub := PackedVector2Array()
	for k in 13:
		var v := Vector2.from_angle(TAU * float(k) / 12.0) * r * 0.3
		hub.append(c + Vector2(v.x, v.y * FY))
	ci.draw_colored_polygon(hub, Color(DARK.r, DARK.g, DARK.b, col.a))
	for k in 3:
		var v2 := Vector2.from_angle(rot + TAU * float(k) / 3.0) * r * 0.7
		ci.draw_line(c, c + Vector2(v2.x, v2.y * FY), Color(col.r, col.g, col.b, col.a * 0.7), 1.5, true)


static func _dashed(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var m := 20
	for i in range(0, m, 2):
		var p0 := Vector2.from_angle(TAU * float(i) / m) * r
		var p1 := Vector2.from_angle(TAU * float(i + 1) / m) * r
		ci.draw_line(c + Vector2(p0.x, p0.y * FY), c + Vector2(p1.x, p1.y * FY), col, 2.0, true)


static func _dashed_line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var d := (b - a) / L
	var s := 0.0
	while s < L:
		ci.draw_line(a + d * s, a + d * minf(s + 6.0, L), col, 2.0, true)
		s += 11.0


## THE PAINTED PARTS (ChatGPT, tools/clockwork/import_link_parts.py): four frames of the flat gear (a quarter tooth
## apart: a turning loop) and the brass shaft lying flat. Missing files keep the code drawing above.
const ART_DIR := "res://assets/gear/"
static var _art_ok := -1
static var _gear_frames: Array = []
static var _shaft_tex_r: Texture2D = null
static var _stump_r: Texture2D = null       # the broken shaft (link_stump, link_gear_fallen) and the waiting socket
static var _fallen_r: Texture2D = null
static var _socket_r: Texture2D = null


static func _has_art() -> bool:
	if _art_ok == -1:
		_art_ok = 0
		if ResourceLoader.exists(ART_DIR + "link_shaft.png") and ResourceLoader.exists(ART_DIR + "link_gear_0.png"):
			for i in 4:
				var t: Texture2D = load(ART_DIR + "link_gear_%d.png" % i)
				if t:
					_gear_frames.append(t)
			_shaft_tex_r = load(ART_DIR + "link_shaft.png")
			for f in [["link_stump.png", "s"], ["link_gear_fallen.png", "f"], ["link_socket.png", "k"]]:
				var t2: Texture2D = load(ART_DIR + String(f[0])) if ResourceLoader.exists(ART_DIR + String(f[0])) else null
				match String(f[1]):
					"s": _stump_r = t2
					"f": _fallen_r = t2
					"k": _socket_r = t2
			_art_ok = 1 if _gear_frames.size() == 4 and _shaft_tex_r != null else 0
	return _art_ok == 1


## A painted gear lying flat at world point c, radius r (the code gear's), turned by rot (a frame per quarter tooth).
static func _gear_tex(ci: CanvasItem, c: Vector2, r: float, rot: float, mod: Color) -> void:
	var quarter := TAU / 12.0 / 4.0   # the painted gear has twelve teeth
	var t: Texture2D = _gear_frames[posmod(int(floor(rot / quarter)), 4)]
	var w := r * 2.25
	var h := w * float(t.get_height()) / float(t.get_width())
	ci.draw_texture_rect(t, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false, mod)


## The painted shaft from a to b, thickness th (drawn along the line, then the transform put back).
static func _shaft_tex(ci: CanvasItem, a: Vector2, b: Vector2, th: float, mod: Color) -> void:
	var L := a.distance_to(b)
	if L < 4.0:
		return
	var h := maxf(th, L * float(_shaft_tex_r.get_height()) / float(_shaft_tex_r.get_width()))
	h = minf(h, th * 1.6)
	ci.draw_set_transform(a, (b - a).angle())
	ci.draw_texture_rect(_shaft_tex_r, Rect2(0, -h * 0.5, L, h), false, mod)
	ci.draw_set_transform(Vector2.ZERO)


## A painted part lying flat, centred on c, w wide (its own height by its picture).
static func _flat_tex(ci: CanvasItem, t: Texture2D, c: Vector2, w: float, mod: Color) -> void:
	var h := w * float(t.get_height()) / float(t.get_width())
	ci.draw_texture_rect(t, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false, mod)
