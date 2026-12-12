extends SceneTree
## QA MATCHES (qa-matches, docs/qa_2026_11_08_matches.md): computers against computers, headless, MEASURED, any number of
## players (1v1, free-for-all, 2v2). A measuring tool only: it starts a normal match and reads it; it changes no rule.
##   godot --headless --fixed-fps 30 --script res://tools/qa_match.gd -- map:greenhold seed:1 end:900 out:/abs/dir \
##       slots:crown/optimal/0,brood/optimal/1  [diff:hard]
## A slot is faction/plan/side (same side = allies: 2v2 is crown/optimal/0,brood/optimal/0,clockwork/optimal/1,...).
## Writes <out>/result.json (setup, end, winner, a line a minute per player, events: halls lost, first attacks and how
## they went, STALLS: a player with money that spends nothing for a minute, no unit made for 90 s, an army standing still
## while the enemy is in its base, units stuck on a move order), <out>/story.txt (the AI STORY lines) and
## <out>/log.txt (the match log).
var main: Node
var g: Game
var map := "greenhold"
var seed_ := 1
var end_t := 900.0
var out := "/tmp/qa_match"
var diff := "hard"
var slots: Array = []           # [faction, plan, side]
var t := 0.0
var next_min := 60.0
var next_s5 := 5.0
var next_s10 := 10.0
var next_s1 := 1.0
var cff = null              # (crown-field-fixes: frozen firearm men and the Crown's guns lost, tools/cff_watch.gd)
var cwg = null              # (crown-wave-guns: the Crown's lone guns, tools/cwg_watch.gd)
var afb = null              # (ai-fixes-b: the wheels' stuck time and the Crown's fights at its halls below, tools/afb_watch.gd)
var minutes: Array = []
var events: Array = []
var n := 0
# per player trackers
var _halls_seen: Array = []     # instance id -> [kind, tile]
var _brood_exp: Array = []      # last expansions count (Brood)
var _att: Array = []            # first attack record
var _spent_last: Array = []     # [spent, since]
var _trained_last: Array = []   # [trained, since]
var _stall_open: Array = []     # key -> start time
var _army_snaps: Array = []     # per player: Array of {id: pos} every 10 s (last 7)
var _unit_last: Dictionary = {} # unit id -> [pos, order_point, since]
var _stuck_seen: Dictionary = {} # unit id -> true (reported)
var _enemy_in_since: Array = []
var _arr: Array = []            # per victim: the first enemy arrival in its base (300+ army value within 500 px)
var _gw_cogs: Array = []        # (clockwork-ai-v2) per player: Great Winder id -> cogs it swept (a dead one's kept)
var _idle_w: Array = []         # (clockwork-ai-v2) per player: [sum of idle workers over the 5 s looks, looks]
var _float: Array = []          # (ai-float-posts) per player: the FLOAT COUNTER, AIFloat.count_new / count_add


var sw = null                         # (ai-strays) tools/stray_watch.gd
var _riders_seen: Dictionary = {}     # (balance-raptor-horseman) every Horseman / Cuirassier seen in the saddle: id -> team
var _roots_seen: Dictionary = {}     # (brood-spot-study) Rootmaw / Mound Turtle instance id -> true (its "root" event logged)
var _tech_at: Dictionary = {}        # (keen-sabres-test) "team:research" -> the clock it was first seen done

var rec_mode := ""


func _initialize() -> void:
	var spec := "crown/optimal/0,brood/optimal/1"
	for a in OS.get_cmdline_user_args():
		var kv := a.split(":", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"map": map = kv[1]
			"seed": seed_ = int(kv[1])
			"end": end_t = float(kv[1])
			"out": out = kv[1]
			"diff": diff = kv[1]
			"slots": spec = kv[1]
			"rec": rec_mode = kv[1]      # (brood-devour: `rec:off` records no replay, for a machine short of memory)
	for s in spec.split(","):
		var p := s.split("/")
		slots.append([p[0], p[1] if p.size() > 1 else "optimal", int(p[2]) if p.size() > 2 else slots.size(), p[3] if p.size() > 3 else ""])
	n = slots.size()
	for i in n:
		_halls_seen.append({})
		_brood_exp.append(-1)
		_att.append({})
		_spent_last.append([0, 0.0])
		_trained_last.append([0, 0.0])
		_stall_open.append({})
		_army_snaps.append([])
		_enemy_in_since.append(-1.0)
		_arr.append({})
		_gw_cogs.append({})
		_idle_w.append([0, 0])
		_float.append(AIFloat.count_new())
	DirAccess.make_dir_recursive_absolute(out)
	Settings.load_all()
	if rec_mode != "":
		Settings.replay_rec = rec_mode
	Settings.device = "pc"
	if OS.get_cmdline_user_args().has("replay:off"):
		Settings.replay_rec = "off"      # (ai-scouting: no replay in memory, for a busy machine; the match plays the same)
	Settings.apply()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Engine.max_fps = 0


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		seed(seed_)
		var sl: Array = []
		for i in n:
			# (ai-opponent-review: a slot's own level, faction/plan/side/who: easy, normal, hard, brutal, or a benchmark
			# player novice / average / good (BenchHuman), which runs on a Hard computer's build knowledge)
			var who: String = slots[i][3] if slots[i][3] != "" else diff
			sl.append({"who": "hard" if BenchHuman.valid(who) else who, "faction": slots[i][0], "colour": i, "side": slots[i][2], "strategy": slots[i][1]})
		main.start({"map": map, "seed": seed_, "slots": sl})
		for i in n:
			if BenchHuman.valid(slots[i][3]):
				for a in main.game.ais:
					if a.team == i:
						a.bench = BenchHuman.new(slots[i][3], seed_ * 31 + i)
		return false
	if main.game == null:
		return false
	g = main.game
	g.path_budget_us = 1 << 40
	if g.death_log == null:
		g.death_log = []      # (balance-raptor-horseman: every death, for the riders' trades in result.json "deaths")
	if g.hud:
		g.hud.visible = false
	if g.spectator and g.spectator.process_mode != Node.PROCESS_MODE_DISABLED:
		g.spectator.process_mode = Node.PROCESS_MODE_DISABLED
	if g.controls and g.controls.process_mode != Node.PROCESS_MODE_DISABLED:
		g.controls.process_mode = Node.PROCESS_MODE_DISABLED
	if g.clock >= next_s1:
		next_s1 += 1.0
		if afb == null:
			afb = load("res://tools/afb_watch.gd").new(g, self, n)
		afb.tick()
		if cff == null:
			cff = load("res://tools/cff_watch.gd").new(g, self, n)
		cff.tick()
		if cwg == null:
			cwg = load("res://tools/cwg_watch.gd").new(g, self, n)
		cwg.tick()
		if sw == null:
			sw = load("res://tools/stray_watch.gd").new(g, n)      # (ai-strays: the stray detector, result.json "strays")
		sw.tick()
	if g.clock >= next_s5:
		next_s5 += 5.0
		_every5()
		for u in g.units:
			if u.kind == "cuirassier" and not u.dead and u.team >= 0 and u.team < n:
				_riders_seen[u.get_instance_id()] = u.team
		for tm in n:       # (keen-sabres-test: when each research was first seen done, result.json "tech_at")
			for k in g.players[tm]["tech"]:
				if g.players[tm]["tech"][k] == true and not _tech_at.has("%d:%s" % [tm, k]):
					_tech_at["%d:%s" % [tm, k]] = int(g.clock)
	if g.clock >= next_s10:
		next_s10 += 10.0
		_every10()
	if g.clock >= next_min:
		next_min += 60.0
		for tm in n:
			minutes.append(_side(tm))
	if g.over or g.clock >= end_t:
		_finish()
		return true
	return false


func _mmss(c: float) -> String:
	return "%d:%02d" % [int(c) / 60, int(c) % 60]


## (crown-coach-measure) the Crown computer's coach, line and screen counters, read at the end (result.json "crown_ai"):
## which coach rules fired. Read only.
## (wr1000-crown-clockwork) how often each AIWccr change acted, by team.
func _wcc_counters() -> Dictionary:
	var o := {}
	for tm in n:
		var a = _ai(tm)
		if a != null and a.has_meta("wcc"):
			o[str(tm)] = a.get_meta("wcc")
	return o


## (clockwork-rework) what the rework's parts did, by team (Game.stats "cwrw_*"; scripts/cw_rework.gd). Read only.
func _cwrw_counters() -> Dictionary:
	var o := {}
	for tm in n:
		var d := {}
		for k in ["cwrw_shocks", "cwrw_shocked", "cwrw_ai_jumps", "cwrw_fast_nets", "cwrw_spread", "cwrw_soaked", "cwrw_owl_bombs", "cwrw_army_held"]:
			d[k] = int(g.stats[tm].get(k, 0))
		for k in CwRework.NEW_RESEARCH:
			d["has_" + k] = g.has_tech(tm, k)
		o[str(tm)] = d
	return o


func _crown_counters() -> Dictionary:
	var o := {}
	for tm in n:
		var a = _ai(tm)
		if a == null or g.faction_of(tm) != "crown":
			continue
		var d := {}
		if a.has_meta("cvc"):
			d["cvc"] = a.get_meta("cvc")       # (crown-1000-clockwork: how often each AICrownVClock change acted)
		var c = a.get("coach")
		if c != null:
			for k in ["labs_first_n", "labs_first_held_t", "screen_trained", "guns_early_n"]:
				d[k] = c.get(k)
			d["bo_hall_moved"] = c.get("bo_hall_moved")
		var l = a.get("ln")
		if l != null:
			for k in ["forms", "def_lines", "falls", "steps", "deploys", "lost_sight", "approaches"]:
				d["line_" + k] = l.get(k)
		var s = a.get("sc")
		if s != null:
			for k in ["sent", "lost", "picket_lost", "sightings", "flank_hits", "pulled", "trained"]:
				d["sc_" + k] = s.get(k)
		var vb = a.get("vbr")
		if vb != null:
			# (crown-brood-army: the army floor tied to the Brood, the counter, the natural; AICrownVBrood parts 5-7)
			for k in ["floor_trained", "floor_held_t", "floor_built", "floor_looks", "line_short_t", "counters", "hold_waits", "held_t"]:
				if k in vb:
					d["vb_" + k] = vb.get(k)
		var hcx = a.get("ahc")
		if hcx != null:
			d["ahcr"] = hcx.summary()      # (ai-harass-crown: what its fixes did, scripts/ai_harass_crown.gd)
		var sk = a.get("stk")
		if sk != null:
			d["stack"] = sk.counters()     # (crown-build-stack: helpers sent, build times)
		var gn = a.get("gn")
		if gn != null:
			d["guns"] = gn.counters()      # (crown-guns-coach: its fights, guns set and firing at contact)
		for pr in a.get_property_list():
			if String(pr["name"]).begins_with("c1kb_"):
				d[pr["name"]] = a.get(pr["name"])      # (crown-1000-brood: its changes' counters)
		d.merge(preload("res://scripts/ai_wr1000_crown_brood.gd").counters(tm))      # (wr1000-crown-brood: its changes' counters)
		d.merge(preload("res://scripts/ai_crown_brood_fix.gd").counters(tm))      # (crown-brood-fix: its changes' counters)
		d.merge(preload("res://scripts/ai_crown_brood_late.gd").counters(tm))     # (crown-brood-late: its parts' counters)
		d.merge(preload("res://scripts/ai_crown_micro.gd").counters(tm))          # (crown-micro: its parts' counters)
		d.merge(AICrownWaveGuns.counters(tm))     # (crown-wave-guns: waits, falls back to the guns, lone guns sent back)
		var sg = a.get("siege")
		if sg != null:
			d["siege_pushes"] = sg.get("pushes")       # (crown-1000-brood: every siege push, what it killed, lost and broke)
		var vb2 = a.get("vbr")
		if vb2 != null:
			for pr in vb2.get_property_list():
				if String(pr["name"]).begins_with("c1kb_"):
					d["vb_" + String(pr["name"])] = vb2.get(pr["name"])
		# (crown-rule-cleanup: every coaching rule's acts, AICrownRules; the mirror's press, the defence's musters, riders' blows)
		if a.has_meta("rules"):
			d["rules"] = a.get_meta("rules")
		var mcx = a.get("mc")
		if mcx != null:
			d["millcrew"] = mcx.report()        # (crown-mill-crew: seconds on, hands sent, times switched on)
		var cmx = a.get("cm")
		if cmx != null:
			d["cmc_press_n"] = cmx.get("press_n")
		var dfx = a.get("dfn")
		if dfx != null:
			d["df_musters"] = dfx.get("musters")
		for k in ["cav_blows", "cav_charged"]:
			d[k] = int(g.stats[tm].get(k, 0))
		o[str(tm)] = d
	return o


func _ai(tm: int) -> AI:
	for a in g.ais:
		if a.team == tm:
			return a
	return null


func _army_units(tm: int) -> Array:
	var o: Array = []
	for u in g.army(tm):
		if u.dead or u.off_field or u.is_worker() or not u.has_attack():
			continue
		if u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
			continue
		o.append(u)
	return o


func _army_value(tm: int) -> int:
	var v := 0
	for u in g.army(tm):
		if not u._k_nb or not (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
			v += Game.unit_value(u)
	return v


func _halls(tm: int) -> int:
	if g.faction_of(tm) != "brood":
		return g.halls_of(tm).size()
	var q := BroodNew.queen(g, tm)
	return (1 + BroodNew.expansions(g, q).size()) if q else 0


func _alive(tm: int) -> bool:
	return not g.eliminated[tm]


func _side(tm: int) -> Dictionary:
	var a := _ai(tm)
	var st: Dictionary = g.stats[tm]
	var maws := 0
	if g.faction_of(tm) == "brood":
		for u in g.units:
			if u.team == tm and u.kind == BroodNew.MAW and not u.dead and BroodNew.rooted(u):
				maws += 1
	return {"t": int(round(g.clock)), "p": tm, "plan": a.strategy if a else "?", "income": int(st["gold"]),
		"spent": int(st["spent"]), "bank": int(g.players[tm]["gold"]), "workers": g.workers(tm).size(),
		"army": _army_value(tm), "halls": _halls(tm), "supply": g.supply_used(tm), "cap": int(g.players[tm]["cap"]),
		"lost": int(st["lost"]), "bld_lost": int(st["bld_lost"]), "trained": int(st["trained"]), "maws": maws,
		"res2": int(st.get("res2_in", 0.0)), "out": not _alive(tm), "gw_cogs": _gw_sum(tm),
		"idle_w": g.workers(tm).filter(func(w: Unit) -> bool: return w.order == "idle").size(),
		"idle_w_avg": snappedf(float(_idle_w[tm][0]) / maxf(1.0, float(_idle_w[tm][1])), 0.1),
		"push": _push_phase(tm), "crown": _crown_econ(tm, a), "drink": _drinkers(tm), "home": _home_share(tm),
		"kinds": _kinds(tm), "sb": (g.stats[tm].get("spent_by", {}) as Dictionary).duplicate()}


## (brood-v-clockwork-army, a measure) the side's army by kind now: kind -> count (no workers, no rooted Brood creatures)
func _kinds(tm: int) -> Dictionary:
	var out := {}
	for u in g.army(tm):
		if u.dead or u.is_worker() or (u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u))):
			continue
		out[u.kind] = int(out.get(u.kind, 0)) + 1
	return out


## (ground-nocap-study, kept as a measure) the side's Farms / Cog Presses: [live built, spent, going up, the most by one hall]
func _drinkers(tm: int) -> Array:
	var k := "farm" if g.faction_of(tm) == "crown" else ("cog_press" if g.faction_of(tm) == "clockwork" else "")
	if k == "":
		return []
	var live := 0
	var spent := 0
	var going := 0
	var per := {}
	for b in g.buildings:
		if b.team != tm or b.dead or b.kind != k:
			continue
		if not b.built:
			going += 1
		elif b.barren():
			spent += 1
			continue
		else:
			live += 1
		var h = g.nearest_hall(b.center(), tm)
		if h:
			per[h] = int(per.get(h, 0)) + 1
	var most := 0
	for h in per:
		most = maxi(most, int(per[h]))
	return [live, spent, going, most]


## (ground-nocap-study, the TURTLE measure) the share of the side's army value standing within 24 tiles of one of its own
## halls (the Brood: its Mother); -1 with no army
func _home_share(tm: int) -> float:
	var homes: Array = []
	if g.faction_of(tm) == "brood":
		var q := BroodNew.queen(g, tm)
		if q:
			homes.append(q.position)
	else:
		for h in g.halls_of(tm, false):
			homes.append(h.center())
	var tot := 0
	var at := 0
	for u in g.army(tm):
		if u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
			continue
		var v := Game.unit_value(u)
		tot += v
		for p in homes:
			if u.position.distance_to(p) <= 24.0 * Defs.TILE:
				at += v
				break
	return snappedf(float(at) / float(tot), 0.01) if tot > 0 else -1.0


## (econ-coach-crown) every 5 s, when built Farms have 2+ free posts and a built hall trains nothing: why (the gold under a
## labourer's price, the army share's hold, the build order, or another hold); counted per minute in "crown"."why"
var _why := {}


func _crown_why(tm: int) -> void:
	var a = _ai(tm)
	if a == null:
		return
	var free := 0
	for b in g.buildings:
		if b.team == tm and not b.dead and b.built and b.kind == "farm" and b.soil_left() > 0.0:
			free += maxi(0, b.crew_max() - b.crew.size())
	var idle_hall := false
	for h in g.halls_of(tm):
		if h.built and h.queue.is_empty():
			idle_hall = true
	var w: Dictionary = _why.get(tm, {})
	w["looks"] = int(w.get("looks", 0)) + 1
	if free < 2 or not idle_hall:
		_why[tm] = w
		return
	var k := "hold"
	if a.has_method("bo_owns") and a.bo_owns():
		k = "bo"
	elif int(g.players[tm]["gold"]) < 50:
		k = "gold"
	elif a.has_method("_army_due") and a._army_due():
		k = "army_due"
	w[k] = int(w.get(k, 0)) + 1
	_why[tm] = w


## (econ-coach-crown) the Crown's economy in detail: built Farms on live soil and spent ones, Mills, the posts they offer,
## the labourers on Farms and Mills, the computer's labourer cap and the seconds its labourers waited for the army
func _crown_econ(tm: int, a) -> Dictionary:
	if g.faction_of(tm) != "crown":
		return {}
	var d := {"farms": 0, "farms_spent": 0, "mills": 0, "posts": 0, "on_farms": 0, "on_mills": 0}
	for b in g.buildings:
		if b.team != tm or b.dead or not b.built:
			continue
		if b.kind == "farm":
			if b.soil_left() <= 0.0:
				d["farms_spent"] += 1
				continue
			d["farms"] += 1
			d["posts"] += b.crew_max()
			d["on_farms"] += b.working_crew()
		elif b.kind == "powder_mill":
			d["mills"] += 1
			d["posts"] += b.crew_max()
			d["on_mills"] += b.working_crew()
	var others := {}
	for w in g.workers(tm):
		var site = w.home_mine
		if w.order == "gather" and site is Building and ((site as Building).kind == "farm" or (site as Building).kind == "powder_mill"):
			continue
		var k := String(w.order)
		if a != null and a._fled.has(w):
			k = "fled"
		elif a != null and a.scout != null and a.scout.is_scout(w):
			k = "scout"
		elif k == "gather" and site is Building:
			k = "gather_" + (site as Building).kind
		others[k] = int(others.get(k, 0)) + 1
	d["others"] = others
	d["why"] = _why.get(tm, {})
	_why[tm] = {}
	if a != null and a.has_method("owner_lab_cap"):
		d["lab_cap"] = a.owner_lab_cap()
		d["lag_s"] = int(a.lag_time)
		d["farms_pulled"] = int(a.get("farms_pulled") if a.get("farms_pulled") != null else 0)
	# (crown-powder-study, a measure) the powder bank now, the saltpetre left in the halls, the musket men with shots and
	# without (bayonet only), what the study's options made (Nitre Beds, BUY POWDER: CrownPowder.made)
	d["powder"] = int(float(g.players[tm]["res2"]))
	var salt := 0.0
	for h in g.halls_of(tm):
		salt += h.lode
	d["salt"] = int(salt)
	var armed := 0
	var dry := 0
	for u in g.units:
		if u.team != tm or u.dead or u._pmax <= 0.0:
			continue
		if not (String(u.kind).begins_with("musketeer") or String(u.kind).begins_with("dragoon")):
			continue
		if u.powder >= 1.0:
			armed += 1
		else:
			dry += 1
	d["musk_armed"] = armed
	d["musk_dry"] = dry
	d["opt_made"] = CrownPowder.made_of(g, tm)
	return d


## (clockwork-ai-v2) cogs the side's Great Winders have swept so far
func _gw_sum(tm: int) -> int:
	var s := 0
	for v in (_gw_cogs[tm] as Dictionary).values():
		s += int(v)
	return s


## (clockwork-ai-v2) the Clockwork computer's push phase ("" at home)
func _push_phase(tm: int) -> String:
	var a := _ai(tm)
	if a == null or not ("push" in a) or a.push == null:
		return ""
	return String(a.push.phase)


## base points: its buildings, and for the Brood its Queen and rooted creatures
func _base_points(tm: int) -> Array:
	var pts: Array = []
	for b in g.buildings:
		if b.team == tm and not b.dead:
			pts.append(b.center())
	if g.faction_of(tm) == "brood":
		for u in g.units:
			if u.team == tm and not u.dead and u._k_nb and (u.kind == BroodNew.QUEEN or BroodNew.rooted(u)):
				pts.append(u.position)
	return pts


func _enemy_value_in_base(tm: int) -> int:
	var pts := _base_points(tm)
	var v := 0
	for e in g.enemies_of(tm):
		for u in _army_units(e):
			for p in pts:
				if (p as Vector2).distance_to(u.position) < 500.0:
					v += Game.unit_value(u)
					break
	return v


func _stall(tm: int, key: String, on: bool, note: String, min_len: float) -> void:
	var open: Dictionary = _stall_open[tm]
	if on and not open.has(key):
		open[key] = [g.clock, note]
	elif not on and open.has(key):
		var s: Array = open[key]
		open.erase(key)
		if g.clock - float(s[0]) >= min_len:
			events.append({"t": int(s[0]), "p": tm, "ev": "stall", "kind": key, "len": int(g.clock - float(s[0])), "note": s[1]})


func _every5() -> void:
	for u in g.units:
		if u.kind == Defs.GREAT_WINDER_KIND and u.team >= 0 and u.team < n:
			_gw_cogs[u.team][u.get_instance_id()] = int(u.get_meta("gw_cogs", 0))
	for tm in n:
		if not _alive(tm):
			continue
		if g.clock > 240.0:
			_idle_w[tm][0] += g.workers(tm).filter(func(w: Unit) -> bool: return w.order == "idle").size()
			_idle_w[tm][1] += 1
		if g.faction_of(tm) == "crown":
			_crown_why(tm)
		AIFloat.count_add(_float[tm], g, tm, 5.0)      # (ai-float-posts: seconds with the bank over each level)
		# halls lost (Crown / Clockwork halls; the Brood: its Queen and expansion count)
		var seen: Dictionary = _halls_seen[tm]
		var now := {}
		if g.faction_of(tm) != "brood":
			for h in g.halls_of(tm, false):
				now[h.get_instance_id()] = true
				if seen.has(h.get_instance_id()) and h.built:
					seen[h.get_instance_id()][2] = true
				if not seen.has(h.get_instance_id()):
					seen[h.get_instance_id()] = [String(h.kind), str(Vector2i(h.center() / Defs.TILE)), bool(h.built if "built" in h else true)]
			for id in seen.keys():
				if not now.has(id):
					var inst = instance_from_id(id)
					var died: bool = inst == null or (inst is Entity and inst.dead)
					events.append({"t": int(g.clock), "p": tm, "ev": "hall_lost" if died else "hall_gone", "kind": seen[id][0], "at": seen[id][1], "built": seen[id][2]})
					seen.erase(id)
		else:
			var c := _halls(tm)
			if _brood_exp[tm] >= 0 and c < _brood_exp[tm]:
				events.append({"t": int(g.clock), "p": tm, "ev": "brood_ground_lost", "from": _brood_exp[tm], "to": c})
			_brood_exp[tm] = c
			_log_roots(tm)
		# money and no spending; no production
		var st: Dictionary = g.stats[tm]
		var sp := int(st["spent"])
		if sp != int(_spent_last[tm][0]):
			_spent_last[tm] = [sp, g.clock]
		var bank := int(g.players[tm]["gold"])
		_stall(tm, "bank_unspent", g.clock - float(_spent_last[tm][1]) >= 60.0 and bank >= 400, "bank %d" % bank, 60.0)
		var tr := int(st["trained"])
		if tr != int(_trained_last[tm][0]):
			_trained_last[tm] = [tr, g.clock]
		var capped: bool = g.supply_used(tm) >= int(g.players[tm]["cap"]) - 1
		_stall(tm, "no_units", g.clock > 150.0 and g.clock - float(_trained_last[tm][1]) >= 90.0 and not capped, "bank %d supply %d/%d" % [bank, g.supply_used(tm), int(g.players[tm]["cap"])], 90.0)
		# first attack
		var a := _ai(tm)
		if a and a._attacking and _att[tm].is_empty():
			var foes := g.enemies_of(tm)
			var fv := 0
			var fl := 0
			var fb := 0
			for e in foes:
				fv += _army_value(e)
				fl += int(g.stats[e]["lost"])
				fb += int(g.stats[e]["bld_lost"])
			_att[tm] = {"t": int(g.clock), "army": _army_value(tm), "foe_army": fv, "lost0": int(st["lost"]), "foe_lost0": fl, "foe_bld0": fb, "done": false}
		elif not _att[tm].is_empty() and not _att[tm]["done"] and g.clock >= float(_att[tm]["t"]) + 90.0:
			var r: Dictionary = _att[tm]
			r["done"] = true
			var fl2 := 0
			var fb2 := 0
			var fv2 := 0
			for e in g.enemies_of(tm) if not g.enemies_of(tm).is_empty() else []:
				fl2 += int(g.stats[e]["lost"])
				fb2 += int(g.stats[e]["bld_lost"])
				fv2 += _army_value(e)
			r["army90"] = _army_value(tm)
			r["foe_army90"] = fv2
			r["lost"] = int(st["lost"]) - int(r["lost0"])
			r["foe_lost"] = fl2 - int(r["foe_lost0"])
			r["foe_bld"] = fb2 - int(r["foe_bld0"])
			events.append({"t": int(r["t"]), "p": tm, "ev": "first_attack", "army": r["army"], "foe_army": r["foe_army"],
				"army90": r["army90"], "foe_army90": fv2, "lost": r["lost"], "foe_lost": r["foe_lost"], "foe_bld": r["foe_bld"]})


func _every10() -> void:
	for tm in n:
		if not _alive(tm):
			continue
		# army standing still while the enemy is in its base
		var snap := {}
		var engaged := 0
		var au := _army_units(tm)
		for u in au:
			snap[u.get_instance_id()] = u.position
			if u.target != null and is_instance_valid(u.target) and not u.target.dead:
				engaged += 1
		var snaps: Array = _army_snaps[tm]
		snaps.append(snap)
		if snaps.size() > 7:
			snaps.pop_front()
		var ev := _enemy_value_in_base(tm)
		var still := false
		if snaps.size() == 7 and au.size() >= 4 and _army_value(tm) >= 300:
			var old: Dictionary = snaps[0]
			var ds: Array = []
			for id in snap:
				if old.has(id):
					ds.append((snap[id] as Vector2).distance_to(old[id]))
			if ds.size() >= 4:
				ds.sort()
				still = float(ds[ds.size() / 2]) < 40.0
		_arrival(tm, ev)
		_stall(tm, "army_idle_enemy_in_base", ev >= 300 and still and engaged * 4 < au.size(),
			"enemy %d in base, army %d (%d units) still" % [ev, _army_value(tm), au.size()], 60.0)
	# units stuck on a move order (moved under 8 px in 30 s with the same order point)
	for u in g.units:
		if u.dead or u.team < 0 or u.off_field:
			continue
		var id: int = u.get_instance_id()
		if u.order != "move" and u.order != "amove":
			_unit_last.erase(id)
			continue
		if u.target != null and is_instance_valid(u.target) and not u.target.dead:
			_unit_last.erase(id)
			continue
		var l = _unit_last.get(id)
		if l == null or (l[1] as Vector2).distance_to(u.order_point) > 4.0 or (l[0] as Vector2).distance_to(u.position) > 8.0:
			_unit_last[id] = [u.position, u.order_point, g.clock]
			continue
		if u.position.distance_to(u.order_point) < 48.0:
			continue
		if g.clock - float(l[2]) >= 30.0 and not _stuck_seen.has(id):
			_stuck_seen[id] = true
			events.append({"t": int(l[2]), "p": u.team, "ev": "stuck", "kind": String(u.kind), "order": u.order,
				"at": str(Vector2i(u.position / Defs.TILE)), "goal": str(Vector2i(u.order_point / Defs.TILE)), "dbg": _stuck_dbg(u)})


## (crown-ai-v2) what a stuck unit stands in: its path and the ground round it, 11 x 11 cells (. free, # terrain,
## B building, G gate (g: an enemy's), W wall, f field, u another unit of its side, * the unit; a gate or wall of its own
## side in capitals), 21 x 21 cells.
func _stuck_dbg(u: Unit) -> Dictionary:
	var c := Vector2i(u.position / Defs.TILE)
	var rows: Array = []
	var mine := {}
	for o in g.units_near(u.position, 11.0 * Defs.TILE):
		if o.team == u.team and not o.dead:
			mine[Vector2i(o.position / Defs.TILE)] = true
	for dy in range(-10, 11):
		var r := ""
		for dx in range(-10, 11):
			var q := c + Vector2i(dx, dy)
			if not g.in_map(q):
				r += " "
				continue
			if dx == 0 and dy == 0:
				r += "*"
				continue
			var s: int = g.solid[g.idx(q)]
			if s == 0 and mine.has(q):
				r += "u"
				continue
			match s:
				0: r += "."
				1: r += "#"
				2: r += "B"
				3: r += "G" if g._own_gate_at(u.team, q) != null else "g"
				4: r += "W" if g._own_wall_at(u.team, q) != null else "w"
				5: r += "f"
				_: r += "?"
		rows.append(r)
	var pend := ""
	if u.path.size() > 0:
		pend = str(Vector2i(u.path[u.path.size() - 1] / Defs.TILE))
	return {"path": u.path.size(), "path_i": u.path_i, "pending": u.path_pending, "path_end": pend,
		"passable": g.passable(c, u.team), "grid": rows}


## THE FIRST ARRIVAL of an enemy army in a player's base (whatever the attacker's computer calls it: the Clockwork's
## push never marks itself attacking): when, how big, and 90 s later what each side lost (units; the victim's buildings).
func _lost_units(ts: Array) -> int:
	var k := 0
	for e in ts:
		k += int(g.stats[e]["lost"])
	return k


func _arrival(tm: int, ev: int) -> void:
	var r: Dictionary = _arr[tm]
	var foes := g.enemies_of(tm)
	if r.is_empty() and ev >= 300:
		var fv := 0
		for e in foes:
			fv += _army_value(e)
		r.merge({"t": int(g.clock), "value": ev, "foe_army": fv, "own_army": _army_value(tm), "v_lost0": int(g.stats[tm]["lost"]),
			"v_bld0": int(g.stats[tm]["bld_lost"]), "a_lost0": _lost_units(foes), "done": false})
	elif not r.is_empty() and not r["done"] and g.clock >= float(r["t"]) + 90.0:
		r["done"] = true
		events.append({"t": int(r["t"]), "p": tm, "ev": "first_arrival", "value": r["value"], "foe_army": r["foe_army"],
			"own_army": r["own_army"], "own_lost": int(g.stats[tm]["lost"]) - int(r["v_lost0"]), "own_bld": int(g.stats[tm]["bld_lost"]) - int(r["v_bld0"]),
			"foe_lost": _lost_units(foes) - int(r["a_lost0"]), "own_army90": _army_value(tm), "foe_army90": foes.reduce(func(acc, e): return acc + _army_value(e), 0)})


## How many riders each player had in the saddle at some time (sampled every 5 s).
func _riders_count() -> Array:
	var c: Array = []
	c.resize(n)
	c.fill(0)
	for id in _riders_seen:
		c[int(_riders_seen[id])] += 1
	return c


func _finish() -> void:
	for tm in n:
		var open: Dictionary = _stall_open[tm]
		for key in open.keys():
			_stall(tm, key, false, "", 60.0 if key != "no_units" else 90.0)
		if not _att[tm].is_empty() and not _att[tm]["done"]:
			events.append({"t": int(_att[tm]["t"]), "p": tm, "ev": "first_attack", "army": _att[tm]["army"], "foe_army": _att[tm]["foe_army"], "unfinished": true})
	var f := FileAccess.open(out.path_join("log.txt"), FileAccess.WRITE)
	var story := FileAccess.open(out.path_join("story.txt"), FileAccess.WRITE)
	if g.mlog:
		for l in g.mlog.lines:
			f.store_line(str(l))
			var line := str(l)
			for tm in n:
				var who: String = g.mlog.who(tm)
				var i := line.find(who)
				if i < 0 or i > 12:
					continue
				var rest := line.substr(i + who.length())
				rest = rest.strip_edges(true, false) if not rest.begins_with("'s ") else rest
				var m := AIStoryLines.match_line(rest)
				if not m.is_empty() and String(m["template"]) != "" and int(m["prio"]) >= 2:
					var args: Array = ["P%d %s" % [tm + 1, g.faction_of(tm).capitalize()]] + (m["args"] as Array)
					var tpl := String(m["template"])
					story.store_line("%s %s" % [line.substr(0, 7), tpl % args if tpl.count("%s") == args.size() else tpl])
	f.close()
	story.close()
	var endl: Array = []
	for tm in n:
		endl.append(_side(tm))
	var reads: Array = []
	for tm in n:
		var a := _ai(tm)
		if a == null:
			continue
		var rd: Array = []
		if a.scout != null:
			rd = a.scout.reads
		elif "reads" in a:
			rd = a.reads
		for x in rd:
			reads.append({"p": tm, "t": int(float(x[0])), "read": AIRead.word(String(x[1])), "why": String(x[2])})
		if a.opt != null:
			for p in a.opt.picks:
				reads.append({"p": tm, "t": int(float(p[0])), "pick": "%s %s -> %s (%s)" % [String(p[1]), String(p[2]), String(p[3]), String(p[4])]})
	var scouting := {}          # (scout-deny) per player: its scouts' trips and what its scout-deny did
	for tm in n:
		var a := _ai(tm)
		if a == null:
			continue
		var e := {}
		if a.scout != null:
			e["trips"] = a.scout.trip_log.map(func(x) -> Array: return [int(float(x[0])), String(x[1]), int(x[2]), bool(x[3]), AIRead.word(String(x[4])), int(float(x[5])) if x.size() > 5 else -1])
		elif "scout_log" in a:
			e["trips"] = a.scout_log.duplicate()
		if a.sd != null:
			e["deny"] = a.sd.report()
		if a.get("smid_part") != null:
			e["mid"] = a.smid_part.report()      # (ai-scouting: looks, watchers, the gate's calls, the reckoning)
		if "bp" in a and a.bp != null:
			e["punish"] = a.bp.report()          # (brood-punish: the hunts of small groups on its ground)
		if "rb" in a and a.rb != null:
			e["rampblock"] = a.rb.report()       # (brood-ramp-block: its gate on the main's ramp)
		if a.get("wdf") != null:
			e["worker_def"] = a.wdf.report()     # (ai-worker-defence: the hands' fights at a lone biter, the soldiers sent)
		scouting[str(tm)] = e
	var res := {"map": map, "seed": seed_, "scouting": scouting, "version": ProjectSettings.get_setting("application/config/version", ""),
		"crown_ai": _crown_counters(),
		"cwrw": _cwrw_counters(),
		"cw_micro": {"0": AICwMicro.counters(0), "1": AICwMicro.counters(1)},      # (clockwork-micro: its parts' counters, a team each)
		"wcc": _wcc_counters(),     # (wr1000-crown-clockwork: how often each AIWccr change acted, a side each)
		"brood_linger": _linger_counters(),
		"brood_micro": AIBroodMicro.counts.duplicate(true),
		"brood_spells": BroodSpells.counts.duplicate(true),
		"brood_devour": BroodSpells.devoured.duplicate(true),      # (brood-devour: bodies eaten, health won, prey eaten)      # (brood-casters: casts, a side each)      # (brood-micro: its parts' counters, a side each)
		"bench": _bench_report(),
		"float": _float,                                  # (ai-float-posts: the float counter, a side each)
		"posts": range(n).map(func(tm: int) -> Dictionary: return AIPosts.report(_ai(tm))),      # (ai-float-posts: post changes)
		"float_ai": range(n).map(func(tm: int) -> Dictionary: return AIFloat.report(_ai(tm))),   # (ai-float-posts: what the spend rule did)
		"afb": afb.report() if afb != null else {},
		"cff": cff.report() if cff != null else {},
		"cwg": cwg.report() if cwg != null else {},
		"gunhunt": _gunhunt(),
		"strays": sw.report() if sw != null else {},
		"darts": (g.get_meta("darts") as Dictionary).duplicate(true) if g.has_meta("darts") else {},      # (cw-dart: SwiftDart.count, a side each)
		"units_mgr": _units_mgr(),
		"slots": slots, "end": int(round(g.clock)), "over": g.over,
		"winner": g.winner if g.over else -1, "winner_side": (g.sides[g.winner] if g.over and g.winner >= 0 else -1),
		"minutes": minutes, "final": endl, "events": events, "reads": reads, "riders_seen": _riders_count(), "tech_at": _tech_at,
		"deaths": g.death_log if g.death_log != null else [],
		"starts": g.starts.map(func(c: Vector2i) -> Array: return [c.x, c.y]),      # (brood-spot-study: each player's start cell)
		"start_flip": g.start_flip.map(func(f: Vector2i) -> Array: return [f.x, f.y])}
	var r := FileAccess.open(out.path_join("result.json"), FileAccess.WRITE)
	r.store_string(JSON.stringify(res))
	r.close()
	print("done ", out)


## (ai-strays) each computer's unit manager: how often it sent units home, ended jobs, answered intruders
func _units_mgr() -> Dictionary:
	var out := {}
	for a in g.ais:
		if a.units_mgr != null:
			out[str(a.team)] = a.units_mgr.report()
	return out


## (brood-mother-uproot) each Brood side's Mother and Rootmaws: times she got up with a swamp, Rootmaws that lost their
## swamp, Rootmaw-seconds waiting on her lingering swamp, Rootmaws that rooted back by themselves
func _linger_counters() -> Dictionary:
	var out := {}
	for tm in n:
		if g.faction_of(tm) != "brood":
			continue
		var st: Dictionary = g.stats[tm]
		out[str(tm)] = {"up": int(st.get("nb_up_n", 0)), "lost": int(st.get("maw_lost_swamp", 0)),
			"wait_s": int(st.get("maw_wait_s", 0.0)), "auto": int(st.get("maw_autoroot", 0))}
	return out


## (ai-opponent-review) each benchmark player's looks: how many at home and at its army, how many it forgot workers / soldiers
func _bench_report() -> Dictionary:
	var out := {}
	for tm in n:
		var a := _ai(tm)
		if a != null and a.bench != null:
			out[str(tm)] = a.bench.summary()
	return out


## (brood-spot-study, docs/brood_spot_study.md) every Rootmaw and Mound Turtle the first time it is seen rooted: an event
## {"ev": "root", "kind", "at" (cell), "canon" (the cell turned onto the top-left start's side by the map's mirror, so both
## spots read alike), "steps" (from its own start, cells)}
func _log_roots(tm: int) -> void:
	for u: Unit in g.units:
		if u.team != tm or u.dead or (u.kind != BroodNew.MAW and u.kind != BroodNew.TURTLE):
			continue
		var id: int = u.get_instance_id()
		if _roots_seen.has(id) or not BroodNew.rooted(u):
			continue
		_roots_seen[id] = true
		var c := Vector2i(u.position / Defs.TILE)
		var f: Vector2i = g.start_flip[tm] if g.start_flip.size() > tm else Vector2i.ZERO
		var cc := Vector2i(Game.W - 1 - c.x if f.x == 1 else c.x, Game.H - 1 - c.y if f.y == 1 else c.y)
		var home := Vector2(g.starts[tm]) + Vector2(2.5, 2.0)
		events.append({"t": int(g.clock), "p": tm, "ev": "root", "kind": String(u.kind), "at": [c.x, c.y], "canon": [cc.x, cc.y],
			"d": snappedf(Vector2(c).distance_to(home), 0.1)})


## (crown-wave-guns) every computer's hunts of lone enemy guns (scripts/ai_gun_hunt.gd), by team.
func _gunhunt() -> Dictionary:
	var out := {}
	if g == null:
		return out
	for a in g.ais:
		var h = a.get("_gun_hunt")
		if h != null:
			out[str(a.team)] = h.n.duplicate()
	return out
