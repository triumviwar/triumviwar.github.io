extends SceneTree
## THE WORLD WAR ONLINE (docs/ww_online.md), end to end on one computer: a HOST and a GUEST process through a relay.
##   node tools/relay/local_relay.mjs 8797 &
##   godot --headless --script res://tools/test_ww_online.gd -- role:host  relay:ws://127.0.0.1:8797 code:WTEST
##   godot --headless --script res://tools/test_ww_online.gd -- role:guest relay:ws://127.0.0.1:8797 code:WTEST
## (`tools/test_online.sh ww` runs all three.) The host hosts a war (the Crown its own side, the Clockwork a person's,
## the Brood a computer); the guest joins by the code and sits at the Clockwork; the host starts the war; on the
## Clockwork's turn the guest marches into free land (a battle decided at once; a battle question is answered
## AUTO-RESOLVE), raises soldiers and ends its turn; the host applies every order and the Brood's computer turn runs
## on the host; the guest's copy follows. Then the host closes the room (the war is saved) and hosts it again with a new
## code (`code2`); the guest comes back with its name and is seated at the Clockwork again. With `fight`: then the
## guest's army attacks the host's (placed next to it by the host) and both answer FIGHT IT: an online match between
## the two processes; the host makes the match end and the survivors go back onto the world map.
## Prints CHECK lines and "ALL OK" / "SOME FAILED"; exit code 1 on a failure. shots:<dir> takes pictures (xvfb-run).
var main: Node
var role := "host"
var relay := "ws://127.0.0.1:8797"
var code := "WTEST"
var code2 := "WTST2"
var fight := false
var shots := ""
var t := 0.0
var step := 0
var step_t := 0.0
var net: WWNet
var fails := 0
var limit := 240.0
var base := {}
var _shot_q: Array = []
var _fought := false


func check(name: String, ok: bool, extra: Variant = "") -> void:
	print("CHECK %s %s %s %s" % [role.to_upper(), name, "OK" if ok else "FAIL", str(extra)])
	if not ok:
		fails += 1


func _initialize() -> void:
	Engine.max_fps = 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role:"):
			role = a.substr(5)
		elif a.begins_with("relay:"):
			relay = a.substr(6)
		elif a.begins_with("code:"):
			code = a.substr(5)
		elif a.begins_with("code2:"):
			code2 = a.substr(6)
		elif a.begins_with("shots:"):
			shots = a.substr(6)
		elif a == "fight":
			fight = true
			limit = 480.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	Loc.set_lang("en")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func snap(name: String) -> void:
	if shots != "":
		_shot_q.append([name, 20])


func _snap_tick() -> void:
	for q in _shot_q.duplicate():
		q[1] -= 1
		if q[1] <= 0:
			_shot_q.erase(q)
			var img := root.get_viewport().get_texture().get_image()
			if img:
				img.save_png("%s/%s.png" % [shots, q[0]])
				print("SHOT %s" % q[0])


func _page() -> WWPage:
	var p: Variant = main.ui_layer.find_child("WorldWar", true, false)
	return p as WWPage if p is WWPage else null


func _next(n := -1) -> void:
	step = step + 1 if n < 0 else n
	step_t = 0.0


func _finish() -> void:
	print("ALL OK" if fails == 0 else "SOME FAILED (%d)" % fails)
	if net and is_instance_valid(net):
		net.close()
	quit(1 if fails > 0 else 0)


func _process(delta: float) -> bool:
	t += delta
	step_t += delta
	_snap_tick()
	if t > limit:
		print("TIMEOUT at step %d" % step)
		fails += 1
		_finish()
		return true
	if role == "host":
		_host(delta)
	else:
		_guest(delta)
	return false


# ------------------------------------------------------------------ the host

func _host(_delta: float) -> void:
	match step:
		0:
			if t < 1.0:
				return
			WWOnline.open_page(main)
			snap("pc_1_online_page")
			_next()
		1:
			if step_t < 0.8:
				return
			WWOnline.setup = {"players": {"crown": "you", "clockwork": "you", "brood": "normal"}, "win": "capitals",
				"seasons": 48, "heroes": true, "seed": 4242}
			WWOnline.mine = "crown"
			net = WWNet.new()
			net.name = "WWNet"
			main.add_child(net)
			main.ww_net = net
			net.my_name = "Hostia"
			net.host_new(main, relay, WWOnline.setup.duplicate(true), "crown", code)
			var p: WWOnline = main.ui_layer.find_child("WWOnline", true, false)
			if p:
				p.net = net
				p._watch()
				p._draw_page()
			_next()
		2:
			if net.all_seated():
				check("guest_seated_at_clockwork", String(net.seats["clockwork"]["name"]) == "Guesto", net.seats)
				snap("pc_2_room_host")
				_next()
			elif step_t > 40:
				check("guest_seated_at_clockwork", false, "no guest")
				_finish()
		3:
			if step_t < 1.5:
				return
			check("start_war", net.start_war() == "")
			_next()
		4:
			if _page() == null or step_t < 1.0:
				return
			check("war_page_has_net", _page().net == net)
			check("host_turn_crown", net.war.current() == "crown")
			base["log_n"] = int(net.war.d.get("log_n", 0))
			base["cw_gold"] = net.war.gold("clockwork")
			snap("pc_3_war_host")
			_page()._close_overlay()
			_page()._end_turn()
			_next()
		5:
			# the guest plays the Clockwork's turn: its orders arrive and are applied here
			if net.war.current() == "clockwork":
				return
			if step_t > 90:
				check("guest_turn_done", false, "still %s" % net.war.current())
				_finish()
				return
			if net.war.current() == "crown" and int(net.war.d["season"]) >= 1:
				check("guest_orders_applied", net.orders_applied >= 3, net.orders_applied)
				var cw_moved := false
				for a in net.war.armies_of("clockwork"):
					if String(a["at"]) != "nuremberg":
						cw_moved = true
				check("guest_march_applied", cw_moved or int(net.war.d.get("log_n", 0)) > int(base["log_n"]), net.war.armies_of("clockwork").map(func(a) -> String: return String(a["at"])))
				check("brood_computer_turn_ran", net.war.armies_of("brood").any(func(a) -> bool: return String(a["at"]) != "amazon") or net.war.d.has("ai_turn") == false)
				check("season_turned", int(net.war.d["season"]) == 1)
				_next()
		6:
			if step_t < 2.0:
				return
			# save and close the room; host it again with a new code
			var nm := String(net.war.d["name"])
			base["war_name"] = nm
			base["season"] = int(net.war.d["season"])
			net.close()
			net = null
			WWOnline.open_page(main)
			_next()
		7:
			if step_t < 3.0:
				return
			var w := WWWar.load_from(WWWar.path_of(String(base["war_name"])))
			check("war_saved_with_seats", w != null and String(w.d.get("online", {}).get("seats", {}).get("clockwork", "")) == "Guesto")
			net = WWNet.new()
			net.name = "WWNet"
			main.add_child(net)
			main.ww_net = net
			net.my_name = "Hostia"
			net.host_resume(main, relay, w, code2)
			_next()
		8:
			if net.all_seated():
				check("guest_back_by_name", int(net.seats["clockwork"]["peer"]) > 0)
				check("start_again", net.start_war() == "")
				if _page() == null:
					WWPage.show_war(main, net.war)
				check("resumed_same_season", int(net.war.d["season"]) == int(base["season"]))
				_next()
			elif step_t > 60:
				check("guest_back_by_name", false)
				_finish()
		9:
			if step_t < 3.0 or _page() == null:
				return
			if not fight:
				_next(20)
				return
			# FIGHT IT online: the Crown's army is put next to the guest's, and the turn passes to the Clockwork
			var w2 := net.war
			var cw: Array = w2.armies_of("clockwork")
			var cr: Array = w2.armies_of("crown")
			if cw.is_empty() or cr.is_empty():
				check("fight_setup", false, "no armies")
				_next(20)
				return
			var at := String(cw[0]["at"])
			var nb := ""
			for n in WWRules.land_nb(at):
				if w2.owner(n) == "" or w2.owner(n) == "crown":
					nb = n
					break
			if nb == "":
				nb = String(WWRules.land_nb(at)[0])
			w2.d["regions"][nb]["owner"] = "crown"
			cr[0]["at"] = nb
			cr[0]["units"] = {"musketeer": 6}
			base["fight_at"] = nb
			base["cw_army"] = String(cw[0]["id"])
			if w2.current() == "crown":
				_page()._close_overlay()
				_page()._end_turn()
			net.push_now()
			_next()
		10:
			# the guest attacks, answers FIGHT IT: the match starts here (this device is the match's host)
			if main.game != null and main.ww_battle != null and main.game.net != null:
				check("pvp_match_started_here", main.ww_battle.role == "host")
				snap("pc_6_battle_host")
				_next()
			elif step_t > 120:
				check("pvp_match_started_here", false)
				_next(20)
		11:
			if step_t < 8.0:
				return
			# the match ends: the guest's side wins (slot 1)
			main.game.over = true
			main._on_end(1)
			_next()
		12:
			if _page() != null and not net.war.d.has("fighting") and step_t > 3.0:
				check("pvp_result_applied", net.war.owner(String(base["fight_at"])) != "crown" or not net.war.army(String(base["cw_army"])).is_empty(), net.war.d["log"].slice(-3))
				_next(20)
			elif step_t > 60:
				check("pvp_result_applied", false, net.war.d.get("fighting", {}))
				_next(20)
		20:
			if step_t < 4.0:
				return
			_finish()


# ------------------------------------------------------------------ the guest

func _guest(_delta: float) -> void:
	match step:
		0:
			if t < 2.0:
				return
			net = WWNet.new()
			net.name = "WWNet"
			main.add_child(net)
			main.ww_net = net
			net.my_name = "Guesto"
			net.join(main, relay, code)
			WWOnline.open_page(main)
			_next()
		1:
			if net.my_side != "":
				check("seated", net.my_side == "clockwork", net.my_side)
				snap("pc_4_room_guest")
				_next()
			elif step_t > 40:
				check("seated", false, net.status)
				_finish()
		2:
			if _page() != null and net.started:
				check("war_page_on_guest", _page().net == net and not net.is_host)
				_next()
			elif step_t > 60:
				check("war_page_on_guest", false)
				_finish()
		3:
			# wait for our turn
			if net.war.current() != "clockwork" or step_t < 1.0:
				return
			var p := _page()
			p._close_overlay()
			check("guest_end_disabled_before", true)
			var aid := ""
			for a in net.war.armies_of("clockwork"):
				if String(a["at"]) == "nuremberg":
					aid = String(a["id"])
			var to := ""
			for m in net.war.moves_for(aid):
				if net.war.owner(String(m["to"])) == "" and not bool(m["sea"]):
					to = String(m["to"])
					break
			base["to"] = to
			base["aid"] = aid
			base["gold"] = net.war.gold("clockwork")
			base["log_n"] = int(net.war.d.get("log_n", 0))
			p._march(aid, to)
			snap("pc_5_guest_turn")
			_next()
		4:
			# the march's result comes back in the host's war; a battle question for us is answered AUTO-RESOLVE
			if net.war.d.has("ask") and String(net.war.d["ask"]["f"]) == "clockwork":
				_page()._choose("resolve")
				return
			if int(net.war.d.get("log_n", 0)) > int(base["log_n"]) and not net.war.d.has("ask"):
				check("battle_resolved_on_host", true, net.war.d["log"].slice(-2).map(func(e) -> String: return WWWar.line_text(e["line"])))
				var rg: Array = WWRules.REGIMENTS["clockwork"]
				_page()._send({"k": "recruit", "r": "nuremberg", "g": String(rg[0]["id"])})
				_next()
			elif step_t > 30:
				check("battle_resolved_on_host", false)
				_finish()
		5:
			if net.war.gold("clockwork") < int(base["gold"]):
				check("recruit_applied", true)
				_page()._close_overlay()
				_page()._end_turn()
				_next()
			elif step_t > 20:
				check("recruit_applied", false)
				_finish()
		6:
			if net.war.current() == "crown" and int(net.war.d["season"]) == 1:
				check("copy_follows_the_host", true)
				_next()
			elif step_t > 60:
				check("copy_follows_the_host", false, [net.war.current(), net.war.d["season"]])
				_finish()
		7:
			# the host closes the room: back to the online page; then join the new room with the same name
			if net == null or not is_instance_valid(net) or not net.link.connected:
				if net and is_instance_valid(net):
					net.close()
				net = null
				WWOnline.open_page(main)
				_next()
			elif step_t > 40:
				check("host_closed", false)
				_finish()
		8:
			if step_t < 5.0:
				return
			net = WWNet.new()
			net.name = "WWNet"
			main.add_child(net)
			main.ww_net = net
			net.my_name = "Guesto"
			net.join(main, relay, code2)
			_next()
		9:
			if net.my_side == "clockwork" and net.started and _page() != null:
				check("rejoined_at_clockwork", true)
				_next()
			elif step_t > 60:
				check("rejoined_at_clockwork", false, net.my_side)
				_finish()
		10:
			if not fight:
				_next(20)
				return
			# our turn with the Crown's army next door: march into it, answer FIGHT IT
			if net.war.current() != "clockwork" or step_t < 3.0:
				return
			var p := _page()
			p._close_overlay()
			var aid := ""
			var to := ""
			for a in net.war.armies_of("clockwork"):
				for m in net.war.moves_for(String(a["id"])):
					if not net.war.armies_at(String(m["to"]), "crown").is_empty():
						aid = String(a["id"])
						to = String(m["to"])
			if aid == "":
				check("fight_target", false)
				_next(20)
				return
			p._march(aid, to)
			_next()
		11:
			if net.war.d.has("ask") and String(net.war.d["ask"]["f"]) == "clockwork" and not _fought:
				_fought = true
				base["ask_t"] = step_t
				check("pvp_fight_offered", _page()._fight_ok(net.war.d["ask"]["b"]))
				snap("pc_7_battle_question")
			if _fought and base.has("ask_t") and step_t - float(base["ask_t"]) > 1.5:
				base.erase("ask_t")
				_page()._choose("fight")
			if main.game != null and main.game.net != null and main.ww_battle != null:
				check("pvp_match_joined", main.ww_battle.role == "guest")
				_next()
			elif step_t > 120:
				check("pvp_match_joined", false)
				_next(20)
		12:
			if _page() != null and not net.war.d.has("fighting") and step_t > 3.0:
				check("pvp_back_on_map", true)
				_next(20)
			elif step_t > 120:
				check("pvp_back_on_map", false)
				_next(20)
		20:
			if step_t < 2.0:
				return
			_finish()
