extends SceneTree
## The Brood computer's spot searches timed on a saved game (brood-ai-perf, docs/brood_ai_perf.md):
##
##   godot --headless --script res://tools/bench_brood_spots.gd -- resume:/abs/save.json [reps:5] [dump:/abs/out.txt]
##
## The save is one written by tools/perf_bench.gd savestate:FILE. After a few frames every Brood side's searches are
## run REPS times each and their times printed: the Rootmaw marks of every swamp (RootmawSpots.fit, its candidates),
## a Sire's nest, the supply turtle's spot, the whole-map grid rebuild (BroodLayout._sync) and the layout checks on
## every cell of the Mother's square. dump: writes every answer (to compare two versions of the code: the same file).

var main: Node
var _n := 0
var _save := ""
var _reps := 5
var _dump := ""
var _out: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	Settings.load_all()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("resume:"):
			_save = a.substr(7)
		elif a.begins_with("reps:"):
			_reps = int(a.substr(5))
		elif a.begins_with("dump:"):
			_dump = a.substr(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	_n += 1
	if _n == 2:
		var sv = JSON.parse_string(FileAccess.get_file_as_string(_save))
		var rcfg: Dictionary = (sv["cfg"] as Dictionary).duplicate(true)
		rcfg["resume"] = sv
		seed(int(rcfg.get("seed", 1)))
		main.start(rcfg)
	if _n == 8:
		var g: Game = main.game
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		for t in g.n_players():
			if BroodNew.on(g, t) and BroodNew.queen(g, t) != null:
				_bench(g, t)
		if _dump != "":
			var f := FileAccess.open(_dump, FileAccess.WRITE)
			f.store_string("\n".join(_out) + "\n")
			f.close()
		print("bench done")
	if _n == 30:
		quit(0)
	return false


func _time(label: String, reps: int, f: Callable) -> Variant:
	var best := INF
	var tot := 0.0
	var got = null
	for i in reps:
		var t0 := Time.get_ticks_usec()
		got = f.call()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if i == 0:
			_first_ms = ms
		best = minf(best, ms)
		tot += ms
	print("  %-34s first/avg %.2f / %.2f ms (best %.2f)" % [label, _first_ms, tot / reps, best])
	return got


var _first_ms := 0.0


func _bench(g: Game, t: int) -> void:
	var q := BroodNew.queen(g, t)
	print("side %d at %d:%02d: %d units, %d rooted turtles" % [t, int(g.clock) / 60, int(g.clock) % 60, g.units.size(),
		g.units.filter(func(u: Unit) -> bool: return u.team == t and u.kind == BroodNew.TURTLE and BroodNew.rooted(u)).size()])
	# the grid rebuild from nothing
	var t0 := Time.get_ticks_usec()
	BroodLayout._g = null
	BroodLayout._sync(g)
	print("  BroodLayout._sync (all of it)       %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	pass
	# the Rootmaw marks
	for s in RootmawSpots.sources(g, t):
		var lbl := "%s at %s" % [s.kind, str(s.position.round())]
		var c: Array = _time("candidates " + lbl, _reps, func(): return RootmawSpots.candidates(g, s))
		var f: Array = _time("fit " + lbl, _reps, func(): return RootmawSpots.fit(g, s))
		var cnt: Array = RootmawSpots.count_at(g, s)
		var fx: Array = RootmawSpots._fixed(g, t)
		_time("  pick of %d (n %d)" % [c.size(), int(cnt[1]) - int(cnt[0])], _reps, func(): return RootmawSpots.pick(c, int(cnt[1]) - int(cnt[0]), fx))
		_out.append("cand %d %s %s" % [t, lbl, str(c)])
		_out.append("fit %d %s %s" % [t, lbl, str(f)])
	# the computer's searches (its own spot finders, as a think asks them)
	var ai: AIBroodNew = null
	for a in g.ais:
		if a.team == t and a is AIBroodNew:
			ai = a
	if ai == null:
		return
	for fk in BroodNew.FATHERS:
		var sire := BroodNew.father(g, t, fk)
		var r = _time("nest of " + fk, _reps, func(): return ai._nb_father_spot(q, sire, fk))
		_out.append("nest %d %s %s" % [t, fk, str(r)])
	var tu = _time("supply turtle spot", _reps, func(): return ai._nb_supply_turtle_spot(q, null))
	_out.append("supply %d %s" % [t, str(tu)])
	var ms = _time("Rootmaw spot (_nb_find_spot)", _reps, func(): return ai._nb_find_spot(q, null))
	_out.append("maw %d %s" % [t, str(ms)])
	# the layout checks on every cell round the Mother, the quick one and the whole-map one
	var qc := g.cell_of(q.position)
	var spots: Array = []
	for dy in range(-14, 15, 2):
		for dx in range(-14, 15, 2):
			spots.append(BroodRoot.feet_at(BroodNew.TURTLE, qc + Vector2i(dx, dy)))
	var answers: Array = _time("closes x%d" % spots.size(), 2, func():
		var o: Array = []
		for p in spots:
			o.append(BroodLayout.closes(g, t, BroodNew.TURTLE, p))
		return o)
	_out.append("closes %d %s" % [t, str(answers)])
	var wa: Array = _time("exact x20", 2, func():
		var o: Array = []
		for i in 20:
			o.append(BroodLayout.exact(g, t, BroodNew.TURTLE, spots[i * 11 % spots.size()]))
		return o)
	_out.append("exact %d %s" % [t, str(wa)])
