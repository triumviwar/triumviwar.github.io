class_name Spectator
extends Node
## Watching: computers playing (a demo match: no "you" in the lobby), an online spectator, a replay. Two choices, apart
## (the owner, 2026-12-06: "4 options: free camera see everything, locked camera see only what they see, locked camera
## see everything, free camera see only what they see"), and the player they are about:
##   CAMERA  free    you move it (drag, edges, arrows, minimap)
##           locked  a director drives it to what that player is doing (its fights, its army on the attack, raiders at
##                   its base, a building it just placed...); your drags, pans and minimap jumps are refused, zoom works.
##                   Unlock: L, the same number key again, or Camera: free in the VIEW list.
##   VISION  all     no fog
##           theirs  that player's fog of war
## The VIEW dropdown on the HUD picks them; keys 0 (free camera, all vision), 1-8 (lock on that player; again: unlock),
## L (lock / unlock), V (all vision / theirs).
## The director only ever uses what the followed player can see (the owner, 2026-12-06: following a computer it showed an
## enemy grub walking through that player's fog): its fights count the enemies that player sees, raiders at home are ones
## it sees, the army's look ahead only toward a target in sight.

const THINK := 0.5          # seconds between looks for a point of interest (a home threat is seen within this)
const HOLD := 3.0           # seconds a point is held before the camera may switch
const FIGHT_R := 300.0      # px: units this close count as one fight
const FIGHT_KEEP := 450.0   # px: a fight that drifts this far is still the same fight
const FADE := 0.16          # seconds to fade out (and in) on a long cut
const QUIET := 3.0          # seconds a watched fight must stay quiet before it's over
const THREAT_R := 330.0     # px round its buildings where an enemy in sight is a raider (AI._threat_at's ring)
const LOCK_NOTE := 4.0      # seconds between "the camera is locked" notes

## Remembered for the session: the next match watched opens in the same view.
static var last_locked := false
static var last_all := true
static var last_team := 0

var game: Game
var team := 0               # the player looked at: the one the camera locks on, whose fog is shown
var locked := false         # the camera follows `team` by itself; the player can't move it
var see_all := true         # no fog (else `team`'s fog)

## The old single choice, for the code that still asks: "all" (free camera, all vision), "free" (free camera, a
## player's vision) or "follow" (the camera locked on a player, with either vision).
var mode: String:
	get:
		return "follow" if locked else ("all" if see_all else "free")

var poi := Vector2.INF      # where the follow camera is heading
var poi_kind := ""          # fight, attack, defend, build, army, hall
var poi_t := 0.0            # seconds on this point
var history: Array = []     # [clock, kind, point, camera, seconds locked] each time the point changes (for tests)
var fade := 0.0             # 0..1: black over the map during a cut
var _fade_dir := 0          # 1 fading out, -1 fading in
var _think_t := 0.0
var _quiet := 0.0           # how long the watched fight has been quiet
var _held := Vector2.INF    # locked: where the director put the camera last (a drag or jump puts it back there)
var _note_t := -99.0        # (ticks in seconds) when the last "locked" note was shown


func _ready() -> void:
	if (last_locked or not last_all) and last_team < game.n_players() and not game.eliminated[last_team]:
		set_view(last_locked, last_all, last_team, true)


func _who(t: int) -> String:
	return (Loc.t("P%d") + " %s") % [t + 1, Loc.t(game.faction_of(t).capitalize())]     # (J2 Coroa in pt; QA 2026-11-08)


func label_for(lk: bool, all: bool, t: int) -> String:
	if not lk:
		return "Free camera · all vision" if all else "Free camera · %s's vision" % _who(t)
	return ("Locked on %s · all vision" if all else "Locked on %s · their vision") % _who(t)


func label() -> String:
	return label_for(locked, see_all, team)


## The dropdown's rows: [label, kind ("cam", "vis", "team"), value, enabled]. Picking a row changes only its own choice.
func options() -> Array:
	var out: Array = [
		["Camera: free", "cam", 0, true],
		["Camera: locked on the player", "cam", 1, true],
		["Vision: everything", "vis", 1, true],
		["Vision: only what they see", "vis", 0, true],
	]
	for t in game.n_players():
		out.append([_who(t), "team", t, not game.eliminated[t]])
	return out


## Is this row the choice in force?
func is_current(o: Array) -> bool:
	match String(o[1]):
		"cam":
			return int(o[2]) == int(locked)
		"vis":
			return int(o[2]) == int(see_all)
		"team":
			return int(o[2]) == team
	return false


## A row of the dropdown was picked.
func pick(kind: String, value: int) -> void:
	match kind:
		"cam":
			set_view(value == 1, see_all, team)
		"vis":
			set_view(locked, value == 1, team)
		"team":
			set_view(locked, see_all, value)


## The old way in (kept for the replay and the tests): "all", "free" (team's vision) or "follow" (locked, team's vision).
func set_mode(m: String, t: int, quiet := false) -> void:
	match m:
		"all":
			set_view(false, true, clampi(t, 0, maxi(game.n_players() - 1, 0)), quiet)
		"free":
			set_view(false, false, t, quiet)
		"follow":
			set_view(true, false, t, quiet)


func set_view(lk: bool, all: bool, t: int, quiet := false) -> void:
	if not game.demo and not game.autopilot:
		return              # (only ever while watching: never in a game you play; campaign-watch: the computer plays yours)
	if game.autopilot:
		all = false         # (watching your own side in a mission: its own eyes, never the whole map)
		t = game.human
	if t < 0 or t >= game.n_players():
		return
	if (lk or not all) and game.eliminated[t]:
		return
	var was_locked := locked
	var team_changed := t != team
	locked = lk
	see_all = all
	team = t
	last_locked = lk
	last_all = all
	last_team = t
	game.view_team = -1 if all else t
	game.refresh_fog()
	if lk and (not was_locked or team_changed):
		_reset_director()
		_held = game.camera.position
		if game.replay and game.replay.cam_team >= 0:
			game.replay.follow_camera(-1)        # (a replay's recorded camera and the locked one can't both drive it)
	if not lk:
		fade = 0.0
		_fade_dir = 0
	if not quiet and game.hud:
		game.hud.toast(label(), false)


## Keys (computer): 0 free camera + all vision; 1-8 lock on that player (the same one again: unlock); L lock / unlock;
## V all vision / theirs. True if used.
func hotkey(n: int) -> bool:
	if n == 0:
		set_view(false, true, team)
		return true
	if n >= 1 and n <= game.n_players():
		if game.eliminated[n - 1]:
			game.hud.toast("P%d is out." % n, false)
		elif locked and team == n - 1:
			set_view(false, see_all, team)
		else:
			set_view(true, see_all, n - 1)
		return true
	return false


func key(code: int) -> bool:
	match code:
		KEY_L:
			if game.eliminated[team]:
				return false
			set_view(not locked, see_all, team)
			return true
		KEY_V:
			if game.eliminated[team]:
				return false
			set_view(locked, not see_all, team)
			return true
	return false


## Is the camera locked (no drags, pans or jumps of yours)?
func cam_locked() -> bool:
	return locked and not game.over


## The player moved the camera (drag, edge or arrow pan, minimap, a jump). Locked: it goes back where the director has it
## (the move is refused; a note says how to unlock). Free: a replay's recorded camera lets go.
func user_moved() -> void:
	if cam_locked():
		if _held.is_finite():
			game.camera.position = _held
		var now := Time.get_ticks_msec() / 1000.0
		if now - _note_t > LOCK_NOTE and game.hud:
			_note_t = now
			game.hud.toast("Camera locked on P%d: L or Camera: free in VIEW unlocks it" % (team + 1), false)
		return
	if game.replay and game.replay.cam_team >= 0:
		game.replay.follow_camera(-1)        # (a replay: moving the camera yourself lets go of the recorded one)


func _process(delta: float) -> void:
	if game == null or game.over:
		return
	if (locked or not see_all) and game.eliminated[team]:
		var gone := team
		set_view(false, true, team, true)
		if game.hud:
			game.hud.toast("P%d is out: back to all vision." % (gone + 1), false)
		return
	if not locked:
		return
	poi_t += delta
	_rt += delta
	if poi_kind != "":
		stats[poi_kind] = float(stats.get(poi_kind, 0.0)) + delta
	_think_t -= delta
	if poi_kind in ["fight", "wave", "attack"] and poi.is_finite() and not sees(poi):
		_think_t = 0.0        # (the fog moved since the last look: the point is in it now, look again at once)
	if _think_t <= 0.0:
		_think_t = THINK
		_choose()
	_move(delta)
	_held = game.camera.position


# ------------------------------------------------------------------ the director
## THE COMMANDER'S EYE (job ai-camera, docs/ai_camera.md; the owner 2026-12-08: locked on the Brood it stayed on a
## Pendulum hitting a building while the Brood's own base was under attack). The camera looks where that side's
## commander would: every think it lists the SHOTS it could take, each with a priority, and keeps the one it has until a
## shot clearly worth more turns up, its minimum hold is over, or its maximum hold runs out. A threat at home cuts in AT
## ONCE, whatever is on screen.
##   home     enemies it sees at its home (buildings, sites, rooted creatures, its Mother) or its own things there hit
##   fight    its fights away from home (its units or buildings hit, or hitting an enemy it sees)
##   wave     its army just set out on an attack (the computer's wave starts)
##   attack   its army out on the attack
##   expand   a new home point far from the others (a hall placed, a Mound Turtle rooted on new ground)
##   build    a building it just placed
##   army     its army, calm
##   tour     calm: a look round its bases in turn (halls, the Mother, outposts)
## Before 0.38.415 the watched fight was kept for as long as it went on, the biggest fight beat anything at home, and the
## "raiders at home" check read buildings only, so the Brood (no buildings) never had a home at all.

## kind -> [priority, minimum hold, maximum hold] (seconds of match time). Past its maximum a shot gives way to the best
## OTHER shot (the same kind at the same place counts SAME_PENALTY less), so a calm camera alternates army / tour.
const SHOTS := {
	"home": [100.0, 2.0, 30.0],
	"fight": [70.0, 3.0, 25.0],
	"wave": [58.0, 4.0, 10.0],
	"attack": [50.0, 3.0, 12.0],
	"expand": [46.0, 4.0, 8.0],
	"build": [30.0, 3.0, 6.0],
	"army": [20.0, 4.0, 9.0],
	"tour": [12.0, 4.0, 7.0],
}
const SWITCH_MARGIN := 15.0  # a shot must beat the one on screen by this much to take over before the maximum hold
const SAME_PENALTY := 30.0   # past its maximum hold: the same kind at the same place counts this much less
const WAVE_SHOW := 10.0      # seconds after a wave sets out that it is the "wave" shot (then "attack")
const EXPAND_SHOW := 12.0    # seconds a new home point stays a shot
const OUTPOST_R := 18.0      # (tiles) a home point this far from every one before is a new outpost
const TOUR_R := 12.0         # (tiles) home points this close make one stop on the tour
const HIT_RECENT := 3.0      # seconds: a thing hit this recently is in a fight

var poi_score := 0.0        # the shot on screen's score when it was last seen
var stats := {}             # kind -> seconds on screen (tools/ai_camera_watch.gd)
var _was_attacking := false
var _wave_t := -999.0
var _known_pts := PackedVector2Array()
var _known_init := false
var _expand_at := Vector2.INF
var _expand_t := -999.0
var _tour_i := 0
var _rt := 0.0               # seconds the locked camera has run (the holds are in these: the screen's time, not the match's)
var _home_left_t := -999.0   # when a home shot gave way after its maximum hold (home cuts back in once the shot that
                             # took over has had its minimum hold, or after HOME_REST s)
const HOME_REST := 8.0


func _reset_director() -> void:
	poi = Vector2.INF
	poi_kind = ""
	poi_score = 0.0
	poi_t = 0.0
	history.clear()           # (a new player followed: a new story)
	_think_t = 0.0
	_quiet = 0.0
	_known_init = false
	_known_pts = PackedVector2Array()
	_expand_at = Vector2.INF
	_was_attacking = false
	_wave_t = -999.0


func _choose() -> void:
	var cands := _shots()
	if cands.is_empty():
		return
	var cur: Array = []          # the shot on screen, still there
	for c in cands:
		if _kin(c[0], poi_kind) and (c[1] as Vector2).distance_to(poi) < FIGHT_KEEP:
			if cur.is_empty() or float(c[2]) > float(cur[2]):
				cur = c
	if poi_kind == "fight" and cur.is_empty():
		_quiet += THINK            # (a lull between volleys doesn't end the fight)
		if _quiet < QUIET and sees(poi):
			cur = ["fight", poi, poi_score]
	else:
		_quiet = 0.0
	var best: Array = cands[0]
	for c in cands:
		if float(c[2]) > float(best[2]):
			best = c
	if poi == Vector2.INF:
		_switch(best)
		return
	var hold: Array = SHOTS.get(poi_kind, [0.0, HOLD, HOLD * 3.0])
	# a threat at home cuts in at once (unless home is already on screen)
	if best[0] == "home" and poi_kind != "home" and (game.clock - _home_left_t > HOME_REST or poi_t >= float(hold[1])):
		_switch(best)
		return
	if not cur.is_empty():
		poi = cur[1]               # the same thing, moved on: keep tracking it
		poi_kind = cur[0]
		poi_score = float(cur[2])
		if poi_t < float(hold[1]):
			return
		if poi_t < float(hold[2]):
			if float(best[2]) > poi_score + SWITCH_MARGIN and not _same(best):
				_switch(best)
			return
		# past its maximum: the best other shot (if there is one worth showing)
		var other: Array = []
		for c in cands:
			var s := float(c[2]) - (SAME_PENALTY if _same(c) else 0.0)
			if poi_kind == "home" and not (c[0] in ["fight", "wave", "attack"]):
				continue           # (home gives way only to its army in action, then comes back after that shot's hold)
			if not _same(c) and (other.is_empty() or s > float(other[2])):
				other = [c[0], c[1], s]
		if not other.is_empty() and float(other[2]) >= poi_score - SAME_PENALTY - 25.0:
			_switch(other)
		elif poi_kind == "tour":
			_tour_i += 1              # (nothing else to show: on to the next base)
			poi_t = 0.0
		return
	# the shot on screen is over
	if poi_t < float(hold[1]) * 0.5:
		return
	_switch(best)


## wave and attack are one shot (the wave becomes the attack after WAVE_SHOW)
static func _kin(a: String, b: String) -> bool:
	return a == b or (a in ["wave", "attack"] and b in ["wave", "attack"])


func _same(c: Array) -> bool:
	return _kin(c[0], poi_kind) and (c[1] as Vector2).distance_to(poi) < FIGHT_KEEP


func _switch(c: Array) -> void:
	_quiet = 0.0
	if poi_kind == "tour" and c[0] != "tour":
		_tour_i += 1              # (the next tour shot goes to the next base)
	if poi_kind == "home" and c[0] != "home":
		_home_left_t = game.clock
	poi_kind = c[0]
	poi = c[1]
	poi_score = float(c[2])
	poi_t = 0.0
	history.append([game.clock, poi_kind, poi, game.camera.position, _rt])


## Every shot the followed player offers now: [[kind, point, score]], all of them only from what it can see.
func _shots() -> Array:
	var out: Array = []
	var home := _home_threat()
	if not home.is_empty():
		out.append(["home", home[0], _score("home", float(home[1]))])
	var terr := AITerritory.of(game)
	for f in _fights():
		if terr.home_dist(team, f[0], true) <= THREAT_R:
			continue               # (a fight at home is the home shot)
		if not sees(f[0]):
			continue               # (nothing of it on ground the side sees: never a shot)
		out.append(["fight", f[0], _score("fight", float(f[1]))])
	var army := game.army(team).filter(func(u: Unit) -> bool: return not u.off_field and not _rooted_home(u))
	var ai := _ai()
	var attacking: bool = ai != null and ai._attacking and army.size() >= 2
	if attacking and not _was_attacking:
		_wave_t = game.clock
	_was_attacking = attacking
	if attacking:
		var mass := _densest(army)
		var tgt: Vector2 = ai._wave_target
		if tgt != Vector2.ZERO and tgt.is_finite() and sees(tgt):
			var ahead: Vector2 = mass + (tgt - mass).limit_length(140.0)
			if sees(ahead):
				mass = ahead     # a little ahead, where it's going (only toward what it sees)
		var k := "wave" if game.clock - _wave_t < WAVE_SHOW else "attack"
		out.append([k, mass, _score(k, army.size() * 2.0)])
	_note_outposts(terr)
	if _expand_at.is_finite() and game.clock - _expand_t < EXPAND_SHOW:
		out.append(["expand", _expand_at, _score("expand", 0.0)])
	if game.last_placed.size() > team:
		var lp: Dictionary = game.last_placed[team]
		if not lp.is_empty():
			var hall := String(lp["kind"]) == game.faction_hall(team)
			if game.clock - float(lp["t"]) < (14.0 if hall else 7.0):
				out.append(["expand" if hall else "build", lp["at"], _score("expand" if hall else "build", 0.0)])
	if army.size() >= 3:
		out.append(["army", _densest(army), _score("army", 0.0)])
	var stop := _tour_stop(terr)
	if stop.is_finite():
		out.append(["tour", stop, _score("tour", 0.0)])
	elif out.is_empty():
		var h := game._own_hall(team)
		if h:
			out.append(["tour", h.center(), _score("tour", 0.0)])
	return out


func _score(kind: String, value: float) -> float:
	return float(SHOTS[kind][0]) + minf(20.0, value / 60.0)


## (a rooted Brood creature is home, not army on the move)
func _rooted_home(u: Unit) -> bool:
	return u._k_nb and (u.kind == BroodNew.QUEEN or (BroodNew.ROOTERS.has(u.kind) and BroodNew.rooted(u)))


## The candidate the director would take now ([kind, point], empty: none) (kept for the tests).
func _candidate() -> Array:
	var cands := _shots()
	if cands.is_empty():
		return []
	var best: Array = cands[0]
	for c in cands:
		if float(c[2]) > float(best[2]):
			best = c
	return [best[0], best[1]]


func _ai() -> AI:
	for a in game.ais:
		if a.team == team:
			return a
	return null


## Does the followed player's side see this point? (The director never shows what that player can't see: AI._threat
## counts raiders it hasn't seen, the Brood's for one.)
func sees(p: Vector2) -> bool:
	return game.side_sees(team, p)


## Trouble at the followed player's home: [point, value] (empty: none). Home = its buildings and sites, its rooted
## creatures, its Mother (AITerritory's home points, the same the computers use). Trouble = an enemy soldier it SEES
## within THREAT_R of one (an unarmed worker only while something of ours by it has been hit), or one of its own things
## there hit in the last HIT_RECENT s (its own things are always seen).
func _home_threat() -> Array:
	var pts := AITerritory.of(game).points(team, true)
	if pts.is_empty():
		return []
	var seen := {}
	var foes: Array = []
	var hurt: Array = []
	var value := 0.0
	var done: Array[Vector2] = []
	for p in pts:
		var near := false
		for q in done:
			if q.distance_squared_to(p) < 100.0 * 100.0:
				near = true
				break
		if near:
			continue               # (a point this close to one looked round already: its ring is covered)
		done.append(p)
		for u in game.units_near(p, THREAT_R + 100.0):
			if u.dead or u.off_field or u.aboard != null or seen.has(u):
				continue
			if (u.position as Vector2).distance_to(p) > THREAT_R + 100.0:
				continue
			if u.team == team:
				if game.clock - u.hit_clock < HIT_RECENT:
					seen[u] = true
					hurt.append(u)
				continue
			if not game.hostile(u.team, team) or not sees(u.position):
				continue
			seen[u] = true
			foes.append(u)
	for b in game.buildings:
		if b.team == team and not b.dead and game.clock - b.hit_clock < HIT_RECENT:
			hurt.append(b)
	# an enemy counts if it's a soldier near a home point, or any enemy while our things there are being hit
	var real: Array = []
	for u in foes:
		if (u.position as Vector2).distance_to(_nearest(pts, u.position)) > THREAT_R:
			continue
		if not u.is_worker() or not hurt.is_empty():
			real.append(u)
			value += _worth(u)
	if real.is_empty() and hurt.is_empty():
		return []
	for e in hurt:
		value += _worth(e) * 0.5
	var at := _densest(real) if not real.is_empty() else _densest_any(hurt)
	return [at, value]


static func _nearest(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := INF
	var out := Vector2.INF
	for q in pts:
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			out = q
	return out


## Raiders at the followed player's home: where (INF: none) (kept for the tests and the old callers).
func _threat() -> Vector2:
	var h := _home_threat()
	return Vector2.INF if h.is_empty() else h[0]


## A home point far from all the ones known before: a new outpost (a hall placed, a turtle rooted on new ground).
func _note_outposts(terr: AITerritory) -> void:
	var pts := terr.points(team, true)
	if not _known_init:
		_known_init = true
		_known_pts = pts.duplicate()
		return
	var r2 := (OUTPOST_R * Defs.TILE) * (OUTPOST_R * Defs.TILE)
	for p in pts:
		var far := true
		for q in _known_pts:
			if q.distance_squared_to(p) < r2:
				far = false
				break
		if far:
			_expand_at = p
			_expand_t = game.clock
			_known_pts.append(p)
	# (the known points only grow: a lost hall's spot counts as known, so a rebuilt one there is no new outpost)
	if _known_pts.size() > 400:
		_known_pts = pts.duplicate()


## The tour's stop now: the home points grouped into bases (TOUR_R), the one at _tour_i (INF: no home).
func _tour_stop(terr: AITerritory) -> Vector2:
	var pts := terr.points(team)
	if pts.is_empty():
		return Vector2.INF
	var groups: Array = []      # [sum, n, first]
	var r2 := (TOUR_R * Defs.TILE) * (TOUR_R * Defs.TILE)
	for p in pts:
		var put := false
		for gp in groups:
			if (gp[2] as Vector2).distance_squared_to(p) < r2:
				gp[0] += p
				gp[1] += 1
				put = true
				break
		if not put:
			groups.append([p, 1, p])
	groups.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))      # (the main first)
	var gsel: Array = groups[_tour_i % groups.size()]
	return gsel[0] / float(gsel[1])


static func _densest_any(list: Array) -> Vector2:
	var c := Vector2.ZERO
	for e in list:
		c += e.center() if e is Building else e.global_position
	return c / maxf(1.0, list.size())


static func _worth(e: Entity) -> float:
	if e is Unit:
		var d: Dictionary = (e as Unit).d
		return float(d.get("cost", 50)) / maxf(1.0, float(d.get("spawn", 1))) + 10.0
	return 60.0


## Fights the followed player is in: [[centre, value]]. A unit is fighting when it was
## hit in the last 3 s or has an enemy target close by; a building when it was hit.
func _fights() -> Array:
	var mine: Array = []
	var foes: Array = []
	for u in game.units:
		if u.dead or u.off_field or u.aboard != null:
			continue
		var ours: bool = u.team == team
		if not ours and (not game.hostile(u.team, team) or not sees(u.position)):
			continue          # (an enemy the followed player can't see is no part of its fights)
		var busy: bool = game.clock - u.hit_clock < 3.0
		if not busy and u.target != null and is_instance_valid(u.target) and not u.target.dead \
				and game.hostile(u.target.team, u.team) and u.position.distance_to(u.target.global_position) < FIGHT_R:
			busy = true
		if busy:
			(mine if ours else foes).append(u)
	for b in game.buildings:
		if b.team == team and not b.dead and game.clock - b.hit_clock < 3.0:
			mine.append(b)
	var out: Array = []
	var used := {}
	for s0 in mine:
		if used.has(s0):
			continue
		var sp: Vector2 = s0.center() if s0 is Building else s0.global_position
		var c := Vector2.ZERO
		var n := 0
		var value := 0.0
		var enemy := false
		var at: Array[Vector2] = []
		for e in mine + foes:
			if used.has(e):
				continue
			var p: Vector2 = e.center() if e is Building else e.global_position
			if p.distance_to(sp) < FIGHT_R:
				used[e] = true
				c += p
				at.append(p)
				n += 1
				value += _worth(e)
				if e.team != team or e is Building:
					enemy = true
		if n > 0 and enemy:
			out.append([_seen_point(c / n, at), value])
	return out


## The middle of a fight can fall on a cell the side doesn't see (between its men and the enemy it sees, or the fog
## worked out again since): then the nearest of the fight's own points it does see (none: the middle as it is, for
## the caller to drop).
func _seen_point(mid: Vector2, at: Array[Vector2]) -> Vector2:
	if sees(mid):
		return mid
	var best := mid
	var bd := INF
	for p in at:
		var d := p.distance_squared_to(mid)
		if d < bd and sees(p):
			bd = d
			best = p
	return best


## The centre of the thickest part of a group (not the average of a strung-out line).
func _densest(list: Array) -> Vector2:
	var best := Vector2.ZERO
	var bn := -1
	var step := maxi(1, list.size() / 30)
	for i in range(0, list.size(), step):
		var p: Vector2 = list[i].global_position
		var c := Vector2.ZERO
		var n := 0
		for u in list:
			if (u.global_position as Vector2).distance_to(p) < 260.0:
				c += u.global_position
				n += 1
		if n > bn:
			bn = n
			best = c / n
	return best


## Pan smoothly to the point; a long jump is a quick fade instead of a whip across the map.
func _move(delta: float) -> void:
	if not poi.is_finite():
		return              # (no point yet, or a broken one: the view is never sent to INF/NaN)
	var cam := game.camera
	if _fade_dir == 1:
		fade = minf(fade + delta / FADE, 1.0)
		if fade >= 1.0:
			cam.position = poi
			_fade_dir = -1
		return
	if _fade_dir == -1:
		fade = maxf(fade - delta / FADE, 0.0)
		if fade <= 0.0:
			_fade_dir = 0
	var view_w: float = game.get_viewport().get_visible_rect().size.x / cam.zoom.x
	var d := cam.position.distance_to(poi)
	if _fade_dir == 0 and d > view_w * 1.5:
		_fade_dir = 1
		return
	# ease out, but never faster than about a screen a second
	var step := minf(d * (1.0 - exp(-2.4 * delta)), view_w * 1.1 * delta)
	if d > 0.5:
		cam.position += (poi - cam.position) / d * step
