# No chase of a scout into enemy ground (job clockwork-scout-chase)

The owner, 2026-12-03 00:38, watching a tournament game, Hard Brood (P1, Spitter timing) v Hard Clockwork (P2, Owl raids) on
Hollowfen, 0.38.330: at ~5:20 the Clockwork computer had 2 Clock Soldiers chase ONE Brood grub scout, and they followed it
right across the map into the Brood's side ("It's a mistake"). Screenshots `docs/shots/owner_2026_12_03/1_scout_chase_523.jpg`,
`2_two_soldiers_unpunished_553.jpg`; replay `replay_2026-12-03_00-14-37.hfr` (MIXED, seed 1209723107).

## What sent them (from the replay and the same game replayed)

`tools/replay_orders.gd` (new: reads a MIXED replay's recorded computer decisions without playing it) shows the two Clock
Soldiers' orders (`-- file:... t0:285 t1:310 has:[104,`):

| time | Clock Soldier #104 | who |
|---|---|---|
| 4:47 | attack-move to (2544, 2408) | the Clockwork army |
| 4:48 | ATTACK grub #101 (with #114) | **AIScoutDeny** sends 2 hunters: the grub is in its base |
| 4:57 | attack-move to (2973, 2443), the spot it was taken from | **AIScoutDeny lets the grub go** (6 tiles past the base: the leash held) and sends them back... on an ATTACK-MOVE |
| 4:58 | attack-move to (3073, 2451) | the Clockwork army's post |
| 5:05 | ATTACK grub #101, now 1,000 px from the nearest Clockwork building | **AIHarass** |
| 5:29-5:52 | moves round the Brood base (pull-backs from Raptors) | AIHarass |

The same game replayed headless with the same seed (`qa_match` `map:hollowfen seed:1209723107
slots:brood/spitter/0,clockwork/owls/1`) did the same within a second, and a stack trace at every computer `cmd_attack` on a
far worker named the code: `AIHarass.steer` <- `AIHarass.tick` <- `AIClockwork._army_one`. The match log:

    [04:48] P2 Clockwork sends 2 Clock Soldiers after the Brood's scouting Grub
    [04:56] P2 Clockwork lets the Brood's scouting Grub go (away past the leash)
    [05:03] P2 Clockwork's Clock Soldier goes on to harass the workers (out alone)
    [05:03] P2 Clockwork's Clock Soldier goes on to harass the workers (out alone)
    [05:28] P2 Clockwork's Clock Soldier pulls back from Raptors ...

**Why the leash didn't hold.** It did: AIScoutDeny gave the grub up at 4:56 as it should (6 tiles past the base). Three
things after it took the soldiers on:

1. `AIScoutDeny._back` sent the hunters home with an **attack-move** (`cmd_move(back, true)`). The grub, still in sight
   a few tiles away, was the nearest enemy, so the attack-move picked it up again; and a target a unit picks up itself on an
   attack-move has no leash (the 320 px leash in `Unit` is only for idle units). The army's own attack-move to its post a
   second later did the same. The grub ran home; the soldiers followed it.
2. Seven seconds later they were 900+ px from every Clockwork building, which is what `AIHarass.adopt_strays` calls a
   STRAY: "goes on to harass the workers (out alone)". The harass is meant for a soldier left out by a push.
3. The harass's prey is the nearest enemy worker: the same grub, running home. So they hunted it to the Brood's worker
   line, as a harass does.

The Crown computer and the Brood computer had the same hole in step 1 (the Brood sent its hunters back on a plain move,
but its army's own orders could pick the scout up again); the Crown also adopts strays into its harass.

## The fix (AI play only, no number of the game changed)

In `scripts/ai_scout_deny.gd` (`AIScoutDeny`, every computer, Normal and up) and `scripts/ai_harass.gd`:

1. **Back is back.** A hunter let go walks home on a PLAIN move, and is watched for `RETURN_T` 20 s: if its own
   attack-move or the army's picks a scout outside the base up again, it is sent on home.
2. **Rein in (the same rule for every computer).** Every look (twice a second), any army unit of the computer that is not
   on a planned job (a wave, a raid, the harass, an errand, the rider screen, the scout: `is_free`'s list, a fight
   allowed) and whose target is a LONE enemy SCOUT (AIScoutDeny's own test: a worker, an unarmed unit, or a quick cheap
   soldier with no armed friend near) more than LEASH (6) tiles past its base is called home to the nearest point of its
   base. Log line: "calls a Clock Soldier back from chasing a scout out of its base (amove, 9 px past the leash)". It
   reins in only an ATTACK order, or an attack-move whose goal is home or a post by it (inside base + LEASH): an army
   sent OUT on an attack-move is on the computer's business, and a scout it shoots on the way is no chase.
3. **No harass for a chaser.** `AIHarass.adopt_strays` never takes a hunter, a unit walking home from a hunt, or a unit
   after a scout past the leash.

Switch **`scoutrein:off`** plays as 0.38.336 (attack-move home, no rein-in, the harass may adopt them).

A real raid is not touched: a harass party sent on purpose (the Clockwork's harass by the scouted economy, the Crown's
raiding Horsemen) still hunts workers in the enemy's base. Only a unit that comes OFF a scout chase never becomes one.

## Test

`tools/test_scout_chase.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_scout_chase.gd [-- only:clockwork|crown|brood]`):
a tough lone enemy scout (so its death does not end the chase) walks into the Hard computer's base on Hollowfen, then runs
home across the map with two of the computer's soldiers by it. For the Clockwork (2 Clock Soldiers v a grub), the Crown (2
Horsemen v a grub) and the Brood (2 Raptors v a Labourer):

| case | hunted | farthest chaser past its base | in the enemy's half | adopted by the harass | home after the escape |
|---|---|---|---|---|---|
| Clockwork v grub | yes (2) | 3.8 tiles | no | no | 2 s |
| Crown v grub | its picket rider | 6.7 tiles | no | no | 0 s |
| Brood v Labourer | yes (2) | 5.3 tiles | no | no | 3 s |
| Clockwork v grub, `rein_on = false` (as 0.38.336) | yes (2) | **111.4 tiles** | **yes** | **yes** | never |

The last row reproduces the owner's fault in the test bed. The Crown sends no scout-deny hunters here: its Horsemen are
taken by its rider screen and picket, and the picket rider went at the grub itself and stayed within the leash.

Other tests after the change: `tools/test_scout_deny.gd` ALL PASS; `tools/test_ai_harass.gd` all pass but `[raid] a Tyrant
Sire comes: the riders ride home`, which fails the same with `scoutrein:off` (3031 -> 2999 px from home, against 3044 -> 2993 with the fix) and is listed as flaky in
CLAUDE.md since 0.36.1.

## The owner's game again, with the fix

Same seed, same plans, to 10:00: at 4:56 the leash lets the grub go and three Clock Soldiers are called back at once (the
two hunters and one more whose attack-move had picked the grub up); no computer unit gets a target on a worker more than
600 px from its buildings for the whole game (the stack-trace probe printed nothing for the Clockwork), and no harass
adoption follows a scout.

## Hard v Hard games before and after

`tools/study/clockwork_scout_chase.py` (`run OUT`, `report OUT`): Hard v Hard OPTIMAL to 12:00 on Hollowfen, Greenhold and
Dune Sea, two seeds (1203001, 1203002): Clockwork v Brood on both spots (`spotswap`) and Crown v Brood, each game with the
fix ON and OFF (`scoutrein:off`): 36 games. "Won or led" = the winner, else the side 10% ahead on income + 2 x army at
12:00 (the tournament's lead rule). Every game, both arms: `docs/clockwork_scout_chase/tables.md`.

| | off (0.38.336) | on |
|---|---|---|
| a unit adopted by the harass "out alone" within 30 s of its side letting a scout go (the owner's fault) | **18** (in 10 of 18 games) | **0** |
| units reined in (called home from a scout past the leash) | 0 | 14 (0-5 a game; all 4-23 px past the leash) |
| script errors | 0 | 0 |
| Clockwork v Brood, 12 games: Clockwork won or led / Brood / even | 6 / 4 / 2 | 7 / 3 / 2 |
| ... Clockwork on spot B (`spotswap`), 6 games | 4 / 0 / 2 | 5 / 1 / 0 |
| Crown v Brood, 6 games: Crown won or led / Brood / even | 0 / 3 / 3 | 2 / 2 / 2 |
| paired games with the same result | 8 of 18 | |

Nothing got worse. The results move within the noise (the same game twice agrees on its result about half the time in
these studies: 8 of 18 here); the change is small by design, a pair of soldiers kept at home.

**A first version was measured too and changed.** It reined in any unit whose target was a scout past the leash; in
Crown v Brood on Greenhold (seed 1203002) it called 17 Musketeers of a Crown army marching out on an attack-move home at
once, for one grub in their reach (32 rein-ins in its 18 games). The rule now leaves an attack-move aimed past the leash
alone (choice 8); the rerun's rein-ins are all units just past the leash.

## Claude's choices (for the owner to confirm)

1. **The rein-in reaches every free army unit, not just the scout-deny hunters**: a unit's own attack-move (or the army's)
   was half the fault. Units on a wave, a raid, the harass, an errand, the rider screen or the scout are left alone.
2. **The line is the hunt's own leash**, 6 tiles past the base edge (the base = 11 tiles round any building, rooted
   creature or the Mother). One number for the hunt and the rein-in.
3. **What is a scout** is AIScoutDeny's existing test (a worker, an unarmed unit, a quick soldier worth 180 or less), and
   only while it is LONE (no armed friend within 9 tiles): a fight with an escorted worker is the defence's, not this.
4. **This partly reverses the 2026-10-31 harass rule** ("a Clock Soldier that chased a scout out of our base" pushes on to
   harass, docs/ai_harass.md): such a unit now comes home. A soldier left out by a push or a lost fight is still adopted.
   If the owner wants a chaser to raid now and then, it should be a decision (the enemy's workers seen, a real raid party),
   not the accident of a chase.
5. **Called-back units go to the nearest point of the base** (pulled 3 tiles toward where they stand; the Brood to its
   rally), not to where they were taken from; the army's own code takes them from there.
6. **A unit walking home is watched 20 s** (`RETURN_T`), long enough to walk 6-10 tiles back; then it is the army's again.
7. **No unit-level leash on the attack-move** was added (a player's units are unchanged): the rule is the computer's only.
8. **An army sent out on an attack-move is not reined in**, even when it shoots at a scout on the way: only an ATTACK
   order or an attack-move toward home or a post is a chase. (Its first version cut a Crown march short: see above.)
