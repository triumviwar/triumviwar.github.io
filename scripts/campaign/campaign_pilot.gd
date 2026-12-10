class_name CampaignPilot
extends RefCounted
## THE CAMPAIGN PILOT (campaign-watch, docs/campaign_watch.md): the computer that plays a mission's own jobs (escorts, a
## STAY at a door, nets, captures, carts...) for one side: WATCH on the briefing, LET THE COMPUTER PLAY in the match menu,
## a COMPUTER seat in an online campaign room. Each mission's pilot is scripts/campaign/pilots/<mission id>.gd; its play
## was the mission's balance sim (tools/sim_campaign_*.gd), which now drives the same pilot (one copy).
## A mission with no pilot file is played by the side's ordinary skirmish computer only (CampaignAutopilot).
## EVERY NEW MISSION NEEDS ITS PILOT (CLAUDE.md).

const DIR := "res://scripts/campaign/pilots/"

## The side it plays ("" = the mission's own side on this machine, MissionRun.my_side()).
var pside := ""
## The sides it knows how to play ([] = only the mission's default solo side): a mission's mirror side needs its own
## play in the pilot (the sim's `side=` runs).
var sides: Array = []
## Seconds of match time between two looks (the sim's think interval).
var every := 1.0
## The first look (match time).
var first_look := 2.0
## Take a choice's default (the story's canon) when one is offered to the side it plays.
var auto_choose := true

var _next := -1.0
var _ready_done := false


## The side it plays now.
func side_of(r: MissionRun) -> String:
	return pside if pside != "" else r.my_side()


## Can it play this side of mission `m`?
func plays(m: Dictionary, side: String) -> bool:
	return (sides if not sides.is_empty() else [Campaign.solo_side(m)]).has(side)


## Once, before its first look (a pilot may lay out its plan here).
func prepare(_g: Game, _r: MissionRun) -> void:
	pass


## One look: give the orders (overridden by each mission's pilot).
func think(_g: Game, _r: MissionRun) -> void:
	pass


## Every physics frame while it plays: a look every `every` seconds, a choice's default at once.
func step(g: Game, r: MissionRun) -> void:
	if g == null or r == null or g.over:
		return
	if not _ready_done:
		_ready_done = true
		prepare(g, r)
	if auto_choose and not r.choice_open.is_empty():
		var cs := String(r.choice_open.get("side", ""))
		if cs == "" or cs == side_of(r):
			r.choose(String(r.choice_open["id"]), String(r.choice_open.get("default", "")))
	if _next < 0.0:
		_next = maxf(first_look, g.clock)
	if g.clock >= _next:
		_next = g.clock + every
		think(g, r)


## THE OWLS FIRST (pilot-fixes, docs/campaign_pilot_fixes.md): since clockwork-rework the Ticking Owl is a bomber: it
## drops its weight on the nearest building, so a mission's owls bomb the magazine or the park the player must keep.
## Every shooter in `men` within `reach` tiles of an enemy owl shoots it (at most `per` on each owl; guns on canister,
## which hits flyers). Gives back the units it used, for the caller to leave alone this look.
static func shoot_owls(g: Game, team: int, men: Array, reach := 12.0, per := 8) -> Array:
	var busy: Array = []
	var owls: Array = g.units.filter(func(u): return not u.dead and not u.off_field and u.kind == Defs.OWL and g.hostile(u.team, team))
	for o in owls:
		var near := men.filter(func(u): return u.kind in ["musketeer", "dragoon", "cannon", "dismounted", "musketeer_armoured"] and not busy.has(u) and u.position.distance_to(o.position) < reach * Defs.TILE)
		near.sort_custom(func(a, b): return a.position.distance_to(o.position) < b.position.distance_to(o.position))
		for u in near.slice(0, per):
			busy.append(u)
			if u.kind == "cannon":
				u.set_canister(true)
			if u.target != o:
				u.cmd_attack(o)
	return busy


## The pilot of a mission (null when it has none).
static func for_mission(mid: String) -> CampaignPilot:
	var path := DIR + mid + ".gd"
	if mid == "" or not ResourceLoader.exists(path):
		return null
	var s: Script = load(path)
	return s.new() if s else null


static func has_pilot(mid: String, side := "") -> bool:
	if mid == "" or not ResourceLoader.exists(DIR + mid + ".gd"):
		return false
	if side == "":
		return true
	var p := for_mission(mid)
	return p != null and p.plays(Campaign.mission(mid), side)
