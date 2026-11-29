class_name Sfx
extends Node
## Sound effects, quieter the further they are from the camera, plus unit voices and the
## faction announcer.
##
## A sound name is a path under res://assets/audio/ without the extension ("musket",
## "ui/click", "combat/musketeer_attack"). Variants name_1, name_2 ... are picked at random.
## play_any() takes a list and plays the first name that exists, so new files dropped into
## the folders (see AUDIO_PROMPTS.md) replace the built-in synth sounds by themselves.

const SHORT := {"crown": "crown", "brood": "brood", "clockwork": "clock"}
const ORIG := "res://assets/audio_orig/"     # (the harshest sounds before the audio study softened them: AUDIO MIX OLD)
static var me: Sfx
static var hush := false     # (a replay jumping to another time: the pictures in between make no sound)
var camera: Camera2D
var game: Node              # the match (main.gd sets it): a sound at a spot the player can't see is not heard
var _streams := {}          # name -> Array of streams ([] = none)
var _players := {}
var _last := {}
var _voice: AudioStreamPlayer
var _announcer: AudioStreamPlayer
var _starts: Array = []        # when the latest sounds began (the cap on the din)
var _duck_until := 0
var _said := {}             # announcer line -> time last said
## THE VOICE POOL (late-game-sound, docs/late_game_sound.md). Every fight sound gets a player of its own from a
## pool and nothing touches a player while it sounds: one player per sound name shared by up to 6 copies cut every
## copy still ringing when the next one came (setting a stream stops the player) and pulled their pitch and volume to
## the new one's, the crackle of a big late battle. A sound plays to its end; a full pool or too many copies of one
## sound drop the quieter sound (or take the quietest, mostly-finished one's player).
const POOL_MAX := 24           # fight sounds sounding at once (voices and the announcer have their own players)
const SAME_MAX := 4            # copies of one sound sounding at once
var _pool: Array = []          # AudioStreamPlayer
var _pinfo: Array = []         # per pool player: [name, start ms, end ms, db]
## Counters for the tools (tools/stress_swarm.gd "sound"): started, dropped by the pool, players taken from a
## sound still sounding, the most sounding at once, microseconds spent in play().
static var n_started := 0
static var n_dropped := 0
static var n_stolen := 0
static var n_cut := 0            # (the old shared players only: copies cut short by a new copy)
static var live_max := 0
static var play_us := 0
## Tools: the shared player per name as before 0.35.15 (to measure the old way), and a clock in ms (-1 = real time).
static var legacy := false
static var test_clock := -1
## Tools (audio-study, tools/audio/mix_play.gd): every try to play a fight sound and what became of it
## ([ms, name, outcome, db, tier]; outcome "played", "gap", "cap", "far", "fog", "pool", "quiet"), off unless a tool sets trace_on.
static var trace_on := false
static var trace: Array = []


static func _tr(name: String, why: String, db := 0.0, tier := 1) -> void:
	if trace_on:
		trace.append([_now(), name, why, snappedf(db, 0.1), tier])


## THE AUDIO STUDY'S MIX (docs/audio_study.md; Settings > SOUND > AUDIO MIX, on by default): the voice files the level
## table lacked levelled (SoundMix.ADDED), the harshest sounds softened (their old files under assets/audio_orig/), a
## limiter on the master bus so a pile of sounds never clips, the fight hushed while a campaign line is spoken, and an
## announcer line no longer cut off by the next one (the next waits for it). OFF: everything as it was before.
static func new_mix() -> bool:
	return Settings.audio_mix == 1


const LIMITER := "audio_study_limiter"


## The master bus's limiter on or off with the AUDIO MIX setting (and the stream cache cleared: the files differ).
static func apply_mix() -> void:
	var bus := AudioServer.get_bus_index("Master")
	var at := -1
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i).resource_name == LIMITER:
			at = i
	if AudioServer.get_bus_index(FIGHT_BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, FIGHT_BUS)
	AudioServer.set_bus_send(AudioServer.get_bus_index(FIGHT_BUS), "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(FIGHT_BUS), 0.0)
	if me:
		me.fight_db = 0.0
	if new_mix() and at < 0:
		var lim := AudioEffectHardLimiter.new()
		lim.resource_name = LIMITER
		lim.ceiling_db = -1.0          # (true peaks of the old mix reached 0 dBFS in a big fight: the study)
		lim.pre_gain_db = 0.0
		lim.release = 0.12
		AudioServer.add_bus_effect(bus, lim)
	elif not new_mix() and at >= 0:
		AudioServer.remove_bus_effect(bus, at)
	if me:
		me._streams.clear()


func _bus_for(tier: int) -> StringName:
	if tier == 1 and new_mix() and AudioServer.get_bus_index(FIGHT_BUS) >= 0:
		return FIGHT_BUS
	return "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"


## Where the Fight bus's duck is heading now (dB).
func duck_target() -> float:
	var now := _now()
	var t := 0.0
	if now < _speak_until:
		t = -VOICE_DUCK
	if now < _line_until:
		t = minf(t, LINE_DUCK)
	return t


func _process(delta: float) -> void:
	var b := AudioServer.get_bus_index(FIGHT_BUS)
	if b >= 0 and AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_send(b) != &"SFX":
		AudioServer.set_bus_send(b, "SFX")         # (the SFX bus is made by Music, maybe after this node)
	if not new_mix():
		return
	var to := duck_target()
	if fight_db > to:
		fight_db = maxf(to, fight_db - DUCK_DOWN * delta)
	elif fight_db < to:
		fight_db = minf(to, fight_db + DUCK_UP * delta)
	if b >= 0:
		AudioServer.set_bus_volume_db(b, fight_db)


## A campaign dialogue line is being spoken for `secs`: the fight's own din (tier 1) sits lower until it ends.
static func hold_for_line(secs: float) -> void:
	if me == null or not new_mix() or secs <= 0.0:
		return
	me._line_until = maxi(me._line_until, _now() + int(secs * 1000.0) + 250)


var _line_until := 0
## THE FIGHT BUS (the study's mix): every fight sound (tier 1) plays on a bus of its own, "Fight", sent to SFX, and that
## bus is turned down while something that must be understood speaks: a unit's voice, a call, the announcer (VOICE_DUCK)
## or a campaign line (LINE_DUCK). Turning the bus down hushes the shots already ringing too, which a level set on each
## new sound (the old mix: 5 dB on sounds starting under a voice) cannot. It goes down in about a tenth of a second and
## comes back over about a second, so nothing pumps.
const FIGHT_BUS := "Fight"
const LINE_DUCK := -9.0        # dB on the Fight bus under a campaign line
const VOICE_DUCK := 7.0        # dB off the Fight bus while a voice, a call or the announcer speaks
const DUCK_DOWN := 80.0        # dB a second the bus goes down by
const DUCK_UP := 9.0           # dB a second it comes back
var fight_db := 0.0            # the Fight bus's duck now (dB, 0 = none)
var _speak_until := 0          # something that must be understood speaks until then (a voice, a call, the announcer,
                               # the alarm; not a click or a building's pick)


static func _speaking(ms: int) -> void:
	if me:
		me._speak_until = maxi(me._speak_until, _now() + ms)
const NEAR_PX := 450.0         # screen px from the middle: a fight sound nearer than this is "the fight you look at"
const CROWD_DB := 1.5          # dB softer a new copy of a fight sound comes in for each copy of it still ringing
const FAR_CAP := 4             # of the 6 fight sounds an instant may start, the ones further off get at most 4


func _ready() -> void:
	me = self
	_voice = _new_player(1)
	_announcer = _new_player(1)
	_announcer.process_mode = Node.PROCESS_MODE_ALWAYS     # ("Game paused." is said while paused)
	_announcer.finished.connect(_announcer_free)
	apply_mix()


func _new_player(poly: int) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	p.max_polyphony = poly
	# In the browser every sound goes through the engine's own mixer, like the music: played
	# as separate Web Audio "samples" they were silent in some browsers (Brave), while the
	# music, mixed by the engine, played fine.
	if OS.has_feature("web"):
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p


## Voices recorded in English only, played in English in every language (the owner's ElevenLabs announcers of
## 2026-11-04, the Crown's herald and the Brood's scientist; pt / es not decided yet; docs/announcers.md). Their old
## Kokoro pt / es lines stay in assets/voice_pt|es/ unused: take a prefix off this list to hear them again.
const ENGLISH_ONLY := ["voice/announcer/crown/", "voice/announcer/brood/"]


static func english_only(name: String) -> bool:
	for p in ENGLISH_ONLY:
		if name.begins_with(p):
			return true
	return false


## Every stream for a name: the plain file and/or its numbered variants.
func _find(name: String) -> Array:
	# spoken lines: assets/voice_<lang>/... (pt, es) first, the English assets/voice/... as the fallback
	var key := name if Loc.lang == "en" or not name.begins_with("voice/") or english_only(name) else Loc.lang + ":" + name
	if not new_mix():
		key = "old:" + key
	if _streams.has(key):
		return _streams[key]
	var out: Array = []
	var bases: Array = ["res://assets/audio/" + name, "res://assets/" + name]
	if key != name:
		bases.push_front("res://assets/voice_%s/%s" % [Loc.lang, name.trim_prefix("voice/")])
	for base in bases:
		for ext in [".wav", ".ogg"]:
			if ResourceLoader.exists(base + ext):
				out.append(load(base + ext))
			for i in range(1, 6):
				if ResourceLoader.exists("%s_%d%s" % [base, i, ext]):
					out.append(load("%s_%d%s" % [base, i, ext]))
		if not out.is_empty():
			break
	if not new_mix():
		for i in out.size():
			var op: String = ORIG + (out[i] as AudioStream).resource_path.trim_prefix("res://assets/")
			if ResourceLoader.exists(op):
				out[i] = load(op)
	_streams[key] = out
	return out


## In the browser Godot plays sounds as Web Audio "samples", and a stream only becomes a
## sample when it's registered; a stream put on a player after start-up isn't, and stays
## silent. So everything we play goes through here first.
static func prep(s: AudioStream) -> AudioStream:
	return s          # (sounds are mixed by the engine now: nothing to register)


static func has(name: String) -> bool:
	return me != null and not me._find(name).is_empty()


## Faction-flavoured sound: Sfx.play_f("ready", "brood") plays brood/ready, else ready_brood.
static func play_f(base: String, faction: String, pos := Vector2.INF) -> void:
	var s: String = SHORT.get(faction, "crown")
	play_any(["%s/%s" % [s, base], "%s_%s" % [base, s]], pos)


## The same, but at most once every `gap` seconds (sounds that would otherwise repeat
## all match long: a soldier trained, a building finished).
static func play_f_once(base: String, faction: String, gap: float, vol := 0.0) -> void:
	if me == null:
		return
	var now := _now() / 1000.0
	if now - float(me._said.get("sfx:" + base, -999.0)) < gap:
		return
	me._said["sfx:" + base] = now
	var s: String = SHORT.get(faction, "crown")
	play_any(["%s/%s" % [s, base], "%s_%s" % [base, s]], Vector2.INF, vol)


## The first of these names that has a sound.
static func play_any(names: Array, pos := Vector2.INF, vol := 0.0) -> void:
	if me == null or hush:
		return
	for n in names:
		if has(n):
			play(n, pos, vol)
			return


## The shortest gap (ms) before the same sound plays again (default 40).
const GAP := {"ui/chat": 500, "combat/raptor_attack": 220, "combat/grub_attack": 220, "combat/spitter_attack": 150,
	"combat/windup_soldier_attack": 180, "combat/brood_death": 120, "combat/grub_death": 250, "combat/spitter_death": 200,
	"combat/mist_toad_death": 250, "combat/skywing_death": 200, "combat/brute_death": 300, "combat/raptor_death": 150, "combat/crown_death": 120,
	# recorded gunfire: a volley of ten muskets is a few overlapping shots, not a wall of noise
	"combat/musketeer_attack": 110, "combat/cannon_attack": 160, "combat/cannon_canister": 160,
	"combat/mortar_attack": 200, "combat/cuirassier_attack": 120, "combat/cuirassier_move": 1500,
	"combat/cuirassier_death": 150, "horse/whinny": 6000, "horse/neigh": 2500, "voice/crown_recruit/horse_breeder": 2500, "voice/crown_bugle/move": 9000, "voice/crown_bugle/amove": 7000,
	"voice/crown_bugle/charge": 7000, "voice/crown_bugle/patrol": 9000, "voice/crown_bugle/trained": 6000,
	"voice/crown_recruit/town_hall": 2500, "voice/crown_recruit/barracks": 2500, "voice/crown_recruit/foundry": 2500,
	"voice/crown_bugle/stop": 6000, "voice/crown_bugle/hold": 6000, "select/*": 250, "select/town_hall": 400, "select/horse_breeder": 1500, "work/crown_build": 700, "work/clock_build": 700, "work/brood_build": 700, "work/winder_crank": 900, "work/winder_wind": 900, "work/winder_repair": 900, "work/cog_press_stamp": 700, "work/hoe": 180,
	# the Clockwork's sounds cut from the owner's recordings (tools/audio/make_clockwork_sounds.py): quick repeating hits
	# get a gap so a crowd of them is a clatter, not a wall
	"combat/clock_soldier_attack": 120, "combat/springer_attack": 110, "combat/ratchet_turret_attack": 120, "combat/cuckoo_attack": 100,
	"combat/ticking_owl_attack": 150, "combat/pendulum_attack": 150, "combat/winder_attack": 150, "combat/netter_hit": 200,
	"combat/springer_jump": 150, "combat/springer_land": 150, "combat/springer_crouch": 150, "combat/owl_bomb": 200, "combat/owl_drop": 150,
	"combat/clock_soldier_death": 150, "combat/springer_death": 200, "combat/cuckoo_death": 200, "combat/ticking_owl_death": 300,
	"combat/pendulum_death": 400, "combat/netter_death": 250, "combat/ballista_attack": 150, "combat/ballista_hit": 150, "combat/ballista_crank": 1200, "combat/ballista_wound": 300, "combat/ballista_death": 400, "combat/great_winder_step": 450, "combat/great_winder_wind": 1300, "combat/great_winder_sweep": 700, "combat/great_winder_death": 400, "combat/winder_death": 200, "select/clocktower": 400,
	"select/cog_press": 400, "select/mainspring": 400, "select/escapement": 400, "select/regulator": 400,
	# the Brood's sounds cut from the owner's creature recordings (tools/audio/make_brood_sounds.py, docs/brood_sounds.md)
	"combat/tyrant_challenger_attack": 160, "combat/tyrannosaur_attack": 250, "combat/brood_mother_attack": 300,
	"combat/rootmaw_attack": 200, "combat/mound_turtle_attack": 250, "combat/pterodactyl_attack": 250,
	"combat/storm_challenger_attack": 160, "combat/hatchlings_attack": 120, "combat/mist_toad_attack": 200,
	"combat/mist_toad_tongue": 400, "combat/venom_challenger_attack": 180, "combat/dilophosaurus_attack": 250,
	"combat/brute_attack": 200, "combat/brute_charge": 1500, "combat/brood_mother_devour": 600,
	"combat/tyrant_challenger_death": 200, "combat/venom_challenger_death": 200, "combat/storm_challenger_death": 200,
	"combat/hatchlings_death": 150, "combat/tyrannosaur_death": 400, "combat/dilophosaurus_death": 400,
	"combat/pterodactyl_death": 400, "combat/rootmaw_death": 300, "combat/mound_turtle_death": 400,
	"combat/brood_egg_death": 200, "brood/breath_tyrannosaur": 1500, "brood/breath_dilophosaurus": 1500,
	"brood/breath_pterodactyl": 1500, "roar": 600,
	# the owner's Brood sound pack (2026-10-30): wingbeats with a flyer's order (one flap for a whole flock), the globs
	# landing, eggs hatching, the grubs' squish at work (all game long), rooting
	"brood/wings_small": 700, "brood/wings_mid": 900, "brood/wings_big": 1200, "combat/spitter_hit": 150,
	"combat/venom_challenger_hit": 180, "combat/dilophosaurus_hit": 250, "brood/hatch": 150, "brood/cocoon_split": 250,
	"brood/moult": 300, "brood/lay_egg": 500, "brood/grub_take": 350, "brood/root": 400, "brood/uproot": 400, "brood/error": 250}

## How far a sound's pitch may wander from one play to the next (default 7%).
const JITTER := {"combat/musketeer_attack": 0.04, "combat/cannon_attack": 0.04,
	"combat/cannon_canister": 0.04, "combat/mortar_attack": 0.04, "select/town_hall": 0.0,
	"band/drums": 0.0, "band/drums_lead": 0.0, "band/pipes": 0.0, "band/pipes_lead": 0.0, "band/fife": 0.0, "band/fife_lead": 0.0}      # (the Marching Band: music, in tune)


## The level that brings this sound file to the music's loudness (SoundMix, generated by
## tools/audio/make_mix.py), so every game sound sits with the music, none buried or blaring.
static func gain(st: AudioStream) -> float:
	if st == null:
		return 0.0
	var path := st.resource_path
	if path.begins_with("res://assets/voice_"):      # a translated line: the English line's mix level
		var rest := path.substr(path.find("/", 18) + 1)
		for ext in [".wav", ".ogg"]:
			var k: String = "res://assets/voice/" + rest.get_basename() + ext
			if SoundMix.GAIN.has(k):
				return float(SoundMix.GAIN[k])
	if path.begins_with(ORIG):        # (an old, unsoftened file: the level of the file it stands for)
		path = "res://assets/" + path.substr(ORIG.length())
	if not new_mix():
		return float(SoundMix.GAIN.get(path, 0.0))
	var g := float(SoundMix.GAIN[path]) if SoundMix.GAIN.has(path) else float(SoundMix.ADDED.get(path, 0.0))
	for k in TRIM:
		if path.begins_with(k):
			g += float(TRIM[k])
	return g


## The study's mix: whole groups set apart from the rest by ear-weighted loudness (docs/audio_study.md). The Brood's
## announcer (the scientist) sat 4 dB over the Crown's and the Clockwork's announcers (median +15.6 dB over the music
## against +11.7 and +11.2): the level table measures plain loudness, and his voice is bright, which the ear hears louder.
## The attack alarm (ui/alert_all, 3 s long) was the loudest thing heard in a small or a big fight (28-43% of all the
## sound but the music, in the study's recordings) and the main thing that drowned the unit voices answering the player:
## 3 dB lower it is still as loud as any other sound of the game.
const TRIM := {"res://assets/voice/announcer/brood/": -4.0, "res://assets/audio/ui/alert_all.wav": -3.0}


## 3: the announcer and the interface; 2: unit voices, bugle, horse and recruit calls; 1: the rest.
static func _tier(name: String) -> int:
	if name == "ui/chat":
		return 1          # (the chat tick: the lowest tier, it never hushes the fight)
	if name.begins_with("ui/") or name.begins_with("voice/announcer") or name == "click" or name.ends_with("/alert") or name.ends_with("/base_alert") or name.ends_with("/error"):
		return 3          # (a faction's own alarm, the Clockwork's alarm clock, as the shared one)
	if name.begins_with("voice/") or name.begins_with("horse/") or name.begins_with("select/"):
		return 2
	return 1


static func play(name: String, pos := Vector2.INF, vol := 0.0) -> void:
	if me == null or hush:
		return
	if not heard(name, pos):
		_tr(name, "fog")
		return
	var list := me._find(name)
	if list.is_empty():
		return
	var t_us := Time.get_ticks_usec()
	var now := _now()
	var nm := new_mix()
	var has_d: bool = pos != Vector2.INF and me.camera != null and is_instance_valid(me.camera)
	var dist := pos.distance_to(me.camera.get_screen_center_position()) * me.camera.zoom.x if has_d else 0.0
	var d_db := -2.0 - dist / 110.0 if has_d else 0.0
	if nm and dist > 1100.0:
		# (the study's mix: a sound too far off to be heard is dropped first, so it no longer takes one of the instant's
		# few places nor starts its own gap, which kept a near copy of it silent; the old mix counted it, then dropped it)
		_tr(name, "far", d_db)
		return
	if now - int(me._last.get(name, 0)) < int(GAP.get(name, 40)):
		_tr(name, "gap", d_db)
		return   # don't stack dozens of identical sounds (a swarm's bites) on top of each other
	# PRIORITIES (so a big fight is not a wall of noise, as in StarCraft II): voices, the
	# announcer, bugle and horse calls (tier 2/3) always sound and hush the fight for a moment;
	# the din of the fight (tier 1) is capped at a few new sounds per instant, and sits lower
	# while something more important speaks.
	var tier := _tier(name)
	me._starts = me._starts.filter(func(t: int) -> bool: return now - t < 250)
	# (the study's mix: a fight sound off the middle of the screen gets only FAR_CAP of the instant's places, so the two
	# last ones are kept for the fight the player looks at)
	var cap := FAR_CAP if nm and tier == 1 and has_d and dist > NEAR_PX else 6
	if tier == 1 and me._starts.size() >= cap:
		_tr(name, "cap", d_db)
		return
	me._last[name] = now
	me._starts.append(now)
	var db := vol
	if tier == 1 and now < me._duck_until and not nm:
		db -= 5.0          # (the old mix: a fight sound starting while a voice speaks; the study's mix ducks the Fight bus)
	if tier >= 2:
		me._duck_until = now + (1800 if tier == 3 else 1200)
		if name.begins_with("voice/") or name.begins_with("horse/") or name.ends_with("alert") or name.ends_with("alert_all"):
			_speaking(1800 if tier == 3 else 1200)
	if has_d:
		if dist > 1100.0:
			_tr(name, "far", d_db)
			return
		db += d_db
	var st: AudioStream = list[randi() % list.size()]
	var j := float(JITTER.get(name, 0.07))
	var pitch := randf_range(1.0 - j, 1.0 + j)
	db += gain(st)
	if nm and tier == 1 and not legacy:
		# (the study's mix: copies of one sound already ringing make a crowd; each new copy comes in CROWD_DB softer per
		# copy still sounding (at most 3), so 160 Clock Soldier blows a minute are a clatter, not a wall)
		db -= CROWD_DB * mini(me._live_copies(name, now), 3)
	var p: AudioStreamPlayer = me._legacy_player(name, now) if legacy else me._take(name, db, tier, now)
	if p == null:
		_tr(name, "pool", db, tier)
		n_dropped += 1
		play_us += Time.get_ticks_usec() - t_us
		return
	p.stream = prep(st)
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = me._bus_for(tier)
	p.play()
	_tr(name, "played", db, tier)
	n_started += 1
	if not legacy:
		var i := me._pool.find(p)
		var len_ms := int(st.get_length() * 1000.0 / pitch) if st.get_length() > 0.0 else 1000
		me._pinfo[i] = [name, now, now + len_ms + 20, db]
		var live := 0
		for x in me._pinfo:
			if int(x[2]) > now:
				live += 1
		live_max = maxi(live_max, live)
	else:
		var ends: Array = me._legacy_end.get(name, [])
		ends = ends.filter(func(e: int) -> bool: return e > now)
		n_cut += ends.size()
		var len_ms2 := int(st.get_length() * 1000.0 / pitch) if st.get_length() > 0.0 else 1000
		me._legacy_end[name] = [now + len_ms2]
	play_us += Time.get_ticks_usec() - t_us
	MatchLog.sound(name)


## How many copies of this sound are still ringing (more than a third of the way from their end).
func _live_copies(name: String, now: int) -> int:
	var k := 0
	for x in _pinfo:
		if x[0] == name and int(x[2]) > now and float(now - int(x[1])) < 0.66 * float(int(x[2]) - int(x[1])):
			k += 1
	return k


## Tools: every pool voice free again (tests that run faster than real time clear the limits between steps).
func clear_voices() -> void:
	for i in _pool.size():
		(_pool[i] as AudioStreamPlayer).stop()
		_pinfo[i] = ["", 0, 0, -80.0]


static func _now() -> int:
	return test_clock if test_clock >= 0 else Time.get_ticks_msec()


var _legacy_end := {}

func _legacy_player(name: String, _now_ms: int) -> AudioStreamPlayer:
	if not _players.has(name):
		_players[name] = _new_player(6)
	return _players[name]


## A free player for a new sound, or null (the sound is dropped). A free one if there is one (a new one while the
## pool is under POOL_MAX); too many copies of this sound already: the quietest of them gives way only to a louder
## copy; a full pool: the quietest sound gives way, counting a sound most of the way through as quieter (its tail).
## A voice, horse call or bugle (tier 2) always gets one.
func _take(name: String, db: float, tier: int, now: int) -> AudioStreamPlayer:
	var same := 0
	var q_same := -1
	var q_same_v := INF
	var free := -1
	var q_all := -1
	var q_all_v := INF
	for i in _pool.size():
		var x: Array = _pinfo[i]
		if int(x[2]) <= now:
			if free < 0:
				free = i
			continue
		var done := clampf(float(now - int(x[1])) / maxf(float(int(x[2]) - int(x[1])), 1.0), 0.0, 1.0)
		var v := float(x[3]) - 12.0 * done       # (how loud it still is, roughly)
		if x[0] == name:
			same += 1
			if v < q_same_v:
				q_same_v = v
				q_same = i
		if v < q_all_v:
			q_all_v = v
			q_all = i
	if same >= SAME_MAX:
		if tier >= 2 or db > q_same_v + 3.0:
			n_stolen += 1
			return _pool[q_same]
		return null
	if free >= 0:
		return _pool[free]
	if _pool.size() < POOL_MAX:
		_pool.append(_new_player(1))
		_pinfo.append(["", 0, 0, -80.0])
		return _pool[_pool.size() - 1]
	if tier >= 2 or db > q_all_v:
		n_stolen += 1
		return _pool[q_all]
	return null


## SOUNDS THROUGH THE FOG (owner, 2026-10-30): a sound at a spot the player can't see (an
## enemy's hammer, gunfire in the fog) is not heard; only sounds at spots his side sees.
## Interface sounds and sounds with no spot (alerts, voices, the announcer) always play;
## watching computers with all vision, a replay or FOG: OFF hear everything.
static func heard(name: String, pos: Vector2) -> bool:
	if pos == Vector2.INF or name == "click" or name.begins_with("ui/"):
		return true
	var g = me.game if me else null
	if g == null or not is_instance_valid(g) or g.get("vis") == null or (g.vis as Array).is_empty():
		return true
	if g.replay != null or g.sees_all():
		return true
	var t: int = g.fog_team()
	var i: int = g.idx(g.cell_of(pos))
	if t == g.human and not (g._human_vis as PackedByteArray).is_empty():
		return g._human_vis[i] == 1          # (your side's eyes: yours and your allies')
	for o in g.n_players():
		if g.allied(o, t) and o < g.vis.size() and i < (g.vis[o] as PackedByteArray).size() and g.vis[o][i] == 1:
			return true
	return false


## A building you pick answers with its own short sound (select/<kind>, else the faction's).
## One at a time: picking building after building (or a box of them) doesn't pile them up.
static func building_selected(kind: String, faction: String) -> void:
	if me == null:
		return
	var now := _now()
	if now - int(me._last.get("select/*", -99999)) < int(GAP.get("select/*", 40)):
		return
	me._last["select/*"] = now
	# (the Town Hall and the Clocktower are picked for every worker: their note sits a little under the rest)
	play_any(["select/" + kind, "%s/select_building" % SHORT.get(faction, "crown")], Vector2.INF, -4.0 if kind in ["town_hall", "clocktower"] else 0.0)


## Sounds that come with a unit's answer: kind -> {what: [[sound, chance], ...]} (each sound's
## GAP keeps it from repeating: the horse at most every 6 s).
## Units with no sounds of their own yet speak (and die) with another's: the Storm line with the retired Skywing's
## (docs/storm_line.md). Their own files (voice/<kind>/..., combat/<kind>_death) win as soon as they exist.
const VOICE_AS := {"hatchlings": "skywing", "band_fifer": "band", "band_piper": "band", "mounted_missionary": "missionary", "storm_challenger": "skywing",
	"brass_serpent": "pendulum", "serpent_gear_s": "great_winder", "serpent_gear_b": "great_winder"}      # (the Brass Serpent: a heavy machine's voice until it has its own)
## The Brood's flyers beat their wings when sent off (and now and then when told to attack): the owner's pack, 2026-10-30.
const VOICE_EXTRA := {"hatchlings": {"move": [["brood/wings_small", 1.0]], "attack": [["brood/wings_small", 0.6]]},
	"skywing": {"move": [["brood/wings_small", 1.0]], "attack": [["brood/wings_small", 0.6]]},
	"storm_challenger": {"move": [["brood/wings_mid", 1.0]], "attack": [["brood/wings_mid", 0.6]]},
	"pterodactyl": {"move": [["brood/wings_big", 1.0]], "attack": [["brood/wings_big", 0.6]]},
	"dragoon": {"select": [["horse/neigh", 0.7]], "move": [["horse/neigh", 0.25]]},
	"horseman": {"select": [["horse/neigh", 0.7]], "move": [["horse/neigh", 0.25]]},
	"horse": {"select": [["horse/neigh", 0.8]]},
	"cuirassier": {
	"select": [["horse/neigh", 0.7]],
	"move": [["combat/cuirassier_move", 1.0], ["horse/whinny", 0.33]],
	"attack": [["combat/cuirassier_move", 1.0], ["horse/whinny", 0.33]]}}


## The Crown's bugle (Brazilian Army Manual de Toques calls, tools/audio/make_bugle.py): "move",
## "amove", "charge", "patrol" or "trained". Crown only, and rarely (each call has its own GAP).
static func bugle(faction: String, what: String) -> void:
	if faction == "crown" and not me._voice.playing:        # (a unit's voice has priority over the bugle)
		play("voice/crown_bugle/" + what, Vector2.INF, -8.0)


## What the Crown plays when a building finishes a recruit: its own voice per building (the town
## hall the bugle, the Barracks a fife, the Foundry kettledrums). False for any other building.
static func recruit(b_kind: String, faction: String) -> bool:
	if faction != "crown" or me == null or me._find("voice/crown_recruit/" + b_kind).is_empty():
		return false
	play("voice/crown_recruit/" + b_kind, Vector2.INF, -6.0)
	return true


## A unit answering you: "select", "move" or "attack". One voice at a time.
static func voice(kind: String, what: String) -> void:
	if me == null:
		return
	# a mount answers too: hooves when sent off, and now and then the horse itself
	var extra: Dictionary = VOICE_EXTRA.get(kind, {})
	for x in extra.get(what, []):
		if randf() < float(x[1]):
			play(x[0], Vector2.INF, -4.0)
	if me._voice.playing:
		_tr("voice/%s/%s" % [kind, what], "busy", 0.0, 2)
		return
	var list := me._find("voice/%s/%s" % [kind, what])
	if list.is_empty() and VOICE_AS.has(kind):
		list = me._find("voice/%s/%s" % [VOICE_AS[kind], what])     # (a stand-in voice until the unit has its own)
	if list.is_empty() and what == "attack":
		list = me._find("voice/%s/move" % kind)
	if list.is_empty():
		return
	me._duck_until = _now() + 1200
	var vs: AudioStream = list[randi() % list.size()]
	_speaking(maxi(1200, int(vs.get_length() * 1000.0)))
	me._voice.stream = prep(vs)
	me._voice.volume_db = gain(vs)
	me._voice.play()
	_tr("voice/%s/%s" % [kind, what], "played", gain(vs), 2)
	MatchLog.sound("voice/%s/%s" % [kind, what])


## The faction announcer ("unit_ready", "under_attack" ...), not repeated within `gap` seconds.
## Falls back to the faction's alert sound when there's no voice line.
static func announce(faction: String, line: String, gap := 4.0, fallback := "") -> void:
	if me == null:
		return
	var now := _now() / 1000.0
	if now - float(me._said.get(line, -999.0)) < gap:
		return
	me._said[line] = now
	var s: String = SHORT.get(faction, "crown")
	var list := me._find("voice/announcer/%s/%s" % [s, line])
	if list.is_empty():
		if fallback != "":
			play_f(fallback, faction)
		return
	if fallback != "":
		play_f(fallback, faction)
	var an: AudioStream = list[randi() % list.size()]
	if me._announcer.playing and new_mix() and not URGENT.has(line):
		# (the line saying something now would cut the one still speaking: it waits for it, the newest one only)
		_tr("voice/announcer/%s/%s" % [s, line], "queued", gain(an), 3)
		me._pending = [an, _now(), "announcer/%s/%s" % [s, line]]
		return
	_tr("voice/announcer/%s/%s" % [s, line], "cut_line" if me._announcer.playing else "played", gain(an), 3)
	me._say(an, "announcer/%s/%s" % [s, line])


## Lines said at once even over another (the end of the match, the pause): everything else waits its turn.
const URGENT := ["victory", "defeat", "paused", "resumed"]
const PENDING_MS := 4000        # a waiting line older than this is dropped (its news is stale)
var _pending: Array = []


func _say(an: AudioStream, label: String) -> void:
	_announcer.stream = prep(an)
	_announcer.volume_db = gain(an)
	_announcer.play()
	if new_mix():          # (the study's mix: the fight sits lower while the announcer speaks, as under a unit's voice)
		_speaking(int(an.get_length() * 1000.0) + 200)
	MatchLog.sound(label)


func _announcer_free() -> void:
	if _pending.is_empty():
		return
	var p := _pending
	_pending = []
	if _now() - int(p[1]) <= PENDING_MS:
		_tr("voice/" + String(p[2]), "played", gain(p[0]), 3)
		_say(p[0], String(p[2]))


## An enemy AI commander's taunt.
static func taunt(faction: String) -> void:
	if me == null:
		return
	var list := me._find("voice/taunt/%s/taunt" % SHORT.get(faction, "crown"))
	if list.is_empty() or me._announcer.playing:
		return
	var ts: AudioStream = list[randi() % list.size()]
	me._announcer.stream = prep(ts)
	me._announcer.volume_db = gain(ts)
	me._announcer.play()
