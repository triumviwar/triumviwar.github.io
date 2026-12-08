class_name BreederHorses
extends RefCounted
## HORSES INSIDE THE BREEDER (breeder-horses, the owner 2026-12-06; docs/breeder_horses.md). The owner: haulers, gun
## crewmen and recruits could not reach a horse when buildings were crammed round the Horse Breeder; "finished horses stay
## INSIDE the breeder ... when a hauler or rider touches the breeder's collider the horse comes out and follows".
##
## A horse of ours standing free at its breeder is INSIDE it: Unit.stable = the breeder, order "stabled", hidden, not
## selectable, untouchable, standing at the breeder's middle (so every "nearest horse" search still finds it there). The
## paddock (BuildingLife) draws the horses inside, the breeder's card counts them ("Horses in the paddock: 2").
##
## In: a horse bred with no rally (or kept for a recruit or a gun) goes straight in (Game.spawn_trained); a free horse of
## ours left standing within HORSES.at_building tiles of a breeder walks back in (sweep, every 2 s: one let go there, a
## cancelled gun's, an old save's). Not a Dragoon's own horse (it waits for him), not one bolting, led, claimed, picked.
##
## Out: whoever comes for it (a hauler, a Gun Crewman, a rider getting on, a man taking it by the reins: its `claimed`)
## walks to the breeder's nearest reachable edge (goal: Game.approach_point) and the moment he TOUCHES the breeder (his
## body within TOUCH tiles of its footprint) the horse comes out at the edge beside him (come_out) and goes on as before:
## the leash, the mount. An order given to it (walk to a gun to be harnessed, MOVE, a leader) brings it out on the side it
## is going. Its breeder destroyed: the horses come out round it.
##
## Saves: "stab" on the horse; an old save's horses free at a breeder go in at the load (sweep(.., true)). Replays and an
## online guest see the order "stabled" (the fog hides the horse: Game's fog pass asks Unit.in_stable).

const TOUCH := 0.8          # tiles past a man's body: he touches the breeder's footprint
const OUT_GRACE := 3.0      # s a horse just out does not go back in by itself
const SHOWN_MAX := 4        # horses inside the paddock draws (more are counted, not drawn)


## Put horse h inside breeder br.
static func put_in(g: Game, h: Unit, br: Building) -> void:
	if h.leader != null and is_instance_valid(h.leader):
		h.leader.led.erase(h)
	h.leader = null
	h.stable = br
	h.order = "stabled"
	h.target = null
	h.order_target = null
	h.queue.clear()
	h.path = PackedVector2Array()
	h.velocity = Vector2.ZERO
	h.bolt_t = 0.0
	h.bolt_to = Vector2.INF
	h.graze_at = Vector2.INF
	h._graze_goal = Vector2.INF
	h.position = br.center()
	h.set_meta("stable_rect", br.rect())
	h.remove_meta("placed")
	h.visible = false
	h.selected = false
	g.selection.erase(h)


## Out of the stable where it stands (the caller puts it somewhere).
static func leave(g: Game, h: Unit) -> void:
	h.stable = null
	if h.order == "stabled":
		h.order = "idle"
	h.set_meta("stable_out", g.clock)
	h.visible = g.human < 0 or g.allied(h.team, g.human) or g.is_visible_to(g.human, h.position)


## It comes out at the breeder's edge on the side of `toward` (the man come for it, where it is sent).
static func come_out(g: Game, h: Unit, toward: Vector2) -> void:
	var br := h.stable
	var at := h.position
	if br != null and is_instance_valid(br) and not br.dead:
		at = door(g, br, toward, h.radius)
	elif h.has_meta("stable_rect"):
		at = edge_out(h.get_meta("stable_rect"), toward, h.radius)     # (its breeder gone: out at the edge of where it stood)
	leave(g, h)
	h.position = at
	h._snap_to_leader(at)          # (a clear spot there: never inside a wall or the next building)
	h.graze_at = h.position
	h._graze_goal = Vector2.INF
	h._graze_t = 2.0
	g.note_move(h)


## The point just outside the breeder's footprint nearest `toward` (a man standing at its edge: beside him). Far away
## (an order across the map): the reachable ring cell nearest it (Game.approach_point).
static func door(g: Game, br: Building, toward: Vector2, rad: float) -> Vector2:
	if br.edge_distance(toward) > 2.0 * Defs.TILE:
		return g.approach_point(br, toward)
	return edge_out(br.rect(), toward, rad)


## The point on rect r's edge nearest `toward`, stepped out by `rad` (+3 px).
static func edge_out(r: Rect2, toward: Vector2, rad: float) -> Vector2:
	var e := toward.clamp(r.position, r.end)
	if r.has_point(toward):
		# (from inside: out through the nearest side)
		var dl := toward.x - r.position.x
		var dr := r.end.x - toward.x
		var dt := toward.y - r.position.y
		var db := r.end.y - toward.y
		var m := minf(minf(dl, dr), minf(dt, db))
		if m == db:
			e = Vector2(toward.x, r.end.y)
		elif m == dt:
			e = Vector2(toward.x, r.position.y)
		elif m == dl:
			e = Vector2(r.position.x, toward.y)
		else:
			e = Vector2(r.end.x, toward.y)
	var out := (e - toward) if r.has_point(toward) else (toward - e)
	if out.length() < 1.0:
		out = toward - r.get_center()
	if out.length() < 1.0:
		out = Vector2.DOWN
	return e + out.normalized() * (rad + 3.0)


## Where a man coming for horse h walks: its breeder's nearest reachable edge while it is inside, else the horse.
static func goal(g: Game, h: Unit, from: Vector2) -> Vector2:
	if h.stable != null and is_instance_valid(h.stable):
		return g.approach_point(h.stable, from)
	return h.position


## How far a man at `p` is from horse h (from its breeder's footprint while it is inside).
static func dist(h: Unit, p: Vector2) -> float:
	if h.stable != null and is_instance_valid(h.stable):
		return h.stable.edge_distance(p)
	return h.position.distance_to(p)


## The breeder of its side that horse h stands in (its footprint, a few px of slack), or null.
static func holder(g: Game, h: Unit) -> Building:
	for b in g.buildings:
		if b.kind == "horse_breeder" and b.team == h.team and not b.dead and b.rect().grow(6.0).has_point(h.position):
			return b
	return null


## Unit._tick_unit for a horse inside: it stays in until someone touches the breeder for it or an order takes it out.
static func tick(g: Game, h: Unit, _delta: float) -> void:
	var br := h.stable
	if br == null:
		# (order "stabled" with no breeder known: a replay's correction or a save; the breeder it stands in, else out)
		br = holder(g, h)
		if br == null or not br.built:
			leave(g, h)
			return
		put_in(g, h, br)
	if not is_instance_valid(br) or br.dead or not br.built:
		var c0 := h.position
		if is_instance_valid(br):
			c0 = br.center() + Vector2(randf_range(-0.4, 0.4) * br.rect().size.x, br.rect().size.y)     # (spread along its edge)
		come_out(g, h, c0)          # (its breeder gone: the horses come out round it)
		return
	if h.into != null and is_instance_valid(h.into):
		come_out(g, h, (h.into as Entity).center())      # (taken to a building or sent to a gun: out on that side)
		return
	if h.leader != null and is_instance_valid(h.leader) and not h.leader.dead:
		come_out(g, h, h.leader.position)
		return
	if h.order != "stabled" and h.order != "idle":
		var to: Vector2 = h.order_point if h.order_point != Vector2.INF else h.position
		if h.order_target is Entity and is_instance_valid(h.order_target):
			to = (h.order_target as Entity).position
		come_out(g, h, to)
		return
	h.order = "stabled"
	h.velocity = Vector2.ZERO
	var c = h.claimed
	if c != null and is_instance_valid(c) and not c.dead and c.is_coming_for(h) \
			and br.edge_distance(c.position) <= c.radius + TOUCH * Defs.TILE:
		come_out(g, h, c.position)  # (he touches the breeder: it comes out to him)


## The horses inside breeder b (host: their `stable`; an online guest or a replay: the order "stabled" on its footprint).
static func inside(g: Game, b: Building) -> Array:
	var out: Array = []
	var r := b.rect()
	for u in g.units_near(r.get_center(), maxf(r.size.x, r.size.y) * 0.75 + 16.0):
		if u.kind == "horse" and not u.dead and u.team == b.team and (u.stable == b or (u.stable == null and u.order == "stabled" and r.grow(6.0).has_point(u.position))):
			out.append(u)
	return out


## May this free horse of ours go into a breeder now?
static func _free(g: Game, h: Unit, steeds: Dictionary) -> bool:
	if h.kind != "horse" or h.dead or h.off_field or h.team < 0 or h.stable != null or h.aboard != null:
		return false
	if h.order != "idle" or h.leader != null or h.into != null or h.hitch_p != Vector2.INF or h.bolt_t > 0.0 or h.selected:
		return false
	if steeds.has(h) or Unit._claim_live(h) or Unit.mounting_onto(h) != null or h.has_meta("placed"):
		return false
	return g.clock - float(h.get_meta("stable_out", -INF)) >= OUT_GRACE


## Every 2 s (Game._horse_res_tick), and at a load (`now`: no grace, the old saves' horses): free horses of ours standing
## at a breeder of ours go in.
static func sweep(g: Game, now := false) -> void:
	var steeds := {}
	for u in g.units:
		if u.steed != null and not u.dead:
			steeds[u.steed] = true
	var reach := float(Defs.HORSES["at_building"]) * Defs.TILE
	for b in g.buildings:
		if b.kind != "horse_breeder" or b.dead or not b.built:
			continue
		var r: Rect2 = b.rect()
		for h in g.units_near(r.get_center(), maxf(r.size.x, r.size.y) * 0.75 + reach + 20.0):
			if h.kind != "horse" or h.team != b.team:
				continue
			if now and h.stable == null and h.order == "idle":
				h.remove_meta("stable_out")
			if _free(g, h, steeds) and b.edge_distance(h.position) <= reach + h.radius:
				put_in(g, h, b)


## A right-click on our breeder with men selected: those who can get on a horse (not workers) each walk to a horse inside
## and mount it; with none, soldiers on foot who can lead one take one each by the reins. False: nobody could (the click
## is the usual one: repair, rally...).
static func take_from(g: Game, us: Array, br: Building, queued: bool) -> bool:
	if not br.built or br.dead:
		return false
	var free: Array = inside(g, br).filter(func(h: Unit) -> bool: return h.horse_rid == 0 and not Unit._claim_live(h))
	if free.is_empty():
		return false
	var mounts: Array = us.filter(func(u) -> bool: return u is Unit and u.can_mount() and not u.is_worker())
	var leaders: Array = [] if not mounts.is_empty() else us.filter(func(u) -> bool: return u is Unit and u.can_rein() and not u.is_worker() and u.lead_count() < u.lead_max())
	var who: Array = mounts if not mounts.is_empty() else leaders
	if who.is_empty():
		return false
	var n := 0
	for u in who:
		if free.is_empty():
			break
		var h: Unit = free.pop_back()
		u.give({"o": "mount" if not mounts.is_empty() else "lead", "e": h}, queued)
		n += 1
	return n > 0
