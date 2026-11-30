# The Serpent balance

Job serpent-balance, 29 to 30 November 2026. The owner: "Yes test it to the limit" (the Brass Serpent buff: TOUGH, with
the computer sending and growing its Serpents).

## The decision

**Nothing is turned on. Every number and every switch stays as it was on main.**

No version of the Serpent made the Clockwork computer better in any matchup. Every arm measured was the same or a little
worse than today in real games, against the Crown, the Brood and in the mirror. The decision rule asked for an arm that
helps the Clockwork in its weak matchups without pushing anything past 60/40 and without hurting the mirror; none helped,
so none becomes the default. No patch note is added, because no default changed.

The tables are in docs/serpent_balance/tables.md, the games (one folder each, with the result, the story and the Serpent
trace) in docs/serpent_balance/data/<matchup>/<arm>/, the battle lab's rows in docs/serpent_balance/data/lab/.

## What was measured

Five arms, the same games in every arm (paired):

- **A, today**: everything off.
- **B, handling only**: the push takes its Serpents as front units (`serpfront`), but only once a Serpent has 12 gears
  (`serpgrow`); until then it stays home and takes gears.
- **C, TOUGH**: B with balance 2 (more health a gear, quicker bites when grown: head 100, small gear 35, big gear 75,
  the wait between bites 0.6 + 0.035 a gear).
- **D, A LITTLE MORE BITE**: B with balance 4 (bite 6 + 1.6 a gear).
- **E, TOUGH and fed**: C, and the computer feeds its Serpents gears (`serpfeed`, new in this job, see below).

Neither C nor D came out too strong, so no in-between version was needed. E was added instead, for a reason found in
the first games (below).

**Real games**: Hard OPTIMAL against Hard OPTIMAL to 20:00 on the six parity maps, 30 games an arm a matchup, the start
spots split 15 and 15, the same 30 seeds in every arm. Against the Crown, the Brood, and the Clockwork mirror (the
switches on one side only, the side alternating). 450 games. Against the Crown the computer makes no Serpent today
(ai-lessons' kccomp dropped them there), so in arms B to E it also had `serpkeep` (it makes them again); otherwise those
arms would have been the very same games as A.

**The harass practice player** (docs/bench_harass.md) of each faction against the Clockwork computer, arms A and C, 10
games each: 60 games.

**The battle lab**: equal-value fights against every enemy army the lab knows (13 Crown, 13 Brood, 14 Clockwork) at
three sizes, the Serpents sent in by the computer's own push (never by hand): 1,188 fights.

60 games an arm were the aim if time allowed. 30 were played (the machine has two cores; the 510 games took about 26
hours); the answer was already the same in every matchup, so the second 30 were left out.

## The answer, in plain words

1. **In the lab, TOUGH works as the study said.** Grown Serpents (16 small gears) sent in by the push, alone, get a 43
   share at TOUGH (26 at today's numbers, 36 with a little more bite), above Clock Soldiers (32) and close to Pendulums
   (48). Mixed half and half with Clock Soldiers they get 24 (today 20). Nothing in the lab looks too strong: TOUGH
   Serpents still lose to the Crown's Musketeers and Horsemen and to the Brood's Venom Challengers, and they beat the
   Clockwork's own Pendulums (66). The lab agrees with the serpent study.
2. **In real games the computer's Serpents almost never grow.** In the first 15 games of each arm only about one Serpent
   in fifteen ever reached 12 gears. They died at home first. The cause: the Heavy Works builds a gear only when its queue
   is empty and 400 cogs are spare, and its queue is nearly always busy with Pendulums and Ballistas. So with serpgrow
   the Serpents stayed home as before (in the push 0 to 10% of the time), and the balance versions only made the
   Serpents that died at home a little tougher.
3. **Feeding them (arm E) fixes the growing, not the games.** With `serpfeed` many more Serpents reached 12 gears, went
   out with the push (11 to 25% of the time), and did two to three times today's damage for the cogs (67 to 107 damage
   for every 100 cogs, against 35 to 37 today). The games were still not better: overall a little worse, within the
   noise.
4. **Against the Crown, Serpents are a cost.** Today the computer makes none there. Making them again (all of B to E)
   meant five or six Serpents a game, most bought, killed and bought again near home, and more halls lost (2.0 to 3.0
   against 1.7). TOUGH was the worst of all there: 1 game won or led of 30 against 4 today, 28 lost or behind against
   18 (paired t -2.2, 8 games better and 16 worse). kccomp was right to drop them against the Crown.
5. **Against the Brood, nothing moved.** Every arm within a tenth or two of today (won or led 8 to 12 of 30 in every
   arm, today 12).
6. **In the mirror, the switched side did a little worse in every arm** (paired g -0.5 to -0.8, t about -1.4): a side
   that sends and grows its Serpents does not beat one that keeps them home. Nothing snowballed; no arm made the mirror
   lopsided.
7. **Against the harass player** TOUGH changed nothing that can be told apart from the noise (10 of 10, 6 of 10 and 9 of
   10 won or led against 10, 7 and 10 today).

All three matchups pooled (90 paired games), against today: B -0.36 (t -1.6), C -0.39 (t -2.0), D -0.20 (t -0.9),
E -0.29 (t -1.3). None is a clear harm on its own, but not one points the right way.

Why the Serpent still does not help, even fed and tougher: the computer makes only one to six, they cost cogs and the
Heavy Works' time that would otherwise go to Pendulums and Ballistas, and an army of a few Serpents among Clock Soldiers
does about as well in the lab as Clock Soldiers alone (24 against 32). A better Serpent is a better unit; the computer's
games are decided by the rest of its army and its economy.

## The numbers

Won or led / lost or behind of 30, and the paired difference against today (g is the log of our score over the
enemy's at the end; +0.3 is about a third ahead).

| arm | v the Crown | v the Brood | mirror (switched side) |
|---|---|---|---|
| A today | 4 / 18 | 12 / 17 | 18 / 9 |
| B handling only | 3 / 21, -0.15 (t -0.7) | 10 / 18, -0.16 (t -0.4) | 14 / 14, -0.77 (t -1.5) |
| C TOUGH | 1 / 28, -0.53 (t -2.2) | 10 / 19, -0.02 (t -0.1) | 14 / 12, -0.62 (t -1.4) |
| D A LITTLE MORE BITE | 0 / 25, -0.16 (t -0.6) | 8 / 20, +0.03 (t 0.1) | 16 / 12, -0.46 (t -0.9) |
| E TOUGH and fed | 3 / 23, -0.29 (t -1.1) | 11 / 19, +0.16 (t 0.5) | 13 / 16, -0.74 (t -1.4) |

(In the mirror's arm A nothing is switched: 18 to 9 there is only which side and spot "ours" happened to be, the seeds'
noise. Only the paired differences mean anything.)

The Serpents themselves (a game; damage for every 100 cogs spent on Serpents and their gears; the share of the looks a
Serpent was in the push):

| arm | v the Crown | v the Brood | mirror |
|---|---|---|---|
| A today | none made | 1.9 made, 35 a 100 cogs, 0% | 4.1 made, 37, 0% |
| B | 6.1, 21, 2% | 1.7, 32, 1% | 3.8, 59, 10% |
| C | 5.4, 32, 0% | 1.8, 53, 3% | 4.6, 72, 7% |
| D | 5.8, 37, 2% | 1.7, 41, 2% | 4.6, 78, 7% |
| E | 5.8, 42, 11% | 1.6, 67, 15% | 4.3, 107, 25% |

Income and army at 8, 12 and 16 minutes moved by a few percent at most in every arm (tables file); the only steady
difference is the halls lost against the Crown when Serpents are made there.

The battle lab (the Clockwork's share of the value killed, 50 = even):

| Clockwork army | v Crown | v Brood | v Clockwork | all |
|---|---|---|---|---|
| A: Clock Soldiers + new Serpents, the push as today | 9 | 7 | 16 | 11 |
| B: Clock Soldiers + grown Serpents, pushed | 13 | 12 | 35 | 20 |
| C: the same, TOUGH | 15 | 15 | 42 | 24 |
| D: the same, A LITTLE MORE BITE | 15 | 15 | 39 | 24 |
| B: grown Serpents alone, pushed | 19 | 15 | 42 | 26 |
| C: grown Serpents alone, TOUGH | 34 | 26 | 69 | 43 |
| D: grown Serpents alone, A LITTLE MORE BITE | 25 | 19 | 63 | 36 |
| C with new Serpents (no serpgrow), TOUGH | 16 | 16 | 45 | 26 |
| for comparison: Clock Soldiers alone | 17 | 23 | 54 | 32 |
| for comparison: Pendulums + Winders | 23 | 42 | 88 | 48 |

## What this job added (all off)

- `serpbal:<n>:t<side>`: a balance version for one side only (the mirror). `serpbal:<n>` alone is as before (both sides).
  BrassSerpent.stats_for takes the side; the gears breaking off and a new gear's health follow the Serpent's own side.
- `serpfeed` (scripts/serpent_study.gd, BrassSerpent.ai_produce): the computer queues a gear behind one other job at the
  Heavy Works (not only when it is idle), with 120 cogs spare (not 400), small gears only, up to three in store.
- tools/study/serpent_balance.py: the games, the harass games, the lab arms and the reports.

## Claude's choices for the owner to confirm

1. The decision rule was read as: an arm becomes the default only if it makes the Clockwork measurably better somewhere
   and worse nowhere. No arm made it better anywhere, so the default is unchanged. TOUGH is not harmful against the
   Brood or in the lab; if the owner wants the Serpent stronger for human players anyway, `serpbal:2` is the version to
   make the default, with serpkeep left off (the computer should not make Serpents against the Crown).
2. Against the Crown, arms B to E had `serpkeep` (the computer makes its Serpents there again). Without it the computer
   makes none and those arms would be today's games.
3. Arm E (feeding) was added after the first games showed the Serpents never grew; no in-between balance version was
   added, since neither C nor D looked too strong or too weak in the lab.
4. 30 games an arm, not 60: the answer pointed the same way in every matchup, and 60 would have taken another day.
5. The harass games ran to 20:00 like the others (the bench-harass study used 15:00), since grown Serpents come late.
6. "Halls lost" is a side's most halls minus its halls at the end (all of them when beaten); the Serpents' cost is the
   head and the gears at the most it had.
7. The lab's own Clockwork enemies with Serpents (Se, KSe) get the same balance version as our side in that arm.
8. The machine's spare disk was too small to import the whole project: art/ (not needed to run the game) was kept out of
   the import with a local art/.gdignore, not committed.

## Tests

Run on this branch's code (every switch off, so the computer plays as on main), before and after the games:

- test_brass_serpent: the same four known failures as on main before and after (two save checks, and the two checks
  that expect Serpents against the Crown, which ai-lessons' kccomp stopped; docs/serpent_study.md); every other check
  passes.
- test_cw_tier2, test_cw_army, test_clockwork_eco, test_clockwork_army, test_clockwork_home: pass (after; before, the
  serpent study ran them on the same code with the same result).

No test needed new numbers: no default changed.
