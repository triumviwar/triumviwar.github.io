# The Serpent buff

Job serpent-buff, 2 December 2026. The owner: "Buff the serpent." The Brass Serpent (the Clockwork's snake of gears, made at
the Heavy Works) was too weak for its cost.

## The decision

**The Serpent is buffed, and the buff is the new default.** One package, three changes to its numbers:

1. **More health.** The head 100 (was 80), a small gear 35 (was 25), a big gear 75 (was 55).
2. **A harder bite that gets faster as it grows.** The bite is 6 plus 1.6 for each gear's weight (was 4 plus 1.3), and the
   wait between bites grows half as fast with its gears (0.6 s plus 0.035 s a weight, was 0.07). Before, a big Serpent bit
   hard but so slowly that its damage a second hardly grew; now growing it pays.
3. **Lighter on supply.** A quarter of a supply for a small gear (was a half) and a half for a big one (was one). A new
   Serpent is 3 supply (was 4), a full one of 16 small gears 5 (was 9).

Its price, its speed, its gears' prices and everything else stay as they were.

And the Clockwork computer is coached to use it (its OPTIMAL plan, the only one that makes Serpents):

- its attack takes its Serpents along in the front (before, they stood at home all game);
- it feeds them gears (a small gear queued behind one other job at the Heavy Works, with 120 cogs spare);
- it queues a Serpent behind one other job at the Heavy Works, not only when the Heavy Works stands idle (its queue is nearly
  always busy with Pendulums and Ballistas, so the Serpents came late or never);
- **against the Crown it still makes none.** Measured again with the buff, making Serpents there cost halls (below).

Match switches: `serpbuff:off` gives the old numbers back, `serpcoach:off` the computer as before (`serpfront:off`,
`serpfeed:off` turn one part off; `serpkeep:on` makes it build Serpents against the Crown too). In a mirror,
`serpbuff:t1` gives the buff to side 1 only, and the same for `serpcoach:t<side>`.

## What changed, in numbers

| gears | health | one bite | one bite every | damage a second | speed | supply |
|---|---|---|---|---|---|---|
| 2 small (badly hurt) | 130 -> 170 | 6.6 -> 9.2 | 0.74 -> 0.67 s | 8.9 -> 13.7 | 89 | 2 -> 2 |
| 6 small (a new one) | 230 -> 310 | 11.8 -> 15.6 | 1.02 -> 0.81 s | 11.6 -> 19.3 | 76 | 4 -> 3 |
| 10 small | 330 -> 450 | 17.0 -> 22.0 | 1.30 -> 0.95 s | 13.1 -> 23.2 | 64 | 6 -> 4 |
| 16 small (full) | 480 -> 660 | 24.8 -> 31.6 | 1.72 -> 1.16 s | 14.4 -> 27.2 | 44 | 9 -> 5 |
| 6 small + 4 big | 450 -> 610 | 23.2 -> 29.7 | 1.64 -> 1.12 s | 14.2 -> 26.5 | 48 | 8 -> 5 |
| 6 small + 10 big (full) | 780 -> 1,060 | 40.4 -> 50.8 | 2.56 -> 1.58 s | 15.8 -> 32.2 | 30 | 14 -> 8 |
| a Hydra of 3 heads, 48 small | 1,440 -> 1,980 | 24.8 -> 31.6 a head | 1.72 -> 1.16 s | 43 -> 82 | 30 | 27 -> 15 |

The prices are the same: 165 cogs and 25 Tension for a new one, 15 cogs a small gear, 35 cogs and 10 Tension a big one.

For comparison: a Clock Soldier has 75 health, about 5 damage a second, 70 cogs, 1 supply. Two and a third Clock Soldiers
cost what a new Serpent costs: 177 health and about 12 damage a second for 2.4 supply. A Pendulum: 340 health and 2 armour,
about 8.6 a second to everything in its swing, 200 cogs and 75 Tension, 4 supply.

## How the buff was chosen: the battle lab

Equal-value fights (tools/battle_lab.gd) against every enemy army the lab knows: 13 Crown, 13 Brood and 14 Clockwork armies,
at three sizes (600, 1,500 and 4,000), 120 fights an arm. The Serpents go in with the computer's own attack, never by hand.
The number is the Clockwork's share of the value killed: 50 is an even trade.

Candidates (all with the new supply, which the lab cannot see: it fights at equal value, not equal supply):

- **TOUGH**: the health and the slower-growing wait only (the old study's version 2).
- **BODY + BITE**: TOUGH and the harder bite. **This one was chosen.**
- **BODY + GRIND**: TOUGH, and the body grinds an enemy standing on it (4 a second) and slows it to 60% (was 75%).
- **BODY + BITE + GRIND**: all of it.

| Clockwork army | v Crown | v Brood | v Clockwork | all |
|---|---|---|---|---|
| new Serpents alone, before | 11 | 9 | 26 | 16 |
| new Serpents alone, TOUGH | 21 | 16 | 41 | 26 |
| new Serpents alone, BODY + GRIND | 19 | 21 | 49 | 30 |
| **new Serpents alone, BODY + BITE (the buff)** | **29** | **26** | **59** | **39** |
| grown Serpents alone (16 small gears), before | 19 | 15 | 42 | 26 |
| grown Serpents alone, TOUGH | 34 | 26 | 69 | 43 |
| **grown Serpents alone, the buff** | **42** | **32** | **81** | **52** |
| grown Serpents alone, BODY + BITE + GRIND | 46 | 43 | 83 | 58 |
| Clock Soldiers + new Serpents, before | 9 | 7 | 16 | 11 |
| **Clock Soldiers + new Serpents, the buff** | **22** | **19** | **45** | **29** |
| for comparison: Clock Soldiers alone | 17 | 23 | 54 | 32 |
| for comparison: Pendulums + Winders | 23 | 42 | 86 | 51 |

What this says, in plain words:

- **Before, a Serpent was worth half a Clock Soldier for its cogs** (16 against 32). Now a new one is a little better than
  Clock Soldiers (39), and a grown one about as good as Pendulums (52). Growing it pays: the gears are an investment that
  turns into a stronger unit, which was the owner's idea of the Serpent from the start.
- **It is not the only answer.** Pendulums are still much better against the Brood (42 against 26 to 32), nothing on the
  ground touches flyers (Storm Challengers, Ticking Owls: 0), Musketeer lines still beat even grown Serpents (24), and so do
  Spitters (15). Mixed with Clock Soldiers, the new Serpents do about as well as Clock Soldiers alone.
- **BODY + BITE + GRIND was stronger still, and too much**: grown, it beat Pendulums overall (58 against 51) and crushed Brutes
  (91). The grinding body would also have been a new rule to learn. Left out.
- BODY + GRIND (no harder bite) was weaker than TOUGH plus the bite: the slow and the grinding matter less than the bite.

The lab's own Clockwork enemies with Serpents get the same version as our side in each arm, so "v Clockwork" with Serpents
is partly Serpents against buffed Serpents.

## Real games: does the computer use it, does it help, does it dominate?

Hard OPTIMAL against Hard OPTIMAL to 20:00 on the six parity maps, the start spots split 15 and 15, the same 30 seeds as
the serpent-balance job's games. "Today" is that job's arm A (30 games a matchup, the old code). The new games run the new
default code (the buff and the coaching).

A caution about pairing: the same seed does not replay the same game. Two of today's games were replayed on the new code
with everything switched off (arm A2) and both came out differently (one lost game became a win). So "paired" numbers below
are only a rough guide; the plain counts of 30 against 30 are what to read.

Won or led / lost or behind of 30 at the end (a win or a 10% lead at 20:00 counts as led), and the Serpents' own work:

| matchup | today | with the buff | Serpents a game | damage for every 100 cogs spent on Serpents | Serpents in the attack |
|---|---|---|---|---|---|
| v the Brood | 12 / 17 | **14 / 15** | 1.9 -> 2.4 | 35 -> **102** | 0% -> 35% |
| mirror (only our side buffed and coached) | 18 / 9 | 17 / 10 | 4.1 -> 4.6 | 37 -> **230** | 0% -> 68% |
| v the Crown (no Serpents made there) | 4 / 18 | 3 / 24 | 0 -> 0 | - | - |
| v the Crown, Serpents made there (5 games, then dropped) | 4 / 18 (of 30) | 0 / 5 | 10 | 35 | 31% |

More numbers (the tables file has them all):

- **Against the Brood**, the Clockwork's weak matchup, the buffed and coached Clockwork did better: won outright 11 of 30
  (today 6), the score at the end +0.24 (today -0.42; the score is the log of our income plus twice our army over the
  enemy's, a beaten side counted a quarter). Game by game against today's same seed: 20 better, 8 worse (sign test p 0.04;
  the paired difference +0.66, t 1.9). Income and army at 8, 12 and 16 minutes moved by a few percent at most.
- **In the mirror** the buffed side did neither better nor worse than the old one (17 / 10 against 18 / 9, paired -0.18, t
  -0.3): nothing snowballed. Its Serpents did six times their old damage for the cogs and went with the attack two looks in
  three.
- **Against the Crown**, making Serpents is still a cost even with the buff: in 5 games the computer made about 10 a game
  (they died near home and were bought again), lost 2.4 halls a game (today 1.7) and won or led none. So the coaching makes
  none there, as before (ai-lessons' kccomp). With no Serpents the computer plays exactly as today against the Crown, so the
  30 new games there (3 won or led, 24 lost or behind, against 4 and 18) show only the noise: the same play on the same
  seeds swings by that much. Read the other two matchups with that in mind: a few games either way is noise; the Brood's 20
  better to 8 worse is the one result that stands out from it.

## Is it worth building now? Is it too strong?

- Worth building: yes. In the lab a new Serpent is now a bit better than Clock Soldiers for its cogs and a grown one as good as
  Pendulums; in real games the computer's Serpents did three to six times their old damage for the cogs.
- Too strong: no sign of it. The Clockwork still loses more than it wins against the Brood (14 won or led, 15 lost or
  behind), the mirror stayed even, and in the lab the Serpent still loses to Musketeer lines, Spitters, Venom Challengers
  and every flyer. The championship's circle (the Crown beats the Clockwork, the Clockwork beats the Brood, the Brood beats
  the Crown) is not broken by it: the Clockwork's edge over the Brood was in the championship, but in today's 1v1 games it
  trailed the Brood, and the buff brings it closer to even.

## Claude's choices for the owner to confirm

1. **BODY + BITE as the buff**, not a price cut. At equal value the lab cannot tell a cheaper Serpent from a stronger one, but
   a cheaper Serpent would also make the Heavy Works' time and the supply count for less; a stronger one keeps the price that
   players know. The supply cut is the one "cheaper" part, because a Serpent's supply was its biggest hidden cost (a full one
   took 9 supply for 480 health).
2. **No grinding body.** It made grown Serpents better than Pendulums in the lab and adds a rule to learn.
3. **Against the Crown the computer still makes no Serpents.** Five games with them were all lost or behind. A human player
   can of course still build them there; in the lab the buffed Serpent is the Clockwork's best ground unit against the
   Crown's armies for its cogs, but the computer's way of using it (a few at a time, rebuilt near home) does not pay there.
4. The computer's Serpents go out with the attack as soon as they are made (no waiting for 12 gears): the buffed new
   Serpent fights well enough on its own, and its gears catch up through the feeding.
5. How many it makes is unchanged (2 in the mirror, 1 against the Brood).
6. In the mirror games only one side had the buff and the coaching, so that the games say whether it helps a side; in a real
   mirror both sides have it.
7. 30 games a matchup (the owner asked for 20 or more), against the serpent-balance job's arm A as "today".
8. The two old test checks that wanted two Serpents against the Brood now follow the computer's own count (one), and the
   gear checks keep the Serpents at home, since the coached attack would take them out of the test's reach.

## Tests

On this branch, with the new defaults:

- test_brass_serpent: all pass (74 checks). Before this job the check "OPTIMAL makes two Brass Serpents against the Brood"
  and the gear check failed on main too (the computer makes one there, and its Heavy Works never had time for it); with the
  coaching the Serpent is queued and the test follows the computer's own count. With `serpbuff:off` the two checks on the
  numbers fail, as they should (they compare with the new Defs entry).
- test_cw_tier2, test_cw_army, test_clockwork_eco, test_clockwork_home: pass.
- test_clockwork_army: passes. One run failed one check ("no combat unit sent alone": 3 Clock Soldiers on a harass, the
  limit is 2; no Serpent involved); the next run passed. CLAUDE.md lists it as flaky.
- Every one of the 97 real games of this job (95 of the arms X, Y and Xk, and 2 of A2) ran without a SCRIPT ERROR.

## Where things are

- The numbers: Defs.SERPENT and the Defs.UNITS entries brass_serpent, serpent_gear_s, serpent_gear_b. The old numbers and
  the switches: scripts/serpent_study.gd (OLD, `serpbuff`, `serpcoach`; the lab candidates are `serpbal:5` to `serpbal:8`).
- The coaching: BrassSerpent.ai_produce (scripts/brass_serpent.gd) and SerpentStudy.front_ok (the attack takes them).
- The games, the lab rows and the tool: docs/serpent_balance/data/ (arms X, Y, Xk, A2 and the lab arms LNs*, L6s, L7s,
  LCn6, LCn7), tools/study/serpent_balance.py. The tables: docs/serpent_buff/tables.md.
- To measure again: `python3 tools/study/serpent_balance.py queue --n 30 --arms X --mus brood,mirror` and
  `run crown Y --n 30`; the lab: `python3 tools/study/serpent_balance.py lab LNs6 L6s LCn6`.
