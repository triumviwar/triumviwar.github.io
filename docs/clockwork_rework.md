# The Clockwork rework (job clockwork-rework, 9 December 2026)

The owner, 2026-12-09: the Clockwork is the short faction. It had 5 researches (the Crown 9, the Brood 12 and spells),
and three of its nine units lost to nearly everything at equal cost (the Springer, the Netter, the Brass Serpent), so it
had only 2 or 3 armies that could win where the others have 5. Build: more researches, one job each weak unit wins, and
the Ticking Owl as a slow bomber.

Everything is in `scripts/cw_rework.gd` (CwRework), with small hooks where the game already did the thing. Each part has a
measuring switch, all ON by default (match arguments after `--`):

| switch | what goes off |
|---|---|
| `cwrw:off` | all of it (the game as before) |
| `cwrwup:off` | the five new researches (no buttons, refused, the computer never queues them) |
| `cwrwjobs:off` | the Springer's, the Netter's and the Serpent's new jobs, and the computer's Springer jump-ins and extra Netters |
| `owlbomber:off` | the Owl as a bomber (back to talons on units, bombs on buildings, 56 speed, 220 health) |
| `cwrwarmy:off` | the Clockwork computer's ARMY FIRST WHILE BEHIND (asked by the coordinator from the owner's phone game) |

## 1. Five new researches

Now 10 Clockwork researches (was 5), spread over four buildings. The Escapement keeps its three; the Clock Aviary its two.

| research | where | price | time | what it does |
|---|---|---|---|---|
| TEMPERED SPRINGS | Light Works | 100 cogs + 25 Tension | 40 s | every Clock Soldier swings 20% faster (a blow every 0.96 s, was 1.2) |
| MASTER KEYS | Clocktower | 100 cogs + 25 Tension | 40 s | every Winder winds and mends half again as fast (wind 0.225 a second, was 0.15; repairs x1.5) |
| TIGHT WINDING | Heavy Works | 125 cogs + 50 Tension | 45 s | every Spring Ballista reloads in 5 s (was 7) |
| LONG ARMS | Heavy Works | 150 cogs + 75 Tension | 50 s | every Pendulum's blades reach 80 (was 62) and it starts its swing from 46 (was 32) |
| HEAVY WEIGHTS | Clock Aviary (after TICKING OWL) | 125 cogs + 75 Tension | 45 s | every Owl's bomb hits 35% harder and bursts 25% wider |

- The drills (TEMPERED SPRINGS, TIGHT WINDING, LONG ARMS) work like LONG CHAIN: on every unit of their kind at once, on
  the unit's own copy of its numbers (`Game.apply_drills` -> `CwRework.apply`); MASTER KEYS and HEAVY WEIGHTS are read
  where the winding (`Unit._repair_step`) and the bomb (`CwAir.drop_bomb`, `Game.owl_bomb_land`) happen.
- Like every Clockwork research they cost Tension, so they are made only at a building a Mainspring feeds (THE TENSION
  RULE). The Clocktower is new as a research building: it shares its queue with its Winders.
- Card buttons and letters come by themselves (`Hud._research_buttons`, `_assign_keys`); `tools/test_card_keys.gd
  clockwork` passes (the letters stay put).
- Stand-in icons drawn in code (`CwArt._ability_glyph`, listed in docs/art_style_inconsistency.md); prompts below.
- Texts en/pt/es in `tools/i18n/75_clockwork_rework.txt`; patch notes under 0.38.999.
- The computer (`CwRework.ai_research`, Normal and Hard, on its tech think after SHIELD WALL, HIGH LEAP and LONG CHAIN):
  LONG ARMS at 2 Pendulums, TIGHT WINDING at 2 Ballistas, TEMPERED SPRINGS at 8 Clock Soldiers from 5:00, HEAVY WEIGHTS
  at 2 Owls, MASTER KEYS at 18 Winders from 7:00; one wanted at a time, its cogs and Tension held back like the
  Escapement's research.

## 2. One job each for the weak units

### The Springer: the wall and cliff jumper

Its JUMP already flew over palisades (it lands on open ground, whatever stands between) and, with HIGH LEAP, up cliffs.
Now where it lands its spring hits the ground:

- SPRING SHOCK: every enemy on the ground within 60 px of the spot takes 14 (18 on a light unit) and is stunned 0.9 s
  (the stars show; the big ones, the ones a net cannot hold, take the damage but are not stunned). A brass ring marks it.
- TOP OF THE SPRING: for 4 s after landing its screws hit x1.5.
- Telegraphed: the jump's crouch and its arc are seen before it lands (design_principles 1).
- The computer's Springers jump IN (`CwRework.ai_jump`, from `Springer.ai_tick`): healthy (45%+), ready, not on a plain
  move or HOLD, at the densest enemy group on the ground its side sees that it can land among (3 or more within the
  shock), a group behind an enemy wall or up a cliff counting x1.6. They still jump away when hurt, as before.

### The Netter: the answer to riders and Raptors

- A net holds a FAST unit (base speed 85 or more: Horsemen, Cuirassiers, Dragoons riding, Raptors) 7 s instead of 4.
- The net SPREADS onto a second enemy on the ground within 48 px of the first (not one already caught, nor a big one).
- It picks fast units first (their danger x1.8 in `Netter.pick`).
- TANGLED: while a net holds a fast unit, it takes 1.5 times the damage, and the Netter that caught it winds its next net
  within 7 s (its reload is 14). Added after the first battle-lab pass (below): without it Netters + Pendulums still lost
  to riders.
- Flyers brought down are held the usual 4 s (the long hold is for ground runners), and the net spreads onto fighters only
  (not workers).
- The computer: with 4 or more fast enemies seen lately it keeps up to 4 Netters whatever its Springers (it needed 4
  Springers before, and the ai-lessons cap held it to 1 against the Crown).

### The Brass Serpent: a late tank in front of the Pendulums

- SOAK: a Clockwork machine on the ground within 30 px of a Serpent's body (to the body's edge) has a share of every blow
  taken off it: 20% + 1.5% a gear, at most 45% (a new 6-gear Serpent 29%, a full 16-gear one 44%). The Serpent takes that
  share at 3/4 (its coils spread it), through its own armour; its gears break off as before.
- COIL ARMOUR: the Serpent itself takes 30% less from shots and blasts (melee blows as before). Added after the first
  battle-lab pass: without it the Serpent melted before the musket line before it could soak anything.
- Only an enemy's blow is soaked, only on army units (not Winders), never friendly fire.
- So the Serpent is worth most grown and beside the Pendulums: it takes their hits and keeps them swinging.

## 3. The Ticking Owl, a slow bomber

The owner picked the bomber (docs/cw_dart.md's option B).

- No talons. It drops its pendulum weight on BUILDINGS and on TIGHT GROUPS: a unit with 3 or more enemies on the ground
  within the bomb's 46 px burst. Its own pick (`CwRework.owl_pick`) takes the nearest building or the tightest group (a
  bigger group counts as nearer); a lone unit is left alone, unless the player orders the attack (then it bombs it).
- The bomb: 60 on buildings (was 45) in a 40 px burst (was 32), 26 on units in a 46 px burst (was 12 in 24). HEAVY
  WEIGHTS: x1.35 and x1.25 wider.
- Slower, 44 (was 56; a balloon 46), and a little tougher, 240 (was 220). It still never hits flyers.
- Still made from a Swift by MORPH TO OWL: that still makes sense (the Swift is the bird; the Owl its heavy refit), and
  the campaign's ladder (K6) keeps its piece.
- The computer's Owl raids (`scripts/ai_cw_builds_c.gd`) send it at a lone unit as an attack-move, so it bombs what is
  worth a bomb on the way (`CwRework.ai_owl_attack`).

## 4. The Clockwork computer: the army first while behind (`cwrwarmy`)

Asked by the coordinator from the owner's phone game (Hard OPTIMAL Clockwork v Hard Brood Spitter timing, Hollowfen,
v0.38.425): from 8:00 its army never recovered (2,155 at 8:00, 1,300-1,660 at 9-13 min, 350 at 14:00) though it traded
well. Cogs were the limit, not supply (64-86 used of a 130-180 cap, 240-390 Tension banked unused), and its cogs went
into buildings: 52 of them, Regulators far ahead of supply, extra Regulators to join Clocktower networks, 6+ Light
Works, turrets.

- From 6:00, Normal and Hard, while its army is worth under 75% of the biggest enemy army its side has seen lately (that
  memory fades 60 a minute, at least 600 to count), `AI._construct` refuses: a Regulator while 14 or more supply is free
  (this also stops the network-joining Regulators of AICwLinks), any Ratchet Turret, a Light Works past the third, a
  second Heavy Works or Clock Aviary. Clocktowers, Cog Presses and Mainsprings still go up. Counted as
  `cwrw_army_held` in qa_match's result.json ("cwrw").
- While behind with 150+ Tension and 220+ cogs, its Heavy Works makes one Pendulum more than its usual cap.
- The counter-attack's reckoning against the Brood (the 8:27 push in the same game) is NOT touched here: the coordinator
  gave it to the ai-scouting job.

## Measured

### 1. The battle lab, before and after (`tools/battle_lab.gd`, `tools/study/battle_lab.py`)

Equal-value armies, each side its own Hard computer's fighting, no economy, no retreat (docs/battle_matrix_all.md). The
Clockwork army against a Crown or Brood army; "share" is the Clockwork's share of the value lost (50 = an even trade, above
50 the Clockwork traded better), averaged over 6 seeds; "off" = `cwrw:off` (the game before this job), "on" = the rework;
the change is paired fight by fight (t over 2 is beyond the noise). Sizes 1,500 (mid, mid research) and 4,000 (late, all
research, the new ones included). Grounds: open field, and the new WALL ground (`wall`: the Crown set in a line two deep
behind its own palisade row, the Clockwork comes at it). New comps: PN (Pendulums 50%, Netters 35%, Winders), SeP
(Serpents 40%, Pendulums 45%, Winders), KSp2 (Clock Soldiers 35%, Springers 50%, Winders); the old ones in
docs/battle_matrix_all.md. The PN, KPN and SeP rows are from the final code (with TANGLED and COIL ARMOUR); the rest from
the first pass (the code is the same for them). 466 fights in all (data and tables in `docs/clockwork_rework/lab/`;
`python3 tools/study/clockwork_rework_lab.py docs/clockwork_rework/lab rows_on2.jsonl`).

| Clockwork army | against | size | ground | share off | share on | change (paired) | Clockwork won off / on |
|---|---|---|---|---|---|---|---|
| CW | brood R1S1 | 1500 | open | 37 | 47 | +9 (t 2.4) | 0/5 / 1/6 |
| CW | brood R1S1 | 4000 | open | 41 | 49 | +9 (t 4.7) | 0/6 / 1/6 |
| CW | crown MCH | 1500 | open | 12 | 14 | +2 (t 1.6) | 0/6 / 0/6 |
| CW | crown MCH | 4000 | open | 23 | 26 | +3 (t 1.2) | 1/6 / 2/6 |
| KSp2 | crown M | 1500 | open | 11 | 27 | +16 (t 2.3) | 0/6 / 2/6 |
| KSp2 | crown M | 1500 | wall | 42 | 40 | -1 (t -0.4) | 2/6 / 1/6 |
| KSp2 | crown M | 4000 | open | 7 | 13 | +6 (t 6.3) | 0/6 / 0/6 |
| KSp2 | crown M | 4000 | wall | 46 | 40 | -7 (t -3.1) | 1/6 / 0/6 |
| O | brood R1S1 | 1500 | open | 50 | 41 | -9 (t -0.5) | 0/6 / 0/6 |
| O | brood R1S1 | 4000 | open | 18 | 29 | +11 (t 2.9) | 0/6 / 0/6 |
| O | crown M | 1500 | open | 7 | 47 | +40 (t 10.3) | 0/6 / 1/6 |
| O | crown M | 4000 | open | 2 | 39 | +37 (t 11.3) | 0/6 / 0/6 |
| O | crown MC | 1500 | open | 26 | 53 | +27 (t 3.2) | 1/6 / 0/6 |
| O | crown MC | 4000 | open | 7 | 61 | +54 (t 23.6) | 0/6 / 1/6 |
| Sp | crown M | 1500 | open | 10 | 20 | +11 (t 4.1) | 0/6 / 0/6 |
| Sp | crown M | 1500 | wall | 36 | 59 | +22 (t 2.7) | 0/6 / 3/6 |
| Sp | crown M | 4000 | open | 12 | 26 | +15 (t 4.8) | 0/6 / 0/6 |
| Sp | crown M | 4000 | wall | 40 | 43 | +3 (t 2.3) | 0/6 / 0/6 |
| KPN | brood R | 1500 | open | 60 | 62 | +2 (t 1.6) | 6/6 / 6/6 |
| KPN | brood R | 4000 | open | 60 | 78 | +18 (t 5.1) | 6/6 / 6/6 |
| KPN | crown H | 1500 | open | 6 | 5 | -1 (t -0.4) | 0/6 / 0/6 |
| KPN | crown H | 4000 | open | 3 | 6 | +3 (t 1.7) | 0/6 / 0/6 |
| PN | brood R | 1500 | open | 97 | 95 | -3 (t -1.0) | 6/6 / 6/6 |
| PN | brood R | 4000 | open | 89 | 94 | +5 (t 2.5) | 6/6 / 6/6 |
| PN | crown H | 1500 | open | 16 | 69 | +51 (t 7.0) | 0/5 / 5/6 |
| PN | crown H | 4000 | open | 0 | 28 | +28 (t 3.5) | 0/6 / 1/6 |
| SeP | brood R1S1 | 1500 | open | 41 | 42 | +1 (t 0.9) | 0/6 / 0/6 |
| SeP | brood R1S1 | 4000 | open | 48 | 84 | +36 (t 19.9) | 1/6 / 6/6 |
| SeP | crown M | 1500 | open | 14 | 25 | +11 (t 3.8) | 0/6 / 0/6 |
| SeP | crown M | 4000 | open | 2 | 4 | +3 (t 2.3) | 0/6 / 0/6 |
| SeP | crown MC | 1500 | open | 16 | 17 | +1 (t 0.9) | 0/6 / 0/6 |
| SeP | crown MC | 4000 | open | 13 | 28 | +15 (t 4.6) | 0/6 / 0/6 |

What it says, plainly:

- **The Owl bomber is the big change.** Against Musketeers it went from 2-7 to 39-47, against Musketeers + Cannons from
  7-26 to 53-61 (it wins the trade at 1,500 and 4,000), against the Brood's Raptors + Spitters late 18 -> 29 (at mid
  about even, 50 -> 41, within the noise). Tight blocks of men are exactly what a bomb wants.
- **Netters + Pendulums now beat riders at mid size**: 16 -> 69, 5 wins of 6 (the first pass, without TANGLED, gave 46,
  1 of 6). Late (4,000) they still lose to a mass of riders, but less (0 -> 24). Against Raptors they already won (95-97).
  KPN (Clock Soldiers in front) still loses to riders: the job wants the Pendulums with the Netters, not the soldiers.
- **The Serpent tanks for the Pendulums against the Brood late**: 48 -> 87 (4 wins of 4). Against the Crown's muskets it
  is still poor (14 -> 25 at mid, 2 -> 4 late; with Cannons 13 -> 28): COIL ARMOUR helps, but a small Serpent (the lab's
  are new 6-gear ones) still melts before the line. It is the weakest of the three jobs; a grown Serpent was not tested.
- **The Springer over a wall**: Springers alone at the walled line 36 -> 59 at mid (3 wins of 6, none before), 40 -> 43
  late; in the open 10-12 -> 20-26. Mixed with Clock Soldiers at the wall (KSp2) no gain (42 -> 40, 46 -> 40 late, t
  -3.1: slightly worse): the soldiers hack at the palisade while the Springers jump in alone and are shot.
- **The computer's usual push (CW)** against the Brood +9 at both sizes (t 2.4 and 4.7); against the Crown's wave no
  change (12 -> 14, 23 -> 26).

### 2. Real games

`tools/study/clockwork_rework.py`: Hard OPTIMAL v Hard OPTIMAL on the parity maps, game i = seed 1209501 + i, map
PARITY_MAPS[i % 6], the Clockwork on spot A or B by turns; each game played with everything ON and with `cwrw:off` on the
same seed. The cut is 13:00, not 15-20: this machine was shared with two other jobs and ran out of memory and CPU (games
were killed by the out-of-memory killer until the load fell), so a 15:00 game took 30-90 minutes; 13:00 bought more pairs.
"Score": +1 won, -1 lost, else the lead at the bell by army and income (-0.5..+0.5). 60 games, 29 usable pairs.
Per-game rows: `docs/clockwork_rework/games_table.md`; data `docs/clockwork_rework/data/<arm>/<cell>/<tag>/`.

| matchup | games (pairs) | mean score off -> on | won or led off -> on | paired change |
|---|---|---|---|---|
| Clockwork v Crown | 11 + 11 (11) | -0.13 -> +0.10 | 3 -> 7 of 11 (won 0 -> 1; lost 1 -> 0) | +0.24 (t 2.0), 9 better / 2 worse |
| Clockwork v Brood | 9 off + 11 on (9) | -0.00 -> +0.08 | 5 of 9 -> 6 of 11 (won 1 / 1) | +0.12 (t 0.6), 6 better / 3 worse |
| Clockwork mirror (slot 0; both sides have it or neither) | 9 + 9 (9) | -0.13 -> +0.29 | decided 3 -> 3 of 9 | a mirror: the spot, not the rework; within the noise |

What the parts did in the games ON (a Clockwork side's mean a game):

| matchup | Spring shocks (men hit) | AI jump-ins | fast nets / spread nets | Serpent soaked | Owl bombs on groups | builds held while behind | researched (games) |
|---|---|---|---|---|---|---|---|
| v Crown | 25 (37) | 8 | 0.9 / 3.7 | 0 | 0 | 15 | TEMPERED 11/11, MASTER KEYS 11/11, LONG ARMS 7, TIGHT WINDING 5, HEAVY WEIGHTS 0 |
| v Brood | 43 (160) | 21 | 6.7 / 10.9 | 138 | 0 | 12 | TEMPERED 10/11, MASTER KEYS 11/11, LONG ARMS 10, TIGHT WINDING 0, HEAVY WEIGHTS 0 |
| mirror (each side) | 48 (117) | 25 | 1.3 / 15.6 | 279 | 0 | 21 | TEMPERED 18/18, MASTER KEYS 18/18, TIGHT WINDING 8, LONG ARMS 4 |

What it says, plainly:

- **Against the Crown the Clockwork does better, just about beyond the noise**: 9 of 11 pairs better, mean +0.24 (t 2.0);
  it won or led 7 of 11 (3 before). Nothing decisive by 13:00 (one win each way). This is the matchup the Clockwork lost
  (docs/winrate_2026_11_26.md: the Crown won or led 24 of 26).
- **Against the Brood: within the noise** (+0.12, t 0.6). The shocks and the Netters' long hold fire a lot there (160 men
  stunned a game, 7 fast nets), the Serpents soak, but the result did not move measurably in 9 pairs.
- **The mirror** cannot say better or worse (both sides change); no side ran away (3 decided of 9 both ways).
- **The computer researches**: TEMPERED SPRINGS and MASTER KEYS nearly every game, LONG ARMS in most, TIGHT WINDING only
  where it builds Ballistas (none v the Brood), HEAVY WEIGHTS never.
- **The Owl bomber was never seen in these games**: the OPTIMAL Clockwork made no Owls by 13:00 in any of them (it picks
  the Owl raids rarely, and the Owls v Spitters rule fires late). So the bomber's game effect is unmeasured; the lab says
  it is now strong against close formations.
- **Army first while behind** held 12-21 building orders a game (Regulators with room, extra Works, turrets).
- 9-11 pairs on the same seeds is a small sample: t 2.0 is a "probably", not proof. No script errors in any game.

## Tests

- `tools/test_clockwork_rework.gd` (new): ALL PASS. The 5 researches (price, place, icons), each one on a unit, the switch
  `cwrwup:off`, the Springer's shock (4 of 4 hurt and stunned, TOP OF THE SPRING for 4 s), the computer's jump-in, the
  Netter (fast pick, 7 s, spread, TANGLED x1.5, rewind 7 s, `cwrwjobs:off`), the Serpent's soak and coil armour, the
  bomber (speed, health, no flyers, a lone unit left alone, a group of 4 picked and bombed), `owlbomber:off`, the
  computer's LONG ARMS, the army first while behind (Regulators and turrets held; presses and halls not; one Pendulum more).
- Pass: test_card_keys clockwork (the letters stay put), test_escapement_research (its "the Light Works researches
  nothing" check updated: TEMPERED SPRINGS is there now), test_cw_dart, test_brass_serpent, test_netter_big,
  test_pendulum_air, test_pendulum_v2, test_springer_arms, test_springer_compat, test_winder_walk, test_winder_escort,
  test_cw_air (it now forces `owlbomber:off`: it tests the old talons), test_cw_tier2, test_cw_tier3_ai, test_cw_army,
  test_clockwork_army, test_clockwork_owls.
- Fail on main too (run here with `cwrw:off`, the same failures): test_ballista (3 online checks), test_ballista_ai ("its
  escort Winders crew it"), test_great_winder (2 online checks), test_cw_tier3 (the Brute pick, since Netters leave big
  units alone in 0.38.409, and 3 online checks), test_cw_air_ai ("researches TICKING OWL late"), test_cw_ai ("the roster
  is on", known), test_cw_heavy (known on main).
- Not finished here: test_clockwork_home (killed twice by the out-of-memory killer), test_clockwork_eco and
  test_clockwork_springer_timing (timed out under the load).

## Claude's choices (for the owner to confirm)

1. The five researches and where they are: TEMPERED SPRINGS at the Light Works (it researched nothing since 0.38.19),
   MASTER KEYS at the Clocktower (the Winders' home), TIGHT WINDING and LONG ARMS at the Heavy Works, HEAVY WEIGHTS at the
   Aviary after TICKING OWL. Nothing new at the Escapement (it already has three).
2. Prices and times: 100-150 cogs + 25-75 Tension, 40-50 s, in line with SHIELD WALL / LONG CHAIN / HIGH LEAP.
3. The numbers: Clock Soldier x0.8 swing, Winder x1.5, Ballista 5 s, Pendulum reach +18, Owl bomb x1.35 / x1.25 wider.
4. The Springer's shock: 60 px, 14 damage (x1.3 on light), a 0.9 s stun, then x1.5 shots for 4 s. Big units not stunned.
5. The Netter: "fast" = base speed 85+ (a Raptor 92, riders 100+; a Spitter 68, a Musketeer 62 are not), 7 s, the spread
   onto one more within 48 px.
6. The Serpent's soak: 20% + 1.5% a gear up to 45%, at 3/4, within 30 px of its body; melee blows and shots alike.
7. The bomber: a "tight group" = 3 enemies in a 46 px burst; 60/26 damage; speed 44, 240 health; a lone unit only when
   ordered.
8. The computer's Netter cap 4 against fast units (over the ai-lessons cap of 1 v the Crown).
9. TANGLED x1.5 and the 7 s rewind (only for fast units held), COIL ARMOUR 30% (shots and blasts, not melee): added after
   the first lab pass, to make the jobs win; the strongest single numbers here.
10. The computer's Springers jump IN at groups of 3+ (behind walls and up cliffs first). In the lab the pure Springer army
    gained most at the wall; mixed with Clock Soldiers at the wall it did not gain (the soldiers stay at the palisade).
11. Army first while behind: 75% of the biggest enemy army seen lately (fading 60 a minute, from 600), from 6:00; 14
    supply of room; 3 Light Works; one Heavy Works and one Aviary; one Pendulum more with 150 Tension and 220 cogs.
12. The Owl is still made from a Swift (MORPH TO OWL): the Swift is the bird, the Owl its heavy refit, and the campaign's
    K6 keeps its piece. Its art is unchanged (it already had a bomb drop); the talon swoop is simply not used.
13. The counter-attack reckoning against the Brood (the owner's 8:27 push) is left to the ai-scouting job, as the
    coordinator asked.

## What is left (proposals)

- The Serpent against the Crown is still a poor trade at equal value (25 at mid, 4 late): test grown Serpents (the lab's
  `serpgears`) and, if still poor, a bigger soak share or more coil armour.
- Springers with Clock Soldiers at a wall: teach the computer to send the Springers in first and the soldiers after the
  shock (today the soldiers hack at the palisade while the Springers land alone).
- The Owl bomber in real games: the OPTIMAL Clockwork hardly makes Owls; measure games to 20:00 or with the Owl raid plan
  forced, and consider Owls against walled Crown bases (siege from the sky).
- More pairs: v the Brood and the mirror need 20-30 pairs to tell a small effect from the noise.

## ChatGPT prompts for the new art

Five research icons, one request each (attach `assets/icons/clockwork/research_long_chain.png` and
`assets/icons/clockwork/research_shield.png` as style references, at most 3 images a request):

- TEMPERED SPRINGS: "A 64x64 game command icon in the style of the attached Clockwork research icons (brass and dark steel,
  painted, dark card background, thin brass border): a clock-hand sword held over a tight coiled mainspring glowing faintly
  hot at its coils, three short speed lines behind the blade. No text."
- MASTER KEYS: "... a large ornate brass winding key, its bow a ring, turned in a small clockwork body, two curved arrows
  around its shaft showing it turning fast. No text."
- TIGHT WINDING: "... a steel ratchet wheel with its pawl clicked in, a brass screw bolt flying off to the upper right
  with a short streak. No text."
- LONG ARMS: "... a long pendulum rod reaching from the upper left, ending in a steel crescent blade sweeping low, a faint
  arc showing its longer reach. No text."
- HEAVY WEIGHTS: "... a dark iron pendulum weight with a red light, falling from a short chain onto a small orange burst
  on the ground. No text."

Nothing else new is needed: the shock ring, the bigger burst and the spread net reuse existing art.
