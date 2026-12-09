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
- The frenzy, from the eaten one's health h at that moment:
  - speed x (1 + 0.004 h), at most +40%
  - damage x (1 + 0.005 h), at most +50%
  - lasts 5 + 0.03 h seconds, at most 12 s
  - a full Raptor (38): +15% speed, +19% damage, 6.1 s; a Spitter (70): +28%, +35%, 7.1 s; a Brute (240): +40%, +50%, 12 s
    (capped). A hurt meal gives less.
- A second frenzy while one runs keeps the stronger numbers and the later end (the cooldown makes this rare).
- Shown: a pulsing red tint on the Challenger's sprite while it lasts, "FRENZY!" over it and a red splash where the meal
  stood; the tint goes when it ends.
- The computer: frenzies when 2 or more armed enemies on the ground are within 6 tiles (or 1 while it already has a
  target), eating only young worth 50 food or less (a Raptor 25, a Spitter 45; never a Challenger, Brute or Mist Toad).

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
6. FRENZY numbers: +0.4% speed and +0.5% damage per health point eaten, capped +40% / +50%, 5 s + 0.03 s a point, at most
   12 s, cooldown 30 s. The meal's CURRENT health counts (a hurt Raptor is a smaller meal).
7. FRENZY picks the cheapest prey automatically (no targeting click): one button like a stim pack. A player who wants it
   to eat a Spitter instead keeps the Raptors away.
8. FRENZY raises damage, not attack speed (the owner's "attack"; attack speed would need the cooldown code of every kind).
9. An eaten creature is not counted as a loss to the enemy (like the Swarm Call's Raptors withering).
10. The computer eats only young worth 50 or less, only near a fight; devours only when the meal is not wasted.
11. Stand-in icons and no eating strip (docs/art_style_inconsistency.md); the frenzy shown as a red tint only.
12. Keys: DEVOUR Q, FRENZY F on the Challengers' and Sires' cards. The Brood Mother's own card was already full (with
    DEVOUR it holds 27 commands, the alphabet has 26), so her DEVOUR is a click only, no letter (`Hud.MOTHER_NO_KEY`);
    otherwise WORKERS lost its letter. If the owner wants a key for hers, some other command on her card must give one up.

## 7. Tests

- `tools/test_brood_devour.gd` (new), all 50 checks pass: [tags] young light, mature armoured, `matarmor:off`; [devour] a
  hurt Tyrant Challenger heals by the body (1.5 x its 70 left, capped at 45), the body leaves the harvest list, the pause,
  the cooldown, the count; [reach] a body 260 px away is too far on foot; [air] a Storm Challenger lands on a body 120 px
  away and eats it; [mother] the Mother and a Tyrant Sire devour, a Raptor cannot; [frenzy] the Raptor is picked before a
  Spitter, it is gone with no body, speed x1.15 and damage x1.19 for 6.1 s from a Raptor, more from a Spitter (x1.28 /
  x1.35 / 7.1 s), capped for a Brute (x1.40 / x1.50 / 12 s), the red tint, a bite 17.8 against 15.0, the walking speed
  97 against 84, it wears off with its tint; [limits] no prey among a grub, a flyer and a Sire, the reason on the button,
  the cooldown, no FRENZY for the Venom Challenger or the Mother; [ai] the computer devours when hurt (not at full
  health) and frenzies before a fight on a Raptor (not with no fight near, never on a Venom Challenger); [keys] Q and F on
  a Challenger's card, WORKERS keeps K on the Mother's; [switch] devour:off / frenzy:off.
- Run with it, all passing: test_brood_casters, test_ai_brood, test_card_text, test_pendulum_v2, test_raptor_rider_fight,
  test_stun_mark, test_sire_reach, test_brood_controls (after the Mother's key fix; it caught WORKERS losing its letter).
- Failing, and failing the same way on main's code (checked with main's scripts in this tree): test_brood_new (2: the
  Brutes' building bonus numbers from 0.38.425), test_charge_package (Keen Sabres words left in pt/es; a stub missing
  `_foe`), test_ballista (3 online checks), test_content_all (the armoured Musketeer's melee strip size; the Crown rebels
  match's index error). Godot ends most test runs with an abort at exit (code 134) on this machine, after the result line,
  on main too.

## 8. Measured

MEASURED_GAMES
