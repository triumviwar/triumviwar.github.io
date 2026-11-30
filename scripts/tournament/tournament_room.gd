class_name TournamentRoom
extends RefCounted
## THE TOURNAMENT ROOM (job tournament-room, docs/tournament_room.md; the owner 2026-11-30: "You know when you create an
## online room and inside the room you can choose things? I want tournament creation to be like that also. We create a
## tournament and we can already see the bracket but we can change it, we can add ai players, we can change format, maps
## all the options."). MAKE A TOURNAMENT opens a tournament at once with sensible settings; until START THE TOURNAMENT
## it is a ROOM: the entrants as SEATS (open, a person, a computer, closed; Tournament "seats"), every rule changed in
## place, the map pool's cards, and the BRACKET AS IT WILL BE DRAWN beside them (a throwaway copy started with the open
## seats as stand-ins: preview()), redrawn on every change. Desktop: settings on the left, the bracket on the right.
## Phone: tabs. Players who joined by code see the same room read-only, with their own name and faction to change.
## The drawing is done with TournamentPage's own helpers (`p`), so it looks like the rest of the tournament pages.

const SECTIONS := [["entrants", "ENTRANTS"], ["rules", "RULES"], ["maps", "MAPS"], ["bracket", "BRACKET"]]
const LEVELS := ["easy", "normal", "hard", "brutal"]
const FACS := ["crown", "clockwork", "brood", "random"]
## The room's first size and format (the owner's example: "8 entrants, single elimination, Bo3, a default map pool").
const FIRST_SIZE := 8

## The section shown (desktop: entrants / rules / maps on the left, the bracket always on the right; phone: one of four).
static var section := "entrants"
static var _scroll_keep := {}

var p: TournamentPage
var t: Tournament
var _sc: ScrollContainer
var _bv: BracketView
var _maps_seen: Array = []


# ================================================================== making one

## A new tournament with the room's defaults: online when a relay is set (offline otherwise), single elimination, best
## of 3 (the final too), bans then random, factions locked for a series, random seeding, no check-in, no time limit,
## the default map pool, 8 open seats.
static func make_new(online_ok: bool) -> Tournament:
	var tt := Tournament.make(Loc.t("My tournament"), {"mode": "online" if online_ok else "offline", "format": "single", "bo": 3,
		"bo_final": 3, "map_rule": "veto", "loser_picks": true, "factions": "series", "seeding": "random", "checkin": false,
		"groups": 2, "advance": 2, "swiss_rounds": 0, "time_limit": 0, "team_size": 1, "team_rule": "fixed"})
	tt.make_seats(FIRST_SIZE)
	return tt


## THE BRACKET AS IT WILL BE: a copy of the tournament with every open seat filled by a stand-in ("open seat"), every
## partly filled team made whole, everyone checked in, then started. With random seeding the draw is the tournament's own
## dice (Tournament.rng_for), so once every seat is filled the copy is exactly the bracket START will draw.
## Returns [Tournament or null, the reason it can't be drawn yet].
static func preview(src: Tournament) -> Array:
	var c := Tournament.from_dict(src.d)
	if c.d["state"] != "signup":
		return [src, ""]
	c.d["checkin"] = false
	if not c.d.has("seats"):
		c.make_seats(c.players().size())
	var ts := c.team_size()
	var fixed := ts > 1 and String(c.d.get("team_rule", "fixed")) == "fixed"
	for s in c.seat_list():
		if s["state"] != "open":
			continue
		var pid := c.add_player(Loc.t("open seat"), "", "human", "", int(s["i"]))
		if pid >= 0:
			c.player(pid)["open"] = true
	for q in c.players():
		q["checked"] = true
		if fixed:
			if not q.has("members"):
				q["members"] = []
			while (q["members"] as Array).size() < ts:
				(q["members"] as Array).append({"name": "?", "faction": "", "who": "human", "plan": "", "key": "", "pid": int(q["id"])})
			if q.get("open", false):
				q["faction"] = ""
	# (the pool doesn't shape the bracket: an empty or unfit pool is told apart, the bracket still drawn)
	var fit: Array = (c.d["maps"] as Array).filter(func(x) -> bool: return c.map_fits(String(x)))
	c.d["maps"] = fit if not fit.is_empty() else ["greenhold" if ts == 1 else MapGen.all_ids().filter(func(x) -> bool: return c.map_fits(String(x)))[0]]
	var prob := c.start_problem()
	if prob != "":
		return [null, prob]
	c.start()
	return [c, ""]


## The pool kept at the start: only maps the type (and an online tournament) can use; none left = the first six that fit.
static func fit_maps(tt: Tournament, ids: Array) -> Array:
	var ok := func(id: String) -> bool:
		return Tournament.map_holds(id, tt.team_size()) and not (id.begins_with("custom:") and String(tt.d["mode"]) == "online")
	var keep: Array = (tt.d["maps"] as Array).filter(func(x) -> bool: return ok.call(String(x)))
	if keep.is_empty():
		keep = ids.filter(func(x) -> bool: return ok.call(String(x))).slice(0, 6)
	return keep


# ================================================================== the room's changes (no screen: the tests call these)

## A new computer entrant in an open seat (`seat` -1: the first open one). Plans are dealt round the championship
## field so a room filled with computers mixes factions and plans. A team tournament with fixed teams: a whole computer
## team. Returns its id (Tournament.WAIT: no open seat).
static func add_computer(tt: Tournament, seat := -1, faction := "", plan := "", level := "hard") -> int:
	var k := tt.players().filter(func(q) -> bool: return not tt.is_human(q)).size()
	var ts := tt.team_size()
	var fixed := ts > 1 and String(tt.d.get("team_rule", "fixed")) == "fixed"
	if not fixed:
		var e: Array = TournamentPage.DEFAULT_FIELD[(k * 5) % TournamentPage.DEFAULT_FIELD.size()]
		var f := faction if faction != "" else String(e[0])
		var s := plan if plan != "" else (String(e[1]) if f == String(e[0]) else "optimal")
		return tt.add_player(_unique(tt, "%s %s" % [Loc.t(f.capitalize()), Loc.t(String(AI.STRATEGIES[s]["name"]))]), f, level, s, seat)
	var mbs: Array = []
	for j in ts:
		var e2: Array = TournamentPage.DEFAULT_FIELD[(k * ts + j) * 5 % TournamentPage.DEFAULT_FIELD.size()]
		var f2 := faction if faction != "" else String(e2[0])
		var s2 := plan if plan != "" else (String(e2[1]) if f2 == String(e2[0]) else "optimal")
		mbs.append({"name": "%s %s" % [Loc.t(f2.capitalize()), Loc.t(String(AI.STRATEGIES[s2]["name"]))], "faction": f2, "who": level, "plan": s2})
	var pid := tt.add_player(_unique(tt, Loc.t("Computers %d") % (k + 1)), "random", "human", "", seat)
	if pid < 0:
		return pid
	var q := tt.player(pid)
	q["members"] = []
	for mb in mbs:
		(q["members"] as Array).append(Tournament._member(String(mb["name"]), String(mb["faction"]), String(mb["who"]), String(mb["plan"]), pid))
	tt._team_fields(q)
	return pid


## A person by name in an open seat (offline: someone playing by the organiser's side). A fixed-team tournament: a team
## of that many people, "Player 1", "Player 2"... to be renamed in place.
static func add_person(tt: Tournament, name: String, faction := "random", seat := -1) -> int:
	var ts := tt.team_size()
	if ts > 1 and String(tt.d.get("team_rule", "fixed")) == "fixed":
		var pid := tt.add_player(_unique(tt, name), "random", "human", "", seat)
		if pid < 0:
			return pid
		var q := tt.player(pid)
		q["members"] = []
		for j in ts:
			(q["members"] as Array).append(Tournament._member(Loc.t("Player %d") % (j + 1), faction, "human", "", pid))
		tt._team_fields(q)
		return pid
	return tt.add_player(_unique(tt, name), faction, "human", "", seat)


## Every open seat filled with computers. Returns how many were added.
static func fill_computers(tt: Tournament) -> int:
	var n := 0
	while tt.has_seats() and tt.seat_count("open") > 0:
		if add_computer(tt) < 0:
			break
		n += 1
	return n


static func _unique(tt: Tournament, nm: String, skip := -999) -> String:
	var base := nm.strip_edges().substr(0, 21)
	var out := base
	var n := 2
	while tt.players().any(func(q) -> bool: return int(q["id"]) != skip and String(q["name"]).to_lower() == out.to_lower()):
		out = "%s %d" % [base, n]
		n += 1
	return out


## THE TYPE changed (1v1 <-> teams) or how teams are made: the entrants follow. A computer entrant becomes a computer
## team of the new size (its plan, faction and level for each member) or, back to 1v1, its first member; a person keeps
## its seat (alone in a team the others join by name; back to 1v1 the team's first person). Drawn teams: every member
## becomes an entrant of its own (more seats if needed). Returns "" or why it can't change now.
static func retype(tt: Tournament, old_ts: int, old_rule: String) -> String:
	var ts := tt.team_size()
	var rule := String(tt.d.get("team_rule", "fixed"))
	var was_fixed := old_ts > 1 and old_rule == "fixed"
	var fixed := ts > 1 and rule == "fixed"
	# online people can't be split or merged by the organiser: refuse while a team holds two people or more
	if String(tt.d["mode"]) == "online" and was_fixed and not fixed:
		for q in tt.players():
			if q.has("members") and (q["members"] as Array).filter(func(x) -> bool: return String(x["who"]) == "human").size() > 1:
				tt.d["team_size"] = old_ts
				tt.d["team_rule"] = old_rule
				return "Teams of people have joined: remove them first, or keep the type."
	if was_fixed and not fixed:
		if ts > 1:
			# fixed -> drawn: every member an entrant of its own
			var mbs_all: Array = []
			for q in tt._by_seed():
				for mb in tt.members(q):
					mbs_all.append(mb)
			for q in tt.players().duplicate():
				tt.remove_player(int(q["id"]))
			if tt.seat_count("open") < mbs_all.size():
				tt.set_size(tt.d["seats"].size() + mbs_all.size() - tt.seat_count("open"))
			for mb in mbs_all:
				var np := tt.add_player(String(mb["name"]), String(mb["faction"]), String(mb["who"]), String(mb["plan"]))
				if np >= 0 and String(mb.get("key", "")) != "":
					tt.player(np)["key"] = String(mb["key"])
		else:
			# teams -> 1v1: the team's first member plays (a computer team: its first computer)
			for q in tt.players():
				if q.has("members") and not (q["members"] as Array).is_empty():
					var m0: Dictionary = q["members"][0]
					q["name"] = String(m0["name"]) if String(m0["who"]) == "human" else String(q["name"])
					q["faction"] = String(m0["faction"])
					q["who"] = String(m0["who"])
					q["plan"] = String(m0["plan"])
					if String(m0.get("key", "")) != "":
						q["key"] = String(m0["key"])
				q.erase("members")
	elif fixed:
		for q in tt.players():
			if not q.has("members"):
				var m1 := Tournament._member(String(q["name"]), String(q["faction"]), String(q["who"]), String(q["plan"]), int(q["id"]))
				if String(q.get("key", "")) != "":
					m1["key"] = String(q["key"])
				q["members"] = [m1]
			var mbs: Array = q["members"]
			if mbs.size() > ts:
				q["members"] = mbs.slice(0, ts)
			elif String(q["who"]) != "human":
				# a computer team: as many computers as the type needs, like its first
				var m0: Dictionary = mbs[0]
				while (q["members"] as Array).size() < ts:
					(q["members"] as Array).append(Tournament._member("%s %d" % [String(q["name"]).substr(0, 20), (q["members"] as Array).size() + 1],
						String(m0["faction"]), String(m0["who"]), String(m0["plan"]), int(q["id"])))
			elif String(tt.d["mode"]) != "online":
				# an offline team of people: the others by number, to be renamed
				while (q["members"] as Array).size() < ts:
					(q["members"] as Array).append(Tournament._member(Loc.t("Player %d") % ((q["members"] as Array).size() + 1), "random", "human", "", int(q["id"])))
			tt._team_fields(q)
	tt._touch()
	return ""


## Is the person or computer at `mb` a computer?
static func is_cpu(mb: Dictionary) -> bool:
	return String(mb.get("who", "human")) != "human"


# ================================================================== the screen

static func open(page: TournamentPage) -> TournamentRoom:
	var r := TournamentRoom.new()
	r.p = page
	r.t = page.t
	return r


func org() -> bool:
	return p.role == "organiser"


## Something changed: saved, the desk's players hear it at their next look, everything redrawn (the bracket first).
func changed(touch := true) -> void:
	if touch:
		t._touch()
	p._save()
	p._draw_tour()


func draw() -> void:
	t = p.t
	if org() and not t.d.has("seats"):
		t.make_seats(maxi(t.players().size(), FIRST_SIZE))
		p._save()
	if is_instance_valid(_sc):
		_scroll_keep[section] = _sc.scroll_vertical
	var box := p._clear()
	var pc := p._pc()
	# the top: the name (the organiser types it), START, BACK
	var hd := HBoxContainer.new()
	hd.add_theme_constant_override("separation", 10)
	box.add_child(hd)
	if org():
		var nm := LineEdit.new()
		nm.name = "Tour_RoomName"
		nm.text = String(t.d["name"])
		nm.max_length = 40
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.custom_minimum_size = Vector2(200, 52)
		nm.add_theme_font_size_override("font_size", p._fs(24))
		nm.tooltip_text = Loc.t(TournamentPage.ROW_TIPS["NAME"])
		UiStyle.touch_text(nm, "NAME")
		var commit := func(_x = null) -> void:
			var s := nm.text.strip_edges()
			if s != "" and s != String(t.d["name"]):
				t.d["name"] = s
				t._touch()
				p._save()
		nm.text_submitted.connect(commit)
		nm.focus_exited.connect(commit)
		hd.add_child(nm)
	else:
		var tl := UiStyle.heading(String(t.d["name"]), 34 if pc else 30, UiStyle.TRIM)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.clip_text = true
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hd.add_child(tl)
	if org():
		var prob := start_problem()
		var go := p._btn("START THE TOURNAMENT", func() -> void: start(), 260 if pc else 200)
		go.name = "Tour_Start"
		UiStyle.primary(go)
		go.disabled = prob != ""
		if prob != "":
			go.tooltip_text = Loc.t(TournamentPage.BTN_TIPS["START THE TOURNAMENT"]) + "\n\n" + Loc.t(prob)
		hd.add_child(go)
	var back := p._btn("BACK", func() -> void: p._home(), 130)
	back.name = "Tour_Back"
	hd.add_child(back)
	p.main._set_back(back)
	# the line under it: what kind, the code, the desk
	var info := HFlowContainer.new()
	info.add_theme_constant_override("h_separation", 12)
	box.add_child(info)
	var line := Loc.t("SETTING UP") + "  ·  " + Loc.t(Tournament.MODE_NAME[t.d["mode"]])
	if t.d["mode"] == "online":
		line += "  ·  " + Loc.t("CODE %s") % String(t.d["id"])
	var il := p._label(line, 16, UiStyle.TEXT, false)
	il.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	info.add_child(il)
	if t.d["mode"] == "online":
		info.add_child(p._btn("COPY CODE", func() -> void: DisplayServer.clipboard_set(String(t.d["id"])), 150))
	p._status = p._label("", 14, UiStyle.MUTED)
	box.add_child(p._status)
	if not org():
		p._status.text = Loc.t("The organiser is setting the tournament up. You see the room as it is; your own name and faction you can change.")
	elif t.d["mode"] == "online" and not p._relay_set():
		p._status.text = Loc.t("Set the relay address on the ONLINE page first: until then nobody can join.")
	if TournamentPage.toast != "":
		box.add_child(p._label(TournamentPage.toast, 16, UiStyle.BAD))
		TournamentPage.toast = ""
	# the sections
	if pc and section == "bracket":
		section = "entrants"
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	box.add_child(tabs)
	for s in SECTIONS:
		if pc and s[0] == "bracket":
			continue
		var b := p._btn(s[1], func() -> void:
			if is_instance_valid(_sc):
				_scroll_keep[section] = _sc.scroll_vertical
			section = s[0]
			p._draw_tour(), 150)
		b.name = "Tour_Room_" + String(s[0])
		b.tooltip_text = Loc.t(SECTION_TIPS[s[0]])
		if section == s[0]:
			UiStyle.chosen(b)
		tabs.add_child(b)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	box.add_child(body)
	if section != "bracket":
		_sc = ScrollContainer.new()
		_sc.name = "Tour_RoomScroll"
		_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sc.size_flags_stretch_ratio = 1.0
		body.add_child(_sc)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 8)
		_sc.add_child(v)
		match section:
			"entrants":
				_entrants(v)
			"rules":
				_rules(v)
			"maps":
				_maps(v)
		var keep := int(_scroll_keep.get(section, 0))
		if keep > 0:
			(func() -> void:
				if is_instance_valid(_sc):
					_sc.scroll_vertical = keep).call_deferred()
	if pc or section == "bracket":
		var right := VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.size_flags_stretch_ratio = 1.0
		right.add_theme_constant_override("separation", 6)
		body.add_child(right)
		_bracket(right)


const SECTION_TIPS := {
	"entrants": "The seats: who plays, open seats waiting for players, computers, closed seats. Move them up and down (or drag them) to change the seeding.",
	"rules": "How the tournament is played: kind, type, format, series, factions, seeding, check-in, time limit. The bracket follows every change.",
	"maps": "The map pool and how each game's map is chosen.",
	"bracket": "The bracket as it will be drawn, redrawn on every change.",
}


# ------------------------------------------------------------------ the bracket, live

func _bracket(v: VBoxContainer) -> void:
	var pr := preview(t)
	var pt: Tournament = pr[0]
	var sum := p._label(_summary(pt), 15, UiStyle.TEXT)
	sum.name = "Tour_RoomSummary"
	sum.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(sum)
	if pt == null:
		var why := p._label(String(pr[1]), 17, UiStyle.BAD)
		why.name = "Tour_RoomProblem"
		v.add_child(why)
		return
	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(0, 260)
	v.add_child(holder)
	_bv = BracketView.new()
	_bv.name = "Tour_RoomBracket"
	_bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_bv)
	_bv.set_tournament(pt, _my_pid(pt))
	# (every redraw is a new view: fitted to its panel whenever the panel's size changes)
	holder.resized.connect(func() -> void:
		if is_instance_valid(_bv) and holder.size.x > 100 and holder.size.y > 100:
			_bv.fit())
	_bv.tooltip_text = Loc.t("The bracket as it will be drawn if you start now. Open seats show as 'open seat'; once every seat is filled it is exactly the bracket START draws.")
	var zr := HBoxContainer.new()
	zr.add_theme_constant_override("separation", 6)
	zr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	zr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zr.offset_right = -8
	zr.offset_top = 8
	holder.add_child(zr)
	for z in [["+", 1.25], ["-", 0.8]]:
		zr.add_child(p._btn(String(z[0]), func() -> void: _bv.zoom_by(float(z[1])), 52))
	zr.add_child(p._btn("FIT", func() -> void: _bv.fit(), 80))
	var note := ""
	match String(t.d["format"]):
		"swiss":
			note = Loc.t("Swiss: round 1 is shown. Each later round pairs players with the same score, so it is drawn when the round before is over.")
		"groups":
			note = Loc.t("The group stage is shown. The playoffs are drawn from the groups' tables when every group is over.")
	if String(t.d["seeding"]) == "random" and org():
		note += ("  " if note != "" else "") + Loc.t("Random seeding: SHUFFLE (on ENTRANTS) draws again.")
	if t.team_size() > 1 and String(t.d.get("team_rule", "fixed")) == "drawn":
		note += ("  " if note != "" else "") + Loc.t("Drawn teams: the teams are drawn when you start; these are an example.")
	if note != "":
		var nl := p._label(note, 14, UiStyle.MUTED)
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(nl)


## In the preview my own entry is found by name (the copy's ids for stand-ins are new; mine are the same).
func _my_pid(pt: Tournament) -> int:
	if p.me < 0:
		return -1
	return p.me if not pt.player(p.me).is_empty() else -1


## "8 seats: 3 people, 2 computers, 3 open · Single elimination · 7 matches in 3 rounds"
func _summary(pt: Tournament) -> String:
	var people := 0
	var cpus := 0
	for q in t.players():
		for mb in t.members(q):
			if is_cpu(mb):
				cpus += 1
			else:
				people += 1
	var seats: Array = t.d.get("seats", [])
	var parts: Array = []
	var who: Array = []
	if people > 0:
		who.append(Loc.t("%d people") % people if people != 1 else Loc.t("1 person"))
	if cpus > 0:
		who.append(Loc.t("%d computers") % cpus if cpus != 1 else Loc.t("1 computer"))
	if t.seat_count("open") > 0:
		who.append(Loc.t("%d open") % t.seat_count("open"))
	if t.seat_count("closed") > 0:
		who.append(Loc.t("%d closed") % t.seat_count("closed"))
	parts.append(Loc.t("%d seats") % seats.size() + (": " + ", ".join(who) if not who.is_empty() else ""))
	parts.append(Loc.t(Tournament.TYPE_NAME[t.team_size()].split(" (")[0]))
	parts.append(Loc.t(Tournament.FORMAT_NAME[t.d["format"]]))
	parts.append(Loc.t("Best of %d") % int(t.d["bo"]) + (", " + Loc.t("the final best of %d") % int(t.d["bo_final"]) if int(t.d["bo_final"]) != int(t.d["bo"]) else ""))
	if pt != null:
		var ms: Array = (pt.d["matches"] as Array).filter(func(m) -> bool: return not m.get("bye", false) and not m.get("reset", false))
		var rounds := {}
		for m in ms:
			rounds["%s%d" % [m["stage"], int(m["round"])]] = true
		if String(t.d["format"]) == "swiss":
			parts.append(Loc.t("%d rounds") % int(pt.d["swiss_rounds"]))
		elif String(t.d["format"]) != "groups":
			parts.append(Loc.t("%d matches") % ms.size())
	return "  ·  ".join(parts)


# ------------------------------------------------------------------ the entrants

func _entrants(v: VBoxContainer) -> void:
	var ts := t.team_size()
	var fixed := ts > 1 and String(t.d.get("team_rule", "fixed")) == "fixed"
	var title := Loc.t("TEAMS") if fixed else Loc.t("PLAYERS")
	var hl0 := UiStyle.heading("%s  (%d / %d)" % [title, t.seat_count("player"), (t.d.get("seats", []) as Array).size()], 22, UiStyle.TRIM)
	hl0.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(hl0)
	if org():
		# the size and the buttons for every seat
		var r := HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 8)
		r.add_theme_constant_override("v_separation", 6)
		v.add_child(r)
		var sl := p._label("SEATS", 16, UiStyle.TEXT, false)
		sl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sl.tooltip_text = Loc.t(ROOM_TIPS["SEATS"])
		sl.mouse_filter = Control.MOUSE_FILTER_STOP
		r.add_child(sl)
		var sp := SpinBox.new()
		sp.name = "Tour_RoomSize"
		sp.min_value = 2
		sp.max_value = Tournament.MAX_PLAYERS
		sp.value = (t.d["seats"] as Array).size()
		sp.custom_minimum_size = Vector2(130, 50)
		sp.tooltip_text = Loc.t(ROOM_TIPS["SEATS"])
		sp.value_changed.connect(func(x: float) -> void:
			if int(x) != (t.d["seats"] as Array).size():
				t.set_size(int(x))
				changed(false))
		r.add_child(sp)
		for n in [4, 8, 16, 32]:
			var nb := p._btn(str(n), func() -> void:
				t.set_size(n)
				changed(false), 62)
			nb.name = "Tour_RoomSize%d" % n
			nb.tooltip_text = Loc.t("Make it %d seats.") % n
			if (t.d["seats"] as Array).size() == n:
				UiStyle.chosen(nb)
			r.add_child(nb)
		var r2 := HFlowContainer.new()
		r2.add_theme_constant_override("h_separation", 8)
		r2.add_theme_constant_override("v_separation", 6)
		v.add_child(r2)
		var ac := p._btn("ADD A COMPUTER" if not fixed else "ADD A COMPUTER TEAM", func() -> void:
			if add_computer(t) < 0:
				TournamentPage.toast = "No open seat: add a seat first."
			changed(false), 240)
		ac.name = "Tour_AddComputer"
		ac.tooltip_text = Loc.t(ROOM_TIPS["ADD A COMPUTER"])
		r2.add_child(ac)
		var fc := p._btn("FILL WITH COMPUTERS", func() -> void:
			fill_computers(t)
			changed(false), 270)
		fc.name = "Tour_FillComputers"
		fc.disabled = t.seat_count("open") == 0
		r2.add_child(fc)
		var any_cpu := t.players().any(func(q) -> bool: return not t.is_human(q))
		var rc := p._btn("REMOVE THE COMPUTERS", func() -> void:
			for q in t.players().duplicate():
				if not t.is_human(q):
					t.remove_player(int(q["id"]))
			changed(false), 270)
		rc.disabled = not any_cpu
		r2.add_child(rc)
		if String(t.d["seeding"]) == "random":
			var sh := p._btn("SHUFFLE", func() -> void:
				t.d["seed"] = randi()
				changed(), 150)
			sh.name = "Tour_Shuffle"
			r2.add_child(sh)
		if t.d["mode"] == "online" and int(t.d.get("org_pid", -1)) < 0 and t.seat_count("open") > 0:
			var me_b := p._btn("ADD MYSELF", func() -> void: _add_myself(-1), 180)
			me_b.name = "Tour_AddPerson"
			r2.add_child(me_b)
	# what the seats mean here
	var hint := ""
	match String(t.d["mode"]):
		"online":
			hint = Loc.t("Open seats wait for players: they join from TOURNAMENTS > JOIN with the code %s.") % String(t.d["id"])
			if org():
				hint += "  " + Loc.t("Keep this page open (or the game running) while they join: your game is the tournament's desk.")
		"offline":
			hint = Loc.t("Type a person's name in an open seat, or put a computer there. A person plays on this device or by your side; you enter the results.")
		"computer":
			hint = Loc.t("Put computers in the seats (FILL WITH COMPUTERS fills them all), then start and watch or play every game quickly.")
	if t.d["mode"] != "computer":
		hint += "  " + Loc.t("A person against a computer plays the game on their own device; the computers' own games are played by the organiser.")
	if ts > 1 and not fixed:
		hint += "  " + Loc.t("Drawn teams: every seat is one player; the teams of %d are drawn when the tournament starts.") % ts
	if String(t.d["seeding"]) == "manual":
		hint += "  " + Loc.t("Seeding by hand: the first seat filled is seed 1. Use the arrows or drag a seat to move it.")
	elif String(t.d["seeding"]) == "rating":
		hint += "  " + Loc.t("Seeding by rating: the highest rating is seed 1. A computer's rating comes from its level; type a person's.")
	var hl := p._label(hint, 14, UiStyle.MUTED)
	hl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(hl)
	for s in t.seat_list():
		v.add_child(_seat_row(s))
	if not org() and p.me >= 0:
		var lr := HFlowContainer.new()
		lr.add_theme_constant_override("h_separation", 8)
		v.add_child(lr)
		var mine := t.player(p.me)
		if t.d["checkin"]:
			var checked := bool(mine.get("checked", false))
			if mine.has("members") and p.mi < (mine["members"] as Array).size():
				checked = bool(mine["members"][p.mi].get("checked", false))
			if not checked:
				lr.add_child(p._btn("CHECK IN", func() -> void: p._call({"t": "tci"}), 160))
		lr.add_child(p._btn("LEAVE THE TOURNAMENT", func() -> void: p._call({"t": "tl"}), 300))


## One seat: its number, then what sits in it, then what can be done with it. The organiser can drag it onto another.
func _seat_row(s: Dictionary) -> Control:
	var i := int(s["i"])
	var row := SeatRow.new()
	row.name = "Tour_Seat%d" % i
	row.seat = i
	row.can_drag = org()
	row.room = self
	row.add_theme_stylebox_override("panel", UiStyle.box(Color(0.12, 0.1, 0.08) if s["state"] != "closed" else Color(0.07, 0.06, 0.05),
		UiStyle.TRIM_DIM if s["state"] != "open" else Color(0.45, 0.8, 1.0, 0.5), 1, 8, 6.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	row.add_child(v)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 6)
	h.add_theme_constant_override("v_separation", 4)
	v.add_child(h)
	var nl := UiStyle.text(str(i + 1), p._fs(18), UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER, true)
	nl.custom_minimum_size = Vector2(34, 46)
	nl.tooltip_text = Loc.t("The seat's number. With seeding by hand the filled seats in order are the seeds (seed 1 the first). Drag the seat to move it.") if org() else ""
	nl.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(nl)
	match String(s["state"]):
		"open":
			_open_seat(h, i)
		"closed":
			h.add_child(p._label("Closed", 16, UiStyle.MUTED, false))
			if org():
				var ob := p._btn("OPEN", func() -> void:
					t.seat_set(i, true)
					changed(false), 110)
				ob.tooltip_text = Loc.t(ROOM_TIPS["OPEN"])
				h.add_child(ob)
		"player":
			_filled_seat(v, h, int(s["pid"]), i)
	_compact(row)
	return row


## A seat's controls smaller than the page's (a room of 16 seats should fit a screen or two).
func _compact(n: Node) -> void:
	for c in n.get_children():
		if c is Button or c is LineEdit or c is SpinBox:
			var cc := c as Control
			cc.custom_minimum_size = Vector2(cc.custom_minimum_size.x * 0.82, 40 if p._pc() else 50)
			cc.add_theme_font_size_override("font_size", p._fs(15) if not (c is Button and (c as Button).text in ["▲", "▼"]) else p._fs(22))
		_compact(c)


func _open_seat(h: HFlowContainer, i: int) -> void:
	var waiting := Loc.t("Open: waiting for a player") if t.d["mode"] == "online" else Loc.t("Open")
	var l := p._label(waiting, 16, Color(0.45, 0.8, 1.0), false)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	h.add_child(l)
	if not org():
		return
	if t.d["mode"] == "offline":
		var nm := LineEdit.new()
		nm.name = "Tour_SeatName%d" % i
		nm.placeholder_text = Loc.t("NAME")
		nm.max_length = 24
		nm.custom_minimum_size = Vector2(180, 46)
		nm.tooltip_text = Loc.t("A person's name (a team's name in a team tournament), then ADD or Enter.")
		var add := func(_x = null) -> void:
			var n := nm.text.strip_edges()
			if n == "":
				return
			add_person(t, n, "random", i)
			changed(false)
		nm.text_submitted.connect(add)
		h.add_child(nm)
		var ab := p._btn("ADD", add, 90)
		ab.name = "Tour_SeatAdd%d" % i
		h.add_child(ab)
	var cb := p._btn("COMPUTER", func() -> void:
		add_computer(t, i)
		changed(false), 150)
	cb.name = "Tour_SeatCpu%d" % i
	cb.tooltip_text = Loc.t(ROOM_TIPS["COMPUTER"])
	h.add_child(cb)
	var cl := p._btn("CLOSE", func() -> void:
		t.seat_set(i, false)
		changed(false), 110)
	cl.name = "Tour_SeatClose%d" % i
	cl.tooltip_text = Loc.t(ROOM_TIPS["CLOSE SEAT"])
	h.add_child(cl)


## The organiser takes a seat in their own online tournament.
func _add_myself(seat: int) -> void:
	var nm := Loc.t("Organiser")
	var ts := t.team_size()
	if ts > 1 and String(t.d.get("team_rule", "fixed")) == "fixed":
		var pid := t.add_player(_unique(t, Loc.t("Organiser's team")), "random", "human", "", seat)
		if pid < 0:
			return
		var q := t.player(pid)
		var mb := Tournament._member(nm, "random", "human", "", pid)
		q["members"] = [mb]
		t._team_fields(q)
		t.d["org_pid"] = pid
		t.d["org_key"] = String(mb["key"])
		p.me = pid
		p.mi = 0
		p.key = String(mb["key"])
	else:
		var pid2 := t.add_player(_unique(t, nm), "random", "human", "", seat)
		if pid2 < 0:
			return
		t.d["org_pid"] = pid2
		p.me = pid2
		p.key = String(t.player(pid2)["key"])
		t.d["org_key"] = p.key
	changed(false)


func _filled_seat(v: VBoxContainer, h: HFlowContainer, pid: int, i: int) -> void:
	var q := t.player(pid)
	var team := q.has("members")
	var online: bool = t.d["mode"] == "online"
	var mine := pid == p.me
	var cpu := not t.is_human(q)
	# the name: typed in place by the organiser (an online person's own name is theirs), by a player its own
	var name_edit: bool = (org() and (cpu or not online)) or (mine and not team)
	if name_edit:
		var nm := LineEdit.new()
		nm.name = "Tour_SeatName%d" % i
		nm.text = String(q["name"])
		nm.max_length = 24
		nm.custom_minimum_size = Vector2(190, 46)
		nm.tooltip_text = Loc.t("The name shown in the bracket. Type and press Enter.")
		var commit := func(_x = null) -> void:
			var s := nm.text.strip_edges()
			if s == "" or s == String(q["name"]):
				return
			if not org():
				p._call({"t": "tu", "name": s})
				return
			q["name"] = _unique(t, s, pid)
			t._touch()
			p._save()
		nm.text_submitted.connect(commit)
		nm.focus_exited.connect(commit)
		h.add_child(nm)
	else:
		var nl := p._label(String(q["name"]) + (("  " + Loc.t("(you)")) if mine else ""), 17, UiStyle.GOOD if mine else UiStyle.TEXT, false)
		nl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		nl.custom_minimum_size = Vector2(190, 0)
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.add_child(nl)
	# a second line: a computer's plan and level, a rating, check-in
	var h2 := HFlowContainer.new()
	h2.add_theme_constant_override("h_separation", 6)
	h2.add_theme_constant_override("v_separation", 4)
	var pad0 := Control.new()
	pad0.custom_minimum_size = Vector2(34, 0)
	h2.add_child(pad0)
	v.add_child(h2)
	(func() -> void:
		if is_instance_valid(h2):
			h2.visible = h2.get_child_count() > 1).call_deferred()
	if not team:
		_who_controls(h, h2, q, q, -1, i, mine)
	if t.d["checkin"] and t.is_human(q):
		var ck := bool(q.get("checked", false))
		var cl := p._label(Loc.t("checked in") if ck else Loc.t("not checked in"), 14, UiStyle.GOOD if ck else UiStyle.MUTED, false)
		cl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		h2.add_child(cl)
		if org() and not team:
			h2.add_child(p._btn("CHECK IN" if not ck else "UNDO", func() -> void:
				t.check_in(pid, not ck)
				changed(false), 130))
	if String(t.d["seeding"]) == "rating":
		if org():
			var rs := SpinBox.new()
			rs.name = "Tour_SeatRating%d" % i
			rs.min_value = 0
			rs.max_value = 4000
			rs.step = 10
			rs.value = t.rating_of(q)
			rs.custom_minimum_size = Vector2(120, 46)
			rs.tooltip_text = Loc.t("This entrant's rating for seeding by rating (the highest is seed 1).")
			rs.value_changed.connect(func(x: float) -> void:
				q["rating"] = int(x)
				changed())
			var rl := p._label("RATING", 14, UiStyle.MUTED, false)
			rl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			h2.add_child(rl)
			h2.add_child(rs)
		else:
			h2.add_child(p._label(Loc.t("rating %d") % t.rating_of(q), 14, UiStyle.MUTED, false))
	if org():
		var up := p._btn("▲", func() -> void:
			t.seat_swap(i, i - 1)
			changed(false), 50)
		up.disabled = i == 0
		up.tooltip_text = Loc.t(ROOM_TIPS["UP"])
		h.add_child(up)
		var dn := p._btn("▼", func() -> void:
			t.seat_swap(i, i + 1)
			changed(false), 50)
		dn.name = "Tour_SeatDown%d" % i
		dn.disabled = i >= (t.d["seats"] as Array).size() - 1
		dn.tooltip_text = Loc.t(ROOM_TIPS["DOWN"])
		h.add_child(dn)
		var kick_key := "REMOVE SEAT" if (cpu or not online or mine) else "KICK"
		var kick := p._btn("REMOVE" if kick_key == "REMOVE SEAT" else "KICK", func() -> void:
			if pid == int(t.d.get("org_pid", -1)):
				t.d["org_pid"] = -1
				t.d.erase("org_key")
				p.me = -1
			t.remove_player(pid)
			changed(false), 120)
		kick.name = "Tour_SeatRemove%d" % i
		kick.tooltip_text = Loc.t(ROOM_TIPS[kick_key])
		h.add_child(kick)
	if team:
		var mbs: Array = q["members"]
		for k in mbs.size():
			var mh := HFlowContainer.new()
			mh.add_theme_constant_override("h_separation", 6)
			mh.add_theme_constant_override("v_separation", 4)
			v.add_child(mh)
			var pad := Control.new()
			pad.custom_minimum_size = Vector2(20, 0)
			mh.add_child(pad)
			var mb: Dictionary = mbs[k]
			var my_mb := mine and k == p.mi
			var med: bool = (org() and (is_cpu(mb) or not online)) or (my_mb and not org())
			if med:
				var me2 := LineEdit.new()
				me2.text = String(mb["name"])
				me2.max_length = 24
				me2.custom_minimum_size = Vector2(160, 44)
				me2.tooltip_text = Loc.t("This player's name. Type and press Enter.")
				var mc := func(_x = null) -> void:
					var s2 := me2.text.strip_edges()
					if s2 == "" or s2 == String(mb["name"]):
						return
					if not org():
						p._call({"t": "tu", "name": s2})
						return
					mb["name"] = s2
					t._touch()
					p._save()
				me2.text_submitted.connect(mc)
				me2.focus_exited.connect(mc)
				mh.add_child(me2)
			else:
				var ml := p._label(String(mb["name"]) + (("  " + Loc.t("(you)")) if my_mb else ""), 15, UiStyle.GOOD if my_mb else UiStyle.MUTED, false)
				ml.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				ml.custom_minimum_size = Vector2(170, 0)
				ml.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				mh.add_child(ml)
			_who_controls(mh, mh, q, mb, k, i, my_mb)
		var missing := t.team_size() - mbs.size()
		if missing > 0:
			var ms := p._label(Loc.t("%d more to join: players type the team's name, %s, when they join.") % [missing, String(q["name"])] if online
				else Loc.t("%d more players needed.") % missing, 14, UiStyle.MUTED)
			ms.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			v.add_child(ms)


## Faction (and for a computer its plan and level) of one entrant or team member, changed in place where allowed.
func _who_controls(h: HFlowContainer, h2: HFlowContainer, q: Dictionary, mb: Dictionary, k: int, seat: int, mine: bool) -> void:
	var cpu := is_cpu(mb)
	var online: bool = t.d["mode"] == "online"
	var can: bool = (org() and (cpu or not online or mine)) or (mine and not org())
	var fo := OptionButton.new()
	fo.name = "Tour_SeatFac%d_%d" % [seat, k]
	fo.custom_minimum_size = Vector2(150, 44)
	for f in FACS:
		fo.add_item(Loc.t(f.capitalize()))
	fo.select(maxi(0, FACS.find(String(mb.get("faction", "random")))))
	fo.disabled = not can
	fo.tooltip_text = Loc.t("The faction played (Random: a faction by the match's dice). In a team tournament, or with factions locked for the whole tournament, it is kept in every game.")
	fo.item_selected.connect(func(x: int) -> void:
		var f: String = FACS[x]
		if not org():
			p._call({"t": "tu", "fac": f})
			return
		mb["faction"] = f
		if cpu and not AI.strategies_for(f if f != "random" else "crown").has(String(mb.get("plan", ""))):
			mb["plan"] = "optimal"
		if k >= 0:
			t._team_fields(q)
		changed())
	h.add_child(fo)
	if not cpu:
		var pl := p._label(Loc.t("person"), 14, UiStyle.MUTED, false)
		pl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		h.add_child(pl)
		return
	h = h2
	var plan := OptionButton.new()
	plan.name = "Tour_SeatPlan%d_%d" % [seat, k]
	plan.custom_minimum_size = Vector2(175, 44)
	var fac := String(mb.get("faction", "random"))
	var plans: Array = AI.strategies_for(fac) if fac in Tournament.FACTIONS else ["optimal", "balanced"]
	for s in plans:
		plan.add_item(Loc.t(String(AI.STRATEGIES[s]["name"])))
		plan.set_item_metadata(plan.item_count - 1, s)
		if s == String(mb.get("plan", "")):
			plan.select(plan.item_count - 1)
	plan.disabled = not org()
	plan.tooltip_text = Loc.t("The computer's plan: how it plays (its build and strategy).")
	plan.item_selected.connect(func(x: int) -> void:
		mb["plan"] = String(plan.get_item_metadata(x))
		if k >= 0:
			t._team_fields(q)
		changed())
	h.add_child(plan)
	var lv := OptionButton.new()
	lv.name = "Tour_SeatLevel%d_%d" % [seat, k]
	lv.custom_minimum_size = Vector2(118, 44)
	for l in LEVELS:
		lv.add_item(Loc.t(l.capitalize()))
	lv.select(maxi(0, LEVELS.find(String(mb.get("who", "hard")))))
	lv.disabled = not org()
	lv.tooltip_text = Loc.t("The computer's level, Easy to Brutal.")
	lv.item_selected.connect(func(x: int) -> void:
		mb["who"] = LEVELS[x]
		if k >= 0:
			t._team_fields(q)
		changed())
	h.add_child(lv)


# ------------------------------------------------------------------ the rules

func _rules(v: VBoxContainer) -> void:
	remember_type()
	var d := t.d
	var lock := not org()
	var then := func(k: String) -> Callable:
		return func() -> void: _rule_changed(k)
	var add := func(row: String, labels: Array, values: Array, k: String) -> void:
		var o := p._choice(labels, values, d, k, then.call(k))
		o.name = "Tour_Rule_" + k
		o.disabled = lock
		if k == "team_size":
			o.name = "Tour_Type"
		v.add_child(p._row(row, o))
	add.call("KIND", Tournament.MODES.map(func(x) -> String: return Tournament.MODE_NAME[x]), Tournament.MODES, "mode")
	add.call("TYPE", Tournament.TEAM_SIZES.map(func(x) -> String: return Tournament.TYPE_NAME[x]), Tournament.TEAM_SIZES, "team_size")
	if t.team_size() > 1:
		add.call("TEAMS", Tournament.TEAM_RULES.map(func(x) -> String: return Tournament.TEAM_RULE_NAME[x]), Tournament.TEAM_RULES, "team_rule")
	add.call("FORMAT", Tournament.FORMATS.map(func(x) -> String: return Tournament.FORMAT_NAME[x]), Tournament.FORMATS, "format")
	if String(d["format"]) == "groups":
		add.call("GROUPS", ["2 groups", "4 groups", "8 groups"], [2, 4, 8], "groups")
		add.call("OUT OF EACH GROUP", ["Top 2", "Top 1", "Top 4"], [2, 1, 4], "advance")
	if String(d["format"]) == "swiss":
		add.call("SWISS ROUNDS", ["As many as it takes", "3 rounds", "4 rounds", "5 rounds", "6 rounds", "7 rounds"], [0, 3, 4, 5, 6, 7], "swiss_rounds")
	add.call("SERIES", ["Best of 1", "Best of 3", "Best of 5", "Best of 7"], [1, 3, 5, 7], "bo")
	add.call("THE FINAL", ["Best of 1", "Best of 3", "Best of 5", "Best of 7"], [1, 3, 5, 7], "bo_final")
	if t.team_size() == 1:
		add.call("FACTIONS", Tournament.FACTION_RULES.map(func(x) -> String: return Tournament.FACTION_RULE_NAME[x]), Tournament.FACTION_RULES, "factions")
	add.call("SEEDING", ["Random", "By hand (the seats' order)", "By rating (highest first)"], ["random", "manual", "rating"], "seeding")
	add.call("CHECK-IN", ["No", "Yes: only those who check in play"], [false, true], "checkin")
	add.call("TIME LIMIT", ["None", "15 minutes", "20 minutes", "30 minutes"], [0, 900, 1200, 1800], "time_limit")
	v.add_child(p._label("The time limit: at the bell, the side clearly ahead (its income earned plus twice its army, at least 10% more than the other's) wins the game; with no clear leader the game is played again (at most twice, then the higher score wins).", 14, UiStyle.MUTED))
	if t.team_size() > 1:
		v.add_child(p._label("Teams: a team's score at the time limit is its players' added together. In a team tournament every player keeps the faction it joined with.", 14, UiStyle.MUTED))


## A rule changed in place (TournamentPage._choice has already set it): what follows from it, then everything redrawn.
var _old_ts := 1
var _old_rule := "fixed"


func _rule_changed(k: String) -> void:
	match k:
		"team_size", "team_rule":
			var why := retype(t, _old_ts, _old_rule)
			if why != "":
				TournamentPage.toast = why
			t.d["maps"] = (t.d["maps"] as Array).filter(func(x) -> bool: return t.map_fits(String(x)))
			if (t.d["maps"] as Array).is_empty():
				t.d["maps"] = fit_maps(t, MapGen.all_ids())
		"mode":
			if String(t.d["mode"]) == "online":
				if p._relay_set():
					p._desk_for(t)
					t = p.t
			else:
				var dk: TournamentNet = p.main.get("tour_desk")
				if dk and is_instance_valid(dk) and dk.t == t:
					dk.close_desk()
					dk.queue_free()
					p.main.set("tour_desk", null)
	changed()


func remember_type() -> void:
	_old_ts = t.team_size()
	_old_rule = String(t.d.get("team_rule", "fixed"))


# ------------------------------------------------------------------ the maps

func _maps(v: VBoxContainer) -> void:
	var then := func() -> void: changed()
	var o := p._choice(Tournament.MAP_RULES.map(func(x) -> String: return Tournament.MAP_RULE_NAME[x]), Tournament.MAP_RULES, t.d, "map_rule", then)
	o.name = "Tour_Rule_map_rule"
	o.disabled = not org()
	v.add_child(p._row("MAPS", o))
	var o2 := p._choice(["The loser of a game picks the next map", "Random"], [true, false], t.d, "loser_picks", then)
	o2.disabled = not org()
	v.add_child(p._row("NEXT MAP", o2))
	v.add_child(UiStyle.heading(Loc.t("MAP POOL"), 22, UiStyle.TRIM))
	if not org():
		var names: Array = (t.d["maps"] as Array).map(func(x) -> String: return MapGen.display_name(String(x)))
		var ml := p._label(", ".join(names), 16)
		ml.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(ml)
		var g := HFlowContainer.new()
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		v.add_child(g)
		for id in t.d["maps"]:
			var pic := p.map_picture(String(id), t.team_size())
			pic.custom_minimum_size = Vector2(170, 100)
			g.add_child(pic)
		return
	# the organiser: the map pool picker (job tournament-formats) on the tournament itself
	_maps_seen = (t.d["maps"] as Array).duplicate()
	p._form = t.d
	p._pool_changed = func() -> void:
		if (t.d["maps"] as Array) != _maps_seen:
			_maps_seen = (t.d["maps"] as Array).duplicate()
			t._touch()
			p._save()
	p._pool_box = VBoxContainer.new()
	p._pool_box.add_theme_constant_override("separation", 8)
	v.add_child(p._pool_box)
	p._refill_pool()


# ------------------------------------------------------------------ starting

func start_problem() -> String:
	var c := Tournament.from_dict(t.d)
	c.d["maps"] = fit_maps(c, p._pool_ids())
	if (c.d["maps"] as Array).is_empty():
		return "No map in the pool fits this tournament."
	var prob := c.start_problem()
	if prob != "":
		return prob
	return ""


func start() -> void:
	t.d["maps"] = fit_maps(t, p._pool_ids())
	if not t.start():
		TournamentPage.toast = t.start_problem()
		p._draw_tour()
		return
	t.computer_turns()
	p._save()
	p.tab = "bracket"
	TournamentPage.last_tab = "bracket"
	p._form = {}
	p._pool_changed = Callable()
	p._draw_tour()


## Tooltips of the room's own buttons and settings (the others are TournamentPage's).
const ROOM_TIPS := {
	"SEATS": "How many seats the tournament has. Open seats wait for players (online) or for you to fill them; a seat with someone in it is never taken away.",
	"ADD A COMPUTER": "Put a computer player in the first open seat. Change its faction, plan and level in its seat.",
	"COMPUTER": "Put a computer player in this seat.",
	"CLOSE SEAT": "Close this seat: nobody can take it, and it is left out of the bracket.",
	"OPEN": "Open this seat again: a player can take it.",
	"UP": "Move up one seat (a better seed).",
	"DOWN": "Move down one seat (a worse seed).",
	"KICK": "Take this player out of the tournament. The seat opens again.",
	"REMOVE SEAT": "Take this entrant out. The seat opens again.",
}


## A seat in the list: a row the organiser can drag onto another seat (the seats in between move along).
class SeatRow extends PanelContainer:
	var seat := 0
	var can_drag := false
	var room: TournamentRoom

	func _get_drag_data(_at: Vector2) -> Variant:
		if not can_drag:
			return null
		var l := Label.new()
		l.text = "  ⇅ %d" % (seat + 1)
		l.add_theme_font_size_override("font_size", 22)
		set_drag_preview(l)
		return {"tour_seat": seat}

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return can_drag and data is Dictionary and (data as Dictionary).has("tour_seat")

	func _drop_data(_at: Vector2, data: Variant) -> void:
		var from := int((data as Dictionary)["tour_seat"])
		if room and room.t.seat_move(from, seat):
			room.changed(false)
