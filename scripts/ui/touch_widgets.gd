extends Node
## TOUCH FOR GODOT'S MOUSE-ONLY WIDGETS (owner 2026-11-30: "The drop-down menus of tournament can't be changed in
## mobile"). The project doesn't turn touches into mouse events (project.godot pointing/emulate_mouse_from_touch=false:
## the game reads touches itself). Buttons take a tap as it is, but a few of Godot's own widgets only listen to the
## mouse: a drop-down's list of choices (PopupMenu: the list opened, a tap on a choice did nothing, and while it was
## open no other touch reached the game) and a SpinBox's up/down arrows. This autoload hands those a mouse click:
##  - every PopupMenu: while it is open the touches go to its own window, so its window_input turns each touch into the
##    mouse (a tap picks a choice, a tap outside closes the list, a drag moves over the choices);
##  - every text box gets UiStyle.touch_text (a tap opens the phone's keyboard, or the browser's prompt);
##  - a tap (not a drag) on a SpinBox is replayed as a mouse click there (its arrows step the number).
## Real touches only: the mouse's emulated touches (desktop) are left alone, so nothing happens twice.

const TAP_MOVE := 14.0          # px a tap may wobble (the same as TouchScroll's DEADZONE)

var _idx := -1                  # the SpinBox tap being watched
var _start := Vector2.ZERO
var _spin: SpinBox = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	for n in get_tree().root.find_children("*", "PopupMenu", true, false):
		_hook(n as PopupMenu)


func _on_node_added(n: Node) -> void:
	if n is LineEdit and not (n.get_parent() is SpinBox):
		# every text box takes a tap on a phone (UiStyle.touch_text: the keyboard, or the browser's prompt); boxes
		# that call it themselves keep their own title
		_text_box.call_deferred(n)
	elif n is PopupMenu:
		_hook(n as PopupMenu)
	elif n is OptionButton or n is MenuButton:
		# their list is made inside them: hook it now (node_added may not see an internal child)
		_hook.call_deferred((n as Variant).get_popup())


func _text_box(le: LineEdit) -> void:
	if is_instance_valid(le) and le.editable and not le.has_meta("_touch_text"):
		UiStyle.touch_text(le, le.placeholder_text)


func _hook(p: PopupMenu) -> void:
	if p == null or not is_instance_valid(p) or p.has_meta("_tw"):
		return
	p.set_meta("_tw", true)
	p.window_input.connect(_on_popup_input.bind(p))


## A touch on an open list (its own window's coordinates): the same as the mouse at that spot of the screen.
func _on_popup_input(ev: InputEvent, p: PopupMenu) -> void:
	if not (ev is InputEventScreenTouch or ev is InputEventScreenDrag):
		return
	if ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	p.set_input_as_handled()
	# handed to the window it is embedded in, at its place there, so that window does what the mouse would: the list
	# under it gets the click, a click outside it closes it
	var host := p.get_parent().get_viewport() if p.get_parent() != null else get_tree().root
	var at: Vector2 = ev.position + Vector2(p.position)
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		_mouse_move.call_deferred(host, at, MOUSE_BUTTON_MASK_LEFT if not t.pressed else 0)
		_mouse_button.call_deferred(host, at, t.pressed)
	else:
		_mouse_move.call_deferred(host, at, MOUSE_BUTTON_MASK_LEFT)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if t.pressed:
			if _idx != -1:
				return
			_spin = _spin_at(t.position)
			if _spin != null:
				_idx = t.index
				_start = t.position
				get_viewport().set_input_as_handled()
			return
		if t.index != _idx:
			return
		_idx = -1
		get_viewport().set_input_as_handled()
		if is_instance_valid(_spin) and t.position.distance_to(_start) <= TAP_MOVE:
			var root := get_tree().root
			_mouse_move(root, t.position, 0)
			_mouse_button(root, t.position, true)
			_mouse_button(root, t.position, false)
		_spin = null
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _idx and d.device != InputEvent.DEVICE_ID_EMULATION:
			get_viewport().set_input_as_handled()


func _spin_at(p: Vector2) -> SpinBox:
	for n in get_tree().root.find_children("*", "SpinBox", true, false):
		var s := n as SpinBox
		if s == null or not s.is_visible_in_tree() or not s.editable:
			continue
		var xf := s.get_global_transform_with_canvas()
		if Rect2(xf * Vector2.ZERO, xf.basis_xform(s.size)).abs().has_point(p):
			return s
	return null


func _mouse_move(w: Viewport, p: Vector2, mask: int) -> void:
	if not is_instance_valid(w):
		return
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	m.button_mask = mask
	w.push_input(m, true)


func _mouse_button(w: Viewport, p: Vector2, down: bool) -> void:
	if not is_instance_valid(w):
		return
	var b := InputEventMouseButton.new()
	b.position = p
	b.global_position = p
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	w.push_input(b, true)
