extends SceneTree
## THE GEAR TOWER on its own (docs/clockwork_gear_links.md "The gear tower"): a light contact sheet with no match (a match
## needs ~0.9 GB; this a fraction), for checking the tower and its cogs' teeth against the rings at several zooms. Two
## Regulator-sized rings (21 teeth), one on a plateau, one below a cliff wall drawn as a plain band; the tower between them
## in every state (built x1.0 / x1.5 / x3.0, rising, ghost, port, broken) and a sideways crossing; the rings turn and the
## cogs are turned from them by the mesh rule (GearLinks.cogs), exactly as GearNet._draw_shafts does in a game.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --path . --script res://tools/shot_gear_tower.gd -- <outdir>
var out := ""
var t := 0.0
var panels: Array = []
var shots := 0
const N := 21


class TowerPanel extends Node2D:
	var state := "built"
	var side := false            # (a sideways crossing: the cliff runs north-south)
	var diag := false            # (a crossing down and to the left, as on Ashford Crossing's main)
	var hi_rim := true
	var clock := 0.0
	var prog := 0.5

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()

	func _draw() -> void:
		var fy := Game.FIELD_Y
		var n := N
		var r := GearNet.radius_of_teeth(n)
		var rs := GearLinks.shaft_r()
		var u := Vector2(1, 0) if side else (Vector2(-0.6, 0.8) if diag else Vector2(0, 1))
		var ca := Vector2.ZERO
		var gapw := 62.0                                  # (the cliff, gear space, between the two cogs' centres)
		var cog_a := ca + u * (r + rs)
		var cog_b := cog_a + u * gapw
		var cb := cog_b + u * (rs + r)
		# the ground: the plateau, the cliff wall, the low ground (world px)
		var lip := Vector2(cog_a.x, cog_a.y * fy) + Vector2(u.x, u.y * fy) * 10.0
		if diag:
			var tg := Vector2(u.x, u.y * fy).orthogonal().normalized()
			var nn := Vector2(u.x, u.y * fy).normalized()
			draw_colored_polygon(PackedVector2Array([lip - tg * 2000 - nn * 2000, lip + tg * 2000 - nn * 2000, lip + tg * 2000, lip - tg * 2000]), Color(0.42, 0.46, 0.26))
			draw_colored_polygon(PackedVector2Array([lip - tg * 2000, lip + tg * 2000, lip + tg * 2000 + nn * 30, lip - tg * 2000 + nn * 30]), Color(0.3, 0.31, 0.3))
			draw_colored_polygon(PackedVector2Array([lip - tg * 2000 + nn * 30, lip + tg * 2000 + nn * 30, lip + tg * 2000 + nn * 2000, lip - tg * 2000 + nn * 2000]), Color(0.33, 0.37, 0.2))
		elif side:
			draw_rect(Rect2(-1000, -1000, lip.x + 1000, 2000), Color(0.42, 0.46, 0.26))
			draw_rect(Rect2(lip.x, -1000, 26, 2000), Color(0.3, 0.31, 0.3))
			draw_rect(Rect2(lip.x + 26, -1000, 1000, 2000), Color(0.33, 0.37, 0.2))
		else:
			draw_rect(Rect2(-1000, -1000, 2000, lip.y + 1000), Color(0.42, 0.46, 0.26))
			draw_rect(Rect2(-1000, lip.y, 2000, 34), Color(0.3, 0.31, 0.3))
			draw_rect(Rect2(-1000, lip.y + 34, 2000, 1000), Color(0.33, 0.37, 0.2))
		var w := TAU * float(Defs.GEAR["teeth_rate"]) / float(n)
		var pa := clock * w
		var pb := pa                                    # (same teeth, same rim speed, the same way round: through the shaft)
		var rings := [[ca, pa], [cb, pb]]
		if state == "port" or state == "broken":
			rings = [[ca, pa]] if hi_rim else [[cb, pb]]
		for rg in rings:
			var c: Vector2 = rg[0]
			GearNet.draw_plate(self, "small", n, Vector2(c.x, c.y * fy), 1.0, Color(1, 1, 1, 1))
			GearNet.draw_ring(self, "small", n, Vector2(c.x, c.y * fy), float(rg[1]), 1.0, Color(1, 1, 1, 1), true, true)
		draw_set_transform(Vector2.ZERO)
		var far := cog_b
		var rim := ca + u * r
		var mesh := {"a": [ca, r, n, pa], "b": [cb, r, n, pb], "hi": true, "prog": prog}
		if not hi_rim:
			# (the shaft belongs to the LOW building: its rim is on the low ring, the far end up on the plateau)
			rim = cb - u * r
			far = cog_a
			mesh = {"a": [cb, r, n, pb], "b": [ca, r, n, pa], "hi": false, "prog": prog}
		match state:
			"built", "rising":
				GearLinks.draw_shaft(self, rim, far, state, 0.0, Color(1, 1, 1, 1), mesh)
			"ghost":
				GearLinks.draw_shaft(self, rim, far, "ghost", 0.0, Defs.GEAR["col"]["ok"], mesh)
			"port":
				mesh.erase("b")
				GearLinks.draw_shaft(self, rim, far, "port", 0.0, Color(1, 1, 1, 1), mesh)
			"broken":
				GearLinks.draw_shaft(self, rim, far, "broken", 0.0, Color(1, 1, 1, 1), {"hi": hi_rim})
		draw_set_transform(Vector2.ZERO)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "docs/shots/clockwork_gear_links"
	DirAccess.make_dir_recursive_absolute(out)
	GearArt.BAKE_ASYNC = false
	# `-- <outdir> art=<dir>`: try painted tower pieces from a folder (link_tower_*.png, as import_link_tower.py writes them)
	# before they are imported: loaded straight from the files
	for arg in a:
		if String(arg).begins_with("art="):
			GearLinks._load_art()
			var dir := String(arg).trim_prefix("art=")
			for pr in [["link_tower_frame.png", "f"], ["link_tower_foot.png", "o"], ["link_tower_cap.png", "c"], ["link_tower_stub.png", "s"]]:
				var img := Image.load_from_file(dir.path_join(String(pr[0])))
				var tex: Texture2D = ImageTexture.create_from_image(img) if img != null else null
				match String(pr[1]):
					"f": GearLinks._frame_r = tex
					"o": GearLinks._foot_r = tex
					"c": GearLinks._cap_r = tex
					"s": GearLinks._stub_r = tex
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.1)
	bg.size = Vector2(1600, 900)
	root.add_child(bg)
	# [state, zoom, (unused), (unused), sideways, the rim's end high, rising progress]
	var specs := [
		["built", 1.5, 0, 0, "diag", true, 1.0], ["built", 1.5, 0, 0, false, true, 1.0], ["built", 3.0, 0, 0, false, true, 1.0],
		["built", 1.5, 0, 0, true, true, 1.0], ["rising", 1.5, 0, 0, false, true, 0.45], ["ghost", 1.5, 0, 0, false, false, 1.0],
		["port", 1.5, 0, 0, false, true, 1.0], ["broken", 1.5, 0, 0, false, true, 1.0],
	]
	var i := 0
	for s in specs:
		var p := TowerPanel.new()
		p.state = s[0]
		p.side = s[4] is bool and s[4]
		p.diag = s[4] is String
		p.hi_rim = s[5]
		p.prog = s[6]
		# each panel in its own 400 x 450 window, a camera on the tower's middle at the panel's zoom
		var box := SubViewportContainer.new()
		var vr := root.get_visible_rect().size
		var cell := Vector2(vr.x / 4.0, minf(vr.y, vr.x * 900.0 / 1600.0) / 2.0)
		box.position = Vector2((i % 4) * cell.x, (i / 4) * cell.y)
		box.size = cell - Vector2(4, 4)
		var vp := SubViewport.new()
		vp.size = Vector2i(box.size)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		box.add_child(vp)
		vp.add_child(p)
		var cam := Camera2D.new()
		cam.zoom = Vector2(s[1], s[1])
		var r := GearNet.radius_of_teeth(N)
		var mid := (r + GearLinks.shaft_r() + 31.0)
		cam.position = Vector2(mid, 0) if p.side else (Vector2(-0.6 * mid, 0.8 * mid * Game.FIELD_Y) if p.diag else Vector2(0, mid * Game.FIELD_Y))
		vp.add_child(cam)
		var lab := Label.new()
		lab.text = "%s x%.1f%s" % [s[0], s[1], " sideways" if p.side else (" diagonal" if p.diag else "")]
		lab.position = Vector2(6, 4)
		box.add_child(lab)
		root.add_child(box)
		panels.append(p)
		i += 1


func _process(delta: float) -> bool:
	t += delta
	if t > 1.0 and shots == 0:
		_snap("tower_sheet")
		shots = 1
	elif t > 2.6 and shots == 1:
		_snap("tower_sheet_later")
		shots = 2
	elif t > 2.8:
		return true
	return false


func _snap(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("shot ", name)
