extends "res://tools/qa_match.gd"
## (clockwork-gear-links, docs/clockwork_gear_links.md) qa_match with, every 60 s, each Clockwork side's gear networks:
## its finished Clocktowers, the networks that hold one, the most Clocktowers in one network (LINKED CLOCKTOWERS), its built
## cliff shafts, and its income so far. A measuring tool only.
##   godot --headless --fixed-fps 30 --script res://tools/gear_links_trace.gd -- <qa_match args> [gearlinks:off]
## Writes <out>/towers.txt beside qa_match's files: "clock team towers nets linked shafts income".
var _next_gl := 60.0
var _gl: PackedStringArray = ["# clock team towers nets linked shafts income"]


func _process(delta: float) -> bool:
	var r := super(delta)
	if g != null and g.clock >= _next_gl:
		_next_gl += 60.0
		for tm in n:
			if g.faction_of(tm) == "clockwork" and not g.eliminated[tm]:
				_gl.append(_line(tm))
	if r and g != null:
		var f := FileAccess.open(out.path_join("towers.txt"), FileAccess.WRITE)
		if f:
			f.store_string("\n".join(_gl) + "\n")
	return r


func _line(tm: int) -> String:
	var net: GearNet = g.gear_net
	var towers := 0
	var nets := {}
	for b in g.buildings:
		if is_instance_valid(b) and not b.dead and b.built and b.team == tm and b.kind == "clocktower":
			towers += 1
			if net.net_of.has(b):
				nets[net.net_of[b]] = true
	var most := 0
	for id in nets:
		most = maxi(most, int(net.towers_of.get(id, 0)))
	var shafts := 0
	for e in net.shafts:
		if is_instance_valid(e["b"]) and (e["b"] as Building).team == tm and String(e["state"]) == "built":
			shafts += 1
	return "%d %d %d %d %d %d %d" % [int(g.clock), tm, towers, nets.size(), most, shafts, int(g.stats[tm]["gold"])]
