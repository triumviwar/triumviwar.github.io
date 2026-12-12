extends SceneTree
## THE ENEMY SWAMP UNDER THE FOG (swamp-fog; the owner 2026-12-12: "in the fog of war without scouting I can see the
## enemy swamp in the mini map and in the actual game as well I shouldnt be able to see that"):
##  [unseen]    an enemy Brood Mother rooted far away: none of her swamp shows on your screen or minimap;
##  [explored]  ground explored long ago (before the swamp was there) still shows none of it (the old leak);
##  [seen]      a unit of yours goes and looks: the swamp it sees shows;
##  [memory]    it leaves, the swamp dries up meanwhile: what was seen stays drawn as it was (like a building's ghost);
##  [again]     it looks again: the dried swamp goes;
##  [own]       your own side's swamp is always shown (live);
##  [all]       full vision (reveal) shows the live swamp; the rules' grid (Game.swamp) is untouched throughout.
##   godot --headless --fixed-fps 30 --script res://tools/test_swamp_fog.gd
var main: Node
var g: Game
var fails := 0


func check(ok: bool, name: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func wait(sec: float) -> void:
	var end: float = g.clock + sec
	var n := 0
	while g.clock < end and n < int(sec * 60) + 300:
		await physics_frame
		n += 1


## [shown cells, live cells] of team t's swamp on this screen.
func counts(t: int) -> Vector2i:
	var shown := 0
	var live := 0
	for i in Game.W * Game.H:
		if g.swamp_cell_shown(t, i):
			shown += 1
		if (g.swamp[t] as PackedByteArray)[i] == 1:
			live += 1
	return Vector2i(shown, live)


## Shown cells of team t your side doesn't see now.
func shown_unseen(t: int) -> int:
	var n := 0
	for i in Game.W * Game.H:
		if g.swamp_cell_shown(t, i) and g._human_vis[i] == 0:
			n += 1
	return n


func minimap_pixels() -> int:
	var n := 0
	if g.swamp_img == null:
		return 0
	for y in Game.H:
		for x in Game.W:
			if g.swamp_img.get_pixel(x, y).a > 0.0:
				n += 1
	return n


func scout() -> Unit:
	for u in g.units:
		if u.team == 0 and not u.dead and not u.is_air():
			return u
	return null


func put(u: Unit, p: Vector2) -> void:
	u.position = p
	u.cmd_stop()
	g.note_move(u)


func _run() -> void:
	await process_frame
	main.start({"map": "hollowfen", "seed": 4242, "slots": [
		{"who": "you", "faction": "crown", "colour": 0, "side": 0},
		{"who": "easy", "faction": "brood", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	for a in g.ais:
		a.set_process(false)
	BroodNew.linger_on = true
	BroodNew.LINGER = 3.0
	var q: Unit = BroodNew.queen(g, 1)
	await wait(6.0)
	var c := counts(1)
	check(q != null and BroodNew.rooted(q) and c.y > 0, "the enemy Mother rooted, her swamp laid (%d cells)" % c.y)
	# ---- [unseen]
	check(shown_unseen(1) == 0, "[unseen] none of the enemy's swamp shows where you don't see (%d shown)" % c.x)
	g._swamp_minimap()
	check(minimap_pixels() == counts(1).x, "[unseen] the minimap shows only what is shown (%d px)" % minimap_pixels())
	# ---- [explored]: the old leak: explored ground showed the live swamp
	var ex: PackedByteArray = g.explored
	var old_ex := ex.duplicate()
	ex.fill(1)
	g.explored = ex
	g.refresh_fog()
	await wait(0.6)
	check(shown_unseen(1) == 0, "[explored] explored but unseen ground still shows none of it (%d)" % shown_unseen(1))
	g._swamp_minimap()
	check(minimap_pixels() == counts(1).x, "[explored] nor does the minimap")
	g.explored = old_ex
	# ---- [seen]
	var u := scout()
	var home := u.position
	put(u, q.position + Vector2(0, 3.5 * Game.T))
	await wait(1.0)
	put(u, q.position + Vector2(0, 3.5 * Game.T))
	await wait(0.6)
	c = counts(1)
	var seen_n := c.x
	check(seen_n > 0, "[seen] looking at it: its swamp shows (%d of %d cells)" % [c.x, c.y])
	var same := true
	for i in Game.W * Game.H:
		if g._human_vis[i] == 1 and g.swamp_cell_shown(1, i) != ((g.swamp[1] as PackedByteArray)[i] == 1):
			same = false
	check(same, "[seen] where you see, it is the live swamp")
	g._swamp_minimap()
	check(minimap_pixels() > 0, "[seen] and on the minimap (%d px)" % minimap_pixels())
	# ---- [memory]
	put(u, home)
	await wait(1.0)
	check(counts(1).x >= seen_n and shown_unseen(1) > 0, "[memory] gone: what was seen stays drawn (%d)" % counts(1).x)
	q.cmd_uproot(false)
	await wait(q.switch_time() + BroodNew.LINGER + 6.0)
	c = counts(1)
	var near := 0
	var qc := g.cell_of(q.position)
	for i in Game.W * Game.H:
		if g.swamp_cell_shown(1, i) and absi(i % Game.W - qc.x) <= 3 and absi(i / Game.W - qc.y) <= 3:
			near += 1
	check(near > 0, "[memory] her swamp dried up unseen (%d live cells), the remembered one still drawn (%d by her spot)" % [c.y, near])
	# ---- [again]
	put(u, q.position + Vector2(0, 3.5 * Game.T))
	await wait(1.0)
	put(u, q.position + Vector2(0, 3.5 * Game.T))
	await wait(0.6)
	var stale := 0
	for i in Game.W * Game.H:
		if g._human_vis[i] == 1 and g.swamp_cell_shown(1, i) and (g.swamp[1] as PackedByteArray)[i] == 0:
			stale += 1
	check(stale == 0, "[again] looked at again: the dried swamp is gone where you see (%d stale)" % stale)
	# ---- [own]: seen through the Brood's eyes its swamp is live everywhere
	g.human = 1
	g.refresh_fog()
	await wait(0.6)
	c = counts(1)
	check(c.x == c.y, "[own] your own swamp: all of it shown (%d / %d)" % [c.x, c.y])
	g.human = 0
	g.refresh_fog()
	await wait(0.6)
	# ---- [all]
	pass
	await wait(6.0)
	g.reveal = true
	g.refresh_fog()
	c = counts(1)
	check(c.x == c.y, "[all] full vision: the live swamp (%d / %d)" % [c.x, c.y])
	g.reveal = false
	print("swamp fog: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
