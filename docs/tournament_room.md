# The tournament room

Job `tournament-room`, branch `tournament-room`. The owner asked on 2026-11-30:
"You know when you create an online room and inside the room you can choose things? I want tournament creation to be
like that also. We create a tournament and we can already see the bracket but we can change it, we can add ai players,
we can change format, maps all the options."

This page adds to `docs/tournament.md` (the tournament system) and `docs/tournament_formats.md` (teams and the map pool
picker).

## In one paragraph

MAKE A TOURNAMENT no longer opens a long form. It makes the tournament at once and opens it as a room, like a friendly
online room. The bracket is drawn beside the settings from the first moment. Every setting can be changed in place, and
the bracket redraws at once. The entrants are seats, like a room's slots: open, a person, a computer, or closed. When
everything is ready, START THE TOURNAMENT locks it and goes to the tournament's page, as before.

## What you see

On a computer the room has three parts.

1. At the top: the tournament's name (type to change it), START THE TOURNAMENT and BACK. Under it, the kind of
   tournament and, online, its code with COPY CODE.
2. On the left: three sections, ENTRANTS, RULES and MAPS.
3. On the right: the bracket as it will be drawn, with a line above it. The line says how many seats there are, who is
   in them, the type, the format, the series, and how many matches. You can drag and zoom the bracket like the real one.

On a phone the bracket is a fourth section, BRACKET, beside the other three.

## The first settings

| Setting | First value |
|---|---|
| Kind | Online if the relay address is set, otherwise Offline |
| Seats | 8, all open |
| Type | 1 v 1 |
| Format | Single elimination |
| Series and the final | Best of 3 |
| Maps | Each player bans one, then random; the loser picks the next map |
| Map pool | The six fair maps (Greenhold, Dune Sea, Frostfang, Ashford Crossing, Hollowfen, Cinder Steps) |
| Factions | Locked for a series |
| Seeding | Random |
| Check-in | No |
| Time limit | None |

## ENTRANTS: the seats

At the top: SEATS (type a number, or press 4, 8, 16 or 32), ADD A COMPUTER, FILL WITH COMPUTERS, REMOVE THE
COMPUTERS, and SHUFFLE when the seeding is random. Online, ADD MYSELF puts the organiser in a seat.

Each seat is one of four things.

| Seat | What it shows | What you can do |
|---|---|---|
| Open | Online: "waiting for a player". Offline: a name box. | Type a name and ADD (offline). COMPUTER puts a computer there. CLOSE closes it. |
| A person | Their name and faction. | Offline you change both. Online their name and faction are their own: you can KICK them. |
| A computer | Name, faction, plan and level. | Change any of them in place. REMOVE. |
| Closed | "Closed". | OPEN opens it again. A closed seat is left out of the bracket. |

Every filled seat has an up and a down arrow, and can be dragged onto another seat. With seeding by hand, the filled
seats in order are the seeds: the first is seed 1.

A team tournament with fixed teams shows each team in its seat, with its members under it. A computer team has a
faction, plan and level for each member. Online, a team that still waits for players says how many are missing and the
team's name they must type.

With drawn teams every seat is one player. The teams are drawn at the start.

The seat count can go up or down. A seat with someone in it is never taken away: the number can't go below the
entrants already in.

## RULES

KIND, TYPE, TEAMS (team tournaments only), FORMAT, GROUPS and OUT OF EACH GROUP (groups only), SWISS ROUNDS (Swiss only,
new), SERIES, THE FINAL, FACTIONS (1 v 1 only), SEEDING, CHECK-IN and TIME LIMIT. Each list has the same tooltips as
before: what the setting decides, and what each choice means.

SEEDING has a new choice: BY RATING. The highest rating is seed 1. A computer's rating comes from its level (Easy 1000,
Normal 1300, Hard 1600, Brutal 1900). A person's rating is typed in their seat; until then it is 1500. A team's rating is
its members' average.

## MAPS

How the first map of a game is chosen, how the next maps are chosen, and the map pool picker with its cards and
pictures (the same picker as before: players, where the map comes from, search, ADD ALL SHOWN, CLEAR THE POOL).
Players who joined see the pool's pictures but can't change it.

## The bracket beside

The room makes a copy of the tournament, fills every open seat with a stand-in called "open seat", and starts the copy.
That is the bracket you see. The tournament itself is not touched.

* With random seeding the draw uses the tournament's own dice. So when every seat is filled, the bracket in the room is
  exactly the one START will draw. SHUFFLE draws again.
* Swiss shows round 1. Later rounds are paired by results.
* Groups show the group stage. The playoffs come from the groups' tables.
* Drawn teams show an example draw. The real draw happens at the start.
* If the bracket can't be drawn (for example 8 groups with 8 seats), the room says why, in red, instead.

## START THE TOURNAMENT

It is grey until the tournament can start, and its tooltip then says why. Pressed, it keeps only the maps that fit the
type (and, online, no maps of your own), draws the bracket, and goes to the tournament's page: bracket, standings,
schedule, players and rules, as before. A tournament saved before it started opens again in its room.

## Computers in any tournament

Before, computers could only play in an "all computer" tournament. Now any tournament can have them.

| A match between | How it is played |
|---|---|
| Two computers (or two computer teams) | The organiser plays it: WATCH THIS GAME or PLAY IT QUICKLY on the match card, and PLAY EVERY GAME QUICKLY on the bracket plays all such games. Online too: the desk's own copy of the tournament gets the result. |
| One person and computers | That person plays it on their own device: PLAY IT HERE on the match card. The game's own result goes into the bracket (offline) or to the desk (online). A person's word against a computer is taken at once, because a computer can't report or dispute. |
| Two or more people (with or without computers) | As before: offline, the organiser enters the winner; online, a match room. When computers are in a team match online, the room is hosted by the first person, and the computers sit in it. |

## Online

* A player who joins by code takes the first open seat. A closed seat is skipped. When no seat is open the desk answers
  "The tournament is full."
* Joined players see the room and the bracket, read-only, and they see every change at their next look (every 10
  seconds, or at once when they act).
* A joined player can change their own name and faction in their seat. This is a new call to the desk, "tu".
* The organiser can change any rule until START.
* While you type in the room, a redraw caused by a player joining waits until you leave the box, so your typing is
  never lost.

## Inside

| File | What changed |
|---|---|
| `scripts/tournament/tournament_room.gd` | New. `TournamentRoom`: the room's screen (seats, rules, maps, the bracket beside, phone sections), and the changes without a screen that the tests call: `make_new`, `preview`, `add_computer`, `add_person`, `fill_computers`, `retype` (the entrants follow a change of type), `fit_maps`. `SeatRow` is the draggable seat. |
| `scripts/tournament/tournament.gd` | The seats: `d["seats"]` (an entrant's id, `SEAT_OPEN` or `SEAT_CLOSED`), `has_seats`, `make_seats`, `seat_list`, `seat_count`, `set_size`, `seat_set`, `seat_swap`, `seat_move`. `add_player` takes a seat (none open: refused). Seeding `rating` (`rating_of`, `LEVEL_RATING`). `room_slots` (a person in slot 0 of an online room with computers). `people_in`. `player_report` takes a person's word against a computer. A tournament without seats (made in code, or saved before) works exactly as before; after the start the seats are not looked at. |
| `scripts/tournament/tournament_net.gd` | The desk: "The tournament is full." when no seat is open; the new call `tu` (a player changes its own name or faction before the start). |
| `scripts/tournament/tournament_page.gd` | MAKE A TOURNAMENT makes the room (`make_room`); a tournament not started is drawn as its room; the old form is gone. The match card picks its buttons by who plays (`people_in`); PLAY IT HERE (`_play_local`) and its result (`game_over` kind `local`); the computers' games use the live desk's tournament. New tooltips. |
| `scripts/tournament/bracket_view.gd` | An "open seat" stand-in is drawn dim. |
| `tools/i18n/84_tournament_room.txt` | Portuguese and Spanish. |

## Tests

| Test | How to run | What it checks |
|---|---|---|
| `tools/test_tournament.gd` | `godot --headless --script res://tools/test_tournament.gd` | 743 checks (49 new, all the old ones pass). New: the room's first settings; an empty room already has a bracket; computers fill the seats with mixed factions; a full room refuses; the preview IS the bracket START draws; size up and down; a closed seat left out; moving and dragging seats changes seeds; every format redraws; a format that can't be drawn says why; seeding by rating; for every format, the room makes the same tournament as the old form with the same settings, players and dice; a change of type turns computers into teams and back; drawn teams; a person's win over a computer; an online room's slots; the desk's seats, "full", and the `tu` call; an old sign-up gets seats. |
| `tools/test_tournament_play.gd` | `godot --headless --script res://tools/test_tournament_play.gd -- only:3` and `only:4` | 3: the room pressed like a player: MAKE A TOURNAMENT, the room and its bracket open at once, KIND and FORMAT changed in the lists and the bracket follows, 4 seats, FILL WITH COMPUTERS, START, PLAY EVERY GAME QUICKLY to the champion (14 checks). 4: a person against a computer offline, PLAY IT HERE, a real game with the person in it, its result in the bracket by itself (6 checks). `only:1` and `only:2` as before (13 and 15 checks). Godot ends with exit code 134 after printing, as before. |
| `tools/test_tournament_online.gd` | `tools/test_online.sh tournament` | 62 checks (14 new): on a local relay, joiners take the open seats in order and skip a closed one; a full room refuses; a joiner's copy carries the seats; a joiner changes its own faction; a name already taken is refused; the organiser's change reaches the joiners; a round robin of a computer and two people; a 2v2 of computers against two people, the match room hosted by a person with the two computers seated in it, and a person's win taken at once. |
| `tools/shot_tournament_room.gd` | `xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_tournament_room.gd -- docs/shots/tournament_room [pc\|mobile] [pt\|es]` | The pictures below, walked by pressing the room's buttons. |
| Boot | `godot --headless --path . --quit-after 120` | No SCRIPT ERROR and no Parse Error. |

`tools/shot_tournament.gd` and `tools/shot_tournament_formats.gd` walked the old form; they now walk the room (TYPE on
RULES, the pool on MAPS, a sign-up on ENTRANTS), and both run with no failure.

## Pictures

`docs/shots/tournament_room/`, desktop and `_phone`:

01 a new room (8 open seats, the bracket beside; on the phone also 01b, the BRACKET section), 02 a computer put in
seats, 03 FILL WITH COMPUTERS, 04 RULES with double elimination (04b the phone's bracket), 05 a round robin of 6, 06
groups of 16, 07 Swiss, 08 seeding by rating, 09 MAPS, 10 a 2v2 (computers became teams of two; 10b the phone's
bracket), 11 started, 12 an online room with three players joined, a computer and a closed seat, 13 the same room as a
joined player sees it.

The pictures were taken on a machine that can't reach the relay, so the line "The desk closed (Could not reach the
relay...)" shows under the title. On a real device it says the desk is open.

## Claude's choices (for the owner to confirm or change)

1. **MAKE A TOURNAMENT saves the tournament at once.** The room is a real tournament from the first moment (online, the
   desk opens and players can join while you set it up). The cost: pressing it and going straight back leaves an empty
   tournament in YOUR TOURNAMENTS, to delete there.
2. **The first kind is Online when the relay is set, otherwise Offline.** The owner's example gave the size, format,
   series and pool; the kind was not said.
3. **The first faction rule is "locked for a series"**, as the old form had. A person must pick a faction before a
   match's first game.
4. **Computers can play in every kind of tournament**, not only "all computer" (this undoes choice 8 of
   `docs/tournament.md`). One person against computers plays on their own device; computers against computers are played
   by the organiser; two or more people use the old ways.
5. **A person's word against a computer is taken at once.** A computer can't confirm or dispute. The organiser can
   still change the result with SET.
6. **Seeding by rating** uses the computer's level (Easy 1000 to Brutal 1900) and a typed number for people (1500 until
   typed). The game has no rating of its own outside the ranked ladder, which offline and friendly tournaments can't
   reach.
7. **Seats and seeds.** With seeding by hand, the filled seats in order are the seeds. Each seat shows its seat number,
   not its seed. A joiner takes the first open seat.
8. **Shrinking never removes anyone.** The seat count stops at the entrants already in. Empty seats are taken from the
   end first.
9. **Changing the type with entrants in.** Computers become teams of the new size (every member like the first) or,
   back to 1 v 1, the team's first computer. Offline people become a team named after them with "Player 2", "Player 3"
   to rename. Fixed to drawn: every member becomes a seat of its own. Online, a change that would split or merge joined
   people is refused with a note.
10. **The bracket beside is a preview with stand-ins.** It is exactly START's bracket once every seat is filled
    (random seeding included). With open seats, the stand-ins show where byes and newcomers will fall.
11. **Swiss and groups** show only what can be drawn now (round 1, the group stage); a note says the rest follows.
12. **SWISS ROUNDS** is a new setting (as many as it takes, or 3 to 7). The old form left it at "as many as it takes".
13. **A redraw waits while you type.** When a player joins online while the organiser types a name, the room redraws
    once the organiser leaves the text box.
14. **Groups of 16 in the preview are small.** Four groups sit side by side, so the fitted view is tiny; zoom with + or
    the wheel. A different layout for groups was left out.
15. **The old form is gone.** Its map pool picker, its lists and its tooltips live on in the room.

## Code-drawn art

Nothing new: the room uses the page's buttons, lists and the existing bracket and map pictures.
