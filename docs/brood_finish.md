# The Brood finisher (brood-finish)

The owner watched a Hard v Hard computer game on 2026-12-03 (a tournament game on 0.38.335: Brood P1 on the Spitter timing
against Clockwork P2 on the Owl raids, Hollowfen; replay `docs/shots/owner_2026_12_03/replay_2026-12-03_00-14-37.hfr`,
screenshot `4_brood_gathers_not_finishing_957.jpg`). At 9:57 the Brood had an army of 4,765 (155/172 supply) against the
Clockwork's 970 (97 cogs), income 1,821 a minute against 809, and its army stood grouped in one spot by the Clockwork's
expansion spot: "Grouping army in the same spot instead of finishing the game."

This job found why from the replay, built a finisher for the Brood computer like the Crown's (docs/crown_finish.md), and
measured it. No unit, building or balance number was changed: only the computer's play.

Rules followed: docs/design_principles.md part 2 ("a defender's advantage early that fades mid-game so a winner can
finish") and part 4 ("battles that carry the weight of the whole match").

## Why it stood there

The replay is a MIXED replay: a keyframe of every unit (its place, its order, its order's point and target) every 10 s,
and the AI STORY lines. `tools/brood_finish_replay.gd` reads it without playing it:

    godot --headless --script res://tools/brood_finish_replay.gd -- <replay.hfr> from:400 to:620 team:0

What it shows:

- 6:41 the Spitter timing goes out with 22 supply ("Spitter timing goes out: 22 supply, 10 Spitters behind a pack of
  Raptors"). Its goal is the nearest Clockwork building the Brood has seen: the second base, round the Clocktower at
  tile 88,82. Every creature of the wave gets an attack-move to one point, (2816, 2496).
- 7:18 contact ("the Raptors go in and its Spitters spit from behind them"). The written build hands the wave back to
  the Brood computer's own wave rules.
- From 6:52 to the end of the replay (10:14) EVERY creature of the wave, and every creature that joined it from home
  (the wave grew from 26 to 77), has the same order: attack-move to (2816, 2496). No other target, ever. The wave never
  pulled back (it was killing more than it lost) and never moved on.
- The second base died around it slowly: the Cog Presses by 8:12 and 8:32, the Clocktower by 9:03, the Mainspring by
  9:33, the Light Works and the Heavy Works by 10:14. The Clockwork's main base, 25 tiles further east, with its
  Clocktower, two Cog Presses, Escapement, two Aviaries and seven Regulators, was never touched.

Why the wave did not go on. In `AIBroodNew._nb_wave_tick` the wave moves on to its next target only when ALL of these
hold:

1. its middle is within 7 tiles of its goal;
2. nothing armed and visible is within 12 tiles of its middle (`ahead <= 0`);
3. no enemy building the Brood has seen is within 9 tiles of its middle.

The replay's keyframes (the `WAVE` lines of the tool) show what held each of them:

| clock | wave | its middle from the goal | armed enemies within 12 tiles | enemy buildings within 12 tiles |
|---|---|---|---|---|
| 8:32 | 41 | 2.7 tiles | Ticking Owl 2, Pendulum, Clock Soldier, Winder 3 | Clocktower 4.4, Light Works 7.5, Mainspring 8.8 |
| 8:43 | 30 | 6.5 tiles | Ticking Owl 2, Pendulum, Clock Soldier, Winder | Clocktower 1.1, Mainspring 7.2, Light Works 9.0, ... |
| 8:53 | 33 | 4.4 tiles | Ticking Owl 2, Clock Soldier, Winder | Clocktower 2.2, Mainspring 8.0, Light Works 8.4, ... |
| 9:03 | 30 | 3.9 tiles | Ticking Owl 2, Winder | Mainspring 8.0, Light Works 7.8, ... |
| 9:13 | 29 | 6.6 tiles | Ticking Owl 1, Winder | Mainspring 4.9, Light Works 5.4, Heavy Works 9.7 |
| 9:53 | 60 | 2.0 tiles | **Ticking Owl 3** | none |
| 10:04 | 53 | 4.8 tiles | Ticking Owl 3, Winder | Heavy Works 11.6, Mainspring 9.6, Regulator 11.8 |

(Between these the middle swings back toward home now and then: new creatures from home on their way to the same point.)

So the two things that pinned the wave:

- **Ticking Owls overhead.** The Clockwork was on the Owl raids; two or three Owls hovered over the wave the whole
  time. They count in `ahead`, so rule 2 never held. The Raptors (60 of the 77 at the end) can't bite a flyer; the
  Spitters shot at them now and then. Even at 9:53, nothing but three Owls about and no building near, the wave stayed.
- **Buildings next to it that it was not biting.** A creature on an attack-move that has arrived bites what comes into
  its own reach; the half-burnt Mainspring, Light Works and Heavy Works 5-9 tiles off were "near" for rule 3 but out of
  most creatures' reach, so they burnt down slowly by the few creatures beside them while the rest stood.

And over all of it: nothing in the Brood's waves ever asks "am I winning by a mile?". Its waves are made for an even game
(bars, edges, pull-backs). The Crown had the same fault (docs/crown_finish.md) and got a finisher; the Brood had none.

## What I built

**1. The wave is no longer pinned at its goal** (`AIBroodNew._nb_wave_tick`, switch `bfinwave:off`; on where the
finisher is on: against the Clockwork and in the mirror):

- flyers no longer count in rule 2 (`ahead_ground`): Owls overhead never hold a wave at its goal (creatures that can
  hit a flyer still shoot it as they pass);
- at its goal with no enemy ground fighter about and enemy buildings within 9 tiles, its idle creatures (or ones stuck
  on a flyer they can't hit) go for the nearest of those buildings (`cmd_attack`), instead of standing on the point.

**2. THE FINISHER** (`scripts/ai_brood_finish.gd`, AIBroodFinish; switch `bfin:off` turns the finisher and the wave fix
off). The Brood computer only, Normal and up, skirmish only (not in story missions, not the benchmark player). By
matchup: ON against the Clockwork (`bfinclock:off`) and in the mirror (`bfinmirror:off`); OFF against the Crown unless
`bfincrown:on` (measured worse there, see the numbers). The wave fix goes with it: on where the finisher is on.
It is the Crown's finisher (scripts/ai_crown_finish.gd) made for the Brood.

**When it starts.** Every 4 seconds from 8:00 it asks: is the Brood clearly ahead?

| Trigger | When |
|---|---|
| edge | our army worth 2,000 or more, 2.5 times the enemy army we reckon, at least as many halls as the enemy (the Mother and rooted Mound Turtles against its halls) and at least its income a minute |
| crush | our army worth 2,000 or more, and four times the enemy army we reckon |
| cap | at the supply cap (8 short at most), 1,500 or more, and 1.5 times the enemy army we reckon |

"The enemy army we reckon" is the biggest enemy army the Brood has seen lately (`seen_army`, fading 60 a minute); against
the Clockwork never under half the Clockwork computer's army at this minute in the Brood's own table
(`AIBroodVCw.table_at`: its army sits on its gears out of sight). Not when a force at home is worth more than 40% of the
army: the defence first.

**What it does.** The whole army goes, but a guard sized to what came near home lately (1.3 times it, at most a fifth of
the army; none when nothing came). A wave out ends where it stands (its creatures are the finisher's now, nobody walks
home). The army marches as one body in bounds of 420 px toward the target (stragglers and new creatures from home go to
the body's middle first); 520 px from the target everyone bites it. Creatures biting an enemy ground warrior on the way
finish it; a flyer overhead is no reason to stop. The target: the enemy's halls and the buildings that train its army,
nearest to the body first; against a Brood its Mother (counted nearer) or its rooted Mound Turtles and Rootmaws; then any
building. When the target falls the next one is picked at once. New warriors laid at home join the body.

**When it stops.** The army is down under 45% of what went out (cool 150 s); an enemy force at the body outweighs what is
left 1.3 to 1 while under 75% of it (cool 150 s); a force at home that the guard and the rest can't hold, worth 40% of the
army out (it comes home, may start again 20 s later); or no enemy building is left (the shared hunt takes over).

The finisher writes its own lines in the AI STORY and the match log ("finisher: the Brood is clearly ahead (crush): 3100
of army against the 525 of the enemy it reckons, 2 halls to 1: the whole army goes for the kill", "goes for the
Clocktower (120 tiles off)", "stops (...)").

## The test

`tools/test_brood_finish.gd` (the owner's map and plans: Hollowfen, Spitter timing v Owl raids): at 1:00 the Clockwork's
army is taken away but for 3 Ticking Owls kept hovering over the Brood's army, and the Brood is given 70 Raptors and 30
Spitters. The finisher starts on "crush" within 3 s, takes the army (95 creatures), goes for a Clocktower 120 tiles off,
the body marches on it with the Owls overhead, and razes all 6 Clockwork buildings by 2:17 ("stops (no target)"):
ALL PASS.

The Brood AI tests after the change: test_ai_brood, test_brood_builds, test_brood_new_defence, test_brood_v_riders: the
same failures as listed in CLAUDE.md before this job (stage 3 timing; the rooted Mother v muskets; the grubs in the
riders' raid), all before 8:00 where the finisher has not started.

## The numbers

Hard OPTIMAL Brood against Hard OPTIMAL computers, 20 games to 20:00 per matchup and arm, the same 20 map/seed/side
games in every arm (`tools/study/brood_finish.py`, data `docs/brood_finish/data/<arm>/<matchup>/`): the 6 parity maps,
start spots swapped every other game. Two games at a time on a 2-core machine, about 10 minutes a game: 160 games.

Arms: **base** `bfin:off` (the game as before this job), **fin** the finisher and the wave fix on (in every matchup: the
Crown matchup was measured with it on, before it was turned off there), **nowave** the finisher on, the wave fix off
(`bfinwave:off`; the Clockwork only, to see what the wave fix does on its own).

"Won outright" = the enemy beaten before 20:00; "at the bell" = the tournament's verdict at 20:00 (income earned + 2 x
army, 10% ahead); in the mirror the columns are side 0's, and what counts is how many games were decided.

| matchup | arm | won outright | won at the bell | even | behind at the bell | beaten | decided by 20:00 | median end of a decided game | games the finisher started (times) |
|---|---|---|---|---|---|---|---|---|---|
| Brood v Clockwork | base | 9 | 7 | 0 | 2 | 2 | 11 | 13:55 | - |
| Brood v Clockwork | fin | **10** | 1 | 0 | 2 | 7 | **17** | 14:32 | 10 (10) |
| Brood v Clockwork | nowave | **11** | 3 | 0 | 0 | 6 | **17** | 15:07 | 15 (17) |
| Brood v Crown | base | **16** | 2 | 1 | 1 | 0 | 16 | 15:14 | - |
| Brood v Crown | fin | 10 | 6 | 1 | 2 | 1 | 11 | 15:37 | 17 (34) |
| Brood mirror | base | 8 | 3 | 3 | 1 | 5 | 13 | 14:18 | - |
| Brood mirror | fin | 8 | 4 | 1 | 2 | 5 | 13 | 14:15 | 20 (33) |

**What the finisher did in the games where it started.**

| matchup | games it started | won outright | ahead at the bell | behind or beaten | its stops |
|---|---|---|---|---|---|
| Brood v Clockwork (fin + nowave) | 25 | **20** | 3 | 2 | no target left 12, the enemy at the body outweighed what was left 3, lost the army 6 (then started again) |
| Brood v Crown (fin) | 17 | 10 | 6 | 1 | **lost the army 23 times**, no target left 5 |
| Brood mirror (fin) | 20 | 8 | 4 | 8 | lost 12, outweighed 11, home 3 |

**Against the Clockwork it does what the owner asked.** Every game where the Brood got clearly ahead and the finisher went
in ended with the Clockwork beaten (20 of 25) or behind at the bell (3); typically "clearly ahead (cap): 4,800 of army
against the 1,922 it reckons", then Clocktower after Light Works after Clocktower, 14-19 buildings, the Clockwork out
by 14:00-16:00 (Dune Sea r0: 10:57 start, beaten 14:00; Ashford r0: 11:24 start, 14 buildings, beaten 14:46). Games
decided by 20:00: 17 of 20 in both arms with the finisher, against 11 of 20 without. Brood wins at the bell (a won game
not finished) 7 -> 1 and 3.

The two bad starts (nowave Hollowfen r1 and Cinder Steps r2) were both the "cap" trigger reckoning the Clockwork's army
at about half of what it met (2,375 reckoned, 4,795 met; 1,495 reckoned, 3,705 met): the finisher stopped at once
("the enemy here outweighs what is left") with two thirds of its army, but those games were lost later.

**But more defeats against the Clockwork: 7 and 6 against 2.** These are NOT the finisher's fights: in 11 of those 13
defeats the finisher never started (the Brood was never ahead), and the wave fix left no trace in them. They are the
games themselves: these matches do not play the same twice. The same map, seed and spots differ between the arms from the
first minutes, long before anything of this job can act (the finisher not before 8:00; the wave fix only at a wave's
goal). For every defeat without a start, the first line of the Brood's own log that differs from the base arm's same game:

| arm | game | first difference with base | finisher | wave fix line |
|---|---|---|---|---|
| fin | Frostfang r0 | 2:50 | never started | none |
| fin | Frostfang r1 | 3:58 | never started | none |
| fin | Hollowfen r1 | 3:31 | never started | none |
| fin | Cinder Steps r1 | 2:24 | never started | none |
| fin | Dune Sea r2 | 2:48 | never started | none |
| fin | Cinder Steps r2 | 5:58 | never started | none |
| fin | Greenhold r3 | 3:02 | never started | none |
| nowave | Cinder Steps r0 | 2:39 | never started | (off) |
| nowave | Frostfang r1 | 3:58 | never started | (off) |
| nowave | Cinder Steps r1 | 3:59 | never started | (off) |
| nowave | Greenhold r3 | 3:02 | never started | (off) |

The same seeds lose in every arm (Frostfang r1 and Hollowfen r1 were lost by base too, Cinder Steps r1/r2 ended behind in
base): OPTIMAL's Raptor rush against a "greedy" read early, then the Clockwork's army out-earns it. With 20 games a cell
the difference 2 v 7 is within chance (Fisher's exact test p = 0.13). I am fairly sure the finisher does not cause it,
and not sure about the wave fix; nowave (no wave fix) had 6.

**Against the Crown it was worse, so it is OFF there.** The Brood computer already finishes the Crown by its own waves
(16 of 20 outright without the finisher). With it: 10 of 20 (p = 0.10), and its army ran into the Crown's lines and
was lost 23 times ("lost: 3,920 of 8,760 is left"): what it has seen of the Crown's army is far less than the Crown
keeps at home behind its guns, and the Crown kills about four times what it loses at equal value (docs/brood_micro.md).
So against the Crown the finisher and the wave fix are off by default (`bfincrown:on` turns both on): that matchup plays
exactly as before this job.

**The mirror: no change.** 13 of 20 decided in both arms. Both Broods have the finisher, both start it (20 games, 33
starts), and they meet each other's rooted Mothers and Sires: it lost or turned back 23 times. It neither helps nor hurts.

**So, by default now:** on against the Clockwork (the owner's case) and in the mirror; off against the Crown.


## Claude's choices (for the owner)

1. **From 8:00, not 9:00 like the Crown.** The Brood gets ahead earlier and its timings go out at 6:00-7:00; 8:00 leaves
   the openings and the timings their own rules.
2. **The enemy army it reckons is what it has seen**, not a table (the Crown's choice against the Brood). Against the
   Clockwork, whose army sits on its gears out of sight, never under half its table's army at that minute. Seen alone,
   an army out of sight would count for nothing.
3. **Edge 2.5, crush 4, cap 1.5**, the Crown's numbers against the Brood; the floor 2,000.
4. **Income in the "edge" test** (the task's "income"): from the game's own income count, the one the top bar shows
   everybody (both sides' income is on the screen for every player).
5. **Halls counted as the Mother and the rooted Mound Turtles**, the same count the Crown's finisher makes of the Brood.
6. **The wave fix rides on the same switch** (`bfin:off` turns both off; `bfinwave:off` only the wave fix): the "base" arm
   is the game exactly as before this job. It is on only where the finisher is (not against the Crown): measured on its
   own (fin v nowave against the Clockwork) it made no clear difference (17 decided both; 10 v 11 won outright).
7. **The written builds (Spitter timing, Brute siege) are let go** when the finisher starts: the build is told the wave
   ended ("finisher") and does not steer it again.
8. **Flyers of the Brood's own go with the body** (Storm Challengers; Hatchlings only once enemy flyers were seen, as in
   its waves). The fathers (Sires) stay home: a Sire away from his nest fathers nothing.
9. **OFF against the Crown** (the measurement): not retuned there (a stricter trigger, e.g. "crush" only or the Crown's
   own army table as a floor, would need its own 40 games); the Brood already finishes the Crown.
10. **The "cap" trigger kept at 1.5 times** the reckoned army. Its two bad starts against the Clockwork reckoned half the
   army it met. PROPOSAL: against the Clockwork, reckon "cap" against the full table (`AIBroodVCw.table_at`) instead of
   half of it; it would have held those two, and maybe some of the good ones (4,080 v 1,690 at 10:57 won): measure first.
11. **The study's arms are 20 games a cell**, as asked; the games do not replay the same (the arms part between 2:24 and
   5:58 in the same seed), so differences under about 5 games a cell are within chance.

## Tools

- `tools/brood_finish_replay.gd`: reads a MIXED replay's keyframes and AI STORY without playing it (the cause above).
- `tools/test_brood_finish.gd`: the test.
- `tools/study/brood_finish.py`: the study (`list`, `run ARM MATCHUP --jobs 2`, `report [ARM ...] [--games] [--pairs]`).
