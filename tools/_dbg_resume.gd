extends SceneTree
var main: Node
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _run() -> void:
	await process_frame
	main.start({"map": "hollowfen", "seed": 4242, "slots": [
		{"who": "you", "faction": "brood", "colour": 0, "side": 0},
		{"who": "ai", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	for i in 120:
		await physics_frame
	var q: Unit = BroodNew.queen(g, 0)
	q.nb["stage"] = 1
	BroodNew.apply_stage(q)
	BroodSpells.cast(g, q, "mend")
	BroodSpells.cast(g, q, "swarm")
	for i in 10:
		await physics_frame
	var saved = JSON.parse_string(JSON.stringify(SaveGame.capture(g, main.last_cfg)))
	print("saved units ", (saved["units"] as Array).size())
	var cfg: Dictionary = (saved["cfg"] as Dictionary).duplicate(true)
	cfg["resume"] = saved
	main.start(cfg)
	await process_frame
	await process_frame
	g = main.game
	print("loaded units ", g.units.size(), " q ", BroodNew.queen(g, 0))
	quit()
