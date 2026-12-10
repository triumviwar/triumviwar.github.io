extends SceneTree
## COMPUTER SEATS IN A CAMPAIGN ROOM (campaign-watch, docs/campaign_watch.md), end to end on one computer: a relay, a HOST
## and a FRIEND, each its own process (tools/test_online.sh campaign_cpu runs them and checks the CHECK lines).
##   role:host    makes a VERSUS room for The Fürth Line (a02_furth), waits for the friend to sit, then gives BOTH seats to
##                the computer ("watch with a friend"): the friend becomes a watcher, START is allowed; in the match its
##                own side is played by the guild's pilot (Game.autopilot, nothing of its clicks orders), the friend's side
##                (the Machine) by the same mission's pilot as a computer seat ("pilot" slot); both sides move; the run
##                counts for nobody.
##   role:guest   joins, sits, is moved to the watchers when the host gives its seat away, watches the match (every side,
##                no side of its own: its run counts for nobody).
var main: Node
var role := "host"
var relay := "ws://127.0.0.1:8796"
var code := "CPUS"
var mid := "a02_furth"
var limit := 300.0
var watch_secs := 45.0
var t := 0.0
var lobby: NetLobby
var g: Game
var step := 0
var step_t := 0.0
var results := {}
var _moved := {}


func _initialize() -> void:
	Engine.max_fps = 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role:"):
			role = a.substr(5)
		elif a.begins_with("relay:"):
			relay = a.substr(6)
		elif a.begins_with("code:"):
			code = a.substr(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func check(name: String, ok: bool, extra := "") -> void:
	results[name] = ok
	print("CHECK %s %s %s %s" % [role.to_upper(), name, "OK" if ok else "FAIL", extra])


func _process(delta: float) -> bool:
	t += delta
	step_t += delta
	if t < 0.5:
		return false
	if lobby == null:
		_begin()
		return false
	if t > limit:
		print("TIMEOUT %s in step %d" % [role, step])
		_finish()
		return false
	if role == "host":
		_host()
	else:
		_guest()
	return false


func _begin() -> void:
	lobby = NetLobby.new()
	main.add_child(lobby)
	main.net_lobby = lobby
	if role == "host":
		lobby.host(relay, code)
		lobby.set_campaign(mid, "versus", "p1")
		return
	lobby.start_now.connect(func(cfg: Dictionary) -> void:
		print("GUEST got start: slots=%d spec=%s" % [cfg["slots"].size(), str(cfg["net"].get("spec", false))])
		main.start(cfg))
	lobby.join(relay, code)


func _next(s: int) -> void:
	step = s
	step_t = 0.0


func _friend_slot() -> int:
	for i in lobby.slots.size():
		if lobby.slots[i]["who"] == "remote":
			return i
	return -1


func _host_slot() -> int:
	for i in lobby.slots.size():
		if lobby.slots[i]["who"] == "you":
			return i
	return -1


func _host() -> void:
	match step:
		0:
			var fs := _friend_slot()
			if fs >= 0 and int(lobby.slots[fs].get("peer", -1)) >= 0:
				check("friend_seated", true)
				_next(1)
			elif step_t > 60.0:
				check("friend_seated", false)
				_finish()
		1:
			if step_t < 1.0:
				return
			lobby.set_cpu(_friend_slot(), true)
			lobby.set_cpu(_host_slot(), true)
			check("friend_moved_to_watchers", lobby.specs.size() == 1 and int(lobby.slots[_friend_slot()].get("peer", -1)) < 0)
			check("cpu_room", lobby.cpu_room())
			check("start_allowed", lobby.problem() == "", lobby.problem())
			_next(2)
		2:
			if step_t < 2.0:
				return
			var cfg := lobby.make_cfg()
			var who: Array = cfg["slots"].map(func(s: Dictionary) -> String: return String(s["who"]))
			check("friend_seat_is_pilot", who.has("pilot"), str(who))
			check("host_cpu_flag", bool(cfg["campaign"].get("host_cpu", false)))
			main.start(cfg)
			_next(3)
		3:
			if step_t < 1.0:
				return
			g = main.game
			var r: MissionRun = g.mission
			check("host_side_is_computer", g.autopilot and r.autopilot and r.watch_start)
			var other := CampaignAutopilot.of(g, "machine")
			check("machine_seat_runs_pilot", other != null and other.on and other.pilot != null and not other.mine)
			check("no_counting", not r.counts())
			_next(4)
		4:
			_note_moves()
			if step_t > watch_secs or g.over:
				var r: MissionRun = g.mission
				check("guild_moved", _moved.has(r.team_index("guild")), str(_moved))
				check("machine_moved", _moved.has(r.team_index("machine")), str(_moved))
				check("still_not_counting", not r.counts(), "pilot %.0f s clock %.1f paused %s over %s hud_paused %s" % [r.pilot_secs, g.clock, paused, g.over, g.hud.paused if g.hud else "-"])
				_finish()


func _note_moves() -> void:
	for u in g.units:
		if not u.dead and u.velocity.length() > 5.0:
			_moved[u.team] = true


func _guest() -> void:
	match step:
		0:
			if lobby.online and lobby.my_slot >= 0 and not lobby.spectating:
				check("seated", true)
				_next(1)
			elif step_t > 60.0:
				check("seated", false)
				_finish()
		1:
			if lobby.spectating:
				check("became_watcher", true)
				_next(2)
			elif step_t > 60.0:
				check("became_watcher", false)
				_finish()
		2:
			if main.game and is_instance_valid(main.game) and main.game.net != null:
				g = main.game
				check("watching_the_match", g.demo, "demo=%s" % g.demo)
				_next(3)
			elif step_t > 90.0:
				check("watching_the_match", false)
				_finish()
		3:
			_note_moves()
			if step_t > watch_secs * 0.7 or g.over:
				check("sees_both_sides_move", _moved.size() >= 2, str(_moved))
				var r: MissionRun = g.mission
				check("guest_run_counts_for_nobody", r == null or not r.counts())
				_finish()


func _all_ok() -> bool:
	for k in results:
		if not results[k]:
			return false
	return true


func _finish() -> void:
	print("%s %s" % [role.to_upper(), "ALL OK" if _all_ok() and not results.is_empty() else "SOME FAILED"])
	if lobby and is_instance_valid(lobby):
		lobby.dispose()
	quit(0)
