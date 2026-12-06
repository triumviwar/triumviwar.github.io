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

How big: in a test with a DECOY enemy Town Hall put out of sight on the computer's own half, the old computers sent
**DECOY_OLD** units at it before anyone had seen it; with the new rules none. (Numbers below.)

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

**Switches** (match command line, like the other AI switches): **`fogfair:off`** = the old all-seeing computers;
`fogunits:off` units only, `fogbuild:off` buildings only, `fogfoe:off` the direct reads. **In a campaign mission the
computers keep the old reads unless `fogfair:mission` is given** (the missions were tuned with them: Claude's choice 1).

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
- The spectator's director camera and the AI STORY lines are not decisions (the camera is another job).

## The check (tools/test_ai_fog.gd)

`godot --headless --fixed-fps 30 --path . --script res://tools/test_ai_fog.gd -- end:480 arm:fair` (or `arm:old`, `both`):
two Hard OPTIMAL computers; every look (8 frames) it notes every computer unit whose order changed:
1. a NEW order at an enemy unit its side did not see at that look or the one before, or at an enemy building its side
   has never seen = a FAIL;
2. THE DECOY: an enemy Town Hall is put on a free hall spot on the computer's own half, out of its sight; before any of
   its units has seen it, no unit (its scout aside) may be ordered at it or within 6 tiles of it.

RESULTS_TEST

## Do the results collapse? (tools/study/ai_fog_check.py)

RESULTS_STUDY

## Claude's choices for the owner

1. Campaign missions keep the old all-seeing computers (`fogfair:mission` turns the fog rules on there): the missions'
   difficulty was tuned with them; turning it on everywhere means rerunning the campaign sims.
2. The computer still knows both start spots on every map (as a player does on a 2-player map). On a 4-player map a
   player must scout which start is whose; the computer does not. Proposal P1.
3. "The enemy has no army left" (the hunt) = no enemy fighter SEEN in the last 60 s. Too short and it hunts while an
   army waits in the fog; too long and it waits.
4. The enemy Brood Mother: where she was last seen, else her start.
5. SHIELD WALL counts as known once a Clock Soldier carrying it has been seen in the last 2 minutes.
6. Rooted Brood creatures are remembered like buildings (they are buildings on the ground), walking ones are not.
7. With no enemy building known at all, a wave goes to the enemy's start (as before when it had none).
8. The test's decoy is placed by the test only; it is not something the game does.

## Proposals

- P1: on maps with more starts than players, let the computer scout which start is the enemy's.
- P2: `_sighted`'s 20 s memory should keep the LAST SEEN position, not follow the unit.
- P3: a ghost memory of enemy buildings that die out of sight (like the player's FogMemory pictures).

## Appendix: the functions flagged

APPENDIX
