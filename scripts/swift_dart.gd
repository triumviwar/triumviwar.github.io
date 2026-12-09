class_name SwiftDart
extends Node2D
## SWIFT DARTS (cw-dart, the owner 2026-12-09; numbers in Defs.DART; docs/cw_dart.md): a Spring Ballista throws a Swift
## as a one-shot dart that bursts where it lands (a Baneling, thrown from a crossbow).
## - THE RESEARCH: SWIFT DARTS at a Clock Aviary (needs a Heavy Works standing).
## - LOADING (load_order, load_tick, dock): LOAD DART on a Ballista's card calls the nearest free Swift (Defs.DART "call"
##   px) to fly to it; Swifts selected with it (or a Swift's own LOAD DART: the nearest Ballista without one) fly over at
##   once. Docked, the Swift is a PASSENGER of the Ballista (Unit.passengers / aboard, off the field, unselectable, still in
##   supply: saved and sent online like a balloon's men), drawn as a dart lying in the bow (look). One dart a Ballista.
##   UNLOAD DART (or the Ballista's death) lets it out alive (release).
## - THE THROW (throw, the cast "dart": Game.cast_order -> Unit._cast -> Game.cast_spell): THROW DART at a spot within
##   "range", or by itself (AUTO DART, the Ballista's auto_work: auto_spot) when the target its bolt was going for has
##   "auto_min" or more enemies on the ground round it. The Swift is spent (Game.consume_unit: not a loss), this node
##   flies the arc and bursts on landing (land: the damage there, no friendly fire). The throw spends the spring (a full
##   reload). On an online guest the host's dart arrives as an effect row (NetSession.note_dart / play_fx "d") and flies
##   as a picture only (`view`).
## - THE COMPUTER (ai_*): behind `-- cwdart:off`.

const D := Defs.DART
const SPELL := "dart"

var game: Game
var view := false               # (an online guest) only the picture: the burst, no damage
var from := Vector2.ZERO        # the bow's mouth (world px)
var to := Vector2.ZERO          # where it lands (on the ground)
var t := 0.0
var duration := 0.5
var damage := 40.0
var team := 0
var shooter: Entity
var tint := Color(0.85, 0.2, 0.2)
var landed := false


# ------------------------------------------------------------------ rules

## Has team t researched SWIFT DARTS?
static func researched(g: Game, t: int) -> bool:
	return g.has_tech(t, String(D["research"]))


## The Swift loaded in Ballista b (null: none).
static func dart_of(b: Unit) -> Unit:
	if b == null or not is_instance_valid(b) or b.kind != Defs.BALLISTA_KIND:
		return null
	for p in b.passengers:
		if is_instance_valid(p) and not p.dead and p.kind == Defs.CUCKOO:
			return p
	return null


static func has_dart(b: Unit) -> bool:
	return dart_of(b) != null


## The Swift on its way to Ballista b (null: none).
static func coming(b: Unit) -> Unit:
	var w = b.get_meta("dart_in") if b.has_meta("dart_in") else null
	if w is Unit and is_instance_valid(w) and not w.dead and w.order == "dart_load" and w.order_target == b:
		return w
	return null


## Can Swift s go and be loaded into a Ballista now?
static func free_swift(s: Unit) -> bool:
	return s != null and is_instance_valid(s) and not s.dead and s.kind == Defs.CUCKOO and s.aboard == null and not s.off_field \
		and s.owl_t < 0.0 and s.net_t <= 0.0 and s.order != "dart_load"


## "" when Ballista b can take a dart now, else why not.
static func load_problem(b: Unit) -> String:
	if b == null or not is_instance_valid(b) or b.dead or b.kind != Defs.BALLISTA_KIND:
		return "Only a Spring Ballista throws darts."
	if not researched(b.game, b.team):
		return "Research SWIFT DARTS at a Clock Aviary first."
	if has_dart(b):
		return "A dart is loaded already."
	if coming(b) != null:
		return "A Swift is on its way to it."
	return ""


## The cast's check (Game.spell_problem "dart"): "" when Ballista u can throw.
static func problem(u: Unit) -> String:
	if not researched(u.game, u.team):
		return "Research SWIFT DARTS at a Clock Aviary first."
	if not has_dart(u):
		return "No dart loaded: press LOAD DART and a Swift flies to it."
	return ""


# ------------------------------------------------------------------ loading

## LOAD DART (Game.dart_load_order): every Ballista in the list without a dart gets one. Swifts in the list fly to the
## nearest of them first; then the others call the nearest free Swift of their side within "call" px. A list of only
## Swifts: each flies to the nearest Ballista of its side that has room. "" when at least one Swift was sent, else why.
static func load_order(g: Game, list: Array) -> String:
	var bals: Array = []
	var swifts: Array = []
	var team := -1
	for e in list:
		if not (e is Unit) or not is_instance_valid(e) or e.dead:
			continue
		if e.kind == Defs.BALLISTA_KIND:
			bals.append(e)
			team = e.team
		elif e.kind == Defs.CUCKOO and free_swift(e):
			swifts.append(e)
			team = e.team
	if team < 0:
		return "Select a Spring Ballista or a Swift."
	if not researched(g, team):
		return "Research SWIFT DARTS at a Clock Aviary first."
	var why := ""
	var open: Array = []
	for b in (bals if not bals.is_empty() else g.units.filter(func(o: Unit) -> bool: return o.team == team and not o.dead and o.kind == Defs.BALLISTA_KIND)):
		var w := load_problem(b)
		if w == "":
			open.append(b)
		elif why == "":
			why = w
	if open.is_empty():
		return why if why != "" else "No Spring Ballista to load."
	var sent := 0
	# the Swifts in the list: each to the nearest open Ballista
	for s in swifts:
		var best: Unit = null
		var bd := INF
		for b in open:
			var dd: float = s.position.distance_to(b.position)
			if dd < bd:
				bd = dd
				best = b
		if best == null:
			break
		send(s, best)
		open.erase(best)
		sent += 1
	# the Ballistas chosen with no Swift of their own: they call one
	if not bals.is_empty():
		for b in open:
			var best2: Unit = null
			var bd2 := float(D["call"])
			for s in g.units:
				if s.team != b.team or not free_swift(s):
					continue
				var dd2: float = s.position.distance_to(b.position)
				if dd2 < bd2:
					bd2 = dd2
					best2 = s
			if best2 != null:
				send(best2, b)
				sent += 1
			elif why == "":
				why = "No free Swift within %d tiles: make one at a Clock Aviary." % int(round(float(D["call"]) / Defs.TILE))
	return "" if sent > 0 else why


## Swift s flies to Ballista b to be loaded.
static func send(s: Unit, b: Unit) -> void:
	s.cmd_stop()
	s.order = "dart_load"
	s.order_target = b
	s.target = null
	s.phase = ""
	s.path = PackedVector2Array()
	s.set_meta("dart_t", 0.0)
	b.set_meta("dart_in", s)


## The Swift's "dart_load" order, every tick (Unit._tick_unit): it flies straight to the Ballista and is loaded there.
static func load_tick(s: Unit, delta: float) -> Vector2:
	var b := s.order_target as Unit
	if b == null or not is_instance_valid(b) or b.dead or b.kind != Defs.BALLISTA_KIND or has_dart(b) or b.team != s.team:
		s.cmd_stop()
		return Vector2.ZERO
	var tt := float(s.get_meta("dart_t", 0.0)) + delta
	s.set_meta("dart_t", tt)
	if tt > float(D["give_up"]):
		s.game.tell(s.team, "The Swift can't reach the Spring Ballista.")
		s.cmd_stop()
		return Vector2.ZERO
	var v := b.position - s.position
	if v.length() <= float(D["dock"]) + b.radius:
		dock(b, s)
		return Vector2.ZERO
	s.facing = v.normalized()
	return v.normalized() * s.speed


## Swift s lies down in Ballista b's bow: off the field, a passenger.
static func dock(b: Unit, s: Unit) -> void:
	if b.dead or s.dead or s.aboard != null or has_dart(b):
		if s.order == "dart_load":
			s.cmd_stop()
		return
	var g := b.game
	s.cmd_stop()
	s.velocity = Vector2.ZERO
	s.aboard = b
	s.off_field = true
	s.visible = false
	s.selected = false
	s.target = null
	s.phase = ""
	g.selection.erase(s)
	s.position = b.position
	g.note_move(s)
	b.passengers.append(s)
	count(g, b.team, "loaded", 1.0)
	if b.has_meta("dart_in") and b.get_meta("dart_in") == s:
		b.remove_meta("dart_in")
	if b.visible and g.view_rect.has_point(b.position):
		Sfx.play_any(["combat/owl_morph", "ratchet"], b.position, -8.0)
	if b.team == g.human:
		g.float_text(b.position + Vector2(0, -60), Loc.t("dart loaded"), Color(0.95, 0.8, 0.45))
	if g.mlog and not g._first_of.has("%d:dart_load" % b.team):
		g._first_of["%d:dart_load" % b.team] = true
		g.mlog.add("%s loads its first Swift into a Spring Ballista as a dart" % g.mlog.who(b.team))


## UNLOAD DART / the Ballista destroyed: the Swift flies out alive, over the Ballista.
static func release(b: Unit) -> void:
	var g := b.game
	for p in b.passengers.duplicate():
		if not is_instance_valid(p) or p.kind != Defs.CUCKOO:
			continue
		b.passengers.erase(p)
		if p.dead:
			continue
		p.aboard = null
		p.off_field = false
		p.visible = g.sees_all() or g.allied(p.team, g.fog_team())
		p.position = b.position + Vector2(0, -8)
		g.note_move(p)
		p.last_pos = p.position
		p.velocity = Vector2.ZERO
		p.cmd_stop()


## UNLOAD DART (Game.dart_unload_order): every Ballista in the list lets its Swift out. How many did.
static func unload_order(_g: Game, list: Array) -> int:
	var n := 0
	for b in list:
		if b is Unit and is_instance_valid(b) and not b.dead and has_dart(b):
			release(b)
			n += 1
	return n


## Every tick of a Ballista (Unit, after Ballista.wind): its dart rides with it.
static func tick(b: Unit) -> void:
	if b.passengers.is_empty():
		return
	for p in b.passengers:
		if is_instance_valid(p) and not p.dead:
			p.position = b.position


## The match's dart counters, a side each (tools/qa_match.gd result.json "darts"): loaded, thrown, auto, landed, hits, dmg,
## kills.
static func count(g: Game, t: int, key: String, n: float) -> void:
	var all: Dictionary = g.get_meta("darts") if g.has_meta("darts") else {}
	var k := str(t)
	if not all.has(k):
		all[k] = {}
	all[k][key] = float(all[k].get(key, 0.0)) + n
	g.set_meta("darts", all)


# ------------------------------------------------------------------ the throw

## AUTO DART (the Ballista's auto_work, on from the start): about to bolt `e`, a loaded Ballista throws its dart instead
## when `e` stands in a clump: at least "auto_min" enemy ground units its side can see within "radius" px of it. The spot:
## the middle of that clump (where most are). Vector2.INF: bolt as usual.
static func auto_spot(b: Unit, e: Entity) -> Vector2:
	if not b.auto_work or not (e is Unit) or e.is_air() or not has_dart(b):
		return Vector2.INF
	var g := b.game
	var r := float(D["radius"])
	var near: Array = []
	for o in g.units_near(e.position, r + 30.0):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, b.team) or o.untouchable():
			continue
		if o.position.distance_to(e.position) <= r + o.radius * 0.5 and g.side_sees(b.team, o.position):
			near.append(o)
	if near.size() < int(D["auto_min"]):
		return Vector2.INF
	var c := Vector2.ZERO
	for o in near:
		c += o.position
	c /= float(near.size())
	if c.distance_to(b.position) > float(D["range"]):
		return e.position
	return c


## Ballista b flings its dart at p (the cast, or AUTO DART): the Swift is spent, the dart flies and bursts there.
static func throw(g: Game, b: Unit, p: Vector2, auto_throw := false) -> SwiftDart:
	var s := dart_of(b)
	if s == null:
		return null
	b.passengers.erase(s)
	var dir := p - b.position
	if dir.length() > float(D["range"]):
		p = b.position + dir.normalized() * float(D["range"])
	if dir.length() > 1.0:
		b.facing = dir.normalized()
	var dn := SwiftDart.new()
	dn.game = g
	dn.from = Ballista.mouth(b)
	dn.to = p
	dn.duration = maxf(dn.from.distance_to(p) / float(D["speed"]), 0.12)
	dn.damage = float(D["damage"]) * (1.0 + minf(s.kills * float(Defs.VET["per_kill"]), float(Defs.VET["max"])))
	dn.team = b.team
	dn.shooter = b
	dn.tint = g.team_colour(b.team)
	g.add_child(dn)
	g.consume_unit(s)          # (spent: gone, not a loss)
	b.cooldown = b._cooldown()
	b.loaded = false
	b.set_meta("darts_thrown", int(b.get_meta("darts_thrown", 0)) + 1)
	g.set_meta("darts_thrown", int(g.get_meta("darts_thrown", 0)) + 1)
	count(g, b.team, "thrown", 1.0)
	if dn.duration > 0.0 and auto_throw:
		count(g, b.team, "auto", 1.0)
	g.area_mark("ring", b.team, p, Vector2.ZERO, float(D["radius"]), 0.0, "brass", dn.duration, true)      # (where it will burst)
	if g.net != null and not g.puppet:
		g.net.note_dart(dn)          # (online host: the guest sees it fly and burst)
	if g.rec != null and not g.puppet:
		g.rec.note_dart(dn)
	if b.visible and g.view_rect.has_point(b.position):
		Sfx.play_any(["combat/ballista_attack", "bolt"], b.position)
		Sfx.play_any(["combat/cuckoo_attack", "click"], b.position, -4.0)
	if g.mlog and not g._first_of.has("%d:dart_throw" % b.team):
		g._first_of["%d:dart_throw" % b.team] = true
		g.mlog.add("%s's Spring Ballista throws its first Swift dart" % g.mlog.who(b.team))
	return dn


## The dart lands at p: every enemy within "radius" takes the blast (no friendly fire). The burst plays there.
static func land(g: Game, p: Vector2, dmg: float, t: int, shooter: Entity) -> int:
	var fx := g.spawn_effect("owl_blast" if ArtData.EFFECTS.has("owl_blast") else "explosion", p, 1.0)
	fx.z_index = 6
	fx.scale = Vector2(1.25, 1.25)
	Sfx.play_any(["combat/owl_bomb", "combat/mortar_hit", "boom"], p)
	var r := float(D["radius"])
	var core := float(D["core"])
	var hit := 0
	g.blast_bodies(p, r * 0.6, false)
	for u in g.units_near(p, r + 40.0):
		if u.dead or u.off_field or u.untouchable():
			continue
		if not g.hostile(u.team, t) and not bool(D["friendly"]):
			continue
		var dd: float = maxf(u.position.distance_to(p) - u.radius * 0.5, 0.0)
		if dd > r:
			continue
		var k := 1.0 if dd <= core else lerpf(1.0, float(D["edge"]), clampf((dd - core) / maxf(r - core, 1.0), 0.0, 1.0))
		var amount := dmg * k
		if u.has_tag("light"):
			amount *= float(D["vs_light"])
		if u.is_air():
			amount *= float(D["air"])
		var was: float = u.hp
		u.take_damage(amount, shooter if is_instance_valid(shooter) else null)
		hit += 1
		count(g, t, "dmg", maxf(was - maxf(u.hp, 0.0), 0.0))
		if u.dead:
			count(g, t, "kills", 1.0)
	for sh in BrassSerpent.area(g, p, r, t, shooter if is_instance_valid(shooter) else null):
		sh[0].take_damage(dmg * BrassSerpent.split_mult(int(sh[2])), shooter if is_instance_valid(shooter) else null)
		hit += 1
	for b in g.buildings.duplicate():
		if not b.dead and g.hostile(b.team, t) and b.edge_distance(p) <= r * 0.5:
			b.take_damage(dmg * float(D["buildings"]), shooter if is_instance_valid(shooter) else null)
			hit += 1
	g.set_meta("darts_landed", int(g.get_meta("darts_landed", 0)) + 1)
	count(g, t, "landed", 1.0)
	count(g, t, "hits", float(hit))
	g.set_meta("dart_hits", int(g.get_meta("dart_hits", 0)) + hit)
	return hit


# ------------------------------------------------------------------ the dart in flight (this node)

func _ready() -> void:
	z_index = 6
	visible = game == null or not game.fx_hidden(from, to)
	_place(0.0)


func _ground(f: float) -> Vector2:
	return from.lerp(to, f)


func _place(f: float) -> void:
	position = _ground(f) - Vector2(0.0, sin(f * PI) * from.distance_to(to) * float(D["arc"]))


func _physics_process(delta: float) -> void:
	t += delta
	var f := clampf(t / maxf(duration, 0.05), 0.0, 1.0)
	_place(f)
	queue_redraw()
	if f >= 1.0 and not landed:
		landed = true
		if view:
			var fx := game.spawn_effect("owl_blast" if ArtData.EFFECTS.has("owl_blast") else "explosion", to, 1.0)
			fx.z_index = 6
			fx.scale = Vector2(1.25, 1.25)
			Sfx.play_any(["combat/owl_bomb", "combat/mortar_hit", "boom"], to)
			queue_free()
			return
		if not is_instance_valid(shooter):
			shooter = null
		SwiftDart.land(game, to, damage, team, shooter)
		queue_free()


func _draw() -> void:
	var f := clampf(t / maxf(duration, 0.05), 0.0, 1.0)
	# its shadow on the ground under it
	var g := _ground(f) - position
	draw_set_transform(g, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	# beak first along the arc (its slope now)
	var h := from.distance_to(to) * float(D["arc"])
	var vel := (to - from) - Vector2(0.0, cos(f * PI) * PI * h)
	paint(self, Vector2.ZERO, vel.angle(), 1.0, tint)
	# a brass streak behind it
	draw_line(Vector2.ZERO, -vel.normalized() * 22.0, Color(1.0, 0.85, 0.45, 0.35), 2.0)


## The dart picture (a stand-in drawn in code until the painted one: docs/cw_dart.md): the Swift with its wings folded
## flat along its body, beak first, a steel striker on the beak, the clock in its chest and the team colour on its tail.
## Pointing along `ang` from `at`, `s` times its size (about 34 px long at 1).
static func paint(ci: CanvasItem, at: Vector2, ang: float, s: float, tc: Color) -> void:
	var dx := Vector2.from_angle(ang) * s
	var dy := Vector2.from_angle(ang + PI * 0.5) * s
	var P := func(x: float, y: float) -> Vector2: return at + dx * x + dy * y
	var ink := Color(0.08, 0.07, 0.06)
	var brass := Color(0.86, 0.68, 0.28)
	var brass_d := Color(0.55, 0.40, 0.14)
	var steel := Color(0.78, 0.82, 0.86)
	# the tail: two forked feathers in the team colour
	var tail := PackedVector2Array([P.call(-12, 0), P.call(-20, -5), P.call(-17, 0), P.call(-20, 5)])
	ci.draw_colored_polygon(tail, tc)
	ci.draw_polyline(tail + PackedVector2Array([tail[0]]), ink, 1.0)
	# the folded wings: long slim blades swept back along the body
	for side in [-1.0, 1.0]:
		var w := PackedVector2Array([P.call(6, 1.5 * side), P.call(-15, 4.5 * side), P.call(-9, 1.5 * side)])
		ci.draw_colored_polygon(w, brass_d)
		ci.draw_polyline(w + PackedVector2Array([w[0]]), ink, 1.0)
	# the body: a slim brass spindle
	var body := PackedVector2Array([P.call(10, 0), P.call(5, -3), P.call(-6, -2.6), P.call(-12, 0), P.call(-6, 2.6), P.call(5, 3)])
	ci.draw_colored_polygon(body, brass)
	ci.draw_polyline(body + PackedVector2Array([body[0]]), ink, 1.0)
	# the clock in its chest
	ci.draw_circle(P.call(1, 0), 1.8 * s, Color(0.95, 0.92, 0.82))
	ci.draw_line(P.call(1, 0), P.call(1, -1.4), ink, 0.8)
	# the beak and its steel striker: a long needle
	var beak := PackedVector2Array([P.call(10, -1.6), P.call(17, 0), P.call(10, 1.6)])
	ci.draw_colored_polygon(beak, brass_d)
	ci.draw_line(P.call(14, 0), P.call(22, 0), steel, 1.6 * s)
	ci.draw_line(P.call(14, 0), P.call(22, 0), ink, 0.6)


# ------------------------------------------------------------------ on the Ballista (drawing)

## The loaded dart lying in the bow, beak to the mouth (Ballista.look calls it): a child drawn over the machine.
static func look(b: Unit) -> void:
	var m: Node2D
	if b.has_meta("dart_mark"):
		m = b.get_meta("dart_mark")
	else:
		if not has_dart(b):
			return
		m = DartMark.new()
		m.z_index = 1
		b.add_child(m)
		b.set_meta("dart_mark", m)
	var on := not b.dead and b.visible and has_dart(b)
	m.visible = on
	if not on:
		return
	var tip := Ballista.mouth(b) - b.position
	var f := Ballista.snap_face(b)
	m.ang = f.angle()
	m.at = tip - f * 18.0
	m.tint = b.game.team_colour(b.team)
	m.queue_redraw()


class DartMark extends Node2D:
	var ang := 0.0
	var at := Vector2.ZERO
	var tint := Color.RED

	func _draw() -> void:
		SwiftDart.paint(self, at, ang, 0.9, tint)


# ------------------------------------------------------------------ the computer (`-- cwdart:off` off)

static func ai_on(ai) -> bool:
	return Defs.gear_mode and not OS.get_cmdline_user_args().has("cwdart:off")


## Build the Clock Aviary sooner (AI._air): from `AI_AVIARY` s with a Ballista out.
static func ai_want_aviary(ai, t: float) -> bool:
	if not ai_on(ai) or t < float(D["ai_aviary"]):
		return false
	return not _ballistas(ai.game, ai.team).is_empty()


## Research SWIFT DARTS at its Aviary `home`, once it has a Ballista (out or queued). True: the Aviary is busy with it (the
## Owl's research waits behind it).
static func ai_research(ai, home: Building) -> bool:
	if not ai_on(ai):
		return false
	var g: Game = ai.game
	var t: int = ai.team
	var key := String(D["research"])
	if researched(g, t):
		return false
	if home.queue.has("@" + key):
		return true
	var bals := _ballistas(g, t).size()
	for w in g.buildings:
		if w.team == t and not w.dead and w.kind == Defs.CW_HEAVY:
			bals += w.queue.count(Defs.BALLISTA_KIND)
	if bals <= 0:
		return false
	if g.research_problem(home, key) == "":
		g.start_research(home, key)
		if g.mlog:
			g.mlog.add("%s researches SWIFT DARTS for its Spring Ballistas" % g.mlog.who(t))
		return true
	return true          # (saving up for it: the Owl waits)


## The Tension to keep for SWIFT DARTS (AI._research_keep: the Springers don't eat into it): its price while it is wanted
## (a Ballista out or queued, a built Aviary, not yet researched nor queued), else 0.
static func ai_keep(ai) -> float:
	if not ai_on(ai):
		return 0.0
	var g: Game = ai.game
	var t: int = ai.team
	var key := String(D["research"])
	if researched(g, t) or g.researching(t, key):
		return 0.0
	if not g.buildings.any(func(b: Building) -> bool: return b.team == t and b.kind == Defs.CW_AIR and b.built and not b.dead):
		return 0.0
	if _ballistas(g, t).is_empty():
		return 0.0
	return float(Defs.tension_cost(Defs.RESEARCH[key])) + 10.0


## How many more Swifts the Aviary should keep for darts: one for every Ballista without a dart (and none on its way),
## up to "ai_max" in all.
static func ai_swifts(ai) -> int:
	if not ai_on(ai):
		return 0
	var g: Game = ai.game
	var t: int = ai.team
	if not researched(g, t):
		return 0
	var n := 0
	var loaded := 0
	for b in _ballistas(g, t):
		if has_dart(b):
			loaded += 1
		elif coming(b) == null:
			n += 1
	return maxi(0, mini(n, int(D["ai_max"]) - loaded))


## Do the Ballistas still want darts (so a Swift is not rebuilt into an Owl)?
static func ai_wants(ai) -> bool:
	return ai_swifts(ai) > 0


## Every think (AI._abilities): every Ballista without a dart calls a free Swift that is not needed against flyers (the
## nearest; at least min(2, the enemy flyers seen) Swifts stay up while the enemy has flyers), AUTO DART on. It reads only
## its own units (no fog question: the Swifts and Ballistas are its own).
static func ai_tick(ai) -> void:
	if not ai_on(ai):
		return
	var g: Game = ai.game
	var t: int = ai.team
	if not researched(g, t):
		return
	var bals := _ballistas(g, t)
	if bals.is_empty():
		return
	var swifts: Array = g.units.filter(func(o: Unit) -> bool: return o.team == t and free_swift(o) and not ai._on_errand(o))
	var keep := mini(2, int(ai._foe_air()))
	var loaded := 0
	for b in bals:
		b.auto_work = true
		if has_dart(b):
			loaded += 1
			ai_aim(g, b)
	for b in bals:
		if swifts.size() <= keep or loaded >= int(D["ai_max"]):
			break
		if load_problem(b) != "":
			continue
		var best: Unit = null
		var bd := INF
		for s in swifts:
			var dd: float = s.position.distance_to(b.position)
			if dd < bd:
				bd = dd
				best = s
		if best == null:
			break
		send(best, b)
		swifts.erase(best)
		loaded += 1


## A loaded, wound computer's Ballista not already throwing: the best clump of enemies on the ground its side can see within
## "range" (at least "auto_min" within "radius" of one of them; the most there) gets the dart: THROW DART at its middle.
static func ai_aim(g: Game, b: Unit) -> void:
	if not b.loaded or b.order == "cast" or b.net_t > 0.0 or b.stun_t > 0.0:
		return
	var r := float(D["radius"])
	var reach := float(D["range"])
	var best := Vector2.INF
	var bn := int(D["auto_min"]) - 1
	var foes: Array = []
	for o in g.ai_units_near(b.team, b.position, reach + r):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, b.team) or o.untouchable():
			continue
		if o.position.distance_to(b.position) <= reach + r and g.side_sees(b.team, o.position):
			foes.append(o)
	if foes.size() < int(D["auto_min"]):
		return
	for o in foes:
		var c := Vector2.ZERO
		var n := 0
		for x in foes:
			if x.position.distance_to(o.position) <= r:
				c += x.position
				n += 1
		if n > bn:
			c /= float(n)
			if c.distance_to(b.position) <= reach:
				bn = n
				best = c
	if best != Vector2.INF:
		b.cmd_cast(SPELL, best)
		count(g, b.team, "aimed", 1.0)


static func _ballistas(g: Game, t: int) -> Array:
	return g.units.filter(func(o: Unit) -> bool: return o.team == t and not o.dead and not o.off_field and o.kind == Defs.BALLISTA_KIND)
