class_name LangPicker
extends Button
## THE LANGUAGE PICKER (the owner, 2026-12-04: "a box drop down selection menu in top right you select the flag"):
## one button showing the chosen language's flag and its own name with ▾; a click or tap opens a list of every
## language of scripts/lang/languages.gd (a row each: flag + its own name, the chosen one marked); picking a row
## switches the language at once (Settings.set_language) and runs `reload` to rebuild the open page.
## Esc / the gamepad's back, or a click / tap outside the list, closes it. Keyboard and gamepad: the button takes
## focus; opened, focus goes to the chosen row, up/down move, accept picks.
## Used on the main menu (top right), in Settings (LANGUAGE) and on the first-run device page.

var reload := Callable()
var flag_size := Vector2(30, 20)
var _layer: CanvasLayer = null
var _rows: Array = []


static func make(on_reload: Callable, flag_sz := Vector2.ZERO) -> LangPicker:
	var p := LangPicker.new()
	p.reload = on_reload
	var phone := not Settings.pc()
	p.flag_size = flag_sz if flag_sz != Vector2.ZERO else (Vector2(42, 28) if phone else Vector2(30, 20))
	p._build()
	return p


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	var code := Settings.language
	tooltip_text = Languages.name_of(code)
	var phone := not Settings.pc()
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	h.add_child(FlagIcon.make(Languages.flag_of(code), flag_size))
	var l := Label.new()
	l.text = Languages.name_of(code)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED       # (its own name, never translated)
	l.add_theme_font_override("font", UiStyle.bold_font())
	l.add_theme_font_size_override("font_size", 20 if phone else 17)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var arrow := Label.new()
	arrow.text = "▾"
	arrow.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	arrow.add_theme_font_size_override("font_size", 20 if phone else 17)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(arrow)
	add_child(h)
	var name_w := UiStyle.bold_font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	custom_minimum_size = Vector2(flag_size.x + name_w + 50 + 14, flag_size.y + 14)
	add_theme_stylebox_override("focus", UiStyle.box(Color(0, 0, 0, 0), UiStyle.TRIM, 2))
	pressed.connect(open)


func is_open() -> bool:
	return _layer != null and is_instance_valid(_layer)


## Open the list under the button (above it when there is no room below), kept on screen.
func open() -> void:
	if is_open():
		close()
		return
	Sfx.play_any(["ui/click", "click"])
	var phone := not Settings.pc()
	_layer = CanvasLayer.new()
	_layer.layer = 120
	var shade := Control.new()          # the rest of the screen: a click or tap there closes the list
	shade.theme = UiStyle.theme()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			close.call_deferred())
	_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.TRIM, 2, 10, 8.0))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	sc.add_child(v)
	panel.add_child(sc)
	shade.add_child(panel)
	_rows.clear()
	var row_h := 58.0 if phone else 40.0
	var fs := 22 if phone else 18
	var fsz := Vector2(42, 28) if phone else Vector2(33, 22)
	var widest := 0.0
	for e: Dictionary in Languages.LIST:
		var code: String = e["code"]
		var b := Button.new()
		b.name = "Lang_" + code
		b.tooltip_text = e["name"]
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, row_h)
		b.add_theme_stylebox_override("focus", UiStyle.box(Color(0.23, 0.19, 0.13), UiStyle.TRIM, 2))
		if code == Settings.language:
			UiStyle.chosen(b)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 12)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		h.offset_left = 12
		h.add_child(FlagIcon.make(e["flag"], fsz))
		var l := Label.new()
		l.text = e["name"]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.add_theme_font_override("font", UiStyle.bold_font())
		l.add_theme_font_size_override("font_size", fs)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		if code == Settings.language:
			var tick := Label.new()
			tick.text = "✓"
			tick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			tick.add_theme_font_size_override("font_size", fs)
			tick.add_theme_color_override("font_color", UiStyle.TRIM)
			tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tick.size_flags_vertical = Control.SIZE_EXPAND_FILL
			h.add_child(tick)
		b.add_child(h)
		widest = maxf(widest, UiStyle.bold_font().get_string_size(e["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		b.pressed.connect(_pick.bind(code))
		v.add_child(b)
		_rows.append(b)
	for i in _rows.size():      # up/down wrap round the list
		var b: Button = _rows[i]
		b.focus_neighbor_top = b.get_path_to(_rows[(i - 1 + _rows.size()) % _rows.size()])
		b.focus_neighbor_bottom = b.get_path_to(_rows[(i + 1) % _rows.size()])
	get_tree().root.add_child(_layer)
	# where: under the button, its right edge on the button's right edge; above it when there is no room
	var vp := get_viewport().get_visible_rect().size
	var gr := get_global_rect()
	var ct := get_canvas_transform()
	var r := Rect2(ct * gr.position, gr.size * ct.get_scale())
	var w := maxf(r.size.x, fsz.x + widest + 90.0)
	var full_h := _rows.size() * (row_h + 4.0) + 20.0
	var below := vp.y - r.end.y - 12.0
	var above := r.position.y - 12.0
	var h_room := below if below >= minf(full_h, 260.0) or below >= above else above
	var ph := minf(full_h, maxf(h_room, row_h * 2.5))
	sc.custom_minimum_size = Vector2(w - 16.0, ph - 16.0)
	var x := clampf(r.end.x - w, 8.0, maxf(8.0, vp.x - w - 8.0))
	var y := r.end.y + 4.0 if h_room == below else r.position.y - 4.0 - ph
	panel.position = Vector2(x, clampf(y, 4.0, maxf(4.0, vp.y - ph - 4.0)))
	panel.size = Vector2(w, ph)
	var cur := Languages.codes().find(Settings.language)
	var first: Button = _rows[maxi(0, cur)]
	first.grab_focus.call_deferred()
	sc.ensure_control_visible.call_deferred(first)


func close() -> void:
	if is_open():
		_layer.queue_free()
	_layer = null
	_rows.clear()
	if is_inside_tree():
		grab_focus.call_deferred()


func _input(ev: InputEvent) -> void:
	if not is_open():
		return
	if ev.is_action_pressed("ui_cancel") or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()


func _pick(code: String) -> void:
	Sfx.play_any(["ui/click", "click"])
	if is_open():
		_layer.queue_free()
	_layer = null
	_rows.clear()
	Settings.set_language(code)
	if reload.is_valid():
		reload.call()


func _exit_tree() -> void:
	if is_open():
		_layer.queue_free()
		_layer = null
