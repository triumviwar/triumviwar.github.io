# Swift Darts (job cw-dart)

The owner, 2026-12-09: the Ticking Owl is too like the Brood's air. Keep the Swift as the fast air scout and air-to-air
unit; add a research that turns Swifts into pointed DARTS a Spring Ballista loads and THROWS as a one-shot suicide
projectile that bursts on impact (a StarCraft II Baneling, thrown from a crossbow). Decide what happens to the Ticking
Owl, but do not remove it here.

Code: `scripts/swift_dart.gd` (SwiftDart), numbers `Defs.DART`, research `Defs.RESEARCH["swift_dart"]`. Test
`tools/test_cw_dart.gd`. Pictures `tools/shot_cw_dart.gd` -> `docs/shots/cw_dart/`. Measure `tools/study/cw_dart.py`,
data `docs/cw_dart/data/`. Texts `tools/i18n/97_cw_dart.txt` (pt, es).

## The research: SWIFT DARTS, at the Clock Aviary

- 100 cogs + 100 Tension, 45 s, at the **Clock Aviary**, and only with a **Heavy Works** standing.
- Why the Aviary: it is the Swifts' own shop (it already rebuilds them into Owls), so the bird is refitted where it is
  made: the wings fold flat and a striker goes in the beak. The Heavy Works rule ties it to the Ballista's maker: there is
  no point to darts without a Ballista. (The other choice was the Heavy Works itself; it researches nothing today and
  would put the Clockwork's air upgrade away from the air building.)
- The Owl's research (TICKING OWL) stays at the Aviary beside it, untouched.

## Loading

- **LOAD DART** (Q) on a Spring Ballista's card: each selected Ballista without a dart calls the nearest free Swift of its
  side within 20 tiles; Swifts selected together with the Ballistas go first. With only Swifts selected, LOAD DART sends
  each to your nearest Ballista without a dart.
- The Swift flies straight to it (gives up after 25 s) and lies in the bow: one dart a Ballista. It is a passenger
  (like a man in a balloon's basket): off the field, unselectable, cannot be shot, **still counted in supply**, saved
  with the game and sent online.
- **UNLOAD DART** (W) lets it fly out again; if the Ballista is destroyed the Swift flies out alive.
- A Swift flying to a Ballista or loaded cannot be morphed into an Owl.

## The throw

| | |
|---|---|
| THROW DART (E) | tap a spot within **12 tiles** (384 px; the Ballista's bolt reaches 300, the Field Cannon 430 stays the longest) |
| flight | a low arc at 520 px/s, beak first; it lands where it was aimed, so units can step out of it (a ring marks the spot) |
| blast | radius **56 px** (1.75 tiles): **40** damage, full within 18 px, falling to half at the rim |
| light units | x1.5 (60 at the middle): a Raptor or a grub dies near the middle, a Musketeer is left at ~10 |
| flyers in the blast | half |
| buildings | 75% (30), only within half the radius: the Ballista's bolt stays the building killer |
| friendly fire | **none** (own units and allies are never hurt; like the Ballista's bolt) |
| cost | the Swift (75 cogs + 15 Tension, 2 supply) is spent: gone, not counted as a loss |
| cooldown | the throw spends the spring: the Ballista's full reload (7 s alone, faster with crew, wound only while it stands) before the next bolt or dart |

- **AUTO DART** (Z, on by default, glows): a loaded Ballista throws by itself instead of a bolt when the enemy it is
  shooting at stands with 2 or more others on the ground within the blast (3 in all). Off: it throws only when told.
- The guide said "a Baneling from a crossbow": measured on 5 Musketeers in a tight block, one dart did 294 damage in all
  (test_cw_dart).

## How it looks (stand-ins drawn in code)

- The dart: the Swift as a brass spindle, wings swept flat along it, a steel needle on the beak, the team colour on its
  forked tail (`SwiftDart.paint`); in flight with its shadow and a brass streak; lying in the Ballista's bow, beak to the
  mouth (`SwiftDart.DartMark`). The burst reuses the Owl's `owl_blast`, 25% bigger.
- Five stand-in icons (`CwArt._dart_glyph`): research_swift_dart, ab_load_dart, ab_throw_dart, ab_unload_dart,
  ab_auto_dart.
- Sounds from existing ones: loading = `combat/owl_morph` (a ratchet refit), the throw = `combat/ballista_attack` +
  `combat/cuckoo_attack` (the bird's cry), the burst = `combat/owl_bomb`.
- Pictures: `docs/shots/cw_dart/01_swift_flies_to_ballista.png`, `02_loaded_card.png` (the dart in the bow, the card
  with LOAD / THROW / UNLOAD / AUTO DART), `03_throw_aimed.png`, `04_dart_in_flight.png`, `05_burst.png`.

## ChatGPT requests for the real art

Each request stands alone (attach only its own references, at most 3).

**Request 1: the dart in flight (a strip).**
References to attach: `assets/units/cuckoo/idle_e.png` (the Swift), `assets/units/ballista/attack_e.png` (the Ballista and
its screw bolt), `assets/effects/owl_bomb.png` (an effect strip of the same game).

> Pixel-art game sprite strip on a transparent background, 4 frames side by side, each cell 64 x 32 pixels, the same
> painted style and palette as the attached brass clockwork bird. Draw that same brass Swift FOLDED INTO A DART for a
> giant crossbow: seen from the side, flying to the RIGHT, beak first, the body long and thin like a crossbow bolt, both
> wings swept flat back along the body, a sharp steel needle on the beak, the small clock face on its chest, a forked
> tail with RED feathers (pure red is the team colour). Frames: the dart in flight with a slight spin (the wing edges
> catch the light in turn), a faint brass speed streak behind it. No ground, no shadow, no text.

**Request 2: the dart lying in the Ballista's bow.**
References to attach: `assets/units/ballista/idle_e.png`, `assets/units/ballista/idle_se.png`, `assets/units/cuckoo/idle_e.png`.

> Pixel-art overlay sprites on a transparent background, the same painted style as the attached brass ballista, 5 cells
> side by side, each 176 x 96 pixels with the ballista's feet at x 88, y 92 (draw ONLY the dart, not the ballista):
> the attached brass Swift folded into a dart (wings flat along the body, steel needle on the beak, red forked tail)
> lying in the ballista's bow where the screw bolt sits, its needle at the bow's mouth. One cell per view in this order:
> facing south (toward the viewer), south-east, east, north-east, north (away). Match the bow's position in the
> ballista views attached. No text.

**Request 3: the five command icons.**
References to attach: `assets/icons/clockwork/ab_morph_owl.png`, `assets/icons/clockwork/ab_crew.png`,
`assets/icons/clockwork/research_high_leap.png`.

> Five square game command icons, 64 x 64 pixels each, side by side on one sheet, in the same painted style, frame and
> palette as the attached Clockwork icons. Subject in each: a brass clockwork Swift folded into a dart (wings flat
> along its body, steel needle beak, red forked tail). 1 "Swift Darts" research: the dart beside a brass gear and a
> blueprint. 2 "Load dart": the dart dropping into a giant crossbow's groove, a downward arrow. 3 "Throw dart": the
> dart flying from a crossbow toward a small orange burst. 4 "Unload dart": the Swift unfolding its wings and flying
> up out of the groove, an upward arrow. 5 "Auto dart": the dart inside a circular arrow (repeat sign). No text.

Import: icons go to `assets/icons/clockwork/<name>.png` (the HUD takes the file before the code stand-in, no code); the
strip and the overlay need a small import + a switch in `SwiftDart._draw` / `DartMark` (not written yet).

## The Ticking Owl: a proposal (nothing removed)

The Owl still works exactly as before (morph, talons, bombs) and the computer still makes it after the darts.

Why it matters more than it looks: the Owl carries real weight today. The battle matrix (0.38.213) found "Pendulums and
Owls are the Clockwork's real fighters"; wr1000-clockwork-brood kept `wkbowls` (Aviary + Owls v Spitters, 16-6 in 30);
the campaign's ladder gives TICKING OWL at K6 (d07) and d11's grown city has owls.

Options:

- **A. Retire it from skirmish** (keep it as a campaign/story piece). The Aviary then researches only SWIFT DARTS; the
  Clockwork's air is one fighter (the Swift) and one missile (the dart). Risk: the Clockwork loses its answer to the Brood's
  Spitters; something must take that job (the darts do some of it: Spitters are light and clump).
- **B. Make it a pure siege bomber** (my recommendation for now): drop the talon swoop on units, keep and strengthen the
  pendulum bomb on buildings, make it slower and tougher (an airship, not a hunting bird). Then the Brood's air hunts
  living things, the Clockwork's air is a fighter, a missile and a slow bomber: three clearly different jobs, and the
  campaign keeps its piece. It loses its use against Spitters, so measure the Clockwork v Brood again (wkbowls).
- **C. Keep it as it is** and let the darts carry the new identity.

Owner to choose; B or A each need a short job with a measure of Clockwork v Brood.

## The computer (`-- cwdart:off` switches all of it off)

- With a Ballista out, it lays the Clock Aviary from 7:00 (`Defs.DART["ai_aviary"]`; it used to wait until 11:00 on Hard
  unless it saw enemy flyers).
- It keeps the research's Tension from the Springers (`AI._research_keep`, `SwiftDart.ai_keep`) and researches SWIFT
  DARTS before TICKING OWL; while a Ballista still wants a dart, no Swift is morphed into an Owl.
- The Aviary makes one more Swift for each Ballista without a dart (up to 3 darts in all); each Ballista calls a free
  Swift (at least min(2, enemy flyers seen) Swifts stay up against enemy air).
- AUTO DART is on for its Ballistas, and every think a loaded, wound Ballista aims at the biggest clump of enemies on the
  ground it can see within reach (3 or more in one blast): `SwiftDart.ai_aim`, which reads only `Game.ai_units_near` and
  `side_sees` (no fog cheating). A Swift flying to a Ballista and a Ballista throwing are "on an errand" (the army orders
  leave them alone).
- `tools/qa_match.gd` writes `darts` in result.json (a side each: loaded, aimed, thrown, auto, landed, hits, dmg, kills).

## Measured

`tools/study/cw_dart.py`: Hard OPTIMAL v Hard OPTIMAL to 13:00 on the parity maps (Greenhold, Dune Sea, Frostfang,
Ashford Crossing), 4 games a matchup, each played with the computer's darts ON and OFF (`-- cwdart:off`) on the same seed:
24 games. Full table: `docs/cw_dart/tables.md`; data `docs/cw_dart/data/`. "Score": +1 won, -1 lost, else the lead at
the bell by army and income (-0.5 to +0.5).

| matchup | darts thrown (in 4 games) | enemies hit / damage / kills | SWIFT DARTS done at | score on / off | paired change |
|---|---|---|---|---|---|
| Clockwork v Crown | 11 | 52 / 1,744 / 7 | 9:35-10:00 | +0.06 / +0.03 | +0.03 (t 0.5), 2 better, 2 worse |
| Clockwork mirror (both sides) | 17 | 153 / 5,694 / 31 | 9:30-10:30 | -0.11 / -0.19 | +0.08 (t 0.8), 2 better, 2 worse |
| Clockwork v Brood | 0 | none | never | +0.53 / +0.26 | +0.27 (t 1.6): NOISE, see below |

What it says, plainly:

- The computer uses darts sensibly where it has Ballistas: about 5 enemies hit and 330 damage a dart in the mirror
  (Clock Soldiers bunch up), about 5 hits and 160 damage a dart against the Crown (Musketeers stand in looser lines).
  Most throws are aimed (the clump search), a few by AUTO DART.
- No change in who wins could be seen: darts arrive at about 9:30-10:30, only 3 minutes before the bell, and 4 pairs are
  far too few for a small effect.
- Against the Brood the Clockwork computer makes NO Spring Ballistas (it builds Pendulums and Owls there), so it never
  researched darts and never threw one. Those 8 games are a free noise check: the same code twice moved the score by
  +0.27, so differences of that size in this study mean nothing.
- Nothing broke: no script errors in any of the 24 games.

Proposals: (1) if the owner wants darts against the Brood (light Raptors and Spitters in clumps are the perfect target),
the Clockwork computer must first make a Ballista or two there; (2) a real balance read needs ~20 games a matchup to
16-20 minutes, once the Owl's future is decided.

## Tests

- `tools/test_cw_dart.gd`: ALL PASS (research rule, load, supply, save/load, throw, blast, no friendly fire, the spent
  Swift is not a loss, AUTO DART on/off, UNLOAD, the Ballista's death, the computer's Swifts, loading, research).
- `tools/test_ai_fog.gd`: ALL PASS.
- `tools/test_clockwork_owls.gd`: fails "the first Owl sortie by 8:00: never", the same with `cwdart:off` (not from this
  job); its other checks pass (first Owl 6:11).
- `tools/test_cw_ai.gd`: fails "the roster is on (Settings)" only: the Clockwork Lab switch the owner removed in
  0.38 (known, fails on main too).

## Claude's choices (for the owner to confirm)

1. The research at the **Clock Aviary**, needing a Heavy Works (not at the Heavy Works).
2. Price 100 cogs + 100 Tension, 45 s.
3. Loading by a **LOAD DART** button that calls the nearest free Swift (20 tiles), plus Swifts selected with it; no
   automatic loading for the player (the computer does load automatically).
4. One dart a Ballista; a loaded Swift keeps its supply.
5. Reach 12 tiles (longer than the bolt, shorter than the Field Cannon); blast 1.75 tiles; 40 damage, x1.5 on light,
   half on flyers, 75% on buildings within half the blast.
6. **No friendly fire.**
7. The throw costs the Ballista's whole reload (no separate cooldown).
8. AUTO DART on by default; it fires at 3 or more enemies in one blast.
9. The dart lands where aimed (not homing): units can step out.
10. A loaded Swift's wind still runs down off the gear ground while it waits in the bow (as any Clockwork unit).
11. The Owl: proposal B (pure siege bomber), not built.
