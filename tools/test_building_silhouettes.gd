extends SceneTree
## BUILDINGS BEHIND BUILDINGS (the owner, 2026-12-11: "When we have a structure behind a structure we need it
## highlighted like the units get"; docs/building_silhouettes.md):
##   godot --headless --fixed-fps 30 --script res://tools/test_building_silhouettes.gd
##   pictures: xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --script res://tools/test_building_silhouettes.gd -- docs/shots/building_silhouettes
##  1. a Cottage right behind your Town Hall is found hidden (OccludedLook.hidden_buildings), covered by the hall
##  2. a Cottage in the open is not
##  3. an enemy Cottage behind the enemy's hall, in the fog, is not; seen (reveal), it is
##  4. a click on the silhouette picks the hidden Cottage (Game.entity_at), not the hall in front; without the
##     building silhouettes the same click picks the hall
##  5. a plan (ghost site) behind the hall is not drawn
## Prints PASS / FAIL lines and "building_silhouettes: N failures".
var main: Node
var t := 0.0
var g
var started := false
var fails := 0
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = String(args[0])
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out) if not out.begins_with("/") else out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "greenhold", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "crown", "colour": 1, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 0.5:
		started = true
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _hall(team: int) -> Building:
	for b in g.buildings:
		if b.team == team and b.kind == "town_hall" and not b.dead:
			return b
	return null


func _look(p: Vector2, z: float) -> void:
	g.camera.position = p
	g.camera.zoom = Vector2(z, z)
	await process_frame
	g.camera.reset_smoothing()
	g.update_view_rect()
	await process_frame


func _snap(name: String) -> void:
	if out == "":
		return
	await create_timer(0.6).timeout
	var dir := out if out.begins_with("/") else ProjectSettings.globalize_path("res://" + out)
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("shot %s" % name)


## Clears the cells (units moved off) and puts a finished building there.
func _put(k: String, team: int, c: Vector2i, ghost := false) -> Building:
	return g._add_building(k, team, c, not ghost, ghost)


## A point where b's silhouette is drawn (its picture and its coverer's both opaque), or Vector2.INF.
func _sil_point(lay: OccludedLook, b: Building) -> Vector2:
	var c = lay.bcover_of.get(b)
	if c == null:
		return Vector2.INF
	var r: Rect2 = b.sprite_rect()
	var inner: Rect2 = OccludedLook._sprite_rect(c).grow(-10.0)    # (well inside the coverer's picture, not its edge)
	var got := Vector2.INF
	for j in 24:
		for i in 24:
			var p := r.position + Vector2((i + 0.5) / 24.0 * r.size.x, (j + 0.5) / 24.0 * r.size.y)
			if inner.has_point(p) and OccludedLook.opaque_at(b.sprite, p) and OccludedLook.opaque_at(c, p):
				got = p          # (the lowest such point: deepest in the coverer's picture)
	return got


func _run() -> void:
	var lay: OccludedLook = g.occluded_layer
	var hall := _hall(0)
	var foe_hall := _hall(1)
	check(hall != null and foe_hall != null, "both Town Halls found")
	if hall == null or foe_hall == null:
		_end()
		return
	# 1. a Cottage right behind (north of) the hall, in the middle of its picture
	var behind := _put("cottage", 0, hall.cell + Vector2i(1, -2))
	# 2. one in the open, well south of the hall
	var open := _put("cottage", 0, hall.cell + Vector2i(8, 7))
	# 5. a plan behind the hall's other half
	var plan := _put("cottage", 0, hall.cell + Vector2i(3, -2), true)
	# 3. the enemy's Cottage behind its own hall
	var foe := _put("cottage", 1, foe_hall.cell + Vector2i(1, -2))
	for i in 20:
		await physics_frame
	await _look(hall.global_position + Vector2(0, -40), 1.6)
	lay.scan_buildings()
	check(lay.hidden_buildings.has(behind), "1. a Cottage behind the Town Hall is a silhouette (%d hidden: %s)" % [lay.hidden_buildings.size(), str(lay.hidden_buildings.map(func(e): return e.kind))])
	check(lay.bcover_of.get(behind) == hall.sprite, "   covered by the hall's picture")
	check(not lay.hidden_buildings.has(hall), "   the hall in front is not")
	check(not lay.hidden_buildings.has(open), "2. a Cottage in the open is not")
	check(not lay.hidden_buildings.has(plan), "5. a plan (ghost site) behind the hall is not")
	# 4. the click
	var p := _sil_point(lay, behind)
	check(p != Vector2.INF, "4. a point on the silhouette found")
	if p != Vector2.INF:
		check(g.entity_at(p) == behind, "   a click there picks the hidden Cottage (got %s)" % str(g.entity_at(p).kind if g.entity_at(p) else null))
		OccludedLook.on_buildings = false
		lay.scan_buildings()
		check(lay.hidden_buildings.is_empty(), "   building silhouettes off: none")
		check(g.entity_at(p) == hall, "   and the same click picks the hall in front (got %s)" % str(g.entity_at(p).kind if g.entity_at(p) else null))
		await _snap("before")
		OccludedLook.on_buildings = true
		lay.scan_buildings()
		await _snap("after")
		g.set_selection([behind])
		await _snap("after_selected")
		g.set_selection([])
	# 3. the enemy's, in the fog
	await _look(foe_hall.global_position + Vector2(0, -40), 1.6)
	lay.scan_buildings()
	check(not foe.visible, "3. the enemy Cottage is in the fog (not shown)")
	check(not lay.hidden_buildings.has(foe), "   and not a silhouette")
	g.reveal = true
	for i in 30:
		await physics_frame
	await _look(foe_hall.global_position + Vector2(0, -40), 1.6)
	lay.scan_buildings()
	check(lay.hidden_buildings.has(foe), "   seen (reveal), it is a silhouette in its colour")
	await _snap("enemy_seen")
	g.reveal = false
	# 6. cost: a crowded base (36 Cottages packed round the hall), one look
	for j in 6:
		for i in 6:
			_put("cottage", 0, hall.cell + Vector2i(-6 + i * 3, -14 + j * 3))
	await _look(hall.global_position + Vector2(0, -150), 0.7)
	var t0 := Time.get_ticks_usec()
	lay.scan_buildings()
	var us := Time.get_ticks_usec() - t0
	print("one look over a crowded base: %d us, %d hidden" % [us, lay.hidden_buildings.size()])
	check(us < 8000, "6. a look over a crowded base is cheap (%.2f ms, under 8)" % (us / 1000.0))
	_end()


func _end() -> void:
	print("building_silhouettes: %d failures" % fails)
	quit(1 if fails > 0 else 0)
