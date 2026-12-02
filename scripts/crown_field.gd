extends RefCounted
## CROWN FIELD FIXES (job crown-field-fixes, docs/crown_field_fixes.md; the owner's Frostfang report of 2026-11-30).
##
## 1. A SHOT LEFT HANGING (orphan_blow, every firearm man: Musketeer / Guardsman, Dragoon, Officer, Horseman, Cuirassier).
##    A man who stands on HOLD (or idle) looks for a target again every third of a second (Unit "hold": target =
##    find_target). When the enemy he was aiming at stepped out of his reach in the middle of his aim or his shot, the
##    new look found nobody and set his target to nothing, but his blow ("aim" or "strike") was never ended: only
##    _attack_cycle ends it, and with no target it no longer ran. He stood frozen on the last frame of his shot (the
##    musket up, the smoke) with an empty reload bar over him until an enemy came into his reach again. Now a blow that
##    is not carried on (no target, or _attack_cycle not run for ORPHAN s) is ended: a shot fired goes to its reload, an
##    aim not fired is let go. `-- cffphase:off` plays as before.
##
## 2-4. THE GUNS: see below (COVER and rule 4 against the Brood only; HOME and 3 wherever the Crown has its home post).

static var phase_on := not OS.get_cmdline_user_args().has("cffphase:off")
const ORPHAN := 0.5             # (s) a blow not carried on this long is ended
static var orphans := 0         # (tests, the study) blows ended here


## (Unit._tick_unit, a firearm man with a blow under way) the blow ends if nothing carries it on.
static func orphan_blow(u: Unit) -> void:
	if not phase_on or u.order == "bombard" or (u.phase != "aim" and u.phase != "strike"):
		return              # (BOMBARD / ATTACK GROUND aims at a spot with no target: its own cycle)
	var t = u.target
	var gone: bool = t == null or not is_instance_valid(t)
	if not gone and u.game.clock - u.cyc_t < ORPHAN:
		return
	if u.phase == "strike":
		u.cooldown = maxf(u.cooldown, u._cooldown())     # (the shot has gone: he reloads)
	else:
		u.cooldown = maxf(u.cooldown, 0.2)
	u.phase = ""
	u.phase_t = 0.0
	orphans += 1


## 2. THE GUNS DO NOT RUN FROM FASTER BITERS (the Crown computer's siege push falling back; the owner's cannons_in_gate.png).
##    A push that is lost (AICrownSiege._retreat) limbered its guns and sent everyone walking to the main's rally point,
##    "the guns first". A limbered gun walks at 38; Raptors run at 92, Spitters at 68: the swarm caught the guns on the
##    road and at the gate and the main's ramp, one after another, the Musketeers walking away from them (the Frostfang
##    report, 11:25-12:11; in 15 measured games before the fix most of the Crown's lost guns died this way).
##    COVER (`cffback:off`): while the push falls back, a gun with an armed enemy FASTER than it within COVER_R does not
##    walk: it sets up where it is and fights (canister up close), and the push's muskets within LINE_R turn and fight
##    beside it. Once no such enemy has been near for CLEAR_T s it limbers and goes on home.
##    HOME (`cffhome:off`): the push falls back to the army's home post (behind its natural's gate once there is one:
##    AICrownHold.home_front), not up the main's ramp to the main's rally point.
static var cover_on := not OS.get_cmdline_user_args().has("cffback:off")
## (against the Brood only: 5 games v the Clockwork with COVER and rule 4 everywhere came out 1 better / 4 worse, t -1.4;
## `-- cffback:all` / `cffwalk:all` puts them on against everyone)
static var cover_all := OS.get_cmdline_user_args().has("cffback:all")
static var walk_all := OS.get_cmdline_user_args().has("cffwalk:all")
static var home_on := not OS.get_cmdline_user_args().has("cffhome:off")
const COVER_R := 300.0          # (px) a faster armed enemy this near a gun falling back: it stands and fights
const CLEAR_R := 380.0          # (px) ... until none is this near
const CLEAR_T := 2.5            # (s) ... for this long
const LINE_R := 450.0           # (px) the push's muskets this near a gun that stands turn back and fight beside it
static var covers := 0          # (tests, the study) times a gun stood to fight instead of walking away
static var stands_t := {}       # unit -> the clock a faster enemy was last near it


## (AICrownSiege._retreat) where the push falls back to.
static func retreat_to(s) -> Vector2:
	var home: Vector2 = s.ai._front()
	if home_on and s.ai.get("ch") != null:
		home = s.ai.ch.home_front(home)
	return home


## An armed enemy in sight, faster than `u`, within r of it (null: none).
static func _chaser(u: Unit, r: float) -> Unit:
	var game: Game = u.game
	var mine := float(u.d.get("speed", 38))
	for o in game.units_near(u.position, r):
		if o.dead or o.off_field or not game.hostile(o.team, u.team) or o.is_worker() or not o.has_attack():
			continue
		if float(o.speed) <= mine * 1.05 or not game.is_visible_to(u.team, o.position):
			continue
		if o.position.distance_to(u.position) <= r:
			return o
	return null


## (AICrownSiege._back, every think while the push falls back) the guns stand and fight while faster enemies are on
## them; true while any does (the push is not over yet).
static func cover_tick(s) -> bool:
	if not cover_on or not (cover_all or s.ai._foe_is("brood")):
		return false
	var game: Game = s.game
	var home: Vector2 = retreat_to(s)
	var any := false
	for u in s.men.keys():
		if not s._alive(u) or not AICrownLine.is_gun(u) or u.aboard != null:
			continue
		var c: Unit = _chaser(u, COVER_R if not stands_t.has(u) else CLEAR_R)
		if c != null:
			if not stands_t.has(u):
				covers += 1
				if u.tesla_mode == "packed":
					u.cmd_deploy()
				for m in s.men.keys():
					if s._alive(m) and not AICrownLine.is_gun(m) and m.has_attack() and m.order == "move" \
							and m.position.distance_to(u.position) < LINE_R:
						m.cmd_move(u.position + (m.position - u.position).limit_length(60.0), true)
			stands_t[u] = game.clock
			any = true
		elif stands_t.has(u):
			if game.clock - float(stands_t[u]) >= CLEAR_T:
				stands_t.erase(u)
				u.cmd_move(home + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
				for m in s.men.keys():
					if s._alive(m) and not AICrownLine.is_gun(m) and (m.order == "amove" or m.order == "d_amove") \
							and m.position.distance_to(u.position) < LINE_R + 80.0:
						m.cmd_move(home + Vector2(randf_range(-60, 60), randf_range(-60, 60)))
			else:
				any = true
	for u in stands_t.keys():
		if not is_instance_valid(u) or u.dead or not s.men.has(u):
			stands_t.erase(u)
	return any


## 3. THE GUNS AT HOME STAY BEHIND THE WALL (`cffgate:off`). The shared defence (AI._defend) sends the nearest men of the
##    army at home, guns among them, on an attack-move to where the enemy is: at a walled natural or the main's ramp that
##    is out through the gate, and the guns walked limbered into the gate and the ramp where the Brood's biters were (a
##    gun lost 1 tile from its gate with the biters on it; another set up in the gate itself). With the Crown's home post
##    (AICrownHold: the ramp post or the gate post) the guns are not part of those detachments when the enemy is outside
##    the wall (below the main, outside the walled natural): they stay at their post behind the line and set up there
##    when the enemy comes into their reach (AICrownGuns.post_gun / def_gun). An enemy inside (up on the main with the
##    guns, inside the natural's wall) is met as before, the guns behind the defence's line.
static var gate_on := not OS.get_cmdline_user_args().has("cffgate:off")
static var guns_kept := 0       # (the study) times a gun was kept out of a detachment


static func keeps_gun(ai, u: Unit, spot: Vector2) -> bool:
	if not gate_on or not AICrownLine.is_gun(u) or ai.get("ch") == null or not ai.ch.active():
		return false
	if ai._wave_set.has(u):
		return false
	var ch = ai.ch
	if ch.on_main(spot) and ch.on_main(u.position):
		return false            # (an enemy up on the main with the gun: the defence's line takes its guns behind it)
	if ch.gate_live() and ch._inside_natural([spot]):
		return false            # (an enemy inside the natural's wall: the same)
	guns_kept += 1
	return true


## 4. NO GUN WALKS LIMBERED IN FRONT OF FASTER BITERS AT ALL (`cffwalk:off`). Most of the Crown's guns lost at home were
##    not in a push: a gun walking limbered (a plain move: to its post at the gate, home after a push was over, out to a
##    defence) with Raptors on it, a tile or two from its own gate. Any Crown computer gun on a plain move, limbered, with
##    an armed enemy faster than it within COVER_R, more than ARRIVE px from where it is going, sets up where it is and
##    fights; CLEAR_T s after the last such enemy left CLEAR_R it limbers and walks on to the same place.
static var walk_on := not OS.get_cmdline_user_args().has("cffwalk:off")
const ARRIVE := 96.0            # (px) this near where it goes, it walks on in
const WALK_EVERY := 0.4         # (s)
static var walk_stands := 0     # (the study) times a walking gun stood to fight
static var _walk := {}          # gun -> [clock a faster enemy was last near, the point it was walking to]
static var _walk_t := {}        # ai -> the clock of its last look


static func walk_cover(ai) -> void:
	if not walk_on or not (walk_all or ai._foe_is("brood")):
		return
	var game: Game = ai.game
	if game.clock - float(_walk_t.get(ai, -99.0)) < WALK_EVERY:
		return
	_walk_t[ai] = game.clock
	var s = ai.get("siege")
	for u in game.army(ai.team):
		if u.dead or u.off_field or u.aboard != null or not AICrownLine.is_gun(u):
			continue
		if s != null and s.state == "back" and s.men.has(u):
			continue            # (the push falling back sees to its own: cover_tick)
		if _walk.has(u):
			var e: Array = _walk[u]
			if _chaser(u, CLEAR_R) != null:
				e[0] = game.clock
				if u.order == "move" and u.tesla_mode == "packed":
					u.cmd_deploy()          # (another order walked it off: it stands again)
			elif game.clock - float(e[0]) >= CLEAR_T:
				_walk.erase(u)
				if u.order == "idle" or u.order == "hold":
					u.cmd_move(e[1])
			continue
		if u.order != "move" or u.tesla_mode != "packed" or u.order_point.distance_to(u.position) < ARRIVE:
			continue
		if _chaser(u, COVER_R) == null:
			continue
		_walk[u] = [game.clock, u.order_point]
		walk_stands += 1
		u.cmd_deploy()
	for u in _walk.keys():
		if not is_instance_valid(u) or u.dead:
			_walk.erase(u)


## (AICrownHold._post, AICrownSiege) a gun standing to fight a faster enemy is left where it is.
static func standing(u: Unit) -> bool:
	return _walk.has(u) or stands_t.has(u)
