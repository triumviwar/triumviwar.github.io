# Act 1, "The Marseille Docks": what was built (job act1-a01b_marseille)

THE STORY TREE (docs/campaign_act1_tree.md), slot a01, the Crown line: the OTHER DISTINCT MISSION of the slot, opened when
p01's `families` is LEAVE (the families were left on the road to chase the raiders; the raiders got away by sea). It
carries `"branch_of": "a01_presses"`, so every later mission reads its flags under a01_presses' id (Campaign.done_entry).
Also built here: THE VERSIONS of both a01 missions by c01 `saved` (few / some / many).

Spring 2768, told by young Father Tomasz, the King framing it in Rome and old Tomasz (the Cardinal) saying one line in the
frame, as a01. EVERY LINE OF TEXT IS A PLACEHOLDER for the owner to rewrite (short and plain on purpose). The stills are
stand-ins.

The rules it keeps. TWO GOODS: the slot's choice THE PRESSES is the very same as a01's (burn: no word of the Assembly's
survives; seize: the Church prints catechisms in Lyon). THE CROWN AND THE CHURCH ARE THE GOOD SIDE: Tomasz asks for the
porters ("dock men paid by the day") to be taken alive, feeds the stirred refugees; the Captain's riders ride to Lyon.
REDEMPTION IS A CHOICE: Tomasz chasing the raiders is his own penance for the families (the Cardinal: "God used it
anyway"); nobody is rescued into goodness. THE THREE MISSION RULES: every step says what to do (the objectives name the
three places, the door, the 15 s), NO WAITING (a landing every 55 s, the leads, the Watch's hints, Part 3 is told, not
waited for: see "No waiting"), the feel (see "What is placeholder").

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a01b_marseille.json`, written by `tools/campaign/make_a01b_mission.py` (edit the script, run it) |
| the map | `campaign/maps/marseille_docks.json` (`campaign:marseille_docks`), written by `tools/campaign/make_marseille_map.py` with the city generator (`--ascii` prints it) |
| the stills (stand-ins) | `campaign/stills/a01b_01.jpg` .. `a01b_04.jpg`, drawn by `tools/campaign/make_a01b_stills.py`; the King's pages reuse `p01_01` |
| texts pt / es | `tools/i18n/campaign/a01b_marseille.txt`; the words shared with a01 (the versions' labels, Herr Brandt, his and Tomasz's shared lines) in `a01_presses.txt`; then `python3 tools/i18n_build.py` |
| the pilot (WATCH) | `scripts/campaign/pilots/a01b_marseille.gd` |
| the sim | `tools/sim_campaign_a01b.gd` (`-- active layout=north|south|east saved=few|some|many|none diff=easy|normal|hard until=<s> save_at=<s>`) |
| the test | `tools/test_campaign_a01b.gd` |
| a01_presses (the sibling) | `tools/campaign/make_a01_mission.py` (the versions, the next list), its JSON, `scripts/campaign/pilots/a01_presses.gd` (calms the refugees first), `tools/test_campaign_a01.gd` (a `_versions` section, the next list) |

## The map: Marseille (128 x 96, grass, spring; the city generator, seed 2768)

- THE SEA on the west; THE VIEUX-PORT, a basin of water running east into the town, ONE BRIDGE over it (the boat bridge,
  x 72) and the way round its east end (the Quai des Belges).
- THE NORTH QUAY under LE PANIER (the old town's hill: high ground, a stair south to the quay, one east to Belsunce, one
  west down to the Joliette). THREE LANDING PIERS jut into the basin; the harbour office (CAPITAINERIE) on the quay.
- THE JOLIETTE (the strip of quay under the Panier's west face) and THE LONG MOLE out into the sea; THE BERTH at its end.
- BELSUNCE (north-east): warehouses and lodging houses; THE FAUBOURG (the refugees' camp) in the north-east corner.
- THE CANEBIÈRE east from the harbour's end, THE LOGE (the merchants' exchange) on it.
- RIVE NEUVE (south of the basin, the arsenal's warehouses), FORT SAINT-NICOLAS at the mouth (the garrison's yard),
  NOAILLES (south-east, the market streets, THE CHANDLER's).
- Twelve warehouse lots (`cand_1..12`: four in Belsunce, one in the Panier, four by the arsenal, three in Noailles),
  twelve houses, 59 areas.

## How it plays: THE CROWN (solo; co-op with the Harbour Watch; versus against the Free Assembly)

Opening (the King, the Cardinal, then young Tomasz): the raiders took ship; "we had left the families on the road to
catch those men. I could not let them go now"; crates marked as wine; Captain Delorme's company came down from Lyon to
watch the port.

The garrison (PURPLE) as a01's: Delorme, Tomasz (a Missionary), 12 Musketeers, 4 Horsemen, a powder wagon, 300 gold and
300 powder, the Barracks (Musketeers with the city's 40 gold a minute and 60 a depot). THE HARBOUR WATCH (PINK, the co-op
friend's; scripted alone): 6 Musketeers on the three piers. THE TOWN (YELLOW): its warehouses and houses, people on the
squares. THE FREE ASSEMBLY (GREEN).

- PART 1, THE GUNS LAND. A LANDING every 55 s (EASY 70, HARD 42), the piers in turn, the first at 0:35: two PORTERS and a
  smuggler with a musket (he walks with them). The porters carry the crates to the nearest of THE ASSEMBLY'S DEPOTS still
  standing: four of the twelve warehouses, DISGUISED as the town's (a01's engine: a Crown man must stand 5 s within 2
  tiles of the door: a warehouse is searched). A porter who reaches a depot adds one to THE GUNS LANDED; AT 14 THE ASSEMBLY IS ARMED (lost). A
  porter at a plain warehouse brings nothing. FOLLOW THE MONEY (optional): Father Tomasz standing 15 s at the
  CAPITAINERIE, the LOGE and the CHANDLER's: each gives away a depot (the harbour master's papers, the merchant, the
  chandler's boy). THE WATCH'S HINT at 6:00 and every 2:30 (EASY 5:30, HARD 7:00). A depot found: three militia and a pikeman
  come out (its 400 health whole). BURN THE FOUR DEPOTS (each takes 3 guns off, 60 gold; the porters on
  their way turn to the next depot).
- PART 2, THE PAYMASTER (6 s after the fourth depot). Aubanel, the Assembly's paymaster, runs from the LOGE along the
  north quay for the ship at the end of the LONG MOLE, two militia with him, four more on the mole's root. TAKE HIM ALIVE
  (a CAPTURE, optional: he can't be brought under a quarter; there, with a Crown man beside him, he is taken). If he
  stands 30 s at the berth (EASY 45, HARD 20) the ship's boat takes him and he sails: `paymaster` fled, the story goes on.
- PART 3, LYON, TOLD (no map: the tree's "the presses come later in Lyon as one burning house"). The ledger (taken) or a
  porter (fled) names a printing house in Lyon; Delorme's riders find it burning, set alight by its own men; the presses
  and the type pulled out of the fire. THE PRESSES (the same choice as a01_presses: BURN / SEIZE FOR THE CHURCH,
  default burned, 120 s), then the win: THE GUNS DID NOT REACH THE ASSEMBLY.
- THE DEFEATS (retry): the guns at 14; Father Tomasz killed (he is a primary protect: in battle he is wounded, not killed).

## How it plays: THE FREE ASSEMBLY (versus only)

The friend walks the porters, the smugglers, the depots' men, the paymaster. Its objectives: LAND THE GUNS (14) or
SILENCE THE PRIEST. Where its depots stand is THE LAYOUT, told in a line. Its win sets `port` armed.

## Where the depots stand: THE LAYOUT

A choice of the Assembly's side whose default is `random` (the match's seed), as a01's presses:

| layout | candidates | depots |
| --- | --- | --- |
| `north` | 1, 3, 5, 10 | two in Belsunce and one in the Panier (north of the basin), one by the arsenal |
| `south` | 2, 6, 7, 12 | Belsunce, the arsenal, two in Noailles |
| `east` | 3, 8, 9, 11 | two in Belsunce's east, Noailles' east, the arsenal's south end |

The exits that count a gun open only for the layout picked (triggers `lay_<layout>`), so a porter passing a plain
warehouse's lot counts nothing.

## THE VERSIONS (both a01 missions): c01_thirteenth `saved`

A missing flag (c01 not played) reads as c01's default, SOME. The engine's `versions` (flag `version`, the briefing shows
the label) and `{"version": id}` conditions.

| c01 `saved` | a01_presses (Lyon) | a01b_marseille (Marseille) |
| --- | --- | --- |
| few (FEW) | no refugees; Tomasz: "Lyon was strange to all of them" | no refugees; Tomasz: "the port was strange to all of them" |
| some (SOME, default) | 12 refugees on FOURVIÈRE (spared). From 3:00 every 40 s, while Tomasz has not calmed them, two take the Assembly's coin (CONVERT, tag `stirred`) and carry its papers to Saint-Jean: on a square each raises the temper +1 (as a runner). Optional objective: Tomasz 20 s among them = CALMED (bread and the Captain's word of work), no more stirred | 12 refugees in THE FAUBOURG. From 2:30 every 40 s two turn porters (walk to the nearest depot: +1 gun each) until Tomasz calms them (20 s) |
| many (MANY) | 8 refugees + 4 NUREMBERG MEN with muskets join the Watch (to Saint-Jean, then hold); at 2:30 a Nuremberg carter gives away the first press still hidden | 8 refugees + 4 Nuremberg men with the Watch (to the third pier); at 2:00 the carter gives away a depot |

Herr Brandt (a Nuremberg elder, a new minor speaker) says their lines in both missions. The tree's "from none, to a
crowd the Assembly stirs, to a quarter that helps the Watch".

## Flags

READ: p01 `families` (the branch itself: `only_if` leave; its opening is written for "left"), c01 `saved` (the
version). SET (kept when won):

| flag | values | why |
| --- | --- | --- |
| `presses` | burned / seized | THE PRESSES (the slot's choice, the same id, options and default as a01's); `next` reads it |
| `lyon` | calm (always, on a Crown win) | later missions read `a01_presses.lyon` (a06's Lyon men, a04, d01, the war map): in this branch Lyon never stirred, its press burned by its own men |
| `port` | calm (under 5 guns landed at the end) / sullen / armed (the Assembly won) | the branch's own temper; `port_n` the number |
| `paymaster` | taken / fled | for a later mission or Act 2 (the ledger names Paris) |
| `layout`, `version` | | kept as the engine does |

NOT set: `printer` (a06 reads `a01_presses.printer` taken for Fairleigh's line about "the printer the young Father took
at Lyon": in this branch there was none, so a06 says its "no word from inside the city" line).

## The wiring the merge must do (not done here)

1. `campaign/missions/p01_leaf.json` (and `make_m1_mission.py`'s copy of the line): `"next": {"crown": [{"if": {"flag":
   {"families": "leave"}}, "id": "a01b_marseille"}, {"id": "a01_presses"}], "rebels": ""}`. (p01's default families is
   leave, so a timed-out choice leads here.)
2. `campaign/campaign.json`: the Crown line (id `prologue`) lists `a01b_marseille` after `a01_presses` (Campaign.mission_ids
   then covers it: tools/test_campaign.gd's checks of every mission). The hub's talks "after": "a01_presses" should get a
   twin entry for a01b (the King's and the Cardinal's lines are about Lyon).
3. `only_if` on a01b is set here ({"past": {"p01_leaf.families": "leave"}}). Claude's choice: a01_presses gets NO
   `only_if` (old saves that reached it after leaving the families keep it open); the merge may add
   `{"not": {"past": {"p01_leaf.families": "leave"}}}` if the owner wants the branches strictly apart.
4. a06b_pulpits (built in parallel) is the seized branch of both a01 missions' `next` (already written here).
5. Optional: `tools/campaign/roster_ladder.py` may list a01b under C2 (here the generator applies a01_presses' rung, so
   the teams' rosters and the NEW card are a01's).
7. The war map (`campaign/warmap.json`): a pin for Marseille under a01's slot (the a01 pin reads `a01_presses.lyon`,
   which a01b sets calm).
8. scripts/lang: rebuilt by tools/i18n_build.py at the merge as usual.

## Balance (tools/sim_campaign_a01b.gd: the pilot, NORMAL unless said)

The pilot plays fair: it does not know which warehouses are depots. Its riders go round every warehouse and house lot
(nearest first) stopping 4 s at each door, four Musketeers break a depot once found, the other Musketeers and the Watch
keep the three piers and shoot the porters, Father Tomasz calms the refugees (SOME) and follows the money; in Part 2
everyone goes for the paymaster. The headless sim runs slowly on a shared cloud machine (several jobs at once).

| run | result | time | guns landed |
| --- | --- | --- | --- |
| active, NORMAL, `north`, SOME (4 depots of 12, 5 s search) | WON, paymaster taken, `port` calm | 6:18 | 0 |
| active, NORMAL, `south`, MANY | WON, taken, calm | 4:30 | 0 |
| active, NORMAL, `east`, FEW | WON, taken, calm | 3:11 | 0 |
| active, EASY, SOME (random layout: `east`) | WON, taken, calm | 4:15 | 0 |
| active, HARD, SOME (random: `south`) | WON, taken, calm | 6:25 | 0 |
| active, NORMAL, `north`, SOME, the FIRST build (3 depots of 8, 3 s search, the door broken in) | won | 2:39 | 0 |
| passive (nothing done), NORMAL, `north`, FEW | LOST: the Assembly is armed (2 guns a landing) | 6:18 | 14 |
| a01_presses with its versions: active, NORMAL, `river`, SOME (default) | WON, `lyon` calm (the pilot calmed Fourvière first) | 7:43 | - |
| WATCH (tools/test_campaign_watch.gd, 240 s): a01b_marseille and a01_presses | the computer plays crown, nothing recorded | - | - |

Reading: the pilot is quicker than a person will be: it guards the piers from the first landing and its riders search
every door (a person probably needs 12-20 minutes and lets some porters through). A player who does nothing loses at
about 6:20 (every landing reaches a depot). The guns' pressure is real only while the piers are not held: that is the
lesson (hold the piers, then hunt). Numbers to tune with real players (the period, the guns' top, the search seconds).

## No waiting

The longest stretch with nothing new (MissionRun.longest_idle) in the pilot's runs: 11-21 s (OVER 45 s only for the passive run: 55 s, nothing done by the player). A landing every 55 s, the
leads, the version's lines at 0:30, the stirring every 40 s (SOME), the Watch's hint every 2:30 from 6:00, Part 2 at once
after the fourth depot, Part 3 told in lines over ~20 s, the choice.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each prompt stands alone)

House style as the prologues (campaign/stills/p01_*.jpg): an oil painting in the manner of an 18th-century history
painting, visible brushwork, 3:2 landscape (cut to 1280 x 853), no text or lettering anywhere. The Crown's men in PURPLE
coats; the Free Assembly's men in GREEN AND BLACK with green cockades. References: p01_05 (the style);
campaign/hub/rome_tomasz.png (the Cardinal, old: young Tomasz is the same face fifty years younger, clean-shaven, dark
hair). Save each as `art/campaign/stills/a01b_0N.png` and cut it to 1280 x 853 into `campaign/stills/a01b_0N.jpg`.

- a01b_01 THE VIEUX-PORT. "Oil painting, 18th-century history painting style. Morning over an old Mediterranean harbour:
  a long basin of blue-green water crowded with masts and small sailing ships, ochre and pink houses climbing a hill on
  the far side, a stone fort at the harbour mouth. On the stone quay in the foreground a young Catholic priest in a black
  cassock, clean-shaven, dark hair, about twenty-five, looks out at the ships, a little tired from travel, a small bag at
  his feet. Gulls, clear warm light. 3:2 landscape, no text." (References: rome_tomasz.png, p01_05.)
- a01b_02 CRATES MARKED AS WINE. "Oil painting, 18th-century history painting style. A busy harbour quay: a lighter
  (a flat cargo boat) tied to a short stone pier, porters in shirt sleeves carrying heavy wooden crates on their backs,
  one crate broken open on the stones showing musket barrels packed in straw. Two men in green and black coats with green
  cockades watch the porters. Barrels, sacks, ropes. Afternoon light. 3:2 landscape, no text, no lettering on the
  crates." (Reference: p01_05.)
- a01b_03 THE LONG MOLE. "Oil painting, 18th-century history painting style. Dusk at sea: a long stone breakwater runs
  out into the water, a dark two-masted ship waits at its end with a small boat rowing in. A heavy man in a dark merchant's
  coat runs along the breakwater clutching a leather-bound ledger; soldiers in purple coats with muskets run after him.
  Orange and violet sky reflected in the water. 3:2 landscape, no text." (Reference: p01_05.)
- a01b_04 THE BURNING HOUSE IN LYON. "Oil painting, 18th-century history painting style. Night in an old French city
  street: a tall house burning, flames in the upper windows, smoke. Soldiers in purple coats drag a heavy wooden printing
  press out of the door, others carry trays of metal type. A young Catholic priest in a black cassock stands in the
  street, lit by the fire, holding a few printed sheets. 3:2 landscape, no text, no legible writing." (References:
  rome_tomasz.png, p01_05.)

## The voice lines (for the owner's Chatterbox recordings)

Recorded lines go in `campaign/voice/a01b/<line id>.ogg` (or .wav / .mp3). THE KING, THE CARDINAL / FATHER TOMASZ,
CAPTAIN DELORME and THE SERGEANT OF THE WATCH as a01. NEW VOICES to design first: THE HARBOUR MASTER, A MERCHANT OF THE
LOGE, THE CHANDLER, AUBANEL (the paymaster), HERR BRANDT (a Nuremberg refugee elder, German accent; also in a01's
versions). "Marseille" (the narrator) and "the Free Assembly" can stay text. Every line's text and trigger is in the
mission's `lines` and `triggers` (the generator lists them in order). Every line of the mission (lines shared word for word with a01 can reuse a01's files):

| file (campaign/voice/a01b/) | voice | line |
| --- | --- | --- |
| k_open1.ogg | The King | The raiders who burned the Virginia farms did not stay to hang. They took ship. |
| k_open2.ogg | The King | The Cardinal followed them home. He was a young priest then. |
| c_open.ogg | Cardinal Tomasz | We had left the families on the road to catch those men. I could not let them go now. |
| t_open1.ogg | Father Tomasz | Their ship came in to Marseille. So did a great many crates, marked as wine. |
| t_open2.ogg | Father Tomasz | Captain Delorme's company had come down from Lyon to watch the port. He let me come with him. |
| k_open_a.ogg | The King | The Assembly left no account of that spring. Here is what it set out to do. |
| d_1.ogg | Captain Delorme | Lighters come in to the three piers, Father. Porters carry the crates to warehouses in the town. |
| t_1.ogg | Father Tomasz | Then we stop the porters, and find where they are going. |
| tip_1.ogg | Captain Delorme | Stop the porters before they reach a depot. A depot looks like any warehouse until our men stand at its door. |
| tip_2.ogg | Father Tomasz | Someone pays for all this, Captain. Let me ask at the harbour office, the Loge and the chandler's. |
| tip_powder.ogg | Captain Delorme | Ten shots a musket, Father, then the bayonet. The powder wagon fills them again: keep it near the men. |
| w_porter.ogg | Sergeant of the Watch | Porters on the pier, Captain! Crates on their backs, going into the town. |
| w_hint.ogg | Sergeant of the Watch | We followed a porter, Captain. He went into that warehouse there. |
| d_found.ogg | Captain Delorme | Muskets in the crates! This is one of theirs. Burn it. |
| t_found.ogg | Father Tomasz | The porters are dock men paid by the day. Take them alive if you can. |
| d_closed.ogg | Captain Delorme | One depot burning. The powder in it went up like a church bell. |
| n_guns7.ogg | Marseille | Half the guns are landed. Men on the quays wear green cockades now. |
| n_guns11.ogg | Marseille | The Assembly's men are handing out muskets in the back streets. |
| d_guns11.ogg | Captain Delorme | Father, they are nearly armed. Stop the porters or we lose the port. |
| h_lead.ogg | The Harbour Master | The lighters' papers say wine for a merchant at the Loge. Wine does not weigh like that. |
| t_lead1.ogg | Father Tomasz | The papers name a warehouse. I sent the Captain's men to it. |
| m_lead.ogg | A Merchant of the Loge | Aubanel pays for those cargoes. In gold, Father, and the gold is not his. |
| t_lead2.ogg | Father Tomasz | Aubanel rents a second warehouse. The merchant gave me the street. |
| c_lead.ogg | The Chandler | They bought rope, tar and empty casks. I deliver them to a warehouse every week. |
| t_lead3.ogg | Father Tomasz | The chandler's boy showed me the last one. He was glad to. |
| n_camp.ogg | Marseille | Nuremberg's refugees camp in the faubourg. They have no work and no bread. |
| b_camp.ogg | Herr Brandt | Father, men come to our camp with money. They want porters. Some of us will go. |
| n_stir.ogg | Marseille | Two of the refugees take the Assembly's coin and go to carry crates. |
| t_stir.ogg | Father Tomasz | They are hungry, not wicked. Let me go to them. |
| t_calm.ogg | Father Tomasz | I gave them what bread we had, and the Captain's word of work on the quays. |
| b_calm.ogg | Herr Brandt | Nobody here will carry for them now, Father. I promise you. |
| b_many.ogg | Herr Brandt | We are from Nuremberg, Captain. We know what comes of hidden work. We will help. |
| d_many.ogg | Captain Delorme | Four men with muskets and a quarter that keeps its eyes open. I will take them. |
| b_carter.ogg | Herr Brandt | One of our carters saw crates go into a warehouse. I will show you which. |
| t_few.ogg | Father Tomasz | Hardly any of Nuremberg's people came this far south. The port was strange to all of them. |
| d_2.ogg | Captain Delorme | Three depots burned. Their paymaster is running from the Loge. |
| t_2.ogg | Father Tomasz | Aubanel. His ship waits at the end of the long mole. |
| tip_3.ogg | Captain Delorme | Take him alive. His ledger will tell us who else he pays. |
| n_flight.ogg | Marseille | Aubanel runs along the north quay for the long mole. |
| n_berth.ogg | Marseille | Aubanel is on the mole. The ship's boat is coming for him. |
| n_escaped.ogg | Marseille | The boat takes Aubanel out to the ship. It sails. |
| d_escaped.ogg | Captain Delorme | Gone. Take the porters we caught. One of them will talk. |
| pm_taken.ogg | Aubanel | My ledger is in my coat. Read it, then. You will not like the names. |
| t_taken.ogg | Father Tomasz | He kept accounts like an honest man. Every crate, every name. |
| t_ledger.ogg | Father Tomasz | The ledger paid a printing house in Lyon, on the hill above the Saône. |
| t_porter.ogg | Father Tomasz | A porter told us where the money went. A printing house in Lyon. |
| d_lyon.ogg | Captain Delorme | My riders go to Lyon tonight. Pray we are in time, Father. |
| n_lyon.ogg | Marseille | Lyon, three days later. The printing house was burning when the riders came. |
| t_lyon.ogg | Father Tomasz | Its own men had set it alight. We pulled the presses and the type out of the fire. |
| d_ask.ogg | Captain Delorme | Half burnt already, Father. I say we finish it. Every letter. |
| t_ask.ogg | Father Tomasz | The same letters could print the catechism, Captain. The weavers read what is put in their hands. |
| d_burned.ogg | Captain Delorme | Into the fire, then. Nobody prints Varenne's words from this type again. |
| t_burned.ogg | Father Tomasz | We let it burn. The lead ran like water between the stones. |
| t_seized.ogg | Father Tomasz | We carried the type to the cathedral's cellar. By Easter it printed the catechism. |
| d_seized.ogg | Captain Delorme | On your head, Father. I will set a guard on that cellar day and night. |
| d_hurt.ogg | Captain Delorme | The Father is hurt! Men round the priest! |
| n_armed.ogg | Marseille | The Assembly is armed. Its men march out of Marseille with the guns. |
| a_1.ogg | The Free Assembly | Your guns land on the three piers. Walk the porters to your depots and the Assembly is armed. |
| a_tip.ogg | The Free Assembly | The Crown cannot touch a depot it has not found. Keep its men away from your doors. |
| a_layout_north.ogg | The Free Assembly | Your depots: two in Belsunce, north of the harbour; one by the arsenal on the south quay. |
| a_layout_south.ogg | The Free Assembly | Your depots: one in Belsunce; one by the arsenal; one in Noailles. |
| a_layout_east.ogg | The Free Assembly | Your depots: one in Belsunce's east; one by the arsenal; one in Noailles' east. |
| t_end_taken.ogg | Father Tomasz | Aubanel went to Rome in chains. His ledger named Paris more than any other city. |
| t_end_fled.ogg | Father Tomasz | Aubanel was never found. The porters said the ship sailed for Paris by the rivers. |
| t_end_calm.ogg | Father Tomasz | Few of the guns were landed. The quays went back to wine and fish. |
| t_end_sullen.ogg | Father Tomasz | Too many guns were landed. Some of them we found again, at Paris. |
| t_end_burned.ogg | Father Tomasz | Nothing the Assembly wrote was printed in Lyon again. Neither was anything else, that year. |
| t_end_seized.ogg | Father Tomasz | The catechisms went up the hill in Lyon before the pamphlets could come back. |
| c_end.ogg | Cardinal Tomasz | I chased those men across the sea because I had left the families behind. God used it anyway. |
| k_end1.ogg | The King | He calls it penance. The Crown calls it a port kept. |
| k_end2.ogg | The King | Paris was another matter. |
| k_end_a1.ogg | The King | That is not how it went. The guns did not reach the Assembly. |
| k_end_a2.ogg | The King | Had they reached it, Paris would have burned a year sooner. |

## What is placeholder

- Every line, every objective's words, the briefings and the debriefs.
- The stills (simple drawings).
- The stand-ins: the porters and Aubanel are Labourers (Aubanel in the printer's role), the depots and warehouses the
  Crown's Cottage, the smugglers Musketeers in the Assembly's colours; the berth, the boats and crates are props; the
  ship is not drawn on the water (a boat prop on the mole's end).
- The voice folder a01b is empty (silent).

## Claude's choices for the owner

1. PART 3 IS TOLD, NOT PLAYED: the tree allowed "a short closing part, or told". A Lyon map for one burning house would
   be a second map for a minute's play; the lines and the still carry it, and the choice is the same as a01's.
2. THE SAME CHARACTERS: Captain Delorme's company "came down from Lyon" (one captain and one voice for the slot); the new
   people are minor (the harbour master, a merchant, the chandler, Aubanel, Herr Brandt: one to three lines each).
3. THE GUNS, NOT A TEMPER: Lyon's danger was the city rising; Marseille's is the Assembly being ARMED (14 guns landed).
   Burning a depot takes 3 off (the stock goes up with it).
4. THE PORTERS ARE CATCHABLE: each landing is pinged and the Watch stands on the piers; a player who guards the piers
   lands few guns; one who hunts the depots shortens the mission.
5. FOUR DEPOTS OF TWELVE, SEARCHED FOR 5 s: the first build (three of eight, 3 s, the door broken in as found) let the
   pilot win in 2:39; a01's presses are found in 3 s, but a house is not a warehouse. Tune with real players.
6. FOLLOW THE MONEY is optional (the Watch's hints and the riders' search find the depots too), so Tomasz is not forced
   across the town under fire; it is the quick way.
7. THE PAYMASTER MAY ESCAPE without losing: losing a man to the sea is a setback, not a defeat (flag `paymaster` fled).
8. `lyon` IS SET CALM in this branch, so the later missions that read `a01_presses.lyon` find Lyon quiet; `printer` is
   not set (no Lyon printer was taken). The war map's Lyon stays purple.
9. THE VERSIONS IN LYON: the refugees on Fourvière (the city's hill, across the Saône from the garrison) so Tomasz must
   cross the city to calm them; they carry papers to Saint-Jean (the nearest square) and raise the temper as runners do.
   Their stirring starts at 3:00 (Marseille 2:30) so a01's first minutes are as before.
10. THE CALM is the priest's job in both missions (bread and the promise of work), not the soldiers': the refugees are
   hungry, not wicked; shooting the stirred ones is possible but nobody asks for it.
11. MANY'S NUREMBERG MEN join the WATCH (the co-op friend's team), not the player's garrison: the help is the city's.
12. NO `only_if` ON a01_presses (see the wiring, item 3).
13. THE STIRRED REFUGEES COUNT GUNS AT DEPOTS (Marseille) and TEMPER ON SQUARES (Lyon) through their own exits (tag
    `stirred`), so they don't mix with a01's `mob` in Part 2.

## Tests run

- tools/test_campaign_a01b.gd: 122 checks, 0 failures (the data and translations, THE STORY TREE: branch_of, only_if,
  next by THE PRESSES for both a01 missions; the seats, the map, the stills, the roster rung; THE VERSIONS by c01 `saved`
  few / some / many / none; the layouts (random, each), the disguise (5 s), the depots' men; Part 1's landings, a porter
  at a plain warehouse and at a depot, the pay, the three leads, a depot burned, the Watch's hints; SOME's stirring and
  calming; Part 2's flight, the capture; Part 3, THE PRESSES, the win, the ending by the flags, the flags read under
  a01_presses' id, the next mission by the choice (a06b_pulpits / a06_barricades); the paymaster sailing; the defeats;
  versus; EASY and HARD).
- tools/test_campaign_a01.gd: 154 checks, 0 failures (its old checks unchanged; added: the next list, and a `_versions`
  section: few / some / many / none, the refugees on Fourvière, the Nuremberg men, the carter, the stirring, a stirred
  refugee on a square = temper +1, the calming).
- tools/test_campaign.gd: 144 checks, 0 failures. tools/test_story_tree.gd: all passed. tools/test_campaign_watch.gd
  `only=a01b_marseille,a01_presses until=240`: passed (0 failed).
- Every headless run ends with "Aborted" (exit 134) after its last line: the engine's shutdown on this machine. Runs were
  one at a time with their own user data folder (XDG_DATA_HOME) because other jobs share the machine; two runs were
  killed by the machine running out of memory (other jobs' Godots) and run again.
- Not run: tools/test_campaign_save.gd (it covers Campaign.mission_ids(): a01b joins it when the merge lists it in the
  storyline), the faction and AI tests (no unit, price or skirmish rule changed). Not played on two devices.
