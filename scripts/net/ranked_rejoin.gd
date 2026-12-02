class_name RankedRejoin
extends Node
## RANKED: bring the player back into their match after the connection drops (docs/ranked_ladder.md "Reconnect").
## Kept beside Main for the whole ranked match. When the link to the match host closes (or nothing has come from it for
## SILENT_DROP s while the match was not paused: a connection that died without closing) it asks the ladder for a fresh
## seat ticket (GET /rejoin) every TRY_EVERY s and joins the match host's room again; the host seats the same player,
## sends the match as it stands now and waits (paused) until this game has loaded. The match host waits LADDER_GRACE
## (60 s) for a player who dropped; after that the match counts as a loss for them, so this stops trying at GIVE_UP.
## The HUD's banner says what is going on (NetSession.gone_why).

const GIVE_UP := 75.0
const TRY_EVERY := 3.0
const SILENT_DROP := 12.0

var main: Node
var match_id := ""
var trying := false
var status := ""
var attempts := 0
var rejoins := 0                    # times this match was joined again
var _net: NetSession
var _t := 0.0
var _try_t := 0.0
var _quiet_t := 0.0
var _busy := false
var _old_lobby: NetLobby


## Start watching the ranked match `mid` that Main is playing (one at a time).
static func watch(m: Node, mid: String) -> RankedRejoin:
	var old := m.get_node_or_null("RankedRejoin")
	if old:
		old.name = "RankedRejoinOld"
		old.queue_free()
	var r := RankedRejoin.new()
	r.name = "RankedRejoin"
	r.main = m
	r.match_id = mid
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(r)
	return r


func _process(delta: float) -> void:
	var g = main.game
	if g == null or not is_instance_valid(g):
		if not trying:
			queue_free()                # (back at the menu)
		return
	if g.net == null or g.over:
		if g.over:
			queue_free()
		return
	if g.net != _net:
		_hook(g.net)
	if trying:
		_t += delta
		_try_t -= delta
		if _t >= GIVE_UP:
			trying = false
			status = "Could not get back into the match: it counts as a loss. MENU > QUIT TO MENU to leave."
			_say(status)
			return
		_say(Loc.t("Connection lost: getting back into the match (%d s)...") % int(GIVE_UP - _t) if status == "" else Loc.t(status))
		if _try_t <= 0.0 and not _busy:
			_try()
		return
	# a connection that died without closing: nothing from the host for a while, though the match is not paused
	if _net.waiting and not _net.paused():
		_quiet_t += delta
		if _quiet_t >= SILENT_DROP:
			_quiet_t = 0.0
			print("[ranked] no word from the match server for %d s: reconnecting" % int(SILENT_DROP))
			_net.link.close("silent")
	else:
		_quiet_t = 0.0


func _hook(s: NetSession) -> void:
	if trying:
		rejoins += 1                      # (the new game of a rejoin: we are back)
		print("[ranked] back in match %s" % match_id)
		if _old_lobby and is_instance_valid(_old_lobby):
			_old_lobby.queue_free()
		_old_lobby = null
	trying = false
	status = ""
	_quiet_t = 0.0
	_net = s
	s.lost.connect(_on_lost)


func _on_lost(why: String) -> void:
	if main.game == null or main.game.over or trying:
		return
	print("[ranked] the connection to the match server dropped (%s): rejoining" % why)
	trying = true
	_t = 0.0
	_try_t = 1.0
	attempts = 0
	status = ""


func _say(text: String) -> void:
	if _net and is_instance_valid(_net):
		_net.gone_why = text


func _try() -> void:
	_busy = true
	attempts += 1
	RankedMenu.client(main).rejoin(func(d: Dictionary) -> void:
		_busy = false
		_try_t = TRY_EVERY
		if not trying:
			return
		var st := String(d.get("state", ""))
		if st == "found" and String(d.get("match", "")) == match_id:
			_join(d)
		elif st == "none" and attempts >= 3:      # (asked a few times: the match is over, or the server gave up on us)
			trying = false
			status = "The match is over: the server no longer holds a seat for you. MENU > QUIT TO MENU to leave."
			_say(Loc.t(status)))                   # (no answer from the ladder: the next try)


func _join(d: Dictionary) -> void:
	# (the old room's link is closed already; its game stays on screen until the new one starts, then Main frees it)
	if main.net_lobby and is_instance_valid(main.net_lobby):
		_old_lobby = main.net_lobby
	var l := NetLobby.new()
	main.add_child(l)
	main.net_lobby = l
	l.ticket = String(d.get("ticket", ""))
	l.failed.connect(func(why: String) -> void:
		print("[ranked] rejoin refused: ", why)
		if l == main.net_lobby and trying:
			_try_t = TRY_EVERY)
	l.start_now.connect(func(cfg: Dictionary) -> void:
		main.ranked_match = match_id
		main.start(cfg))
	l.join(String(d.get("relay", Settings.relay_url)), String(d.get("room", "")))
