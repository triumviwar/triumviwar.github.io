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

const THINK := 1.0          # seconds between looks for a point of interest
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
var history: Array = []     # [clock, kind, point, camera] each time the point changes (for tests)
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
	if not game.demo:
		return              # (only ever while watching: never in a game you play)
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
		poi = Vector2.INF
		poi_kind = ""
		_think_t = 0.0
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
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = THINK
		_choose()
	_move(delta)
	_held = game.camera.position


# ------------------------------------------------------------------ the director

func _choose() -> void:
	var c := _candidate()
	if c.is_empty():
		return
	var kind: String = c[0]
	var at: Vector2 = c[1]
	if poi == Vector2.INF:
		_switch(kind, at)
		return
	if kind == poi_kind and at.distance_to(poi) < FIGHT_KEEP:
		poi = at        # the same thing, moved on: keep tracking it
		return
	# hold every point long enough to watch; a quiet look home waits longer before
	# taking the camera away from something
	if poi_t < (HOLD * 2.0 if kind in ["army", "hall"] else HOLD):
		return
	_switch(kind, at)


func _switch(kind: String, at: Vector2) -> void:
	_quiet = 0.0
	poi_kind = kind
	poi = at
	poi_t = 0.0
	history.append([game.clock, kind, at, game.camera.position])


## The most interesting thing the followed player is doing: [kind, point], in order:
## its fight (the biggest, but the one being watched until it ends), its army on the
## attack, raiders at home, a building it just placed, its army, its hall.
func _candidate() -> Array:
	var fights := _fights()
	if poi_kind == "fight":
		# stay with the fight being watched while it goes on (a lull between volleys
		# doesn't end it)
		for f in fights:
			if (f[0] as Vector2).distance_to(poi) < FIGHT_KEEP:
				_quiet = 0.0
				return ["fight", f[0]]
		_quiet += THINK
		if _quiet < QUIET:
			return ["fight", poi]
	if not fights.is_empty():
		var best: Array = fights[0]
		for f in fights:
			if float(f[1]) > float(best[1]):
				best = f
		return ["fight", best[0]]
	var ai := _ai()
	var army := game.army(team).filter(func(u: Unit) -> bool: return not u.off_field)
	if ai and ai._attacking and army.size() >= 2:
		var mass := _densest(army)
		var tgt: Vector2 = ai._wave_target
		if tgt != Vector2.ZERO and tgt.is_finite() and sees(tgt):
			mass += (tgt - mass).limit_length(140.0)     # a little ahead, where it's going (only toward what it sees)
		return ["attack", mass]
	var th := _threat()
	if th != Vector2.INF:
		return ["defend", th]
	var lp: Dictionary = game.last_placed[team]
	if not lp.is_empty():
		var hall := String(lp["kind"]) == game.faction_hall(team)
		if game.clock - float(lp["t"]) < (14.0 if hall else 7.0):
			return ["build", lp["at"]]
	if army.size() >= 3:
		return ["army", _densest(army)]
	var h := game._own_hall(team)
	if h:
		return ["hall", h.center()]
	return []


func _ai() -> AI:
	for a in game.ais:
		if a.team == team:
			return a
	return null


## Does the followed player's side see this point? (The director never shows what that player can't see: AI._threat
## counts raiders it hasn't seen, the Brood's for one.)
func sees(p: Vector2) -> bool:
	return game.side_sees(team, p)


## Raiders at the followed player's home: an enemy it sees within THREAT_R of one of its buildings (INF: none).
func _threat() -> Vector2:
	for b in game.buildings:
		if b.team != team or b.dead:
			continue
		for u in game.units_near(b.center(), THREAT_R):
			if game.hostile(u.team, team) and not u.dead and not u.off_field and u.aboard == null and sees(u.position):
				return u.position
	return Vector2.INF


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
		for e in mine + foes:
			if used.has(e):
				continue
			var p: Vector2 = e.center() if e is Building else e.global_position
			if p.distance_to(sp) < FIGHT_R:
				used[e] = true
				c += p
				n += 1
				value += _worth(e)
				if e.team != team or e is Building:
					enemy = true
		if n > 0 and enemy:
			out.append([c / n, value])
	return out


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
