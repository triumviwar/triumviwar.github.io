class_name PerfMode
## SPEED OR LOOKS (perf-phone, docs/perf_phone.md; the owner 2026-12-04, his Samsung Galaxy A15 5G: "It is on the phone, is it
## possible to get the frames better?"). One switch for the things that cost a phone's processor or graphics chip and don't
## change the game: how often the HUD and the spectator's panels are drawn again, how often the gear rings on the ground are
## redrawn, the gold expansion marks of other sides while watching, the powder smoke's default. The game itself (the units,
## the computers, the fights) plays out exactly the same either way: only the pictures are drawn less often.
##   Settings > DISPLAY > SPEED OR LOOKS: AUTO (SPEED on a phone or tablet, LOOKS on a computer), SPEED, LOOKS.
##   Tools: `-- perfmode:speed` / `perfmode:looks` (tools/perf_bench.gd, tools/qa_match.gd).
## Settings.phone_hw() says what the hardware is; Settings.device (pc()) is only the CONTROLS picked on the device page.

static var _force := ""
static var _forced_read := false


static func _forced() -> String:
	if not _forced_read:
		_forced_read = true
		for a in OS.get_cmdline_user_args():
			if a == "perfmode:speed":
				_force = "speed"
			elif a == "perfmode:looks":
				_force = "looks"
	return _force


## SPEED is on (the phone's default).
static func speed() -> bool:
	var f := _forced()
	if f != "":
		return f == "speed"
	if Settings.perf_mode != "":
		return Settings.perf_mode == "speed"
	return Settings.phone_hw()


## For the match log's Device line.
static func text() -> String:
	var how := "SPEED" if speed() else "LOOKS"
	if _forced() == "" and Settings.perf_mode == "":
		how += " (auto)"
	return how + (" · render " + ("reduced" if reduced_render() else "full"))


## In SPEED, the HUD looks at what it shows this often in a big game (LOOKS: hud.gd's own 0.05 / 0.1 s).
const HUD_LOOK_BIG := 0.2
## In SPEED, the layers that change all the time (the top bar's numbers, the spectator's three panels, the groups) are drawn
## again at most this often (a click, a touch or the mouse over them still redraws at once).
const HUD_SLOW_LAYERS := {"top": 0.5, "spec prod": 0.5, "spec army": 0.5, "spec story": 0.4, "groups": 0.5}
## In SPEED, the gear rings on the ground are drawn again every this many game ticks (LOOKS: every tick, 30 a second).
const GEAR_REDRAW_TICKS := 2


## RENDER RESOLUTION (Settings.render_scale): REDUCED draws the whole picture at the game's own size (1280 x 720, widened
## to the screen's shape) and stretches it to the screen, instead of at every pixel of the screen (a Galaxy A15's 2340 x
## 1080: about 45% of the pixels). For a weak graphics chip; text and lines come out a little softer. Not chosen: FULL.
static func reduced_render() -> bool:
	return Settings.render_scale == 60


static func apply_render(tree: SceneTree) -> void:
	if tree == null or tree.root == null or DisplayServer.get_name() == "headless":
		return
	var root := tree.root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if reduced_render() else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
