# The Brood's spellcasters (brood-casters)

The owner, 2026-12-09: make the Brood's three fathers and the Brood Mother spellcasters. Built on branch `brood-casters`
(from main 0.38.419); no version bump on the branch.

## What each one does

| Who | Spell | Key | What it does | Numbers |
|---|---|---|---|---|
| Tyrant Sire | ROAR | E | Enemies on the ground round him are FRIGHTENED: they fall back from him and cannot attack. | 5 tiles (170 px), 3 s, cooldown 35 s |
| Venom Sire | ACID CLOUD | E | Pick a spot: an acid cloud lies there and eats at every enemy on the ground inside, workers and light units most. | range 7 tiles (220 px), radius 80 px, 8 s, 5 a second, x1.5 light, x2 workers, cooldown 25 s |
| Storm Sire | GALE | E | Enemy flyers round him are blown away and staggered. | 7 tiles (220 px), pushed 180 px over 0.6 s, stunned 1.5 s, cooldown 30 s |
| Brood Mother, stage 1 | MEND | F | Her creatures round her (not herself, not eggs) heal a quarter of their health at once. | 7 tiles (220 px), 25%, cooldown 40 s |
| Brood Mother, stage 2 | SWARM CALL | G | 6 Raptors burst from her at once. They take no supply and wither after 25 s. | 6 Raptors, 25 s, cooldown 60 s |
| Brood Mother, stage 2 | her bite | | Her bite splashes the enemies round its target. | 44 px round the target, half damage |
| Brood Mother, stage 3 | QUAKE | Z | Enemies on the ground round her are slowed. | 7.5 tiles (240 px), 5 s at the acid slow (x0.6), cooldown 45 s |
| Brood Mother, stage 3 | her bite | | Her bite sweeps a wide cone in front of her. | 140 px from her middle, 110 degrees wide, 60% damage, up to 6 more |

Who shrugs off ROAR (and is never frightened): heavy units (5 supply or more, the massive ones), field guns and mortars,
the Sires, the Brood Mother, rooted creatures, eggs. QUAKE and ACID CLOUD hit every enemy on the ground; GALE every enemy
flyer. The numbers live in `Defs.BROOD_SPELLS` and `Defs.MOTHER_BITE`.

## Cooldowns, not energy (and why)

Every spell here runs on its own cooldown; nothing is paid. The Mist Toad keeps its energy bar: it is the Brood's caster
by trade, a small creature that spends and refills. The fathers and the Mother are big beasts whose spells are instinct (a
roar, a wingbeat, a shake of the ground), and they spend most of a game rooted on their nests, where an energy bar would
just sit full. A cooldown is also what the band's solos use, so it reads the same way on the card: the button greys out
with the seconds left in its corner. The cooldown is kept in the creature's own Brood state (`nb "sp:<spell>"`: the clock
it is ready again), so it is saved, loaded and sent online with no new code.

## How it is built

- `scripts/brood_spells.gd` (`BroodSpells`): the spells, who may cast and why not (`problem`), the instant casts (`cast`),
  ACID CLOUD's zone (`acid_start`, `tick_acid`, in half-second pulses so units don't flash every frame), the frightened
  and blown units and the withering Raptors (`unit_tick`, from `Unit._tick_unit`), the Mother's bite (`mother_bite`, from
  `Unit._strike`), the card (`card`, from `HUD._nb_buttons`), stand-in icons drawn in code (`icon`), the computer
  (`ai_tick`), and a cast count per side (`counts`, written to qa_match's result.json as `brood_spells`).
- ACID CLOUD goes through the same path as the Mist Toad's FOG: `Game.cast_order` -> `Unit.cmd_cast` -> `Game.cast_spell`,
  a zone `"acid"` in `Game.zones` (the miasma cloud art, tinted acid yellow-green, under the units). A rooted Venom Sire
  can cast it only within his reach (he cannot walk to it): out of reach he says so.
- The instant spells: `Game.brood_spell(list, spell)` (forwarded online like every order).
- `Unit`: `fear_t`, `fear_from`, `gale_t`, `gale_v`. A frightened unit walks straight away from the roar and cannot pick
  a target; its order waits and carries on afterwards. A gale moves the flyer through the air and stuns it.
- SWARM CALL Raptors carry `nb "swl"` (the clock they wither): `Game.supply_used` skips them, saves keep it (`bsw`).
- Translations: `tools/i18n/97_brood_casters.txt` (pt, es); MEND reuses the Great Winder's existing key (pt CONSERTAR,
  es REMENDAR). Ground ring colours `roar`, `gale`, `mend`, `quake` in `GroundMarks.COLS`.
- Keys: the fathers' spells take E (every Sire has one spell); the Mother's take MOTHER_KEYS F, G, Z on her own card (her
  laying keys stay as they were). Her later spells appear on her card only once she has grown to their stage.

## The computer

`BroodSpells.ai_tick` (from `AIBroodNew._tick_ai`, every half second, every two seconds at Easy) reads only what its side
sees (`Game.ai_units_near`):

- ROAR: 3 or more enemy soldiers on the ground (not workers, not heavy) within his reach.
- ACID CLOUD: the densest clump of enemies on the ground it can reach (a worker counts 2, a light unit 1.5, others 1) worth
  more than 3.5, and none of its own clouds there already; rooted, only within his reach.
- GALE: two enemy flyers within his reach (a flyer of 2 supply or more counts double).
- MEND: 250 health or more to heal among her hurt creatures round her (2 or more under 80%).
- SWARM CALL: 3 armed enemies within 12 tiles of her, or 1 while she is under 70% health.
- QUAKE: 5 enemies on the ground round her, or 3 while she is under 60%.

Switch `broodspells:off` stops the computer casting (for measuring); the player's buttons stay.

## Measured

24 Hard OPTIMAL games to 12:00 (`tools/study/brood_casters.py`, data kept outside the repo): 12 games with the spells
(`on`) and the same 12 seeds with the computer not casting (`off`, `broodspells:off`); the Brood against the Crown (4),
the Clockwork (4) and itself (4), the six parity maps, the Brood on spot A and B in turn. Score = income earned + 2 x
army at the bell (a beaten side counted a quarter); g = log of the Brood's score over the other's (the mirror: player 1's);
"won or led" = won, or 10% ahead at the bell.

| v | games | g on minus off (t) | better / worse | won or led off / on | lost off / on |
|---|---|---|---|---|---|
| Crown | 4 | +0.19 (t 1.4) | 3 / 1 | 3 / 4 | 1 / 0 |
| Clockwork | 4 | -0.30 (t -0.4) | 2 / 2 | 0 / 0 | 3 / 3 |
| Brood mirror | 4 | +0.12 (t 0.5) | 2 / 2 | 2 / 2 | 1 / 1 |

No swing beyond the noise in any matchup (every |t| under 1.5; four games a cell sees only big effects). One Clockwork game
lost harder with the spells (frostfang: beaten in both arms, g -0.48 -> -2.66, the Brood beaten earlier) and another
lost softer (greenhold, -2.57 -> -1.24): the same game with a small change in it goes very differently, so neither is a
sign.

Casts in the 12 games with spells (both sides counted in the mirror): ROAR 21, ACID CLOUD 13, MEND 7, SWARM CALL 7,
QUAKE 2, GALE 0. The spells are seldom cast in the first 12 minutes against the Crown (2 casts in 4 games): the fathers
sit rooted on their nests by the Mother and the Crown rarely reaches her before 12:00. They come out where fights reach
the Brood's home: against the Clockwork's pushes and in the mirror. GALE was never cast: by 12:00 the Storm Sire is
seldom made and the enemy hardly ever flies over him (the test shows the rule works when it does). QUAKE needs her
stage 3, which comes late.

## Tests

- `tools/test_brood_casters.gd` (new): ROAR frightens the musketeers round him, they fall back and don't attack, a field gun
  shrugs it off, the fear wears off; ACID CLOUD lies on its spot and hurts a worker more than a musketeer; GALE staggers an
  enemy Swift and blows it 140 px away; MEND heals her creatures, not her; SWARM CALL locked at stage 1, 6 Raptors at
  stage 2, no supply, gone after 25 s; her bite splashes at stage 2 and sweeps the cone at stage 3; QUAKE slows; the
  cooldowns hold; the computer MENDs, QUAKEs, ROARs and casts ACID CLOUD by itself, and not with the switch off. All pass.
- `tools/test_brood_new.gd`: 0 failures. `tools/test_ai_brood.gd`: 0 failures. (While building, a clash between the
  SWARM CALL Raptors' save key and every unit's self-wind key made every Brood creature wither on load: found by
  test_brood_new, fixed.)
- `tools/test_ai_fog.gd`: one FAIL in both runs, neither from this job. As written (Crown v Crown, no Brood in the game)
  it fails the "no order at an unseen enemy" check. Run with the Brood (`fac:brood fac2:crown`), the Brood computer gave no
  order at an unseen enemy in 360 orders checked. The one unseen order was a Crown Cuirassier's (AICavMicro's tick_micro,
  191 s, at a grub). The decoy-hall checks pass. The spells read only `Game.ai_units_near`.
- Pictures: `tools/shot_brood_casters.gd` (xvfb) makes the Mother's card, SWARM CALL, QUAKE, ROAR, ACID CLOUD and GALE.

## Claude's choices (for the owner to confirm)

1. Cooldowns, not energy, for all six (above).
2. ROAR does no damage and does not touch heavy units, guns, Sires or the Mother; 3 s of fear.
3. ACID CLOUD hurts light units x1.5 and workers x2; it does not hurt buildings or flyers.
4. GALE pushes and staggers only; it does no damage.
5. MEND heals her creatures, not herself (she already heals fast rooted on her swamp); 25% at once rather than over time.
6. SWARM CALL makes real Raptors that cost no supply and wither after 25 s (like StarCraft's Broodlings), so it is a spell,
   not free economy; they are not fathered and can't mature (they wither first).
7. QUAKE slows movement only (the acid slow, x0.6), not attacks.
8. Her bite: stage 2 a splash round the target at half damage; stage 3 a cone in front of her at 60%, up to 6 more. She
   still cannot bite while rooted.
9. Keys: E for each Sire's spell; F, G, Z for the Mother's (G gives way to STOP when she is uprooted; Z takes the place of
   STOP GROWING, which never shows at stage 3).
10. The Mother's later spells are hidden on her card until she reaches their stage (less clutter, no key clash).
11. MEND reuses the existing MEND translation (pt CONSERTAR, es REMENDAR), which reads a little mechanical for a creature.
12. Stand-in icons drawn in code; a frightened unit has no mark over its head yet (noted in docs/art_style_inconsistency.md).
