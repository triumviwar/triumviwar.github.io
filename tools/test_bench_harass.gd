extends SceneTree
## The harass benchmark player (bench-harass, scripts/bench_raid.gd, docs/bench_harass.md):
##   godot --headless --fixed-fps 30 --script res://tools/test_bench_harass.gd [-- only:crown|clockwork|brood]
## For each faction, the harass player (team 0) against a Hard OPTIMAL computer (team 1) on Greenhold,
## played to 5:30:
##  [<faction>] its first raid squad has left home by 4:00, made of the faction's raid kinds;
##  [<faction>] while out it went for the WORKERS: a raider ordered to attack an enemy worker, or within 6 tiles of one;
##  [<faction>] its raiders are kept out of the computer's own army (AI.bench_raider / _on_errand).
const T := 32.0
const FOES := {"crown": "brood", "clockwork": "crown", "brood": "clockwork"}
var fails := 0
var main: Node
var g: Game


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func wait(s: float) -> void:
	var until := g.clock + s
	while g.clock < until:
		await physics_frame


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
	for fac in ["crown", "clockwork", "brood"]:
		if only == "" or only == fac:
			await _one(fac)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


func _one(fac: String) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	seed(11)
	main.start({"map": "greenhold", "seed": 11, "slots": [
		{"who": "hard", "faction": fac, "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": FOES[fac], "colour": 1, "side": 1, "strategy": "optimal"}]})
	await process_frame
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
		g.hud.visible = false
	paused = false
	var me: AI = null
	for a in g.ais:
		if a.team == 0:
			a.bench = BenchHuman.new("harass", 11)
			me = a
	var at_worker := false
	var mixed := false
	var kinds_ok := true
	while g.clock < 330.0 and not g.over:
		await wait(1.0)
		var r: BenchRaid = me.bench.raid
		if r == null:
			continue
		for s in r.squads:
			if s["state"] != "out":
				continue
			for u in s["units"]:
				if not is_instance_valid(u) or u.dead:
					continue
				if not (BenchRaid.KIT[fac]["kinds"] as Array).has(u.kind):
					kinds_ok = false
				if me._wave_set.has(u):
					mixed = true
				if u.order == "attack" and is_instance_valid(u.order_target) and u.order_target is Unit and u.order_target.is_worker() \
						and g.hostile(u.order_target.team, 0):
					at_worker = true
				for o in g.units_near(u.position, 6.0 * T):
					if o.is_worker() and not o.dead and g.hostile(o.team, 0):
						at_worker = true
	var r: BenchRaid = me.bench.raid
	var st: Dictionary = r.summary() if r != null else {}
	print("[%s] raid %s" % [fac, str(st)])
	var kinds := {}
	for u in g.units:
		if u.team == 0 and not u.dead:
			kinds[u.kind] = int(kinds.get(u.kind, 0)) + 1
	var blds := {}
	for b in g.buildings:
		if b.team == 0 and not b.dead:
			blds[b.kind] = int(blds.get(b.kind, 0)) + 1
	print("[%s] at %.0f s: units %s buildings %s opening %s" % [fac, g.clock, str(kinds), str(blds), me.opening])
	for l in (r.log_lines if r != null else []):
		print("   %s" % str(l))
	var fo := float(st.get("first_out", -1.0))
	check(fo >= 0.0 and fo <= 240.0, "[%s] the first raid leaves by 4:00 (at %.0f s)" % [fac, fo])
	check(kinds_ok, "[%s] the squad is made of the raid kinds %s" % [fac, str(BenchRaid.KIT[fac]["kinds"])])
	check(at_worker, "[%s] the raid goes for the enemy's workers" % fac)
	check(not mixed, "[%s] the raiders are not in the computer's own wave" % fac)
	main.queue_free()
	await process_frame
	await process_frame
