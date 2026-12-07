class_name WkM
extends RefCounted
## WR1000, THE CLOCKWORK MIRROR (wr1000-clockwork-mirror, the owner 2026-11-22 01:29: a fresh win-rate study as "1000 over
## 10s", blocks of 10 games changing one thing in the computer's play each block; docs/wr1000_clockwork_mirror.md). The
## Clockwork computer (Hard OPTIMAL) against itself to 20:00 on 10 parity games. Every change here runs only when a Clockwork
## computer faces a Clockwork (mirror(ai, foe)), so the sister jobs of the other pairings merge beside it. Each change has
## its own switch: `-- wkm<name>:on` / `:off`; `-- wkm:off` plays the mirror as before this job. The changes KEPT are on by
## default (KEPT); the rest were measured and not kept (the doc says what each did): cap (blocks 2, 8, 13), raze (5),
## counter (10), mreck (11), raze2 (12), fairfail (15), and nofeed (blocks 7-17: the most games decided, 36 of 40, but spot B
## won 27 of 36 with it; off until the cause is found).

const KEPT: Array[String] = ["nospr", "noeco"]     # (nospr: block 3, noeco: block 6; nofeed (blocks 7-16) turned off again: spot B won 27 of 36 decided games)

static var _args: PackedStringArray = OS.get_cmdline_user_args()


## Is change `name` on (the caller checks the matchup with mirror())?
static func on(name: String) -> bool:
	if _args.has("wkm:off"):
		return false
	if _args.has("wkm%s:off" % name):
		return false
	return KEPT.has(name) or _args.has("wkm%s:on" % name)


## A Clockwork computer (team t) against a Clockwork (team foe)?
static func mirror(game, t: int, foe: int) -> bool:
	return foe >= 0 and game.faction_of(t) == "clockwork" and game.faction_of(foe) == "clockwork"


## CHANGE "cap" (block 2). After a push that had to pull back the next one goes only worth 1.25 times it (AICwArmy.AFTER_FAIL).
## In the mirror that bar can never be met: both armies grow to the 200 supply cap with Clock Soldiers (~70-85 a supply), so a
## push of 7,315 that pulled back (having killed 4,590 for 4,415) asks 9,143 and the army sits at the cap worth 8,000 with 4,000-
## 6,000 cogs in the bank to 20:00 (Greenhold r0, block 1: P1 from 14:29). In the mirror the bar is waived when the army is
## (nearly) full, CAP_SUPPLY of supply in use or CAP_BANK cogs it cannot spend, or CAP_T s after that push came home; the push
## still needs its usual edge over the enemy army it reckons.
const CAP_SUPPLY := 180
const CAP_BANK := 1500
const CAP_T := 150.0


static func fail_waived(ai, army, mine: float) -> bool:
	var game = ai.game
	if not on("cap") or not mirror(game, ai.team, army._foe()):
		return false
	var why := ""
	if game.supply_used(ai.team) >= CAP_SUPPLY:
		why = "its army is full"
	elif int(game.players[ai.team]["gold"]) >= CAP_BANK:
		why = "its bank is full"
	elif game.clock - float(army._fail_t) >= CAP_T:
		why = "that push came home %d s ago" % int(game.clock - float(army._fail_t))
	if why == "":
		return false
	army.say("the last push's bar (%d) is waived: %s (worth %d)" % [int(army._fail_v * army.AFTER_FAIL), why, int(mine)], "wkmcap", 45.0)
	return true


## CHANGE "nospr" (block 3). OPTIMAL's NORMAL / UNKNOWN pick in the mirror is Balanced 3, Economy 2, Springer timing 1. The
## Springer timing switched to at 3:00 from the economy opening lays the Escapement and buys HIGH LEAP, a Clock Aviary and a
## Swift before any army: 240 worth at 5:00, 365 at 8:00 against the other side's 2,015 (Cinder Steps r0, block 1), and it lost
## all four games where it was picked (blocks 0 and 1, beaten at 11:17-13:31, a draw where it turned to Balanced). A lost game
## decided by a dice throw at 3:00 is no skill: in the mirror the pick is Balanced or Economy.
static func normal_w(w: Dictionary) -> Dictionary:
	var out := w.duplicate()
	if on("nospr"):
		out.erase("springer")
	if on("noeco") and out.size() > 1:
		out.erase("economy")
	return out


## CHANGE "noeco" (block 6). The Economy race picked by the same dice lost every game it was picked in blocks 0-3: 7 of 7
## (Hollowfen r0 P2 four times, beaten at 12:35-16:21 with 0.13-0.66 of the Balanced side's army at 8:00; Cinder Steps r0,
## Frostfang r0, Dune Sea r0 once each). The Balanced side reads it GREEDY at 2:50 and its steady waves punish it before the
## second and third Clocktowers pay. In the mirror the NORMAL / UNKNOWN pick is Balanced (with "nospr").


## CHANGE "raze" (block 4). A push that has won walks hall to hall as one block: on Ashford r1 (block 2) the push of 61 had
## nothing in front of it from 14:00 and took a Clocktower every 1:20 (12-23 s to break, a minute of walking between), the
## other side kept a hall at 20:00 and the game was a draw on paper with 8,330 against 0. In the mirror, a COMMITTED push
## worth RAZE_K times everything it can see or reckon of the enemy army (RAZE_MIN at least) splits its front into parties of
## RAZE_N or more, one at each enemy Clocktower (the nearest keeps the biggest), and each party breaks its hall at once. It
## joins up again once the enemy army is worth half of it (the usual march and retreat rules come back).
const RAZE_K := 3.0
const RAZE_MIN := 2500.0
const RAZE_N := 10
const RAZE_KEEP := 2.0          # (once split it stays so down to 2 times: in the test game it split and joined every 20 s)


static func raze(push) -> bool:
	var game = push.game
	var r2 := on("raze2") and not on("raze")
	if not (on("raze") or r2) or not mirror(game, push.team, push.foe) or not push.committed:
		_raze_clear(push)
		return false
	var v: float = push._value(push.units)
	var rk: float = push.ai.army_g.reckon(true) if push.ai.get("army_g") != null and push.ai.army_g != null else 0.0
	var near: float = push._value(push._foes_near(push._front_centre(), 900.0))
	var foe_v := maxf(maxf(push.foe_mem(), near), rk)
	var split: bool = not (push.get_meta("wkm_raze", {}) as Dictionary).is_empty()
	if v < RAZE_MIN or v < foe_v * (RAZE_KEEP if split else RAZE_K):
		_raze_clear(push)
		return false
	if r2 and not split and game.clock - float(push.get_meta("wkm_fell_t", -999.0)) > RAZE2_T:
		return false
	var hall_kind: String = game.faction_hall(push.foe)
	var halls: Array = []
	for b in game.ai_buildings(push.team):
		if b.team == push.foe and not b.dead and not b.ghost and b.kind == hall_kind:
			halls.append(b)
	var front: Array = push.units.filter(func(u: Unit) -> bool: return push._front_kind(u) or push._heavy(u))
	var k := mini(halls.size(), front.size() / RAZE_N)
	if halls.size() < 2 or k < 2:
		_raze_clear(push)
		return false
	var c: Vector2 = push._front_centre()
	halls.sort_custom(func(a, b) -> bool: return a.center().distance_to(c) < b.center().distance_to(c))
	halls = halls.slice(0, k)
	var of: Dictionary = push.get_meta("wkm_raze", {})
	for u in of.keys():
		if not is_instance_valid(u) or u.dead or not front.has(u) or not is_instance_valid(of[u]) or of[u].dead:
			of.erase(u)
	var per := {}
	for u in of:
		per[of[u]] = int(per.get(of[u], 0)) + 1
	# (the nearest hall gets what is left over: front.size() - (k - 1) * RAZE_N; the others RAZE_N each)
	var want := {}
	for i in halls.size():
		want[halls[i]] = (front.size() - (k - 1) * RAZE_N) if i == 0 else RAZE_N
	var free: Array = front.filter(func(u: Unit) -> bool: return not of.has(u) or not want.has(of[u]))
	for h in halls:
		while int(per.get(h, 0)) < int(want[h]) and not free.is_empty():
			free.sort_custom(func(a: Unit, b: Unit) -> bool: return a.position.distance_to(h.center()) < b.position.distance_to(h.center()))
			var u: Unit = free.pop_front()
			if of.has(u) and want.has(of[u]):
				per[of[u]] = int(per.get(of[u], 0)) - 1
			of[u] = h
			per[h] = int(per.get(h, 0)) + 1
	for u in free:
		of[u] = halls[0]
	for u in of:
		if u.target != of[u]:
			u.cmd_attack(of[u])
	push.set_meta("wkm_raze", of)
	push._note_once("wkmraze", "has won the field (worth %d against %d): it splits into %d parties, one at each of the enemy's nearest Clocktowers" % [int(v), int(foe_v), k], 40.0)
	return true


static func _raze_clear(push) -> void:
	if push.has_meta("wkm_raze") and not (push.get_meta("wkm_raze") as Dictionary).is_empty():
		push.set_meta("wkm_raze", {})
		push._note_once("wkmrazeend", "joins up again: the enemy army is back", 40.0)


## CHANGE "nofeed" (block 7). An enemy push far stronger than the whole army at home, AT its gathering point (the rule that
## holds the army on its gears covers only a raid HOLD_FAR away), was met by whatever stood there: on Greenhold r0 (block 4)
## P1's first push of 8 sat at P2's door from 5:14 to 8:31 and P2 sent 1, 2, 5 units at a time into it ("the whole army
## defends the base (1 units, 51) against a raid worth 630"), lost 62 to 13 and was out at 12:26. In the mirror, such a push
## (the army worth under NOFEED_K of it) is not met: the army and every new unit gather at the friendly Clocktower farthest
## from it (NOFEED_AWAY px at least), out of its reach, and go in together once they are worth NOFEED_K of it.
const NOFEED_K := 0.55
const NOFEED_AWAY := 800.0
const NOFEED_STICK := 20.0      # (s: still falling back this long after the last time the rule fired)


static func fall_back(army, home: Array, mine: float, bv: float, spot: Vector2, g: Vector2) -> bool:
	var ai = army.ai
	var game = army.game
	if not on("nofeed") or home.is_empty() or not mirror(game, army.team, army._foe()):
		return false
	if mine >= bv * NOFEED_K:
		return false
	# (once falling back it stays so while it is that much weaker, wherever in the base the push goes: on Hollowfen r0, block
	# 14, the push stepped past HOLD_FAR and the old rule sent the army back in 2 s later, "the whole army defends the base (10
	# units, 773) against a raid worth 1,311", eleven times in six minutes)
	var falling: bool = game.clock - float(army.get_meta("wkm_fb_t", -999.0)) < NOFEED_STICK
	if spot.distance_to(g) > army.HOLD_FAR and not falling:
		return false
	var best = null
	var bd := NOFEED_AWAY
	for b in game.buildings:
		if b.team == army.team and not b.dead and not b.ghost and b.built and b.kind == game.faction_hall(army.team):
			var d: float = b.center().distance_to(spot)
			if d > bd:
				bd = d
				best = b
	if best == null:
		return false
	# (the spot beside that Clocktower on the side away from the push: block 7-14 used "below it" (+y) for both starts, which
	# is not the same for spot A and spot B)
	var away: Vector2 = (best.center() - spot).normalized()
	var to: Vector2 = best.center() + away * 90.0
	for u in home:
		army._order(u, to + Vector2(randf_range(-40, 40), randf_range(-40, 40)), false, 120.0)
	army.phase = "hold"
	army.defenders.clear()
	army.set_meta("wkm_fb_t", game.clock)
	army.say("a push worth %d at its gathering point is far stronger than its %d: the army does not feed it, it gathers at the Clocktower %s away from it" % [int(bv), int(mine), army._where(to)], "wkmfeed", 30.0)
	return true


## CHANGE "counter" (block 8). The mirror's pushes go out on a reckoning of the enemy army up to two minutes old and meet
## it grown by half: "goes out worth 3,605 against the 2,463 it reckons", then "pulls back (the enemy's army comes, worth
## 3,505 against its 2,460), killed 345" (Hollowfen r0, block 5, 11:10-12:06); both sides do it in turn and the game is
## decided by who throws the bigger stone. The moment a push is weakest is when it has just broken on the other side's
## gears. The Clockwork has that rule against the Brood only (AICwArmy._counter_ok, clockwork-v-brood-coach): when the whole
## army's defence of the base killed 600 or more and the base is calm again, for 75 s it goes out at 1.4 times the enemy army
## it has seen alive lately (900 at least, 70% of the reckoning's table for the minute), whatever the last failed push says.
## In the mirror it now counter-attacks the same way (the Clockwork's own table).
static func counter_on(army, foe: int) -> bool:
	return on("counter") and mirror(army.game, army.team, foe)


## CHANGE "mreck" (block 11). The reckoning of the enemy army is what was seen in the last two minutes, never under the
## Clockwork's table for the minute (3,500 from 12:00 on): late in the mirror both armies are worth 5,000-8,000 and the push
## goes out "worth 7,040 against the 1,580 it reckons (a report 31 s old)", meets the whole of it on its gears and pulls back
## having lost 60% (Ashford r0, block 7: five pushes, each lost 55-65%). The other side is the same machine on the same
## income: in the mirror it is reckoned at MRECK_K of the army we have now, plus what it has killed of ours, less what we have
## killed of its (units and buildings), never under the old reckoning. A push then goes when we have traded well, or after a
## held defence ("counter"), or when we see it weaker.
const MRECK_K := 0.8


static func reckon_floor(army, foe: int, rk: float) -> float:
	var game = army.game
	if not on("mreck") or not mirror(game, army.team, foe):
		return rk
	var mine := 0.0
	for u in game.army(army.team):
		if not u.dead and not u.off_field and army.ai._armed(u):
			mine += army.ai._unit_value(u)
	var est: float = mine + float(game.stats[foe]["value_killed"]) - float(game.stats[army.team]["value_killed"])
	return maxf(rk, est * MRECK_K)


## CHANGE "raze2" (block 12). "raze" split the push the moment it was clearly ahead, on a reckoning often stale (Hollowfen
## r0, block 5: split at 12:21 against "1,364", met 3,505 and the game ended a draw): 4 of 10 decided. Yet with "nofeed" the
## games now end with the winner taking one Clocktower every 40 s with 8,500 against 100-275 from 15:00, the loser's last
## Winders alive to 19:00-19:48 (Ashford r0 and r1, Frostfang r1, block 9). "raze2" splits as "raze" does, but only once a
## Clocktower (or any building at its goal) has fallen to this push within RAZE2_T s: proof it is winning at their base.
const RAZE2_T := 120.0


## CHANGE "fairfail" (block 15). After a push that pulled back the next goes only 1.25 times bigger; in the mirror the
## pushes that pull back have often traded EVEN or better: "pulls back (it has lost 5,050 of the 8,340 that went out and
## joined), killed 4,440" (Ashford r1, block 12, 16:15), "lost 4,415 of 7,315, killed 4,590" (Greenhold r0, block 1). The bar
## after them (10,425, 9,143) can not be met under the 200 supply cap, and the side sits on 9,000 cogs to 20:00. In the
## mirror a push that killed FAIR_K or more of what it lost sets no bar (the edge over the reckoned enemy still holds).
const FAIR_K := 0.8


static func fair_trade(army) -> bool:
	var push = army.ai.push
	if push == null or not on("fairfail") or not mirror(army.game, army.team, army._foe()) or not push.has_meta("wkm_kl"):
		return false
	var kl: Array = push.get_meta("wkm_kl")
	if float(kl[0]) < float(kl[1]) * FAIR_K:
		return false
	army.say("its last push traded fairly (killed %d, lost %d): no bar for the next" % [int(kl[0]), int(kl[1])], "wkmfair", 30.0)
	return true
