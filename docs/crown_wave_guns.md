# The Crown's wave waits for its guns, and lone guns are punished (crown-wave-guns, 2026-12-04)

The owner (2026-12-04 10:07), watching Clockwork (HARD BALANCED) v Crown (HARD TIMING ATTACK) on Cinder Steps, 0.38.351
(his match log docs/shots/owner_2026_12_04/match_log_cinder_steps.txt, his picture guns_left_behind.jpg): *"Crown attempted
an attack but they didn't wait for the cannons, they engaged with only infantry and got destroyed. The cannons arrived late
and were by themselves and Clockwork didn't attack the cannons."*

The computers' FIGHTING only: **no unit, price or rule number changed**. Every part has its own switch; `cwg:off` turns all
of it off (the enemy's hunt too).

## In short

Measured: Hard games to 15:00, every arm on the SAME games (map, seed, spots; tools/study/crown_wave_guns.py, data
docs/crown_wave_guns/data/, the whole table docs/crown_wave_guns/report.txt). Arms: **off** (`cwg:off`, as 0.38.351),
**on** (all of it), **nohunt** (`cwghunt:off`: the Crown's fixes only, 10 games, to tell them from the enemy's hunt).
"Out fights" are the Crown's fights away from home with guns within 1,000 px (AICrownGuns' count).

| (Crown's view) | games | guns set at contact (out) | guns firing in the first 10 s (out) | killed per lost (out) | guns lost | guns that died ALONE | lone gun-seconds by the enemy | enemy hunts / guns they killed |
|---|---|---|---|---|---|---|---|---|
| **The owner's game**: Clockwork BALANCED v Crown TIMING, Cinder Steps, off | 20 | 24% | 55% | 1.30 | 72 | 4 | 146 | - |
| ... on | 20 | 30% | **75%** | **1.59** | 75 | **0** | **0** | 14 / 16 |
| ... nohunt | 10 | 25% | 58% | 1.01 | 36 (off: 38) | 0 (off: 3) | 0 | - |
| Crown OPTIMAL v Clockwork OPTIMAL, parity maps, off | 20 | 3% | 26% | 1.76 | 84 | 5 | 557 | - |
| ... on | 20 | **15%** | **47%** | **2.00** | **65** | **0** | 820 | 13 / 15 |
| ... nohunt | 10 | 25% | 55% | 2.19 | 34 (off: 51) | 0 (off: 5) | 289 (off: 491) | - |
| Crown v Brood (OPTIMAL), off | 20 | 39% | 58% | 1.02 | 97 | 3 | 163 | - |
| ... on | 20 | 16% | 27% | 1.05 | **81** | 12 | 429 | 7 / 5 |
| Crown mirror (OPTIMAL), off | 12 | 35% | 43% | 1.33 | 20 | 7 | 498 | - |
| ... on | 12 | 35% | 40% | 1.22 | 22 | **3** | **127** | - |

1. **Against the Clockwork the guns now come with the line and fire.** Out of its base the Crown's guns set at contact
   3% -> 15% (25% with the Crown's fixes alone) and fired in a fight's first 10 s 26% -> 47% (55%); its fights out traded
   1.76 -> 2.00 (2.19); it lost 84 guns in 20 games instead of 65. In the owner's own matchup and map the guns fired early
   55% -> 75% and the fights out traded 1.30 -> 1.59. Most fights still begin "unformed" against the Clockwork (the
   screen's riders stay cut there: the enemy is first seen at contact), so "set at contact" stays low; the guns set in
   the first seconds instead.
2. **No gun died alone against the Clockwork any more** (5 and 4 -> 0 in the two pairings; the wave of guns alone is gone:
   0 lone gun-seconds by the enemy in the owner's matchup, 146 before). In the mirror lone gun-seconds 498 -> 127 and guns
   dying alone 7 -> 3.
3. **The Clockwork now hunts lone guns:** 13-14 hunts in 20 games, ~15 guns killed. In the owner's matchup, with the hunt
   on the Crown did a little worse than with its fixes alone (-0.08 of the Crown's share, t -1.6, 10 games): that is the
   Clockwork punishing, as asked.
4. **Against the Brood: mixed, within the noise.** The guns coach was already on there; the fights' guns over all fights
   are the same (set 49% / 48%, firing 62% / 58%, trade 1.00 / 1.23), fewer guns lost in all (97 -> 81), but more died
   ALONE (3 -> 12): read game by game, nearly all were the guns of a push already beaten, sent back toward their men or
   home across ground full of Raptors (2 games, 9 guns); the old code left them standing with the push's last men, where
   they died counted as "not alone". The out-fight shares (58% -> 27% firing) rest on 16-22 fights in games that went
   different ways (paired, none of the zero-firing fights had a send-back near it). Watch it (choice 4).
5. **Results: unchanged beyond the noise** in every pairing (the Crown's share of income + 2 x army at 15:00, or 1/0 for
   a win, paired game by game on - off: v Clockwork +0.021 (t 0.6, 9 better / 6 worse), the owner's matchup -0.013
   (t -0.3), v Brood +0.036 (t 0.8), mirror +0.010 (t 0.2)). The Crown's gap against the Clockwork is still its economy
   (the earlier jobs); this job is about its battles looking and working right.
6. No game failed or threw a script error (164 games).

**Recommendation (Claude's):** keep all of it. It fixes what the owner saw (the before film below shows the same fault on
the owner's seed; the after film's game did not form that attack, see "The films"), the guns fight better in every Crown
matchup but the Brood's, no measure got worse beyond noise, and the hunt does exactly what was asked.

## What was wrong

Reproduced with the guns bench (tools/bench_crown_guns.gd, scenario `clock`: 12 Musketeers, 3 Field Cannons and 2
Horsemen sent by the Crown computer's own wave loop at 14 Clock Soldiers, on Cinder Steps, `trace:1`) and by tracing the
wave in real games (tools/cwg_watch.gd `cwgtrace:<from>-<to>`):

1. **Against the Clockwork the guns coach was switched off.** crown-rule-cleanup (0.38.87) cut the whole fight group
   against the Clockwork, the guns coach (`gunscoach`) and the line (`line`) among them, because measured then they did
   harm on top of the plan and economy rules. crown-micro-2 (0.38.216) then brought the line back against the Clockwork as
   the "field line" (the wave's march and fight only), but the guns coach stayed cut. So the line formed and stepped, while
   nothing kept its guns with it: no walking at the guns' pace (a Field Cannon walks 38 px/s, a Musketeer 62), no setting up
   in time, and the wave's shared order loop sent the line's guns on with an attack-move every think, limbered. Benched: the
   line met the Clock Soldiers with its guns **400-900 px behind it, 0 of 9 set at contact, 0 of 9 fired in the first 10 s**
   (3 runs). This is the owner's "they didn't wait for the cannons".
2. **The line stepped on without its guns.** A formed line steps toward the enemy once its men stand formed; in its first
   state ("form") it did not wait for the guns to reach their places behind it, only in later steps. With the guns far back
   the men walked on alone.
3. **The halt before the enemy's base gave up after 4 s.** A wave that knows of no enemy halts 900 px from the enemy's base
   and forms its line (the owner's log, 8:25 "halts out of reach of the enemy's base and forms its line: 12 muskets in 2
   ranks, 2 guns behind"); but a line with no enemy in sight for 4 s is reset, so the halt ended at once and the wave walked
   on unformed into the base ("8:34 meets the enemy before its line is formed"; the count: "2 guns near, 0 set at contact,
   0 fired in its first 10 s; killed 1,210, lost 1,540").
4. **Two guns were a wave.** A wave is over when it falls under 6 supply, and a Field Cannon is 4: when the muskets died the
   two guns (8 supply) were still "the wave" and went on to its target, the enemy's base, and shelled it alone (the
   picture: 9:05-9:27, two unfinished Light Works lost to cannon).
5. **The Clockwork never saw them as a raid.** A raid at the base is an armed enemy within 330 px of one of its buildings
   (AI._threats); a Field Cannon shells from 430 px. Guns standing off were not a raid at all, so the army "walked back to
   rest on its gears" and went out on its next push elsewhere. Its gun rush (AICwGuns, cinder-clockwork-ai) works only for
   the push and the whole army's defence when they meet guns on their own road. The Brood's hunt of small groups
   (AIBroodPunish) does take loose guns on its ground, but nothing looked at guns standing off a Clockwork base.

## What changed

The Crown (scripts/ai_crown_wave_guns.gd `AICrownWaveGuns`, hooks in ai_crown_line.gd, ai_crown_guns.gd, ai_crown.gd, ai.gd):

| part | switch | what |
|---|---|---|
| keep | `cwgkeep:off` | the guns coach's rule 1 (the line keeps its guns from the wave's shared loop) is on against the Clockwork too, for the field line |
| set | `cwgset:off` | the guns coach's rule 2 (a gun behind the line sets up where it stands as soon as the enemy will be in its reach by the time it is set; up to reach) on against the Clockwork too |
| pace | `cwgpace:off` | the guns coach's rule 5 (the marching wave walks at its guns' pace) on against the Clockwork too |
| wait | `cwgwait:off` | THE LINE WAITS FOR ITS GUNS: a formed line steps on only once its guns are at their places behind it (at most 25 s, then as before); while the guns are more than 150 px from their places and the enemy is within 620 px of the front rank (or within 950 and coming on), the men FALL BACK TO THE GUNS: the line is laid again with its front rank 2.6 tiles ahead of the guns' middle; and the halt before the enemy's base walks on to it in line with its guns (it no longer gives up after 4 s with no enemy in sight) |
| lone | `cwglone:off` | NO GUN LEFT ALONE: a wave's strength (under 6 supply it is over and goes home) counts its fighters, not its guns; and a Crown gun out in the field (900 px from its own buildings) with no soldier of its own within 600 px and an armed enemy within 900 px (or an enemy building within 650) for 4 s limbers and goes back to its nearest men (3 or more within 1,600 px), else home, and leaves the wave |

The guns coach's other rules (the held line, the ramp, the guns' eyes, the defence's and the posts' guns) stay cut against
the Clockwork as the cleanup measured them.

The Clockwork and the Brood (scripts/ai_gun_hunt.gd `AIGunHunt`, hooked in AIClockwork._army_one and AIBroodNew._nb_army;
switch `cwghunt:off`): LONE GUNS ARE PUNISHED. Enemy Field Cannons and Mortars it sees (or saw in the last 8 s) within 760
px of its buildings or 900 px of its free army, whose guard (the armed enemy soldiers within 350 px of them, seen now or a
moment ago) is worth at most the guns' own price, get a hunting squad: the FASTEST free units that can hit them first
(nearest among equals), until worth 1.6 times the guard plus half the guns (220 at least, 4 units at least; the whole free
army if that is what it takes); it rushes the guns (AICwGuns.rush: spread over them, a guard in the way cut down first,
Springers jump in), follows them, and gives up past 1,500 px from its buildings, after 45 s, 8 s out of sight, or when the
guard it now sees outweighs it (before it reaches the guns: guard x 1.2 more than the squad; at the guns: the squad worth
less than 0.8 of the guard plus half the guns); then it walks back to the army. The reckoning counts a gun at its real
worth in a melee (half its price, for the canister as the squad closes), not its shelling range.

Read only, always on: tools/cwg_watch.gd (result.json "cwg": every Crown gun's seconds out in the field alone, and alone
with the enemy near; its runs; the guns that died alone), the counters (result.json crown_ai "cwg": waits, falls back to
the guns, guns sent back; "gunhunt": hunts sent, won, guns killed, units lost, given up).

## The bench (tools/bench_crown_guns.gd, Cinder Steps, 3 runs a scenario)

Off = 0.38.351 (with the job's watch only), on = this job's Crown code (the bench's enemy has no computer: the hunt is
not in it). Data docs/crown_wave_guns/bench/.

| scenario | guns | set at contact off / on | fired in the first 10 s off / on | line formed before contact off / on | killed off / on | lost off / on |
|---|---|---|---|---|---|---|
| clock (14 Clock Soldiers come on) | 9 | 0 / 0 | **0 / 9** | 3 / 0 | 2,820 / 2,780 | **600 / 0** |
| raptor (24 Raptors) | 9 | 2 / 3 | 5 / 6 | 3 / 3 | 2,125 / 1,625 | 230 / 270 |
| hold (12 Musketeers on HOLD, the mirror) | 9 | 3 / 0 | 3 / 7 | 2 / 1 | 2,610 / 2,530 | 780 / 840 |

Against the Clock Soldiers the line no longer forms before them (the men keep with the guns, so nobody walks out ahead
far enough to see them first: the enemy is met at musket sight), but the guns are within 300 px of the men and every gun
fires in the first 10 s; nothing was lost.

## The games

The table above; per arm and pairing in docs/crown_wave_guns/report.txt (`python3 tools/study/crown_wave_guns.py report`).
Pairings: ck = Crown OPTIMAL v Clockwork OPTIMAL, cb = v Brood OPTIMAL, cc = mirror, game i on seed 3041201 + i and
PARITY_MAPS[i % 6], spots swapped every 6 games; kt = the owner's game, Clockwork BALANCED v Crown TIMING ATTACK on
Cinder Steps, seed 1090362156 + i, spots alternating. All Hard, 15:00. Each game's result.json has "cwg" (tools/cwg_watch.gd:
lone gun-seconds, runs, the guns that died alone), crown_ai "cwg" (waits, falls back, guns sent back), crown_ai "guns" (the
fights) and "gunhunt" (the hunts); planlog.txt the Crown's lines of the match log.

### The films (tools/shot_ai_match.gd, Cinder Steps, Clockwork BALANCED v Crown TIMING, the owner's seed)

docs/shots/crown_wave_guns/before/ (`cwg:off`) and after/ (each with its log.txt). A computer game is not replayed exactly
(the owner's own game, rerun here, took another course), so the two films are two games of the matchup.

- **Before**, 10:25 "halts out of reach of the enemy's base and forms its line: 4 muskets in 1 rank, 3 guns behind"; 6 s
  later the halt is gone ("strung out on the march... close up"), and at 10:39 "meets the enemy before its line is formed":
  ![before 10:40: four Musketeers over the lava bridge into the Clockwork army, both guns limbered behind them](shots/crown_wave_guns/before/fight_1040_1466_1205.jpg)
  The owner's fault on the owner's seed: the muskets walk into the Clockwork army over the lava bridge; the guns, limbered,
  roll behind them.
- **After**: this game's Crown went out at 11:19, met the Clockwork at its natural, won the field ("line has won the
  field") and walked on with its guns ("11:34 keeps with its guns on the march (9 men wait for them)"); the home fights
  fired their guns in the first 10 s (9:12 2 of 2, 10:45 3 of 3). No gun stood alone.

## Tests

New: **tools/test_crown_wave_guns.gd** (all pass): `hunt` two Crown Field Cannons set up alone 13 tiles from a Hard
Clockwork's hall are hunted down and killed (and from a Brood's: killed, by its hunt or its punish squad); with the hunt
off the Clockwork killed 0-2 of them in 50 s (noisy: sometimes its defence or push meets them); `guarded` the same guns
with 10 Musketeers by them: no squad is thrown at them (half in the fog a squad may go to look; it turns back once it sees
the Musketeers, at most 2 lost); `lone` a Crown computer's gun alone by the enemy's base limbers and goes back; `strength`
two Field Cannons alone are no wave (the wave ends).

The AI tests (tools/test_crown*.gd, test_ai_*.gd, test_cw_*.gd: 77) on the new code: failing ones are those known to fail
on main (test_ai_rush, test_ai_rush_followup, test_ai_wall_vs_rush, test_crown_dragoon_raid [plan], test_cw_ai,
test_cw_tier3) and test_cw_crate_build (the Clockwork's scaffold pictures: no computer's orders in it, fails with
`cwg:off` the same). test_crown_defence [muster] and test_crown_rider_screen's picket check failed once each and passed on
two reruns each (flaky, as noted before for test_crown_hold). No script errors.

## Claude's choices (for the owner)

1. **The guns coach's keep / set / pace rules are back ON against the Clockwork** (crown-rule-cleanup had cut them with the
   whole fight group). The cleanup measured them on top of a line that no longer formed there; with crown-micro-2's field
   line forming the waves again, a line without them is the owner's fault. The coach's other rules (the held line, the
   ramp, the guns' eyes, the defence's and posts' guns) and the screen stay cut there. `cwgkeep/cwgset/cwgpace:off` undo it.
2. **The men fall back to the guns** (not the guns hurrying up) when the enemy is near and the guns are 150+ px from their
   places: guns are slow and unlimbering takes 2.5 s; the line steps back to them. Against fast melee (Raptors) this is
   the riskier half: it fired once in 20 games v the Brood.
3. **A line waits at most 25 s for its guns**, then steps on as before (a stuck gun must not hold the wave forever).
4. **A lone gun goes back to its men (3+ within 1,600 px), else home** after 4 s alone (no soldier of its own within
   600 px) with an armed enemy within 900 px or an enemy building within 650. Against the Brood a gun sent home across
   Raptor ground still dies (12 died alone v 3, fewer lost overall): the alternative is to let it stand and fire to its
   end where it is. I kept it simple and the same in every matchup; one option is "not against fast enemies".
5. **The wave's strength counts fighters only** (guns and the Powder Wagon not counted): a wave under 6 supply of
   fighters is over and goes home with its guns.
6. **The hunt is for the Clockwork and the Brood**, not the Crown (the mirror's guns are the Crown's own job: its
   defence and push already meet guns). The Brood already hunted loose guns on its ground (AIBroodPunish); the new hunt
   adds guns standing off its base and its army.
7. **A gun's worth against its guard is half its price** (canister as the squad closes), the guard's full price; a
   battery is "thin" when its guard is worth at most the guns' own price; the squad is the fastest units first, worth 1.6
   times guard + half the guns, the whole free army if needed. Half seen in the fog, the guard may look thin: the squad
   goes, and turns back once it sees more than it is worth (the test's 10 Musketeers: 1 unit lost).
8. **The hunt reaches guns 760 px from its buildings** (a Field Cannon shells from 430: the base's raid ring is 330) or
   900 px from its free army; it leaves 1,500 px from its buildings, after 45 s, or 8 s out of sight.
9. **No balance number changed.** Measured to 15:00 only (the owner's ask); the outcomes are within the noise everywhere.
10. **After the games, one change to the hunt** (found by the test failing once in five): a squad thinned by canister on
    its way in turned back from guns with NO guard at all (the "too strong" check counted the guns themselves), and lost
    what it had sent. Now only a guard can turn a squad back (guns alone: it goes on; turning round in canister is the
    worst choice), and a squad has at least 4 units (was 3). The 164 games were played before it; test_crown_wave_guns
    passes 4 runs out of 4 after it.
