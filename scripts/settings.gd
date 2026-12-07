class_name Settings
## Player settings kept in user://settings.cfg: which device the game is played on
## ("pc" or "mobile"; "" = not asked yet) and, on mobile, what a one-finger drag does.

const PATH := "user://settings.cfg"

static var device := ""
static var drag_mode := "box"        # mobile: "box" = drag selects, "pan" = drag moves the view
static var fullscreen := true         # web on a phone: play full screen (Esc no longer leaves it in Chrome/Edge)
static var window_full := false       # computer: FULL SCREEN (Settings > DISPLAY, F11, Alt+Enter): the window fills the screen (apply_window)
static var ui_size := 0               # 0 = automatic, else a percentage (100-200)
static var grid_keys := false         # computer: command card keys by position (QWER / ASDF / ZXCV) instead of by name
static var tooltips := true           # hover tooltips (computer) and the "?" help button (phone)
static var build_grid := true         # show the planning grid while placing a building
## WHEN THE GAME IS BUSY (perf-late-game, docs/perf_late_game.md): true = SLOW DOWN (a frame runs at most a couple of the
## game's ticks: when a big late game is more than the computer can work out in real time, the game goes a little slower
## and the picture stays smooth); false = KEEP UP (the engine's own rule: up to 8 ticks in one frame, so the clock keeps
## pace but the picture comes in jerks of a quarter second or more: the owner's 4 fps at 12:00 on Frostfang).
static var busy_slow := true
## (tools: -1 = by the setting; -2 = by the setting's rule, headless too; 0 = the engine's 8; N = at most N ticks a frame,
## headless too: tools/perf_bench.gd cap:N, cap:auto)
static var steps_cap_force := -1
static var show_apm := true           # SHOW APM: the APM counter beside the match clock (ui-hud-pass; the end screen keeps it)
static var area_marks := true         # area attacks lay their shape on the ground where they strike (GroundMarks)
## SPEED OR LOOKS (perf-phone, docs/perf_phone.md, PerfMode): "" = by the device (SPEED on a phone or tablet, LOOKS on a
## computer), "speed", "looks". RENDER SCALE: 100 = the screen's own pixels; 75 / 60 = the world and the HUD drawn smaller and
## stretched (less for a weak graphics chip to fill; a little softer). 0 = not chosen (100 everywhere).
static var perf_mode := ""
static var render_scale := 0
static var powder_smoke := -1         # black powder smoke (PowderSmoke): -1 = not chosen (THICK for now), 0 off, 1 light, 2 full, 3 thick
## AUDIO MIX (job audio-study, docs/audio_study.md): 1 = the study's mix (the missing voice levels, the softened
## harshest sounds, a limiter on the sound bus, the fight hushed under campaign dialogue, the announcer never cut by its
## next line, alerts kept under a crowded fight); 0 = the game as it sounded before, to compare (Sfx.new_mix).
static var audio_mix := 1
static var expansion_spots := true    # the best expansion spots tinted on the ground (ExpansionSpots; Crown and Clockwork)
static var rootmaw_spots := true      # the best Rootmaw spots on a Brood player's swamp (RootmawSpots, brood-rootmaw-spots)
static var health_bars := 0           # BARS: 0 = ONLY WHEN NOT FULL (the default: health when hurt, charge and powder when not full), 1 = ALWAYS (every bar)
static var band_marks := 1            # BAND BUFF MARKS: 0 ALWAYS, 1 SELECTED (selected units, the one under the cursor, everyone in a ring during a solo), 2 OFF (MarchingBand.draw_marks)
static var charge_bars := true        # SHOW CHARGE BARS: a thin charge bar over own Clockwork units not fully wound (Unit._draw_unit)
static var gear_turn := true          # TURNING GEARS (experiment, on for now): a Clockwork ring's band carries units round (GearTurn); from the next match
static var mini_alpha := 0.6          # how solid the minimap is drawn (0.2 to 1)
const OVERLAY_DEFAULT := 0.6
static var still_report_btn := true   # SHOW PICTURE REPORT BUTTON (still-review): the flag on a campaign still (StillReportIcon)
static var menu_last := {}     # the main menu's green button: per group, the last button pressed there (owner 2026-12-06)
static var menu_picture := ""   # MAIN MENU PICTURE (StillGallery): "" the battle painting, "random", or a seen still
static var overlay_alpha := OVERLAY_DEFAULT   # OVERLAY OPACITY (docs/overlay_alpha.md): how solid the bars, chevrons and marks over units and buildings are (0.3 to 1; selected and hovered: full)
static var relay_url := "wss://pocketrts-relay.salgarellius-rts.workers.dev"   # online: the relay (tools/relay/README.md)
## RANKED: the ladder the release build signs in to. AT RELEASE put the real address here (docs/ranked_ladder.md,
## "Once Steam confirms"), e.g. "https://ladder.triumviwar.com"; "" = not set up (the RANKED page asks for one).
const LADDER_DEFAULT := ""
static var ladder_url := LADDER_DEFAULT  # RANKED: the ladder service (tools/ladder/ladder.mjs) (docs/online_ranked.md)
static var ranked_region := "auto"      # RANKED: the region queued in ("auto": the one with the lowest ping)
static var ranked_wide := true          # RANKED: after 30 s, also meet players of other regions
static var ranked_dev_id := ""        # RANKED with the DEV sign-in (a test server only): a made-up SteamID64, kept
static var ranked_faction := "random" # RANKED: the faction last queued with
static var language := "en"           # "en", "pt" or "es" (Loc)
static var cw_lab := false            # the Clockwork roster prototype in every Clockwork match (docs/clockwork_units_prototype.md)
static var replays_keep := 30         # replays kept (the newest; KEEP ones are never deleted)
static var replay_rec := ""           # REPLAY RECORDING: "mixed", "full", "light", "off"; "" = not chosen (replay_mode: LIGHT on a phone, FULL elsewhere)
static var narrator := true           # SPECTATOR NARRATOR: the AI STORY read out loud while watching computers (Narrator; N mutes)
static var narrator_volume := 80      # NARRATOR VOLUME (0-100, the system voice's own volume)
static var narrator_rate := 1.1       # NARRATOR SPEED (0.5-2: 1 is the voice's normal pace)
# ACCESSIBILITY (job ui-access-phone, docs/ui_access_phone.md)
static var cb_mode := 0               # COLOUR-BLIND HELP: 0 off, 1 red-green, 2 blue-yellow (ColourAccess)
static var text_size := 100           # TEXT SIZE: menus and the HUD's words, a percentage (TEXT_MIN-TEXT_MAX; TextScale)
const TEXT_MIN := 90
const TEXT_MAX := 150
static var test_dpi := 0.0            # (picture tools: a phone's screen density on a computer; 0 = ask the system; Hud._mm)
static var _loaded := false


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		# (every value read through a type check: a hand-edited or damaged file with a number where a word belongs
		# stopped load_all with a SCRIPT ERROR half way, playtest 2026-11-21; a wrong value is dropped for the default)
		device = _str(cfg, "input", "device", "")
		if not device in ["", "pc", "mobile"]:
			device = ""                # (asked again on the device page)
		drag_mode = _str(cfg, "input", "drag_mode", "box")
		if not drag_mode in ["box", "pan"]:
			drag_mode = "box"
		ui_size = _int(cfg, "input", "ui_size", 0)
		if ui_size != 0:
			ui_size = clampi(ui_size, 100, 200)
		fullscreen = _bool(cfg, "input", "fullscreen", true)
		window_full = _bool(cfg, "display", "fullscreen", false)
		grid_keys = _bool(cfg, "input", "grid_keys", false)
		tooltips = _bool(cfg, "input", "tooltips", true)
		build_grid = _bool(cfg, "input", "build_grid", true)
		show_apm = _bool(cfg, "ui", "show_apm", true)
		busy_slow = _bool(cfg, "game", "busy_slow", true)
		area_marks = _bool(cfg, "ui", "area_marks", true)
		powder_smoke = clampi(_int(cfg, "ui", "powder_smoke", -1), -1, 3)
		perf_mode = _str(cfg, "ui", "perf_mode", "")
		if not perf_mode in ["", "speed", "looks"]:
			perf_mode = ""
		render_scale = _int(cfg, "ui", "render_scale", 0)
		if not render_scale in [0, 100, 75, 60]:
			render_scale = 0
		expansion_spots = _bool(cfg, "ui", "expansion_spots", true)
		audio_mix = clampi(int(_float(cfg, "ui", "audio_mix", 1.0)), 0, 1)
		rootmaw_spots = _bool(cfg, "ui", "rootmaw_spots", true)
		charge_bars = _bool(cfg, "ui", "charge_bars", true)
		health_bars = clampi(_int(cfg, "ui", "health_bars", 0), 0, 1)
		band_marks = clampi(_int(cfg, "ui", "band_marks", 1), 0, 2)
		gear_turn = _bool(cfg, "ui", "gear_turn", true)
		mini_alpha = clampf(_float(cfg, "input", "mini_alpha", 0.6), 0.2, 1.0)
		overlay_alpha = clampf(_float(cfg, "ui", "overlay_alpha", OVERLAY_DEFAULT), 0.3, 1.0)
		menu_picture = _str(cfg, "ui", "menu_picture", "")
		var ml = cfg.get_value("ui", "menu_last", {})
		menu_last = ml if ml is Dictionary else {}
		still_report_btn = _bool(cfg, "ui", "still_report_btn", true)
		relay_url = _str(cfg, "online", "relay_url", relay_url)
		if relay_url.contains("YOURNAME") or relay_url.strip_edges() == "":
			relay_url = "wss://pocketrts-relay.salgarellius-rts.workers.dev"     # (an old placeholder saved earlier)
		ladder_url = _str(cfg, "online", "ladder_url", ladder_url)
		if ladder_url.strip_edges() == "":
			ladder_url = LADDER_DEFAULT        # (an empty address saved by an older build: the release's own)
		ranked_region = _str(cfg, "online", "ranked_region", "auto")
		ranked_wide = bool(cfg.get_value("online", "ranked_wide", true))
		ranked_dev_id = _str(cfg, "online", "ranked_dev_id", "")
		ranked_faction = _str(cfg, "online", "ranked_faction", "random")
		language = _str(cfg, "ui", "language", "en")
		if not Loc.LANGS.has(language):
			language = "en"
		cw_lab = false        # (the CLOCKWORK LAB switch is gone from Settings, owner 2026-11-15: a saved "on" is ignored; tools may still set it)
		replays_keep = clampi(_int(cfg, "ui", "replays_keep", 30), 5, 200)
		replay_rec = _str(cfg, "ui", "replay_rec", "")
		if not REPLAY_MODES.has(replay_rec):
			replay_rec = ""
		narrator = _bool(cfg, "ui", "narrator", true)
		narrator_volume = clampi(_int(cfg, "ui", "narrator_volume", 80), 0, 100)
		narrator_rate = clampf(_float(cfg, "ui", "narrator_rate", 1.1), 0.5, 2.0)
		cb_mode = clampi(_int(cfg, "access", "cb_mode", 0), 0, 2)
		text_size = clampi(_int(cfg, "access", "text_size", 100), TEXT_MIN, TEXT_MAX)
	Loc.set_lang(language)
	apply()


## A value from the file if it has the right type, else the default (a damaged or hand-edited settings.cfg).
static func _str(cfg: ConfigFile, sec: String, k: String, def: String) -> String:
	var v: Variant = cfg.get_value(sec, k, def)
	return v if v is String else def


static func _bool(cfg: ConfigFile, sec: String, k: String, def: bool) -> bool:
	var v: Variant = cfg.get_value(sec, k, def)
	return v if v is bool else def


static func _int(cfg: ConfigFile, sec: String, k: String, def: int) -> int:
	var v: Variant = cfg.get_value(sec, k, def)
	return int(v) if (v is int or v is float) else def


static func _float(cfg: ConfigFile, sec: String, k: String, def: float) -> float:
	var v: Variant = cfg.get_value(sec, k, def)
	return float(v) if (v is int or v is float) else def


static func save_all() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)          # keep the other sections (audio)
	cfg.set_value("input", "device", device)
	cfg.set_value("input", "drag_mode", drag_mode)
	cfg.set_value("input", "ui_size", ui_size)
	cfg.set_value("input", "fullscreen", fullscreen)
	cfg.set_value("display", "fullscreen", window_full)
	cfg.set_value("input", "grid_keys", grid_keys)
	cfg.set_value("input", "tooltips", tooltips)
	cfg.set_value("input", "build_grid", build_grid)
	cfg.set_value("ui", "show_apm", show_apm)
	cfg.set_value("game", "busy_slow", busy_slow)
	cfg.set_value("ui", "area_marks", area_marks)
	cfg.set_value("ui", "powder_smoke", powder_smoke)
	cfg.set_value("ui", "perf_mode", perf_mode)
	cfg.set_value("ui", "render_scale", render_scale)
	cfg.set_value("ui", "expansion_spots", expansion_spots)
	cfg.set_value("ui", "audio_mix", audio_mix)
	cfg.set_value("ui", "rootmaw_spots", rootmaw_spots)
	cfg.set_value("ui", "charge_bars", charge_bars)
	cfg.set_value("ui", "health_bars", health_bars)
	cfg.set_value("ui", "band_marks", band_marks)
	cfg.set_value("ui", "gear_turn", gear_turn)
	cfg.set_value("input", "mini_alpha", mini_alpha)
	cfg.set_value("ui", "overlay_alpha", overlay_alpha)
	cfg.set_value("ui", "menu_picture", menu_picture)
	cfg.set_value("ui", "menu_last", menu_last)
	cfg.set_value("ui", "still_report_btn", still_report_btn)
	cfg.set_value("online", "relay_url", relay_url)
	cfg.set_value("online", "ladder_url", ladder_url)
	cfg.set_value("online", "ranked_region", ranked_region)
	cfg.set_value("online", "ranked_wide", ranked_wide)
	cfg.set_value("online", "ranked_dev_id", ranked_dev_id)
	cfg.set_value("online", "ranked_faction", ranked_faction)
	cfg.set_value("ui", "language", language)
	cfg.set_value("ui", "cw_lab", cw_lab)
	cfg.set_value("ui", "replays_keep", replays_keep)
	cfg.set_value("ui", "replay_rec", replay_rec)
	cfg.set_value("ui", "narrator", narrator)
	cfg.set_value("ui", "narrator_volume", narrator_volume)
	cfg.set_value("ui", "narrator_rate", narrator_rate)
	cfg.set_value("access", "cb_mode", cb_mode)
	cfg.set_value("access", "text_size", text_size)
	cfg.save(PATH)


static func set_device(d: String) -> void:
	device = d
	apply()
	save_all()


## How big the in-game interface is drawn: phones get it 50% bigger unless set otherwise.
static func ui_scale_now() -> float:
	if ui_size > 0:
		return ui_size / 100.0
	return 1.0 if pc() else 1.5


## A PHONE HELD SIDEWAYS on a short wide screen (844 x 390, 780 x 360, 915 x 412: twice as wide as tall, or nearly):
## the HUD, the objectives and the dialogue box are drawn smaller there (player-comforts: "they cover nearly half the
## screen"). `vs`: the screen's size (any units: only its shape counts). An INTERFACE SIZE chosen in Settings wins.
const COMPACT_ASPECT := 1.85
const COMPACT_SCALE := 1.3          # the HUD's scale there (1.5 on other phones)
static func compact_phone(vs: Vector2) -> bool:
	return not pc() and vs.y > 0.0 and vs.x >= vs.y * COMPACT_ASPECT


## The HUD's scale for this screen: ui_scale_now, but smaller on a phone held sideways (compact_phone) unless the
## player chose a size.
static func hud_scale_for(vs: Vector2) -> float:
	if ui_size == 0 and compact_phone(vs):
		return COMPACT_SCALE
	return ui_scale_now()


## The powder smoke drawn now: as the player set it, or, never chosen, THICK on every platform
## (the owner's experiment, 2026-10-27: the smoke over everything, "a bit annoying"; before it:
## full on a computer, light on a phone or in a browser).
const POWDER_SMOKE_DEFAULT := 3
static func powder_smoke_level() -> int:
	if powder_smoke >= 0:
		return powder_smoke
	return 1 if PerfMode.speed() else POWDER_SMOKE_DEFAULT      # (SPEED, a phone's default: LIGHT; perf-phone)


## REPLAY RECORDING (docs/replays.md "Lighter recording"): how a match is recorded. FULL: 5 pictures a second (the
## recorder's own rate), LIGHT: 2 a second (the viewer glides between them), OFF: no replay of a skirmish, a campaign
## mission or a watched match (online still records, at LIGHT: the friends get the host's replay). MIXED (0.29.5,
## docs/replay_mixed.md): the commands and a keyframe every 10 s, the replay plays the match again from them; the
## default on a phone (LIGHT was before), where recording pictures costs the most.
const REPLAY_MODES := ["mixed", "full", "light", "off"]
static func replay_mode() -> String:
	if REPLAY_MODES.has(replay_rec):
		return replay_rec
	return "mixed" if phone_device() else "full"


## The game runs on a phone or tablet (the Android app, a mobile export), not a phone's browser (the web keeps FULL).
static func phone_device() -> bool:
	return OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS"


## Settings > OTHER > RESET SETTINGS: every choice back to how it starts, except the device,
## the language, the online relay and the sound (it has its own mute buttons and bars).
static func reset() -> void:
	ui_size = 0
	grid_keys = false
	tooltips = true
	build_grid = true
	show_apm = true
	busy_slow = true
	area_marks = true
	powder_smoke = -1
	perf_mode = ""
	render_scale = 0
	expansion_spots = true
	audio_mix = 1
	rootmaw_spots = true
	charge_bars = true
	health_bars = 0
	band_marks = 1
	gear_turn = true
	mini_alpha = 0.6
	overlay_alpha = OVERLAY_DEFAULT
	menu_picture = ""
	still_report_btn = true
	cw_lab = false
	replays_keep = 30
	replay_rec = ""
	narrator = true
	narrator_volume = 80
	narrator_rate = 1.1
	drag_mode = "box"
	cb_mode = 0
	text_size = 100
	ColourAccess.changed()
	save_all()


## The game can switch its window to full screen here (the desktop program, or a browser on a
## computer, where it has to come from a click). Not the Android app (always full screen).
static func can_window_full() -> bool:
	return OS.has_feature("pc") or (OS.has_feature("web") and pc())


## Is the window full screen now? (The browser's Esc can leave it without the game knowing.)
static func window_is_full() -> bool:
	if not can_window_full() or DisplayServer.get_name() == "headless":
		return window_full
	var now := DisplayServer.window_get_mode()
	return now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## Puts the window in full screen or a window as window_full says (the desktop program at start,
## and the FULL SCREEN toggle; on the web only from inside a click).
static func apply_window() -> void:
	if not can_window_full() or DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if window_full else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != window_full:
		DisplayServer.window_set_mode(want)


static func pc() -> bool:
	return device == "pc"


## THE HARDWARE (perf-phone, docs/perf_phone.md): is this a phone or tablet, whatever controls were picked on the device page
## (Settings.device is the CONTROLS: a phone set to COMPUTER is still a phone, as the owner's Galaxy A15's match log showed:
## "Device: computer"). The Android/iOS app, or a browser on a phone/tablet (the web build's web_android / web_ios).
## Every speed default goes by this, never by pc().
static func phone_hw() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or OS.get_name() == "Android" or OS.get_name() == "iOS"


## The hardware in words for the match log and reports: "phone/tablet (Android app)", "phone/tablet (browser, Android)",
## "computer (browser)", "computer (Linux)".
static func hw_text() -> String:
	if OS.has_feature("web"):
		if OS.has_feature("web_android"):
			return "phone/tablet (browser, Android)"
		if OS.has_feature("web_ios"):
			return "phone/tablet (browser, iOS)"
		return "computer (browser)"
	if phone_hw():
		var m := OS.get_model_name()
		return "phone/tablet (%s app%s)" % [OS.get_name(), (", " + m) if m != "" and m != "GenericDevice" else ""]
	return "computer (%s)" % OS.get_name()


## How many of the game's ticks one frame may run (Engine.max_physics_steps_per_frame), given how long the last frame and
## the game's ticks in it took (ms): TickPace (scripts/tick_pace.gd) asks every frame and says why.
static func steps_cap(frame_ms := 0.0, tick_ms := 0.0) -> int:
	if steps_cap_force > 0:
		return steps_cap_force
	if steps_cap_force == 0 or (steps_cap_force == -1 and (not busy_slow or DisplayServer.get_name() == "headless")):
		return 8              # (the engine's own rule)
	var base := clampi(ceili(2.0 * Engine.time_scale * float(Engine.physics_ticks_per_second) / 30.0 - 0.001), 2, 8)
	if frame_ms > TickPace.SLOW_MS and tick_ms > frame_ms * TickPace.TICK_SHARE:
		return maxi(1, base / 2)
	return base


## On a computer the mouse is a mouse; on a phone touches stay touches (and a mouse,
## if any, pretends to be a finger so the phone controls can be tried on a desktop).
static func apply() -> void:
	Input.emulate_touch_from_mouse = not pc()


## The game language ("en", "pt", "es"): switches the text at once and is remembered.
static func set_language(code: String) -> void:
	language = code if Loc.LANGS.has(code) else "en"
	Loc.set_lang(language)
	save_all()
