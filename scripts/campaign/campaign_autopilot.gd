class_name CampaignAutopilot
extends Node
## THE COMPUTER PLAYS A MISSION'S SIDE (campaign-watch, docs/campaign_watch.md). One of these sits on the Game for each
## side the computer plays: this machine's side (WATCH on the briefing; LET THE COMPUTER PLAY / TAKE CONTROL in the match
## menu) or a COMPUTER seat in an online campaign room (the host runs it).
##   the mission's pilot (CampaignPilot, scripts/campaign/pilots/<mission>.gd) gives the orders: its fighting and the
##   mission's own jobs, the same play its balance sim wins with; a mission with no pilot: the side's teams get the
##   ordinary skirmish computer (Hard), which fights but may not do the mission's tasks.
## While it plays this machine's side, Game.autopilot is on (your clicks order nothing), the camera follows the side
## (the spectator's director, L frees it) and a strip at the top says so, with TAKE CONTROL.

const AI_LEVEL := 2                 # (no pilot: the skirmish computer's level, Hard)

var game: Game
var run: MissionRun
var side := ""                      # the side it plays
var mine := true                    # this machine's own side (else a computer seat)
var on := false
var pilot: CampaignPilot = null
var _ais: Array = []
var _strip: CanvasLayer = null


## The autopilot of a side on this game (made the first time).
static func of(g: Game, sd := "") -> CampaignAutopilot:
	if g == null or g.mission == null:
		return null
	var mine_side := sd == "" or sd == g.mission.my_side()
	var s := g.mission.my_side() if sd == "" else sd
	var nm := "Autopilot_" + s
	var n := g.get_node_or_null(nm)
	if n is CampaignAutopilot:
		return n
	var a := CampaignAutopilot.new()
	a.name = nm
	a.game = g
	a.run = g.mission
	a.side = s
	a.mine = mine_side
	a.process_mode = Node.PROCESS_MODE_PAUSABLE
	g.add_child(a)
	return a


## Is the computer playing this machine's side now?
static func playing(g: Game) -> bool:
	return g != null and g.mission != null and g.mission.autopilot


## Hand this machine's side to the computer (true) or take it back (false).
static func set_mine(g: Game, v: bool) -> void:
	var a := of(g)
	if a:
		a.set_on(v)


func set_on(v: bool) -> void:
	if v == on:
		return
	on = v
	if v:
		pilot = CampaignPilot.for_mission(run.id)
		if pilot and not pilot.plays(run.data, side):
			pilot = null          # (its pilot doesn't know this side: the skirmish computer instead)
		if pilot:
			pilot.pside = side
			if "side" in pilot:
				pilot.set("side", side)      # (a pilot that kept the sim's own `side`: d06)
		else:
			_add_ais()
	else:
		pilot = null
		_drop_ais()
	if mine:
		run.autopilot = v
		game.autopilot = v
		if game.controls and game.controls.has_method("cancel_mode"):
			game.controls.cancel_mode()
		_camera(v)
		_show_strip(v)
		if game.mlog:
			game.mlog.add("(mission) the computer %s" % ("takes the player's side" if v else "gives the side back"))


## The teams of the side it plays that a person (or this seat) would command.
func teams() -> Array:
	var out: Array = []
	for t in game.n_players():
		if run.side_of_team(t) != side:
			continue
		if mine and t == game.human:
			out.append(t)
		elif not mine and run.player_teams.has(t):
			out.append(t)
	return out


func _add_ais() -> void:
	for t in teams():
		var f := game.faction_of(t)
		var ai: AI = AIBroodNew.new() if f == "brood" else (AIClockwork.new() if f == "clockwork" else (AICrown.new() if f == "crown" else AI.new()))
		ai.game = game
		ai.team = t
		ai.difficulty = AI_LEVEL
		ai.strategy = "balanced"
		game.add_child(ai)
		game.ais.append(ai)
		_ais.append(ai)


func _drop_ais() -> void:
	for ai in _ais:
		game.ais.erase(ai)
		if is_instance_valid(ai):
			ai.queue_free()
	_ais.clear()


func _physics_process(delta: float) -> void:
	if not on or game == null or game.over or run == null or get_tree().paused:
		return
	if mine:
		run.pilot_secs += delta
	if pilot:
		pilot.step(game, run)


# ------------------------------------------------------------------ what the person sees while it plays

## The camera: the spectator's director locked on this side (L frees it, L again locks it); taken back: a free camera.
func _camera(v: bool) -> void:
	if v:
		if game.spectator == null:
			var sp := Spectator.new()
			sp.game = game
			sp.name = "WatchCamera"
			game.spectator = sp
			game.add_child(sp)
		game.spectator.set_view(true, false, game.human, true)
	elif game.spectator and not game.demo:
		var sp: Node = game.spectator
		game.spectator = null
		sp.queue_free()


func _show_strip(v: bool) -> void:
	if not v:
		if _strip:
			_strip.queue_free()
			_strip = null
		return
	if _strip or DisplayServer.get_name() == "headless":
		return
	_strip = CanvasLayer.new()
	_strip.layer = 11
	_strip.name = "WatchStrip"
	add_child(_strip)
	var box := HBoxContainer.new()
	box.name = "Box"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.position.y = 46
	box.theme = UiStyle.theme()
	box.process_mode = Node.PROCESS_MODE_ALWAYS
	_strip.add_child(box)
	var lab := UiStyle.text(Loc.t("THE COMPUTER IS PLAYING YOUR SIDE  ·  L: free the camera") + ("" if pilot else "  ·  " + Loc.t("The computer may not finish this mission's tasks.")), 16, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_CENTER, true)
	lab.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(lab)
	var b := Button.new()
	b.text = Loc.t("TAKE CONTROL")
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.name = "TakeControl"
	b.custom_minimum_size = Vector2(170, 40)
	b.pressed.connect(func() -> void: set_on(false))
	box.add_child(b)
	box.reset_size()
	box.position.x = -box.size.x / 2.0
