extends SceneTree
## HOW LONG A SIEGE UNIT TAKES TO KNOCK DOWN A BUILDING (the owner, 2026-12-09: compare with StarCraft II, where a
## Siege Tank, an Ultralisk or an Immortal takes about half a minute on a Command Center). One unit alone, nobody
## defending or repairing, against an enemy Town Hall (1,600 hp, armour 2; SC2's Command Center is 1,500 hp, armour 1)
## standing in the open on Greenhold. Ammunition is topped up so a gun never runs dry (the shots it used are printed:
## a Field Cannon carries 8, a Mortar 6). The time runs from the attack order with the unit already in reach (guns
## set up first) to the fall; "dps" = 1,600 / that time.
##
##   godot --headless --fixed-fps 30 --path . --script res://tools/bench_building_kill.gd -- faction:brood [only:brute]
##
## faction: crown / brood / clockwork (one process each: the attacking slot's faction).

var main: Node
var g: Game
var t := 0.0
var begun := false
var started := false
var only := ""
var faction := "brood"

## kind: faction. "mother@N" = the Brood Mother at stage N (0, 1, 2).
const KINDS := {
	"cannon": "crown", "mortar": "crown", "musketeer": "crown", "cuirassier": "crown",
	"brute": "brood", "tyrannosaur": "brood", "dilophosaurus": "brood", "pterodactyl": "brood", "raptor": "brood",
	"spitter": "brood", "mother@0": "brood",      # (the Mother last: she stays out by the hall afterwards)
	"ballista": "clockwork", "pendulum": "clockwork", "clock_soldier": "clockwork",
}


class SilentSfx extends Sfx:
	func _find(_name: String) -> Array:
		return []


func _initialize() -> void:
	Settings.load_all()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
		elif a.begins_with("faction:"):
			faction = a.substr(8)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if not begun:
		if t > 0.2:
			begun = true
			root.add_child(SilentSfx.new())
			main.start({"map": "greenhold", "seed": 4242, "slots": [
				{"who": "hard", "faction": "crown", "colour": 0, "side": 0},
				{"who": "easy", "faction": faction, "colour": 1, "side": 1}]})
			if main.game:
				for ai in main.game.ais:
					ai.process_mode = Node.PROCESS_MODE_DISABLED
				main.game.path_budget_us = 1 << 40
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		_run()
	return false


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	while g.clock < end:
		await physics_frame


func _free_near(p: Vector2, lv: int) -> Vector2:
	for r in range(0, 400, 6):
		for i in 16:
			var q := p + Vector2.from_angle(TAU * i / 16.0) * r
			var c: Vector2i = g.cell_of(q)
			if g.in_map(c) and g._walkable(c) and g.ramp[g.idx(c)] == 0 and int(g.height[g.idx(c)]) == lv and g._clear_at(q, 24.0, 0):
				return q
	return p


func _hall() -> Building:
	for b in g.buildings:
		if is_instance_valid(b) and not b.dead and b.team == 0 and b.kind == "town_hall":
			return b
	return null


func _clear() -> void:
	for u in g.units.duplicate():
		if is_instance_valid(u) and u.kind != BroodNew.QUEEN and (u.team == 0 or u.team == 1):
			g.consume_unit(u)


func trial(name: String) -> Dictionary:
	_clear()
	await wait(0.5)
	var hall := _hall()
	if hall == null:
		print("NO HALL")
		return {}
	hall.hp = hall.max_hp
	var lv := int(g.height[g.idx(g.cell_of(hall.center()))])
	var kind := name
	var stage := -1
	if name.begins_with("mother@"):
		kind = BroodNew.QUEEN
		stage = int(name.substr(7))
	var u: Unit = null
	if stage >= 0:
		for q in g.units:
			if is_instance_valid(q) and q.team == 1 and q.kind == BroodNew.QUEEN:
				u = q
		if u == null:
			print("NO MOTHER")
			return {}
		if BroodNew.rooted(u):
			BroodNew.uproot(u, false)
		u.nb["stage"] = stage
	else:
		u = g._add_unit(kind, 1, Vector2.ZERO)
	u.auto_work = false
	if u.d.get("new_brood", false) and BroodNew.rooted(u):
		BroodNew.uproot(u, false)
	# (stand it just inside its reach of the hall's near edge, away from the map's edge)
	var reach: float = maxf(float(u.d.get("range", 20)), 20.0)
	var minr: float = float(u.d.get("min_range", 0))
	var dist: float = clampf(reach * 0.8, minr + 40.0, reach) if reach > 60.0 else 10.0
	var dir: Vector2 = (Vector2(g.W * 16.0, g.H * 16.0) * 0.5 - hall.center()).normalized()
	var p: Vector2 = hall.center() + dir * (hall.edge_distance(hall.center() + dir * 400.0) * 0.0 + 1.0)
	# walk out from the middle until the hall's edge is `dist` away
	var q := hall.center()
	for i in 200:
		q = hall.center() + dir * (i * 4.0)
		if hall.edge_distance(q) >= dist + u.radius:
			break
	p = _free_near(q, lv)
	u.position = p
	u.facing = (hall.center() - p).normalized()
	await wait(0.3)
	if u.deploys():
		u.cmd_deploy()
		await wait(4.0)
	if reach > 60.0:
		var spk: String = {"crown": "labourer", "brood": "grub", "clockwork": "winder"}[faction]
		var sp: Unit = g._add_unit(spk, 1, _free_near(hall.center() + dir * 0.0 + (p - hall.center()).normalized() * (hall.edge_distance(p) * 0.0 + 120.0), lv))
		sp.auto_work = false
		sp.max_hp = 1.0e9
		sp.hp = 1.0e9
		sp.process_mode = Node.PROCESS_MODE_DISABLED
		await wait(1.0)
	var hp0: float = hall.hp
	var t0: float = g.clock
	u.cmd_attack(hall)
	var first := -1.0
	var shots := 0
	var last_hp := hp0
	var start_pos := u.position
	while g.clock - t0 < 240.0 and is_instance_valid(hall) and not hall.dead:
		if hall.hp < last_hp - 0.5:
			shots += 1
			if first < 0.0:
				first = g.clock - t0
		last_hp = hall.hp
		if u.ammo_weapon() != "":
			u.powder = float(u.ammo_max())
		if KINDS[name] == "clockwork":
			u.wind = 1.0
		if OS.get_environment("BK_DEBUG") != "" and int((g.clock - t0) * 30.0) % 90 == 0:
			print("  t %.1f order %s target %s mode %s cd %.1f powder %.1f dist %.0f pos %s" % [g.clock - t0, u.order, str(u.target), u.tesla_mode, u.cooldown, u.powder, hall.edge_distance(u.position), str(u.position)])
		if not is_instance_valid(u) or u.dead:
			break
		await physics_frame
	var dur: float = g.clock - t0
	var fell: bool = not is_instance_valid(hall) or hall.dead
	var r := {"name": name, "fell": fell, "time": snapped(dur, 0.1), "first": snapped(first, 0.1),
		"hits": shots, "left": 0.0 if fell else snapped(hall.hp, 1.0), "moved": snapped(start_pos.distance_to(u.position), 1.0)}
	var hit_t: float = dur - maxf(first, 0.0)
	print("RESULT %-14s %s  order->fall %6.1fs  first hit %5.1fs  hitting %6.1fs  hits %3d  dps %5.1f  hp left %s" % [
		name, "FELL " if fell else "STANDS", dur, first, hit_t, shots, (hp0 - (0.0 if fell else hall.hp)) / maxf(dur, 0.01),
		str(r["left"])])
	if not fell:
		hall.hp = hall.max_hp
	return r


func _run() -> void:
	await wait(1.0)
	g.reveal = true
	g.players[0]["cap"] = 400
	g.players[1]["cap"] = 400
	var hall := _hall()
	hall_cell = hall.cell
	print("TARGET town hall hp %.0f armour %s" % [hall.max_hp, str(hall.armor)])
	for name in KINDS.keys():
		if (only != "" and name != only) or KINDS[name] != faction:
			continue
		await trial(name)
		# (a hall that fell is put back)
		if _hall() == null:
			var b: Building = g._add_building("town_hall", 0, hall_cell, true)
			b.hp = b.max_hp
	print("BENCH DONE")
	quit(0)


var hall_cell := Vector2i.ZERO
