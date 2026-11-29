# The audio study

Job audio-study, 2026-11-29. Branch `audio-study`; the patch note is under 0.38.999 (no version bump on the branch).

The owner asked for "an update on the sound prioritizer and cacophony avoider", and "a study of strident sounds and
overall sounds and music in the game, to plan for a better overall audio experience". This is that study, its plan,
and the safe parts of the plan, built behind a switch so the old sound is one click away.

## In short

- **Every sound file was measured: 2,065 of them** (838 game sounds and voices, 1,227 campaign dialogue lines; the
  Portuguese and Spanish voices are left out, the voices are English only). Loudness, peaks, length, where the sound
  sits from low to high, and how STRIDENT it is: how much of it is in the 2 to 5 kHz band, where the ear is most
  sensitive, how raspy that band is, how hard its edge is, and how loud it is played.
- **The levels are mostly consistent.** The old level table (scripts/sound_mix.gd) does its job: most kinds of sound
  sit within a few dB of each other. But **56 voice files had no level at all** (the Dragoon, the dismounted riders,
  the Mortar, the Messenger, the Powder Wagon, the Pikeman, the band's own voices) and played about 4 to 6 dB louder
  than every other voice. And **the Brood's announcer** sits 4 dB over the Crown's and the Clockwork's.
- **The harshest sounds are the Brood's small high calls** (the Hatchlings, the Skywing, the Spitter's spit, the
  growth sounds: cocoons, moults, uprooting) **and the Clockwork's bright clangs and ticks** (the Ticking Owl, the
  Escapement and the Light Works picks, the Pendulum, the Springer's landing, the Clock Soldier's blow). 47 game sounds
  scored 90 or more out of 100 for stridency.
- **The mix was recorded from the game's own sound output**, as a player hears it, in seven situations (a small
  skirmish, a big battle, a Brood swarm, a Clock Soldier mirror, a band playing, campaign dialogue over a battle, the
  main menu). In five of the six battles **the sound reached full scale and clipped** (up to 316 clipped samples a
  minute in the Brood swarm): nothing limited the sum of many sounds.
- **Unit voices drown in a big battle**: in the big battle a voice answering the player was hard to make out for 71%
  of the time it spoke. What drowned it most was not the fighting but **the attack alarm** (3 seconds long, the
  loudest sound of the game) and the announcer that follows it.
- **The music is far under the fight**: by default it is heard about 12 dB under the effects, and in a big fight 13
  to 28 dB under them. That comes from the music slider's default (half) on top of the level table, which already
  levels every sound to the music at full slider.
- **Built** (Settings > SOUND > AUDIO MIX: CLEARER, the default; AS BEFORE plays the game exactly as it sounded):
  a limiter on the master bus, the 56 missing voice levels, 69 softened sounds, the Brood announcer and the alarm
  brought into line, a FIGHT BUS that is turned down while something must be understood, the announcer waiting its
  turn instead of cutting itself off, far sounds no longer taking the places of near ones, and a crowd of one sound
  coming in softer. Measured before and after the same way (the table in part 2).
- **Left for the owner** (part 5): the music against the effects, the alarm's length, more takes for the most
  repeated sounds, separate volume sliders, a loudness standard for new sounds.

## How it was measured

The tools, all in tools/audio/:

- `audio_study.py` measures every file: its loudness (integrated, and its loudest moment: the loudest 400 ms,
  ear-weighted, which is what the ear takes as "how loud" for a short sound), its sample and true peak, clipping,
  length, its spectrum in six bands, the **presence share** (the energy in 2 to 5 kHz plus half of 5 to 10 kHz),
  the **rasp** (how much the 2 to 5 kHz band buzzes or rattles at 20 to 150 Hz), the **edge** (the steepest rise in
  5 ms), and its level in the game: its loudest moment plus its level in the table, against the music as it is heard.
  A **stridency score** from 0 to 100 adds the four: presence (45 points), rasp (15), edge (15) and how far it is
  played over the music (25). Results: docs/audio_study/library_before.csv and library_after.csv, with summaries and
  three charts.
- `mix_play.gd` (with `mix_play.sh`) plays a battle with its sounds and music, under the engine's movie writer, which
  mixes the sound frame by frame in game time: the recording is exactly the game's own sound output. It also writes
  down every sound player each frame (which file, its level, pitch and bus) and every fight sound the game tried to
  play and what became of it (played, too soon after the same sound, over the cap, too far, behind the fog, no free
  player). A pretend player picks and orders units every 2.5 seconds (so their voices answer), an attack alarm and
  the announcer come every 15 seconds (together: in the game the announcer waits 3.1 seconds after the alarm, so the
  recordings are a little harsher on the voices than a real game), and in two scenarios a band plays or a campaign line is spoken every 12 seconds.
- `mix_analyse.py` rebuilds each kind of sound as its own track from those notes (music, fight effects, unit voices,
  announcer and alerts, band, dialogue, interface) and checks the tracks add up to the real recording (they follow it
  with a correlation of 0.93 to 1.0, within half a dB). Then it measures the whole and each part, which sounds take
  the most of the loudness, how many play at once, and **masking**: for every voice, announcer line, alert and
  dialogue line, how far it stands above everything else in the speech band (1 to 4 kHz), and for what share of its
  time it stands less than 3 dB above it (hard to make out).
- `music_check.py` measures every music piece; `mix_table.py` makes the before and after table.

The recordings' small results (numbers and a loudness chart per scenario) are in docs/audio_study/mix/old/ and
docs/audio_study/mix/new/.

## 1. The sound library

**How loud each kind of sound is played**, against the music as it is heard by default (Music.VOL at -8 dB and the
music slider at half: the music is heard at about -27 LUFS). Numbers are medians; "spread" is the gap between the
quietest tenth and the loudest tenth.

| kind | files | over the music | spread | presence share | stridency (old, new) | loudest true peak |
|---|---|---|---|---|---|---|
| ambience | 6 | -4.2 dB | 1.0 dB | 0.00 | 21, 21 | -20.0 dB |
| interface | 15 | +8.9 dB | 10.0 dB | 0.14 | 38, 38 | -1.4 dB |
| bugle and recruit calls | 11 | +9.0 dB | 1.3 dB | 0.09 | 33, 33 | -3.4 dB |
| horse | 5 | +10.5 dB | 3.7 dB | 0.34 | 66, 66 | -1.0 dB |
| alerts and refusals | 17 | +11.1 dB | 4.6 dB | 0.08 | 53, 53 | +0.1 dB |
| other effects | 37 | +11.1 dB | 4.6 dB | 0.06 | 51, 51 | +2.5 dB |
| taunts | 24 | +11.1 dB | 1.7 dB | 0.04 | 43, 43 | -2.3 dB |
| building picks | 38 | +11.2 dB | 5.8 dB | 0.16 | 56, 56 | -1.0 dB |
| unit voices | 340 | +11.4 dB | 4.7 dB | 0.06 | 51, 51 | -0.7 dB |
| work | 30 | +11.5 dB | 5.3 dB | 0.34 | 68, 68 | -0.1 dB |
| buildings, production, Brood growth | 36 | +11.8 dB | 4.2 dB | 0.24 | 64, 62 | +1.2 dB |
| fight: attacks and hits | 121 | +11.8 dB | 5.3 dB | 0.23 | 62, 62 | +1.6 dB |
| announcer | 61 | +11.9 dB | 5.5 dB | 0.04 | 48, 48 | -0.3 dB |
| deaths and collapses | 75 | +12.1 dB | 2.9 dB | 0.15 | 57, 57 | -0.5 dB |
| band | 22 | +13.8 dB | 6.5 dB | 0.20 | 50, 50 | -1.0 dB |
| campaign voice | 1227 | +15.6 dB | 3.7 dB | 0.04 | 46, 46 | +0.7 dB |

What it says:

- **Every kind of game sound sits about 11 to 12 dB over the music** (the interface a little lower). The level table
  makes each sound's loudest moment match the music's loudest moment minus 8 dB, as the music would be at full
  slider. The music slider starts at half (the owner turned it down, the music "sat too loud over the game sounds"),
  which is another 6 dB. So by default every effect is about 12 dB over the music, and when several play at once,
  more.
- **The campaign's dialogue is the loudest kind** (+15.6 dB), which suits it: it is the one thing that must be heard.
  It has no level table of its own; its lines are consistent (spread 3.7 dB).
- **The voices without a level** (56 files, all of the Dragoon, the dismounted riders, the Mortar, the Messenger, the
  Powder Wagon and the Pikeman, and 8 of the band's own voices) played at the file's own level: about 4 to 6 dB louder
  than the other voices. They now have levels (SoundMix.ADDED), made the same way as the rest.
- **The Brood's announcer** (the scientist, Lindqvist's voice) is +15.6 dB over the music, the Crown's herald +11.7
  and the Clockwork's announcer +11.2: his voice is bright, and the level table measures plain loudness, not
  ear-weighted loudness, so it left him 4 dB too loud. The study's mix takes him down 4 dB.
- **The faction sounds sit together** (fight sounds, deaths and voices are within about a dB of each other between
  the factions), with one exception: **the Clockwork's fight sounds and work sounds are the most strident** (median
  presence share 0.34 and 0.47 against the Crown's 0.07 and the Brood's 0.16): they are cut from bright clangs, ticks
  and ratchets, whose ring is mostly at 6 to 9 kHz.
- **Peaks**: 11 files have true peaks over 0 dBFS (the old Tesla attacks, the old hatch, the old musket, the Brood's
  research chime, two campaign lines); one file truly clips (campaign/linnea_call, 24 clipped runs). None of them is
  heard often, and the new limiter catches them.
- **Repetition**: 200 of the 434 sound families have one take only. The most played sounds in the recordings: the
  Clock Soldier's blow (185 times in the recordings, 3 takes), the Musketeer's shot (137 times, 2 takes), the
  Springer's attack (134 times, 2 takes), the Clock Soldier's death (74, 2 takes), the Pikeman's blow (70, 3 takes).
  Two or three takes heard 50 to 160 times a minute are heard as one sound repeating.

### The most strident game sounds (score 0 to 100), the old mix and the study's

| sound | kind | presence share (old, new) | rasp | over the music (old, new) | score (old, new) |
|---|---|---|---|---|---|
| brood/cocoon_split_2 | buildings, production, Brood growth | 0.69, 0.46 | 0.38 | +14.5, +13.5 dB | 100, 90 |
| brood/research | buildings, production, Brood growth | 0.66, 0.53 | 0.64 | +14.5, +13.5 dB | 100, 95 |
| voice/ticking_owl/move_3 | unit voices | 0.62, 0.40 | 0.37 | +13.6, +12.6 dB | 100, 85 |
| voice/ticking_owl/move_2 | unit voices | 0.67, 0.47 | 0.38 | +13.6, +12.6 dB | 100, 88 |
| brood/moult_1 | buildings, production, Brood growth | 0.61, 0.44 | 0.35 | +13.6, +12.6 dB | 99, 86 |
| voice/hatchlings/attack_1 | unit voices | 0.64, 0.37 | 0.46 | +12.2, +11.2 dB | 99, 81 |
| brood/uproot_1 | buildings, production, Brood growth | 0.74, 0.45 | 0.32 | +13.7, +12.7 dB | 99, 87 |
| voice/ticking_owl/select_2 | unit voices | 0.62, 0.39 | 0.37 | +14.2, +13.2 dB | 98, 80 |
| combat/spitter_attack_2 | fight: attacks and hits | 0.65, 0.59 | 0.56 | +12.4, +11.4 dB | 98, 96 |
| combat/spitter_attack_1 | fight: attacks and hits | 0.59, 0.51 | 0.32 | +13.2, +12.2 dB | 98, 93 |
| voice/hatchlings/move_1 | unit voices | 0.61, 0.33 | 0.69 | +10.5, +9.5 dB | 98, 76 |
| voice/spitter/attack_1 | unit voices | 0.61, 0.54 | 0.29 | +13.4, +12.4 dB | 98, 92 |
| clock/select_building | building picks | 0.60, 0.29 | 0.55 | +14.5, +13.5 dB | 97, 70 |
| voice/skywing/select_2 | unit voices | 0.55, 0.28 | 0.41 | +12.7, +11.7 dB | 97, 75 |
| voice/hatchlings/move_3 | unit voices | 0.69, 0.37 | 0.66 | +10.0, +9.0 dB | 96, 77 |
| voice/skywing/attack_1 | unit voices | 0.57, 0.33 | 0.38 | +12.6, +11.6 dB | 96, 77 |
| select/escapement_1 | building picks | 0.63, 0.48 | 0.40 | +15.3, +14.3 dB | 96, 87 |
| select/escapement | building picks | 0.66, 0.46 | 0.37 | +15.5, +14.5 dB | 96, 86 |
| voice/hatchlings/attack_2 | unit voices | 0.55, 0.28 | 0.45 | +12.0, +11.0 dB | 95, 73 |
| voice/hatchlings/move_2 | unit voices | 0.61, 0.36 | 0.52 | +10.8, +9.8 dB | 95, 76 |

The Brood's research chime and the Clockwork's building pick are the old synthesised sounds (make_sfx2.py); they are softened too. The Spitter's spit moved least: it is a hiss, mostly noise up high.

### The loudest in the game (over the music, at the middle of the screen)

| sound | kind | over the music (old, new) | its level in the table (old) |
|---|---|---|---|
| voice/announcer/brood/building_lost | announcer | +18.2, +14.2 dB | -0.3 dB |
| select/boiler | building picks | +17.7, +17.7 dB | +1.9 dB |
| voice/steam_walker/select_3 | unit voices | +17.7, +17.7 dB | +2.9 dB |
| work/boiler | work | +17.6, +17.6 dB | +1.8 dB |
| voice/announcer/brood/no_supply | announcer | +17.6, +13.6 dB | -0.2 dB |
| voice/mortar/attack_1 | unit voices | +17.3, +11.5 dB | none (0 dB) |
| voice/band/move_1 | unit voices | +17.1, +10.8 dB | none (0 dB) |
| voice/dragoon/attack_1 | unit voices | +16.7, +10.4 dB | none (0 dB) |
| voice/messenger/move_1 | unit voices | +16.7, +11.2 dB | none (0 dB) |
| voice/dragoon/select_3 | unit voices | +16.6, +10.9 dB | none (0 dB) |
| voice/pikeman/select_2 | unit voices | +16.6, +10.2 dB | none (0 dB) |
| voice/announcer/brood/no_res2 | announcer | +16.4, +12.4 dB | -0.3 dB |

The Steam Walker and the boiler belong to the shelved Clockwork Line roster (not in a normal game).

### The quietest

| sound | kind | over the music |
|---|---|---|
| campaign/off_beat | other effects | -2.5 dB |
| combat/netter_hit_2 | fight: attacks and hits | +1.6 dB |
| ui/chat | interface | +2.3 dB |
| voice/grub/select_3 | unit voices | +2.9 dB |
| voice/grub/select_2 | unit voices | +3.0 dB |
| voice/grub/move_3 | unit voices | +3.1 dB |
| voice/grub/move_2 | unit voices | +3.2 dB |
| voice/grub/move_1 | unit voices | +3.3 dB |
| ui/slider | interface | +3.4 dB |
| voice/grub/select_1 | unit voices | +3.9 dB |

The Grub is quiet on purpose (it is picked all game long: make_mix.py's OFFSET), so are the chat tick and the slider; the Netter's second hit is 5 dB under its first, the most uneven pair of takes in the game.

Charts: docs/audio_study/loud_v_harsh_before.png (every sound: how loud against how strident),
loud_by_category_before.png, spectrum_by_category_before.png, and the same _after.

## 2. The mix in play

Seven recordings of a minute each, the old mix and the study's mix (Settings > SOUND > AUDIO MIX), on the same
battles (the same armies, map and seed; the fights are not identical to the frame, so small differences are noise).

| scenario | mix | loudness (LUFS) | true peak | samples at full scale | most at once | effects over music | unit voices over the fight: margin, hard to hear | unit voices over everything | announcer over the fight | dialogue over the fight | fight sounds dropped by the cap |
|---|---|---|---|---|---|---|---|---|---|---|---|
| small skirmish (16 a side) | old | -16.4 | +0.0 dB | 6 | 13 | +16.1 dB | +10.6 dB, 22% | +6.1 dB, 44% | +33.9 dB, 8% | - | 0 |
|  | new | -17.2 | -1.5 dB | 0 | 12 | +13.9 dB | +17.8 dB, 38% | +0.4 dB, 56% | +43.7 dB, 5% | - | 1 |
| big battle (Crown v Clockwork, 100 a side) | old | -15.0 | +0.4 dB | 31 | 19 | +13.5 dB | +2.1 dB, 57% | -1.5 dB, 71% | +11.3 dB, 26% | - | 151 |
|  | new | -16.6 | -1.0 dB | 0 | 17 | +21.8 dB | +9.3 dB, 42% | -1.6 dB, 56% | +22.4 dB, 4% | - | 197 |
| Brood swarm (100 a side v Crown) | old | -13.2 | +0.6 dB | 316 | 16 | +19.4 dB | +1.8 dB, 51% | +1.1 dB, 51% | +6.1 dB, 45% | - | 217 |
|  | new | -17.1 | -1.0 dB | 0 | 16 | +14.9 dB | +11.7 dB, 14% | +9.4 dB, 14% | +2.1 dB, 58% | - | 179 |
| Clock Soldier mirror (100 a side) | old | -11.8 | +0.6 dB | 192 | 17 | +27.9 dB | +1.0 dB, 57% | +0.3 dB, 63% | +9.5 dB, 33% | - | 38 |
|  | new | -15.9 | -0.7 dB | 0 | 16 | +24.2 dB | +6.7 dB, 5% | +5.8 dB, 21% | +17.5 dB, 17% | - | 22 |
| band playing (Crown v Crown, 60 a side) | old | -18.8 | -0.5 dB | 0 | 11 | +26.3 dB | -8.8 dB, 87% | -9.4 dB, 89% | - | - | 0 |
|  | new | -19.9 | -2.0 dB | 0 | 11 | +31.9 dB | -1.8 dB, 70% | -2.0 dB, 75% | - | - | 0 |
| campaign dialogue over a battle | old | -15.7 | +0.2 dB | 8 | 15 | +17.4 dB | +18.0 dB, 6% | +18.0 dB, 6% | - | +16.7 dB, 4% | 65 |
|  | new | -15.9 | -0.9 dB | 0 | 14 | +25.8 dB | +18.0 dB, 6% | +18.0 dB, 6% | - | +24.3 dB, 4% | 48 |
| main menu | old | -30.3 | -15.7 dB | 0 | 0 | - | - | - | - | - | 0 |
|  | new | -30.3 | -15.7 dB | 0 | 0 | - | - | - | - | - | 0 |

![old against new](audio_study/mix_before_after.png)

What the study's mix changed, in play:

- **No clipping anywhere**: true peaks at -0.7 to -2.0 dB, no sample at full scale (was up to 316 a minute).
- **The battles are 1 to 4 LU quieter as a whole** (the Brood swarm -13.2 -> -17.1, the Clock Soldier mirror -11.8 ->
  -15.9): the crowd softening and the Fight bus take the wall off, nothing that matters got softer.
- **Unit voices stand clear of the fight**: their margin over the fighting rose in every battle (big battle +2.1 ->
  +9.3 dB, Brood swarm +1.8 -> +11.7, Clock Soldier mirror +1.0 -> +6.7, small skirmish +10.6 -> +17.8); with a band
  next to the camera from -8.8 to -1.8 (the band now steps back too, but it is music in the same band of the ear).
- **The announcer over the fight**: big battle +11.3 -> +22.4 dB, Clock Soldier mirror +9.5 -> +17.5, small skirmish
  +33.9 -> +43.7. The Brood swarm went the other way (+6.1 -> +2.1): there the player is the Brood, whose announcer is
  now 4 dB lower like the other two, among a hundred Spitters, whose spit and hits sit right in the speech band. Five
  lines a minute is a small sample; it is still the case to watch (proposal 13, an ANNOUNCER slider).
- **Campaign dialogue**: +16.7 -> +24.3 dB over the fight (the Fight bus 9 dB down under a line).
- **The Clock Soldier's blow** was 32% of all the sound in the mirror, now 17.5%.
- Two columns are noise and should not be read as changes: "unit voices over everything" depends on whether a pick
  happened to fall on the alarm or the announcer (in the small skirmish it did more often in the new run), and
  "effects over music" moves with whichever music piece the game happened to pick and where in it the minute fell.
- The main menu is the same (only the music plays there).


How to read it: **loudness** is the whole minute (LUFS); **true peak** over 0 dB and **samples at full scale** mean
clipping (crackle); **effects over music** is the median gap while both sound; for the voices, the announcer and the
dialogue, the **margin** is how far they stand above everything else in the speech band, and **hard to hear** the
share of their time they stand less than 3 dB above it. The margin "against the fight alone" (without the alarm and
the announcer) is in each scenario's JSON (`fight_snr_median`).

What the old mix does in a battle:

- **It clips in five of the six battles**: true peaks of +0.0 to +0.6 dBFS and 6 to 316 samples at full scale a
  minute (the band scenario, the quietest, peaked at -0.5). With 15
  to 19 sounds at once, each played 11 to 12 dB over the music, the sum goes over full scale. Nothing on the buses
  limited it. (A clipped sample is the "crackle" a player hears; the owner's "glitching" of a late battle was the
  shared players, fixed in 0.35.15, but the clipping is a second, smaller cause of the same crackle.)
- **The cap does most of the thinning**: in the big battle 27% of the fight sounds tried were dropped by the cap (at
  most 6 new fight sounds in a quarter of a second), in the Brood swarm 217 of 963 tries; the gap per sound (the same
  sound not again within 40 to 1,500 ms) drops more still (442 in the big battle, 1,169 in the Clock Soldier mirror).
  The pool of 24 players almost never runs out (0 to 6 drops a minute). So the din is held back mostly by the cap and
  the gaps, which is right.
- **What dominates**: in the small and big fights the attack alarm (ui/alert_all) alone was 28 to 43% of all the sound
  but the music; in the Clock Soldier mirror the Clock Soldier's blow was 32% and its death 21%.
- **What is masked**: unit voices answering the player were hard to make out for 44% of their time in a small
  skirmish, 71% in the big battle and 63% in the Clock Soldier mirror; the announcer for 46% in the Brood swarm and
  67% in the Clock Soldier mirror. Campaign dialogue was clear (4% hard to hear): it is loud.
- **The music**: by default 13 to 28 dB under the fight effects; a band near the camera ducks it a further 12 dB, so
  in the band scenario it sat at -43 LUFS, out of hearing.
- **The main menu** sits at -30 LUFS (the overture alone), a battle at -12 to -19 LUFS: a player who sets his volume
  at the menu gets a match 12 to 18 dB louder.

## 3. The cacophony avoider today

How the old prioritiser works (scripts/sfx.gd, docs/late_game_sound.md):

1. **The fog**: a sound at a spot the player's side cannot see is not heard.
2. **The gap**: the same sound does not start again within its gap (40 ms by default, 100 to 1,500 ms for the
   fighting sounds that repeat).
3. **Three tiers**: 3 is the interface, the alarms, refusals and the announcer; 2 the unit voices, building picks,
   horse calls and the bugle; 1 everything else (the fight).
4. **The cap**: at most 6 new fight sounds (tier 1) in any quarter of a second. Tiers 2 and 3 are never capped.
5. **The duck**: a tier 2 or 3 sound makes the fight sounds that START in the next 1.2 or 1.8 seconds 5 dB softer.
6. **Distance**: a fight sound is 2 dB softer at the middle of the screen and a further 1 dB every 110 screen pixels;
   past 1,100 pixels it is not played.
7. **The pool**: 24 players for fight sounds, at most 4 copies of one sound; when full, the quietest (counting how
   far it is through) gives way. Unit voices have one player of their own (a voice already speaking: the new one is
   not said); the announcer has one (a new line cut off the line speaking).
8. **Levels**: the level table brings every file to the music's loudness; the band ducks the music 12 to 16 dB.

Where it fails, by the recordings and by reading the code:

- **Nothing limits the sum**, so a big fight clips (part 2).
- **The duck only touches sounds that start after the voice.** A musket shot lasts 1 to 1.4 seconds; the shots
  already ringing when a voice starts keep their full level. And the announcer's own lines did not duck the fight at
  all (only the alarm's sound did). In the big battle unit voices were hard to make out 71% of their time.
- **The alarm is loud and long** (3 seconds, +13.7 dB over the music) and comes just before the announcer and while
  the player is ordering his men: it is the main thing drowning the voices.
- **A sound too far off to be heard still took a place**: the old code counted the sound in the cap and started its
  gap, then found it was over 1,100 pixels away and dropped it. So a far sound silenced a near copy of itself for its
  gap, and took one of the six places of the instant. In the Brood swarm 98 sounds a minute were dropped that way.
- **No difference between the fight you look at and a fight off to the side** in the cap: the first six of an instant
  win, wherever they are.
- **A crowd of one sound stacks**: up to 4 copies of the Clock Soldier's blow ring at full level together, 160 of them
  a minute; that is the "wall".
- **An announcer line could cut the one before** (none did in these recordings, but the code allowed it: a "building
  done" right after "your base is under attack" cut it off mid-word).
- **Campaign dialogue did not hush the fight** at all; it is simply loud.
- **Few takes**: the most repeated fight sounds have 2 or 3 takes (part 1).

## 4. The music

All 118 pieces measured (docs/audio_study/music.csv); 62 are ticked by default (every ElevenLabs piece, Music.BEST,
and the stings, hub and mission pieces).

- **The pieces are even**: every ticked battle, calm and menu piece is between -15.7 and -12.8 LUFS, loudness range 8.8
  to 9.5 LU (the music mix pass of 2026-11-28 did that). True peaks at most -1 dBTP. Sub-bass under a quarter.
- **The ticked "open" pieces** (the ones that start a match) are the widest: loudness range 14.3 LU, their quiet tenth
  at -26 LUFS. In the game that is -40 LUFS: a match's first minutes are often heard as silence under the first
  fighting. The widest are brood_battle_18 (20.8 LU, quiet parts at -39), brood_battle_14 (18.8) and the overtures
  menu_12 and menu_13 (18.4 and 16.8).
- **The skirmish pieces** (ElevenLabs) are 1.5 LU quieter than the battle pieces (-14.5 against -13.0): the lighter
  fighting music is also quieter, which fits.
- **Against the effects**: in game the music is heard at about -27 LUFS, the fight at -12 to -19 LUFS. In a small
  skirmish the music is still there under the shots (13.6 to 16 dB under); in a big fight it is gone (up to 28 dB
  under in the Clock Soldier mirror). Whether that is wrong is the owner's taste: in a big fight the fight is the
  music. But the battle pieces are written for big fights, and they are not heard in them.
- **Transitions**: the cross-fade is 2.5 seconds, the battle music comes in at a heat of 7 and leaves at 1.5 after a
  calm; nothing measured there is wrong.

## 5. The plan

Ranked by what it gives for what it costs. BUILT = in this branch, behind Settings > SOUND > AUDIO MIX.

| # | change | expected gain | effort | state |
|---|---|---|---|---|
| 1 | **A limiter on the master bus** (ceiling -1 dB, fast release) | no clipping or crackle in any fight, whatever piles up | tiny | BUILT |
| 2 | **Levels for the 56 voice files the table lacked** (make_mix.py --missing; ADDED) | every unit answers at the same level | tiny | BUILT |
| 3 | **THE FIGHT BUS**: the fight's sounds (and the band) on a bus of their own, turned down 7 dB while a voice, the bugle, a horse, the alarm or the announcer speaks, 9 dB under a campaign line; down in a tenth of a second, back over about one | voices and the announcer heard over the fight, the ringing shots hushed too, no pumping on clicks | small | BUILT |
| 4 | **Soften the harshest 69 sounds** (a dip at 3.2 kHz and a little less top, loudness kept less 1 dB; the old files kept in assets/audio_orig/) | the Brood's small calls and the Clockwork's clangs less piercing; presence share 0.60 -> 0.39 | small | BUILT |
| 5 | **The alarm 3 dB lower; the Brood's announcer 4 dB lower** (Sfx.TRIM) | the alarm still as loud as any sound, no longer the loudest; the three announcers level | tiny | BUILT |
| 6 | **Far sounds dropped first** (not taking the cap's places or starting their gap) | the fight you look at heard first | tiny | BUILT |
| 7 | **The cap split**: sounds off the middle of the screen (over 450 px) get at most 4 of the 6 places | the fight you look at keeps two places in a busy instant | tiny | BUILT |
| 8 | **A crowd of one sound comes in softer**: 1.5 dB softer for each copy still ringing (at most 4.5 dB) | 160 blows a minute are a clatter, not a wall; the first blow of a fight at full level | tiny | BUILT |
| 9 | **The announcer waits**: a line said while another speaks waits for it (only the newest, at most 4 s); victory, defeat and the pause still cut in | no line cut off mid-word | tiny | BUILT |
| 10 | **The music against the effects** (owner's taste): (a) the level table aimed at the music at its default slider (all effects 6 dB softer, the SOUND slider's default raised so a player at default hears the same), or (b) the music slider's default at 0.7 (+3 dB), or (c) the battle pieces 3 to 4 dB up when the heat is high (a "fight music" lift) | the music heard in fights | small | PROPOSED |
| 11 | **The alarm shorter**: 1.5 s instead of 3 (tools/audio/make_alert_all.py) | the voices and the first announcer word clear of it | small | PROPOSED |
| 12 | **More takes for the most repeated sounds**: 4 to 5 takes of the Clock Soldier's blow and death, the Springer's attack, the Musketeer's shot, the Pikeman's blow (the generators cut them from the same recordings) | less "the same sound again" | medium (listening) | PROPOSED |
| 13 | **Separate volume sliders**: VOICES, ANNOUNCER, FIGHT, INTERFACE (the Fight bus is the first of them) | each player sets his own balance | medium | PROPOSED |
| 14 | **A loudness standard for new sounds** (below) | the table stays even as sounds are added | tiny (a rule) | PROPOSED |
| 15 | **The "open" pieces' quiet starts**: a gentler fader ride on the widest (brood_battle_18, brood_battle_14, menu_12, menu_13) | the start of a match not silent | small | PROPOSED (mix pass rule, the owner's pieces) |
| 16 | **The menu and the match closer in loudness**: the menu's music up 4 to 6 dB, or the match's effects down (with 10) | no jump in loudness entering a match | small | PROPOSED |
| 17 | **De-ess the campaign dialogue**: no need now (presence share 0.04, the clearest kind) | - | - | NOT NEEDED |

**The loudness standard for new sounds** (proposed, item 14): every new effect or voice file has its loudest moment
(400 ms, ear-weighted) between -18 and -14 LUFS and a true peak at most -1 dBFS; a sound heard more than once a minute
has a presence share under 0.45 (else it goes through tools/audio/soften.py) and at least 3 takes; after adding files,
`python3 tools/audio/make_mix.py --missing` gives them their levels without touching the hand-tuned ones; then
`python3 tools/audio/audio_study.py --only <its folder>` shows where they sit.

## What was built

All of it is in the study's mix, ON by default (Settings > SOUND > AUDIO MIX: CLEARER). **AS BEFORE** plays the game
exactly as it sounded before the study: the old files (from assets/audio_orig/), no ADDED levels, no trims, no limiter,
no Fight bus, the old 5 dB duck on new sounds, the announcer cutting itself off, far sounds counted.

- **scripts/sfx.gd**: `Sfx.new_mix()`, `apply_mix()` (the limiter on the master bus, the Fight bus), `FIGHT_BUS` and
  its duck (`duck_target`, `_process`: VOICE_DUCK 7 dB, LINE_DUCK 9 dB, down 80 dB a second, up 9 dB a second;
  `_speaking` marks what must be understood: unit voices, calls, horses, the alarms, the announcer; not clicks or
  building picks), `hold_for_line` (CampaignVoice.play calls it), `TRIM` (the Brood announcer -4 dB, the alarm -3 dB),
  `ORIG` (the old files), the far-first and FAR_CAP rules, `CROWD_DB` and `_live_copies`, the announcer's waiting
  line (`URGENT`, `PENDING_MS`, `_say`, `_announcer_free`), and `Sfx.trace` for the tools.
- **scripts/band_sound.gd**: the band plays on the Fight bus in the study's mix (it steps back under voices too).
- **scripts/sound_mix.gd**: `ADDED`, the 56 voice levels (tools/audio/make_mix.py --missing).
- **tools/audio/soften.py**, called by make_brood_sounds.py, make_clockwork_sounds.py and make_sfx2.py as they write:
  69 files softened (the list is in soften.py: any prefix and how much); the unsoftened file is written to
  assets/audio_orig/. `SOFTEN=0` makes the old sounds again. The other files these generators make came out
  bit-for-bit the same.
- **Settings** (scripts/settings.gd `audio_mix`, saved), the row and its explanation in Settings > SOUND
  (scripts/main.gd; pt/es in tools/i18n/87_audio_study.txt).
- **scripts/music.gd**: `amb_path` (the landscape loop's file, for the tools).
- **Tests**: tools/test_audio_mix.gd (new: the switch both ways, the limiter, the levels, the old files, the
  announcer's waiting line, the far sound, FAR_CAP, the Fight bus and its duck, the crowd). test_sound_pool,
  test_clockwork_sounds, test_brood_sounds, test_music_anthem, test_music_featured, test_music_mix,
  test_music_roles, test_band_music and test_marching_band pass. test_fog_sound_amove (2 tooltip checks) and
  test_music_clock (the piece count) and test_marching_band_match (the Crown computer never trains its musicians:
  2 checks) fail the same way on main.

**Before and after, the library** (the 69 softened files, medians): presence share 0.60 -> 0.39, stridency 92 -> 81,
their loudest moment 1 dB lower. Game sounds scoring 90 or more: 47 -> 13. The 56 levelled voices: +14.8 dB over
the music -> +10.8 (the loudest of them +17.3 -> +12.6); all unit voices now within 2.8 dB of each other (the
tenth to the ninetieth, was 4.7 dB).

**Before and after, in play**: the table in part 2.

## Claude's choices (for the owner to confirm)

1. **The switch is a Settings row, ON by default** (CLEARER / AS BEFORE), not a match switch, so the owner can
   compare by ear in any game. If he likes the new mix, the row can go and the old code with it.
2. **The limiter is on the master bus, ceiling -1 dB**: the music never reaches it (its peaks sit 14 dB lower in the
   game), so it only acts when the effects pile up.
3. **7 dB under a voice, 9 under a campaign line**, against the old 5 under a voice (and none under the announcer or
   a line). Down in about a tenth of a second, back in about a second: a click or a building pick does not duck.
4. **The alarm 3 dB lower, not shorter**: the shorter alarm is a new sound (the owner chose this one), so it is
   proposal 11.
5. **The softening is a gentle EQ, not a new sound**: the presence band dipped 3 to 5 dB at 3.2 kHz and the top half
   as much, the loudness brought back to 1 dB under the old. The list was picked by the stridency score among the
   sounds heard often; the alarms and refusals were left out (they must cut through). The Spitter's spit moved least
   (it is a hiss: noise up high).
6. **FAR_CAP 4 of 6 beyond 450 pixels**: in these recordings the camera was on the fight, so it rarely changed
   anything; it is for the fight at the edge of the screen while you look at another.
7. **The crowd softening 1.5 dB a copy, at most 4.5**: a copy still ringing counts while it is less than two thirds
   through (its tail does not count).
8. **The band's voices and the Winder's work loops**: the band's voices (assets/voice/band) got levels like the other
   voices; the band's music files (assets/audio/band) and the Winder's work loops were left as they are (BandSound sets
   its own levels; the Winder's loops are quiet on purpose under the fight). The campaign's story sounds and the chat
   tick were left too.

9. **The band steps back under voices too** (it plays on the Fight bus in the study's mix): with a band beside the
   camera the voices were 9 dB under it; the band is music, but music under speech is ducked in every game. Its own
   duck of the game music (12 to 16 dB) is unchanged.
10. **The headless tests end with "Aborted" (exit 134) after printing their result**: the same happens on main (the
   game's shutdown after Settings.load_all in a tool); the results printed before it are the ones that count.

## Owner decisions waiting

- Item 10: the music against the effects (a, b, c or as it is).
- Item 11: a shorter alarm.
- Items 12, 13, 15, 16: more takes, separate sliders, the open pieces, the menu's loudness.
- Listen to CLEARER against AS BEFORE in a big battle, especially the Clockwork and the Brood's flyers.

## How to run it again

    python3 tools/audio/audio_study.py --tag after --trim          # the library (docs/audio_study/library_after.csv)
    GODOT=godot MIXARGS=mix:old tools/audio/mix_play.sh /tmp/mix/old # the seven recordings, the old mix
    GODOT=godot MIXARGS=mix:new tools/audio/mix_play.sh /tmp/mix/new # ... and the study's mix (xvfb-run and ffmpeg)
    python3 tools/audio/mix_table.py /tmp/mix/old /tmp/mix/new --copy docs/audio_study/mix
    python3 tools/audio/music_check.py                              # the music
    godot --headless --fixed-fps 30 --script res://tools/test_audio_mix.gd

A minute of a 100-a-side battle takes about 6 to 8 minutes to record on a machine without a graphics card.
