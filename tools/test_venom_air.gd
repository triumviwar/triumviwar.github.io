extends SceneTree
## THE VENOM SIRE AGAINST FLYERS (owner 2026-12-03: "x1.5 should do the job"): his glob does Defs "vs_air" 1.5 times its
## damage to a flyer (Game.acid_shot), so a Swift (90 hp) falls to 3 globs (was 5) and a ground unit still takes the plain 20.
##   godot --headless --fixed-fps 30 --script res://tools/test_venom_air.gd
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": "greenhold", "seed": 5, "slots": [
		{"who": "human", "faction": "clockwork", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "human", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	var p := Vector2(40, 40) * float(Defs.TILE)
	var sire: Unit = g._add_unit(BroodNew.DILO, 1, p)
	check(is_equal_approx(float(sire.d.get("vs_air", 1.0)), 1.5), "the Venom Sire's vs_air is 1.5")
	var dmg := float(sire.d["damage"])
	var swift: Unit = g._add_unit("cuckoo", 0, p + Vector2(90, 0))
	var hp0 := swift.hp
	g.acid_shot(sire, swift, dmg)
	check(is_equal_approx(hp0 - swift.hp, dmg * 1.5), "a glob takes %.0f from a Swift (%.0f)" % [dmg * 1.5, hp0 - swift.hp])
	g.acid_shot(sire, swift, dmg)
	check(swift.hp > 0.0, "two globs leave the Swift alive (%.0f hp)" % swift.hp)
	g.acid_shot(sire, swift, dmg)
	check(swift.hp <= 0.0 or not is_instance_valid(swift), "three globs bring a Swift down")
	var soldier: Unit = g._add_unit("clock_soldier", 0, p + Vector2(0, 90))
	var s0 := soldier.hp
	g.acid_shot(sire, soldier, dmg)
	var want := dmg - float(soldier.d.get("armor", 0))
	check(absf((s0 - soldier.hp) - want) <= 1.0, "a ground unit still takes the plain glob (%.0f, want ~%.0f)" % [s0 - soldier.hp, want])
	print("venom air: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILED", fails])
	quit(1 if fails > 0 else 0)
