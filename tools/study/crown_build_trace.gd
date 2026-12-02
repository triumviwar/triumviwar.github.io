extends SceneTree
## (crown-spot-study, docs/crown_spot_study.md) A MEASURING TOOL: one computer ALONE (the other slot an idle dummy that
## never moves, as tools/econ_ai_alone.gd) and every building it lays down, its workers' count and its income, written in
## spot A's frame (Game.sym_rect / sym_pt). Run it once on spot A and once with `spotswap` (the computer on spot B, the
## dummy on A): on fair ground the two runs print the same lines; the first line that differs is where the two starts are
## treated differently.
##   godot --headless --fixed-fps 30 --path . --script res://tools/study/crown_build_trace.gd -- [map:greenhold]
##       [seed:1126001] [end:600] [fac:crown] [foe:crown] [units:1] [mirror:1] [spotswap] [other switches]
## `mirror:1`: the other slot is a Hard OPTIMAL computer too (a real mirror match; the match log's lines show both).
## `units:1` also prints, every second, each unit's order and place (A's frame, rounded to a tile) when it changed.

var main: Node
var g: Game
var map := "greenhold"
var seed_ := 1126001
var end_t := 600.0
var fac := "crown"
var foe := "crown"
var units := false
var mirror := false
var t := 0.0
var seen := {}
var next_inc := 0.0
var last_u := {}
var mlog_at := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"map": map = kv[1]
			"seed": seed_ = int(kv[1])
			"end": end_t = float(kv[1])
			"fac": fac = kv[1]
			"foe": foe = kv[1]
			"units": units = kv[1] == "1"
			"mirror": mirror = kv[1] == "1"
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
		main.start({"map": map, "seed": seed_, "slots": [
			{"who": "hard", "faction": fac, "colour": 0, "side": 0, "strategy": "optimal"},
			{"who": "hard" if mirror else "you", "faction": foe, "colour": 1, "side": 1, "strategy": "optimal" if mirror else "balanced"}]})
		return false
	if main.game == null:
		return false
	g = main.game
	g.path_budget_us = 1 << 40
	if g.hud:
		g.hud.countdown = 0.0
		g.hud.visible = false
	paused = false
	if not mirror:
		for b in g.buildings:
			if b.team == 1 and not b.dead:
				b.hp = b.max_hp
		for u in g.units:
			if u.team == 1 and not u.dead:
				u.hp = u.max_hp
	for b in g.buildings:
		if (b.team != 0 and not (mirror and b.team == 1)) or seen.has(b.get_instance_id()):
			continue
		seen[b.get_instance_id()] = true
		var c := g.sym_rect(b.team, Vector2i(b.cell), b.size)
		# (mirror: each side's buildings in its own start's frame, marked by the spot it stands on)
		var sp := "A" if g._flip_of(b.team) == Vector2i.ZERO else "B"
		print("B %7.2f %s %-14s %s" % [g.clock, sp if mirror else "", b.kind, c])
	if g.clock >= next_inc:
		next_inc += 10.0
		var w := 0
		for u in g.units:
			if u.team == 0 and not u.dead and u.is_worker():
				w += 1
		print("I %4.0f gold_in %d bank %d workers %d" % [g.clock, int(g.stats[0]["gold"]), int(g.players[0]["gold"]), w])
	if units:
		_units()
	if g.mlog:
		while mlog_at < g.mlog.lines.size():
			print("L ", g.mlog.lines[mlog_at])
			mlog_at += 1
	if g.clock >= end_t or g.over:
		print("END %.1f" % g.clock)
		return true
	return false


func _units() -> void:
	for u in g.units:
		if u.team != 0 or u.dead:
			continue
		var p := g.sym_pt(0, u.position) / float(Defs.TILE)
		var pe := ""
		if not u.path.is_empty():
			pe = " -> %s" % str((g.sym_pt(0, u.path[u.path.size() - 1]) / float(Defs.TILE)).snapped(Vector2(0.1, 0.1)))
		var tg := ""
		if u.order_target is Node2D and is_instance_valid(u.order_target):
			tg = " on %s" % str((g.sym_pt(0, (u.order_target as Node2D).position) / float(Defs.TILE)).snapped(Vector2(0.1, 0.1)))
		var key := "%s %s %d,%d%s%s" % [u.kind, u.order, int(p.x), int(p.y), pe, tg]
		if last_u.get(u.tserial, "") != key:
			last_u[u.tserial] = key
			print("U %7.2f #%d %s" % [g.clock, u.tserial, key])
