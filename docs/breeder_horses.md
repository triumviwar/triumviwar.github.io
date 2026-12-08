# Horses inside the Horse Breeder (breeder-horses)

## What the owner asked (2026-12-06, backlog "HORSES INSIDE THE BREEDER")

Haulers and recruits could not reach a horse when buildings were crammed round the Horse Breeder. His proposal: finished
horses stay INSIDE the breeder (a small horse sprite drawn in the paddock, a count), and when a hauler or rider touches
the breeder's collider the horse comes out and follows on the leash; no loose horses to reach.

## What happens now

- **A new horse goes inside.** A horse bred at a breeder with no rally set waits inside it, in the paddock. One bred
  for a recruit or a gun (a reserved horse) waits inside too. With a RALLY set on the breeder the horse still walks out
  to the rally, as before (the player asked for it).
- **Inside means:** hidden on the map, standing at the breeder's middle, not on the minimap, can't be hit, can't be
  picked (clicking or boxing it picks the breeder instead, like the Gun Crewman picks his Foundry). Its order reads
  "stabled".
- **The paddock shows them.** The breeder's paddock draws the horses inside (up to 4, each in its own coat), plus the
  foal being bred while it trains one. An empty breeder's paddock is now empty (it used to show one horse always).
- **The card counts them:** "Horses in the paddock: 2 · Horses: 5 (1 reserved)".
- **Coming for a horse.** Whoever comes for one (a Town Hall hauler, a Gun Crewman, a recruit on foot getting on his
  horse, a man sent to LEAD or MOUNT one) walks to the breeder's nearest edge he can reach (Game.approach_point). The
  moment his body touches the footprint (within 0.8 tiles of it) the horse comes out at that edge beside him, and the
  leash or the mounting goes on exactly as before. So a breeder boxed in on three sides works: they all go round to the
  open side and the horse comes out there.
- **An order takes it out.** A horse inside that is sent somewhere (HARNESS to a gun, the computer's second team horse,
  a horse taken by a recruit at a building next door) comes out at the breeder's edge on the side it is going.
- **Right-click the breeder** with soldiers selected: men who can ride (Musketeers, dismounted Horsemen, Missionaries)
  each take a horse from inside and get on; with no riders, soldiers on foot each take one by the reins. Workers keep
  their usual right-click (repair). The MOUNT and LEAD buttons find horses inside too.
- **Free horses go back in.** Every 2 s a free horse of ours standing within 2 tiles of one of our breeders walks back
  in: one a hauler or crewman let go there, a cancelled gun's, one left by a player. Not a Dragoon's own horse (it waits
  for him), not one that just came out (3 s), not one bolting, led, claimed, being mounted or selected.
- **The breeder destroyed:** its horses come out round where it stood.
- **Horses far from any breeder** (a fallen rider's, one left in the field) stay where they are, as before.

The Brood and the Clockwork have no horses: untouched.

## Saves, replays, online

- **Saves:** a horse inside is saved with `"stab": 1` (and its position, the breeder's middle); at the load it goes
  back inside. **Old saves:** at the load every free horse of ours standing at one of our breeders goes inside (a sweep
  with no grace), so old saves get the new behaviour at once.
- **Mixed replays:** the keyframes carry "stab"; ReplayMix puts a horse in or takes it out to match.
- **Online guests and full replays** only see the order "stabled" (it is in the snapshot already); the fog pass hides a
  horse with that order (Unit.in_stable), the paddock counts horses with that order on its footprint.

## Code

- `scripts/breeder_horses.gd` (BreederHorses): `put_in`, `leave`, `come_out` (+ `door`, `edge_out`), `goal` and `dist`
  (where a man walks, how far he is), `tick` (Unit._tick_unit runs it instead of the horse's own tick while inside),
  `inside` (the card and the paddock), `sweep` (every 2 s from Game._horse_res_tick, and at a load), `take_from` (the
  right-click), `holder`.
- `Unit.stable`, `Unit.in_stable()`; `Unit.untouchable()` true inside; `_snap_to_leader` takes it out first.
- The fetchers walk to `BreederHorses.goal` instead of the horse: haulers and crewmen (`_haul_horses` "fetch"), LEAD
  (`_lead_run`), MOUNT (`_mount_run`); a recruit waiting for his horse measures `BreederHorses.dist` (`_wait_horse`).
- `Game.spawn_trained` (a horse bred), `Game._horse_res_tick` (the sweep), `Game.set_selection` (picks the breeder),
  `Game.shown_to_commander` and the fog pass (hidden), `Game._horse_command` (right-click the breeder).
- `SaveGame.capture` / `restore` ("stab", the load sweep); `ReplayMix._set_stable`.
- `BuildingLife` paddock: `PADDOCK_ART.max` 5 sprites, `horses_shown` = inside (up to 4) + the foal, coats from the
  horses inside, all visible horses drawn nearest in front.
- HUD: the breeder's card line. Texts en/pt/es: `tools/i18n/96_breeder_horses.txt` and the breeder's "about" text
  (`tools/i18n/74_cavalry_charge.txt`; the other languages show the English until retranslated).

## Tests

- `tools/test_breeder_horses.gd` (new; ALL PASS): a bred horse is inside, hidden, untouchable, can't be picked (picks the
  breeder), drawn in the paddock and counted; a second one; a horse left beside it goes back in; the breeder BOXED IN on
  three sides (Cottages above, the Barracks and a palisade post on the left, a palisade on the right, the Foundry above
  them): a Gun Crewman goes round to the open bottom side, the horse comes out there beside him where he touched the
  breeder, he leads it round and the Field Cannon comes out on it; a hauler does the same for a Powder Wagon; a Horseman
  trained at the Barracks walks over on foot and rides out; a right-click on the breeder with a Musketeer makes him a
  Dragoon on a horse from inside; a save marks the horses inside; an old save's loose horse goes in at the load; a horse
  loaded as "stabled" finds its breeder; the breeder destroyed: its horses come out of its footprint.
  `SHOTS=1` under xvfb takes the pictures below.

- **Horse and hauler tests on this branch:** test_gun_crew_fetch (its "cancelled" case now also accepts the let-go
  horse walking back into the breeder it stands by), test_horses (its grazing check now picks a horse standing outside:
  a horse bred with no rally is inside), test_haulers, test_haul_fallback, test_horse_deliver, test_horse_leash,
  test_horse_gate, test_limber_gate, test_haul_pocket, test_horse_care, test_loose_horses, test_cliff_horse,
  test_gate_lock, test_horse_vanish, test_dragoon_remount, test_cav_gate, test_reset_work_freed_horse, test_i18n: ALL PASS.
- **The Crown computer:** test_crown_siege, test_ai_cw_horse_raid, test_crown_build_order pass. test_crown_dragoon_raid
  ([plan]), test_dragoon_wave ([kept]) and test_charge_package (Keen Sabres text, a test stub) fail the same way on the
  base commit (0.38.408) without this change: older than this job.
- **tools/audit_horses.gd** (Crown computer on the Siege push, 12 minutes): Hollowfen v Brood seed 11: no suspect
  horse, no stuck leader or gun, no gun waiting, 4 crewmen, 0 ALONE. Greenhold v Clockwork seed 7: first run 1 ALONE
  (a horse walking to a building by itself over 80 px), a second run 0; the base commit on the same seed had 1 suspect
  and 1 GUN STUCK, 0 ALONE. The games differ run to run, so the one ALONE is worth watching but I could not reproduce it.

## Pictures

![Two horses inside the breeder's paddock](shots/breeder_horses/1_two_inside.png)
![The breeder boxed in: the horse comes out on the open side to the Gun Crewman](shots/breeder_horses/2_out_to_crewman.png)
![The breeder destroyed: its horses come out](shots/breeder_horses/3_breeder_gone.png)

## Claude's choices (for the owner to confirm)

1. **A RALLY on the breeder still sends new horses out** to the rally point (an explicit order from the player). Without
   a rally they stay inside. Say if a rally should only apply when the horse is taken out.
2. **Free horses by a breeder go back in by themselves** (within 2 tiles, every 2 s), so there are never loose horses
   standing round it. Horses elsewhere on the map stay where they are.
3. **A Dragoon's own horse never goes in** (it waits beside him to remount).
4. **Clicking a horse inside picks the breeder** (it can't be selected on its own); to get one out, right-click the
   breeder with soldiers, use MOUNT / LEAD, or let a hauler / crewman / recruit come for it.
5. **"Touching" = within 0.8 tiles of the footprint** (a man standing on the cell next to it). The horse appears at the
   edge point nearest him.
6. **The paddock draws at most 4 horses inside** (plus the foal being bred); more are counted on the card, not drawn
   (the paddock is small).
7. **An empty breeder's paddock is empty** (before, it always showed one idle horse, which now would lie about the count).
8. **Horses inside can't be hurt.** Destroying the breeder lets them out round it (they are not killed with it).
9. **Old saves:** their loose horses at a breeder are put inside at the load, rather than left outside.
10. **The breeder's "about" text** changed, so German, French, Italian, Japanese, Korean, Russian and Chinese show the
    English for it until retranslated (pt and es are done).
