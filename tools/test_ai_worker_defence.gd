extends SceneTree
## WORKER DEFENCE (job ai-worker-defence, docs/ai_worker_defence.md; the owner's game 2026-12-11: one Brood grub killed
## three Labourers of a Hard Crown computer by its Town Hall). A lone biter at the computer's workers, its army away:
##  - a grub, an enemy Labourer, a lone Raptor: the hands hit back and kill it, at most one worker lost;
##  - a Raptor pack: the hands do NOT go at it (nobody sent to die), the workers are not wiped out;
##  - the Clockwork and the Brood computers against a grub / a Labourer the same.
## The intruder keeps biting: when its worker dies it goes for the nearest next one (as the owner's grub did).
##   godot --headless --fixed-fps 30 --script res://tools/test_ai_worker_defence.gd [-- workerdef:off]
## With `WD_ONLY=<case>` one case only (grub, labourer, raptor, pack, cw, brood, near).
const WD := preload("res://scripts/ai_worker_defence.gd")
var fails := 0
var off := false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _start(ai_fac: String, foe_fac: String, map := "greenhold") -> Array:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start({"map": map, "seed": 5, "slots": [
		{"who": "human", "faction": foe_fac, "colour": 0, "side": 0, "strategy": "balanced"},
		{"who": "hard", "faction": ai_fac, "colour": 1, "side": 1, "strategy": "balanced"}]})
	await process_frame
	await process_frame
	var g: Game = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	var ai: AI
	for a in g.ais:
		if a.team == 1:
			ai = a
	return [main, g, ai]


func _hall(g: Game) -> Vector2:
	for b in g.buildings:
		if b.team == 1 and not b.dead and b.kind in ["town_hall", "clocktower"]:
			return b.center()
	var q := BroodNew.queen(g, 1)
	return q.position if q != null else g.center_of_team(1)


func _workers(g: Game) -> Array:
	return g.workers(1).filter(func(w: Unit) -> bool: return not w.dead and w.team == 1)


func _nearest(list: Array, p: Vector2) -> Unit:
	var best: Unit = null
	for w in list:
		if best == null or w.position.distance_to(p) < best.position.distance_to(p):
			best = w
	return best


## A worker in the thick of the workers (at a Farm, a Cog Press, a Rootmaw), as the owner's grub found one.
func _crowded(list: Array) -> Unit:
	var best: Unit = null
	var bn := -1
	for w in list:
		var c := 0
		for v in list:
			if v != w and v.position.distance_to(w.position) < 5.0 * Defs.TILE:
				c += 1
		if c > bn:
			bn = c
			best = w
	return best


## The computer's army out on the march (as in the owner's game: its soldiers somewhere else): the soldiers it has and
## `army` more of `kind`, `far` tiles from the hall toward the enemy's start, walking on (an attack-move) to it.
func _army_away(g: Game, kind: String, army: int, far: float) -> void:
	var hall := _hall(g)
	var foe := g.center_of_team(0)
	var away := hall + (foe - hall).normalized() * far * Defs.TILE
	var list: Array = g.army(1).duplicate()
	for i in army:
		list.append(g._add_unit(kind, 1, away + Vector2(20 * i, 0)))
	for u in list:
		u.position = away + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if far >= 30.0:
			u.cmd_move(foe, true)
		else:
			u.cmd_hold()


## One case: `kind` x `count` of team 0 next to the workers by the hall, biting; returns [workers lost, intruders left,
## hands sent by worker defence].
func _case(name: String, ai_fac: String, foe_fac: String, kind: String, count: int, soldier: String, far := 40.0, secs := 45) -> Array:
	var r := await _start(ai_fac, foe_fac)
	var main: Node = r[0]
	var g: Game = r[1]
	var ai: AI = r[2]
	await _wait(2700)
	_army_away(g, soldier, 7, far)
	g.clock = maxf(g.clock, 480.0)      # (past 7:00, as in the owner's game: the scout-deny no longer pulls workers)
	await _wait(30)
	var hall := _hall(g)
	var ws := _workers(g)
	var victim := _crowded(ws)
	var w0 := ws.size()
	var foes: Array = []
	for i in count:
		var u: Unit = g._add_unit(kind, 0, victim.position + Vector2(50 + 10 * i, 30))
		u.auto_work = false if u.is_worker() else u.auto_work
		u.cmd_attack(victim)
		foes.append(u)
	var low := w0
	var seen := {}
	for w in ws:
		seen[w] = true
	for s in secs * 2:
		for w in _workers(g):
			seen[w] = true
		await _wait(15)
		for f in foes:
			if is_instance_valid(f) and not f.dead and (f.target == null or f.target.dead or f.order != "attack"):
				var next := _nearest(_workers(g), f.position)
				if next != null:
					f.cmd_attack(next)
		low = mini(low, _workers(g).size())
	var lost := seen.keys().filter(func(w) -> bool: return not is_instance_valid(w) or w.dead).size()
	var left := foes.filter(func(f) -> bool: return is_instance_valid(f) and not f.dead).size()
	var hands: int = int(ai.wdf.n["hands"]) if ai.wdf != null else 0
	var soldiers: int = int(ai.wdf.n["soldiers"]) if ai.wdf != null else 0
	var strong: int = int(ai.wdf.n["too_strong"]) if ai.wdf != null else 0
	if ai.sd != null:
		print("  scout-deny: %s" % str(ai.sd.n))
	print("  [%s] %s v %d %s: workers %d, lost %d, intruders left %d, hands %d, soldiers %d" % [name, ai_fac, count, kind, w0, lost, left, hands, soldiers])
	main.queue_free()
	await process_frame
	await process_frame
	return [lost, left, hands, soldiers, strong]


func _run() -> void:
	off = OS.get_cmdline_user_args().has("workerdef:off")
	var only := OS.get_environment("WD_ONLY")
	if only == "" or only == "grub":
		var a := await _case("grub", "crown", "brood", "grub", 1, "musketeer")
		if not off:
			check(int(a[0]) <= 1, "Crown v a lone grub: at most one Labourer lost (%d)" % a[0])
			check(int(a[1]) == 0, "Crown v a lone grub: the hands kill it")
			check(int(a[2]) >= 2 and int(a[2]) <= 5, "Crown v a lone grub: 2-5 hands pulled, not all (%d)" % a[2])
	if only == "" or only == "near":
		var a := await _case("near", "crown", "brood", "grub", 1, "musketeer", 14.0)
		if not off:
			check(int(a[0]) <= 1 and int(a[1]) == 0, "Crown v a lone grub, army 14 tiles off: dead, at most one lost (%d)" % a[0])
	if only == "" or only == "labourer":
		var a := await _case("labourer", "crown", "crown", "labourer", 1, "musketeer")
		if not off:
			check(int(a[0]) <= 1 and int(a[1]) == 0, "Crown v an enemy Labourer: dead, at most one lost (%d)" % a[0])
	if only == "" or only == "raptor":
		var a := await _case("raptor", "crown", "brood", "raptor", 1, "musketeer", 14.0)
		if not off:
			check(int(a[0]) <= 1 and int(a[1]) == 0, "Crown v a lone Raptor: dead, at most one lost (%d)" % a[0])
			check(int(a[3]) >= 1, "Crown v a lone Raptor: a soldier is sent (%d)" % a[3])
	if only == "" or only == "pack":
		var a := await _case("pack", "crown", "brood", "raptor", 10, "musketeer")
		if not off:
			# (hands may go at the pack's last one or two once the defence has cut it down: that is the rule working;
			# what matters is that the whole pack is seen as too strong and the workers are not thrown at it)
			check(int(a[4]) >= 1, "Crown v a Raptor pack: seen as too strong for the hands (%d)" % a[4])
			check(int(a[0]) <= 6, "Crown v a Raptor pack: the workers are not wiped out (%d lost)" % a[0])
	if only == "" or only == "cw":
		var a := await _case("cw", "clockwork", "brood", "grub", 1, "clock_soldier")
		if not off:
			check(int(a[0]) <= 1 and int(a[1]) == 0, "Clockwork v a lone grub: dead, at most one Winder lost (%d)" % a[0])
	if only == "" or only == "brood":
		var a := await _case("brood", "brood", "brood", "grub", 1, "raptor")
		if not off:
			check(int(a[0]) <= 1 and int(a[1]) == 0, "Brood v a lone grub: dead, at most one grub lost (%d)" % a[0])
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
