class_name Effect
extends Sprite2D
## A one-shot (or looping) animated effect from assets/effects.

var fps := 10.0
var loop := false
var t := 0.0
var n := 1
var _a0 := -1.0          # (the alpha it had when its fade began)
## (smoke-blink, docs/smoke_blink.md) A shot's quick puff of smoke ("smoke": the muzzle flash, then three painted puffs) is
## not flipped frame by frame: each painting blends into the next as the time goes (a second sprite, _next, holds the next
## one), and the last one fades over FADE_TAIL seconds more instead of the end of its last frame. Flipped, at a phone's
## 15 frames a second each painting showed for a single frame and the puff was removed at a third of its strength: it
## blinked in and out on every shot (measured: 384 of 517 quick puffs in a 30 s firefight).
const BLEND := ["smoke"]
const FADE_TAIL := 0.2
static var legacy := false     # tools/smoke_blink_probe.gd: the old flip (to measure before and after)
var _blend := false
var _next: Sprite2D = null
var _age := 0.0           # seconds lived (the blended effects)


func setup(name: String, speed := 1.0, looping := false) -> void:
	var info: Dictionary = ArtData.EFFECTS[name]
	texture = Game.tex("res://assets/effects/%s.png" % name)
	hframes = info["frames"]
	n = hframes
	fps = 10.0 * speed
	loop = looping
	centered = true
	if name in ["fire", "dust", "blast", "blaze"]:
		offset = Vector2(0, -float(info["size"].y) * 0.4)
	_blend = not looping and not legacy and n >= 3 and name in BLEND


func _process(delta: float) -> void:
	var _p0 := Time.get_ticks_usec()
	if _blend:
		_tick_blend(delta)
	else:
		_tick_effect(delta)
	Prof.add("effects", _p0)


## The drawn strength of this effect now, both sprites together (tests and tools).
func shown_alpha() -> float:
	if not visible:
		return 0.0
	var a := self_modulate.a
	if _next != null and _next.visible:
		a = maxf(a, _next.self_modulate.a)
	return modulate.a * a


func _tick_blend(delta: float) -> void:
	if _a0 < 0.0:
		_a0 = modulate.a
	_age += delta
	var life := float(n) / fps
	if _age >= life + FADE_TAIL:
		queue_free()
		return
	t = minf(_age * fps, float(n - 1))
	var f := mini(int(t), n - 1)
	var fr := clampf((t - float(f)) * 2.0 - 1.0, 0.0, 1.0)     # (each painting whole for the first half of its time, then into the next)
	frame = f
	if f < n - 1 and fr > 0.0:
		if _next == null:
			_next = Sprite2D.new()
			_next.texture = texture
			_next.hframes = hframes
			_next.centered = centered
			_next.offset = offset
			add_child(_next)
		_next.visible = true
		_next.frame = f + 1
		# (each at full strength through the middle of the blend: no dip between two paintings)
		self_modulate.a = minf(1.0, 2.0 * (1.0 - fr))
		_next.self_modulate.a = minf(1.0, 2.0 * fr)
	else:
		self_modulate.a = 1.0
		if _next != null:
			_next.visible = false
	# its strength: whole until the last two paintings, then down to nothing over them and FADE_TAIL more, smoothly
	var fade_from := float(n - 2) / fps
	var k := clampf((life + FADE_TAIL - _age) / (life + FADE_TAIL - fade_from), 0.0, 1.0)
	modulate.a = _a0 * k * k * (3.0 - 2.0 * k)


func _tick_effect(delta: float) -> void:
	t += delta * fps
	var f := int(t)
	if f >= n:
		if loop:
			t = fmod(t, float(n))
			f = int(t)
		else:
			queue_free()
			return
	frame = f
	if not loop and n >= 4 and t >= float(n - 2):
		# (its last two frames fade smoothly to nothing from the alpha it was given: before 0.26.5 the alpha snapped
		# to 0.7 at once and the sprite vanished at 0.2, a blink on every shot's puff; docs/perf_smoke.md)
		if _a0 < 0.0:
			_a0 = modulate.a
		var k := clampf((float(n) - t) * 0.5, 0.0, 1.0)
		modulate.a = _a0 * k * k * (3.0 - 2.0 * k)
