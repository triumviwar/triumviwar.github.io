class_name WWNet
extends Node
## THE WORLD WAR PLAYED ONLINE (docs/ww_online.md): friends on other devices play one world war together, each a side.
## The same relay and rooms as the rest of the game (NetLink); the room's code is "W" + four letters.
##
## THE HOST'S GAME IS THE AUTHORITY: it holds the war (WWWar) and saves it as usual. A guest's turn travels as orders
## (march, build, raise, split, end the turn, answer a battle question); the host applies them with the same rules
## (and the same page code, WWPage.remote_order) as a hot-seat war, then sends the whole war to everyone. The computers'
## sides run on the host. Only the side whose turn it is can act; the others watch their map change.
##
## BATTLES: auto-resolve at once. FIGHT IT between two people is an online friendly skirmish of the two armies (the
## same map and armies WWBattle builds for a hot-seat war): the war's host hosts the match when it is one of the two,
## else the attacker; the other joins by itself. A person against a computer fights on their own device and their game
## reports the survivors (a guest's report goes to the host over the war's room). The war's host applies the first
## report of a battle (its id) and ignores any later one.
##
## Kept on Main (main.ww_net) so the war's room stays open while a battle is played.
##
## Messages (NetCodec over the relay): guest -> host "wh" hello {ver, name}, "wseat" {f} take a side, "wo" {o} an
## order, "wf" a battle's report {id, won, au, du} or {id, left, f}; host -> guest "wr" the room {seats, you, started,
## setup}, "ws" the war {d}, "wn" a note {text}, "wb" play a battle {b, me, role}, "wx" refused {m}.

signal changed                       # the room or the war changed (pages redraw)
signal failed(why: String)           # could not connect / refused / the host left

const PREFIX := "W"
const PUSH_EVERY := 0.15             # host: the war is sent at most this often (the computers march every 0.18 s)
const HI_EVERY := 2.0
const NAME_FILE := "user://worldwar_online_name.txt"

var main: Node
var link: NetLink
var is_host := false
var code := ""
var relay := ""
var status := ""
var my_name := ""
var version: String = ProjectSettings.get_setting("application/config/version", "dev")
var war: WWWar                       # host: the war; guest: the latest copy the host sent
var seats := {}                      # side -> {"name", "peer"} (host: peer 0 = this device, -1 empty; guest: "here")
var my_side := ""                    # the side this device plays ("" none yet)
var started := false                 # the war is under way (its page is shown)
var setup := {}                      # host, a new war: the setup; guest: the host's summary
var page: WWPage = null              # the war's page now on screen (null while a battle is played)
var dirty := false
var seen_n := 0                      # guest: the log lines already shown in a turn banner
var last_note := ""                  # (tests)
var orders_applied := 0              # host: guests' orders applied (tests)
var _push_t := 0.0
var _hi_t := 0.0
var _got_room := false
var _closing := false


static func room_code() -> String:
	return PREFIX + NetLink.new_code()


static func saved_name() -> String:
	if FileAccess.file_exists(NAME_FILE):
		return FileAccess.get_file_as_string(NAME_FILE).strip_edges()
	return ""


static func save_name(n: String) -> void:
	var f := FileAccess.open(NAME_FILE, FileAccess.WRITE)
	if f:
		f.store_string(n.strip_edges())


## The online wars this device hosted (saved like any war, with d.online): [{name, path, season, seats...}].
static func online_wars() -> Array:
	var out: Array = []
	for wd in WWWar.saved_wars():
		var w := WWWar.load_from(String(wd["path"]))
		if w and w.d.has("online") and String(w.d.get("winner", "")) == "":
			wd["online"] = w.d["online"]
			out.append(wd)
	return out


# ------------------------------------------------------------------ opening a room

## Host a new war: `s` is the setup (players: side -> "you" (a person) / "easy" / "normal" / "hard" / "off"), `mine`
## the host's own side (one of the persons).
func host_new(m: Node, relay_url: String, s: Dictionary, mine: String, room := "") -> void:
	main = m
	is_host = true
	setup = s.duplicate(true)
	my_side = mine
	seats = {}
	for f in WWRules.FACTIONS:
		if String(setup["players"].get(f, "off")) == "you":
			seats[f] = {"name": my_name if f == mine else "", "peer": 0 if f == mine else -1}
	_open(relay_url, room if room != "" else room_code(), true)


## Host a war saved before: the friends come back with the new code; each sits at its old side by its name.
func host_resume(m: Node, relay_url: String, w: WWWar, room := "") -> void:
	main = m
	is_host = true
	war = w
	# a battle or a battle question the war was closed in the middle of: decided at once now
	if war.d.has("ask"):
		var ab: Dictionary = war.d["ask"].get("b", {})
		war.d.erase("ask")
		if not war.army(String(ab.get("att", ""))).is_empty():
			war.resolve(ab)
	if war.d.has("fighting"):
		var fb: Dictionary = war.d["fighting"]
		war.d.erase("fighting")
		if not war.army(String(fb.get("att", ""))).is_empty():
			war.resolve(fb)
	var on: Dictionary = war.d.get("online", {})
	my_side = String(on.get("host", ""))
	seats = {}
	var names: Dictionary = on.get("seats", {})
	for f in war.d["order"]:
		if war.is_human(String(f)):
			seats[f] = {"name": my_name if f == my_side else String(names.get(f, "")), "peer": 0 if f == my_side else -1}
	_open(relay_url, room if room != "" else room_code(), true)


func join(m: Node, relay_url: String, room: String) -> void:
	main = m
	is_host = false
	_open(relay_url, room.strip_edges().to_upper(), false)


func _open(relay_url: String, room: String, as_host: bool) -> void:
	relay = relay_url
	code = room
	process_mode = Node.PROCESS_MODE_ALWAYS
	if link:
		link.queue_free()
	link = NetLink.new()
	add_child(link)
	link.opened.connect(_on_opened)
	link.notice.connect(_on_notice)
	link.message.connect(_on_message)
	link.closed.connect(_on_closed)
	status = "Opening the room..." if as_host else "Joining the room..."
	link.open(relay_url, code, as_host)


## Leave the room (the host: the war is saved first). The node goes.
func close() -> void:
	_closing = true
	if is_host and war and started:
		war.save()
	if link:
		link.close("bye")
	if main and main.get("ww_net") == self:
		main.set("ww_net", null)
	queue_free()


func _on_opened(_id: int) -> void:
	if is_host:
		status = Loc.t("Room %s is open. Tell your friends the code.") % code
	else:
		status = Loc.t("Joined room %s. Waiting for the host...") % code
		_hi_t = 0.0
	changed.emit()


func _on_notice(d: Dictionary) -> void:
	match String(d.get("t", "")):
		"leave":
			if is_host:
				var gone := int(d.get("id", -2))
				for f in seats:
					if int(seats[f]["peer"]) == gone:
						seats[f]["peer"] = -1
						status = Loc.t("%s left the room.") % _who(String(f))
				_send_rooms()
				changed.emit()
				if page and is_instance_valid(page):
					page.seats_changed()
		"error":
			status = String(d.get("m", "Refused."))
			changed.emit()


func _on_closed(why: String) -> void:
	if _closing:
		return
	status = why
	changed.emit()
	failed.emit(why)
	if page and is_instance_valid(page):
		page.room_lost(why)


func _process(delta: float) -> void:
	if link == null or not link.connected:
		return
	if not is_host and not _got_room:
		_hi_t -= delta
		if _hi_t <= 0.0:
			_hi_t = HI_EVERY
			link.send({"t": "wh", "ver": version, "name": my_name})
	if is_host and started and dirty:
		_push_t -= delta
		if _push_t <= 0.0:
			push_now()


# ------------------------------------------------------------------ the seats

## Is this side played on this device?
func is_local(f: String) -> bool:
	if is_host:
		return seats.has(f) and int(seats[f]["peer"]) == 0
	return f != "" and f == my_side


## Is the person of this side in the room now?
func is_here(f: String) -> bool:
	if not seats.has(f):
		return false
	if is_host:
		return int(seats[f]["peer"]) >= 0
	return bool(seats[f].get("here", false))


func _who(f: String) -> String:
	var n := String(seats.get(f, {}).get("name", ""))
	return n if n != "" else Loc.t(WWRules.NAME.get(f, f))


## A side's player, as the pages say it: "Ana (the Clockwork)".
func who_text(f: String) -> String:
	var n := String(seats.get(f, {}).get("name", ""))
	if n == "":
		return Loc.t(WWRules.NAME.get(f, f))
	return "%s (%s)" % [n, Loc.t(WWRules.NAME.get(f, f))]


func _side_of_peer(p: int) -> String:
	for f in seats:
		if int(seats[f]["peer"]) == p:
			return String(f)
	return ""


func _public_seats() -> Dictionary:
	var out := {}
	for f in seats:
		out[f] = {"name": String(seats[f]["name"]), "here": int(seats[f]["peer"]) >= 0, "host": int(seats[f]["peer"]) == 0}
	return out


func _room_msg(p: int) -> Dictionary:
	var sm := {}
	if war:
		sm = {"players": war.players(), "win": String(war.d["win"]), "seasons": int(war.d["seasons"]), "season": int(war.d["season"])}
	else:
		sm = {"players": setup.get("players", {}), "win": String(setup.get("win", "capitals")), "seasons": int(setup.get("seasons", 0)), "season": 0}
	return {"t": "wr", "seats": _public_seats(), "you": _side_of_peer(p), "started": started, "setup": sm}


func _send_rooms() -> void:
	if not is_host or link == null:
		return
	for f in seats:
		var p := int(seats[f]["peer"])
		if p > 0:
			link.send(_room_msg(p), p)
	for p in _watchers:
		link.send(_room_msg(int(p)), int(p))


var _watchers := {}                  # host: guests in the room with no side (relay id -> true)


## Host: every person's side has its player (a new war can start).
func all_seated() -> bool:
	for f in seats:
		if int(seats[f]["peer"]) < 0:
			return false
	return true


## Host: start the new war (or go on with the resumed one): its page opens here and on every guest.
func start_war() -> String:
	if not is_host:
		return ""
	if war == null:
		if not all_seated():
			return "Every person's side needs its player first."
		var s := setup.duplicate(true)
		if not s.has("seed"):
			s["seed"] = randi()
		s["name"] = "online_%d" % (Time.get_unix_time_from_system() as int)
		war = WWWar.make(s)
	started = true
	_store_seats()
	war.save()
	_send_rooms()
	push_now()
	changed.emit()
	return ""


## The names at each side and the host's own side, kept in the war's file (a resumed war seats its friends by name).
func _store_seats() -> void:
	if war == null:
		return
	var names := {}
	for f in seats:
		names[f] = String(seats[f]["name"])
	war.d["online"] = {"seats": names, "host": my_side}


## Host: a person's side whose player is gone is played by the computer from now on (Normal).
func hand_to_computer(f: String) -> void:
	if not is_host or war == null or not seats.has(f) or f == my_side:
		return
	war.d["factions"][f]["who"] = "normal"
	seats.erase(f)
	_store_seats()
	war.log_line(["%s is played by the computer from now on.", war.fname(f)])
	war.save()
	_send_rooms()
	mark()
	changed.emit()


# ------------------------------------------------------------------ the war's state

func mark() -> void:
	if is_host:
		dirty = true


## Host: the whole war to every guest now.
func push_now() -> void:
	dirty = false
	_push_t = PUSH_EVERY
	if not is_host or war == null or link == null:
		return
	link.send({"t": "ws", "d": war.d}, 0)


## Host: a short note to one side's player (a march's result, a refusal); "" = every guest.
func note(f: String, text: String) -> void:
	if not is_host or text.strip_edges() == "" or link == null:
		return
	if f == "":
		link.send({"t": "wn", "text": text}, 0)
		return
	if seats.has(f) and int(seats[f]["peer"]) > 0:
		link.send({"t": "wn", "text": text}, int(seats[f]["peer"]))


## Guest: an order for the host ({"k": "move", "a", "to"} / "build" {r, b} / "recruit" {r, g} / "split" {a} / "end"
## / "answer" {c}).
func send_order(o: Dictionary) -> void:
	if is_host or link == null:
		return
	link.send({"t": "wo", "o": o})


## Guest: take a side in the room.
func take_seat(f: String) -> void:
	if not is_host and link:
		link.send({"t": "wseat", "f": f})


func _on_message(from: int, m: Dictionary) -> void:
	if is_host:
		_host_message(from, m)
	else:
		_guest_message(m)


func _host_message(from: int, m: Dictionary) -> void:
	match String(m.get("t", "")):
		"wh":
			if String(m.get("ver", "")) != version:
				link.send({"t": "wx", "m": "The host plays version %s, you play %s. Both need the same version." % [version, m.get("ver", "?")]}, from)
				return
			var nm := String(m.get("name", "")).strip_edges()
			if _side_of_peer(from) == "":
				# sat by its name (a resumed war), else at a free side; with none free it waits in the room
				var at := ""
				for f in seats:
					if int(seats[f]["peer"]) < 0 and nm != "" and String(seats[f]["name"]).to_lower() == nm.to_lower():
						at = String(f)
				if at == "":
					for f in seats:
						if int(seats[f]["peer"]) < 0 and (String(seats[f]["name"]) == "" or not started):
							at = String(f)
							break
				if at != "":
					seats[at]["peer"] = from
					if nm != "":
						seats[at]["name"] = nm
					_watchers.erase(from)
					status = Loc.t("%s joined.") % _who(at)
					_store_seats()
				else:
					_watchers[from] = true
			_send_rooms()
			if started:
				link.send({"t": "ws", "d": war.d}, from)
			changed.emit()
			if page and is_instance_valid(page):
				page.seats_changed()
		"wseat":
			var f := String(m.get("f", ""))
			if not seats.has(f) or (int(seats[f]["peer"]) >= 0 and int(seats[f]["peer"]) != from):
				link.send({"t": "wn", "text": "That side is taken."}, from)
				_send_rooms()
				return
			var old := _side_of_peer(from)
			if old != "" and old != f:
				seats[old]["peer"] = -1
				if not started:
					seats[old]["name"] = ""
			var nm2 := String(seats[old]["name"]) if old != "" else ""
			seats[f]["peer"] = from
			if nm2 != "" and String(seats[f]["name"]) == "":
				seats[f]["name"] = nm2
			_watchers.erase(from)
			_store_seats()
			_send_rooms()
			if started:
				link.send({"t": "ws", "d": war.d}, from)
			changed.emit()
		"wo":
			var side := _side_of_peer(from)
			if side == "" or not started:
				return
			if page == null or not is_instance_valid(page):
				link.send({"t": "wn", "text": "Wait: the host is in a battle."}, from)
				return
			page.remote_order(side, m.get("o", {}) if m.get("o", {}) is Dictionary else {})
			orders_applied += 1
		"wf":
			apply_report(m)
		"wname":
			var s2 := _side_of_peer(from)
			if s2 != "":
				seats[s2]["name"] = String(m.get("name", ""))
				_store_seats()
				_send_rooms()
				changed.emit()


func _guest_message(m: Dictionary) -> void:
	match String(m.get("t", "")):
		"wr":
			_got_room = true
			var ss: Dictionary = m.get("seats", {})
			seats = ss
			my_side = String(m.get("you", ""))
			setup = m.get("setup", {})
			if not bool(m.get("started", false)) or not started:
				status = Loc.t("In the room. The host starts the war.") if my_side != "" else Loc.t("In the room. Pick a free side.")
			changed.emit()
			if page and is_instance_valid(page):
				page.seats_changed()
		"ws":
			var w := WWWar.new()
			w.d = m.get("d", {})
			war = w
			if not started:
				started = true
				seen_n = 0
				changed.emit()
				if main and main.get("ww_battle") == null:
					WWPage.show_war(main, war)
				return
			if page and is_instance_valid(page):
				page.state_arrived(war)
		"wn":
			last_note = String(m.get("text", ""))
			if page and is_instance_valid(page):
				page._toast(Loc.t(last_note))
		"wb":
			_begin_battle(m.get("b", {}), String(m.get("me", "")), String(m.get("role", "")))
		"wx":
			status = String(m.get("m", "Refused."))
			_closing = true
			changed.emit()
			failed.emit(status)


# ------------------------------------------------------------------ battles

## Host: the battle question was answered FIGHT IT. A person against a computer: that person's device plays it (this one
## or a guest's); two persons: an online match between their devices.
func start_battle(b: Dictionary) -> void:
	if not is_host or war == null:
		return
	war.d["bid"] = int(war.d.get("bid", 0)) + 1
	var fb := b.duplicate(true)
	fb["id"] = int(war.d["bid"])
	var people: Array = []
	for f in [String(b["att_f"]), String(b["def_f"])]:
		if f != "" and war.is_human(f):
			people.append(f)
	if people.size() == 2:
		fb["code"] = "B" + NetLink.new_code()
		fb["mhost"] = my_side if people.has(my_side) else String(b["att_f"])
	else:
		fb["by"] = people[0] if not people.is_empty() else ""
	war.d["fighting"] = fb
	war.save()
	push_now()
	for f in people:
		var role := "local" if people.size() == 1 else ("host" if f == String(fb["mhost"]) else "guest")
		if is_local(String(f)):
			_begin_battle.call_deferred(fb, String(f), role)
		elif seats.has(f) and int(seats[f]["peer"]) > 0:
			link.send({"t": "wb", "b": fb, "me": f, "role": role}, int(seats[f]["peer"]))


## This device plays its part of a battle (`role` "local" against a computer, "host" / "guest" of an online match).
func _begin_battle(fb: Dictionary, me: String, role: String) -> void:
	if fb.is_empty() or main == null:
		return
	var wb := WWBattle.new()
	wb.war = war
	wb.battle = fb
	wb.net = self
	wb.role = role
	wb.bid = int(fb.get("id", 0))
	wb.me = me
	if role == "local":
		wb.begin(main)
	else:
		wb.begin_match(main)
		if page and is_instance_valid(page):
			page.battle_waiting(fb, role)


## A battle's end on a fighting device: the host applies it, a guest sends it to the host. Returns {"text"}.
func report(rep: Dictionary) -> Dictionary:
	if is_host:
		return apply_report(rep)
	if link:
		rep["t"] = "wf"
		link.send(rep)
		link.flush()
	return {"text": Loc.t("The battle is over. The host carries the result onto the world map.")}


## Host: a battle's report (its own or a guest's): the first one for the battle being fought is applied, a later one
## (the other device of the same match, or an old battle) is ignored. Returns {"text"} ({} when ignored).
func apply_report(rep: Dictionary) -> Dictionary:
	if not is_host or war == null:
		return {}
	var fb: Dictionary = war.d.get("fighting", {})
	if fb.is_empty() or int(fb.get("id", -1)) != int(rep.get("id", -2)):
		return {}
	war.d.erase("fighting")
	var res := {}
	if bool(rep.get("left", false)):
		var me_att := String(rep.get("f", "")) == String(fb["att_f"])
		res = war.apply_result(fb, not me_att, 0.1, WWRules.LOSER_LOSS)
	else:
		res = war.apply_fought(fb, bool(rep.get("won", false)), _units(rep.get("au", {})), _units(rep.get("du", {})))
	war.check_win()
	war.save()
	note("", String(res.get("text", "")))
	push_now()
	if page and is_instance_valid(page):
		page.battle_reported(res)
	return res


static func _units(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v:
			out[String(k)] = int(v[k])
	return out
