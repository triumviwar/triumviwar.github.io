extends SceneTree
## THE AUDIO STUDY'S MIX (job audio-study, docs/audio_study.md; Settings > SOUND > AUDIO MIX):
##   godot --headless --fixed-fps 30 --script res://tools/test_audio_mix.gd
## Checks the switch both ways: the master bus's limiter, the levels of the voice files the table lacked (SoundMix.ADDED),
## the softened sounds and their old files (assets/audio_orig/), the announcer's waiting line, a far fight sound that no
## longer takes one of the instant's places, the fight hushed under a campaign line and under a voice.

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	Settings.load_all()
	var sfx := Sfx.new()
	root.add_child(sfx)
	_run.call_deferred(sfx)


func _limiter() -> bool:
	var bus := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i).resource_name == Sfx.LIMITER:
			return true
	return false


func _last_trace(name: String) -> Array:
	for i in range(Sfx.trace.size() - 1, -1, -1):
		if Sfx.trace[i][1] == name:
			return Sfx.trace[i]
	return []


func _run(sfx: Sfx) -> void:
	Sfx.trace_on = true
	Sfx.test_clock = 200000
	# 1. the switch and the limiter
	Settings.audio_mix = 1
	Sfx.apply_mix()
	check(Sfx.new_mix() and _limiter(), "AUDIO MIX on: the master bus has the limiter")
	Settings.audio_mix = 0
	Sfx.apply_mix()
	check(not Sfx.new_mix() and not _limiter(), "AUDIO MIX off: no limiter (the old mix)")
	# 2. a voice file the old table lacked
	var added := "res://assets/voice/dragoon/select_1.ogg"
	check(SoundMix.ADDED.has(added) and not SoundMix.GAIN.has(added), "the Dragoon's voice is in ADDED, not in GAIN")
	var st: AudioStream = load(added)
	check(is_equal_approx(Sfx.gain(st), 0.0), "old mix: the Dragoon's voice plays unlevelled (0 dB), as before")
	Settings.audio_mix = 1
	Sfx.apply_mix()
	check(is_equal_approx(Sfx.gain(st), float(SoundMix.ADDED[added])), "new mix: the Dragoon's voice gets its level (%.1f dB)" % float(SoundMix.ADDED[added]))
	var bro: AudioStream = load("res://assets/voice/announcer/brood/under_attack.ogg")
	var g_new := Sfx.gain(bro)
	Settings.audio_mix = 0
	var g_old := Sfx.gain(bro)
	Settings.audio_mix = 1
	check(is_equal_approx(g_new - g_old, -4.0), "new mix: the Brood's announcer 4 dB lower, like the other two (%.1f -> %.1f)" % [g_old, g_new])
	# 3. a softened sound and its old file
	var soft: Array = sfx._find("select/escapement")
	check(not soft.is_empty() and not (soft[0] as AudioStream).resource_path.begins_with(Sfx.ORIG), "new mix: the softened Escapement pick")
	Settings.audio_mix = 0
	Sfx.apply_mix()
	var old: Array = sfx._find("select/escapement")
	check(not old.is_empty() and (old[0] as AudioStream).resource_path.begins_with(Sfx.ORIG), "old mix: the Escapement pick from assets/audio_orig/")
	check(not old.is_empty() and is_equal_approx(Sfx.gain(old[0]), Sfx.gain(soft[0])), "an old file keeps the level of the file it stands for")
	var plain: Array = sfx._find("combat/musketeer_attack")
	check(not plain.is_empty() and not (plain[0] as AudioStream).resource_path.begins_with(Sfx.ORIG), "a sound never softened plays its own file in the old mix")
	var n_orig := 0
	var d := DirAccess.open("res://assets/audio_orig/voice/hatchlings")
	if d:
		for f in d.get_files():
			if f.ends_with(".wav"):
				n_orig += 1
	check(n_orig >= 8, "the hatchlings' old voices are kept (%d)" % n_orig)
	# 4. the announcer: a second line waits for the first (new mix), cuts it (old mix); an urgent line always cuts
	Settings.audio_mix = 1
	Sfx.apply_mix()
	Sfx.trace.clear()
	sfx._said.clear()
	Sfx.announce("crown", "base_attack", 0.1)
	sfx._announcer.play()          # (headless: make sure it counts as speaking)
	Sfx.announce("crown", "building_done", 0.1)
	var q := _last_trace("voice/announcer/crown/building_done")
	check(not q.is_empty() and q[2] == "queued", "new mix: the second line waits (%s)" % [q])
	sfx._announcer_free()
	check(sfx._pending.is_empty() and _last_trace("voice/announcer/crown/building_done")[2] == "played", "...and is said when the first ends")
	sfx._announcer.play()
	Sfx.announce("crown", "victory", 0.1)
	check(_last_trace("voice/announcer/crown/victory")[2] in ["cut_line", "played"], "an urgent line (victory) is said at once")
	Settings.audio_mix = 0
	Sfx.apply_mix()
	sfx._said.clear()
	sfx._announcer.play()
	Sfx.announce("crown", "research_done", 0.1)
	check(_last_trace("voice/announcer/crown/research_done")[2] == "cut_line", "old mix: the new line cuts the old one, as before")
	# 5. a far fight sound no longer takes a place or starts its gap (new mix), it did in the old mix
	var cam := Camera2D.new()
	root.add_child(cam)
	cam.position = Vector2(1000, 1000)
	sfx.camera = cam
	await process_frame
	for mode in [1, 0]:
		Settings.audio_mix = mode
		Sfx.apply_mix()
		Sfx.test_clock += 5000
		sfx._starts.clear()
		sfx._last.clear()
		sfx.clear_voices()
		Sfx.play("combat/musketeer_attack", cam.get_screen_center_position() + Vector2(1500, 0))     # (too far to hear)
		var took := sfx._starts.size()
		Sfx.play("combat/musketeer_attack", cam.get_screen_center_position())
		var near := _last_trace("combat/musketeer_attack")
		if mode == 1:
			check(took == 0 and near[2] == "played", "new mix: a far musket took no place and the near one is heard")
		else:
			check(took == 1 and near[2] == "gap", "old mix: the far musket took the place and its gap silenced the near one")
	# 6. far sounds get only FAR_CAP of the instant's places; the near ones keep the rest
	Settings.audio_mix = 1
	Sfx.apply_mix()
	Sfx.test_clock += 5000
	sfx._starts.clear()
	sfx._last.clear()
	sfx.clear_voices()
	var names := ["combat/musketeer_attack", "combat/clock_soldier_attack", "combat/springer_attack", "combat/crown_death",
		"combat/clock_soldier_death", "combat/pikeman_attack"]
	for n in names:
		Sfx.play(n, cam.get_screen_center_position() + Vector2(700, 0))
	check(sfx._starts.size() == Sfx.FAR_CAP, "new mix: six far sounds in an instant, %d started (FAR_CAP %d)" % [sfx._starts.size(), Sfx.FAR_CAP])
	Sfx.play("combat/cannon_attack", cam.get_screen_center_position())
	Sfx.play("combat/cannon_hit", cam.get_screen_center_position())
	check(sfx._starts.size() == 6, "...the two places left go to the fight in the middle of the screen")
	# 7. the Fight bus: the fight's sounds play on it (new mix) and it is turned down under a voice and a campaign line
	Settings.audio_mix = 1
	Sfx.apply_mix()
	check(AudioServer.get_bus_index(Sfx.FIGHT_BUS) >= 0, "the Fight bus is there")
	Sfx.test_clock += 5000
	sfx._last.clear()
	sfx._starts.clear()
	sfx.clear_voices()
	Sfx.play("combat/cannon_attack")
	var on_bus := ""
	for i in sfx._pool.size():
		if sfx._pinfo[i][0] == "combat/cannon_attack":
			on_bus = String((sfx._pool[i] as AudioStreamPlayer).bus)
	check(on_bus == Sfx.FIGHT_BUS, "new mix: a cannon shot plays on the Fight bus (%s)" % on_bus)
	check(is_equal_approx(sfx.duck_target(), 0.0), "nothing speaking: no duck")
	Sfx.voice("musketeer", "select")
	check(is_equal_approx(sfx.duck_target(), -Sfx.VOICE_DUCK), "a unit's voice: the Fight bus goes to -%.0f dB" % Sfx.VOICE_DUCK)
	for k in 20:
		sfx._process(1.0 / 60.0)
	check(sfx.fight_db <= -Sfx.VOICE_DUCK + 0.01, "...within a third of a second (%.1f dB)" % sfx.fight_db)
	Sfx.test_clock += 3000
	check(is_equal_approx(sfx.duck_target(), 0.0), "the voice over: the duck lets go")
	Sfx.play("ui/click")
	check(is_equal_approx(sfx.duck_target(), 0.0), "a click does not duck the fight")
	Sfx.hold_for_line(2.0)
	check(is_equal_approx(sfx.duck_target(), Sfx.LINE_DUCK), "a campaign line: the Fight bus goes to %.0f dB" % Sfx.LINE_DUCK)
	Sfx.test_clock += 3000
	Settings.audio_mix = 0
	Sfx.apply_mix()
	Sfx.hold_for_line(2.0)
	sfx._last.clear()
	sfx._starts.clear()
	sfx.clear_voices()
	Sfx.play("combat/cannon_attack")
	for i in sfx._pool.size():
		if sfx._pinfo[i][0] == "combat/cannon_attack":
			on_bus = String((sfx._pool[i] as AudioStreamPlayer).bus)
	check(on_bus != Sfx.FIGHT_BUS and is_equal_approx(sfx.duck_target(), 0.0), "old mix: no Fight bus, a campaign line does not hush the fight")
	# 8. a crowd of one sound: each copy still ringing makes the next one CROWD_DB softer (new mix only)
	for mode in [1, 0]:
		Settings.audio_mix = mode
		Sfx.apply_mix()
		Sfx.test_clock += 5000
		sfx._last.clear()
		sfx._starts.clear()
		sfx.clear_voices()
		var dbs: Array = []
		for k in 3:
			Sfx.test_clock += 170          # (past the shot's 160 ms gap, the first ones still ringing)
			sfx._starts.clear()
			Sfx.play("combat/cannon_attack")
			dbs.append(float(_last_trace("combat/cannon_attack")[3]))
		var drop: float = dbs[0] - dbs[2]
		if mode == 1:
			check(absf(drop - 2.0 * Sfx.CROWD_DB) < 0.05, "new mix: the third cannon while two ring comes in %.1f dB softer" % drop)
		else:
			check(absf(drop) < 0.05, "old mix: every cannon at the same level")
	Settings.audio_mix = 1
	Sfx.apply_mix()
	print("RESULT %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
