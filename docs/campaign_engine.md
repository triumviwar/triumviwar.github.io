# The campaign engine (0.30.0)

The owner's brief (2026-11-03): a campaign that two friends can play together, CO-OP (same side) and VERSUS (each one
side of the same mission; the story follows who won), and SOLO against the computer. Cutscenes are STILL SHOTS with
text, not movies. Dialogue in period words ("zounds", "knave", "by my troth"). Story (owner, later the same day): the
year 2500, technology fallen back to the 17th/18th century (background only); the FIRST MISSION is a quick revolt the
Crown puts down; then the campaign splits into storylines with their own heroes (a Catholic explorer who finds the
Brood; a clockmaker horrified by his Clockwork...). Between missions a HUB per storyline (like StarCraft II's ship):
a scene with hotspots: a war table for the missions, people to talk to, rooms (an armoury, undecided). A fourth,
campaign-only faction (human tribes, design pending) must fit the format later.

This job built the ENGINE and ONE TEST MISSION. The test text is a placeholder; the real story is being written.

## Files

| what | where |
| --- | --- |
| storylines, hubs, rooms | `campaign/campaign.json` |
| missions | `campaign/missions/<id>.json` |
| mission maps (the map editor's format) | `campaign/maps/<name>.json`, map id `campaign:<name>` |
| stills, portraits (when drawn) | e.g. `campaign/stills/<id>.png` (any res:// path a still's `image` names) |
| translations of the campaign's texts | `tools/i18n/campaign/campaign.txt`, `tools/i18n/campaign/<mission>.txt` |
| translations of the pages' own words | `tools/i18n/50_campaign.txt` |
| data, progress, checks | `scripts/campaign/campaign.gd` (Campaign) |
| the running mission | `scripts/campaign/mission_run.gd` (MissionRun, `game.mission`) |
| dialogue box, objectives panel | `scripts/campaign/mission_ui.gd` (MissionUi) |
| hub, war table, briefing, end screen | `scripts/campaign/campaign_menu.gd` (CampaignMenu) |
| placeholder stills and portraits | `scripts/campaign/still_view.gd` (StillView, StillView.Portrait) |
| the test map's generator | `tools/campaign/make_ford_map.py` |
| test | `tools/test_campaign.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_campaign.gd`) |
| screenshots | `tools/shot_campaign.gd` -> `docs/shots/campaign_engine/` |

`campaign/` is exported with the game (`include_filter="campaign/*"` in the Web, Android, Windows and Linux presets:
JSON files are not resources and are left out otherwise). Progress is kept in `user://campaign.json`.

## How the campaign hangs together (campaign.json)

```json
{"title": "THE CAMPAIGN",
 "storylines": [
   {"id": "prologue", "title": "Prologue: The Revolt", "about": "...", "missions": ["p01_revolt"],
    "hub": {"title": "The Crown's Camp", "still": {"caption": "..."}, "colour": 1,
      "hotspots": [
        {"id": "war_table", "kind": "war_table", "label": "WAR TABLE", "rect": [0.08, 0.30, 0.30, 0.34]},
        {"id": "captain", "kind": "talk", "label": "CAPTAIN HALE", "talk": "captain", "rect": [0.68, 0.34, 0.18, 0.42]},
        {"id": "armoury", "kind": "room", "label": "ARMOURY", "room": "armoury", "rect": [0.84, 0.08, 0.14, 0.24]}],
      "talks": {"captain": {"name": "Captain Hale", "colour": 1, "entries": [
        {"after": "", "lines": ["...", "..."]},
        {"after": "p01_revolt", "lines": ["..."]}]}}}},
   {"id": "explorer", "title": "The Explorer", "requires": "p01_revolt", "missions": [], "hub": {...}}],
 "rooms": {"armoury": {"title": "ARMOURY", "text": "..."}}}
```

- A STORYLINE is open when its `requires` mission has been finished (none: open from the start). Its first mission is
  playable when the storyline is open; the next ones when a finished mission leads to them (`next`).
- The HUB: the still fills the scene, each hotspot is a box at `rect` (fractions of the still: x, y, w, h; never
  smaller than a thumb on a phone). The same hotspots are listed beside the scene. Kinds: `war_table` (the
  storyline's missions), `talk` (a person: the talk's `entries`, the one for the latest finished mission it names is
  said), `room` (a page from `rooms`: the ARMOURY is a stub until the owner decides on upgrades between missions).
  The tabs at the top switch storylines; locked ones show what opens them.

## A mission (campaign/missions/p01_revolt.json, shortened)

```json
{"id": "p01_revolt", "title": "The Revolt at the Ford", "summary": "...",
 "map": "campaign:ford_village",
 "modes": ["solo", "coop", "versus"],
 "sides": [{"id": "crown", "name": "The Crown"}, {"id": "rebels", "name": "The Rebels"}],
 "teams": [
   {"id": "column", "side": "crown", "faction": "crown", "colour": 1, "start": "none", "camera": "camp", "gold": 150,
    "control": {"solo": "p1", "coop": "p1", "versus": "p1"}},
   {"id": "horse", "side": "crown", "faction": "crown", "colour": 3, "start": "none",
    "control": {"solo": "script", "coop": "p2", "versus": "script"}},
   {"id": "rebels", "side": "rebels", "faction": "crown", "colour": 0, "start": "standard", "hall": [14, 28],
    "hall_tag": "rebel_hall", "control": {"solo": "script", "coop": "script", "versus": "p2"}}],
 "areas": {"ford": [52, 27, 14, 10], "village": [10, 22, 26, 18]},
 "units": [{"team": "column", "kind": "dismounted", "count": 1, "at": "camp", "tag": "captain"},
           {"team": "rebels", "kind": "musketeer", "count": 4, "at": "village", "tag": "militia", "order": "hold"}],
 "buildings": [{"team": "rebels", "kind": "barracks", "at": "village"}],
 "wiped_out": {"crown": 0, "rebels": 0},
 "objectives": [
   {"id": "burn", "side": "crown", "primary": true, "kind": "destroy", "tag": "rebel_hall", "text": "Burn the rebels' Town Hall."},
   {"id": "captain", "side": "crown", "primary": true, "kind": "protect", "tag": "captain", "text": "Captain Hale must live."},
   {"id": "hold", "side": "rebels", "primary": true, "kind": "survive", "time": 480, "text": "..."}],
 "triggers": [
   {"id": "intro", "when": {"time": 1}, "do": [{"say": ["i1", "i2"]}]},
   {"id": "militia_go", "when": {"fired": "at_ford"}, "delay": 10, "do": [{"order": {"tag": "militia", "do": "attack", "to": "ford_west"}}]},
   {"id": "horse", "when": {"time": 120}, "do": [
      {"spawn": {"team": "horse", "kind": "cuirassier", "count": 4, "at": "east_road", "tag": "relief"}},
      {"order": {"tag": "relief", "do": "attack", "to": "ford_west"}}]}],
 "speakers": {"captain": {"name": "Captain Hale", "side": "crown"}},
 "lines": {"i1": {"who": "captain", "text": "Zounds, Sergeant..."}, "tip1": {"who": "sergeant", "to": "crown", "text": "..."}},
 "stills": {"muster": {"caption": "The Crown's column musters on the east bank at dawn..."}},
 "briefing": {"crown": {"still": "muster", "text": ["...", "..."]}, "rebels": {...}},
 "debrief": {"crown": {"still": "hall_burns", "title": "The revolt is crushed", "text": "..."}, "rebels": {...}},
 "next": {"crown": "", "rebels": ""}}
```

### The parts

- `map`: `campaign:<name>` (a map editor map in `campaign/maps/`) or a built-in map id. Cells are given as [x, y].
- `sides`: the story's sides (two for now: the end logic gives the win to "the other side"). Teams on one side are
  allies.
- `teams`: one per player slot, in order. `faction` (crown / brood / clockwork, or a campaign-only one, below);
  `colour` (palette index: Blue 0, Red 1, Green 2, Yellow 3, Purple 4, Orange 5, Teal 6, Pink 7); `start`:
  `standard` (the normal hall, economy building and workers, at `hall` if given) or `none` (only what the mission
  gives); `hall_tag` tags the standard hall; `gold`, `powder`; `camera`: the area the view starts on.
  `control` per mode: `p1` (you in solo, the host online), `p2` (the friend online; offline it falls back to a
  scripted team), `script` (no computer player: the triggers move it), `ai:<level>:<plan>` (the normal computer
  player, e.g. `ai:hard:balanced`, through the AI's usual interface: Main.start makes it like a skirmish's).
- `areas`: named rectangles [x, y, w, h] in cells.
- `units`, `buildings`: `team`, `kind` (Defs.UNITS / Defs.BUILDINGS keys), `count`, `at` (an area: units spread over
  its free cells, a building takes the free spot nearest its middle; or [x, y]), `tag`, `order` (`"hold"` or an order
  as below), `modes` (only in these modes).
- `wiped_out`: {side: seconds}: after that time a side with no units and no buildings left (having had some) loses.
- `objectives`: `id`, `side`, `primary` (true: decides the mission; false: optional), `text`, `hidden` (until a
  trigger shows it), `kind`:
  - `survive` (`time` in seconds: done then; the panel counts down; an `"if"` condition must also hold then, else it
    fails: the Prologue's "until dawn, with at least three barns standing"),
  - `destroy` (`tag`: done when everything with the tag is dead),
  - `protect` (`tag`: failed when everything with the tag is dead; counts as met while it holds),
  - `reach` (`area`, `count`, and `tag`, `team` or `side_units`: done when that many stand in the area),
  - `manual` (only triggers set it).
  The END: a side whose primary objective fails loses (the other side wins); a side with all its visible primaries
  met (at least one done, not only protects) wins. In versus both sides have their own objectives.
- `triggers`: `id`, `when` (a condition), `do` (actions, in order), `delay` (seconds after the condition first held),
  `modes`. Each fires once.
- `speakers`: `name`, `side` (its colour), `portrait` (a picture; none: initials). `lines`: `who`, `text`, `to` (only
  that side sees it: versus), `still` (a still shown in the dialogue box).
- `stills`: `caption`, `image` (optional picture; none: the placeholder). `briefing` and `debrief` per side.
- `next`: {winning side: mission id} or one id (the story's branch by who won; "" = not written yet / the story goes
  on in the storylines this mission opens). Without `next`: the next mission of the same storyline.
- `factions` (optional): CAMPAIGN-ONLY FACTIONS. `{"tribes": {"name": "...", "stand_in": "crown", "campaign_only": true}}`
  lets a team say `"faction": "tribes"`. Such a faction never shows in the skirmish or online lobbies (they list only
  the playable factions, Main.FACS / NetLobby.FACTIONS). Until it exists in the game (Defs.FACTIONS, to be marked
  `"campaign_only": true` and kept out of any list built from Defs.FACTIONS), the match plays its `stand_in`. Nothing of
  the tribes is built yet.

### Conditions (`when`; several keys in one dictionary must all hold)

| key | true when |
| --- | --- |
| `{"time": s}` | the match clock has reached s seconds |
| `{"dead": tag}` | everything with the tag is dead (something had it) |
| `{"hurt": tag}` | anything with the tag has lost health (or died) |
| `{"count": {"tag" or "team" or "side": X, "area": a, "at_least": n, "below": n, "buildings": true}}` | living units (horses not counted; buildings too with `buildings`) |
| `{"done": objective}`, `{"failed": objective}` | that objective's state |
| `{"fired": trigger}` | that trigger has fired |
| `{"all": [...]}`, `{"any": [...]}`, `{"not": {...}}` | combinations |

### Actions (`do`; each one `{name: value}`)

| action | what it does |
| --- | --- |
| `{"say": [line ids]}` | the lines, one after another in the dialogue box (and the match log) |
| `{"spawn": {"team", "kind", "count", "at", "tag", "order"}}` | new units (for a person's team they are simply theirs) |
| `{"order": {"tag" or "team", "do": "attack"/"move"/"hold"/"stop"/"patrol", "to": area}}` | scripted orders; never to a team a person plays |
| `{"objective": {"id", "set": "active"/"hidden"/"done"/"failed"}}` | show or settle an objective |
| `{"reveal": {"area", "side", "secs"}}` | that side sees the area for a while |
| `{"ping": {"area"}}` | a ping on the map |
| `{"camera": {"area", "side"}}` | moves that side's view |
| `{"give": {"team", "gold", "powder"}}` | resources |
| `{"win": side}`, `{"lose": side}` | ends the mission |

`Campaign.problems(mission)` checks all of it (unknown names, kinds, areas, lines, conditions, actions);
tools/test_campaign.gd runs it on every mission.

## How to write a mission

1. Draw the map in the MAP EDITOR, save it, copy `<user folder>/maps/<name>.json` to `campaign/maps/` (the mission
   refers to it as `campaign:<name>`). The map's start spots only matter for `standard` teams without a `hall`.
2. Copy a mission file, set the sides, teams (who plays them in each mode), areas, units, objectives and triggers.
3. Put the mission's id in a storyline's `missions` in `campaign/campaign.json`.
4. Translations: add a `tools/i18n/campaign/<id>.txt` with a block per text (`> English`, `pt ...`, `es ...`), run
   `python3 tools/i18n_build.py`. Every text is its own English key, so a text used twice is translated once.
5. Run `tools/test_campaign.gd` (data checks and translations), then play it from CAMPAIGN.

## In the game

- The DIALOGUE BOX (top right, under the top bar): portrait, name in the side's colour, the line; a still above it
  when the line has one. Lines follow each other by themselves (about 4.5 s, longer for long lines); NEXT and SKIP.
  Nothing is paused, alone or online (a paused solo match holds the line's timer).
- The OBJECTIVES panel (top left, under the resources): primary first as written, `(optional)` ones dimmer; ticked
  when done, crossed when failed, the time left on a survive objective. Its title folds it.
- The END screen: VICTORY / DEFEAT (versus: "<side> WIN"), the winners' still and words, the objectives as they
  ended, where the story goes (the next mission, or the storylines it opens, or "being written"), and NEXT MISSION
  (solo), PLAY AGAIN, BATTLE REPORT (the usual report), CAMPAIGN.
- Progress (`user://campaign.json`): a mission counts when your side won it, or in versus whoever won (the story
  follows the winner on both machines).
- A campaign mission is not autosaved (no CONTINUE): its trigger and objective state is not in the save format yet.

## Co-op and versus (online)

On the war table pick CO-OP or VERSUS (versus: which side you play), then OPEN AN ONLINE ROOM: a room is hosted
(NetLobby.set_campaign) and the ONLINE page shows the campaign room (the mission, who plays which side, START). The
friend joins with the code from ONLINE as usual. The host's game runs the mission (triggers, scripted orders, the
end); the guest's MissionRun only shows what the host sends ("camp" messages through NetSession: lines, objectives,
reveals, pings, camera) and learns the end from the snapshot like any online match. Lines with `to` are shown only to
that side.

What is done and checked: the room's slots and the setups for both machines (tools/test_campaign.gd checks the host's
and the guest's setup and a guest MissionRun fed the host's messages, without a network).
NOT CHECKED: a real two-machine run through the relay (the job's rule was one Godot process at a time; tools/test_online.sh
needs two). That is the first thing to try: host a CO-OP room from CAMPAIGN on one device, join from the other.

## Two Crown sides

The two Crown sides wear their team colours (the Crown column red, the rebels blue in the test mission: the coats
take the colour, docs/shots/campaign_engine/7_mission_dialogue.jpg). That reads well; no art was redrawn. Colours that
are close (red and orange, blue and teal) would be hard to tell apart: pick distant ones.

## Open

- Real online test (above). Online, a friend who leaves is replaced by the normal computer player (as in a skirmish), which may not fit a scripted mission.
- Saving a mission halfway (CONTINUE).
- The story itself, the stills and portraits (art not decided: placeholders drawn in code, docs/art_style_inconsistency.md),
  the hub scenes' art and the ARMOURY's upgrades (stub).
- The campaign-only faction (format ready, faction not built).
- More than two sides in one mission: DONE in a07 (0.38.68, below). Three persons in one match (one a side) not yet.
- Voice lines for the dialogue (text only).
- Hotspots on the hub are boxes over the placeholder; with real art they would become invisible areas with a glow.

## The TUTORIAL (0.30.0)

The TUTORIAL button's lessons run on this engine: missions with "tutorial": true and "steps" (written out by
Campaign.expand_steps), listed in campaign/tutorial.json and never in the storylines. They add conditions on what the
player did (selected, camera_moved, built, rooted, crew, did...) and the `point` action. See docs/tutorial.md.

## Added by mission 1 (campaign-m1, 0.31.0; docs/campaign_m1_build.md)

| key / action / condition | what it does |
| --- | --- |
| `"opening": [{"still", "lines": [ids]}]` | stills full screen with their lines, before the match (StillShow: tap / NEXT / SKIP) |
| `"ending": {side: [pages]}` | the same after a win of that side, before the end screen |
| `"voice": "<folder>"` | recorded lines: `campaign/voice/<folder>/<line id>.ogg` (or .wav / .mp3), played when present (CampaignVoice), in the dialogue box and the shows |
| `"light": "night"` | the scene's light at the start (night, dusk, dawn, day): a tint on the world only |
| `"expansion_spots": false` | no gold expansion marks |
| unit / spawn `"as": "<role>"` | a role from Rebels.ROLES (its own art when drawn, a name, a torch) |
| unit / spawn `"name": "..."` | a name over the unit's bar |
| `{"choice": {"id", "side", "title", "line", "options": [{"id", "label", "about", "do": [...]}], "default", "time"}}` | a choice panel for that side's player on this machine (else the default at once); the answer becomes the flag `id` and runs the option's actions; unanswered after `time` s (90): the default |
| `{"flag": {"name": value}}` | sets this mission's flags (kept in the progress when the mission is won: Campaign.flag) |
| `{"light": {"to", "secs"}}` | the light changes over secs |
| `{"build": {"team", "kind", "at", "tag"}}` | a building appears during the mission |
| `{"hurt": {"tag", "amount"}}` | damage to everything with the tag |
| `{"point": {"ui": "card", "icon": "ab_canister"}}` | the pointer frames that one button of the command card (the card when it isn't there) |
| `{"flag": {"name": value}}` (condition) | this mission's flag |
| `{"past": {"<mission>.<flag>": value}}` (condition) | a flag a finished mission left |

## Added by the Clockwork prologue (clockwork-prologue-build, 0.38.43; docs/campaign_c01_build.md)

| key / action / condition | what it does |
| --- | --- |
| `"manual_end": true` | the mission is won only by a trigger's `win` (objectives all met do not end it); a failed primary still loses |
| debrief `"banner": "NUREMBERG IS LOST"` | a STORY LOSS: the side won the mission (it counts: progress, flags, the next storylines), but the end screen shows the banner in a loss's colour instead of VICTORY |
| debrief `"text_if": [{"if": cond, "text"}]` | lines added to the debrief when their condition holds (counters filled in) |
| ending / opening page line `{"id", "if": cond}` | a line said only when its condition holds (MissionRun.pages_now); a page left with none is skipped |
| `"counters": {name: {"start", "of"}}` | mission numbers; `{"counter": {"name", "add"/"set"}}`; condition `{"counter": {"name", "at_least", "below"}}`; in any objective's or debrief's words `{name}` (and `{name.of}`) |
| `"exits": [{"area", "tag" or "team", "counter"}]` | units walking into the area leave the map (Game.consume_unit: not a loss) and are counted |
| `{"clock": {"name", "secs"}}`, `{"name", "add": s}`, `{"name", "stop": true}` | a COUNTDOWN the triggers read: `{"clock_out": name}`, `{"clock_left": {"name", "below": s}}`; `{clock:name}` in words shows m:ss |
| objective `"kind": "countdown", "clock": name` | the clock in the panel (ticked when out, crossed when out with `"fail": true`, as Paris's King's patience; never decides the end) |
| trigger `"every": s` (`"times": n`, `"while": cond`) | a REPEATING trigger: after its first firing (its `when` and `delay`), again every s seconds while `while` (else `when`) holds |
| `{"convert": {"tag" (or "area" + "from" + "kind" + "count"), "to": team, "warn": s, "as": new tag, "sound"}}` | units stutter (stunned, the stars, a sound) for the warning, then change side (colour, selection, supply) |
| team `"roster": {"deny": [kinds]}`, `{"deny"/"unlock": {"team", "kind"}}` | what a team may not build or train in this mission (Game.can_train / requirement_text: "Not in this mission.") |
| `{"sound": {"name", "area", "vol"}}` | a sound for everyone (assets/audio/<name>), sent to the friend online |
| `{"name": {"tag", "name"}}` | the name over their bars |
| `{"tally": {"flag", "counter", "bands": [[at least, value], ...]}}` | a flag from a counter (and `<flag>_n` the number) |
| `{"order": {..., "do": "hunt", "prey": tag, "within": tiles}}` | each unit goes for the nearest living unit with that tag in reach |
| condition `{"netted": {"team"}}` | one of that team's units is in a Netter's net |
| objective `"unit_kind"` (reach) | only units of that kind count |
| `"weather": "snow"`, `{"weather": "snow"/""}` | snow falling over the screen (under the HUD; not drawn headless) |
| lights `winter_day`, `winter_dusk`, `winter_night` | the cold lights |
| `"give"` takes `"tension"` | the Clockwork's Tension |
| roles (Rebels.ROLES, now the campaign's roles in general) `citizen`, `hollweg`, `jakob`, `ferrer`; a role's `"hp"` | people as stand-ins (Labourer, Missionary) until drawn; heroes harder to kill |
| hub `"after": {mission: {"title", "about", "still", "hide_layers", "tint"}}`; hotspot `"requires"` / `"until"` | the hub as the story left it (CampaignMenu.hub_now; HubScene.hidden_layers) |
| `set_objective(..., "hidden")` on a settled one | takes it off the panel (a new part of the mission) |

## Added by the Brood prologue (brood-prologue-build, 0.38.45; docs/campaign_b01_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"cage": {"tag", "on"}}` | kept in place and harmless: can't move or attack, put back if shoved (MissionRun._tick_held); an egg caged never hatches (Linnea in her pen, her clutch) |
| `{"spare": {"tag", "on"}}` | nobody targets it and nothing hurts it (Entity.spared, read by Entity.untouchable); the fire of `burn` still takes a spared building |
| `{"pin": {"tag", "on"}}` | can't move, still fights (Unit.m_pace 0: the fort's gun with no horse) |
| `{"carry": {"tag", "on", "pace"}}` | slower (pace, 0.65) and can't attack (Unit.m_unarmed: Lindqvist with the egg crate) |
| `{"pace": {"tag", "pace"}}` | its speed times pace (b01: Linnea, a Brood Mother, walks home at 2.3x; 0.38.165) |
| `{"floor": {"tag", "share"}}`, `{"heal": {"tag", "share"}}` | health never under that share of the most (Entity.hp_floor: the Sire who cannot die tonight; 0 clears it); health back up to a share |
| condition `{"hp": {"tag", "below": share}}` | one of them has less than that share of its health |
| `{"order": {..., "do": "root", "to": area}}`, `"do": "uproot"` | a Brood creature walks there and roots (a father may nest by a Mother of another side: meta `mission_root`, BroodRoot's place rule), or gets up |
| condition `{"rooted": {"tag"}}` | one of them is rooted now (the tutorial's `rooted` by kind still works) |
| `{"order": {..., "to_if": [{"if": cond, "to": area}]}}` | the first that holds picks the place, else `to` (a wave to its lure jar while the lure works, then to the pen) |
| `{"burn": {"tag", "secs"}}` | buildings alight: they burn down in about that time, flames on them |
| building `"site": true` (in `buildings` or `build`) | a building site, paid for, that the team's workers build (labourers go on to the next site by themselves) |
| objective `"kind": "build", "tag"` | done when every building with the tag stands built |
| exit `"after": trigger`, `"except": [tags]` | the exit opens once that trigger has fired; units with those tags are never taken off (they must be there at the end) |
| `{"counter": {"name", "count": query, "plus": true}}` | a counter set (or, with plus, added to) from a count (as the `count` condition's query) |
| `"weather": "rain"` | rain over the screen (not drawn headless) |
| lights `jungle_day`, `jungle_dusk`, `jungle_night`, `fire_night`, `grey_dawn` | the Amazon's lights |
| mission `"floor": [r, g, b]` | the ground pictures tinted (Game.ground.modulate: the jungle floor darkened so the green pack reads) |
| role `"scale"` (Rebels.ROLES) | the unit drawn smaller (its own copy of its data, art_scale; BroodNew's Mother picture reads `role_scale`) and a smaller body |
| roles `lindqvist`, `valadares`, `pieter`, `teles`, `joaquim`, `villager`, `benedito`, `linnea` | the Brood prologue's people (stand-ins) and Linnea (a Brood Mother's kind at 0.4) |
| hub hotspot / talk entry `"flag": {"<mission>.<flag>": value}` | shown / said only if a finished mission left that flag (CampaignMenu.flags_ok: the crate in the cellar if the eggs were saved) |
| a Brood team with no Mother | in a mission it is never beaten for it (Game._check_end leaves the end to the mission); the pack is scripted |

## Added by Act 1's engine step 0 (act1-engine0, 0.38.49; docs/act1_engine0.md)

| key / action / condition | what it does |
| --- | --- |
| unit / building / spawn / build `"if": cond` | placed only when the condition holds (at the start: `past` flags, `difficulty`, `playing`; later: anything) |
| unit / spawn `"fixed": true` | the count is never changed by the difficulty |
| mission `"difficulty": {"easy": {"clocks", "spawns"}, "hard": {...}}` | the multipliers at each CAMPAIGN DIFFICULTY (none given: easy 1.25 / 0.75, hard 0.85 / 1.25); "spawns" scales every unit entry and `spawn` of 2+ units for a team of a side no person plays (never under 1); "clocks" scales a `clock`'s `secs` when a `countdown` objective shows that clock (or the clock says `"scale": true`; `"scale": false` keeps it) |
| condition `{"difficulty": "easy"}` (or a list) | the campaign's difficulty (EASY / NORMAL / HARD, picked on the briefing, kept in user://campaign.json: Campaign.difficulty) |
| mission `"solo_sides": [side ids]` | the SOLO SIDE PICK: the briefing lets a solo player lead any of these sides (the default side first); the briefing, its objectives, its opening (`"opening": {side: pages}`) and the lines `"to"` that side follow the pick |
| team `"control": {"solo:<side>": "p1" / "script" / "ai:..."}`, `"foe": "script" / "ai:..."` | who moves the team in solo when the player picked `<side>` (Campaign.solo_control); without it: the teams of the picked side a person plays in versus are yours, the default player's teams take their `"foe"` (else `script`), the rest keep their solo control |
| condition `{"playing": side}` | a person plays a team of that side (solo: the side picked; co-op: the friends'; versus: both) |
| condition `{"stay": {"tag" / "team" / "side", "kind", "area", "count", "secs"}}` | STAY: that many have stood in the area for secs without a break |
| objective `"kind": "reach"` with `"secs"` | the same: they must stay there that long |
| condition `{"near": {"tag" / "team" / "side", "to": tag / "to_team" / "to_side", "within": tiles}}` | one of them within that many tiles of one of the others |
| condition `{"seen": {"tag", "by": side}}` | one of them is in that side's sight now |
| `{"order": {..., "do": "route", "route": [areas], "loop", "attack", "name"}}` | ROUTE: the waypoints in turn (on when half of them stand at the waypoint; stragglers sent on); condition `{"route_done": name}` (name: the order's "name", else its tag or team) |
| `{"order": {..., "do": "follow", "leader": tag, "within": tiles}}` | FOLLOW: they walk after the first living unit of the tag when it is more than `within` (3) away; they stop when it is gone. A new order ends a route or a follow |
| `{"sleep": {"tag" / "team" / "side", "name", "within": tiles, "by": side, "hurt": true, "then": order}}` | SLEEP: the units hold where they are and don't fight (a person's own too) until a unit of another side (or of `by`) comes within `within` (6; 0: never) of one of them, or one is hurt; on waking they carry out `then` |
| `{"wake": {"name" or tag / team / side}}`; conditions `{"asleep": name}`, `{"awake": name}` | wake them by a trigger; ask after them |
| mission `"mist": {"sight", "team" / "side", "weather"}`, action `{"mist": {...}}` | MIST: units' sight times `sight` (1 clears it), on that team or side only if given; a grey veil over the screen unless `"weather": false`. Weather `"mist"` alone is the veil without the sight |
| objective `"kind": "capture", "tag", "share" (0.25), "within" (3), "by" (the objective's side)` | CAPTURE: the man can't be brought under that share of his health (a floor from the start); there, with one of the capturing side within reach, he is TAKEN (caged and spared); done when all of the tag are taken, failed if they die; condition `{"captured": tag}` |

## Added by the Brood prologue flip (brood-prologue-flip, 0.38.49; docs/campaign_b01_build.md)

The Naturalist's prologue played as the Brood (the Sire's pack v a rival pack, the station a scripted third side) needed
only these; the solo side pick and the difficulty setting are another job's (act1-engine0).

| key / action | what it does |
| --- | --- |
| three sides in a mission | nothing new was needed: teams are hostile by side (Game.hostile); a side with no objectives never ends the mission; a failed primary hands the win to the FIRST other side in `sides` (MissionRun._other_side), so the side listed second is the one whose debrief a loser sees (the rival pack's) |
| team `"hall_tag"` on a Brood team | tags (and lets the triggers name) her Brood Mother, the Brood's "hall" (the Old Mother, the Rival Mother) |
| team `"ai_foe": "<team id>"` | the computer player of that team goes for that team before any other (AI._foe asks MissionRun.ai_foe): the rival pack attacks the Sire's pack, not the station |
| team `"supply_cap": n` | the team's supply never above n (Game.max_supply asks the mission): the rival computer's army kept to a size a first Brood player can meet |
| `{"nest_free": {"tag", "on"}}` | these fathers may root away from their own Mother's father range (meta `mission_root`, the rule BroodRoot.place_problem already had for a scripted root), and so may a person's ROOT ghost: the player's Sire nests by her pen; off: the range again |
| `{"order": {..., "do": "heel", "leader": tag}}` | each unit walks after the first living unit with that tag, stopping a little behind (repeat it with a trigger's `every`): Linnea at the Sire's heels, on a scripted team allied to the player (no person orders her) |

## Added by Act 1's a02_furth (a02-furth, 0.38.53; docs/campaign_a02_build.md)

The first mission that reads a prologue's flags from another mission (`if` on units and buildings, `past`) and the first
solo mirror (`solo_sides`); it needed only these:

| key / action / condition | what it does |
| --- | --- |
| condition `{"count": {..., "buildings": true, "built": true}}` | only finished buildings count (the Light Works standing, whoever's machine runs the mission) |
| `{"order": {..., "idle": true}}` | only the units with no living target take the order (a wave pushed on at the tower is never pulled off the tower or a fight) |
| `Campaign.record` keeps `"side"` | the side this player led when the mission counted (`done[<mission>]["side"]`) |
| hub `"after"` entry, hotspot or talk entry `"sides": {"<mission>": side}`, `"not_sides": {...}` | only when (not) that mission was finished on that side (CampaignMenu.sides_ok): the Clockmaker's hub is the guild's barn at Fürth after c01, and stays the Machine's City for a player who won a02 as the Machine |

## Added by Act 1's a03_plateau (a03-plateau, 0.38.55; docs/campaign_a03_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"sleep": {..., "except_kinds": [kinds]}}` | those kinds of the group stay awake (the nest's Mother, grubs and Rootmaws work on while its hunters sleep) |
| `{"sleep": {..., "keep": true}}` | while the group sleeps, every NEW unit of it (team or side) falls asleep too (a person's nest: the hatchlings sleep with the rest) |
| `{"counter": {"name", "add_counter": other}}` | another counter's number added (the party left on the mountain plus those already down) |
| `{"tally": {..., "of": counter}}` | the bands are SHARES of that counter's number (`[[0, "few"], [0.5, "some"], [1, "all"]]`), so they hold whatever the size; `<flag>_n` is still the number |
| `{"order": {..., "kind": kind or [kinds]}}` | only the units of those kinds take the order (the nest's Raptors hunt, its Spitters keep by the Mother) |
| roles `linnea_grown` (a Brood Mother's kind at 0.5, 1,400 health), `guide` (a Labourer, Nazaré's guide) | Rebels.ROLES |

## Added by THE WAR MAP v1 (war-map-v1, 0.38.56; docs/war_map_v1.md)

- campaign/warmap.json (regions, marks, pins, rules; one file for every skin) and campaign/warmap_land.json (Natural
  Earth's coasts, by tools/campaign/make_warmap_land.py); WarMapData (scripts/campaign/war_map_data.gd: `state(progress)`,
  the ledger, `problems()`), WarMap (scripts/campaign/war_map.gd: the King's parchment skin drawn in code, pan / zoom /
  pinch, seals by state), CampaignMenu.war_map (the page: views, LEDGER, LIST, the pin card with BRIEFING / CO-OP /
  VERSUS).
- A hub's war_table hotspot with `"map": "<skin>"` opens the war map instead of the list (the King's study: "parchment");
  every war table has a WAR MAP button. A rule's conditions: done, not_done, won_by, flag, flag_at_least, any.
- A new mission needs a pin (tools/test_war_map.gd fails on a mission in campaign.json with no pin) and its rules name
  only flags it really sets (checked against its JSON).

## Added by Act 1's a01_presses (a01-presses, 0.38.57; docs/campaign_a01_build.md, docs/city_generator.md)

| key / action / condition | what it does |
| --- | --- |
| building / build `"disguise": {"as": team, "within": tiles, "by": side, "secs": s}` | a DISGUISED building: to every other side it wears team `as`'s colour (the map, the minimap, its card, the fog's memory) and nobody targets or hurts it (spared), until a unit of a side hostile to it (of `by`, if given) stands within `within` tiles (3) of its edge for `secs` seconds (0: at once): then it is UNMASKED (its own colour, open to attack, a ping). MissionRun.disguise / unmask, Entity.cloth_colour / refresh_cloth |
| `{"unmask": {"tag", "first"}}` | the story gives them away (`first`: only the first still disguised) |
| conditions `{"unmasked": tag}`, `{"disguised": tag}` | one with the tag has been unmasked (dead or alive); one still stands disguised |
| unit / building / spawn / build `"tags": [tags]` | more tags than `tag` (a press is "presses" and "press_3") |
| building / build `"name"` | the name kept on the building (meta `mission_name`) |
| spawn `"near": tag` | round the first living thing with that tag (its footprint and two cells round; `at` if there is none) |
| `{"ping": {"tag"}}` | a ping at the first living thing with the tag |
| choice `"default": "random"` | the match's seed picks an option (the same on every machine and replay) when nobody answers |
| `{"counter": {..., "min", "max"}}` | the counter kept between them |
| `{"order": {..., "only_team": team}}` | of a tag, only those still on that team (the weavers who went home, not those who turned) |
| roles `tomasz`, `delorme`, `runner`, `printer`, `weaver` | Rebels.ROLES (stand-ins: a Missionary, an Officer, Labourers) |
| THE CITY GENERATOR | tools/campaign/city_gen.py: a town as a map editor map from a seed (docs/city_generator.md) |
## Added by the roster ladder (roster-ladder, 0.38.57; docs/campaign_roster_ladder.md)

Each mission brings the line's player one or two new pieces (the owner, 2026-11-18); the data is in
tools/campaign/roster_ladder.py, which the mission generators call (`roster_ladder.apply(M, "<id>")`).

| key / action | what it does |
| --- | --- |
| team `"roster": {"allow": [pieces]}` | an ALLOW-LIST: everything of the team's faction (Campaign.roster_items: its units, buildings, researches, and the Brood's growth stages `stage2` / `stage3`) not on it is "Not in this mission." (Campaign.roster_denied; the old `deny` still adds to it: the story's refusals on top of the ladder) |
| team `"roster": {"new": [pieces]}` | the mission's NEW pieces (on the allow-list; the doc's CHECKED TABLE and tools/test_roster_ladder.gd read them); the generator adds the NEW cards: speaker `new` ("NEW"), a line per piece `to` the ladder side, said by the trigger `ladder_new` a few seconds in |
| the refusal reaches | Game.requirement_text (buildings), Game.can_train (units), Game.research_problem (Crown / Clockwork research), BroodResearch.problem, BroodRoot.morph_problem (a grub's BUILD), BroodNew.lay_problem (the Mother's eggs), BroodMature.problem (MATURE: the mature form's kind), BroodNew.grow_problem (GROW: `stage2`, `stage3`) |
| `{"unlock"/"deny": {"team", "kind"}}` | unchanged, and now also takes researches and stages; Campaign.problems checks every roster name and every unlock / deny kind (Campaign.roster_known) |

Not gated: MOUNT (a man getting on a horse is not a training) and anything a mission hands over (units, buildings).

## Added by Act 1's a06_barricades (a06-barricades, 0.38.59; docs/campaign_a06_build.md)

Nothing in the engine: Paris is the city generator's (tools/campaign/make_paris_map.py) and the mission is built from
the keys above (spare, capture, a choice with a default, stay, follow, a countdown, repeating triggers, build, `if` by
`past` flags). New roles in Rebels.ROLES: `fairleigh`, `ruggieri`, `volunteer`, `lyon_man`, `varenne_hall` (Varenne
with 260 health in his hall; his p01 role is unchanged). A way the mission does a thing the engine has no key for: a
building spared from every blow but one (Notre-Dame burns only at the torch-bearers' hands) is a repeating trigger that
lifts the spare, hurts it, and puts the spare back in the same round.

## Added by Act 1's a04_visit (a04-visit, 0.38.63; docs/campaign_a04_build.md)

| key / action | what it does |
| --- | --- |
| `{"wind": {"tag", "share"}}` | Clockwork units with the tag wound up to that share at least (Unit.wind): run down to nothing a construct stands still, so a scripted team with no ground of its own (the works' broken automata) is wound before it marches, and a scripted guild's Pendulum kept wound on its post |

Everything else in Father Ferrer's Visit is built from the keys above (stay, follow, route and `route_done`, near,
`convert`, `exits` with `after`, counters, `tally`, countdown clocks, a choice with a default, cage, spare, `if` by `past`
and `difficulty`, trigger `modes`). New roles in Rebels.ROLES: `ferrer_visit` (Ferrer with 300 health), `lay_brother`.
A `tally` whose bands are the numbers themselves (`[[0, 0], [1, 1], ...]`) leaves a numeric flag the war map's
`flag_at_least` can read (`lost_to_machine`).


## Added by Act 1's a05_specimens (a05-specimens, 0.38.64; docs/campaign_a05_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"cart": {"tag", "cart", "caged", "freed", "freed_tag"}}` | CAGE CARTS: each creature of the tag not yet on a cart is caged on the nearest free cart of the cart tag (one a cart): carried with it every frame (MissionRun._carry_cages), can't move or fight, spared, shoving nobody (its mass near nothing), the cage's bars drawn round it (MissionRun.CageBars); `caged` counts it. The cart broken (dead): the creature is FREED (on its feet, open to attack; `freed` counts it, `freed_tag` tags it) |
| condition `{"cargo": {"tag", "at_least" / "below"}}` | living carts of the tag with a cage on them (MissionRun.cargo_count) |
| exit `"cargo": true`, `"max"`, `"cargo_counter"` | only carts with a cage leave by it, the cage with them; `max` (a number or a counter's name: the canoes' room) how many may leave by it in all, with `counter` counting them |
| `{"remove": {"tag", "empty"}}` | taken off the map, not killed (the eggs lifted into Lindqvist's crate); `empty`: only those with no cage on them (the carts that caught nothing) |
| `{"sleep": {..., "except_tags": [tags]}}` | those sleep apart: not in this group (the young in the ferns never wake the nest) |
| `{"spare": {"tag", "on": false}}` on a carted creature | it stays untouchable until its cart breaks |
| mission `"mend_allies": true` | workers may repair an ally's machines and buildings (Game.mends: the right-click and Unit._repair): the porters mend the convoy's cage carts |
| role `cage_cart` (`"cart": true`) | a Powder Wagon with meta `cage_cart`: it never blows up |
| roles `porter`, `hired_gun`, `young_sire` | Rebels.ROLES (stand-ins: a Labourer, a Musketeer, a Tyrant Sire at 0.55) |

MATURE refuses a caged creature (BroodMature.problem: "It is caged.").

## Added by Act 1's a07_council (a07-council, 0.38.68; docs/campaign_a07_build.md)

| key / action / condition | what it does |
| --- | --- |
| MORE THAN TWO SIDES | a side whose primary fails, that is wiped out, or `lose` is OUT (MissionRun.side_lost, `out_sides`). Two sides: the other wins at once (as before). More: the winner is a side still in with a primary DONE; else the only side still in with primary objectives; a PERSON's side out: the other person's side (versus) or, nobody else playing, the first side still in; a SCRIPTED side out: nobody yet, the match goes on. Teams are hostile by side (the creatures and the automata fight each other) |
| condition `{"out": side}` | that side has lost (the match may go on without it) |
| `{"burn": {"tag", "secs", "spread": {"tag", "within", "every"}, "douse_side", "douse_teams", "douse_secs", "first"}}` | THE SPREADING FIRE: a burning building lights the nearest building of the spread tag within `within` tiles (6) every `every` s (12), the new fire spreading the same way; units of the dousing side (the building's own if not given; only `douse_teams` if given) within 2 tiles of its edge put it out in `douse_secs` (8) of one man's work, stop its spread and halve its burning meanwhile; `first`: only the first building of the tag |
| `{"douse": {"tag"}}`, condition `{"burning": {"tag", "at_least" / "below"}}`, MissionRun.fires_out | fires out; buildings of the tag on fire now; fires put out so far |
| `"weather": "rain"` and fires | the rain works as one man at every fire and no fire spreads in it |
| mission `"torch_fire": {<burn keys>, "tag"}` | a torch-bearer (role `torch`) at a building of that tag sets it ALIGHT (a spreading fire), spared or not, and walks on to the next not burning (Rebels.tick) |
| `{"show": {"pages": [{"still", "lines"}]}}` | a MID-MATCH SHOW: the pages (`if` lines kept) full screen over the match (StillShow); a solo match pauses while it plays (online it does not); sent to the friend; MissionRun.shows |
| mission `"versus_pick": [sides]` | THE VERSUS PICK: in versus the friend's seat (p2) leads ONE of these sides, the other p2 teams scripted (Campaign.control_of / seat_side / make_cfg take the pick; the cfg's campaign keeps `"pick"`; the war table's YOU PLAY row and NetLobby.set_campaign carry it) |
| mission `"needs": [missions]` | a CROSSING: unlocked only once every one of them is finished, whichever led to it (Campaign.unlocked); a mission in several storylines is listed once (Campaign.mission_ids) |
| mission `"auto_tags": [{"team", "kind", "tag"}]` | every unit of that team and kind (one a person trains too) gets the tag |
| roles `king_young`, `swiss`, `captain_rome`, `roman`, `roman_mob` | Rebels.ROLES (stand-ins) |

## Added by Act 2's engine step 0 (act2-engine0; docs/act2_engine0.md)

The code is scripts/campaign/mission_act2.gd (MissionAct2: MissionRun asks it for the keys it doesn't know; its state is
MissionRun.act2, saved with the mission). Test: tools/test_act2_engine0.gd. Pictures: docs/shots/act2_engine0/.

| key / action / condition | what it does |
| --- | --- |
| role `family_cart`, `gold_cart` (Rebels.ROLES) | CARGO CARTS: a cart that never blows up, at the column's walking pace (a role's new `"speed"`) |
| `{"load": {"cart": tag, "cargo": "families" / "gold" / ..., "amount": 1, "lost": counter, "first"}}`, `{"unload": {"tag"}}` | the empty carts of the tag take that cargo aboard (a bundle or a chest drawn beside the cart, "x3"); a cart broken: its cargo LOST (counted in `lost`); a cart taken keeps it |
| exit `"cargo": true` | a cart with a load leaves by it with its load; `cargo_counter` counts the load's amount (cage carts as before: one each) |
| condition `{"loaded": {"tag", "cargo", "at_least" / "below"}}` | the cargo aboard living carts of the tag |
| mission `"take_carts": [{"tag", "by": side, "to": team, "secs": 5, "within": 2, "guard": 3, "counter", "as"}]` | TAKE A CART: armed men of `by` within `within` tiles of a cart and no armed man of its own side within `guard` tiles for `secs` seconds: the cart changes side, cargo and all (to `to`, else the first team of `by` nobody plays). A bar TAKING THE CART fills under it and empties when they are driven off; TAKEN! when done |
| condition `{"taken": tag}` or `{"taken": {"tag", "at_least"}}` | carts of the tag taken so far |
| `{"hide": {"tag" / "team" / "side", "from": side, "within": 3, "awake_within", "name", "counter", "on"}}` | HIDDEN: not on that side's screen and nobody of it aims at them, until FOUND: a unit of `from` within `within` tiles of one ASLEEP, or seeing one AWAKE in its own sight (or within `awake_within`), or one is hurt or goes for one of them. Found = seen for good, pinged, FOUND!, counted. `"on": false`: hidden no more (not counted) |
| condition `{"found": {"name" or "tag", "at_least" (1) / "below"}}` | how many of that hiding were found |
| `{"tracks": {"tag" / "team" / "side", "for": side, "secs": 60, "every": 2, "name", "on"}}` | TRACKS: claw marks where they walk, seen only by the side `for` (and spectators), fading over `secs` |
| `{"order": {..., "do": "track", "within": 14}}` | each scripted man walks to the freshest track of his side within reach (a search on a hunch; repeat with `every`) |
| `{"leash": {"tag" / "team" / "side", "lure": tag, "within": 8, "loose": "wander" / "hunt" / "root" / "to", "to": area, "name", "breaks": {...}, "on"}}` | THE LEASH: they obey only within `within` tiles of a LURE (a unit, building or lure post with that tag; a ring shows its reach to their side); out of every lure's reach they are LOOSE (LOOSE over them) and go their own way every 3 s whatever they were told; back in reach they wait for orders (HELD). A leash on a team or side takes its new units too |
| leash `"breaks": {"near": tag, "within": 5, "to": team, "as": tag, "counter", "warn": 2}` | THE BREAKING: one within `within` tiles of a unit with the `near` tag leaves the leash and changes side for good (stars for `warn` s first; THE LEASH BREAKS) |
| conditions `{"loose": {"name" or "tag", "at_least"}}`, `{"broke": {"name", "at_least"}}` | loose now; broken so far |
| `{"lure_post": {"tag", "at": area / [x, y] / tag, "secs", "pull": {"tag" / "team" / "side", "within": 20, "then": area, "name", "attack"}, "remove"}}` | a LURE POST (a pole and a jar, LURE POST over it): a lure for leashes with that tag; with `pull` it draws the scripted units of the group within reach to it ONCE, then on to `then` (a route: its spot is the area `lure:<tag>`); `secs`: gone after that long |
| condition `{"lured": tag}` | the post pulled at least one (and `{"route_done": name}` when they arrive) |
| `{"spread_convert": {"name", "from": tag, "tag": buildings, "to": team, "every": 20, "first", "warn": 5, "units": tag, "counter", "max", "stop"}}` | BUILDINGS THAT CONVERT: every `every` s the building of the tag nearest the source or one already turned is marked (a red ring, TURNING n) for `warn` s, then changes side with the `units`-tagged men within 4 tiles; `"stop": true` stops the spread |
| condition `{"turned": {"name", "at_least"}}` | buildings turned so far |
| `{"ground": {"name", "from": tag or "at", "kind": "swamp" / "gear", "team", "r": 2, "step": 1, "every": 10, "max": 10, "wind": 0.04, "stop"}}` | THE SPREADING GROUND: grows by `step` tiles every `every` s up to `max`. `swamp`: the Brood's real swamp for that team (Game._update_swamp asks MissionRun.swamp_sources; a Brood team past the first two is painted by MissionAct2 itself); `gear`: brass plates on which the team's Clockwork units are wound (`wind` a second) |
| condition `{"ground": {"name", "at_least": tiles}}`, `{"ground": {"name", "on": tag}}` | its radius; one of the tag stands on it |
| `{"brake": {"team" / "tag" / "side" / "faction", "name", "on"}}` | THE BRAKE: their Clockwork units run down to nothing at once and stay so (new ones too) until `"on": false` |
| `{"sap": {"tag", "to": area / [x, y], "secs": 30, "name", "blast": {"tag", "amount", "within": 3}}}` | SAPPING: they go under the ground (off the field: seen only by their own side, as a gallery dug and a mound moving), straight to the place in `secs`, come up there; `blast`: a mine as they come up. Works on a person's men too |
| condition `{"sapped": name}` | the sappers came up |
| mission `"granaries": [{"tag", "gold": 10, "powder": 0, "every": 10, "hold_within": 4, "counter"}]` | GRANARIES: each feeds its holder every `every` s: its own team, or, with men of another side round it and none of its own, the team of the nearest of them ("+10" over it for that player) |
| condition `{"fed": {"team", "at_least"}}` | what the granaries gave that team |
| mission `"versions": {"pick": [{"if": cond, "id"}], "default", "labels": {id: words}}` | TWO VERSIONS (FRESH / GROWN): picked once before anything is placed (the first pick whose condition holds before the match: `past`, `difficulty`, `playing`, `heir`, `hub_flag`), kept in the flag `version`; the briefing shows its label (MissionAct2.version_of) |
| condition `{"version": id}` (or a list) | the mission's version: on units, buildings, spawns, lines, waves |
| campaign.json `"heir": "unseen" / "named"`; condition `{"heir": ...}`; hub talk entry `"heir"` | THE HEIR: one setting for the whole frame (Campaign.heir) |
| hub talk entry `"choice": {"flag", "options": [{"id", "label", "lines"}]}`, entry `"hub_flag": {name: value}`, condition `{"hub_flag": {...}}` | THE FRAME AT THE CHOICE: after the entry's lines the buttons are the listener's answer, kept in the progress file (Campaign.set_hub_flag); the option's lines follow |
| MissionRun.longest_idle() (and a match-log line at the end) | THE IDLE METER (NO WAITING): the longest stretch with no line, objective, counter or choice, no fight of the player's men and nothing new made; a mission's sim reads it (target under 45 s) |

## Added by Act 2's d02_exodus (d02-exodus; docs/campaign_d02_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"order": {..., "do": "take", "carts": tag, "within": 40, "else": area}}` | each scripted man rides to the nearest living cart of the tag held by an enemy team and stands by it (closer than 1.2 tiles he waits there, so the TAKE A CART bar fills); a man fighting someone within 4 tiles is left to his fight; no cart within `within` tiles: an attack-move to `else` |
| team `"techs": [research ids]` | that team starts with those researches done (d02: the guild's SHIELD WALL, K4); `Campaign.problems()` checks each id is in Defs.RESEARCH |
| TAKE A CART fixes | a cart taken in a tick is not taken again in the same tick by a later rule; cage carts never take or guard carts |

## Added by Act 2's d03_fazenda (d03-fazenda; docs/campaign_d03_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"hide": {..., "still": secs}}` | (HIDDEN) a hidden unit that has stood still (and is not a flyer) this long LIES LOW: seen only within `within` tiles, as one asleep; moving again, it is seen as far as a searcher sees. `MissionAct2.lies_low(e)` |
| HIDDEN under the MIST | an awake hidden unit is seen within the searcher's sight under the mission's mist (`MissionRun.sight_of`), no longer its plain sight |
| `{"brood_stage": n}` (with `tag`) | the tagged Brood Mothers' growth stage set at once (d03: the young Mother at stage 2, so she can lay Hatchlings) |
| `{"retag": {"tag": from, "as": tag, "kind": [kinds], "first": true, "far_from": tag, "within": tiles}}` | the living units of `tag` (of those kinds; rooted rooters skipped) get a second tag; `first`: the first only; `far_from`: only ones farther than `within` tiles from every unit of that tag |
| `{"counter": {"name", "sub_counter": other}}` | takes another counter's value away (with `min`) |
| `{"counter": {"name", "share_of": other, "share": 0.5}}` | sets the counter to that share of another (rounded up) |
| THE LEASH: the newest rules | a unit on two leashes obeys the newest one (the restless young one's short leash at night over the stock's); a leash given again under the same name keeps its loose ones loose until a lure holds them |
| TRACKS | the first look at a unit records where it is without printing a track (no track at the start spots) |
| OBJECTIVES PANEL | an objective done or failed folds to its first line ("...") so long side tasks do not grow over the minimap (`mission_ui.gd`, every mission) |

## Added by Act 2's d04_concordia (d04-concordia; docs/campaign_d04_build.md)

| key / action / condition | what it does |
| --- | --- |
| `{"chart": {"side" / "team", "known": [areas], "dark": 0.62, "on": true}}` | THE UNMAPPED (MissionAct2): the land is dark (a "dark" share of black over it, 0.62 by default, its own layer under the fog) except the `known` areas and every cell a FLYER of that side has had in its sight; enemy and neutral units standing on unmapped cells are hidden from that side even inside its sight (the fog's own rules still apply on top); `"on": false` lifts it. Saved with the mission (`st["chart"]`: the mask deflated) |
| `{"charted": {"area", "at_least": 0.6}}` | holds when that share of the area's open cells has been mapped (`MissionAct2.chart_share`) |
| TAKE rules: item `"label"`, rule `"word"`, rule `"untorch"` | the bar's text over the unit (default TAKING THE CART), the floating word when it is taken (default TAKEN!), and `untorch`: the taken man's torch is put out (d04: TURN THEM BACK) |
| `{"convert": {..., "untorch": true}}` | converted units lose their torch |
| mission `"torch_fire": {..., "counter": name}` | every building a torch sets alight adds one to that counter (d04: THE VALLEY'S TEMPER) |

## Added by Act 2's d01_minas (d01-minas; docs/campaign_d01_build.md)

| key / action / condition | what it does |
| --- | --- |
| condition `{"researched": {"team", "tech": id or [ids]}}` | (MissionAct2) that team has every one of those researches done (the Armoury's lesson: the Matchlock and the Socket Bayonet); `Campaign.problems()` checks the team and each research id |
| THE CITY GENERATOR in hills | tools/campaign/city_gen.py `hill_blob` and `stairs` (docs/city_generator.md): Vila Rica on two hills and a ridge |
| a line's `"until": trigger id` | (MissionRun.line, MissionUi.advance) a line still WAITING in the dialogue queue is dropped unseen once that trigger has fired: d01's Part 1 chatter (the churchyards, the tips) does not read out in the middle of the night's fight. A line already on show stays |
| roles `tomasz_minas`, `meneses`, `ramos`, `conspirator`, `martyr`, `miner`, `agitator`, `townsman` | Rebels.ROLES (stand-ins: a Missionary, a Horseman, an Officer, Musketeers, a Pikeman, Labourers) |

Everything else in the Gold of Vila Rica is built from the keys above: disguised buildings (a01's armouries), exits
counting into a counter (the agitators raise the temper), STAY (Tomasz in a churchyard), `convert` (the miners called
home), CARGO CARTS with gold and TAKE A CART both ways (d02's), CAPTURE (Ramos), a choice with a random default (where
the armouries hide), `tally` with shares (`gold`), countdown clocks, `if` by `past` flags.

## Added by Act 2's d06_queen (d06-queen; docs/campaign_d06_build.md)

| key / action / condition | what it does |
| --- | --- |
| leash `"breaks": {..., "to": "near"}` | (MissionAct2) THE STRONGEST CALL: the creature goes to the team of the one it came near (several Mothers calling on one island), not to a fixed team; `Campaign.problems()` takes "near" as a team |
| leash `"breaks": {..., "loose_only": true}` | one still held by a lure of its own leash never breaks (the player's creatures fighting beside their own Mother stay hers next to another Mother; a stray one goes over) |
| THE LEASH, an open leash's breaking | a creature changing side is not taken up again by its open (team / side) leash during its warning (it broke once, not every round) |
| condition `{"brood_stage": {"tag", "at_least": 3}}` | (MissionAct2) one Brood Mother of the tag has grown to that stage (1 to 3): the Queen |
| `{"root_now": {"tag"}}` | (MissionAct2) the Brood creatures of the tag root where they stand, a person's too (the scene as the mission sets it at its start: the Mother and her Sires rooted in the big pen); a blocked spot: the nearest free one within 4 tiles; a father may nest anywhere (`mission_root`) |
| count `"not_area": area` | (MissionRun.count) only those standing outside that area ("every young one up in the big pen" = none of the tag outside it) |
| count `"of_team": team` | (MissionRun.count) of a tag, only those on that team now (the bred creatures that ended on the Queen's side) |
| order `"hunt"` | never goes for a unit of its own team (the rival Mothers hunt the tag "mothers" and pass their own) |
| `{"max_hp": ...}` kept with a save | the health it sets is saved with the unit or building (`"mhp"` in its "mx") and set again on a load (a building was made again at its kind's health) |
| a deny's `"why"` on the Brood Mother's eggs | BroodNew.lay_problem says the deny's own reason (d06: "Not now: everything she has goes into growing. GROW her first.") |
| a mission's `floor` and ACID | the acid's burn (Entity._process_acid) no longer takes health under a mission's floor |
| MissionHeroes and exits | a hero taken off the map by an exit (Lindqvist in his canoe) no longer raises a script error |
| roles `grown_mother`, `pen_mother`, `wild_mother` | Rebels.ROLES: Brood Mothers drawn small (0.5, 0.44, 0.48), animals with no names but their place |

Everything else in The Queen is built from the keys above: THE LEASH (d03's) with lures on another team, the call's ring
on the Mother herself, `convert` (every loose creature to the Queen), a mid-match `show`, `exits` with `after` counted for
a scripted side (Lindqvist and Pieter), `deny` / `unlock` (the eggs held back while she grows), a repeating `give` (the
Queen's food), `stay` (the mirror's burning), countdown clocks, `tally` with shares (`brood_n`), `if` by `past` flags.

## Added by Act 2's d05_aldeia (d05-aldeia; docs/campaign_d05_build.md)

| key / action / condition | what it does |
| --- | --- |
| mission `"wade": {"pace": 0.5, "free": ["brood"]}` | THE VÁRZEA: a ground unit standing on a ford cell (the map's `f`: the flooded forest's shallow water) walks at `pace` (MissionRun.wade, read in Unit's speed), except the factions in `free` (MissionRun.wade_free: the creatures go through the flood at their own pace); flyers are not touched; nothing is built on a ford cell (Game.placement_problem: "Not in the flooded forest: nothing stands in the várzea's water.") |
| custom map `"water"` / `"ford"` | a map editor map (campaign/maps/<name>.json) may name the ground sets its water and ford cells are drawn with, as a named map does (MapGen.apply_custom fills water_set / ford_set); São Rafael draws its flood with `"ford": "swamp"` |
| a line's `"until": "<trigger id>"` | (used here on every chatty line of Parts 1 and 2) a line still queued once that trigger has fired is dropped, so a part's talk never plays in the next part |
| roles `tomasz_rafael`, `tiago`, `mission_militia`, `rafael_villager`, `sobral`, `forward_mother` | Rebels.ROLES (stand-ins: Missionaries, a Musketeer, a Labourer, a Horseman, a Brood Mother drawn at 0.44) |

Everything else in the Mission of São Rafael is built from the keys above: GRANARIES (act2-engine0's, here for the first
time: the mission's or the swarm's food by who stands round it), `near` (a soldier at a field), `spare` (the hamlet's
people in their chapel; the fields kept from the creatures' teeth), FOLLOW (the people after Tomasz), `pace`, a choice
with a default, `burn` with `douse_side` / `douse_secs` (a fire the rain does not put out), `root_now`, `brood_stage`,
`nest_free`, `exits` with `after`, counters with `share_of` / `sub_counter` (the swarm's tally), `tally` with shares,
countdown clocks, the mission's `difficulty`, `if` by `past` flags and `playing`.
## Added by Act 2's d08_rivers (d08-rivers; docs/campaign_d08_build.md)

| key / action / condition | what it does |
| --- | --- |
| count `"rooted": true` | (MissionRun.count) only Brood creatures rooted now (the swarm's player: a Mother ROOTED in the clearing opposite the Barra, not one standing in it) |
| roles `bank_mother`, `barra_sergeant` | Rebels.ROLES: the swarm's forward Mothers (a Brood Mother drawn small, 0.46, 600 health: an animal with no name but what Valadares' men called her) and the Barra's sergeant (a Musketeer, a speaking part) |

Everything else in Down the Rivers is built from the keys above: THE LURE POST with its `pull` (act2-engine0's, its
first use: the choice USE IT ONCE), THE SPREADING GROUND (the forward Mothers' swamp), STAY (a man by each group of
Nazaré's people), `exits` (the canoes), routes with `attack` (the waves over the shallows), a choice with a default,
`remove` (the people left behind, the drowned half of the wave), `tally` with shares (`nazare`, `barra`), countdown
clocks, a line's `until` (Part 1's chatter dropped once the canoes are gone), `if` by `past` flags and `difficulty`.

## Added by Act 2's d07_spring (d07-spring; docs/campaign_d07_build.md)

| key / action / condition | what it does |
| --- | --- |
| `"wind": {"team": ...}` / `{"side": ...}` | wind every unit of a team or side (new ones too, when repeated) up to `share`, as `{"tag"}` did: Concórdia's plated streets (MissionRun's wind reads group_of(tag, team, side); Campaign's check accepts team / side) |
| hub `"after": ["<mission>@<name>"]` with `"flag"` | one mission may lead to two hub rooms: the key's part before "@" is the mission done, the room's `flag` / `sides` choose (CampaignMenu.hub_now) |
| roles `matthias`, `ortlieb`, `concordia_citizen`, `city_master` | Rebels.ROLES (stand-ins: a Winder in Jakob's art, Labourers) |

Everything else in the Council of Gears is built from keys already there: `spread_convert` (THE TURNING, the hall, the
mirror's taking), `convert` with `warn` (the doors' machines, the masters), `brake` (THE GREAT SPRING stopped), `ground`
gear (the plates), a mid-match `show`, `choice` with a default and a time, `stay` with `kind` and `count`, `near`,
counters, `tally` with shares, countdown clocks, `if` by `past` flags and `playing`, the solo pick.

## Added by Act 2's d09_crossroads (d09-crossroads; docs/campaign_d09_build.md)

| key / action / condition | what it does |
| --- | --- |
| unit / spawn `"kit": {"armour": true, "lock": "matchlock", "bayonet": true}` | the soldier comes out with that kit (Unit.set_kit: THE ROSTER LADDER's C7, the army's Guardsmen and Cuirassiers in their armour; a lock and a bayonet already fitted); saved with the unit like any refit |
| clock `"scale": false` | a countdown the player survives (the night to dawn) is not made longer on EASY nor shorter on HARD (MissionRun.clock_scales already read it) |
| action `light` (fixed) | a new light now stops the one still on its way (MissionRun._light_tw): before, a slow dusk (240 s) still running kept pulling the colour back while the night came in, so the night never looked dark |
| roles `ruggieri_general`, `tomasz_vicar`, `hollins_sergeant`, `fort_commander`, `sertanejo` | Rebels.ROLES (stand-ins: Act 1's Ruggieri, Tomasz and volunteer art; a plain Officer; Nazaré's villagers) |
| `{"give": {"team", "powder_to": n}}` (d09-owls) | sets that team's powder bank to n (never below 0): d09's magazine lost on EASY / NORMAL takes the army's powder with it |

Everything else in Between Two Fires is built from keys already there: more than two sides (a07), THE VERSUS PICK, a
mid-match `show` with if-lines, `choice` with `"default": "random"` (no canon: the match's seed picks when nobody answers),
`follow`, `retag`, `exits`, `hunt` with `prey` / `prey_team`, `wind` by team, `remove`, countdown clocks, `tally` with
shares, `heir` and `playing` conditions, the war map's "first" clock (act2-warmap).

## Added by Act 2's d10_jungle (d10-jungle; docs/campaign_d10_build.md)

| key / action / condition | what it does |
| --- | --- |
| condition `"won_by": {"<mission>": "<side>"}` | true when that mission is done and was won by that side (a seal broken: d08 won by the swarm brings THE RECLAIM PART); MissionAct2, Campaign.problems knows it |
| action `"cast": {"tag", "spell", "near_foe"}` | the tag's scripted creatures (Mist Toads) lay their spell (`fog` or `miasma`) where they stand when an enemy is within `near_foe` tiles: the research and the charge are given, then Game.cast_spell (d10 GROWN: the Toads' fog over their Mothers) |
| action `"tech": {"team", "id"}` | a research is done for that team at once (one id or a list): GROWN's siege-train science (PREPARED CHARGES, GUNNER'S QUADRANT) next to the `unlock` that opens them |
| mission `"needs_if": [{"flag": "<mission>.<flag>", "is": "<value>", "needs": [...]}]` | more needs only when an earlier flag is so (Campaign.unlocked): the jungle front waits for d11 when Ruggieri chose the city first; Campaign.problems checks the shape only (the other mission may not be built yet) |
| roster ladder: a SECOND ladder in one mission | tools/campaign/roster_ladder.py EXTRA_BOUND / EXTRA_SIDE: the swarm's B7 cards use the speaker `new_brood` and the trigger `ladder_new_brood` next to the column's `new` / `ladder_new` |
| roles `inacio`, `river_mother`, `old_mound`, `obidos_captain` | Rebels.ROLES (Father Inácio in the Observation Balloon, 360 hp; a forward Brood Mother in the b_linnea art at 0.46; the island's great Mound Turtle; a plain Officer) |

Everything else in The Jungle Front is built from keys already there: THE UNMAPPED (`chart`, `charted`; d04) as the fog
on the river, `versions` (FRESH / GROWN by d09's `first`), the mission `wade` rule (d05), `stay` (the balloon over the
lookout), `lure_post` (d08's lure once more), `ground` swamp from a source, `root_now`, `brood_stage`, `max_hp`,
`nest_free`, routes with `attack`, countdown clocks with `"scale": false`, `if` by `past` flags, `playing` and
`difficulty`, the solo pick, versus.
## Added by Act 2's d11_siege (d11-siege; docs/campaign_d11_build.md)

| key / action / condition | what it does |
| --- | --- |
| mission `"needs"` entry `{"id": mission, "if": condition}` | (Campaign.need_id / need_holds) a CONDITIONAL NEED, decided before the match from the progress file (`past`, `difficulty`, `heir`, `hub_flag`): the mission waits for that one only while the condition holds. THE DIAMOND's lock (owner question 9): d11 needs d10 only when d09 `first` was the swarm. The mission it names may still be planned (not written yet): `Campaign.problems()` checks only plain ids and the condition |
| tools/campaign/roster_ladder.py `BOUND_MORE`, `SIDE_MORE`, `apply(..., faction=)` | a mission with TWO RUNGS (the line's own side and its mirror bound both, Act 2's choice 15): d11 binds the column to C9 and the city to K7; each rung's NEW cards go to its own side, said by the one `ladder_new` trigger; tools/test_roster_ladder.gd checks each row's own cards |
| roles `ferrer_siege`, `jakob_siege`, `pioneer`, `hollweg_prisoner`, `hollweg_walls` | Rebels.ROLES (stand-ins: Act 1's Ferrer, Jakob and Hollweg art; a plain Labourer) |

Everything else in the Siege of Concórdia is built from keys already there: TWO VERSIONS (`versions`, `{"version": ...}`),
SAPPING both ways (`sap` with a `blast` under the great spring; the city's diggers coming up in the camp), THE BRAKE (the
city run down when its spring falls), building sites (`"site": true`) and the `build` objective (the earthworks), the
`researched` condition (PREPARED CHARGES), `stay` with a `count`, `max_hp` (the gates by version, by d07 `spring`, the weak
ones), `spare` (Hollweg on his wall), `retag`, `wind` by team (the plates), countdown clocks, `if` by `past` flags and
`playing`, the solo pick and versus.

## Added by Act 3's engine step 0 (act3-engine0; docs/act3_engine0.md)

The code is scripts/campaign/mission_act3.gd (MissionAct3: MissionRun asks it for the keys neither it nor MissionAct2
knows; its state is MissionRun.act3, saved with the mission), the campaign-wide pieces in scripts/campaign/campaign.gd
(the ledger, the night's order, the ladder in any order, the ending) and scripts/campaign/campaign_credits.gd
(CampaignCredits). Test: tools/test_act3_engine0.gd.

| key / action / condition | what it does |
| --- | --- |
| mission `"climate"` (or the action `{"climate": {...}}`, `{"climate": {"off": true}}`): `{"cold": {"hatch": 0.5, "frost": {...}}, "wet": {"wind": 1.6}, "heat": {"pace": 0.9, "faction": "brood"}}` | THE CLIMATE as a mission rule (the worldwide plan: the Brood can't live in the cold, the Clockwork rusts in the wet). COLD: every Brood egg hatches at `hatch` of its pace (the father's breath is not slowed). WET: every Clockwork machine's wind runs down `wind` times as fast (fields and Winders wind it as ever). HEAT: the faction walks at `pace` (Unit reads MissionRun.climate_pace) |
| climate cold `"frost": {"row": 40, "side": "north" / "south", "kill": 20, "counter", "night_row": 60, "period": 240, "phase": 0}` | THE FROST LINE: a row of cells; an egg on the frozen side (north = rows above it) for `kill` seconds dies (FROZEN, counted). With `night_row` and `period` the line moves from `row` (noon) to `night_row` (midnight) and back (e07's highland nights). Drawn as a pale frozen field with a ticked edge; a frozen egg shows FROST and its seconds. MissionAct3.frost_line(), frozen_at(p) |
| condition `{"frozen": {"at_least"}}` | eggs the frost has killed so far |
| `{"stop_work": {"at": area / [x, y] / tag, "within": 12, "secs": 60, "faction": "clockwork" (default) / "team" / "side" / "tag", "spare": side, "name", "counter"}}` | THE STOP-WORK (Hollweg's pattern on a bell: e09, e17, e20): every Clockwork machine of them within the ring runs down to nothing and stays so for `secs` (one walking in stops too); the `spare` side's go on (the guild's own). The bell's rings go out from it, STOP-WORK and its seconds over it. d07's BRAKE with a radius and an end |
| conditions `{"stopped": {"name", "at_least"}}`, `{"stopping": name}` | machines it stopped so far; it rings now |
| `{"made_call": {"at", "within": 25, "secs": 60, "to": area, "tag" / "team" / "side" (default every Brood team), "name", "counter"}}` | THE MADE CALL (Lindqvist's call from the opened records: e20): for `secs` every SCRIPTED creature that comes within reach turns off its road to `to`, once each (a person's creatures never). d08's lure post with a time instead of one pull. THE MADE CALL over it, green rings |
| conditions `{"called": {"name", "at_least"}}`, `{"calling": name}` | creatures it turned; it sounds now |
| `{"warmth": {"tag" / "team" / "side", "fires": tag, "within": 5, "loss": 1.0, "floor": 0.0, "name", "counter", "on"}}` | WARMTH (e15, the Cold Forge): out of every fire's ring (any living thing with the `fires` tag: a brazier, a building, a man with a torch) a unit loses `loss` % of its health a second (never under `floor` of it; `counter` counts the cold's dead); COLD over it, the fires' warm rings, for that side's player |
| condition `{"cold": {"name", "at_least" / "below"}}` | how many are out in the cold now |
| `{"flight": {"tag": the flyer, "route": [areas or [x, y]], "speed": 60, "mark": tag, "within": 8, "for": side, "reveal": true, "name", "counter"}}` | THE FLIGHT PART (e05: Father Inácio's flight): the flyer goes along the route by itself (the story's flight, not its orders); every one of the `mark` tag that comes within `within` tiles is MARKED for good (pinged, MARKED, a ring round it, counted) and with `reveal` stays on that side's screen. The way still to fly is drawn dashed |
| conditions `{"flown": name}`, `{"marked": {"name", "at_least"}}` | the route's end reached; marked so far |
| campaign.json `"ledger": {"marks": [{"id", "label", "if"}], "bands": {"strong": 10, "middle": 5}, "lines": {band: words}}`; Campaign.ledger(), ledger_holds() | THE LEDGER (e20): one mark for each thing the campaign brought to Rome, each a condition decided from the progress (`past`, `colonies`, `won`, `all` ...); the count's band STRONG / MIDDLE / WEAK and the King's words for it. The 17 marks of docs/campaign_act3_plan.md "THE LEDGER" are in |
| `{"ledger": {"counter", "flag": "ledger_band", "show": true, "title"}}` | the ledger counted now: the flags `ledger` (the count) and `ledger_band`, the counter set; the LEDGER card (every mark, held or not, the band, the King's words; solo it holds the match until CLOSE) |
| condition `{"ledger": {"band": "strong" (or a list), "mark": id, "at_least", "below"}}` | in the match and before it (Campaign.cond_before: units, waves, lines, versions) |
| condition `{"colonies": {"share": 0.5}}` | the share of the war clock's colonies (progress `"colonies": {region: holder}`, written by the war map's Act 3 clock, build step 2) still the Crown's; no clock yet: false |
| condition `{"won": mission}` | that mission won (in the match and before it) |
| `"past"` with a list: `{"past": {"e03_virginia.virginia": ["some", "many"]}}` | (Campaign.past_is) any of the values will do (in the match and before it) |
| campaign.json `"nights": {group: [missions]}`; condition `{"night": "fresh" / "normal" / "grown"}` (or a list) | THE NIGHT's ORDER (e16-e18 in any order): the first of the group played FRESH, the last GROWN, the ones between NORMAL (Campaign.night_rank / night_word); the rank is kept in the progress as it was won (`night_rank`), so a replay plays the same night. Before the match it reads Campaign.asking (the briefing's / version's mission). Use it in `versions` picks or on units and waves |
| team `"roster": {"allow", "new", "if_won": {mission: [pieces]}}` | THE LADDER IN ANY ORDER (Act 3's rungs C10-C12, K8-K9, B8-B9): a piece of `if_won` joins the allow-list once that mission is won (Campaign.roster_denied). tools/campaign/roster_ladder.py writes it (ANY_ORDER: from C10 / K8 / B8 a mission's allow-list is the line's Act 2 kit + its own rung, the other Act 3 rungs as `if_won`) |
| choice `"final": true` (and `"time": 0`) | THE FINAL CHOICE: no timer (no default is ever taken for the player); `final` also holds a solo match while it is open (and again after a load) and lets go as it was when answered. `"time": 0` alone: no timer, the match goes on |
| `{"ending": "rome_holds" / "rome_falls" / "hard_way"}`; condition `{"ending": id}` | THE ENDING: kept with the mission's flags (`ending`), and Campaign.record writes it into the progress (Campaign.ending()) |
| mission `"credits": true`; CampaignCredits.play(parent, ending, done) | THE CREDITS after the mission's ending (won, or any end of a versus match), before its end screen: campaign.json `"credits": {"sections": [{"title", "names"}], "last": {ending: line}, "end": line}` rolled over THE WAR MAP's last state, then THE KING'S STUDY (the Rome hub's painting, his pipe smoking) with the ending's last line and the `end` line. A first tap quickens the roll, a second goes to the study, Esc ends it. The war table's THE CREDITS rolls them again once the campaign has an ending |

## Added by Act 3's e01_brazil (e01-brazil; docs/campaign_e01_build.md)

| what | does |
| --- | --- |
| mission `"version_data": {version: {"map", "areas": {name: rect}, "teams": {id: {"faction", "colour", "camera", ...}}, any other key}}` | A VERSION'S OWN MAP (Campaign.version_data(m, ver)): the version picked (MissionAct2.version_of) lays its keys over the mission before it is played: `map` and any other top-level key (`light`) replace the mission's, `areas` replace the named areas (one area name, two maps: the triggers stay the same), `teams` merge into the team of that id (the fire fought second is the Brood on one road, the Clockwork on the other). Used by Campaign.make_cfg (the match), MissionRun.setup (the run) and the briefing's map picture; Campaign.problems checks it (an unknown version, a map file missing, an area the mission has not got, an unknown team or faction). A save keeps the version in its flags, so a load lays the same data. |
