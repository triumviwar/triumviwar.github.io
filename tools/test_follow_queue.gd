extends SceneTree
## QUEUED FOLLOWS (owner 2026-11-29): follow one of ours, Shift + follow another: when the first dies he follows the
## second. A rally on one of ours, Shift + another: the rally passes to the next when the first dies, and new units
## follow the first with the next Shift-queued behind it.
##   godot --headless --fixed-fps 30 --script res://tools/test_follow_queue.gd
var main: Node
var t := 0.0
var g
var started := false
var fails := 0


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	t += _delta
	if t > 0.2 and main.game == null:
		main.start({"map": "hollowfen", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end:
		await physics_frame


func _run() -> void:
	var mine: Array = g.units.filter(func(u) -> bool: return u.team == 0 and not u.dead and u.kind != "horse")
	check(mine.size() >= 4, "four of ours to try with (%d)" % mine.size())
	var l1 = mine[0]
	var l2 = mine[1]
	var l3 = mine[2]
	var a = mine[3]
	for u in [l1, l2, l3, a]:
		u.cmd_stop()
	g.smart_command([a], l1.position)
	g.smart_command([a], l2.position, false, true)
	await wait(0.3)
	check(a.order == "follow" and a.order_target == l1, "he follows the first (%s)" % a.order)
	check(a.queue.size() == 1 and a.queue[0].get("o") == "follow", "the second follow waits in his queue (%d)" % a.queue.size())
	l1.die()
	await wait(0.5)
	check(a.order == "follow" and a.order_target == l2, "the first dies: he follows the second (%s, %s)" % [a.order, a.order_target == l2])
	# the rally
	var hall = null
	for b in g.buildings:
		if b.team == 0 and not b.dead and b.built and b.rally != null and Defs.UNITS.has("labourer") and b.kind == "town_hall":
			hall = b
			break
	check(hall != null, "a Town Hall to rally from")
	if hall == null:
		quit(1)
		return
	# (out in the open: on a building's footprint a click picks the building)
	l2.give({"o": "move", "p": g.on_map(hall.position + Vector2(6, 6) * Defs.TILE)}, false)
	l3.give({"o": "move", "p": g.on_map(hall.position + Vector2(-6, 6) * Defs.TILE)}, false)
	await wait(10.0)
	g.set_rally(hall, l2.position)
	g.set_rally(hall, l3.position, "auto", true)
	check(hall.rally_target == l2 and hall.rally_follow == [l3], "the rally follows the second, the third queued (%s)" % [hall.rally_follow.size()])
	g.spawn_trained(hall, "musketeer")
	await wait(0.3)
	var got: Array = g.units.filter(func(u) -> bool: return u.team == 0 and not u.dead and u.order == "follow" and u != a)
	var fresh = got.back() if not got.is_empty() else null
	check(fresh != null and fresh.order_target == l2 and fresh.queue.size() == 1, "a new unit follows the second with the third queued")
	l2.die()
	await wait(0.5)
	check(hall.rally_target == l3, "the second dies: the rally passes to the third")
	check(fresh != null and fresh.order == "follow" and fresh.order_target == l3, "the new unit follows the third")
	g.set_rally(hall, hall.position + Vector2(5, 5) * Defs.TILE)
	check(hall.rally_follow.is_empty(), "a plain rally clears the queued follows")
	print("follow queue: %d failures" % fails)
	quit(1 if fails > 0 else 0)
