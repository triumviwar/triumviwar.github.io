extends SceneTree
## A MUSKETEER FROZEN IN HIS SHOT (crown-field-fixes 1, docs/crown_field_fixes.md; the owner's musketeer_stuck.png): a
## man on HOLD (or idle) aims at an enemy who steps out of his reach in the middle of the aim or the shot. His next look
## finds nobody; before the fix his blow was never ended and he stood on the last frame of the shot (the musket up, the
## smoke) with an empty reload bar until an enemy came near again.
##  [<kind> <order> <phase>]  2 s after the enemy left: no blow under way, not in the aim or fire pose, and he shoots
##                            again when an enemy comes back
##   godot --headless --fixed-fps 30 --script res://tools/test_musket_stuck.gd [-- cffphase:off]
var main: Node
var g: Game
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(s: float, cond := Callable()) -> bool:
	var end: float = g.clock + s
	while g.clock < end:
		await physics_frame
		if cond.is_valid() and cond.call():
			return true
	return false


func _spawn(kind: String, t: int, p: Vector2) -> Unit:
	var c: Vector2i = g.nearest_free(g.cell_of(g.on_map(p)), 6)
	return g._add_unit(kind, t, g.cell_center(c))


func _case(kind: String, order: String, phase: String, at: Vector2) -> void:
	var u := _spawn(kind, 0, at)
	await _wait(0.2)
	if order == "hold":
		u.cmd_hold()
	var gap := 150.0 if kind == "musketeer" else 80.0
	var foe := _spawn("brute", 1, at + Vector2(gap, 0))     # (a slow, tough target that stands in his reach)
	foe.process_mode = Node.PROCESS_MODE_DISABLED
	var ok: bool = await _wait(12.0, func() -> bool: return u.phase == phase and u.target == foe)
	if not ok:
		check(false, "[%s %s %s] he took aim at the enemy (phase %s)" % [kind, order, phase, u.phase])
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.die()
		u.die()
		return
	foe.position = at + Vector2(1400, 0)       # (out of his reach and sight in the middle of the blow)
	g.note_move(foe)
	await _wait(2.0)
	var pose: bool = ["aim", "aimup", "fire", "fireup", "pistol"].has(u._anim_name())
	check(u.phase == "" and not pose, "[%s %s %s] 2 s after the enemy left: phase '%s' (was '%s'), pose %s" % [kind, order, phase, u.phase, phase, u._anim_name()])
	if kind != "musketeer":
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.die()
		u.die()
		await _wait(0.3)
		return          # (an Officer's pistol reloads slowly by itself: the shot again is the Musketeer's check)
	foe.position = at + Vector2(gap, 0)
	g.note_move(foe)
	var t0: float = u.fired_t
	var shot: bool = await _wait(10.0, func() -> bool: return u.fired_t > t0)
	check(shot, "[%s %s %s] he fires again when an enemy comes back" % [kind, order, phase])
	foe.process_mode = Node.PROCESS_MODE_INHERIT
	foe.die()
	u.die()
	await _wait(0.3)


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	seed(4401)
	main.start({"map": "greenhold", "seed": 4401, "slots": [
		{"who": "hard", "faction": "crown", "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": "brood", "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	await _wait(0.5)
	for a in g.ais:
		a.process_mode = Node.PROCESS_MODE_DISABLED
	var mid := Vector2(Game.W, Game.H) * Defs.TILE * 0.5
	var k := 0
	for kind in ["musketeer", "dismounted"]:
		for order in ["hold", "idle"]:
			for phase in ["strike", "aim"]:
				await _case(kind, order, phase, mid + Vector2(-500, -300 + 120 * (k % 6)))
				k += 1
	print("orphan blows ended: %d" % preload("res://scripts/crown_field.gd").orphans)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
