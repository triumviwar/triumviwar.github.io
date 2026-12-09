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

When the look is in (or the wait is over): THE GUARD of the target = the enemy army remembered (alive) last seen within
20 tiles of it, plus half of what was last seen anywhere else over a minute ago (it has had time to go home), against
the push's worth. At the enemy's main (defender's advantage: rooted creatures, walls, fresh production) 0.8 of the push calls it off; elsewhere
1.0. Then, for the waves (not the Clockwork's push, which picks its own Brood targets): an outlying hall, Mound Turtle or
Rootmaw known 25+ tiles away with under half the push seen near it = the wave is RE-AIMED there. Else CALLED OFF for 45 s
(unless the army grows by a quarter).

Everything goes to the match log ("sends a Raptors to look at the enemy", "calls its counter off: its look saw ...",
"holds its counter: worth 2550 against the 3100 it reckons (463 seen alive, 2640 it can have rebuilt since its last look
150 s ago)") and to qa_match's result.json (`scouting.<side>.mid`: trips, scouts lost, watchers, looks asked, timeouts,
called off, re-aimed, reckoning holds, and every push out with what it killed and lost).

## Measured

Tool: `tools/study/ai_scouting.py` (run / report), tables in [ai_scouting/tables.md](ai_scouting/tables.md), data in
`docs/ai_scouting/data/<arm>/<pairing>_g<i>_<map>_s<spot>/` (result.json, story.txt, looks.txt = the match log's lines
about looks, pushes and counters). Hard OPTIMAL v Hard OPTIMAL to 15:00, Crown v Brood, Crown v Clockwork, Clockwork v
Brood, on Greenhold, Dune Sea, Frostfang and Ashford Crossing (spots alternated), 4 games a pairing and arm, the same
seeds in every arm:

- **ON** = the first version (look wait 20 s, the look's call-off from what the scout saw in the last 45 s);
- **ON2** = the code as merged (wait up to 45 s while the scout is on its way; THE GUARD decides, with or without a look);
- **OFF** = `scoutmid:off reckon:off lookfirst:off` (as before).

**Fewer games than asked.** The machine was shared with three other jobs' studies and only 7-8 GB of memory: my games were
killed by the out-of-memory killer again and again until replays were switched off in the study (`replay:off`, a new
qa_match switch; the match plays the same) and only two ran at a time. 36 games of 15 minutes took about 6 hours. With 4
games a cell, **every result below is within the noise** except where said.

### What the computers did (per side and game, 15 minutes)

| | Crown ON2 | Clockwork ON2 | Brood ON2 |
|---|---|---|---|
| looks sent (this part's trips) | 3.9 | 3.6 | 4.5 |
| scouts lost | 0.1 | 0.6 | 0.9 |
| watcher posts (incl. re-posts) / watchers lost | 1.8 / 1.1 | 3.2 / 2.1 | 4.4 / 1.5 |
| looks asked before a push / no look in time | 0.6 / 0.4 | 1.6 / 1.4 | 0.5 / 0.1 |
| pushes called off / re-aimed | 0 / 0 | 0 / 0 | 0.1 / 0 |
| held by the reckoning | (not used) | 0 (round 1: 9.6) | 5.1 |
| pushes out / killed / lost in them | 0.9 / 3,438 / 1,820 | 2.0 / 2,728 / 4,481 | 1.8 / 4,851 / 3,572 |
| OFF: pushes out / killed / lost | 1.8 / 3,540 / 1,672 | 2.4 / 4,014 / 5,211 | 1.5 / 5,341 / 2,738 |

- **Scouting through the game works as meant**: about 2.5-3 looks per 10 minutes per side from 3:30 on, plus watchers;
  scouts are seldom lost (0.1-0.9 a game) because they turn home from what can catch them. Watchers are lost more (1-2 a
  game): they stand still in the open.
- **The owner's case is caught.** OFF, Clockwork v Brood on Greenhold, 7:56: "counter-attacks: its defence killed 625, it
  goes out worth 1,845 against the 0 it has seen alive lately". ON, Ashford Crossing, 6:56 and 7:42: "holds its counter:
  worth 1,080 against the 2,690 it reckons the enemy has (50 seen alive, 2,640 it can have rebuilt since its last look 324
  s ago)". In round 1 the Clockwork held a counter-attack ~10 times a game by the reckoning (repeated thinks of the same
  few counters).
- **The look before a push mostly arrives late.** In round 1, 0 pushes were called off: nearly every look timed out
  (the scout starts at home and the enemy's main is far), so the gate was mainly a 20 s wait. Round 2 waits for a scout on
  its way and lets the remembered GUARD decide: the Brood called a wave off once ("its look saw 660 by (90, 50) against
  its 615") and the reckoning held its waves on ~5 thinks a game; no re-aim fired (an outlying hall far from a
  strong army, with the push too weak for the main, was rare in 15 minutes).
- **Pushes**: fewer pushes for the Crown (0.9 v 1.8: its Siege push now waits for a look) and the Clockwork (2.0 v 2.4);
  the Crown's and Brood's trade per push slightly worse, the Clockwork's slightly better than round 1 but under OFF. Small
  numbers, no clear change.

### Results (score = income + 2 x army at the end, a beaten side a quarter; g = ln(first / second))

| pairing | ON2 - OFF, paired by seed | better / worse | ON - OFF |
|---|---|---|---|
| Crown v Brood (for the Crown) | **+0.53, t 2.2** | 3 / 0 | -0.10, t -0.1 |
| Crown v Clockwork (for the Crown) | +0.04, t 0.2 | 2 / 1 | +0.23, t 1.4 |
| Clockwork v Brood (for the Clockwork) | -1.61, t -0.9 | 1 / 3 | -0.74, t -0.6 |

Honestly: Crown v Brood leans to the Crown with the code as merged (3 better, 0 worse, t 2.2 on 4 pairs: suggestive, not
proof); Crown v Clockwork no change; **Clockwork v Brood leans the other way in both rounds** (the Clockwork did worse in 5
of 8 paired games, better in 2), but single games swing from W to L there (g +2.7 to -1.8 on one seed), so 4 games say
little. Possible causes to check: the Brood's waves held by the reckoning come later and bigger, and the Clockwork's
watchers are Swifts (75 cogs + 15 Tension each, lost ~2 a game). Proposal: 10+ games a cell of Clockwork v Brood with
`reckon:off` and `scoutmid:off` separately, to see which part does it.


## Tests

- New `tools/test_ai_scouting.gd` (all pass): for each faction a look goes out after 3:30 with its fast unit, is on an
  errand (the army leaves it be), ends at home with its first stop on the enemy's side, turns home when a fast enemy that
  can hit it comes near, the next look is scheduled and goes; `scoutmid:off` sends none. The reckoning remembers what it
  saw, adds the rebuild once its last look at the main is old, grows with more economy seen, strikes off the dead. The
  gate: no fresh look = wait and a Horseman goes, still waiting while it is on its way, goes after 45 s when nothing known
  guards the target; a look that saw 1,800 at the main against 1,000 = called off, not again at once; an outlying hall =
  re-aimed (once); 5,000 against 1,800 goes; the counter-attack holds under the reckoning; all off = everything goes.
- Existing tests: test_ai_scout, test_ai_scout_defence, test_ai_scout_threat, test_scout_deny, test_ai_optimal,
  test_ai_brood (13 checks) pass. test_ai_scout_sentry failed once with the new code and once with every new switch off,
  and passed on a rerun with the code on: flaky, as CLAUDE.md already notes. test_cw_ai fails "the roster is on
  (Settings)" with the new switches off too (a settings check, not this job; it failed on main before).
- Every test run ends with Godot's usual abort at exit (rc 134); no script errors.
- `tools/qa_match.gd` gained `replay:off` (no replay kept in memory; the match is the same) and writes each computer's
  part as result.json `scouting.<side>.mid`.

## Claude's choices (for the owner)

1. **One part for three factions**, in a new file with small hooks, so the jobs running at the same time (clockwork-rework,
   brood-devour) merge cleanly; clockwork-rework left the counter-attack's reckoning to this job.
2. **The Crown's waves use the look, not the reckoning.** The Crown's known fault is holding back while bigger; a
   reckoning that counts what the enemy "could have rebuilt" would make it hold more. The Brood and the Clockwork's
   counter use it.
3. **Only a look at the enemy's MAIN restarts the rebuild clock**, not seeing its army in the field.
4. **Numbers picked, not tuned**: 400 value a minute an economy building, 55% into the army, 260 a minute a production
   building, 3 minutes of rebuild at most, look every 70 s (Hard) / 100 s (Normal), 20 s wait for a look (45 s while the
   scout is on its way), call off at 0.8 of the push at the main / 1.0 elsewhere, half the army last seen elsewhere over a
   minute ago counted at its home.
9. **Everything ON by default**, as the owner asked ("all factions' AI should scout more"), although the measurement is
   too small to show a gain and Clockwork v Brood leans worse. If the owner prefers, `reckon:off` for the Brood or the
   Clockwork's watchers off are the first things to try; I propose measuring them before changing defaults.
10. **The Crown's Siege push is gated too** (the look and the guard, not the reckoning); the Crown's finisher, the
    Clockwork's hunt and the Brood's finisher and punish raids are not (they go when the enemy is already beaten or for a
    small target).
5. **Watchers**: one outside the enemy's natural for everyone, one on the way in for the Clockwork and the Brood only.
6. **Workers scout only before 9:00 and only from a big enough workforce** (8 for a trip, 14 for a watcher).
7. **The Clockwork's push is called off, never re-aimed**: its goal-picking against the Brood already goes for the
   Rootmaws first, and changing its target from outside would fight its own logic.
8. **Easy is unchanged** (the task's rule); Normal looks less often (100 s).
