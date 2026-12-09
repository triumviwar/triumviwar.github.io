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


# ------------------------------------------------------------------ drawing: THE GEAR TOWER
#
# THE GEAR TOWER (the owner, 2026-12-09: "too simple, just a bar... a tower... a cog on top of the tower and one at the bottom,
# and the cog size to match the teeth of the other"). A lattice tower of iron rails and brass braces stands against the cliff
# with the drive shaft up its middle; a COG lies flat at each end, on the shaft. The cogs are the painted gear rings themselves
# (GearArt's "idler" kind: the same tooth strip, the same Defs.GEAR "pitch", Defs.GEAR_LINK "teeth" teeth), set so their
# pitch circle touches the ring's (centre = the ring's centre + (ring's pitch radius + the cog's) along the shaft's line) and
# turned by THE MESH RULE (GearNet.mesh_phase) from the ring's own angle every frame: each tooth sits in the ring's gap, and
# the cog turns the other way round at the ring's rim speed. The top cog meshes with the ring on the high ground, the bottom
# cog with the ring on the low ground. The tower itself is drawn in code (stand-in art, docs/art_style_inconsistency.md
# "Cliff gear tower"); painted parts drop in through tools/clockwork/import_link_tower.py (assets/gear/link_tower_*.png).

const OUTLINE := Color(0.07, 0.06, 0.05)
const IRON := Color(0.28, 0.25, 0.22)
const IRON_LIT := Color(0.47, 0.42, 0.36)
const IRON_DARK := Color(0.17, 0.15, 0.13)
const BRASS := Color(0.86, 0.66, 0.3)
const BRASS_LIT := Color(1.0, 0.86, 0.5)
const BRASS_DARK := Color(0.5, 0.33, 0.12)
const WOOD := Color(0.55, 0.4, 0.25)
const DARK := OUTLINE
const TOWER_W := 9.5                 # px: half the tower's width (rail to rail)
const RUNG := 13.0                   # px between the rungs (and the cross braces)


## Where the two cogs go and how they are turned. `rim`, `far`: the shaft site's ends (gear space). `mesh` (all optional):
## "a": [ring centre, ring pitch radius, teeth, angle] of the ring at the rim's end, "b": the same for the ring at the far end,
## "hi": true when the rim's end is the HIGH one (default). Without a ring the cog sits on the given point, turned by `rot`.
## {"a", "b": cog centres (gear space), "pa", "pb": their angles, "top", "bot" ("a" / "b": which end is high)}.
static func cogs(rim: Vector2, far: Vector2, rot: float, mesh: Dictionary) -> Dictionary:
	var n := int(Defs.GEAR_LINK["teeth"])
	var rs := shaft_r()
	var out := {"a": rim, "b": far, "pa": rot, "pb": -rot, "top": "a", "bot": "b"}
	var ra: Array = mesh.get("a", [])
	if ra.size() >= 4:
		var ca: Vector2 = ra[0]
		var d := rim - ca
		if d.length() > 0.001:
			var u := d.normalized()
			out["a"] = ca + u * (float(ra[1]) + rs)
			out["pa"] = GearNet.mesh_phase(float(ra[3]), int(ra[2]), u.angle(), n)
	var rb: Array = mesh.get("b", [])
	if rb.size() >= 4:
		var cb: Vector2 = rb[0]
		var d2 := far - cb
		if d2.length() > 0.001:
			var u2 := d2.normalized()
			var p := cb + u2 * (float(rb[1]) + rs)
			if p.distance_to(far) <= T * 1.2:
				out["b"] = p
				out["pb"] = GearNet.mesh_phase(float(rb[3]), int(rb[2]), u2.angle(), n)
	if not bool(mesh.get("hi", true)):
		out["top"] = "b"
		out["bot"] = "a"
	return out


static func _w(g: Vector2) -> Vector2:
	return Vector2(g.x, g.y * FY)


## One link on `ci` (world space): `rim` and `far` in gear space (see cogs() and `mesh`). state: "built" (turning), "rising"
## (the receiver is still a site: the tower climbs in scaffold, `mesh` "prog" 0..1), "port" (a waiting site: the cog at the
## building's end, an empty socket and the tower's dashed outline at the other), "ghost" (the placing ghost, tinted `tint`),
## "broken" (the tower snapped, its top cog fallen).
static func draw_shaft(ci: CanvasItem, rim: Vector2, far: Vector2, state: String, rot := 0.0, tint := Color(1, 1, 1, 1), mesh := {}) -> void:
	ci.draw_set_transform(Vector2.ZERO)
	var cg := cogs(rim, far, rot, mesh)
	var n := int(Defs.GEAR_LINK["teeth"])
	var rs := shaft_r()
	var top_g: Vector2 = cg[cg["top"]]
	var bot_g: Vector2 = cg[cg["bot"]]
	var top := _w(top_g)
	var bot := _w(bot_g)
	var a_w := _w(cg["a"])
	var b_w := _w(cg["b"])
	_load_art()
	match state:
		"broken":
			# the bottom cog still lies there, the tower snapped a third of the way up, its top cog fallen beside it
			_cog(ci, bot, 0.0, Color(0.6, 0.5, 0.42, 0.9), true)
			if _stub_r != null:
				# (the painted snapped tower, standing on its foot)
				var sw := TOWER_W * 3.4
				var sh := sw * float(_stub_r.get_height()) / float(_stub_r.get_width())
				ci.draw_texture_rect(_stub_r, Rect2(bot - Vector2(sw * 0.5, sh - 4.0), Vector2(sw, sh)), false)
			else:
				_tower(ci, bot, top, "broken", 0.0, Color(0.8, 0.74, 0.68, 1.0), 0.38)
			var fall := bot.lerp(top, 0.15) + Vector2(rs * 0.9, 6)
			if _fallen_r != null:
				_flat_tex(ci, _fallen_r, fall, rs * 2.0, Color(0.85, 0.8, 0.75, 0.95))
			else:
				_cog(ci, fall, 0.6, Color(0.55, 0.45, 0.35, 0.85), false)
			return
		"port":
			# the cog at the building's end turning in its ring; the empty socket and the tower's dashed outline at the other
			var own := a_w
			var other := b_w
			if _socket_r != null:
				_flat_tex(ci, _socket_r, other, rs * 2.3, Color(1, 1, 1, 0.9 * tint.a))
			else:
				_dashed(ci, other, rs, Color(1.0, 0.85, 0.45, 0.55 * tint.a))
			_tower_outline(ci, bot, top, Color(1.0, 0.85, 0.45, 0.45 * tint.a))
			_cog(ci, own, float(cg["pa"]), Color(1, 1, 1, 0.85 * tint.a), true)
			_cap(ci, own, own == top, Color(1, 1, 1, 0.85 * tint.a))
			return
	var mod := Color(1, 1, 1, tint.a)
	var frame_mod := Color(1, 1, 1, tint.a)
	var prog := 1.0
	if state == "ghost":
		mod = Color(lerpf(1.0, tint.r, 0.55), lerpf(1.0, tint.g, 0.55), lerpf(1.0, tint.b, 0.55), 0.8 * tint.a)
		frame_mod = Color(lerpf(1.0, tint.r, 0.6), lerpf(1.0, tint.g, 0.6), lerpf(1.0, tint.b, 0.6), 0.75 * tint.a)
	elif state == "rising":
		mod = Color(0.85, 0.8, 0.72, 0.7 * tint.a)
		prog = clampf(float(mesh.get("prog", 0.35)), 0.15, 1.0)
	var pt := float(cg["pa"]) if cg["top"] == "a" else float(cg["pb"])
	var pb := float(cg["pb"]) if cg["bot"] == "b" else float(cg["pa"])
	# both cogs lie flat on the ground; the tower STANDS, so it is drawn over them: up from the bottom cog's hub, across, and
	# down into the top cog's hub (_path)
	_cog(ci, bot, pb, mod, true)
	_cog(ci, top, pt, Color(mod.r, mod.g, mod.b, mod.a * (0.75 if state == "rising" else 1.0)), true)
	_tower(ci, bot, top, state, pt, frame_mod, prog)


## A flat cog of the link: the painted ring of Defs.GEAR_LINK "teeth" teeth (GearArt "idler": the rings' own teeth), its
## thick edge under it when `edge`.
static func _cog(ci: CanvasItem, c: Vector2, rot: float, mod: Color, edge: bool) -> void:
	var n := int(Defs.GEAR_LINK["teeth"])
	if edge:
		GearNet.draw_ring(ci, "idler", n, c, rot, 1.0, mod, true, false)
	GearNet.draw_ring(ci, "idler", n, c, rot, 1.0, mod, false, true)
	ci.draw_set_transform(Vector2.ZERO)


## THE TOWER'S PATH (world px): it stands STRAIGHT UP from the bottom cog's hub (`bot`) to its crown, at least HEAD_MIN over
## the hub and ARM_OVER over the top cog's hub (`top`); when the top cog is not right above it, an arm runs across from the
## crown to over the top cog and a brass drop shaft goes down into the top cog's hub (each cog sits on an upright shaft, as a
## flat gear must). [crown, corner (over the top hub; = crown with no arm), top].
static func _path(bot: Vector2, top: Vector2) -> Array:
	var cy := minf(bot.y - HEAD_MIN, top.y - ARM_OVER)
	var crown := Vector2(bot.x, cy)
	var corner := Vector2(top.x, cy) if absf(top.x - bot.x) > TOWER_W else crown
	return [crown, corner, top]


const HEAD_MIN := 46.0              # px: the least the tower stands over its bottom cog's hub (screen height)
const ARM_OVER := 20.0              # px: the arm runs at least this high over the top cog's hub


## The whole tower: the lattice from the bottom hub to the crown (tapering), the arm across and the drop shaft into the top
## cog, the gearboxes. state "built" / "ghost" / "rising" (only `prog` of the way up, in scaffold) / "broken" (snapped at
## `prog` of its height). `ph`: the shaft's angle (its collars slide as it turns).
static func _tower(ci: CanvasItem, bot: Vector2, top: Vector2, state: String, ph: float, mod: Color, prog := 1.0) -> void:
	var pth := _path(bot, top)
	var crown: Vector2 = pth[0]
	var corner: Vector2 = pth[1]
	var h := bot.y - crown.y
	var arm := crown.distance_to(corner)
	var drop := corner.distance_to(top)
	if state == "broken":
		_frame(ci, bot, crown, state, 0.0, mod, prog, TOWER_W + 3.0, TOWER_W - 1.0, true)
		return
	var total := h + arm + drop
	var done := total * (prog if state == "rising" else 1.0)
	var sph := ph if state == "built" else 0.0
	# the tower
	_frame(ci, bot, crown, state, sph, mod, clampf(done / h, 0.0, 1.0), TOWER_W + 3.0, TOWER_W - 1.0, true)
	if done >= h and arm > 0.5:
		var reach := minf(done - h, arm)
		_arm(ci, crown, crown.move_toward(corner, reach), sph, mod)
	if done >= h + arm and drop > 0.5:
		var reach2 := minf(done - h - arm, drop)
		_drop(ci, corner, corner.move_toward(top, reach2), sph, mod)
	if state == "rising":
		var work := bot + Vector2.UP * minf(done, h)
		if done > h:
			work = crown.move_toward(corner, minf(done - h, arm))
		_scaffold(ci, bot, crown, corner, work, mod)
	if done >= total - 0.5:
		_cap(ci, crown, true, mod)
		if corner != crown:
			_cap(ci, corner, true, mod)
		_hub(ci, top, mod)


## The arm across the top: a low lattice girder carrying the shaft over to the top cog.
static func _arm(ci: CanvasItem, a: Vector2, b: Vector2, ph: float, mod: Color) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var dir := (b - a) / L
	var up := Vector2.UP * 5.0
	var sh := Vector2(4, 6)
	ci.draw_colored_polygon(PackedVector2Array([a + up + sh, b + up + sh, b - up + sh, a - up + sh]), Color(0, 0, 0, 0.22 * mod.a))
	_rail(ci, a + up, b + up, IRON_LIT, mod)
	_shaft(ci, a, b, dir, Vector2.UP, ph, mod)
	var k := 0.0
	var flip := false
	while k + 10.0 <= L + 0.5:
		var p0 := a + dir * k
		var p1 := a + dir * (k + 10.0)
		_ln(ci, p0 + (up if flip else -up), p1 + (-up if flip else up), IRON, mod, 1.5)
		flip = not flip
		k += 10.0
	_rail(ci, a - up, b - up, IRON_DARK, mod)


## The drop shaft from the arm's end down into the top cog's hub: brass in an iron sleeve.
static func _drop(ci: CanvasItem, a: Vector2, b: Vector2, ph: float, mod: Color) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var dir := (b - a) / L
	var perp := Vector2.LEFT
	ci.draw_line(a + Vector2(4, 3), b + Vector2(4, 3), Color(0, 0, 0, 0.22 * mod.a), 5.0, false)
	ci.draw_line(a, b, _m(OUTLINE, mod), 9.0, false)
	ci.draw_line(a, b, _m(IRON, mod), 7.0, false)
	ci.draw_line(a + perp * 2.5, b + perp * 2.5, _m(IRON_LIT, mod), 1.0, false)
	_shaft(ci, a, b, dir, perp, ph, mod)


## The bearing on the top cog's hub where the drop shaft (or the tower) goes in.
static func _hub(ci: CanvasItem, c: Vector2, mod: Color) -> void:
	_ellipse(ci, c, 6.0, _m(OUTLINE, mod))
	_ellipse(ci, c, 4.8, _m(IRON, mod))
	_ellipse(ci, c, 3.0, _m(BRASS, mod))
	_ellipse(ci, c + Vector2(-0.8, -0.6), 1.4, _m(BRASS_LIT, mod))


## One straight stretch of the lattice from `bot` to `top`, `wb` / `wt` half-wide at each end (a tower tapers); its foot when
## `foot`.
static func _frame(ci: CanvasItem, bot: Vector2, top: Vector2, state: String, ph: float, mod: Color, prog: float, wb: float, wt: float, foot: bool) -> void:
	var d := top - bot
	var L := d.length()
	if L < 2.0:
		if foot:
			_foot(ci, bot, mod)
		return
	var dir := d / L
	var perp := dir.orthogonal()
	if perp.x > 0.0 or (is_zero_approx(perp.x) and perp.y > 0.0):
		perp = -perp           # (perp points to the screen's left: the lit side)
	var up := L * prog
	var tp := bot + dir * up
	var wtp := lerpf(wb, wt, prog)
	if state != "broken":
		# its shadow on the ground, down and to the right (the light comes from the upper left)
		var sh := Vector2(5, 4)
		var q := PackedVector2Array([bot + perp * wb + sh, tp + perp * wtp + sh, tp - perp * wtp + sh, bot - perp * wb + sh])
		ci.draw_colored_polygon(q, Color(0, 0, 0, 0.28 * mod.a))
	if _frame_r != null and state != "broken":
		_tower_tex(ci, bot, tp, dir, perp, mod)
	else:
		# the back (shadow) rail, the drive shaft, the braces, the front (lit) rail
		_rail(ci, bot - perp * wb, tp - perp * wtp, IRON_DARK, mod)
		_shaft(ci, bot, tp, dir, perp, ph if state == "built" else 0.0, mod)
		var k := RUNG * 0.5
		var flip := false
		while k + RUNG <= up + 0.5:
			var w0 := lerpf(wb, wt, k / L)
			var w1 := lerpf(wb, wt, (k + RUNG) / L)
			var p0 := bot + dir * k
			var p1 := bot + dir * (k + RUNG)
			var s0 := 1.0 if flip else -1.0
			_ln(ci, p0 + perp * w0 * s0, p1 - perp * w1 * s0, IRON, mod, 2.0)
			_ln(ci, p1 + perp * w1, p1 - perp * w1, IRON_LIT, mod, 2.0)
			_dot(ci, p1 + perp * w1, BRASS, mod)
			_dot(ci, p1 - perp * w1, BRASS_DARK, mod)
			flip = not flip
			k += RUNG
		_rail(ci, bot + perp * wb, tp + perp * wtp, IRON_LIT, mod)
	if state == "broken":
		# the snapped ends: jagged rail tips, a bent girder hanging, sparks
		for sgn in [-1.0, 1.0]:
			var e: Vector2 = tp + perp * wtp * sgn
			_ln(ci, e, e + dir * 5.0 + perp * 3.0 * sgn, IRON_LIT, mod, 2.0)
		_ln(ci, tp - perp * wtp, tp + perp * (wtp + 6.0) - dir * 6.0, IRON, mod, 2.0)
		var tk := float(Time.get_ticks_msec()) * 0.001
		for i in 3:
			var f := fposmod(tk * 1.7 + float(i) * 0.33, 1.0)
			ci.draw_circle(tp + Vector2((float(i) - 1.0) * 4.0, -f * 10.0), 1.5, Color(1.0, 0.7, 0.25, 0.9 * (1.0 - f)))
	if foot:
		_foot(ci, bot, mod)


## The scaffold round a rising tower: two wooden poles from the foot to the crown (and along the arm), a plank across
## where the work has got to, the rest of the path dashed.
static func _scaffold(ci: CanvasItem, bot: Vector2, crown: Vector2, corner: Vector2, work: Vector2, mod: Color) -> void:
	var w := TOWER_W + 6.0
	var wood := Color(1, 1, 1, 0.85 * mod.a)
	for sgn in [-1.0, 1.0]:
		var off := Vector2(w * sgn, 0)
		_ln(ci, bot + off, crown + off + Vector2.UP * 6.0, WOOD, wood, 2.0)
	if corner != crown:
		_ln(ci, crown + Vector2.UP * 6.0, corner + Vector2.UP * 6.0, WOOD, wood, 2.0)
		_ln(ci, corner + Vector2.UP * 6.0, corner + Vector2(0, 14), WOOD, wood, 2.0)
	var dash := Color(1.0, 0.85, 0.45, 0.5 * mod.a)
	_dashed_line(ci, work, crown, dash)
	if corner != crown:
		_dashed_line(ci, crown if work.y > crown.y + 0.5 else work, corner, dash)
	var horiz := absf(work.y - crown.y) < 0.5 and corner != crown
	if horiz:
		_ln(ci, work + Vector2(0, -9), work + Vector2(0, 9), WOOD, wood, 3.0)
	else:
		_ln(ci, work + Vector2(w + 3.0, 0), work - Vector2(w + 3.0, 0), WOOD, wood, 3.0)
	_ln(ci, crown + Vector2(w, -6), crown + Vector2(-w, -6), WOOD, Color(1, 1, 1, 0.8 * mod.a), 2.0)


## One rail: a dark outline, its colour, a light edge on its lit side.
static func _rail(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, mod: Color) -> void:
	ci.draw_line(a, b, _m(OUTLINE, mod), 5.0, false)
	ci.draw_line(a, b, _m(col, mod), 3.0, false)
	var lit := Color(minf(1.0, col.r * 1.5), minf(1.0, col.g * 1.5), minf(1.0, col.b * 1.5))
	ci.draw_line(a + Vector2(-1, 0), b + Vector2(-1, 0), _m(lit, Color(mod.r, mod.g, mod.b, mod.a * 0.6)), 1.0, false)


## The drive shaft up the tower's middle: brass, outlined, with dark collars that slide along it as it turns.
static func _shaft(ci: CanvasItem, a: Vector2, b: Vector2, dir: Vector2, perp: Vector2, ph: float, mod: Color) -> void:
	ci.draw_line(a, b, _m(OUTLINE, mod), 5.0, false)
	ci.draw_line(a, b, _m(BRASS, mod), 3.0, false)
	ci.draw_line(a + perp, b + perp, _m(BRASS_LIT, mod), 1.0, false)
	var L := a.distance_to(b)
	var step := 9.0
	var off := fposmod(ph * shaft_r(), step)
	var k := off
	while k < L - 1.0:
		var p := a + dir * k
		ci.draw_line(p + perp * 2.5, p - perp * 2.5, _m(BRASS_DARK, mod), 1.5, false)
		k += step


## The footing the tower stands on, over the bottom cog's hub: a riveted iron plinth with a brass bearing ring.
static func _foot(ci: CanvasItem, c: Vector2, mod: Color) -> void:
	if _foot_r != null:
		_flat_tex(ci, _foot_r, c + Vector2(0, 2), TOWER_W * 3.2, mod)
		return
	var hw := TOWER_W + 4.0
	var r := Rect2(c + Vector2(-hw, -4), Vector2(hw * 2.0, 9))
	ci.draw_rect(r.grow(1.0), _m(OUTLINE, mod), true)
	ci.draw_rect(r, _m(IRON, mod), true)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), _m(IRON_LIT, mod), true)
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), _m(IRON_DARK, mod), true)
	for x in [-hw + 2.5, hw - 2.5]:
		_dot(ci, c + Vector2(x, 0.5), BRASS, mod)
	_ellipse(ci, c, 5.0, _m(OUTLINE, mod))
	_ellipse(ci, c, 3.8, _m(BRASS, mod))
	_ellipse(ci, c + Vector2(-0.8, -0.6), 1.8, _m(BRASS_LIT, mod))


## The gearbox on top, over the top cog's hub (`hub_only`: only the brass hub, for a cog with no tower above it).
static func _cap(ci: CanvasItem, c: Vector2, box: bool, mod: Color) -> void:
	if box and _cap_r != null:
		_flat_tex(ci, _cap_r, c + Vector2(0, -4), TOWER_W * 2.8, mod)
		return
	if box:
		var hw := TOWER_W + 1.0
		var r := Rect2(c + Vector2(-hw, -9), Vector2(hw * 2.0, 11))
		ci.draw_rect(r.grow(1.0), _m(OUTLINE, mod), true)
		ci.draw_rect(r, _m(IRON, mod), true)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), _m(IRON_LIT, mod), true)
		ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 0), Vector2(3, r.size.y)), _m(IRON_DARK, mod), true)
		_dot(ci, r.position + Vector2(2.5, r.size.y - 2.5), BRASS, mod)
		_dot(ci, r.position + Vector2(r.size.x - 2.5, r.size.y - 2.5), BRASS_DARK, mod)
		c = c + Vector2(0, -9)
	_ellipse(ci, c, 4.6, _m(OUTLINE, mod))
	_ellipse(ci, c, 3.5, _m(BRASS, mod))
	_ellipse(ci, c + Vector2(-0.8, -0.7), 1.6, _m(BRASS_LIT, mod))


## The dashed outline of the tower a waiting site would raise (its _path: up, across, down).
static func _tower_outline(ci: CanvasItem, bot: Vector2, top: Vector2, col: Color) -> void:
	var pth := _path(bot, top)
	var crown: Vector2 = pth[0]
	var corner: Vector2 = pth[1]
	for sgn in [-1.0, 1.0]:
		_dashed_line(ci, bot + Vector2(TOWER_W * sgn, 0), crown + Vector2(TOWER_W * sgn, 0), col)
	if corner != crown:
		_dashed_line(ci, crown, corner, col)
		_dashed_line(ci, corner, top, col)


static func _ln(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, mod: Color, wdt: float) -> void:
	ci.draw_line(a, b, _m(OUTLINE, mod), wdt + 2.0, false)
	ci.draw_line(a, b, _m(col, mod), wdt, false)


static func _dot(ci: CanvasItem, p: Vector2, col: Color, mod: Color) -> void:
	ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), _m(col, mod), true)


static func _ellipse(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 12:
		var v := Vector2.from_angle(TAU * float(k) / 12.0) * r
		pts.append(c + Vector2(v.x, v.y * FY))
	ci.draw_colored_polygon(pts, col)


static func _m(c: Color, mod: Color) -> Color:
	return Color(c.r * mod.r, c.g * mod.g, c.b * mod.b, c.a * mod.a)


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


## THE PAINTED PARTS. The cogs are the painted rings (GearArt). The broken shaft's fallen gear and the waiting socket are the
## ChatGPT pieces of 0.38.329 (tools/clockwork/import_link_broken.py). The tower's own pieces, once painted
## (tools/clockwork/import_link_tower.py; prompts in docs/clockwork_gear_links.md "The gear tower"), replace the code drawing:
## link_tower_frame.png (one rung of the lattice with the shaft, standing; it repeats up the tower), link_tower_foot.png (the
## plinth), link_tower_cap.png (the gearbox), link_tower_stub.png (the snapped tower on its foot). Missing files keep the
## code drawing.
const ART_DIR := "res://assets/gear/"
static var _art_ok := -1
static var _fallen_r: Texture2D = null
static var _socket_r: Texture2D = null
static var _frame_r: Texture2D = null
static var _foot_r: Texture2D = null
static var _cap_r: Texture2D = null
static var _stub_r: Texture2D = null


static func _tex(name: String) -> Texture2D:
	return load(ART_DIR + name) if ResourceLoader.exists(ART_DIR + name) else null


static func _load_art() -> void:
	if _art_ok != -1:
		return
	_art_ok = 1
	_fallen_r = _tex("link_gear_fallen.png")
	_socket_r = _tex("link_socket.png")
	_frame_r = _tex("link_tower_frame.png")
	_foot_r = _tex("link_tower_foot.png")
	_cap_r = _tex("link_tower_cap.png")
	_stub_r = _tex("link_tower_stub.png")


## The painted frame repeated from `bot` up to `top`: the picture stands upright (its top toward `top`), as wide as the tower.
static func _tower_tex(ci: CanvasItem, bot: Vector2, top: Vector2, dir: Vector2, perp: Vector2, mod: Color) -> void:
	var L := bot.distance_to(top)
	var wdt := TOWER_W * 2.0 + 6.0
	var th := wdt * float(_frame_r.get_height()) / float(_frame_r.get_width())
	# x along -perp (screen right), y from the top down toward the bottom
	ci.draw_set_transform_matrix(Transform2D(-perp, -dir, top))
	var y := 0.0
	while y < L - 0.5:
		var h := minf(th, L - y)
		var src := Rect2(0, 0, _frame_r.get_width(), float(_frame_r.get_height()) * h / th)
		ci.draw_texture_rect_region(_frame_r, Rect2(-wdt * 0.5, y, wdt, h), src, mod)
		y += th
	ci.draw_set_transform(Vector2.ZERO)


## A painted part lying flat, centred on c, w wide (its own height by its picture).
static func _flat_tex(ci: CanvasItem, t: Texture2D, c: Vector2, w: float, mod: Color) -> void:
	var h := w * float(t.get_height()) / float(t.get_width())
	ci.draw_texture_rect(t, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false, mod)
