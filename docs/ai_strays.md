# AI strays: one territory map and one unit manager (job ai-strays, 2026-12-03)

The owner keeps seeing the computer do "stray" things: two Clock Soldiers chasing one grub across the map, the Brood
ignoring two loose soldiers by its ground, a winning Brood army standing grouped in one spot. Single fixes landed
(0.38.337 the scout rein-in, 0.38.338 brood-punish, 0.38.342 brood-finish), but the cause is structural: the
computers are many separate parts (waves, defence, harass, scout-deny, finishers, coaching rules) that each grab units,
and nothing owned the question "where is this unit, and should it still be there?". The owner said yes to fixing it
properly. This job did it in four steps: measure first, then one shared territory map, then one unit manager, then
measure again with the same games.

Short version: the structure is built and on by default, the old behaviour is the match switch `strays:off`, and the
measurement says the computers' real strays were already rare after the three single fixes (about one unit-minute in a
twenty-minute game), so the new code changes neither the stray count nor the results beyond the noise. What it gives is
a place where every future "this unit should not be there" rule goes, instead of a new part with its own distances.

## 1. The stray detector

`tools/stray_watch.gd` runs inside every study game (`tools/qa_match.gd` writes its report as `strays` in
result.json). Once a second it looks at every computer unit and counts the unit-seconds it spends in six kinds of stray,
a kind counted only once it has lasted its least length:

- **idle in the open** (20 seconds or more): a fighting unit standing still, away from every building or rooted creature
  of its side (14 tiles), not with four of its own fighters, no enemy in reach.
- **lone and far** (15 seconds): a fighting unit on the move with at most one friend within 10 tiles, more than 40
  tiles from home.
- **ignored enemy** (3 seconds): a fighting unit standing (idle, holding or working) with a ground enemy in its reach and
  no target.
- **intruder** (20 seconds): an enemy fighter of a small group (worth 400 or less) standing on this side's ground, seen,
  none of this side's fighters within 12 tiles, while this side's army is worth twice the group.
- **waiting while ahead** (30 seconds): the side's army worth twice the enemy's and at least 1,500, after 8:00, with 70%
  of it standing still.
- **idle worker** (10 seconds): a worker idle and standing.

To say WHICH part of the computer caused a stray, every unit now carries a cheap tag: the computer part that gave its
last order (`Unit.src`, set from `Game.ai_src` in every order: the parts set the tag as they run, like "army/wave",
"scout_deny", "brood/punish", "crown_hold"). "unit" means the unit's own logic gave the order. The tag decides nothing.

The study (`tools/study/ai_strays.py`): Hard OPTIMAL against Hard OPTIMAL to 20:00, all six pairings (the three cross
pairings and the three mirrors) on the six parity maps, 36 games an arm, the start spots split evenly (each faction of
a cross pairing plays each spot three times). The "after" arm plays exactly the same seeds. Both arms ran from frozen
copies of the code, so nothing edited during the run reached a game.

## 2. What the detector found (the baseline, main as it was)

Full tables: `docs/ai_strays/baseline.md`. Per computer side in a game, on average:

- **Idle workers are by far the biggest number** (815 unit-seconds a side-game), and almost all are spare hands, not
  lost ones: the Clockwork's Winders standing at home with nothing to wind or build (about 110 Winder-seconds a minute),
  Brood grubs when every Rootmaw has its full crew, and Crown labourers of a side that has lost its halls. Workers
  already go back to work by themselves when there is a free post (the WORK autocast); these have no post to go to.
- **Lone units far out** come next (104), and nearly all are on a far errand on purpose: the Crown's rider scouts (the
  "crown_hold" part, 2,709 of about 7,500 unit-seconds in all), the Clockwork's push, the finishers, the harass, the raids.
  These parts own their risk and end their own errands.
- **Intruders** (39): small enemy groups standing on a side's ground unanswered. Most are Brood Raptors of a wave
  standing in the Crown's ground while the Crown holds behind its wall (its doctrine: hold the top against a force it
  can't beat in the open), and in the Brood mirror.
- **Ignored enemies** (20): mostly units that CAN'T hit what stands next to them: Clockwork Swifts and Brood
  Pterodactyls and hatchlings next to ground units, Mortars inside their least range, guns limbered, a Musketeer out of
  powder. These are mostly the detector's own false alarms (it does not ask whether the unit can hit the enemy).
- **Idle in the open** (14): mostly the Crown rider screen's forward picket (on purpose) and a few Clockwork Swifts left
  standing where a scout-deny hunt ended (a real orphan: nobody sent them home).
- **Waiting while ahead**: almost never (one case of 34 seconds in 72 side-games). The finishers of 0.38.212 and
  0.38.342 fixed the owner's "winning army standing in one spot".

Taking out the strays that are a part's purpose (a far errand, a post), what is left (the **orphans**: nobody's job)
was 72 unit-seconds a side-game: about one unit for one minute in a twenty-minute game. Most of it was in Crown v Brood
(222, the intruders above) and Clockwork v Crown (138).

## 3. The territory map

`scripts/ai_territory.gd`, `AITerritory.of(game)`: ONE map for the whole match, every computer reads it.

- Each side's **home points**: its standing buildings, its rooted Brood creatures and its Brood Mother (and, for the
  scout-deny, its building sites too). Refreshed every half second.
- `home_dist(team, point)`: how far a point is from that side's nearest home point.
- A **grid** of cells four tiles wide, refreshed every two seconds: for each side every cell is MINE (within 14 tiles of
  its home), THEIRS (within 14 tiles of an enemy structure it has SEEN: no knowledge through the fog), FRONT (both
  sides near their own), or OPEN.

Moved onto it: the shared `AI._home_dist` (used by the harass's adoption, the Clockwork army's leash, the detachments,
the gun danger check), the scout-deny's base (its leash and rein-in), and the Brood punish's ground. For the Crown and
the Clockwork the distances are exactly what they were (`tools/test_ai_territory.gd` checks it). One real change: the
Brood, which has no buildings, had no home at all for the shared rules (its distance home was "infinite"); now its
Mother and rooted creatures are its home.

## 4. The unit manager

`scripts/ai_units.gd`, `AI.um()`, one for each computer, looked at once a second:

- **Jobs with an end.** A part that takes a unit for a job tells the manager (`take(unit, part, ends)`): the job's end is
  written down with it: a time, a target (the job ends when it dies), a leash (tiles past home on the territory map),
  a goal point (arrived). When the end comes the manager ends the job itself, calls the part's own let-go, and gives the
  unit its next job: back to the army's gathering point. A unit has ONE job: a second part's `take` is refused while
  another part has it. Every job ends after three minutes at the latest. Moved onto it so far: the scout-deny's hunters
  (end: the scout, its leash, its time) and the Brood punish's squads.
- **No unit without a job.** Every fighter not on a job and not held by a part is looked at: one standing alone out in
  the open (not at home, not with four of its own, no enemy in reach, not on a post like a scout's lookout or the rider
  picket) for 12 seconds is sent home; one on a small job (not a wave, push, raid, harass, scout or finisher) chasing a
  unit into enemy ground or 40 tiles out is called home after 8 seconds.
- **The intruder is answered.** A small enemy group standing on its ground for 12 seconds, seen, nobody of ours near it
  or after it, and no part already hunting it: the nearest free fighters at home worth one and a half times the group go
  at it (the job ends when the group dies, leaves, or after 45 seconds), then home.
- **Idle hands.** A Brood grub idle 12 seconds with no enemy near goes to the nearest Rootmaw with room in its crew.
- The parts that pick up loose units (the harass's adoption) leave a unit on the manager's books alone.

Not in a campaign mission, not for a benchmark player, not Easy, not a peaceful computer. `-- strays:off` plays as before
(the older 0.27.0 study switch that had that name is now `strays027:off`).

What is NOT done yet, honestly: most parts still keep their own books (the waves, the defence, the harass, the raids,
the pushes, the finishers); the manager reads those books to know a unit is busy, rather than the parts asking it. The
two parts moved over show the pattern; moving the others is now a small, safe step each, one part at a time.

## 5. Before and after

The same 36 games with the territory map and the manager on (`docs/ai_strays/after.md`). Paired side by side, 72
side-games:

| kind | before | after |
|---|---|---|
| idle in the open | 14 | 18 |
| lone and far | 104 | 102 |
| ignored enemy | 20 | 13 |
| intruder | 39 | 43 |
| waiting while ahead | 0 | 2 |
| idle worker | 815 | 1,147 |
| orphans (nobody's job) | 72 | 70 |

None of these moved beyond the noise: the orphans are 26 side-games better and 28 worse (paired t -0.1). The idle
workers' rise sits in a handful of Crown mirror games where one side lost its halls and its labourers had nowhere to
work; the same games are not the same games twice (a tiny change early makes a different game by minute five), so a
few long tails swing these means.

What the manager did in those 36 games: it answered 179 intruders with 589 units, could not answer 420 more (not enough
free fighters at home), ended 581 jobs (mostly the answers' and the scout-deny's), sent 6 units home from the open and
called 2 home from a chase, and sent 18 idle grubs to a Rootmaw. The few "send home" calls are the honest measure of
how rare true orphans have become: the parts already bring nearly everything home.

**Outcomes** (score = income plus twice the army at the bell, as the win-rate studies): no pairing changed beyond the
noise (every paired t between -0.5 and +0.5). Crown v Brood: before 4 lost and 2 trailing at the bell, after 1 won, 4
lost, 1 trailing. Crown v Clockwork stayed the Crown's (before 3 won, 2 leading, 1 trailing; after 3 won, 1 leading, 1
even, 1 trailing); the mirrors stayed even.

**The AI tests**, run on the new code (82: every tools/test_ai*, test_scout_chase, test_scout_deny, test_brood_punish,
test_brood_finish, every test_crown* and test_cw*, the Brood tests): all pass except the ones that fail on main too,
checked by running each of them on a frozen copy of the old code: test_ai_rush_followup, test_ai_wall_vs_rush,
test_brood_new_defence (the rooted-muskets case), test_crown_dragoon_raid [plan], test_cw_ai (the shelved Line roster),
test_cw_crate_build (the scaffold art), test_cw_heavy, test_cw_militia and test_cw_tier3 (the shelved Line).
test_ai_brood's bank check failed once and passed on the rerun (known flaky). New tests: tools/test_ai_territory.gd and
tools/test_ai_units.gd (a unit left in the open gets home, a chase into enemy ground ends, an intruder is met, one job a
unit).

## 6. Claude's choices for the owner

1. **The manager is ON by default**, though it measured no gain: it costs nothing measurable in results, and it is the
   structure you asked for. `strays:off` turns it off.
2. **Far errands are not strays.** The rider scouts, the pushes, the raids, the harass and the finishers send units far
   on purpose; the manager leaves them to their parts. The detector still counts them (they are most of "lone and far")
   but the "orphans" number leaves them out. If you see a rider scout or a harasser go too far, that part's own leash is
   the place to fix.
3. **Posts are not strays** either: the scouts' lookouts, the Brood's pickets, the Crown rider screen's forward picket
   (that last one stands out in the open for two minutes at a time late in the game: say if you want it closer).
4. **The intruder rule answers with one and a half times the group's worth** from the fighters at home, and only when
   that many are free: in the Crown v Brood games it often had too few (the Crown keeps its army behind its wall by its
   own doctrine).
5. **Spare workers are left as they are.** Most idle workers are the Clockwork's Winders with nothing to wind or build,
   and grubs beyond what the Rootmaws can take. That is the computers training more hands than they have posts: an
   economy question, not a stray. A proposal: the Clockwork computer sends its idle Winders to escort the army (they wind
   and mend it), or trains fewer; the Brood stops laying grubs when every Rootmaw is full.
6. **The detector's "ignored enemy" overcounts**: it does not ask whether the unit can hit the enemy next to it (flyers
   that hit only flyers, a Mortar inside its least range, a limbered gun, a Musketeer out of powder). I kept it as it
   was so the two arms are counted the same way; a later run should use the unit's own can-hit check.
7. **Next steps**, one part at a time, each measured: move the harass, the raids and the waves onto `take`/`drop` (their
   ends written down); then let the manager hand out the free units (the wave, the defence and the guards ask it instead
   of filtering the army list themselves).

## Files

- `scripts/ai_territory.gd` the territory map; `scripts/ai_units.gd` the unit manager; `scripts/ai.gd` (the order tag
  `_tg`, `um()`, `_home_dist`), `scripts/unit.gd` (`src`, `note_src`), `scripts/game.gd` (`ai_src`); tags in
  `ai_crown.gd`, `ai_clockwork.gd`, `ai_brood_new.gd` (and its `idle_worker_job`); `ai_scout_deny.gd`,
  `ai_brood_punish.gd`, `ai_harass.gd` ask the manager.
- `tools/stray_watch.gd` the detector; `tools/study/ai_strays.py` the study (`run`, `report`, `pair`, `examples`);
  data `docs/ai_strays/data/base/` and `docs/ai_strays/data/on/`; tables `docs/ai_strays/baseline.md`, `after.md`.
- Tests `tools/test_ai_territory.gd`, `tools/test_ai_units.gd`.
