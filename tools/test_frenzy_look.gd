extends SceneTree
## FRENZY'S EYE AND BITE (frenzy-look, docs/frenzy_look.md; the owner 2026-12-11):
##  [bite]   FRENZY starts a bite, not an instant meal: the Challenger stands still, plays its bite (attack) strip, the
##           prey is held and pulled in and shrinks; nothing is eaten and no frenzy yet; the cooldown starts
##  [crunch] at FrenzyLook.CRUNCH the prey is gone (no body) and the frenzy starts with the same numbers as before
##  [eye]    the red eye opens, is wide open for most of the frenzy, half shut near the end, shut at the end, then gone
##           (the layer drops the unit); its card says FRENZY with the seconds left
##  [card]   the card says EATING during the bite
##  [escape] a prey that dies before the jaws close: nothing eaten, no frenzy, the cooldown given back
##   godot --headless --fixed-fps 30 --script res://tools/test_frenzy_look.gd
var main: Node
var g: Game
var fails := 0


func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	var n := 0
	while g.clock < end and n < int(sec * 60) + 300:
		await physics_frame
		n += 1


func spawn(k: String, t: int, p: Vector2) -> Unit:
	return g._add_unit(k, t, p)


func _run() -> void:
	await process_frame
	main.start({"map": "hollowfen", "seed": 4242, "slots": [
		{"who": "you", "faction": "brood", "colour": 0, "side": 0},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	for a in g.ais:
		a.set_process(false)
		a.set_physics_process(false)
	await wait(1.0)
	var mid := Vector2(Game.W, Game.H) * Game.T * 0.5
	mid = g.cell_center(g.nearest_free(g.cell_of(mid), 20))
	for u in g.units.duplicate():
		if u.position.distance_to(mid) < 600.0:
			g.consume_unit(u)
	g.camera.position = mid       # (on screen: the look is drawn)

	# ---- [bite]
	var tc := spawn("tyrant_challenger", 0, mid)
	var rap := spawn("raptor", 0, mid + Vector2(24, 0))
	await wait(0.3)
	var rhp := rap.hp
	var bodies0 := g.corpses.size()
	g.brood_spell([tc], "frenzy")
	check(FrenzyLook.biting(tc) and not rap.dead and not BroodSpells.frenzied(tc), "[bite] FRENZY starts a bite: the Raptor still there, no frenzy yet")
	check(BroodSpells.problem(g, tc, "frenzy") != "", "[bite] the cooldown starts with the bite")
	await wait(0.2)
	check(tc._anim_name() in ["attack", "eat"] and tc.velocity.length() < 1.0, "[bite] it stands still and plays its bite strip (%s)" % tc._anim_name())
	check(rap.nb.has("eat") and rap.position.distance_to(tc.position) < 24.0, "[bite] the prey is held and pulled in (%.0f px)" % rap.position.distance_to(tc.position))
	check(rap.scale.x < 0.99, "[bite] and shrinks (%.2f)" % rap.scale.x)
	check(FrenzyLook.card_line(tc).begins_with("EATING"), "[card] the card says EATING: %s" % FrenzyLook.card_line(tc))
	# ---- [crunch]
	await wait(FrenzyLook.CRUNCH)
	check((not is_instance_valid(rap) or rap.dead) and not g.units.has(rap) and g.corpses.size() == bodies0, "[crunch] the jaws closed: the Raptor is gone, no body")
	var f := BroodSpells.frenzy_of(rhp, tc.max_hp)
	check(BroodSpells.frenzied(tc) and absf(BroodSpells.frenzy_speed(tc) - float(f[0])) < 0.001 and absf(BroodSpells.frenzy_dmg(tc) - float(f[1])) < 0.001,
			"[crunch] the frenzy: x%.2f speed, x%.2f damage (numbers unchanged)" % [f[0], f[1]])
	check(absf(float(tc.nb["fz_t"]) - float(tc.nb["fz0"]) - float(f[2])) < 0.05, "[crunch] for %.1f s" % f[2])
	await wait(FrenzyLook.BITE)
	check(not FrenzyLook.biting(tc) and not tc.nb.has("fzb"), "[crunch] the bite is over: it can move again")
	# ---- [eye]
	await wait(0.5)
	var l := FrenzyLook.layer(g)
	check(l.marked.has(tc), "[eye] the layer draws its eye")
	check(FrenzyLook.openness(tc) > 0.99, "[eye] wide open (%.2f)" % FrenzyLook.openness(tc))
	var line := FrenzyLook.card_line(tc)
	check(line.begins_with("FRENZY: ") and line.contains("%d s" % int(ceil(FrenzyLook.left(tc)))), "[eye] the card: %s" % line)
	var tot := float(f[2])
	await wait(maxf(0.0, float(tc.nb["fz_t"]) - g.clock - tot * FrenzyLook.CLOSE_SHARE * 0.5))
	var half := FrenzyLook.openness(tc)
	check(half > 0.2 and half < 0.8, "[eye] closing near the end (%.2f open)" % half)
	await wait(float(tc.nb["fz_t"]) - g.clock - 0.1)
	check(FrenzyLook.openness(tc) < 0.1, "[eye] nearly shut at the very end (%.2f)" % FrenzyLook.openness(tc))
	await wait(0.4)
	check(not BroodSpells.frenzied(tc) and FrenzyLook.openness(tc) == 0.0 and not tc.nb.has("fz_t"), "[eye] the frenzy is over: the eye is gone")
	await process_frame
	await process_frame
	check(not l.marked.has(tc), "[eye] and off the layer's list")
	check(FrenzyLook.card_line(tc) == "", "[card] no frenzy line after")

	# ---- [escape]
	var tc2 := spawn("tyrant_challenger", 0, mid + Vector2(200, 0))
	var rap2 := spawn("raptor", 0, mid + Vector2(224, 0))
	await wait(0.3)
	g.brood_spell([tc2], "frenzy")
	rap2.take_damage(9999.0, null, Unit.BLOW_MELEE)
	await wait(FrenzyLook.BITE + 0.1)
	check(not BroodSpells.frenzied(tc2), "[escape] the prey died first: no frenzy")
	check(BroodSpells.ready_left(g, tc2, "frenzy") <= 0.0, "[escape] the cooldown given back")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
