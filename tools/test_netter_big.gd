## The Netter never holds the big ones (the owner, 2026-12-08): Brood Mother, fathers, Brute, Pendulum, a big Brass
## Serpent, anything tagged massive; the net only hurts them, and Netter.pick never picks them.
##   godot --headless --fixed-fps 30 --script res://tools/test_netter_big.gd
extends SceneTree
var fails := 0


func check(name: String, ok: bool) -> void:
	print("CHECK %-50s %s" % [name, "ok" if ok else "FAIL"])
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var g := Game.new()
	g.map_id = "ashford_crossing"
	g.demo = true
	g.factions = ["clockwork", "brood"]
	g.sides = [0, 1]
	root.add_child(g)
	for i in 3:
		await process_frame
	var at: Vector2 = g.units[0].position if not g.units.is_empty() else Vector2(600, 600)
	var netter: Unit = g._add_unit("netter", 0, at)
	for k in ["brood_mother", "brute", "tyrannosaur", "raptor", "pendulum", "great_winder"]:
		var t := 0 if k in ["pendulum", "great_winder"] else 1
		var o: Unit = g._add_unit(k, t, at + Vector2(90, 0))
		var big: bool = k != "raptor"
		check("%s too big = %s" % [k, big], Netter.too_big(o) == big)
		var hp := o.hp
		Netter.catch(o, netter, 4.0)
		check("%s held = %s" % [k, not big], (o.net_t > 0.0) != big)
		check("%s hurt by the net" % k, o.hp < hp)
		if t == 1:
			check("%s picked = %s" % [k, not big], (Netter.pick(netter, 400.0) == o) != big or Netter.caught(o))
		o.hp = 0.0
		o.dead = true
		o.position += Vector2(0, 3000)
		await process_frame
	print("FAILS %d" % fails)
	quit(fails)
