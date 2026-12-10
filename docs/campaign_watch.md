# Campaign watch: the computer plays a mission (job campaign-watch, Dec 2026)

The owner decided (Dec 2026) that the computer should be able to play campaign missions. Three things came out of it:
WATCH on a mission's briefing, a hand-over in the match menu, and computer seats in online campaign rooms.

## What was built

### The campaign pilots (one copy of each mission's play)

Every mission's balance sim (`tools/sim_campaign_<x>.gd`) had a small bot that played the mission's jobs: escorts, a
STAY at a door, nets, cages and carts, captures, fires, the fights. That play now lives in the game itself:

- `scripts/campaign/campaign_pilot.gd` (CampaignPilot): the base. `think(g, r)` gives the orders, `step(g, r)` calls it
  every `every` seconds of match time, takes a choice's default the moment one is offered to its side, and calls
  `prepare(g, r)` once first. `sides` lists the sides a pilot can play (empty = only the mission's default solo side).
  `CampaignPilot.for_mission(id)` / `has_pilot(id, side)`.
- `scripts/campaign/pilots/<mission id>.gd`: 22 pilots (p01_leaf, a01-a07, b01, c01, d01-d11, e01). Each is the sim's
  play moved over word for word (its helpers, its state, its option switches such as `careless` or `lazy`), with a
  `think()` that makes the same call the sim made. Pilots with a mirror side: a02 (guild, machine), a03 (party, nest),
  a05 (expedition, creatures), d02 (exodus, commissary), d03 (stock, commission), d05 (crown, swarm), d06 (brood,
  fazenda), d08 (barra, swarm), d10 (column, swarm), e01 (column, fire).
- The sims now call `pilot.think(g, r)` (and `pilot.prepare` for a01's riders' round); their reporting, their arguments
  and their choice answers stay in the sims. They still run as before (checked: a01, d06, e01, m1 to 2:00).
- The moving was done by a script (a scratch tool, not kept): every function of a sim except `_initialize`, `_run` and
  the screenshot ones moved, with every variable and constant they read; the sim's own code refers to them as
  `pilot.<name>` / `Pilot.<NAME>`.

### CampaignAutopilot (the computer has a side)

`scripts/campaign/campaign_autopilot.gd`: one node on the Game for each side the computer plays.

- `CampaignAutopilot.of(game, side)` / `set_mine(game, on)` / `playing(game)`.
- With a pilot that knows the side: the pilot plays it. Without one: the side's teams get the ordinary skirmish computer
  (Hard, Balanced), which fights but may not do the mission's tasks.
- On this machine's side: `Game.autopilot` and `MissionRun.autopilot` are on. `Game.controlled_team()` is -1, and
  `Game.net_forward` / `net_set` drop anything the person's own input sends (the same trick a mixed replay uses), so
  you can click, select and read cards but give no orders. The camera is the spectator's director locked on your side
  (with your side's eyes, never the whole map); L frees it and locks it again. A strip at the top says THE COMPUTER IS
  PLAYING YOUR SIDE and has a TAKE CONTROL button.
- `MissionRun.pilot_secs` counts the match seconds the computer had this machine's side.
- A choice offered to a side the computer plays takes its default at once (MissionRun.offer_choice).

### WATCH (solo)

On the briefing, beside START: **WATCH**. It starts the mission with `campaign.watch` in the setup;
`MissionRun.watch_start` is set and the computer has your side from the first second. A mission whose pilot doesn't know
the side you picked shows "The computer may not finish this mission's tasks." under the buttons. In an IRONMAN campaign
there is no WATCH button, only a line saying so.

### LET THE COMPUTER PLAY / TAKE CONTROL (the match menu)

In a campaign mission (not a lesson, not watching computers or a replay, not an online guest, not IRONMAN) the match
menu has **LET THE COMPUTER PLAY** (asked first: "If it plays a quarter of the mission or finishes it, the mission
doesn't count.") or, while it plays, **TAKE CONTROL**. TAKE CONTROL is also on the strip at the top.

### Computer seats in online campaign rooms

In a campaign room (co-op or versus) the host has **COMPUTER PLAYS** / **A PERSON PLAYS** beside each seat
(`NetLobby.set_cpu(i, on)`, the slot's `cpu`).

- **The host's seat**: the host's machine plays it with the pilot (the setup carries `host_cpu`), the host watches.
- **The friend's seat**: a friend who sat there becomes a watcher (an online spectator; spectators are allowed in a
  campaign room only while a seat is the computer's). What plays it (`NetLobby._campaign_slots`):
  - on the other side (versus) when the mission's pilot knows that side: the pilot, run by the host (slot `who` =
    "pilot": a player team with nobody at it; `Main.start` attaches the CampaignAutopilot);
  - otherwise the team plays as it does when the host's side is played alone: the mission's own script, or its
    computer (`Campaign.solo_control` for the host's side). That is the co-op ally in every co-op mission (all are
    "script" in solo) and the versus enemy in missions whose pilot plays one side only.
- Both seats the computer's: "watch with a friend".
- A seat set back to A PERSON PLAYS gives it to the first watcher.

## The rules (what counts)

- **A run begun with WATCH never counts**: no win recorded, no unlock, no flags, no achievements, no hub purse, no
  mission saves or checkpoints (your own CONTINUE / SAVE / CHECKPOINT of that mission are left alone, not even cleared).
  The end panel says "Watched: the computer played this run, so nothing was recorded." PLAY AGAIN watches again.
- **A run you play counts if you finish it in control and the computer had your side for less than a quarter of the
  match** (`MissionRun.counts()`: `PILOT_SHARE` 0.25 of the match clock). Ended with the computer in control, or a
  quarter or more played by it: nothing recorded, and the end panel says which.
- While the computer has your side nothing is saved (no autosave, no SAVE, no checkpoint) and nothing it does counts
  toward achievements (Achievements._tr is empty while `autopilot` is on). Saves made after you took control keep
  `pilot_secs` (it is in MissionRun.SAVE_KEYS), so a reload doesn't wipe the share.
- Online: a person who played their own seat gets the normal record (co-op win, the mission's credit) on their own
  machine; the host's seat played by the computer records nothing for the host; a watcher (spectator) records nothing
  (`counts()` is false in a demo game).

## Tests

- `tools/test_campaign_watch.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_campaign_watch.gd --
  [full] [only=<id>,<id>] [until=<s>]`): the hand-over on p01 (the computer's seconds counted, your orders go nowhere, no
  saving, TAKE CONTROL, the quarter rule both ways), then every mission with a pilot WATCHED: the computer has the side
  all along, the run never counts, the campaign progress file and the mission's saves unchanged after the end panel.
  Default 240 s of match time each; `full` runs each to its end (at most 40:00) and reports the result (`strict`: a loss
  fails; the missions in KNOWN, p01/b01/d09, only note it). Don't run it beside another campaign test: they share the
  progress file in user://.
- `tools/test_online.sh campaign_cpu` (`tools/test_online_campaign_cpu.gd`): a local relay, a host and a friend; a
  versus room for The Fürth Line; the friend sits, the host gives both seats to the computer, the friend becomes a
  watcher, the friend's seat is the pilot's ("pilot"), the host's is played by the computer, both sides move on both
  machines, nobody's run counts.

## Results

`test_campaign_watch.gd -- full` (every mission WATCHED from an empty campaign at NORMAL, so every earlier flag at its
default; run alone):

| mission | result | | mission | result |
|---|---|---|---|---|
| p01_leaf | not over at 40:00 (see below) | | d02_exodus | won 4:02 |
| a01_presses | won 8:29 | | d03_fazenda | won 7:11 |
| a02_furth | won 9:49 | | d04_concordia | won 9:57 |
| a03_plateau | won 5:45 | | d05_aldeia | won 5:06 |
| a04_visit | won 5:46, 6:05 | | d06_queen | won 6:13 |
| a05_specimens | won 5:45 | | d07_spring | won 7:18; another run lost 5:35 |
| a06_barricades | won 5:40 | | d08_rivers | won 7:47 |
| a07_council | won 12:48 (twice) | | d09_crossroads | lost 1:57 (see below) |
| b01_specimen | lost twice to the rival pack | | d10_jungle | won 5:46 |
| c01_thirteenth | won 17:12 | | d11_siege | lost 5:42 |
| d01_minas | won 10:20 | | e01_brazil | won 5:41 |

Nothing was recorded in any run (progress file, the missions' saves and checkpoints, the achievements file), checked
alone. The p01 hand-over check passes. The online computer-seat test passes (12 host checks, 5 guest checks).

Findings that are NOT from this job (the pilots are the sims' bots moved word for word, so a sim and a watched run lose
the same way):
- **d09_crossroads**: its own sim (the old file, before this job) loses at 1:57 on today's main: the magazine falls in the
  first minutes. A mission or sim fault to look at.
- **b01_specimen**: its sim loses to the rival pack 2 runs in 3 at NORMAL (won once in 7:05).
- **d11_siege**: its sim wins both versions with the Act 2 flags it sets; WATCHED from an empty campaign it lost once.
- **p01_leaf**: the m1 sim's bot only plays the night (the sim stops at 8:10); after dawn the mission needs more than
  it does, so a watched p01 doesn't end. Its pilot needs the day's play written.
- These tests fail on this branch as before it (data or menus, not touched here): test_campaign_a07 "the prologue line
  reaches Rome", test_tutorial "TUTORIAL and CAMPAIGN side by side", test_campaign_m1's two voice-recording checks.
- Campaign tests share user:// (the progress file): never run two at once (the first full run here did, and its
  "nothing recorded" checks failed for that reason only).

## Claude's choices (for the owner)

1. **The pilot alone, no skirmish computer beside it.** The job said "the ordinary skirmish AI fights and the
   pilot does the mission's jobs". The sims' bots already fight (they train, attack, hold) and win the missions on
   their own; most player sides in the campaign have no hall or workers for a skirmish computer to run, and two
   brains ordering the same units fight each other. So a mission WITH a pilot is played by the pilot only; a mission
   (or a side) WITHOUT one by the skirmish computer (Hard, Balanced) only, with the line "The computer may not finish
   this mission's tasks." Shown, not hidden.
2. **The quarter rule.** "A mission counts only if the human finishes it in control": kept as the first rule, plus:
   begun with WATCH never counts (even if you take over), and the computer may play less than a quarter of the match
   (hand it over for a coffee, not for the hard part). Asked before LET THE COMPUTER PLAY.
3. **Choices: the default.** The computer takes each choice's `default` (the story's canon where there is one; a01's
   `random` layout stays random). The sims still answer as their arguments say.
4. **Your view while it plays.** The spectator's director locked on your side, with your side's eyes (not all
   vision: the mission's fog, dialogue and objectives are built for your side). The full spectator HUD (VIEW list,
   production panels) needs a computers-only match (`Game.demo`) and isn't shown.
5. **Clicks while it plays** select and show cards but order nothing (dropped in `Game.net_forward`), like a mixed
   replay; the command card stays visible.
6. **No WATCH in IRONMAN**, and no hand-over either (IRONMAN is one run, yours).
7. **WATCH leaves your saves alone**: a watched run doesn't write, and also doesn't clear, the mission's CONTINUE and
   checkpoint (a normal START clears them).
8. **Co-op computer ally = the mission's own solo script** for that team (in every co-op mission the ally's solo
   control is "script"), not the pilot: the pilots play the side's main team as in solo and would also order the
   host's units if run for the whole side.
9. **Versus computer = the pilot when it knows the side**, else the mission's solo control for that team (script or
   its computer). Only the mirror sides listed above have their own play.
10. **Watchers in campaign rooms** are allowed only while a seat is the computer's (online spectators were kept out of
    campaign rooms before), up to the usual 4.
11. **The online host can hand its seat over in the match too** (LET THE COMPUTER PLAY is in the menu online for the
    host, not for a guest: the guest's machine runs nothing).
12. **The sims' code moved word for word**, including their option switches (`careless`, `lazy`, `noparley`, the
    sim's `until` some pilots read) at their defaults; no behaviour was tuned for watching.
13. **Pilot think intervals** are the sims' (0.75-1.5 s); the first look at 2 s of match time.
14. **The full test reports losses, it doesn't fail on them** (unless `strict`): the sims' bots are not certain
    winners (b01's sim loses 2 in 3), so a red test would mostly mean bad luck.
15. **The watched test starts from an empty campaign** (every earlier flag at its default), not from each sim's own
    chosen flags: that is what a new player who watches would see.
