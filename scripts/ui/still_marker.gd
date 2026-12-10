class_name StillMarker
extends Control
## THE STILL MARKER (job still-review, docs/still_review.md): one campaign still big, to mark what the painter got
## wrong. Draw a BOX, an OVAL or a free LASSO round a problem; each mark is numbered and has a KIND (extra limb, hands,
## face, weapon, colour, era, lettering, creature, scale, other) and a NOTE (what is wanted instead). MOVE picks a mark,
## drags it, or (on a box or an oval) its corner handle resizes it; a drag on the empty picture pans it. Zoom with the
## wheel, a pinch, or + and -; FIT shows the whole picture. Mouse and touch, computer and phone.
## Used two ways: by the designer's STILLS VIEWER (every still, PREVIOUS / NEXT, REVIEWED, EXPORT ALL) and by a player
## from the report icon on the still in front of him (that one still only, then COPY REPORT and the Discord link).
## Reports are kept by StillReports (user://still_reports/); nothing is sent anywhere by itself. Opening the marker
## never marks a still as seen (StillGallery): it loads the picture itself, not through StillView.

signal closed
signal moved(id: String)      # (the viewer: PREVIOUS / NEXT went to another still)

const TOOLS := [["box", "BOX"], ["ellipse", "OVAL"], ["lasso", "LASSO"], ["select", "MOVE"]]
const ZOOM_MIN := 0.05
const ZOOM_MAX := 12.0
const MOUSE_ID := -100           # the gesture id of a left-button drag (touches use their finger index)
const TAP := 9.0                # a press that moves less than this (screen px) is a tap, not a drag

var player := false              # opened from the campaign: one still, COPY REPORT and the Discord link
var ids: Array = []              # (the viewer) the stills PREVIOUS / NEXT step through
var index := 0
var report: Dictionary = {}
var tex: Texture2D = null
var tool := "box"
var sel := -1                    # the chosen mark (index in report.marks), -1 = none
var zoom := 1.0
var pan := Vector2.ZERO          # where the picture's corner is in the canvas
var dirty := false
var saved_once := false

var _canvas: Control
var _panel: PanelContainer
var _scroll: ScrollContainer
var _title: Label
var _sub: Label
var _count: Label
var _tool_btns := {}
var _marks_box: VBoxContainer
var _edit_box: VBoxContainer
var _edit_head: Label
var _kind_btns: Array = []
var _note: LineEdit
var _reviewed_btn: Button
var _status: Label
var _thanks: Label
var _fitted := false

# gestures
var _touches := {}               # touch index -> local position
var _gesture := ""               # "draw", "move", "resize", "pan", "pinch", ""
var _g_start := Vector2.ZERO
var _g_last := Vector2.ZERO
var _g_moved := false
var _g_id := -1
var _draft: Array = []           # the mark being drawn: picture points
var _pinch_d := 0.0
var _pinch_mid := Vector2.ZERO
var _mouse_pan := false
var _scroll_touch := -1          # a finger scrolling the side panel
var _scroll_from := Vector2.ZERO
var _scroll_drag := false


## The marker over everything (its own canvas layer: above a mission's show and dialogue), for one still (a player)
## or a list (the viewer). Returns the marker; `closed` is emitted when it goes.
static func open(path_or_id: String, list: Array = [], as_player := false) -> StillMarker:
	var tree := Engine.get_main_loop() as SceneTree
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.name = "StillMarkerLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(layer)
	var m := StillMarker.new()
	m.player = as_player
	var id := StillReports.id_of(path_or_id) if path_or_id.contains("/") else path_or_id
	m.ids = list.duplicate() if not list.is_empty() else [id]
	m.index = maxi(0, m.ids.find(id))
	layer.add_child(m)
	m.closed.connect(func() -> void: layer.queue_free())
	return m


func _ready() -> void:
	name = "StillMarker"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.035, 0.03, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 0)
	add_child(h)
	_canvas = Canvas.new()
	_canvas.marker = self
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.resized.connect(func() -> void:
		if not _fitted and _canvas.size.x > 10.0:
			fit())
	h.add_child(_canvas)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.TRIM_DIM, 2, 0, 10.0))
	h.add_child(_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(v)
	_build_panel(v)
	get_viewport().size_changed.connect(_layout)
	_layout()
	load_still(String(ids[index]))


func _layout() -> void:
	var vs := get_viewport_rect().size
	var w := clampf(vs.x * 0.32, 290.0, 430.0)
	_panel.custom_minimum_size = Vector2(w, 0)


func _fs(n: int) -> int:
	return int(n * (1.0 if Settings.pc() else 1.12))


func _btn(t: String, cb: Callable, minh := 40.0) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, minh if Settings.pc() else minh * 1.15)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", _fs(15))
	b.clip_text = true
	b.pressed.connect(func() -> void:
		Sfx.play_any(["ui/click", "click"], Vector2.INF, -6.0)
		cb.call())
	return b


func _row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	parent.add_child(r)
	return r


func _label(t: String, sz: int, col := UiStyle.TEXT, bold := false) -> Label:
	var l := UiStyle.text(t, _fs(sz), col, HORIZONTAL_ALIGNMENT_LEFT, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_panel(v: VBoxContainer) -> void:
	_title = _label("", 20, UiStyle.TRIM, true)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_title)
	_sub = _label("", 13, UiStyle.MUTED)
	_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_sub)
	if player:
		v.add_child(_label("Draw round what looks wrong in this picture, pick what kind of problem it is and write what it should be instead. Nothing is sent by itself: you copy the report and post it yourself.", 13, UiStyle.MUTED))
	else:
		var nav := _row(v)
		nav.add_child(_btn("‹ PREVIOUS", func() -> void: step(-1)))
		_count = UiStyle.text("", _fs(14), UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		_count.custom_minimum_size.x = 70
		nav.add_child(_count)
		nav.add_child(_btn("NEXT ›", func() -> void: step(1)))
	v.add_child(_label("DRAW A MARK", 14, UiStyle.TRIM, true))
	var tr := _row(v)
	for it in TOOLS:
		var id: String = it[0]
		var b := _btn(String(it[1]), func() -> void: set_tool(id), 38.0)
		b.name = "Tool_" + id
		_tool_btns[id] = b
		tr.add_child(b)
	var zr := _row(v)
	zr.add_child(_btn("FIT", func() -> void: fit(), 36.0))
	zr.add_child(_btn("−", func() -> void: zoom_at(_canvas.size * 0.5, 1.0 / 1.25), 36.0))
	zr.add_child(_btn("+", func() -> void: zoom_at(_canvas.size * 0.5, 1.25), 36.0))
	v.add_child(_label("MARKS", 14, UiStyle.TRIM, true))
	_marks_box = VBoxContainer.new()
	_marks_box.add_theme_constant_override("separation", 4)
	v.add_child(_marks_box)
	_edit_box = VBoxContainer.new()
	_edit_box.add_theme_constant_override("separation", 6)
	v.add_child(_edit_box)
	_edit_head = _label("", 15, UiStyle.TRIM, true)
	_edit_head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_edit_box.add_child(_edit_head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_edit_box.add_child(grid)
	for it in StillReports.KINDS:
		var k: String = it[0]
		var b := _btn(String(it[1]), func() -> void: set_kind(k), 34.0)
		b.add_theme_font_size_override("font_size", _fs(12))
		b.name = "Kind_" + k
		_kind_btns.append(b)
		grid.add_child(b)
	_edit_box.add_child(_label("WHAT IT SHOULD BE INSTEAD", 13, UiStyle.MUTED))
	_note = LineEdit.new()
	_note.placeholder_text = Loc.t("For example: two hands on the musket, not three")
	_note.custom_minimum_size = Vector2(0, 40)
	_note.add_theme_font_size_override("font_size", _fs(15))
	_note.max_length = 400
	UiStyle.touch_text(_note, "What should it be instead?")
	_note.text_changed.connect(func(t: String) -> void:
		if sel >= 0 and sel < marks().size():
			marks()[sel]["note"] = t
			dirty = true
			_refresh())
	_edit_box.add_child(_note)
	_edit_box.add_child(_btn("DELETE THIS MARK", func() -> void: delete_mark(sel), 36.0))
	v.add_child(HSeparator.new())
	if not player:
		_reviewed_btn = _btn("", func() -> void: set_reviewed(not bool(report.get("reviewed", false))))
		v.add_child(_reviewed_btn)
	var sr := _row(v)
	sr.add_child(_btn("SAVE" if not player else "SAVE REPORT", func() -> void: save()))
	sr.add_child(_btn("COPY REPORT", func() -> void: copy_report()))
	if player:
		var d := _btn("OPEN THE DISCORD", func() -> void: OS.shell_open(UpdateCheck.DISCORD))
		d.name = "Discord"
		v.add_child(d)
	else:
		v.add_child(_btn("EXPORT ALL REPORTS", func() -> void: export_all()))
	_thanks = _label("", 14, UiStyle.GOOD)
	_thanks.visible = false
	v.add_child(_thanks)
	_status = _label("", 13, UiStyle.MUTED)
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_status)
	var back := _btn("CLOSE", func() -> void: close(), 44.0)
	back.name = "Close"
	UiStyle.back(back)
	v.add_child(back)
	v.add_child(_label("Keys: B box, O oval, L lasso, M move, F fit, Delete removes the chosen mark, Esc closes.", 12, UiStyle.MUTED) if Settings.pc() else Control.new())


# ------------------------------------------------------------------ the still

func marks() -> Array:
	return report.get("marks", [])


func still_id() -> String:
	return String(report.get("still", ""))


func load_still(id: String) -> void:
	report = StillReports.load_report(id)
	var path := String(report.get("path", StillReports.path_of(id)))
	tex = load(path) if ResourceLoader.exists(path) else null        # (never StillView.make: a look here is not "seen")
	sel = -1
	dirty = false
	saved_once = false
	_title.text = id.to_upper()
	var m := StillReports.mission_of(id)
	var cap := StillReports.caption_of(id)
	_sub.text = (Loc.t(String(m["title"])) if not m.is_empty() else "") + ("\n" + Loc.t(cap) if cap != "" else "")
	if _count:
		_count.text = "%d / %d" % [index + 1, ids.size()]
	_thanks.visible = false
	_status.text = ""
	set_tool("box" if marks().is_empty() else "select")
	_fitted = false
	if _canvas.size.x > 10.0:
		fit()
	_refresh()


func step(d: int) -> void:
	if ids.size() <= 1:
		return
	if dirty:
		save(true)
	index = posmod(index + d, ids.size())
	load_still(String(ids[index]))
	moved.emit(still_id())


func fit() -> void:
	if tex == null or _canvas == null:
		return
	var cs := _canvas.size
	var ts := tex.get_size()
	if cs.x <= 0.0 or ts.x <= 0.0:
		return
	zoom = minf(cs.x / ts.x, cs.y / ts.y) * 0.96
	pan = (cs - ts * zoom) * 0.5
	_fitted = true
	_canvas.queue_redraw()


func zoom_at(local: Vector2, k: float) -> void:
	var nz := clampf(zoom * k, ZOOM_MIN, ZOOM_MAX)
	var pic := to_pic(local)
	zoom = nz
	pan = local - pic * zoom
	_canvas.queue_redraw()


func to_pic(local: Vector2) -> Vector2:
	return (local - pan) / zoom


func to_local_pt(pic: Vector2) -> Vector2:
	return pan + pic * zoom


func _clamp_pic(p: Vector2) -> Vector2:
	if tex == null:
		return p
	return p.clamp(Vector2.ZERO, tex.get_size())


# ------------------------------------------------------------------ editing

func set_tool(t: String) -> void:
	tool = t
	for k in _tool_btns:
		var b: Button = _tool_btns[k]
		if k == t:
			UiStyle.chosen(b)
		else:
			for st in ["normal", "hover", "pressed"]:
				b.remove_theme_stylebox_override(st)


## A new mark (the marker's own gestures, or a test): shape "box"/"ellipse" with rect [x, y, w, h] in picture pixels,
## or "lasso" with points [[x, y] ...]. It becomes the chosen one. Returns its index.
func add_mark(shape: String, rect := Rect2(), points: Array = []) -> int:
	var m := {"n": marks().size() + 1, "shape": shape, "kind": "other", "note": "", "date": Time.get_datetime_string_from_system()}
	if shape == "lasso":
		var pts: Array = []
		for p in points:
			var q: Vector2 = p if p is Vector2 else Vector2(p[0], p[1])
			pts.append([roundf(q.x), roundf(q.y)])
		m["points"] = pts
	else:
		var r := rect.abs()
		m["rect"] = [roundf(r.position.x), roundf(r.position.y), roundf(r.size.x), roundf(r.size.y)]
	marks().append(m)
	dirty = true
	select(marks().size() - 1)
	return sel


func select(i: int) -> void:
	sel = i if i >= 0 and i < marks().size() else -1
	_refresh()


func set_kind(k: String) -> void:
	if sel < 0:
		return
	marks()[sel]["kind"] = k
	dirty = true
	_refresh()


func set_note(t: String) -> void:
	if sel < 0:
		return
	_note.text = t
	marks()[sel]["note"] = t
	dirty = true
	_refresh()


func delete_mark(i: int) -> void:
	if i < 0 or i >= marks().size():
		return
	marks().remove_at(i)
	StillReports.renumber(report)
	dirty = true
	sel = -1
	_refresh()


func set_reviewed(on: bool) -> void:
	report["reviewed"] = on
	dirty = true
	_refresh()


func save(quiet := false) -> void:
	StillReports.save_report(report, "player" if player else "designer")
	dirty = false
	saved_once = true
	if quiet:
		return
	if (report["marks"] as Array).is_empty() and not bool(report.get("reviewed", false)):
		_status.text = Loc.t("Nothing marked: nothing kept.")
		return
	_status.text = Loc.t("Saved: %s") % ProjectSettings.globalize_path(StillReports.png_path(still_id()))
	if player:
		_thanks.text = Loc.t("Thank you! Your report is kept on this device. Press COPY REPORT, then post it on our Discord with the saved picture.")
		_thanks.visible = true
		_show_end()


func copy_report() -> void:
	if dirty or not saved_once:
		save(true)
	DisplayServer.clipboard_set(StillReports.report_text(report))
	_status.text = Loc.t("The report is copied: paste it where you like.")
	if player:
		_thanks.text = Loc.t("Thank you! Paste the report on our Discord with the saved picture.")
		_thanks.visible = true
		_show_end()


## The panel scrolled down to the thank-you and the way to post it.
func _show_end() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.ensure_control_visible(_thanks)


func export_all() -> void:
	if dirty:
		save(true)
	var r := StillReports.export_all()
	DisplayServer.clipboard_set(String(r["text"]))
	_status.text = Loc.t("%d reports exported to %s (the text of them all is copied too).") % [int(r["count"]), String(r["folder"])]
	if Settings.pc() and not OS.has_feature("web"):
		OS.shell_show_in_file_manager(String(r["folder"]))


func close() -> void:
	if dirty:
		save(true)
	closed.emit()
	queue_free()


func _refresh() -> void:
	for c in _marks_box.get_children():
		c.queue_free()
	if marks().is_empty():
		_marks_box.add_child(_label("No marks yet: pick BOX, OVAL or LASSO and draw round a problem on the picture.", 13, UiStyle.MUTED))
	for i in marks().size():
		var m: Dictionary = marks()[i]
		var note := String(m.get("note", ""))
		var t := "%d  %s%s" % [int(m.get("n", i + 1)), Loc.t(StillReports.kind_label(String(m.get("kind", "other")))), ("  ·  " + note) if note != "" else ""]
		var b := _btn(t, func() -> void:
			select(i)
			set_tool("select"), 34.0)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", _fs(13))
		if i == sel:
			UiStyle.chosen(b, Color("#7fd6ff"))
		_marks_box.add_child(b)
	_edit_box.visible = sel >= 0
	if sel >= 0:
		var m: Dictionary = marks()[sel]
		_edit_head.text = Loc.t("MARK %d") % int(m.get("n", sel + 1))
		var ki := StillReports.kind_index(String(m.get("kind", "other")))
		for i in _kind_btns.size():
			var b: Button = _kind_btns[i]
			if i == ki:
				UiStyle.chosen(b)
			else:
				for st in ["normal", "hover", "pressed"]:
					b.remove_theme_stylebox_override(st)
		if _note.text != String(m.get("note", "")):
			_note.text = String(m.get("note", ""))
	if _reviewed_btn:
		var on := bool(report.get("reviewed", false))
		_reviewed_btn.text = Loc.t("REVIEWED ✓") if on else Loc.t("MARK AS REVIEWED")
		if on:
			UiStyle.chosen(_reviewed_btn, UiStyle.GOOD)
		else:
			for st in ["normal", "hover", "pressed"]:
				_reviewed_btn.remove_theme_stylebox_override(st)
	_canvas.queue_redraw()


# ------------------------------------------------------------------ input

func _local(pos: Vector2) -> Vector2:
	return _canvas.get_global_transform_with_canvas().affine_inverse() * pos


func _in_canvas(local: Vector2) -> bool:
	return Rect2(Vector2.ZERO, _canvas.size).has_point(local)


func _handle_at(p_local: Vector2) -> bool:
	if sel < 0 or String(marks()[sel].get("shape", "box")) == "lasso":
		return false
	var b := StillReports.bounds(marks()[sel])
	return to_local_pt(b.end).distance_to(p_local) <= (16.0 if Settings.pc() else 26.0)


func _mark_at(pic: Vector2) -> int:
	for i in range(marks().size() - 1, -1, -1):
		if StillReports.hit(marks()[i], pic):
			return i
	return -1


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventKey:
		_key(e as InputEventKey)
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		if _panel_scroll(e):
			return
		_touch(e)
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		var lp := _local(mb.position)
		if mb.pressed and _in_canvas(lp) and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			zoom_at(lp, 1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_pan = mb.pressed and _in_canvas(lp)
		elif mb.button_index == MOUSE_BUTTON_LEFT and not Input.is_emulating_touch_from_mouse():
			# the left button draws, moves and pans like a finger (on a computer the game turns no clicks
			# into touches: Settings sets emulate_touch_from_mouse only on phones)
			if mb.pressed:
				if _in_canvas(lp) and _touches.is_empty():
					get_viewport().gui_release_focus()
					_begin(lp, MOUSE_ID)
					get_viewport().set_input_as_handled()
			elif _g_id == MOUSE_ID:
				_end(lp)
				get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and _mouse_pan:
		pan += (e as InputEventMouseMotion).relative
		_canvas.queue_redraw()
	elif e is InputEventMouseMotion and _g_id == MOUSE_ID:
		_drag(_local((e as InputEventMouseMotion).position))
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		close.call_deferred()


func _key(k: InputEventKey) -> void:
	if not k.pressed or k.echo:
		return
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if k.keycode == KEY_ESCAPE:
		if typing:
			get_viewport().gui_release_focus()
		else:
			close()
		get_viewport().set_input_as_handled()
		return
	if typing:
		return
	match k.keycode:
		KEY_B:
			set_tool("box")
		KEY_O:
			set_tool("ellipse")
		KEY_L:
			set_tool("lasso")
		KEY_M:
			set_tool("select")
		KEY_F:
			fit()
		KEY_DELETE, KEY_BACKSPACE:
			delete_mark(sel)
		KEY_LEFT, KEY_PAGEUP:
			step(-1)
		KEY_RIGHT, KEY_PAGEDOWN:
			step(1)
		_:
			return
	get_viewport().set_input_as_handled()


## A finger dragging up or down on the side panel scrolls it (the project gives the lists no touch scrolling).
func _panel_scroll(e: InputEvent) -> bool:
	var gr := _scroll.get_global_rect()
	var pos: Vector2 = e.position
	if e is InputEventScreenTouch:
		if e.pressed and _scroll_touch == -1 and gr.has_point(pos):
			_scroll_touch = e.index
			_scroll_from = pos
			_scroll_drag = false
			return false
		if not e.pressed and e.index == _scroll_touch:
			_scroll_touch = -1
			if _scroll_drag:
				get_viewport().set_input_as_handled()      # (the release ends a scroll, not a button press)
				_scroll_drag = false
				return true
		return false
	if e.index != _scroll_touch:
		return false
	if not _scroll_drag and pos.distance_to(_scroll_from) < 14.0:
		return false
	_scroll_drag = true
	_scroll.scroll_vertical -= int(e.relative.y)
	return true


func _touch(e: InputEvent) -> void:
	var lp := _local(e.position)
	if e is InputEventScreenTouch:
		if e.pressed:
			if not _in_canvas(lp):
				return
			get_viewport().gui_release_focus()      # (a tap on the picture ends typing a note)
			_touches[e.index] = lp
			if _touches.size() == 2:
				_draft = []
				_gesture = "pinch"
				var v: Array = _touches.values()
				_pinch_d = maxf(1.0, (v[0] as Vector2).distance_to(v[1]))
				_pinch_mid = ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5
			elif _touches.size() == 1:
				_begin(lp, e.index)
			get_viewport().set_input_as_handled()
			return
		if not _touches.has(e.index):
			return
		_touches.erase(e.index)
		if _gesture == "pinch":
			if _touches.is_empty():
				_gesture = ""
		elif e.index == _g_id:
			_end(lp)
		get_viewport().set_input_as_handled()
		return
	# a drag
	if not _touches.has(e.index):
		return
	_touches[e.index] = lp
	if _gesture == "pinch" and _touches.size() >= 2:
		var v: Array = _touches.values()
		var d := maxf(1.0, (v[0] as Vector2).distance_to(v[1]))
		var mid := ((v[0] as Vector2) + (v[1] as Vector2)) * 0.5
		var pic := to_pic(_pinch_mid)
		zoom = clampf(zoom * d / _pinch_d, ZOOM_MIN, ZOOM_MAX)
		pan = mid - pic * zoom
		_pinch_d = d
		_pinch_mid = mid
		_canvas.queue_redraw()
	elif e.index == _g_id:
		_drag(lp)
	get_viewport().set_input_as_handled()


func _begin(lp: Vector2, idx: int) -> void:
	_g_id = idx
	_g_start = lp
	_g_last = lp
	_g_moved = false
	var pic := to_pic(lp)
	if tool == "select":
		if _handle_at(lp):
			_gesture = "resize"
		else:
			var i := _mark_at(pic)
			if i >= 0:
				select(i)
				_gesture = "move"
			else:
				_gesture = "pan"
	else:
		_gesture = "draw"
		_draft = [_clamp_pic(pic)]


func _drag(lp: Vector2) -> void:
	if not _g_moved and lp.distance_to(_g_start) < TAP:
		return
	_g_moved = true
	var rel := lp - _g_last
	_g_last = lp
	match _gesture:
		"pan":
			pan += rel
		"move":
			if sel >= 0:
				StillReports.move_mark(marks()[sel], rel / zoom)
				dirty = true
		"resize":
			if sel >= 0:
				var m: Dictionary = marks()[sel]
				var b := StillReports.bounds(m)
				var end := _clamp_pic(to_pic(lp))
				m["rect"] = [b.position.x, b.position.y, roundf(maxf(4.0, end.x - b.position.x)), roundf(maxf(4.0, end.y - b.position.y))]
				dirty = true
		"draw":
			var p := _clamp_pic(to_pic(lp))
			if tool == "lasso":
				if (_draft[-1] as Vector2).distance_to(p) * zoom >= 3.0:
					_draft.append(p)
			else:
				if _draft.size() < 2:
					_draft.append(p)
				else:
					_draft[1] = p
	_canvas.queue_redraw()


func _end(lp: Vector2) -> void:
	var g := _gesture
	_gesture = ""
	_g_id = -1
	if g == "draw":
		var pts := _draft
		_draft = []
		if not _g_moved:
			select(_mark_at(to_pic(lp)))        # (a tap: pick the mark there, or none)
			return
		if tool == "lasso":
			if pts.size() >= 3:
				var r := Rect2(pts[0], Vector2.ZERO)
				for p in pts:
					r = r.expand(p)
				if r.size.x * zoom >= 6.0 and r.size.y * zoom >= 6.0:
					add_mark("lasso", Rect2(), pts)
		elif pts.size() == 2:
			var r := Rect2(pts[0], pts[1] - pts[0]).abs()
			if r.size.x * zoom >= 6.0 and r.size.y * zoom >= 6.0:
				add_mark(tool, r)
		_canvas.queue_redraw()
		return
	if g == "pan" and not _g_moved:
		select(-1)
	elif g == "move" or g == "resize":
		_refresh()


## The picture and its marks.
class Canvas extends Control:
	var marker: StillMarker

	func _draw() -> void:
		var m := marker
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.05))
		if m.tex == null:
			draw_string(UiStyle.bold_font(), Vector2(20, 40), Loc.t("This picture is not in the game."), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiStyle.MUTED)
			return
		var ts := m.tex.get_size()
		draw_texture_rect(m.tex, Rect2(m.pan, ts * m.zoom), false)
		var font := UiStyle.bold_font()
		for i in m.marks().size():
			var mk: Dictionary = m.marks()[i]
			var on := i == m.sel
			var col := Color("#7fd6ff") if on else Color("#ffd21a")
			var pts := PackedVector2Array()
			for p in StillReports.outline(mk):
				pts.append(m.to_local_pt(p))
			if pts.size() >= 2:
				draw_polyline(pts, Color(0, 0, 0, 0.85), 5.0)
				draw_polyline(pts, col, 2.5)
			var b := StillReports.bounds(mk)
			var c := m.to_local_pt(b.position) + Vector2(-9, -9)
			c = c.clamp(Vector2(12, 12), size - Vector2(12, 12))
			draw_circle(c, 13.0, Color(0, 0, 0, 0.85))
			draw_circle(c, 11.0, col)
			draw_string(font, c + Vector2(-11, 5), str(int(mk.get("n", i + 1))), HORIZONTAL_ALIGNMENT_CENTER, 22, 14, Color(0.06, 0.05, 0.03))
			if on and String(mk.get("shape", "box")) != "lasso":
				var hp := m.to_local_pt(b.end)
				draw_rect(Rect2(hp - Vector2(7, 7), Vector2(14, 14)), Color(0, 0, 0, 0.85))
				draw_rect(Rect2(hp - Vector2(5, 5), Vector2(10, 10)), col)
		# the mark being drawn
		if m._gesture == "draw" and m._draft.size() >= 2:
			var pts := PackedVector2Array()
			if m.tool == "lasso":
				for p in m._draft:
					pts.append(m.to_local_pt(p))
			else:
				var r := Rect2(m._draft[0], m._draft[1] - m._draft[0]).abs()
				var dm := {"shape": m.tool, "rect": [r.position.x, r.position.y, r.size.x, r.size.y]}
				for p in StillReports.outline(dm):
					pts.append(m.to_local_pt(p))
			draw_polyline(pts, Color(0, 0, 0, 0.8), 5.0)
			draw_polyline(pts, Color(1, 1, 1, 0.95), 2.0)
