class_name UiStyle
## The look of every menu and the in-game HUD: warm dark panels with brass trim,
## Cinzel for headings and Alegreya Sans for text, and a colour accent per faction.

const BG := Color("#15120e")
const PANEL := Color(0.105, 0.09, 0.07, 0.92)
const PANEL_LIGHT := Color(0.16, 0.135, 0.105, 0.95)
const TRIM := Color("#c9a24a")
const TRIM_DIM := Color(0.79, 0.64, 0.29, 0.45)
const TEXT := Color("#f1e6c8")
const MUTED := Color(0.95, 0.9, 0.78, 0.6)
const GOOD := Color("#9fd36b")
const BAD := Color("#e8735a")
const ACCENT := {
	"crown": Color("#9a5bd0"),        # (the owner, 2026-11-04: the Crown is PURPLE, the Clockwork RED, the Brood GREEN)
	"brood": Color("#7fb446"),
	"clockwork": Color("#d9473a"),
}
const FACTION_TAG := {
	"crown": "Shot, shell and black powder",
	"brood": "Swarm, swamp and hunger",
	"clockwork": "Gears, steam and lightning",
}

static var _title: Font
static var _body: Font
static var _bold: Font


static func title_font() -> Font:
	if _title == null:
		var base: FontFile = load("res://assets/fonts/Cinzel.ttf")
		_with_symbols(base)
		_with_cyrillic(base)
		_with_cjk(base, false)
		var v := FontVariation.new()
		v.base_font = base
		v.variation_opentype = {"wght": 700}
		_title = v
	return _title


## The symbols our fonts lack (▸ ▾ ❚❚ ...) from a small DejaVu subset: the web build has no system fonts to fall back on,
## so without it they show as boxes there (the owner, 2026-11-13).
static func _with_symbols(f: Font) -> void:
	if f == null:
		return
	var sym: Font = load("res://assets/fonts/SymbolsFallback.ttf")
	if sym != null and not f.fallbacks.has(sym):
		var fb := f.fallbacks.duplicate()
		fb.append(sym)
		f.fallbacks = fb


## Cyrillic (Russian) behind the title font: Cinzel has none, Alegreya Sans (body, bold) has its own. Cormorant SC Bold
## cut down to the Cyrillic block (assets/fonts/CyrillicTitle-Bold.ttf, tools/make_cyrillic_font.py; lang-ru).
static func _with_cyrillic(f: Font) -> void:
	var path := "res://assets/fonts/CyrillicTitle-Bold.ttf"
	if f == null or not ResourceLoader.exists(path):
		return
	var cyr: Font = load(path)
	if cyr != null and not f.fallbacks.has(cyr):
		var fb := f.fallbacks.duplicate()
		fb.append(cyr)
		f.fallbacks = fb


## Chinese, Japanese and Korean characters: Noto Sans CJK SC cut down to the characters the translations use
## (assets/fonts/CJKFallback-*.otf, made by tools/make_cjk_font.py: rerun it when the translations change), after the
## symbols. Every game font is one of these three, so the CJK text shows everywhere (more-languages, 0.38.350).
## LOCAL FORMS (lang-ja, 0.38.352): while a language with its own glyph forms is on (Japanese: 直 骨 角 ...), its file
## assets/fonts/CJKFallback-<code>-<Weight>.otf (only the characters drawn differently from Chinese) goes in front of
## the SC one; set_cjk_lang (called by Loc.set_lang) swaps it when the language changes.
static var _cjk_lang := ""
static var _cjk_fonts: Array = []          # [font, bold] of every font given the CJK fallback
static var _cjk_loaded := {}               # path -> Font (the CJK fallback files loaded so far)


static func _cjk_file(path: String) -> Font:
	if not _cjk_loaded.has(path):
		_cjk_loaded[path] = load(path) if ResourceLoader.exists(path) else null
	return _cjk_loaded[path]


static func _cjk_chain(bold: bool) -> Array:
	var w := "Bold" if bold else "Regular"
	var out := []
	if _cjk_lang != "":
		var loc := _cjk_file("res://assets/fonts/CJKFallback-%s-%s.otf" % [_cjk_lang, w])
		if loc != null:
			out.append(loc)
	var sc := _cjk_file("res://assets/fonts/CJKFallback-%s.otf" % w)
	if sc != null:
		out.append(sc)
	return out


static func _with_cjk(f: Font, bold: bool) -> void:
	if f == null:
		return
	_cjk_fonts.append([f, bold])
	_apply_cjk(f, bold)


static func _apply_cjk(f: Font, bold: bool) -> void:
	var fb: Array[Font] = []
	for x: Font in f.fallbacks:
		if not _cjk_loaded.values().has(x):
			fb.append(x)
	fb.append_array(_cjk_chain(bold))
	if fb != f.fallbacks:
		f.fallbacks = fb
	_with_kr(f, bold)


## Korean Hangul (lang-ko): Noto Sans CJK KR cut down to the Hangul the Korean texts use
## (assets/fonts/CJKFallbackKR-*.otf, made by tools/make_cjk_font.py), behind the SC fallback (which has no Hangul).
static func _with_kr(f: Font, bold: bool) -> void:
	var path := "res://assets/fonts/CJKFallbackKR-%s.otf" % ("Bold" if bold else "Regular")
	if f == null or not ResourceLoader.exists(path):
		return
	var kr: Font = load(path)
	if kr != null and not f.fallbacks.has(kr):
		var fb := f.fallbacks.duplicate()
		fb.append(kr)
		f.fallbacks = fb


## The language whose own CJK glyph forms come first ("" or a language without a local-forms file: Chinese forms).
static func set_cjk_lang(code: String) -> void:
	if code == _cjk_lang:
		return
	_cjk_lang = code
	for e: Array in _cjk_fonts:
		_apply_cjk(e[0], e[1])


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/AlegreyaSans-Medium.ttf")
		_with_symbols(_body)
		_with_cjk(_body, false)
	return _body


static func bold_font() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
		_with_symbols(_bold)
		_with_cjk(_bold, true)
	return _bold


static func accent(faction: String) -> Color:
	return ACCENT.get(faction, TRIM)


## Make the body font the default everywhere (HUD text is drawn with the fallback font).
static func install() -> void:
	ThemeDB.fallback_font = body_font()
	TextScale.install()          # (TEXT SIZE: ui-access-phone)


static func box(bg: Color, border := TRIM_DIM, bw := 2, radius := 10, margin := 14.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin * 0.5
	sb.content_margin_bottom = margin * 0.5
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	return sb


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 22
	t.set_stylebox("normal", "Button", box(Color(0.17, 0.14, 0.105), TRIM_DIM))
	t.set_stylebox("hover", "Button", box(Color(0.23, 0.19, 0.13), TRIM))
	t.set_stylebox("pressed", "Button", box(Color(0.33, 0.26, 0.14), TRIM, 3))
	t.set_stylebox("hover_pressed", "Button", box(Color(0.36, 0.28, 0.15), TRIM, 3))
	t.set_stylebox("disabled", "Button", box(Color(0.11, 0.1, 0.085, 0.8), Color(1, 1, 1, 0.08)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", bold_font())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.8))
	t.set_color("font_pressed_color", "Button", Color(1, 0.93, 0.7))
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, TRIM_DIM, 2, 14, 22.0))
	t.set_stylebox("panel", "Panel", box(PANEL, TRIM_DIM, 2, 14))
	# the scroll bar of a list too long for its box (the owner 2026-11-28, the hub's GO TO list: a bar to slide): a
	# groove with a rim and a trim-coloured grip, wide enough to see and to take with a finger; it shows only when the
	# list is longer than the box
	var grab := StyleBoxFlat.new()
	grab.bg_color = TRIM_DIM.lightened(0.15)
	grab.set_corner_radius_all(5)
	grab.content_margin_left = 5
	grab.content_margin_right = 5
	var grab_h: StyleBoxFlat = grab.duplicate()
	grab_h.bg_color = TRIM
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab_h)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab_h)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.06, 0.05, 0.04, 0.8)
	track.border_color = Color(TRIM_DIM, 0.6)
	track.set_border_width_all(1)
	track.set_corner_radius_all(5)
	track.content_margin_left = 6
	track.content_margin_right = 6
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("scroll_focus", "VScrollBar", track)
	# the sliders' track (playtest 2026-11-21): the engine's own track is a dark line that vanished on the dark panels,
	# so a bar showed only its filled part (the music player's seek bar looked a few pixels long, a muted volume like
	# nothing at all); a groove with a rim, the filled part in the trim colour
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.06, 0.05, 0.04)
	groove.border_color = TRIM_DIM
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(4)
	groove.content_margin_top = 3
	groove.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", groove)
	var fill := StyleBoxFlat.new()
	fill.bg_color = TRIM_DIM.lightened(0.15)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = TRIM
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_hi)
	return t


## A heading in Cinzel with a soft drop shadow.
static func heading(text: String, size: int, col := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_outline_size", 6)
	return l


static func text(t: String, size: int, col := TEXT, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	if bold:
		l.add_theme_font_override("font", bold_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


## A big call-to-action button tinted with an accent colour.
static func primary(b: Button, col := Color("#3f7d3a")) -> void:
	b.add_theme_stylebox_override("normal", box(col.darkened(0.15), TRIM, 2))
	b.add_theme_stylebox_override("hover", box(col.lightened(0.05), Color(1, 0.88, 0.55), 3))
	b.add_theme_stylebox_override("pressed", box(col.darkened(0.3), Color(1, 0.88, 0.55), 3))
	b.add_theme_font_override("font", title_font())


## A BACK button (the owner 2026-11-28: "always make the back keys in all menus red so its easy to spot"): a deep red
## fill with a red rim, so the way out is found at a glance on every page. Main._button gives it to every "BACK" /
## "BACK TO ..." button by itself.
const BACK_RED := Color("#8e2a22")


static func back(b: Button) -> void:
	b.add_theme_stylebox_override("normal", box(BACK_RED.darkened(0.25), BACK_RED.lightened(0.25), 2))
	b.add_theme_stylebox_override("hover", box(BACK_RED, Color(1, 0.62, 0.5), 3))
	b.add_theme_stylebox_override("pressed", box(BACK_RED.darkened(0.4), Color(1, 0.62, 0.5), 3))
	b.add_theme_stylebox_override("hover_pressed", box(BACK_RED.darkened(0.3), Color(1, 0.62, 0.5), 3))
	b.add_theme_color_override("font_color", Color(1, 0.93, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))


## A drawn BACK button (the match menu's BACK TO THE MATCH): the same red.
static func draw_back_button(ci: CanvasItem, r: Rect2, hover := false, alpha := 1.0) -> void:
	var bg := BACK_RED if hover else BACK_RED.darkened(0.25)
	bg.a = 0.95 * alpha
	cached_box(bg, Color(1, 0.62, 0.5) if hover else BACK_RED.lightened(0.25), 2, 7, 2).draw(ci.get_canvas_item(), r)


## A button that destroys something (DELETE a campaign: campaign-slots): a dark fill, a red rim and red words, apart from
## the red BACK's filled red so a way out is never mistaken for a way to lose something.
static func danger(b: Button) -> void:
	b.add_theme_stylebox_override("normal", box(Color(0.14, 0.06, 0.05), BAD, 2))
	b.add_theme_stylebox_override("hover", box(Color(0.3, 0.09, 0.07), Color(1, 0.62, 0.5), 3))
	b.add_theme_stylebox_override("pressed", box(Color(0.4, 0.1, 0.08), Color(1, 0.62, 0.5), 3))
	b.add_theme_color_override("font_color", BAD)
	b.add_theme_color_override("font_hover_color", Color(1, 0.8, 0.72))


## Mark a toggle/choice button as the chosen one.
static func chosen(b: Button, col := TRIM) -> void:
	var sb := box(Color(0.3, 0.24, 0.13), col, 3)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb)


# ------------------------------------------------------------------ drawing (HUD)

static var _boxes := {}


## The same style box every frame instead of a new one (the HUD draws dozens a frame).
static func cached_box(bg: Color, border: Color, bw: int, radius: int, shadow: int) -> StyleBoxFlat:
	var key := [bg, border, bw, radius, shadow]      # (no text to format: the HUD asks for dozens)
	if not _boxes.has(key):
		var sb := box(bg, border, bw, radius, 0.0)
		sb.shadow_size = shadow
		_boxes[key] = sb
	return _boxes[key]


## A rounded panel with brass trim, drawn on any CanvasItem.
static func draw_panel(ci: CanvasItem, r: Rect2, accent_col := Color(0, 0, 0, 0), alpha := 0.88) -> void:
	cached_box(Color(PANEL.r, PANEL.g, PANEL.b, alpha), TRIM_DIM, 2, 9, 6).draw(ci.get_canvas_item(), r)
	if accent_col.a > 0.0:
		ci.draw_rect(Rect2(r.position + Vector2(10, 2), Vector2(r.size.x - 20, 2)), Color(accent_col.r, accent_col.g, accent_col.b, 0.8))


## A small button face: hover/pressed/disabled looks.
static func draw_button(ci: CanvasItem, r: Rect2, hover := false, on := false, enabled := true, alpha := 1.0) -> void:
	var bg := Color(0.17, 0.14, 0.105, 0.95)
	var bd := TRIM_DIM
	if not enabled:
		bg = Color(0.1, 0.09, 0.08, 0.85)
		bd = Color(1, 1, 1, 0.08)
	elif on:
		bg = Color(0.33, 0.26, 0.14, 0.95)
		bd = TRIM
	elif hover:
		bg = Color(0.23, 0.19, 0.13, 0.95)
		bd = TRIM
	bg.a *= alpha
	cached_box(bg, bd, 2, 7, 2).draw(ci.get_canvas_item(), r)

## A slider a finger can move: the project doesn't turn touches into mouse events (see touch_text), and a Slider
## reads only the mouse, so on a phone no slider moved: the volumes, the opacities, the music player's bar, the
## replay's timeline (playtest 2026-11-21). A touch puts the value where the finger is and a drag follows it, with
## the slider's own drag_started / drag_ended (the replay seeks on the release).
static func touch_slider(sl: Slider) -> void:
	sl.gui_input.connect(func(ev: InputEvent) -> void:
		var x := 0.0
		if ev is InputEventScreenTouch:
			x = (ev as InputEventScreenTouch).position.x
		elif ev is InputEventScreenDrag:
			x = (ev as InputEventScreenDrag).position.x
		else:
			return
		if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			sl.drag_started.emit()
		sl.value = lerpf(sl.min_value, sl.max_value, clampf(x / maxf(1.0, sl.size.x), 0.0, 1.0))
		if ev is InputEventScreenTouch and not (ev as InputEventScreenTouch).pressed:
			sl.drag_ended.emit(true)
		sl.accept_event())


## A text box a phone can type into. The project doesn't turn touches into mouse clicks (the game reads
## touches itself), so a LineEdit never takes focus from a tap on its own, and the web build has no virtual
## keyboard: a tap grabs the focus and opens the phone's keyboard (Android), or, in a phone's browser, the
## browser's own text prompt (`title` is its question). With a mouse (emulated touches too) it is a normal box.
static func touch_text(le: LineEdit, title := "") -> void:
	if le.has_meta("_touch_text"):
		return
	le.set_meta("_touch_text", true)
	le.focus_mode = Control.FOCUS_ALL
	le.mouse_filter = Control.MOUSE_FILTER_STOP
	le.virtual_keyboard_enabled = true
	le.gui_input.connect(func(ev: InputEvent) -> void:
		var tap := (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed)
		if not tap:
			return
		le.grab_focus()
		if OS.has_feature("web") and not Settings.pc():     # (a desktop browser types into the box as usual)
			var asked = JavaScriptBridge.eval("(function(){var r=window.prompt(%s,%s);return r===null?'__cancel__':String(r);})()" % [JSON.stringify(Loc.t(title) if title != "" else ""), JSON.stringify(le.text)], true)
			if typeof(asked) == TYPE_STRING and String(asked) != "__cancel__":
				var t := String(asked)
				if le.max_length > 0:
					t = t.substr(0, le.max_length)
				le.text = t
				le.caret_column = t.length()
				le.text_changed.emit(t)
				le.text_submitted.emit(t)        # the prompt's OK is the box's Enter (boxes that act on Enter)
		elif DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_show(le.text, le.get_global_rect(), DisplayServer.KEYBOARD_TYPE_DEFAULT, le.max_length if le.max_length > 0 else -1))
