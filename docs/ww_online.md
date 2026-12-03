# THE WORLD WAR ONLINE (job ww-online)

The owner, 2026-12-03 10:56: "Play > campaign, the normal solo play, but also a play online, same with world war."
PLAY > WORLD WAR > ONLINE was greyed with "Coming soon"; it now opens the world war played with friends on other
devices.

## What the player sees

- **PLAY > WORLD WAR > ONLINE** opens WORLD WAR ONLINE (`scripts/worldwar/ww_online.gd`, WWOnline):
  - YOUR NAME (kept on this device; friends see it, and a resumed war seats each friend by it).
  - HOST A WAR: each side A PERSON / EASY / NORMAL / HARD COMPUTER / NOT IN THIS WAR, YOUR SIDE (one of the persons),
    HOW TO WIN, THE LAST SEASON, STORY HEROES (the same choices as on one device), HOST THIS WAR. At least two sides
    and two persons.
  - JOIN A FRIEND'S WAR: the room's code, JOIN.
  - YOUR ONLINE WARS (you host them): every unfinished war this device hosted, HOST AGAIN.
- **THE WAR'S ROOM**: ROOM CODE (W + four letters), the room's state, THE SIDES (each side: YOU, a friend's name,
  "waiting for a player", "Ana (not here yet)", or the computer's level). A guest without a side gets TAKE THIS SIDE on
  each free person's side (one is given at once when the guest knocks; a resumed war gives the side with the guest's
  name). The host: START THE WAR (every person's side seated first) or, for a war hosted again, GO ON WITH THE WAR
  (absent friends may be missing: their side waits for them). LEAVE closes the room.
- **THE WAR'S PAGE** is the same page as on one device (WWPage), on every device:
  - Only the side whose turn it is can act, on its own device; the END TURN button, the army rings and the card's
    BUILD / RAISE SOLDIERS / SPLIT are there only for it. Everyone else watches the map change (the computers march
    one by one as on one device), can open any region's card, the LOG and HELP.
  - The top bar names the player ("Ana (the Clockwork)'s turn"); its gold line is always your own side's.
  - The map is always your own side's painted map.
  - The hint says what is happening: "Ana (the Clockwork) is playing their turn. Watch the map.", "Waiting for Ana
    to answer the battle question.", "The battle of Paris is being fought (...). The war waits for its end.", "...
    has left the room. Their side waits for them."
  - Your turn's banner (what came in, what happened since your last turn) comes on your own screen.
  - A guest's top bar has LEAVE (asks first; the side waits); the host's SAVE & LEAVE asks first and closes the room
    (friends get THE WAR'S ROOM CLOSED and go back to the ONLINE page).
  - **A FRIEND AWAY**: when it is the turn of a person who is not in the room, the host gets "<NAME> IS AWAY": WAIT
    (the war waits; they come back with the code) or HAND TO THE COMPUTER (Normal) for the rest of the war.

## How it works

- `scripts/worldwar/ww_net.gd` (WWNet, a node kept on Main as `ww_net` so the war's room stays open while a battle is
  played): one NetLink to the relay (the same relay and rooms as the friendly rooms, tournaments and the campaign's
  co-op), room code "W" + NetLink.new_code().
- **THE HOST'S GAME IS THE AUTHORITY.** It holds the WWWar and saves it as usual (one file, `user://worldwar/`, at
  every turn's end, after a battle, on leaving) with `d.online = {"seats": {side: name}, "host": side}`.
- A guest's actions are ORDERS (`"wo"`): move {a, to}, build {r, b}, recruit {r, g}, split {a}, end, answer {c}.
  The host applies them through the very same page code as its own taps (`WWPage.remote_order`: `_march`, `war.build`,
  `war.recruit`, `war.split`, `_next_side`, `_choose`), after checking that it is that side's turn (an answer: that
  it is that side's battle question). What a march says (a refusal, a battle's result) goes back to that guest as a
  note (`"wn"`); a battle's result goes to everyone.
- After every change the host sends THE WHOLE WAR (`"ws"`, its `d` dictionary; NetCodec packs it with zstd: a few KB)
  to every guest, at most every 0.15 s (the computers march every 0.18 s, so the guests see each march). A guest keeps
  the newest copy (a fresh WWWar) and its page redraws from it; a new season or turn on the copy starts the turn on
  its screen (the banner when it is its own).
- The computers' sides run on the host only (WWAI, as on one device).
- Sides and players: `seats` = {side: {name, peer}} (peer 0 = the host's own, -1 nobody, else the relay id). A guest
  knocks with its name and version (`"wh"`; a different version is refused, as in the friendly rooms) and is seated by
  its name (a war hosted again), else at the first free side. The relay's "leave" frees a seat.

### Battles

- **AUTO-RESOLVE, CALL IT OFF, RETREAT**: decided at once on the host.
- **THE BATTLE QUESTION** goes to the person whose battle it is (the attacker when the attacker is a person, else the
  defender), on their own device: the host stores it in the war (`d.ask = {b, f}`), the war waits, the guest's page
  shows the usual question and its answer travels as an order. The host's own questions are on its own screen.
- **FIGHT IT** (WWNet.start_battle, `d.fighting` with the battle's id):
  - A PERSON AGAINST A COMPUTER: on that person's device (the host's or a guest's), exactly as on one device
    (WWBattle.begin: the skirmish against that side's own computer, the armies placed beside each start). The guest's
    game counts the survivors and REPORTS them (`"wf"` {id, won, au, du}) over the war's room.
  - TWO PERSONS: an online friendly match between their two devices (WWBattle.begin_match): the war's host hosts the
    match when it is one of the two, else the attacker. The match's room code is the battle's own ("B" + four letters),
    its two seats locked to the two sides; the match host's room starts by itself when the other is in, and the armies
    are placed on the match host (they reach the other device in the match's snapshots, as every online match). The
    other device joins by itself, trying again every 1.5 s for half a minute until the room is open. The map is the
    one WWBattle picks for the region's land.
  - The match's end: the match host counts the survivors and reports them (the war's host applies them at once when it
    is the match host). QUIT in a battle is a lost battle for the side that quit (`"wf"` {id, left, f}).
  - The war's host applies THE FIRST REPORT of the battle being fought and ignores any other (the other device of the
    same match, an old battle). Then the turn goes on (`WWPage.battle_reported`: a computer's turn picks up where it
    was).
- A battle (or a battle question) the war was saved in the middle of is decided at once when the host opens the war's
  room again (WWNet.host_resume), as a hot-seat war does when it is opened again.

### Saving and coming back

- The host's war file is the war. HOST AGAIN (YOUR ONLINE WARS) opens a new room with a new code; each friend joins
  with it and sits at their old side by their name. GO ON WITH THE WAR works with friends missing: their side waits.
- An online war is also an ordinary saved war: ON THIS DEVICE > YOUR WARS can continue it as a hot-seat war.
- A guest's game never writes the war (its copy lives in memory).

## Messages (NetCodec over the relay)

| from | type | what |
| --- | --- | --- |
| guest | `wh` | hello: {ver, name} (again every 2 s until the room's answer) |
| guest | `wseat` | take a side {f} |
| guest | `wo` | an order {o} |
| guest | `wf` | a battle's report {id, won, au, du} / {id, left, f} |
| host | `wr` | the room: {seats, you, started, setup} (to each guest its own `you`) |
| host | `ws` | the whole war {d} |
| host | `wn` | a note {text} |
| host | `wb` | play a battle {b, me, role: local / host / guest} |
| host | `wx` | refused {m} (another version) |

## Files

- `scripts/worldwar/ww_net.gd` WWNet (the room, seats, state, orders, battles, reports).
- `scripts/worldwar/ww_online.gd` WWOnline (the ONLINE page and THE WAR'S ROOM).
- `scripts/worldwar/ww_page.gd`: `net`, `_local(f)` (a side played on THIS screen) instead of `is_human` wherever the
  page lets someone act; `_send` / `remote_order` / `state_arrived` / `seats_changed` / `battle_reported` /
  `room_lost`; the battle question split into `_ask_battle` (who is asked) and `_show_question`, its buttons into
  `_choose`; `_fight_ok` (FIGHT IT also between two persons online).
- `scripts/worldwar/ww_battle.gd`: `net`, `role`, `bid`; `begin_match` (the online match), `finish` / `leave` report
  through WWNet when online.
- `scripts/main.gd`: the menu's ONLINE calls `WWOnline.show`; `ww_net`; `_ww_back` lets the match's room go and shows
  the online war's newest state.
- Texts: `tools/i18n/92_ww_online.txt` (pt, es). Patch note under 0.38.999.
- Test: `tools/test_ww_online.gd`, run by `tools/test_online.sh ww` (a local relay, a host and a guest process;
  `tools/test_online.sh ww fight` also plays an online FIGHT IT match; `SHOTS=<dir>` takes pictures under xvfb).
  `tools/test_world_war.gd`'s text check now covers the two new files.
- Pictures (`SHOTS=docs/shots/ww_online tools/test_online.sh ww fight`, computer 1280x720): `docs/shots/ww_online/`
  `pc_1_online_page` (WORLD WAR ONLINE), `pc_2_room_host` (THE WAR'S ROOM, the host), `pc_4_room_guest` (the
  guest's room), `pc_3_war_host` (the host's war page), `pc_5_guest_turn` (a guest watching the host's turn: the hint,
  a battle's note), `pc_7_battle_question` (the battle question on a guest's screen, FIGHT IT between two persons),
  `pc_6_battle_host` (the online match on the war's host, the armies placed).

## Test results (on this branch)

- `tools/test_online.sh ww`: ALL OK on both (host: seated by name, start, a guest's orders applied (march, a battle
  decided at once, raise soldiers, end the turn), the Brood's computer turn on the host, the season turns, saved with
  the seats, hosted again with a new code, the guest seated again by its name, the same season; guest: seated, the
  war's page, the battle's result, the gold spent, its copy follows the host, rejoined).
- `tools/test_online.sh ww fight`: ALL OK (also FIGHT IT between the two: the match hosted on the war's host, joined
  by the guest, its end carried back onto the world map on both).
- `tools/test_world_war.gd`: 0 failures. `tools/test_menu_grid.gd`: 0 fails.

## Claude's choices (for the owner)

1. **THE WHOLE WAR TRAVELS AFTER EVERY CHANGE**, not the changes: simpler, and it can never drift (a guest's copy is
   always the host's). A war's state packs to a few KB; the log grows with the war (100+ lines late on): still small.
2. **A GUEST AGAINST A COMPUTER FIGHTS ON ITS OWN DEVICE** and reports the survivors (not AUTO-RESOLVE only): the same
   battle as on one device, and the same report path the two-person match needs anyway. The host trusts the guest's
   report (friends' games).
3. **WHO HOSTS A TWO-PERSON BATTLE**: the war's host when it is one of the two; between two guests, the attacker.
4. **THE BATTLE QUESTION BETWEEN TWO PERSONS goes to the attacker** (CALL IT OFF, AUTO-RESOLVE or FIGHT IT); the
   defender gets no RETREAT choice then (it would need a second question on the other device). Against a computer the
   question goes to the person, attacker or defender, as on one device.
5. **THE HOST PLAYS ONE SIDE.** Other person sides are friends' (no hot-seat mixed with online).
6. **A FRIEND WHO LEAVES**: their side waits; on their turn the host is asked WAIT or HAND TO THE COMPUTER (Normal,
   for the rest of the war). They come back with the room's code, seated by their name.
7. **A NEW WAR STARTS ONLY WITH EVERY PERSON'S SIDE SEATED**; a war hosted again may go on with friends missing.
8. **YOUR OWN SIDE'S GOLD AND MAP**: online the top bar's money line is always your own side's (not the side moving),
   and the painted map is your own side's.
9. **NAMES**: typed once on the ONLINE page and kept on the device (`user://worldwar_online_name.txt`); seats are
   matched by name, ignoring capitals.
10. **ONLINE WARS ARE ORDINARY SAVED WARS**: ON THIS DEVICE > YOUR WARS lists them too (continued there as hot-seat).
11. **A LATE REPORT IS IGNORED**: when the two devices of a match both report (one quit, the other played on), the
    first one counts.

## What is left

- The online test of a two-person FIGHT IT (`tools/test_online.sh ww fight`) drives the match's end by hand on the
  host; a real played-out match between two devices and two people on different networks is still to try (as for the
  campaign's co-op rooms).
- A guest that drops in the middle of its own battle against a computer: the war waits on `d.fighting`; the host has
  no button yet to decide it at once (closing and hosting again does: the battle is auto-resolved then).
- When one device of a two-person match quits, the other plays on against the computer until it ends or quits; its
  result is then ignored (the first report counted). It could be told and sent back to the map at once.
- Spectators (a friend watching a war without a side) are seated nowhere and see the war; there is no WATCH button.
- Chat in the war's room.
- The war page's LOG and turn banner don't yet say who (by name) did what; they say the side.
