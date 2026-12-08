extends SceneTree
## THE COMMANDER'S EYE, MEASURED (job ai-camera, docs/ai_camera.md): a computer-v-computer match with the spectator's
## camera LOCKED on one side (their vision), logging once a second what the camera looks at, and how fast it reached
## every attack on that side's home. A measuring tool only.
##   godot --headless --fixed-fps 30 --script res://tools/ai_camera_watch.gd -- map:twin_crowns seed:1 end:720 \
##       slots:brood/optimal,clockwork/optimal follow:0 out:/abs/file.json
## An "attack on home" (measured on its own, not with the director's rule): an enemy soldier the side sees within 330 px
## of its home points (AITerritory) while something of the side's there was hit in the last 3 s. Reached = the camera
## within 500 px of it with the shot "home".
var main: Node
var g: Game
var map := "twin_crowns"
var seed_ := 1
var end_t := 720.0
var out := "/tmp/ai_camera.json"
var follow := 0
var slots: Array = []
var t := 0.0
var next_s := 1.0
var per_s: Array = []           # [clock, kind, seen_ok]
var attacks: Array = []         # [start clock, reached clock or -1, where]
var _open := -1                 # index of the attack being watched
var _unseen := 0                # seconds the camera's point was in the side's fog (shots other than its own things)
var locked := false


func _initialize() -> void:
	var spec := "brood/optimal,clockwork/optimal"
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"map": map = kv[1]
			"seed": seed_ = int(kv[1])
			"end": end_t = float(kv[1])
			"out": out = kv[1]
			"follow": follow = int(kv[1])
			"slots": spec = kv[1]
	for s in spec.split(","):
		var p := s.split("/")
		slots.append([p[0], p[1] if p.size() > 1 else "optimal"])
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Engine.max_fps = 0


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		seed(seed_)
		var sl: Array = []
		for i in slots.size():
			sl.append({"who": "hard", "faction": slots[i][0], "colour": i, "side": i, "strategy": slots[i][1]})
		main.start({"map": map, "seed": seed_, "slots": sl})
		return false
	if main.game == null:
		return false
	g = main.game
	g.path_budget_us = 1 << 40
	var sp: Spectator = g.spectator
	if not locked and sp:
		sp.set_view(true, false, follow, true)
		locked = true
	if g.over or g.clock >= end_t or g.eliminated[follow]:
		_finish(sp)
		return true
	if g.clock >= next_s:
		next_s += 1.0
		_look(sp)
	return false


func _look(sp: Spectator) -> void:
	var ok := sp.poi.is_finite() and (sp.sees(sp.poi) or sp.poi_kind in ["home", "tour", "army", "build", "expand"])
	if sp.poi.is_finite() and not ok:
		_unseen += 1
	per_s.append([snappedf(g.clock, 0.1), sp.poi_kind])
	# attacks on home, measured on their own
	var at := _attack_at(sp)
	if at.is_finite():
		if _open < 0:
			attacks.append([g.clock, -1.0, [at.x, at.y]])
			_open = attacks.size() - 1
		if attacks[_open][1] < 0.0 and sp.poi_kind == "home" and g.camera.position.distance_to(at) < 500.0:
			attacks[_open][1] = g.clock
	elif _open >= 0 and g.clock - float(attacks[_open][0]) > 3.0:
		_open = -1


func _attack_at(sp: Spectator) -> Vector2:
	var pts := AITerritory.of(g).points(follow, true)
	var hit := false
	for b in g.buildings:
		if b.team == follow and not b.dead and g.clock - b.hit_clock < 3.0:
			hit = true
	var best := Vector2.INF
	for u in g.units:
		if u.dead or u.off_field or u.aboard != null:
			continue
		if u.team == follow:
			if g.clock - u.hit_clock < 3.0 and AITerritory.of(g).home_dist(follow, u.position, true) < 330.0:
				hit = true
			continue
		if not g.hostile(u.team, follow) or u.is_worker() or not sp.sees(u.position):
			continue
		for q in pts:
			if q.distance_to(u.position) < 330.0:
				best = u.position
				break
	return best if hit else Vector2.INF


func _finish(sp: Spectator) -> void:
	var share := {}
	for r in per_s:
		share[r[1]] = int(share.get(r[1], 0)) + 1
	var delays: Array = []
	var missed := 0
	for a in attacks:
		if float(a[1]) >= 0.0:
			delays.append(float(a[1]) - float(a[0]))
		else:
			missed += 1
	delays.sort()
	var shots := sp.history.size()
	var short := 0              # shots that ended before their minimum hold, not for home
	var h: Array = sp.history
	for i in range(1, h.size()):
		var held: float = float(h[i][4]) - float(h[i - 1][4])
		if held + 0.05 < float(Spectator.SHOTS.get(h[i - 1][1], [0, 0, 0])[1]) and h[i][1] != "home":
			short += 1
	var res := {"map": map, "seed": seed_, "slots": slots, "follow": follow, "faction": g.faction_of(follow),
		"end": g.clock, "seconds": per_s.size(), "share": share, "attacks": attacks.size(), "reached": delays.size(),
		"missed": missed, "delays": delays, "median_delay": delays[delays.size() / 2] if not delays.is_empty() else -1.0,
		"shots": shots, "short": short, "unseen_s": _unseen, "history": sp.history.map(func(h: Array) -> Array: return [snappedf(h[0], 0.1), h[1]])}
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, " "))
	f.close()
	print("AICAM ", JSON.stringify({"faction": res.faction, "share": share, "attacks": res.attacks, "reached": res.reached,
		"median_delay": res.median_delay, "max_delay": delays[-1] if not delays.is_empty() else -1.0, "shots": shots, "short": short, "short": short, "unseen_s": _unseen}))
	quit(0)
