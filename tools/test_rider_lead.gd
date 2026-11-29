extends SceneTree
## Riders lead a spare horse (owner 2026-11-29: "We should be able to leash horses and conduct them with mounted units"):
## a Horseman right-clicked on a loose horse (its rider fell) takes it by the reins and it follows his retreat; a rider
## leads one horse (HORSES.rider_lead), a man on foot still up to HORSES.lead_max; a rider's card shows LEAD only with a
## free horse near.
##   godot --headless --fixed-fps 30 --script res://tools/test_rider_lead.gd
var main: Node
var g
var fails := 0


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func run(secs: float) -> void:
	for i in int(secs * 30.0):
		await physics_frame


func _run() -> void:
	await process_frame
	main.start({"map": "greenhold", "seed": 5, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "easy", "faction": "clockwork", "colour": 1, "side": 1}]})
	await process_frame
	g = main.game
	g.hud.countdown = 0.0
	paused = false
	await run(1.0)
	var hall: Building = null
	for b in g.buildings:
		if b.team == 0 and not b.dead and b.kind == "town_hall":
			hall = b
	var at: Vector2 = hall.center() + Vector2(260, 160)
	var rider: Unit = g._add_unit("cuirassier", 0, at)
	check(rider.is_mounted() and rider.can_rein() and not rider.can_lead(), "a Horseman can take reins (the computer's haulers keep can_lead)")
	check(rider.lead_max() == 1, "a rider leads one horse")
	var lab: Unit = g._add_unit("labourer", 0, at + Vector2(0, 80))
	check(lab.lead_max() == int(Defs.HORSES["lead_max"]), "a man on foot still leads %d" % int(Defs.HORSES["lead_max"]))
	# (a loose horse: its rider fell; nobody's)
	var h: Unit = g._add_unit("horse", 0, at + Vector2(90, 0))
	h.team = -1
	var h2: Unit = g._add_unit("horse", 0, at + Vector2(110, 40))
	await run(0.2)
	var ok: bool = g._horse_command([rider], h, h.position, false)
	check(ok, "a right-click on the loose horse is a horse order for the Horseman")
	await run(4.0)
	check(h.leader == rider and rider.led.has(h), "the Horseman holds it by the reins")
	check(h.team == 0, "the loose horse is his side's now")
	check(not g._horse_command([rider], h2, h2.position, false), "a second horse is refused (one at a rider's side)")
	var goal: Vector2 = at + Vector2(-700, 0)
	rider.cmd_move(goal)
	await run(12.0)
	check(rider.position.distance_to(goal) < 80.0, "the Horseman rode back (%.0f px from the spot)" % rider.position.distance_to(goal))
	check(h.position.distance_to(rider.position) < 120.0, "the horse came with him (%.0f px)" % h.position.distance_to(rider.position))
	rider.cmd_release()
	await run(0.5)
	check(h.leader == null and rider.led.is_empty(), "RELEASE lets it go")
	print("FAILS ", fails)
	quit(1 if fails else 0)
