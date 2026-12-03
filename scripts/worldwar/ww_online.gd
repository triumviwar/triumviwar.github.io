class_name WWOnline
extends Control
## PLAY > WORLD WAR > ONLINE (docs/ww_online.md): the page to host a war for friends on other devices (its setup and
## which side is yours), to join a friend's war with its code, and to host again a war hosted before; then THE WAR'S
## ROOM: its code, each side and who plays it, START THE WAR. The war itself is WWPage with WWNet.

const WHO_CYCLE := ["you", "easy", "normal", "hard", "off"]
const WHO_LABEL := {"you": "A PERSON", "easy": "EASY COMPUTER", "normal": "NORMAL COMPUTER", "hard": "HARD COMPUTER", "off": "NOT IN THIS WAR"}

static var setup := {"players": {"crown": "you", "clockwork": "you", "brood": "normal"}, "win": "capitals",
	"seasons": WWRules.SEASON_LIMIT, "heroes": true}
static var mine := "crown"
static var last_note := ""

var main: Node
var net: WWNet
var _box: VBoxContainer
var _room := false


## The ONLINE page: the war's room when one is open, else hosting and joining.
static func open_page(m: Node) -> WWOnline:
	var root: Control = m._page()
	m._backdrop.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var p := WWOnline.new()
	p.main = m
	p.name = "WWOnline"
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(p)
	var wn: Variant = m.get("ww_net")
	if wn is WWNet and is_instance_valid(wn):
		p.net = wn
		if p.net.started:
			# (the war is under way: its page)
			WWPage.show_war(m, p.net.war)
			return null
		p._watch()
	p._draw_page()
	return p


func _watch() -> void:
	if not net.changed.is_connected(_on_changed):
		net.changed.connect(_on_changed)
		net.failed.connect(_on_failed)


func _on_changed() -> void:
	if not is_inside_tree():
		return
	if net and is_instance_valid(net) and net.started:
		_unwatch()
		if not net.is_host:
			return          # (a guest's war page opens with the war's first state: WWNet)
		WWPage.show_war(main, net.war)
		return
	_draw_page()


func _on_failed(why: String) -> void:
	if not is_inside_tree():
		return
	last_note = why
	_unwatch()
	if net and is_instance_valid(net):
		net.close()
	net = null
	_draw_page()


func _unwatch() -> void:
	if net and is_instance_valid(net) and net.changed.is_connected(_on_changed):
		net.changed.disconnect(_on_changed)
		net.failed.disconnect(_on_failed)


func _exit_tree() -> void:
	_unwatch()


func _frame(title: String, back_cb: Callable) -> VBoxContainer:
	for c in get_children():
		c.queue_free()
	var pc: bool = Settings.pc()
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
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
	var t := UiStyle.heading(title, 38, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var help: Button = main._button("HOW TO PLAY", func() -> void: WWPage.show_help(main, self))
	help.custom_minimum_size = Vector2(170, 46)
	head.add_child(help)
	var back: Button = main._button("BACK" if not _room else "LEAVE", back_cb)
	back.name = "WWO_Back"
	back.custom_minimum_size = Vector2(130, 46)
	head.add_child(back)
	main._set_back(back)
	_box = box
	return box


func _text(t: String, sz := 16, col := UiStyle.TEXT) -> Label:
	var pc: bool = Settings.pc()
	var l := UiStyle.text(Loc.t(t), sz if pc else sz + 2, col, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


func _draw_page() -> void:
	_room = net != null and is_instance_valid(net)
	if _room:
		_draw_room()
	else:
		_draw_home()


# ------------------------------------------------------------------ hosting and joining

func _relay_ok() -> bool:
	return not Settings.relay_url.contains("YOURNAME") and Settings.relay_url.strip_edges() != ""


func _draw_home() -> void:
	var box := _frame("WORLD WAR ONLINE", func() -> void:
		main.menu_group = "ww"
		main.show_menu())
	box.add_child(_text("Play one world war with friends on other devices, each of you a side. One of you hosts: the war is kept on the host's device and goes on when you meet again. The others join with the room's code. Turns go one side after another; you watch the others' marches on your own map."))
	var note := _text(last_note, 16, UiStyle.BAD)
	note.name = "WWO_Note"
	last_note = ""
	# your name
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 10)
	box.add_child(nr)
	var nl := UiStyle.text(Loc.t("YOUR NAME"), 17 if Settings.pc() else 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nr.add_child(nl)
	var nm := LineEdit.new()
	nm.name = "WWO_Name"
	nm.max_length = 20
	nm.text = WWNet.saved_name()
	nm.placeholder_text = Loc.t("Your name (your friends see it)")
	nm.custom_minimum_size = Vector2(300, 48)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiStyle.touch_text(nm, "Your name (your friends see it)")
	nm.text_changed.connect(func(t: String) -> void: WWNet.save_name(t))
	nr.add_child(nm)
	# a new war to host
	box.add_child(UiStyle.heading("HOST A WAR", 22, UiStyle.TRIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var pc: bool = Settings.pc()
	var side_hold: Array = [null]          # (YOUR SIDE's button, made below: the sides' buttons update it)
	var fix_mine := func() -> void:
		if String(setup["players"].get(mine, "off")) != "you":
			for f in WWRules.FACTIONS:
				if String(setup["players"][f]) == "you":
					mine = f
					break
	for f in WWRules.FACTIONS:
		var l := UiStyle.text(Loc.t(WWRules.NAME[f]), 17 if pc else 19, WWRules.COLOUR[f].lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		grid.add_child(l)
		var b: Button = main._button(WHO_LABEL[setup["players"][f]], func() -> void: pass)
		b.name = "WWO_Who_" + f
		b.custom_minimum_size = Vector2(250, 46)
		b.pressed.connect(func() -> void:
			var i := WHO_CYCLE.find(String(setup["players"][f]))
			setup["players"][f] = WHO_CYCLE[(i + 1) % WHO_CYCLE.size()]
			b.text = WHO_LABEL[setup["players"][f]]
			fix_mine.call()
			if side_hold[0]:
				(side_hold[0] as Button).text = Loc.t(WWRules.NAME[mine]).to_upper())
		grid.add_child(b)
	fix_mine.call()
	grid.add_child(_text("YOUR SIDE", 17))
	var side_btn: Button = main._button(Loc.t(WWRules.NAME[mine]).to_upper(), func() -> void: pass)
	side_hold[0] = side_btn
	side_btn.name = "WWO_Mine"
	side_btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	side_btn.custom_minimum_size = Vector2(250, 46)
	side_btn.pressed.connect(func() -> void:
		var people: Array = WWRules.FACTIONS.filter(func(x: String) -> bool: return String(setup["players"][x]) == "you")
		if people.is_empty():
			return
		mine = people[(people.find(mine) + 1) % people.size()]
		side_btn.text = Loc.t(WWRules.NAME[mine]).to_upper())
	grid.add_child(side_btn)
	grid.add_child(_text("HOW TO WIN", 17))
	var wb: Button = main._button(WWPage.WIN_LABEL[setup["win"]], func() -> void: pass)
	wb.custom_minimum_size = Vector2(250, 46)
	wb.pressed.connect(func() -> void:
		var i := WWRules.WIN_KINDS.find(String(setup["win"]))
		setup["win"] = WWRules.WIN_KINDS[(i + 1) % WWRules.WIN_KINDS.size()]
		wb.text = WWPage.WIN_LABEL[setup["win"]])
	grid.add_child(wb)
	grid.add_child(_text("THE LAST SEASON", 17))
	var sb: Button = main._button(WWPage._limit_label(int(setup["seasons"])), func() -> void: pass)
	sb.custom_minimum_size = Vector2(250, 46)
	sb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sb.pressed.connect(func() -> void:
		var i := WWRules.SEASON_CHOICES.find(int(setup["seasons"]))
		setup["seasons"] = WWRules.SEASON_CHOICES[(i + 1) % WWRules.SEASON_CHOICES.size()]
		sb.text = WWPage._limit_label(int(setup["seasons"])))
	grid.add_child(sb)
	grid.add_child(_text("STORY HEROES", 17))
	var hb: Button = main._button("ON" if setup["heroes"] else "OFF", func() -> void: pass)
	hb.custom_minimum_size = Vector2(250, 46)
	hb.pressed.connect(func() -> void:
		setup["heroes"] = not bool(setup["heroes"])
		hb.text = "ON" if setup["heroes"] else "OFF")
	grid.add_child(hb)
	box.add_child(_text("A PERSON is a friend's side (or yours): two or three people. The others are computers, played on the host's device.", 14, UiStyle.MUTED))
	var host: Button = main._button("HOST THIS WAR", func() -> void:
		var n := 0
		var people := 0
		for f in WWRules.FACTIONS:
			if String(setup["players"][f]) != "off":
				n += 1
			if String(setup["players"][f]) == "you":
				people += 1
		if n < 2:
			note.text = Loc.t("At least two sides must be in the war.")
			return
		if people < 2:
			note.text = Loc.t("An online war needs at least two people: make a second side A PERSON.")
			return
		if not _relay_ok():
			note.text = Loc.t("Set the relay address on the ONLINE page first.")
			return
		_open_host(func(w: WWNet) -> void: w.host_new(main, Settings.relay_url, setup.duplicate(true), mine)))
	host.name = "WWO_Host"
	host.custom_minimum_size = Vector2(260, 54)
	host.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.primary(host)
	box.add_child(host)
	# join
	box.add_child(UiStyle.heading("JOIN A FRIEND'S WAR", 22, UiStyle.TRIM))
	var jr := HBoxContainer.new()
	jr.add_theme_constant_override("separation", 10)
	box.add_child(jr)
	var cd := LineEdit.new()
	cd.name = "WWO_Code"
	cd.max_length = 8
	cd.placeholder_text = Loc.t("ROOM CODE")
	cd.custom_minimum_size = Vector2(220, 52)
	cd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiStyle.touch_text(cd, "ROOM CODE")
	jr.add_child(cd)
	var join: Button = main._button("JOIN", func() -> void:
		var c := cd.text.strip_edges().to_upper()
		if c.length() < 4:
			note.text = Loc.t("Type the code your friend gave you.")
			return
		if not _relay_ok():
			note.text = Loc.t("Set the relay address on the ONLINE page first.")
			return
		_open_host(func(w: WWNet) -> void: w.join(main, Settings.relay_url, c)))
	join.name = "WWO_Join"
	join.custom_minimum_size = Vector2(150, 52)
	jr.add_child(join)
	# wars hosted before
	var wars := WWNet.online_wars()
	if not wars.is_empty():
		box.add_child(UiStyle.heading("YOUR ONLINE WARS (you host them)", 22, UiStyle.TRIM))
		for wd in wars.slice(0, 6):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			box.add_child(row)
			var names: Array = []
			var on: Dictionary = wd["online"]
			for f in wd["players"]:
				var who := String(on.get("seats", {}).get(f, ""))
				if String(wd["players"][f]) == "you":
					names.append(Loc.t(WWRules.NAME[f]) + " (" + (who if who != "" else Loc.t("a person")) + ")")
				else:
					names.append(Loc.t(WWRules.NAME[f]) + " (" + Loc.t(String(WHO_LABEL.get(String(wd["players"][f]), ""))).to_lower() + ")")
			var l := _text(Loc.t("%s, season %d") % [WWRules.season_name(int(wd["season"])), int(wd["season"]) + 1] + "\n" + ", ".join(names), 14)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var path := String(wd["path"])
			var cont: Button = main._button("HOST AGAIN", func() -> void:
				if not _relay_ok():
					note.text = Loc.t("Set the relay address on the ONLINE page first.")
					return
				var w := WWWar.load_from(path)
				if w:
					_open_host(func(n: WWNet) -> void: n.host_resume(main, Settings.relay_url, w)))
			cont.name = "WWO_Resume"
			cont.custom_minimum_size = Vector2(170, 48)
			row.add_child(cont)
	box.add_child(note)


## A room is opened (hosted or joined) by `how` on a new WWNet kept on Main.
func _open_host(how: Callable) -> void:
	var w := WWNet.new()
	w.name = "WWNet"
	main.add_child(w)
	main.set("ww_net", w)
	w.my_name = WWNet.saved_name()
	net = w
	_watch()
	how.call(w)
	_draw_page()


# ------------------------------------------------------------------ the war's room

func _draw_room() -> void:
	var box := _frame("THE WAR'S ROOM", func() -> void:
		_unwatch()
		net.close()
		net = null
		_draw_page())
	var pc: bool = Settings.pc()
	var cl := UiStyle.text(Loc.t("ROOM CODE: %s") % net.code, 30, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT, true)
	cl.name = "WWO_RoomCode"
	cl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(cl)
	var st := _text(net.status, 16, UiStyle.MUTED)
	st.name = "WWO_Status"
	box.add_child(st)
	var players: Dictionary = net.war.players() if net.war else net.setup.get("players", {})
	if net.war:
		box.add_child(_text(Loc.t("A war hosted before: %s, season %d. Each friend sits at their old side by their name.") % [WWRules.season_name(int(net.war.d["season"])), int(net.war.d["season"]) + 1], 15, UiStyle.TEXT))
	box.add_child(UiStyle.heading("THE SIDES", 22, UiStyle.TRIM))
	for f in WWRules.FACTIONS:
		var who := String(players.get(f, "off"))
		if who == "off":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var l := UiStyle.text(Loc.t(WWRules.NAME[f]), 19 if pc else 21, WWRules.COLOUR[f].lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, true)
		l.custom_minimum_size = Vector2(200, 0)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(l)
		var line := ""
		var free := false
		if who != "you":
			line = Loc.t(WHO_LABEL.get(who, who)).to_lower()
		else:
			var s: Dictionary = net.seats.get(f, {})
			var nm := String(s.get("name", ""))
			var here := net.is_here(f)
			if f == net.my_side:
				line = Loc.t("YOU") + (" (" + nm + ")" if nm != "" else "")
			elif here:
				line = nm if nm != "" else Loc.t("a friend")
			elif nm != "":
				line = Loc.t("%s (not here yet)") % nm
				free = true
			else:
				line = Loc.t("waiting for a player")
				free = true
		var wl := _text(line, 17)
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(wl)
		if not net.is_host and free and f != net.my_side:
			var take: Button = main._button("TAKE THIS SIDE", func() -> void: net.take_seat(f))
			take.name = "WWO_Take_" + f
			take.custom_minimum_size = Vector2(200, 46)
			row.add_child(take)
	if net.is_host:
		var note := _text("", 16, UiStyle.BAD)
		var resumed := net.war != null
		var go: Button = main._button("GO ON WITH THE WAR" if resumed else "START THE WAR", func() -> void:
			var why := net.start_war()
			if why != "":
				note.text = Loc.t(why))
		go.name = "WWO_Start"
		go.custom_minimum_size = Vector2(280, 56)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		UiStyle.primary(go)
		if not resumed and not net.all_seated():
			note.text = Loc.t("Waiting for every person's side to have its player. Tell your friends the code.")
		elif resumed and not net.all_seated():
			note.text = Loc.t("Not everyone is back yet. You may go on: an absent friend's side waits for them on its turn.")
		box.add_child(go)
		box.add_child(note)
	else:
		box.add_child(_text("The host starts the war. Keep this page open.", 15, UiStyle.MUTED))
