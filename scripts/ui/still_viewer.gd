class_name StillViewer
extends Control
## THE STILLS VIEWER (job still-review, docs/still_review.md; Settings > OTHER, beside the ANIMATION VIEWER): FOR THE
## DESIGNER ONLY. Every painted still of the campaign (StillGallery.all(), seen in the campaign or not), grouped by
## mission, with how many problems each has marked and a tick once it is REVIEWED. A filter shows all, the marked, the
## unmarked or the reviewed ones; a still opens the STILL MARKER (PREVIOUS / NEXT step through the shown ones).
## EXPORT ALL puts every report and marked picture in one folder and copies the text of them all.
## AT RELEASE it goes: DevTools.STILL_VIEWER false hides the button and this page refuses to open (players must not
## browse every still). Looking here never marks a still as seen (the main menu's picture rule, StillGallery).

signal back_pressed

const FILTERS := [["all", "ALL"], ["marked", "MARKED"], ["unmarked", "UNMARKED"], ["reviewed", "REVIEWED"]]

var back_button: Button = null       # (Main makes it the page's Esc / phone back)
var filter := "all"
var shown: Array = []                # the still ids shown now, in order
var _grid_box: VBoxContainer
var _scroll: ScrollContainer
var _count: Label
var _status: Label
var _filter_btns := {}
var _tex_cache := {}
var _touch := -1
var _touch_from := Vector2.ZERO
var _touch_drag := false


func _ready() -> void:
	name = "StillViewer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := 30 if Settings.pc() else 14
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, side)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 14)
	add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var t := UiStyle.heading("STILLS VIEWER", 30 if Settings.pc() else 26, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	_count = UiStyle.text("", 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true)
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(_count)
	back_button = _btn("BACK", func() -> void:
		var open := get_tree().root.get_node_or_null("StillMarkerLayer/StillMarker")
		if open != null:
			(open as StillMarker).close()     # (Esc or the phone's back with a still open: that still closes first)
		else:
			back_pressed.emit())
	UiStyle.back(back_button)
	back_button.custom_minimum_size = Vector2(130, 46)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	if not DevTools.still_viewer():
		top.add_child(back_button)
		var off := UiStyle.text("The stills viewer is switched off in this build.", 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		off.name = "Off"
		v.add_child(off)
		return
	var ex := _btn("EXPORT ALL", func() -> void: export_all())
	ex.custom_minimum_size = Vector2(170, 46)
	ex.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(ex)
	top.add_child(back_button)
	var hint := UiStyle.text("For the designer only (removed at release). Open a still to mark what the painter got wrong: draw round it, pick the kind of problem and write what you want instead. EXPORT ALL gathers every report for Claude.", 14, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	v.add_child(fr)
	for it in FILTERS:
		var id: String = it[0]
		var b := _btn(String(it[1]), func() -> void: set_filter(id))
		b.custom_minimum_size = Vector2(130, 42)
		b.name = "Filter_" + id
		_filter_btns[id] = b
		fr.add_child(b)
	_status = UiStyle.text("", 13, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr.add_child(_status)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_grid_box = VBoxContainer.new()
	_grid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_box.add_theme_constant_override("separation", 6)
	_scroll.add_child(_grid_box)
	set_filter(filter)


func _btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func() -> void:
		if _touch_drag:
			return
		Sfx.play_any(["ui/click", "click"])
		cb.call())
	return b


static func passes(id: String, f: String) -> bool:
	match f:
		"marked":
			return StillReports.mark_count(id) > 0
		"unmarked":
			return StillReports.mark_count(id) == 0
		"reviewed":
			return StillReports.reviewed(id)
	return true


func set_filter(f: String) -> void:
	filter = f
	for k in _filter_btns:
		var b: Button = _filter_btns[k]
		if k == f:
			UiStyle.chosen(b)
		else:
			for st in ["normal", "hover", "pressed"]:
				b.remove_theme_stylebox_override(st)
	rebuild()


func rebuild() -> void:
	if _grid_box == null:
		return
	for c in _grid_box.get_children():
		c.queue_free()
	shown = []
	var all := StillGallery.all()
	var marked := 0
	var reviewed := 0
	for p in all:
		var id := StillReports.id_of(p)
		if StillReports.mark_count(id) > 0:
			marked += 1
		if StillReports.reviewed(id):
			reviewed += 1
		if passes(id, filter):
			shown.append(id)
	_count.text = Loc.t("%d stills · %d marked · %d reviewed") % [all.size(), marked, reviewed]
	var cell := Vector2(210, 140) if Settings.pc() else Vector2(180, 120)
	var group := ""
	var flow: HFlowContainer = null
	for id in shown:
		var g := StillReports.group_of(id)
		if g != group:
			group = g
			var h := UiStyle.text(g, 17, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT, true)
			h.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			_grid_box.add_child(h)
			flow = HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 8)
			flow.add_theme_constant_override("v_separation", 8)
			_grid_box.add_child(flow)
		flow.add_child(_cell(id, cell))
	if shown.is_empty():
		_grid_box.add_child(UiStyle.text("No still fits this filter.", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT))


func _cell(id: String, cell: Vector2) -> Button:
	var b := Button.new()
	b.name = "Still_" + id
	b.custom_minimum_size = cell + Vector2(0, 26)
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = StillReports.caption_of(id)
	var path := StillReports.path_of(id)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 4
	box.offset_top = 4
	box.offset_right = -4
	box.offset_bottom = -4
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var pane := Control.new()
	pane.custom_minimum_size = cell - Vector2(8, 8)
	pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pane)
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		if not _tex_cache.has(path):
			_tex_cache[path] = load(path)          # (not StillView: a look here never counts as "seen")
		tr.texture = _tex_cache[path]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pane.add_child(tr)
	var n := StillReports.mark_count(id)
	var rv := StillReports.reviewed(id)
	if n > 0 or rv:
		var tag := UiStyle.text(("%d ✎" % n if n > 0 else "") + ("  ✓" if rv else ""), 15, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER, true)
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var bgc := PanelContainer.new()
		bgc.add_theme_stylebox_override("panel", UiStyle.box(Color(0.55, 0.12, 0.08, 0.9) if n > 0 else Color(0.2, 0.42, 0.15, 0.9), UiStyle.TRIM, 1, 6, 4.0))
		bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bgc.add_child(tag)
		bgc.position = Vector2(4, 4)
		pane.add_child(bgc)
	var cap := UiStyle.text(id.to_upper(), 14, UiStyle.TRIM if n > 0 else UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	cap.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(cap)
	b.pressed.connect(func() -> void:
		if _touch_drag:
			return
		open_still(id))
	return b


## The marker over the viewer for still `id`; PREVIOUS / NEXT step through the stills shown now.
func open_still(id: String) -> StillMarker:
	var m := StillMarker.open(id, shown if shown.has(id) else [id], false)
	m.closed.connect(func() -> void:
		if is_instance_valid(self):
			rebuild())
	return m


func export_all() -> void:
	var r := StillReports.export_all()
	DisplayServer.clipboard_set(String(r["text"]))
	_status.text = Loc.t("%d reports exported to %s (the text of them all is copied too).") % [int(r["count"]), String(r["folder"])]
	if Settings.pc() and not OS.has_feature("web") and int(r["count"]) > 0:
		OS.shell_show_in_file_manager(String(r["folder"]))


## A finger dragged over the grid scrolls it (the project gives lists no touch scrolling of their own).
func _input(e: InputEvent) -> void:
	if _scroll == null or not is_visible_in_tree() or get_tree().root.has_node("StillMarkerLayer"):
		return
	if e is InputEventScreenTouch:
		if e.pressed and _touch == -1 and _scroll.get_global_rect().has_point(e.position):
			_touch = e.index
			_touch_from = e.position
			_touch_drag = false
		elif not e.pressed and e.index == _touch:
			_touch = -1
			if _touch_drag:
				get_viewport().set_input_as_handled()
				(func() -> void: _touch_drag = false).call_deferred()
	elif e is InputEventScreenDrag and e.index == _touch:
		if not _touch_drag and e.position.distance_to(_touch_from) < 14.0:
			return
		_touch_drag = true
		_scroll.scroll_vertical -= int(e.relative.y)
		get_viewport().set_input_as_handled()
