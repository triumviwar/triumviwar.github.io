extends SceneTree
## Pictures of the Clockwork build box (docs/clockwork_build_box.md): for every Clockwork building a row of its site at
## progress 5% / 40% / 70% / 90% (stages 1, 2, 3, 4 with the crate's arms) and finished, in a real game at zoom 2.
##   <outdir>/<kind>.png  (and a contact sheet by tools/clockwork/build_box_sheet.py)
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_clockwork_build_box.gd -- <outdir> [kinds]
const U := preload("res://tools/gear_test_util.gd")
const KINDS := ["clocktower", "regulator", "cog_press", "mainspring", "movement_works", "ratchet_turret", "escapement",
		"heavy_works", "cuckoo_house"]
const AT := [0.05, 0.4, 0.7, 0.9, 1.0]
var g: Game
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _open_row(cols: int, rows: int, used: Array) -> Vector2i:
	var h := U.hall(g, 0)
	for r in range(10, 90):
		for k in 24:
			var c: Vector2i = h.cell + Vector2i(Vector2.from_angle(TAU * k / 24.0) * float(r))
			var ok := true
			for y in range(c.y - rows - 10, c.y + 8):
				for x in range(c.x - 2, c.x + cols + 2):
					var cc := Vector2i(x, y)
					if not g.in_map(cc) or g.solid[g.idx(cc)] != 0 or g.cliff[g.idx(cc)] != 0 or g.ramp[g.idx(cc)] != 0:
						ok = false
						break
				if not ok:
					break
			for u in used:
				if Rect2i(u[0] - Vector2i(2, u[2] + 2), Vector2i(u[1] + 4, u[2] + 6)).intersects(Rect2i(c - Vector2i(2, rows), Vector2i(cols + 4, rows + 4))):
					ok = false
			if ok:
				return c
	return h.cell + Vector2i(0, 20)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var kinds: Array = a[1].split(",") if a.size() > 1 else KINDS
	DirAccess.make_dir_recursive_absolute(out)
	var used: Array = []
	for k in kinds:
		# (a fresh game for each building: the rows of the others stay out of the picture)
		if g:
			g.queue_free()
			await process_frame
		g = U.make(root, ["clockwork", "crown"], "", true)
		await process_frame
		await process_frame
		if g.hud:
			g.hud.visible = false
		used = []
		var sz: Vector2i = Defs.BUILDINGS[k]["size"]
		var step := sz.x + 3
		var c0 := _open_row(step * AT.size(), sz.y, used)
		used.append([c0, step * AT.size(), sz.y])
		var bs: Array = []
		for i in AT.size():
			var p: float = AT[i]
			var b := g._add_building(k, 0, c0 + Vector2i(step * i, -sz.y), p >= 1.0)
			b.seeded = true
			b.crate = ""
			b.unfold_t = -1.0
			if p < 1.0:
				b.progress = p
			b.set_physics_process(false)
			b._update_sprite()
			bs.append(b)
		var mid: Vector2 = (bs[0].center() + bs[-1].center()) * 0.5 + Vector2(0, -30)
		g.camera.position = mid
		var zz := minf(2.0, 1240.0 / (float(step * AT.size()) * Defs.TILE))
		g.camera.zoom = Vector2(zz, zz)
		for i in 30:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, k])
		print("SHOT ", k)
	quit(0)
