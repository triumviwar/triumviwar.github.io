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

(filled in below)

## Tests

(filled in below)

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
