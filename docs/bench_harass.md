# The harass practice player (bench-harass, 2026-11-29)

Tables: `docs/bench_harass/tables.md`. Games: `docs/bench_harass/data/` (one `result.json` a game). Code:
`scripts/bench_raid.gd` (BenchRaid) and the new strength in `scripts/ai_bench_human.gd` (BenchHuman). Test:
`tools/test_bench_harass.gd`. Study: `tools/study/bench_harass.py`.

## Why

The owner beat the Hard OPTIMAL Brood computer easily as the Crown (Border March, 11:56, 146 kills for 37 losses) by
raiding its workers early and again and again. Computer players never raid each other like that, so none of our studies
(all computer against computer, or the novice / average / good benchmark players of ai-opponent-review) ever showed how
the computers stand up to it. This job builds a practice player that plays in that style, so the three faction jobs that
come next (ai-harass-crown, ai-harass-clockwork, ai-harass-brood) can measure their fixes against it.

It is a measuring tool only. It is never in a real match: only `tools/qa_match.gd` (and the test) can put it on a slot.
No game number changed and no computer plays differently.

## What the harass player does

It is the GOOD benchmark player (the Balanced plan on the Hard computer's build knowledge, with a person's limits) with
three things added:

- **More looks.** A look every 0.45 s (the good player 0.6), notices an attack at home after 1 s, forgets workers or
  soldiers 4% of its looks, up to 50 workers. Its raid squads are steered every half second whatever the look is about:
  the owner's high APM.
- **The raids.** From 1:00 it trains raiders on purpose and keeps the gold for the next one out of its build (the
  computer's own look sees that much less gold):
  - Crown: an early Barracks at 0:50 and a Horse Breeder right after it (whatever the plan opens with), then Horsemen
    (Dragoons can join a squad too). Squad of 4, goes with 2.
  - Clockwork: Clock Soldiers from the Light Works, Springers once the Escapement stands. Squad of 4, goes with 3. (The
    Clockwork has no fast ground unit: the Swift can't hit the ground and the Owl is slow; the Clock Soldier is what the
    owner's own report of a Clockwork harass was about.)
  - Brood: Raptors laid by the Mother, and PACK HUNT at the Tyrant Sire once it has 4. Squad of 8, goes with 4.
  - The first squad leaves when it has enough (after 2:30) and by 3:45 at the latest with whatever it has.
  - It goes for the LEAST DEFENDED group of enemy workers it knows of (seen now or in the last two minutes, scored by how
    many workers are there against the armed enemies seen near them), else the enemy's worker line (economy buildings,
    Rootmaws). There it hunts the workers with the computer's own harass steering (AIHarass.steer: past buildings and
    rooted creatures, kiting a slow Sire or Mother, fighting a weak defender in its face).
  - Meeting a force bigger than itself (AIHarass.outmatched), hurt below 40% on average, or a Clockwork raider running
    down, the whole squad RETREATS home, waits 12-45 s to mend and take on fresh raiders (members under 30% go back to
    the army), then goes again for a new target.
  - One squad is always alive: wiped out, it is built again. A SECOND squad joins from 6:00.
- **One army.** The main army's wave waits until the army is 1.25 times the biggest enemy army it has seen lately, then
  goes (the computer's own wave logic with a higher bar). At the supply cap it goes anyway. This works through the shared
  wave bar (`_attack_at`): a plan that runs its own push (the Clockwork's push, the Crown's Siege push) keeps its own.

The raiders are kept out of the computer's own army (AI.bench_raider: its errands, the Brood's army list and the
Clockwork's push skip them).

What it is NOT: the owner. Its hit and run is the computer's own harass steering, not his micro (he pulls single hurt
riders, splits, picks the moment); it never baits or reads the computer's habits. Against the Brood it lost all four
games (see below), where the owner won easily: it is a yardstick of "raids of this kind", a harder one than the good
player, not his strength.

## How to run it

- A game: `godot --headless --fixed-fps 30 --path . --script res://tools/qa_match.gd -- map:greenhold seed:7 end:900
  out:/tmp/g slots:crown/balanced/0/harass,brood/optimal/1/hard`. The slot is `<faction>/<plan>/<side>/harass`.
  result.json `bench` -> `<team>` -> `raid` has its raids: first out, sent, retreats, rebuilt, trained, raiders lost.
  The match log has the raid's lines ("P1 Crown's raid goes out (2 Horseman) for the workers at 96,75", "retreats (a
  bigger force)", "can't train a raider yet: ...").
- The test (about 2 minutes): `godot --headless --fixed-fps 30 --script res://tools/test_bench_harass.gd [-- only:brood]`.
  For each faction against a Hard OPTIMAL computer on Greenhold to 5:30: the first raid leaves by 4:00, the squad is of
  the raid kinds, it goes for the workers, the raiders are not in the computer's wave.
- The study: `python3 tools/study/bench_harass.py run OUT --n 4 --jobs 2` (72 games, about 2 hours on 2 cores; done games
  are skipped), then `python3 tools/study/bench_harass.py report` (writes the tables). `--only harass` or `--only base`.
  The faction jobs can point `--data` at their own folder and run the same tags on their fixes.

## What it found (0.38.262, 72 games)

The harass player (the first faction) against the Hard OPTIMAL computer of each faction, all nine pairings, 4 games each on
the parity maps (Greenhold, Dune Sea, Frostfang, Ashford Crossing, Hollowfen, Cinder Steps), sides alternating, to 15:00.
The baseline: the same seeds and sides with the harass slot played by the Hard OPTIMAL computer, to 8:00. Won or led =
won, or 10% ahead at the bell (income + 2 x army). Income = the computer's gold earned by 8:00.

| harass player v computer | W-D-L | won or led (harass / computer / even) | computer's income at 8:00 (v harass / v computer) | computer's workers at 8:00 (v harass / v computer) | first raid out |
|---|---|---|---|---|---|
| Crown v Crown | 0-4-0 | 2 / 2 / 0 | 5,415 / 8,265 | 24 / 42 | 2:58 |
| Crown v Clockwork | 0-2-2 | 0 / 4 / 0 | 8,226 / 9,552 | 38 / 44 | 3:21 |
| Crown v Brood | 0-0-4 | 0 / 4 / 0 | 8,040 / 6,474 | 48 / 49 | 3:45 |
| Clockwork v Crown | 0-3-1 | 1 / 2 / 1 | 8,170 / 7,980 | 43 / 44 | 3:29 |
| Clockwork v Clockwork | 0-1-3 | 0 / 4 / 0 | 9,900 / 10,160 | 44 / 45 | 3:28 |
| Clockwork v Brood | 0-3-1 | 2 / 1 / 1 | 5,801 / 7,065 | 36 / 49 | 3:30 |
| Brood v Crown | 0-4-0 | 3 / 0 / 1 | 4,845 / 6,270 | 21 / 34 | 2:57 |
| Brood v Clockwork | 1-1-2 | 2 / 2 / 0 | 7,828 / 9,184 | 28 / 37 | 3:11 |
| Brood v Brood | 1-1-2 | 1 / 3 / 0 | 6,323 / 9,171 | 40 / 54 | 3:02 |

All 36: won 2, at the bell 19, lost 15; won or led 11, the computer 22, even 3. Workers killed by 8:00 and raids sent are
in the tables file. (A count of the computer's workers killed by 8:00 by "who struck last" undercounts the raids: workers
pulled away or killed by the army count elsewhere; the workers alive at 8:00 is the clearer number.)

In plain words:

- **The raids hurt the Crown computer and the Brood computer's economy most.** Against the Crown the computer has about
  half the workers at 8:00 (24 v 42 against the Crown raiders, 21 v 34 against the Raptors) and earns a third less. The
  Brood computer, raided by Raptors, has 40 grubs to 54 and earns 6,300 to 9,200; raided by the Clockwork's Clock Soldiers
  36 to 49. These are the holes the faction jobs should look at: the computer does not answer an early raid on its
  workers well.
- **The Clockwork computer shrugs the raids off** (income and workers at 8:00 within a few percent either way), and the
  Clockwork harass player's own raids do little (Clock Soldiers are slow; it lost or drew 7 of 8 against the Crown and the
  Clockwork computers).
- **Against the Brood computer the Crown harass player lost all 4,** where the owner won easily, and the Brood's economy
  at 8:00 was even HIGHER than against the Crown computer (8,040 v 6,474): the Horsemen (a squad of up to 4) were met
  by Raptors and the Sire, retreated over and over, and the Crown's economy paid for the early Barracks and Breeder. The
  owner's edge there is his micro and his army, which this player does not have.
- The squads did what they should: out at 3:00-3:45, 14-19 raids a game, nearly every one ending in a retreat home (hit
  and run), the squad rebuilt when wiped out 0.6-1.5 times a game. The Crown lost about 5 raiders a game, the Clockwork
  about 16, the Brood about 45 Raptors (two to an egg).

Small numbers: 4 games a pairing. A single pairing's W-D-L is noise; the workers and income at 8:00 against the same
seeds are the steadier measure.

## Claude's choices (for the owner to check)

1. The harass player is the GOOD player plus raids, not a new full player: same build knowledge, same plan (Balanced).
2. The Clockwork raids with Clock Soldiers, then Springers, not Swifts or Owls (Swifts can't hit the ground, Owls are
   slow and come late).
3. The Crown lays its own Barracks at 0:50 and Horse Breeder after it, even when its plan opens with the economy: a
   Crown that opened hall first sent its first rider at 4:30, too late for the owner's style (first measured, then
   changed before the study).
4. The main army's wave waits for 1.25 times the enemy army seen; it does not touch the plans with their own pushes.
5. The squad retreats as a whole (never one rider alone), at the computer's own "outmatched" measure.
6. The baseline is to 8:00 only (the income and workers there), to save machine time.
7. The few SCRIPT ERRORs in the harass games come from the Crown computer's base layout and expansion-wall code when its
   halls fall (`ai_crown_layout.gd` 65/375, `ai_expand_wall.gd` 339/458: freed halls in its notes); they are not from
   the harass player and were left for the faction jobs. One error of the harass player's own kill count (a freed raider)
   was fixed after the study (its count is only in the bench summary, not in the tables).
