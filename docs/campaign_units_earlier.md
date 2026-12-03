# Every unit by the end of Act 2 (job campaign-units-earlier)

The owner, 2026-12-03 09:28-09:29: "all units should be introduced as fast as possible", and "do the campaign as well".
The agreed plan: EVERY UNIT of every faction is met by the end of Act 2. Act 3 brings only research and upgrades.

This doc says what moved where and why, the story beats that come with it, the test and sim numbers, and Claude's
choices for the owner to confirm. EVERY LINE OF MISSION TEXT IS A PLACEHOLDER for the owner, as always. The Brood is never
a person: no creature has a name, a want or a plan in any new line.

## What moved, in one table

| unit or research | was | now | the mission |
| --- | --- | --- | --- |
| THE DRUMMER (Crown) | C10, e01 (Act 3) | C7, d09 | Between Two Fires |
| THE FIFER and THE PIPER (Crown: the full band) | C11, e03 (Act 3) | C9, d11 | The Siege of Concórdia (the column) |
| THE GREAT WINDER (Clockwork) | K8, e08 (Act 3) | K6, d07 | The Council of Gears |
| THE BRASS SERPENT and its gears (Clockwork) | K9, e13 (Act 3) | K7, d11 | The Siege of Concórdia (the city) |
| THE STORM CHALLENGER and UPDRAFT (Brood) | B8, e05 (Act 3) | B6, d08 | Down the Rivers |
| BIGGER CLUTCH (Raptors) and QUICK ROOTS (Brood research) | B6, d08 | B8, e05 (Act 3) | Up the Great River (planned) |

So after Act 2 each line has every unit of its faction. What is left for Act 3 is research only:

- the Crown: C12 (Flintlock, Caplock, Shot Pouch; the Mounted Missionary comes with them, a Missionary on a horse);
- the Brood: B8 (Bigger Clutch for Raptors and Hatchlings, Quick Roots) and B9 (Bigger Clutch for Spitters, Slither,
  Long Spit, Battering Horns, Swamp Mending);
- the Clockwork: NOTHING. It has only four researches in the game (Shield Wall, High Leap, Long Chain, the Owl), and all
  four come in Act 2. K8 and K9 stay on the ladder with nothing new, so their theatres keep the any-order kit (see
  Claude's choice 5).

e01, e03, e08 and e13 keep those units in their STORY; they just do not teach them any more.

## Why each one went where it went

- THE DRUMMER to d09. The army of Brazil marches through the sertão with the villages' people beside it. The Drummer's
  lesson is the pace of the people (it was e01's lesson): here it is the same lesson where it first makes sense. Tiago,
  an orphan of the first village, takes up the drum the army carried with nobody to beat it.
- THE FIFER and THE PIPER to d11. A siege camp is where an army's band lives. The camp's band is Tiago's drum, Sergeant
  Ross's pipes and the fifer; the lesson is the BAND (the three together) and the SOLO when a sortie hits the earthworks.
- THE GREAT WINDER to d07, NOT d04. d04 already brings three things (the Clock Aviary, the Swift, and the dark land that
  only a flyer maps), and its Heavy Works is locked for most of the mission. d07 brings two researches only, and it is
  the right fight for the Great Winder: the city turns building by building, Clockwork against Clockwork, so the streets
  fill with brass wrecks of BOTH sides, and the Great Winder's SWEEP turns them into cogs. The plan allowed this ("if
  three new things is too much there, put it in d07_spring").
- THE BRASS SERPENT to d11's city side. The city (the solo pick and versus) already had the Spring Ballista and Long
  Chain; the Serpent is the city's masterpiece, and in the GROWN version it leads the great sortie, so the Crown's player
  meets it too.
- THE STORM CHALLENGER and UPDRAFT to d08. "The swarm comes down and OVER the rivers": the matured Hatchling is a flyer
  that bites the ground, and needs no shallows. Five new things in d08 was too many, so BIGGER CLUTCH and QUICK ROOTS went
  to Act 3's B8. PACK HUNT stays in d08 (its card is d08's lesson: catch Nazaré's people before the canoes).

## The story beats

### THE BAND

- p01 (the Prologue): at dawn after the night at the plantation, SERGEANT ANGUS ROSS of the Governor's company stands on
  the manor's steps and plays the pipes (a sound: Scotland the Brave on the pipes; no unit). Tomasz tells it; Fairleigh:
  "Play, Ross. Let them hear on the hill that we are still here." (tools/campaign/patch_p01_units_earlier.py patches the
  JSON, as the other p01 patches do.)
- d09: TIAGO, an orphan boy of the sertão, walks up to the column at the first village it reaches and picks up the drum.
  Ruggieri: "What is your name, boy? Tiago. Keep the people walking, Tiago. They will follow the noise." The people of
  the road walk slowly alone and at the army's pace beside the drum. Tiago is a hero of the mission (wounded, never
  killed: he is a child).
- d11: the camp's BAND: Tiago came south with the column; Ross, Fairleigh's old piper ("These pipes played for Lord
  Fairleigh at the farm in Virginia. They will play under this wall."); the FIFER is NED HOLLINS, the youngest of the
  Hollins boys (a child in p01) if p01 `families` was saved (the canon), else an orphan of the burnt farm who grew up with
  the army. All three are heroes. A band SOLO is asked for when the first machines reach the earthworks (and again at the
  heaviest sortie).
- e01 (built): Tiago's drum on the road to the coast (the Drummer unit is "tiago_drummer" now, a hero); the lesson is
  practice, no NEW card.
- e03 (planned, written into docs/campaign_act3_plan.md): RIDE OUT: the band plays GARRY OWEN as Fairleigh rides back down
  the road, then Ross alone plays THE MINSTREL BOY on the far bank as the column crosses (both tunes are in BandSound:
  pipes_garryowen, pipes_minstrel). RIDE WITH THEM: the band plays as the rearguard holds (the band's solo at the ford).
- e20 (planned): the band at Rome. HOLD ROME: on the walls at the Porta Pia through the last stand. SAVE THE FLOCK: at
  the head of the people on the road to Ostia, the drum setting the pace as at the São Francisco.

### THE BRASS SERPENT: seen first, built later

- d07: by the great spring's brake the honest masters find a drawing pinned to the wall: a serpent of linked gears with a
  biting head, the ink fresh. Hollweg: "I never drew this." (Nobody says who did: the machine's hand, unremarked, as the
  crates' plates in d04.)
- d11, GROWN (the city finished): the city's great sortie is led by a Brass Serpent. The Crown must stop it (the
  narrator: round shot and shells break gears off its tail). Ferrer: "Hollweg had found its drawing in his own tower,
  three years before, in a hand he did not know. Now the city had built it." The city's player (solo pick, versus) gets
  it, and its Heavy Works can make more (K7).
- e13 (planned): the guild builds ITS OWN. With a04 `broken` KEPT (the canon) it is made from the honest broken automata
  of Fürth ("they finally do some good"); MELTED: from the Machine's own wrecks, and smaller. With c01 `gate` PATTERN
  (Jakob's drawings saved) the guild's Serpents can LINK into a HYDRA; with PEOPLE they cannot (nobody kept the drawing
  of the link; small engine work: a story refusal of the LINK button).
- e20 HOLD ROME (planned): the Machine from the Alps brings its own HYDRA to the Porta del Popolo.

### THE GREAT WINDER and THE STORM CHALLENGER

- d07: the Nuremberg quarter's Great Winder is with the honest masters from the start. Ulrich says what it does early;
  45 seconds into the night the narrator says the streets are full of wrecks and that the Great Winder sweeps them into
  cogs while it stands idle.
- d08: the swarm's player starts with the STORM SIRE rooted by the forward Mother and two HATCHLINGS to MATURE (a line
  says so at 0:24). On the Barra's side (the default), waves 3, 4 and 5 and the great wave bring Storm Challengers
  straight over the river at the bluff (wave 3: one; wave 4: one unless d06 `brood_n` few; wave 5: two; the great wave:
  two; the same on every level). The first ones are told plainly: muskets up, the guns' canister reaches them. Valadares: "On the
  plateau the flyers were small. These have grown."

## What changed in the files

| what | where |
| --- | --- |
| the ladder | tools/campaign/roster_ladder.py: C7, C9, C10, C11, K6, K7, K8, K9, B6, B8 as in the table above; the NEW cards (en/pt/es) for the Drummer (rewritten for d09), Fifer, Piper, Great Winder, Brass Serpent, Storm Challenger, Updraft; Bigger Clutch and Quick Roots rewritten without d08's places; a rung with nothing new (e01) gets no card, no speaker and no trigger |
| d09 | tools/campaign/make_d09_mission.py: Tiago (spawned at the first village reached, follows Tomasz), the pace (SLOW_PACE 0.5 alone, PEOPLE_PACE 0.75 with the drum within DRUM_TILES 6), lines, objective text, `drummer` a hero |
| d11 | tools/campaign/make_d11_mission.py: the band (drummer, piper, fifer by p01 `families`; tag `band`, heroes), the band's lines and the SOLO prompts; GROWN: the Brass Serpent at the head of the great sortie (`serpent`), its lines for both sides |
| d07 | tools/campaign/make_d07_mission.py: the Great Winder at the camp, Ulrich's line, the SWEEP line; the serpent's drawing at the brake |
| d08 | tools/campaign/make_d08_mission.py: the Storm Sire and two Hatchlings for the swarm's player, its line; Storm Challengers in waves 3-5 (a new "air" route: straight at the bluff) and the great wave; the Barra's lines |
| e01 | tools/campaign/make_e01_mission.py: no NEW card; the Drummer is Tiago (a hero) |
| d10 | regenerated only (its allow-lists follow the ladder: the band in C8's kit, the swarm's B7 kit without Bigger Clutch / Quick Roots) |
| p01 | tools/campaign/patch_p01_units_earlier.py (Ross at dawn); its pt/es in tools/i18n/campaign/units_earlier.txt |
| roles | scripts/campaign/rebels.gd: tiago_drummer, ross_piper, ned_fifer, orphan_fifer (stand-in art: the units' own) |
| tests | tools/test_roster_ladder.gd (a rung with nothing new), test_campaign_d07/d08/d09/d11/e01.gd (the new pieces, cards, lines, the drum's pace, the band, the Serpent, the Storm Challengers) |
| sims | tools/sim_campaign_d09.gd (Tiago walks with Tomasz, never fights), sim_campaign_d11.gd (the band behind the west battery, a SOLO each when machines are within 8 tiles; prints `SIM band solos`), sim_campaign_d07.gd (the Great Winder behind the hall's yard at night) |
| docs | this doc; docs/campaign_roster_ladder.md (the line tables and the CHECKED TABLE); docs/campaign_act2_plan.md and docs/campaign_act3_plan.md; a note at the top of the d07, d08, d09, d11 and e01 build docs; docs/chatterbox_todo.md (the new spoken lines) |
| patch note | scripts/patch_notes.gd and tools/i18n/patch/notes.txt under 0.38.999 |

## Tests (Godot 4.7 headless, this branch)

Run one after another (they share the campaign's progress file), each sim in a user folder of its own:

| test | result |
| --- | --- |
| tools/test_roster_ladder.gd | 0 failures (e01's empty rung checked: no card, no speaker) |
| tools/test_campaign_d07.gd / d08 / d09 / d11 / e01 | 0 failures each (the new checks: the cards, Tiago and the drum's pace both ways, the band and its SOLO line, the fifer by p01, the Serpent at the head of the great sortie, the Great Winder, the serpent's drawing, the Storm Sire and the Hatchlings, the flyers in wave 3) |
| tools/test_campaign_d04 / d05 / d06 / d10.gd | 0 failures |
| tools/test_campaign.gd, test_campaign_save.gd (save and load of every mission), test_campaign_ironman.gd, test_campaign_heroes.gd, test_act3_engine0.gd (every order of the Act 3 rungs), test_war_map.gd | 0 failures |
| tools/test_campaign_m1.gd (p01) | 3 failures, THE SAME 3 ON main (two voice-file checks, the canister pointer headless): not this job's |
| no SCRIPT ERROR | every test's own "no script error in the whole run" check passes; the game boots (every test starts the main scene) |

THE SIMS (the bot plays; NORMAL unless said; "idle" = the longest stretch with nothing new, THE THREE RULES' 45 s).
"Before" is the mission's build doc (an older version of the game: the times also move with everything merged since);
"after" is this branch, one run each.

| mission, run | before | after |
| --- | --- | --- |
| d09 active first=clockwork | WON 4:58, people in the fort 16 of 16, idle 18 s | WON 5:00, 16 of 16, idle 18 s |
| d09 active EASY first=brood | WON 4:56, 16, idle 27 s | WON 5:01, 16, idle 21 s |
| d09 active HARD first=brood | WON 5:00, 16, idle 17 s | WON 4:56, 16, idle 11 s |
| d09 lazy (does nothing) | LOST 9:03 (the magazine) | LOST 7:01 (the magazine; the people never join, so the drum plays no part) |
| d11 FRESH EASY / NORMAL / HARD | WON 4:16 / 4:25 / 4:34; column 31 / 26 / 26 | WON 4:16 / 5:08 / 5:08; column 30 / 34 / 21 (the band counted); band solos 1 / 1 / 2; idle 29 / 29 / 18 s |
| d11 GROWN EASY / NORMAL / HARD | WON 6:49 / 6:04 / 6:14; column 35 / 26 / 18; the park at 381 of 600 (NORMAL) | WON 6:49 / 6:04 / 6:18; column 37 / 30 / 16; the park at 381 (NORMAL and HARD); band solos 4 / 5 / 11; idle 29 / 18 / 20 s |
| d07 active NORMAL / HARD | WON 6:40-7:15 / 6:29 | WON 6:41 / 6:21 (the Great Winder behind the hall's yard at night) |
| d07 active EASY | WON 7:11 | one run LOST 7:21 (the push up the hill thin, the quarter fell), the next WON 7:03; main's d07 on the same sim WON 7:30: the bot's own spread, not the Great Winder |
| d07 passive | LOST | LOST 6:57 |
| d08 Barra NORMAL | WON 7:48, nazare all, barra burned (4 of 6), idle 14 s | WON 7:36, all, barra HELD (5), idle 14 s |
| d08 Barra EASY | WON 7:29, burned (4) | WON 7:30, held (5) |
| d08 Barra lure=used | WON 7:49, burned (4) | WON 7:46, burned (4) |
| d08 Barra HARD | WON 8:12, burned (3) | flyers scaled with HARD: WON 8:19, burned (1), 5 men left; flyers fixed (the same on every level): two runs WON 9:17 (only the great wave's fixed) and 8:22 (all fixed), barra burned (2 and 1 houses left), 9-10 men left at dawn: TIGHTER THAN BEFORE (Claude's choice 9) |
| d08 the swarm (solo pick) NORMAL | WON 7:58, nazare some (7) | WON 6:03, nazare some (5): the swarm's bot does not use the flyers; the scripted Barra still holds past 6 minutes (the mirror's old target was "not under 4") |
| d08 Barra passive | LOST 7:02 | LOST 8:47 |
| e01 careful, south, NORMAL | WON 5:40, 18 of 19 aboard | WON 5:42, 18 of 19 aboard, idle 21 s (Tiago as a hero changes nothing) |

Every active run is under 45 s of nothing to do. The players' extra tools did not make any mission trivial: the d09 march
keeps its pace (the drum gives back the old pace), d11's band adds a few men's worth (column a little bigger at NORMAL),
d07's Great Winder is one machine more; only d08's flyers made the Barra's HARD night harder, which is why their numbers
no longer grow with the level.

## Claude's choices, for the owner to confirm

1. THE GREAT WINDER IS IN d07, NOT d04 (above: d04 already has three new things and its Heavy Works is locked most of the
   mission; d07 is Clockwork against Clockwork, the wrecks are everywhere).
2. d08 KEEPS PACK HUNT; BIGGER CLUTCH and QUICK ROOTS go to Act 3's B8 (e05), with B8's own Bigger Clutch for Hatchlings.
3. d11 BRINGS FOUR NEW THINGS to the column (Prepared Charges, the Quadrant, the Fifer, the Piper). The two researches are
   one lesson (the guns' science, one line of Ruggieri's asks for both) and the two musicians are one lesson (the band),
   so it reads as two. The alternative was moving the Quadrant to Act 3 (e01 already gets Act 2's science given).
4. TIAGO WALKS WITH THE PEOPLE BY HIMSELF (he follows Father Tomasz, whom the people follow). The player sees the drum
   working at once and is told plainly what happens if he takes the boy away (the people slow to 0.5 of a Labourer's
   pace, a line says so, and another when the drum is back). A player who never touches him plays as before: the
   people's old pace (0.75) is now the pace WITH the drum, so the march's balance did not move.
5. THE CLOCKWORK HAS NO ACT 3 RESEARCH. K8 (e08) and K9 (e13) bring nothing new; the rungs stay (empty) so the
   any-order kit of Act 3 still works. If the owner wants the Clockwork to learn something in Act 3 it needs new research
   (a design job), e.g. something for the Great Winder or the Serpent's Hydra.
6. THE BAND ARE HEROES (wounded, never killed) in d09, d11 and e01: Tiago is a child, and Ross and the fifer are needed
   for e03 and e20. Ross is a sound and two lines in p01, not a unit.
7. THE FIFER BY p01 `families`: Ned Hollins (saved, the canon) or "the fifer", an orphan of the burnt farm (left).
8. THE SERPENT LEADS ONLY THE GROWN SORTIE (the city finished); in FRESH (the city fought first) the city's player may
   build one but the scripted city does not (its Heavy Works had no time).
9. THE STORM CHALLENGERS FLY STRAIGHT AT THE BLUFF (no route through the shallows): that is the point of a flyer here.
   Their numbers are "fixed" (the same on every level; HARD's bigger waves are the ground's, as before): scaled up on
   HARD the bluff was nearly lost in the sim. Even so HARD's night is tighter than before (the lower town burns down to
   one or two houses, the Barra still holds at dawn). If the owner finds it too hard: one flyer fewer in wave 5 and the
   great wave on HARD.
10. ROSS'S DAWN TUNE IN p01 is the pipes' Scotland the Brave (assets/audio/band/pipes_scotland), played as a mission sound
    at the manor, 4 dB down.
11. THE DRUMMER'S NEW CARD is rewritten for d09 (the people's pace beside the drum); the old e01 wording is gone with the
    e01 card.
