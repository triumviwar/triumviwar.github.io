# Brood punish (job brood-punish)

The owner watched a Hard v Hard tournament game, 2026-12-03 00:38 (0.38.335, Brood P1 v Clockwork P2 on Hollowfen; replay
and pictures in `docs/shots/owner_2026_12_03/`). Two faults of the BROOD computer:

- **A. ~5:50, two Clock Soldiers left alone.** They had chased a grub across the map and stood about the Brood's ground
  below its main (picture 2). The Brood's army was 1,665 against the Clockwork's 635. "Brood should have destroyed these 2
  clock soldiers very easily and didn't."
- **B. ~6:30, an air scout left alone.** A Clockwork Swift flew round the Brood Mother; her Venom Sire stood rooted
  beside her (picture 3). "Could have uprooted the spitter sire to kill the air scout, scouting went unpunished."

## What the replay shows

`tools/replay_brood_punish.gd` plays the owner's replay headless and prints, every 5 s, the enemy fighters within 50 tiles
of the Brood Mother: how far from her, how far from the nearest rooted Brood creature, whether the Brood saw them.

| clock | the two Clock Soldiers | the Swift |
|---|---|---|
| 5:20 | 42-44 tiles from the Mother, 23-24 from a rooted creature, seen | |
| 5:30 | 25 tiles from her, **5 tiles from a Mound Turtle**, seen | |
| 5:35-5:45 | 30-42 tiles out, **out of sight** | |
| 5:50 | 25 tiles from her, 4-5 from the turtle, seen | |
| 5:55-6:05 | 35-44 tiles out, out of sight | |
| 6:10-6:15 | 25-28 tiles out, by the turtle, seen | 25 tiles out |
| 6:20-6:30 | gone | **4-9 tiles from the Mother**, seen; the Venom Sire rooted 150-300 px from it |

The Brood had 14 Raptors and its first Spitters at home, the Tyrant Sire and the Venom Sire rooted by the Mother.

## Why nothing went

**A.** The Brood's defence (`AIBroodNew._nb_defend`) answers only enemies AT HOME: within 26 tiles of the Mother or 9 of a
rooted creature, and seen. The two soldiers walked in and out of that ring (and in and out of the Brood's sight) every few
seconds, chasing its grub. Each time they stepped in, a squad was named; each time they stepped out of sight, the group was
empty and the squad stood down (`_nb_stand_down`) and walked back to the rally before its Raptors got there. Nobody
remembered them. `AIScoutDeny` leaves armed groups to the defence on purpose: two Clock Soldiers are no scout (speed 68,
and each has an armed friend beside it).

**B.** Three things in `AIScoutDeny` (the scout rule, docs/scout_deny.md):
1. The Swift IS a scout by its rule (quick, flying, worth 75), but at 6:15 the two Clock Soldiers stood inside the Brood's
   base and `_raid_on()` holds every ARMED scout back while other enemy fighters are about ("the first Raptors of a wave
   are the wave's"). A lone flyer over the Mother is not part of two soldiers' walk by the turtle.
2. When it was let through, nothing fit to hunt it: Raptors and Spitters can't hit flyers, the Brood had no Hatchlings
   yet, and the FATHERS were never hunters (`is_free` leaves them out: they lay the eggs). The match log's scout-deny
   counter shows it: "none fit" six times in the branch below, nothing sent.
3. The Brood's defence counts flyers only once it has Hatchlings (`_nb_home_foes`), so it ignored the Swift too.

## What changed (AI play only, no number of the game changed)

### A. `bpunish`: a small group on its ground is hunted down (`scripts/ai_brood_punish.gd`, `AIBroodPunish`)

Normal and up, skirmish only (not in campaign missions, not the benchmark player). Switch **`bpunish:off`**.

1. **Its ground** is wider than its home: within GROUND_R 40 tiles of the Mother or SITE_R 16 of a rooted creature
   (a Rootmaw, a Mound Turtle, a father). An enemy group there is looked at only when one of its creatures sees it.
2. **A small, loose group**: the fighters seen within 8 tiles of each other (flyers and workers left out), at most 6 of
   them, worth at most 400 and at most half of the Brood's free army, with no other enemy fighter seen within 18 tiles
   (a walker, not the van of a push). Not while the defence fights at home, not while its ALARM is on (an enemy army on
   the move), not for 60 s after a hunt ran into an army. Riders are left to the Brood's own anti-rider doctrine (no
   chase, `_nb_defend_riders`), as before, and so is a group mostly of quick units (speed 88+: Raptors): not caught.
3. **A hunting squad, not the army**: the nearest free warriors (not on a wave, in the defence, the scout, held,
   moulting, cocooned, rooted or a father; 50+ quick; able to hit the group) until it beats the group clearly on paper
   (`_fight_wins` losing at most 35% of its health), is worth 1.25 times it, and is at least 4 creatures; never more than
   8 creatures or three quarters of the free army (if that is not enough, it is the defence's or the army's job).
4. **It keeps after it**: the squad goes at the nearest one it sees; a group out of sight is followed to where it was last
   seen for 8 s (the fault: the old defence gave up the moment it lost sight); enemies seen near the group join the hunt.
   If the group grows past what the squad beats, the nearest free warriors join it (within the caps); past that, or 14
   tiles past its ground, after 45 s, or when the defence at home needs them, it gives up; a group that got away is left
   alone 15 s.
5. **Then it goes home**: to the rally, and the army's own code takes the creatures again. The defence leaves a hunted
   group to the squad (no double answer). One hunt at a time.
6. **It tells the story**: "hunts the Clockwork's 2 Clock Soldier on its ground with 7 Raptors (worth 175 against 140)",
   "its hunters killed the group on its ground at 5:44", "calls its hunters back (out of sight)".

### B. `bpair`: an air scout over the Brood gets up an anti-air father (`scripts/ai_scout_deny.gd`)

Switch **`bpair:off`** (`bp:off` turns both A and B off).

1. A lone AIR scout is no longer held back by enemy ground fighters elsewhere in the base (`_raid_on` only for ground
   scouts); it still must have no armed friend within 16 tiles.
2. When no free creature can hit it, the Brood gets up an anti-air FATHER (the Venom Sire, or the Storm Sire) whose range
   + 8 tiles reaches the scout: not on a wave, in the defence, cocooned, researching or already getting up or down. He
   uproots (2.5 s), shoots it while it is in the base (never past it: the workers' leash, 0 tiles; FATHER_T 25 s at most),
   then is let go and `_nb_one_father` roots him on his nest again. While he hunts the Brood's father code leaves him be.
3. The counter `fathers_sent` is in result.json's scouting "deny" and the match log says "sends 1 Venom Sire after the
   Clockwork's scouting Swift".

## Tests

`tools/test_brood_punish.gd` (all pass):
- **group**: two Clock Soldiers walk in and out of the Brood's ground by a rooted Mound Turtle 26 tiles out; a squad of 4-6
  Raptors (of 14) goes, the soldiers die, the squad is handed back to the army.
- **air**: a Swift circles the Mother 6 tiles out; the Venom Sire rooted by her, 6 Raptors and 3 Spitters; the Sire gets
  up, shoots it down (~28 s after it came) and roots on his nest again.
- **off**: with the switches off nothing is sent by these rules (the group case is then killed by the old defence in this
  set-up: its soldiers stand by the turtle; in the owner's game they did not).

`tools/test_scout_deny.gd`: all pass as before.

**The owner's game played on** (`tools/branch_brood_punish.gd`: the replay cut at its keyframe at 5:11 and played on LIVE by
both computers to 7:00, their plans fresh from the keyframe): with the job the Brood "hunts the Clockwork's 2 Clock
Soldiers on its ground with 7 Raptors" at 5:25 and kills both at 5:44; the Swift comes over the Mother at 6:30 and the
Venom Sire gets up for it (in one run it shot it down at 6:44; in another run it chased it out of the base at 6:31: the
branch is not the same game twice, the computers' timings move).

## The numbers

**The study** (`tools/study/brood_punish.py`, data in `docs/brood_punish/data/<arm>/`): Hard OPTIMAL v Hard OPTIMAL to
15:00, the Brood against the Clockwork (8 games: Greenhold, Dune Sea, Frostfang, Ashford Crossing, each on both spots),
the Crown (4: Hollowfen, Cinder Steps) and itself (4: Greenhold, Dune Sea), every game played with the job (`on`) and
without it (`off` = `bp:off`). **The same games are not the same twice** (the computers' timings move between runs), so
the `off` arm was played twice (`off`, `off_b`) to see the noise: v the Clockwork the two `off` runs differ by 0.58 on
the mean (t 2.2 paired) with no change at all. So the arms are compared pooled, 16 games against 16, not game by game.
"g" is log(the Brood's score / the other's), score = income earned + 2 x army at the bell (a beaten side's a quarter);
W/L won/lost outright, w/l ahead/behind by 10% at 15:00, = level.

| arms | v | games | mean g | results | won or led | beaten outright | hunts (won) | fathers sent |
|---|---|---|---|---|---|---|---|---|
| off + off_b | Clockwork | 16 | -0.02 | lLWlWwwwlLwlwlww | 9 | 2 | - | - |
| off + off_b | Crown | 8 | +0.86 | wwwwwWww | 8 | 0 | - | - |
| off + off_b | Brood (mirror) | 8 | +0.82 | W=WLWWWl | 5 | 1 | - | - |
| v3 (two runs) | Clockwork | 16 | -1.30 | LLLlwLwLlLwLwLwL | 5 | **9** | 38 (14) | 0 |
| v3 (two runs) | Crown | 8 | +0.59 | wwwlwww= | 6 | 0 | 11 (3) | 0 |
| **final (two runs)** | Clockwork | 16 | **+0.27** | LLlwWllwwwWLWWWw | **10** | **3** | 13 (6) | 1 |
| **final (two runs)** | Crown | 8 | +0.64 | wwwwwww= | 7 | 0 | 5 (1) | 0 |
| **final (two runs)** | Brood (mirror) | 8 | -0.02 | WLWLWLWL | 4 | 4 | 2 (0) | 0 |

(The final v Clockwork / v Crown runs were played before the quick-group gate was added; it changes nothing against them:
their quick fighters are riders, already left alone, or flyers, not hunted by this rule. The final mirror runs have it.)

Final against off (pooled, Welch): v the Clockwork +0.29 (t 0.5), v the Crown -0.21 (t -0.8), the mirror -0.83 (t -1.1;
in the mirror both sides play the rule, it fired twice in 8 games, and every game was won by the spot A side: a spot
effect, not the rule). **No measurable harm, no measurable gain**: what the rule does is too small to move a 15-minute
result beyond this noise; it does what the owner asked in his game (below) without making the Brood worse.

**How the rule was tuned on the way (kept as data: `on_v1`, `on_v2`, `on_v3`, `on_v3b`):**
- v1 hunted any group worth up to 600 and called its squad back as soon as more enemies showed: most hunts were the head
  of the Clockwork's push at 8:00-11:00, 7-9 hunts a game, a few won, squads lost.
- v2 hunted only LOOSE groups (no other enemy fighter seen within 18 tiles) and not during a defence; the squad grows when
  the rest of the group shows. One run: v the Clockwork +0.40.
- v3 (groups of 6 at most, worth 400 at most) played twice: v the Clockwork beaten outright 9 of 16 (off: 2 of 16). Nearly
  every lost game had a squad of 7-12 Raptors sent at ~8:00 at a "loose" group that was the van of the Clockwork's push
  (the rest of it not yet in sight), called back a second later.
- final: no hunt while the Brood's ALARM is on (an enemy army on the move, `_nb_alarm`) or for 60 s after a hunt ran into
  an army, squads of 8 at most, and groups mostly of quick units (Raptors, riders) are left alone (in the mirror 8 hunts of
  Raptors had won none). Its hunts now come mostly at ~5:00-6:00 at the stray Clock Soldiers, as in the owner's game: in
  the final runs v the Clockwork 13 hunts, 6 won (the group killed), none at the van of a push.

The anti-air father (`bpair`) went out once in the 48 measured games (the Clockwork's Swift seldom passes a rooted Sire
within reach); its effect on results is nil by count.

Other tests after the change: `tools/test_scout_deny.gd` all pass; `tools/test_ai_brood.gd` all pass;
`tools/test_brood_new_defence.gd`'s rooted-muskets case fails as on main (known).

## Claude's choices (for the owner to check)

1. **A new rule beside the defence, not a wider defence.** The defence's ring (26 tiles) and its stand-down are tuned by
   many coached jobs (swarm defence, riders, harass); widening it would pull the whole army out for every walker. The
   hunt is a separate, small, remembered task with its own leash.
2. **The numbers**: its ground 40 tiles of the Mother / 16 of a rooted creature; a small group 6 fighters / 400 at most
   and at most half the free army, loose by 18 tiles; the squad 1.25x its worth and a paper win losing at most 35%, 4 to 8
   creatures, three quarters of the free army at most; 8 s memory, 14 tiles of leash, 45 s, 60 s pause after meeting an
   army. Guesses, tuned only on the 15-minute study above (four rounds).
3. **Riders are still left alone** (the anti-rider doctrine: Raptors chasing Horsemen lose).
4. **Seen only**: the Brood hunts only what its creatures see (no cheating); the 8 s memory is what makes the owner's case
   work, since the soldiers kept stepping out of sight.
5. **A father for an air scout, not a new egg.** The Brood at 6:30 has no flyer-killer but its fathers; laying Hatchlings
   for one scout would need the Storm Sire and her stage 2. The father stays inside the base and goes back to his nest
   after; while he is up his line lays no eggs (25 s at most).
6. **The Sire only when he is near** (range + 8 tiles): a Swift is faster than him (118 v 78), so he is sent only when it
   passes by him; a Swift that keeps away is not chased across the base.
7. **The Tyrant Sire is never sent** (he can't hit flyers); the Storm Sire is, when the Venom Sire can't.
8. **The alarm gate** is what made it safe against the Clockwork: a squad sent at the van of a push it can't yet see cost
   games (v3). The cost: a stray group that walks in while the alarm is on is left to the defence, as before the job.
9. **Raptor groups are not hunted** (the mirror, and a Brood raid on the Brood): Raptors run as fast as Raptors; 0 of 8
   such hunts won in the study.
10. **Measured to 15:00, 16 games a matchup against the Clockwork, 8 against the Crown and in the mirror**: enough to see
    the v3 harm (9 of 16 beaten), not enough to see a small gain or loss; the noise between two runs of the same games is
    as big as most effects asked about.
