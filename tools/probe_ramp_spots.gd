extends SceneTree
## (brood-ramp-block) Which maps let one Mound Turtle shut a Brood main's ramp: AIBroodRampBlock.static_spot for both
## starts of each map. godot --headless --script res://tools/probe_ramp_spots.gd -- [maps:a,b,...]
const RB := preload("res://scripts/ai_brood_ramp_block.gd")
var main: Node


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var maps: Array = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps", "highmoor",
		"twin_fords", "ashfall", "mirewood", "border_march", "red_coast", "kestrel_rise", "thornwood_maze", "redrock_canyon",
		"saltmarsh_isles", "glimmerdeep", "frostmere", "amberfall_vale"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("maps:"):
			maps = a.substr(5).split(",")
	for m in maps:
		main.start({"map": m, "seed": 1, "slots": [
			{"who": "ai", "faction": "brood", "colour": 0, "side": 0, "difficulty": 2},
			{"who": "ai", "faction": "brood", "colour": 1, "side": 1, "difficulty": 2}]})
		await process_frame
		await process_frame
		var g: Game = main.game
		for a in g.ais:
			a.set_process(false)
		var line: String = String(m) + ":"
		for t in 2:
			var s := RB.static_spot(g, t)
			if s.is_empty():
				line += "  P%d none" % t
			else:
				line += "  P%d cell %s on_ramp %d" % [t, str(s["cell"]), int(s["on_ramp"])]
		print("SPOT ", line)
	quit(0)
