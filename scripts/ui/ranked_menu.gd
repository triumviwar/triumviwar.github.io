class_name RankedMenu
extends Control
## RANKED (docs/online_ranked.md, docs/ranked_ladder.md): sign in (Steam, or a test server's DEV sign-in), pick a
## faction and a region (AUTO = the lowest ping) and FIND A MATCH; the queue screen (searching, time, players waiting,
## CANCEL); a match found connects to the server's match host (both players are its guests) and RankedRejoin keeps it
## connected (a dropped connection joins again by itself; a match still going is offered as REJOIN here). Pages:
## LEADERBOARD (by faction, any season), SEASONS (each with your record), MY MATCHES (with REPORT A PLAYER).
## Shown on the ONLINE page only when this device has a ranked identity (Identity.available()).

const FACS := ["crown", "brood", "clockwork", "random"]
const REPORT_REASONS := ["cheating", "abuse", "afk", "smurf", "other"]
const REASON_LABEL := {"cheating": "CHEATING", "abuse": "ABUSE IN CHAT", "afk": "DID NOT PLAY", "smurf": "SMURF ACCOUNT", "other": "OTHER"}
const POLL := 1.5

var main: Node
var state := "signin"            # signin, home, searching, found, board, seasons, history, error
var note := ""                   # a line under the heading (an error, a ban's reason)
var board_faction := ""
var board_season := 0            # 0: the current season
var board := {}
var seasons := []                # GET /seasons
var history := []                # the last matches (GET /me)
var regions := []                # GET /regions: [{id, label, ping}]
var pings := {}                  # region id -> msec (-1: no answer)
var found := {}
var _box: VBoxContainer
var _clock: Label
var _t := 0.0
var _poll_t := 0.0
var _busy := false


static func client(m: Node) -> LadderClient:
	if m.ladder == null or not is_instance_valid(m.ladder):
		m.ladder = LadderClient.make(m, Settings.ladder_url)
	if Settings.ladder_url.strip_edges() != "":
		m.ladder.base = Settings.ladder_url.strip_edges().rstrip("/")
	return m.ladder


func build(start_state := "") -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 30)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	add_child(m)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	m.add_child(_box)
	var c := client(main)
	if start_state == "board":
		state = "board"
		_load_board(board_faction)
	elif c.token != "":
		state = "home"
		c.profile(func(d: Dictionary) -> void:
			history = d.get("history", []) if d.get("history") is Array else []
			_redraw())
	else:
		_sign_in()
	_load_regions()
	_redraw()


func _sign_in() -> void:
	if Settings.ladder_url.strip_edges() == "":
		state = "home"
		return
	state = "signin"
	client(main).login(func(d: Dictionary) -> void:
		if d.has("error"):
			state = "error"
			note = _error_text(d)
		else:
			state = "home"
			note = ""
			client(main).profile(func(p: Dictionary) -> void:
				history = p.get("history", []) if p.get("history") is Array else []
				_redraw())
		_redraw())


## The regions and how far each is (the AUTO choice takes the nearest).
func _load_regions() -> void:
	if Settings.ladder_url.strip_edges() == "":
		return
	client(main).regions(func(d: Dictionary) -> void:
		regions = d.get("regions", []) if d.get("regions") is Array else []
		for r in regions:
			var id := String(r.get("id", ""))
			client(main).ping_url(String(r.get("ping", "")), func(ms: int) -> void:
				pings[id] = ms
				if state == "home" or state == "error":
					_redraw())
		if state == "home" or state == "error":
			_redraw())


## The region to queue in: the chosen one, or (AUTO) the one with the lowest ping.
func queue_region() -> String:
	var ids := regions.map(func(r) -> String: return String(r.get("id", "")))
	if Settings.ranked_region != "auto" and ids.has(Settings.ranked_region):
		return Settings.ranked_region
	var best := ""
	var best_ms := 1 << 30
	for id in ids:
		var ms := int(pings.get(id, -1))
		if ms >= 0 and ms < best_ms:
			best = id
			best_ms = ms
	return best if best != "" else (ids[0] if not ids.is_empty() else "eu")


func _error_text(d: Dictionary) -> String:
	if String(d.get("error", "")) == "banned":
		var until := int(d.get("until", 0)) if d.get("until") != null else 0
		var when := Loc.t("for good") if until <= 0 else (Loc.t("until %s") % Time.get_date_string_from_unix_time(until))
		return Loc.t("You are banned from ranked play %s: %s. To appeal: %s") % [when, String(d.get("reason", "")), String(d.get("appeal", ""))]
	if int(d.get("code", 0)) == 429:
		return Loc.t("Too many requests: wait a little and try again.")
	return Loc.t(String(d.get("error", "Something went wrong.")))


func _process(delta: float) -> void:
	_t += delta
	if state == "searching" or state == "found":
		if is_instance_valid(_clock):
			_clock.text = "%d:%02d" % [int(_t) / 60, int(_t) % 60]
		_poll_t -= delta
		if _poll_t <= 0.0 and not _busy and state == "searching":
			_poll_t = POLL
			_busy = true
			client(main).poll(_on_poll)


func _on_poll(d: Dictionary) -> void:
	_busy = false
	if state != "searching":
		return
	if d.has("error"):
		note = _error_text(d)
		state = "error" if int(d.get("code", 0)) == 403 else "home"
		_redraw()
		return
	match String(d.get("state", "")):
		"found":
			found = d
			state = "found"
			_redraw()
			_connect()
		"starting":
			if not found.has("opponent"):
				found = d
				_redraw()             # (shown on the searching screen: a match is found, its server is starting)
		"searching":
			found["players"] = int(d.get("players", 0))
		"idle":
			state = "home"
			_redraw()


## The match host waits in the room the ladder named: join it as a guest with our ticket; the host's "start" starts it.
## RankedRejoin then watches the match (a dropped connection joins again by itself).
func _connect() -> void:
	if main.net_lobby:
		main.net_lobby.dispose()
	var l := NetLobby.new()
	main.add_child(l)
	main.net_lobby = l
	l.ticket = String(found.get("ticket", ""))
	var mid := String(found.get("match", ""))
	l.failed.connect(func(why: String) -> void:
		if state == "found":
			state = "home"
			note = Loc.t("The match could not start: %s") % Loc.t(why)
			_redraw())
	l.start_now.connect(func(cfg: Dictionary) -> void:
		main.ranked_match = mid
		state = "playing"
		RankedRejoin.watch(main, mid)
		main.start(cfg))
	l.join(String(found.get("relay", Settings.relay_url)), String(found.get("room", "")))


## REJOIN on the home page: our match is still going (the game was closed, the connection lost for long).
func _rejoin() -> void:
	note = ""
	_busy = true
	client(main).rejoin(func(d: Dictionary) -> void:
		_busy = false
		if String(d.get("state", "")) == "found":
			found = d
			state = "found"
			_redraw()
			_connect()
		else:
			note = Loc.t("That match is over.") if not d.has("error") else _error_text(d)
			client(main).profile(func(_p: Dictionary) -> void: _redraw())
			_redraw())


func _redraw() -> void:
	if _box == null:
		return
	for c in _box.get_children():
		c.queue_free()
	var title: String = {"board": "LEADERBOARD", "seasons": "SEASONS", "history": "MY MATCHES"}.get(state, "RANKED")
	_box.add_child(UiStyle.heading(title, 42, UiStyle.TRIM))
	var me: Dictionary = client(main).me
	if not me.is_empty() and state in ["home", "error", "searching", "found"]:
		var line := "%s · %s" % [String(me.get("name", "")), Loc.t(String(me.get("season", "")))]
		var rk := str(int(me.get("rank", 0))) if me.get("rank") != null else ""
		if int(me.get("placement", 0)) > 0:
			line += " · " + Loc.t("PLACEMENT: %d matches left") % int(me.get("placement", 0))
		else:
			line += " · " + Loc.t("RATING %d") % int(me.get("rating", 1500)) + ("" if rk == "" else " · #" + rk)
		line += " · " + Loc.t("%d won, %d lost") % [int(me.get("wins", 0)), int(me.get("losses", 0))]
		_box.add_child(UiStyle.text(line, 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	if note != "":
		var n := UiStyle.text(note, 17, UiStyle.BAD, HORIZONTAL_ALIGNMENT_CENTER)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(n)
	var cc := CenterContainer.new()
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(cc)
	var pn := PanelContainer.new()
	pn.custom_minimum_size.x = 760
	cc.add_child(pn)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pn.add_child(v)
	match state:
		"signin":
			v.add_child(UiStyle.text("Signing in...", 22, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		"home", "error":
			_draw_home(v)
		"searching":
			v.add_child(UiStyle.text("SEARCHING FOR AN OPPONENT", 26, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			_clock = UiStyle.text("0:00", 40, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER)
			v.add_child(_clock)
			if found.has("opponent"):
				v.add_child(UiStyle.text("MATCH FOUND: starting the match server...", 20, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER))
			var nb := UiStyle.text(Loc.t("You play %s in %s. A match is found for a rating close to yours; the longer the wait, the wider the search.") % [Loc.t(Settings.ranked_faction.to_upper()), Loc.t(_region_label(queue_region()))], 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
			nb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(nb)
			var cancel: Button = main._button("CANCEL", func() -> void:
				state = "home"
				client(main).cancel(func(_d: Dictionary) -> void: pass)
				_redraw())
			cancel.custom_minimum_size = Vector2(0, 58)
			v.add_child(cancel)
		"found":
			v.add_child(UiStyle.text("MATCH FOUND", 30, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER))
			var o: Dictionary = found.get("opponent", {})
			if not o.is_empty():
				v.add_child(UiStyle.text(Loc.t("Against %s (%s, rating %d)") % [String(o.get("name", "?")), Loc.t(String(o.get("faction", "random")).to_upper()), int(o.get("rating", 1500))], 20, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			v.add_child(UiStyle.text("Connecting to the match server...", 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		"board":
			_draw_board(v)
		"seasons":
			_draw_seasons(v)
		"history":
			_draw_history(v)
	if state != "searching" and state != "found":
		var back: Button = main._button("BACK", func() -> void:
			if state in ["board", "seasons", "history"]:
				state = "home"
				note = ""
				_redraw()
			else:
				main.show_online())
		main._set_back(back)
		back.custom_minimum_size = Vector2(240, 58)
		_box.add_child(back)


func _region_label(id: String) -> String:
	for r in regions:
		if String(r.get("id", "")) == id:
			return String(r.get("label", id.to_upper()))
	return id.to_upper()


func _row(v: VBoxContainer) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	return h


func _draw_home(v: VBoxContainer) -> void:
	var nt := UiStyle.text("Ranked 1v1 on our servers: the match runs on a server, not on either player's device, so neither side can see through the fog or fake a result. Your rating moves with every match (the first 5 are placement matches). If your connection drops, the game joins your match again by itself.", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nt)
	# the ladder's address: asked for only when the build has none of its own (a test build) or on a test server
	if Settings.LADDER_DEFAULT == "" or Identity.dev_enabled():
		var lrow := HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 10)
		lrow.add_child(UiStyle.text("LADDER ADDRESS", 16, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
		var le := LineEdit.new()
		le.text = Settings.ladder_url
		le.placeholder_text = "https://ladder.example.com"
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.custom_minimum_size = Vector2(0, 46)
		le.text_submitted.connect(func(t: String) -> void:
			Settings.ladder_url = t.strip_edges()
			Settings.save_all()
			client(main).token = ""
			regions = []
			pings = {}
			_sign_in()
			_load_regions()
			_redraw())
		UiStyle.touch_text(le, "LADDER ADDRESS")
		lrow.add_child(le)
		v.add_child(lrow)
	var live = client(main).me.get("live")
	if live != null and String(live) != "":
		v.add_child(UiStyle.text("YOUR RANKED MATCH IS STILL GOING", 20, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER))
		var rj: Button = main._button("REJOIN THE MATCH", func() -> void: _rejoin())
		UiStyle.primary(rj)
		rj.custom_minimum_size = Vector2(0, 64)
		v.add_child(rj)
	var frow := _row(v)
	for f in FACS:
		var b: Button = main._button(f.to_upper(), func() -> void:
			Settings.ranked_faction = f
			Settings.save_all()
			_redraw())
		b.toggle_mode = true
		b.button_pressed = Settings.ranked_faction == f
		b.custom_minimum_size = Vector2(165, 52)
		frow.add_child(b)
	# the region: AUTO (the nearest by ping) or one chosen; each with its ping
	var rrow := _row(v)
	var picks: Array = ["auto"]
	for r in regions:
		picks.append(String(r.get("id", "")))
	for id in picks:
		var label := Loc.t("AUTO") if id == "auto" else Loc.t(_region_label(id))
		if id == "auto" and not regions.is_empty():
			label += " (" + Loc.t(_region_label(queue_region())) + ")"
		elif id != "auto" and pings.has(id):
			label += "  " + (Loc.t("%d ms") % int(pings[id]) if int(pings[id]) >= 0 else "—")
		var b2: Button = main._button(label, func() -> void:
			Settings.ranked_region = id
			Settings.save_all()
			_redraw())
		b2.toggle_mode = true
		b2.button_pressed = Settings.ranked_region == id or (id == "auto" and not picks.has(Settings.ranked_region))
		b2.custom_minimum_size = Vector2(150, 44)
		rrow.add_child(b2)
	if regions.size() > 1:
		var wide := CheckBox.new()
		wide.text = "After 30 s, also meet players from other regions"
		wide.button_pressed = Settings.ranked_wide
		wide.toggled.connect(func(on: bool) -> void:
			Settings.ranked_wide = on
			Settings.save_all())
		var wr := _row(v)
		wr.add_child(wide)
	var go: Button = main._button("FIND A MATCH", func() -> void: find_match())
	UiStyle.primary(go)
	go.custom_minimum_size = Vector2(0, 64)
	go.disabled = client(main).token == "" or (live != null and String(live) != "")
	v.add_child(go)
	var prow := _row(v)
	for pg in [["LEADERBOARD", "board"], ["SEASONS", "seasons"], ["MY MATCHES", "history"]]:
		var pb: Button = main._button(pg[0], func() -> void: open_page(pg[1]))
		pb.custom_minimum_size = Vector2(230, 54)
		pb.disabled = Settings.ladder_url.strip_edges() == "" or (pg[1] != "board" and client(main).token == "")
		prow.add_child(pb)
	if client(main).token == "" and state == "error":
		var again: Button = main._button("SIGN IN AGAIN", func() -> void:
			_sign_in()
			_redraw())
		v.add_child(again)


func open_page(p: String) -> void:
	note = ""
	state = p
	match p:
		"board":
			_load_board(board_faction)
		"seasons":
			client(main).seasons(func(d: Dictionary) -> void:
				seasons = d.get("seasons", []) if d.get("seasons") is Array else []
				if d.has("error"):
					note = _error_text(d)
				if state == "seasons":
					_redraw())
		"history":
			client(main).profile(func(d: Dictionary) -> void:
				history = d.get("history", []) if d.get("history") is Array else []
				if d.has("error"):
					note = _error_text(d)
				if state == "history":
					_redraw())
	_redraw()


func find_match() -> void:
	note = ""
	_busy = true
	client(main).queue(Settings.ranked_faction, queue_region(), func(d: Dictionary) -> void:
		_busy = false
		if d.has("error"):
			note = _error_text(d)
			state = "error" if int(d.get("code", 0)) == 403 else "home"
			if d.has("live"):
				client(main).profile(func(_p: Dictionary) -> void: _redraw())
		else:
			state = "searching"
			found = {}
			_t = 0.0
			_poll_t = POLL
		_redraw(), Settings.ranked_wide)


func _load_board(f: String) -> void:
	board_faction = f
	client(main).leaderboard(f, func(d: Dictionary) -> void:
		board = d
		if state == "board":
			_redraw(), board_season)
	if seasons.is_empty():
		client(main).seasons(func(d: Dictionary) -> void:
			seasons = d.get("seasons", []) if d.get("seasons") is Array else []
			if state == "board":
				_redraw())


func _draw_board(v: VBoxContainer) -> void:
	# the season: ‹ older · its name · newer ›
	if seasons.size() > 1:
		var srow := _row(v)
		var cur_i := 0
		for i in seasons.size():
			if int(seasons[i].get("id", 0)) == int(board.get("season_id", 0)):
				cur_i = i
		for step in [[1, "‹ OLDER"], [-1, "NEWER ›"]]:
			var j: int = cur_i + int(step[0])
			var sb: Button = main._button(step[1], func() -> void:
				board_season = int(seasons[j].get("id", 0))
				_load_board(board_faction))
			sb.disabled = j < 0 or j >= seasons.size()
			sb.custom_minimum_size = Vector2(150, 44)
			srow.add_child(sb)
	var tabs := _row(v)
	for f in ["", "crown", "brood", "clockwork"]:
		var b: Button = main._button("ALL" if f == "" else f.to_upper(), func() -> void: _load_board(f))
		b.toggle_mode = true
		b.button_pressed = board_faction == f
		b.custom_minimum_size = Vector2(150, 46)
		tabs.add_child(b)
	if board.has("error"):
		v.add_child(UiStyle.text(_error_text(board), 18, UiStyle.BAD, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var sname := Loc.t(String(board.get("season", "")))
	if board.has("current") and not bool(board.get("current", true)):
		sname += "  " + Loc.t("(ended)")
	v.add_child(UiStyle.text(sname, 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var you = board.get("you")
	if you is Dictionary:
		var yl := Loc.t("You: placement, %d matches left") % int(you.get("placement", 0)) if int(you.get("placement", 0)) > 0 else Loc.t("You: #%s, rating %d") % [str(you.get("rank_here")) if you.get("rank_here") != null else "-", int(you.get("rating", 1500))]
		v.add_child(UiStyle.text(yl, 18, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 360)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var rows: Array = board.get("rows", [])
	if rows.is_empty():
		list.add_child(UiStyle.text("Nobody has finished their placement matches yet.", 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var cells := ["#%d" % int(r["rank"]), String(r["name"]), Loc.t(String(r.get("faction", "")).to_upper()), str(int(r["rating"])), "%d-%d" % [int(r["wins"]), int(r["losses"])]]
		var widths := [70, 260, 150, 80, 90]
		var col: Color = UiStyle.TRIM if bool(r.get("you", false)) else UiStyle.TEXT
		for i in cells.size():
			var l := UiStyle.text(cells[i], 17, col, HORIZONTAL_ALIGNMENT_LEFT)
			l.custom_minimum_size.x = widths[i]
			l.clip_text = true
			h.add_child(l)
		list.add_child(h)


static func _day(t) -> String:
	return Time.get_date_string_from_unix_time(int(t)) if t != null and int(t) > 0 else ""


func _draw_seasons(v: VBoxContainer) -> void:
	if seasons.is_empty():
		v.add_child(UiStyle.text("Loading...", 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var nt := UiStyle.text("A season lasts a few months. When a new one starts, your rating comes halfway back to 1500 and you play again from there; the old leaderboards stay.", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nt)
	for s in seasons:
		var h := VBoxContainer.new()
		var head := Loc.t(String(s.get("name", "")))
		if bool(s.get("current", false)):
			head += "  · " + Loc.t("NOW")
			if s.get("ends") != null:
				head += "  · " + Loc.t("ends %s") % _day(s["ends"])
		else:
			head += "  · " + "%s – %s" % [_day(s.get("start")), _day(s.get("ends"))]
		h.add_child(UiStyle.text(head, 19, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT, true))
		var y = s.get("you")
		var line := Loc.t("You did not play this season.")
		if y is Dictionary:
			line = Loc.t("Rating %d · %d matches, %d won, %d lost") % [int(y.get("rating", 0)), int(y.get("games", 0)), int(y.get("wins", 0)), int(y.get("losses", 0))]
			line += " · " + (Loc.t("#%d") % int(y["rank"]) if y.get("rank") != null else Loc.t("in placement"))
		h.add_child(UiStyle.text(line, 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		var sid := int(s.get("id", 0))
		var lb: Button = main._button("LEADERBOARD", func() -> void:
			board_season = sid
			open_page("board"))
		lb.custom_minimum_size = Vector2(220, 44)
		h.add_child(lb)
		v.add_child(h)


func _draw_history(v: VBoxContainer) -> void:
	if history.is_empty():
		v.add_child(UiStyle.text("No ranked matches yet.", 18, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(720, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	for m in history:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var res: String = {"win": "WON", "loss": "LOST", "draw": "DRAW"}.get(String(m.get("result", "")), "NO RESULT")
		var col: Color = UiStyle.GOOD if res == "WON" else (UiStyle.BAD if res == "LOST" else UiStyle.MUTED)
		var d := int(m.get("delta", 0))
		var txt := "%s  %s  %s %s (%s)  %s" % [_day(m.get("created")), Loc.t(res), Loc.t("v"), String(m.get("opponent", "?")),
			Loc.t(String(m.get("opp_faction", "")).to_upper()), ("+%d" % d if d > 0 else str(d)) if d != 0 else ""]
		if bool(m.get("forfeit", false)):
			txt += "  " + Loc.t("(forfeit)")
		var l := UiStyle.text(txt, 17, col, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		row.add_child(l)
		var mid := String(m.get("id", ""))
		var rp: Button = main._button("REPORT", func() -> void:
			var box := RankedMenu.report_box(main, mid)
			list.add_child(box)
			list.move_child(box, row.get_index() + 1))
		rp.custom_minimum_size = Vector2(130, 40)
		row.add_child(rp)
		list.add_child(row)


## REPORT A PLAYER: the reasons to pick, a few words, SEND. Reports go to the ladder, where a person looks at them with
## the match's replay (admin.mjs player-reports); nothing happens automatically.
static func report_box(m: Node, match_id: String) -> Control:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiStyle.text("REPORT YOUR OPPONENT IN THIS MATCH", 18, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER, true))
	var pick := [""]
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	v.add_child(row)
	var btns: Array = []
	var sb: Array = [null]            # (the SEND button, made below: a lambda keeps what a variable held when it was made)
	for r in REPORT_REASONS:
		var b: Button = m._button(REASON_LABEL[r], func() -> void:
			pick[0] = r
			for x in btns:
				x.button_pressed = x.get_meta("reason") == r
			sb[0].disabled = false)
		b.toggle_mode = true
		b.set_meta("reason", r)
		b.custom_minimum_size = Vector2(150, 42)
		btns.append(b)
		row.add_child(b)
	var le := LineEdit.new()
	le.placeholder_text = Loc.t("What happened? (optional)")
	le.max_length = 500
	le.custom_minimum_size = Vector2(0, 44)
	UiStyle.touch_text(le, "REPORT")
	v.add_child(le)
	var out := UiStyle.text("", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var send: Button = m._button("SEND THE REPORT", func() -> void:
		sb[0].disabled = true
		client(m).report(match_id, pick[0], le.text, func(d: Dictionary) -> void:
			if not is_instance_valid(out):
				return
			if d.has("error"):
				out.text = Loc.t(String(d["error"]))
				sb[0].disabled = false
			else:
				out.text = Loc.t("Thank you: a person will look at the match's replay.")
				for x in btns:
					x.disabled = true
				le.editable = false))
	sb[0] = send
	send.disabled = true
	send.custom_minimum_size = Vector2(0, 48)
	v.add_child(send)
	v.add_child(out)
	return p


## On the battle report of a ranked match: the result from the ladder, with the rating change (it asks until the match
## host has reported, a few seconds after the end), and REPORT A PLAYER.
static func result_panel(m: Node, match_id: String) -> Control:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.custom_minimum_size = Vector2(520, 0)
	var v := VBoxContainer.new()
	p.add_child(v)
	var l := UiStyle.text("RANKED: waiting for the server's result...", 20, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var rb: Button = m._button("REPORT A PLAYER", func() -> void: pass)
	rb.custom_minimum_size = Vector2(0, 40)
	rb.pressed.connect(func() -> void:
		rb.visible = false
		v.add_child(report_box(m, match_id)))
	v.add_child(rb)
	var tries := [0]
	var ask := [Callable()]
	ask[0] = func() -> void:
		if not is_instance_valid(p):
			return
		client(m).match_result(match_id, func(d: Dictionary) -> void:
			if not is_instance_valid(l):
				return
			if String(d.get("state", "")) == "playing" and tries[0] < 20:
				tries[0] += 1
				p.get_tree().create_timer(1.5, true, false, true).timeout.connect(ask[0])
				return
			l.text = result_text(d)
			client(m).profile(func(_x: Dictionary) -> void: pass))
	ask[0].call()
	return p


static func result_text(d: Dictionary) -> String:
	if d.has("error"):
		return Loc.t("RANKED: %s") % Loc.t(String(d["error"]))
	var head: String = {"win": "VICTORY", "loss": "DEFEAT", "draw": "DRAW"}.get(String(d.get("result", "")), "NO RESULT")
	var s := Loc.t(head)
	if d.get("rating") != null:
		var delta := int(d.get("delta", 0))
		s += "  " + ("+%d" % delta if delta >= 0 else str(delta)) + "  →  " + str(int(d["rating"]))
	if bool(d.get("forfeit", false)):
		s += "\n" + Loc.t("(the other player left and did not come back: a forfeit)") if String(d.get("result", "")) == "win" else "\n" + Loc.t("(you left and did not come back in time: a forfeit)")
	if int(d.get("placement", 0)) > 0:
		s += "\n" + Loc.t("PLACEMENT: %d matches left") % int(d.get("placement", 0))
	return s
