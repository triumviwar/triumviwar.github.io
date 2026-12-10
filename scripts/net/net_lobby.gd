class_name NetLobby
extends Node
## The waiting room of an online game, with no screen of its own (the MULTIPLAYER page, ui/multiplayer_menu.gd,
## shows it; tests drive it directly). The host opens a room (a short code), friends join with the
## code, the host picks map and mode and starts. The slots are the same as the skirmish's: the host
## is slot 0 ("you"), a friend takes a "remote" slot, the rest are computers; slots with the same
## `side` are allies. 1v1 = [you side 0, remote side 1]; 2v1 co-op = [you 0, remote 0, computer 1].

signal changed                           # slots, status or people changed: redraw
signal start_now(cfg: Dictionary)        # guest: the host started: hand cfg to Main.start
signal failed(why: String)               # could not connect / refused / the host left
signal pinged                            # a new round trip to the other player(s) was measured (ping_ms)
signal spec_pinged                       # the spectators' round trips changed (their rows only)
signal rejoined(seat: int)               # host, ranked: a player who dropped out took their seat back (docs/ranked_ladder.md)

const MODES := ["1v1", "coop"]
const MODE_LABEL := {"1v1": "1 VS 1", "coop": "2 VS COMPUTER (CO-OP)", "custom": "CUSTOM TEAMS"}
const FACTIONS := ["random", "crown", "brood", "clockwork"]
const LEVELS := ["easy", "normal", "hard", "brutal"]     # the computer's difficulty (the host picks it)

var link: NetLink
var is_host := false
var code := ""
var map := "random_1v1"
var mode := "1v1"
var slots: Array = []                    # host: with "peer" (relay id, -1 waiting); guest: as the host sent
var my_slot := 0                         # guest: the slot the host gave us
var status := "Connecting..."
var online := false                       # connected and (guest) seated
var refused := ""
var version: String = ProjectSettings.get_setting("application/config/version", "dev")
var strategy_ai := "hard"
## A CAMPAIGN room (docs/campaign_engine.md): {"mission", "mode" ("coop" / "versus"), "seat" (the host's: "p1" / "p2")};
## the slots come from the mission's teams and the map is the mission's. Empty: a skirmish room.
var campaign := {}
var denied := 0                          # host: how many colour / team picks were refused
## The same delay for both players (the host's choice, on unless turned off): the host's own orders wait as long as a
## guest's take to reach it (NetSession.hold_ms), so neither side reacts faster.
var same_delay := true
## Joining: the guest says "hi" every HI_EVERY s until the room arrives (a first word lost on the way, or said before
## the host's page was ready, left the room empty); after NO_ANSWER s with nothing it says so (and keeps trying).
## The host sends the room again to a guest who says hi twice, and every RESEND s anyway. Both measure the round
## trip to the other side (ping_ms) every PING_EVERY s.
const HI_EVERY := 2.0
const NO_ANSWER := 8.0
const RESEND := 3.0
const PING_EVERY := 2.0
var ping_ms := -1                        # the last round trip to the host (host: to the slowest friend); -1: none yet
var ping_of := {}                        # host: relay id -> its last round trip
var started := false                     # the match began: the session has the link now
var _got_lobby := false                  # guest: the host's room has come
var _lobby_hash := 0
var _hi_t := 0.0
var _wait_t := 0.0
var _resend_t := 0.0
var _ping_t := 0.0
var _ping_k := 0
var _ping_out := {}
var _no_answer := false
var _deny_ms := -99999
## RANKED (docs/online_ranked.md): a dedicated match host (tools/server/match_server.gd) seats only the two players the
## ladder matched, each by its signed ticket ({"secret", "match", "seats": {steamid: slot}}); a guest says its ticket
## in its "hi". Empty: a friendly room (anyone with the code may sit).
var ranked := {}
var ticket := ""                          # guest: the ladder's ticket for this match ("" in a friendly room)
var seated_ids := {}                      # host, ranked: slot -> the SteamID64 its ticket proved
## SPECTATORS (docs/online_spectators.md): friends who watch, listed apart below the players and never counted against the
## map's player count. A guest picks SPECTATOR in its FACTION list (or arrives when every seat is taken) and picks a
## faction again to take a free seat back. The host always plays (its device runs the match). At most SPEC_MAX; one may
## also join a match already under way (it gets the start and a whole first picture).
## In the match a spectator sees every side (NetView.spectator: no fog filter, sent to spectators only), gives no orders
## (the host refuses any) and chats with the other spectators only, unless the host lets spectators talk to the players
## (spec_talk, off by default: a spectator sees everything, so its words could help one side).
const SPEC_MAX := 4
var specs: Array = []                     # host: [{"peer": relay id, "n": its number (SPECTATOR n)}]; guest: as the host sent ({"n", "ping"})
var spectating := false                   # guest: this machine watches (my_slot is then -1)
var my_spec := -1                         # guest, spectating: my number
var spec_talk := false                    # host's choice: spectators may talk to the players (off: spectators only)
var late_cfg := {}                        # host: the start for a spectator who joins once the match is under way
var begun_cfg := {}                       # host: the match's whole setup (a ranked player who rejoins gets its own start from it)
var _spec_next := 1


## Host a game: `relay` is the relay's address, `room` a code (NetLink.new_code()).
func host(relay: String, room: String) -> void:
	is_host = true
	code = room
	_link(relay)
	_preset(mode)
	link.open(relay, code, true)


func join(relay: String, room: String) -> void:
	is_host = false
	code = room.strip_edges().to_upper()
	_link(relay)
	link.open(relay, code, false)


func _link(_relay: String) -> void:
	link = NetLink.new()
	add_child(link)
	link.opened.connect(_on_opened)
	link.notice.connect(_on_notice)
	link.message.connect(_on_message)
	link.closed.connect(func(why: String) -> void:
		online = false
		status = why
		failed.emit(why))


func dispose() -> void:
	if link:
		link.close("bye")
	queue_free()


# ------------------------------------------------------------------ host

func _slot(who: String, side: int, peer := -1) -> Dictionary:
	var s := {"who": who, "faction": "random", "colour": Defs.COLOUR_FITS_MAP, "side": side, "peer": peer}
	if who != "you" and who != "remote":
		s["strategy"] = "balanced"
	return s


func _preset(m: String) -> void:
	var old: Array = slots
	mode = m
	slots = [_slot("you", 0), _slot("remote", 0 if m == "coop" else 1)]
	if m == "coop":
		slots.append(_slot(strategy_ai, 1))
	# keep what was chosen (faction, colour, the computer's level) and who sits where
	for i in mini(old.size(), slots.size()):
		var same: bool = old[i]["who"] == slots[i]["who"] or (_is_computer(old[i]) and _is_computer(slots[i]))
		if same:
			slots[i]["faction"] = old[i]["faction"]
			slots[i]["colour"] = int(old[i].get("colour", Defs.COLOUR_FITS_MAP))
			slots[i]["peer"] = old[i].get("peer", -1)
			if _is_computer(old[i]):
				slots[i]["who"] = old[i]["who"]
	changed.emit()
	_send_lobby()


## Host: make this a campaign room for a mission played in co-op or versus (Campaign.make_cfg lays out the slots).
func set_campaign(mission_id: String, md: String, seat := "p1", pick := "") -> void:
	if not is_host:
		return
	campaign = {"mission": mission_id, "mode": md, "seat": seat}
	var cfg := Campaign.make_cfg(mission_id, md, seat, true, pick)
	if cfg["campaign"].has("pick"):
		campaign["pick"] = cfg["campaign"]["pick"]      # (THE VERSUS PICK, a07: the side the friend's seat leads)
	var old_peer := -1
	for s in slots:
		if s["who"] == "remote" and int(s.get("peer", -1)) >= 0:
			old_peer = int(s["peer"])
	slots = []
	for s in cfg["slots"]:
		var c: Dictionary = s.duplicate()
		c["peer"] = old_peer if c["who"] == "remote" else -1
		slots.append(c)
	map = String(cfg["map"])
	mode = "campaign"
	changed.emit()
	_send_lobby()


# ------------------------------------------------------------------ COMPUTER SEATS (campaign-watch, docs/campaign_watch.md)
## Host, a campaign room: the seat of slot `i` (the host's or the friend's) played by the COMPUTER (on) or by a person.
## The host's seat: the computer plays it on the host's machine and the host watches (like WATCH). The friend's seat:
## the friend (if seated) watches as a spectator; in co-op the ally plays as when the mission is played alone (its own
## script), in versus the other side is played by the mission's pilot when it knows that side, else by the mission's
## own script or computer, as when played alone.
func set_cpu(i: int, on: bool) -> void:
	if not is_host or campaign.is_empty() or started or i < 0 or i >= slots.size():
		return
	var s: Dictionary = slots[i]
	if not (s["who"] in ["you", "remote"]):
		return
	s["cpu"] = on
	if on and s["who"] == "remote" and int(s.get("peer", -1)) >= 0:
		var pr := int(s["peer"])
		s["peer"] = -1
		_add_spec(pr)                     # (the friend who sat there watches now)
		status = "The computer plays your friend's seat: they watch."
	elif not on and s["who"] == "remote" and int(s.get("peer", -1)) < 0 and not specs.is_empty():
		s["peer"] = int(specs[0]["peer"])
		_drop_spec(int(s["peer"]))        # (a watcher takes the seat back)
	changed.emit()
	_send_lobby()


## A campaign room with a computer seat (it takes spectators: "watch with a friend").
func cpu_room() -> bool:
	return not campaign.is_empty() and slots.any(func(s: Dictionary) -> bool: return bool(s.get("cpu", false)))


## The slots the match is made from: a computer seat of the friend gets what drives it (see set_cpu); the host's
## computer seat stays "you" (the host's machine runs it) and the campaign says so ("host_cpu").
func _campaign_slots(sl: Array, camp: Dictionary) -> void:
	var m := Campaign.mission(String(campaign.get("mission", "")))
	var host_side := ""
	for s in sl:
		if s["who"] == "you":
			host_side = _team_side(m, String(s.get("team_id", "")))
			if bool(s.get("cpu", false)):
				camp["host_cpu"] = true
	for s in sl:
		if s["who"] != "remote" or not bool(s.get("cpu", false)):
			continue
		var tid := String(s.get("team_id", ""))
		var sd := _team_side(m, tid)
		s.erase("peer")
		if sd != host_side and CampaignPilot.has_pilot(String(campaign.get("mission", "")), sd):
			s["who"] = "pilot"            # (the other side, played by the mission's pilot: Main.start attaches it)
			continue
		var tm: Dictionary = {}
		for t in m.get("teams", []):
			if String(t["id"]) == tid:
				tm = t
		var ctl := Campaign.solo_control(m, tm, host_side)
		if ctl.begins_with("ai"):
			var p := ctl.split(":")
			s["who"] = p[1] if p.size() > 1 and LEVELS.has(p[1]) else "normal"
			s["strategy"] = p[2] if p.size() > 2 else "balanced"
		else:
			s["who"] = "script"


static func _team_side(m: Dictionary, tid: String) -> String:
	for t in m.get("teams", []):
		if String(t["id"]) == tid:
			return String(t["side"])
	return ""


func set_mode(m: String) -> void:
	if not is_host or not MODES.has(m):
		return
	var seated: Array = []
	for s in slots:
		if s["who"] == "remote" and int(s.get("peer", -1)) >= 0:
			seated.append(int(s["peer"]))
	_preset(m)
	for pr in seated:                     # (a friend whose seat went with the old mode watches instead of being dropped)
		if not slots.any(func(s2: Dictionary) -> bool: return int(s2.get("peer", -1)) == pr):
			_add_spec(pr)
	if MapGen.is_pool(map) or not map_fits(map):
		map = "random_1v1" if m == "1v1" else "random_2v2"      # (the 2v2 maps have four start spots)
	changed.emit()
	_send_lobby()


## Does this map (or random pool) hold everyone in the room?
func map_fits(id: String) -> bool:
	if MapGen.is_pool(id):
		return not MapGen.pool_maps(id, slots.size()).is_empty()
	if id.begins_with("custom:"):
		return false
	return MapGen.max_players(id) >= slots.size()


func set_map(id: String) -> void:
	if tour_lock:
		return
	if map_fits(id):
		map = id
		changed.emit()
		_send_lobby()


static func _is_computer(s: Dictionary) -> bool:
	return s["who"] != "you" and s["who"] != "remote"


func set_faction(i: int, f: String) -> void:
	if i >= 0 and i < slots.size() and FACTIONS.has(f) and not tour_lock:
		slots[i]["faction"] = f
		changed.emit()
		_send_lobby()


## Is this palette colour already worn by another slot? (RANDOM and FITS MAP may repeat: they are
## made different when the match starts.)
func colour_taken(c: int, except: int) -> bool:
	if c < 0:
		return false
	for j in slots.size():
		if j != except and int(slots[j].get("colour", Defs.COLOUR_FITS_MAP)) == c:
			return true
	return false


## Give slot `i` a colour. Refused (false) when another player already has it or it is no colour.
func set_colour(i: int, c: int) -> bool:
	if i < 0 or i >= slots.size() or c < Defs.COLOUR_FITS_MAP or c >= Defs.PALETTE.size() or colour_taken(c, i):
		denied += 1
		return false
	slots[i]["colour"] = c
	changed.emit()
	_send_lobby()
	return true


## The host puts slot `i` on team `side` (0-based). At least two teams are needed to start.
func set_side(i: int, side: int) -> void:
	if not is_host or i < 0 or i >= slots.size() or side < 0 or side >= slots.size():
		return
	slots[i]["side"] = side
	mode = _mode_of_sides()
	changed.emit()
	_send_lobby()


func _mode_of_sides() -> String:
	var sides: Array = slots.map(func(s: Dictionary) -> int: return int(s["side"]))
	if sides == [0, 1]:
		return "1v1"
	if sides == [0, 0, 1]:
		return "coop"
	return "custom"


## The host turns the same delay for both players on or off.
func set_same_delay(on: bool) -> void:
	if is_host:
		same_delay = on
		changed.emit()
		_send_lobby()


## The host sets the difficulty of the computer in slot `i`.
func set_level(i: int, lvl: String) -> void:
	if is_host and i >= 0 and i < slots.size() and _is_computer(slots[i]) and LEVELS.has(lvl):
		slots[i]["who"] = lvl
		strategy_ai = lvl
		changed.emit()
		_send_lobby()


## The host sets the plan (strategy) of the computer in slot `i`; it travels in the slots to the guest and in make_cfg to the match.
func set_strategy(i: int, st: String) -> void:
	if is_host and i >= 0 and i < slots.size() and _is_computer(slots[i]) and (st == "random" or AI.listed_strategies().has(st)):
		slots[i]["strategy"] = st
		changed.emit()
		_send_lobby()


## What stops the host from starting ("" = nothing).
func problem() -> String:
	var sides := {}
	for s in slots:
		sides[int(s["side"])] = true
	if sides.size() < 2:
		return "Everyone is on one team."
	if not all_seated():
		return "Waiting for your friend to join."
	return ""


## Everyone who is going to play has arrived.
func all_seated() -> bool:
	for s in slots:
		if s["who"] == "remote" and int(s.get("peer", -1)) < 0 and not bool(s.get("cpu", false)):
			return false
	return online


func _public_slots() -> Array:
	var out: Array = []
	for s in slots:
		var c: Dictionary = s.duplicate()
		c["here"] = s["who"] != "remote" or int(s.get("peer", -1)) >= 0
		c.erase("peer")
		out.append(c)
	return out


func _send_lobby() -> void:
	if not is_host or not link or not link.connected:
		return
	var ps := _public_specs()
	for i in slots.size():
		if slots[i]["who"] == "remote" and int(slots[i].get("peer", -1)) >= 0:
			link.send({"t": "lobby", "map": map, "mode": mode, "slots": _public_slots(), "you": i, "same": same_delay, "camp": campaign,
				"specs": ps, "talk": spec_talk}, int(slots[i]["peer"]))
	for sp in specs:
		link.send({"t": "lobby", "map": map, "mode": mode, "slots": _public_slots(), "you": -1, "spec": int(sp["n"]), "same": same_delay,
			"camp": campaign, "specs": ps, "talk": spec_talk}, int(sp["peer"]))


## The spectators as the guests see them: their number and round trip to the host.
func _public_specs() -> Array:
	var out: Array = []
	for sp in specs:
		out.append({"n": int(sp["n"]), "ping": int(ping_of.get(int(sp["peer"]), -1))})
	return out


## Host: is this relay id a spectator?
func is_spec(peer: int) -> bool:
	return specs.any(func(sp: Dictionary) -> bool: return int(sp["peer"]) == peer)


## Host: make this relay id a spectator (false: the spectators' places are full).
func _add_spec(peer: int) -> bool:
	if is_spec(peer):
		return true
	if specs.size() >= SPEC_MAX:
		return false
	specs.append({"peer": peer, "n": _spec_next})
	_spec_next += 1
	return true


func _drop_spec(peer: int) -> void:
	specs = specs.filter(func(sp: Dictionary) -> bool: return int(sp["peer"]) != peer)


## The relay ids of the spectators (host).
func spec_peers() -> Array:
	return specs.map(func(sp: Dictionary) -> int: return int(sp["peer"]))


## The number of a spectator (host): "SPECTATOR 2". 0: not one.
func spec_no(peer: int) -> int:
	for sp in specs:
		if int(sp["peer"]) == peer:
			return int(sp["n"])
	return 0


## The host lets spectators talk to the players (on) or keeps their chat among themselves (off, the default).
func set_spec_talk(on: bool) -> void:
	if is_host:
		spec_talk = on
		changed.emit()
		_send_lobby()


## Start the match (host). Main.start(cfg) builds the game and calls begin() with the resolved cfg.
func make_cfg() -> Dictionary:
	var sl: Array = []
	for s in slots:
		var c: Dictionary = s.duplicate()
		c.erase("here")
		sl.append(c)
	var cfg := {"map": map, "slots": sl, "seed": randi(), "net": {"role": "host", "lobby": self, "specs": spec_peers(), "talk": spec_talk}}
	if not campaign.is_empty():
		cfg["campaign"] = campaign.duplicate()
		_campaign_slots(sl, cfg["campaign"])      # (computer seats: campaign-watch)
	return cfg


# ------------------------------------------------------------------ both

## Main.start made the game: tell the guests and open the session. `cfg` is the resolved setup
## (factions, colours, map) that both sides build the same match from.
func begin(game: Game, cfg: Dictionary) -> void:
	started = true
	if is_host:
		var peers := {}
		for i in cfg["slots"].size():
			var pr := int(cfg["slots"][i].get("peer", -1))
			if cfg["slots"][i]["who"] == "remote" and pr >= 0:
				peers[pr] = i
		for pr in peers:
			var gc := _guest_cfg(cfg, int(peers[pr]))
			link.send({"t": "start", "cfg": gc, "team": int(peers[pr]), "same": same_delay}, int(pr))
		late_cfg = _guest_cfg(cfg, -1)
		begun_cfg = cfg
		var s := NetSession.attach(game, link, true, 0, peers, same_delay)
		s.lobby = self
		s.spec_talk = spec_talk
		for sp in specs:
			_start_spec(int(sp["peer"]))
			s.add_spectator(int(sp["peer"]), int(sp["n"]))
	else:
		var s := NetSession.attach(game, link, false, my_slot, {}, same_delay)
		s.lobby = self
		if spectating:
			s.watch_only(my_spec)


## Host: send the start to a spectator (the match's setup with every player a stranger: it plays nobody).
func _start_spec(peer: int) -> void:
	link.send({"t": "start", "cfg": late_cfg, "team": -1, "spec": spec_no(peer), "same": same_delay, "talk": spec_talk}, peer)


## Host: a friend knocks once the match is under way: it may watch (a spectator's place is free), never play.
func _late_hi(from: int) -> void:
	var s: NetSession = null
	if get_parent() and get_parent().get("game") is Game and get_parent().game.net:
		s = get_parent().game.net
	if s == null or not s.is_host or s.game.over or not campaign.is_empty():
		link.send({"t": "refuse", "m": "This match is already over."}, from)
		return
	if s.spec_peers.has(from):
		_start_spec(from)                 # (its start was lost, or came before its page was ready: again)
		return
	if s.peer_team.has(from):
		# (the relay gives a new connection the lowest free id: someone joining after a player dropped out gets that
		# player's id and was ignored without a word, "Waiting for the host..." for ever, playtest 2026-11-21; a player
		# who left can't take their seat back, the computer plays it, so say so)
		if s.lost_peers.has(from):
			link.send({"t": "refuse", "m": "The match is under way: a player who left can't come back into it (a computer plays that side now)."}, from)
		return
	if not _add_spec(from):
		link.send({"t": "refuse", "m": "The match has begun and every spectator's place is taken."}, from)
		return
	_start_spec(from)
	s.add_spectator(from, spec_no(from))
	print("[online] spectator %d joined the match under way (relay id %d)" % [spec_no(from), from])


func _guest_cfg(cfg: Dictionary, team: int) -> Dictionary:
	var c := {"map": cfg["map"], "seed": cfg["seed"], "slots": []}
	for k in ["gear_turn", "gear_links"]:
		if cfg.has(k):
			c[k] = cfg[k]
	if cfg.has("campaign"):
		c["campaign"] = cfg["campaign"].duplicate()      # (the guest's mission only shows what the host's sends)
	for i in cfg["slots"].size():
		var s: Dictionary = cfg["slots"][i].duplicate()
		s.erase("peer")
		s["who"] = "you" if i == team else ("remote" if cfg["slots"][i]["who"] in ["you", "remote"] else "easy")
		c["slots"].append(s)
	return c


# ------------------------------------------------------------------ relay

func _on_opened(_id: int) -> void:
	if is_host:
		status = "Room %s is open. Tell your friend the code." % code
	else:
		status = "Joined room %s. Waiting for the host..." % code
		link.send(_hi())
		_hi_t = HI_EVERY
		_wait_t = 0.0
	online = true
	changed.emit()


func _process(delta: float) -> void:
	if not online or started or link == null or not link.is_open():
		return
	if not is_host and not _got_lobby:
		_hi_t -= delta
		_wait_t += delta
		if _hi_t <= 0.0:
			_hi_t = HI_EVERY
			link.send(_hi())
		if _wait_t >= NO_ANSWER and not _no_answer:
			_no_answer = true
			status = "No answer from the host yet. Check the room code, and that the host's room is still open. Still trying..."
			changed.emit()
	if is_host:
		_resend_t -= delta
		if _resend_t <= 0.0:
			_resend_t = RESEND
			_send_lobby()            # (a room lost on the way is put right within a few seconds)
	_ping_t -= delta
	if _ping_t <= 0.0 and (is_host or _got_lobby):
		_ping_t = PING_EVERY
		_ping_k += 1
		_ping_out[_ping_k] = Time.get_ticks_msec()
		link.send({"t": "lping", "k": _ping_k}, 0)
		if _ping_out.size() > 30:
			_ping_out.erase(_ping_out.keys().min())


## The round trip shown in the room: "Ping to the host: 85 ms" ("" before the first).
func ping_text() -> String:
	if ping_ms < 0:
		return ""
	return (Loc.t("Ping to your friend: %d ms") if is_host else Loc.t("Ping to the host: %d ms")) % ping_ms


func _on_notice(d: Dictionary) -> void:
	match String(d.get("t", "")):
		"error":
			refused = String(d.get("m", "Refused."))
			status = refused
			failed.emit(refused)
		"closed":
			status = "The host left the game."
			online = false
			failed.emit(status)
		"leave":
			if is_host:
				var gone := int(d.get("id", -2))
				if is_spec(gone):
					_drop_spec(gone)              # (a spectator went: nothing else changes; in a match the session hears it too)
					ping_of.erase(gone)
					if not started:
						status = "A spectator left."
						changed.emit()
						_send_lobby()
					return
				for s in slots:
					if int(s.get("peer", -1)) == gone:
						s["peer"] = -1
				ping_of.erase(gone)
				status = "Your friend left. Waiting for someone to join."
				changed.emit()
				_send_lobby()


func _on_message(from: int, m: Dictionary) -> void:
	match String(m.get("t", "")):
		"hi":
			if not is_host:
				return
			if String(m.get("ver", "")) != version:
				link.send({"t": "refuse", "m": "The host plays version %s, you play %s. Both need the same version." % [version, m.get("ver", "?")]}, from)
				return
			if not ranked.is_empty():
				_ranked_hi(from, String(m.get("tk", "")))
				return
			if started:
				_late_hi(from)               # (the match is under way: a friend may still come to watch)
				return
			for s in slots:
				if s["who"] == "remote" and int(s.get("peer", -1)) == from:
					_send_lobby()            # (seated, but its room never came: again)
					return
			if is_spec(from):
				_send_lobby()
				return
			if not bool(m.get("spec", false)) and not tour.is_empty() and int(m.get("seat", -1)) > 0:
				# a TEAM tournament's room (docs/tournament_formats.md): each player sits in the slot the bracket gives it
				var want := int(m["seat"])
				if want < slots.size() and slots[want]["who"] == "remote":
					slots[want]["peer"] = from       # (the same player again from a new connection: the newer one sits)
					status = "A friend joined."
					changed.emit()
					_send_lobby()
					return
			if not bool(m.get("spec", false)):
				for s in slots:
					if s["who"] == "remote" and int(s.get("peer", -1)) < 0 and not bool(s.get("cpu", false)):
						s["peer"] = from
						status = "A friend joined."
						changed.emit()
						_send_lobby()
						return
			# every seat taken (or it asked to watch): it watches, while a spectator's place is free (not in a campaign
			# room: a mission's story runs for its two players)
			if (campaign.is_empty() or cpu_room()) and _add_spec(from):      # (campaign-watch: a computer's seat: the friend watches)
				status = "A spectator joined."
				changed.emit()
				_send_lobby()
				return
			link.send({"t": "refuse", "m": "The room is full."}, from)
		"set":
			if not is_host or not ranked.is_empty():
				return                  # (ranked: the ladder fixed each player's faction)
			var seat := -1
			for i in slots.size():
				if slots[i]["who"] == "remote" and int(slots[i].get("peer", -1)) == from:
					seat = i
			if started:
				return
			if seat >= 0 and bool(m.get("spec", false)) and campaign.is_empty():
				# SPECTATOR picked in its FACTION list: the seat is freed and it watches
				if not _add_spec(from):
					link.send({"t": "deny", "m": "Every spectator's place is taken."}, from)
					return
				slots[seat]["peer"] = -1
				status = "A friend watches as a spectator."
				changed.emit()
				_send_lobby()
				return
			if seat < 0 and is_spec(from) and m.has("faction"):
				# a spectator picks a faction: back to a free seat, if there is one
				for i in slots.size():
					if slots[i]["who"] == "remote" and int(slots[i].get("peer", -1)) < 0:
						seat = i
						break
				if seat < 0:
					link.send({"t": "deny", "m": "No free seat: every player's place is taken."}, from)
					return
				_drop_spec(from)
				slots[seat]["peer"] = from
				status = "A spectator took a seat."
			if seat < 0:
				return
			if m.has("faction") and FACTIONS.has(String(m["faction"])) and not tour_lock:
				slots[seat]["faction"] = String(m["faction"])
			var bad := false
			if m.has("colour"):
				var c := int(m["colour"])
				if c < Defs.COLOUR_FITS_MAP or c >= Defs.PALETTE.size() or colour_taken(c, seat):
					denied += 1
					bad = true
				else:
					slots[seat]["colour"] = c
			changed.emit()
			_send_lobby()
			if bad:
				link.send({"t": "deny", "m": "That colour is already taken."}, from)
		"lping":
			link.send({"t": "lpong", "k": int(m.get("k", 0))}, from)
		"lpong":
			var k := int(m.get("k", 0))
			if _ping_out.has(k):
				var rtt := Time.get_ticks_msec() - int(_ping_out[k])
				_ping_out.erase(k)
				if is_host:
					ping_of[from] = rtt
					ping_ms = 0
					for pr in ping_of:
						if not is_spec(int(pr)):          # (a spectator's round trip is shown on its own row)
							ping_ms = maxi(ping_ms, int(ping_of[pr]))
				else:
					ping_ms = rtt
				pinged.emit()
		"deny":
			if not is_host:
				status = String(m.get("m", "Refused."))
				_deny_ms = Time.get_ticks_msec()
				changed.emit()
		"lobby":
			if is_host:
				return
			map = String(m.get("map", map))
			mode = String(m.get("mode", mode))
			same_delay = bool(m.get("same", same_delay))
			campaign = m.get("camp", {}) if m.get("camp", {}) is Dictionary else {}
			var sps: Array = m.get("specs", []) if m.get("specs", []) is Array else []
			var hs := hash([m.get("map"), m.get("mode"), m.get("same"), m.get("slots"), m.get("you"), m.get("camp"), m.get("talk"),
				sps.map(func(x) -> int: return int(x.get("n", 0)) if x is Dictionary else 0), m.get("spec")])
			if _got_lobby and hs == _lobby_hash:
				if sps != specs:
					specs = sps
					spec_pinged.emit()     # (only the spectators' round trips changed: their row, not the whole page)
				return                  # (the host's regular resend: nothing new, the page is left as it is)
			_lobby_hash = hs
			slots = m.get("slots", [])
			my_slot = int(m.get("you", 0))
			specs = sps
			spectating = my_slot < 0
			my_spec = int(m.get("spec", -1))
			spec_talk = bool(m.get("talk", false))
			if not _got_lobby or _no_answer or Time.get_ticks_msec() - _deny_ms > 2500:
				status = "In the room. The host starts the game."     # (a refusal's words stay a little, then the room's)
			_got_lobby = true
			_no_answer = false
			changed.emit()
		"refuse":
			refused = String(m.get("m", "Refused."))
			status = refused
			online = false
			failed.emit(refused)
		"start":
			if is_host or started:
				return
			var c: Dictionary = m["cfg"]
			my_slot = int(m.get("team", my_slot))
			spectating = my_slot < 0
			if spectating:
				my_spec = int(m.get("spec", my_spec))
				spec_talk = bool(m.get("talk", spec_talk))
			same_delay = bool(m.get("same", same_delay))
			started = true
			c["net"] = {"role": "guest", "lobby": self, "spec": spectating}
			start_now.emit(c)


func _hi() -> Dictionary:
	var h := {"t": "hi", "ver": version}
	if want_spec:
		h["spec"] = true
	if ticket != "":
		h["tk"] = ticket
	if tour_seat > 0:
		h["seat"] = tour_seat
	return h


## Host, ranked: seat a guest by its ticket (the ladder's signature over the match, the player and the slot), or
## refuse it. A ticket for another match, a forged or an expired one, or a slot already taken by someone else: refused.
func _ranked_hi(from: int, tk: String) -> void:
	var t := LadderTicket.check(tk, String(ranked.get("secret", "")), String(ranked.get("match", "")))
	if t.has("error"):
		link.send({"t": "refuse", "m": "This ranked match refused you: %s." % t["error"]}, from)
		print("[ranked] refused relay id %d: %s" % [from, t["error"]])
		return
	var seat := int(t["seat"])
	if seat < 0 or seat >= slots.size() or String(ranked.get("seats", {}).get(String(t["sid"]), "")) != str(seat):
		link.send({"t": "refuse", "m": "This ranked match refused you: not one of its players."}, from)
		return
	if started:
		_ranked_rejoin(from, seat)
		return
	slots[seat]["peer"] = from         # (the same player again from a new connection: the newer one sits)
	seated_ids[seat] = String(t["sid"])
	status = "Player %d is in." % (seat + 1)
	changed.emit()
	_send_lobby()


## Host, ranked, the match under way: the player of `seat` (its ticket proved it) comes back on a new connection after
## theirs dropped: the session gives them their side again (NetSession.rejoin: a fresh picture of everything they can
## see) and they get their own start; the match waits (paused) until their game has loaded (docs/ranked_ladder.md).
func _ranked_rejoin(from: int, seat: int) -> void:
	var s: NetSession = null
	if get_parent() and get_parent().get("game") is Game and get_parent().game.net:
		s = get_parent().game.net
	if s == null or not s.is_host or s.game.over:
		link.send({"t": "refuse", "m": "This match is already over."}, from)
		return
	if s.peer_team.has(from) and int(s.peer_team[from]) == seat and not s.lost_peers.has(from) and not s.rejoining.has(from):
		return                            # (its start is on its way; a "hi" said twice)
	slots[seat]["peer"] = from
	s.rejoin(from, seat)
	link.send({"t": "start", "cfg": _guest_cfg(begun_cfg, seat), "team": seat, "same": same_delay}, from)
	print("[ranked] seat %d rejoined the match on relay id %d" % [seat, from])
	rejoined.emit(seat)


## Guest: choose my faction ("spectator": leave my seat and watch; a faction while watching: take a free seat back).
func choose_faction(f: String) -> void:
	if is_host:
		return
	if f == "spectator":
		link.send({"t": "set", "spec": true})
	else:
		link.send({"t": "set", "faction": f})


## Guest: join only to watch (JOIN TO WATCH), even with a seat free.
var want_spec := false


## TOURNAMENTS (docs/tournament.md): a room made from a tournament's bracket: {"tid", "mid", "gi"} ({} a friendly room).
## `tour_lock`: the map and the factions are the bracket's: nobody changes them in the room.
var tour := {}
var tour_lock := false
var tour_seat := -1                       # guest of a team tournament's room: the slot the bracket gives me


## Host, TOURNAMENTS: the room's slots straight from the bracket (Tournament.game_slots): slot 0 is the host ("you"),
## every other person a "remote" seat kept for its player (tour_seat), a computer member a computer. Locked.
func tour_setup(map_id: String, gslots: Array) -> void:
	mode = "custom" if gslots.size() > 2 else "1v1"
	slots = []
	for i in gslots.size():
		var g: Dictionary = gslots[i]
		var who := "you" if i == 0 else ("remote" if String(g["who"]) == "human" else String(g["who"]))
		var sl := _slot(who, int(g["side"]))
		sl["faction"] = String(g["faction"])
		if who != "you" and who != "remote":
			sl["strategy"] = String(g.get("strategy", "balanced"))
		slots.append(sl)
	map = map_id
	tour_lock = true
	changed.emit()
	_send_lobby()


## Guest: choose my colour (the host refuses one somebody else has).
func choose_colour(c: int) -> void:
	if not is_host:
		link.send({"t": "set", "colour": c})
