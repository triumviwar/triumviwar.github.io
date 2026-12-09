extends SceneTree
## A resumed match keeps the Clockwork computer's opening build where it was (owner's game 2026-12-09: the phone put the
## game away at 11:38 and the Clockwork began its opening build again at 73 supply).
##   godot --headless --fixed-fps 30 --path . --script res://tools/test_ai_resume_build.gd
var main: Node
var t := 0.0
var step := 0
var fails := 0
var saved := {}
var keep := ""


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _cw_ai(g: Game):
	for ai in g.ais:
		if ai.has_method("bo_state"):
			return ai
	return null


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _process(delta: float) -> bool:
	t += delta
	if step == 0 and t > 0.2:
		step = 1
		keep = FileAccess.get_file_as_string(SaveGame.PATH) if FileAccess.file_exists(SaveGame.PATH) else ""
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "easy", "faction": "crown", "colour": 0, "side": 0},
			{"who": "hard", "faction": "clockwork", "colour": 1, "side": 1}]})
		return false
	if step == 1 and t > 2.0 and main.game:
		var ai = _cw_ai(main.game)
		check(ai != null and ai.bo_on, "a Clockwork computer starts with its opening build running")
		# (a match deep in: the opening build is over)
		ai._end_build("test")
		saved = SaveGame.capture(main.game, main.last_cfg if "last_cfg" in main else {})
		step = 2
		return false
	if step == 2:
		step = 3
		var cfg: Dictionary = (saved["cfg"] as Dictionary).duplicate(true)
		cfg["resume"] = saved
		main.start(cfg)
		return false
	if step == 3 and main.game and main.game.clock > 1.0:
		var ai = _cw_ai(main.game)
		check(ai != null and not ai.bo_on, "resumed: the opening build stays over")
		if keep != "":
			SaveGame.write(keep)
		print("resume build: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
		quit(1 if fails > 0 else 0)
		return true
	return false
