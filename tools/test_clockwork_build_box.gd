extends SceneTree
## THE BUILD BOX (docs/clockwork_build_box.md, scripts/cw_build_box.gd): a Clockwork site shows the crate's stages by its
## progress with the brass arms over it; a save and load mid-build keeps the stage; a finished building looks as before;
## a site not yet landed (the ghost) and "buildbox:off" keep the old look.
##   godot --headless --fixed-fps 30 --script res://tools/test_clockwork_build_box.gd
const U := preload("res://tools/gear_test_util.gd")
const LIVE := ["clocktower", "regulator", "cog_press", "mainspring", "movement_works", "ratchet_turret", "escapement",
		"heavy_works", "cuckoo_house"]
var fails := 0


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-70s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _path(b: Building) -> String:
	return b.sprite.texture.resource_path if b.sprite.texture else ""


func _site(g: Game, kind: String, near: Vector2i) -> Building:
	var c := U.linked_spot(g, 0, kind, near)
	if c.x < 0:
		# (a Clocktower is a hall: it goes where the hall rules allow, not on the field's rings)
		for r in range(18, 60):
			for k in 32:
				var cc: Vector2i = near + Vector2i(Vector2.from_angle(TAU * k / 32.0) * float(r))
				if c.x < 0 and g.in_map(cc) and g.placement_problem(0, kind, cc) == "":
					c = cc
		if c.x < 0:
			return null
	var b := g._add_building(kind, 0, c, false)
	b.seeded = true
	b.crate = ""
	b.unfold_t = -1.0
	return b


func _at(b: Building, p: float) -> void:
	b.progress = p
	b._update_sprite()


func _run() -> void:
	check("stage_of 0.0 / 0.29 / 0.3 / 0.6 / 0.85 / 0.99",
		[0.0, 0.29, 0.3, 0.6, 0.85, 0.99].map(func(p): return CwBuildBox.stage_of(p)) == [1, 1, 2, 3, 4, 4])
	var g := U.make(root, ["clockwork", "crown"], "", false)
	await process_frame
	await process_frame
	var tower := U.hall(g, 0)
	g.players[0]["gold"] = 99999
	var sites := {}
	for k in LIVE:
		check("%s has stage art" % k, CwBuildBox.has_art(k))
		var b := _site(g, k, tower.cell)
		if b == null:
			check("a spot for a %s site" % k, false)
			continue
		sites[k] = b
		var con := "res://assets/buildings/%s_construction.png" % k
		var con_tex := Game.tex(con)
		var seen: Array = []
		for p in [0.05, 0.4, 0.7, 0.9]:
			_at(b, p)
			seen.append(_path(b))
		# a painted kind keeps its third stage to the end; a stand-in ends on the construction sprite
		var last: String = CwBuildBox.stage_path(k, 3) if CwBuildBoxData.PAINTED.has(k) else con
		check("%s: stages 1, 2, 3, then %s" % [k, "stage 3 again" if last != con else "the construction sprite"],
			seen == [CwBuildBox.stage_path(k, 1), CwBuildBox.stage_path(k, 2), CwBuildBox.stage_path(k, 3), last], str(seen))
		check("%s: drawn whole, feet on the construction sprite's ground line" % k,
			not b.sprite.region_enabled and b.sprite.offset == Building.body_offset(k, b.sprite.texture))
		check("%s: the crate's arms are up while it builds" % k, b.get_node_or_null("CwBuildArms") != null)
		_at(b, 0.4)
	# ---- a save and load mid-build keeps the stage
	var mid: Building = sites.get("mainspring")
	_at(mid, 0.45)
	SaveGame.save(g, {"map": "ashford_crossing", "seed": 4242, "slots": []})
	var d := SaveGame.peek()
	var g2 := U.make(root, ["clockwork", "crown"], "", false)
	await process_frame
	await process_frame
	SaveGame.restore(g2, d)
	await process_frame
	var mid2: Building = null
	for b in g2.buildings:
		if b.kind == "mainspring" and b.cell == mid.cell and not b.dead:
			mid2 = b
	check("after a load the site is found again", mid2 != null)
	if mid2:
		mid2._update_sprite()
		check("after a load it shows the same stage (2)", _path(mid2) == CwBuildBox.stage_path("mainspring", 2), _path(mid2))
		check("and its arms are back", mid2.get_node_or_null("CwBuildArms") != null)
	SaveGame.clear()
	# ---- finishing: the built sprite, as before, and the arms gone
	for k in sites:
		var b: Building = sites[k]
		b.add_progress(b.build_time() * 1.01)
		check("%s finished: its built sprite, whole" % k,
			b.built and _path(b) == "res://assets/buildings/%s_built.png" % k and not b.sprite.region_enabled, _path(b))
		await process_frame
		check("%s finished: the arms folded away" % k, b.get_node_or_null("CwBuildArms") == null and b.get_node_or_null("CwBuildArmsBack") == null)
	# ---- the ghost before the crate lands: the whole plan, faint (unchanged)
	var gh := _site(g, "regulator", tower.cell)
	if gh:
		gh.seeded = false
		_at(gh, 0.0)
		check("a ghost not landed shows the whole construction sprite", _path(gh).ends_with("regulator_construction.png") and not gh.sprite.region_enabled)
		check("and no arms", gh.get_node_or_null("CwBuildArms") == null)
	# ---- the switch: the old rise
	CwBuildBox.ON = false
	var old := _site(g, "escapement", tower.cell)
	if old:
		_at(old, 0.1)
		check("buildbox:off: the old rise (the construction sprite cut from the bottom)", old.sprite.region_enabled and _path(old).ends_with("escapement_construction.png"))
	CwBuildBox.ON = true
	print("RESULT: %d failures" % fails)
	quit(1 if fails > 0 else 0)
