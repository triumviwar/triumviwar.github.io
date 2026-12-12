extends SceneTree
## DEVOUR, FRENZY AND ARMOUR AS THE SWITCH (brood-devour, docs/brood_devour.md; the owner 2026-12-09):
##  [tags]    the young (Raptors, Spitters, Hatchlings) are light; every mature unit (the three Challengers) is armoured;
##            `matarmor:off` (Defs.mat_armor false) puts the Tyrant and Storm Challengers back to light
##  [devour]  a hurt Tyrant Challenger eats a body beside it: it heals by the body's health left (x share, capped), the
##            body leaves the harvest list (no grub can take it), it stands still while eating, then the cooldown
##  [reach]   a body too far away: no DEVOUR
##  [air]     a Storm Challenger swoops down onto a body farther away and lands on it
##  [mother]  the Brood Mother and a Sire devour too
##  [frenzy]  a Tyrant Challenger eats the cheapest young creature beside it (a Raptor before a Spitter): it is gone, no
##            body; speed and damage up for a while; a bigger meal gives a stronger, longer frenzy; it wears off
##  [limits]  no FRENZY on the Mother, a Sire, a grub, a rooted creature or a flyer; on its cooldown; a Venom Challenger
##            has no FRENZY
##  [ai]      the Brood computer DEVOURs when hurt by a body, FRENZYs in a fight eating a cheap young one already hurt
##  [keys]    DEVOUR Q and FRENZY F on a Challenger's card; the Mother's full card keeps WORKERS keyed
##  [switch]  `devour:off` / `frenzy:off` take the abilities away
##   godot --headless --fixed-fps 30 --script res://tools/test_brood_devour.gd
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


func spawn(k: String, t: int, p: Vector2) -> Unit:
	return g._add_unit(k, t, p)


func clear_round(p: Vector2, r: float, keep: Array) -> void:
	for u in g.units.duplicate():
		if not u.dead and u.position.distance_to(p) < r and not keep.has(u):
			g.consume_unit(u)
	for c in g.corpses.duplicate():
		if is_instance_valid(c) and c.position.distance_to(p) < r:
			g.tear_body(c)


## A body lying at p (a musketeer of the other side, killed there).
func body_at(p: Vector2) -> Unit:
	var m := spawn("musketeer", 1, p)
	m.take_damage(9999.0, null, Unit.BLOW_MELEE)
	return m


func _run() -> void:
	await process_frame
	main.start({"map": "hollowfen", "seed": 4242, "slots": [
		{"who": "you", "faction": "brood", "colour": 0, "side": 0},
		{"who": "you", "faction": "crown", "colour": 1, "side": 1}]})
	await process_frame
	await process_frame
	g = main.game
	paused = false
	for a in g.ais:
		a.set_process(false)
		a.set_physics_process(false)
	await wait(1.0)
	var mid := Vector2(Game.W, Game.H) * Game.T * 0.5
	mid = g.cell_center(g.nearest_free(g.cell_of(mid), 20))
	clear_round(mid, 700.0, [])

	# ---- [tags]
	for k in ["raptor", "spitter", "hatchlings"]:
		check(Defs.has_tag(k, "light") and not Defs.has_tag(k, "armored"), "[tags] the young %s is light" % k)
	for k in ["tyrant_challenger", "venom_challenger", "storm_challenger"]:
		check(Defs.has_tag(k, "armored") and not Defs.has_tag(k, "light"), "[tags] the mature %s is armoured" % k)
	var tc := spawn("tyrant_challenger", 0, mid)
	check(tc.has_tag("armored") and tc.tags() == ["armored"], "[tags] a Tyrant Challenger on the field is armoured")
	Defs.mat_armor = false
	check(tc.has_tag("light") and not tc.has_tag("armored") and Defs.has_tag("storm_challenger", "light"), "[tags] matarmor:off: light again")
	check(Defs.has_tag("venom_challenger", "armored"), "[tags] matarmor:off leaves the Venom Challenger armoured (it always was)")
	Defs.mat_armor = true

	# ---- [devour]
	tc.hp = 30.0
	var b := body_at(mid + Vector2(30, 0))
	await wait(0.3)
	check(g.corpses.has(b), "[devour] the musketeer's body lies there for the grubs")
	check(BroodSpells.spells_of(tc).has("devour") and BroodSpells.spells_of(tc).has("frenzy"), "[devour] the Tyrant Challenger has DEVOUR and FRENZY")
	check(BroodSpells.problem(g, tc, "devour") == "", "[devour] it can DEVOUR the body beside it (%s)" % BroodSpells.problem(g, tc, "devour"))
	var left: float = b.body_left()
	var want := minf(left * float(Defs.BROOD_SPELLS["devour"]["share"]), tc.max_hp * float(Defs.BROOD_SPELLS["devour"]["cap"]))
	var hp0 := tc.hp
	g.brood_spell([tc], "devour")
	check(absf(tc.hp - hp0 - want) < 0.5 and want > 10.0, "[devour] it heals %.0f (body had %.0f left; healed %.0f)" % [want, left, tc.hp - hp0])
	check(not g.corpses.has(b) and b.torn, "[devour] the body is gone: off the harvest list, no grub can wrap it")
	check(tc.nb.has("eat"), "[devour] it stands still while it eats")
	check(BroodSpells.problem(g, tc, "devour") != "", "[devour] on its cooldown now")
	check(int(BroodSpells.devoured.get(0, {}).get("bodies", 0)) == 1, "[devour] counted for the side")
	await wait(1.0)
	check(not tc.nb.has("eat"), "[devour] done eating after %.1f s" % float(Defs.BROOD_SPELLS["devour"]["eat"]))

	# ---- [reach]
	var tc2 := spawn("tyrant_challenger", 0, mid + Vector2(0, 200))
	tc2.hp = 40.0
	var far := body_at(mid + Vector2(260, 200))
	await wait(0.3)
	check(BroodSpells.problem(g, tc2, "devour") == "No body close enough to eat.", "[reach] a body 260 px away is too far for a ground creature")

	# ---- [air]
	var sc := spawn("storm_challenger", 0, mid + Vector2(140, 200))
	sc.hp = 60.0
	await wait(0.2)
	check(BroodSpells.problem(g, sc, "devour") == "", "[air] a Storm Challenger can swoop on a body %.0f px away" % sc.position.distance_to(far.position))
	var hpa := sc.hp
	BroodSpells.cast(g, sc, "devour")
	check(sc.position.distance_to(far.position) < 10.0 and sc.hp > hpa and far.torn, "[air] it lands on the body and eats it")

	# ---- [mother]
	var q: Unit = BroodNew.queen(g, 0)
	var qb := body_at(q.position + Vector2(q.radius + 20, 0))
	await wait(0.3)
	q.hp = q.max_hp * 0.5
	var qh := q.hp
	check(BroodSpells.problem(g, q, "devour") == "", "[mother] the Brood Mother can DEVOUR (%s)" % BroodSpells.problem(g, q, "devour"))
	BroodSpells.cast(g, q, "devour")
	check(q.hp > qh and qb.torn, "[mother] she eats the body and heals %.0f" % (q.hp - qh))
	var sire := spawn(BroodNew.FATHER, 0, mid + Vector2(-250, -200))
	var sb := body_at(sire.position + Vector2(sire.radius + 10, 0))
	await wait(0.3)
	sire.hp = 300.0
	BroodSpells.cast(g, sire, "devour")
	check(sire.hp > 300.0 and sb.torn, "[mother] a Tyrant Sire devours too")
	var rap0 := spawn("raptor", 0, mid + Vector2(-250, 100))
	check(not BroodSpells.spells_of(rap0).has("devour"), "[mother] a young Raptor cannot DEVOUR")
	g.consume_unit(rap0)

	# ---- [frenzy]
	var fp := mid + Vector2(0, -220)
	var fc := spawn("tyrant_challenger", 0, fp)
	var rap := spawn("raptor", 0, fp + Vector2(22, 0))
	var spit := spawn("spitter", 0, fp + Vector2(-26, 0))
	await wait(0.3)
	check(BroodSpells.frenzy_prey(g, fc) == rap, "[frenzy] the cheapest beside it is picked: the Raptor")
	var bodies0 := g.corpses.size()
	var rhp := rap.hp
	g.brood_spell([fc], "frenzy")
	await wait(FrenzyLook.CRUNCH + 0.15)      # (frenzy-look: it bites first, the jaws close CRUNCH s later)
	check((not is_instance_valid(rap) or rap.dead) and not g.units.has(rap) and g.corpses.size() == bodies0, "[frenzy] the Raptor is eaten whole: gone, no body")
	var f1 := BroodSpells.frenzy_of(rhp, fc.max_hp)
	check(BroodSpells.frenzied(fc) and absf(BroodSpells.frenzy_speed(fc) - float(f1[0])) < 0.001 and BroodSpells.frenzy_dmg(fc) > 1.05,
			"[frenzy] frenzied: speed x%.2f, damage x%.2f for %.1f s" % [f1[0], f1[1], f1[2]])
	var f2 := BroodSpells.frenzy_of(spit.hp, fc.max_hp)
	var f3 := BroodSpells.frenzy_of(240.0, fc.max_hp)
	check(float(f2[0]) > float(f1[0]) and float(f2[1]) > float(f1[1]) and float(f2[2]) > float(f1[2]), "[frenzy] a Spitter (more health) gives more: x%.2f / x%.2f / %.1f s" % f2)
	check(float(f3[0]) <= 1.0 + float(Defs.BROOD_SPELLS["frenzy"]["speed_max"]) + 0.001 and float(f3[2]) <= float(Defs.BROOD_SPELLS["frenzy"]["t_max"]) + 0.001, "[frenzy] capped: a Brute gives x%.2f / x%.2f / %.1f s" % f3)
	await wait(0.2)
	check(FrenzyLook.openness(fc) > 0.9, "[frenzy] it shows: the red eye over it, wide open")
	# the bite: the same blow, frenzied and not
	var dummy := spawn("musketeer", 1, fp + Vector2(0, 30))
	dummy.hold_fire = true
	var dh := dummy.hp
	fc._strike(dummy)
	var hit_fz := dh - dummy.hp
	var fz_t: float = fc.nb["fz_t"]
	fc.nb["fz_t"] = g.clock - 1.0
	dummy.hp = dh
	fc._strike(dummy)
	var hit_plain := dh - dummy.hp
	fc.nb["fz_t"] = fz_t
	check(hit_plain > 0.0 and hit_fz > hit_plain * 1.05, "[frenzy] its bite is harder: %.1f v %.1f" % [hit_fz, hit_plain])
	# the speed it walks at
	var sp_fz := fc.speed
	check(sp_fz > 0.0, "[frenzy] speed now %.0f" % sp_fz)
	await wait(float(f1[2]) + 0.5)
	check(not BroodSpells.frenzied(fc) and not fc.nb.has("fz_t"), "[frenzy] it wears off after %.1f s" % f1[2])
	check(FrenzyLook.openness(fc) == 0.0, "[frenzy] the eye goes with it")
	check(fc.speed < sp_fz, "[frenzy] and it walks slower again: %.0f v %.0f" % [fc.speed, sp_fz])
	check(BroodSpells.problem(g, fc, "frenzy") != "", "[limits] FRENZY is on its cooldown (%s)" % BroodSpells.problem(g, fc, "frenzy"))
	g.consume_unit(dummy)

	# ---- [limits]
	var lp := mid + Vector2(260, -220)
	var lc := spawn("tyrant_challenger", 0, lp)
	var grub := spawn("grub", 0, lp + Vector2(20, 0))
	var hat := spawn("hatchlings", 0, lp + Vector2(-20, 0))
	var vsire := spawn(BroodNew.DILO, 0, lp + Vector2(0, 40))
	await wait(0.3)
	check(BroodSpells.frenzy_prey(g, lc) == null, "[limits] no prey among a grub, a flyer and a Sire (%s)" % str(BroodSpells.frenzy_prey(g, lc)))
	check(BroodSpells.problem(g, lc, "frenzy") == "No young creature beside it to eat.", "[limits] the button says why")
	var vc := spawn("venom_challenger", 0, lp + Vector2(0, -40))
	check(not BroodSpells.spells_of(vc).has("frenzy") and BroodSpells.spells_of(vc).has("devour"), "[limits] a Venom Challenger devours but has no FRENZY")
	check(not BroodSpells.spells_of(q).has("frenzy"), "[limits] the Mother has no FRENZY")
	for u in [grub, hat, vsire, vc, lc]:
		g.consume_unit(u)

	# ---- [ai]
	BroodSpells.counts.clear()
	var ai = load("res://scripts/ai_brood_new.gd").new()
	ai.game = g
	ai.team = 0
	ai.difficulty = 2
	var ap := mid + Vector2(-260, 220)
	var hurt := spawn("tyrant_challenger", 0, ap)
	hurt.hp = 40.0
	body_at(ap + Vector2(25, 0))
	var fight := spawn("tyrant_challenger", 0, ap + Vector2(0, -120))
	var whole := spawn("raptor", 0, ap + Vector2(-22, -120))
	var hurt_r := spawn("raptor", 0, ap + Vector2(22, -120))
	hurt_r.hp = hurt_r.max_hp * 0.4
	for i in 3:
		var m := spawn("musketeer", 1, ap + Vector2(-60 + i * 30, -250))
		m.hold_fire = true
	await wait(0.4)
	ai.set_meta("bsp_t", 0.0)
	BroodSpells.ai_tick(ai, 1.0)
	await wait(FrenzyLook.BITE + 0.1)      # (frenzy-look: the bite)
	var c: Dictionary = BroodSpells.counts.get(0, {})
	check(int(c.get("devour", 0)) >= 1, "[ai] the computer's hurt Challenger DEVOURs the body beside it")
	check(int(c.get("frenzy", 0)) >= 1 and BroodSpells.frenzied(fight) and (not is_instance_valid(hurt_r) or hurt_r.dead) and not whole.dead, "[ai] the computer FRENZYs in a fight, eating the hurt Raptor (not the whole one)")
	# a full-health creature by a body: no DEVOUR
	BroodSpells.counts.clear()
	var full := spawn("tyrant_challenger", 0, ap + Vector2(-200, 150))
	body_at(ap + Vector2(-175, 150))
	await wait(0.3)
	ai.set_meta("bsp_t", 0.0)
	BroodSpells.ai_tick(ai, 1.0)
	check(int(BroodSpells.counts.get(0, {}).get("devour", 0)) == 0, "[ai] not when it is not hurt")
	# no FRENZY without enemies near, and never on a costly creature
	var calm := spawn("tyrant_challenger", 0, ap + Vector2(400, 300))
	var cr := spawn("raptor", 0, ap + Vector2(422, 300))
	cr.hp = cr.max_hp * 0.4
	var calm2 := spawn("tyrant_challenger", 0, ap + Vector2(400, -100))
	spawn("venom_challenger", 0, ap + Vector2(424, -100))
	for i in 3:
		var m2 := spawn("musketeer", 1, ap + Vector2(380 + i * 30, -240))
		m2.hold_fire = true
	await wait(0.3)
	BroodSpells.counts.clear()
	ai.set_meta("bsp_t", 0.0)
	BroodSpells.ai_tick(ai, 1.0)
	check(not BroodSpells.frenzied(calm), "[ai] no FRENZY with no fight near")
	check(not BroodSpells.frenzied(calm2), "[ai] the computer won't eat a Venom Challenger")
	var only_whole := spawn("tyrant_challenger", 0, ap + Vector2(400, 150))
	spawn("raptor", 0, ap + Vector2(422, 150))
	for i in 3:
		var m3 := spawn("musketeer", 1, ap + Vector2(380 + i * 30, 60))
		m3.hold_fire = true
	await wait(0.3)
	ai.set_meta("bsp_t", 0.0)
	BroodSpells.ai_tick(ai, 1.0)
	check(not BroodSpells.frenzied(only_whole), "[ai] nor a Raptor at full health")
	full.hp = full.max_hp

	# ---- [keys] DEVOUR Q and FRENZY F on a Challenger's card; on the Mother's full card DEVOUR is a click and WORKERS keeps K
	g.set_selection([calm])
	var keyed: Array = g.hud._with_keys(g.hud._build_card())
	var ks := {}
	for it in keyed:
		ks[String(it[1])] = String(it.back())
	check(ks.get("DEVOUR", "") == "Q" and ks.get("FRENZY", "") == "F", "[keys] a Tyrant Challenger: DEVOUR %s, FRENZY %s" % [ks.get("DEVOUR", "-"), ks.get("FRENZY", "-")])
	g.set_selection([q])
	keyed = g.hud._with_keys(g.hud._build_card())
	ks = {}
	for it in keyed:
		ks[String(it[1]).trim_prefix("> ")] = String(it.back())
	check(ks.has("DEVOUR") and ks.get("WORKERS", "") != "", "[keys] the Mother: DEVOUR on her card (key '%s'), WORKERS keeps a key (%s)" % [ks.get("DEVOUR", "-"), ks.get("WORKERS", "-")])
	g.set_selection([])

	# ---- [switch]
	BroodSpells.DEVOUR_ON = false
	BroodSpells.FRENZY_ON = false
	check(not BroodSpells.spells_of(calm).has("devour") and not BroodSpells.spells_of(calm).has("frenzy"), "[switch] devour:off / frenzy:off: no buttons")
	check(BroodSpells.problem(g, calm, "frenzy") != "", "[switch] and no casting")
	BroodSpells.DEVOUR_ON = true
	BroodSpells.FRENZY_ON = true
	ai.free()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
