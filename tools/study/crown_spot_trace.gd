extends SceneTree
## (crown-spot-study, docs/crown_spot_study.md) A MEASURING TOOL: do the Crown's hall picks on the two starts of a map
## mirror each other? For each map a Crown mirror is set up and, on the bare ground at 0:00, CrownSites.pick is asked for
## the 2nd ... (1 + n)th hall of each side (each pick counted as a hall for the next, as the computer does), and every
## pick of spot B is set beside the mirror of spot A's (Game.sym_rect). Prints per map a line a stage: A's cell, B's cell,
## B's mirror in A's frame, and SAME / DIFF with both scores.
##   godot --headless --fixed-fps 30 --path . --script res://tools/study/crown_spot_trace.gd -- [maps:a,b] [seed:1126001] [n:5]
## Also `faction:clockwork` (ClockSites.pick) to check the Clockwork's picks the same way.

var main: Node
var maps: Array = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps"]
var seed_ := 1126001
var n := 5
var faction := "crown"
var i := -1
var diffs := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"maps": maps = Array(kv[1].split(","))
			"seed": seed_ = int(kv[1])
			"n": n = int(kv[1])
			"faction": faction = kv[1]
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	Engine.max_fps = 0


func _process(_delta: float) -> bool:
	if main != null and main.game != null and main.game.clock > 0.05:
		_check(main.game)
		main.queue_free()
		main = null
		return false
	if main != null:
		return false
	i += 1
	if i >= maps.size():
		print("TRACE DONE: %d stage(s) differ" % diffs)
		return true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	seed(seed_)
	var sl: Array = []
	for k in 2:
		sl.append({"who": "hard", "faction": faction, "colour": k, "side": k, "strategy": "optimal"})
	main.start({"map": maps[i], "seed": seed_, "slots": sl})
	return false


func _picks(g: Game, t: int) -> Array:
	var mid := g.start_mid(t) / float(Defs.TILE)
	if faction == "clockwork":
		return ClockSites.pick(g, t, [mid], n)
	return CrownSites.pick(g, t, [mid], n)


func _check(g: Game) -> void:
	var pa := _picks(g, 0)
	var pb := _picks(g, 1)
	print("MAP %s  starts A %s  B %s  flipB %s" % [maps[i], g.starts[0], g.starts[1], g._flip_of(1)])
	for k in maxi(pa.size(), pb.size()):
		var ra: Dictionary = pa[k] if k < pa.size() else {}
		var rb: Dictionary = pb[k] if k < pb.size() else {}
		var ca: Vector2i = ra.get("c", Vector2i(-1, -1))
		var cb: Vector2i = rb.get("c", Vector2i(-1, -1))
		var mb := g.sym_rect(1, cb, MapGen.HALL) if cb.x >= 0 else cb
		var same := ca == mb
		if not same:
			diffs += 1
		print("  stage %d  A %s (%.2f)  B %s (%.2f) -> in A's frame %s  %s" % [k + 2, ca, float(ra.get("score", 0.0)), cb,
			float(rb.get("score", 0.0)), mb, "SAME" if same else "DIFF"])
		if same and faction == "crown" and ca.x >= 0:
			_wall_cmp(g, ca, cb)
		if not same:
			for key in ["gap", "main", "walk", "edge", "open", "side", "home", "foe", "room", "share"]:
				print("      %-5s A %s  B %s" % [key, ra.get(key), rb.get(key)])


func _ai(g: Game, t: int):
	for a in g.ais:
		if a.team == t:
			return a
	return null


## The expansion wall the Crown computer would plan round a hall at cell ca (spot A) and its twin cb (spot B), compared in
## spot A's frame: the inside, the pieces (walls, gates), the slots for buildings and the economy's places.
func _wall_cmp(g: Game, ca: Vector2i, cb: Vector2i) -> void:
	var a0 = _ai(g, 0)
	var a1 = _ai(g, 1)
	if a0 == null or a1 == null:
		return
	var pa: Dictionary = a0.xw.plan_for(ca)
	var pb: Dictionary = a1.xw.plan_for(cb)
	if not bool(pa.get("ok", false)) or not bool(pb.get("ok", false)):
		print("      wall plan ok A %s B %s" % [pa.get("ok"), pb.get("ok")])
		if bool(pa.get("ok", false)) != bool(pb.get("ok", false)):
			diffs += 1
		return
	var out: Array = []
	if int(pa["r"]) != int(pb["r"]):
		out.append("radius %d v %d" % [pa["r"], pb["r"]])
	var ia := {}
	for c in pa["inside"]:
		ia[c] = true
	var nb := 0
	for c in pb["inside"]:
		if not ia.has(g.sym_rect(1, c, Vector2i.ONE)):
			nb += 1
	if nb > 0 or (pa["inside"] as Dictionary).size() != (pb["inside"] as Dictionary).size():
		out.append("inside %d v %d cells, %d of B's not mirrored in A's" % [(pa["inside"] as Dictionary).size(), (pb["inside"] as Dictionary).size(), nb])
	var ka := {}
	for pc in pa["pieces"]:
		ka["%s %s" % [pc[0], pc[1]]] = true
	var miss: Array = []
	for pc in pb["pieces"]:
		var k := "%s %s" % [pc[0], g.sym_rect(1, pc[1], Vector2i.ONE)]
		if not ka.has(k):
			miss.append(k)
	if not miss.is_empty() or (pa["pieces"] as Array).size() != (pb["pieces"] as Array).size():
		out.append("pieces %d v %d, B's not in A's: %s" % [(pa["pieces"] as Array).size(), (pb["pieces"] as Array).size(), str(miss.slice(0, 6))])
	var sa := {}
	for sl in pa["slots"]:
		sa[sl["cell"]] = true
	var smiss: Array = []
	for sl in pb["slots"]:
		var mc := g.sym_rect(1, sl["cell"], sl["size"])
		if not sa.has(mc):
			smiss.append([mc, sl["size"]])
	if not smiss.is_empty() or (pa["slots"] as Array).size() != (pb["slots"] as Array).size():
		out.append("slots %d v %d, B's not in A's: %s" % [(pa["slots"] as Array).size(), (pb["slots"] as Array).size(), str(smiss)])
	print("      wall r %d: %s" % [pa["r"], "SAME" if out.is_empty() else "DIFF " + "; ".join(out)])
	if not out.is_empty():
		diffs += 1
