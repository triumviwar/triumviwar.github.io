# Act 1, "The Smugglers' River": what was built (job act1-a03b_smugglers)

The a03 slot's OTHER BRANCH in Act 1's story tree (docs/campaign_act1_tree.md, "a03": A03b THE SMUGGLERS' RIVER),
opened when b01's `teles` is QUIET (the Crown was not told what came out of the station). The same month as
a03_plateau (September 2767), the same cloud mountain, the same Valadares; but the Crown does not know, so he pays river
smugglers and climbs the mountain's BACK face by NIGHT. A quieter, sneaking mission: sleeping sentries to slip past (or
silence fast), a thick night mist, a dawn the smugglers will not wait for. ALL TEXT IS PLACEHOLDER for the owner.

The slot's two branches also got their VERSIONS (by b01 `saved`, each guide showing a path): see "The versions".

## Files

| what | file |
| --- | --- |
| the mission (generated) | campaign/missions/a03b_smugglers.json, by tools/campaign/make_a03b_mission.py |
| the map (generated) | campaign/maps/smugglers_face.json, by tools/campaign/make_smugglers_face_map.py |
| stand-in stills | campaign/stills/a03b_01..05.jpg, by tools/campaign/make_a03b_stills.py (prompts below) |
| texts pt / es | tools/i18n/campaign/a03b_smugglers.txt (+ the versions' lines in a03_plateau.txt), then python3 tools/i18n_build.py |
| the pilot (WATCH) | scripts/campaign/pilots/a03b_smugglers.gd (made from a03_plateau's) |
| the sim | tools/sim_campaign_a03b.gd (drives that pilot) |
| the test | tools/test_campaign_a03b.gd (also checks a03_plateau's versions) |
| the map preview | assets/maps/campaign_smugglers_face.png (tools/make_map_previews.gd campaign:smugglers_face) |
| a new role | scripts/campaign/rebels.gd "mendonca" (the river trader's art stands in) |
| a03's versions | tools/campaign/make_a03_mission.py (rerun: campaign/missions/a03_plateau.json) |
| an engine fix | scripts/campaign/campaign_menu.gd _end_panel: a side's "next" may be a list (the nest's win crashed the end panel with a list) |

## The map: the back of the cloud mountain (128 x 112, the jungle biome)

The same tepui as campaign:cloud_plateau, seen from the north. The SMUGGLERS' RIVER runs along the top edge with
MENDONÇA'S COVE (a sand bar, the boat; the exit), the smugglers' camp and the powder by it; the forest at the foot with
trails and two clearings (the Sire comes home through them); the BACK FACE (the plateau's north cliff) climbed by THE
CHIMNEY (north-west: a 4-wide ramp between two sandstone walls, 9 cells long) or THE LEDGE (north-east: 5 wide, a wall on
its cliff side); on the top black pools, towers and scrub, THE COLD SPRING (east), THE WATCH ROCK (west edge) and the
NEST'S HOLLOW in the south-middle (two ramps down from the north), the RIM north of it. Two SENTRY ROCKS (sen_w at
(18, 63), sen_e at (84, 58)) are set about 8 tiles off the straight ways between the ways up and the marks: a careful
party passes them, a careless one (or one that spreads out) wakes them.

## How it plays: THE PARTY (the default side; solo, or versus against the nest)

- The party: Valadares, Mendonça (the smuggler; waits at the cove like Benedito in a03), two of Valadares' own men,
  three smugglers (musketeers named Smuggler), the guides by the version, the smugglers' powder (a pinned Powder Wagon).
  No Teles men (the Crown was not told). Night (jungle_night), mist sight 0.42 (a03: 0.5).
- PART 1, THE BACK FACE: up the chimney or the ledge. On the top: the survey's objective, WALK SOFTLY, and Mendonça warns
  about the sentries.
- THE SENTRIES (new in this mission, both sides' games): two pairs of Raptors asleep on rocks (team `sentries`, sleep
  within 4 tiles by the party; woken they hunt the party within 20 tiles). Woken: "One is awake!", the optional objective
  SILENCE (kill it before it cries out, 20 s) and WALK SOFTLY failed; all of that pair dead in time = "Quiet again", the
  nest sleeps on; any of it still standing at 20 s = the cry, the nest wakes (Part 3 at once, the survey cut).
- PART 2, THE SURVEY: three marks (a03 has four), 40 s each (a STAY), any order: the COLD SPRING (its water runs to the
  smugglers' river: two rivers from one mountain), the RIM (the hollow revealed 60 s, Linnea seen, Mendonça: "I will not
  carry those"), the WATCH ROCK (both ways down revealed). The nest sleeps as in a03 (6 tiles wakes it).
- THE MAP: the very same choice as a03 (id `map`, side party, options drawn / withheld, default drawn, the same two-goods
  wording), so later missions read it the same way under a03_plateau's id.
- PART 3, THE NEST WAKES: the choice made, the nest woken or DAWN; the sentries wake too; the light goes grey; the Sire
  comes home up the way NEAREST Valadares (chimney if he is in the west half, else the ledge); the party crosses the top
  to the other way and down to the cove before Mendonça's boat leaves (4:30), everyone counted (exit; flag `party`
  few / some / all); Valadares goes last.
- Losses: Valadares killed; DAWN (13:00) before the survey is done (Mendonça will not be seen on the river by day: the
  Crown's river patrol); the boat gone without Valadares.
- Flags set: `map`, `party` (+ `party_n`), `survey` full / cut, `linnea` seen, `sire_way` chimney / ledge, `version`,
  and `crown` = not_told (new, so a later mission can tell this branch apart without reading branch_of).

## How it plays: THE NEST (the solo side pick, or the friend in versus)

As in a03: the hunters (and every new one) asleep while the workers work; the SENTRIES asleep too (scripted, woken by
the party as above); the scripted party climbs by the chimney, takes the watch rock, the rim, the spring, and goes down
the way the Sire did not come. From Part 3 the Sire is the nest's: kill Valadares or bring the party under half. The
escort and Valadares' toughness by difficulty are a03's (campaign-fixes-1121).

## The versions (BOTH branches of the slot: a03_plateau and a03b_smugglers)

Picked once before the match by the engine's `versions` (MissionAct2.version_of) from b01 `saved`, kept in the flag
`version`, shown on the briefing by its label; units and lines read `{"version": ...}`. A missing b01 reads as its canon
("some": ONE GUIDE). The guides' old conditions (past saved) were replaced by the version, with the same result.

| version (b01 saved) | a03_plateau (the Lost Plateau) | a03b_smugglers (the Smugglers' River) |
| --- | --- | --- |
| no_guide (few) | no guide, no path lit; NEW: two hired men from the Barra (tag barra_men, line v_barra); 8 people | no guide; Mendonça lends two more smugglers (m_more); 9 people |
| one_guide (some: canon) | as built: one guide lights the waterfall stair; 7 people | one guide lights the chimney; 8 people |
| two_guides (many) | both ways lit; NEW: the second guide shows the patrols' rounds (g_rounds, 2 min); 8 people | both ways lit, and the second guide shows where the sentries sleep (g_sentries, 2 min); 9 people |

Other b01 flags are read in both as in a03: eggs taken (four young more), turtle early (a second Mound Turtle), rival
standing (the red pack in the forest at the foot), pieter (a line). a03's teles told (six Teles men) stays a03's: by the
tree's rule a03b is only played when teles is quiet.

## The flags read and set

- Read: b01_specimen `saved` (the version), `eggs`, `turtle`, `rival`, `pieter`. (`teles` decides WHICH branch: the merge's
  wiring, below.)
- Set (read later under a03_plateau's id, the engine's branch_of): `map` drawn / withheld (a05 / a05b, a07's versions),
  `party`, `party_n`, `survey`, `linnea`, `version`, `sire_way`; the nest's win `plateau` kept; new `crown` not_told.

## The wiring the merge must do (this job did not touch it)

1. b01_specimen's "next" for the pack (side `sire`): a list by `teles`:
   `{"sire": [{"if": {"flag": {"teles": "quiet"}}, "id": "a03b_smugglers"}, {"id": "a03_plateau"}], "rival": ""}`.
   Note: since the flip (0.38.49) b01 always sets teles QUIET (its canon), so a03b becomes the usual road and a03 the
   road only for old saves / a b01 that sets teles told. If the owner wants a03 kept as the common branch, b01 needs a
   way to set `teles` told again (a choice or a version); that is b01's job, not this one. Also, a b01 with no `teles`
   flag at all goes to the default (a03_plateau).
2. campaign/campaign.json, the Naturalist storyline's "missions": add "a03b_smugglers" after "a03_plateau" (the list
   orders the hub's LIST and the war map; both branches can stand there, only one is ever played). Its hub "after" /
   talks that name a03_plateau already read a03b through branch_of only where they go through Campaign.flag /
   Campaign.is_done; check CampaignMenu.hub_now / talk_lines with a progress that has only a03b done (test_campaign_a03's
   _hub builds its progress by hand with a03's id).
3. No only_if is needed (b01's next picks the branch). Optional: `"only_if": {"past": {"b01_specimen.teles": "quiet"}}`
   on a03b and the opposite on a03 if a replayed b01 can change teles.
4. The war map (campaign/warmap.json): a pin for a03b (the back of the mountain, north of a03's pin; place "The cloud
   mountain's back face", date September 2767) if pins are per mission; its rules read a03's flags, which hold for a03b.
5. a05_specimens / a05b_long_way read `a03_plateau.map`: nothing to do (branch_of).
6. docs/chatterbox_todo.md and docs/chatgpt_later.md got a row / a note here; the merge keeps both sides of any conflict.

## Balance (tools/sim_campaign_a03b.gd: the pilot, which WATCH also uses)

The pilot walks Valadares by waypoints (up the chimney or the ledge, the three marks in turn), the musketeers round him
fighting anything awake within 6 tiles (the sleeping sentries are not foes to it, so it passes them), the guides at his
heels, Mendonça waiting at the cove; it answers the map; in Part 3 it crosses the top to the way the Sire did not come.
The nest's pilot does nothing while asleep, then sends every hunter and the Sire at the nearest of the party. The machine
was badly overloaded while these ran (each run was retried after the system killed it for memory); the results are
single runs, so the "party" band varies run to run.

| side, run (b01's canon unless said) | result | time |
| --- | --- | --- |
| party, WATCH (tools/test_campaign_watch.gd full) | WON | 4:55 |
| party, active, NORMAL, by the chimney | WON, `party` few (3 of 8); an earlier run some (5 of 8) | 4:51 |
| party, active, EASY | WON, all (8) | 4:58 |
| party, active, HARD | WON, all (8) | 4:54 |
| party, active, by the ledge | WON, all (8) (the Sire came up the chimney; the party went down the ledge) | 4:52 |
| party, active, few saved (NO GUIDE) | WON, all (9) | 4:54 |
| party, active, many saved (TWO GUIDES) | WON, all (9) | 4:57 |
| party, passive | LOST at dawn (13:00): checked by the test (not simmed: the machine was too slow) | 13:00 |
| nest, active, NORMAL | LOST: the party got away, 11 of 14 (a03's nest on NORMAL loses the same way since campaign-fixes-1121) | 5:01 |
| nest, active, HARD | LOST: the party got away, 17 of 20 | 5:04 |

Reading: like a03 the bot knows the way; a person in the night mist explores, wakes a sentry now and then and must
kill it within 20 s, so a party player probably takes 8-12 minutes, inside the 13:00 dawn. Part 3 is the fight: the
Sire hunts the nearest of the party (on NORMAL it reached the cove first once and met the men coming down: 3 of 8).
The nest's side, as in a03, is hard for a bot that just charges: the escort holds.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each prompt stands alone)

House style as a03: an oil painting in the manner of an 18th-century history painting, visible brushwork, 3:2 landscape
(cut to 1280 x 853), no text or lettering anywhere. Valadares tall, weathered, Portuguese-Brazilian, a wide hat, a brass
compass on his chest, a machete. The SMUGGLERS in brown and undyed linen, bare feet or sandals, knives and old muskets,
no uniforms; Mendonça a broad, grey-bearded river man with a straw hat. The creatures REPTILIAN, olive-brown scales with
VENOM-GREEN frills and spines, never insect-like. NIGHT scenes lit only by a cloudy moon and a hooded lantern. Save each
as `art/campaign/stills/a03b_0N.png` and cut it to 1280 x 853 into `campaign/stills/a03b_0N.jpg`.

- a03b_01 THE SMUGGLERS' RIVER. "Oil painting, 18th-century history painting style. Night on a narrow jungle river: a long
  smugglers' boat with bales and casks drawn up on a sand bar; a grey-bearded river man in a straw hat holds a shuttered
  lantern; a tall explorer in a wide hat with a brass compass on his chest steps ashore with men in brown linen carrying
  muskets. Above the black forest rises the sheer dark back of a flat-topped mountain, its top in cloud, a cloudy moon.
  Hushed, secret, deep blue light with one warm lantern glow. 3:2 landscape, no text." (References:
  campaign/stills/a03_01.jpg (the mountain), campaign/stills/b01_07.jpg (the river and the canoe), campaign/stills/p01_05.jpg (the style).)
- a03b_02 THE CHIMNEY. "Oil painting, 18th-century history painting style. Inside a narrow cleft in a sandstone cliff at
  night, men climb hand over hand with their backs against one wall and their feet on the other, a rope hanging down the
  middle; a local guide in plain clothes leads, a tall explorer in a wide hat below him, men in brown linen with muskets
  slung; moonlight falls in a thin line from the top of the cleft. 3:2 landscape, no text." (References:
  campaign/stills/a03_02.jpg (the climb), campaign/stills/p01_05.jpg.)
- a03b_03 THE SENTRY. "Oil painting, 18th-century history painting style. Night on a misty mountain top: on a flat rock
  a lean two-legged reptilian hunter lies curled asleep, olive-brown scales, a venom-green frill folded flat; below the
  rock, in the mist, three men creep past bent double, one in a wide hat raising a hand for silence. Cold moonlight,
  breath held. 3:2 landscape, no text." (References: art/redraws/raptor_walk_se_chatgpt.png (the hunter),
  campaign/stills/a03_03.jpg (the mist), campaign/stills/p01_05.jpg.)
- a03b_04 THE MAP BY LANTERN. "Oil painting, 18th-century history painting style. The last hour before dawn on a
  cloud-wrapped mountain top: a tall weathered explorer kneels at a flat rock and draws a map on parchment by the light
  of a hooded lantern, a compass beside it; two smugglers in brown linen keep watch toward a misty hollow; the sky a deep
  violet turning grey at the edge. 3:2 landscape, no text." (References: campaign/stills/a03_04.jpg, campaign/stills/p01_05.jpg.)
- a03b_05 DOWN TO THE BOAT. "Oil painting, 18th-century history painting style. Grey dawn on a jungle river: a long boat
  pulls away from a sand bar, men in brown linen row hard, a tall explorer in a wide hat looks back; behind them the
  dark back of a flat-topped mountain, and on its cliff edge, small against the sky, the huge shape of a tyrannosaur-like
  reptile with a green crest. 3:2 landscape, no text." (References: campaign/stills/a03_05.jpg, campaign/stills/a03_01.jpg,
  campaign/stills/p01_05.jpg.)

The King's pages reuse b01_01 (the King with the mapmaker's report).

## The voice lines

63 lines (2 of them the roster ladder's NEW cards): Valadares 37, the King 9, Mendonça 9 (NEW VOICE: a river smuggler,
older, dry, Brazilian Portuguese accent), the guide from Nazaré 3, the Mountain (narrator) 3. The table is the
mission's "lines" (campaign/missions/a03b_smugglers.json), voice folder campaign/voice/a03b/. a03_plateau's versions add
v_barra (Valadares) and g_rounds (the guide). Listed in docs/chatterbox_todo.md.

## What is placeholder

Every line, the briefing, the debrief, the stills (stand-ins drawn in code), Mendonça's art (the river trader's), the
map's look (no new props: the boat, tents, crates, mist wisps).

## Claude's choices for the owner

1. The sneak mechanic is SENTRIES that wake within 4 tiles, and a 20-second chance to silence them before the nest
   wakes; no new engine piece (sleep + a clock + a count). Another would be a "lantern" (being seen in the light);
   left out as it needs engine work.
2. Three survey marks, not four (the back face is smaller, and the night is the clock); the same 40 s each.
3. DAWN (13:00) replaces the rains (14:00) as the time limit: the smugglers fear the Crown's river patrol by day.
4. Mendonça is a new character (working name), a river smuggler who knows the mountain's back; he waits at the cove like
   Benedito and has the dry lines. Benedito is not in this branch (he is the Crown commission's man in a03).
5. The party is two of Valadares' own men + three smugglers (a03: four commission men), so it is the same size (8 with
   the guide and Mendonça) but nobody is the Crown's.
6. The versions add something on each end, not only the guides: no guide = two more hired guns (a03: men from the Barra;
   a03b: Mendonça's men), two guides = one more piece of knowledge (a03: the patrols' rounds; a03b: the sentries'
   rocks), so "few" is not simply harder and "many" not simply easier.
7. The map choice is copied word for word from a03 (both goods), so a later mission never has to ask which branch.
8. A new flag `crown` = not_told, in case a later line wants to say the Crown learned of the mountain late.
9. The patrols on the top are two Raptors a round (a03: three) and the prowlers come two every 2:00 (a03: three every
   1:40): it is a quieter night; the sentries are the danger.
10. The King's frame: he got the report "years later, from his own hand", and does not blame him.

## Tests run

All run headless with Godot 4.7 stable, one at a time (a private user:// folder):
- tools/test_campaign_a03b.gd: 0 failures (162 checks: data, texts, branch_of and next, seats, map and stills, the
  three versions of both branches, the sentries woken / silenced / crying out, the party played through both ways with
  the flags read under a03_plateau's id, the defeats, the nest, the difficulty).
- tools/test_campaign_a03.gd: 0 failures (its "few saved" check now expects the two Barra men: 8 people, was 6).
- tools/test_campaign.gd: 0 failures. tools/test_story_tree.gd: ALL PASSED.
- tools/test_roster_ladder.gd: 0 failures. tools/test_war_map.gd: 0 failures. tools/test_map_previews.gd: PASS (the
  bundled assets/maps/campaign_smugglers_face.png made by tools/make_map_previews.gd).
- tools/test_campaign_watch.gd full only=a03b_smugglers,a03_plateau: PASSED, both WATCHED runs won.
