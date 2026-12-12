class_name FrenzyLook
extends Node2D
## THE FRENZY'S EYE AND THE EATING BITE (frenzy-look, the owner 2026-12-11: "Frenzy needs an indicator like marine stim
## has", "also an animation of the Tyrant Challenger eating", and then: "a red eye on top of the unit ... only that would
## suffice, and as it fades the eye starts to close to indicate the frenzy is ending, when it closes the frenzy faded and
## the eye vanished"; docs/frenzy_look.md).
##
## THE BITE: FRENZY no longer eats at once. The Challenger turns to the prey and plays its bite strip (its attack) for
## BITE s, standing still. The prey is held, pulled in toward its jaws and shrinks; at CRUNCH s the jaws close: the prey is
## gone (a red spatter, bits thrown up, a crunch), and the frenzy starts. The frenzy's numbers are BroodSpells.frenzy_of's,
## unchanged. State (all in the units' Brood state `nb`, so it is saved, sent online and kept in replays like the rest):
##   eater: "fzb" the clock its bite ends, "fzc" the clock the jaws close, "fzp" the prey's serial (an int: nb is sent as
##          plain data), "fz0" the clock its frenzy began, "fz_t"/"fz_s"/"fz_d" the frenzy (BroodSpells)
##   prey:  "eat" (held still: BroodSpells.unit_tick), "fzv" the clock it is swallowed, "fzv0" the clock the bite began
##
## THE EYE, the frenzy's ONLY mark: one red reptile eye (slit pupil, a soft red glow) floating over the unit, where the
## stun stars sit (just over its picture, or over its health bar while that shows), drawn in code on this one layer. It
## opens as the frenzy starts, stays wide open, and over the last CLOSE_SHARE of the frenzy its lids close bit by bit; at
## the frenzy's end it is shut and gone. OVERLAY OPACITY: Entity.ov_a(true), like the other status marks. The card also
## says "FRENZY: n s (+x% speed, +y% damage)" (scripts/ui/hud.gd). Everyone who sees the unit sees it (a guest, a replay:
## it reads only `nb` and the clock). Cheap: only frenzied or biting units are on the list; nothing off screen is drawn.

const BITE := 0.65               # the bite takes this long (the attack strip's 6 frames at 9 a second ~ 0.67 s)
const CRUNCH := 0.42             # the jaws close (the prey is gone, the frenzy starts) this far into it
const PREY_SHRINK := 0.55        # the prey shrinks to this before it is swallowed
const BITS := 0.5                # the bits thrown up at the crunch fly this long
const OPEN_T := 0.25             # the eye opens over this long as the frenzy starts
const CLOSE_SHARE := 0.35        # the lids close over this last share of the frenzy
const EYE_W := 15.0              # the eye's width (about a band buff icon's), px
const EYE_H := 8.0               # its height wide open
const NAME := "FrenzyLayer"

var game: Node = null
var marked := {}                 # Unit -> true while it is frenzied or biting (registered by look())
var _drawn := false
var _ys := {}                    # Unit -> the eye's height last drawn (eased, as the stun stars)


# ------------------------------------------------------------------ the bite (the host / the one running the game)

## FRENZY cast: the bite begins (BroodSpells.frenzy). The frenzy itself starts at the crunch (bite_tick).
static func start_bite(g: Game, u: Unit, prey: Unit) -> void:
	var now: float = g.clock
	u.nb["fzb"] = now + BITE
	u.nb["fzc"] = now + CRUNCH
	u.nb["fzp"] = prey.serial
	u.velocity = Vector2.ZERO
	u.target = null
	u.phase = ""
	if prey.position.distance_to(u.position) > 1.0:
		u.facing = (prey.position - u.position).normalized()
	u.anim_t = 0.0
	u.frame_i = 0
	prey.nb["eat"] = now + CRUNCH + 0.05      # (held still: BroodSpells.unit_tick)
	prey.nb["fzv0"] = now
	prey.nb["fzv"] = now + CRUNCH
	prey.velocity = Vector2.ZERO
	prey.target = null
	prey.phase = ""
	if (u.visible or u.team == g.human) and g.view_rect.has_point(u.position):
		Sfx.play_any(["combat/brute_attack", "bite"], u.position, -6.0)       # (the jaws open: a snarl)


## The prey being eaten (null: gone, or never found).
static func prey_of(g: Game, u: Unit) -> Unit:
	var sn := int(u.nb.get("fzp", -1))
	if sn < 0:
		return null
	for o in g.units_near(u.position, float(u.radius) + 120.0):
		if o.serial == sn and not o.dead:
			return o
	return null


## Biting now? (it stands still and plays its bite strip: Unit._anim_name)
static func biting(u: Unit) -> bool:
	return u.nb.has("fzb") and u.game != null and u.game.clock < float(u.nb["fzb"])


## Its tick while it bites (BroodSpells.unit_tick). True: its tick is used up.
static func bite_tick(u: Unit, _delta: float) -> bool:
	var g := u.game
	if not u.nb.has("fzb"):
		return false
	var now: float = g.clock
	if u.nb.has("fzc"):
		var prey := prey_of(g, u)
		if prey != null:
			# pulled in toward its jaws
			var k := clampf(1.0 - (float(u.nb["fzc"]) - now) / CRUNCH, 0.0, 1.0)
			var mouth := u.position + u.facing * (float(u.radius) + float(prey.radius) * 0.4)
			var p0: Vector2 = prey.position
			prey.position = p0.lerp(mouth, clampf(0.12 + 0.5 * k * k, 0.0, 1.0))
			if prey.position.distance_to(p0) > 0.01:
				g.note_move(prey)
			if mouth.distance_to(u.position) > 1.0 and prey.position.distance_to(u.position) > 1.0:
				u.facing = (prey.position - u.position).normalized()
		if now >= float(u.nb["fzc"]):
			u.nb.erase("fzc")
			if prey != null:
				BroodSpells.frenzy_eat(g, u, prey)        # (the jaws close: gone, the frenzy starts)
			else:
				u.nb.erase("sp:frenzy")                   # (it slipped away or died first: nothing eaten, no cooldown)
			u.nb.erase("fzp")
	if now >= float(u.nb["fzb"]):
		u.nb.erase("fzb")
		u.nb.erase("fzc")
		u.nb.erase("fzp")
		return false
	u.velocity = Vector2.ZERO
	u.target = null
	u.phase = ""
	return true


## The crunch's show (BroodSpells.frenzy_eat, the host): the acid spatter as an effect (so a guest and a replay see it too).
static func crunch_fx(g: Game, u: Unit, at: Vector2) -> void:
	if (u.visible or u.team == g.human) and g.view_rect.has_point(at):
		g.spawn_effect("acid_splash", at, 1.2).modulate = Color(0.9, 0.12, 0.1, 0.9)
	Sfx.play_any(["combat/brute_attack", "bite", "roar"], at, -1.0)


# ------------------------------------------------------------------ the look (every screen)

## Each frame from Unit._animate while it has frenzy, bite or prey state (a guest's and a replay's units too).
static func look(u: Unit) -> void:
	var g = u.game
	if g == null:
		return
	var on := BroodSpells.frenzied(u) and not u.dead
	var biter := u.nb.has("fzb") and not u.dead
	if on or biter:
		var l := layer(g)
		if l != null:
			l.marked[u] = true
	if u.nb.has("fzv") and not u.dead:
		# being eaten: it shrinks and fades as it is pulled in, then it is gone
		var t0 := float(u.nb.get("fzv0", g.clock))
		var k := clampf((g.clock - t0) / maxf(float(u.nb["fzv"]) - t0, 0.05), 0.0, 1.0)
		var sc := lerpf(1.0, PREY_SHRINK, k * k)
		u.scale = Vector2(sc, sc)
		u.modulate.a = lerpf(1.0, 0.55, k)
		if g.clock > float(u.nb["fzv"]) + 1.0:
			# (it got away: its own size again)
			u.nb.erase("fzv")
			u.nb.erase("fzv0")
			u.scale = Vector2.ONE
			u.modulate.a = 1.0
	if not on and not biter and u.nb.has("fz_t"):
		u.nb.erase("fz_t")
		u.nb.erase("fz_s")
		u.nb.erase("fz_d")
		u.nb.erase("fz0")


## Seconds of frenzy left (0: none).
static func left(u: Unit) -> float:
	return maxf(0.0, float(u.nb.get("fz_t", 0.0)) - u.game.clock) if BroodSpells.frenzied(u) else 0.0


## The card's status line while it bites or is frenzied ("": neither). English: the card translates it (Loc, as STUNNED).
static func card_line(u: Unit) -> String:
	if biting(u):
		return "EATING: it bites down on its meal; the frenzy starts when the jaws close"
	if BroodSpells.frenzied(u):
		return "FRENZY: %d s (+%d%% speed, +%d%% damage)" % [int(ceil(left(u))),
				int(round((BroodSpells.frenzy_speed(u) - 1.0) * 100.0)), int(round((BroodSpells.frenzy_dmg(u) - 1.0) * 100.0))]
	return ""


## How open the eye is, 0 (shut, gone) .. 1 (wide open): it opens over OPEN_T, then closes over the last CLOSE_SHARE.
static func openness(u: Unit) -> float:
	if not BroodSpells.frenzied(u):
		return 0.0
	var now: float = u.game.clock
	var t1 := float(u.nb["fz_t"])
	var t0 := float(u.nb.get("fz0", t1 - 10.0))
	var tot := maxf(t1 - t0, 0.5)
	var k_in := clampf((now - t0) / OPEN_T, 0.0, 1.0)
	var k_out := clampf((t1 - now) / (tot * CLOSE_SHARE), 0.0, 1.0)
	k_out = k_out * k_out * (3.0 - 2.0 * k_out)       # (eased: it starts closing slowly, shuts at the end)
	return minf(k_in, k_out)


## The one layer (a child of the Game, over the units; made the first time).
static func layer(g: Node) -> FrenzyLook:
	var l = g.get_node_or_null(NAME)
	if l == null:
		l = FrenzyLook.new()
		l.name = NAME
		l.game = g
		g.add_child(l)
	return l


func _ready() -> void:
	z_index = 3          # (with the stun stars: over the flyers, under the fog clouds)


func _process(_delta: float) -> void:
	if marked.is_empty():
		if _drawn:
			_drawn = false
			queue_redraw()
		return
	for u in marked.keys():
		if not is_instance_valid(u) or u.dead or not (BroodSpells.frenzied(u) or u.nb.has("fzb")):
			marked.erase(u)
			_ys.erase(u)
	_drawn = true
	queue_redraw()


## Where the eye goes over its position (up is negative): just over its picture as drawn now, or over its health bar
## while that shows and is higher (as StunMark._over), eased toward a new height.
func _over(u: Unit) -> float:
	var y: float = u.bar_top(0.0)
	var br := BroodRoot.body_rect(u) if u.sprite != null else Rect2()
	if br.size.y > 2.0:
		var body := br.position.y - u.position.y - 2.0
		y = minf(body, y) if u.hp < u.max_hp else body
	var was = _ys.get(u)
	if was != null and absf(float(was) - y) < 40.0:
		y = lerpf(float(was), y, 0.25)
	_ys[u] = y
	return y


func _draw() -> void:
	if marked.is_empty() or game == null:
		return
	var clk := float(game.clock)
	var vr: Rect2 = game.view_rect
	for u in marked:
		if not is_instance_valid(u) or u.dead or not u.visible or u.off_field:
			continue
		if vr.size != Vector2.ZERO and not vr.grow(40.0).has_point(u.position):
			continue
		_draw_bite(u, clk)
		var k := openness(u)
		if k > 0.0:
			draw_eye(self, u.position + Vector2(0.0, _over(u) - EYE_H * 0.5 - 3.0), k, u.ov_a(true), clk + float(u.serial % 13))


## The jaws snapping shut on the prey, and the bits thrown up at the crunch.
func _draw_bite(u: Unit, clk: float) -> void:
	if u.nb.has("fzb") and clk < float(u.nb["fzb"]):
		var bk := clampf((clk - (float(u.nb["fzb"]) - BITE)) / CRUNCH, 0.0, 1.0)
		var jaw := u.position + u.facing * (float(u.radius) + 6.0) + Vector2(0, -float(u.radius) * 0.8)
		var gap := 11.0 * (1.0 - bk) + 1.0
		for j in 3:
			var x := (float(j) - 1.0) * 4.5
			var up := PackedVector2Array([jaw + Vector2(x - 2.0, -gap - 3.0), jaw + Vector2(x + 2.0, -gap - 3.0), jaw + Vector2(x, -gap + 1.5)])
			var dn := PackedVector2Array([jaw + Vector2(x - 2.0, gap + 3.0), jaw + Vector2(x + 2.0, gap + 3.0), jaw + Vector2(x, gap - 1.5)])
			for fang in [up, dn]:
				draw_colored_polygon(fang, Color(0.98, 0.94, 0.82, 0.95))
				draw_polyline(PackedVector2Array([fang[0], fang[2], fang[1]]), Color(0.15, 0.08, 0.05, 0.8), 0.8)
	var bt := clk - float(u.nb.get("fz0", -99.0))
	if bt >= 0.0 and bt < BITS:
		var k := bt / BITS
		var ph := float(u.serial % 97) * 0.13
		var mouth := u.position + u.facing * float(u.radius) * 0.9 + Vector2(0, -float(u.radius) * 0.9)
		for i in 9:
			var an := float(i) * 2.4 + ph
			var dir := Vector2(cos(an), sin(an) * 0.6 - 0.5)
			var p := mouth + dir * (10.0 + 40.0 * k) + Vector2(0, 55.0 * k * k)       # (thrown up, falling back)
			var rr := (1.5 - 0.8 * k) if i % 3 else (2.2 - 1.2 * k)
			draw_circle(p, maxf(rr, 0.6), Color(0.55, 0.04, 0.03, 1.0 - k) if i % 2 else Color(0.85, 0.12, 0.08, 1.0 - k))


## THE EYE at `c`: a red reptile eye, `k` open (1 wide .. 0 shut), at overlay alpha `a`. Static so a picture tool can draw it.
static func draw_eye(ci: CanvasItem, c: Vector2, k: float, a: float, t := 0.0) -> void:
	var hw := EYE_W * 0.5
	var hh := EYE_H * 0.5 * k
	var n := 14
	# the soft glow behind it (dimmer as it closes)
	var gl := (0.75 + 0.25 * sin(t * 6.0)) * k
	ci.draw_circle(c, hw + 4.0, Color(1.0, 0.1, 0.05, 0.16 * gl * a))
	ci.draw_circle(c, hw + 1.0, Color(1.0, 0.12, 0.05, 0.22 * gl * a))
	# the lids' almond: the outline (dark scaly skin), then the eye inside it
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in n + 1:
		var x := -hw + 2.0 * hw * float(i) / float(n)
		var f := sqrt(maxf(0.0, 1.0 - pow(x / hw, 2.0)))
		outer.append(c + Vector2(x * 1.08, -(hh + 1.6) * f - 0.6))
		inner.append(c + Vector2(x, -hh * f))
	for i in range(n, -1, -1):
		var x := -hw + 2.0 * hw * float(i) / float(n)
		var f := sqrt(maxf(0.0, 1.0 - pow(x / hw, 2.0)))
		outer.append(c + Vector2(x * 1.08, (hh + 1.6) * f + 0.6))
		inner.append(c + Vector2(x, hh * f))
	ci.draw_colored_polygon(outer, Color(0.12, 0.08, 0.04, 0.9 * a))
	if hh > 0.35:
		# the iris: red, hot yellow-orange at its middle
		ci.draw_colored_polygon(inner, Color(0.85, 0.06, 0.04, a))
		ci.draw_circle(c, minf(hh * 0.9, hw * 0.55), Color(1.0, 0.45, 0.1, 0.85 * a))
		ci.draw_circle(c + Vector2(0, 0), minf(hh * 0.5, hw * 0.3), Color(1.0, 0.8, 0.3, 0.7 * a))
		# the slit pupil, as tall as the lids let it be
		var ph := maxf(hh - 0.3, 0.0)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -ph), c + Vector2(1.3, 0), c + Vector2(0, ph), c + Vector2(-1.3, 0)]), Color(0.03, 0.0, 0.0, a))
		# a glint
		ci.draw_circle(c + Vector2(-hw * 0.35, -hh * 0.35), 0.9, Color(1, 0.95, 0.85, 0.8 * a))
	# the lids' edge (a dark line where they meet when nearly shut)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-hw * 1.08, 0), c + Vector2(hw * 1.08, 0)]) if hh <= 0.35 else inner, Color(0.05, 0.03, 0.02, 0.9 * a), 1.0)
