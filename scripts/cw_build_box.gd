class_name CwBuildBox
## THE BUILD BOX (owner 2026-12-02: "Clockwork buildings come from a box that builds them... sprites that show the box
## building the building. Similar to crown, we see the building being built."; docs/clockwork_build_box.md).
##
## A Clockwork site lands as its crate and unfolds (Building._unfold_tick, unchanged). From then on the crate is a little
## factory: the site shows STAGES by its progress (STAGE_AT) instead of the old construction sprite rising from the bottom
## (Building._rise, kept for "buildbox:off" and for a kind with no stage art):
##   1  the crate's iron plates and the building's brass frame (its outline)
##   2  the lower part of the building on the plates
##   3  most of it
##   4  the whole construction sprite (assets/buildings/<kind>_construction.png)
## Stage files: assets/buildings/build_box/<kind>_<1..3>.png, the construction sprite's size and anchor (stand-ins by
## tools/clockwork/make_build_box_standins.py, real art by tools/clockwork/import_build_box.py).
## Over them the crate's BRASS ARMS (drawn in code, BuildArms below): two or four little cranes on the crate's corners
## lift the building's own part (CwBuildBoxData.DETAIL: the Clocktower's clock face, the Mainspring's coil...) up to the
## work line, set it with sparks, and fold back down into the crate over the last FOLD of the progress. Steam puffs from
## the crate now and then. All visual: nothing here touches the game's state, so saves, replays and online are unchanged
## (the stage is worked out from `progress`, which is saved).
## Hook: one line in Building._rise. "buildbox:off" on the command line: the old rise.

static var ON := not OS.get_cmdline_user_args().has("buildbox:off")

const STAGE_AT := [0.0, 0.3, 0.6, 0.85]     # progress where stage 1, 2, 3, 4 begins
const TOP := [0.2, 0.47, 0.8, 0.97]           # the work line in each stage: how far up the picture the arms work
const FOLD := 0.08                            # the arms fold away over the last 8% of the progress
const DIR := "res://assets/buildings/build_box/"


## The stage a site shows at this progress (1..4).
static func stage_of(progress: float) -> int:
	var n := 1
	for i in STAGE_AT.size():
		if progress >= float(STAGE_AT[i]):
			n = i + 1
	return n


static func stage_path(kind: String, n: int) -> String:
	return DIR + "%s_%d.png" % [kind, n]


static var _has := {}
## Has this kind its stage pictures? (a kind with none keeps the old rise)
static func has_art(kind: String) -> bool:
	if not _has.has(kind):
		_has[kind] = ResourceLoader.exists(stage_path(kind, 1)) and ResourceLoader.exists(stage_path(kind, 3))
	return _has[kind]


## Building._rise's hook: true when the build box drew this site (the caller then leaves the sprite alone).
static func apply(b: Building, state: String) -> bool:
	if not ON or String(b.d["faction"]) != "clockwork" or b.sprite == null:
		return false
	if state != "construction" or not b.seeded or b.dead or not has_art(b.kind):
		_drop_arms(b)
		return false
	var n := stage_of(b.progress)
	if n == 4 and CwBuildBoxData.PAINTED.has(b.kind):
		n = 3   # painted stages: the third (nearly whole, the arms on the last piece) stays to the end, not the old scaffold
	if n < 4:
		var t := Game.tex(stage_path(b.kind, n))
		if t:
			b.sprite.texture = t
	b.sprite.region_enabled = false
	b.sprite.offset = Building.body_offset(b.kind, b.sprite.texture)
	_ensure_arms(b)
	return true


static func _ensure_arms(b: Building) -> void:
	if b.get_node_or_null("CwBuildArms") != null:
		return
	var back := BuildArms.new()
	back.name = "CwBuildArmsBack"
	back.b = b
	back.back = true
	b.add_child(back)
	b.move_child(back, 0)        # (drawn before the body: the back cranes stand behind the building)
	var front := BuildArms.new()
	front.name = "CwBuildArms"
	front.b = b
	b.add_child(front)


static func _drop_arms(b: Building) -> void:
	for nm in ["CwBuildArms", "CwBuildArmsBack"]:
		var n := b.get_node_or_null(nm)
		if n:
			b.remove_child(n)
			n.queue_free()


## The crate's brass cranes, drawn in code. Front ones over the building, back ones (big buildings) behind it.
class BuildArms extends Node2D:
	const BRASS := Color(0.85, 0.64, 0.28)
	const BRASS_LIT := Color(1.0, 0.84, 0.46)
	const DARK := Color(0.22, 0.13, 0.06)
	const IRON := Color(0.3, 0.3, 0.33)
	const REDRAW := 1.0 / 15.0
	var b: Building
	var back := false
	var t := 0.0
	var _rd := 0.0
	var _steam := 0.0
	var _grow := 0.0             # 0..1: the arms climb out of the crate once it has unfolded
	var _rng := RandomNumberGenerator.new()
	var _sparks: Array = []      # [pos, vel, life]
	var _was_down: Array = [false, false, false, false]

	func _ready() -> void:
		_rng.seed = b.serial
		t = float(_rng.randi() % 100) * 0.1
		z_index = 0

	## [anchor, side (+1 right, -1 left)] of each crane, by the building's picture width.
	func cranes() -> Array:
		var tex := b.sprite.texture
		var w := float(tex.get_width()) if tex else 100.0
		if back:
			if w < 115.0:
				return []
			return [[Vector2(-0.2 * w, -0.24 * w), -1.0], [Vector2(0.2 * w, -0.24 * w), 1.0]]
		return [[Vector2(-0.34 * w, -4.0), -1.0], [Vector2(0.34 * w, -4.0), 1.0]]

	func _process(delta: float) -> void:
		if not is_instance_valid(b) or b.built or b.dead:
			return
		t += delta
		if b.unfold_t < 0.0:
			_grow = minf(_grow + delta / 0.6, 1.0)
		for s in _sparks:
			s[0] += s[1] * delta
			s[1].y += 260.0 * delta
			s[2] -= delta
		_sparks = _sparks.filter(func(s): return s[2] > 0.0)
		var g: Game = b.game
		var seen: bool = g != null and b.visible and g.view_rect.has_point(b.global_position)
		if not seen:
			return
		if not back:
			_steam -= delta
			if _steam <= 0.0 and _grow >= 1.0 and fold() < 0.5:
				_steam = _rng.randf_range(2.5, 4.5)
				var w := float(b.sprite.texture.get_width()) if b.sprite.texture else 100.0
				var fx := g.spawn_effect("smoke", b.global_position + Vector2(_rng.randf_range(-0.35, 0.35) * w, -6.0), 0.9)
				if fx:
					fx.scale = Vector2(0.35, 0.35)
					fx.modulate = Color(1.2, 1.2, 1.2, 0.55)
					fx.z_index = 4
		_rd -= delta
		if _rd <= 0.0:
			_rd = REDRAW
			queue_redraw()

	func fold() -> float:
		return clampf((b.progress - (1.0 - CwBuildBox.FOLD)) / CwBuildBox.FOLD, 0.0, 1.0)

	## The work line's height over the ground (px, up): the top of what stands in this stage.
	func work_y() -> float:
		var tex := b.sprite.texture
		var h := float(tex.get_height()) if tex else 100.0
		var n := CwBuildBox.stage_of(b.progress)
		return -(h - 6.0) * float(CwBuildBox.TOP[n - 1])

	func _draw() -> void:
		if not is_instance_valid(b) or b.built or b.dead or b.sprite.texture == null:
			return
		var up := _grow * (1.0 - fold())
		if up <= 0.01:
			return
		var h := float(b.sprite.texture.get_height())
		var wy := work_y()
		var det: Array = CwBuildBoxData.DETAIL.get(b.kind, ["gear", "brass"])
		var painted: bool = CwBuildBoxData.PAINTED.has(b.kind)
		var i := 0
		for c in cranes():
			var base: Vector2 = c[0]
			var side: float = c[1]
			var ph := t * 1.2 + float(i) * 1.9 + (2.4 if back else 0.0)
			if not painted:
				_crane(base, side, h, wy, up, ph, det, i)
			i += 1
		for s in _sparks:
			var a := clampf(s[2] / 0.4, 0.0, 1.0)
			draw_line(s[0], s[0] - s[1] * 0.02, Color(1.0, 0.85, 0.35, a), 1.0)

	## One jointed brass arm (the crate's own, as in crate_unfold frame 3): shoulder on the crate's corner, elbow out to
	## the side, a claw that swings the part from the crate up to the work line and sets it there.
	func _crane(base: Vector2, side: float, h: float, wy: float, up: float, ph: float, det: Array, i: int) -> void:
		var cyc := 0.5 - 0.5 * cos(fposmod(ph, TAU))      # 0 down at the crate, 1 up on the work line
		var w := float(b.sprite.texture.get_width())
		var pick := base + Vector2(side * 4.0, -6.0)
		var set_at := Vector2(side * 0.16 * w, base.y + wy)
		var claw := pick.lerp(set_at, cyc)
		claw = base + (claw - base) * up
		# the elbow: bent out sideways from the line shoulder-claw, a little more as the arm folds short
		var to := claw - base
		var perp := Vector2(-to.y, to.x).normalized() * (-side if to.y < 0.0 else side)
		var elbow := base + to * 0.5 + perp * clampf(26.0 - to.length() * 0.25, 7.0, 14.0) * up
		var down := cyc > 0.96
		if down and not _was_down[i]:
			for k in 5:
				_sparks.append([claw + Vector2(0, 2), Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-90, -20)), 0.4])
			if _sparks.size() > 30:
				_sparks = _sparks.slice(_sparks.size() - 30)
		_was_down[i] = down
		# the shoulder on the crate's corner
		draw_rect(Rect2(base + Vector2(-5, -4), Vector2(10, 7)), DARK)
		draw_rect(Rect2(base + Vector2(-4, -3), Vector2(8, 5)), BRASS)
		for s in [[base, elbow], [elbow, claw]]:
			draw_line(s[0], s[1], DARK, 6.0)
			draw_line(s[0], s[1], BRASS, 4.0)
			draw_line(s[0] + Vector2(-0.6, -0.6), s[1] + Vector2(-0.6, -0.6), BRASS_LIT, 1.0)
		for j in [base, elbow]:
			draw_circle(j, 3.2, DARK)
			draw_circle(j, 2.2, BRASS_LIT)
			draw_circle(j, 0.9, DARK)
		# the claw's two fingers round the part
		var fwd := (claw - elbow).normalized()
		for s2 in [-1.0, 1.0]:
			draw_line(claw, claw + fwd.rotated(0.7 * s2) * 5.0, DARK, 2.0)
		if cyc < 0.97:
			_part(claw + fwd * 4.0, det, ph)

	## The building's own detail in the claw.
	func _part(p: Vector2, det: Array, ph: float) -> void:
		var col: Color = CwBuildBoxData.COLOURS.get(det[1], BRASS)
		var dk := col.darkened(0.55)
		match String(det[0]):
			"face":
				draw_circle(p, 5.0, DARK)
				draw_circle(p, 4.0, col)
				draw_line(p, p + Vector2(0, -3), DARK, 1.0)
				draw_line(p, p + Vector2.from_angle(ph) * 2.5, DARK, 1.0)
			"coil":
				for r in [4.5, 3.0, 1.5]:
					draw_arc(p, r, 0.0, TAU * 0.9, 10, col, 1.2)
			"piston":
				draw_rect(Rect2(p + Vector2(-3, -5), Vector2(6, 10)), dk)
				draw_rect(Rect2(p + Vector2(-2, -4), Vector2(4, 8)), col)
			"girder":
				draw_rect(Rect2(p + Vector2(-8, -2), Vector2(16, 4)), dk)
				draw_line(p + Vector2(-7, 0), p + Vector2(7, 0), col, 2.0)
			"roof":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(0, -4), p + Vector2(6, 3)]), col)
				draw_polyline(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(0, -4), p + Vector2(6, 3)]), dk, 1.0)
			"bob":
				draw_line(p + Vector2(0, -4), p + Vector2(0, 2), dk, 1.0)
				draw_circle(p + Vector2(0, 3), 3.0, dk)
				draw_circle(p + Vector2(0, 3), 2.2, col)
			"barrel":
				draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 4)), dk)
				draw_rect(Rect2(p + Vector2(-5, -1), Vector2(10, 2)), col)
			"plate":
				draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 8)), dk)
				draw_rect(Rect2(p + Vector2(-4, -3), Vector2(8, 6)), col)
			_:
				draw_circle(p, 4.5, dk)
				for k in 6:
					var a := ph + TAU * k / 6.0
					draw_line(p, p + Vector2.from_angle(a) * 5.5, dk, 2.0)
				draw_circle(p, 3.2, col)
				draw_circle(p, 1.0, dk)
