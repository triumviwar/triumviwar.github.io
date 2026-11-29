class_name StillReportIcon
extends Button
## THE PLAYER'S REPORT (job still-review, docs/still_review.md): a small flag at the top right of a campaign still
## (a mission's opening and ending, a line's still in the dialogue box, a briefing, a debrief, a hub painting). A press
## stops the show (the lines wait; a match played alone pauses) and opens the STILL MARKER for that one still; closing
## it lets the show go on. Settings > DISPLAY > SHOW PICTURE REPORT BUTTON hides it. Nothing is sent by itself.
## StillView puts it on every real still picture (campaign/stills/), never on a placeholder.

## Picture tools (tools/shot_*.gd, tests) run with --script: they get no icon unless they ask for it (show_in_shots).
static var show_in_shots := false

var still_path := ""
var _view: Control = null


static func allowed() -> bool:
	if not Settings.still_report_btn:
		return false
	return show_in_shots or not _scripted()


static func _scripted() -> bool:
	var a := OS.get_cmdline_args()
	return a.has("--script") or a.has("-s")


## The icon on `view` (a StillView) for the still at `path`; null when not allowed.
static func attach(view: Control, path: String) -> StillReportIcon:
	if not allowed() or not path.begins_with(StillGallery.DIR + "/"):
		return null
	var b := StillReportIcon.new()
	b.still_path = path
	b._view = view
	b.name = "StillReportIcon"
	view.add_child(b)
	return b


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := 30.0 if Settings.pc() else 42.0
	custom_minimum_size = Vector2(s, s)
	size = Vector2(s, s)
	tooltip_text = Loc.t("Report a problem in this picture")
	flat = true
	modulate.a = 0.55
	mouse_entered.connect(func() -> void: modulate.a = 1.0)
	mouse_exited.connect(func() -> void: modulate.a = 0.55)
	pressed.connect(open_report)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed and not Settings.pc():
			open_report()          # (a phone: the project turns no touch into a click)
			accept_event())


func _process(_d: float) -> void:
	if _view == null or not is_instance_valid(_view):
		return
	var pr: Rect2 = _view.picture_rect() if _view.has_method("picture_rect") else Rect2(Vector2.ZERO, _view.size)
	var gt := _view.get_global_transform_with_canvas()
	var vis := Rect2(gt * pr.position, pr.size * gt.get_scale())
	vis = vis.intersection(get_viewport_rect())
	var m := 8.0
	var p := Vector2(vis.end.x - size.x - m, vis.position.y + m)
	position = gt.affine_inverse() * p
	visible = vis.size.x > size.x * 3.0 and vis.size.y > size.y * 3.0


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := r.get_center()
	draw_circle(c, r.size.x * 0.5, Color(0.08, 0.06, 0.04, 0.82))
	draw_arc(c, r.size.x * 0.5 - 1.0, 0, TAU, 32, UiStyle.TRIM, 1.5, true)
	# a little flag on its pole: "something to report here"
	var k := r.size.x / 30.0
	var x := c.x - 5.0 * k
	draw_line(Vector2(x, c.y - 9 * k), Vector2(x, c.y + 9 * k), UiStyle.TEXT, 2.0 * k)
	draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - 9 * k), Vector2(x + 12 * k, c.y - 5.5 * k),
		Vector2(x, c.y - 1.5 * k)]), Color("#e8735a"))


var _pause_tree := false
var _show: Node = null
var _show_auto := false


## Stops what is going on, opens the marker for this still only, and lets it go on again when the marker closes.
func open_report() -> StillMarker:
	if get_tree().root.has_node("StillMarkerLayer"):
		return null
	_show = null
	var n: Node = _view
	var game: Object = null
	while n != null:
		if n is StillShow:
			_show = n
		if game == null and "game" in n and n.get("game") is Game:
			game = n.get("game")
		n = n.get_parent()
	if _show:
		_show_auto = (_show as StillShow).auto
		(_show as StillShow).auto = false
	var online := game != null and (game as Game).net != null
	_pause_tree = not online and not get_tree().paused
	if _pause_tree:
		get_tree().paused = true
	var m := StillMarker.open(still_path, [], true)
	var show := _show
	var was_auto := _show_auto
	var unpause := _pause_tree
	var tree := get_tree()
	m.closed.connect(func() -> void:          # (locals only: the icon may be gone when the marker closes)
		if show != null and is_instance_valid(show):
			(show as StillShow).auto = was_auto
		if unpause:
			tree.paused = false)
	return m
