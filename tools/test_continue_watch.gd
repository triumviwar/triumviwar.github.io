extends SceneTree
## A match between computers that you were watching can be CONTINUEd (owner 2026-12-06): saved, loaded, and it plays on
## with the computers.   godot --headless --script res://tools/test_continue_watch.gd   Prints "continue watch: PASS".

var main: Node
var t := 0.0
var step := 0
var fails := 0
var saved := {}


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _process(delta: float) -> bool:
	t += delta
	if step == 0 and t > 0.2:
		step = 1
		main.start({"map": "dune_sea", "seed": 77, "slots": [
			{"who": "hard", "faction": "crown", "colour": 0, "side": 0},
			{"who": "hard", "faction": "brood", "colour": 1, "side": 1}]})
		return false
	if step >= 1 and step < 90:
		step += 1
		return false
	if step == 90:
		step = 91
		var g: Game = main.game
		_check(g != null and g.demo, "a match between computers is a watched match")
		saved = SaveGame.capture(g, main.last_cfg)
		_check(not saved.is_empty(), "it can be saved")
		var cfg: Dictionary = saved.get("cfg", {}).duplicate(true)
		cfg["resume"] = JSON.parse_string(JSON.stringify(saved))
		main.start(cfg)
		return false
	if step >= 91 and step < 150:
		step += 1
		return false
	if step == 150:
		var g2: Game = main.game
		_check(g2 != null and g2.demo, "it loads as a watched match")
		_check(g2 != null and g2.clock >= float(saved.get("clock", 0.0)), "the clock goes on from where it was (%.1f, saved %.1f)" % [g2.clock if g2 else -1.0, float(saved.get("clock", 0.0))])
		_check(g2 != null and g2.ais.size() == 2, "both computers play on")
		print("continue watch: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
		quit(1 if fails > 0 else 0)
		return true
	return false
