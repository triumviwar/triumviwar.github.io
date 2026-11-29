extends "res://tools/qa_match.gd"
## (serpent-study, docs/serpent_study.md) qa_match with a trace of every Brass Serpent in the match every 5 s: its gears
## (small / big), heads, health, order and target, whether the computer's push has it, how far it stands from its own
## nearest hall and from the nearest enemy fighter, the damage its bites did (BrassSerpent._dealt), and the Heavy Works'
## gear store; plus a line when one is made, links or dies (its life and gears). A measuring tool only.
##   godot --headless --fixed-fps 30 --script res://tools/serpent_trace.gd -- <qa_match args> [switches]
## Writes <out>/serptrace.txt and <out>/serp.json beside qa_match's files.
var _next_st := 5.0
var _st_lines: PackedStringArray = []
var _seen := {}          # instance id -> {team, born, gears at birth, heads max, gears max, dmg, bites, samples, in_push, home, ...}


func _process(delta: float) -> bool:
	var r := super(delta)
	if g != null and g.clock >= _next_st:
		_next_st += 5.0
		_serp_look()
	if r and g != null:
		_serp_look()
		var f := FileAccess.open(out.path_join("serptrace.txt"), FileAccess.WRITE)
		if f:
			f.store_string("\n".join(_st_lines) + "\n")
		var rows: Array = []
		for id in _seen:
			rows.append(_seen[id])
		var j := FileAccess.open(out.path_join("serp.json"), FileAccess.WRITE)
		if j:
			j.store_string(JSON.stringify({"end": g.clock, "serpents": rows, "factions": range(n).map(func(tm) -> String: return g.faction_of(tm))}))
	return r


func _mm(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


func _serp_look() -> void:
	var now := g.clock
	var live := {}
	if g.has_meta("serpents"):
		for u in BrassSerpent.all(g):
			if is_instance_valid(u) and not u.dead:
				live[u.get_instance_id()] = u
	for id in live:
		var u: Unit = live[id]
		var gs := BrassSerpent.gears(u)
		var nb := gs.count("b")
		if not _seen.has(id):
			_seen[id] = {"team": u.team, "born": snappedf(now, 1.0), "g0": gs.size(), "gmax": gs.size(), "bmax": nb, "hmax": 1,
				"dmg": 0.0, "bites": 0, "n": 0, "push": 0, "home": 0, "fight": 0, "idle": 0, "died": -1.0, "g_end": gs.size(),
				"near_foe": 0.0, "linked_into": false}
			_st_lines.append("%s MADE t%d serpent #%d gears %d" % [_mm(now), u.team, id, gs.size()])
		var r: Dictionary = _seen[id]
		r["gmax"] = maxi(int(r["gmax"]), gs.size())
		r["bmax"] = maxi(int(r["bmax"]), nb)
		r["hmax"] = maxi(int(r["hmax"]), BrassSerpent.heads(u))
		r["g_end"] = gs.size()
		r["dmg"] = float(u.get_meta("serp_dmg", 0.0))
		r["bites"] = int(u.get_meta("serp_bites", 0))
		r["n"] = int(r["n"]) + 1
		var a = _ai(u.team)
		var in_push := false
		if a != null and a.get("push") != null and a.push.get("units") != null:
			in_push = (a.push.units as Array).has(u)
		if in_push:
			r["push"] = int(r["push"]) + 1
		var hd := INF
		for b in g.buildings:
			if b.team == u.team and not b.dead and (b.kind == "clocktower" or b.kind == Defs.CW_HEAVY):
				hd = minf(hd, b.center().distance_to(u.position))
		if hd < 900.0:
			r["home"] = int(r["home"]) + 1
		var fd := INF
		for o in g.units_near(u.position, 700.0):
			if not o.dead and g.hostile(o.team, u.team) and not o.is_worker() and float(o.d.get("damage", 0)) > 0.0:
				fd = minf(fd, o.position.distance_to(u.position))
		if fd < 300.0:
			r["fight"] = int(r["fight"]) + 1
		if u.order == "idle" and u.target == null:
			r["idle"] = int(r["idle"]) + 1
		var tk := "-"
		if u.target != null and is_instance_valid(u.target):
			tk = String(u.target.kind)
		_st_lines.append("%s t%d #%d g%d(b%d) h%d hp%d/%d %s tgt %s push%s home %s foe %s dmg %d bites %d" % [_mm(now), u.team, id,
			gs.size(), nb, BrassSerpent.heads(u), int(u.hp), int(u.max_hp), u.order, tk, "Y" if in_push else "n",
			str(int(hd)) if hd < INF else "-", str(int(fd)) if fd < INF else "-", int(r["dmg"]), int(r["bites"])])
	for id in _seen:
		var r: Dictionary = _seen[id]
		if float(r["died"]) < 0.0 and not live.has(id):
			r["died"] = snappedf(now, 1.0)
			var obj = instance_from_id(id)
			var how := "died"
			if obj == null or not is_instance_valid(obj):
				how = "gone (linked into a Hydra, or freed)"
				r["linked_into"] = true
			_st_lines.append("%s %s t%d #%d life %ds gears max %d dmg %d" % [_mm(now), how.to_upper(), int(r["team"]), id,
				int(now - float(r["born"])), int(r["gmax"]), int(r["dmg"])])
	# the Heavy Works' stores
	for tm in n:
		if g.faction_of(tm) != "clockwork":
			continue
		var st := 0
		for b in g.buildings:
			if b.team == tm and not b.dead and b.kind == Defs.CW_HEAVY:
				st += BrassSerpent.stored(b)
		if st > 0 and int(now) % 60 < 5:
			_st_lines.append("%s t%d Heavy Works store %d gears" % [_mm(now), tm, st])
