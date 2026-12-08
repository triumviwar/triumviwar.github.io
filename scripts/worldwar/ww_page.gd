class_name WWPage
extends Control
## THE WORLD WAR's screens (docs/world_war_mode.md): the setup (your wars, a new war), the war's map with its top bar,
## the card of the chosen region or army, the turn banner, the battle question (FIGHT IT / AUTO-RESOLVE), the log, the
## help and the end. The rules are in WWWar; the computers' turns are WWAI's steps, shown one march at a time.

const STEP_WAIT := 0.18            # seconds between the computers' marches (a turn stays quick)
const WHO_CYCLE := ["you", "easy", "normal", "hard", "off"]
const WHO_LABEL := {"you": "YOU", "easy": "EASY COMPUTER", "normal": "NORMAL COMPUTER", "hard": "HARD COMPUTER", "off": "NOT IN THIS WAR"}
const WIN_LABEL := {"capitals": "TAKE THE ENEMY CAPITALS", "keys": "HOLD 8 OF THE 15 KEY REGIONS", "seasons": "THE MOST LAND AT THE LAST SEASON"}
const BIOME_WORDS := {
	"temperate": "Temperate land: good for everyone.",
	"cold": "Cold land: the Brood can't live here (its armies lose 30% a season, more in winter) and can't hold it.",
	"wet": "Wet land: the Clockwork rusts here (its armies lose 10% a season); the Brood fights well here.",
	"jungle": "Jungle: the Brood's home ground; the Clockwork rusts here.",
	"desert": "Desert: poor land for the Brood.",
}

static var setup := {"players": {"crown": "you", "clockwork": "normal", "brood": "normal"}, "win": "capitals",
	"seasons": WWRules.SEASON_LIMIT, "heroes": true}

var main: Node
var war: WWWar
var map: WWMap
var top_season: Label
var top_side: Label
var top_gold: Label
var end_btn: Button
var hint: Label
var card: PanelContainer
var card_box: VBoxContainer
var overlay: Control = null
var busy := false                  # a computer's turn under way (the player's buttons wait)
var _leave_wanted := false         # SAVE & LEAVE pressed while a computer moved: done after its move (qa-click-sweep)
var _pending := {}                 # a battle waiting for the player's choice
var _after_battle := Callable()
var net: WWNet = null              # ONLINE (docs/ww_online.md): the war's room (null: a war on this device)
var _note_to := ""                 # host: a guest's order being applied: its results go to that side as notes
var _turn_key := ""                # guest: the season and turn last shown (a new one starts its turn on this screen)
var _won_shown := false
var _asked := false                # guest: the battle question now shown
var _away_asked := ""              # host: the side whose absent player was asked about
var marks: WWMarks = null          # THE REVAMP's map layer (settlements, banners, the movement range)
var walk_leader := ""              # (rules version 6) the Brood leader being walked: its range glows


# ------------------------------------------------------------------ the setup page

static func show_setup(m: Node) -> void:
	var root: Control = m._page()
	m._backdrop.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var pc: bool = Settings.pc()
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + s, 40 if pc else 24)
	for s in ["top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 16)
	sc.add_child(mc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	mc.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := UiStyle.heading("WORLD WAR", 38, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var help: Button = m._button("HOW TO PLAY", func() -> void: show_help(m, root))
	help.custom_minimum_size = Vector2(170, 46)
	head.add_child(help)
	var back: Button = m._button("BACK", func() -> void: m.show_menu())
	back.custom_minimum_size = Vector2(130, 46)
	head.add_child(back)
	m._set_back(back)
	var about := UiStyle.text(Loc.t("The Crown, the Clockwork and the Brood fight for the whole world, region by region. One turn is a season: march your armies, raise new ones, build, and fight every battle on the field or let it be decided at once. Not the campaign's story: a war of your own."), 16 if pc else 18, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(about)
	# your wars
	var wars := WWWar.saved_wars()
	if not wars.is_empty():
		box.add_child(UiStyle.heading("YOUR WARS", 22, UiStyle.TRIM))
		for wd in wars.slice(0, 6):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			box.add_child(row)
			var sides: Array = []
			for f in wd["players"]:
				sides.append(Loc.t(WWRules.NAME[f]) + " (" + Loc.t(String(WHO_LABEL.get(String(wd["players"][f]), ""))).to_lower() + ")")
			var what := Loc.t("%s, season %d") % [WWRules.season_name(int(wd["season"])), int(wd["season"]) + 1]
			if String(wd["winner"]) != "":
				what += " · " + (Loc.t("won by %s") % Loc.t(WWRules.NAME.get(String(wd["winner"]), "no one")))
			var l := UiStyle.text(what + "\n" + ", ".join(sides), 14 if pc else 16, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			row.add_child(l)
			var path := String(wd["path"])
			var cont: Button = m._button("CONTINUE", func() -> void:
				var w := WWWar.load_from(path)
				if w:
					show_war(m, w))
			cont.custom_minimum_size = Vector2(150, 48)
			cont.name = "WW_Continue"
			UiStyle.primary(cont)
			row.add_child(cont)
			var nm := String(wd["name"])
			var del: Button = m._button("DELETE", func() -> void:
				m.ask("Delete this war for good?", "DELETE", func() -> void:
					WWWar.delete_war(nm)
					show_setup(m)))
			del.custom_minimum_size = Vector2(110, 48)
			row.add_child(del)
	# a new war
	box.add_child(UiStyle.heading("A NEW WAR", 22, UiStyle.TRIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var note := UiStyle.text("", 15, UiStyle.BAD, HORIZONTAL_ALIGNMENT_LEFT)
	for f in WWRules.FACTIONS:
		var l := UiStyle.text(Loc.t(WWRules.NAME[f]) + "  ·  " + Loc.t(_capital_line(f)), 17 if pc else 19, WWRules.COLOUR[f].lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		grid.add_child(l)
		var b: Button = m._button(WHO_LABEL[setup["players"][f]], func() -> void: pass)
		b.name = "WW_Who_" + f
		b.custom_minimum_size = Vector2(250, 46)
		b.pressed.connect(func() -> void:
			var i := WHO_CYCLE.find(String(setup["players"][f]))
			setup["players"][f] = WHO_CYCLE[(i + 1) % WHO_CYCLE.size()]
			b.text = WHO_LABEL[setup["players"][f]])
		grid.add_child(b)
	var wl := UiStyle.text("HOW TO WIN", 17 if pc else 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	grid.add_child(wl)
	var wb: Button = m._button(WIN_LABEL[setup["win"]], func() -> void: pass)
	wb.custom_minimum_size = Vector2(250, 46)
	wb.pressed.connect(func() -> void:
		var i := WWRules.WIN_KINDS.find(String(setup["win"]))
		setup["win"] = WWRules.WIN_KINDS[(i + 1) % WWRules.WIN_KINDS.size()]
		wb.text = WIN_LABEL[setup["win"]])
	grid.add_child(wb)
	grid.add_child(UiStyle.text("THE LAST SEASON", 17 if pc else 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var sb: Button = m._button(_limit_label(int(setup["seasons"])), func() -> void: pass)
	sb.custom_minimum_size = Vector2(250, 46)
	sb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sb.pressed.connect(func() -> void:
		var i := WWRules.SEASON_CHOICES.find(int(setup["seasons"]))
		setup["seasons"] = WWRules.SEASON_CHOICES[(i + 1) % WWRules.SEASON_CHOICES.size()]
		sb.text = _limit_label(int(setup["seasons"])))
	grid.add_child(sb)
	grid.add_child(UiStyle.text("STORY HEROES", 17 if pc else 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var hb: Button = m._button("ON" if setup["heroes"] else "OFF", func() -> void: pass)
	hb.custom_minimum_size = Vector2(250, 46)
	hb.pressed.connect(func() -> void:
		setup["heroes"] = not bool(setup["heroes"])
		hb.text = "ON" if setup["heroes"] else "OFF")
	grid.add_child(hb)
	var expl := UiStyle.text(Loc.t("A war always ends at its last season: then the side holding the most land wins. Story heroes lead armies: Lord Fairleigh, Captain Ruggieri and Lieutenant Valadares for the Crown, Meister Hollweg for the Clockwork (+10% to the army each leads). The Brood has no heroes: its armies grow back in its swamps."), 14 if pc else 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	expl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(expl)
	box.add_child(note)
	var go: Button = m._button("START THE WAR", func() -> void:
		var n := 0
		for f in WWRules.FACTIONS:
			if String(setup["players"][f]) != "off":
				n += 1
		if n < 2:
			note.text = Loc.t("At least two sides must be in the war.")
			return
		var s := setup.duplicate(true)
		s["seed"] = randi()
		show_war(m, WWWar.make(s)))
	go.name = "WW_Start"
	go.custom_minimum_size = Vector2(260, 56)
	UiStyle.primary(go)
	box.add_child(go)


static func _capital_line(f: String) -> String:
	return {"crown": "capital Rome; forts, churches, markets", "clockwork": "capital Nuremberg; works and trade posts; rusts in the wet",
		"brood": "its Queen in the Amazon; nests and swamps; can't live in the cold"}[f]


static func _limit_label(n: int) -> String:
	if n <= 0:
		return Loc.t("NO LAST SEASON")
	return Loc.t("%d SEASONS (%d YEARS)") % [n, n / 4]


# ------------------------------------------------------------------ the war's page

static func show_war(m: Node, w: WWWar, note := "") -> WWPage:
	var root: Control = m._page()
	m._backdrop.visible = false
	var p := WWPage.new()
	p.main = m
	p.war = w
	p.name = "WorldWar"
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wn: Variant = m.get("ww_net")
	if wn is WWNet and is_instance_valid(wn) and (wn as WWNet).started:
		p.net = wn
		p.net.page = p
	root.add_child(p)
	p._build()
	# a battle the game was closed in the middle of: decided at once now (online the host decides that when it opens
	# the war's room again: WWNet.host_resume)
	if p.net == null and w.d.has("fighting"):
		var b: Dictionary = w.d["fighting"]
		w.d.erase("fighting")
		if not w.army(String(b.get("att", ""))).is_empty():
			note = String(w.resolve(b).get("text", ""))
	p.refresh()
	if note != "":
		p._toast(note)
	if p.net and not p.net.is_host:
		p.state_arrived.call_deferred(w, note == "")
		return p
	p._start_turn.call_deferred(note == "")
	return p


func _build() -> void:
	var pc: bool = Settings.pc()
	map = WWMap.new()
	map.war = war
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(map)
	map.region_tapped.connect(_on_region)
	map.army_tapped.connect(_on_army)
	if war.settled():
		map.layered = true
		marks = WWMarks.new()
		marks.map = map
		marks.name = "WW_Marks"
		map.add_child(marks)
	# the top bar
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.TRIM_DIM, 1, 0, 6.0))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(top)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	top.add_child(bar)
	top_season = UiStyle.text("", 17 if pc else 19, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT, true)
	top_season.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar.add_child(top_season)
	top_side = UiStyle.text("", 17 if pc else 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	top_side.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar.add_child(top_side)
	top_gold = UiStyle.text("", 15 if pc else 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	top_gold.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_gold.clip_text = true
	top_gold.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS      # (cut in pt on a computer: "…" and the tooltip, qa-click-sweep-2)
	top_gold.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(top_gold)
	var bh := 40 if pc else 50
	for it in [["-", func() -> void: map.zoom_by(1.0 / 1.4)], ["+", func() -> void: map.zoom_by(1.4)],
			["HELP", func() -> void: show_help(main, self)], ["LOG", func() -> void: _show_log()],
			["LEAVE" if (net and not net.is_host) else "SAVE & LEAVE", func() -> void: _leave()]]:
		var b: Button = main._button(String(it[0]), it[1])
		b.custom_minimum_size = Vector2(44 if String(it[0]).length() == 1 else 0, bh)
		b.add_theme_font_size_override("font_size", 15 if pc else 17)
		b.name = "WW_" + String(it[0]).replace(" ", "").replace("&", "")
		bar.add_child(b)
		if String(it[0]) == "SAVE & LEAVE" or String(it[0]) == "LEAVE":
			main._set_back(b)          # (Esc and the phone's back: an open panel closes first, then SAVE & LEAVE)
	end_btn = main._button("END TURN", func() -> void: _end_turn())
	end_btn.custom_minimum_size = Vector2(150 if pc else 170, bh)
	end_btn.name = "WW_EndTurn"
	UiStyle.primary(end_btn)
	bar.add_child(end_btn)
	# the hint along the bottom
	var hp := PanelContainer.new()
	hp.add_theme_stylebox_override("panel", UiStyle.box(Color(0.08, 0.065, 0.05, 0.85), UiStyle.TRIM_DIM, 1, 6, 6.0))
	hp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hp.offset_left = 10
	hp.offset_bottom = -10
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp)
	hint = UiStyle.text("", 15 if pc else 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(520 if pc else 460, 0)
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hp.add_child(hint)
	_hint_panel = hp
	# the card (right on a computer, along the bottom on a phone)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.TRIM_DIM, 2, 10, 10.0))
	if pc:
		card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		card.offset_left = -360
		card.offset_right = -8
		card.offset_top = 64
		card.offset_bottom = -8
	else:
		card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		card.anchor_top = 0.56
		card.offset_top = 0
		card.offset_left = 8
		card.offset_right = -8
		card.offset_bottom = -8
	add_child(card)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	card_box = VBoxContainer.new()
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_box.add_theme_constant_override("separation", 6)
	sc.add_child(card_box)
	card.visible = false


var _hint_panel: PanelContainer


func _process(_dt: float) -> void:
	# keep the hint clear of the card on a phone; the map knows what the card leaves free
	_update_free()


func _update_free() -> void:
	if _hint_panel and card:
		_hint_panel.visible = not (card.visible and not Settings.pc())
		var top := 56.0
		if card.visible and not Settings.pc():
			map.free_rect = Rect2(0, top, size.x, card.position.y - top)
		elif card.visible:
			map.free_rect = Rect2(0, top, card.position.x, size.y - top)
		else:
			map.free_rect = Rect2(0, top, size.x, size.y - top)


func refresh() -> void:
	var f := war.current()
	map.set_skin_for(_skin_side(f))
	if net:
		net.mark()
	top_season.text = WWRules.season_name(int(war.d["season"])) + "  " + (Loc.t("(season %d of %d)") % [int(war.d["season"]) + 1, int(war.d["seasons"])] if int(war.d["seasons"]) > 0 else "")
	top_side.text = Loc.t("%s's turn") % (net.who_text(f) if net and war.is_human(f) else Loc.t(WWRules.NAME[f]))
	top_side.add_theme_color_override("font_color", WWRules.COLOUR[f].lightened(0.4))
	if net and _mine() != "":
		f = _mine()          # (online: the computer's money is no business of yours: your own side's line)
	var inc := war.income(f)
	top_gold.text = Loc.t("Gold %d  ·  income %d, upkeep %d a season  ·  lands %d, key regions %d") % [war.gold(f), int(inc[1]), war.upkeep(f), war.regions_of(f).size(), war.key_count(f)]
	top_gold.tooltip_text = top_gold.text
	end_btn.disabled = busy or not _local(war.current()) or String(war.d["winner"]) != "" or war.d.has("ask") or war.d.has("fighting")
	_update_hint()
	map.queue_redraw()


func _update_hint() -> void:
	var f := war.current()
	if String(war.d["winner"]) != "":
		hint.text = Loc.t("The war is over.")
	elif net and war.d.has("fighting"):
		var fb: Dictionary = war.d["fighting"]
		hint.text = Loc.t("The battle of %s is being fought (%s against %s). The war waits for its end.") % [
			Loc.t(String(WWRules.region(String(fb["region"]))["name"])), _side_words(String(fb["att_f"])), _side_words(String(fb["def_f"]))]
	elif net and war.d.has("ask") and not _local(String(war.d["ask"].get("f", ""))):
		hint.text = Loc.t("Waiting for %s to answer the battle question.") % net.who_text(String(war.d["ask"].get("f", "")))
	elif net and war.is_human(f) and not _local(f):
		if net.is_here(f):
			hint.text = Loc.t("%s is playing their turn. Watch the map.") % net.who_text(f)
		else:
			hint.text = Loc.t("%s has left the room. Their side waits for them.") % net.who_text(f)
	elif busy or not war.is_human(f):
		hint.text = Loc.t("%s is moving...") % Loc.t(WWRules.NAME[f])
	elif map.selected_army != "" and not map.targets.is_empty() and war.settled():
		hint.text = Loc.t("Tap a glowing region to march there: green your own land (the number: steps), red a battle, blue across the sea. Tap the army again to let it go.")
	elif map.selected_army != "" and not map.targets.is_empty():
		hint.text = Loc.t("Tap a glowing region to march there (a dotted line is a sea crossing). Tap the army again to let it go.")
	elif map.selected_army != "":
		hint.text = Loc.t("This army has marched this season. Pick another army, or END TURN.")
	elif war.settled():
		hint.text = Loc.t("Your armies are the banners with a gold ring. Tap one, then a glowing region (the number is its steps). Tap a region of yours to build in its slots or raise soldiers. Then END TURN.")
	else:
		hint.text = Loc.t("Your armies are the discs with a gold ring. Tap one, then a glowing region to march. Tap a region of yours to build or raise soldiers. Then END TURN.")


# ------------------------------------------------------------------ the player's taps

func _on_army(aid: String) -> void:
	if busy or overlay != null:
		return
	var a := war.army(aid)
	if a.is_empty():
		return
	if map.selected_army == aid:
		_select("", String(a["at"]))
		return
	_select(aid, String(a["at"]))


func _on_region(rid: String) -> void:
	if busy or overlay != null:
		return
	if rid != "" and map.targets.has(rid) and map.selected_army != "":
		_march(map.selected_army, rid)
		return
	if rid != "" and map.targets.has(rid) and walk_leader != "":
		var lid := walk_leader
		if not _send({"k": "lmove", "l": lid, "to": rid}):
			war.leader_move(lid, rid)
		_select("", rid)
		return
	if rid == "":
		_select("", "")
		return
	# a region of the side playing with an army of its own that can still march: pick that army too
	var f := war.current()
	var aid := ""
	if _local(f):
		for a in war.armies_at(rid, f):
			if not bool(a["moved"]):
				aid = String(a["id"])
				break
	_select(aid, rid)


func _select(aid: String, rid: String, walk := "") -> void:
	map.selected_army = aid
	map.selected_region = rid
	map.targets = []
	walk_leader = walk
	var a := war.army(aid)
	if marks:
		marks.reach = {}
		marks.walk_leader = walk
	if walk != "" and _local(war.current()) and not war.d.has("fighting"):
		var lr := war.leader_reach(walk)
		map.targets = lr.keys()
		if marks:
			marks.reach = lr
		marks.hidden_for = _mine() if net else (war.current() if _local(war.current()) else "")
	if not a.is_empty() and String(a["f"]) == war.current() and _local(war.current()) and not war.d.has("fighting"):
		if war.settled():
			var rc := war.reach(aid)
			map.targets = rc.keys()
			if marks:
				marks.reach = rc
		else:
			for m in war.moves_for(aid):
				map.targets.append(String(m["to"]))
	_fill_card(rid)
	refresh()
	_update_free()
	if rid != "" and not map.free_rect.grow(-70).has_point(map.town_screen(rid)):
		map.focus(rid, 1.0)


func _march(aid: String, to: String) -> void:
	if net and not net.is_host:
		net.send_order({"k": "move", "a": aid, "to": to})
		_select("", to)
		return
	var res := {}
	var path: Array = war.path_to(aid, to) if war.settled() else []
	if path.size() > 1:
		# (THE MOVEMENT RANGE: the march goes step by step through its own land; it stops where something happens)
		for i in path.size() - 1:
			var r0 := war.move(aid, String(path[i]), true)
			if String(r0.get("kind", "")) != "move":
				res = r0
				break
		if res.is_empty() and not war.army(aid).is_empty():
			res = war.move(aid, to)
	else:
		res = war.move(aid, to)
	match String(res.get("kind", "")):
		"battle":
			_ask_battle(res["battle"], func() -> void:
				_after_move())
			return
		"fought", "lost", "called_off", "retreated":
			_toast(String(res.get("text", "")))
		"refused":
			_toast(Loc.t(String(res.get("text", ""))))
	_after_move()


func _after_move() -> void:
	var w := war.check_win()
	_select("", map.selected_region)
	if w != "":
		_victory()


func _fill_card(rid: String) -> void:
	for c in card_box.get_children():
		c.queue_free()
	if rid == "":
		card.visible = false
		return
	if war.settled():
		card.visible = true
		_fill_card4(rid)
		return
	card.visible = true
	var pc: bool = Settings.pc()
	var fs := 15 if pc else 17
	var r := WWRules.region(rid)
	var o := war.owner(rid)
	var f := war.current()
	var reg: Dictionary = war.d["regions"][rid]
	var head := HBoxContainer.new()
	card_box.add_child(head)
	var t := UiStyle.heading(Loc.t(String(r["name"])), 24, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(t)
	var x: Button = main._button("X", func() -> void: _select("", ""))
	x.custom_minimum_size = Vector2(40, 36)
	head.add_child(x)
	var lines: Array = []
	var who := Loc.t(WWRules.NAME[o])
	var tags: Array = []
	for ff in war.d["factions"]:
		if war.alive(ff) and war.capital(ff) == rid:
			tags.append(Loc.t("capital"))
	if WWRules.is_key(rid):
		tags.append(Loc.t("key region"))
	if bool(r.get("port", false)):
		tags.append(Loc.t("port"))
	lines.append(Loc.t("Held by: %s") % who + ("  (" + ", ".join(tags) + ")" if not tags.is_empty() else ""))
	lines.append(Loc.t(BIOME_WORDS.get(war.biome_now(rid), "")))
	if o != "":
		lines.append(Loc.t("Worth %d: %d gold a season to %s.") % [WWRules.worth(rid), int(war.region_income(rid, o)), who])
		if rid != war.capital(o):
			lines.append(Loc.t("Unrest %d of 100 (from 40 it may rise and break free).") % int(reg["unrest"]))
		var bd := WWRules.building(o, String(reg["build"]))
		lines.append(Loc.t("Building: %s.") % (Loc.t(String(bd["name"])) if not bd.is_empty() else Loc.t("none")))
	else:
		lines.append(Loc.t("Worth %d. Free land, held by its own militia (strength %d).") % [WWRules.worth(rid), int(reg["guard"])])
	for l in lines:
		var lb := UiStyle.text(l, fs, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		card_box.add_child(lb)
	# the armies here
	for a in war.armies_at(rid):
		card_box.add_child(_army_box(a, fs))
	if not _local(f) or busy or String(war.d["winner"]) != "" or war.d.has("fighting"):
		return
	if o == f:
		# build
		if String(reg["build"]) == "":
			card_box.add_child(UiStyle.heading("BUILD (one a region)", 18, UiStyle.TRIM))
			for b in WWRules.BUILDINGS[f]:
				card_box.add_child(_action(Loc.t("%s  (%d gold)") % [Loc.t(String(b["name"])), int(b["cost"])], _build_words(b),
					war.build_problem(rid, String(b["id"])), func() -> void:
						if _send({"k": "build", "r": rid, "b": String(b["id"])}):
							return
						war.build(rid, String(b["id"]))
						_fill_card(rid)
						refresh()))
		# recruit
		if war.is_muster(rid, f):
			card_box.add_child(UiStyle.heading("RAISE SOLDIERS", 18, UiStyle.TRIM))
			for rg in WWRules.REGIMENTS[f]:
				var units: Dictionary = rg["units"]
				var desc := ""
				for k in units:
					desc = Loc.t("%d %s, strength %d.") % [int(units[k]), Loc.t(WWRules.UNIT_NAME[k]), WWRules.regiment_cost(rg)]
				card_box.add_child(_action(Loc.t("%s  (%d gold)") % [Loc.t(String(rg["name"])), WWRules.regiment_cost(rg)], desc,
					war.recruit_problem(rid, String(rg["id"])), func() -> void:
						if _send({"k": "recruit", "r": rid, "g": String(rg["id"])}):
							return
						war.recruit(rid, String(rg["id"]))
						_select(map.selected_army, rid)))
		else:
			var nb := UiStyle.text(Loc.t("Soldiers are raised at your capital and in regions with your %s.") % Loc.t(String(WWRules.BUILDINGS[f][0]["name"])), fs - 1, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
			nb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card_box.add_child(nb)


func _army_box(a: Dictionary, fs: int) -> Control:
	var v := VBoxContainer.new()
	var f := String(a["f"])
	var head := UiStyle.text(Loc.t("%s's army: strength %d") % [Loc.t(WWRules.NAME[f]), war.army_value(a)] + ("  " + "★".repeat(int(a["vet"])) if int(a["vet"]) > 0 else ""), fs + 1, WWRules.COLOUR[f].lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT, true)
	head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(head)
	var parts: Array = []
	for k in a["units"]:
		parts.append("%d %s" % [int(a["units"][k]), Loc.t(WWRules.UNIT_NAME.get(k, k))])
	var heroes: Array = war.heroes_with(String(a["id"])).map(func(h) -> String: return Loc.t(String(WWRules.hero(h).get("name", h))))
	var body := ", ".join(parts)
	if int(a["vet"]) > 0:
		body += "\n" + Loc.t("Veterans: +%d%% strength.") % int(a["vet"] * 10)
	if not heroes.is_empty():
		body += "\n" + Loc.t("Led by %s.") % ", ".join(heroes)
		for h in war.heroes_with(String(a["id"])):
			body += "\n  " + Loc.t(String(WWRules.hero(h).get("gift", "")))
	for ld in war.leaders_leading(String(a["id"])):
		body += "\n" + Loc.t("Led by the %s: +%d%% strength; its creatures are not hatched while it leads.") % [Loc.t(war.leader_name(ld)), int(round((war.numf("LEAD_BONUS") - 1.0) * 100))]
	var mine := f == war.current() and _local(f) and not war.d.has("fighting")
	if mine:
		body += "\n" + (Loc.t("It has marched this season.") if bool(a["moved"]) else Loc.t("It can march: tap a glowing region."))
	var l := UiStyle.text(body, fs, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(l)
	if mine and not busy:
		var row := HFlowContainer.new()          # (wraps: a Sire's LEADS IT buttons join the row)
		v.add_child(row)
		if String(a["id"]) != map.selected_army and not bool(a["moved"]):
			var pick: Button = main._button("MARCH WITH THIS ARMY", func() -> void: _select(String(a["id"]), String(a["at"])))
			pick.add_theme_font_size_override("font_size", fs)
			row.add_child(pick)
		var sp: Button = main._button("SPLIT IN TWO", func() -> void:
			if _send({"k": "split", "a": String(a["id"])}):
				return
			war.split(String(a["id"]))
			_select(map.selected_army, String(a["at"])))
		sp.add_theme_font_size_override("font_size", fs)
		sp.disabled = WWRules.units_count(a["units"]) < 2
		sp.tooltip_text = Loc.t("Half of each kind of soldier forms a second army here.")
		row.add_child(sp)
		# THE OWNER'S OPTION: a Sire sent to lead an attack (its creatures wait until it comes back)
		if war.has_leaders(f):
			for ld in war.leaders_at(String(a["at"]), f):
				if String(ld["kind"]) == "mother":
					continue
				var lid := String(ld["id"])
				var lb: Button = main._button(Loc.t("%s LEADS IT") % Loc.t(war.leader_name(ld)).to_upper(), func() -> void:
					if not _send({"k": "lead", "l": lid, "a": String(a["id"])}):
						war.lead(lid, String(a["id"]))
					_select(map.selected_army, String(a["at"])))
				lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				lb.add_theme_font_size_override("font_size", fs)
				lb.disabled = war.lead_problem(lid, String(a["id"])) != ""
				lb.tooltip_text = Loc.t("The Sire leads this army: +%d%% strength, but its creatures can't be hatched until it leaves the army in your own land.") % int(round((war.numf("LEAD_BONUS") - 1.0) * 100))
				row.add_child(lb)
			for ld in war.leaders_leading(String(a["id"])):
				var lid2 := String(ld["id"])
				var ub: Button = main._button("THE SIRE STAYS HERE", func() -> void:
					if not _send({"k": "unlead", "l": lid2}):
						war.unlead(lid2)
					_select(map.selected_army, String(a["at"])))
				ub.add_theme_font_size_override("font_size", fs)
				ub.disabled = war.unlead_problem(lid2) != ""
				ub.tooltip_text = Loc.t(war.unlead_problem(lid2)) if ub.disabled else Loc.t("The Sire leaves the army and stands here: its creatures can be hatched again.")
				row.add_child(ub)
	return v


func _build_words(b: Dictionary) -> String:
	var w: Array = []
	if bool(b.get("muster", false)):
		w.append(Loc.t("soldiers can be raised here"))
	if int(b.get("defence", 0)) > 0:
		w.append(Loc.t("+%d to its defence") % int(b["defence"]))
	if int(b.get("calm", 0)) > 0:
		w.append(Loc.t("-%d unrest a season") % int(b["calm"]))
	if float(b.get("income", 0.0)) > 0.0:
		w.append(Loc.t("+%d%% income") % int(round(float(b["income"]) * 100)))
	if bool(b.get("trade", false)):
		w.append(Loc.t("+10% more for each Trade Post next to it"))
	if bool(b.get("swamp", false)):
		w.append(Loc.t("the land becomes wet: the Clockwork rusts in it"))
	if WWRules.MEND_AT.get(war.current(), []).has(String(b["id"])):
		w.append(Loc.t("armies here get back 10% a season"))
	var txt := ", ".join(w)
	return (txt.substr(0, 1).to_upper() + txt.substr(1) + ".") if txt != "" else ""


func _action(title: String, words: String, problem: String, cb: Callable) -> Control:
	var v := VBoxContainer.new()
	var b: Button = main._button(title, cb)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(0, 42 if Settings.pc() else 50)
	b.add_theme_font_size_override("font_size", 15 if Settings.pc() else 17)
	b.disabled = problem != ""
	v.add_child(b)
	var l := UiStyle.text(words + ("  " + Loc.t(problem) if problem != "" else ""), 13 if Settings.pc() else 15, UiStyle.MUTED if problem == "" else UiStyle.BAD, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(l)
	return v


# ------------------------------------------------------------------ turns

## A side's turn begins: the banner for a player (what came in, what happened), or the computer plays.
func _start_turn(banner := true) -> void:
	if not is_inside_tree():
		return
	refresh()
	if String(war.d["winner"]) != "":
		_victory()
		return
	var f := war.current()
	if net and not _local(f):
		# online: another person's turn (they play it on their device), or a computer's (it runs on the host)
		busy = false
		refresh()
		if net.is_host and not war.is_human(f):
			busy = true
			refresh()
			_ai_next()
		elif net.is_host:
			seats_changed()
		return
	if war.is_human(f):
		busy = false
		refresh()
		if not banner:
			return
		var lines: Array = []
		var humans := war.players().values().filter(func(x) -> bool: return String(x) == "you").size()
		if net:
			humans = 1
		if humans > 1:
			lines.append(Loc.t("Pass the device to the player of %s.") % Loc.t(WWRules.NAME[f]))
		if war.settled():
			lines += _summary_lines(f)
		for e in war.d.get("report", []):
			if war.settled() and e is Array and String(e[0]).begins_with("Income %d gold"):
				continue          # (the summary has it)
			lines.append(WWWar.line_text(e))
		for e in _news():
			lines.append(e)
		if int(war.d["season"]) == 0:
			lines.append(Loc.t("New to this? Press HELP at the top at any time."))
		_banner(Loc.t("%s: %s's turn") % [WWRules.season_name(int(war.d["season"])), Loc.t(WWRules.NAME[f])], lines,
			WWRules.COLOUR[f], func() -> void:
				var caps := war.armies_of(f).filter(func(a) -> bool: return String(a["at"]) == war.capital(f))
				map.focus(war.capital(f), 1.8)
				_select(String(caps[0]["id"]) if not caps.is_empty() else "", war.capital(f)))
	else:
		busy = true
		refresh()
		_ai_next()


## What happened since this side last played (the log's newer lines, at most 10).
func _news() -> Array:
	var f := war.current()
	var seen := int(war.d.get("seen_" + f, 0))
	if net and not net.is_host:
		seen = net.seen_n          # (a guest's own count: the host's copy is not written by guests)
	var out: Array = []
	for e in war.d["log"]:
		if int(e.get("n", 0)) > seen:
			out.append(WWWar.line_text(e["line"]))
	war.d["seen_" + f] = int(war.d.get("log_n", 0))
	if net and not net.is_host:
		net.seen_n = int(war.d.get("log_n", 0))
	return out.slice(maxi(0, out.size() - 10))


func _ai_next() -> void:
	if _leave_wanted and is_inside_tree() and overlay == null:
		_leave_wanted = false
		busy = false
		war.save()
		if net:
			net.close()
			WWOnline.open_page(main)
			return
		show_setup(main)
		return
	if not is_inside_tree() or String(war.d["winner"]) != "":
		busy = false
		refresh()
		if String(war.d["winner"]) != "":
			_victory()
		return
	var r := WWAI.step(war)
	match String(r.get("kind", "")):
		"done":
			_next_side()
			return
		"move":
			map.selected_region = String(r.get("to", ""))
			if String(r.get("kind_move", "")) == "battle":
				_ask_battle(r["battle"], func() -> void: _ai_later())
				return
			if ["fought", "called_off", "retreated"].has(String(r.get("kind_move", ""))) and _involves_human(r.get("battle", {})):
				_toast(String(r.get("text", "")))
				if net:
					net.note("", String(r.get("text", "")))
			refresh()
			_ai_later()
		_:
			_ai_next.call_deferred()


func _ai_later() -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(STEP_WAIT).timeout.connect(_ai_next)


func _involves_human(b: Dictionary) -> bool:
	return not b.is_empty() and (war.is_human(String(b.get("att_f", ""))) or war.is_human(String(b.get("def_f", ""))))


func _end_turn() -> void:
	if busy or overlay != null:
		return
	_select("", "")
	if _send({"k": "end"}):
		return
	_next_side()


func _next_side() -> void:
	war.d["report"] = war.end_turn()
	war.save()
	map.selected_region = ""
	_start_turn()


func _leave() -> void:
	if net and not net.is_host:
		if overlay != null and is_instance_valid(overlay) and _pending.is_empty():
			_close_overlay()
			return
		main.ask("Leave the war? Your side waits for you: join the host's room again with its code to go on.", "LEAVE", func() -> void:
			net.close()
			WWOnline.open_page(main))
		return
	if not _pending.is_empty() and overlay != null and is_instance_valid(overlay):
		return          # (the battle question must be answered: CALL IT OFF / RETREAT is the way out)
	if overlay != null and is_instance_valid(overlay):
		_close_overlay()
		return
	var hp := find_child("WW_Help", false, false)
	if hp:
		hp.queue_free()
		return
	if busy:
		# (qa-click-sweep: it did nothing while a computer moved, and in a war of computers only it never worked: the
		# page could not be left; now it leaves after the move under way)
		if not _leave_wanted:
			_leave_wanted = true
			_toast(Loc.t("Leaving after this move..."))
		return
	war.save()
	if net:
		main.ask("Save the war and close its room? Your friends go back to their menus; host it again later from ONLINE and they join with the new code.", "SAVE & LEAVE", func() -> void:
			net.close()
			WWOnline.open_page(main))
		return
	show_setup(main)


# ------------------------------------------------------------------ battles

## The battle question: who meets whom, the odds, and the choices: FIGHT IT (the skirmish, against a computer's army),
## AUTO-RESOLVE, and A WAY OUT (docs/ww_call_off.md): the attacker may CALL IT OFF, the defender may RETREAT (or is told
## why it can't: a capital, NO WAY OUT).
func _ask_battle(b: Dictionary, then: Callable) -> void:
	_pending = b
	_after_battle = then
	if net and net.is_host:
		var who := String(b["att_f"]) if war.is_human(String(b["att_f"])) else String(b["def_f"])
		if not net.is_local(who):
			# online: the question goes to that side's player; the war waits for the answer (WWPage.remote_order)
			war.d["ask"] = {"b": b, "f": who}
			refresh()
			net.push_now()
			return
	_show_question(b)


## The battle question on this screen (a guest's answer goes to the host as an order).
func _show_question(b: Dictionary) -> void:
	var s := war.strengths(b)
	var att := war.army(String(b["att"]))
	var to := String(b["region"])
	var af := String(b["att_f"])
	var df := String(b["def_f"])
	var rn := Loc.t(String(WWRules.region(to)["name"]))
	var lines: Array = []
	if df == "":
		lines.append(Loc.t("%s attacks %s, held by its free militia.") % [Loc.t(WWRules.NAME[af]), rn])
	else:
		lines.append(Loc.t("%s attacks %s, held by %s.") % [Loc.t(WWRules.NAME[af]), rn, Loc.t(WWRules.NAME[df])])
	lines.append(Loc.t("Attacker: %s (strength %d with its bonuses).") % [_units_words(att["units"]), int(s["att"])])
	var du := {}
	for did in b["defs"]:
		for k in war.army(String(did))["units"]:
			du[k] = int(du.get(k, 0)) + int(war.army(String(did))["units"][k])
	lines.append(Loc.t("Defender: %s, and the region's guard %d (strength %d with its bonuses).") % [_units_words(du), int(s["guard"]), int(s["def"])])
	var me := af if war.is_human(af) else df
	if net and not net.is_host:
		me = net.my_side
	var chance := _chance(float(s["att"]), float(s["def"]))
	if me == df:
		chance = 100 - chance
	lines.append(Loc.t("If it is decided at once, your side wins about %d times in 100.") % chance)
	var fight := _fight_ok(b)
	if fight:
		lines.append(Loc.t("FIGHT IT: play the battle yourself on a %s map with exactly these armies; the survivors go back to the world map.") % Loc.t(war.biome_now(to)))
	var buttons: Array = []
	if me == af:
		lines.append(Loc.t("CALL IT OFF: your army turns back and stays in %s; nothing is lost, but its march this season is spent.") % Loc.t(String(WWRules.region(String(b["from"]))["name"])))
		buttons.append(["CALL IT OFF", func() -> void: _choose("call_off")])
	else:
		var why := war.retreat_problem(b)
		if why == "":
			lines.append(Loc.t("RETREAT: your army falls back to %s and loses %d%% of its men to the rear guard; %s is given up to %s.") % [
				Loc.t(String(WWRules.region(war.retreat_to(b))["name"])), int(round(war.numf("RETREAT_LOSS") * 100)), rn, Loc.t(WWRules.NAME[af])])
			buttons.append(["RETREAT", func() -> void: _choose("retreat")])
		else:
			lines.append(Loc.t(why))
	buttons.append(["AUTO-RESOLVE", func() -> void: _choose("resolve")])
	if fight:
		buttons.append(["FIGHT IT", func() -> void: _choose("fight")])
	_banner(Loc.t("BATTLE OF %s") % rn.to_upper(), lines, Color(0.75, 0.3, 0.2), Callable(), buttons)


## The battle question answered: CALL IT OFF, RETREAT, AUTO-RESOLVE or FIGHT IT (a guest's answer travels to the host).
func _choose(c: String) -> void:
	if net and not net.is_host:
		net.send_order({"k": "answer", "c": c})
		_pending = {}
		return
	match c:
		"call_off":
			_way_out(war.call_off(_pending))
		"retreat":
			if war.retreat_problem(_pending) == "":
				_way_out(war.retreat(_pending))
			else:
				_way_out(war.resolve(_pending))
		"fight":
			if not _fight_ok(_pending):
				_way_out(war.resolve(_pending))
				return
			var b := _pending
			_pending = {}
			if net:
				_after_battle = Callable()
				net.start_battle(b)          # (online: on the fighters' devices, docs/ww_online.md)
				refresh()
				return
			var wb := WWBattle.new()
			wb.war = war
			wb.battle = b
			war.d["resume_ai"] = not war.is_human(war.current())
			wb.begin(main)
		_:
			_way_out(war.resolve(_pending))


## FIGHT IT is offered: one side a person's and the other a computer's; online also between two persons (on their own
## devices: an online match).
func _fight_ok(b: Dictionary) -> bool:
	if war.fight_offered(b):
		return true
	return net != null and not (b.get("defs", []) as Array).is_empty() and war.is_human(String(b["att_f"])) and war.is_human(String(b["def_f"]))


## The battle question answered on the map (AUTO-RESOLVE, CALL IT OFF, RETREAT): the result, then the turn goes on.
func _way_out(res: Dictionary) -> void:
	_pending = {}
	if net:
		net.note("", String(res.get("text", "")))
	var nt := _note_to
	_note_to = ""
	_toast(String(res.get("text", "")))
	_note_to = nt
	var cb := _after_battle
	_after_battle = Callable()
	refresh()
	if war.check_win() != "":
		_victory()
		return
	if cb.is_valid():
		cb.call()


static func _chance(A: float, D: float) -> int:
	return WWWar.chance(A, D)


func _units_words(u: Dictionary) -> String:
	var parts: Array = []
	for k in u:
		parts.append("%d %s" % [int(u[k]), Loc.t(WWRules.UNIT_NAME.get(k, k))])
	return ", ".join(parts) if not parts.is_empty() else Loc.t("no army")


# ------------------------------------------------------------------ overlays

func _close_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null


## A panel over the map: a title, lines, and buttons [[label, callable]] (just OK when none).
func _banner(title: String, lines: Array, col: Color, on_ok: Callable, buttons: Array = []) -> void:
	_close_overlay()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	overlay = shade
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, col, 3, 12, 18.0))
	pan.custom_minimum_size = Vector2(minf(620, size.x - 40), 0)
	cc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pan.add_child(v)
	var t := UiStyle.heading(title, 26, col.lightened(0.45))
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var sc := ScrollContainer.new()
	var rows := 0
	var per := int((pan.custom_minimum_size.x - 40) / (8.5 if Settings.pc() else 9.5))
	for l in lines:
		rows += 1 + (String(l[1]) if l is Array else String(l)).length() / maxi(20, per) + (1 if l is Array else 0)          # (an icon line is taller)
	sc.custom_minimum_size = Vector2(0, mini(rows * (24 if Settings.pc() else 27) + 12, int(size.y * 0.55)))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	for l in lines:
		var lb := UiStyle.text(String(l[1]) if l is Array else String(l), 16 if Settings.pc() else 18, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if l is Array:
			# (a line with its icon: the turn summary)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			var ic := WWIcons.Icon.new(String(l[0]), 28.0 if Settings.pc() else 32.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(ic)
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(lb)
			lv.add_child(hb)
		else:
			lv.add_child(lb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	if buttons.is_empty():
		buttons = [["OK", on_ok]]
	for it in buttons:
		var cb: Callable = it[1]
		var b: Button = main._button(String(it[0]), func() -> void:
			_close_overlay()
			if cb.is_valid():
				cb.call())
		b.name = "WW_Btn_" + String(it[0]).replace(" ", "").replace("-", "")
		b.custom_minimum_size = Vector2(170, 52)
		if it == buttons[buttons.size() - 1]:
			UiStyle.primary(b)
		row.add_child(b)


func _toast(text: String) -> void:
	if text.strip_edges() == "":
		return
	if _note_to != "" and net:
		net.note(_note_to, text)          # (a guest's order: its result is told on its own screen)
		return
	var l := UiStyle.text(text, 18 if Settings.pc() else 20, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(Color(0.1, 0.08, 0.06, 0.92), UiStyle.TRIM, 2, 8, 10.0))
	p.add_child(l)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.offset_top = 70
	p.custom_minimum_size = Vector2(minf(560, size.x - 40), 0)
	p.offset_left = -p.custom_minimum_size.x * 0.5
	p.offset_right = p.custom_minimum_size.x * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


func _show_log() -> void:
	var lines: Array = []
	var lg: Array = war.d["log"]
	for i in range(lg.size() - 1, maxi(-1, lg.size() - 30), -1):
		lines.append(WWRules.season_name(int(lg[i]["s"])) + ": " + WWWar.line_text(lg[i]["line"]))
	_banner(Loc.t("WHAT HAPPENED (newest first)"), lines, UiStyle.TRIM, Callable())


func _victory() -> void:
	busy = false
	refresh()
	var wf := String(war.d["winner"])
	var lines: Array = []
	for f in war.d["order"]:
		lines.append(Loc.t("%s: %d regions, %d key regions%s.") % [Loc.t(WWRules.NAME[f]), war.regions_of(f).size(), war.key_count(f), "" if war.alive(f) else Loc.t(" (fallen)")])
	var title := Loc.t("%s WINS THE WAR") % Loc.t(WWRules.NAME.get(wf, "No one")).to_upper() if wf != "none" else Loc.t("NO ONE WINS THE WAR")
	_banner(title, lines, WWRules.COLOUR.get(wf, UiStyle.TRIM), Callable(),
		[["LOOK AT THE MAP", func() -> void: pass], ["BACK TO THE WARS", func() -> void:
			if net:
				net.close()
				WWOnline.open_page(main)
				return
			show_setup(main)]])


# ------------------------------------------------------------------ help (plain words)

const HELP := [
	["WHAT THIS IS", "A war for the whole world. Each side holds regions; each turn is one season. On your turn you march your armies, raise soldiers and put up buildings, then press END TURN. The computers then play their turns quickly."],
	["ARMIES", "An army is a disc on the map in its side's colour; the number is its strength (the worth of its soldiers in gold). A gold ring means it can still march this season. Tap it, then tap a glowing region next to it. A dotted line is a sea lane between two ports: armies may sail along it (one crossing in ten meets a storm and loses a fifth of its men)."],
	["BATTLES", "Marching into a region held by another side, or by free militia, starts a battle. If both sides have armies and one is yours, you choose: FIGHT IT (play it yourself as a skirmish on a map of that kind of land, with exactly the armies on the world map, and the survivors are carried back) or AUTO-RESOLVE (decided at once: strength against strength, the defender's bonus, the land, a little luck). The loser falls back to a region of its own next door, or is lost. Winners become veterans: +10% strength a rank, up to three."],
	["A WAY OUT", "The battle question shows your odds. Attacking, CALL IT OFF turns your army back: it stays where it was and loses nothing, but its march this season is spent. Defending, RETREAT takes your army to the safest region of yours next door, losing a tenth of its men, and gives the region up. A capital is never given up, and with no free region of yours next door there is no way out. A march into a region with no army in it asks first only when you would probably lose. The computers retreat and call off too when it is hopeless."],
	["DEFENCE", "A defender gets +20% (+35% at a capital), and the region's own guard: its worth x 250, a capital 1,500 more (less as the war goes on), and a Fort, Works or Nest adds 400. Capitals are hard to take. An army far from its capital fights a little weaker (its supply lines are long)."],
	["MONEY", "Each region pays gold every season (its worth x 50, less where your side lives badly). The more land you hold, the less each new region adds. Armies cost 8% of their worth a season to keep, and regions far from your capital cost more (a sea crossing counts as two steps)."],
	["UNREST", "Regions far from your capital (or from your nearest Fort, Works or Nest), or in a climate your side hates, grow restless; a big empire is restless everywhere. Above 40 a region may rise and become free again. An army standing there, a Church, a Regulator or a Nest calm it."],
	["THE SIDES", "THE CROWN (purple) holds Rome; it fights a little better in temperate land and dislikes the jungle and the desert; Churches calm its lands, Forts raise its soldiers. THE CLOCKWORK (red) holds Nuremberg; it fights a little better in temperate land and earns as well in the cold; it RUSTS in wet land and the jungle (10% a season, 5% at each sea crossing), and its Trade Posts earn more side by side. THE BROOD (green) is the creatures of its Queen in the Amazon; it CAN'T LIVE IN THE COLD (30% a season, and it can't hold cold land), it fights well in the jungle and the wetlands, its creatures hunt men well (+25% against the Crown, +5% against the Clockwork) but a tenth die in the ships' holds at each sea crossing, and its Swamps turn land wet."],
	["SETTLEMENTS AND BUILDINGS", "(In wars started since the settlements came.) Every region has a settlement: a village, a town, a city, a great city (the Brood's are swamps). It has building slots, one more than its size. Tap one of your regions, then BUILD...: each building has three tiers (Farms, Estates, Great Estates...), each costs gold and takes seasons, and a region builds one thing at a time. A building's tier can't be higher than the settlement's: GROW the settlement for more slots, more income and a stronger guard. Economy buildings earn, military ones raise soldiers, walls defend (guns, Pendulums, Ballistas and Brutes break walls), order buildings calm. The Brood has no buildings: its creatures root instead (Rootmaws, Mound Turtles, rooted Sires, egg beds, Mist Toads). A region taken loses its buildings and one size."],
	["RAISING SOLDIERS", "(Settlement wars.) A regiment is raised only where a building raises it: the Crown's Barracks, Horse Breeder and Foundry; the Clockwork's Light Works and Heavy Works; the Brood's rooted Tyrant and Venom Sires. Each raises one regiment a season (more at its higher tiers, and cheaper at the last), and its second tier raises a new kind (Dragoons, Mortars, Netters, Spring Ballistas, Tyrant and Venom Challengers). The region's panel shows which building each regiment needs."],
	["MARCHING", "(Settlement wars.) An army has two marching steps a season: tap it and the regions it can reach glow, each with the steps it costs; the route to the one under the pointer is drawn. It walks on only through your own land; marching into another side's or free land ends the march (a battle), and a sea crossing takes both steps."],
	["WINNING", "A side whose capital is taken is out of the war (for the Brood: the Queen is dead). The war ends when one side is left, or (by the setup) when a side holds 8 of the 15 key regions (the diamonds; capitals are stars), and always at the last season: then the most land wins."],
	["SAVING", "The war is saved at the end of every turn. SAVE & LEAVE goes back to your wars; CONTINUE there brings it back."],
]


static func show_help(m: Node, parent: Control) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.name = "WW_Help"
	parent.add_child(shade)
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 30 if Settings.pc() else 14)
	shade.add_child(mc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, UiStyle.TRIM, 2, 12, 18.0))
	mc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiStyle.heading("HOW THE WORLD WAR WORKS", 28, UiStyle.TRIM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(t)
	var close: Button = m._button("CLOSE", func() -> void: shade.queue_free())
	close.custom_minimum_size = Vector2(130, 46)
	close.name = "WW_HelpClose"
	head.add_child(close)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	sc.add_child(body)
	for it in HELP:
		body.add_child(UiStyle.heading(String(it[0]), 19, UiStyle.TRIM))
		var l := UiStyle.text(Loc.t(String(it[1])), 16 if Settings.pc() else 18, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(l)


## Whose painted map the war shows (owner 2026-12-03): the side playing now if a person plays it, else the first side a
## person plays (computers alone: the first side, so the map does not change every turn). Crown = the King's map,
## Clockwork = the brass map, Brood = the chart.
func _skin_side(f: String) -> String:
	if net and _mine() != "":
		return _mine()          # (online: always your own side's map)
	if war.is_human(f):
		return f
	for g in war.d["order"]:
		if war.is_human(String(g)):
			return String(g)
	return String(war.d["order"][0])


# ------------------------------------------------------------------ online (WWNet, docs/ww_online.md)

## Is this side played on this screen? (a person's side; online only this device's own)
func _local(f: String) -> bool:
	if not war.is_human(f):
		return false
	return net == null or net.is_local(f)


## This device's own side online ("" offline or none).
func _mine() -> String:
	if net == null:
		return ""
	return net.my_side


func _side_words(f: String) -> String:
	if f == "":
		return Loc.t("the free militia")
	if net and war.is_human(f):
		return net.who_text(f)
	return Loc.t(WWRules.NAME.get(f, f))


func _key() -> String:
	return "%d/%d" % [int(war.d["season"]), int(war.d["turn"])]


## A guest: an order goes to the host instead of being applied here (true: sent).
func _send(o: Dictionary) -> bool:
	if net and not net.is_host:
		net.send_order(o)
		return true
	return false


## Host: a guest's order, applied with the same rules (and the same code) as on this screen. Its results go back to it.
func remote_order(f: String, o: Dictionary) -> void:
	var k := String(o.get("k", ""))
	if String(war.d["winner"]) != "":
		return
	if k == "answer":
		var ask: Dictionary = war.d.get("ask", {})
		if ask.is_empty() or String(ask.get("f", "")) != f:
			return
		_pending = ask["b"]
		war.d.erase("ask")
		_note_to = f
		_choose(String(o.get("c", "resolve")))
		_note_to = ""
		refresh()
		net.push_now()
		return
	if f != war.current() or war.d.has("ask") or war.d.has("fighting") or busy:
		net.note(f, "Not your turn now.")
		return
	_note_to = f
	match k:
		"move":
			_march(String(o.get("a", "")), String(o.get("to", "")))
		"build":
			if not war.build(String(o.get("r", "")), String(o.get("b", ""))):
				_toast(war.build_problem(String(o.get("r", "")), String(o.get("b", ""))))
		"recruit":
			if war.recruit(String(o.get("r", "")), String(o.get("g", ""))).is_empty():
				_toast(war.recruit_problem(String(o.get("r", "")), String(o.get("g", ""))))
		"raze":
			if not war.raze(String(o.get("r", "")), String(o.get("b", ""))):
				_toast(war.raze_problem(String(o.get("r", "")), String(o.get("b", ""))))
		"split":
			var a := war.army(String(o.get("a", "")))
			if not a.is_empty() and String(a["f"]) == f:
				war.split(String(a["id"]))
		"lmove":
			war.leader_move(String(o.get("l", "")), String(o.get("to", "")))
		"lead":
			war.lead(String(o.get("l", "")), String(o.get("a", "")))
		"unlead":
			war.unlead(String(o.get("l", "")))
		"lgrow":
			war.leader_grow(String(o.get("l", "")))
		"lhatch":
			war.hatch_leader(String(o.get("kind", "")))
		"end":
			_note_to = ""
			_select("", "")
			_next_side()
			net.push_now()
			return
	_note_to = ""
	if map.selected_region != "":
		_fill_card(map.selected_region)
	refresh()
	net.push_now()


## A guest: the host sent the war again. The map and the card follow; a new turn starts here (the banner when it is
## ours), the battle question when it is put to us, the end when the war is won.
func state_arrived(w: WWWar, banner := true) -> void:
	if not is_inside_tree():
		return
	war = w
	map.war = w
	if map.selected_army != "" and war.army(map.selected_army).is_empty():
		map.selected_army = ""
		map.targets = []
	if map.selected_army != "":
		_select(map.selected_army, map.selected_region)
	elif card.visible and map.selected_region != "":
		_fill_card(map.selected_region)
	refresh()
	if String(war.d["winner"]) != "":
		if not _won_shown:
			_won_shown = true
			_victory()
		return
	var ask: Dictionary = war.d.get("ask", {})
	if not ask.is_empty() and String(ask.get("f", "")) == net.my_side:
		if not _asked:
			_asked = true
			_pending = ask["b"]
			_show_question(ask["b"])
		return
	if _asked:
		_asked = false
		_pending = {}
		if overlay != null and is_instance_valid(overlay):
			_close_overlay()
	var k := _key()
	if k != _turn_key:
		_turn_key = k
		_start_turn(banner)


## Host: a player came or went: the hint, and when it is the turn of a side whose player is gone, the question of
## whether to wait or hand the side to the computer.
func seats_changed() -> void:
	if not is_inside_tree() or net == null:
		return
	refresh()
	if not net.is_host:
		return
	var f := war.current()
	if war.is_human(f) and not net.is_local(f) and not net.is_here(f) and String(war.d["winner"]) == "" and overlay == null and _away_asked != f + _key():
		_away_asked = f + _key()
		_banner(Loc.t("%s IS AWAY") % net.who_text(f).to_upper(), [
			Loc.t("It is their turn, but they are not in the room. The war waits for them: tell them the room's code (%s) to come back.") % net.code,
			Loc.t("Or the computer plays their side from now on (Normal).")], WWRules.COLOUR[f], Callable(),
			[["HAND TO THE COMPUTER", func() -> void:
				net.hand_to_computer(f)
				_start_turn(false)], ["WAIT", func() -> void: pass]])


## Online: a battle between two persons is being set up on this device (its match's room opens or is joined).
func battle_waiting(fb: Dictionary, role: String) -> void:
	if not is_inside_tree():
		return
	_toast(Loc.t("To the battlefield: the battle of %s starts when both players are there.") % Loc.t(String(WWRules.region(String(fb["region"]))["name"])) if role != "" else "")
	refresh()


## Host: a battle's result arrived (from a guest's device) or was applied here: the turn goes on.
func battle_reported(res: Dictionary) -> void:
	if not is_inside_tree():
		return
	_toast(String(res.get("text", "")))
	refresh()
	if war.check_win() != "":
		_victory()
		return
	_start_turn(false)


## Online: the room is gone (the host closed it, or the connection was lost): say so, then back to the ONLINE page.
func room_lost(why: String) -> void:
	if not is_inside_tree():
		return
	busy = false
	var lines := [Loc.t(why)]
	if net and not net.is_host:
		lines.append(Loc.t("The war is kept on the host's device. When the host opens its room again, join with the new code: you sit at your side again."))
	_banner(Loc.t("THE WAR'S ROOM CLOSED"), lines, UiStyle.TRIM, func() -> void:
		if net and is_instance_valid(net):
			if net.is_host and net.war:
				net.war.save()
			net.close()
		WWOnline.open_page(main))


# ------------------------------------------------------------------ THE SETTLEMENTS (rules version 4, docs/world_war_revamp.md)

## The region panel with settlements: the settlement and its numbers, the BUILDING SLOTS (tap one: the building
## browser), the construction under way, GROW THE SETTLEMENT, RAISE SOLDIERS (each regiment and the building that
## raises it), and the armies.
func _fill_card4(rid: String) -> void:
	var pc: bool = Settings.pc()
	var fs := 15 if pc else 17
	var r := WWRules.region(rid)
	var o := war.owner(rid)
	var f := war.current()
	var reg: Dictionary = war.d["regions"][rid]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	card_box.add_child(head)
	var ic := WWIcons.Icon.new(WWBuild.main_id(o), 52.0 if pc else 58.0)
	ic.pips = war.tier(rid)
	ic.pips_max = WWBuild.max_tier(rid, o != "" and war.capital(o) == rid)
	ic.dim = o == ""
	head.add_child(ic)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	var t := UiStyle.heading(Loc.t(String(r["name"])), 24, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hv.add_child(t)
	var tags: Array = [Loc.t(WWBuild.main_name(o, war.tier(rid)))]
	for ff in war.d["factions"]:
		if war.alive(ff) and war.capital(ff) == rid:
			tags.append(Loc.t("capital"))
	if WWRules.is_key(rid):
		tags.append(Loc.t("key region"))
	if bool(r.get("port", false)):
		tags.append(Loc.t("port"))
	var comma := ", "
	var sub := UiStyle.text(comma.join(tags) + "  ·  " + Loc.t(WWRules.NAME[o]), fs - 1, WWRules.COLOUR[o].lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT)
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(sub)
	var x: Button = main._button("X", func() -> void: _select("", ""))
	x.custom_minimum_size = Vector2(40, 36)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(x)
	# the numbers, each with its sign
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 12)
	card_box.add_child(stats)
	if o != "":
		stats.add_child(_stat("income", "+%d" % int(war.region_income(rid, o)), Loc.t("Gold a season from this region.")))
		if rid != war.capital(o):
			var u := int(reg["unrest"])
			stats.add_child(_stat("unrest", str(u), Loc.t("Unrest (0-100): from 40 it may rise and break free."), UiStyle.BAD if u >= 40 else (Color(1, 0.8, 0.4) if u >= 25 else UiStyle.TEXT)))
		stats.add_child(_stat("defence", str(int(war.region_guard(rid))), Loc.t("The region's own guard, before any army: its walls, its size, a capital's guard.")))
		var nr := 0
		for sl in reg.get("slots", []):
			nr += int(WWBuild.tier_of(o, String(sl["b"]), int(sl["t"])).get("raise_n", 0))
		if war.has_leaders(o):
			nr = 0
			for l in war.leaders_at(rid, o):
				nr += war.leader_n(l)
		if war.cut_off(rid):
			nr = 0
		if nr > 0:
			stats.add_child(_stat("raise", str(nr), Loc.t("Regiments its buildings can raise a season.")))
		var md := maxf(war.numf("MEND") if rid == war.capital(o) else 0.0, WWBuild.best(reg, o, "mend"))
		if md > 0.0:
			stats.add_child(_stat("mend", "%d%%" % int(round(md * 100)), Loc.t("Armies here get back this share of their men a season.")))
	else:
		stats.add_child(_stat("defence", str(int(reg["guard"])), Loc.t("Free land, held by its own militia.")))
	# THE CLOCKWORK'S CHAIN (rules version 6): said plainly where it bites
	if war.cut_off(rid):
		var cut := UiStyle.text(Loc.t("CUT OFF FROM THE MAINSPRING: no unbroken chain of Clockwork land joins this region to Nuremberg or to a Mainspring. It earns %d%% of its gold, builds at half speed and raises no soldiers. Take back a region between, or build a Mainspring here.") % int(round(war.numf("CW_CUT_INCOME") * 100)), fs - 1, UiStyle.BAD, HORIZONTAL_ALIGNMENT_LEFT)
		cut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cut.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		card_box.add_child(cut)
	elif o == "clockwork" and war.link_on():
		var lk := UiStyle.text(Loc.t("Linked to the mainspring: its works run in full."), fs - 2, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		lk.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		card_box.add_child(lk)
	var land := UiStyle.text(Loc.t(BIOME_WORDS.get(war.biome_now(rid), "")), fs - 1, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	land.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	land.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card_box.add_child(land)
	var mine := o == f and _local(f) and not busy and String(war.d["winner"]) == "" and not war.d.has("fighting")
	# the slots
	if o != "":
		var used: Array = reg.get("slots", [])
		var n := WWBuild.slots_for(war.tier(rid))
		var nmax := WWBuild.slots_for(WWBuild.max_tier(rid, war.capital(o) == rid))
		card_box.add_child(UiStyle.heading(Loc.t("BUILDINGS (%d of %d slots)") % [used.size(), n], 18, UiStyle.TRIM))
		var grid := HFlowContainer.new()
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		card_box.add_child(grid)
		var cons: Dictionary = reg.get("cons", {})
		for i in nmax:
			if i < used.size():
				var b := String(used[i]["b"])
				var bt := int(used[i]["t"])
				var prog := -1.0
				if String(cons.get("b", "")) == b:
					prog = 1.0 - float(cons["left"]) / maxf(1.0, float(WWBuild.tier_of(o, b, int(cons["t"])).get("turns", 1)))
				grid.add_child(_slot(b, bt, Loc.t(String(WWBuild.tier_of(o, b, bt).get("name", b))), prog, mine, func() -> void: _open_browser(rid, b)))
			elif i == used.size() and String(cons.get("b", "")) != "" and WWBuild.has(reg, String(cons["b"])) == 0 and String(cons["b"]) != WWBuild.main_id(o):
				var cb := String(cons["b"])
				grid.add_child(_slot(cb, 0, Loc.t(String(WWBuild.tier_of(o, cb, 1).get("name", cb))), 1.0 - float(cons["left"]) / maxf(1.0, float(WWBuild.tier_of(o, cb, 1).get("turns", 1))), mine, func() -> void: _open_browser(rid, "")))
			elif i < n:
				grid.add_child(_slot("slot", 0, Loc.t("empty"), -1.0, mine, func() -> void: _open_browser(rid, "")))
			else:
				grid.add_child(_slot("lock", 0, Loc.t(WWBuild.main_name(o, mini(4, war.tier(rid) + (i - n) + 1))), -1.0, false, Callable()))
		if not cons.is_empty():
			var td := WWBuild.tier_of(o, String(cons["b"]), int(cons["t"]))
			var cl := UiStyle.text(Loc.t("Being built: %s, %d season(s) left.") % [Loc.t(String(td.get("name", ""))), int(cons["left"])], fs - 1, Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_LEFT)
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			card_box.add_child(cl)
		if mine:
			var row := HFlowContainer.new()          # (wraps on a narrow card: GROW TO BROOD MIRE is long)
			card_box.add_child(row)
			var bb: Button = main._button("BUILD...", func() -> void: _open_browser(rid, ""))
			bb.add_theme_font_size_override("font_size", fs)
			bb.name = "WW_Build"
			UiStyle.primary(bb)
			row.add_child(bb)
			var nt := war.tier(rid) + 1
			if nt <= WWBuild.max_tier(rid, war.capital(o) == rid):
				var mid := WWBuild.main_id(o)
				var gb: Button = main._button(Loc.t("GROW TO %s (%d gold, %d seasons)") % [Loc.t(WWBuild.main_name(o, nt)).to_upper(), war.build_cost(rid, mid), int(WWBuild.MAIN_COST[nt][1])], func() -> void:
					if _send({"k": "build", "r": rid, "b": mid}):
						return
					war.build(rid, mid)
					_fill_card(rid)
					refresh())
				gb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				gb.add_theme_font_size_override("font_size", fs - 1)
				gb.disabled = war.build_problem(rid, mid) != ""
				gb.tooltip_text = Loc.t(war.build_problem(rid, mid)) if gb.disabled else Loc.t("A bigger settlement: one more building slot, more income and defence.")
				gb.name = "WW_Grow"
				row.add_child(gb)
	# raising soldiers
	if o != "" and war.has_leaders(o):
		_leaders_box(rid, o, mine, fs)
	if mine:
		var raises := war.raises_at(rid, f)
		card_box.add_child(UiStyle.heading("HATCH CREATURES" if war.has_leaders(f) else "RAISE SOLDIERS", 18, UiStyle.TRIM))
		for rg in war.regiments(f):
			var gid := String(rg["id"])
			var units: Dictionary = rg["units"]
			var k0: String = units.keys()[0]
			var desc := Loc.t("%d %s, strength %d.") % [int(units[k0]), Loc.t(WWRules.UNIT_NAME[k0]), WWRules.regiment_cost(rg)]
			if raises.has(gid) and not war.cut_off(rid):
				var ch := String(raises[gid])
				desc += "  " + Loc.t("Raised by the %s (%d more this season).") % [Loc.t(war.src_name(rid, f, ch)), war.raise_left_src(rid, f, ch)]
				card_box.add_child(_action(Loc.t("%s  (%d gold)") % [Loc.t(String(rg["name"])), war.recruit_cost(rid, gid)], desc,
					war.recruit_problem(rid, gid), func() -> void:
						if _send({"k": "recruit", "r": rid, "g": gid}):
							return
						war.recruit(rid, gid)
						_select(map.selected_army, rid)))
			else:
				var by := war.raised_by(f, gid)
				var by_name := WWBuild.leader_name(String(by[0]).substr(1), int(by[1])) if String(by[0]).begins_with("@") else String(WWBuild.tier_of(f, String(by[0]), int(by[1])).get("name", "?"))
				var why := Loc.t("%s: needs a %s here.") % [Loc.t(String(rg["name"])), Loc.t(by_name)]
				if war.cut_off(rid):
					why = Loc.t("%s: none while this region is cut off.") % Loc.t(String(rg["name"]))
				elif war.has_leaders(f):
					why = Loc.t(String(rg["name"])) + ": " + Loc.t(war.recruit_problem(rid, gid))
				var need := UiStyle.text(why, fs - 2, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
				need.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				need.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				card_box.add_child(need)
	# the armies here
	for a in war.armies_at(rid):
		card_box.add_child(_army_box(a, fs))


## One number with its sign (and a tooltip).
func _stat(icon: String, value: String, tip: String, col := UiStyle.TEXT) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	hb.tooltip_text = tip
	hb.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic := WWIcons.Icon.new(icon, 22.0 if Settings.pc() else 26.0, false)
	ic.tooltip_text = tip
	hb.add_child(ic)
	var l := UiStyle.text(value, 16 if Settings.pc() else 18, col, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hb.add_child(l)
	return hb


## A building slot: its icon with its tier, the name under it; a tap opens the building browser.
func _slot(id: String, t: int, label: String, progress: float, active: bool, cb: Callable) -> Control:
	var pc: bool = Settings.pc()
	var b := Button.new()
	b.custom_minimum_size = Vector2(62, 78) if pc else Vector2(70, 86)
	b.flat = true
	b.disabled = not active
	b.tooltip_text = label
	b.name = "WW_Slot_" + id
	b.focus_mode = Control.FOCUS_NONE
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			Sfx.play_any(["ui/click", "click"])
			cb.call())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	var ic := WWIcons.Icon.new(id, 50.0 if pc else 56.0, id != "slot" and id != "lock")
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if t > 0 and WWBuild.chain(WWBuild.side_of(id), id).size() > 0:
		ic.pips = t
		ic.pips_max = 3
	ic.progress = progress
	ic.dim = id == "lock"
	v.add_child(ic)
	var l := UiStyle.text(label, 11 if pc else 12, UiStyle.MUTED if id in ["slot", "lock"] else UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return b


## What a tier does, in plain words.
func _tier_words(f: String, td: Dictionary) -> String:
	var w: Array = []
	if float(td.get("income", 0.0)) > 0.0:
		w.append(Loc.t("+%d%% income") % int(round(float(td["income"]) * 100)))
	if int(td.get("gold", 0)) > 0:
		w.append(Loc.t("+%d gold a season") % int(td["gold"]))
	if int(td.get("defence", 0)) > 0:
		w.append(Loc.t("+%d to its defence") % int(td["defence"]))
	if float(td.get("calm", 0.0)) > 0.0:
		w.append(Loc.t("-%d unrest a season") % int(td["calm"]))
	if float(td.get("mend", 0.0)) > 0.0:
		w.append(Loc.t("armies here get back %d%% a season") % int(round(float(td["mend"]) * 100)))
	if not (td.get("raise", []) as Array).is_empty():
		var names: Array = []
		for g in td["raise"]:
			names.append(Loc.t(String(WWRules.regiment(f, String(g)).get("name", g))))
		w.append(Loc.t("raises %s (%d a season)") % [", ".join(names), int(td.get("raise_n", 1))])
	if float(td.get("cheap", 0.0)) > 0.0:
		w.append(Loc.t("its regiments cost %d%% less") % int(round(float(td["cheap"]) * 100)))
	if bool(td.get("seat", false)):
		w.append(Loc.t("unrest around is counted from here"))
	if bool(td.get("trade", false)):
		w.append(Loc.t("+10% more for each one next to it"))
	if bool(td.get("norust", false)):
		w.append(Loc.t("armies here never rust"))
	if float(td.get("upkeep", 0.0)) > 0.0:
		w.append(Loc.t("armies here cost %d%% less upkeep") % int(round(float(td["upkeep"]) * 100)))
	if bool(td.get("hide", false)):
		w.append(Loc.t("the enemy can't see the strength of armies here"))
	if td.has("storm"):
		w.append(Loc.t("no storms at sea from here") if float(td["storm"]) <= 0.0 else Loc.t("half the storms at sea from here"))
	var txt := ", ".join(w)
	return (txt.substr(0, 1).to_upper() + txt.substr(1) + ".") if txt != "" else ""


## THE BUILDING BROWSER: every chain of the side by category, what its next tier costs and does, its whole ladder,
## BUILD / UPGRADE (or why not), PULL DOWN for one standing.
func _open_browser(rid: String, focus := "") -> void:
	_close_overlay()
	var f := war.owner(rid)
	if f == "" or not _local(war.current()) or f != war.current():
		return
	var pc: bool = Settings.pc()
	var reg: Dictionary = war.d["regions"][rid]
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.name = "WW_Browser"
	add_child(shade)
	overlay = shade
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, (60 if side in ["left", "right"] else 30) if pc else 10)
	shade.add_child(mc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, WWRules.COLOUR[f], 3, 12, 14.0))
	mc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiStyle.heading(Loc.t("BUILD IN %s") % Loc.t(String(WWRules.region(rid)["name"])).to_upper(), 24, UiStyle.TRIM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(t)
	var close: Button = main._button("CLOSE", func() -> void:
		_close_overlay()
		_fill_card(rid))
	close.custom_minimum_size = Vector2(120, 44)
	close.name = "WW_BrowserClose"
	head.add_child(close)
	var info := UiStyle.text(Loc.t("%s: %d of %d slots used, gold %d. One thing is built at a time; a building's tier can't be higher than the settlement's.") % [
		Loc.t(WWBuild.main_name(f, war.tier(rid))), (reg["slots"] as Array).size(), WWBuild.slots_for(war.tier(rid)), war.gold(f)], 14 if pc else 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(info)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	sc.add_child(body)
	var focus_row: Control = null
	for cat in WWBuild.CATS:
		var chs: Array = war.chains(f).filter(func(c) -> bool: return String(c["cat"]) == cat)
		if chs.is_empty():
			continue
		body.add_child(UiStyle.heading(Loc.t(WWBuild.CAT_NAME[cat]).to_upper(), 18, WWBuild.CAT_COLOUR[cat].lightened(0.3)))
		for c in chs:
			var row := _browser_row(rid, f, c)
			body.add_child(row)
			if String(c["id"]) == focus:
				focus_row = row
	if focus_row:
		(func() -> void:
			await get_tree().process_frame
			if is_instance_valid(sc) and is_instance_valid(focus_row):
				sc.ensure_control_visible(focus_row)).call_deferred()


func _browser_row(rid: String, f: String, c: Dictionary) -> Control:
	var pc: bool = Settings.pc()
	var reg: Dictionary = war.d["regions"][rid]
	var bid := String(c["id"])
	var have := WWBuild.has(reg, bid)
	var nt := WWBuild.next_of(reg, f, bid)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL_LIGHT, WWBuild.CAT_COLOUR[String(c["cat"])].darkened(0.2) if have > 0 else UiStyle.TRIM_DIM, 1, 8, 8.0))
	pan.name = "WW_Chain_" + bid
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pan.add_child(hb)
	var ic := WWIcons.Icon.new(bid, 58.0 if pc else 64.0)
	ic.pips = have
	ic.pips_max = (c["tiers"] as Array).size()
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	hb.add_child(v)
	# the ladder: Farms > Estates > Great Estates (the ones standing marked)
	var ladder: Array = []
	var ts: Array = c["tiers"]
	for i in ts.size():
		ladder.append(("✓ " if i < have else "") + Loc.t(String(ts[i]["name"])))
	var arrow := "  ›  "
	var lt := UiStyle.text(arrow.join(ladder), 15 if pc else 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(lt)
	var td: Dictionary = ts[mini(maxi(nt, 1), ts.size()) - 1] if nt > 0 else ts[have - 1]
	var words := UiStyle.text((Loc.t("Next, %s:") % Loc.t(String(td["name"])) if nt > 0 else Loc.t("Built in full:")) + " " + _tier_words(f, td), 13 if pc else 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(words)
	var prob := war.build_problem(rid, bid) if nt > 0 else ""
	if prob != "" and nt > 0:
		var pl := UiStyle.text(Loc.t(prob), 13 if pc else 15, UiStyle.BAD, HORIZONTAL_ALIGNMENT_LEFT)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(pl)
	var bv := VBoxContainer.new()
	bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(bv)
	if nt > 0:
		var label := Loc.t("BUILD") if have == 0 else Loc.t("UPGRADE")
		var two := "%s\n%d · %s"
		var b: Button = main._button(two % [label, int(td["cost"]), Loc.t("%d season(s)") % int(td["turns"])], func() -> void:
			if _send({"k": "build", "r": rid, "b": bid}):
				_close_overlay()
				return
			war.build(rid, bid)
			_close_overlay()
			_fill_card(rid)
			refresh())
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(130 if pc else 140, 56)
		b.add_theme_font_size_override("font_size", 14 if pc else 16)
		b.disabled = prob != ""
		b.name = "WW_BuildBtn_" + bid
		if not b.disabled:
			UiStyle.primary(b)
		bv.add_child(b)
	if have > 0:
		var rz: Button = main._button("PULL DOWN", func() -> void:
			main.ask(Loc.t("Pull down the %s? Its slot is free at once; nothing is paid back.") % Loc.t(String(ts[have - 1]["name"])), "PULL DOWN", func() -> void:
				if _send({"k": "raze", "r": rid, "b": bid}):
					_close_overlay()
					return
				war.raze(rid, bid)
				_close_overlay()
				_fill_card(rid)
				refresh()))
		rz.custom_minimum_size = Vector2(130 if pc else 140, 40)
		rz.add_theme_font_size_override("font_size", 13 if pc else 15)
		rz.disabled = war.raze_problem(rid, bid) != ""
		rz.name = "WW_Raze_" + bid
		bv.add_child(rz)
	return pan


## THE TURN SUMMARY (the turn banner's first lines): the treasury, what was finished and what is still being built,
## regions with an empty slot and nothing under way, restless regions, where soldiers can be raised.
func _summary_lines(f: String) -> Array:
	var out: Array = []
	var fd: Dictionary = war.d["factions"][f]
	out.append(["income", Loc.t("Treasury %d gold: %d came in, %d went on armies and far lands.") % [war.gold(f), int(fd.get("income_last", 0)), int(fd.get("upkeep_last", 0))]])
	var sm: Dictionary = war.d.get("summary", {})
	if String(sm.get("f", "")) != f:
		return out
	for b in sm.get("built", []):
		out.append([String(b[1]), Loc.t("Finished in %s: %s.") % [Loc.t(String(WWRules.region(String(b[0]))["name"])), Loc.t(String(WWBuild.tier_of(f, String(b[1]), int(b[2])).get("name", "")))]])
	for g in sm.get("going", []):
		out.append(["build", Loc.t("Being built in %s: %s, %d season(s) left.") % [Loc.t(String(WWRules.region(String(g[0]))["name"])), Loc.t(String(WWBuild.tier_of(f, String(g[1]), int(g[2])).get("name", ""))), int(g[3])]])
	var idle: Array = sm.get("idle", [])
	if not idle.is_empty():
		out.append(["slot", Loc.t("%d of your regions have an empty building slot and nothing being built: %s.") % [idle.size(), ", ".join(idle.slice(0, 5).map(func(r) -> String: return Loc.t(String(WWRules.region(String(r))["name"]))))]])
	var rs: Array = sm.get("restless", [])
	if not rs.is_empty():
		out.append(["unrest", Loc.t("Restless (unrest 30 or more): %s. An army there or an order building calms it.") % ", ".join(rs.slice(0, 5).map(func(r) -> String: return Loc.t(String(WWRules.region(String(r))["name"]))))])
	var cut: Array = sm.get("cut", [])
	if not cut.is_empty():
		out.append(["cog_press", Loc.t("Cut off from the mainspring (little gold, slow work, no soldiers): %s.") % ", ".join(cut.slice(0, 5).map(func(r) -> String: return Loc.t(String(WWRules.region(String(r))["name"]))))])
	var musters := war.regions_of(f).filter(func(r) -> bool: return war.is_muster(r, f))
	if war.has_leaders(f):
		var away: Array = war.leaders_of(f).filter(func(l) -> bool: return String(l.get("army", "")) != "").map(func(l) -> String: return Loc.t(war.leader_name(l)))
		out.append(["mother", Loc.t("The Brood hatches where its Mother and Sires stand: %d of your regions.") % musters.size() + ("  " + Loc.t("Away leading armies: %s.") % ", ".join(away) if not away.is_empty() else "")])
		return out
	out.append(["raise", Loc.t("Soldiers can be raised in %d of your regions.") % musters.size()])
	return out


## THE BROOD'S LEADERS in a region's card (rules version 6): the Mother and the Sires standing here, what they hatch,
## WALK, GROW, and at the Mother, HATCH A NEW SIRE.
func _leaders_box(rid: String, o: String, mine: bool, fs: int) -> void:
	var here: Array = war.leaders_at(rid, o)
	var is_mother := rid == war.capital(o)
	if here.is_empty() and not (mine and is_mother):
		return
	card_box.add_child(UiStyle.heading("THE MOTHER AND THE SIRES", 18, UiStyle.TRIM))
	for l in here:
		var lid := String(l["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card_box.add_child(row)
		var ic := WWIcons.Icon.new(String(l["kind"]), 46.0 if Settings.pc() else 52.0)
		ic.pips = int(l["t"])
		ic.pips_max = 3
		if not (l.get("grow", {}) as Dictionary).is_empty():
			var gr: Dictionary = l["grow"]
			ic.progress = 1.0 - float(gr["left"]) / maxf(1.0, float(WWBuild.LEADER_COST[int(gr["t"])][1]))
		row.add_child(ic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var kinds: Array = WWBuild.leader_raise(String(l["kind"]), int(l["t"])).map(func(g) -> String: return Loc.t(String(WWRules.regiment(o, String(g)).get("name", g))))
		var words := Loc.t("%s: hatches %s here, %d a season.") % [Loc.t(war.leader_name(l)), ", ".join(kinds), war.leader_n(l)]
		if String(l["kind"]) == "mother":
			words += "  " + Loc.t("Where she stands is the Brood's capital: if she falls, the Brood is broken.")
		elif String(l["kind"]) != "mother":
			words += "  " + Loc.t("It guards its ground (+%d) and may lead an army.") % int(war.numf("LEADER_GUARD"))
		if not (l.get("grow", {}) as Dictionary).is_empty():
			words += "  " + Loc.t("Growing: %d season(s) left.") % int(l["grow"]["left"])
		elif int(l["t"]) < 3:
			words += "  " + Loc.t("It may grow into the %s.") % Loc.t(WWBuild.leader_name(String(l["kind"]), int(l["t"]) + 1))
		var lt := UiStyle.text(words, fs - 1, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(lt)
		if not mine:
			continue
		var br := HFlowContainer.new()
		v.add_child(br)
		var wb: Button = main._button("WALK", func() -> void: _select("", rid, lid))
		wb.add_theme_font_size_override("font_size", fs - 1)
		wb.disabled = war.leader_reach(lid).is_empty()
		wb.tooltip_text = Loc.t("It walks through your own land (two steps a season): tap a glowing region.") if not wb.disabled else Loc.t("Nowhere to walk this season.")
		br.add_child(wb)
		if int(l["t"]) < 3:
			var nt := int(l["t"]) + 1
			var gb: Button = main._button(Loc.t("GROW (%d gold, %d seasons)") % [war.leader_grow_cost(lid), int(WWBuild.LEADER_COST[nt][1])], func() -> void:
				if not _send({"k": "lgrow", "l": lid}):
					war.leader_grow(lid)
				_fill_card(rid)
				refresh())
			gb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			gb.add_theme_font_size_override("font_size", fs - 1)
			gb.disabled = war.leader_grow_problem(lid) != ""
			gb.tooltip_text = Loc.t(war.leader_grow_problem(lid)) if gb.disabled else Loc.t("One more regiment a season; new kinds when grown once, 15% cheaper when grown twice.")
			br.add_child(gb)
	# a new Sire (one of each kind) hatched at the Mother
	if mine and is_mother:
		for kind in WWBuild.LEADER_ORDER:
			if kind == "mother" or not war.leader_by_kind(o, kind).is_empty():
				continue
			var k := String(kind)
			var hb: Button = main._button(Loc.t("HATCH A %s (%d gold)") % [Loc.t(WWBuild.leader_name(k, 1)).to_upper(), WWBuild.LEADER_HATCH], func() -> void:
				if not _send({"k": "lhatch", "kind": k}):
					war.hatch_leader(k)
				_fill_card(rid)
				refresh())
			hb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			hb.add_theme_font_size_override("font_size", fs - 1)
			hb.disabled = war.hatch_leader_problem(k) != ""
			hb.tooltip_text = Loc.t(war.hatch_leader_problem(k)) if hb.disabled else Loc.t("A new Sire hatches here at the Mother; it fathers its own creatures wherever it stands, from next season.")
			card_box.add_child(hb)
