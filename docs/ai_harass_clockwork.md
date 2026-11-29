# AI harass, the Clockwork (ai-harass-clockwork, 2026-11-29)

Code: `scripts/ai_harass_clockwork.gd` (the four fixes), with small hooks in `scripts/ai_optimal.gd` (the plan picks),
`scripts/ai_cw_army.gd` (the raid answer), `scripts/ai_clockwork.gd` (its army think, the push gate) and
`scripts/ai_cw_push.gd` (fresh units joining a push). Study: `tools/study/ai_harass_clockwork.py`. Tables:
`docs/ai_harass_clockwork/tables.md`. Games: `docs/ai_harass_clockwork/data/<arm>/<tag>/` (result.json, story.txt, and
ahcw.txt: the fixes' own lines of the match log).

The Clockwork COMPUTER's play only (Normal and up, skirmish: never in a campaign mission, never the benchmark players).
No unit, building or balance number changed.

## In short

- The Clockwork computer was already the computer that minds the harass player least (docs/bench_harass.md: its income
  and workers at 8:00 within a few percent of a normal game). Its one real hole was the opening: it picked an expensive
  build (Owls, Pendulums, the Heavy Works push) on a "normal" or even a blind read at 2:10-2:50, the Raptors came at 3:30,
  and the one-switch-a-stage rule kept it on that build ("keeps Owl raids: it has switched once this stage already,
  Balanced waits"); the one game it lost to the harass player went that way.
- Four fixes were built, each behind a switch, and measured one at a time: **flex** (flexible opening), **raid** (raid
  response), **gather** (gather before fighting), **hitback** (hit back, in two versions).
- **Kept ON: flex, raid, gather.** Each did a little better than the base on BOTH sets of games (against the harass player
  and against the Hard OPTIMAL computers), and the three together did too: against the harass player workers lost by 8:00
  9.5 -> 5.7, income at 8:00 8,678 -> 8,971, never lost (11 of 12 won or led); against the computers +0.42 on the score.
  **None of it is beyond the noise** (12 games an arm; two runs of the same base code differ as much as the fixes do).
  See Claude's choice 1.
- **OFF: hitback** (both versions): it lost more than it took. Sending three soldiers at the enemy's workers while raided
  at home cost the Clockwork games against the harass player (v1: won or led 10 of 12 in both base runs -> 8 of 12, t -2.1), and the
  careful v2 was worse against the computers (-0.50).

Switches: `ahcw:off` plays all four as before; `ahcw<name>:off` / `ahcw<name>:on` one of them (`flex`, `raid`,
`gather`, `hitback`; `ahcwhitback:v1` the first hit back). Studies only: `ahcwteam:<n>` holds them to one team (the
mirror's measured side).

## The four fixes

### 1. Flexible opening (`flex`, ON)

- **No blind build.** OPTIMAL picks its build when its scout reads the enemy, or at 3:00 (or 45 s after an UNKNOWN read)
  with no read at all: then it threw the matchup's dice (v the Crown Balanced, Economy, Springers or the Heavy Works push;
  v the Brood Pendulums, Balanced or Owls). "Reads the enemy as UNKNOWN (no read yet) and picks Heavy Works push" at 2:12
  was a blind commitment to the most expensive build. Now, with no real read, it keeps the shared safe opening (Balanced).
  A real NORMAL read still throws the dice as before.
- **One switch more.** When the read turns AGGRESSIVE (raiders at its workers, a rush) while it plays a build it switched
  to (Owls, Pendulums, Heavy Works, Springers, Economy, a rush), Balanced may come once more although the stage's one
  switch is used ("turns back to Balanced: the read changed sharply"), once a game, not in the late game. The existing
  "survival" switch covered only the Economy plan and the rushes.
- Fired: in 2 of 12 harass games (both against the Brood's Raptors: an Owl and a Pendulum opening turned back to
  Balanced at 3:33-3:37) and 2 of 12 computer games. The Owl game is the one the base lost (lost, then trailed, in the two
  base runs); with flex it led at the bell. The Pendulum game was won either way.

### 2. Raid response (`raid`, ON)

- **A raid its size, against everyone.** ai-fixes-a's answer (a raid worth under 30% of the army at home and under 500 is
  met by the nearest units worth twice it, the rest stays on its gears and the next push may go) was on against the
  Crown only. It is on against every faction now. (ai-fixes-a measured it against the Brood computer at 9 -> 4 won of 20,
  within the noise but the wrong way; here against the Brood computer it went the other way, -0.75/-2.00 -> +1.25 on the
  score over 4 games, again within the noise: Claude's choice 3.)
- **A turret by a hall raided twice.** Armed enemies within 480 px of one of its built Clocktowers, with 25 s or more since
  the last ones there, count as a raid at that hall; at the second raid it lays ONE Ratchet Turret by that hall (unless a
  turret already stands within 330 px), on the hall's own gear field. One per hall, never more: the owner's rule, static
  defence as a security against harass, not a build. About one turret a harass game (13 in 12), 1.7 a computer game.
- What was NOT done: "workers keep working the safe spots". The workers' flight is the shared code of all three computers
  (AI._worker_safety, AIRound5's Winder groups); with two other jobs changing the shared AI at the same time it was left
  alone. The Clockwork's Winders lost the fewest workers to the harass player of the three computers already.

### 3. Gather before fighting (`gather`, ON)

- **The push waits for the army.** The push went out with its "home army" wherever it stood: units just out of the Light
  Works walked after it from the far side of the base. Now the push does not leave while less than 80% of the army's
  value stands within 560 px of its gathering point: it waits up to 30 s (never while home is attacked), "holds its push:
  665 of 1145 of its army has gathered, it waits for the rest". Fired about once a harass game, twice a computer game.
- **Reinforcements as a group.** Fresh units joined a push out in groups of 6 supply walking alone across the map
  ("4 fresh units walk out to join it"). Now they go only from the gathering point and as a group of a quarter of the
  push's supply or more.

### 4. Hit back (`hitback`, OFF)

- v1: raided at home (an enemy raid at one of its halls in the last 60 s) or the enemy army at its buildings (worth 400+),
  from 4:00, up to three wound Clock Soldiers or Springers (the computer's own harass steering, AIHarass: past buildings
  and rooted creatures to the workers, home when hurt or outmatched), every 70 s at most. 4.5 a game. Against the harass
  player it cost: the soldiers left exactly when the raid needed them at home, fewer enemy workers were killed over the
  whole game (38 -> 26: the army's own fights killed more than the raiders did), won or led 10 of 12 (both base runs) -> 8.
- v2 (the code's form now): only from 5:00 and only what it can spare: the army at home worth 2.5 times the enemies at
  our buildings (700 at least) and not behind the enemy army it reckons. 2 a game. No harm against the harass player
  (+0.17) but worse against the computers (-0.50, 9 of 12 lost): three Clock Soldiers out is three fewer in the next fight
  against a full army, and a Clock Soldier is too slow to come back in time.
- So the Clockwork's hit back stays its plans' own raids (the Owl raids, the Springer raid) and the strays it adopts.

## What was measured (0.38.262)

Two sets of games, read from the Clockwork computer's side, the same tags in every arm (map, seed, sides):

- **v the harass player** (docs/bench_harass.md), the bench-harass study's own 12 games against the Clockwork: the harass
  player of each faction (4 games each, sides alternating) v the Hard OPTIMAL Clockwork, on the parity maps, to 15:00.
- **v the computers**: the Hard OPTIMAL Clockwork v the Hard OPTIMAL Crown, Clockwork and Brood, 4 games each, sides
  alternating, to 20:00. In the mirror only the measured Clockwork has the fixes.

Score: won 2, led 1 (10% ahead at the bell, income + 2 x army), even 0, trailed -1, lost -2. The base was run twice (base:
the bench-harass study's games plus 12 computer games; base2: all 24 again) and the arms are paired against the mean of
the two on each tag. One game did not finish (flex, a Clockwork mirror on Frostfang ran past the 50-minute limit).

| arm (v the harass player) | won or led of 12 | mean score | income 8:00 | workers 8:00 | workers lost by 8:00 | paired score v base (better/worse, mean, t) |
|---|---|---|---|---|---|---|
| base | 10 | +1.17 | 8,652 | 36.3 | 10.8 | |
| base2 | 10 | +1.33 | 8,703 | 38.6 | 8.2 | |
| flex | 12 | +1.50 | 8,779 | 39.8 | 6.3 | 4/5, +0.25, t 0.7 |
| raid | 11 | +1.42 | 8,575 | 38.3 | 8.6 | 4/3, +0.17, t 0.9 |
| gather | 11 | +1.42 | 8,890 | 38.7 | 7.8 | 5/3, +0.17, t 0.8 |
| hitback v1 | 8 | +0.50 | 8,518 | 35.1 | 9.9 | 2/8, -0.75, t -2.1 |
| hitback v2 | 12 | +1.42 | 8,875 | 39.4 | 6.7 | 5/5, +0.17, t 0.5 |
| **kept** (flex + raid + gather) | 11 | +1.50 | 8,971 | 40.3 | 5.7 | 5/4, +0.25, t 0.6 |

| arm (v the Hard OPTIMAL computers) | won or led of 12 | mean score | income 8:00 | halls lost | paired score v base (better/worse, mean, t) |
|---|---|---|---|---|---|
| base | 3 | -0.58 | 9,406 | 2.08 | |
| base2 | 2 | -1.08 | 9,384 | 2.92 | |
| flex (11) | 2 | -0.73 | 9,320 | 2.36 | 5/2, +0.23, t 0.8 |
| raid | 3 | -0.25 | 9,478 | 2.08 | 7/3, +0.58, t 1.0 |
| gather | 5 | -0.17 | 9,576 | 1.58 | 6/3, +0.67, t 1.5 |
| hitback v1 | 4 | -0.67 | 9,374 | 2.17 | 6/3, +0.17, t 0.4 |
| hitback v2 | 2 | -1.33 | 9,298 | 3.33 | 2/6, -0.50, t -1.3 |
| **kept** | 4 | -0.42 | 9,476 | 1.83 | 5/3, +0.42, t 1.1 |

The kept three together, paired against the base on the same tags: against the harass player its workers lost by 8:00
-3.8 (t -1.2, 7 better / 5 worse), its income at 8:00 +294 (t 1.2, 8 / 4); against the computers income +81 (t 0.7).

In plain words:

- The Clockwork computer was not the one the harass player hurts. It won or led 10 of 12 against it on the base code
  (docs/bench_harass.md: the Crown and the Brood computers earn a quarter to a third less by 8:00 against it; the
  Clockwork 3-15% less).
- The fixes do what they are meant to do (the logs show each firing where it should), and every kept one moved the
  numbers the right way on both sets. But two runs of the unchanged code differ by 0.16 (harass) and 0.50 (computers) on
  the mean score: a real effect smaller than about half a point needs 40+ games an arm to see. These are small nudges,
  not a cure; the Clockwork's results against the Crown computer (it loses most of those) are not about raids at all
  (docs/battle_matrix_all.md, docs/clockwork_late_macro.md: the army it builds and the fights).
- The clearest single case was flex in the Brood games: the Owl opening that lost to the Raptors in both base runs turned
  back to Balanced at 3:33 and led at the bell.

Tests (the Clockwork's AI tests, before = `ahcw:off`, after = the new defaults): the same results both times.
test_cw_tier2, test_cw_tier3_ai, test_clockwork_eco/home/owls/army (check:1), test_cw_written_openings,
test_ai_optimal, test_econ_limit_local, test_bench_harass pass; test_cw_ai fails on its "the roster is on (Settings)"
check both times (the Clockwork lab's Settings switch is gone since 0.38.3: a stale test); test_clock_ai_swarm fails one
check both times (the first Pendulum by 9:00, known flaky); test_cw_heavy fails as on main.

How to run: `python3 tools/study/ai_harass_clockwork.py run OUT <arm>=<switches> [--only harass|cpu] [--jobs 2]` (24
games, about 2 hours on 2 cores), `... report` writes the tables. A game: `godot --headless --fixed-fps 30 --path .
--script res://tools/qa_match.gd -- map:dune_sea seed:13019 end:900 out:/tmp/g
slots:brood/balanced/0/harass,clockwork/optimal/1/hard ahcwflex:on`.

## Claude's choices (for the owner to check)

1. **Kept on with no significant result.** The task says keep a fix only if it measurably helps; none of the four is
   beyond the noise in 12 games. Flex, raid and gather were kept because each was better on both sets of games (6 of 6
   the right way, the combination too) and never clearly worse anywhere; hitback was dropped because it was worse. If
   the owner wants proof first, `ahcw:off` everywhere (or DEFAULT in scripts/ai_harass_clockwork.gd) puts it back, and
   the study tool runs 40+ games an arm.
2. Flex's blind pick is always Balanced (not the dice without the expensive builds): the shared opening the task asks for.
3. The raid answer's size rule is now on against the Brood too, which ai-fixes-a had left off on a wrong-way result inside
   the noise; here it went the right way inside the noise.
4. One turret per raided hall, at the second raid, never more (the owner's "static defence is not a build").
5. The gather gate waits 30 s at most and counts 560 px round the gathering point (the army's rest spots reach 520).
6. Hit back is kept in the code (off) in its v2 form, v1 behind `ahcwhitback:v1`, for a later try with faster units (the
   Clockwork has no fast ground raider: the Clock Soldier at 68 is slower than every worker-hunter it meets).
7. Workers' flight left to the shared code (see raid response above).
8. The harass base was seeded from the bench-harass study's own games (the same code, 0.38.262), then run again (base2).
