# The Brass Serpent study

Job serpent-study, 29 November 2026. The owner: "Make a brass snake study so we discover why is it weak? Maybe it's not
being correctly deployed and used?"

No default number changed. Every change in the game is a switch, and every switch is off unless this page says it is on.
The full lab tables are in docs/serpent_study/tables.md, the numbers behind them in docs/serpent_study/data/ (one line a
fight) and docs/serpent_study/games/ (one folder a real game, with the Serpent trace). Pictures are in
docs/shots/serpent_study/.

## The answer, in short

It is both. In the battle lab, using it well triples its result (the owner's guess is right); even used well, a new
Serpent gets only half of what Clock Soldiers of the same price get (its numbers). In real games the computer makes so
few Serpents (one or two) that neither shows in the results.

1. **The computer never sends its Serpents anywhere.** The Clockwork computer's army goes out as "the push"
   (scripts/ai_cw_push.gd). The push takes Clock Soldiers, Pendulums, Springers and Netters as its front, Ballistas and
   the Great Winder behind them. The Brass Serpent is in neither list. So in a real game no push ever took a Serpent: they
   stood at home, fed with gears, and only fought what walked into the base. In the battle lab it was the same: the lab
   hands the army to the push, the push gave the Serpents no order, and they stood where they were put while the rest
   marched off. Every "the Serpent loses to everything" number so far was measured on Serpents that were left behind.
2. **Even used well, a new Serpent is weak for its price.** Sent at the enemy by hand, a new Serpent (6 small gears)
   gets about half of what the same money in Clock Soldiers gets. Its bite is about half a Clock Soldier line's for the
   same cogs, and its health only a little more.
3. **Small gears help; big gears and Hydras mostly don't.** A Serpent grown to 16 small gears, sent in well, does about
   as well as Clock Soldiers. Big gears make it slow and add little bite. A three-headed Hydra is very good against
   the Clockwork's own Pendulums, and poor against the Crown and the Brood.

So: the computer's handling is the first fault (fixed here behind a switch), and the numbers are the second (four
balance versions measured, none turned on: the owner decides).

## What the Serpent is for

The Brass Serpent is the Clockwork unit made of gears, built at the Heavy Works (docs/brass_serpent.md). New, with 6
small gears, it is meant to be a quick biter for about two Clock Soldiers' price. Fed more gears it is meant to grow
into a slow wall of brass that tanks for the army: its body winds up the Clockwork units standing on it, and slows the
enemies that cross it. Several Serpents can link into a Hydra with a head each.

## How it was measured

- **The battle lab** (tools/battle_lab.gd, the battle matrix's lab): two armies of equal value fight in the open, each
  side its own Hard computer, the retreat taken away. The score is the Clockwork's share of the value killed: 50 is an
  even trade, 100 means it killed everything and lost nothing. The Clockwork side was the Serpents (85% of the value,
  Winders 15%), or Clock Soldiers and Serpents (45% and 40%, Winders 15%). The enemies were ten armies: the Crown's
  Musketeers, its usual wave (Musketeers, Cannons, Horsemen), Musketeers and Horsemen, Horsemen alone; the Brood's
  Raptors, Raptors and Spitters, Brutes, Venom Challengers; the Clockwork's Clock Soldiers and Pendulums. Three sizes
  (600 early, 1,500 mid, 4,000 late). 30 to 60 fights a way of using it, 750 fights in all.
- New in the lab for this study: every Serpent is traced each half second (when it first bites, how long it stands idle,
  how far it stands behind its own side, the units on its body, the enemies slowed, its bites and the damage they really
  did). The lab can also grow the Serpents before the fight (`serpgears:16s`, `6s4b`, `6s10b`, counted at their
  gears' prices), link them into Hydras (`serphydra:3`), and drive them by hand (`serpcmd:amove`, `shoot`, `screen`).
- A second score, "health counted", also counts the health lost by the units still alive: a Serpent that lost most of
  its gears but lives has paid for them too. It moves the numbers a little and changes no conclusion.
- **Real games** (tools/serpent_trace.gd, tools/study/serpent_games.py): Hard OPTIMAL Clockwork against a Hard OPTIMAL
  enemy to 20:00 on the six parity maps, 10 games a block, 90 games in all, the same 10 pairings in every block of a matchup. Every
  Serpent traced every 5 seconds: its gears and heads, its order and target, whether the push has it, how far it is from
  home and from the nearest enemy, and its damage.

## 1. How it is used today

### In real games

The Clockwork computer builds Serpents only on its OPTIMAL plan: two against the Clockwork, one against the Brood (after
its Pendulums), and none against the Crown since ai-lessons (kccomp) dropped them there.

Traced in 20 games (10 against the Brood, 10 Clockwork mirrors; blocks base_brood and base_mirror):

- **No push ever took a Serpent.** In 0% of the looks was a Serpent part of the computer's push. They spent 75 to 80%
  of the game standing idle near home, and only 5% of it near a fight.
- **They fought only what came to the base, one at a time.** A Serpent did 35 damage in its life against the Brood and
  31 in the mirror, against 190 cogs and Tension spent on it (about 12 to 14 damage for every 100 spent on Serpents and
  their gears).
- **The computer kept buying new ones.** It wants one Serpent against the Brood and two against the Clockwork; each one
  killed at home was bought again, new, with 6 gears: 15 Serpents in 10 games against the Brood, 29 in the mirror (of the
  mirror's that died, half lived 20 seconds or less, made at a base under attack).
- **The gears went into Serpents that never left home.** In the first mirror game traced (docs/serpent_study/games is
  the data; the first trace was a trial run) one side grew a Hydra of three heads and 34 gears, 1,125 health, by 15:45.
  It did no damage at all in the whole game: it stood idle at home 107 of its 157 looks. Seven Hydras were made in the
  ten mirror games; none went out.

### In the lab

The lab hands the Clockwork army to the computer's push. The push walks its front (the Clock Soldiers) toward the enemy
and gives the Serpents no order at all.

- Clock Soldiers and Serpents together: the Serpents stood **idle 67% of the fight**, first bit something **14 seconds**
  after the armies met, and stood on average **556 pixels further from the enemy** than their own Clock Soldiers. The
  Clock Soldiers fought alone, half the army's value, and lost; then the enemy walked over to the Serpents.
- Serpents alone: they stood where they were put and waited for the enemy to come to them (the Crown's Musketeers come
  to them and shoot them from out of reach). Each Serpent did 36 damage in its whole life, about a sixth of its own
  health.
- The share the Clockwork got: **3** for Serpents alone and **4** with Clock Soldiers. Clock Soldiers alone, on the same
  fights, get **19**; Pendulums **39**.

Pictures: today_serpents_left_behind.jpg and today_serpents_left_behind_2.jpg (the three Serpents at the top stand far
back while the Clock Soldiers fight the Musketeers below).

## 2. Deployed well by hand

The same fights, the Serpents now sent in as a player would. Numbers are the Clockwork's share (50 = even). Clock
Soldiers and Pendulums are there to compare.

| How the Serpents were made and used | v the Crown | v the Brood | v the Clockwork | all | early / mid / late |
|---|---|---|---|---|---|
| today: new Serpents, left by the push | 1 | 3 | 7 | **3** | 3 / 4 / 3 |
| today: Clock Soldiers and new Serpents | 3 | 4 | 5 | **4** | 3 / 5 / 4 |
| new Serpents (6 small gears), sent at the enemy | 12 | 7 | 13 | **10** | 8 / 12 / 11 |
| full Serpents (16 small gears), sent at the enemy | 16 | 14 | 23 | **17** | 19 / 17 / 13 |
| full big Serpents (6 small, 10 big gears) | 8 | 11 | 19 | **11** | 13 / 10 / 10 |
| Hydras of three heads (48 small gears) | 9 | 9 | 47 | **17** | 20 / 14 / 16 |
| full Serpents sent at the enemy's shooters | 9 | 5 | 13 | **8** | 11 / 7 / 7 |
| Clock Soldiers with new Serpents sent in beside them | 6 | 10 | 16 | **9** | 5 / 12 / 12 |
| Clock Soldiers with full Serpents walking ahead as a wall | 10 | 7 | 14 | **10** | 8 / 11 / 10 |
| for comparison: Clock Soldiers alone | 16 | 18 | 27 | **19** | 20 / 22 / 16 |
| for comparison: Pendulums | 26 | 37 | 69 | **39** | 38 / 46 / 33 |

What this says:

- **Using it well triples its result** (3 to 10 for new Serpents). That is the "not deployed" half.
- **A new Serpent, used well, still gets only half of Clock Soldiers' share** (10 against 19). That is the "numbers" half.
- **Small gears pay.** Grown to 16 small gears it reaches Clock Soldiers (17 against 19): each small gear adds 25 health
  for 15 cogs, cheaper health than anything else the Clockwork has.
- **Big gears do not.** 6 small and 10 big gears (640 in value, 14 supply, speed 30) does worse than 16 small (340 in
  value, 9 supply, speed 45): 11 against 17. A big gear costs three times a small one in cogs and Tension and gives about
  twice the health, adds little bite, and makes it crawl.
- **The Hydra is a Pendulum killer.** Three heads on 48 gears get 69 against Pendulums and 47 against the Clockwork, but
  only 9 against the Crown and the Brood. Its many heads bite slow, armoured Pendulums all at once; quick Musketeers,
  Horsemen and Raptors do not stand still to be bitten.
- **Sending them at the shooters** (the Musketeers behind, the Spitters) does worse than sending them at the nearest
  enemy: on the way they pass the enemy's front and are hit by everything.
- **Walking ahead of the Clock Soldiers as a wall** does no better than plain attacking. In fights of 20 to 40 seconds
  the body's tricks hardly matter: on average only 0.3 to 0.6 of its own units stood on its body at any moment (the
  winding), and about one enemy at a time was slowed by crossing it.
- **What hurts it most:** the Crown's Musketeers and Horsemen (it is a melee unit a little faster than a Musketeer, and
  the Crown computer steps back as it shoots; Horsemen ride round it), and the Brood's Venom Challengers (0 to 15 in
  every way it was tried). Every Clockwork army loses to those in the lab; the Serpent only loses more.

Pictures: hand_full_serpents_as_a_wall.jpg and hand_full_serpents_as_a_wall_fight.jpg; hand_hydras_v_raptors.jpg and
hand_hydras_v_raptors_fight.jpg (three Hydras of 48 gears facing Raptors).

### Why a new one is weak: the numbers per cog

Its health and bite come from its gears (Defs.SERPENT). Counting a bite's whole cycle (the aim of a quarter second
and the wait between bites), and the value as cogs plus Tension:

| | health | damage a second | value | supply | speed |
|---|---|---|---|---|---|
| new Serpent, 6 small gears | 230 | 9.3 | 190 | 4 | 77 |
| full, 16 small gears | 480 | 12.6 | 340 | 9 | 45 |
| full, 6 small and 10 big | 780 | 14.4 | 640 | 14 | 30 |
| the same value in Clock Soldiers as a new Serpent (2.7 of them) | 204 | 17.7 | 190 | 2.7 | 68 |
| the same value in Clock Soldiers as a full small one (4.9 of them) | 364 | 31.8 | 340 | 4.9 | 68 |

The bite hardly grows with the gears: each gear makes the bite a little bigger, and the wait between bites a little
longer by about the same share. So 10 more small gears give 250 more health but only 3 more damage a second. A Serpent
is mostly health; it has about half the bite of Clock Soldiers of the same price, and it bites one enemy at a time. The
health is cheaper than Clock Soldiers' (that is why the full small Serpent catches up), but it all sits in one body:
the enemy's area weapons (canister, round shot, shells, a Pendulum's swing) hit several gears at once and do up to 50%
more (Defs.SERPENT "split").

## 3. The computer's handling: what was changed (switches)

All in scripts/serpent_study.gd. A switch is `serp<name>:on` or `:off`, or `serp<name>:t<n>` for side n only (a mirror's
fixed side against the old one).

- **`serpfront`: the push takes its Serpents as front units.** One line in AIClockwork's push (`_front_kind`): a
  Serpent now marches in the front line and attack-moves into fights with the rest. In the lab (Clock Soldiers and new
  Serpents): the Serpents now first bite **0.8 seconds** after contact (was 14), stand **44 pixels ahead** of their
  Clock Soldiers (were 556 behind), are idle 1% of the time (was 67%); the share goes from **4 to 10** (health counted
  12 to 19). With full Serpents (16 small gears) in the same line it does worse (7): their speed of 45 holds the whole
  line back or leaves them behind it.
- **`serpgrow`: with serpfront, the push takes a Serpent only once it has 12 gears.** Until then it stays at home,
  where the computer already feeds it gears. Made after the first real games: there, a new Serpent sent out with the
  push died in 20 to 70 seconds doing little, and the computer bought another.
- **`serpnone`: the computer makes no Serpent at all** (as the old `serpent:off`, but it can be given to one side
  only, for the mirror).
- **`serpkeep`: the computer keeps making its Serpents against the Crown** though ai-lessons' kccomp dropped them (to
  measure Serpents used well there, with the rest of kccomp's army kept).

### The switches in real games

Ten games a block, the same ten pairings as the block they are compared with (the first line of each matchup). "g" is
the log of the two sides' score at 20:00 (income earned plus twice the army; a beaten side's counted a quarter), so +0.3
means about a third ahead. "Better" and "worse" count the games against the same pairing in the first block.

Against the Brood:

| Block | won / led / behind / lost | g | paired v today | Serpents made | damage a Serpent | in the push | near a fight |
|---|---|---|---|---|---|---|---|
| today | 3 / 2 / 2 / 3 | +0.14 | | 15 | 35 | 0% | 5% |
| serpfront | 3 / 1 / 2 / 4 | -0.14 | -0.28 (t -0.6), 3 better, 6 worse | 24 | 81 | 33% | 31% |
| serpfront + serpgrow | 5 / 1 / 3 / 1 | +0.80 | +0.67 (t 1.1), 6 better, 4 worse | 12 | 49 | 2% | 6% |
| no Serpents at all (serpnone) | 2 / 1 / 4 / 3 | -0.27 | -0.40 (t -1.1), 3 better, 4 worse | 0 | | | |
| serpfront + balance 2 (TOUGH) | 2 / 1 / 1 / 6 | -0.68 | -0.82 (t -1.4), 3 better, 6 worse | 23 | 109 | 40% | 33% |

The Clockwork mirror ("our" side switched, the other side as today):

| Block | won / led / behind / lost | g | paired v today | Serpents made | damage a Serpent | in the push | near a fight |
|---|---|---|---|---|---|---|---|
| today | 6 / 0 / 0 / 3 (1 even) | +0.75 | | 29 | 31 | 0% | 5% |
| serpfront | 4 / 1 / 0 / 5 | -0.17 | -0.92 (t -0.8), 4 better, 5 worse | 38 | 265 | 76% | 28% |
| serpfront + serpgrow | 2 / 1 / 1 / 5 (1 even) | -0.71 | -1.46 (t -1.7), 4 better, 6 worse | 52 | 89 | 8% | 18% |
| no Serpents at all (serpnone) | 5 / 0 / 2 / 3 | +0.32 | -0.43 (t -0.4), 4 better, 5 worse | 0 | | | |

(In the mirror "today" our side won 6 of 10 with nothing switched: the mirror's pairings lean one way, and one game
swings g by 2 or 3 either way. Only the paired differences mean anything there, and none is beyond the noise.)

What the games say:

- **serpfront does what it should.** The Serpents now go out with the army (33% of the looks against the Brood, 76% in
  the mirror) and do 2 to 9 times the damage (35 to 81 a Serpent against the Brood, 31 to 265 in the mirror; for every
  100 spent on them, 14 to 39 and 12 to 138).
- **But the games are not better.** Against the Brood 6 of 9 pairings were worse, in the mirror 5 of 9; both within the
  noise. Sent out, a new Serpent dies sooner (median life 80 s against 160 against the Brood, 40 s in the mirror) and the
  computer buys another: 24 against 15, 38 against 29. At its price a new Serpent trades badly, and trading more of
  them does not win games.
- **serpgrow** keeps them home until they have 12 gears, so few go out (2% and 8% of the looks): against the Brood it
  was the best block (+0.67, t 1.1, 6 better and 4 worse); in the mirror the worst (-1.46, t -1.7), with many more
  Serpents bought (52). Both within the noise, and pulling opposite ways.
- **serpfront with balance 2** (the Serpents tougher, sent out with the army) against the Brood: the Serpents did the
  most damage of any block (109 each), and the games were the worst (-0.82, t -1.4, 6 of 9 worse), also within the
  noise.
- **Making none at all** (serpnone) is no better either (-0.40 and -0.43, within the noise). The computer makes only
  one or two Serpents: whatever it does with them, they are too few to change a game.
- Against the Crown the computer makes no Serpent since ai-lessons (kccomp), and the lab says Serpents used well still
  lose there (the Crown's Musketeers and Horsemen keep away from a melee unit): no real games were run against the Crown
  (see Claude's choices).

## 4. The numbers: four balance versions (switches, all off)

`serpbal:<n>`, a match switch, changes the Serpent's numbers for that match only (scripts/serpent_study.gd BAL; the
stats come through BrassSerpent.stats_for, the gears breaking off, the body's slow). Measured in the lab with the
Serpents sent in by hand.

| Version | What changes | new (6 small) | full (16 small) | Clock Soldiers and new Serpents, pushed |
|---|---|---|---|---|
| today | bite 4 + 1.3 a gear, health 80 + 25 a small gear + 55 a big one, wait 0.6 + 0.07 a gear | 10 | 17 | 10 |
| 1, BITE | bite 8 + 2.0 a gear | 25 | 40 | |
| 2, TOUGH | health 100 + 35 a small gear + 75 a big one, wait 0.6 + 0.035 a gear | 18 | 32 | 13 |
| 3, GRINDER | as 1, and an enemy on its body takes 6 a second and walks at 60% (was 75%) | | 43 | |
| 4, A LITTLE MORE BITE | bite 6 + 1.6 a gear | 16 | 24 | |
| for comparison | Clock Soldiers 19, Pendulums 39 | | | |

- **1 (BITE)** makes a new Serpent better than Clock Soldiers (25 against 19) and a full one as good as Pendulums (40).
  Strong: the full Serpent becomes the Clockwork's best ground unit against the Crown's usual wave (70).
- **2 (TOUGH)** brings a new Serpent to Clock Soldiers' level (18) and makes growing it pay (32): the design's own
  idea, a quick biter that grows into a tank, now worth its cogs. The bite per second grows with the gears, since the
  wait between bites grows half as fast.
- **3 (GRINDER)** is the strongest (43) and adds a new rule (damage on the body). Not recommended: the body would need
  to be shown as dangerous ground, and it is the most to learn.
- **4 (A LITTLE MORE BITE)** is the softest: a new Serpent near Clock Soldiers (16), a full one a little better (24).

## Recommendation

**Leave every switch off for now. Nothing changed by default.** No change to the computer's handling measured better in
real games, and the balance is the owner's call.

1. **The "loses to everything" verdict was unfair to the Serpent.** The battle matrix measured Serpents that nobody
   moved. Used as a player would use them, new Serpents get 10 instead of 3, and Serpents grown with small gears get
   17, as good as Clock Soldiers (19).
2. **The computer's fault is real but changes little.** Its push forgets the Serpent; `serpfront` fixes that and the
   Serpents then fight and do 2 to 9 times the damage. But the computer makes only one or two, and with today's numbers a
   new one trades worse than Clock Soldiers, so sending them in made no measurable difference to the games (nor did
   keeping them home to grow, nor making none). With today's numbers I would not turn it on by itself.
3. **The numbers are what makes it weak.** A new Serpent has about half the bite of Clock Soldiers of the same price,
   and each gear adds health but almost no bite per second. If the owner wants the Serpent to matter, **balance 2
   (TOUGH)** is my pick: a new Serpent as good as Clock Soldiers for its price, growing it worth the cogs (32, between
   Clock Soldiers and Pendulums), the design's idea kept (fast and light when new, a tough wall when grown). **Balance 4**
   is the soft option (16 new, 24 full). Balance 1 makes a full Serpent as strong as Pendulums; balance 3 adds a new
   rule.
4. **If a balance version is chosen, turn `serpfront` and `serpgrow` on with it, and measure again with more games.**
   The one real-game block of balance 2 (against the Brood, Serpents pushed) was worse, within the noise: ten games a
   block cannot see a change smaller than about half a "g". A study of 30 games a block, all three matchups, would be the
   next step.
5. **Small gears, not big ones.** Whatever the numbers, the computer should buy small gears: big ones cost three times
   as much for twice the health and make the Serpent crawl (11 against 17 in the lab). Today it switches to big gears once
   it has 80 Tension. (Not built: a one-line change in BrassSerpent.ai_produce, for the owner to decide with the balance.)
6. **The Hydra** is worth keeping as the late answer to Pendulums (69 against them, the best of anything measured at
   today's numbers; Pendulums get 48 against Pendulums), not as a general army.

## Claude's choices for the owner to confirm

1. The lab's Serpent army is 85% Serpents and 15% Winders, as the battle matrix's "Se"; with Clock Soldiers 45% and 40%
   ("KSe"). The real-game blocks are 10 games each.
2. Grown Serpents in the lab are counted at their gears' prices (a small gear 15 cogs, a big one 35 cogs and 10
   Tension, one for one), not at the time it takes to grow them.
3. "Sent in by hand" (`serpcmd:amove`): every half second a Serpent with nothing to bite is attack-moved at the middle
   of the enemy's fighters. A player could do better (pull a hurt one back to be mended, pick the moment): this is a
   plain good use, not the best.
4. The riding test (Clock Soldiers walking on the Serpents' bodies, `serpcmd:ride`) was written but not run: in
   fights of 20 to 40 seconds the winding cannot matter, and only half a unit stood on a body at a time in the other
   tests.
5. The balance versions change only the Serpent's stats, never its price, so they work in real games too. A cheaper
   Serpent would be the same idea seen from the other side.
6. In the mirror blocks only "our" side gets the switches (`:t<n>`), so the fixed computer plays the old one.
7. GROW_AT, the gears a Serpent must have before the push takes it with serpgrow, is 12 (a guess between new, 6, and
   full, 16).
8. No real games were run against the Crown. The computer makes no Serpent there today (ai-lessons' kccomp), so
   "today" there has none; testing Serpents used well against the Crown in games (`serpkeep:on serpfront:on`) was
   planned and dropped for machine time (two cores, about 11 minutes a game): the lab already shows Serpents used well
   losing to the Crown's armies (12 for new ones, 16 for full ones, against Clock Soldiers' 16). The switches are there
   to run it.
9. serpkeep and the measuring metas (the Serpent's bites and damage, kept on the unit for the traces) change nothing
   in a game.

## Still to make (stand-ins today)

Four sounds (the Serpent plays others' sounds instead; tools/audio/make_clockwork_sounds.py has the owner's clockwork
recordings):

1. `combat/serpent_bite`, the bite (today the Clock Soldier's blow).
2. `combat/serpent_gear_break`, a gear breaking off its tail (today the Clock Soldier's death).
3. `combat/serpent_gear_on`, a gear going on (today the ratchet).
4. `combat/serpent_link`, two Serpents linking into a Hydra (today the Winder's crank).

Four command icons (stand-ins drawn by tools/serpent/make_icons.py, assets/icons/clockwork/):

1. COLLECT GEARS (ab_serpent_collect.png).
2. GROW (ab_serpent_grow.png).
3. LINK (ab_serpent_link.png).
4. UNLINK (ab_serpent_unlink.png).

## Tests

The Clockwork AI tests were run with the branch's code (every switch off, so the computer plays as on main), first two at
a time beside the lab and the games, then the failing ones alone, and those again on main's code (the three changed game
scripts put back to main's for the run):

- Pass: test_cw_tier2, test_cw_written_openings (alone), test_cw_tier3_ai, test_clockwork_eco, test_clockwork_home,
  test_clockwork_owls, test_ai_optimal, test_econ_limit_local, test_clockwork_army, test_cw_army.
- Fail the same way on main's code (run alone, both): test_cw_ai ("the roster is on (Settings)"),
  test_clockwork_builds_b ("the push goes out by 9:00: never"), and test_brass_serpent's four: "a save keeps the
  Serpent's gears and heads" and "the Heavy Works' gear store" (the save comes back empty: SaveGame.restore stops on a
  save without its clock), "OPTIMAL makes two Brass Serpents against the Crown" and "it builds gears and they reach a
  Serpent" (ai-lessons' kccomp makes no Serpent against the Crown; the test was not brought up to date with it).
  All its other 63 checks pass.
- Known: test_clock_ai_swarm ("the first Pendulum is out by 9:00", flaky in CLAUDE.md), test_cw_heavy (fails on main,
  CLAUDE.md).
- test_cw_written_openings timed out (25 minutes) beside the games; run alone it passes (listed above).

## Files

- scripts/serpent_study.gd: the switches (serpfront, serpgrow, serpnone, serpkeep) and the balance versions (serpbal).
- scripts/ai_cw_push.gd `_front_kind`, scripts/brass_serpent.gd (stats through SerpentStudy.v, the bite's damage
  counted for the traces, serpkeep and serpnone in its computer part), scripts/unit.gd (the body's slow through SerpentStudy.v).
- tools/battle_lab.gd: the Serpent trace in every fight's row ("serp"), `serpgears`, `serphydra`, `serpcmd`, and
  `shotz` (the camera's zoom for pictures).
- tools/serpent_trace.gd: qa_match with the Serpent trace (serptrace.txt, serp.json).
- tools/study/serpent_study.py: the lab arms (`run ARM`, `report --md docs/serpent_study/tables.md`).
- tools/study/serpent_games.py: the real-game blocks (`run BLOCK OPP --extra ...`, `report BLOCK ...`).
