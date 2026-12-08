# The commander's eye: the locked spectator camera (job ai-camera, 2026-12-08)

The owner's report (Hard Brood v Hard Clockwork, on his phone): locked on the Brood, the camera stayed on a Pendulum
hitting a building while the Brood's own base was under attack. He wants the locked camera to look where that side's
commander would look: trouble at home first, then its army's fights, then its own decisions (a wave leaving, a new
base going down), and calm-time looks round its bases. Never anything that side can't see.

Code: `scripts/spectator.gd` (the director section). Test: `tools/test_spectator_camera.gd`. Measuring tool:
`tools/ai_camera_watch.gd`.

## Why it stuck (the cause)

Three faults in the old director, each enough on its own:

1. **A fight being watched was kept for as long as it went on.** The first thing the old `_candidate` did when on a
   fight was look for that same fight again; while it found it, nothing else was even considered. A long fight far
   away (the Brood army trading with a Pendulum at a Clockwork building) held the camera for minutes.
2. **Home came last.** Even with no fight on screen, the order was: the biggest fight, then the army on the attack, and
   only then raiders at home. A raid on its workers could never win against its army fighting elsewhere, however small
   that fight was.
3. **The Brood had no home.** "Raiders at home" looked round the side's BUILDINGS only. The Brood has none (its Mother,
   Rootmaws and Mound Turtles are rooted creatures), so for the Brood the check never fired at all: the very case the
   owner saw.

Measured with the new test on the old code: army fighting in the middle of the map, five Clock Soldiers walk in on
the Brood Mother; the old camera never went home in the 4 s the test waits (it stayed on the fight). The new one is
there in 0.73 s.

## The design

Every half second (THINK 0.5, was 1.0) the director lists the SHOTS the followed side offers now, each with a score
(its priority, plus a little for how much is at stake), and decides whether to change:

| shot | priority | min hold | max hold | what it is |
|---|---|---|---|---|
| home | 100 | 2 s | 30 s | enemies it sees at its home, or its own things at home being hit |
| fight | 70 | 3 s | 25 s | its fights away from home |
| wave | 58 | 4 s | 10 s | its computer's attack wave just set out (the first 10 s) |
| attack | 50 | 3 s | 12 s | its army out on the attack (a little ahead, toward the target, if it sees there) |
| expand | 46 | 4 s | 8 s | a new home point far from the others (a hall placed, a turtle rooted on new ground) |
| build | 30 | 3 s | 6 s | a building it just placed |
| army | 20 | 4 s | 9 s | its army, calm |
| tour | 12 | 4 s | 7 s | calm: a look round its bases in turn (the main first) |

Rules:
- **Home cuts in at once**, whatever is on screen (no hold). Only after home's own 30 s may it give way, and only to the
  army in action (fight, wave, attack); home comes back once that shot has had its minimum hold.
- Otherwise a shot is kept for its minimum hold; after that a shot worth 15 more than it may take over; after its
  maximum hold it gives way to the best OTHER shot (so a calm camera goes army, tour, army, tour; a long home siege
  lets you glance at the army's fight and come back).
- A shot that ends by itself (its fight is over: 3 s quiet) gives way after half its minimum hold.
- "Home" is the same picture of home the computers use (`AITerritory` home points: buildings and sites, rooted
  creatures, the Mother), so the Brood has a home now. Trouble at home = an enemy soldier the side SEES within 330 px
  of a home point, or its own things there hit in the last 3 s (an enemy worker counts only while something of ours is
  being hit: a lone scout walking past is not an attack).
- Its own computer's states are read where they help: `AI._attacking` (the wave sets out: "wave", then "attack") and
  `AI._wave_target` (the look ahead). Without a computer (a replay of a person, an online spectator watching a person)
  the director still has home, fights, new bases, buildings, army and the tour.
- **Never what the side can't see**: fights count only enemies it sees; raiders at home are ones it sees; the look
  ahead goes only onto ground it sees; its own things are always seen.
- Moves: unchanged (eases at up to about a screen a second, a quick fade instead of a whip when the jump is longer than
  1.5 screens).
- Holds count the screen's seconds (the locked time), not the match's.
- `Spectator.stats` keeps seconds per shot kind; `history` entries are now `[clock, kind, point, camera, seconds locked]`
  and start again when a new player is followed.

Free camera, free vision, the VIEW list, the keys, replays and online spectating are unchanged (the director only runs
while locked).

## Numbers

### The test (`tools/test_spectator_camera.gd`, new part "home first")
Locked on the Brood (Hard v Hard Clockwork, Twin Crowns): its Raptors fight Clock Soldiers halfway between the bases
for 8 s (the camera is on that fight), then five Clock Soldiers walk in on the Mother:
- new director: home in **0.73 s**; old director: never (in the 4 s window).
- no fight shot on an unseen point; no shot ended before its minimum hold except by home cutting in.
All the old checks still pass (four views, keys, locked camera refuses drags, the blinded side's director ignores an
enemy it can't see).

### Six Hard OPTIMAL games, 12 minutes each, camera locked on player 1 with its own vision
Maps Twin Crowns (seeds 11, 13, 15) and Greenhold (seeds 12, 14, 16); `tools/ai_camera_watch.gd`, a look a second.

| followed | home | fights | decisions (wave, attack, new base, building) | calm (army, tour) | attacks on home reached | delays (s) | shots | short shots | unseen s |
|---|---|---|---|---|---|---|---|---|---|
| brood (v clockwork) | 0% | 19% | 8% | 72% | 0 / 0 | - | 84 (8.6 s avg) | 1 | 8 |
| brood (v crown) | 15% | 8% | 4% | 73% | 13 / 13 | 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2 | 101 (7.1 s avg) | 11 | 2 |
| clockwork (v crown) | 2% | 26% | 28% | 44% | 1 / 1 | 0 | 88 (8.2 s avg) | 4 | 23 |
| clockwork (v brood) | 6% | 35% | 19% | 41% | 2 / 2 | 0, 0 | 76 (9.5 s avg) | 7 | 4 |
| crown (v brood) | 13% | 17% | 12% | 58% | 2 / 2 | 0, 0 | 79 (9.1 s avg) | 2 | 15 |
| crown (v clockwork) | 12% | 22% | 19% | 48% | 4 / 4 | 0, 0, 0, 1 | 95 (7.6 s avg) | 4 | 17 |
| **all six** | 8% | 21% | 15% | 56% | 22 / 22 | median 0.0, max 2 | 523 | 29 | 69 of 4313 s |

Every attack on the followed side's home (22) was on screen within 2 s, most by the next look. In the first run of
these games (before home was allowed to leave only for the army in action) one attack waited 8 s: home had given way
to a calm army shot after its 30 s and could not cut back in for 8 s; that is fixed (now the max-hold exit from home
goes only to a fight, a wave or an attack, and home cuts back in once that shot has had its minimum hold).
A shot lasts about 8 s on average (521-523 shots in 72 minutes); the calm share is high because 12 minutes of Hard v
Hard has long quiet stretches (the opening, between waves).


How to read it: "home / fight / ..." is the share of seconds on each shot. "Attacks on home" is measured by the tool on
its own each second (an enemy soldier the side sees near its home while something of the side's there was hit);
"reached" = the camera there (within 500 px) on a home shot; delays are in whole seconds of looks (0 = by the next look).
"Short shots" = shots that ended before their minimum hold, not for home (shots whose fight ended count here).
"Unseen" = seconds the camera's point stood on a cell the side didn't see (the middle of a fight between seen units can
fall on an unseen cell; nothing unseen was the target).

## Claude's choices (for the owner to confirm)

1. **Priorities and holds** as in the table: home 100 > fight 70 > wave 58 > attack 50 > new base 46 > building 30 >
   army 20 > tour 12; home cuts in at once; 15 points to take over early.
2. **Home's maximum 30 s**: in a long siege of its base the camera may glance at its army in action (a fight, a wave,
   an attack; never a calm shot) for that shot's minimum hold, then home cuts back in. The alternative is to stay home
   as long as home is attacked.
3. **A lone enemy worker at home is no attack** unless something of ours there is being hit (a scout passing does not
   pull the camera home; the computers' scout hunters still show when they fight it, as a home shot).
4. **Its own things being hit count even when the attacker is unseen** (a gun shelling a building from the fog): the
   commander looks at his building; the attacker stays hidden in their vision.
5. **The calm tour** visits the side's bases (home points grouped within 12 tiles), the main first, alternating with
   its army.
6. **THINK 0.5 s** (was 1.0) so a home threat is seen within half a second; the cost is a look round the side's home
   points (a units-near query per base cluster) twice a second.
7. **The wave shot** (the first 10 s after its computer's wave sets out) outranks the "attack" shot so the departure is
   shown; it is the computer's own decision, so a person followed in a replay has no wave shot.

## Left for later

- An army that splits (two groups more than 450 px apart) can make the "army" shot jump between them; following the
  bigger group by identity would steady it.
- The tour and the army alternate on fixed holds; a smarter calm camera could prefer bases with something going on
  (workers building, a new Rootmaw).

## After the merge with main (0.38.415 + perf-late)

The test's "never a fight shot on an unseen point" failed one frame a run. Cause: the test looked right after
`SceneTree.process_frame`, which fires BEFORE the nodes' `_process` but AFTER the game's physics tick has worked the
fog out again; so it compared this frame's fog with the director's point from the frame before (perf-late's timing
made that one stale frame land on a fog change). The camera itself never showed anything unseen. Fixed both sides:
- the test now looks from a probe node that runs after every other node (`Probe`, process_priority 100000);
- the director: a fight's point that falls on an unseen cell moves to the nearest point of that fight the side sees
  (`_seen_point`); a fight with no such point is no shot; a fight kept through a lull only while its point is seen;
  and when the fog closes over the fight/wave/attack point between looks it looks again at once.
