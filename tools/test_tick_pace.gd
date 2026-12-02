extends SceneTree
## WHEN THE GAME IS BUSY (perf-late-game, docs/perf_late_game.md): the rule for how many game ticks one frame may run
## (Settings.steps_cap, set every frame by TickPace). Prints PASS / FAIL; exit code 1 on a failure.
##   godot --headless --script res://tools/test_tick_pace.gd

var fails := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var keep_busy := Settings.busy_slow
	var tps := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 30
	Engine.time_scale = 1.0
	# a program with no screen (the ranked server, the study tools): the engine's own rule
	Settings.steps_cap_force = -1
	_check(Settings.steps_cap(300.0, 280.0) == 8, "headless: the engine's 8, whatever the frames")
	# the rule itself (forced on, as on a computer with a screen)
	Settings.steps_cap_force = -2
	_check(Settings.steps_cap(16.0, 8.0) == 2, "a quick frame: 2 ticks may come in the next")
	_check(Settings.steps_cap(45.0, 40.0) == 2, "45 ms: still 2 (a hitch is caught up)")
	_check(Settings.steps_cap(250.0, 200.0) == 1, "250 ms, most of it the game's ticks: 1 tick a frame")
	_check(Settings.steps_cap(120.0, 30.0) == 2, "120 ms, most of it drawing: 2, the game keeps its pace")
	Engine.time_scale = 2.0
	_check(Settings.steps_cap(16.0, 8.0) == 4, "double speed: 4")
	_check(Settings.steps_cap(250.0, 200.0) == 2, "double speed, overwhelmed: 2")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 120
	_check(Settings.steps_cap(16.0, 8.0) == 8, "a 4x replay (120 ticks a second): 8")
	Engine.physics_ticks_per_second = 30
	# forced numbers (perf_bench cap:N, cap:0)
	Settings.steps_cap_force = 3
	_check(Settings.steps_cap(250.0, 200.0) == 3, "cap:3 forces 3")
	Settings.steps_cap_force = 0
	_check(Settings.steps_cap(250.0, 200.0) == 8, "cap:0 is the engine's 8")
	# KEEP UP: the engine's own rule (only by the setting: forced -1 on a screen is what a player has)
	Settings.steps_cap_force = -1
	Settings.busy_slow = false
	_check(Settings.steps_cap(250.0, 200.0) == 8, "KEEP UP: the engine's 8")
	Settings.busy_slow = keep_busy
	Engine.physics_ticks_per_second = tps
	print("TICK PACE: %s" % ("PASS" if fails == 0 else "FAIL (%d failed)" % fails))
	quit(1 if fails > 0 else 0)
