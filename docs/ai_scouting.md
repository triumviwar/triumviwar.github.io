# Scouting through the whole game (job ai-scouting, 2026-12-09)

The owner, after his game where the Hard Clockwork won a defence and then counter-attacked 2,550 worth into the Brood's
base because it had "seen" only 463 of Brood army lately, and met 2,160 the Brood had hatched meanwhile: "Isn't that a
lack of scouting? I think all factions' AI should scout more during the game to make better decisions."

Yes, it was. Before this job each computer scouted hard in the opening (a worker at ~0:02, the read, a few more trips,
at most five) and after that mostly knew only what its army happened to bump into. The Crown had its rider loop (only
with Horsemen, never into the enemy's main), the Brood read from whatever its creatures saw, and the Clockwork's push
asked for a "fresh report" (any enemy soldier seen in the last minute) but its COUNTER-ATTACK skipped even that and
compared itself with "what it has seen alive lately".

## What was built

One new part for the three computers, `scripts/ai_scout_mid.gd` (made on first use by `AI.smid()`, ticked twice a
second from `AI._physics_process`), Normal and up; Easy, campaign missions, benchmark players and peaceful computers
are untouched. Small hooks only: the shared wave's go condition and target (`AI._smid_wave_ok`, `ai.gd`), the
Clockwork army's counter-attack and push (`AICwArmy._smid_ok`, `ai_cw_army.gd`), the Brood's wave
(`ai_brood_new.gd`, just before the wave leaves), and two "this unit is busy" checks (`AI._on_errand`, the Brood's
`_nb_army_units`). Three parts, three match switches:

### 1. Looks through the game (`scoutmid:off`)

- From 3:30, every 70 s (Normal 100 s), unless it saw the enemy's main in the last 45 s or a wave is out, a scout goes:
  first to the enemy's outposts and likely expansion sites (two at most, nearest to us first), then to the enemy's main
  from 8 tiles out, then home.
- The scout is the cheapest free fast unit: Crown a Horseman, Dragoon, Messenger or the Observation Balloon; Clockwork a
  Swift; Brood Hatchlings, Raptors, a Skywing or a Storm Challenger. Before 9:00, when none is free, a worker (only with
  8 or more of them).
- It turns home the moment something that can hit it and catch it (85% of its pace) or shoot it where it stands is
  within 8 tiles, and that spot is skipped for 90 s. That is how it respects the enemy's scout-deny: it does not stay to
  be hunted. A lost scout makes the next trip wait longer (x1.5 per scout lost in a row, x2.5 at most).
- WATCHERS from 5:00: one stands 16 tiles outside the enemy's natural (toward home); the Clockwork and the Brood also post
  one a third of the way from their base toward the enemy's (the Crown's rider picket already does that job). Crown: a
  Messenger, or a rider when it has 3+; Clockwork a Swift; Brood a Raptor or Hatchlings; else a worker when it has 14+.
  Driven off, a watcher steps back 10 tiles and returns after 40 s; a post lost three times is given up.
- Scouts and watchers are on the unit manager's books (`AI.um().take`, part "scout_mid"), out of the army, the waves,
  the harass and the scout-deny's hunters.

### 2. A better reckoning (`reckon:off`)

`reckon()` = the enemy army SEEN (every armed enemy unit seen in the last 5 minutes that still lives; in a duel every
death is our kill, so the dead are struck off) + what it can have REBUILT since the last look at its main (its
production or its Mother in sight), at most 3 minutes of it:

- the rate is its economy seen (Farms, Cog Presses, Rootmaws; unknown = 2 before 6:00, 4 after) x 400 value a minute
  x 55% into the army,
- capped by its production seen for the Crown and the Clockwork (Barracks, Foundry, Works: 260 a minute each + 120);
  the Brood is bounded by its food only (the Mother lays everything).

An army seen at OUR door is not a look at what hatches or trains at THEIR home: only a look at the main restarts the
rebuild clock. In the owner's case the Clockwork had last seen the Brood's base minutes before; its counter now waits.

Used for: the Clockwork's counter-attack (it goes only worth 1.1x the reckoning) and the Brood's wave (worth the plan's
edge x the reckoning, the same edge it already used against "the biggest army seen lately"). The Crown's waves do not
use it (its waves were already held too often while ahead: winrate_2026_11_17), only the look below.

### 3. Look before a push (`lookfirst:off`)

Before the shared wave (Crown, Clockwork), the Clockwork's push and counter-attack and the Brood's wave leave: if nobody
has looked at the target in the last 35 s, the scout turns there (or a new one goes, or the push's own fastest unit goes
ahead as a probe) and the push waits for it, 20 s at most (then it goes anyway: a winner must still be able to finish,
design_principles 2). Never held: a rush's first wave, an army at the supply cap, the Brood's punish raid.

When the look is in: the enemy army seen within 20 tiles of the target in the last 45 s, against the push's worth. At
the enemy's main (defender's advantage: rooted creatures, walls, fresh production) 0.8 of the push calls it off; elsewhere
1.0. Then, for the waves (not the Clockwork's push, which picks its own Brood targets): an outlying hall, Mound Turtle or
Rootmaw known 25+ tiles away with under half the push seen near it = the wave is RE-AIMED there. Else CALLED OFF for 45 s
(unless the army grows by a quarter).

Everything goes to the match log ("sends a Raptors to look at the enemy", "calls its counter off: its look saw ...",
"holds its counter: worth 2550 against the 3100 it reckons (463 seen alive, 2640 it can have rebuilt since its last look
150 s ago)") and to qa_match's result.json (`scouting.<side>.mid`: trips, scouts lost, watchers, looks asked, timeouts,
called off, re-aimed, reckoning holds, and every push out with what it killed and lost).

## Measured

MEASUREMENT-HERE

## Tests

TESTS-HERE

## Claude's choices (for the owner)

1. **One part for three factions**, in a new file with small hooks, so the jobs running at the same time (clockwork-rework,
   brood-devour) merge cleanly; clockwork-rework left the counter-attack's reckoning to this job.
2. **The Crown's waves use the look, not the reckoning.** The Crown's known fault is holding back while bigger; a
   reckoning that counts what the enemy "could have rebuilt" would make it hold more. The Brood and the Clockwork's
   counter use it.
3. **Only a look at the enemy's MAIN restarts the rebuild clock**, not seeing its army in the field.
4. **Numbers picked, not tuned**: 400 value a minute an economy building, 55% into the army, 260 a minute a production
   building, 3 minutes of rebuild at most, look every 70 s (Hard) / 100 s (Normal), 20 s wait for a look, call off at 0.8
   of the push at the main / 1.0 elsewhere.
5. **Watchers**: one outside the enemy's natural for everyone, one on the way in for the Clockwork and the Brood only.
6. **Workers scout only before 9:00 and only from a big enough workforce** (8 for a trip, 14 for a watcher).
7. **The Clockwork's push is called off, never re-aimed**: its goal-picking against the Brood already goes for the
   Rootmaws first, and changing its target from outside would fight its own logic.
8. **Easy is unchanged** (the task's rule); Normal looks less often (100 s).
