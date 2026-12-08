# Did the computer players have map hacks? (job ai-fog-check)

The owner, 2026-12-06, watching a computer with its vision: "it kept following a grub scout through fog of war, the
camera was following something the AI couldn't see; this is very troubling, does the AI have map hacks?"

**The short answer: yes, partly.** The camera following the grub was the spectator's director camera (another job fixes
`spectator.gd`), but the audit found that the computers themselves DID read things their side could not see. Not
everything: most of their scouting, threat counting and army reckoning was already done by sight (`is_visible_to`,
`AI._sighted`, the scout's memory of buildings, `AITerritory`'s THEIRS), but where they picked TARGETS and where they
asked "is an enemy near here?" they read the whole map:

- **The big one: every attack wave knew where every enemy Town Hall stood.** `AI._enemy_base` (the target of every
  Crown and Clockwork wave), the Clockwork's open target, its push's committed goal and hunt, the Crown mirror's wave
  target and gun shelling, the hunt's target (`AIHunt`: its comment said so in plain words: "the computer knows where the
  enemy's buildings are (as _enemy_base does), so no separate scouting is needed"), the balloon drop spot, the Dragoon
  raid's stand, the siege's wall pieces, the Springer contain spot. A new hall built in a corner nobody had looked at
  was the next wave's target the moment it went up.
- **"The enemy has no army left" was read off the whole map** (the hunt), and the Brood computer read the Crown's
  SHIELD WALL research off its research list.
- **"Is an enemy near?" counted units in the fog** (about 46 functions: the Brood Mother getting up, the Rootmaw guard,
  the cavalry's hit and run, repairs, the Crown's micro, "a bigger army is near the hall spot"...). These were short
  ranges, mostly inside the side's own sight, so mostly small, but around cliffs, in the swamp's fog and at the edge of
  sight they knew what a player would not.
- **The enemy Brood Mother's position** was read where she really was, even walking in the fog.
- **In games of 3 or more players**, which enemy is nearest (its real centre) and smallest (its real supply).

How big: in the check below an enemy Town Hall (a DECOY) is put at 5:00 on a free hall spot on the computer's own half,
where nobody of its side can see it. The old computer's wave target and hunt target became that hall AT ONCE; with the
new rules neither did, until its units walked by and saw it (5:53). Ordering attacks on single units it could not see
was rare even before (2 of 106 new attack orders in the old computer's game, both its scout-hunters on a labourer that
had just stepped into the fog; 0 of 115 after).

## How vision works (what the audit measured against)

- `Game.vis[team]`: the cells each player sees NOW (units' and buildings' sight, high ground hides from low ground),
  updated four times a second in `Game._update_vis`; `_side_vis[side]` the same for a whole side (allies share).
- `Game.side_sees / is_visible_to / target_seen`: "does this side see that spot / entity now".
- Buildings stay KNOWN once seen: `Building.seen_mask` (a bit per player). It was only kept while watching computers or
  online; **since this job it is kept in every game with a computer**. A rooted Brood creature (a building on the
  ground) now gets the same bit while it stays rooted (uprooted, the bit goes).
- Memories the computers already kept: the scout's buildings (`AIScout._seen_b`), `AI._sighted` (seen now or in the
  last 20 s), `AITerritory`'s enemy structures seen, `AICwPush._mem`, `AISwarm._seen`, the Brood's `_foe_blds` /
  `_foe_nb_seen`.

## What changed

Three doors on `Game` every computer now reads the world through (`scripts/ai_fog.gd` explains them):

1. **`Game.ai_units(t)` / `Game.ai_units_near(t, p, r)`**: its own and allies' units always; other units only where its
   side sees them now (a rooted Brood creature once seen while it stays rooted). Cached for the frame.
2. **`Game.ai_buildings(t)`**: its own, its allies', neutral ones, and enemy buildings its side has SEEN (`seen_mask`);
   another side's planned sites never.
3. **Direct reads** replaced: `AIFog.foe_center` (the middle of the enemy buildings it knows, else the enemy's start),
   `AIFog.foe_size`, `AIFog.foe_queen` / `foe_queen_at` (the enemy Mother while seen, else where it last saw her
   (`Game.ai_queen_seen`), else her start), `Game.ai_saw_fighter` / `Game.ai_seen_t` (an enemy fighter seen in the last
   60 s means it still has an army: the hunt), SHIELD WALL known once a shielded Clock Soldier has been seen.

Every `game.units`, `game.units_near(` and `game.buildings` in the computers' files (`scripts/ai*.gd`, but not
`ai_territory.gd`, which keeps per-team points and already filters THEIRS by sight, nor `ai_story*.gd`, which only writes
the story lines) was rewritten to the doors: 83 `ai_units`, 226 `ai_units_near`, 109 `ai_buildings`. Own-side loops
are unchanged by it (own units and buildings always pass); enemy loops now see what the side sees.

**Switches** (match command line, like the other AI switches): **`aifog:off`** = the old all-seeing computers (the
first name, `fogfair:off`, still works); `fogunits:off` units only, `fogbuild:off` buildings only, `fogfoe:off` the direct
reads. **In a campaign mission the computers keep the old reads unless `aifog:mission` is given** (the missions were tuned
with them: Claude's choice 1).

**"The enemy has no army left"** (the hunt, the Clockwork's hunt) = no enemy fighter SEEN in the last minute **and** a hall
of theirs (or the Brood Mother) in sight at some moment of that minute (`Game.ai_home_seen`). Without the second half the
computer took "I haven't looked" for "they have nothing": in test_ai_optimal the Crown sent its three riders hunting at
3:27 against a Brood that had a Tyrant Sire at home, the raid went out 40 s late and its second hall missed 5:00.

**Finished on resuming (2026-12-08):** a last sweep found two enemy reads left: the Clockwork mirror's raze
(`ai_wr1000_clockwork_mirror.gd`, every enemy hall) now reads only halls it has seen; the rest (`ai_hunt.gd`,
`ai_clockwork.gd` hunt) were already behind `fogfoe` and only read the whole map with the switch off. After merging main again
the check caught one more: the Crown's riders (`ai_cav_micro.gd` `_assert` / `_release`) re-sent their old attack order
at prey that had gone into the fog (a Cuirassier at a labourer, 6:04); they now drop it and pick again from what they
see. To 10:00 after that: 211 new attack orders, 0 at an unseen enemy; test_cav_micro passes. Nothing in the table is
left marked cheating or unknown.

## The table

Kinds of reading (every site in `scripts/ai*.gd` that reads another side):

| kind | verdict | what |
|---|---|---|
| enemy units seen now, or `_sighted` (20 s) | fair | most threat counts, army reckoning, harass, scout-deny, gun hunt |
| enemy buildings in the scout's / territory's / Brood's memory | fair (remembered) | `_seen_b`, THEIRS, `_foe_blds` |
| start spots (`game.starts`, `start_mid`), the natural's spot (`game.expansions[o]`), hall spots, the ground, ramps | fair by design | the map is known to every player from the start; on 2-player maps both starts are known |
| the enemy's faction, who is still in the game, whether the Brood Mother lives | fair by design | shown in the lobby / the score; the Mother is the losing condition |
| `stats[foe]["value_killed"]` | fair | it is what WE lost |
| enemy buildings anywhere (wave and raid targets) | **CHEAT, big** (fixed) | 14 functions + `_enemy_base`, `_open_target`, the hunt |
| enemy units in the fog near a spot | **CHEAT, small** (fixed) | 46 functions |
| enemy units anywhere (counts) | **CHEAT** (fixed) | the hunt's "no army left", `_anti_armour` |
| enemy research | **CHEAT** (fixed) | SHIELD WALL |
| the enemy Mother's real position | **CHEAT** (fixed) | 7 places |
| nearest / smallest enemy by its real centre / supply | **CHEAT, small, 3+ players** (fixed) | `_foe`, the Brood's next goal |

The function-by-function list (the 118 functions a scan flagged as reading the enemy without a sight check; the ones
WITH a sight check were fair already) is at the end.

## Small leaks left on purpose

- A building or unit it REMEMBERS that dies out of its sight drops from its memory at once (it learns of the death). In a
  one on one an enemy building dies only to our own attack or to its owner pulling it down (spent Farms): very small.
- `AI._sighted` keeps a unit "seen" 20 s and the code then reads where it is NOW (it follows a unit for up to 20 s
  through the fog). Kept: changing it moves every threat count; proposal P2.
- A remembered building's current health is read (a player sees the picture as it last looked).
- The path finder (the engine, the same for every player) routes round enemy walls and gates nobody has seen.
- `seen_mask` marks a building seen when the cell at its middle is seen (a corner seen is not enough: stricter than a
  player).
- The spectator's director camera and the AI STORY lines are not decisions. The director already looks only at what the
  followed player sees (`spectator.gd` `sees()`, its fights and raiders; tools/test_spectator_camera.gd checks it); the
  rest of the camera's work is the separate job ai-camera, which starts after this branch merges.

## The check (tools/test_ai_fog.gd)

`godot --headless --fixed-fps 30 --path . --script res://tools/test_ai_fog.gd -- end:480 arm:fair` (or `arm:old`, `both`):
two Hard OPTIMAL computers; every look (8 frames) it notes every computer unit whose order changed:
1. a NEW order at an enemy unit its side did not see at that look or the one before, or at an enemy building its side
   has never seen = a FAIL;
2. THE DECOY: an enemy Town Hall is put on a free hall spot on the computer's own half, out of its sight; before any of
   its units has seen it, no unit (its scout aside) may be ordered at it or within 6 tiles of it.

Greenhold, Crown OPTIMAL v Crown OPTIMAL, seed 3, to 10:00, decoy at 5:00 on cell (36, 5):

| | new attack orders checked | at an unseen enemy | wave target = the unseen decoy | hunt target = the unseen decoy | sent at the decoy before seen | decoy first seen |
|---|---|---|---|---|---|---|
| old computers (`aifog:off`) | 106 | 2 (scout-deny on a labourer gone into the fog) | YES | YES | 0 (no wave was out yet) | 5:44 |
| fog rules (default) | 115 | 0 | no | no | 0 | 5:53 |

A longer run (7:00, no decoy) with the fog rules: 269 new attack orders, 0 at an unseen enemy. Rerun on the merged
branch (2026-12-08, to 7:00): 82 new attack orders, 0 at an unseen enemy, the decoy first seen at 5:45, ALL PASS.

### The other AI tests (tools/test_ai_*.gd, 27 of them, one at a time)

22 pass with the fog rules. The 5 that failed, run again with `aifog:off`:

| test | fog rules | old computers (`aifog:off`) | verdict |
|---|---|---|---|
| test_ai_rush_followup | FAIL (riders far from home, lone soldier) | FAIL (the same) | failed before: known |
| test_ai_wall_vs_rush | FAIL (Barracks 58 s, Mill 100 s) | FAIL (the same) | failed before: known |
| test_ai_harass | FAIL once ([raid] riders home from a Sire) | pass | flaky: passed on the rerun with fog on |
| test_ai_scout_threat | FAIL (a scout "finds the gate blocking it") | pass | TEST: it put the gate down and asked on the same frame, before the fog had looked; now it lets the fog update first (a scout 40 px from a gate sees it). Passes |
| test_ai_optimal | FAIL (second hall not by 5:00) | pass | REAL: the "no army left" rule above; fixed, passes (hall at 4:19, old 4:16) |

Also run: test_rules_fixes (the hunt's home): the same two `[anim]` failures both ways (art strips missing in this checkout). The test prints PASS lines
and ALL PASS (the engine aborts on exit after it, rc 134 as with the other tests; tools/study/run_ai_tests.sh counts
that as a pass). It runs one match a process (`arm:fair` default; `arm:old` shows the old map hack): two at once ran
out of memory on this machine.

## Do the results collapse? (tools/study/ai_fog_check.py)

8 Hard OPTIMAL v Hard OPTIMAL games to 12:00 (Crown v Brood, Crown v Clockwork, Clockwork v Brood, Brood mirror; Greenhold
and Dune Sea; sides swapped on the second map), each played twice on the same seed: the fog rules (`fair`) and the old
all-seeing computers (`aifog:off`, `old`). Branch at 3e6323867. `python3 tools/study/ai_fog_check.py run OUT --games 2
--jobs 1 --end 720 --pairs crbr,crcw,cwbr,brbr`, then `report OUT`.

**No game was decided by 12:00 in either arm, and nothing swung.** Income at 12:00 by faction, summed over its games:

| faction | fog rules | old | change |
|---|---|---|---|
| Crown (4 games) | 65,240 | 68,020 | -4% |
| Clockwork (4 games) | 80,340 | 79,902 | +0.5% |
| Brood (8 sides) | 126,148 | 124,861 | +1% |

One thing to watch: the Clockwork's army at 12:00 was smaller with the fog rules in all 4 of its games (mean 3,486 v
5,040), with the same income. 8 games cannot say whether that is real; a likely cause is that it no longer reacts to
enemies it cannot see, so it fights and rebuilds at other moments. Worth a look in the next win-rate study. The Crown v
Brood game on Dune Sea went worse for the Crown with the fog rules (7 buildings lost, 10,260 income v 14,820), the one on
Greenhold better (15,840 v 12,920): noise of one game each.

| game | arm | factions | winner | army 12:00 (p0/p1) | income 12:00 | halls 12:00 | buildings lost |
|---|---|---|---|---|---|---|---|
| brbr_dune_sea_1 | fair | brood v brood | none | 1925 / 1760 | 17613 / 19382 | 4 / 4 | 0 / 0 |
| brbr_dune_sea_1 | old | brood v brood | none | 1480 / 1325 | 16012 / 15364 | 3 / 4 | 0 / 0 |
| brbr_greenhold_0 | fair | brood v brood | none | 1095 / 1530 | 18757 / 16854 | 4 / 4 | 0 / 0 |
| brbr_greenhold_0 | old | brood v brood | none | 2025 / 1025 | 18973 / 16208 | 4 / 4 | 0 / 0 |
| crbr_dune_sea_1 | fair | brood v crown | none | 2155 / 1555 | 16464 / 10260 | 4 / 3 | 0 / 7 |
| crbr_dune_sea_1 | old | brood v crown | none | 1400 / 2265 | 15850 / 14820 | 3 / 4 | 0 / 0 |
| crbr_greenhold_0 | fair | crown v brood | none | 1910 / 865 | 15840 / 10005 | 4 / 3 | 0 / 0 |
| crbr_greenhold_0 | old | crown v brood | none | 1730 / 1655 | 12920 / 13752 | 4 / 4 | 8 / 0 |
| crcw_dune_sea_1 | fair | clockwork v crown | none | 3760 / 2410 | 21156 / 19760 | 4 / 5 | 2 / 4 |
| crcw_dune_sea_1 | old | clockwork v crown | none | 5920 / 2860 | 22215 / 19380 | 4 / 5 | 1 / 4 |
| crcw_greenhold_0 | fair | crown v clockwork | none | 2250 / 3295 | 19380 / 22182 | 5 / 4 | 2 / 0 |
| crcw_greenhold_0 | old | crown v clockwork | none | 2795 / 4340 | 20900 / 21002 | 6 / 4 | 1 / 0 |
| cwbr_dune_sea_1 | fair | brood v clockwork | none | 4645 / 4230 | 14627 / 18236 | 4 / 4 | 0 / 0 |
| cwbr_dune_sea_1 | old | brood v clockwork | none | 4390 / 5110 | 13659 / 18688 | 4 / 4 | 0 / 0 |
| cwbr_greenhold_0 | fair | clockwork v brood | none | 2660 / 2825 | 18766 / 12446 | 4 / 4 | 0 / 0 |
| cwbr_greenhold_0 | old | clockwork v brood | none | 4790 / 1785 | 17997 / 15043 | 4 / 4 | 0 / 0 |

| matchup | arm | games | decided | won (or led 1.5x at the end) by | mean income 12:00 (both) | mean army 12:00 (both) | buildings lost / game |
|---|---|---|---|---|---|---|---|
| brbr | fair | 2 | 0 | - | 18152 | 1578 | 0.0 |
| brbr | old | 2 | 0 | brood led 1 | 16639 | 1464 | 0.0 |
| crbr | fair | 2 | 0 | crown led 1 | 13142 | 1621 | 3.5 |
| crbr | old | 2 | 0 | crown led 1 | 14336 | 1762 | 4.0 |
| crcw | fair | 2 | 0 | clockwork led 1 | 20620 | 2929 | 4.0 |
| crcw | old | 2 | 0 | clockwork led 2 | 20874 | 3979 | 3.0 |
| cwbr | fair | 2 | 0 | - | 16019 | 3590 | 0.0 |
| cwbr | old | 2 | 0 | clockwork led 1 | 16347 | 4019 | 0.0 |

## Claude's choices for the owner

1. Campaign missions keep the old all-seeing computers (`aifog:mission` turns the fog rules on there): the missions'
   difficulty was tuned with them; turning it on everywhere means rerunning the campaign sims.
2. The computer still knows both start spots on every map (as a player does on a 2-player map). On a 4-player map a
   player must scout which start is whose; the computer does not. Proposal P1.
3. "The enemy has no army left" (the hunt) = no enemy fighter SEEN in the last 60 s AND their home looked at in that
   minute. Too short and it hunts while an army waits in the fog; too long and it waits.
4. The enemy Brood Mother: where she was last seen, else her start.
5. SHIELD WALL counts as known once a Clock Soldier carrying it has been seen in the last 2 minutes.
6. Rooted Brood creatures are remembered like buildings (they are buildings on the ground), walking ones are not.
7. With no enemy building known at all, a wave goes to the enemy's start (as before when it had none).
8. The test's decoy is placed by the test only; it is not something the game does.
9. "Their home" for the no-army rule = any Town Hall / Clocktower of theirs in sight, or the Brood Mother. Seeing only an
   outlying hall counts as having looked. A stricter rule (their MAIN in sight) would make the hunt start later.
10. The spectator camera is left to the ai-camera job (the coordinator, 2026-12-08); its director already uses only what
    the followed player sees.

## Proposals

- P1: on maps with more starts than players, let the computer scout which start is the enemy's.
- P2: `_sighted`'s 20 s memory should keep the LAST SEEN position, not follow the unit.
- P3: a ghost memory of enemy buildings that die out of sight (like the player's FogMemory pictures).

## Appendix: the functions flagged

| where (scripts/) | function | verdict |
|---|---|---|
| ai.gd:7798 | _enemy_base | CHEAT (big): every wave's target, the enemy's nearest Town Hall seen or not (fixed) |
| ai.gd:7848 | _open_target | CHEAT (big): the Clockwork's open target, any enemy building (fixed) |
| ai_hunt.gd:81 | _target | CHEAT (big, by its own comment): the hunt went to enemy buildings never seen (fixed) |
| ai.gd:3781 | _raid_line | CHEAT: enemy buildings never seen (fixed) |
| ai.gd:5435 | _anti_armour | CHEAT: enemy units anywhere (fixed) |
| ai.gd:5976 | _piece_to_break | CHEAT: enemy buildings never seen (fixed) |
| ai.gd:6374 | _siege_plan | CHEAT: enemy buildings never seen (fixed) |
| ai.gd:8334 | _drop_spot | CHEAT: enemy buildings never seen (fixed) |
| ai.gd:8795 | _loose_horses | CHEAT: enemy units anywhere (fixed) |
| ai_brood_v_cw.gd:53 | heavy_seen | CHEAT: read the enemy's research list for SHIELD WALL (fixed: a shielded Clock Soldier seen) |
| ai_clockwork.gd:710 | _cw_hunt | CHEAT: "the enemy has no army left" read off the whole map (fixed: none seen for 60 s) |
| ai_crown_mirror.gd:191 | bombard | CHEAT: enemy buildings never seen (fixed) |
| ai_crown_mirror.gd:498 | _only_walled_left | CHEAT: enemy buildings never seen (fixed) |
| ai_crown_mirror.gd:578 | _open_hall | CHEAT: enemy buildings never seen (fixed) |
| ai_crown_mirror.gd:602 | wave_target | CHEAT: enemy buildings never seen (fixed) |
| ai_crown_mirror.gd:87 | guns_at_hall | CHEAT: enemy buildings never seen (fixed) |
| ai_crown_siege.gd:100 / ai_crown_v_brood.gd:159 | (targets) | CHEAT: the Brood Mother's real position (fixed: where last seen) |
| ai_cw_builds_a.gd:516 | _contain_spot | CHEAT: every enemy hall (fixed) |
| ai_cw_push.gd:1250 | _commit_goal | CHEAT: the enemy Brood Mother where she is (fixed) |
| ai_cw_push.gd:1297 | _hunt_goal | CHEAT: enemy buildings never seen (fixed) |
| ai_cw_push.gd:1470 | _hunt_parties | CHEAT: enemy buildings never seen (fixed) |
| ai_dragoon_raid.gd:197 | _site_has_building | CHEAT: enemy buildings never seen (fixed) |
| ai_dragoon_raid.gd:643 | _stand | CHEAT: the enemy Brood Mother where she is (fixed) |
| ai_hunt.gd:32 | has_army | CHEAT: "the enemy has no army left" read off the whole map (fixed: none seen for 60 s) |
| ai_hunt.gd:81 | _target | CHEAT: enemy buildings never seen (fixed) |
| ai_wr1000_brood_mirror.gd:525 | field_goal | CHEAT: the enemy Brood Mother where she is (fixed) |
| ai.gd:1815 | _air | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:3571 | _raid | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:4011 | _repair_safe | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:4046 | _repair_keep | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:6276 | _siege_tick | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:7012 | _leapt_fight | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:7032 | _to_spot | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:7413 | _enemy_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:7777 | _foe | CHEAT (small, games of 3+ players): the nearest enemy by its real centre (fixed) |
| ai.gd:7932 | _abilities | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8072 | _spells | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8176 | _skywings | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8202 | _braces | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8371 | _micro | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8492 | _pendulum_aim | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:8689 | _in_fight | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_micro.gd:239 | _kite | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:1428 | _nb_mother_moves | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:1498 | _nb_mother_up | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:2900 | _armed_foe_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:3364 | _nb_threat | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:3372 | _nb_threat_big | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:3383 | _nb_sires_needed | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:3468 | _nb_next_goal | CHEAT (small, 3+ players): which enemy is smallest by real supply (fixed) |
| ai_brood_new.gd:4716 | _nb_maw_guard | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:4795 | _maw_foes | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_brood_new.gd:832 | _riders_only_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cav_micro.gd:368 | _guns | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cav_micro.gd:381 | _melee_chases | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cav_micro.gd:401 | _melee_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cav_micro.gd:532 | _foe_middle | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cav_micro.gd:544 | _away | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown.gd:4182 | _cc_keep_wave | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_ammo.gd:164 | _foe_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_balloon.gd:1071 | _defend | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_hold.gd:505 | _claw_on | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_hold.gd:517 | _hopeless | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_micro.gd:254 | _foes_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_screen.gd:537 | _guards | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_crown_screen.gd:559 | _prey | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cw_brood.gd:263 | amove_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cw_builds_c.gd:224 | _armed_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_cw_push.gd:1338 | _break_fixers | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_dragoon_raid.gd:374 | _away | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_harass_crown.gd:166 | small_raid | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_round5.gd:492 | tick | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_transition.gd:124 | _armed_near | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai_units.gd:199 | _foe_in_reach | CHEAT (small): enemy units in the fog near a spot (fixed) |
| ai.gd:3033 | _last_resort_spot | by design: start and natural spots; seen halls only |
| ai_brood_new.gd:1123 | _find_foe_foot | by design: start spots |
| ai_brood_new.gd:1377 | _nb_front_spot | by design: start spots |
| ai_brood_new.gd:3405 | _nb_stage_raw | by design: start spots |
| ai_brood_new.gd:3437 | _nb_wave_goal | by design: start spots |
| ai_brood_v_cw.gd:306 | raid_goal | by design: start spots |
| ai_crown_balloon.gd:1207 | _watch | by design: start spots |
| ai_crown_balloon.gd:337 | _targets | by design: start spots |
| ai_cw_army.gd:351 | _gather_point | by design: start spots |
| ai_cw_builds_a.gd:725 | _turret_target | by design: start spots |
| ai_cw_builds_a.gd:96 | _foe_hall | by design: start spots |
| ai_cw_builds_c.gd:266 | _foe_hall | by design: start spots |
| ai_cw_push.gd:1204 | _main_goal | by design: start spots |
| ai_dragoon_raid.gd:208 | pick_site | by design: start spots |
| ai_dragoon_raid.gd:401 | _waypoint | by design: start spots |
| ai_expand_wall.gd:1025 | _is_foe_home | by design: start spots |
| ai_expand_wall.gd:1041 | plan_for | by design: start spots and the ground |
| ai_expand_wall.gd:643 | _foe_reach_walk | by design: start spots and the ground (gates: see small leaks) |
| ai_optimal.gd:435 | lean_now | by design: the enemy's faction |
| ai_springer_raid.gd:128 | _foe_hall | by design: start spots |
| ai_round5.gd:290 | hold_behind_wall | fair: AI._assess counts only units seen |
| ai.gd:2026 | _unpark | own side only (no enemy read) |
| ai.gd:2463 | _tend_sites | own side only (no enemy read) |
| ai.gd:2784 | _hall_first | own side only (no enemy read) |
| ai_brood_new.gd:1310 | _nb_safe_for_grubs | own side only (no enemy read) |
| ai_brood_new.gd:1861 | _maw_need_room | own side only (no enemy read) |
| ai_brood_new.gd:1942 | _nb_fresh_turtle_spot | own side only (no enemy read) |
| ai_brood_new.gd:2046 | _far_turtle_coming | own side only (no enemy read) |
| ai_brood_new.gd:4813 | idle_worker_job | own side only (no enemy read) |
| ai_crown_ammo.gd:137 | _point_for | own side only (no enemy read) |
| ai_crown_layout.gd:71 | _plan | own side only (no enemy read) |
| ai_crown_line.gd:816 | _deploy | own side only (no enemy read) |
| ai_crown_micro.gd:325 | _friends_in_cone | own side only (no enemy read) |
| ai_crown_mill_crew.gd:87 | _missing | own side only (no enemy read) |
| ai_crown_stack.gd:197 | tick | own side only (no enemy read) |
| ai_crown_stack.gd:329 | _note_sites | own side only (no enemy read) |
| ai_crown_wave_guns.gd:168 | _send_back | own side only (no enemy read) |
| ai_cw_army.gd:427 | _gather_home | own side only (no enemy read) |
| ai_cw_macro.gd:50 | posts | own side only (no enemy read) |
| ai_cw_macro.gd:64 | empty_posts | own side only (no enemy read) |
| ai_expand_wall.gd:1437 | _gate_cells | own side only (no enemy read) |
| ai_harass_crown.gd:269 | _work_post | own side only (no enemy read) |
| ai_harass_crown.gd:363 | _safe_post | own side only (no enemy read) |
| ai_round5.gd:363 | _anchor | own side only (no enemy read) |
