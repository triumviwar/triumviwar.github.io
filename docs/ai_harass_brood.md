# AI harass Brood: the Brood computer against raids (ai-harass-brood, 2026-11-29)

Code: `scripts/ai_harass_brood.gd` (all four fixes; small hooks in `scripts/ai_brood_new.gd` and `scripts/ai_optimal.gd`).
Study: `tools/study/ai_harass_brood.py`; tables `docs/ai_harass_brood/tables.md`; games `docs/ai_harass_brood/data/<arm>/`.
Measured on 0.38.262 with bench-harass merged (the harass practice player, docs/bench_harass.md). brood-ai-perf had not
pushed a branch when this job started, so it is not in.

## In short

- Four fixes were built for the Brood computer, Normal and above, skirmish only (no campaign mission, no benchmark
  player), each behind its own switch. No unit or balance number changed.
- Each was measured alone against the same games played by today's code (`base`): against the harass practice player of
  all three factions and, for the one kept, against the Hard OPTIMAL computers to 20:00.
- **Kept, on by default: GATHER BEFORE FIGHTING.** It was the only fix whose games moved the right way against the harass
  player (won or led 13 of 15, today's code 12) and against the computers (won or led 8 of 12 where today's code won or led 6;
  halls lost 3.3 a game against 5.3); and fewer grubs lost by 8:00
  (4.0 against 5.7, t -2.4, mostly against the Raptor raids: 8.4 against 12.2). **This is a direction, not a proof**:
  the 27 games of both kinds were 9 better and 4 worse than today's code, a sign test p of 0.27. (Claude's choice 1.)
- **Built and left OFF: the flexible opening, the raid answer and hitting back.** None helped beyond the noise; the raid
  answer's first version and the raid of its own made the Brood earn less.
- The plainest finding: these games are very noisy. The same seed and code played twice can lose 2 grubs or 23 by 8:00
  (the engine is not deterministic across runs). Twelve games an arm can only show a big effect.

Switches (`-- name` after the game's arguments): `ahbr:off` all four off (the code as before), `ahbr<name>:off` / `:on`
one of them (`ahbropen`, `ahbrraid`, `ahbrgather`, `ahbrhitback`), `ahbrteam:<t>` only that team plays them (the study's
mirror games: only the measured Brood plays the fixes).

## Why (the owner's game)

Crown against the Hard OPTIMAL Brood computer, won easily at 11:56 (146 kills for 37 losses). The owner's lessons, and
what the study found about each before any fix:

1. **It committed blind.** In 2 of the 4 baseline Crown games of bench-harass the Brood read the Crown NORMAL at 1:31,
   picked the Brute siege, read it AGGRESSIVE two seconds later (the Horse Breeder) and kept the Brute siege ("it has
   switched once this stage already"). Against the harass player the same: Spitter timing or Timing attack at 2:15, the
   riders' read at 3:55, kept. (When no read comes by 3:00 OPTIMAL also throws the dice for a build: the owner's game.)
2. **Its economy bled under raids.** Against the Brood harass player (Raptors) it lost 12 grubs by 8:00 on average in
   the baseline, in a few games 19-26 (most of its workforce); against the Crown's riders 4, the Clockwork's 1. A traced
   game (Hollowfen, seed 1129588) shows why: the Balanced Brood had its **first Raptor at 5:05** while the Raptors raided
   its Rootmaws from 3:20; its eggs went to grubs and her growth's savings, and "defends its home with 1 against 100" (the
   Tyrant Sire alone, who walks home "too far from her").
3. **Its army arrived in pieces.** A wave went from the staging point once 70% of the army stood there OR after 25 s,
   whatever was still walking; fresh creatures joined a wave in a fight in groups of 6 supply.
4. **It never hit back.** No raid of its own except the Raptor raid on the Clockwork's Winders (brood-v-clockwork-army),
   and the waves keep the plan's time whatever its scouts see.

## The four fixes

### 1. FLEXIBLE OPENING (`ahbropen`, OFF)

- No blind pick: with no read by 3:00, the Brood's OPTIMAL keeps its common opening (Balanced) and waits for its scout's
  read (`AIOptimal.tick`; before, it threw the dice for a Brute siege, a Spitter timing... on no information).
- One extra switch a game: while it plays a committing build (Brute siege, Spitter timing, Timing attack, Economy, Air
  rush), an AGGRESSIVE read after the pick, enemy riders in its land or raiders at its grubs before 8:00 turn it back to
  Balanced even when the stage's switch is spent ("the read turned (an aggressive read): leaves Spitter timing for
  Balanced (its one extra switch)").

It did what it should: in all four Crown harass games the Spitter or Timing pick at 2:15 turned to Balanced at 3:55.
It changed nothing measurable: against the Crown harass player the Brood won or led 4 of 4 either way (scores 7 v 6),
and it only acts against the Crown (the other games differ by noise alone). Left off: Balanced is not clearly better than
the Spitter or Timing build the read gave, and the computers' Crown games (where the Brute siege was picked) were not
measured with it.

### 2. RAID RESPONSE (`ahbrraid`, OFF)

- A raid on its land (worth up to 700, and under 60% of its warriors at home) gets a squad: the nearest creatures until
  they are worth twice the raid and win on paper (before: just enough to win, at least two; a raid over 250 drew every
  creature at home). Not the Sires.
- WARRIORS FIRST (second version, `raid2`): raided in the last minute and its warriors at home worth less than twice the
  biggest raid of that minute, the Mother lays warriors before grubs and her growth's savings wait (as it already does
  against riders). In the traced game the first Raptor came at 4:29 instead of 5:05.
- Grubs right at a raider that is not a rider (Raptors, Clock Soldiers, Musketeers) run to cover while none of its own
  warriors is on that raider; the rest work on (riders had this already).
- A site raided twice (a rooted Rootmaw or Mound Turtle) keeps a PICKET of two Raptors or Spitters, at most two sites,
  from 4:00 (the Brood has no static defence: "one cheap defence at a hall raided twice").

Measured twice, both left off:

| arm | games | grubs lost by 8:00 (change v base) | income at 8:00 (change v base) | won or led (base) |
|---|---|---|---|---|
| raid, to 15:00 | 12 | 7.0 (+1.2, t 0.5) | 6,432 (-556, t -1.6) | 7 (base 12 of 15) |
| raid, to 8:00 | 30 | 4.4 (-0.1, t -0.2) | 7,261 (+4, t 0.0) | 17 (14) |
| raid2, to 8:00 | 30 | 4.1 (-0.5, t -0.7) | 7,217 (-40, t -0.2) | 16 (14) |

In plain words: the squads, the grubs running and the pickets did not save grubs; the warriors-first version saved half a
grub by 8:00 (one in eight against the Brood harass player: 5.3 against 6.4) and won or led a few more games at 8:00,
all within the noise. The games where it loses most of its grubs stay: they come from the Balanced plan having no
warriors at all in its first five minutes, and a fix there is a plan change (warriors before the grub curve against a
raider) that the owner may want to decide (Claude's choice 3).

### 3. GATHER BEFORE FIGHTING (`ahbrgather`, ON)

- The wave at the staging point waits up to 60 s (was 25 s) while a group worth a quarter or more of the army's supply
  is still farther than 9 tiles (still walking there): "its wave waits for N of M supply still on the way to the
  staging point".
- Fresh creatures join a wave that is fighting (armed enemies seen within 12 tiles of its middle) only as a group worth
  30% of the wave; out of a fight any group of 6 supply joins as before. The rest wait at the staging point and go as
  the next group.
- Home attacked: unchanged (the defence comes first, the wave is called home as before).

| gather against | games | won or led (base) | lost (base) | mean score (base) | score v base: t, sign | grubs lost by 8:00 (change) | halls lost (base) |
|---|---|---|---|---|---|---|---|
| the harass player, to 15:00 | 15 | 13 (12) | 1 (2) | +1.60 (+1.07) | t 1.37, 5 better / 2 worse | 4.0 (-1.7, t -2.4) | 0.60 (0.53) |
| the Hard OPTIMAL computers, to 20:00 | 12 | 8 (6) | 4 (6) | +0.58 (+0.08) | t 1.25, 4 better / 2 worse | 2.1 (-0.9, t -1.8) | 3.33 (5.33) |
| the harass player, to 8:00 | 30 | 15 (14) | 11 (10) | +0.13 (+0.13) | t 0.00, 4 / 5 | 5.2 (+0.6, t 0.7) | 0.03 (0.03) |

In plain words: with the army going as one, the Brood beat the Brood harass player in 5 of 5 games (today's code 2 of 5),
the Crown and the Clockwork computers a game more often each, and lost fewer Mound Turtles to the computers. By 8:00 it
changes nothing (few waves have gone out by then): those 30 games are as good a measure of the noise as any, and the
income and grub numbers there moved by about as much as the other fixes' did. Against the Crown computer it won or led
3 of 4 (base 2), the Clockwork 4 of 4 (3), the Brood mirror 1 of 4 (1).

### 4. HIT BACK (`ahbrhitback`, OFF)

- A pack of 4-8 Raptors (4 kept home) goes for the enemy's workers at its farthest known worker site (Farms, Mills, the
  hall; Cog Presses, Clocktowers; an enemy Brood's Rootmaws) from 3:30, at most every 90 s, when it has just been raided
  or when the enemy's army is seen out of its base (not when that army stands on the way). It bites workers not guarded
  (140 of armed enemies within 6 tiles), walks past buildings, and comes home outmatched away from home, at half the
  pack, after 60 s or for an attack at the Mother.
- A weak army scouted (a fresh look at its base, its army under half of ours, 16 supply or more) lets the wave go before
  the plan's wave time.

Against the harass player it won or led 9 of 12 (base 12 of 15), the income at 8:00 427 lower (t -1.5) and more grubs
lost (+1.5): the Raptors sent away were the ones the raids at home needed. Left off.

## Numbers

Every arm against the same games (`docs/ai_harass_brood/tables.md` has them all, by the enemy's faction too):

| arm | against | games | won or led | lost | mean score | score v base (t; better / worse) | grubs lost by 8:00 (change, t) | income at 8:00 (change, t) |
|---|---|---|---|---|---|---|---|---|
| base | harass, 15:00 | 15 | 12 | 2 | +1.07 | - | 5.7 | 7,068 |
| open | harass, 15:00 | 12 | 9 | 3 | +0.75 | -1.05; 1 / 5 | 5.5 (-0.3, -0.1) | 6,949 (-40, -0.1) |
| raid | harass, 15:00 | 12 | 7 | 5 | +0.33 | -2.28; 1 / 6 | 7.0 (+1.2, 0.5) | 6,432 (-556, -1.6) |
| gather | harass, 15:00 | 15 | 13 | 1 | +1.60 | 1.37; 5 / 2 | 4.0 (-1.7, -2.4) | 6,933 (-135, -0.7) |
| hitback | harass, 15:00 | 12 | 9 | 1 | +1.08 | -0.16; 2 / 3 | 7.3 (+1.5, 0.6) | 6,561 (-427, -1.5) |
| base | harass, 8:00 | 30 | 14 | 10 | +0.13 | - | 4.5 | 7,257 |
| raid | harass, 8:00 | 30 | 17 | 9 | +0.27 | 1.16; 6 / 3 | 4.4 (-0.1, -0.2) | 7,261 (+4, 0.0) |
| raid2 | harass, 8:00 | 30 | 16 | 9 | +0.23 | 0.77; 7 / 5 | 4.1 (-0.5, -0.7) | 7,217 (-40, -0.2) |
| gather | harass, 8:00 | 30 | 15 | 11 | +0.13 | 0.00; 4 / 5 | 5.2 (+0.6, 0.7) | 7,075 (-182, -0.8) |
| base | computers, 20:00 | 12 | 6 | 6 | +0.08 | - | 3.0 | 7,042 |
| gather | computers, 20:00 | 12 | 8 | 4 | +0.58 | 1.25; 4 / 2 | 2.1 (-0.9, -1.8) | 7,103 (+60, 0.4) |

The games: hz = the harass player (Crown, Clockwork, Brood: 5 / 4 a faction, bench-harass's seeds and maps first) v the
Hard OPTIMAL Brood, sides alternating, to 15:00; e8 = 8 / 6 / 16 more against the Crown / Clockwork / Brood player to
8:00; cvc = the Hard OPTIMAL Brood v the Hard OPTIMAL Crown, Clockwork and Brood, 4 each, to 20:00 (in the mirror only the
measured Brood plays the fixes, `ahbrteam`). Won or led = won, or 10% ahead at the bell on income + 2 x army; score =
won 2, led 1, even 0, trailed -1, lost -2. The workers at 8:00 and halls lost are in the tables.

How to run it: `python3 tools/study/ai_harass_brood.py run <arm> [--root <a copy of the project>] [--only hz|e8|cvc]`,
then `python3 tools/study/ai_harass_brood.py report` (writes the tables). The arms and their switches are `ARMS` in the
tool. On a two-core machine an arm of 12 hz games takes about 45 minutes, 30 e8 games 50, 12 cvc games 1.7 hours.

## Tests

The Brood AI tests (test_ai_brood, test_ai_optimal, test_brood_ai_defend, _builds, _far, _fix3, _fixes, _mirror,
_mother_uproot_ai, _new_defence, _rush_riders, _spend, _v_riders) were run with the fixes off and with GATHER on: the same
results both ways. Known failures, the same before and after: test_brood_fix3 (3), test_brood_new_defence's rooted
muskets case, test_brood_v_riders' "most grubs survive the raid" (listed in CLAUDE.md as failing with its job's changes
off too). The study's games had no script error from this job's code (the only errors are the Crown's
ai_crown_layout.gd / ai_expand_wall.gd freed-hall errors bench-harass reported).

## Claude's choices (for the owner to check)

1. GATHER is on by default on a consistent direction (both the harass player and the computers, fewer halls lost), not
   on a significant result. Off: `ahbrgather:off`.
2. Each fix was measured alone against today's code (not stacked one on the other), and the computer games (20:00) only
   for the one kept: twelve 20:00 games take about 1.7 hours on this machine, and the three left off had already shown no
   gain against the harass player.
3. The raid answer stays off. The real hole against Raptor raids is the Balanced plan's first five minutes without a
   warrior; the warriors-first rule helps a little but within the noise. A plan-level change (a few Raptors before the
   grub curve when its watcher sees raiders, or the Tyrant Sire's lure earlier) is a design question, not a computer fix.
4. The Brood has no buildings, so "one cheap defence at a hall raided twice" is a picket of two warriors.
5. The flexible opening's extra switch goes to Balanced only (the shared safe build), once a game.
6. The fixes are not in campaign missions or the tutorial (their computers are tuned per mission), nor at Easy.
7. Against the Crown harass player the Brood computer already won or led every game (its rider guard of brood-anti-riders
   works against this player's riders); the owner's own micro is stronger than the practice player's, so these games
   cannot show whether the owner's game would go differently.
