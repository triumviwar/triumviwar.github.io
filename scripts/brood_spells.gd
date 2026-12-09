class_name BroodSpells
## THE BROOD'S SPELLCASTERS (brood-casters, the owner 2026-12-09; docs/brood_casters.md). The three fathers and the Brood
## Mother cast spells, each on its own COOLDOWN (Defs.BROOD_SPELLS):
##   ROAR (the Tyrant Sire): enemies on the ground round him are frightened: they fall back from him and cannot attack.
##   ACID CLOUD (the Venom Sire): a cloud on a spot that eats at the enemies on the ground inside (light units and workers
##     most); cast like the Mist Toad's FOG (Game.cast_order -> Unit.cmd_cast -> Game.cast_spell, a zone "acid").
##   GALE (the Storm Sire): the enemy flyers round him are blown away and staggered.
##   The Mother, a spell a stage: MEND (stage 1: her creatures round her heal), SWARM CALL (stage 2: Raptors burst from
##   her, no supply, they wither), QUAKE (stage 3: the enemies on the ground round her are slowed). Her BITE splashes
##   from stage 2 and sweeps a cone from stage 3 (mother_bite).
## A spell's cooldown is kept in the caster's Brood state (u.nb "sp:<spell>": the clock it is ready again), so it is saved
## and sent online with the rest of it. The computer (AIBroodNew) casts them through ai_tick; `broodspells:off` stops it
## (for measuring; a player's buttons stay).

const ORDER := ["roar", "acid", "gale", "mend", "swarm", "quake"]
const LABEL := {"roar": "ROAR", "acid": "ACID CLOUD", "gale": "GALE", "mend": "MEND", "swarm": "SWARM CALL", "quake": "QUAKE"}
const TITLE := {"roar": "Roar", "acid": "Acid Cloud", "gale": "Gale", "mend": "Mend", "swarm": "Swarm Call", "quake": "Quake"}
## The computer's casting (`broodspells:off`: it never casts; a measuring switch).
static var AI_ON := not OS.get_cmdline_user_args().has("broodspells:off")
## Casts so far, a side each: {team: {spell: n}} (read by tools/qa_match.gd and the tests).
static var counts := {}


# ------------------------------------------------------------------ who, when

static func info(s: String) -> Dictionary:
	return Defs.BROOD_SPELLS[s]


## The spells this creature has (the Mother's by her stage too: the locked ones are on her card, greyed).
static func spells_of(u: Unit) -> Array:
	var out: Array = []
	for s in ORDER:
		if String(info(s)["who"]) == u.kind:
			out.append(s)
	return out


static func ready_left(g: Game, u: Unit, s: String) -> float:
	return maxf(0.0, float(u.nb.get("sp:" + s, 0.0)) - g.clock)


## Why `u` can't cast `s` now ("" = it can).
static func problem(g: Game, u: Unit, s: String) -> String:
	var d := info(s)
	if u == null or u.kind != String(d["who"]):
		return "Nobody here can cast that."
	if u.dead or u.off_field:
		return "It can't cast now."
	if u.net_t > 0.0:
		return "It is caught in a net: no spells until it is free."
	if BroodRoot.in_cocoon(u):
		return "Not out of its cocoon yet."
	if d.has("stage") and BroodNew.stage(u) < int(d["stage"]):
		return Loc.t("Needs the Brood Mother at stage %d (GROW her).") % (int(d["stage"]) + 1)
	var left := ready_left(g, u, s)
	if left > 0.0:
		return Loc.t("Not ready yet: %d s.") % int(ceil(left))
	return ""


static func _count(t: int, s: String) -> void:
	if not counts.has(t):
		counts[t] = {}
	counts[t][s] = int(counts[t].get(s, 0)) + 1


static func _spent(g: Game, u: Unit, s: String) -> void:
	u.nb["sp:" + s] = g.clock + float(info(s)["cd"])
	_count(u.team, s)
	if g.mlog:
		g.mlog.add("%s's %s cast %s" % [g.mlog.who(u.team), String(u.d["name"]), String(TITLE[s]).to_upper()])


## The button (or the computer): the first selected caster of it that can, casts it (ACID CLOUD goes by Game.cast_order).
static func order(g: Game, list: Array, s: String) -> void:
	var why := "Nobody here can cast that."
	for u in list:
		if not (u is Unit) or u.dead or u.kind != String(info(s)["who"]):
			continue
		var w := problem(g, u, s)
		if w == "":
			cast(g, u, s)
			return
		why = w
	if not list.is_empty() and list[0] is Unit:
		g.tell(list[0].team, why)


## Can `o` be frightened, slowed... by the Brood's spells at all? (not the heavy: engines, guns, Sires, the Mother,
## rooted creatures, eggs)
static func shrugs(o: Unit) -> bool:
	if o.dead or o.off_field or o.aboard:
		return true
	if int(o.d["supply"]) >= int(Defs.TONGUE["heavy"]) or o.has_tag("massive") or (Defs.TONGUE["no_pull"] as Array).has(o.kind):
		return true
	if BroodNew.is_father(o.kind) or o.kind == BroodNew.QUEEN or o.kind == BroodNew.EGG or o.kind == BroodNew.PILE:
		return true
	if o._k_nb and o.tesla_mode != "packed":
		return true
	return false


## The instant spells (every one but ACID CLOUD, which is cast on a spot).
static func cast(g: Game, u: Unit, s: String) -> void:
	if s == "acid":
		return
	var d := info(s)
	var p := u.position
	var seen := u.visible or u.team == g.human
	match s:
		"roar":
			var r := float(d["r"])
			var n := 0
			for o in g.units_near(p, r + 20.0):
				if not g.hostile(o.team, u.team) or o.is_air() or shrugs(o) or o.position.distance_to(p) > r + o.radius:
					continue
				o.fear_t = maxf(o.fear_t, float(d["fear"]))
				o.fear_from = p
				o.target = null
				o.phase = ""
				n += 1
			g.area_mark("ring", u.team, p, Vector2.ZERO, r, 0.0, "roar", 0.8, false, true)
			Sfx.play_any(["brood/breath_tyrannosaur", "roar", "combat/brute_attack"], p, 2.0)
			if seen:
				g.float_text(p + Vector2(0, -60), "ROAR!", Color(1.0, 0.55, 0.35))
			if g.mlog:
				g.mlog.add("%s's Tyrant Sire roared: %d enemies fall back" % [g.mlog.who(u.team), n])
		"gale":
			var r2 := float(d["r"])
			for o in g.units_near(p, r2 + 20.0):
				if not g.hostile(o.team, u.team) or not o.is_air() or o.dead or o.off_field or o.position.distance_to(p) > r2 + o.radius:
					continue
				var away: Vector2 = o.position - p
				if away.length() < 1.0:
					away = Vector2.from_angle(randf() * TAU)
				o.gale_t = float(d["push_t"])
				o.gale_v = away.normalized() * float(d["push"]) / float(d["push_t"])
				o.stun(float(d["stun"]))
				o.target = null
				o.phase = ""
			g.area_mark("ring", u.team, p, Vector2.ZERO, r2, 0.0, "gale", 0.8, false, true)
			Sfx.play_any(["brood/breath_pterodactyl", "roar"], p, 1.0)
			if seen:
				g.float_text(p + Vector2(0, -60), "GALE!", Color(0.7, 0.9, 1.0))
		"mend":
			var r3 := float(d["r"])
			for o in g.units_near(p, r3 + 20.0):
				if o == u or o.team != u.team or o.dead or o.d["faction"] != "brood" or o.kind == BroodNew.EGG or o.kind == BroodNew.PILE:
					continue
				if o.hp >= o.max_hp or o.position.distance_to(p) > r3 + o.radius:
					continue
				o.hp = minf(o.max_hp, o.hp + o.max_hp * float(d["share"]))
				if o.visible and g.view_rect.has_point(o.position):
					g.spawn_effect("acid_splash", o.position, 0.8).modulate = Color(0.55, 1.0, 0.6, 0.7)
			g.area_mark("ring", u.team, p, Vector2.ZERO, r3, 0.0, "mend", 0.9, false, true)
			Sfx.play_any(["combat/mist_toad_miasma", "brood/hatch", "hatch"], p)
			if seen:
				g.float_text(p + Vector2(0, -70), "MEND", Color(0.55, 1.0, 0.6))
		"swarm":
			var k := int(d["n"])
			for i in k:
				var at := p + Vector2.from_angle(TAU * float(i) / float(k) + randf() * 0.3) * (u.radius + 14.0)
				at = g.resolve_terrain(at, p, 7.0, u.team)
				var r4 := g._add_unit("raptor", u.team, at)
				r4.nb["swl"] = g.clock + float(d["life"])
				r4.facing = (at - p).normalized()
				BroodRoot.start_pass(g, r4)       # (out through her own footprint and her rooted creatures)
			if seen:
				g.float_text(p + Vector2(0, -70), "SWARM CALL", Color(0.95, 0.85, 0.4))
			Sfx.play_any(["brood/hatch", "hatch"], p, 3.0)
		"quake":
			var r5 := float(d["r"])
			for o in g.units_near(p, r5 + 20.0):
				if not g.hostile(o.team, u.team) or o.is_air() or o.dead or o.off_field or o.position.distance_to(p) > r5 + o.radius:
					continue
				o.slow_t = maxf(o.slow_t, float(d["slow"]))
				if o.visible and randf() < 0.5 and g.view_rect.has_point(o.position):
					g.spawn_effect("dust", o.position, 1.0).scale = Vector2(0.5, 0.5)
			g.area_mark("ring", u.team, p, Vector2.ZERO, r5, 0.0, "quake", 1.0, false, true)
			for i in 6:
				var q := p + Vector2.from_angle(TAU * i / 6.0) * r5 * 0.55
				if g.view_rect.has_point(q):
					g.spawn_effect("dust", q, 1.4).scale = Vector2(0.9, 0.7)
			Sfx.play_any(["collapse", "boom"], p, -2.0)
			if seen:
				g.float_text(p + Vector2(0, -70), "QUAKE", Color(0.85, 0.7, 0.45))
	_spent(g, u, s)


# ------------------------------------------------------------------ ACID CLOUD (a zone, Game.zones)

static func acid_start(g: Game, u: Unit, z: Dictionary) -> void:
	var d := info("acid")
	z["r"] = float(d["radius"])
	z["t"] = float(d["time"])
	_spent(g, u, "acid")
	Sfx.play_any(["acid", "combat/spitter_attack"], z["pos"])


const ACID_PULSE := 0.5


static func tick_acid(g: Game, z: Dictionary, delta: float) -> void:
	var d := info("acid")
	# (in pulses of ACID_PULSE s, not a sliver every tick: each hit flashes the unit)
	z["pulse"] = float(z.get("pulse", 0.0)) + delta
	if float(z["pulse"]) < ACID_PULSE:
		return
	delta = float(z["pulse"])
	z["pulse"] = 0.0
	var p: Vector2 = z["pos"]
	var r: float = z["r"]
	var c = z["caster"]
	var src: Entity = c if is_instance_valid(c) and not c.dead else null
	for o in g.units_near(p, r + 20.0):
		if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, int(z["team"])) or not g.in_ellipse(p, o.position, r + o.radius):
			continue
		var k := 1.0
		if o.is_worker():
			k = float(d["worker"])
		elif o.has_tag("light"):
			k = float(d["light"])
		o.take_damage(float(d["dps"]) * k * delta, src, Unit.BLOW_BROOD)


# ------------------------------------------------------------------ on the unit (Unit._tick_unit)

## A frightened unit falls back, a gale carries a flyer, a called Raptor withers. True: its tick is used up.
static func unit_tick(u: Unit, delta: float) -> bool:
	var g := u.game
	if u.nb.has("swl") and g.clock >= float(u.nb["swl"]):
		if u.visible and g.view_rect.has_point(u.position):
			g.spawn_effect("dust", u.position, 1.0).scale = Vector2(0.5, 0.5)
		g.consume_unit(u)          # (withers away: no body, no loss)
		return true
	if u.gale_t > 0.0:
		u.gale_t -= delta
		u.position = (u.position + u.gale_v * delta).clamp(Vector2(8, 8), Vector2(Game.W, Game.H) * Game.T - Vector2(8, 8))
		g.note_move(u)
		return true
	if u.fear_t > 0.0:
		u.fear_t -= delta
		u.target = null
		u.phase = ""
		var away := u.position - u.fear_from
		if away.length() < 1.0:
			away = -u.facing
		u._move(away.normalized() * u.speed, delta)
		return true
	return false


# ------------------------------------------------------------------ the Mother's bite (Unit._strike)

static func mother_bite(u: Unit, e: Entity, dmg: float) -> void:
	var st := BroodNew.stage(u)
	if st < 1 or not (e is Unit):
		return
	var g := u.game
	var b: Dictionary = Defs.MOTHER_BITE
	if st == 1:
		var r := float(b["splash"])
		for o in g.units_near(e.position, r + 16.0):
			if o == e or o.dead or o.off_field or o.is_air() or not g.hostile(o.team, u.team) or o.position.distance_to(e.position) > r + o.radius:
				continue
			o.take_damage(dmg * float(b["splash_k"]), u, Unit.BLOW_BROOD)
		g.area_mark("ring", u.team, e.position, Vector2.ZERO, r, 0.0, "acid")
	else:
		var reach := float(b["cone_reach"])
		var fw := (e.position - u.position).normalized() if e.position != u.position else u.facing
		var half := deg_to_rad(float(b["cone_deg"]))
		var n := 0
		for o in g.units_near(u.position, reach + 16.0):
			if n >= int(b["cone_n"]):
				break
			if o == e or o.dead or o.off_field or o.is_air() or not g.hostile(o.team, u.team):
				continue
			var v: Vector2 = o.position - u.position
			if v.length() > reach + o.radius or absf(fw.angle_to(v)) > half:
				continue
			o.take_damage(dmg * float(b["cone_k"]), u, Unit.BLOW_BROOD)
			n += 1
		g.area_mark("wedge", u.team, u.position, fw, reach, half, "acid")


# ------------------------------------------------------------------ the card (HUD._nb_buttons)

static func card(hud, list: Array, units: Array) -> void:
	var g: Game = hud.game
	for s in ORDER:
		var d := info(s)
		var mine := units.filter(func(o) -> bool: return o is Unit and o.kind == String(d["who"]) and o.team == g.human and not o.dead)
		if mine.is_empty():
			continue
		if d.has("stage") and not hud._full_card and mine.all(func(o: Unit) -> bool: return BroodNew.stage(o) < int(d["stage"])):
			continue          # (the Mother's spell of a later stage: on her card once she has grown to it)
		var free := mine.filter(func(o: Unit) -> bool: return problem(g, o, s) == "")
		var u0: Unit = free[0] if not free.is_empty() else mine[0]
		var why := "" if not free.is_empty() else problem(g, u0, s)
		var left := ready_left(g, u0, s)
		var corner := ("%ds" % int(ceil(left))) if free.is_empty() and left > 0.0 else ""
		var lab := String(LABEL[s])
		hud._tip_for[lab] = [String(TITLE[s]), tip(s), Loc.t("Cooldown %d s") % int(d["cd"])]
		var ss: String = s
		list.append(["ab_bs_" + s, lab, func() -> void:
			if ss == "acid":
				hud.controls.mode = "cast"
				hud.controls.cast_spell = "acid"
			else:
				g.brood_spell(g.selected_units(), ss), why == "", why, corner])


static func tip(s: String) -> String:
	var d := info(s)
	match s:
		"roar":
			return Loc.t("He roars: enemies on the ground within %d tiles are frightened for %d s. They fall back from him and cannot attack. Heavy engines, guns, the Sires and the Brood Mother shrug it off.") % [int(round(float(d["r"]) / Defs.TILE)), int(d["fear"])]
		"acid":
			return Loc.t("Pick a spot within %d tiles: an acid cloud lies there for %d s and eats %d health a second from every enemy on the ground inside, x%.1f on light units and x%.1f on workers. Rooted, he spits it only within his reach.") % [int(round(float(d["range"]) / Defs.TILE)), int(d["time"]), int(d["dps"]), float(d["light"]), float(d["worker"])]
		"gale":
			return Loc.t("He beats his wings: enemy flyers within %d tiles are blown about %d tiles away and staggered for %.1f s.") % [int(round(float(d["r"]) / Defs.TILE)), int(round(float(d["push"]) / Defs.TILE)), float(d["stun"])]
		"mend":
			return Loc.t("Her creatures within %d tiles (not herself) heal %d%% of their health at once.") % [int(round(float(d["r"]) / Defs.TILE)), int(round(float(d["share"]) * 100.0))]
		"swarm":
			return Loc.t("Stage 2: %d Raptors burst from her at once. They need no supply and wither after %d s. From stage 2 her bite also splashes the enemies round its target.") % [int(d["n"]), int(d["life"])]
		"quake":
			return Loc.t("Stage 3: she shakes the ground: enemies on the ground within %d tiles are slowed for %d s. From stage 3 her bite sweeps a wide cone in front of her.") % [int(round(float(d["r"]) / Defs.TILE)), int(d["slow"])]
	return ""


# ------------------------------------------------------------------ stand-in icons (64 x 64, drawn in code)

static var _icons := {}


static func icon(name: String) -> Texture2D:
	if not name.begins_with("ab_bs_"):
		return null
	if _icons.has(name):
		return _icons[name]
	var s := name.substr(6)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.12, 0.16, 0.11))
	var green := Color(0.45, 0.85, 0.3)
	_rect(img, 0, 0, 64, 2, green)
	_rect(img, 0, 62, 64, 2, green)
	match s:
		"roar":
			# a jaw wide open, sound rings
			_disc(img, 22, 34, 14.0, Color(0.55, 0.32, 0.18))
			_disc(img, 26, 34, 7.0, Color(0.2, 0.05, 0.05))
			for k in 3:
				_ring(img, 26, 34, 18.0 + k * 8.0, 2.0, Color(1.0, 0.55, 0.35, 0.9 - k * 0.2), -0.9, 0.9)
		"acid":
			for k in 7:
				var a := TAU * k / 7.0
				_disc(img, 32 + int(cos(a) * 13.0), 36 + int(sin(a) * 9.0), 10.0, Color(0.55, 0.85, 0.2, 0.85))
			_disc(img, 32, 34, 9.0, Color(0.8, 1.0, 0.35))
			_disc(img, 26, 18, 3.0, Color(0.8, 1.0, 0.35))
			_disc(img, 38, 14, 2.0, Color(0.8, 1.0, 0.35))
		"gale":
			for k in 4:
				_ring(img, 20, 32, 8.0 + k * 9.0, 2.5, Color(0.7, 0.9, 1.0, 0.95 - k * 0.15), -0.8, 0.8)
			_disc(img, 16, 32, 5.0, Color(0.4, 0.55, 0.75))
		"mend":
			_rect(img, 27, 14, 10, 36, Color(0.5, 1.0, 0.55))
			_rect(img, 14, 27, 36, 10, Color(0.5, 1.0, 0.55))
		"swarm":
			for k in 6:
				var a2 := TAU * k / 6.0
				_disc(img, 32 + int(cos(a2) * 18.0), 32 + int(sin(a2) * 18.0), 5.0, Color(0.95, 0.8, 0.35))
			_disc(img, 32, 32, 9.0, Color(0.85, 0.8, 0.65))
		"quake":
			_rect(img, 6, 44, 52, 6, Color(0.55, 0.42, 0.28))
			for k in 5:
				_rect(img, 10 + k * 10, 30 - (k % 2) * 8, 3, 14 + (k % 2) * 8, Color(0.85, 0.7, 0.45))
	var t := ImageTexture.create_from_image(img)
	_icons[name] = t
	return t


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


static func _disc(img: Image, cx: int, cy: int, r: float, c: Color) -> void:
	for y in range(maxi(0, cy - int(r) - 1), mini(64, cy + int(r) + 2)):
		for x in range(maxi(0, cx - int(r) - 1), mini(64, cx + int(r) + 2)):
			if Vector2(x - cx, y - cy).length() <= r:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


static func _ring(img: Image, cx: int, cy: int, r: float, w: float, c: Color, a0: float, a1: float) -> void:
	for y in 64:
		for x in 64:
			var v := Vector2(x - cx, y - cy)
			if absf(v.length() - r) <= w * 0.5 and v.angle() >= a0 and v.angle() <= a1:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


# ------------------------------------------------------------------ the computer (AIBroodNew._tick_ai)

## Every half second (two at Easy), from what its side sees (Game.ai_units_near): each father and the Mother cast when
## it pays.
static func ai_tick(ai, delta: float) -> void:
	if not AI_ON:
		return
	var left := float(ai.get_meta("bsp_t", 0.0)) - delta
	if left > 0.0:
		ai.set_meta("bsp_t", left)
		return
	ai.set_meta("bsp_t", 2.0 if ai.difficulty <= 0 else 0.5)
	var g: Game = ai.game
	var tm: int = ai.team
	for u in g.units:
		if u.team != tm or u.dead or not u._k_nb:
			continue
		for s in spells_of(u):
			if problem(g, u, s) != "":
				continue
			if s == "acid":
				if u.order != "cast":
					var at := _ai_acid_spot(g, tm, u)
					if at != Vector2.INF:
						u.cmd_cast("acid", at)
			elif _ai_wants(g, tm, u, s):
				cast(g, u, s)


static func _ai_wants(g: Game, tm: int, u: Unit, s: String) -> bool:
	var d := info(s)
	match s:
		"roar":
			var n := 0
			for o in g.ai_units_near(tm, u.position, float(d["r"])):
				if g.hostile(o.team, tm) and not o.is_air() and not shrugs(o) and not o.is_worker():
					n += 1
			return n >= 3
		"gale":
			var w := 0.0
			for o in g.ai_units_near(tm, u.position, float(d["r"])):
				if g.hostile(o.team, tm) and o.is_air() and not o.dead and not o.off_field:
					w += 1.0 if int(o.d["supply"]) < 2 else 2.0
			return w >= 2.0
		"mend":
			var miss := 0.0
			var hurt := 0
			for o in g.ai_units_near(tm, u.position, float(d["r"])):
				if o == u or o.team != tm or o.dead or o.kind == BroodNew.EGG or o.kind == BroodNew.PILE or o.d["faction"] != "brood":
					continue
				if o.hp < o.max_hp * 0.8:
					miss += minf(o.max_hp - o.hp, o.max_hp * float(d["share"]))
					hurt += 1
			return miss >= 250.0 and hurt >= 2
		"swarm":
			var foes := 0
			for o in g.ai_units_near(tm, u.position, 12.0 * Defs.TILE):
				if g.hostile(o.team, tm) and not o.is_worker() and o.armed():
					foes += 1
			return foes >= 3 or (foes >= 1 and u.hp < u.max_hp * 0.7)
		"quake":
			var n2 := 0
			for o in g.ai_units_near(tm, u.position, float(d["r"])):
				if g.hostile(o.team, tm) and not o.is_air() and not o.dead:
					n2 += 1
			return n2 >= 5 or (n2 >= 3 and u.hp < u.max_hp * 0.6)
	return false


## The densest clump of enemies on the ground it can reach and sees (light units and workers count more); INF: none
## worth a cloud.
static func _ai_acid_spot(g: Game, tm: int, u: Unit) -> Vector2:
	var d := info("acid")
	var rng := float(d["range"])
	var r := float(d["radius"])
	var rooted := u.tesla_mode != "packed"
	var best := Vector2.INF
	var score := 3.5
	for e in g.ai_units_near(tm, u.position, rng + r):
		if not g.hostile(e.team, tm) or e.dead or e.off_field or e.is_air():
			continue
		var at: Vector2 = e.position
		if at.distance_to(u.position) > rng:
			if rooted:
				continue
			at = u.position + (at - u.position).normalized() * rng
		if g.zones.any(func(z: Dictionary) -> bool: return z["kind"] == "acid" and int(z["team"]) == tm and (z["pos"] as Vector2).distance_to(at) < r):
			continue
		var sc := 0.0
		for o in g.ai_units_near(tm, at, r):
			if o.dead or o.off_field or o.is_air() or not g.hostile(o.team, tm):
				continue
			sc += 2.0 if o.is_worker() else (1.5 if o.has_tag("light") else 1.0)
		if sc > score:
			score = sc
			best = at
	return best
