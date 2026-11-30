extends Node
## THUMB SCROLLING (owner 2026-11-30: "many screens with side bars ... don't work the touch screen that we could thumb
## the middle of the screen up and down"). The project doesn't turn touches into mouse events (the game reads touches
## itself: project.godot pointing/emulate_mouse_from_touch=false), and Godot's ScrollContainer drags only with the
## mouse, so on a phone a list moved only by its thin scroll bar. This autoload does it for EVERY ScrollContainer:
## a finger that lands on a list and moves more than DEADZONE along a way the list can scroll takes the list with it
## (the deepest list under the finger that can scroll that way, else the one round it), and a flick keeps it gliding.
## Once a touch has scrolled, the button it landed on lets go of its press, so lifting the finger presses nothing.
## Real touches only: the mouse's emulated touches (desktop) keep the wheel and the bar as before.

const DEADZONE := 14.0          # px of the screen before a touch becomes a scroll (a tap may wobble less)
const FRICTION := 4.5           # how fast a flick slows (per second)
const MIN_FLING := 60.0         # px/s: slower than this a lifted finger just stops

var _idx := -1                  # the touch being watched
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _under: Array = []          # lists under the touch, deepest first
var _sc: ScrollContainer = null # the list being scrolled
var _vel := Vector2.ZERO
var _glide: ScrollContainer = null
var _acc := Vector2.ZERO        # the part of a pixel not scrolled yet (slow drags and the end of a glide)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_glide = null                     # any touch stops a glide
		if t.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if t.pressed:
			if _idx != -1:
				return
			_glide = null
			_vel = Vector2.ZERO
			_under = _lists_at(t.position)
			if _under.is_empty():
				return
			_idx = t.index
			_start = t.position
			_last = t.position
			_sc = null
		elif t.index == _idx:
			if _sc != null:
				get_viewport().set_input_as_handled()
				if _vel.length() > MIN_FLING:
					_glide = _sc
			_idx = -1
			_sc = null
			_under = []
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index != _idx or d.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _sc == null:
			var moved := d.position - _start
			if moved.length() < DEADZONE:
				return
			_sc = _pick(moved)
			if _sc == null:
				_idx = -1
				_under = []
				return
			_release_button(d.index)
			_last = d.position
		var step := d.position - _last
		_last = d.position
		_scroll_by(_sc, -step)
		var dt := maxf(get_process_delta_time(), 1.0 / 240.0)
		_vel = _vel.lerp(-step / dt, 0.5)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _glide == null:
		return
	if not is_instance_valid(_glide) or not _glide.is_visible_in_tree():
		_glide = null
		return
	_scroll_by(_glide, _vel * delta)
	_vel *= maxf(0.0, 1.0 - FRICTION * delta)
	if _vel.length() < MIN_FLING * 0.5:
		_glide = null


## The ScrollContainers under a screen point, deepest first (visible ones only).
func _lists_at(p: Vector2) -> Array:
	var out: Array = []
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		var sc := n as ScrollContainer
		if sc == null or not sc.is_visible_in_tree():
			continue
		if _screen_rect(sc).has_point(p):
			out.append(sc)
	out.sort_custom(func(a: ScrollContainer, b: ScrollContainer) -> bool: return _depth(a) > _depth(b))
	return out


func _depth(n: Node) -> int:
	var k := 0
	while n != null:
		k += 1
		n = n.get_parent()
	return k


func _screen_rect(c: Control) -> Rect2:
	var xf := c.get_global_transform_with_canvas()
	var a := xf * Vector2.ZERO
	var b := xf * c.size
	return Rect2(a, b - a).abs()


## The deepest list that can scroll the way the finger went (mostly up/down or mostly sideways).
func _pick(moved: Vector2) -> ScrollContainer:
	var vertical := absf(moved.y) >= absf(moved.x)
	for sc in _under:
		if not is_instance_valid(sc):
			continue
		if vertical and _room(sc, true) > 0.0:
			return sc
		if not vertical and _room(sc, false) > 0.0:
			return sc
	return null


func _room(sc: ScrollContainer, vertical: bool) -> float:
	if vertical:
		if sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			return 0.0
		var vb := sc.get_v_scroll_bar()
		return vb.max_value - vb.page if vb else 0.0
	if sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return 0.0
	var hb := sc.get_h_scroll_bar()
	return hb.max_value - hb.page if hb else 0.0


## Move a list by screen pixels (its own scale taken out).
func _scroll_by(sc: ScrollContainer, by: Vector2) -> void:
	var s := sc.get_global_transform_with_canvas().get_scale()
	_acc += Vector2(by.x / maxf(0.01, s.x), by.y / maxf(0.01, s.y))
	var whole := Vector2(int(_acc.x), int(_acc.y))
	_acc -= whole
	if _room(sc, true) > 0.0:
		sc.scroll_vertical += int(whole.y)
	if _room(sc, false) > 0.0:
		sc.scroll_horizontal += int(whole.x)


## The button the finger landed on is switched off and on again: that clears its half-made press (BaseButton's
## set_disabled), so lifting the finger presses nothing. (A canceled or off-screen release still pressed it.)
func _release_button(_index: int) -> void:
	if _sc == null:
		return
	for n in _sc.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b == null or b.disabled or not b.is_visible_in_tree() or not _screen_rect(b).has_point(_start):
			continue
		b.disabled = true
		b.disabled = false
