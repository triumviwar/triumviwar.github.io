# Campaign pilot fixes (job pilot-fixes, Dec 2026)

The campaign WATCH feature (docs/campaign_watch.md) lets the computer play a mission with the mission's own pilot
(scripts/campaign/pilots/<mission>.gd). After campaign-watch, 18 of 22 missions won when watched from an EMPTY campaign
at NORMAL; four did not: p01_leaf, d09_crossroads, b01_specimen and d11_siege. This job made the pilots (the computer
player) better. No mission data was changed.

All counts below are `tools/test_campaign_watch.gd -- full only=<id> runs=5 seed=<s>` runs: WATCHED, from an empty
campaign, NORMAL, each run with its own match seed.

## The watch test got three switches

- `runs=<n>` watches each mission n times; `seed=<s>` gives run i the match seed s+i (the cfg's `seed` and the global
  random seed). Without `seed` the seeds stay random. The result line now says `seed=` and `won=`.
- `trace=<tag>`: every 15 s the tag's health and your side's unit count, and every hit on it with the enemy kinds within
  8 tiles. This is how the d09 and d11 faults were found.
- A lost run's NOTE line prints the mission's objectives, so you see which one failed.
- The KNOWN list (missions not expected to win) is empty now.

Note: the same seed does NOT give the same run twice (the engine isn't fully repeatable inside a test that ran other
matches first), so the counts are samples, not replays.

## p01_leaf (the Prologue): never finished

**What was wrong.** Its pilot came from the old m1 sim, which only played the night (the sim stopped at 8:10). After
dawn it kept looking for rebels on the plantation and did nothing else, so the mission never ended.
In a second look the NIGHT was not safe either: 2 of 5 runs lost at 8:00 with only two barns standing.

**What changed** (scripts/campaign/pilots/p01_leaf.gd).
- The night: a torch-bearer is scored by how near HE is to a barn, so the one about to set one alight dies first; with
  no rebels on the grounds the muskets stand in two halves by the north and the south barns; the two Field Cannons set
  up on the lawn (canister on whatever comes close, round shot further out); the plantation's labourers mend the barns
  and the manor between the waves.
- The day (new): the army marches the road as one body in short legs (stragglers catch up), fights what it meets,
  clears camp 1 then camp 2, forms a line on the west half of the ground before the fort's gate (out of reach of the
  fort's muskets), the guns set up behind it on canister once the gate is reached, and breaks the charge.
- The families choice is the default (MARCH ON), as every watched choice is.

**Counts.** Before: 0 of 5 (never over). Day only: 3 of 5 (the 2 losses were the night). Day + night: 5 of 5
(wins 9:53 to 10:34).

## d09_crossroads (Between Two Fires): lost at ~1:57, every time

**What was wrong.** A real cause outside the pilot: since clockwork-rework (0.38.4xx) the Ticking Owl is a BOMBER that
drops its weight on the nearest building. The mission's two owls are told to hunt the powder wagons; the wagons go into
the fort with the army, and the owls then bomb the fort's MAGAZINE (600 hp, ~95 a bomb). Six bombs and the mission is
lost, in the first two minutes. The pilot never shot at them (it only took targets near each man when idle). The old
sim lost the same way on main.

**What changed.** A shared helper `CampaignPilot.shoot_owls(g, team, men, reach, per)` (scripts/campaign/campaign_pilot.gd):
every musket, Dragoon, Officer and gun within `reach` tiles of an enemy owl shoots it (up to `per` on each owl; guns on
canister, which hits flyers) before anything else. d09's pilot calls it every look.

**Counts.** Before: 0 of 3 (all lost at 1:53-1:57). After: 3 of 3 (seeds 101-103, wins 4:54-5:06), 1 of 1 in the final
full run, and its own sim (`active`) won too: 4 of 4 watched.

## b01_specimen (Specimen One, played as the Brood): lost most runs

**What was wrong.** Two faults, both in the pilot:
1. The rival's den raid (hunters_0) comes at the Old Mother the moment the Sire leaves the den. The whole pack went out
   with the Sire, so the raid chewed her (2,400 hp) slowly to death while the pack was at the station.
2. The pen's gate is one tile on the pen's WEST side. Sent straight at it from the Sire's nest, the pack crowded the
   pen's far side; in some runs it never scratched the gate for fifteen minutes.

**What changed** (scripts/campaign/pilots/b01_specimen.gd).
- THE DEN GUARD: when the pack sets off, the six Raptors nearest the Old Mother stay with her (the pack still needs its
  24 to go: it waits for 30); they fight anything hostile within 14 tiles of her, else stand by her.
- THE GATE: the pack gathers three tiles west of the gate first, then the ones within 4 tiles bite it.

**Counts.** Before: its own sim lost 2 runs in 3; the watched run lost twice. After: 5 of 5 (wins 8:00 to 8:52).

## d11_siege (The Siege of Concórdia): lost from an empty campaign

From an empty campaign the mission is the GROWN version (d09's `first` is unset, so the default). FRESH is reached only
with d09 `first` = clockwork; it was checked by setting just that flag.

**What was wrong.** Again mostly the newer Clockwork units, not the flags:
1. The first sortie has SIX bomber owls, which bomb any three men within 46 px of one another; the pilot's posts packed
   the men a tile apart.
2. In Part 2 the army was split two thirds / a sixth / a sixth between the three batteries; the small parties were run
   over and the west one bombed: the army fell from ~37 to ~15 before the great sortie.
3. In Part 3 two Pendulums (building bonus 1.6 since 0.38.419) and the sortie chewed the siege park's magazine, which the
   diggers' mine (an unavoidable ~220) had already hurt.
4. The pilot's attack orders made the MORTARS fire at sortie men standing at the magazine: their shells (~220 on a
   building) finished it in some runs.

**What changed** (scripts/campaign/pilots/d11_siege.gd).
- The owls first (`shoot_owls`) and the diggers shot on their way to the park.
- Every post is a grid two tiles apart (`_spread`).
- GROWN Part 2: ONE BODY at one battery: the west one, or the one with clearly more of the city's men at it (3 more);
  one target at a time (the enemy nearest the body's middle), a cannon on a Pendulum first.
- GROWN Part 3 (`_hold_park`): the pioneers MEND the magazine (the diggers' mine, the Pendulums); muskets and riders
  shoot the Pendulum nearest the park while one is within 15 tiles (then the Serpent); the guns stand in the camp and
  never take a target within 6 tiles of the park (a cannon may still take a Pendulum: its ball flies on through); the
  men otherwise as before (a third by the park, the rest east of the camp's middle). One tight body by the park was
  tried and was WORSE (1 of 5): the Pendulums' sweep and the owls' bombs fall on groups.

**Counts (GROWN, from empty).** Before: 3 of 5, then 3 of 5 again. Step by step: owls first 3/5, one body by the park 1/5
(dropped), Pendulums first + guns kept off the park 3/5, + pioneers mend 4/5 then 2/5, + grid spacing 2/5, + one body in
Part 2 3/5, + one target 4/5, then 4/5 on new seeds: **8 of 10 with the final pilot**. FRESH (d09 `first` = clockwork
only): 3 of 3 before the Part 2 change and 3 of 3 after it (wins 4:25-4:28).

## d07_spring (reran, as asked)

5 watched runs on seeds 411-415: 4 of 5 (the loss: the quarter's objective failed at 6:00). Not changed: it already
wins 4 in 5 and the loss is a different part of the mission; worth a look another time.

## Final runs

Every mission WATCHED once more from an empty campaign at NORMAL, all in one run
(`test_campaign_watch.gd -- full seed=901`): **22 of 22 won**, the test PASSED (nothing recorded in any run).

| mission | result | | mission | result |
|---|---|---|---|---|
| p01_leaf | won 9:41 | | d02_exodus | won 4:36 |
| a01_presses | won 6:06 | | d03_fazenda | won 6:48 |
| a02_furth | won 10:01 | | d04_concordia | won 9:43 |
| a03_plateau | won 5:45 | | d05_aldeia | won 5:05 |
| a04_visit | won 5:57 | | d06_queen | won 5:41 |
| a05_specimens | won 5:43 | | d07_spring | won 6:32 |
| a06_barricades | won 5:48 | | d08_rivers | won 7:39 |
| a07_council | won 12:48 | | d09_crossroads | won 4:48 |
| b01_specimen | won 8:26 | | d10_jungle | won 5:58 |
| c01_thirteenth | won 17:02 | | d11_siege | won 6:04 |
| d01_minas | won 9:47 | | e01_brazil | won 5:44 |

The four missions of this job, all watched runs with the final pilots:

| mission | before | after |
|---|---|---|
| p01_leaf | 0 of 5 (never over) | 5 of 5, + 1 in the full run |
| d09_crossroads | 0 of 3 (lost ~1:57) | 3 of 3, + 1 in the full run |
| b01_specimen | lost 2 of 3 (sim), 2 of 2 (watched) | 5 of 5, + 1 in the full run |
| d11_siege (GROWN, from empty) | 6 of 10 | 8 of 10, + 1 in the full run |
| d11_siege (FRESH) | not measured | 3 of 3 |

The missions' own tests and sims after the changes: test_campaign_b01, _d09, _d11 pass; test_campaign_m1 fails only its
two voice-recording checks (known, not this job: docs/campaign_watch.md). Sims (`active`): m1 holds the night (4 barns
at 8:10, where the sim stops), b01 won 7:59, d09 won 6:57, d11 won 3 of 4 (the loss at 4:08, GROWN).

## Claude's choices (for the owner)

1. **Pilots, not missions.** Three of the four faults came from game changes made after the missions were built (the
   Ticking Owl as a bomber, the Pendulum's building bonus). A person can beat them the same way the pilots now do, so I
   changed nothing in the missions. But a player who doesn't know the owls now bomb buildings loses d09 in two minutes
   with no warning: the owls' objective line still says "before they reach the powder wagons". Worth a line in the
   mission ("they bomb the fort") or a tougher magazine, your call.
2. **The den guard in b01 is six Raptors**, and the pack waits for 30 instead of 24 before it sets off. The raid is five Raptors and a Spitter;
   other sizes were not measured.
3. **p01's day line forms out of reach of the fort**, then waits for Fairleigh's word: the charge comes to it. The pilot
   never storms the fort.
4. **d11: the pioneers mend the magazine in the great sortie.** It is the biggest single help; a player could do the
   same, nothing in the mission forbids it.
5. **`shoot_owls` lives in CampaignPilot** so any pilot can call it; only d09 and d11 do. Other missions with owls (d07,
   d10, e01...) already win and were left alone.
6. **The watch test's KNOWN list is empty**: a loss of p01, d09 or b01 is now reported like any other (`strict` fails it).
