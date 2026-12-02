extends RefCounted
## THE SERPENT STUDY (job serpent-study, docs/serpent_study.md; the owner 2026-11-29: "Make a brass snake study so we
## discover why is it weak? Maybe it's not being correctly deployed and used?"). The Clockwork computer's handling of its
## Brass Serpents, each part behind a match switch:
##   serpfront   the push takes its Serpents along as FRONT units (ai_cw_push.gd _front_kind had no Serpent: no push ever
##               took one, so the computer's Serpents stood at home all game, and in the battle lab they stood where they
##               were placed while the rest marched)
##   serpgrow    with serpfront: the push takes a Serpent only once it has GROW_AT (12) gears; a new one stays home and
##               takes gears first (a new Serpent sent out died in 20-70 s doing little; grown ones fight as well as
##               Clock Soldiers in the lab)
##   serpnone    the computer makes no Serpent at all (`serpent:off` for one side only: a mirror's)
##   serpkeep    the computer keeps making its Serpents against the Crown though ai-lessons' kccomp (the Clockwork's army
##               v the Crown) drops them: to measure Serpents used well there, the rest of kccomp's army kept
## Switches: `serp<name>:off` / `serp<name>:on`.
## BALANCE VERSIONS (`serpbal:<n>`, measuring switches only; 1-4 are built on the OLD numbers, 5-7 were serpent-buff's
## candidates, 6 became the default):
##   1 BITE      the bite grows with the gears faster than the wait between bites: bite 8 + 2.0 a gear (was 4 + 1.3)
##   2 TOUGH     more health a gear and quicker bites when grown: head 100 (80), small 35 (25), big 75 (55), the wait
##               0.6 + 0.035 a gear (0.07)
##   3 GRINDER   1, and the body grinds: an enemy on it takes 6 a second and walks at 60% (75%)
##   4 A LITTLE MORE BITE   bite 6 + 1.6 a gear (between today and 1)

## THE SERPENT BUFF (job serpent-buff, docs/serpent_buff.md; the owner 2026-12-02: "Buff the serpent."), ON by default:
##   serpbuff    the new numbers (Defs.SERPENT): head 100 (80), small gear 35 (25), big gear 75 (55), bite 6 + 1.6 a
##               weight (4 + 1.3), the wait between bites 0.6 + 0.035 a weight (0.07), supply a quarter a small gear (a
##               half) and a half a big one (one). `serpbuff:off` = the old numbers (OLD below), `serpbuff:t<n>` = one side.
##   serpcoach   the Clockwork computer uses them: the push takes its Serpents (front), it feeds them gears (feed) and it
##               queues a Serpent behind one other Heavy Works job (BrassSerpent.ai_produce). Against the Crown it still
##               makes none (ai-lessons' kccomp): measured again with the buff, making them there cost halls (`serpkeep:on`
##               makes them). `serpcoach:off` = the computer as before; `serpfront:off`, `serpfeed:off` turn one part off.
const DEFAULT := {"front": false, "buff": true, "coach": true}
const COACHED := ["front", "feed"]
static var _cache := {}

## The Serpent's numbers before serpent-buff (`serpbuff:off`, and the base of the old study versions serpbal:1-4).
const OLD := {"head_hp": 80.0, "hp_s": 25.0, "hp_b": 55.0, "bite_base": 4.0, "bite_per_w": 1.3, "cd_per_w": 0.07,
	"supply_small": 0.5, "supply_big": 1.0}


static func buff_on(team := -1) -> bool:
	return _sw("buff", team)


static func coach_on(team := -1) -> bool:
	return _sw("coach", team)


## `serp<name>:on` / `:off`, or `serp<name>:t<n>` (on for side n only: a mirror's fixed side against the old one).
static func _sw(name: String, team := -1) -> bool:
	var key := "%s/%d" % [name, team]
	if _cache.has(key):
		return _cache[key]
	var on: bool = DEFAULT.get(name, false)
	if name in COACHED:
		on = coach_on(team)      # (serpent-buff: the coached parts are on with serpcoach)
	var args := OS.get_cmdline_user_args()
	if args.has("serp%s:on" % name):
		on = true
	elif args.has("serp%s:off" % name):
		on = false
	else:
		for a in args:
			if a.begins_with("serp%s:t" % name):
				on = team >= 0 and int(a.substr(("serp%s:t" % name).length())) == team
	_cache[key] = on
	return on


static func front_on(team := -1) -> bool:
	return _sw("front", team)


## (serpgrow) the gears a Serpent must have before the push takes it (until then it stays home and takes gears)
const GROW_AT := 12


## Does the push take this Serpent as a front unit? (serpfront; with serpgrow only once it has GROW_AT gears)
static func front_ok(u: Unit, team := -1) -> bool:
	if not front_on(team):
		return false
	if _sw("grow", team) and BrassSerpent.gears(u).size() < GROW_AT:
		return false
	return true


## (serpnone) the computer makes no Serpent (as `serpent:off`, but for one side: `serpnone:t<n>`)
static func none_on(team := -1) -> bool:
	return _sw("none", team)


static func keep_on(team := -1) -> bool:
	return _sw("keep", team)


## (serpent-balance, `serpfeed`) the computer FEEDS its Serpents: in the first games of the balance study almost no Serpent
## ever reached serpgrow's 12 gears (the Heavy Works built a gear only when its queue was empty and 400 cogs were spare,
## so Pendulums and Ballistas in its queue held the gears back for good). With serpfeed: a gear is queued behind one
## other job, with FEED_CAP cogs spare, small gears only (the study: big ones cost three times as much for twice the
## health and make it crawl), up to FEED_STORE in store.
const FEED_CAP := 120
const FEED_STORE := 3


static func feed_on(team := -1) -> bool:
	return _sw("feed", team)


## A Defs.SERPENT number, or its `serpbal:<n>` version.
const BAL := {
	1: {"bite_base": 8.0, "bite_per_w": 2.0},
	2: {"head_hp": 100.0, "hp_s": 35.0, "hp_b": 75.0, "cd_per_w": 0.035},
	3: {"bite_base": 8.0, "bite_per_w": 2.0, "grind": 6.0, "enemy_slow": 0.6},
	4: {"bite_base": 6.0, "bite_per_w": 1.6},
	# (serpent-buff, docs/serpent_buff.md: candidates for the owner's "Buff the serpent")
	5: {"head_hp": 100.0, "hp_s": 35.0, "hp_b": 75.0, "cd_per_w": 0.035, "supply_small": 0.25, "supply_big": 0.5},
	6: {"head_hp": 100.0, "hp_s": 35.0, "hp_b": 75.0, "cd_per_w": 0.035, "supply_small": 0.25, "supply_big": 0.5,
		"bite_base": 6.0, "bite_per_w": 1.6},
	7: {"head_hp": 100.0, "hp_s": 35.0, "hp_b": 75.0, "cd_per_w": 0.035, "supply_small": 0.25, "supply_big": 0.5,
		"bite_base": 6.0, "bite_per_w": 1.6, "grind": 4.0, "enemy_slow": 0.6},
	8: {"head_hp": 100.0, "hp_s": 35.0, "hp_b": 75.0, "cd_per_w": 0.035, "supply_small": 0.25, "supply_big": 0.5,
		"bite_base": 4.0, "bite_per_w": 1.3, "grind": 4.0, "enemy_slow": 0.6},
}
static var _bal := -1
static var _bal_team := -1      # (serpent-balance) `serpbal:<n>:t<side>`: the version for that side only (a mirror's)


static func bal(team := -1) -> int:
	if _bal < 0:
		_bal = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("serpbal:"):
				var p := a.substr(8).split(":")
				_bal = int(p[0])
				if p.size() > 1 and p[1].begins_with("t"):
					_bal_team = int(p[1].substr(1))
	if _bal_team >= 0 and team != _bal_team:
		return 0
	return _bal


static func v(key: String, team := -1) -> float:
	var b := bal(team)
	if b > 0 and BAL.has(b) and (BAL[b] as Dictionary).has(key):
		return float(BAL[b][key])
	if ((b >= 1 and b <= 4) or (b == 0 and not buff_on(team))) and OLD.has(key):
		return float(OLD[key])      # (the old numbers: serpbuff:off, and the old study versions built on them)
	match key:
		"hp_s":
			return float(Defs.SERPENT["small"]["hp"])
		"hp_b":
			return float(Defs.SERPENT["big"]["hp"])
		"grind":
			return 0.0
	return float(Defs.SERPENT[key])
