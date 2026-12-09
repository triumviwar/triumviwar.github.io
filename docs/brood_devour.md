# Devour, Frenzy and armour as the switch (brood-devour)

The owner, 2026-12-09: armour is the switch between the Brood's young and mature armies; every mature creature can
DEVOUR a body to heal; the Tyrant Challenger gets a stim pack of its own, FRENZY, eating one of its own young. Built on
branch `brood-devour` (from main 0.38.429); no version bump on the branch (patch note under 0.38.999).

## 1. Armour as the switch

| Unit | Young or mature | Tag before | Tag now |
|---|---|---|---|
| Raptors, Spitters, Hatchlings | young | light | light |
| Tyrant Challenger | mature | light | **armoured** |
| Venom Challenger | mature | armoured | armoured |
| Storm Challenger | mature | light | **armoured** |
| The three Sires, the Brood Mother, Brutes, Rootmaws | (big creatures) | armoured | armoured |

Only the tag changed: health, armour value, speed and damage are the same. What reads the tags, and what it now means for
the two Challengers:

- Canister (x1.5 on light), the Pendulum's light bonus, the Cavalry Charge (x2.2 on light, x2 otherwise), the Venom Sire's
  ACID CLOUD (x1.5 on light): the Challengers no longer take these extras. The young still do.
- Round shot (x1.75 on armoured) and the Spring Ballista (it aims at armoured units first): the Challengers now take them.
  So the Crown's answer to a Challenger army is round shot and the Clockwork's is the Ballista, the same answers as to
  Brutes and Sires; canister and the Pendulum's sweep stay the answers to young swarms. That is the switch the owner asked
  for: an enemy who built for Raptors has to change when the Brood matures, and the other way round.
- The computers: the Crown's riders (AICavMicro) treat an armoured unit as heavy prey and leave Challengers to the line;
  its guns pick round shot on armour; the Clockwork counts armoured enemies when it wants Ballistas; the Brood's own wall
  attack sends its armoured melee first, which now includes Tyrant Challengers (they lead, the Raptors wait). All of this
  just follows the tag; no code had to change except three places that read the tag list straight from the unit's data
  (they now ask `Defs.tags_of`, so the switch reaches them).
- Unit cards and the training tooltip show "Armored" from the tag, so they changed by themselves. No text called the two
  Challengers light (the Tyrant Challenger's "lighter and faster than a Brute" is about its weight, kept).
- Switch `matarmor:off` puts the two Challengers back to light (Defs.mat_armor, Defs.tags_of, Unit.tags / has_tag).

## 2. DEVOUR (every mature creature)

Who: the Tyrant, Venom and Storm Challengers, the Tyrant, Venom and Storm Sires, the Brood Mother. Key Q. Cooldown 20 s.

- What is a body: any body the Brood's grubs could still wrap (`Game.corpses`): every unit that fell on the ground
  (riders' horses too) in a match with a Brood side. Flyers that die leave none (they never do), and a body already torn up
  by a shell is gone. A Clockwork wreck is a body too: Claude's choice, the same rule the grubs follow (the Brood gets
  spoils from any body).
- Reach: 64 px from the creature's edge (about two tiles for a Challenger), so it must walk up to the body. A flyer (Storm
  Challenger, Storm Sire in the air) reaches 160 px: it swoops down and lands on the body. A rooted Sire or the rooted
  Mother eats only what lies beside her.
- Heal: 1.5 x the health the body has left (its size less the damage it took and its rot), at most 35% of the eater's
  own health. A fresh Musketeer body (70) heals 105, a Horseman with his horse much more; a Challenger (130 health) gets at
  most 45, a Sire 350, the Mother 840.
- The body is gone at once (`Game.sweep_body`): no grub can wrap it for spoils, no Missionary can raise it. Online and in
  replays it goes the same way (the torn-body effect).
- It stands still 0.8 s while it eats (no attacks, no walking): a short telegraph, and a price for using it mid-fight.
- Its card button greys out with the reason: "No body close enough to eat.", "Not ready yet: n s.", "It is moulting."
- The computer: every half second each mature creature off cooldown devours when a body is in reach and it is missing at
  least the smaller of the meal's heal and 15% of its health (no wasting a body at full health).

## 3. FRENZY (the Tyrant Challenger)

Key F. Cooldown 30 s. Like StarCraft's stim pack, paid in flesh instead of health.

- Prey: the cheapest of its own creatures beside it (within 40 px of the two edges): Raptors, Spitters, Brutes, Mist
  Toads, Tyrant or Venom Challengers. Never the Mother, a Sire, a grub, a Rootmaw or Mound Turtle, a rooted creature, an
  egg, a flyer (Hatchlings, Storm Challengers), a creature in its cocoon or moulting. The eaten one is gone whole: no body,
  not counted as a loss to the enemy.
- The frenzy goes by the size of the meal: m = the eaten one's health at that moment as a share of the Challenger's full
  health (130), so "a % of the eaten unit's health" in the owner's words:
  - speed x (1 + m), at most +50%
  - damage x (1 + 1.5 m), at most +75%
  - lasts 6 + 15 m seconds, at most 14 s
  - a full Raptor (38, m 0.29): +29% speed, +44% damage, 10.4 s; a Spitter (70, m 0.54) and anything bigger hit the caps:
    +50%, +75%, 14 s. A hurt meal gives less (a Raptor at 40%: +12%, +18%, 7.8 s).
- (The first numbers were per health point, +0.4% speed and +0.5% damage a point, 5 s + 0.03 s a point: a Raptor gave
  only +15% / +19% for 6 s. The battle lab showed them losing fights: see Measured.)
- A second frenzy while one runs keeps the stronger numbers and the later end (the cooldown makes this rare).
- Shown: a pulsing red tint on the Challenger's sprite while it lasts, "FRENZY!" over it and a red splash where the meal
  stood; the tint goes when it ends.
- The computer: frenzies when 2 or more armed enemies on the ground are within 6 tiles (or 1 while it already has a
  target), eating only a young one worth 50 food or less (a Raptor 25, a Spitter 45; never a Challenger, Brute or Mist
  Toad) that is already under 60% of its health: one about to die anyway gives its last life to the frenzy. (At first it
  ate whole Raptors at contact; that lost fights, see Measured.)

## 4. Switches (for studies)

| Switch | What it does |
|---|---|
| `matarmor:off` | Tyrant and Storm Challengers light again |
| `devour:off` | no DEVOUR at all (no button, no computer) |
| `frenzy:off` | no FRENZY at all |
| `broodspells:off` | (old) the Brood computer casts nothing, DEVOUR and FRENZY included; the buttons stay |

## 5. Code

- `scripts/brood_spells.gd`: DEVOUR and FRENZY are two more spells of the brood-casters machinery (ORDER, LABEL, TITLE,
  tips, stand-in icons ab_bs_devour / ab_bs_frenzy, card, cooldown in `nb "sp:<spell>"`, the computer in `ai_tick`). "who"
  may now be a list (`has_spell`). New: `devour_body`, `devour_heal`, `devour`, `frenzy_prey`, `frenzy_of`, `frenzy`,
  `frenzied`, `frenzy_speed`, `frenzy_dmg`, `frenzy_look`, counters `devoured` (bodies, healed, prey, prey_hp a side).
- `scripts/defs.gd`: `BROOD_SPELLS "devour"` and `"frenzy"` (every number), the two tags, `mat_armor`, `MAT_ARMOR_KINDS`,
  `tags_of`.
- `scripts/unit.gd`: the frenzy's speed (tick) and damage (`_strike`), the tint (`_animate`), the eating pause (through
  `BroodSpells.unit_tick`), `tags()`.
- `scripts/ui/hud.gd`: keys DEVOUR Q, FRENZY F; the tag shown through the switch.
- `tools/qa_match.gd`: result.json `brood_devour`. Texts in `tools/i18n/98_brood_devour.txt` (pt, es).
- Frenzy state lives in the creature's Brood state (`nb "fz_t"`, `"fz_s"`, `"fz_d"`, `"eat"`), so it is saved and loaded
  like the spells' cooldowns.

## 6. Claude's choices (for the owner to confirm)

1. A body is anything the grubs could harvest, Clockwork wrecks included.
2. DEVOUR numbers: reach 64 px (160 for a flyer), heal 1.5 x the body's health left, at most 35% of the eater's health,
   0.8 s pause, cooldown 20 s.
3. A devoured body is lost to the grubs' spoils and to Missionaries: that is the price (design principle 2: a heal for the
   winner of a fight, braked by losing the spoils, the cap and the cooldown).
4. A flyer lands on the body (its position jumps there); a rooted creature eats only beside it.
5. FRENZY prey list: young ground creatures and the two ground Challengers; never Sires, the Mother, grubs, economy
   creatures (Rootmaw, Mound Turtle), rooted creatures, flyers, moulting or cocooned ones.
6. FRENZY numbers: m = meal's health now / the eater's full health; speed +m (cap +50%), damage +1.5 m (cap +75%),
   6 + 15 m s (cap 14 s), cooldown 30 s. The meal's CURRENT health counts (a hurt Raptor is a smaller meal).
7. FRENZY picks the cheapest prey automatically (no targeting click): one button like a stim pack. A player who wants it
   to eat a Spitter instead keeps the Raptors away.
8. FRENZY raises damage, not attack speed (the owner's "attack"; attack speed would need the cooldown code of every kind).
9. An eaten creature is not counted as a loss to the enemy (like the Swarm Call's Raptors withering).
10. The computer eats only young worth 50 or less, under 60% health, only in a fight; devours only when the meal is not
    wasted.
11. Stand-in icons and no eating strip (docs/art_style_inconsistency.md); the frenzy shown as a red tint only.
12. Keys: DEVOUR Q, FRENZY F on the Challengers' and Sires' cards. The Brood Mother's own card was already full (with
    DEVOUR it holds 27 commands, the alphabet has 26), so her DEVOUR is a click only, no letter (`Hud.MOTHER_NO_KEY`);
    otherwise WORKERS lost its letter. If the owner wants a key for hers, some other command on her card must give one up.
13. No number was changed after the battle lab for DEVOUR; its strongest user (the Venom Challenger, +0.12 to +0.26 of a
    fight's value against the Crown in the lab) is flagged for the owner rather than nerfed blind, since full games
    could not be measured here.

## 7. Tests

- `tools/test_brood_devour.gd` (new), all 51 checks pass: [tags] young light, mature armoured, `matarmor:off`; [devour] a
  hurt Tyrant Challenger heals by the body (1.5 x its 70 left, capped at 45), the body leaves the harvest list, the pause,
  the cooldown, the count; [reach] a body 260 px away is too far on foot; [air] a Storm Challenger lands on a body 120 px
  away and eats it; [mother] the Mother and a Tyrant Sire devour, a Raptor cannot; [frenzy] the Raptor is picked before a
  Spitter, it is gone with no body, speed x1.29 and damage x1.44 for 10.4 s from a Raptor, more from a Spitter (the caps
  x1.50 / x1.75 / 14 s), capped for a Brute, the red tint, a bite 21.6 against 15.0, the walking speed 109 against 84, it
  wears off with its tint; [limits] no prey among a grub, a flyer and a Sire, the reason on the button,
  the cooldown, no FRENZY for the Venom Challenger or the Mother; [ai] the computer devours when hurt (not at full
  health) and frenzies in a fight on the HURT Raptor beside it, not the whole one (not with no fight near, never on a
  Venom Challenger, never on a Raptor at full health); [keys] Q and F on
  a Challenger's card, WORKERS keeps K on the Mother's; [switch] devour:off / frenzy:off.
- After the final FRENZY rule: test_brood_devour (51/51), test_brood_casters and test_ai_brood pass again.
- Run with it, all passing: test_brood_casters, test_ai_brood, test_card_text, test_pendulum_v2, test_raptor_rider_fight,
  test_stun_mark, test_sire_reach, test_brood_controls (after the Mother's key fix; it caught WORKERS losing its letter).
- Failing, and failing the same way on main's code (checked with main's scripts in this tree): test_brood_new (2: the
  Brutes' building bonus numbers from 0.38.425), test_charge_package (Keen Sabres words left in pt/es; a stub missing
  `_foe`), test_ballista (3 online checks), test_content_all (the armoured Musketeer's melee strip size; the Crown rebels
  match's index error). Godot ends most test runs with an abort at exit (code 134) on this machine, after the result line,
  on main too.

## 8. Measured

### Full games: not done (the machine ran out of memory)

The plan was about 8 Hard OPTIMAL games each for the Brood v the Crown and v the Clockwork to 15:00, every game twice
(`on` as the branch, `off` with `devour:off frenzy:off matarmor:off`): `tools/study/brood_devour.py` (16 games an arm,
the parity maps, the Brood on spot A and B in turn, seeds 1209501+; `rec:off`, a new qa_match switch, keeps no replay to
save memory). On this machine the game processes share one memory limit with other jobs' tests and studies running at
the same time (five to seven Godot processes of about 0.9 GB each), and the kernel killed the match process every time
before 15:00 (the first game, greenhold, was tried five times, with and without its replay; never one result). So there
are NO full-game numbers: nothing here says whether these change who wins real games. The tool is ready for a quieter
machine: `PATH=<godot dir>:$PATH python3 tools/study/brood_devour.py run on` (and `run off`, then `table`).

### The battle lab instead (equal-value fights, no economy)

`tools/battle_lab.gd` (the battle-matrix lab; each side its own Hard computer, no retreat): the Brood's mature armies
against the Crown's computer wave (MCH: Musketeers, Field Cannons, a rider screen), Musketeers with riders (MH) and the
Clockwork's usual push (CW), 1,500 and 3,000 food a side, open ground, 2 seeds: 48 fights an arm. New lab army TCR
(Tyrant Challengers 60% + Raptors 40%: young beside them to FRENZY on). The lab rows now carry the Brood's casts and
meals (`spells`, `devour`). Brood share = 1 - the lab's score (the share of the fight's value the Brood comes out with).
Data kept outside the repo; `tools/study/brood_devour_lab.py <dir>` makes the table.

How often it fired: 297 DEVOURs (16,839 health healed) and 154 FRENZIES in the 48 `on` fights (first numbers); with the
final FRENZY rule 108 frenzies in the 12 TCR fights.

Armies without FRENZY (DEVOUR and the armour tag only; StC and VC; the Venom Challenger was armoured already, so for it
only DEVOUR changed):

| enemy | Brood army | fights | Brood share off | on | on - off (t) | Brood won off / on | devours | healed |
|---|---|---|---|---|---|---|---|---|
| Crown MCH | Storm Challengers | 4 | 0.18 | 0.35 | +0.18 (t 1.5) | 0 / 1 | 18 | 945 |
| Crown MCH | Venom Challengers | 4 | 0.11 | 0.37 | +0.26 (t 1.8) | 0 / 2 | 37 | 2,849 |
| Crown MH | Storm Challengers | 4 | 0.02 | 0.03 | +0.02 (t 1.0) | 0 / 0 | 4 | 210 |
| Crown MH | Venom Challengers | 4 | 0.25 | 0.37 | +0.12 (t 1.2) | 0 / 1 | 42 | 3,304 |
| Clockwork CW | Storm Challengers | 4 | 0.75 | 0.81 | +0.06 (t 1.2) | 4 / 4 | 29 | 1,522 |
| Clockwork CW | Venom Challengers | 4 | 0.93 | 0.95 | +0.03 (t 0.8) | 4 / 4 | 13 | 1,001 |

All 24 together: +0.11 of the fight's value to the Brood (t 3.0), the one effect here clearly beyond the noise. DEVOUR
is worth most to the VENOM CHALLENGERS: they fight from range, so they stand by the bodies and eat while they shoot (77
health a meal, every 20 s). Against the Crown's two waves the Brood won 0 of these 16 fights without it and 4 with it (the Venom Challengers 3 of 8). Worth watching (owner's call):
if the Venom Challenger with DEVOUR feels too strong, the knobs are its cap (35% of the eater's health) and the cooldown.

Tyrant Challengers + Spitters (TCS, few frenzies: the Spitters stand behind) moved nowhere: 0.49 -> 0.48.

Tyrant Challengers + Raptors (TCR), where FRENZY fires, 12 fights, Brood share (mean of the same 12):

| arm | Brood share | v off | Brood won |
|---|---|---|---|
| off (no DEVOUR, no FRENZY, Challengers light) | 0.52 | | 6 |
| DEVOUR and armour, no FRENZY (`frenzy:off`) | 0.54 | +0.02 (t 0.9) | 6 |
| first FRENZY (per health point; the computer ate whole Raptors at contact) | 0.43 | -0.09 (t -3.3) | 6 |
| final FRENZY (sized by the meal against its own health; only hurt Raptors) | 0.51 | -0.01 (t -0.3) | 7 |

The first FRENZY lost fights clearly: every Challenger ate a whole Raptor the moment the enemy came near, for +15% speed
and +19% damage over 6 s, worth about 13 damage, while a living Raptor bites 6.7 a second. So the numbers were raised and
measured against the eater's own health, and the computer now eats only a Raptor already under 60% health. That brought
it back to even: the final FRENZY against no FRENZY at all is -0.035 (t -1.2, 4 better / 6 worse), within the noise. As
the computer plays it, FRENZY is about neutral in a straight fight; its value is in a player's hands (to catch a fleeing
gun or rider, or to finish a fight), which the lab cannot show.

What the armour tag does alone was not split out (no `matarmor:off`-only arm); in the fights above it is folded into
"DEVOUR and armour".

