class_name AIBroodRampBlock
extends RefCounted
## THE RAMP BLOCK (job brood-ramp-block, docs/brood_ramp_block.md; the owner's idea 2026-12-06, from his 13-minute game
## v a Hard OPTIMAL Brood on Border March: his Horsemen rode up into the Brood's main at 4-6 min and killed 24 grubs and
## creatures for one loss). The Brood has no buildings to wall with, but a Mound Turtle rooted across a ramp IS a wall
## (Defs.NB "fp": its 3 x 3 footprint is "wide enough to close a 3-wide ramp either way", and only a turtle may root on a
## ramp: BroodRoot._place_problem). So, like a Zerg or Protoss wall-off:
##  THE GATE: once a game the computer finds the one spot where a Mound Turtle's footprint shuts its main's ramp (the
##    main's ground cut off from the enemy's start). No such spot (a main with two ways up, a ramp too wide, a main on
##    the low ground): no ramp block on that map.
##  THE GRUB: riders seen coming (SEE_R tiles of the ramp's foot or top), its warriors at home too few for them (WEAK)
##    and no enemy army at the ramp: the nearest grub in the main runs to the spot and turns into a Mound Turtle there.
##    (`rampblock:post`, the owner's own version: once riders are read a grub leaves work and WAITS on the spot, and turns
##    into the turtle the moment they are seen; it measured worse: that grub's work is missed from ~3:00 on.)
##  SHUT: the turtle's cocoon on the spot. Its cocoon takes the footprint AT ONCE (BroodRoot.cocoon: the ground turns solid
##    when the cocoon is laid, not when it opens), so the ramp shuts the moment the riders are seen. Rooted it gives its
##    12 supply like any turtle.
##  OPEN: no rider seen near the ramp for CALM s and one of its own wants through (a creature inside sent out, one outside
##    sent in, a wave), or its warriors at home are worth STRONG times the riders, or an enemy army (not riders) is at
##    the ramp: the turtle uproots (2.5 s) and stands on the spot, walking (it blocks no path: a unit). Riders seen
##    again: it roots where it stands (no cocoon this time: the footprint is solid at once). While shut its own
##    fighters by the gate after an enemy outside are pulled back toward the Mother.
## The gate turtle and the grub are `held` (AIBroodNew.held: no other part of the computer moves them). While the gate is
## shut, the main is no "pocket" for BroodLayout (its creatures are not walked out through the turtle).
## Normal and up, skirmish only (no campaign mission, no benchmark player). OFF BY DEFAULT: the measure (10 games v the
## Crown each way) found no gain (docs/brood_ramp_block.md). THE SWITCH: `-- rampblock:on` (+ `rampblock:post` for the
## grub on post, `rampblock:early` to post it v the Crown from 2:00, `rampblock:keep` to keep the turtle's food).

static var ARGS := OS.get_cmdline_user_args()
static var on := ARGS.has("rampblock:on")      # (OFF by default: measured, docs/brood_ramp_block.md section 4)

const SEE_R := 40.0             # (tiles) riders seen this near the ramp's foot (or its top) shut it: they are seen where
                                # its creatures see (a rider covers 3.5 tiles a second)
const SAFE_R := 12.0            # (tiles) no grub is sent to its post with an enemy fighter seen this near the spot
const LOST_COOL := 60.0         # (s) after a grub on post is killed, none is sent for this long
const CALM := 25.0              # (s) no rider seen near for this long before it opens
static var grub_at := 120.0 if ARGS.has("rampblock:early") else 9999.0      # (s) v the Crown the grub takes its post from then on
                                 # even before a rider is seen (`rampblock:early`: from 2:00; a test sets 0)
static var no_post := not ARGS.has("rampblock:post")      # (no grub waits on the ramp: riders seen, the nearest grub in the
                                                    # main runs there and turns into the turtle; the posted grub cost work)
static var ready := ARGS.has("rampblock:ready")      # (the turtle grown on the spot as soon as riders are read, before
                                                    # they come: they find a full-health turtle, not a 90-hp cocoon)
static var keep_on := ARGS.has("rampblock:keep")      # (the turtle's food kept from 3:00 while the grub waits: off, it cost eggs)
## THE SCOUT (rampblock-scout, the owner's answer 2026-12-09: "a grub should be scouting the base of crown ramp and see
## the riders coming giving enough time for walling"): while riders are expected, a grub watches the foot of the ENEMY's
## ramp (its watching grub already there counts); riders seen leaving their main and coming this way WARN it, and the
## ramp shuts at once, a ride ahead of them (the cocoon grows meanwhile instead of being met at 90 hp). OFF (measured
## clearly worse: the scout dies every game, the warning shuts the Brood in too often; docs/brood_ramp_block.md section 7).
static var scout_on := ARGS.has("rampblock:scout")
static var scout_at := 150.0    # (s) v the Crown its scout goes out from 2:30 (the Horseman rush leaves ~3:30-4:30)
static var late := ARGS.has("rampblock:late")      # (the warning only sends a grub to stand by on the gate spot; it shuts
                                                  # once the warned riders are LATE_GROW s away or seen near: measured)
static var watch_only := ARGS.has("rampblock:watch")      # (the scout posted, its warnings never shut: its own cost, measured)
const LATE_GROW := 20.0         # (s) the cocoon's head start: it grows 20 hp a second from 90
const SCOUT_LOST_MAX := 3       # scouts lost in a game: no more after this
const SCOUT_COOL := 45.0        # (s) after a scout is lost, none for this long
const SCOUT_FLEE := 5.0         # (tiles) an enemy fighter this near: it backs off toward home and comes back
const WARN_GAIN := 2.0          # (tiles) a rider out of its main that came this much nearer our ramp while seen: coming
const WARN_EXTRA := 20.0        # (s) a warning lasts the ride (its distance at the rider's pace) and this much more
const STRONG := 2.0             # its warriors at home worth this many times the riders it sees: no gate (they meet them)
const WEAK := 1.25              # ... and it shuts only while they are worth less than this many times them
const ARMY_R := 12.0            # (tiles) enemy fighters that are not riders (an army: muskets, guns) this near the ramp:
                                # it opens (its creatures can't shoot over their own turtle; a wall an army stands
                                # under helps the army)
const BACK_R := 9.0             # (tiles) its own fighters this near the shut gate, after an enemy outside, are pulled back
const KEEP_AT := 180.0          # (s) from 3:00 the turtle's food is kept while the grub waits (the Horseman rush comes ~4:30)
const EVERY := 0.2              # (s) looked at at most this often
const BOX := 46                 # (tiles) the seal test's flood stays within this of the main's hall

var ai = null                   # AIBroodNew
var game: Game = null
var spot := Vector2.INF         # the gate turtle's feet (BroodRoot.feet_at of the sealing footprint), INF: none
var cell := Vector2i(-1, -1)    # the footprint's top-left cell
var inside := Vector2i(-1, -1)  # a cell of the main's side (the ramp's top)
var foot := Vector2.INF         # the ramp's foot and top (px)
var top := Vector2.INF
var found := false              # looked for (once)
var grub: Unit = null
var turtle: Unit = null
var shut_t := -1.0              # when it last shut (-1: open)
var rider_t := -99.0            # last rider seen near the ramp
var _next := 0.0
var n := {"spot": false, "posted": 0, "shut": 0, "reshut": 0, "opened": 0, "no_food": 0, "grub_lost": 0,
	"turtle_lost": 0, "shut_s": 0.0, "first_shut": -1.0, "riders_in": 0, "riders_out": 0, "open_army": 0, "open_strong": 0,
	"strong": 0, "pulled": 0, "scout_posted": 0, "scout_lost": 0, "scout_s": 0.0, "watcher_s": 0.0, "warned": 0,
	"warn_shut": 0, "lead_n": 0, "lead_s": 0.0, "first_warn": -1.0}
var _last := -1.0
var _lost_t := -99.0
var _counted := true
var said: Array = []
var scout: Unit = null          # its own grub on watch at the enemy's ramp (null: none, or the watching grub is there)
var post := Vector2.INF         # its watch post
var _scout_lost_t := -99.0
var _scout_back_t := -1.0       # backing off since (-1: on watch)
var _track := {}                # enemy rider -> [first seen this sighting (s), its distance to our ramp then, last seen]
var _warned := {}               # enemy rider -> the clock its warning runs out
var _eta := {}                  # enemy rider -> when it should reach our ramp (from its last sighting at its pace)
var standby := false            # (late) the grub stands by on the gate spot for warned riders
var _warn_t := -1.0             # the last warning (for the lead: warning to the riders seen near)


func _init(a) -> void:
	ai = a
	game = a.game


func active() -> bool:
	return on and ai != null and game != null and ai.difficulty >= 1 and not ai.peaceful and ai.bench == null \
		and game.mission == null


func has(u: Unit) -> bool:
	return u != null and (u == grub or u == turtle)


## Is the gate shut now (its turtle rooted or in its cocoon across the ramp)?
func is_shut() -> bool:
	return turtle != null and is_instance_valid(turtle) and not turtle.dead and BroodRoot.has_fp(turtle)


## Food it keeps for the turtle while its grub waits and riders are expected (AIBroodNew._nb_morphs adds it to its keep).
func keep() -> int:
	if not active() or spot == Vector2.INF or turtle != null or grub == null:
		return 0
	if not keep_on or not (ai._riders_on() or ai.riders_about() or game.clock >= KEEP_AT):
		return 0
	return int(game.unit_price(ai.team, BroodNew.TURTLE)[0])


## Each think (AIBroodNew stage 1).
func tick(q: Unit) -> void:
	if not active() or game.over:
		return
	if game.clock < _next:
		return
	_next = game.clock + EVERY
	var dt := 0.0 if _last < 0.0 else game.clock - _last
	_last = game.clock
	if not found:
		if game.clock < 2.0:
			return
		found = true
		_find()
	if spot == Vector2.INF:
		return
	if grub != null and (not is_instance_valid(grub) or grub.dead or grub.kind != "grub"):
		if is_instance_valid(grub) and grub.dead:
			n["grub_lost"] += 1
			_lost_t = game.clock
		_unhold(grub)
		grub = null
	if turtle != null and (not is_instance_valid(turtle) or turtle.dead):
		n["turtle_lost"] += 1
		_lost_t = game.clock          # (killed: no new grub walks into whoever killed it for a while)
		_unhold(turtle)
		turtle = null
		_gate(false)
	if turtle == null:
		_adopt()
	var riders := _riders()
	if scout_on:
		_scout_tick(q, dt)
		var near_n := riders.size()
		if near_n > 0 and _warn_t >= 0.0:
			n["lead_n"] += 1          # (the lead: from the warning to the riders seen near the ramp)
			n["lead_s"] = float(n["lead_s"]) + game.clock - _warn_t
			_warn_t = -1.0
		var warned := _warn_tick()
		standby = false
		for u in warned:
			if watch_only:
				break
			if late and float(_eta.get(u, 0.0)) - game.clock > LATE_GROW:
				standby = true          # (not yet: a grub waits on the spot)
				continue
			if not riders.has(u):
				riders.append(u)
	if not riders.is_empty():
		rider_t = game.clock
	if is_shut():
		n["shut_s"] = float(n["shut_s"]) + dt
		_gate(true)
		if not _counted:
			# (the measure: riders already up on the main when it shut, and the riders it shut out)
			_counted = true
			var rin := game.region_of(inside)
			for u in riders:
				if game.region_of(game.cell_of(u.position)) == rin:
					n["riders_in"] += 1
				else:
					n["riders_out"] += 1
		var why := ""
		if riders.is_empty() and game.clock - rider_t >= CALM and _wanted_through():
			why = "no riders near for %d s and its own want through" % int(CALM)
		elif _army_near():
			why = "an enemy army at the ramp (its creatures can't fight over their own turtle)"
			n["open_army"] += 1
		elif not riders.is_empty() and _home_value() >= STRONG * ai._value_of(riders):
			why = "its warriors at home are enough for the %d riders" % riders.size()
			n["open_strong"] += 1
		if why != "" and BroodNew.rooted(turtle):
			BroodNew.uproot(turtle, false)
			shut_t = -1.0
			n["opened"] += 1
			_say("the ramp opens: " + why)
		elif why == "":
			_pull_back(q)
		return
	_gate(false)
	if turtle != null:
		# the gate turtle, uprooted, stands on its spot; riders: it roots where it stands
		if turtle.tesla_mode != "packed":
			return          # (getting up or settling)
		if _shut_wanted(riders):
			if turtle.position.distance_to(spot) < 6.0:
				turtle.cmd_deploy()
			else:
				turtle.give({"o": "nb_root", "p": spot})
			if BroodRoot.has_fp(turtle) or turtle.order == "nb_root":
				n["reshut"] += 1
				_shut_now("the gate turtle roots across the ramp again: %d riders coming" % riders.size())
		elif turtle.position.distance_to(spot) > 6.0 and turtle.order != "move":
			turtle.cmd_move(spot)
		_release_grub()
		return
	# no gate turtle yet: the grub on post
	if no_post:
		if grub != null and grub.order == "nb_morph":
			return
		if standby and not _shut_wanted(riders):
			_standby_grub()
			return
		if not (standby and grub != null):
			_release_grub()
		if ready and _post_wanted() and game.clock - _lost_t >= LOST_COOL and not _foe_near(spot, SAFE_R) \
				and not _army_near():
			var gr0 := _pick_grub()
			if gr0 != null and BroodRoot.morph_problem(game, ai.team, BroodNew.TURTLE, gr0) == "":
				grub = gr0
				ai.held.append(gr0)
				gr0.set_meta("ai_gate", true)
				gr0.give({"o": "nb_morph", "k": BroodNew.TURTLE, "p": spot})
				_shut_now("riders read: a grub grows a Mound Turtle across the ramp before they come")
			return
		if _shut_wanted(riders) and _post_wanted():
			var gr: Unit = grub if grub != null and is_instance_valid(grub) and not grub.dead else _pick_grub()      # (late: the one standing by)
			if gr != null and BroodRoot.morph_problem(game, ai.team, BroodNew.TURTLE, gr) == "":
				grub = gr
				if not ai.held.has(gr):
					ai.held.append(gr)
				gr.set_meta("ai_gate", true)
				gr.give({"o": "nb_morph", "k": BroodNew.TURTLE, "p": spot})
				if _warn_t >= 0.0:
					n["warn_shut"] += 1
				_shut_now("riders coming (%d): a grub runs to the ramp to turn into a Mound Turtle and shut it" % riders.size())
		return
	if not _post_wanted():
		_release_grub()
		return
	if grub == null:
		if game.clock - _lost_t < LOST_COOL or _foe_near(spot, SAFE_R):
			return          # (no grub walked onto a ramp the enemy holds)
		grub = _pick_grub()
		if grub == null:
			return
		ai.held.append(grub)
		grub.set_meta("ai_gate", true)
		grub.auto_work = false
		n["posted"] += 1
		_say("a grub takes its post on the ramp (riders expected)")
	if grub.order == "nb_morph":
		return
	if _shut_wanted(riders):
		var why := BroodRoot.morph_problem(game, ai.team, BroodNew.TURTLE, grub)
		if why == "":
			grub.give({"o": "nb_morph", "k": BroodNew.TURTLE, "p": spot})
			_shut_now("riders coming (%d): the grub on the ramp turns into a Mound Turtle and shuts it" % riders.size())
			return
		if game.clock - float(n.get("_nf", -99.0)) > 10.0:
			n["_nf"] = game.clock
			n["no_food"] += 1
			_say("riders coming but the grub can't shut the ramp: %s" % why)
	if grub.position.distance_to(spot) > 8.0:
		if grub.order != "move" or grub.path_goal.distance_to(spot) > 4.0:
			grub.cmd_move(spot)
	elif grub.order != "hold":
		grub.cmd_hold()


# ------------------------------------------------------------------ the scout (rampblock-scout)

## Its grub on watch at the foot of the enemy's ramp while riders are expected. The Brood's own watching grub there
## (AIBroodNew._nb_watch_scout, the owner's build) is the scout when it is on watch: no second grub then.
func _scout_tick(q: Unit, dt: float) -> void:
	if scout != null and (not is_instance_valid(scout) or scout.dead or scout.kind != "grub"):
		if is_instance_valid(scout) and scout.dead:
			n["scout_lost"] += 1
			_scout_lost_t = game.clock
			_say("its scout at the enemy's ramp was killed (%d lost)" % int(n["scout_lost"]))
		_unhold(scout)
		scout = null
	if not _scout_wanted():
		_release_scout()
		return
	if post == Vector2.INF and not _find_post(q):
		return
	var w = ai._scout
	if w != null and is_instance_valid(w) and not w.dead and w.kind == "grub" and not ai._watch_flee \
			and w.position.distance_to(post) < 14.0 * Defs.TILE:
		n["watcher_s"] = float(n["watcher_s"]) + dt
		_release_scout()          # (the watching grub is on watch there: it is the scout)
		return
	if scout == null:
		if int(n["scout_lost"]) >= SCOUT_LOST_MAX or game.clock - _scout_lost_t < SCOUT_COOL:
			return
		scout = _pick_scout()
		if scout == null:
			return
		ai.held.append(scout)
		scout.set_meta("ai_gate", true)
		scout.auto_work = false
		_scout_back_t = -1.0
		n["scout_posted"] += 1
		scout.cmd_move(post)
		_say("a grub goes to watch the foot of the enemy's ramp for riders")
		return
	n["scout_s"] = float(n["scout_s"]) + dt
	var home: Vector2 = ai._qp(q)
	var threat := _foe_near(scout.position, SCOUT_FLEE)
	if threat:
		if _scout_back_t < 0.0 or scout.order != "move":
			_scout_back_t = game.clock
			scout.cmd_move(scout.position + (home - scout.position).normalized() * 9.0 * Defs.TILE)
		return
	if _scout_back_t >= 0.0:
		if game.clock - _scout_back_t < 6.0 and scout.order == "move":
			return          # (backing off: a moment longer, then back to its post)
		_scout_back_t = -1.0
	if scout.position.distance_to(post) > 1.5 * Defs.TILE:
		if scout.order != "move" or scout.path_goal.distance_to(post) > 2.0 * Defs.TILE:
			scout.cmd_move(post)
	elif scout.order != "hold":
		scout.cmd_hold()


## Riders expected: v the Crown from SCOUT_AT, or riders read or seen (any foe). Not once the enemy's main is gone.
func _scout_wanted() -> bool:
	if ai._riders_on() or ai.riders_about() or int(ai.riders_n) > 0:
		return true
	var foe: int = ai._foe()
	return foe >= 0 and game.faction_of(foe) == "crown" and game.clock >= scout_at


## The watch post: by the road the riders take from the foot of the enemy's ramp toward our ramp (the walk path, about
## POST_OUT tiles along it), a little to the side of it (a grub sees 6 tiles: they pass within its sight, not over it).
const POST_OUT := 9.0
const POST_SIDE := 2.5


func _find_post(q: Unit) -> bool:
	var foe: int = ai._foe()
	if foe < 0:
		return false
	if ai._foot == Vector2.INF:
		ai._find_foe_foot(foe, q)
	if ai._foot == Vector2.INF:
		return false
	var f: Vector2 = ai._foot
	var aim: Vector2 = foot if foot != Vector2.INF else ai._qp(q)
	var at := f
	var dir: Vector2 = ai._foot_dir
	var path := game.find_path(f, aim)
	var walked := 0.0
	var prev := f
	for p in path:
		walked += prev.distance_to(p)
		if walked >= POST_OUT * Defs.TILE:
			dir = (p - prev).normalized()
			at = prev + dir * (POST_OUT * Defs.TILE - (walked - prev.distance_to(p)))
			break
		prev = p
		at = p
	if dir == Vector2.ZERO:
		dir = (aim - f).normalized()
	var side := dir.orthogonal()
	var hall := (Vector2(game.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE
	if side.dot(hall - at) > 0.0:
		side = -side          # (the side away from the enemy's main)
	for k in [POST_SIDE, POST_SIDE * 0.5, 0.0, -POST_SIDE * 0.5, -POST_SIDE]:
		var p: Vector2 = at + side * float(k) * Defs.TILE
		var cc := game.cell_of(p)
		if game.in_map(cc) and game._walkable(cc):
			post = p
			_say("its scout's post: by the road from the foot of the enemy's ramp, at %s" % str(cc))
			return true
	return false


func _pick_scout() -> Unit:
	var best: Unit = null
	var bd := INF
	for u in game.ai_units(ai.team):
		if u.team != ai.team or u.dead or u.kind != "grub" or u.carrying != 0 or u.cocoon > 0.0 or u.order == "nb_morph" \
				or u == ai._scout or ai.held.has(u) or u.has_meta("ai_scout") or u.has_meta("ai_gate"):
			continue
		var d: float = u.position.distance_squared_to(post)
		if d < bd:
			bd = d
			best = u
	return best


func _release_scout() -> void:
	if scout == null:
		return
	_unhold(scout)
	if is_instance_valid(scout) and not scout.dead:
		scout.auto_work = true
		scout.cmd_stop()
		ai.idle_worker_job(scout)
	scout = null


## Riders seen (by anything of its own) out of the enemy's main and coming nearer our ramp: warned for the ride and
## WARN_EXTRA s. Returns the riders it is warned of now (alive; seen or not since).
func _warn_tick() -> Array:
	var foe: int = ai._foe()
	var fst := Vector2.INF
	var main_r := 22.0 * Defs.TILE
	if foe >= 0:
		fst = (Vector2(game.starts[foe]) + Vector2(2.5, 2.0)) * Defs.TILE
		if ai._foot != Vector2.INF:
			main_r = minf(main_r, ai._foot.distance_to(fst) + 1.0 * Defs.TILE)
	var aim: Vector2 = foot if foot != Vector2.INF else spot
	for u in game.ai_units(ai.team):
		if u.dead or u.off_field or not game.hostile(u.team, ai.team) or not AIBroodNew.is_rider(u):
			continue
		if not game.is_visible_to(ai.team, u.position):
			continue
		var d: float = u.position.distance_to(aim)
		var tr = _track.get(u)
		if tr == null or game.clock - float(tr[2]) > 5.0:
			_track[u] = [game.clock, d, game.clock]
			continue
		tr[2] = game.clock
		if fst != Vector2.INF and u.position.distance_to(fst) <= main_r:
			tr[0] = game.clock          # (still in its own main: no warning yet)
			tr[1] = d
			continue
		if d <= float(tr[1]) - WARN_GAIN * Defs.TILE:
			var speed := maxf(40.0, float(u.d.get("speed", 112)))
			var until := game.clock + d / speed + WARN_EXTRA
			if not _warned.has(u) or float(_warned[u]) < game.clock:
				n["warned"] += 1
				if _warn_t < 0.0:
					_warn_t = game.clock
				if float(n["first_warn"]) < 0.0:
					n["first_warn"] = snappedf(game.clock, 0.1)
				if game.clock - float(n.get("_ws", -99.0)) > 20.0:
					n["_ws"] = game.clock
					_say("WARNED: riders out of the enemy's main, coming (%d tiles from the ramp)" % int(d / Defs.TILE))
			_warned[u] = until
		if _warned.has(u):
			_eta[u] = game.clock + d / maxf(40.0, float(u.d.get("speed", 112)))
	var out: Array = []
	for u in _warned.keys():
		if not is_instance_valid(u) or u.dead or float(_warned[u]) < game.clock:
			_warned.erase(u)
			_track.erase(u)
			_eta.erase(u)
			continue
		out.append(u)
	for u in _track.keys():
		if not is_instance_valid(u) or u.dead:
			_track.erase(u)
	return out


func _shut_now(msg: String) -> void:
	shut_t = game.clock
	n["shut"] += 1
	_counted = false
	if float(n["first_shut"]) < 0.0:
		n["first_shut"] = snappedf(game.clock, 0.1)
	_say(msg)


## Riders coming, its warriors at home too few for them, and no enemy army at the ramp: shut.
func _shut_wanted(riders: Array) -> bool:
	if riders.is_empty() or _army_near():
		return false
	if _home_value() >= WEAK * ai._value_of(riders):
		if game.clock - float(n.get("_st", -99.0)) > 20.0:
			n["_st"] = game.clock
			n["strong"] += 1
		return false
	return true


## Its warriors at home (within 25 tiles of the Mother, not out on a wave).
func _home_value() -> float:
	var q := BroodNew.queen(game, ai.team)
	if q == null:
		return 0.0
	var qp: Vector2 = ai._qp(q)
	var v := 0.0
	for u in ai._nb_army_units():
		if u.kind != "hatchlings" and not ai.in_wave(u) and u.position.distance_to(qp) < 25.0 * Defs.TILE:
			v += float(Game.unit_value(u))
	return v


## Enemy fighters that are not riders seen near the ramp: an army.
func _army_near() -> bool:
	for p in [foot, top]:
		for u in game.ai_units_near(ai.team, p, ARMY_R * Defs.TILE):
			if not u.dead and not u.off_field and game.hostile(u.team, ai.team) and u.has_attack() and not u.is_worker() \
					and not AIBroodNew.is_rider(u) and not u.is_air() and game.is_visible_to(ai.team, u.position):
				return true
	return false


## While shut: its own fighters by the gate going for an enemy it can't reach (outside) come back toward the Mother
## (they would stand at their own turtle and be shot or cut down from below).
func _pull_back(q: Unit) -> void:
	var rin := game.region_of(inside)
	if rin < 0:
		return
	var home: Vector2 = ai._qp(q)
	for u in game.ai_units_near(ai.team, top, BACK_R * Defs.TILE):
		if u.team != ai.team or u.dead or u.is_air() or u.is_worker() or u._k_nb or not u.has_attack():
			continue
		var tg = u.target if u.target != null else u.order_target
		if tg == null or not (tg is Unit) or not is_instance_valid(tg) or (tg as Unit).dead:
			continue
		if game.region_of(game.cell_of((tg as Unit).position)) == rin:
			continue
		u.cmd_move(home)
		n["pulled"] += 1


func _foe_near(p: Vector2, tiles: float) -> bool:
	for u in game.ai_units_near(ai.team, p, tiles * Defs.TILE):
		if not u.dead and not u.off_field and game.hostile(u.team, ai.team) and u.has_attack() and not u.is_worker() \
				and game.is_visible_to(ai.team, u.position):
			return true
	return false


## The riders it sees near the ramp (its foot or its top).
func _riders() -> Array:
	var out: Array = []
	var seen := {}
	for p in [foot, top]:
		for u in game.ai_units_near(ai.team, p, SEE_R * Defs.TILE):
			if seen.has(u) or u.dead or u.off_field or not game.hostile(u.team, ai.team) or not AIBroodNew.is_rider(u):
				continue
			if not game.is_visible_to(ai.team, u.position):
				continue
			seen[u] = true
			out.append(u)
	return out


## Against a side with riders: the Crown from grub_at, anyone once riders have been seen or read.
func _post_wanted() -> bool:
	if ai._riders_on() or ai.riders_about() or int(ai.riders_n) > 0:
		return true
	var foe: int = ai._foe()
	return foe >= 0 and game.faction_of(foe) == "crown" and game.clock >= grub_at


## One of its own wants through the shut gate: a walker inside with its goal outside, one outside with its goal inside,
## or a wave out or going.
func _wanted_through() -> bool:
	if ai._attacking:
		return true
	var rin := game.region_of(inside)
	if rin < 0:
		return false
	for u in game.ai_units(ai.team):
		if u.team != ai.team or u.dead or u.is_air() or u._k_still or u.off_field or u == turtle or BroodRoot.has_fp(u):
			continue
		if not (u.order in ["move", "amove", "gather", "nb_root", "nb_morph", "attack", "return"]):
			continue
		var goal: Vector2 = u.order_point if u.order in ["nb_root", "nb_morph"] else u.path_goal
		if goal == Vector2.INF:
			continue
		var a := game.region_of(game.cell_of(u.position)) == rin
		var b := game.region_of(game.cell_of(goal)) == rin
		if a != b:
			return true
	return false


func _pick_grub() -> Unit:
	var best: Unit = null
	var bd := INF
	for u in game.ai_units(ai.team):
		if u.team != ai.team or u.dead or u.kind != "grub" or u.carrying != 0 or u.cocoon > 0.0 or u.order == "nb_morph" \
				or u == ai._scout or ai.held.has(u) or u.has_meta("ai_scout"):
			continue
		if game.region_of(game.cell_of(u.position)) != game.region_of(game.cell_of(top)):
			continue          # (one in the main: not one out at the natural, which would walk in past the riders)
		var d: float = u.position.distance_squared_to(spot)
		if d < bd:
			bd = d
			best = u
	return best


## (late) a grub from the main waits on the gate spot while warned riders are on the road.
func _standby_grub() -> void:
	if grub == null:
		if game.clock - _lost_t < LOST_COOL:
			return
		grub = _pick_grub()
		if grub == null:
			return
		ai.held.append(grub)
		grub.set_meta("ai_gate", true)
		grub.auto_work = false
		n["standby"] = int(n.get("standby", 0)) + 1
		_say("riders on the road: a grub stands by on the ramp")
	if grub.position.distance_to(spot) > 8.0:
		if grub.order != "move" or grub.path_goal.distance_to(spot) > 4.0:
			grub.cmd_move(spot)
	elif grub.order != "hold":
		grub.cmd_hold()


func _release_grub() -> void:
	if grub == null:
		return
	_unhold(grub)
	if is_instance_valid(grub) and not grub.dead:
		grub.auto_work = true
		if grub.order == "hold" or grub.order == "move":
			grub.cmd_stop()
			ai.idle_worker_job(grub)
	grub = null


func _unhold(u) -> void:
	if u != null:
		ai.held.erase(u)
		if is_instance_valid(u):
			(u as Unit).remove_meta("ai_gate")


## The turtle on the spot (the cocoon its grub turned into, or a turtle already rooted there) becomes the gate turtle.
func _adopt() -> void:
	for u in game.ai_units_near(ai.team, spot, 2.0 * Defs.TILE):
		if u.team == ai.team and not u.dead and u.kind == BroodNew.TURTLE and BroodRoot.has_fp(u) \
				and BroodRoot.cell_for(BroodNew.TURTLE, u.position) == cell:
			turtle = u
			if not ai.held.has(u):
				ai.held.append(u)
			u.set_meta("ai_gate", true)
			if grub != null and (not is_instance_valid(grub) or grub.dead or grub.order != "nb_morph"):
				_unhold(grub)
				grub = null
			return


## The gate registered with BroodLayout while it is shut (the main it shuts is no pocket).
func _gate(shut: bool) -> void:
	if shut and is_shut():
		BroodLayout.set_gate(game, ai.team, turtle, inside)
	else:
		BroodLayout.set_gate(game, ai.team, null, inside)


func _say(s: String) -> void:
	said.append([snappedf(game.clock, 0.1), s])
	ai.say("RAMP BLOCK: " + s)


func report() -> Dictionary:
	var r := {}
	for k in n:
		if not String(k).begins_with("_"):
			r[k] = n[k]
	r["shut_s"] = snappedf(float(n["shut_s"]), 0.1)
	r["scout_s"] = snappedf(float(n["scout_s"]), 0.1)
	r["watcher_s"] = snappedf(float(n["watcher_s"]), 0.1)
	r["lead_s"] = snappedf(float(n["lead_s"]), 0.1)
	r["cell"] = [cell.x, cell.y]
	r["said"] = said.slice(0, 40)
	return r


# ------------------------------------------------------------------ the spot

## The one footprint of a Mound Turtle that shuts the main's ramp, found once a game (static_spot).
func _find() -> void:
	var s := static_spot(game, ai.team)
	if s.is_empty():
		_say("no ramp block on this map: its main's ramp can't be shut by one turtle")
		return
	cell = s["cell"]
	spot = s["feet"]
	inside = s["inside"]
	foot = s["foot"]
	top = s["top"]
	n["spot"] = true
	_say("the gate spot: cell %s (%d ramp cells under it)" % [str(cell), int(s["on_ramp"])])


## {"cell", "feet", "inside", "foot", "top", "on_ramp"} for side t, or {} when no single Mound Turtle footprint shuts its
## main from the rest of the map (a legal footprint, on the main's ramp, that leaves the main's ground without a way to
## the ramp's foot within BOX tiles of the hall).
static func static_spot(g: Game, t: int) -> Dictionary:
	var r := CrownSites.ramp_of(g, t)
	if r.is_empty():
		return {}
	var feet: Array = r["feet"]
	var top_c := Vector2i(floori((r["top"] as Vector2).x), floori((r["top"] as Vector2).y))
	# the ramp's cells: those joined to the cells above its feet
	var ramp := {}
	var q: Array = []
	for f in feet:
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c: Vector2i = f + dd
			if g.in_map(c) and g.ramp[g.idx(c)] == 1 and not ramp.has(c):
				ramp[c] = true
				q.append(c)
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = c + dd
			if g.in_map(m) and g.ramp[g.idx(m)] == 1 and not ramp.has(m):
				ramp[m] = true
				q.append(m)
	if ramp.is_empty() or ramp.size() > 40:
		return {}
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-9999, -9999)
	var mid := Vector2.ZERO
	for c in ramp:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		mid += Vector2(c) + Vector2(0.5, 0.5)
	mid /= ramp.size()
	var hall: Vector2i = g.starts[t] + Vector2i(2, 2)
	var best := {}
	var bs := -INF
	var sz: Vector2i = BroodRoot.fp(BroodNew.TURTLE)[0]
	for y in range(lo.y - sz.y + 1, hi.y + 1):
		for x in range(lo.x - sz.x + 1, hi.x + 1):
			var c := Vector2i(x, y)
			var on := 0
			var ok := true
			var cells := {}
			for yy in sz.y:
				for xx in sz.x:
					var cc := c + Vector2i(xx, yy)
					if not g.in_map(cc) or g.cliff[g.idx(cc)] != 0 or g.solid[g.idx(cc)] != 0:
						ok = false
						break
					cells[cc] = true
					if ramp.has(cc):
						on += 1
				if not ok:
					break
			if not ok or on == 0:
				continue
			var fp := BroodRoot.feet_at(BroodNew.TURTLE, c)
			if BroodRoot.cell_for(BroodNew.TURTLE, BroodRoot.snap(BroodNew.TURTLE, fp)) != c:
				continue
			if BroodRoot.place_problem(g, t, BroodNew.TURTLE, fp, null, false) != "":
				continue
			# the inside: the ramp's top if free, else a free plateau cell next to the footprint on the hall's side
			var ins := top_c
			if cells.has(ins) or not g._walkable(ins):
				ins = Vector2i(-1, -1)
				for cc in cells:
					for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var m: Vector2i = cc + dd
						if not cells.has(m) and g._walkable(m) and g.ramp[g.idx(m)] == 0 and int(g.height[g.idx(m)]) == int(g.height[g.idx(top_c)]):
							ins = m
				if ins.x < 0:
					continue
			if not _seals(g, ins, feet, cells, hall):
				continue
			var s := float(on) * 10.0 - (Vector2(c) + Vector2(sz) * 0.5).distance_to(mid)
			if s > bs:
				bs = s
				best = {"cell": c, "feet": fp, "inside": ins, "on_ramp": on,
					"foot": (r["foot"] as Vector2) * Defs.TILE, "top": (r["top"] as Vector2) * Defs.TILE}
	return best


## Shut: from `from` (inside), over walkable ground less the footprint's cells, no foot cell is reached and the flood
## never gets BOX tiles from the hall (a second way down).
static func _seals(g: Game, from: Vector2i, feet: Array, cells: Dictionary, hall: Vector2i) -> bool:
	var goal := {}
	for f in feet:
		goal[f] = true
	var seen := {from: true}
	var q: Array = [from]
	var head := 0
	var n_in := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		n_in += 1
		if goal.has(c):
			return false
		if absi(c.x - hall.x) > BOX or absi(c.y - hall.y) > BOX:
			return false
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = c + dd
			if seen.has(m) or cells.has(m) or not g.in_map(m):
				continue
			seen[m] = true
			var i := g.idx(m)
			# (any ground a walker crosses: free, or a building or rooted creature standing there now, which may leave)
			if g.cliff[i] != 0 or g.solid[i] == 1:
				continue
			q.append(m)
	return n_in > 60
