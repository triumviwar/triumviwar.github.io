extends SceneTree
const SimSave = preload("res://tools/sim_save_hook.gd")
const Pilot = preload("res://scripts/campaign/pilots/a03b_smugglers.gd")
var pilot = Pilot.new()      # (campaign-watch: the play is the game's own pilot, docs/campaign_watch.md)
## Plays Act 1's "The Smugglers' River" (docs/campaign_a03b_smugglers_build.md) from either side with a simple bot and prints, every
## 30 seconds, how it goes: the part, the marks taken, the party left (and down), the nest's hunters, the Sire, the
## clocks. A balance check: the party's player who plays it wins on NORMAL in a sensible time; the nest's player who
## plays it kills Valadares or breaks the party; a player who does nothing loses (the party, at dawn) or lets the
## party get down (the nest).
## (a03b_smugglers: made from tools/sim_campaign_a03.gd; also prints the sentries asleep and the alarms.)
##   godot --headless --fixed-fps 30 --script res://tools/sim_campaign_a03b.gd -- [active] [side=party|nest]
##        [saved=few|some|many] [eggs=left|taken] [turtle=early|late] [rival=standing|driven] [teles=told|quiet]
##        [diff=easy|normal|hard] [map=drawn|withheld] [route=chimney|ledge] [until=<seconds>] [none]
## The prologue's flags are written into the progress file for the run (and the player's own progress put back after).
var main: Node
var active := false
var side := "party"
var diff := "normal"
var b01 := {"teles": "quiet", "clutch": "saved", "eggs": "left", "saved": "some", "pieter": "lost", "turtle": "late", "rival": "standing"}
var no_flags := false
var _saved_progress := ""
var _wait := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "active":
			active = true
		elif a == "none":
			no_flags = true
		elif a.begins_with("until="):
			pilot.until = float(a.substr(6))
		elif a.begins_with("side="):
			side = a.substr(5)
		elif a.begins_with("diff="):
			diff = a.substr(5)
		elif a.begins_with("map="):
			pilot.answer = a.substr(4)
		elif a.begins_with("route="):
			pilot.route = a.substr(6)
		elif a.contains("="):
			var kv := a.split("=")
			if b01.has(kv[0]):
				b01[kv[0]] = kv[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	var f := FileAccess.open(Campaign.PROGRESS, FileAccess.READ)
	if f:
		_saved_progress = f.get_as_text()
	var p := {"reached": ["a03b_smugglers"], "done": {"p01_leaf": {"won_by": "crown"}}, "difficulty": diff}
	if not no_flags:
		p["done"]["b01_specimen"] = {"won_by": "sire", "side": "sire", "flags": b01}
	Campaign.save_progress(p)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	main.start(Campaign.make_cfg("a03b_smugglers", "solo", "p1", false, side))
	await process_frame
	await process_frame
	paused = false
	var g: Game = main.game
	var r: MissionRun = g.mission
	var next := 0.0
	var think := 1.0
	var pt := r.team_index("party")
	var nt := r.team_index("nest")
	print("SIM side=%s diff=%s b01=%s active=%s map=%s route=%s human=%d" % [side, diff, "none" if no_flags else str(b01), active, pilot.answer, pilot.route, g.human])
	while g.clock < pilot.until and not g.over:
		await physics_frame
		if SimSave.due(g):
			g = await SimSave.reload(self, main)      # (save_at=: player-comforts)
			r = g.mission
		if active and g.clock >= think:
			think = g.clock + 0.75
			pilot.think(g, r)      # (campaign-watch: the pilot's one look)
		if g.clock >= next:
			next += 30.0
			var part := "1" if not r.fired.has("on_top") else ("2" if not r.fired.has("part3") else "3")
			var sen := r.tagged("sentry_w").filter(func(u): return u.has_meta("mission_asleep")).size() + r.tagged("sentry_e").filter(func(u): return u.has_meta("mission_asleep")).size()
			var v: Array = r.tagged("valadares")
			var sire: Array = r.tagged("sire")
			print("SIM t=%4d sentries_asleep=%d part=%s marks=%d party=%d down=%d nest_hunters=%d patrols=%d red=%d sire=%s valadares=%s hp=%d asleep=%s dawn=%s boat=%s" % [
				g.clock, sen, part, int(r.counters.get("marks", 0)), pilot._people(g, pt).size(), int(r.counters.get("down", 0)),
				pilot._hunters(g, nt).size(), r.count({"team": "patrol"}), r.count({"team": "rival"}),
				str(g.cell_of(sire[0].position)) if not sire.is_empty() else "-",
				str(g.cell_of(v[0].position)) if not v.is_empty() else "DEAD", int(v[0].hp) if not v.is_empty() else 0,
				r.cond({"asleep": "nest"}), pilot._left(g, r, "dawn"), pilot._left(g, r, "boat")])
	print("SIM end t=%d over=%s winner=%s flags=%s counters=%s objectives=%s" % [g.clock, g.over, r.winner_side, r.flags, r.counters, r.obj])
	if _saved_progress != "":
		var f := FileAccess.open(Campaign.PROGRESS, FileAccess.WRITE)
		f.store_string(_saved_progress)
	quit()

