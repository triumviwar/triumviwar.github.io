extends "res://tools/stress_swarm.gd"
## THE MIX IN PLAY (job audio-study, docs/audio_study.md): a battle of tools/stress_swarm.gd with its sounds and music
## on, recorded as the player hears it. Run under the MOVIE WRITER, which drives the sound mixer frame by frame in
## game time, so the .avi's sound is exactly the game's own output (headless cannot write movies; xvfb can):
##
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 320x180 --write-movie /abs/out.avi \
##       --script res://tools/audio/mix_play.gd -- pair a:crown b:clockwork n:100 secs:60 sound \
##       soundtrace:/abs/out.json [clicks] [alerts] [band] [dialogue] [menu] [mix:old|mix:new]
##   tools/audio/mix_play.sh <outdir> (every scenario of the study, then tools/audio/mix_analyse.py)
##
## soundtrace:FILE  every player that sounds (its file, start, playback position, level, pitch, bus: each frame) and
##                  the buses' levels, plus Sfx.trace (every fight sound tried and what became of it), as JSON
## clicks           a player's hand: every 2.5 s one of side 0's men is picked or sent (his voice answers), now and then
##                  a building is picked
## alerts           every 15 s the under-attack alarm and the announcer's line ("under attack" / "base under attack")
## band             a Drummer, a Fifer and a Piper march in front of side 0's army (they form a band and play)
## dialogue         a campaign dialogue line every 12 s, over the battle (p01's recorded lines)
## menu             no match: the main menu with its music for secs seconds
## mix:old|mix:new  Settings > SOUND > AUDIO MIX for the run: the game as it sounded before the study, or the study's mix
## The sounds' clock is the game's clock (stress_swarm's "sound"), so gaps and caps work as on a device.

var trace_path := ""
var clicks := false
var alerts := false
var band := false
var dialogue := false
var menu := false
var _mf := 0
var _snd_players: Array = []
var _snd_segs: Array = []          # {pid, path, t0, pos0, pitch, bus, vols: [[t, db]], t1}
var _live_seg := {}                # player instance id -> index in _snd_segs
var _snd_buses: Array = []
var _next_click := 3.0
var _next_alert := 8.0
var _next_line := 6.0
var _band_done := false
var _band_units: Array = []
var _line_i := 0
var _dumped := false
var _dlg: AudioStreamPlayer
const LINES := ["res://campaign/voice/p01/f_fire.ogg", "res://campaign/voice/p01/p1_rugg.ogg",
	"res://campaign/voice/p01/t_smoke.ogg", "res://campaign/voice/p01/f_canister_load.ogg"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("soundtrace:"):
			trace_path = a.substr(11)
		elif a == "clicks":
			clicks = true
		elif a == "alerts":
			alerts = true
		elif a == "band":
			band = true
		elif a == "dialogue":
			dialogue = true
		elif a == "menu":
			menu = true
		elif a.begins_with("mix:"):
			Settings.load_all()
			Settings.audio_mix = 0 if a == "mix:old" else 1      # (Settings > SOUND > AUDIO MIX: the old mix or the study's)
	Sfx.trace_on = true
	Sfx.trace.clear()
	if menu:
		Settings.load_all()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("secs:"):
				secs = float(a.substr(5))
		Settings.device = "pc"          # (no first-run device page)
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		return
	super()


func _process(delta: float) -> bool:
	_mf += 1
	var tt := _mf / 60.0
	var r := false
	if menu:
		if _mf == 10:
			main.show_menu()            # (not the page about a run that ended badly: the tools quit hard)
		r = tt >= secs + 1.0
	else:
		r = super(delta)
		if started and g != null:
			_extras(tt)
	_snap(tt)
	if (r or _done) and not _dumped:
		_dump()
	return r


func _extras(tt: float) -> void:
	if band and not _band_done and sides[0].size() > 0:
		_band_done = true
		var c := Vector2.ZERO
		for u in sides[0]:
			c += u.position
		c /= float(sides[0].size())
		var c1 := Vector2.ZERO
		for u in sides[1]:
			c1 += u.position
		c1 /= maxf(float(sides[1].size()), 1.0)
		var at: Vector2 = _open_near(c - (c1 - c).normalized() * 220.0)       # (behind the line, out of the fight)
		var us: Array = []
		for k in ["band", "band_fifer", "band_piper"]:
			var u: Unit = g._add_unit(k, 0, at + Vector2(us.size() * 22.0, 0))
			u.auto_work = false
			us.append(u)
		_band_units = us
		_fight_cam = false
	if not _band_units.is_empty() and _mf % 30 == 0:
		# (the camera between the band and side 0's men: the band is heard, the fight in view)
		var alive_b: Array = _band_units.filter(func(u): return is_instance_valid(u) and not u.dead)
		var alive_s: Array = sides[0].filter(func(u): return is_instance_valid(u) and not u.dead)
		if not alive_b.is_empty() and not alive_s.is_empty():
			var cs := Vector2.ZERO
			for u in alive_s:
				cs += u.position
			g.camera.position = ((alive_b[0] as Unit).position + cs / float(alive_s.size())) * 0.5
	if clicks and tt >= _next_click:
		_next_click += 2.5
		var alive: Array = sides[0].filter(func(u): return is_instance_valid(u) and not u.dead)
		if not alive.is_empty():
			var u: Unit = alive[(_mf / 7) % alive.size()]
			Sfx.voice(u.kind, ["select", "move", "attack"][int(tt / 2.5) % 3])
		if int(tt / 2.5) % 4 == 3:
			var h: Entity = _hall(0)
			if h is Building:
				Sfx.building_selected((h as Building).kind, g.faction_of(0))
	if alerts and tt >= _next_alert:
		_next_alert += 15.0
		var fac: String = g.faction_of(0)
		if fac == "clockwork":
			Sfx.play_any(["clock/alert", "ui/alert_all"])
		else:
			Sfx.play_any(["ui/alert_all"])
		Sfx.announce(fac, "base_attack" if int(tt / 15.0) % 2 == 0 else "under_attack", 0.5)
	if dialogue and tt >= _next_line:
		_next_line += 12.0
		if _dlg == null:
			_dlg = AudioStreamPlayer.new()
			_dlg.bus = "SFX"
			root.add_child(_dlg)
		var p: String = LINES[_line_i % LINES.size()]
		_line_i += 1
		if ResourceLoader.exists(p):
			_dlg.stream = load(p)
			_dlg.play()
			Sfx.hold_for_line(_dlg.stream.get_length())      # (as CampaignVoice.play does)


## Each frame: every player that sounds, and the buses.
func _snap(tt: float) -> void:
	if _mf % 20 == 1:
		_snd_players = root.find_children("*", "AudioStreamPlayer", true, false)
	var seen := {}
	for p in _snd_players:
		if not is_instance_valid(p):
			continue
		var pl := p as AudioStreamPlayer
		var id := pl.get_instance_id()
		if not pl.playing or pl.stream == null:
			continue
		seen[id] = true
		var path := pl.stream.resource_path
		if path == "":
			path = _label(pl)
		var pos := pl.get_playback_position()
		var cur: int = _live_seg.get(id, -1)
		if cur >= 0:
			var sg: Dictionary = _snd_segs[cur]
			var expect: float = float(sg["pos0"]) + (tt - float(sg["t0"])) * float(sg["pitch"])
			if sg["path"] != path or pos + 0.08 < expect - 0.2 or absf(pos - expect) > 0.35:
				sg["t1"] = tt
				cur = -1
		if cur < 0:
			_snd_segs.append({"pid": id, "path": path, "t0": tt, "pos0": pos, "pitch": pl.pitch_scale, "bus": pl.bus,
				"vols": [[snappedf(tt, 0.001), snappedf(pl.volume_db, 0.01)]], "t1": -1.0})
			cur = _snd_segs.size() - 1
			_live_seg[id] = cur
		else:
			var vs: Array = _snd_segs[cur]["vols"]
			if absf(float(vs[vs.size() - 1][1]) - pl.volume_db) > 0.05:
				vs.append([snappedf(tt, 0.001), snappedf(pl.volume_db, 0.01)])
	for id in _live_seg.keys():
		if not seen.has(id):
			_snd_segs[_live_seg[id]]["t1"] = tt
			_live_seg.erase(id)
	if _mf % 3 == 0:
		var mb := AudioServer.get_bus_index("Music")
		var sb := AudioServer.get_bus_index("SFX")
		var amp := 0.0
		if mb >= 0:
			for i in AudioServer.get_bus_effect_count(mb):
				var e := AudioServer.get_bus_effect(mb, i)
				if e is AudioEffectAmplify and AudioServer.is_bus_effect_enabled(mb, i):
					amp += (e as AudioEffectAmplify).volume_db
		_snd_buses.append([snappedf(tt, 0.001), AudioServer.get_bus_volume_db(mb) if mb >= 0 else 0.0,
			AudioServer.get_bus_volume_db(sb) if sb >= 0 else 0.0, amp,
			AudioServer.is_bus_mute(mb) if mb >= 0 else false, AudioServer.is_bus_mute(sb) if sb >= 0 else false,
			AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sfx.FIGHT_BUS)) if AudioServer.get_bus_index(Sfx.FIGHT_BUS) >= 0 else 0.0])


## A stream with no file of its own (the music and the band duplicate theirs): what it is.
func _label(pl: AudioStreamPlayer) -> String:
	if Music.me:
		if pl == Music.me._a:
			return Music.MUSIC_PATH % Music.me._current
		if pl == Music.me._sting:
			return "music:sting"
		if pl == Music.me._amb:
			return Music.me.amb_path if Music.me.amb_path != "" else "ambience"
	if BandSound.me != null and is_instance_valid(BandSound.me):
		var sd: Dictionary = BandSound.me._streams
		for k in sd:
			if sd[k] == pl.stream:
				return "res://assets/audio/%s.ogg" % k
	return "?"


func _dump() -> void:
	_dumped = true
	if trace_path == "":
		return
	var tt := _mf / 60.0
	for id in _live_seg.keys():
		_snd_segs[_live_seg[id]]["t1"] = tt
	var f := FileAccess.open(trace_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"secs": tt, "fps": 60, "segments": _snd_segs, "buses": _snd_buses, "trace": Sfx.trace,
		"version": ProjectSettings.get_setting("application/config/version", "dev"),
		"args": OS.get_cmdline_user_args()}))
	f.close()
	print("MIXPLAY wrote %s: %d segments, %d tries" % [trace_path, _snd_segs.size(), Sfx.trace.size()])
