class_name WWMarks
extends Control
## THE WORLD WAR's MAP LAYER (docs/world_war_revamp.md), drawn on top of WWMap (which keeps the land, the regions and
## the camera): every SETTLEMENT as a little badge with its tier, its buildings when zoomed in (and a ring while
## something is being built), the ARMIES as BANNER figures (a pole, the side's flag and emblem, the strength on a
## plaque, a gold ring while it may still march, a hero's star, veteran chevrons), and the chosen army's MOVEMENT
## RANGE: the steps it costs to each region it can reach, and the route to the region under the pointer (or chosen).

var map: WWMap
var reach := {}                     # the chosen army's range (WWWar.reach), set by the page
var hidden_for := ""                # the side looking at the map (an army under a Mist Toad fog shows "?" to others)
var walk_leader := ""               # (rules version 6) the Brood leader being walked: reach is its range
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.draw.connect(queue_redraw)
	map.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and not reach.is_empty():
			queue_redraw())


func _process(dt: float) -> void:
	_t += dt


func _draw() -> void:
	if map == null or map.war == null:
		return
	var w := map.war
	var zoom_k := map.zoom / maxf(0.001, map.min_zoom())
	var font := UiStyle.bold_font()
	var pc: bool = Settings.pc()
	# settlements
	if w.settled():
		for rid in w.d["regions"]:
			var p := map.town_screen(rid)
			if p.x < -40 or p.y < -40 or p.x > size.x + 40 or p.y > size.y + 40:
				continue
			_settlement(w, rid, p, zoom_k, font)
	# THE CLOCKWORK'S CHAIN (rules version 6): a region cut off from its capital and every Mainspring
	for rid in w.cut_regions("clockwork"):
		_cut_mark(map.town_screen(rid))
	# the movement range
	if not reach.is_empty():
		_range(w, font)
	# the armies
	for a in w.d["armies"].values():
		_banner(w, a, font, pc)
	# THE BROOD'S LEADERS (rules version 6): the Mother and the Sires as pieces (free: by the town; leading: on the banner)
	if w.has_leaders("brood"):
		var by_place := {}
		for l in w.leaders_of("brood"):
			var aid := String(l.get("army", ""))
			var key := ("a:" + aid) if aid != "" else ("r:" + String(l["at"]))
			var k := int(by_place.get(key, 0))
			by_place[key] = k + 1
			var base := map.army_screen(w.army(aid)) + Vector2(-16, -26) if aid != "" else map.town_screen(String(l["at"])) + Vector2(14, 10)
			_leader_piece(w, l, base + Vector2(k * 15, 0), font)


func _settlement(w: WWWar, rid: String, p: Vector2, zoom_k: float, font: Font) -> void:
	var o := w.owner(rid)
	var reg: Dictionary = w.d["regions"][rid]
	var t := w.tier(rid)
	if zoom_k < (3.0 if o == "" else 1.4):
		return
	var r := (6.0 + t * 1.1) * clampf(0.8 + zoom_k * 0.08, 0.9, 1.4)
	var c := p + Vector2(-13 - r, -2)
	WWIcons.draw(self, WWBuild.main_id(o), c, r, true, o == "")
	# tier pips under it
	for i in t:
		draw_circle(c + Vector2(-r + 3 + i * 4.2, r + 3), 1.6, Color(1, 0.85, 0.35))
	var cons: Dictionary = reg.get("cons", {})
	if not cons.is_empty():
		var td := WWBuild.tier_of(o, String(cons["b"]), int(cons["t"]))
		var tot := maxf(1.0, float(td.get("turns", 1)))
		var done := 1.0 - float(cons["left"]) / tot
		draw_arc(c, r + 3, -PI / 2, -PI / 2 + TAU * maxf(0.08, done), 24, Color(1, 0.85, 0.3), 2.0, true)
		WWIcons.glyph(self, "build", c + Vector2(r * 0.9, -r * 0.9), 5.0, Color(1, 0.9, 0.6))
	# the buildings, close up
	if zoom_k >= 3.2 and o != "":
		var sl: Array = reg.get("slots", [])
		var cs := clampf(zoom_k * 1.6, 6.0, 9.0)
		for i in sl.size():
			var q := p + Vector2(-8 + i * (cs * 2.2), 22)
			WWIcons.draw(self, String(sl[i]["b"]), q, cs)


func _range(w: WWWar, font: Font) -> void:
	var a := w.army(map.selected_army)
	if a.is_empty() and walk_leader != "" and not w.leader(walk_leader).is_empty():
		_leader_range(w, w.leader(walk_leader), font)
		return
	if a.is_empty():
		return
	# the target under the pointer (or the chosen region)
	var hover := ""
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, size).has_point(mp):
		var rid := map.region_at(map.to_mapp(mp))
		if reach.has(rid):
			hover = rid
	if hover == "" and reach.has(map.selected_region):
		hover = map.selected_region
	for rid in reach:
		var p := map.town_screen(rid)
		var cost := int(reach[rid]["cost"])
		var end := bool(reach[rid]["end"])
		var foe := w.owner(rid) != String(a["f"]) or w.armies_at(rid).any(func(x) -> bool: return String(x["f"]) != String(a["f"]))
		var col := Color(0.85, 0.25, 0.2) if foe else (Color(0.25, 0.6, 0.9) if bool(reach[rid]["sea"]) else Color(0.3, 0.7, 0.3))
		var c := p + Vector2(10, -16)
		draw_circle(c, 8.0, Color(col, 0.9))
		draw_arc(c, 8.0, 0, TAU, 16, Color(0.1, 0.08, 0.06), 1.2, true)
		var s := "!" if foe else str(cost)
		var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, c + Vector2(-sw * 0.5, 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		if end and not foe:
			pass
	if hover != "":
		var path := w.path_to(String(a["id"]), hover)
		var prev := map.army_screen(a)
		var k := 0
		for step in path:
			var nxt := map.town_screen(String(step))
			_arrow(prev, nxt, Color(1, 0.88, 0.3, 0.95), k == path.size() - 1)
			prev = nxt
			k += 1


func _arrow(a: Vector2, b: Vector2, col: Color, head: bool) -> void:
	var d := b - a
	var n := int(d.length() / 9.0)
	for i in n:
		if i % 2 == 0:
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), Color(0, 0, 0, 0.45), 5.0, true)
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 3.0, true)
	if head and d.length() > 1.0:
		var u := d.normalized()
		var tip := b - u * 6.0
		var side := Vector2(-u.y, u.x)
		draw_colored_polygon(PackedVector2Array([tip, tip - u * 12 + side * 7, tip - u * 12 - side * 7]), col)


## An army as a BANNER: a pole from the token's foot, the side's flag with its emblem, a plaque with its strength.
func _banner(w: WWWar, a: Dictionary, font: Font, pc: bool) -> void:
	var p := map.army_screen(a)
	if p.x < -50 or p.y < -60 or p.x > size.x + 50 or p.y > size.y + 50:
		return
	var f := String(a["f"])
	var col: Color = ColourAccess.faction(f, WWRules.COLOUR[f])
	var s := map.token_r / 13.0
	var foot := p + Vector2(0, 11) * s
	var top := p + Vector2(0, -20) * s
	var mine := f == w.current() and w.is_human(f) and not bool(a["moved"])
	var chosen := String(a["id"]) == map.selected_army
	# shadow and the glow of an army that may still march
	draw_circle(foot + Vector2(3, 2) * s, 6.0 * s, Color(0, 0, 0, 0.3))
	if chosen:
		draw_arc(p, 19.0 * s, 0, TAU, 32, Color(1, 1, 1, 0.95), 3.0, true)
	elif mine:
		draw_arc(p, 19.0 * s, 0, TAU, 32, Color(1, 0.85, 0.25, 0.55 + 0.4 * sin(_t * 3.0)), 2.4, true)
	# the pole
	draw_line(foot, top, Color(0.25, 0.17, 0.08), 2.6 * s, true)
	draw_circle(top, 2.4 * s, Color(1, 0.84, 0.3))
	# the flag (swallowtail), waving a little
	var wv := sin(_t * 2.5 + float(String(a["id"]).hash() % 7)) * 1.5 * s
	var fl := PackedVector2Array([top + Vector2(1, 1) * s, top + Vector2(22, 1 + wv) * s, top + Vector2(17, 8.5) * s,
		top + Vector2(22, 16 + wv) * s, top + Vector2(1, 16) * s])
	draw_colored_polygon(fl, col)
	fl.append(fl[0])
	draw_polyline(fl, Color(0.08, 0.06, 0.04, 0.9), 1.2, true)
	WWIcons.emblem(self, f, top + Vector2(9, 8.5) * s, 5.2 * s, Color(1, 0.93, 0.75))
	# the strength on a plaque (a fog hides it from the others)
	var v := w.army_value(a)
	var txt := str(v) if v < 1000 else "%.1fk" % (v / 1000.0)
	if hidden_for != "" and f != hidden_for and w.settled() and w.owner(String(a["at"])) == f \
			and WWBuild.any_flag(w.d["regions"][String(a["at"])], f, "hide"):
		txt = "?"
	var fs := 10 if pc else 12
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pr := Rect2(foot + Vector2(-tw * 0.5 - 4, 1), Vector2(tw + 8, fs + 4))
	draw_rect(pr, Color(0.1, 0.08, 0.06, 0.88))
	draw_rect(pr, col.lightened(0.2), false, 1.0)
	draw_string(font, pr.position + Vector2(4, fs + 0.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	# a hero's star, veteran chevrons, the movement points left
	if not w.heroes_with(String(a["id"])).is_empty():
		_star(top + Vector2(-6, 2) * s, 4.5 * s)
	for i in int(a.get("vet", 0)):
		var c := top + Vector2(-6, 9 + i * 4) * s
		draw_polyline(PackedVector2Array([c + Vector2(-3, -1.5), c, c + Vector2(3, -1.5)]), Color(1, 0.85, 0.3), 1.6)
	if mine and w.settled():
		var mp := w.mp_of(a)
		for i in mp:
			draw_circle(pr.position + Vector2(pr.size.x + 4 + i * 5, pr.size.y * 0.5), 2.0, Color(0.6, 0.95, 0.5))


func _star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color(1, 0.85, 0.3))


## A Brood leader as a piece: its RTS portrait in a disc, its tier as pips, a gold ring while it may still walk.
func _leader_piece(w: WWWar, l: Dictionary, c: Vector2, font: Font) -> void:
	if c.x < -30 or c.y < -30 or c.x > size.x + 30 or c.y > size.y + 30:
		return
	var r := 8.5 if Settings.pc() else 10.0
	var col: Color = ColourAccess.faction("brood", WWRules.COLOUR["brood"])
	draw_circle(c + Vector2(2, 2), r, Color(0, 0, 0, 0.35))
	draw_circle(c, r, col.darkened(0.45))
	var tx := WWIcons.rts_tex(String(l["kind"]))
	if tx != null:
		draw_texture_rect(tx, Rect2(c - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), false)
	var ring := Color(0.1, 0.08, 0.06)
	var may := w.current() == "brood" and w.is_human("brood") and String(l.get("army", "")) == "" and int(l.get("mp", 0)) > 0
	if String(l["id"]) == walk_leader:
		ring = Color.WHITE
	elif may:
		ring = Color(1, 0.85, 0.25, 0.55 + 0.4 * sin(_t * 3.0))
	draw_arc(c, r, 0, TAU, 20, ring, 2.0, true)
	for i in int(l.get("t", 1)):
		draw_circle(c + Vector2(-r * 0.6 + i * 4.0, r + 2.5), 1.5, Color(1, 0.85, 0.35))
	if not (l.get("grow", {}) as Dictionary).is_empty():
		WWIcons.glyph(self, "build", c + Vector2(r * 0.8, -r * 0.8), 4.0, Color(1, 0.9, 0.6))


## A region of the Clockwork cut off from its chain: a gear with a red stroke through it.
func _cut_mark(p: Vector2) -> void:
	if p.x < -20 or p.y < -20 or p.x > size.x + 20 or p.y > size.y + 20:
		return
	var c := p + Vector2(12, -12)
	draw_circle(c, 7.5, Color(0.12, 0.08, 0.06, 0.9))
	WWIcons.glyph(self, "cog_press", c, 6.0, Color(0.85, 0.7, 0.45))
	draw_arc(c, 7.5, 0, TAU, 16, Color(0.9, 0.2, 0.15), 1.8, true)
	draw_line(c + Vector2(-5.5, 5.5), c + Vector2(5.5, -5.5), Color(0.95, 0.2, 0.15), 2.2, true)


## The walking leader's range: each region with its steps, the route to the one under the pointer.
func _leader_range(w: WWWar, l: Dictionary, font: Font) -> void:
	var hover := ""
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, size).has_point(mp):
		var rid := map.region_at(map.to_mapp(mp))
		if reach.has(rid):
			hover = rid
	if hover == "" and reach.has(map.selected_region):
		hover = map.selected_region
	for rid in reach:
		var c := map.town_screen(rid) + Vector2(10, -16)
		var col := Color(0.25, 0.6, 0.9) if bool(reach[rid]["sea"]) else Color(0.3, 0.7, 0.3)
		draw_circle(c, 8.0, Color(col, 0.9))
		draw_arc(c, 8.0, 0, TAU, 16, Color(0.1, 0.08, 0.06), 1.2, true)
		var s := str(int(reach[rid]["cost"]))
		var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, c + Vector2(-sw * 0.5, 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	if hover != "":
		var path: Array = [hover]
		while reach.has(String(path[0])) and String(reach[String(path[0])]["prev"]) != String(l["at"]):
			path.push_front(String(reach[String(path[0])]["prev"]))
		var prev := map.town_screen(String(l["at"]))
		for i in path.size():
			var nxt := map.town_screen(String(path[i]))
			_arrow(prev, nxt, Color(0.6, 1, 0.5, 0.95), i == path.size() - 1)
			prev = nxt
