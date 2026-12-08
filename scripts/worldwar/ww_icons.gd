class_name WWIcons
extends RefCounted
## THE WORLD WAR's ICONS (docs/world_war_revamp.md): stand-ins drawn in code, sharp at any size, until the painted
## sheets come (the ChatGPT prompts are in the doc). Every building chain of every side, the settlements, and the
## little signs of the panels (gold, order, defence, soldiers, mending, building, time, movement, locked...).
##   WWIcons.draw(canvas_item, id, centre, radius, tile := true)   a tile in the chain's category colour + its glyph
##   WWIcons.glyph(canvas_item, id, centre, radius, colour)        only the glyph
## WWIcons.Icon is a Control that draws one (for the panels).

const INK := Color(0.16, 0.12, 0.08)
const PAPER := Color(0.98, 0.93, 0.8)


class Icon extends Control:
	var id := ""
	var tile := true
	var dim := false
	var pips := 0                   # small marks along the bottom (a building's tier)
	var pips_max := 0
	var progress := -1.0            # a ring round it (a construction under way: 0..1)

	func _init(i := "", px := 40.0, with_tile := true) -> void:
		id = i
		tile = with_tile
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		WWIcons.draw(self, id, c, r * 0.92, tile, dim)
		if pips_max > 0:
			var w := r * 0.28
			var x0 := c.x - (pips_max - 1) * w * 0.6
			for i in pips_max:
				var p := Vector2(x0 + i * w * 1.2, c.y + r * 0.78)
				draw_circle(p, w * 0.42, Color(1, 0.86, 0.35) if i < pips else Color(0, 0, 0, 0.55))
				draw_arc(p, w * 0.42, 0, TAU, 12, INK, 1.0, true)
		if progress >= 0.0:
			draw_arc(c, r * 0.98, -PI / 2, -PI / 2 + TAU * clampf(progress, 0.0, 1.0), 32, Color(1, 0.85, 0.3), 3.0, true)


## The category of an icon id (its tile's colour).
static func cat_of(id: String) -> String:
	for f in WWBuild.CHAINS:
		var c := WWBuild.chain(f, id)
		if not c.is_empty():
			return String(c["cat"])
	for f in WWBuild.MAIN:
		if String(WWBuild.MAIN[f]["id"]) == id:
			return "main"
	return "ui"


static func tile_colour(id: String) -> Color:
	var cat := cat_of(id)
	if cat == "main":
		return Color("#8a6d3b")
	if WWBuild.CAT_COLOUR.has(cat):
		return WWBuild.CAT_COLOUR[cat]
	return Color("#3a3128")


static func draw(ci: CanvasItem, id: String, c: Vector2, r: float, tile := true, dim := false) -> void:
	var tx := rts_tex(id)
	if tile or tx != null:
		var bg := tile_colour(id)
		if dim:
			bg = bg.darkened(0.55)
		var rect := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		var sb := UiStyle.cached_box(bg.darkened(0.25), bg.lightened(0.35), 2, int(r * 0.3), 0)
		ci.draw_style_box(sb, rect)
	if tx != null:
		# THE RTS's OWN ICON (the owner's note: the same pictures as in a match), inside the tile's frame
		var k := r * 0.86
		ci.draw_texture_rect(tx, Rect2(c - Vector2(k, k), Vector2(k, k) * 2.0), false, Color(1, 1, 1, 0.45) if dim else Color.WHITE)
		return
	glyph(ci, id, c, r * (0.72 if tile else 1.0), PAPER if not dim else Color(PAPER, 0.45))


## THE RTS's ICONS (the owner, 2026-12-06: "the World War UI should show the same unit and building icons as the
## real-time game"): a world-war id (a chain, a settlement, a regiment, a unit kind, a Brood leader) -> the name of its
## command-card icon in the match (assets/icons/[<faction>/]<name>.png, as the HUD finds them). Ids with no RTS
## counterpart (the Crown's Market and Harbour, the Clockwork's Trade Post, the Brood's Egg Bed, the panel signs) keep
## their drawn glyph.
const RTS := {
	# settlements (the hall of each side; the Brood's is its Mother)
	"town": "town_hall", "clocktower": "clocktower", "swamp": "brood_mother",
	# the chains
	"farms": "farm", "barracks": "barracks", "stables": "horse_breeder", "foundry": "foundry", "walls": "wall",
	"church": "church", "cog_press": "cog_press", "light_works": "movement_works", "heavy_works": "heavy_works",
	"bastion": "ratchet_turret", "regulator": "regulator", "mainspring": "mainspring", "rootmaw": "rootmaw",
	"tyrant_sire": "tyrannosaur", "venom_sire": "dilophosaurus", "mound_turtle": "mound_turtle", "mist_bed": "mist_toad",
	# the regiments (their first unit's portrait)
	"foot": "musketeer", "horse": "horseman", "guns": "cannon", "dragoons": "dragoon", "mortars": "mortar",
	"soldiers": "clock_soldier", "springers": "springer", "pendulums": "pendulum", "netters": "netter", "ballistas": "ballista",
	"raptors": "raptor", "spitters": "spitter", "brutes": "brute", "tyrants": "tyrant_challenger", "venoms": "venom_challenger",
	"storms": "storm_challenger",
	# the Brood's leaders (rules version 6)
	"mother": "brood_mother", "tyrant": "tyrannosaur", "venom": "dilophosaurus", "storm": "pterodactyl",
	# unit kinds whose portrait has another name
	"cuirassier": "horseman",
}
const UNIT_IDS := ["musketeer", "cannon", "dragoon", "mortar", "clock_soldier", "springer", "pendulum", "netter", "ballista",
	"raptor", "spitter", "brute", "tyrant_challenger", "venom_challenger", "storm_challenger"]
static var _tex := {}
static var rts_on := true             # (false: the drawn glyphs only; the pictures' "before")


## The RTS icon for a world-war id, in its side's colour (null: none, the glyph is drawn).
static func rts_tex(id: String) -> Texture2D:
	if not rts_on:
		return null
	if _tex.has(id):
		return _tex[id]
	var name := String(RTS.get(id, id if UNIT_IDS.has(id) else ""))
	var t: Texture2D = null
	if name != "":
		var f := WWBuild.side_of(id)
		if f == "":
			f = _side_of_name(id)
		for path in ["res://assets/icons/%s/%s.png" % [f, name], "res://assets/icons/%s.png" % name,
				"res://assets/icons/%s.png" % Defs.icon_for(name)]:
			if f != "" and ResourceLoader.exists(path):
				t = load(path)
				break
		if t == null and f == "clockwork":
			t = CwArt.icon(name)          # (the Clockwork pieces drawn in code in the match too)
		if t != null and f != "":
			t = TeamIcon.of_faction(t, f)
	_tex[id] = t
	return t


## The side of a regiment, a unit kind or a leader ("" for none).
static func _side_of_name(id: String) -> String:
	if WWBuild.LEADERS.has(id):
		return "brood"
	for f in WWRules.REGIMENTS4:
		for r in WWRules.REGIMENTS4[f] + ([WWRules.REGIMENT_STORM] if f == "brood" else []):
			if String(r["id"]) == id or (r["units"] as Dictionary).has(id):
				return f
	return ""


static func _gear(ci: CanvasItem, c: Vector2, r: float, col: Color, teeth := 8, hole := 0.35) -> void:
	var pts := PackedVector2Array()
	for i in teeth * 2:
		var a0 := TAU * i / (teeth * 2)
		var a1 := TAU * (i + 1) / (teeth * 2)
		var rr := r if i % 2 == 0 else r * 0.78
		pts.append(c + Vector2(cos(a0), sin(a0)) * rr)
		pts.append(c + Vector2(cos(a1), sin(a1)) * rr)
	ci.draw_colored_polygon(pts, col)
	ci.draw_circle(c, r * hole, INK)


static func _poly(ci: CanvasItem, c: Vector2, r: float, pts: Array, col: Color) -> void:
	var p := PackedVector2Array()
	for v in pts:
		p.append(c + Vector2(v[0], v[1]) * r)
	ci.draw_colored_polygon(p, col)


static func _line(ci: CanvasItem, c: Vector2, r: float, a: Array, b: Array, col: Color, w: float) -> void:
	ci.draw_line(c + Vector2(a[0], a[1]) * r, c + Vector2(b[0], b[1]) * r, col, maxf(1.0, w * r), true)


## The glyph of an id inside a circle of radius r (coordinates below are in r units, -1..1).
static func glyph(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	match id:
		"town", "free":
			_poly(ci, c, r, [[-0.9, 0.7], [-0.9, -0.05], [-0.55, -0.4], [-0.2, -0.05], [-0.2, 0.7]], col)
			_poly(ci, c, r, [[-0.15, 0.7], [-0.15, -0.55], [0.15, -0.9], [0.45, -0.55], [0.45, 0.7]], col)
			_poly(ci, c, r, [[0.5, 0.7], [0.5, 0.0], [0.9, 0.0], [0.9, 0.7]], col)
			if id == "town":
				_line(ci, c, r, [0.15, -0.9], [0.15, -1.0], col, 0.1)
		"clocktower":
			_poly(ci, c, r, [[-0.45, 0.85], [-0.45, -0.45], [0.0, -0.95], [0.45, -0.45], [0.45, 0.85]], col)
			ci.draw_circle(c + Vector2(0, -0.1) * r, r * 0.3, INK)
			_line(ci, c, r, [0, -0.1], [0, -0.32], col, 0.08)
			_line(ci, c, r, [0, -0.1], [0.16, -0.02], col, 0.08)
		"swamp":
			for i in 3:
				var y := -0.15 + i * 0.35
				var pts := PackedVector2Array()
				for k in 9:
					pts.append(c + Vector2(-0.85 + k * 0.21, y + (0.08 if k % 2 == 0 else -0.08)) * r)
				ci.draw_polyline(pts, col, maxf(1.0, 0.1 * r), true)
			_line(ci, c, r, [-0.45, -0.25], [-0.55, -0.95], col, 0.09)
			_line(ci, c, r, [0.4, -0.25], [0.5, -0.85], col, 0.09)
			ci.draw_circle(c + Vector2(-0.56, -0.92) * r, r * 0.1, col)
		"farms":
			for k in [-0.4, 0.0, 0.4]:
				_line(ci, c, r, [k * 0.5, 0.85], [k, -0.3], col, 0.08)
				_poly(ci, c, r, [[k - 0.13, -0.3], [k, -0.95], [k + 0.13, -0.3]], col)
			_line(ci, c, r, [-0.45, 0.35], [0.45, 0.35], col, 0.1)
		"market", "trade_post":
			ci.draw_circle(c + Vector2(-0.3, 0.25) * r, r * 0.45, col)
			ci.draw_circle(c + Vector2(0.3, -0.2) * r, r * 0.45, col)
			ci.draw_arc(c + Vector2(0.3, -0.2) * r, r * 0.3, 0, TAU, 20, INK, maxf(1.0, 0.07 * r), true)
			if id == "trade_post":
				_gear(ci, c + Vector2(-0.3, 0.25) * r, r * 0.3, INK, 6, 0.3)
		"barracks":
			_line(ci, c, r, [-0.8, 0.8], [0.7, -0.75], col, 0.14)
			_line(ci, c, r, [0.8, 0.8], [-0.7, -0.75], col, 0.14)
			_poly(ci, c, r, [[0.62, -0.68], [0.95, -0.98], [0.78, -0.6]], col)
			_poly(ci, c, r, [[-0.62, -0.68], [-0.95, -0.98], [-0.78, -0.6]], col)
		"stables":
			ci.draw_arc(c + Vector2(0, -0.05) * r, r * 0.65, PI * 0.05, -PI * 1.05, 24, col, maxf(2.0, 0.24 * r), true)
			for k in [-0.5, 0.5]:
				ci.draw_circle(c + Vector2(k * 1.15, -0.25) * r, r * 0.07, INK)
		"foundry":
			_poly(ci, c, r, [[-0.9, -0.05], [0.7, -0.45], [0.8, -0.15], [-0.75, 0.25]], col)
			ci.draw_circle(c + Vector2(-0.2, 0.45) * r, r * 0.38, col)
			ci.draw_circle(c + Vector2(-0.2, 0.45) * r, r * 0.14, INK)
		"walls":
			_poly(ci, c, r, [[-0.9, 0.8], [-0.9, -0.5], [-0.6, -0.5], [-0.6, -0.25], [-0.3, -0.25], [-0.3, -0.5], [0.0, -0.5], [0.0, -0.25], [0.3, -0.25], [0.3, -0.5], [0.6, -0.5], [0.6, -0.25], [0.9, -0.25], [0.9, 0.8]], col)
			_poly(ci, c, r, [[-0.2, 0.8], [-0.2, 0.3], [0.0, 0.15], [0.2, 0.3], [0.2, 0.8]], INK)
		"church":
			_poly(ci, c, r, [[-0.7, 0.85], [-0.7, 0.0], [0.0, -0.45], [0.7, 0.0], [0.7, 0.85]], col)
			_line(ci, c, r, [0, -0.45], [0, -1.0], col, 0.12)
			_line(ci, c, r, [-0.22, -0.78], [0.22, -0.78], col, 0.12)
			_poly(ci, c, r, [[-0.15, 0.85], [-0.15, 0.35], [0.15, 0.35], [0.15, 0.85]], INK)
		"harbour":
			_line(ci, c, r, [0, -0.75], [0, 0.8], col, 0.14)
			_line(ci, c, r, [-0.4, -0.45], [0.4, -0.45], col, 0.12)
			ci.draw_arc(c + Vector2(0, 0.25) * r, r * 0.6, PI * 0.1, PI * 0.9, 18, col, maxf(1.5, 0.13 * r), true)
			ci.draw_arc(c + Vector2(0, -0.85) * r, r * 0.15, 0, TAU, 14, col, maxf(1.0, 0.09 * r), true)
		"cog_press":
			_gear(ci, c + Vector2(0, 0.1) * r, r * 0.75, col, 9)
			_poly(ci, c, r, [[-0.35, -1.0], [0.35, -1.0], [0.35, -0.75], [-0.35, -0.75]], col)
		"light_works":
			_gear(ci, c + Vector2(-0.25, 0.25) * r, r * 0.55, col, 8)
			_line(ci, c, r, [0.15, -0.15], [0.85, -0.85], col, 0.13)
			_poly(ci, c, r, [[0.55, -0.95], [0.95, -0.55], [0.75, -0.35], [0.35, -0.75]], col)
		"heavy_works":
			_gear(ci, c + Vector2(0, -0.2) * r, r * 0.7, col, 10)
			_poly(ci, c, r, [[-0.8, 0.95], [-0.5, 0.55], [0.5, 0.55], [0.8, 0.95]], col)
		"bastion":
			_poly(ci, c, r, [[-0.6, 0.85], [-0.6, -0.4], [0.6, -0.4], [0.6, 0.85]], col)
			_gear(ci, c + Vector2(0, -0.55) * r, r * 0.42, col, 8, 0.0)
			_line(ci, c, r, [0.2, -0.6], [0.95, -0.85], col, 0.12)
			ci.draw_circle(c + Vector2(0, 0.2) * r, r * 0.18, INK)
		"regulator":
			_line(ci, c, r, [-0.6, -0.85], [0.6, -0.85], col, 0.12)
			_line(ci, c, r, [0, -0.85], [0.3, 0.45], col, 0.1)
			ci.draw_circle(c + Vector2(0.33, 0.55) * r, r * 0.3, col)
			ci.draw_arc(c + Vector2(0, -0.85) * r, r * 1.2, PI * 0.35, PI * 0.65, 14, Color(col, 0.6), maxf(1.0, 0.07 * r), true)
		"mainspring":
			var pts := PackedVector2Array()
			for k in 60:
				var a := k * 0.32
				pts.append(c + Vector2(cos(a), sin(a)) * r * (0.08 + k * 0.014))
			ci.draw_polyline(pts, col, maxf(1.5, 0.12 * r), true)
		"rootmaw":
			ci.draw_circle(c + Vector2(0, -0.2) * r, r * 0.62, col)
			_poly(ci, c, r, [[-0.4, -0.3], [-0.25, 0.05], [-0.1, -0.3], [0.05, 0.05], [0.2, -0.3], [0.35, 0.05], [0.45, -0.3], [0.35, 0.25], [-0.35, 0.25]], INK)
			for k in [-0.5, 0.0, 0.5]:
				_line(ci, c, r, [k * 0.6, 0.35], [k * 1.4, 0.95], col, 0.09)
		"egg_bed":
			for p in [[-0.45, 0.3], [0.45, 0.3], [0.0, -0.3]]:
				var e := PackedVector2Array()
				for k in 20:
					var a := TAU * k / 20
					e.append(c + Vector2(p[0] + cos(a) * 0.3, p[1] + sin(a) * 0.4) * r)
				ci.draw_colored_polygon(e, col)
			_line(ci, c, r, [-0.9, 0.8], [0.9, 0.8], col, 0.08)
		"tyrant_sire":
			for k in [-0.45, 0.0, 0.45]:
				var pts := PackedVector2Array()
				for i in 8:
					var t := i / 7.0
					pts.append(c + Vector2(k + t * 0.35 - 0.15, -0.85 + t * 1.6 + sin(t * 2.6) * -0.2) * r)
				ci.draw_polyline(pts, col, maxf(1.5, (0.2 - k * 0.0) * r), true)
		"venom_sire":
			_poly(ci, c, r, [[-0.6, -0.9], [-0.35, 0.1], [-0.15, -0.9]], col)
			_poly(ci, c, r, [[0.15, -0.9], [0.35, 0.1], [0.6, -0.9]], col)
			var dr := PackedVector2Array()
			for k in 16:
				var a := PI * k / 15
				dr.append(c + Vector2(cos(a) * 0.28, 0.55 + sin(a) * 0.32) * r)
			dr.append(c + Vector2(0, 0.15) * r)
			ci.draw_colored_polygon(dr, Color(0.55, 0.95, 0.4))
		"mound_turtle":
			var sh := PackedVector2Array()
			for k in 21:
				var a := PI + PI * k / 20
				sh.append(c + Vector2(cos(a) * 0.9, 0.35 + sin(a) * 0.85) * r)
			ci.draw_colored_polygon(sh, col)
			for p in [[-0.4, 0.0], [0.0, -0.25], [0.4, 0.0], [-0.05, 0.2]]:
				ci.draw_arc(c + Vector2(p[0], p[1]) * r, r * 0.2, 0, TAU, 6, INK, maxf(1.0, 0.07 * r), true)
			_line(ci, c, r, [-0.95, 0.4], [0.95, 0.4], col, 0.12)
		"mist_bed":
			for p in [[-0.45, 0.15, 0.35], [0.0, -0.15, 0.45], [0.45, 0.15, 0.35], [0.0, 0.3, 0.4]]:
				ci.draw_circle(c + Vector2(p[0], p[1]) * r, r * float(p[2]), col)
			ci.draw_circle(c + Vector2(-0.15, -0.15) * r, r * 0.08, INK)
		# ---- the panels' signs
		"gold":
			ci.draw_circle(c, r * 0.85, Color(1, 0.8, 0.3))
			ci.draw_arc(c, r * 0.6, 0, TAU, 20, Color(0.6, 0.42, 0.1), maxf(1.0, 0.1 * r), true)
		"income":
			ci.draw_circle(c + Vector2(-0.15, 0.15) * r, r * 0.7, Color(1, 0.8, 0.3))
			_poly(ci, c, r, [[0.45, -0.1], [0.7, -0.95], [0.95, -0.1]], Color(0.6, 0.9, 0.4))
		"upkeep":
			ci.draw_circle(c + Vector2(-0.15, -0.1) * r, r * 0.7, Color(1, 0.8, 0.3))
			_poly(ci, c, r, [[0.45, 0.1], [0.7, 0.95], [0.95, 0.1]], Color(0.95, 0.45, 0.35))
		"unrest":
			_poly(ci, c, r, [[0.0, -0.95], [0.5, -0.1], [0.65, 0.4], [0.35, 0.85], [-0.35, 0.85], [-0.65, 0.4], [-0.4, -0.2], [-0.15, 0.1]], Color(0.95, 0.5, 0.2))
			_poly(ci, c, r, [[0.0, -0.1], [0.25, 0.35], [0.15, 0.75], [-0.15, 0.75], [-0.25, 0.4]], Color(1, 0.85, 0.35))
		"order":
			_line(ci, c, r, [0, -0.9], [0, 0.8], col, 0.1)
			_line(ci, c, r, [-0.8, -0.55], [0.8, -0.55], col, 0.1)
			for k in [-0.6, 0.6]:
				ci.draw_arc(c + Vector2(k, -0.1) * r, r * 0.3, 0, PI, 10, col, maxf(1.0, 0.1 * r), true)
			_line(ci, c, r, [-0.4, 0.8], [0.4, 0.8], col, 0.12)
		"defence":
			_poly(ci, c, r, [[-0.75, -0.8], [0.75, -0.8], [0.7, 0.1], [0.0, 0.95], [-0.7, 0.1]], col)
			_line(ci, c, r, [0, -0.6], [0, 0.6], INK, 0.08)
		"raise":
			_line(ci, c, r, [-0.6, -0.95], [-0.6, 0.95], col, 0.12)
			_poly(ci, c, r, [[-0.55, -0.9], [0.85, -0.65], [0.4, -0.35], [0.85, -0.05], [-0.55, -0.1]], col)
		"mend":
			_poly(ci, c, r, [[-0.25, -0.8], [0.25, -0.8], [0.25, -0.25], [0.8, -0.25], [0.8, 0.25], [0.25, 0.25], [0.25, 0.8], [-0.25, 0.8], [-0.25, 0.25], [-0.8, 0.25], [-0.8, -0.25], [-0.25, -0.25]], Color(0.95, 0.45, 0.4))
		"build":
			_line(ci, c, r, [-0.7, 0.85], [0.25, -0.1], Color(0.65, 0.45, 0.25), 0.16)
			_poly(ci, c, r, [[-0.05, -0.55], [0.45, -0.95], [0.95, -0.45], [0.55, -0.05]], col)
		"time":
			_poly(ci, c, r, [[-0.6, -0.9], [0.6, -0.9], [0.0, 0.0]], col)
			_poly(ci, c, r, [[-0.6, 0.9], [0.6, 0.9], [0.0, 0.0]], col)
		"move":
			_poly(ci, c, r, [[-0.9, -0.25], [0.2, -0.25], [0.2, -0.7], [0.95, 0.0], [0.2, 0.7], [0.2, 0.25], [-0.9, 0.25]], col)
		"lock":
			ci.draw_arc(c + Vector2(0, -0.3) * r, r * 0.38, PI, TAU, 12, col, maxf(1.5, 0.14 * r), true)
			_poly(ci, c, r, [[-0.6, -0.3], [0.6, -0.3], [0.6, 0.8], [-0.6, 0.8]], col)
			ci.draw_circle(c + Vector2(0, 0.2) * r, r * 0.13, INK)
		"slot":
			_line(ci, c, r, [0, -0.6], [0, 0.6], col, 0.14)
			_line(ci, c, r, [-0.6, 0], [0.6, 0], col, 0.14)
		"siege":
			ci.draw_circle(c, r * 0.6, col)
			ci.draw_circle(c + Vector2(-0.2, -0.2) * r, r * 0.15, Color(1, 1, 1, 0.5))
		"slots":
			for i in 4:
				var p := c + Vector2(-0.48 + (i % 2) * 0.96, -0.48 + (i / 2) * 0.96) * r
				ci.draw_rect(Rect2(p - Vector2(0.36, 0.36) * r, Vector2(0.72, 0.72) * r), col, i < 3)
		_:
			ci.draw_circle(c, r * 0.4, col)


## A side's emblem on its banners: the Crown's crown, the Clockwork's gear, the Brood's reptile eye.
static func emblem(ci: CanvasItem, f: String, c: Vector2, r: float, col: Color) -> void:
	match f:
		"crown":
			_poly(ci, c, r, [[-0.85, 0.6], [-0.85, -0.45], [-0.45, 0.05], [0.0, -0.7], [0.45, 0.05], [0.85, -0.45], [0.85, 0.6]], col)
		"clockwork":
			_gear(ci, c, r * 0.85, col, 8, 0.32)
		"brood":
			var e := PackedVector2Array()
			for k in 24:
				var a := TAU * k / 24
				e.append(c + Vector2(cos(a) * 0.9, sin(a) * 0.5) * r)
			ci.draw_colored_polygon(e, col)
			_poly(ci, c, r, [[0.0, -0.45], [0.14, 0.0], [0.0, 0.45], [-0.14, 0.0]], INK)
		_:
			ci.draw_circle(c, r * 0.5, col)
