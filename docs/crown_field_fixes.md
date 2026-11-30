# Crown field fixes (job crown-field-fixes)

The owner watched a Hard Crown (Siege push) against a Hard Brood (Spitter timing) on Frostfang, version 0.38.286, and
sent two pictures and the match log (docs/playtest_reports/2026-11-30/). He asked three things:

1. Why is this Musketeer stuck, with his musket up and a little grey bar over him?
2. Why did the Crown walk its cannons to their death in the ramp, instead of keeping them behind the wall?
3. Anything else wrong with the Crown computer in that log.

No unit, price or rule number changed. Every fix has its own switch.

## What you will notice

- **No Musketeer, Guardsman, Officer, Horseman or Dragoon stands frozen in his shot any more.** When the enemy he was
  aiming at walks out of his reach in the middle of the shot, he finishes it and stands easy, ready for the next one.
- **Against the Brood, the Crown computer's guns no longer run from Raptors.** A gun that cannot outrun what is chasing
  it sets up where it is and fires canister, and the Musketeers near it turn back and fight beside it. Once the
  chasers are gone, it limbers and goes on home.
- **A siege push that falls back goes to the army's home post** (behind its natural's gate, when it has one), not all
  the way up the main's ramp to the main's rally point.
- **The guns at home stay behind the wall** when the enemy is outside it: the defence no longer sends them out through
  the gate or down the ramp with the Musketeers. They set up at their post when the enemy comes into their reach.

## 1. The frozen Musketeer

### What it was

It is a bug, not a Musketeer waiting for powder. The picture shows the last frame of his firing strip (the musket up,
the puff of smoke) and an empty reload bar (a reload bar with nothing in it is just its dark frame: the little grey
bar).

Every shot has two steps: the aim, then the shot itself. Only one piece of code moves a man from one step to the next,
and it only runs while he has a target. A man on HOLD (the Crown computer puts its line on HOLD at its posts) looks for
a target again three times a second. If the Raptor he was shooting at ran out of his reach during the shot, the next
look found nobody and cleared his target, but nothing ended his shot. He stood on the last frame of it, with the empty
bar, until an enemy came into his reach again. An idle man had the same fault, and so did the Officer's pistol.

It was not a reload that never finished, not powder, and not the horse-reins pose: the reload, the powder and the
"no ammunition" mark all work as they should (tools/test_crown_ammo.gd passes, and a Musketeer with no powder already
shows NO AMMO on his card and a mark over his head, and fights with the bayonet).

### The fix

`scripts/crown_field.gd` (`orphan_blow`), called from the unit's tick for every firearm man: a shot that nothing carries
on (no target, or the shooting code has not run for half a second) is ended. A shot already fired goes to its reload;
an aim not fired is let go. Attack-ground (BOMBARD) has its own cycle and is left alone. Switch: `-- cffphase:off`.

### The test

`tools/test_musket_stuck.gd`: a Musketeer and an Officer, on HOLD and idle, aim at a Brute, which is moved out of reach
during the aim and during the shot. Two seconds later the man must have no shot under way and not be in a shooting
pose; then the Brute comes back and the Musketeer must fire again.

- With the fix: 12 of 12 checks pass.
- With `cffphase:off` (the old code): every one of the 8 "two seconds later" checks fails; the men stay in their shot.

The pictures (docs/shots/crown_field_fixes/):

- `musket_before.png`: eight Musketeers on HOLD, the Brute taken away in the middle of their volley, old code. All eight
  stand frozen in the firing pose with their smoke and empty bars, exactly as in the owner's picture.
- `musket_after.png`: the same moment with the fix: they stand easy, reloading.

In the measured games (below) the watch counted 6 frozen men in the 10 games against the Brood with the old code
(after the watch was set right: the first four games were watched with a mistake and saw none), and 0 with the fix.

## 2. The guns walked to their death

### What it was

A new watch in the measuring games (`tools/cff_watch.gd`, in `tools/qa_match.gd`) writes down every Crown Field Cannon
and Mortar that dies: where (on a ramp, how far from its own gate or palisade), what it was doing (moving, set up,
limbered), and whether it was in the siege push.

With the old code, against the Brood, 47 guns were lost in 10 games. Most were **walking limbered**: 17 while the siege
push fell back, and 17 more on a plain move near home (12 limbered, 5 limbering up). Thirteen died within a few tiles
of their own gate, on the ramp, or right at the wall.

Two things together made that happen:

- **A push that is lost falls back with the guns first**, limbered, all the way to the main's rally point, up the main's
  ramp. A limbered gun walks at 38; a Raptor runs at 92, a Spitter at 68. The swarm chases the push and catches the guns
  on the road, at the gate and on the ramp, one after another, while the Musketeers walk away from them. In the owner's
  log: the push fell back at 11:25, and the fight at home at 12:11 lost 5,935.
- **Guns walking anywhere near the enemy keep walking**: to their post at the gate, home after a push, or out with the
  defence. The shared defence sends the nearest men of the army at home, guns among them, on an attack-move to where the
  enemy is, which at a walled natural or the main's ramp is out through the gate.

The picture `guns_before.png` shows it: the push falls back with 14 Raptors after it; six seconds later the three guns
are still walking home limbered, with the Raptors on them. In the test with the old code all three guns die and not
one Raptor is killed.

### The fixes

All in `scripts/crown_field.gd`:

- **COVER** (`cffback:off`; against the Brood only, `cffback:all` for everyone): while the push falls back, a gun with
  an armed enemy faster than it within 300 px sets up where it is and fights (canister up close), and the push's
  Musketeers within 450 px turn back and fight beside it. When no such enemy has been within 380 px for 2.5 s it limbers
  and goes on home. A push that falls back is over at most two minutes later, guns standing or not.
- **HOME** (`cffhome:off`): a push falls back to the army's home post (behind its natural's gate once it has one), not
  to the main's rally point up the ramp.
- **BEHIND THE WALL** (`cffgate:off`): with its home post set (the ramp post or the gate post), a gun at home is not sent
  out with the defence against an enemy outside the wall (below the main, outside the walled natural). It stays at its
  post and sets up there when the enemy comes into its reach. An enemy inside (up on the main, inside the natural's
  wall) is met as before, the guns behind the defence's line (tools/test_crown_line.gd checks that).
- **NO WALKING IN FRONT OF BITERS** (`cffwalk:off`; against the Brood only, `cffwalk:all` for everyone): any Crown
  computer gun walking limbered on a plain move, more than 96 px from where it is going, with a faster armed enemy within
  300 px, sets up and fights; 2.5 s after the last such enemy has gone it walks on to the same place. The home post does
  not walk it off meanwhile.

### The test

`tools/test_crown_field_guns.gd`: the siege push (3 Field Cannons, 10 Musketeers) falls back with 14 Raptors running at
it, then a single gun walks home with Raptors after it.

| | old code (`cffback:off`) | with the fixes |
|---|---|---|
| guns set up as the Raptors come | no | yes, all three |
| Musketeers turning back to fight | 0 | 10 |
| guns alive after 25 s | 0 of 3 | 3 of 3 |
| Raptors killed | 0 of 14 | 14 of 14 |

`guns_after.png` shows the same moment as `guns_before.png` with the fixes: the guns set up, the line around them.

## 3. Measured in real games

`tools/study/crown_field_fixes.py`: Hard Crown against Hard Brood, 10 games to 15:00 on Frostfang (four of them),
Greenhold, Dune Sea, Ashford Crossing, Hollowfen and Cinder Steps, the Crown on Siege push against Spitter timing (as in
the owner's game) in half of them and both on Optimal in the other half, the start spots swapped; and a check against
the Clockwork (5 games, Optimal). The same games for every arm. Data: docs/crown_field_fixes/data/ (result.json and
the AI story of each game; the games' error lists are left out: on this machine the music and voices were not imported
to save disk, so every game logs missing sounds).

"Score" is the Crown's income plus twice its army at the end, less the Brood's: the way the other studies score a game
that is still going at the bell.

### Against the Brood

Two runs of the fixes against the old code (`base`, 0.38.289): `on` (the fixes as first written: rule 3 also kept the
guns home against an enemy inside the wall, and COVER and rule 4 were on against everyone) and `fin` (the final code).

| | old code | on | final |
|---|---|---|---|
| the Crown beaten by 15:00 | 3 of 10 | 0 of 10 | 1 of 10 |
| the Crown won | 1 | 0 | 0 |
| guns lost walking limbered (falling back, or walking at home) | 34 | 16 | 20 |
| guns lost in all | 47 | 41 | 52 |
| guns lost at the gate, on the ramp or at the wall, outside a push | 13 | 10 | 10 |
| Musketeers frozen in their shot | 6 | 0 | 0 |
| the Crown's army at 15:00 (average) | 500 | 1,258 | 874 |
| score, paired with the old code | | +2,430 (7 better, 3 worse) | -16 (6 better, 4 worse) |

What changed for sure: the guns stopped dying on the walk. Half as many were lost walking limbered (34 to 16 and 20);
they die standing now, set up and firing, and most of those deaths come late in games the Crown was already losing.
The Crown was beaten by 15:00 less often (3 games to 0 and 1). The score, game by game, moved within the noise: 13
games better and 7 worse of the 20 paired, the average between +2,430 and 0. So: it does no harm against the Brood,
it stops the thing the owner saw, and it may help a little; it does not turn the matchup (the Brood still out-earns
the Crown: docs/brood_micro.md).

### Against the Clockwork

Against the Clockwork the Crown's home post rules are off already (AICrownRules cuts "hold" in this matchup, so HOME
and rule 3 do nothing here), and COVER and rule 4 are on against the Brood only. So the only change the Clockwork
games see is the frozen-shot fix.

| arm | what it is | score paired with `base` |
|---|---|---|
| base2 | the old code, played a second time | +732 (2 better, 3 worse) |
| on | COVER and rule 4 on everywhere, the shot fix | -5,859 (1 better, 4 worse) |
| fin | the final code (only the shot fix acts here) | -4,218 (2 better, 3 worse) |
| finp | the final code with `cffphase:off`: the SAME code as the old one in this matchup | -3,858 (3 better, 2 worse) |

`finp` plays exactly the old code against the Clockwork and still came out 3,858 below `base`: the gaps in this table
are the noise between two batches of the same five games (the games are not the same twice: docs/crown_mirror_20.md
saw it too). `fin` against `finp`, the shot fix alone: 4 better, 1 worse, -360 on average: no effect. COVER and rule 4
were taken off against the Clockwork anyway after the first five (`on`), to be safe; `cffback:all` / `cffwalk:all`
put them back for a longer measure.

## 4. Other things in the owner's log (findings, not changed)

From the match log (docs/playtest_reports/2026-11-30/frostfang_match_log.txt):

- **The push went out blind.** At 8:59 the siege push went out with 1,965 of army while the Crown itself reckoned the
  Brood at 2,991 ("milestone Armoury waits: the army comes first (1960 against the 2991 of Brood it estimates)"). The
  push's own go check counts the enemy army it has SEEN lately, and it had seen none for minutes ("no enemy soldier seen
  for 167 s and its main not looked at for the whole game"). It met the Brood's 8:30 Spitter timing wave at its own gate
  seven minutes later. Proposal: the push's go check should use the same reckoning as the milestones when it has seen
  nothing lately (`AICrownSiege._maybe_go`). Not changed: it changes when every siege push goes and needs its own
  measure.
- **Its scouts kept dying.** The scouting Labourer was killed at 5:24 and 11:14 and the Horseman scouts were driven home
  each time ("driven back too often"); the Crown never looked at the Brood's main the whole game, so its reckoning was a
  guess.
- **Labourers lost after the push failed:** 53 workers at 12:00, 18 at 13:00, 6 at 14:00. The Brood's wave went through
  the halls below the main one by one while the army that was left (60 to 840) held the gate. That is the push's loss
  showing, not a new fault.
- **The supply:** 115 of 120 at 10:00 and 133 of 136 at 11:00: close to blocked, but the Cottages kept up.
- **Powder:** 0 at 13:00, after two Powder Mills were lost.
- **No wall plan for its third and fourth halls** (7:27, 8:52: "radii too small for its farms"): those halls stood open.
- **The 11:16 fight** (6 guns near, 5 set at contact, killed 3,045, lost 3,875) was fought well: the guns were set. The
  harm came after it, in the fall-back (section 2).

## 5. The Crown AI tests

Run before (on 0.38.289) and after, one at a time, headless:

| test | before | after |
|---|---|---|
| test_crown_ammo | 37 pass | 37 pass |
| test_crown_defence | 8 pass | 8 pass |
| test_crown_gate | 24 pass | 24 pass |
| test_crown_hold | 22 pass | 22 pass |
| test_crown_line | 11 pass | 11 pass |
| test_crown_siege | 15 pass | 15 pass |
| test_crown_v_brood | 36 pass | 36 pass |
| test_crown_finish | 7 pass | 7 pass |
| test_musket_stuck (new) | - | 12 pass |
| test_crown_field_guns (new) | - | 4 pass |

No script errors in any of them. The game boots to the main menu with no script error.

## Claude's choices

1. **The frozen-shot fix is for every firearm man, of every side's player**, not only the computer's: it was a bug in the
   unit, and a player's Musketeers on HOLD froze the same way.
2. **Half a second** with nothing carrying a shot on ends it. The shooting code runs every tick while it is carried on,
   so a real shot is never cut.
3. **COVER and rule 4 are on against the Brood only.** Against the Clockwork the measure did not show them helping (see
   section 3); `cffback:all` / `cffwalk:all` put them on everywhere.
4. **A gun stands only against a FASTER enemy** (5% faster than its own pace). Against something it can outwalk it walks
   on, as before.
5. **The Musketeers within 450 px of a gun that stands turn back to it.** Fewer (260 px) left the line walking away
   while the guns fought alone: on the march back the Musketeers (62) quickly outpace the guns (38).
6. **The fall-back goes to the home post, not the main.** When there is no walled natural, the home post is the main's
   rally as before.
7. **The guns stay behind the wall only when the enemy is outside it.** An enemy up on the main or inside the natural's
   wall is in the guns' own yard: they go behind the defence's line as before.
8. **The watch's frozen count** uses the pose the man would show on screen (the headless measuring games never draw, so
   the shown strip is not kept up to date there).
