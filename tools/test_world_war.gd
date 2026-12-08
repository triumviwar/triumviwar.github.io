extends SceneTree
## THE WORLD WAR mode (docs/world_war_mode.md): the map's data is sound, a war is set up as the rules say, computers'
## turns run with auto-resolve to a winner, a saved war loads the same (and goes on the same), the cold and the rust,
## upkeep and risings, A WAY OUT (CALL IT OFF, RETREAT, NO WAY OUT, the computers' use; docs/ww_call_off.md), a fought battle starts with exactly the armies on the world map and carries its survivors back,
## the menu's WORLD WAR page and START THE WAR, and every text has pt and es.
##   godot --headless --script res://tools/test_world_war.gd
## Prints CHECK lines, then "world war: N failures"; exit code 1 on a failure. (Its wars are removed again.)
var main
var fails := 0


func check(name: String, ok: bool, detail: Variant = "") -> void:
	print("CHECK %-72s %s %s" % [name, "ok" if ok else "FAIL", str(detail)])
	if not ok:
		fails += 1


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	Settings.load_all()
	Settings.device = "pc"
	Settings.apply()
	Loc.set_lang("en")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _war(players := {"crown": "normal", "clockwork": "normal", "brood": "normal"}, extra := {}) -> WWWar:
	var s := {"players": players, "seed": 77, "name": "test_war"}
	s.merge(extra, true)
	return WWWar.make(s)


func _run() -> void:
	await process_frame
	_data()
	await _painted()
	_setup()
	_turns()
	_save_load()
	_climate()
	_upkeep_unrest()
	_tuning()
	_battle_rules()
	_way_out()
	await _way_out_page()
	await _fight_it()
	await _menu()
	_settlements()
	_leaders()
	_cw_chain()
	_rts_icons()
	await _settlements_page()
	_texts()
	WWWar.delete_war("test_war")
	WWWar.delete_war("test_war2")
	print("world war: %d failures" % fails)
	quit(1 if fails > 0 else 0)


## THE REGIONS ON THE PAINTING (docs/ww_fit.md): on every side's painted sheet each region has a shape that can be
## filled and its town inside it; on the King's sheet (its land is told from its sea by colour) every town stands on
## painted land, and the regions cover land, not sea; the map uses the fitted shapes.
func _painted() -> void:
	for f in WWMap.SKIN_OF:
		var pre: String = WWMap.SKIN_OF[f]
		var fit := WWMap.sheet_fit(pre)
		check("sheet '%s': fitted regions for every region" % pre, fit.get("regions", {}).size() == WWRules.region_list().size(), fit.get("regions", {}).size())
		if fit.is_empty():
			continue
		var img: Image = (load("res://campaign/warmap_art/painted_%sworld.jpg" % pre) as Texture2D).get_image()
		var bad_tri := []
		var town_out := []
		var on_sea := []
		var sea_px := 0
		var all_px := 0
		for rid in fit["regions"]:
			var rg: Dictionary = fit["regions"][rid]
			var at := Vector2(float(rg["at"][0]), float(rg["at"][1]))
			var inside := false
			for flat in rg["shape"]:
				var pts := PackedVector2Array()
				for i in range(0, flat.size() - 1, 2):
					pts.append(Vector2(flat[i], flat[i + 1]))
				if Geometry2D.triangulate_polygon(pts).is_empty():
					bad_tri.append(rid)
				if Geometry2D.is_point_in_polygon(at, pts):
					inside = true
				if pre == "":
					# a sample of the region's pixels: how much of it is painted sea
					var bx := Rect2(pts[0], Vector2.ZERO)
					for q in pts:
						bx = bx.expand(q)
					for y in range(int(bx.position.y), int(bx.end.y) + 1, 2):
						for x in range(int(bx.position.x), int(bx.end.x) + 1, 2):
							if Geometry2D.is_point_in_polygon(Vector2(x, y), pts):
								all_px += 1
								if not _king_land(img, Vector2(x, y), 0):
									sea_px += 1
			if not inside:
				town_out.append(rid)
			if pre == "" and not _king_land(img, at, 3):
				on_sea.append(rid)
		check("sheet '%s': every region's parts can be filled" % pre, bad_tri.is_empty(), bad_tri)
		check("sheet '%s': every town inside its region" % pre, town_out.is_empty(), town_out)
		if pre == "":
			check("the King's sheet: every town on painted land (3 px)", on_sea.is_empty(), on_sea)
			check("the King's sheet: the regions lie on painted land (under 4% sea)", all_px > 0 and sea_px * 100 < all_px * 4, "%d of %d" % [sea_px, all_px])
	# the map uses them: Rome where the fit put it, on the King's sheet
	var m := WWMap.new()
	m.war = _war()
	m.size = Vector2(1280, 720)
	root.add_child(m)
	m.set_skin_for("crown")
	var r: Array = WWMap.sheet_fit("")["regions"]["rome"]["at"]
	check("the map's Rome is the fitted Rome", m.skin == "" and m.town_screen("rome").distance_to(m.to_screen(Vector2(r[0], r[1]))) < 0.5, m._regions["rome"]["at"])
	check("the map's to_map follows the fit near Rome (within 6 px)", m.to_map(12.5, 41.9).distance_to(Vector2(r[0], r[1])) < 6.0, m.to_map(12.5, 41.9))
	m.queue_free()
	await process_frame


## The King's painted land: green or ochre (saturated, warm), the sea pale grey-blue; true if any pixel within `tol` is land.
func _king_land(img: Image, at: Vector2, tol: int) -> bool:
	for dy in range(-tol, tol + 1):
		for dx in range(-tol, tol + 1):
			var x := int(at.x) + dx
			var y := int(at.y) + dy
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var c := img.get_pixel(x, y)
			if c.s > 0.29 and (c.h < 0.42 or c.h > 0.95):
				return true
	return false


func _data() -> void:
	var rs := WWRules.region_list()
	check("40-60 regions", rs.size() >= 40 and rs.size() <= 60, rs.size())
	var bad: Array = []
	var biomes := ["temperate", "cold", "wet", "jungle", "desert"]
	for r in rs:
		var id := String(r["id"])
		if not biomes.has(String(r["biome"])) or (r["shape"] as Array).is_empty() or WWRules.neighbours(id).is_empty():
			bad.append(id)
		for n in r["land"]:
			if not WWRules.land_nb(String(n)).has(id):
				bad.append(id + "-" + String(n))
		for n in r["sea"]:
			if not WWRules.sea_nb(String(n)).has(id) or not bool(r["port"]) or not bool(WWRules.region(String(n))["port"]):
				bad.append(id + "~" + String(n))
	check("every region: a biome, a shape, neighbours both ways, lanes between ports", bad.is_empty(), bad)
	check("15 key regions, the capitals among them", WWRules.key_regions().size() == 15 and WWRules.CAPITAL.values().all(func(c) -> bool: return WWRules.is_key(c)), WWRules.key_regions())
	# every region can be reached from every capital
	var w := _war()
	var all := true
	for f in WWRules.FACTIONS:
		all = all and w.hops(f).size() == rs.size()
	check("every region reachable from every capital", all, "")
	var named := ["rome", "lisbon", "paris", "nuremberg", "vienna", "virginia", "new_spain", "amazon", "rio", "luanda", "goa", "manila", "nagasaki"]
	check("the places asked for are regions", named.all(func(n) -> bool: return not WWRules.region(n).is_empty()), "")


func _setup() -> void:
	var w := _war()
	var ok := true
	for f in WWRules.FACTIONS:
		ok = ok and w.owner(WWRules.CAPITAL[f]) == f and w.gold(f) >= 0
		for rid in WWRules.START[f] + WWRules.START_THIRD.get(f, []):
			ok = ok and w.owner(rid) == f
		ok = ok and w.armies_of(f).size() == 1 and String(w.armies_of(f)[0]["at"]) == WWRules.CAPITAL[f]
	check("each side holds its start and has its army at its capital", ok, "")
	var worth := {}
	for f in WWRules.FACTIONS:
		worth[f] = w.land_worth(f)
	# (stage 1b, rules version 5: in a three-side war the Crown, between the other two, also starts with Rio and Virginia)
	check("the starts are close in worth (7-12; the Crown up to 20 in a three-side war)", worth.keys().all(func(f) -> bool: return int(worth[f]) >= 7 and int(worth[f]) <= (20 if f == "crown" else 12)), worth)
	check("heroes with the Crown's and the Clockwork's armies, none with the Brood",
		w.heroes_with(String(w.armies_of("crown")[0]["id"])).size() == 3 and w.heroes_with(String(w.armies_of("clockwork")[0]["id"])) == ["hollweg"]
		and w.heroes_with(String(w.armies_of("brood")[0]["id"])).is_empty(), "")
	var w2 := _war({"crown": "you", "clockwork": "normal", "brood": "off"})
	check("a side left out: its lands free, no army", w2.owner("amazon") == "" and w2.armies_of("brood").is_empty() and w2.d["order"] == ["crown", "clockwork"], w2.d["order"])
	check("a war begins on the first side's turn with its report", w2.current() == "crown" and not (w2.d["report"] as Array).is_empty(), w2.d["report"])
	# move rules
	var a: Dictionary = w2.armies_of("crown")[0]
	var mv := w2.moves_for(String(a["id"]))
	check("an army may go to its land and sea neighbours", mv.size() == WWRules.neighbours("rome").size(), mv)
	check("a march to a region not next to it is refused", String(w2.move(String(a["id"]), "amazon")["kind"]) == "refused", "")
	var res := w2.move(String(a["id"]), "lisbon")
	check("a march into free land is a battle with its militia", ["fought", "battle"].has(String(res["kind"])) and bool(a["moved"]), res.get("kind"))
	check("one march a season", w2.moves_for(String(a["id"])).is_empty(), "")


func _turns() -> void:
	var w := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"seasons": 24})
	var guard := 0
	while String(w.d["winner"]) == "" and guard < 2000:
		WWAI.play_turn(w)
		w.end_turn()
		guard += 1
	check("computers' turns with auto-resolve run to a winner (by the last season, 24)", String(w.d["winner"]) != "" and int(w.d["season"]) <= 24, [w.d["winner"], w.d["season"]])
	var w2 := _war({"crown": "hard", "clockwork": "hard", "brood": "hard"}, {"win": "capitals", "seasons": 0})
	w2.d["factions"]["clockwork"]["out"] = true
	w2.d["factions"]["brood"]["out"] = true
	check("the last side left wins", w2.check_win() == "crown", w2.d["winner"])
	var w3 := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"win": "keys"})
	for rid in WWRules.key_regions().slice(0, 8):
		w3.d["regions"][rid]["owner"] = "brood"
	w3.d["regions"]["amazon"]["owner"] = "brood"
	check("8 key regions win a KEY REGIONS war", w3.check_win() == "brood", w3.d["winner"])
	# a capital taken: the side is out
	var w4 := _war()
	var cw: Dictionary = w4.armies_of("clockwork")[0]
	w4.d["armies"].erase(String(w4.armies_of("crown")[0]["id"]))
	cw["at"] = "milan"
	cw["units"] = {"clock_soldier": 70, "pendulum": 10}
	w4.d["turn"] = w4.d["order"].find("clockwork")
	cw["moved"] = false
	var r := w4.move(String(cw["id"]), "rome")
	check("taking a capital puts its side out of the war", not w4.alive("crown") and w4.owner("rome") == "clockwork" and w4.regions_of("crown").is_empty(), [r.get("text"), w4.alive("crown")])


func _save_load() -> void:
	var w := _war()
	for i in 7:
		WWAI.play_turn(w)
		w.end_turn()
	check("a war saves", w.save(), "")
	var l := WWWar.load_from(WWWar.path_of("test_war"))
	check("and loads", l != null, "")
	var a := _norm(w.d)
	var b := _norm(l.d)
	check("the loaded war is the same", a == b, [a.length(), b.length()])
	for i in 9:
		WWAI.play_turn(w)
		w.end_turn()
		WWAI.play_turn(l)
		l.end_turn()
	w.d.erase("saved")
	l.d.erase("saved")
	check("and goes on the same (the dice kept)", _norm(w.d) == _norm(l.d), [w.d["season"], l.d["season"]])
	check("saved wars are listed", WWWar.saved_wars().any(func(x) -> bool: return String(x["name"]) == "test_war"), "")


## (saved as JSON every number is read back as a float: compared as written)
func _norm(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)))


func _turn_of(w: WWWar, f: String) -> void:
	w.d["turn"] = (w.d["order"] as Array).find(f)


func _climate() -> void:
	var w := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 3})          # (the one-building rules)
	var br: Dictionary = w.armies_of("brood")[0]
	br["at"] = "patagonia"
	br["units"] = {"raptor": 100}
	w.d["season"] = 1
	_turn_of(w, "brood")
	w.begin_turn()
	check("the cold: a Brood army loses 30% a season", int(br["units"]["raptor"]) == 70, br["units"])
	w.d["season"] = 3
	w.begin_turn()
	check("in winter 45%", absi(int(br["units"]["raptor"]) - 38) <= 1, br["units"])
	# the Brood can't hold the cold
	br["units"] = {"raptor": 200, "brute": 10}
	br["at"] = "plata"
	br["moved"] = false
	w.d["regions"]["plata"]["owner"] = "brood"
	var res := w.move(String(br["id"]), "patagonia")
	check("a Brood win in the cold lays the land waste (free)", w.owner("patagonia") == "" and String(br["at"]) == "patagonia", res.get("text"))
	# rust
	var cw: Dictionary = w.armies_of("clockwork")[0]
	for h in w.heroes_with(String(cw["id"])):
		w.d["heroes"][h]["army"] = ""
	cw["at"] = "rhineland"
	cw["units"] = {"clock_soldier": 50}
	_turn_of(w, "clockwork")
	w.d["season"] = 1
	w.begin_turn()
	check("the wet: a Clockwork army rusts 10% a season", int(cw["units"]["clock_soldier"]) == 45, cw["units"])
	w.d["heroes"]["hollweg"]["army"] = String(cw["id"])
	w.begin_turn()
	check("Hollweg's army never rusts", int(cw["units"]["clock_soldier"]) == 45, cw["units"])
	cw["at"] = "saxony"
	w.begin_turn()
	check("no rust on temperate land", int(cw["units"]["clock_soldier"]) == 45, cw["units"])
	check("a Swamp makes the land wet", (func() -> bool:
		w.d["regions"]["minas"]["build"] = "swamp"
		return w.biome_now("minas") == "wet").call(), "")


## The tuning pass (docs/world_war_tune.md): sea lanes count double, supply lines, one side against another, the starts
## of a two-side war, an absent side's walled home, an old war plays on with the old numbers.
func _tuning() -> void:
	var w := _war()
	check("a sea lane counts as two steps from the capital", int(w.hops("crown")["lisbon"]) == 2 and int(w.hops("crown")["rio"]) == 4, [w.hops("crown")["lisbon"], w.hops("crown")["rio"]])
	check("supply lines: full near home, weaker far away", is_equal_approx(w.supply("crown", "milan"), 1.0) and w.supply("crown", "canton") < 1.0 and w.supply("crown", "canton") >= WWRules.SUPPLY_FLOOR, w.supply("crown", "canton"))
	var br: Dictionary = w.armies_of("brood")[0]
	var cr: Dictionary = w.armies_of("crown")[0]
	br["at"] = "rio"
	w.d["regions"]["rio"]["owner"] = "crown"
	cr["at"] = "rio"
	var b := {"att": String(br["id"]), "region": "rio", "att_f": "brood", "def_f": "crown", "defs": [String(cr["id"])]}
	var a1 := float(w.strengths(b)["att"])
	w.d["tune"]["VS.brood.crown"] = 1.0
	var a0 := float(w.strengths(b)["att"])
	var vs := float(WWRules.VS["brood"]["crown"])
	check("one side against another (VS): the Brood's creatures stronger against the Crown", vs > 1.0 and is_equal_approx(a1 / a0, vs), [a1, a0, vs])
	var two := _war({"crown": "normal", "clockwork": "off", "brood": "normal"})
	check("a two-side war: the Brood starts with more against the Crown; the Crown without its three-side lands",
		two.owner("mato_grosso") == "brood" and two.owner("minas") == "brood" and two.owner("lyon") == "" and two.owner("lisbon") == "", [two.regions_of("brood"), two.regions_of("crown")])
	check("an absent side's home is walled free land", int(two.d["regions"]["nuremberg"]["guard"]) > int(two.d["regions"]["vienna"]["guard"]) * 2, [two.d["regions"]["nuremberg"]["guard"], two.d["regions"]["vienna"]["guard"]])
	var old := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 1})
	check("a war saved before the tuning plays on with the old numbers", old.numf("GUARD") == 100.0 and int(old.hops("crown")["rio"]) == 2 and old.owner("lisbon") == "" and old.numf("BIOME_INCOME", "brood", "temperate") == 0.75,
		[old.numf("GUARD"), old.hops("crown")["rio"], old.owner("lisbon")])
	var loaded := WWWar.from_dict(JSON.parse_string(JSON.stringify(w.d)))
	check("the rules' version and the tuning are saved with the war", loaded.numf("VS", "brood", "crown") == 1.0 and int(loaded.d["rv"]) == WWRules.RULES_VERSION, loaded.d.get("tune"))
	var fresh := WWWar.from_dict({"regions": w.d["regions"].duplicate(true), "armies": {}, "factions": w.d["factions"].duplicate(true), "order": w.d["order"], "heroes": {}, "log": [], "winner": ""})
	check("a war file with no rules' version is an old war (version 1)", fresh.numf("GUARD") == 100.0, fresh.numf("GUARD"))


func _upkeep_unrest() -> void:
	var w := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 3})          # (the one-building rules)
	var f := "crown"
	var want := 0.0
	for a in w.armies_of(f):
		want += w.army_value(a) * (WWRules.UPKEEP + WWRules.UPKEEP_VET * int(a["vet"]))
	check("upkeep: 8% of the armies' worth", w.upkeep(f) == int(round(want)), [w.upkeep(f), want])
	# a far region costs more
	w.d["regions"]["goa"]["owner"] = f
	var far := WWRules.FAR_GOLD * (int(w.hops(f)["goa"]) - WWRules.FAR_HOPS)
	check("a far region adds its upkeep", w.upkeep(f) == int(round(want)) + far and far > 0, [w.upkeep(f), far])
	var cwu := w.upkeep("clockwork")
	var cwv := 0.0
	for a in w.armies_of("clockwork"):
		cwv += w.army_value(a) * float(WWRules.UPKEEP_SIDE["clockwork"])
	check("the Clockwork's upkeep is its own (it must be wound)", cwu == int(round(cwv)), [cwu, cwv])
	# income is bent: twice the land is not twice the gold
	var i1: int = w.income("crown")[1]
	for rid in ["paris", "brittany", "castile", "andalusia", "vienna", "hungary", "low_countries"]:
		w.d["regions"][rid]["owner"] = "crown"
	var raw2: int = w.income("crown")[0]
	var i2: int = w.income("crown")[1]
	check("income grows slower than the land (anti-snowball)", float(i2) / raw2 < float(i1) / maxf(1.0, float(w.income("clockwork")[0])) + 0.05 and i2 < raw2, [i1, i2, raw2])
	# unrest grows far away and a region may rise
	_turn_of(w, "crown")
	var u0 := float(w.d["regions"]["goa"]["unrest"])
	w.begin_turn()
	check("unrest grows in a far region with no army", float(w.d["regions"]["goa"]["unrest"]) > u0 or w.owner("goa") == "", w.d["regions"]["goa"]["unrest"])
	w.d["regions"]["goa"]["unrest"] = 100.0
	var rose := false
	for i in 12:
		w.begin_turn()
		if w.owner("goa") != "crown":
			rose = true
			break
		w.d["regions"]["goa"]["unrest"] = 100.0
	check("a region at 100 unrest rises and becomes free", rose and w.owner("goa") == "", w.owner("goa"))
	# a Church calms
	w.d["regions"]["paris"]["unrest"] = 30.0
	w.d["regions"]["paris"]["build"] = "church"
	w.begin_turn()
	check("a Church calms its region", float(w.d["regions"]["paris"]["unrest"]) < 30.0, w.d["regions"]["paris"]["unrest"])
	# empty treasury: soldiers desert
	w.d["factions"]["crown"]["gold"] = -100000
	var a: Dictionary = w.armies_of("crown")[0]
	a["units"] = {"musketeer": 100}
	for rid in w.regions_of("crown"):
		if rid != "rome":
			w.d["regions"][rid]["owner"] = ""
	w.d["factions"]["crown"]["gold"] = 0
	a["units"] = {"musketeer": 300}
	w.begin_turn()
	check("an unpaid army deserts (15%)", int(a["units"].get("musketeer", 0)) < 300, a["units"])


func _battle_rules() -> void:
	var w := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 3})          # (the one-building rules)
	var cr: Dictionary = w.armies_of("crown")[0]
	cr["units"] = {"musketeer": 10}
	var cw: Dictionary = w.armies_of("clockwork")[0]
	cw["at"] = "milan"
	var b := {"att": String(cw["id"]), "region": "rome", "att_f": "clockwork", "def_f": "crown", "defs": [String(cr["id"])]}
	var s := w.strengths(b)
	check("a capital's guard and walls count for the defender", float(s["guard"]) >= WWRules.CAPITAL_GUARD and float(s["def"]) > (600 + float(s["guard"])) * 1.3, s)
	# a building adds its defence
	w.d["regions"]["milan"]["build"] = "fort"
	var b2 := {"att": String(cw["id"]), "region": "milan", "att_f": "clockwork", "def_f": "crown", "defs": []}
	check("a Fort adds 400 to the guard", int(w.strengths(b2)["guard"]) == 2 * WWRules.GUARD + 400, w.strengths(b2))
	# veterans
	cr["vet"] = 2
	var s2 := w.strengths(b)
	check("veterans fight harder", float(s2["def"]) > float(s["def"]), [s["def"], s2["def"]])
	# a beaten army falls back home when it can (the computers' RETREAT switched off: a battle is fought here)
	var w2 := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"tune": {"CALL_OFF_AI": 0}})
	_turn_of(w2, "clockwork")
	var att: Dictionary = w2.armies_of("clockwork")[0]
	att["at"] = "vienna"
	att["moved"] = false
	w2.d["regions"]["vienna"]["owner"] = "clockwork"
	var dfd: Dictionary = w2.armies_of("crown")[0]
	dfd["at"] = "milan"
	dfd["units"] = {"musketeer": 6}
	att["units"] = {"clock_soldier": 60}
	var res := w2.move(String(att["id"]), "milan")
	check("the stronger attacker wins and takes the region", w2.owner("milan") == "clockwork" and String(att["at"]) == "milan", res.get("text"))
	check("the beaten army fell back to its own land, or was lost", not w2.d["armies"].has(String(dfd["id"])) or ["rome", "lyon"].has(String(dfd["at"])), dfd.get("at"))
	check("the winner became a veteran", int(att["vet"]) == 1, att["vet"])


## A WAY OUT (docs/ww_call_off.md): the attacker's CALL IT OFF, the defender's RETREAT, the capital and NO WAY OUT, the
## computers' use of both (only in wars of rules version 3), hot-seat and free land, saving.
func _way_out() -> void:
	# a player's hopeless attack on a computer's army: asked, then called off
	var w := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	var cr: Dictionary = w.armies_of("crown")[0]
	var cw: Dictionary = w.armies_of("clockwork")[0]
	cr["units"] = {"musketeer": 6}
	cr["at"] = "milan"
	cw["at"] = "vienna"
	cw["units"] = {"clock_soldier": 60, "pendulum": 6}
	var units0 := JSON.stringify(cr["units"])
	var res := w.move(String(cr["id"]), "vienna")
	check("a hopeless attack is still asked (the battle question)", String(res["kind"]) == "battle" and w.odds(res["battle"]) < 5, [res.get("kind"), w.odds(res.get("battle", {})) if res.has("battle") else -1])
	var co := w.call_off(res["battle"])
	check("CALL IT OFF: the army stays where it was, nothing lost", String(co["kind"]) == "called_off" and String(cr["at"]) == "milan" and JSON.stringify(cr["units"]) == units0 and w.owner("vienna") == "clockwork", [cr["at"], cr["units"]])
	check("CALL IT OFF: its march this season is spent", bool(cr["moved"]) and w.moves_for(String(cr["id"])).is_empty(), cr["moved"])
	check("CALL IT OFF is in the log", WWWar.line_text(w.d["log"][-1]["line"]).contains("calls off"), WWWar.line_text(w.d["log"][-1]["line"]))
	# a player's army attacked by a computer in a region that is not its capital: RETREAT (no heroes: Lord Fairleigh
	# would halve the rear guard's loss)
	var w2 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"}, {"heroes": false})
	_turn_of(w2, "clockwork")
	var dfd: Dictionary = w2.armies_of("crown")[0]
	dfd["at"] = "milan"
	dfd["units"] = {"musketeer": 30}
	var att: Dictionary = w2.armies_of("clockwork")[0]
	att["at"] = "vienna"
	att["moved"] = false
	att["units"] = {"clock_soldier": 70, "pendulum": 8}
	var r2 := w2.move(String(att["id"]), "milan")
	check("a computer's attack on a player's army asks the player", String(r2["kind"]) == "battle", r2.get("kind"))
	var b2: Dictionary = r2["battle"]
	check("RETREAT is allowed out of an ordinary region, to the safest of its own next door", w2.retreat_problem(b2) == "" and ["rome", "lyon"].has(w2.retreat_to(b2)), w2.retreat_to(b2))
	# (an enemy army next to Rome makes Lyon the safer way out)
	var brood_a: Dictionary = w2.armies_of("brood")[0]
	brood_a["at"] = "naples"
	check("the retreat goes where no enemy stands next door", w2.retreat_to(b2) == "lyon", w2.retreat_to(b2))
	var rt := w2.retreat(b2)
	var left := int(w2.army(String(dfd["id"])).get("units", {}).get("musketeer", 0))
	check("RETREAT: the army falls back with a tenth fewer men", String(rt["kind"]) == "retreated" and String(dfd["at"]) == "lyon" and left == 27, [dfd.get("at"), left])
	check("RETREAT: the region is given up to the attacker (no battle)", w2.owner("milan") == "clockwork" and String(att["at"]) == "milan" and int(att["vet"]) == 0 and WWRules.units_count(att["units"]) == 78, [w2.owner("milan"), att["at"], att["vet"]])
	check("RETREAT is in the log", WWWar.line_text(w2.d["log"][-1]["line"]).contains("retreats"), WWWar.line_text(w2.d["log"][-1]["line"]))
	# a capital: never given up
	var w3 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	_turn_of(w3, "clockwork")
	var c3: Dictionary = w3.armies_of("clockwork")[0]
	c3["at"] = "milan"
	c3["units"] = {"clock_soldier": 70, "pendulum": 8}
	w3.d["regions"]["milan"]["owner"] = "clockwork"
	c3["moved"] = false
	var r3 := w3.move(String(c3["id"]), "rome")
	check("a capital is never given up (no RETREAT)", String(r3["kind"]) == "battle" and w3.retreat_problem(r3["battle"]).begins_with("A capital"), w3.retreat_problem(r3.get("battle", {})) if r3.has("battle") else r3.get("kind"))
	# NO WAY OUT: every region of its own next door has the enemy in it
	var w4 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	_turn_of(w4, "clockwork")
	var d4: Dictionary = w4.armies_of("crown")[0]
	d4["at"] = "milan"
	var a4: Dictionary = w4.armies_of("clockwork")[0]
	a4["at"] = "vienna"
	a4["moved"] = false
	a4["units"] = {"clock_soldier": 70, "pendulum": 8}
	w4.d["regions"]["lyon"]["owner"] = ""
	w4.armies_of("brood")[0]["at"] = "rome"
	var r4 := w4.move(String(a4["id"]), "milan")
	check("NO WAY OUT: with no free region of its own next door it must fight", String(r4["kind"]) == "battle" and w4.retreat_problem(r4["battle"]).begins_with("NO WAY OUT"), w4.retreat_problem(r4.get("battle", {})) if r4.has("battle") else r4.get("kind"))
	# the computers: a hopeless defence retreats (new wars), not in a war of the older rules
	for rv in [3, 2]:
		var w5 := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": rv})
		_turn_of(w5, "clockwork")
		var d5: Dictionary = w5.armies_of("crown")[0]
		d5["at"] = "milan"
		d5["units"] = {"musketeer": 12}
		var a5: Dictionary = w5.armies_of("clockwork")[0]
		a5["at"] = "vienna"
		a5["moved"] = false
		a5["units"] = {"clock_soldier": 70, "pendulum": 8}
		var r5 := w5.move(String(a5["id"]), "milan")
		if rv == 3:
			check("a computer's hopeless defence retreats", String(r5["kind"]) == "retreated" and ["rome", "lyon"].has(String(d5["at"])) and w5.owner("milan") == "clockwork", [r5.get("kind"), d5.get("at")])
		else:
			check("...but not in a war saved before (rules version 2): it fights", String(r5["kind"]) == "fought", r5.get("kind"))
	# ...but a few men (worth under AI_RETREAT_MIN) stand
	var w5b := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"})
	_turn_of(w5b, "clockwork")
	var d5b: Dictionary = w5b.armies_of("crown")[0]
	d5b["at"] = "milan"
	d5b["units"] = {"musketeer": 4}
	var a5b: Dictionary = w5b.armies_of("clockwork")[0]
	a5b["at"] = "vienna"
	a5b["moved"] = false
	a5b["units"] = {"clock_soldier": 70, "pendulum": 8}
	check("...but a computer's garrison of a few men stands and fights", String(w5b.move(String(a5b["id"]), "milan")["kind"]) == "fought", "")
	# a computer's hopeless attack is called off
	var w6 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	_turn_of(w6, "clockwork")
	var a6: Dictionary = w6.armies_of("clockwork")[0]
	a6["at"] = "vienna"
	a6["moved"] = false
	a6["units"] = {"clock_soldier": 6}
	var d6: Dictionary = w6.armies_of("crown")[0]
	d6["at"] = "milan"
	d6["units"] = {"musketeer": 40, "cannon": 6}
	var r6 := w6.move(String(a6["id"]), "milan")
	check("a computer's hopeless attack is called off", String(r6["kind"]) == "called_off" and String(a6["at"]) == "vienna" and WWRules.units_count(a6["units"]) == 6, [r6.get("kind"), a6.get("at")])
	# hot-seat: the attacker is asked (CALL IT OFF / AUTO-RESOLVE, no FIGHT IT)
	var w7 := _war({"crown": "you", "clockwork": "you", "brood": "off"})
	var a7: Dictionary = w7.armies_of("crown")[0]
	a7["at"] = "milan"
	w7.armies_of("clockwork")[0]["at"] = "vienna"
	var r7 := w7.move(String(a7["id"]), "vienna")
	check("hot-seat: a player attacking a player is asked (no FIGHT IT)", String(r7["kind"]) == "battle" and not w7.fight_offered(r7["battle"]), r7.get("kind"))
	# free land: asked only when the march would probably fail
	var w8 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	var a8: Dictionary = w8.armies_of("crown")[0]
	a8["units"] = {"musketeer": 2}
	var r8 := w8.move(String(a8["id"]), "andalusia")
	check("a weak march into free land is asked first", String(r8["kind"]) == "battle" and (r8["battle"]["defs"] as Array).is_empty(), r8.get("kind"))
	var w9 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	var a9: Dictionary = w9.armies_of("crown")[0]
	a9["units"] = {"musketeer": 60, "cannon": 10}
	var r9 := w9.move(String(a9["id"]), "andalusia")
	check("a strong march into free land is decided at once, as before", String(r9["kind"]) == "fought", r9.get("kind"))
	# saving: the choice is in the war's file; an old war (no rules version 3) loads and plays on
	w2.d["name"] = "test_war"
	w2.save()
	var l2 := WWWar.load_from(WWWar.path_of("test_war"))
	check("a war with a retreat saves and loads the same", l2 != null and _norm(l2.d) == _norm(w2.d) and l2.owner("milan") == "clockwork", "")
	var old := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 2})
	old.d.erase("rv")
	var lo := WWWar.from_dict(JSON.parse_string(JSON.stringify(old.d)))
	WWAI.play_turn(lo)
	lo.end_turn()
	check("an old war (no rules version) loads and plays, its computers without the way out", not lo.rule_on("CALL_OFF_AI") and int(lo.d["season"]) >= 0, lo.d.get("rv"))
	check("a new war plays with the computers' way out", _war().rule_on("CALL_OFF_AI") and int(_war().d["rv"]) >= 3, "")


## The battle question on the page: CALL IT OFF for the attacker, RETREAT (or why not) for the defender; Esc does not
## drop the question. Pictures in docs/shots/world_war/call_off/ (tools/shot_world_war.gd call_off).
func _way_out_page() -> void:
	var w := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	w.d["name"] = "test_war2"
	var cr: Dictionary = w.armies_of("crown")[0]
	var cw: Dictionary = w.armies_of("clockwork")[0]
	cr["units"] = {"musketeer": 6}
	cr["at"] = "milan"
	cw["at"] = "vienna"
	cw["units"] = {"clock_soldier": 60, "pendulum": 6}
	var page := WWPage.show_war(main, w)
	await process_frame
	page._close_overlay()
	page._march(String(cr["id"]), "vienna")
	await process_frame
	var btn: Button = page.find_child("WW_Btn_CALLITOFF", true, false)
	check("the attacker's battle question has CALL IT OFF, AUTO-RESOLVE and FIGHT IT", btn != null and page.find_child("WW_Btn_AUTORESOLVE", true, false) != null and page.find_child("WW_Btn_FIGHTIT", true, false) != null, "")
	page._leave()
	await process_frame
	check("Esc does not drop the battle question", page.overlay != null and is_instance_valid(page.overlay) and not page._pending.is_empty(), "")
	if btn:
		btn.pressed.emit()
	await process_frame
	check("pressing CALL IT OFF closes the question; the army is back at Milan", page.overlay == null and page._pending.is_empty() and String(cr["at"]) == "milan", cr["at"])
	# the defender's question
	page._ask_battle({"att": String(cw["id"]), "region": "milan", "from": "vienna", "sea": false, "att_f": "clockwork", "def_f": "crown", "defs": [String(cr["id"])]}, func() -> void: pass)
	await process_frame
	var rb: Button = page.find_child("WW_Btn_RETREAT", true, false)
	check("the defender's battle question has RETREAT", rb != null and page.find_child("WW_Btn_CALLITOFF", true, false) == null, "")
	if rb:
		rb.pressed.emit()
	await process_frame
	check("pressing RETREAT gives the region up and moves the army", w.owner("milan") == "clockwork" and String(cr["at"]) != "milan", [w.owner("milan"), cr["at"]])
	page._ask_battle({"att": String(cw["id"]), "region": "rome", "from": "milan", "sea": false, "att_f": "clockwork", "def_f": "crown", "defs": [String(cr["id"])]}, func() -> void: pass)
	await process_frame
	check("at a capital there is no RETREAT button", page.find_child("WW_Btn_RETREAT", true, false) == null and page.find_child("WW_Btn_AUTORESOLVE", true, false) != null, "")
	page._pending = {}
	page._close_overlay()
	page.queue_free()
	await process_frame


func _fight_it() -> void:
	var w := _war({"crown": "you", "clockwork": "hard", "brood": "normal"})
	var cr: Dictionary = w.armies_of("crown")[0]
	var cw: Dictionary = w.armies_of("clockwork")[0]
	cw["at"] = "milan"
	w.d["regions"]["milan"]["owner"] = "clockwork"
	cr["moved"] = false
	var res := w.move(String(cr["id"]), "milan")
	check("a battle between a player's army and an army is offered (FIGHT IT / AUTO-RESOLVE)", String(res["kind"]) == "battle", res.get("kind"))
	var wb := WWBattle.new()
	wb.war = w
	wb.battle = res["battle"]
	var page := WWPage.show_war(main, w)
	await process_frame
	wb.begin(main)
	await process_frame
	await process_frame
	var g: Game = main.game
	check("the battle is a skirmish on a map of the land's kind", g != null and WWBattle.MAPS[w.biome_now("milan")].has(g.map_id), g.map_id if g else null)
	var on := {0: {}, 1: {}}
	for u in g.units:
		if u.has_meta("ww"):
			on[u.team][u.kind] = int(on[u.team].get(u.kind, 0)) + 1
	check("the player's side has exactly its world-map army", JSON.stringify(on[0]) == JSON.stringify(cr["units"]), [on[0], cr["units"]])
	check("the foe has exactly its world-map army", JSON.stringify(on[1]) == JSON.stringify(cw["units"]), [on[1], cw["units"]])
	check("the foe is played by its side's computer at the war's level (Hard)", g.ais.size() == 1 and g.ais[0].difficulty == 2, g.ais.size())
	# some die, the player wins: the survivors go back
	var killed := 0
	for u in g.units:
		if u.team == 0 and u.kind == "musketeer" and killed < 5:
			u.dead = true
			killed += 1
		if u.team == 1 and u.has_meta("ww"):
			u.dead = true
	var left := int(cr["units"]["musketeer"]) - 5
	main._on_end(0)
	await create_timer(1.6).timeout
	check("after the battle the war's page is back", main.game == null and main.ww_battle == null and main.ui_layer.find_children("WorldWar", "WWPage", true, false).size() == 1, main.game)
	var cr2 := w.army(String(cr["id"]))
	check("the survivors are carried back (5 musketeers fewer; the region's guard may cost a few more)", not cr2.is_empty() and int(cr2["units"].get("musketeer", 0)) <= left and int(cr2["units"].get("musketeer", 0)) >= left - 3, [cr2.get("units"), left])
	check("the won battle takes the region (or the guard held)", String(cr2.get("at", "")) == "milan" or w.owner("milan") == "clockwork", [cr2.get("at"), w.owner("milan")])
	check("no skirmish CONTINUE save is left by the battle", SaveGame.peek().is_empty(), "")
	# leaving a battle: lost for the player
	var w2 := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	w2.d["name"] = "test_war2"
	var a2: Dictionary = w2.armies_of("crown")[0]
	var c2: Dictionary = w2.armies_of("clockwork")[0]
	c2["at"] = "milan"
	w2.d["regions"]["milan"]["owner"] = "clockwork"
	var r2 := w2.move(String(a2["id"]), "milan")
	var wb2 := WWBattle.new()
	wb2.war = w2
	wb2.battle = r2["battle"]
	var before := w2.army_value(a2)
	wb2.begin(main)
	await process_frame
	main._quit_match()
	await process_frame
	check("leaving the battle loses it: the army falls back, smaller", w2.owner("milan") == "clockwork" and (w2.army(String(a2["id"])).is_empty() or w2.army_value(w2.army(String(a2["id"]))) < before), w2.army(String(a2["id"])).get("at"))


func _menu() -> void:
	main.show_menu()
	await process_frame
	main.menu_open("worldwar").pressed.emit()
	await process_frame
	var start: Button = main.ui_layer.find_child("WW_Start", true, false)
	check("WORLD WAR opens the setup page with START THE WAR", start != null, "")
	WWPage.setup["players"] = {"crown": "you", "clockwork": "easy", "brood": "easy"}
	start.pressed.emit()
	await process_frame
	var pages: Array = main.ui_layer.find_children("WorldWar", "WWPage", true, false)
	check("START THE WAR opens the war's map", pages.size() == 1, pages.size())
	var p: WWPage = pages[0]
	var name := String(p.war.d["name"])
	await process_frame
	p._close_overlay()
	var endb: Button = p.find_child("WW_EndTurn", true, false)
	endb.pressed.emit()
	var t := 0
	while (p.busy or p.war.current() != "crown") and t < 400:
		await process_frame
		t += 1
	check("END TURN: the computers play and it is the player's turn again, a season on", p.war.current() == "crown" and int(p.war.d["season"]) == 1 and not p.busy, [p.war.current(), p.war.d["season"], t])
	check("the war was saved at the end of the turn", FileAccess.file_exists(WWWar.path_of(name)), name)
	p._close_overlay()
	var hl: Button = p.find_child("WW_HELP", true, false)
	hl.pressed.emit()
	await process_frame
	check("HELP opens", p.find_child("WW_Help", false, false) != null, "")
	WWWar.delete_war(name)


## THE REVAMP (docs/world_war_revamp.md, rules version 4): settlements, slots, chains over seasons, recruitment from
## buildings, walls and siege, movement points, capture, an old war on its old rules, saving, the computers.
func _settlements() -> void:
	var w := _war()
	check("a new war has the settlements (rules version 4)", w.settled() and int(w.d["rv"]) == WWRules.RULES_VERSION and WWRules.RULES_VERSION >= 4, w.d["rv"])
	var rome: Dictionary = w.d["regions"]["rome"]
	check("Rome starts a City (tier 3) with its Barracks, Horse Breeder, Foundry and Farms: all four slots", w.tier("rome") == WWBuild.CAPITAL_TIER["crown"] and WWBuild.has(rome, "barracks") == 1 and WWBuild.has(rome, "farms") == 1 and (rome["slots"] as Array).size() == WWBuild.slots_for(w.tier("rome")), rome)
	# (rules version 6: the Brood's Sires stand at the Amazon as pieces, not as rooted buildings)
	check("the other capitals a tier 3 with their military buildings (the Brood's Sires as pieces)", w.tier("nuremberg") == 3 and WWBuild.has(w.d["regions"]["nuremberg"], "heavy_works") == 1 and w.tier("amazon") == 3 and not w.leader_by_kind("brood", "tyrant").is_empty(), [w.tier("nuremberg"), w.tier("amazon")])
	check("free land has a settlement of its worth", w.tier("paris") >= 1 and (w.d["regions"]["paris"]["slots"] as Array).is_empty(), w.d["regions"]["paris"])
	_turn_of(w, "crown")
	w.d["factions"]["crown"]["gold"] = 5000
	check("a full settlement has no free slot", w.build_problem("rome", "walls").begins_with("No free building slot"), w.build_problem("rome", "walls"))
	check("a building's tier can't pass the settlement's", w.tier("milan") == 2 and (func() -> String:
		w.d["regions"]["milan"]["slots"] = [{"b": "walls", "t": 2}]
		return w.build_problem("milan", "walls")).call() == "Needs a bigger settlement first.", w.build_problem("milan", "walls"))
	w.d["regions"]["milan"]["slots"] = [{"b": "farms", "t": 1}]
	var g0 := w.gold("crown")
	var i0 := w.region_income("milan", "crown")
	check("building costs its gold and starts a construction", w.build("milan", "farms") and w.gold("crown") == g0 - 350 and int(w.d["regions"]["milan"]["cons"]["left"]) == 2, w.d["regions"]["milan"]["cons"])
	check("one construction at a time", w.build_problem("milan", "walls") == "Something is being built here already.", w.build_problem("milan", "walls"))
	w.begin_turn()
	check("after one season it is still being built", WWBuild.has(w.d["regions"]["milan"], "farms") == 1 and int(w.d["regions"]["milan"]["cons"]["left"]) == 1, w.d["regions"]["milan"])
	w.begin_turn()
	check("after its seasons it stands (Estates), and the region earns more", WWBuild.has(w.d["regions"]["milan"], "farms") == 2 and w.region_income("milan", "crown") > i0 and (w.d["regions"]["milan"]["cons"] as Dictionary).is_empty(), [w.d["regions"]["milan"], i0, w.region_income("milan", "crown")])
	check("the turn summary says what was finished", (w.d["summary"]["built"] as Array).size() >= 1, w.d["summary"])
	check("the settlement grows: one more slot", w.build("milan", "town") and (func() -> bool:
		w.begin_turn()
		w.begin_turn()
		return w.tier("milan") == 3).call(), w.tier("milan"))
	# recruitment from buildings
	check("Musketeers are raised where a Barracks stands", w.recruit_problem("rome", "foot") == "" and w.recruit_problem("milan", "foot") == "No building here raises it.", w.recruit_problem("milan", "foot"))
	check("Dragoons need the Stud Farm (tier 2)", w.recruit_problem("rome", "dragoons") == "No building here raises it.", w.recruit_problem("rome", "dragoons"))
	w.recruit("rome", "foot")
	check("a Barracks raises one regiment a season", w.recruit_problem("rome", "foot") == "This building has raised all it can this season.", w.recruit_problem("rome", "foot"))
	for sl in rome["slots"]:
		if String(sl["b"]) == "stables":
			sl["t"] = 2
		if String(sl["b"]) == "barracks":
			sl["t"] = 3
	check("a Stud Farm raises Dragoons", w.recruit_problem("rome", "dragoons") == "", w.recruit_problem("rome", "dragoons"))
	check("a Royal Barracks raises three a season, 15% cheaper", WWBuild.raise_left(rome, "crown", "barracks") == 2 and w.recruit_cost("rome", "foot") == int(round(360 * 0.85)), [WWBuild.raise_left(rome, "crown", "barracks"), w.recruit_cost("rome", "foot")])
	# walls and siege
	w.d["regions"]["milan"]["slots"] = [{"b": "walls", "t": 2}]
	var g_plain := w.region_guard("milan", 0.0)
	var g_siege := w.region_guard("milan", 0.5)
	var fort := float(WWBuild.tier_of("crown", "walls", 2)["defence"])
	check("walls add to the guard; guns break part of them", is_equal_approx(g_plain - g_siege, fort * (1.0 - maxf(WWBuild.SIEGE_FLOOR, 1.0 - WWBuild.SIEGE_K * 0.5))) and g_siege < g_plain, [g_plain, g_siege])
	var cw: Dictionary = w.armies_of("clockwork")[0]
	cw["units"] = {"pendulum": 2, "clock_soldier": 10}
	check("an army's siege share", is_equal_approx(w.siege_share(cw), 400.0 / 1100.0), w.siege_share(cw))
	# movement points
	var w2 := _war()
	_turn_of(w2, "crown")
	var cr: Dictionary = w2.armies_of("crown")[0]
	var rc := w2.reach(String(cr["id"]))
	check("an army reaches two steps through its own land", rc.has("milan") and rc.has("lyon") and int(rc["lyon"]["cost"]) == 2, rc.keys())
	check("a march into other land ends there (no step past it)", rc.has("paris") == false or bool(rc.get("paris", {}).get("end", true)), rc.get("paris"))
	check("a sea crossing costs both steps", rc.has("lisbon") and int(rc["lisbon"]["cost"]) == 2 and bool(rc["lisbon"]["sea"]), rc.get("lisbon"))
	var path := w2.path_to(String(cr["id"]), "lyon")
	check("the route to a region two steps away", path.size() == 2 and String(path[1]) == "lyon", path)
	w2.move(String(cr["id"]), String(path[0]), true)
	check("after one step through its own land it may still march", not bool(cr["moved"]) and w2.mp_of(cr) == 1, [cr["moved"], cr.get("mp")])
	w2.move(String(cr["id"]), "lyon")
	check("after two steps it has marched", bool(cr["moved"]) and String(cr["at"]) == "lyon", cr)
	# capture
	var w3 := _war()
	w3.d["regions"]["milan"]["slots"] = [{"b": "farms", "t": 2}, {"b": "walls", "t": 1}]
	var cl: Dictionary = w3.armies_of("clockwork")[0]
	cl["at"] = "lyon"
	w3.d["regions"]["lyon"]["owner"] = "clockwork"
	cl["units"] = {"clock_soldier": 70, "pendulum": 10}
	_turn_of(w3, "clockwork")
	cl["moved"] = false
	cl["mp"] = 2
	w3.move(String(cl["id"]), "milan")
	check("a region taken loses its buildings and a size", w3.owner("milan") == "clockwork" and (w3.d["regions"]["milan"]["slots"] as Array).is_empty() and w3.tier("milan") == 1, w3.d["regions"]["milan"])
	# old wars keep their rules
	var old := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 3})
	var oa: Dictionary = old.armies_of("crown")[0]
	_turn_of(old, "crown")
	check("an old war (version 3): no settlements, one step a season, the old buildings", not old.settled() and not old.d["regions"]["rome"].has("tier") and old.reach(String(oa["id"])).values().all(func(x) -> bool: return int(x["cost"]) <= 1) and old.build_problem("milan", "fort") == "", [old.build_problem("milan", "fort")])
	# saving
	var l := WWWar.from_dict(JSON.parse_string(JSON.stringify(w.d)))
	check("the settlements are saved and load as whole numbers", l.tier("milan") == w.tier("milan") and typeof(l.d["regions"]["rome"]["slots"][0]["t"]) == TYPE_INT, l.d["regions"]["rome"]["slots"])
	# the computers build and use their buildings
	var w4 := _war()
	var builds := {}
	var tier2 := {}
	for i in 3 * 16:
		var f := w4.current()
		for _k in 200:
			var r := WWAI.step(w4)
			if String(r.get("kind", "")) == "done":
				break
			if String(r.get("kind", "")) == "build":
				builds[f] = int(builds.get(f, 0)) + 1
			if String(r.get("kind", "")) == "recruit" and not ["foot", "horse", "guns", "soldiers", "springers", "pendulums", "raptors", "spitters", "brutes"].has(String(r.get("regiment", ""))):
				tier2[f] = int(tier2.get(f, 0)) + 1
			if String(r.get("kind_move", "")) == "battle":
				w4.resolve(r["battle"])
		w4.end_turn()
	check("the computers build (16 seasons: every side starts several constructions)", WWRules.FACTIONS.all(func(f) -> bool: return int(builds.get(f, 0)) >= 3), builds)
	check("and raise the new regiments of the second tiers (at least one side)", not tier2.is_empty(), tier2)


func _settlements_page() -> void:
	var w := _war({"crown": "you", "clockwork": "normal", "brood": "normal"})
	w.d["name"] = "test_war2"
	var p := WWPage.show_war(main, w)
	await process_frame
	await process_frame
	p._close_overlay()
	check("the map draws the settlements and banners (its layer)", p.marks != null and p.map.layered, "")
	p._select("", "milan")
	await process_frame
	check("a region of yours: its slots, BUILD... and GROW", p.find_child("WW_Build", true, false) != null and p.find_child("WW_Grow", true, false) != null and p.find_child("WW_Slot_farms", true, false) != null, "")
	var cr: Dictionary = w.armies_of("crown")[0]
	p._select(String(cr["id"]), "rome")
	check("an army picked: its reach is shown (two steps)", p.marks.reach.has("lyon") and p.map.targets.has("lyon"), p.map.targets)
	p._march(String(cr["id"]), "lyon")
	check("a march two steps away walks the route", String(w.army(String(cr["id"])).get("at", "")) == "lyon", w.army(String(cr["id"])).get("at"))
	p._open_browser("milan")
	await process_frame
	var bb: Button = p.find_child("WW_BuildBtn_walls", true, false)
	check("the building browser lists the chains with BUILD", bb != null and p.find_child("WW_Chain_church", true, false) != null, "")
	var g0 := w.gold("crown")
	if bb:
		bb.pressed.emit()
	check("BUILD in the browser starts the construction", String(w.d["regions"]["milan"]["cons"].get("b", "")) == "walls" and w.gold("crown") < g0, w.d["regions"]["milan"]["cons"])
	var old := _war({"crown": "you", "clockwork": "normal", "brood": "normal"}, {"rv": 3})
	old.d["name"] = "test_war2"
	var po := WWPage.show_war(main, old)
	await process_frame
	po._close_overlay()
	check("an old war's page: no settlement layer", po.marks == null and not po.map.layered, "")
	for pg in [po, p]:
		if is_instance_valid(pg):
			pg.queue_free()


## Every text of the mode has its pt and es lines (the strings in Loc.t("...") and the buttons' and headings' words).
func _texts() -> void:
	var re := RegEx.create_from_string("(?:Loc\\.t\\(|_button\\(|heading\\(|UiStyle\\.text\\(|_text\\()\"((?:[^\"\\\\]|\\\\.)+)\"")
	var re2 := RegEx.create_from_string("\"(?:name|gift)\": \"((?:[^\"\\\\]|\\\\.)+)\"")
	var keys := {}
	for fn in ["ww_page.gd", "ww_war.gd", "ww_rules.gd", "ww_map.gd", "ww_battle.gd", "ww_online.gd", "ww_net.gd", "ww_build.gd", "ww_marks.gd"]:
		var src := FileAccess.get_file_as_string("res://scripts/worldwar/" + fn)
		for m in re.search_all(src):
			keys[m.get_string(1).c_unescape()] = true
		for m in re2.search_all(src):
			keys[m.get_string(1).c_unescape()] = true
		# the war's own lines (the log, the reports, the refusals): every string with a space in ww_war.gd
		if fn == "ww_war.gd":
			for line in src.split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m in RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"").search_all(line):
					var k := m.get_string(1)
					if k.contains(" ") and k.strip_edges() != "" and not k.begins_with("res:") and not k.begins_with("user:"):
						keys[k.c_unescape()] = true
	for k in WWOnline.WHO_LABEL.values() + WWPage.WHO_LABEL.values() + WWPage.WIN_LABEL.values() + WWPage.BIOME_WORDS.values() + WWRules.NAME.values() + WWRules.UNIT_NAME.values() + WWRules.SEASONS:
		keys[k] = true
	for f in WWBuild.MAIN:
		for nm in WWBuild.MAIN[f]["names"]:
			keys[nm] = true
	for k in WWBuild.CAT_NAME.values():
		keys[k] = true
	for kind in WWBuild.LEADERS:          # (rules version 6: the Brood's leaders)
		for nm in WWBuild.LEADERS[kind]["names"]:
			keys[nm] = true
	for it in WWPage.HELP:
		keys[it[0]] = true
		keys[it[1]] = true
	for r in WWRules.region_list():
		keys[String(r["name"])] = true
	var miss: Array = []
	for k in keys:
		if k.strip_edges() == "" or k == "X" or k == "-" or k == "+" or k == "%s, %s" or k == "OK":
			continue
		for lang in ["pt", "es"]:
			if not Loc.table(lang).has(k) and not miss.has(k):
				miss.append(k)
	check("every text of the mode has pt and es (%d texts)" % keys.size(), miss.is_empty(), miss.slice(0, 80))



## THE BROOD'S LEADERS (rules version 6, the owner's notes 2026-12-06): the Mother and every Sire walk the map, the
## Brood's regiments hatch where they stand, a Sire sent to lead an army can't father its creatures meanwhile.
func _leaders() -> void:
	var w := _war()
	_turn_of(w, "brood")
	var kinds: Array = w.leaders_of("brood").map(func(l) -> String: return String(l["kind"]))
	kinds.sort()
	check("leaders: the Brood Mother and the Tyrant and Venom Sires stand at the Amazon", kinds == ["mother", "tyrant", "venom"] and w.leaders_of("brood").all(func(l) -> bool: return String(l["at"]) == "amazon"), kinds)
	check("leaders: no rooted Sire buildings, and none can be built", WWBuild.has(w.d["regions"]["amazon"], "tyrant_sire") == 0 and w.build_problem("amazon", "tyrant_sire") != "" and not w.chains("brood").any(func(c) -> bool: return String(c["id"]) == "venom_sire"), w.build_problem("amazon", "tyrant_sire"))
	var ra := w.raises_at("amazon", "brood")
	check("leaders: at the Amazon the Mother hatches Raptors, the Tyrant Brutes, the Venom Spitters", ra.has("raptors") and ra.has("brutes") and ra.has("spitters") and not ra.has("storms"), ra.keys())
	var ty := w.leader_by_kind("brood", "tyrant")
	var rc := w.leader_reach(String(ty["id"]))
	var dest := ""
	for r in rc:
		if WWRules.land_nb("amazon").has(r):
			dest = String(r)
			break
	check("leaders: a Sire walks only through the Brood's own land", dest != "" and rc.keys().all(func(r) -> bool: return w.owner(String(r)) == "brood"), rc.keys())
	w.leader_move(String(ty["id"]), dest)
	var rd := w.raises_at(dest, "brood")
	check("leaders: the Tyrant Sire hatches where it walked, and no longer at the Amazon", rd.has("raptors") and rd.has("brutes") and not w.raises_at("amazon", "brood").has("brutes"), [dest, rd.keys()])
	w.d["factions"]["brood"]["gold"] = 5000
	var reg := w.recruit(dest, "brutes")
	check("leaders: a regiment hatched by a Sire (one a season at its first tier)", not reg.is_empty() and w.recruit_problem(dest, "raptors") != "", w.recruit_problem(dest, "raptors"))
	# the owner's option: a Sire leads an army; its line waits
	var ve := w.leader_by_kind("brood", "venom")
	var home: Dictionary = w.armies_at("amazon", "brood")[0]
	var b := {"att": String(home["id"]), "region": "para", "att_f": "brood", "def_f": "", "defs": []}
	var before := float(w.strengths(b)["att"])
	check("leaders: the Mother never leads an attack", w.lead_problem(String(w.leader_by_kind("brood", "mother")["id"]), String(home["id"])) != "", "")
	check("leaders: the Venom Sire leads the army at the Amazon", w.lead(String(ve["id"]), String(home["id"])), w.lead_problem(String(ve["id"]), String(home["id"])))
	check("leaders: a Sire leading an army: +15% strength", absf(float(w.strengths(b)["att"]) - before * w.numf("LEAD_BONUS")) < 1.0, [before, w.strengths(b)["att"]])
	check("leaders: while the Venom Sire leads, no Spitters can be hatched (and says why)", not w.raises_at("amazon", "brood").has("spitters") and w.recruit_problem("amazon", "spitters").contains("leading"), w.recruit_problem("amazon", "spitters"))
	var w2 := WWWar.from_dict(JSON.parse_string(JSON.stringify(w.d)))
	check("leaders: saved and loaded, the Sire still leads its army", String(w2.leader(String(ve["id"])).get("army", "")) == String(home["id"]) and int(w2.leader(String(ve["id"]))["t"]) == 1, w2.d.get("leaders"))
	check("leaders: back in its own land the Sire leaves the army, and its creatures hatch again", w.unlead(String(ve["id"])) and w.raises_at("amazon", "brood").has("spitters"), "")
	w.lead(String(ve["id"]), String(home["id"]))
	w.remove_army(String(home["id"]))
	check("leaders: a Sire falls with the army it led", w.leader_by_kind("brood", "venom").is_empty(), "")
	check("leaders: a new Venom Sire hatched at the Mother (one of each kind)", not w.hatch_leader("venom").is_empty() and w.hatch_leader_problem("venom") != "", w.hatch_leader_problem("venom"))
	check("leaders: the Storm Sire can be hatched, then fathers Storm Challengers", not w.hatch_leader("storm").is_empty() and WWBuild.leader_raise("storm", 1).has("storms"), "")
	var ty2 := w.leader_by_kind("brood", "tyrant")
	check("leaders: a Sire grows (a season's wait, the new kinds at its second tier)", w.leader_grow(String(ty2["id"])) and WWBuild.leader_raise("tyrant", 2).has("tyrants"), w.leader_grow_problem(String(ty2["id"])))
	# the Mother walks: the capital goes with her, its guard waits until she roots
	var mo := w.leader_by_kind("brood", "mother")
	var mr := w.leader_reach(String(mo["id"]))
	var md := String(mr.keys()[0]) if not mr.is_empty() else ""
	w.leader_move(String(mo["id"]), md)
	check("leaders: the Brood Mother walks and her region is the Brood's capital (no guard until she roots)", md != "" and w.capital("brood") == md and w.capital_guard("brood") == 0.0, [md, w.capital("brood")])
	# a region with a free Sire falls: the Sire is killed
	var at := String(w.leader_by_kind("brood", "tyrant")["at"])
	w._take(at, "crown")
	check("leaders: a Sire standing free in a region that falls is killed", w.leader_by_kind("brood", "tyrant").is_empty() or at == w.capital("brood"), at)
	# older wars: no leaders
	var old := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 5})
	check("leaders: a war of rules version 5 keeps its rooted Sires and no pieces", not old.has_leaders("brood") and WWBuild.has(old.d["regions"]["amazon"], "tyrant_sire") == 1, old.d.get("leaders"))
	# the computer: it hatches, walks and uses its Sires
	var cw := _war()
	var away := false
	var lead := false
	for _s in 64:
		WWAI.play_turn(cw)
		if cw.current() == "brood":
			for l in cw.leaders_of("brood"):
				away = away or (String(l["kind"]) != "mother" and String(l["at"]) != cw.capital("brood"))
				lead = lead or String(l.get("army", "")) != ""
		cw.end_turn()
		if String(cw.d["winner"]) != "":
			break
	var ks: Array = cw.leaders_of("brood").map(func(l) -> String: return String(l["kind"]))
	check("leaders: the computer walks its Sires out to its armies and keeps hatching", away and cw.armies_of("brood").size() > 0 and ks.has("mother"), [away, lead, ks, cw.armies_of("brood").size()])


## THE CLOCKWORK'S CHAIN (rules version 6, the owner's notes): a region cut off from Nuremberg and every Mainspring
## earns little, builds at half speed and raises no soldiers.
func _cw_chain() -> void:
	var w := _war()
	check("chain: a new war has no region of the Clockwork cut off", w.cut_regions("clockwork").is_empty() and w.link_on(), w.cut_regions("clockwork"))
	# a region far away, joined only by sea
	var far := "egypt"
	w.d["regions"][far]["owner"] = "clockwork"
	w.d["regions"][far]["slots"] = [{"b": "light_works", "t": 1}]
	w.d["regions"][far]["cons"] = {}
	check("chain: a Clockwork region with no land chain to Nuremberg is cut off", w.cut_off(far) and w.cut_regions("clockwork").has(far), w.linked("clockwork").keys())
	var cut_inc := w.region_income(far, "clockwork")
	w.d["tune"]["CW_LINK"] = 0
	var full := w.region_income(far, "clockwork")
	w.d["tune"].erase("CW_LINK")
	check("chain: cut off, it earns 40% of its gold", absf(cut_inc - full * w.numf("CW_CUT_INCOME")) < 0.5, [cut_inc, full])
	_turn_of(w, "clockwork")
	w.d["factions"]["clockwork"]["gold"] = 5000
	check("chain: cut off, no soldiers are raised there (and the card says why)", w.recruit_problem(far, "soldiers").contains("cut off") and not w.is_muster(far, "clockwork"), w.recruit_problem(far, "soldiers"))
	w.d["regions"][far]["cons"] = {"b": "cog_press", "t": 1, "left": 2}
	w.d["season"] = 1
	w._constructions("clockwork", [])
	var l1 := int(w.d["regions"][far]["cons"]["left"])
	w.d["season"] = 2
	w._constructions("clockwork", [])
	check("chain: cut off, the work goes on only every other season", l1 == 2 and int(w.d["regions"][far].get("cons", {}).get("left", 0)) == 1, [l1, w.d["regions"][far].get("cons")])
	check("chain: the turn summary names the cut-off regions", (w.d["summary"].get("cut", []) as Array).has(far), w.d["summary"].get("cut"))
	# the computer builds a Mainspring there
	w.d["regions"][far]["cons"] = {}
	var built := ""
	for _i in 4:
		var r := WWAI._build_one4(w, "clockwork")
		if String(r.get("region", "")) == far:
			built = String(r.get("build", ""))
			break
	check("chain: the computer builds a Mainspring in its cut-off region", built == "mainspring", built)
	(w.d["regions"][far]["slots"] as Array).append({"b": "mainspring", "t": 1})
	check("chain: a Mainspring joins it again (a source of its own)", not w.cut_off(far) and w.recruit_problem(far, "soldiers") == "", w.recruit_problem(far, "soldiers"))
	var old := _war({"crown": "normal", "clockwork": "normal", "brood": "normal"}, {"rv": 5})
	old.d["regions"][far]["owner"] = "clockwork"
	check("chain: a war of rules version 5 has no chain", not old.cut_off(far) and not old.link_on(), "")


## THE RTS's ICONS (the owner's notes): the world war shows the match's own card icons for buildings, units and leaders.
func _rts_icons() -> void:
	var miss: Array = []
	for id in ["town", "clocktower", "swamp", "farms", "barracks", "stables", "foundry", "walls", "church", "cog_press",
			"light_works", "heavy_works", "bastion", "regulator", "mainspring", "rootmaw", "mound_turtle", "mist_bed",
			"mother", "tyrant", "venom", "storm"]:
		if WWIcons.rts_tex(id) == null:
			miss.append(id)
	for f in WWRules.REGIMENTS4:
		for r in WWRules.REGIMENTS4[f] + ([WWRules.REGIMENT_STORM] if f == "brood" else []):
			if WWIcons.rts_tex(String(r["id"])) == null:
				miss.append(String(r["id"]))
	check("icons: every settlement, chain with an RTS counterpart, regiment and leader shows the RTS icon", miss.is_empty(), miss)
	var bt := WWIcons.rts_tex("barracks")
	check("icons: the Barracks is the match's Barracks icon, a regiment its unit's portrait", bt != null and (bt.resource_path.contains("barracks") or bt.resource_path == "") and WWIcons.rts_tex("market") == null, bt.resource_path if bt else "")
