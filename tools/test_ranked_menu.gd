extends SceneTree
## The RANKED page's screens built with made-up answers from the ladder (no server needed): home (with a match still
## going and two regions with their ping), searching, found, the leaderboard of an old season, SEASONS, MY MATCHES with
## a report box open, the result text of a forfeit, and the reconnect banner's words. Each must build without a script
## error and show its key words.   godot --headless --script res://tools/test_ranked_menu.gd
var main: Node
var fails := 0
var t := 0


func check(name: String, ok: bool, extra := "") -> void:
	print("CHECK %s %s %s" % [name, "OK" if ok else "FAIL", extra])
	if not ok:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _texts(n: Node) -> String:
	var s := ""
	if n is Label or n is Button:
		s += n.text + "\n"
	for c in n.get_children():
		s += _texts(c)
	return s


func _process(_d: float) -> bool:
	t += 1
	if t == 10:
		Settings.ladder_url = ""                 # (nothing is asked of a server)
		main.show_ranked()
	if t < 12 or t % 3 != 0:
		return false
	var rm: RankedMenu = _find_rm(main)
	var step := (t - 12) / 3
	match step:
		0:
			check("page_built", rm != null)
			if rm == null:
				return _end()
			var c := RankedMenu.client(main)
			c.token = "t"
			c.me = {"name": "Alice", "season": "Season 2", "rating": 1612, "placement": 0, "rank": 7.0, "wins": 9, "losses": 4, "live": "m_abc123"}
			rm.regions = [{"id": "eu", "label": "EUROPE", "ping": ""}, {"id": "na", "label": "N. AMERICA", "ping": ""}]
			rm.pings = {"eu": 140, "na": 38}
			Settings.ranked_region = "auto"
			rm.state = "home"
			rm._redraw()
		1:
			var tx := _texts(rm)
			check("home_offers_rejoin", tx.contains("REJOIN THE MATCH"), "")
			check("home_auto_region_is_the_nearest", rm.queue_region() == "na" and tx.contains("38 ms"), rm.queue_region())
			Settings.ranked_region = "eu"
			check("home_chosen_region", rm.queue_region() == "eu")
			Settings.ranked_region = "auto"
			rm._busy = true                          # (no polling: there is no server here)
			rm.state = "searching"
			rm.found = {"opponent": {"name": "Bruno"}}
			rm._redraw()
		2:
			check("searching_screen", _texts(rm).contains("SEARCHING"))
			rm.state = "found"
			rm.found = {"opponent": {"name": "Bruno", "faction": "brood", "rating": 1590}}
			rm._redraw()
		3:
			check("found_screen", _texts(rm).contains("Bruno"))
			rm.seasons = [{"id": 2, "name": "Season 2", "start": 1790000000, "ends": 1800000000, "current": true, "you": {"rating": 1612, "games": 13, "wins": 9, "losses": 4, "rank": 7}},
				{"id": 1, "name": "Season 1", "start": 1780000000, "ends": 1790000000, "current": false, "you": null}]
			rm.state = "board"
			rm.board = {"season": "Season 1", "season_id": 1, "current": false, "rows": [{"rank": 1, "name": "Carla", "faction": "crown", "rating": 1800, "wins": 20, "losses": 3, "you": false},
				{"rank": 2, "name": "Alice", "faction": "brood", "rating": 1700, "wins": 15, "losses": 6, "you": true}], "you": {"placement": 0, "rank_here": 2, "rating": 1700}}
			rm._redraw()
		4:
			var tx := _texts(rm)
			check("leaderboard_old_season", tx.contains("Carla") and tx.contains("NEWER"), "")
			rm.state = "seasons"
			rm._redraw()
		5:
			var tx := _texts(rm)
			check("seasons_page", tx.contains("Season 1") and tx.contains("did not play"), "")
			rm.history = [{"id": "m_abc123", "created": 1795000000, "result": "win", "opponent": "Bruno", "opp_faction": "brood", "delta": 14, "forfeit": true},
				{"id": "m_abc124", "created": 1795000100, "result": "loss", "opponent": "Dora", "opp_faction": "crown", "delta": -12, "forfeit": false}]
			rm.state = "history"
			rm._redraw()
		6:
			var tx := _texts(rm)
			check("my_matches_page", tx.contains("Dora") and tx.contains("REPORT"), "")
			var box := RankedMenu.report_box(main, "m_abc123")
			box.name = "ReportBoxTest"
			rm.add_child(box)
			var rp := RankedMenu.result_panel(main, "m_abc123")
			rp.name = "ResultPanelTest"
			main.ui_layer.add_child(rp)
		7:
			var tx := _texts(rm.get_node("ReportBoxTest"))
			check("report_box", tx.contains("CHEATING") and tx.contains("SEND THE REPORT"), "")
			check("result_panel_has_report", _texts(main.ui_layer.get_node("ResultPanelTest")).contains("REPORT A PLAYER"))
			var rt := RankedMenu.result_text({"result": "win", "delta": 14, "rating": 1626, "forfeit": true, "placement": 0})
			check("forfeit_result_text", rt.contains("+14") and rt.contains("forfeit"), rt.replace("\n", " | "))
			return _end()
	return false


func _find_rm(n: Node) -> RankedMenu:
	if n is RankedMenu:
		return n
	for c in n.get_children():
		var r := _find_rm(c)
		if r != null:
			return r
	return null


func _end() -> bool:
	print("RANKED MENU %s" % ("ALL OK" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
	return true
