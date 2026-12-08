extends SceneTree
## UNIT SIZES (the owner's backlog "UNIT SIZES", 2026-12-06; docs/unit_sizes.md): every unit of the three factions (and the
## campaign's people) measured as the game draws it, and contact sheets of them standing on their feet at one scale.
##   xvfb-run -a -s "-screen 0 2400x1000x24" godot --rendering-driver opengl3 --resolution 2400x1000 --fixed-fps 30 \
##       --script res://tools/shot_unit_sizes.gd -- /abs/out/dir [only:measure|sheets]
## MEASURE: each unit alone on an empty patch of ground, a picture without it and one with it (facing east, then south):
## both pictures are saved (out/raw/) with its feet's spot and the zoom in out/unit_sizes_raw.json, with the sprite's own
## size (the opaque box of its idle strip's first frame x art_scale). Then `python3 tools/unit_sizes_measure.py out`
## finds what changed (numbers in game px from the feet) and writes out/unit_sizes.json and out/unit_sizes.tsv; the
## sheets (only:sheets) read that.
## SHEETS: rows of units facing south-east at one scale, each row opening with the Musketeer and a horse, a height ruler
## (10 px lines, 33 px = a man helmet to soles), name and measured height under each; then the pairs sheets.
## Nothing in the game is changed: units are spawned, looked at and taken away.
var main: Node
var g
var out := ""
var only := ""
var ids_only: PackedStringArray = []      # ids:a,b measures only these (a quick check)
var t := 0.0
var started := false
var zoom_m := 2.5         # camera zoom while measuring (zoom:1.2 for the biggest: the Brood Mother is 240 px tall)
const ZOOM_S := 2.0       # ... on the sheets
const ME := 1             # the side the units are made for (the player is side 0: its fog never hides them)

## [id, kind, label, extras]: extras {"armour": true, "deploy": true, "stage": n, "role": r}
const CROWN := [
	["labourer", "labourer", "Labourer", {}],
	["musketeer", "musketeer", "Musketeer", {}],
	["guardsman", "musketeer", "Guardsman", {"armour": true}],
	["dismounted", "dismounted", "Officer", {}],
	["gun_crewman", "gun_crewman", "Gun Crewman", {}],
	["band", "band", "Drummer", {}],
	["band_fifer", "band_fifer", "Fifer", {}],
	["band_piper", "band_piper", "Piper", {}],
	["missionary", "missionary", "Missionary", {}],
	["horse", "horse", "Horse", {}],
	["messenger", "messenger", "Messenger", {}],
	["horseman", "cuirassier", "Horseman", {}],
	["cuirassier", "cuirassier", "Cuirassier", {"armour": true}],
	["dragoon", "dragoon", "Dragoon", {}],
	["mounted_missionary", "mounted_missionary", "Mounted Missionary", {}],
	["powder_wagon", "powder_wagon", "Powder Wagon", {}],
	["cannon", "cannon", "Field Cannon (limbered)", {}],
	["cannon_set", "cannon", "Field Cannon (set)", {"deploy": true}],
	["mortar", "mortar", "Mortar (limbered)", {}],
	["mortar_set", "mortar", "Mortar (set)", {"deploy": true}],
	["balloon", "balloon", "Observation Balloon", {}],
]
const CLOCK := [
	["winder", "winder", "Winder", {}],
	["clock_soldier", "clock_soldier", "Clock Soldier", {}],
	["springer", "springer", "Springer", {}],
	["netter", "netter", "Netter", {}],
	["pendulum", "pendulum", "Pendulum", {}],
	["ballista", "ballista", "Spring Ballista", {}],
	["great_winder", "great_winder", "Great Winder", {}],
	["brass_serpent", "brass_serpent", "Brass Serpent", {}],
	["cuckoo", "cuckoo", "Swift", {}],
	["ticking_owl", "ticking_owl", "Ticking Owl", {}],
]
const BROOD := [
	["grub", "grub", "Grub", {}],
	["raptor", "raptor", "Raptors", {}],
	["spitter", "spitter", "Spitters", {}],
	["tyrant_challenger", "tyrant_challenger", "Tyrant Challenger", {}],
	["venom_challenger", "venom_challenger", "Venom Challenger", {}],
	["brute", "brute", "Brute", {}],
	["mist_toad", "mist_toad", "Mist Toad", {}],
	["brood_egg", "brood_egg", "Egg", {}],
	["food_pile", "food_pile", "Food Pile", {}],
	["rootmaw", "rootmaw", "Rootmaw", {}],
	["mound_turtle", "mound_turtle", "Mound Turtle", {}],
	["dilophosaurus", "dilophosaurus", "Venom Sire", {}],
	["tyrannosaur", "tyrannosaur", "Tyrant Sire", {}],
	["mother_1", "brood_mother", "Brood Mother st.1", {"stage": 0}],
	["mother_2", "brood_mother", "Brood Mother st.2", {"stage": 1}],
	["mother_3", "brood_mother", "Brood Mother st.3", {"stage": 2}],
	["hatchlings", "hatchlings", "Hatchlings", {}],
	["skywing", "skywing", "Skywing", {}],
	["storm_challenger", "storm_challenger", "Storm Challenger", {}],
	["pterodactyl", "pterodactyl", "Storm Sire", {}],
]
const CAMPAIGN := [
	["pikeman", "pikeman", "Pikeman", {}],
	["r_militia", "musketeer", "Rebel militia", {"role": "militia"}],
	["r_pikeman", "pikeman", "Rebel pikeman", {"role": "pikeman"}],
	["r_torch", "labourer", "Torch-bearer", {"role": "torch"}],
	["r_varenne", "dismounted", "Varenne", {"role": "varenne"}],
	["cage_cart", "powder_wagon", "Cage cart", {"role": "cage_cart"}],
	["young_sire", "tyrannosaur", "Young Sire (x0.55)", {"role": "young_sire"}],
	["linnea", "brood_mother", "Linnea (x0.3)", {"role": "linnea"}],
	["grown_mother", "brood_mother", "Grown Mother (x0.5)", {"role": "grown_mother"}],
]
## the pairs (real-world comparisons): ids from the lists above
const PAIRS := [
	["wagon_v_cannon", ["musketeer", "horse", "powder_wagon", "cannon", "cannon_set", "mortar"]],
	["men", ["musketeer", "clock_soldier", "winder", "labourer", "tyrant_challenger", "raptor"]],
	["riders", ["musketeer", "horse", "horseman", "brute", "pendulum", "netter"]],
	["big", ["musketeer", "horse", "great_winder", "brass_serpent", "ballista", "tyrannosaur"]],
	["mothers", ["musketeer", "horse", "mother_1", "mother_2", "mother_3"]],
	["fathers", ["musketeer", "horse", "rootmaw", "mound_turtle", "dilophosaurus", "tyrannosaur", "pterodactyl"]],
]

var res := {}        # id -> the numbers
var area := Vector2i(-1, -1)
var area_m := Vector2i(-1, -1)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only:"):
			only = a.substr(5)
		elif a.begins_with("zoom:"):
			zoom_m = float(a.substr(5))
		elif a.begins_with("ids:"):
			ids_only = a.substr(4).split(",")
		else:
			out = a
	DirAccess.make_dir_recursive_absolute(out + "/raw")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(delta: float) -> bool:
	t += delta
	if t > 0.2 and main.game == null:
		main.start({"map": "kingsfield", "seed": 4242, "slots": [
			{"who": "you", "faction": "crown", "colour": 0, "side": 0},
			{"who": "easy", "faction": "crown", "colour": 1, "side": 0},
			{"who": "easy", "faction": "brood", "colour": 2, "side": 1}]})
		return false
	if main.game == null:
		return false
	g = main.game
	if g.hud:
		g.hud.countdown = 0.0
	paused = false
	if not started and t > 1.0:
		started = true
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		_run()
	return false


func _flat(x: int, y: int, w: int, h: int) -> bool:
	if x < 2 or y < 2 or x + w > g.W - 2 or y + h > g.H - 2:
		return false
	var h0: int = g.height[g.idx(Vector2i(x, y))]
	for yy in h:
		for xx in w:
			var c := Vector2i(x + xx, y + yy)
			var i: int = g.idx(c)
			if g.solid[i] != 0 or g.ramp[i] != 0 or g.height[i] != h0:
				return false
	return true


## the first flat, empty, open rectangle of w x h tiles away from the start spots (scanning in steps)
func _open_area(w: int, h: int) -> Vector2i:
	var starts: Array = []
	for b in g.buildings:
		starts.append(b.center())
	for y in range(4, g.H - h - 4, 2):
		for x in range(4, g.W - w - 4, 2):
			if not _flat(x, y, w, h):
				continue
			var p: Vector2 = g.cell_center(Vector2i(x + w / 2, y + h / 2))
			var ok := true
			for s in starts:
				if p.distance_to(s) < 900.0:
					ok = false
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _all() -> Array:
	return CROWN + CLOCK + BROOD + CAMPAIGN


func _entry(id: String) -> Array:
	for e in _all():
		if e[0] == id:
			return e
	return []


func _spawn(e: Array, pos: Vector2, face: Vector2) -> Unit:
	var x: Dictionary = e[3]
	var u: Unit = g._add_unit(String(e[1]), ME, pos)
	u.visible = true
	if x.has("role"):
		Rebels.apply(u, String(x["role"]))
	if x.get("armour", false):
		u.put_on_armour()
	if x.has("stage"):
		u.nb["stage"] = int(x["stage"])
		BroodNew.apply_stage(u)
	if x.get("deploy", false):
		u.tesla_mode = "deployed"
	u.hold_fire = true
	u.facing = face
	return u


func _shot() -> Image:
	await process_frame
	await process_frame
	return root.get_viewport().get_texture().get_image()


## Saves the two pictures round `c` (its feet on the screen; z = screen px per game px) for tools/unit_sizes_measure.py,
## which finds what changed (numpy: GDScript is far too slow for a million pixels a picture).
func _save_pair(name: String, a: Image, b: Image, c: Vector2, z: float) -> Dictionary:
	var R := int(330 * z)
	var x0 := maxi(0, int(c.x) - R)
	var x1 := mini(a.get_width() - 1, int(c.x) + R)
	var y0 := maxi(0, int(c.y) - R)
	var y1 := mini(a.get_height() - 1, int(c.y) + int(60 * z))
	var r := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
	a.get_region(r).save_png(out + "/raw/" + name + "_a.png")
	b.get_region(r).save_png(out + "/raw/" + name + "_b.png")
	return {"raw": name, "cx": c.x - x0, "cy": c.y - y0, "z": z}


## the opaque box of a strip's first frame, in game px (x art_scale), from the anchor
func _sprite_box(u: Unit, key: String) -> Dictionary:
	var info: Dictionary = ArtData.UNITS.get(u.art, {})
	if info.is_empty():
		return {}
	var path := "res://assets/units/%s/%s.png" % [u.art, key]
	if not ResourceLoader.exists(path):
		return {}
	var tx: Texture2D = load(path)
	var img := tx.get_image()
	if img.is_compressed():
		img.decompress()
	var n := int((info["frames"] as Dictionary).get(key, 1))
	var cw := img.get_width() / maxi(1, n)
	var cell: Vector2i = info["cell"]
	var anc: Vector2 = info["anchor"]
	var extra := img.get_height() - cell.y
	var fr := img.get_region(Rect2i(0, 0, cw, img.get_height()))
	var r := fr.get_used_rect()
	var sc := float(u.d.get("art_scale", 1.0))
	return {"strip": key, "cell": [cell.x, cell.y], "anchor": [anc.x, anc.y], "scale": sc,
		"w": r.size.x * sc, "h": r.size.y * sc, "top": (anc.y + extra - r.position.y) * sc}


func _run() -> void:
	g.reveal = true
	g.hud.visible = false
	area_m = _open_area(22, 14)
	area = _open_area(40, 18)
	print("areas: measure %s sheet %s" % [area_m, area])
	if area_m.x < 0:
		print("FAIL no open area")
		quit()
		return
	if only != "sheets":
		await _measure()
	else:
		var f := FileAccess.open(out + "/unit_sizes.json", FileAccess.READ)      # (written by tools/unit_sizes_measure.py)
		res = JSON.parse_string(f.get_as_text())
	if only != "measure":
		await _sheets()
	quit()


func _measure() -> void:
	var cam: Camera2D = g.camera
	cam.zoom = Vector2(zoom_m, zoom_m)
	var mid: Vector2 = g.cell_center(area_m + Vector2i(11, 9))
	cam.position = mid - Vector2(0, 60.0 * 2.5 / zoom_m)
	for e in _all():
		if not ids_only.is_empty() and not ids_only.has(String(e[0])):
			continue
		var o := {"id": e[0], "kind": e[1], "label": e[2]}
		var d: Dictionary = Defs.UNITS[e[1]]
		o["faction"] = String(d.get("faction", ""))
		o["air"] = bool(d.get("air", false))
		for face in [["e", Vector2(1, 0.02)], ["s", Vector2(0.02, 1)], ["se", Vector2(1, 1).normalized()]]:
			await create_timer(0.15).timeout
			var a: Image = await _shot()
			var u := _spawn(e, mid, face[1])
			await create_timer(0.45).timeout
			if is_instance_valid(u):
				u.facing = face[1]
			await create_timer(0.15).timeout
			if not is_instance_valid(u) or u.dead:
				o[face[0]] = {"n": 0, "gone": true}
				continue
			var b: Image = await _shot()
			# (where its feet are in the picture: from the camera's real centre, its zoom and the window's stretch; the
			# canvas transform alone was off by the content scale)
			var vis: Vector2 = root.get_visible_rect().size
			var st: float = float(b.get_width()) / vis.x
			var zs: float = cam.zoom.x * st
			var c: Vector2 = (u.global_position - cam.get_screen_center_position()) * zs + Vector2(b.get_width(), b.get_height()) / 2.0
			o[face[0]] = _save_pair(String(e[0]) + "_" + String(face[0]), a, b, c, zs)
			if face[0] == "e" and is_instance_valid(u):
				o["radius"] = u.radius
				o["art"] = u.art
				o["art_scale"] = float(u.d.get("art_scale", 1.0))
				o["sprite_e"] = _sprite_box(u, "idle_e")
				o["sprite_s"] = _sprite_box(u, "idle_s")
				o["anim"] = u.anim + "_" + u.anim_dir
			if is_instance_valid(u) and not u.dead:
				g.consume_unit(u)
		res[e[0]] = o
		print("measured %s" % e[0])
	var f := FileAccess.open(out + "/unit_sizes_raw.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "\t"))
	f.close()


## the ruler and the names, drawn over the ground on the sheet
class Marks extends Node2D:
	var base_y := 0.0
	var x0 := 0.0
	var x1 := 0.0
	var tags: Array = []        # [x, text, text2]
	var title := ""

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		draw_rect(Rect2(x0 - 40, base_y - 340, x1 - x0 + 80, 410), Color(0.10, 0.11, 0.12, 0.78))
		for k in range(0, 34):
			var y := base_y - k * 10.0
			var col := Color(1, 1, 1, 0.10 if k % 5 != 0 else 0.22)
			draw_line(Vector2(x0 - 30, y), Vector2(x1 + 30, y), col, 0.5)
			if k % 5 == 0:
				draw_string(f, Vector2(x0 - 38, y - 1), "%d" % (k * 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.7))
		draw_line(Vector2(x0 - 30, base_y - 33), Vector2(x1 + 30, base_y - 33), Color(1.0, 0.85, 0.3, 0.55), 0.6)
		draw_string(f, Vector2(x1 + 4, base_y - 35), "33 = a man", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.85, 0.3, 0.9))
		draw_line(Vector2(x0 - 30, base_y), Vector2(x1 + 30, base_y), Color(1, 1, 1, 0.5), 0.8)
		draw_string(f, Vector2(x0 - 30, base_y - 328), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.95))
		for i in tags.size():
			var tg: Array = tags[i]
			var dy := 0.0 if i % 2 == 0 else 22.0       # (every other name a line lower: narrow units' names don't run together)
			draw_line(Vector2(tg[0], base_y + 2), Vector2(tg[0], base_y + 17 + dy), Color(1, 1, 1, 0.25), 0.5)
			draw_string(f, Vector2(tg[0] - 50, base_y + 26 + dy), String(tg[1]), HORIZONTAL_ALIGNMENT_CENTER, 100, 7, Color(1, 1, 1, 0.95))
			draw_string(f, Vector2(tg[0] - 50, base_y + 35 + dy), String(tg[2]), HORIZONTAL_ALIGNMENT_CENTER, 100, 6, Color(0.75, 0.9, 1.0, 0.9))


func _width_of(id: String) -> float:
	var o: Dictionary = res.get(id, {})
	var se: Dictionary = o.get("se", {})
	return maxf(float(se.get("left", 12)) + float(se.get("right", 12)), 24.0)


func _sheet(name: String, title: String, ids: Array) -> void:
	var cam: Camera2D = g.camera
	# (a row with a Brood Mother or a Tyrant Sire in it is drawn smaller, so they fit the picture: the ruler says the size)
	var tallest := 0.0
	for id in ids:
		var oo: Dictionary = res.get(id, {})
		tallest = maxf(tallest, float((oo.get("s", {}) as Dictionary).get("top", 0)))
	var zs := ZOOM_S if tallest <= 170.0 else 1.25
	cam.zoom = Vector2(zs, zs)
	var vw: float = root.get_visible_rect().size.x / zs
	var base: Vector2 = g.cell_center(area + Vector2i(2, 12))
	var x := base.x + 50.0
	var placed: Array = []
	var marks := Marks.new()
	marks.z_index = -1
	marks.base_y = base.y
	marks.x0 = base.x + 10.0
	marks.title = title
	g.world.add_child(marks)
	for id in ids:
		var e := _entry(id)
		var o: Dictionary = res.get(id, {})
		var se: Dictionary = o.get("se", {})
		var l := maxf(float(se.get("left", 14)), 14.0)
		var r := maxf(float(se.get("right", 14)), 14.0)
		x += l
		var u := _spawn(e, Vector2(x, base.y), Vector2(1, 1).normalized())
		u.set_meta("sheet_at", Vector2(x, base.y))
		placed.append(u)
		var E: Dictionary = o.get("e", {})
		var hgt := float(E.get("top", 0)) if not o.get("air", false) else float(E.get("h", 0))
		marks.tags.append([x, String(e[2]), ("%d px tall" % int(round(hgt))) + (" (air)" if o.get("air", false) else "")])
		x += r + 34.0
	marks.x1 = x
	marks.queue_redraw()
	cam.position = Vector2(base.x - 40.0 + vw / 2.0, base.y - 110.0 * ZOOM_S / zs)        # (the row starts at the left edge)
	await create_timer(0.25).timeout
	# (frozen where they were put: workers go to work, horses wander, musicians fall in together; a frozen unit keeps
	# the picture it had, its idle facing south-east)
	for u in placed:
		if is_instance_valid(u):
			u.facing = Vector2(1, 1).normalized()
			u.global_position = u.get_meta("sheet_at")
	await create_timer(0.15).timeout
	for u in placed:
		if is_instance_valid(u):
			u.global_position = u.get_meta("sheet_at")
			u.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(0.3).timeout
	var img: Image = await _shot()
	var st: float = float(img.get_width()) / root.get_visible_rect().size.x
	var cx := int(clampf((x - base.x + 100.0) * zs * st, 400, img.get_width()))
	var c := img.get_region(Rect2i(0, 0, mini(cx, img.get_width()), img.get_height()))
	c.save_png(out + "/" + name + ".png")
	print("wrote %s/%s.png (%d units)" % [out, name, ids.size()])
	for u in placed:
		if is_instance_valid(u) and not u.dead:
			g.consume_unit(u)
	marks.queue_free()
	await create_timer(0.2).timeout


func _rows(prefix: String, title: String, list: Array) -> void:
	var lim: float = root.get_visible_rect().size.x / ZOOM_S - 140.0
	var row: Array = ["musketeer", "horse"]
	var w := _width_of("musketeer") + _width_of("horse") + 44.0
	var n := 1
	for e in list:
		if e[0] == "musketeer" or e[0] == "horse":
			continue
		if e[0] == "food_pile":
			continue      # (it goes at once without a Brood to eat it: measured only, see the doc)
		var ew := _width_of(e[0]) + 34.0
		if w + ew > lim and row.size() > 2:
			await _sheet("%s_%d" % [prefix, n], "%s (%d)" % [title, n], row)
			n += 1
			row = ["musketeer", "horse"]
			w = _width_of("musketeer") + _width_of("horse") + 44.0
		row.append(e[0])
		w += ew
	await _sheet("%s_%d" % [prefix, n], "%s (%d)" % [title, n], row)


func _sheets() -> void:
	if area.x < 0:
		area = area_m
	await _rows("crown", "THE CROWN", CROWN)
	await _rows("clockwork", "THE CLOCKWORK", CLOCK)
	await _rows("brood", "THE BROOD", BROOD)
	await _rows("campaign", "CAMPAIGN PEOPLE", CAMPAIGN)
	for p in PAIRS:
		await _sheet("pair_" + String(p[0]), String(p[0]).replace("_", " ").to_upper(), p[1])
