class_name PowderSmoke
extends Node2D
## Black powder smoke (docs/powder_smoke.md): every Crown powder shot leaves puffs of grey-white
## smoke that drift on a light wind, grow, stay solid 2 seconds and fade over 1 (3 s in all: the owner, 2026-11-03), so a long
## firefight builds a haze over the firing line that clears slowly afterwards.
##
## Looks only. It never touches the simulation: its own random numbers (rng), nothing it does
## is read by the game, and it runs (or not, Settings.powder_smoke) the same on the host, the
## online guest and in replays. Puffs live in packed arrays (a ring, oldest first; a live puff is
## never overwritten: a new one waits) and are drawn in one MultiMesh, the haze under the units (z -15), and one puff in
## three again, half as solid, in a second one: a thin veil over them (z 1), under the effects,
## the overlay with the orders, the fog and the UI. A puff shows only where the watching side sees now: it is
## not made on ground out of sight, and one that drifts out of sight fades out.
##
## THICK (level 3, the owner's experiment, the default for now): a third more puffs, living a
## quarter longer and a little more solid, all drawn in ONE MultiMesh over everything in the
## world (z 60: over the units, their bars, the rings, the overlay with the orders, the fog)
## and still under the HUD, the minimap and the menus (CanvasLayers). No veil and no haze under.

const Z_UNDER := -15            # over the ground marks (-16), under every building and unit
const Z_VEIL := 1               # the thin veil over the units (body bars are z 1 too, effects 3)
const Z_TOP := 60               # THICK: over the whole world (the fog is z 40, the overlay with rings and orders 50)
const THICK := 3                # the level of the THICK experiment
const THICK_N := 1.34           # THICK: puffs per shot, as a share of FULL's (a musket 3 -> 4, a cannon 7 -> 9)
const THICK_A := 1.15           # THICK: a little more solid
const VEIL := 0.5               # how solid the veil's puffs are, as a share of the haze's
const VEIL_EVERY := 3           # the veil draws one puff in three (its own MultiMesh: a third of the fill)
const FRAMES := 3               # assets/effects/smoke.png frames 1..3 (frame 0 has the muzzle flash)

## Each kind of shot: [puffs on full, puffs on light, life min, life max, size at birth,
## size grown (both as a scale of the 27 px smoke frame), push (px/s, along the shot),
## spread (px around the muzzle), peak alpha].
const KINDS := {
	"musket": [3, 1, 2.3, 4.1, 0.6, 2.9, 18.0, 5.0, 0.42],
	"cannon": [7, 3, 2.3, 4.1, 1.0, 4.4, 27.6, 10.0, 0.48],
	"canister": [8, 3, 2.3, 4.1, 1.0, 4.2, 36.0, 14.0, 0.48],
	"mortar": [5, 2, 2.3, 4.1, 0.9, 3.6, 10.8, 8.0, 0.45],
	"keg": [8, 3, 2.3, 4.1, 1.2, 4.6, 18.0, 26.0, 0.48],
	"wagon": [16, 6, 2.3, 4.1, 1.5, 5.4, 24.0, 50.0, 0.5],
	"shell": [3, 1, 2.3, 4.1, 0.9, 3.2, 13.2, 14.0, 0.36],
}
const CAP := {3: 960, 2: 720, 1: 260}          # puffs alive at most (thick, full, light)
const LIFE_K := {3: 1.0, 2: 1.0, 1: 1.0}       # (the owner, 2026-11-03: every puff lives 3 s whatever the level)
const HZ := {3: 20.0, 2: 20.0, 1: 12.0}         # how often the puffs move and the MultiMesh is refilled (they move a few px a second)
const SOFT := 0.8                      # past this share of the cap the oldest puffs age OVER_RATE x faster (they thin, never vanish at once)
const OVER_RATE := 3.0
## A dense cloud (0.24.2, "clippy, blinky, too long"): the field is cut into DCELL px squares and the puffs in each are
## counted every tick. Past DENSE puffs in a square each puff there is drawn thinner (DENSE / count, smoothed, never
## under THIN_MIN), so overlapping volleys don't stack into a white wall, and ages faster (up to RATE_MAX x), so a heavy
## cloud thins steadily instead of hanging for its whole life and then going all at once. Past MERGE puffs in a square a
## new shot's puffs merge into the cloud (only MERGE / count of them are made): it is fed, but not piled higher.
const DCELL := 96.0
const DENSE := 8.0
const MERGE := 14.0                    # (22 before 0.26.5: past 14 a square is drawn at DENSE / count anyway, so more puffs there only cost fill)
const THIN_MIN := 0.3
## (smoke-blink, docs/smoke_blink.md) How thin a puff is drawn is set ONCE, when it is made: DENSE_SHOWN / how much smoke
## its square shows then (each puff counted by how much of it shows, the puffs made there since the last tick at BORN_W).
## Before, every puff's thinning followed its square's count all its life, and a volley's new puffs (still invisible)
## counted at once: every puff already there thinned while the new ones were only fading in, then thickened again as old
## ones died, so the cloud dipped and came back at every volley (measured: ~390 puffs a 30 s firefight dipped by up to
## 0.26 and came back). Now a puff only fades in, stays, and frays away. DENSE_SHOWN keeps the cloud as thick as it was
## (a puff shows about 0.6 of itself over its life: 8 x 0.6; the volley test's thickest square 5.1, was 5.7).
const DENSE_SHOWN := 5.0
const BORN_W := 0.6
const THIN_RATE := 0.7                 # (the old rules: how fast a puff's thinning followed its square's, per second)
const AGE_K := 0.0                    # extra ageing per DENSE puffs past DENSE in its square (0: a puff lives its 3 s; an ageing jump made it blink)
const RATE_MAX := 2.2
const FADE_IN := 0.5                   # seconds a new puff takes to fade in (smoothstep; quicker steps a frame of 20 a second visibly)
const FADE_FROM := 0.3                 # a puff starts thinning at this share of its life and fades out smoothly over the rest
## (0.38.76, the owner: "the smoke is still blinking": every puff of a volley lived 3 s, solid for 2 and gone over 1, so a
## whole line's smoke came at once and went at once, a pulse at every volley. Lives now spread 2.3 to 4.1 s (3.2 on
## average, the owner's short smoke of 2026-11-03 kept) and each puff thins from early on, so a line's smoke frays away.)

static var force := -1                 # tests and tools: this level in every new match (-1: the setting)
static var legacy := false             # tools/smoke_blink_probe.gd: the rules before smoke-blink (to measure before and after)
static var interp_fix := false         # (tools: with legacy, only the interpolation fix, to measure what it does alone)

var game: Game
var level := 2                         # 0 off, 1 light, 2 full, 3 thick (Settings.powder_smoke_level at the start)
var rng := RandomNumberGenerator.new()  # (its own: the game's random numbers are never touched)
var cap := 720
var made := 0                          # puffs made so far (tests)
var refused := 0                       # puffs not made: ground the watching side does not see (tests)
var merged := 0                        # puffs not made: merged into a dense cloud, or the ring full at the oldest slot (tests)
var last := -1                         # the slot of the newest puff (tests)
var blocked := 0                       # (of merged) not made because the ring's next slot was still alive (tests)
var blocked_free := 0                  # (of blocked) while other slots were free (tests: docs/smoke_blink.md)

# the ring of puffs (struct of arrays, sized once)
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()      # 0: a free slot
var _s0 := PackedFloat32Array()
var _s1 := PackedFloat32Array()
var _a := PackedFloat32Array()         # peak alpha
var _rot := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _frame := PackedFloat32Array()
var _grey := PackedFloat32Array()
var _seen := PackedFloat32Array()      # 0..1: fades out where the watching side stops seeing
var _seen_to := PackedByteArray()
var _th := PackedFloat32Array()        # 0..1: drawn thinner in a dense cloud (set when made)
var _al := PackedFloat32Array()        # the alpha drawn at the last tick (tests: no jumps)
var _vv := PackedVector2Array()        # the velocity the shader carries it on with till the next tick (tests)
var _dal := PackedFloat32Array()       # how fast it changed then (per s): the shader carries it on till the next tick
var _grid := PackedInt32Array()        # puffs per DCELL square, counted at the last tick (+ the ones made since)
var _gnext := PackedInt32Array()
var _dens := PackedFloat32Array()      # how much smoke shows per DCELL square at the last tick (puffs weighted by their fade)
var _dnext := PackedFloat32Array()
var _born := PackedFloat32Array()      # puffs made in each square since the last tick (BORN_W each)
var _gw := 1
var _gh := 1
var _w := 0                            # (the old rules) where the next puff goes (the oldest slot)
var _free := PackedInt32Array()        # free slots (a stack). Slots are drawn in their own order (0 up), never rotated,
                                       # so two overlapping puffs keep the same order all their lives
var alive := 0

var _mm: MultiMesh
var _under: MultiMeshInstance2D
var _veil: MultiMeshInstance2D
var _buf := PackedFloat32Array()
var _mat: ShaderMaterial               # (shared by both layers: "since", the time since the last tick)
var _since := 0.0
var _n := 0                            # puffs written into the buffers at the last tick (the haze, the veil)
var _nv := 0
var _mmv: MultiMesh                    # the veil's puffs
var _bufv := PackedFloat32Array()
var _capv := 0
var mesh_area := 0.828                 # (the octagon's area, as a share of the square's: tools/stress_swarm.gd's fill)
var tick_us := 0                       # time spent moving the puffs and filling the buffers (the bench)
var ticks := 0
var _acc := 0.0
var _vis_t := 0.0
var wind := Vector2(7, 2)              # px/s: a light wind shared by every puff, slowly turning
var _wind_a := 0.0
var _wind_k := 0.0


func setup(g: Game, lv: int) -> void:
	game = g
	level = clampi(lv, 0, THICK)
	rng.seed = 0x5A0E ^ int(hash(g.map_name))       # (the same wind for the same map; never randomize())
	_wind_a = rng.randf() * TAU
	_wind_k = rng.randf_range(0.6, 1.4)
	cap = int(CAP.get(level, 0))
	_pos.resize(cap)
	_vel.resize(cap)
	# (packed arrays are values: each resized by name)
	_age.resize(cap)
	_life.resize(cap)
	_s0.resize(cap)
	_s1.resize(cap)
	_a.resize(cap)
	_rot.resize(cap)
	_spin.resize(cap)
	_frame.resize(cap)
	_grey.resize(cap)
	_seen.resize(cap)
	_life.fill(0.0)
	_free_all()
	_seen_to.resize(cap)
	_th.resize(cap)
	_al.resize(cap)
	_al.fill(0.0)
	_dal.resize(cap)
	_dal.fill(0.0)
	_vv.resize(cap)
	_gw = int(ceil(float(Game.W * Game.T) / DCELL)) + 1
	_gh = int(ceil(float(Game.H * Game.T) / DCELL)) + 1
	_grid.resize(_gw * _gh)
	_grid.fill(0)
	_gnext.resize(_gw * _gh)
	_gnext.fill(0)
	_dens.resize(_gw * _gh)
	_dens.fill(0.0)
	_dnext.resize(_gw * _gh)
	_dnext.fill(0.0)
	_born.resize(_gw * _gh)
	_born.fill(0.0)
	_buf.resize(cap * 16)
	_buf.fill(0.0)
	_capv = cap / VEIL_EVERY + 1
	_bufv.resize(_capv * 16)
	_bufv.fill(0.0)
	if level == 0:
		return
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _quad()
	# (the puffs move every tick: one box over any map, or the MultiMesh is culled by its first puffs' box)
	_mm.custom_aabb = AABB(Vector3(-1.0e6, -1.0e6, -1.0), Vector3(2.0e6, 2.0e6, 2.0))
	_mm.instance_count = cap
	_mm.visible_instance_count = 0
	var tex := _atlas()
	var mat := ShaderMaterial.new()
	mat.shader = _shader()
	_mat = mat
	_under = MultiMeshInstance2D.new()
	_under.multimesh = _mm
	_under.texture = tex
	_under.material = mat
	_under.z_index = Z_TOP if level == THICK else Z_UNDER
	_under.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_no_interp(_under)
	add_child(_under)
	if level == THICK:
		_capv = 0                                    # (THICK: the one layer is already over everything)
		return
	_mmv = MultiMesh.new()
	_mmv.transform_format = MultiMesh.TRANSFORM_2D
	_mmv.use_colors = true
	_mmv.use_custom_data = true
	_mmv.mesh = _mm.mesh
	_mmv.custom_aabb = _mm.custom_aabb
	_mmv.instance_count = _capv
	_mmv.visible_instance_count = 0
	_veil = MultiMeshInstance2D.new()
	_veil.multimesh = _mmv
	_veil.texture = tex
	_veil.material = mat
	_veil.z_index = Z_VEIL
	_veil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_no_interp(_veil)
	add_child(_veil)


## One shot's smoke: `kind` from KINDS at p, pushed along `dir` (zero: no push, it just rises
## and spreads, as a blast's). Nothing on ground the watching side doesn't see now.
func puff(kind: String, p: Vector2, dir := Vector2.ZERO) -> void:
	if level == 0 or cap == 0 or not KINDS.has(kind):
		return
	if not sees(p):
		refused += 1
		return
	var k: Array = KINDS[kind]
	var n := int(k[0] if level >= 2 else k[1])
	if level == THICK:
		n = roundi(float(k[0]) * THICK_N)
	var ak := THICK_A if level == THICK else 1.0
	var lk := float(LIFE_K[level])
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.ZERO
	var gc := _cell(p)
	for i in n:
		# (a dense cloud takes only some of a new shot's puffs; a live puff is never overwritten: no sudden vanish)
		var cnt := float(_grid[gc])
		var j := _w
		if legacy:
			if (cnt >= MERGE and rng.randf() * cnt >= MERGE) or _life[_w] > 0.0:
				merged += 1
				if _life[_w] > 0.0 and not (cnt >= MERGE):
					blocked += 1
					if alive < cap:
						blocked_free += 1
				continue
			_w = (_w + 1) % cap
		else:
			# (any free slot: before smoke-blink a new puff waited for the ring's next slot, so one long-lived puff there
			# stopped every new shot's smoke while slots stood free: in a big battle whole volleys made none, then the
			# smoke came all at once (measured: 1,800 of 3,700 puffs in 20 s of heavy fire on LIGHT))
			if (cnt >= MERGE and rng.randf() * cnt >= MERGE) or _free.is_empty():
				merged += 1
				continue
			j = _free[_free.size() - 1]
			_free.resize(_free.size() - 1)
		last = j
		alive += 1
		_grid[gc] += 1
		if legacy:
			_th[j] = clampf(DENSE / maxf(cnt + 1.0, 1.0), THIN_MIN, 1.0)
		else:
			# (how thin it is drawn is set once, when it is made, by how much smoke the square already shows (and the puffs
			# made there since the last tick, at the share of themselves they will show): never changed afterwards)
			_th[j] = clampf(DENSE_SHOWN / maxf(_dens[gc] + _born[gc], 1.0), THIN_MIN, 1.0)
			_born[gc] += BORN_W
		_al[j] = 0.0
		_dal[j] = 0.0
		var f := float(i) / maxf(float(n - 1), 1.0)
		var off := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(k[7])
		_pos[j] = p + off + d * float(k[7]) * 1.5 * f          # (a gun's puffs roll out along the shot)
		var push := float(k[6]) * rng.randf_range(0.6, 1.2)
		var v := d * push * (1.0 - 0.5 * f)
		if d == Vector2.ZERO:
			v = off.normalized() * push * 0.5 if off != Vector2.ZERO else Vector2.ZERO
		_vel[j] = v
		_age[j] = 0.0
		_life[j] = rng.randf_range(float(k[2]), float(k[3])) * lk
		_s0[j] = float(k[4]) * rng.randf_range(0.8, 1.15)
		_s1[j] = float(k[5]) * rng.randf_range(0.8, 1.2)
		_a[j] = float(k[8]) * ak * rng.randf_range(0.8, 1.1)
		_rot[j] = rng.randf() * TAU
		_spin[j] = rng.randf_range(-0.08, 0.08)
		_frame[j] = float(rng.randi() % FRAMES)
		_grey[j] = rng.randf_range(0.80, 0.95)
		_seen[j] = 1.0
		_seen_to[j] = 1
		made += 1


## Does the watching side see the ground at p now (watching computers: through whose eyes; no
## fog: everywhere)?
func sees(p: Vector2) -> bool:
	if game == null:
		return false
	if game.sees_all():
		return true
	var ft := game.fog_team()
	if ft < 0:
		return true
	var sv = game._side_vis.get(game.sides[ft])
	if sv == null or (sv as PackedByteArray).size() != game.W * game.H:
		return game.ground_seen(p)
	var c := game.cell_of(p)
	if c.x < 0 or c.y < 0 or c.x >= game.W or c.y >= game.H:
		return false
	return (sv as PackedByteArray)[c.y * game.W + c.x] == 1


## (smoke-blink, docs/smoke_blink.md: THE BLINK.) The project has physics interpolation on (30 ticks a second), and a
## MultiMeshInstance2D inherits it: the renderer then draws its MultiMesh between the buffer of the last physics tick and
## the one before, instance by instance. The haze sets a new buffer from _process (not on the physics ticks), and its
## puffs are packed into the buffer in order, so instance 5 is one puff in one buffer and another puff in the next: the
## renderer drew halfway between two unrelated puffs, or one buffer's puff for a frame and the other's the next. Whole
## puffs jumped, came in and went out, more the more puffs were born and died (a big fight) and worst when the frame rate
## was near but not at 30 (24 frames a second: 6.6 brightness reversals a pixel in 3 s of a firefight, 0.5 at 15). The
## haze is never interpolated: it draws exactly the buffer it is given.
func _no_interp(n: Node) -> void:
	if not legacy or interp_fix:
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _free_all() -> void:
	_free.resize(cap)
	for i in cap:
		_free[i] = cap - 1 - i                       # (slot 0 on top)


## The DCELL square at p (clamped to the field).
func _cell(p: Vector2) -> int:
	return clampi(int(p.y / DCELL), 0, _gh - 1) * _gw + clampi(int(p.x / DCELL), 0, _gw - 1)


## Every puff gone (a replay's jump, tests).
func clear() -> void:
	_life.fill(0.0)
	_al.fill(0.0)
	_dal.fill(0.0)
	_grid.fill(0)
	_dens.fill(0.0)
	_born.fill(0.0)
	_free_all()
	alive = 0
	if _mm:
		_mm.visible_instance_count = 0
		if _mmv:
			_mmv.visible_instance_count = 0


func _process(delta: float) -> void:
	if level == 0 or game == null:
		return
	var _p0 := Time.get_ticks_usec()
	_acc += delta
	var step := 1.0 / hz()
	if _acc >= step:
		tick(_acc)
		_acc = 0.0
		tick_us += Time.get_ticks_usec() - _p0
		ticks += 1
	elif _mat and alive > 0:
		_since = minf(_acc, step)
		if legacy:
			_mat.set_shader_parameter("since", _since)
		else:
			_carry(_since)
			tick_us += Time.get_ticks_usec() - _p0
	Prof.add("powder smoke", _p0)


## Move, grow and fade every puff by dt, and refill the MultiMesh (only the puffs in view).
func tick(dt: float) -> void:
	if alive == 0:
		if _mm and _mm.visible_instance_count != 0:
			_mm.visible_instance_count = 0
			if _mmv:
				_mmv.visible_instance_count = 0
		return
	# the wind: light, turning slowly over the match (minutes for a half turn), a little gusty
	var clk := game.clock
	var ang := _wind_a + sin(clk * 0.004 * _wind_k) * 2.2 + sin(clk * 0.031) * 0.25
	wind = Vector2.from_angle(ang) * (6.0 + 2.5 * sin(clk * 0.05 * _wind_k + 1.3))
	_vis_t -= dt
	var check := _vis_t <= 0.0
	if check:
		_vis_t = 0.25
	var over := alive - int(float(cap) * SOFT)      # (near the cap: the oldest fade early)
	# (now: every puff ages faster the nearer the cap, smoothly, up to OVER_RATE at the cap: the old rule aged "the
	# oldest" over the line, a set that changed from tick to tick)
	var over_k := 1.0 + (OVER_RATE - 1.0) * clampf(float(alive - cap * SOFT) / maxf(float(cap) * (1.0 - SOFT), 1.0), 0.0, 1.0)
	# (the watching side's sight, looked up once a check, not once a puff: sees())
	var see_all := false
	var sv_ok := false
	var svb := PackedByteArray()
	var gW: int = game.W
	var gH: int = game.H
	if check:
		see_all = game.sees_all() or game.fog_team() < 0
		if not see_all:
			var sv = game._side_vis.get(game.sides[game.fog_team()])
			if sv != null and (sv as PackedByteArray).size() == gW * gH:
				svb = sv
				sv_ok = true
	var ik := 1.0 / DCELL
	var gw := _gw
	var gw1 := _gw - 1
	var gh1 := _gh - 1
	var damp := pow(0.35, dt)                        # (the shot's push dies away in about a second)
	var hstep := 1.0 / hz()                         # (the next tick, for each puff's alpha rate)
	var old := legacy
	var n := 0
	var nv := 0
	var j := _w if legacy else 0                     # (the old rules: oldest first, from the ring's next slot)
	for _i in cap:
		var life := _life[j]
		if life > 0.0:
			var p0 := _pos[j]
			var c0 := clampi(int(p0.y * ik), 0, gh1) * gw + clampi(int(p0.x * ik), 0, gw1)
			var cnt := float(_grid[c0])
			var rate := minf(1.0 + AGE_K * maxf(cnt / DENSE - 1.0, 0.0), RATE_MAX)
			if legacy:
				if over > 0:
					over -= 1
					rate = maxf(rate, OVER_RATE)
			else:
				rate *= over_k
			var age := _age[j] + dt * rate
			if age >= life:
				_life[j] = 0.0
				_al[j] = 0.0
				_dal[j] = 0.0
				alive -= 1
				if not old:
					_free.append(j)
			else:
				_age[j] = age
				var th := _th[j]
				var tt := th
				if old:
					tt = clampf(DENSE / maxf(cnt, 1.0), THIN_MIN, 1.0)
					th = minf(th + THIN_RATE * dt, tt) if tt > th else maxf(th - THIN_RATE * dt, tt)
					_th[j] = th
				var v := _vel[j] * damp
				_vel[j] = v
				var p := p0 + (v + wind) * dt
				_pos[j] = p
				var c1 := clampi(int(p.y * ik), 0, gh1) * gw + clampi(int(p.x * ik), 0, gw1)
				_gnext[c1] += 1
				_rot[j] += _spin[j] * dt
				if check:
					var see := true
					if sv_ok:
						var cx := clampi(int(p.x / Game.T), 0, gW - 1)     # (as game.cell_of)
						var cy := clampi(int(p.y / Game.T), 0, gH - 1)
						see = svb[cy * gW + cx] == 1
					elif not see_all:
						see = sees(p)
					# (2: seen; it fades out only after two looks in a row, half a second, without sight: at the edge of
					# a moving army's sight the cells flicker, and a puff there blinked: docs/perf_smoke.md)
					_seen_to[j] = 2 if see else maxi(_seen_to[j] - 1, 0)
				var sn := _seen[j]
				if _seen_to[j] > 0:
					sn = minf(sn + dt * 1.5, 1.0)
				else:
					sn = maxf(sn - dt * 0.8, 0.0)
				_seen[j] = sn
				var x := age / life
				# (how much of it shows: _env, written out here twice, now and at the next tick: this loop runs for every puff)
				var l12 := life - 0.12
				var fden := 1.0 / (l12 - life * FADE_FROM)
				var fi := minf(age * (1.0 / FADE_IN), 1.0)
				var fo := clampf((l12 - age) * fden, 0.0, 1.0)
				var env := fi * fi * (3.0 - 2.0 * fi) * fo * fo * (3.0 - 2.0 * fo)
				var al := _a[j] * env * sn * th     # (fading in over half a second, solid, then fraying away)
				var dal := 0.0
				if old:
					dal = (al - _al[j]) / dt if _al[j] > 0.0 else 0.0
				else:
					_dnext[c1] += env * sn
					# (the rate the shader carries it on with: where it will be at the next tick, worked out the same way,
					# not how it changed since the last one: that looked back a tick, so a puff fading in or out overshot
					# and snapped back at every tick, and a new one stood still for a tick, then jumped)
					var age2 := age + hstep * rate
					var fi2 := minf(age2 * (1.0 / FADE_IN), 1.0)
					var fo2 := clampf((l12 - age2) * fden, 0.0, 1.0)
					var sn2 := sn
					if _seen_to[j] > 0:
						sn2 = minf(sn + hstep * 1.5, 1.0)
					else:
						sn2 = maxf(sn - hstep * 0.8, 0.0)
					dal = (_a[j] * fi2 * fi2 * (3.0 - 2.0 * fi2) * fo2 * fo2 * (3.0 - 2.0 * fo2) * sn2 * th - al) * (1.0 / hstep)
				_al[j] = al
				_dal[j] = dal
				# (every live puff the watching side sees is drawn, wherever the camera is: culling by the view made puffs
				# pop in at the screen's edge while scrolling and all at once after a jump; off-screen quads cost the
				# graphics card nothing, and the buffer is written either way)
				if sn > 0.0:
					var g := 1.0 - (1.0 - x) * (1.0 - x)
					var s := (_s0[j] + (_s1[j] - _s0[j]) * g) * 27.0
					var c := cos(_rot[j]) * s
					var si := sin(_rot[j]) * s
					var o := n * 16
					# Transform2D rows for the MultiMesh: [x.x, y.x, pad, origin.x, x.y, y.y, pad, origin.y]
					_buf[o] = c
					_buf[o + 1] = -si * 0.8
					_buf[o + 2] = 0.0
					_buf[o + 3] = p.x
					_buf[o + 4] = si
					_buf[o + 5] = c * 0.8
					_buf[o + 6] = 0.0
					_buf[o + 7] = p.y
					var gr := _grey[j] - 0.12 * x          # (older smoke a little greyer)
					_buf[o + 8] = gr
					_buf[o + 9] = gr
					# (blue: how fast it grows, as a share of its size a second / 4: the shader grows it on between the ticks;
					# the tint's blue is the grey x 0.97 in the shader. Grown only at the ticks, a new puff's edge stepped
					# out 15 to 20 times a second: measured as the haze's flicker on the screen, docs/smoke_blink.md)
					var grow := 0.0
					if not old:
						grow = (_s1[j] - _s0[j]) * 2.0 * (1.0 - x) * rate / life / maxf(_s0[j] + (_s1[j] - _s0[j]) * g, 0.01)
					_buf[o + 10] = clampf(grow * 0.25, 0.0, 1.0)
					_buf[o + 11] = al
					_buf[o + 12] = _frame[j]
					# (how it moves and fades till the next tick: the shader carries it on between ticks, so a puff
					# glides at the screen's rate, not in 20 steps a second)
					var vv := v * sqrt(damp) + wind
					_vv[j] = vv
					_buf[o + 13] = vv.x
					_buf[o + 14] = vv.y
					_buf[o + 15] = dal
					n += 1
					if j % VEIL_EVERY == 0 and nv < _capv:
						var ov := nv * 16
						for q in 16:
							_bufv[ov + q] = _buf[o + q]
						_bufv[ov + 11] = al * VEIL
						_bufv[ov + 15] = dal * VEIL
						nv += 1
		j += 1
		if j >= cap:
			j = 0
	var gt := _grid
	_grid = _gnext
	_gnext = gt
	_gnext.fill(0)
	var dn := _dens
	_dens = _dnext
	_dnext = dn
	_dnext.fill(0.0)
	_born.fill(0.0)
	if _mm == null:
		return
	# (per instance: transform 8 floats, colour 4, custom 4: the frame, the velocity (x, y) and the alpha's rate)
	_since = 0.0
	_n = n
	_nv = nv
	if _mat and legacy:
		_mat.set_shader_parameter("since", 0.0)
	if n > 0:
		_mm.buffer = _buf
	_mm.visible_instance_count = n
	if _mmv == null:
		return
	if nv > 0:
		_mmv.buffer = _bufv
	_mmv.visible_instance_count = nv


## Between two ticks: every drawn puff carried on by `since` seconds (its velocity, its alpha's rate, its growth), written
## into the MultiMesh here, every frame. (smoke-blink, docs/smoke_blink.md: before, the shader did it from a "since"
## uniform, but the renderer used a material's new value one frame after the MultiMesh's new buffer: on every tick frame
## the haze was drawn with the new spots and the old since, a step ahead, and the next frame a step back. Filmed (a
## cannon's puffs, 30 frames a second, 20 ticks): every puff stepped forward 4 px and back 1 px, its brightness up and
## down, 15 times a second: the "blinking and choppy, like lagging" haze.)
func _carry(since: float) -> void:
	if _mm == null:
		return
	var b := _buf.duplicate()
	_carry_buf(b, _n, since)
	if _n > 0:
		_mm.buffer = b
	if _mmv != null and _nv > 0:
		var bv := _bufv.duplicate()
		_carry_buf(bv, _nv, since)
		_mmv.buffer = bv


static func _carry_buf(b: PackedFloat32Array, count: int, since: float) -> void:
	for i in count:
		var o := i * 16
		var g := 1.0 + b[o + 10] * 4.0 * since          # (blue: its growth, a share of its size a second / 4)
		b[o] *= g
		b[o + 1] *= g
		b[o + 4] *= g
		b[o + 5] *= g
		b[o + 3] += b[o + 13] * since
		b[o + 7] += b[o + 14] * since
		b[o + 11] = clampf(b[o + 11] + b[o + 15] * since, 0.0, 1.0)


## Ticks a second.
func hz() -> float:
	return float(HZ.get(level, 20.0))


## How much of a puff shows at this age (0..1): fading in over FADE_IN (smoothstep), solid, then from FADE_FROM of its
## life smoothly to nothing a little before it ends (no pop).
static func _env(age: float, life: float) -> float:
	var fi := minf(age / FADE_IN, 1.0)
	var fs := life * FADE_FROM
	var fo := clampf((life - 0.12 - age) / (life - 0.12 - fs), 0.0, 1.0)
	return fi * fi * (3.0 - 2.0 * fi) * fo * fo * (3.0 - 2.0 * fo)


## A 1x1 quad centred on 0 (the transform scales it to the puff), UVs the right way up in 2D.
## (0.26.5: an octagon round the puff's soft circle, not a square: the shader fades every puff to nothing at half its
## width, so the square's corners were blended for nothing. 17 % less to fill, the graphics card's real cost of THICK
## smoke on a phone; docs/perf_smoke.md)
static func _quad() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector2Array()
	var uv := PackedVector2Array()
	for k in 8:
		var v := Vector2.from_angle(PI / 8.0 + k * PI / 4.0) * (0.5 / cos(PI / 8.0))
		vs.append(v)
		uv.append(v + Vector2(0.5, 0.5))
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6, 0, 6, 7])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The painted smoke (assets/effects/smoke.png) without its first frame (the muzzle flash): three
## puffs side by side, made once.
static var _atlas_tex: Texture2D = null
static func _atlas() -> Texture2D:
	if _atlas_tex != null:
		return _atlas_tex
	var src: Texture2D = Game.tex("res://assets/effects/smoke.png")
	if src == null:
		return null
	var img := src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	var fw := int(ArtData.EFFECTS["smoke"]["size"].x)
	var fh := img.get_height()
	var out := Image.create(fw * FRAMES, fh, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	for f in FRAMES:
		out.blit_rect(img, Rect2i(fw * (f + 1), 0, fw, fh), Vector2i(fw * f, 0))
	_atlas_tex = ImageTexture.create_from_image(out)
	return _atlas_tex


static var _shader_res: Shader = null
static func _shader() -> Shader:
	if _shader_res == null:
		_shader_res = Shader.new()
		_shader_res.code = """
shader_type canvas_item;
// Powder smoke (scripts/powder_smoke.gd): each instance picks its frame of the smoke atlas
// (INSTANCE_CUSTOM.x) and is tinted grey-white by its colour (taken in vertex(): in fragment()
// COLOR already holds the texture at the whole atlas's UV).
render_mode skip_vertex_transform;
// since: seconds since the puffs were last moved (the script moves them 12 to 20 times a second); each instance carries
// its velocity (INSTANCE_CUSTOM.yz, world px/s) and its alpha's rate (.w, per s), so it glides on between the ticks
uniform float since = 0.0;
varying float frame;
varying vec4 tint;
void vertex() {
	frame = INSTANCE_CUSTOM.x;
	tint = vec4(COLOR.r, COLOR.g, COLOR.r * 0.97, clamp(COLOR.a + INSTANCE_CUSTOM.w * since, 0.0, 1.0));
	// (COLOR.b: how fast it grows, used by the script; the tint's blue is the grey x 0.97. "since" is only set under the old
	// rules (PowderSmoke.legacy): the script now carries the puffs on itself, docs/smoke_blink.md)
	VERTEX = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy + INSTANCE_CUSTOM.yz * since;
}
void fragment() {
	// (the painted frames touch their edges: kept inside the frame, so no line from the next one, and faded to
	// nothing in a soft circle, so a puff grown 4 to 5 times never shows the frame's straight edges)
	vec2 uv = clamp(UV, vec2(0.02), vec2(0.98));
	vec4 t = texture(TEXTURE, vec2((uv.x + frame) / %d.0, uv.y));
	float edge = 1.0 - smoothstep(0.28, 0.5, length(UV - vec2(0.5)));
	// (the art's own shading kept a little, pulled toward a soft light grey so the haze reads as
	// one; its darkest edge pixels thinner, so the grown puffs have soft edges)
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(vec3(mix(l, 0.93, 0.6)) * tint.rgb, t.a * tint.a * smoothstep(0.15, 0.6, l) * edge);
}
""" % FRAMES
	return _shader_res
