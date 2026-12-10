extends SceneTree
## PRACTICE ALONE (owner 2026-12-10): a skirmish with only you in it, to train a build order. The lobby lets the last
## computer go, the match starts, runs, and does not end by itself (there is no one to beat).
##   godot --headless --script res://tools/test_practice_alone.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.lobby["map"] = "greenhold"
	main.lobby["slots"] = [{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]
	main.show_skirmish()
	await process_frame
	check(main._lobby_problem() == "", "a normal 1v1 lobby has no problem")
	main.lobby["slots"].remove_at(1)
	check(main._lobby_problem() == "", "you alone: no problem, the match may start")
	main.lobby["slots"] = [{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]
	check(main._lobby_problem() != "", "a computer alone is refused")
	for f in ["crown", "clockwork", "brood"]:
		main.start({"map": "greenhold", "seed": 21, "slots": [{"who": "you", "faction": f, "colour": 0, "side": 0}]})
		await process_frame
		var g = main.game
		g.hud.countdown = 0.0
		paused = false
		check(g.practice_alone(), "%s: the match knows it is practice" % f)
		for i in 1800:
			await physics_frame
		check(not g.over, "%s: still going after 1800 ticks with no opponent" % f)
		check(g.halls_of(0).size() >= 1 or f == "brood", "%s: you have your start" % f)
		main._to_menu()
		await process_frame
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
