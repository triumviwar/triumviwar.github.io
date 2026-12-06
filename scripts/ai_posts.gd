class_name AIPosts
extends RefCounted
## GATHERING SPOTS THAT HOLD (job ai-float-posts, docs/ai_float_posts.md). The owner's replay of 2026-12-03 (Hard Brood
## Spitter timing v Hard Clockwork Owl raids, Hollowfen, 0.38.330): from 8:09 to 9:27 the Clockwork changed its crank post
## 8 times and walked its Winders back and forth across the map. One shared helper for every computer's gathering spots
## (the Clockwork's crank post and the army's rest spot on its gears, the Crown's home rally / gate post, the Brood's
## staging point): a NEW SPOT must be clearly better (25%+ when the picker has scores) and the old one must have stood at
## least MIN_AGE s, unless the old one became unsafe or is gone (no building of ours near it any more). A spot moved only a
## little (NEAR px) is not a change. MEASURING SWITCH `posts:off`: the old picks, still counted.
## Every computer's state lives in its own meta "ai_posts": key -> {p, t, n (changes), held (refusals)}.

static var on := not OS.get_cmdline_user_args().has("posts:off")
const MIN_AGE := 45.0            # s a spot stands at least before a better one takes its place
const BETTER := 0.25             # a scored spot: the new one beats the old by this share of the old's score (or ABS_MIN)
const NEAR := 96.0               # px: a spot moved less than this is the same spot (no change counted, no wait)
const HOME_R := 900.0            # px: a home spot with no building of ours this near is gone


static func _st(ai: Object, key: String) -> Dictionary:
	if ai == null:
		return {}
	var all: Dictionary = ai.get_meta("ai_posts", {})
	if not ai.has_meta("ai_posts"):
		ai.set_meta("ai_posts", all)
	if not all.has(key):
		all[key] = {"p": Vector2.INF, "t": -999.0, "n": 0, "held": 0}
	return all[key]


## The spot to use: `cand` (what the picker found now) or the spot held. `urgent`: the old spot is unsafe (enemies at it) or
## the picker answers a threat: the new one at once. `old_s` / `new_s`: the picker's scores of the old spot and the new one
## (higher is better; NAN = no scores: the age alone decides). `home`: a spot at home (gone when no building of ours stands
## near it); the far posts (the crank post) pass false.
static func hold(ai: Object, key: String, cand: Vector2, urgent := false, old_s := NAN, new_s := NAN, home := true, abs_min := 0.0) -> Vector2:
	if ai == null or cand == Vector2.INF:
		return cand
	var s := _st(ai, key)
	var old: Vector2 = s["p"]
	var clock: float = ai.game.clock
	if old == Vector2.INF:
		s["p"] = cand
		s["t"] = clock
		return cand
	if old.distance_to(cand) <= NEAR:
		s["p"] = cand         # (the same spot, adjusted: no change, the age goes on)
		return cand
	if on and not urgent and not (home and _gone(ai, old)):
		if clock - float(s["t"]) < MIN_AGE:
			s["held"] = int(s["held"]) + 1
			return old
		if not is_nan(old_s) and not is_nan(new_s) and new_s < old_s + maxf(abs_min, absf(old_s) * BETTER):
			s["held"] = int(s["held"]) + 1
			return old
	s["p"] = cand
	s["t"] = clock
	s["n"] = int(s["n"]) + 1
	return cand


## May a far post that was just found by the enemy be swapped for another far one now? Not within MIN_AGE of the last
## change (the caller falls back home for a while instead: the cranks were sent to eight posts in 78 s).
static func may_move(ai: Object, key: String) -> bool:
	if not on or ai == null:
		return true
	var s := _st(ai, key)
	if float(s["t"]) < 0.0 or ai.game.clock - float(s["t"]) >= MIN_AGE:
		return true
	s["held"] = int(s["held"]) + 1
	return false


## The held spot now (INF: none).
static func spot(ai: Object, key: String) -> Vector2:
	return _st(ai, key).get("p", Vector2.INF)


static func _gone(ai: Object, p: Vector2) -> bool:
	var g = ai.game
	for b in g.ai_buildings(ai.team):
		if b.team == ai.team and not b.dead and b.center().distance_to(p) < HOME_R:
			return false
	for u in g.ai_units(ai.team):
		if u.team == ai.team and not u.dead and BroodNew.rooted(u) and u.position.distance_to(p) < HOME_R:
			return false          # (the Brood's rooted creatures are its buildings)
	return true


## For the study tools (result.json "posts"): key -> [changes, refusals]; "all": the changes summed.
static func report(ai: Object) -> Dictionary:
	var out := {"all": 0, "held": 0}
	if ai == null or not ai.has_meta("ai_posts"):
		return out
	var all: Dictionary = ai.get_meta("ai_posts")
	for k in all:
		out[k] = [int(all[k]["n"]), int(all[k]["held"])]
		out["all"] = int(out["all"]) + int(all[k]["n"])
		out["held"] = int(out["held"]) + int(all[k]["held"])
	return out
