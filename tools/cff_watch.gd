extends RefCounted
## CROWN FIELD FIXES, the measure (job crown-field-fixes, docs/crown_field_fixes.md). A measuring tool only:
## tools/qa_match.gd calls tick() once a second and puts report() into result.json "cff". It changes no rule.
##  FROZEN: every Crown firearm man (Musketeer, Guardsman, Dragoon, Officer, Cuirassier) standing in a weapon pose (aim,
##    fire, reload, melee) without a shot or a blow for FROZEN_S s and without moving: a "frozen" run, kept with his state
##    (order, phase, cooldown, mode, powder, target).
##  GUNS LOST: every Crown Field Cannon and Mortar that dies, with where it died (on a ramp cell, within GATE_R of one of
##    its own gates or palisades, outside them toward the enemy) and what it was doing (order, limbered or set, in the
##    push or at home, the hold's mode).

const POSE := ["aim", "aimup", "fire", "fireup", "reload", "melee"]
const FIREARMS := ["musketeer", "dragoon", "dismounted", "cuirassier"]
const GUNS := ["cannon", "mortar"]
const FROZEN_S := 12.0
const GATE_R := 4.0             # (tiles)

var g: Game
var n := 2
var _pose := {}                 # unit id -> [since, pos]
var _open := {}                 # unit id -> true: a run already kept
var frozen: Array = []
var frozen_s := {}              # team -> man-seconds frozen (past FROZEN_S)
var _guns := {}                 # unit id -> last state
var guns_lost: Array = []


func _init(game: Game, _tree, players: int) -> void:
	g = game
	n = players
	for tm in n:
		frozen_s[tm] = 0.0


func _crown(tm: int) -> bool:
	return tm >= 0 and tm < n and String(g.factions[tm]) == "crown"


func tick() -> void:
	var seen := {}
	for u in g.units:
		if u.dead or not _crown(u.team) or u.off_field:
			continue
		var id: int = u.get_instance_id()
		if FIREARMS.has(u.kind):
			_frozen_look(u, id)
		elif GUNS.has(u.kind):
			seen[id] = true
			_guns[id] = _gun_state(u)
	for id in _guns.keys():
		if not seen.has(id):
			guns_lost.append(_guns[id])
			_guns.erase(id)


func _frozen_look(u: Unit, id: int) -> void:
	var an: String = u._anim_name()
	if not POSE.has(an):
		_pose.erase(id)
		_open.erase(id)
		return
	var p: Array = _pose.get(id, [])
	var last_act: float = u.fired_t
	if p.is_empty() or (p[1] as Vector2).distance_to(u.position) > 6.0 or last_act > float(p[0]):
		_pose[id] = [g.clock, u.position]
		_open.erase(id)
		return
	var dur: float = g.clock - float(p[0])
	if dur < FROZEN_S:
		return
	frozen_s[u.team] = float(frozen_s[u.team]) + 1.0
	if _open.has(id):
		return
	_open[id] = true
	var t = u.target
	var tv: bool = t != null and is_instance_valid(t) and not t.dead
	frozen.append({"t": int(g.clock), "team": u.team, "kind": u.kind, "anim": an, "phase": u.phase,
		"phase_t": snappedf(u.phase_t, 0.01), "cd": snappedf(u.cooldown, 0.01), "mode": u.mode, "powder": snappedf(u.powder, 0.1),
		"order": u.order, "hold_fire": u.hold_fire, "stun": snappedf(u.stun_t, 0.01), "held": snappedf(u.held_t, 0.01),
		"target": (String(t.kind) + ("@%d" % int(t.edge_distance(u.position)))) if tv else ("freed" if t != null else ""),
		"tteam": t.team if tv else -9, "cell": g.cell_of(u.position)})


func _gun_state(u: Unit) -> Dictionary:
	var c: Vector2i = g.cell_of(u.position)
	var i: int = g.idx(c)
	var ai = null
	for a in g.ais:
		if a.team == u.team:
			ai = a
	var wall := INF
	var gate := INF
	var ramp_gate := INF
	for b in g.buildings:
		if b.team != u.team or b.dead:
			continue
		if b.kind == "gate" or b.kind == "palisade":
			var dd: float = b.edge_distance(u.position) / float(Defs.TILE)
			wall = minf(wall, dd)
			if b.kind == "gate":
				gate = minf(gate, dd)
	var foes := 0
	for o in g.units_near(u.position, 120.0):
		if not o.dead and g.hostile(o.team, u.team) and not o.is_worker() and o.has_attack():
			foes += 1
	var in_push := false
	var push := ""
	if ai != null and ai.get("siege") != null and ai.siege != null:
		in_push = ai.siege.men.has(u)
		push = ai.siege.state
	var main_lvl := -1
	if g.starts.size() > u.team:
		main_lvl = g.level_of((Vector2(g.starts[u.team]) + Vector2(2.5, 2.0)) * float(Defs.TILE))
	return {"t": int(g.clock), "team": u.team, "kind": u.kind, "cell": c, "ramp": g.ramp[i] != 0,
		"lvl": g.level_of(u.position), "main_lvl": main_lvl, "wall_d": snappedf(wall, 0.1), "gate_d": snappedf(gate, 0.1),
		"order": u.order, "mode": u.tesla_mode, "foes": foes, "in_push": in_push, "push": push,
		"wave": ai != null and ai._wave_set.has(u), "attacking": ai != null and ai._attacking,
		"hold": (ai.ch.gate_live() if ai != null and ai.get("ch") != null else false),
		"cff": String(u.get_meta("cff_note", ""))}


func report() -> Dictionary:
	return {"frozen": frozen, "frozen_s": frozen_s, "guns_lost": guns_lost}
