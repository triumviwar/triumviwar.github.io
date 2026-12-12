# Worker defence (job ai-worker-defence)

The owner's game, 11 December 2026: a Hard Crown computer lost three Labourers, one after another, to one Brood grub
by its Town Hall. The Crown had seven soldiers somewhere else. The owner: "this shouldn't be possible".

## The cause

Workers never hit back by themselves. A worker only fights when something tells it to.

And no part of the computer told them to, because an enemy worker was nobody's business:

- The worker safety (AI._worker_safety) only counts armed soldiers as raiders. A grub is a worker, so it was not a raid.
  The workers did not fight and did not run either.
- Its rule for an unarmed intruder (two hands go at it) only runs while the computer has fewer than three soldiers.
  The Crown had seven.
- The scout-deny only sends workers before 7:00. Later it sends soldiers, but only ones fast enough to catch the
  intruder. Musketeers are too slow for a Labourer, so against an enemy Labourer nobody was sent at all.
- The unit manager's answer to an intruder only counts soldiers, and waits 12 seconds.

So the grub bit one worker to death, walked to the next, and so on.

## What changed

A new part, scripts/ai_worker_defence.gd, run by every computer (the Crown, the Clockwork and the Brood), every half
second. It does what a good player does:

- When an enemy is attacking one of our workers at work, and the enemy group there is small (worth about two workers or
  less, no shooters, no flyers), the worker being bitten hits back. The nearest other workers join it until they are
  clearly stronger: three times as strong if enough are near, at least one and a half times. Two to five workers go.
  Everyone else keeps working.
- If the workers near it cannot win, nobody is sent to die. The old worker safety still runs them out of reach of a
  Raptor pack or riders.
- If the attacker is a real soldier (a Raptor, a rider), one of our soldiers that can hit it is also sent, the nearest
  free one within 30 tiles, whatever the attacker is worth. It goes through the unit manager, so it is called back
  when the job ends.
- The workers go back to their farm, building site, press or Rootmaw when the attacker is dead, when they are 8 tiles
  from where they started, or after 25 seconds. They never chase out of the base.
- The worker that was building stops building to fight, and goes back to its site afterwards.

Rules kept as they were: the Brood never goes after riders with its grubs (its own anti-rider rules handle riders),
the scout-deny's hunters and the computer's scout are left alone, and the unit manager owns the soldier it sends.

The switch: `-- workerdef:off` plays as before. It is on for Normal and Hard. Easy keeps the old way: Easy is meant to
be beaten, and a sloppy economy is part of that.

The match tool (tools/qa_match.gd) now writes what the part did into result.json, under scouting, "worker_def".

## Tests

tools/test_ai_worker_defence.gd. Each case starts a Hard computer, lets it build for a while, sends its army out (or
keeps it 14 tiles away), moves the clock past 7:00 (so the scout-deny no longer sends workers), and drops an intruder
next to a busy worker. The intruder keeps biting the next worker when one dies, as the owner's grub did.

Workers lost, before (switch off) and after:

- Crown against one grub: 2 before, 0 after. The grub dies.
- Crown against one grub, army 14 tiles away: 1 before, 0 after.
- Crown against one enemy Labourer: 4 before and the Labourer lived; 0 after, and it dies.
- Crown against one Raptor: 0 before, 0 after; now two workers and one soldier go at it.
- Crown against ten Raptors: 4 before, 4 to 5 after; no worker is sent at the pack in either.
- Clockwork against one grub: 0 before, 0 after (its soldiers got there; now its Winders hit back too).
- Brood against one grub: 4 lost before and the grub lived; 1 after, and it dies.

Other tests, all passing with the change: tools/test_ai_worker_safety.gd, tools/test_scout_deny.gd,
tools/test_ai_units.gd. (There is no tools/test_ai_strays.gd; test_ai_units is the unit manager's test.)

## Games

MATCHES_PLACEHOLDER

## Choices for the owner to check

1. Easy is left out. If you want Easy to defend its workers too, it is one line (on_for's difficulty check).
2. The hands fight only when clearly stronger: three times on paper, or one and a half with every worker near counted.
   A single Raptor gets two or three workers and a soldier. A pack gets none: they run.
3. A "small" group is worth 120 or less. Bigger groups are left to the worker safety and the defence, as before.
4. Workers on their way to work far from home (an expansion's Rootmaw, a new hall's site) also defend themselves. The
   computer's scout on its trip does not: it runs, as before.
5. The soldier sent may come off a post at home for up to 30 seconds. Soldiers on a wave, a raid or another part's job
   are never taken.
