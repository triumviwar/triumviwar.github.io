# Money left in the bank, and gathering spots that flip-flop (job ai-float-posts)

The owner sent a replay on 3 December 2026: a Hard Brood playing the Spitter timing against a Hard Clockwork playing the Owl
raids, on Hollowfen, version 0.38.330. Two things went wrong on the Clockwork side, and the owner asked for both to be fixed
for all three factions.

1. Money left in the bank. From 4:54 to 6:42 the Clockwork kept saying "puts N idle cogs into 1 Clock Soldier", while its
   bank climbed from 680 to 2,220 cogs.
2. Gathering spots that flip-flop. From 8:09 to 9:27 the Clockwork changed its crank post eight times, and walked its
   Winders back and forth across the map.

Both are fixed for the Crown, the Clockwork and the Brood, each in a file of its own with thin hooks into the computers
(the ai-strays job is rebuilding how units get their jobs, so nothing here touches unit ordering). Two switches give the
old behaviour back for measuring: `float:off` for the spending rule, `posts:off` for the gathering spots.

## In short

- The Clockwork's bank in the owner's game: the same setup played again to 10:00 peaked at 2,406 cogs before and 1,241
  after; it sat over 1,000 cogs for 185 seconds before and 105 after; its army at 8:00 was worth 2,090 before and 2,885
  after.
- The crank post: in 18 games of written plans (the owner's matchup among them) it changed 142 times before and 30 times
  after.
- The Brood's biggest bank was not a spending fault but two older faults that leave her eggs waiting for a father: a Sire
  with no room for his nest beside her, or a Sire gone out with a wave. In one Brood mirror (Hollowfen, seed 1104) the
  peaks were 8,775 and 4,258 food before, 1,964 and 1,690 after. Over all the measured games the Brood still banks more
  than the others: its army is limited by eggs, not by food.
- The Brood's staging point changed 210 times in 36 games before and 123 after.
- Results of the games: no change beyond the noise in any pairing.

## Fault 1: money left in the bank

### Why it happened

**The Clockwork.** Its written openings (the Owl raids, the Springer timing, the Heavy Works push and the others) own all of
its production until their last step. While a step waits for Tension (the Owl raids wait for Swifts and Owls, which cost
Tension), the cogs pile up. The only rule that spent them was "the bank works": every 15 seconds, each Light Works with an
empty queue trains one Clock Soldier. The Owl raids have one Light Works, so that was one Clock Soldier every 15 seconds,
about 280 cogs a minute, against an income of well over 1,000 a minute. Nothing built a second Light Works or a Mainspring
for more Tension until the opening was over, and the opening was waiting for the Tension. In the owner's game it even said
so: "waits on Tension with 1,093 cogs free".

**The Crown.** In the measured games the Crown seldom banked much before its supply cap. Its own rules already build more
Barracks with money in the bank, and train from them. Most of its big banks came at 200 of 200 supply late in the game,
where nothing more can be trained. It banked between 1,000 and 3,000 gold for short stretches in the middle game, which the
new rule now spends.

**The Brood.** The Brood has no production buildings: every warrior is an egg laid by the Mother, so food turns into an
army only as fast as eggs come. The measured games found two older faults that leave her eggs waiting while the food piles
up:

- **A Sire with no nest.** A father must be rooted beside the Mother for her to lay eggs of his line. The Mound Turtles
  rooted round her for supply can take every spot in his range, and then he stands uprooted beside her for minutes. In one
  Brood mirror her clutch was full (15 of 15 eggs) from 8:30 to 12:30 with 2,000 to 8,700 food banked, every egg refused
  with "needs the Tyrant Sire rooted beside the Brood Mother". The wr1000 Clockwork v Brood job found the same fault and
  wrote a cure (`wkbsire`: a supply turtle gets up to make room), but left it off.
- **A Sire out with a wave.** In the Brood mirror a wave at the supply cap takes the Tyrant Sire along; when that wave is
  beaten and the supply is free again, the eggs wait for him to come home.

On top of that, the Brood's maturing (young warriors growing into their mature form, which costs food) stops at half of
each kind, two a think, and the Mother's growth waits for its plan time.

### The fix: one shared spending rule (scripts/ai_float.gd, AIFloat)

Every computer runs it at the start of each think, on Normal and Hard. Easy keeps its old ways on purpose, and campaign
missions and the practice player are left as they were.

- **The free money** is the bank less everything its plan is saving for: a new hall, the next step of a written build, the
  heavy machine it is saving for, a new hall's wall pieces, the siege plan's next gun, the Brood Mother's growth, a lure,
  a morph. Nothing that is planned is ever spent by this rule.
- **The sensible level** for the game time is 400 at 4:00, 50 more a minute, at most 1,000. Before 3:00 nothing happens,
  because the openings are written to the coin.
- When the free money has stood over that level for 12 seconds, it spends down to about 60 percent of the level, in this
  order:
  1. **More units from every idle production building**, its queue filled to 2, with whatever unit the army already has
     most of there (so the plan's mix holds). The Crown trains musket men only with powder in the bank for their shots.
     The Clockwork never trains Tension units this way: its float is cogs, and Tension belongs to its plan. (In the first
     version it trained Swifts from the Aviaries and ate the Owl raids' Tension.)
  2. **Another production building** when every one of its soldiers' buildings is busy and the bank still grows over 30
     seconds: a Barracks for the Crown (up to 8), a Light Works for the Clockwork (up to 8), one at a time, two at a time
     when the bank is over twice the level. The Clockwork short of Tension (under 150) with a Clocktower that has no
     Mainspring builds the Mainspring first.
  3. **Supply ahead**: its own supply building when it is within 6, plus 2 for each production building, of its cap.
- **The Brood** spends its food on warriors from any eggs in the clutch, then matures its young at home past its own
  half-and-half limit (4 a think at most). With the clutch empty it grows the Mother to her next stage out of the plan's
  time, or starts one of her own researches (never a Sire's: a Sire researching fathers no eggs). And for the two faults
  above: with at least 6 eggs waiting and no father beside her, a Sire out with a wave and not in a fight is called home
  (once a minute at most), and a Sire with no nest gets one by the wkbsire cure, in every matchup, but only while the
  food piles up.

The match log says what it did, at most every 30 seconds: "float: 1,259 free over a level of 479: 70 into units from its
producers", "the bank keeps growing with every producer busy: another Light Works", "cogs pile up while Tension is short:
a Mainspring", "the Tyrant Sire leaves the wave to father them".

## Fault 2: gathering spots that flip-flop

### Why it happened

**The Clockwork's crank post** (where the Winders wind and mend the Owls between raids). When an enemy found the post, it
picked a new one. If the new post was close, the Winders went home for 40 seconds first; if it was far, they went straight
to it, and the next enemy seen there moved it again at once. That is the eight moves in 78 seconds of the owner's game.

**The Brood's staging point** (where its army at home waits). It switches between three places: by the grubs when riders
are about, at the natural while the alarm is on, and in front of the Mother otherwise. The alarm and the riders' sightings
come and go, so the point went back and forth. In one Brood v Crown game it moved 22 times.

**The Clockwork's resting spot on its gears** is picked again every 30 seconds or when a hall comes or goes; it moved
about 5 times a game, mostly for real reasons. **The Crown's home rally** (or the gate post of its walled natural) moved
once or twice a game. **Worker rally points**: the computers set none on their buildings, so there was nothing to fix.

### The fix: one shared helper (scripts/ai_posts.gd, AIPosts)

Every gathering spot goes through it. A new spot replaces the old one only when:

- the old spot has stood for at least 45 seconds, and
- where the picker gives scores (the crank post does), the new spot is at least 25 percent better,

unless the old spot is unsafe (the picker says so: enemies at it, a new threat) or gone (no building of ours within about
28 tiles of a home spot). A spot that moves less than 3 tiles is the same spot.

For the crank post: if the enemy finds it again within 45 seconds of the last move, the Winders run home for 40 seconds
instead of walking to another far post. For the Brood's staging point: a NEW threat (riders appear, the alarm sounds, a wave
goes out) still moves it at once; going back to the quiet spot waits the 45 seconds.

## What was measured

All games were Hard against Hard, to 15:00, with paired seeds: the same games once with both switches off (the old
behaviour) and once with the new rules.

- **The OPTIMAL games**: every pairing including the three mirrors, on three of the parity maps (Hollowfen, Greenhold,
  Dune Sea), each game twice with the sides swapped, so every faction played each start spot once a map: 36 games a side,
  the qa-matches seeds.
- **The plan games**: the owner's matchup (Brood Spitter timing v Clockwork Owl raids), the Clockwork's Springer timing v
  the Crown OPTIMAL, and the Crown's Siege push v the Brood OPTIMAL, on the same three maps, both spots: 18 games a side.
  OPTIMAL seldom picks the written plans that floated in the owner's game, so these games were added.

The FLOAT COUNTER (in tools/qa_match.gd, written to result.json) counts, from 3:00 on, the seconds a side's bank stood over
500, 1,000 and 2,000, over the sensible level, and over 1,000 while not at the supply cap (when units could still be made),
and the bank's peak. Each computer's post changes are counted too, with both switches on or off.

### The bank (seconds over 1,000; seconds over 1,000 off the supply cap; the peak; averages per side)

| | OPTIMAL games before | after | plan games before | after |
|---|---|---|---|---|
| Crown | 44 s; 25 s; 1,501 | 17 s; 14 s; 1,148 | 52 s; 18 s; 2,175 | 59 s; 20 s; 3,116 |
| Clockwork | 21 s; 0 s; 1,479 | 20 s; 0 s; 1,525 | 103 s; 97 s; 1,717 | 44 s; 44 s; 959 |
| Brood | 157 s; 122 s; 4,081 | 137 s; 104 s; 3,132 | 168 s; 101 s; 3,142 | 122 s; 72 s; 2,759 |

- The Clockwork in the OPTIMAL games hardly banked at all, before or after: its OPTIMAL plan plays the shared rules, which
  already spend. In the written plans its time over 1,000 more than halved, and its peak almost halved.
- The Crown's remaining banks are mostly at its supply cap of 200 late in the game (in the plan games its peaks, 2,000 to 10,000 gold,
  are all at 194 to 200 of 200 supply in the last minutes, a Crown ahead of the Clockwork). The rule does not spend at the cap: nothing can be trained there.
- The Brood still banks the most. Its army is limited by eggs, not food, and most of its bank comes after a lost army or
  at the supply cap. The two father faults were the worst cases and are cured while it floats.

### Post changes (summed over the games)

| | before | after |
|---|---|---|
| Clockwork crank post (plan games) | 142 | 30 |
| Brood staging point (OPTIMAL games) | 210 | 123 |
| Brood staging point (plan games) | 47 | 43 |
| Clockwork resting spot (OPTIMAL games) | 129 | 130 |
| Crown home rally (OPTIMAL games) | 17 | 16 |

The resting spot and the Crown's rally did not flip-flop before (a change every few minutes, nearly all of them for a new or
lost hall), so the helper changes little there. It refused 41 and 20 changes there in the after games.

### Economy, army and results

Income by 12:00 and army at 12:00, averaged per side, OPTIMAL games, before and after: the Crown 15,900 and 14,848 income,
army 1,881 and 1,864; the Clockwork 18,793 and 18,748, army 3,353 and 3,551; the Brood 16,242 and 16,166, army 2,437 and
2,500. In the plan games: the Crown 15,370 and 15,803, army 2,274 and 2,385; the Clockwork 16,985 and 16,558, army 2,618
and 1,974; the Brood 15,876 and 16,033, army 2,353 and 2,723.

Results, scored for each game from the first-named faction's side (won 1, clearly ahead at 15:00 a half, even 0, and the
same negative for the other side), paired after minus before, 6 games a pairing:

- Crown v Brood -0.08, Crown v Clockwork -0.08, Brood v Clockwork +0.08; the mirrors (spot A's side): Crown +0.25, Brood
  +0.25, Clockwork +0.83 (t 2.3: in a mirror this only says spot A did better in the after games).
- Plan games: the owner's matchup +0.25 for the Brood, the Springer timing -0.08 for the Clockwork, the Siege push 0.

With 6 games a pairing none of these is more than noise. Honest reading: the rules do what they were made for (less money
in the bank, fewer moves), the armies are about the same size, and the results did not move. The Crown's income at 12:00
was 2 to 12 percent lower in the after OPTIMAL games, in all three of its pairings (7 percent on average); with 6 games a
pairing that is within the noise too, but it is worth watching. The Clockwork's army at 12:00 in the plan games was smaller
after (2,618 before, 1,974 after), mostly in the owner's matchup, where the Brood now lays from its waiting eggs: the Brood's
army there was bigger after.

## AI tests

All 108 AI tests of the job's list were run on the new code (tools/test_ai*.gd, test_crown*, test_cw*, test_clockwork*,
the Brood tests, test_scout_deny, test_clock_ai*): 94 passed. The 14 that did not were run again with `float:off posts:off`
(the old behaviour):

- 10 fail the same way with the switches off, so they are not from this job: test_ai_wall_vs_rush, test_brood_fix3,
  test_brood_new_defence, test_clockwork_builds_a (its rush check), test_crown_dragoon_raid (its [plan] check, known),
  test_cw_ai (the roster setting), test_cw_crate_build, test_cw_heavy, test_cw_militia, test_cw_tier3.
- 4 are flaky: test_ai_brood (its stage-3 time, known), test_clockwork_owls and test_cw_army passed when run again on the
  new code; test_ai_rush failed and passed both with and without the switches (known).

test_scout_deny, test_brood_punish and test_brood_finish pass.

## Claude's choices (for the owner to confirm)

1. The sensible level: nothing before 3:00; 400 at 4:00, 50 more a minute, at most 1,000. The rule waits 12 seconds over
   it before acting, and spends down to about 60 percent of it.
2. Queues are filled to 2, with what the army already has most of at that building. A building with nothing of that kind
   trains its cheapest unit.
3. The Clockwork's float never buys Tension units: Tension is its plan's own. When Tension is short it builds a Mainspring
   instead.
4. New production buildings are only the Crown's Barracks and the Clockwork's Light Works, at most 8 each, one going up at a
   time (two when the bank is over twice the level), at least 45 seconds apart (22 when rich).
5. The Crown trains musket men from this rule only with 20 or more powder in the bank, so none come out with the bayonet
   alone.
6. At the supply cap the rule does nothing: the bank grows there, and each faction's own rules decide about research and
   halls (the Crown's bank rule, the Clockwork's late macro).
7. The Brood: eggs first, then maturing past its half-and-half limit, then the Mother's growth out of her plan's time, then
   one of her own researches. The Sire's nest cure (wkbsire) runs in every matchup, but only while the food piles up and 6
   or more eggs wait; the owner may want it on all the time, since a Sire with no nest is a fault whether or not food piles
   up.
8. A Sire is called home from a wave only when 6 or more eggs wait, the supply is not near the cap, and he is not in a fight;
   once a minute at most.
9. A gathering spot stands at least 45 seconds; a scored one must be 25 percent better; a move under 3 tiles is no move;
   a home spot is gone when none of our buildings (or the Brood's rooted creatures) stands within about 28 tiles.
10. The Brood's staging point moves at once only when a new threat starts (riders, the alarm, a wave going out), not for
    every move of the riders it guards against.
11. Not on Easy, not in campaign missions, not for the practice player (BenchHuman).
12. Worker rally points: the computers set none, so the helper is not used for them.

## Files and switches

- scripts/ai_float.gd (AIFloat): the spending rule and the float counter. Hooks: AI._tick_ai and AIBroodNew._tick_ai call
  AIFloat.tick at the start of each think. Switch `float:off`.
- scripts/ai_posts.gd (AIPosts): the gathering-spot helper. Hooks: the Clockwork's crank post (ai_cw_builds_c.gd), its
  resting spot (ai_cw_army.gd), the Crown's home rally (ai.gd, the army's rally and the finisher's guard), the Brood's
  staging point (ai_brood_new.gd). Switch `posts:off`.
- scripts/ai_wr1000_clockwork_brood.gd: sire_room takes a `force` flag (the float rule's use of the nest cure).
- tools/qa_match.gd: result.json "float" (the counter), "posts" (changes and refusals by spot), "float_ai" (what the rule
  did).
- tools/study/ai_float_posts.py: `run old|new|pold|pnew [--maps ...] [--set plans]` and `table ARM ARM`. Data in
  docs/ai_float_posts/data/ (old, new; pold, pnew for the plan games; new_v1 is the first version, before the father fixes
  and the cog-only rule, kept for the record).

## Notes

- tools/i18n_build.py stops on main with "duplicate key with a different text: COPY LOG" (91_menu_scheme.txt), from before
  this job, so scripts/lang/patch_pt.gd and patch_es.gd were not rebuilt here; the patch note is in
  tools/i18n/patch/notes.txt and the merge rebuilds them.
