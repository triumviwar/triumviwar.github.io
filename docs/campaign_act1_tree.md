# Act 1 as a story tree: about 50 missions, 10 played each time

Owner, 2026-12-10: "act 1 have 50, act 2 have 150 and act 3 have 300 ... the structure of actual playable missions
in each playthrough would be the same as now, so the length of the campaign would be the same but with more
variation each time." Also: every choice is between TWO GOODS ("I would rather both be moral good, but you need to
choose"); choices change as much as possible; redemption is a choice the CHARACTER makes, not a rescue.

Steps 1-3 are BUILT (0.38.468-0.38.470, see Order). The missions already built (p01, b01, c01, a01-a07) each become ONE branch of their slot.
ALL TEXT PLACEHOLDER. Plan written by Claude; APPROVED by the owner 2026-12-10 ("Yes").

## The shape

- A playthrough is still 10 missions: the three prologues, then a01-a07 (the slots). Each slot is a FAMILY:
  - DISTINCT missions: a different place, map, story and goal. Opened by a big choice.
  - VERSIONS of a distinct mission: the same place, but other forces, allies, enemies, objectives, people alive or
    dead, lines. Made with the engine's `version_data` (built for e01) and `if` lines.
- The branches meet again at Rome (a07): the Council happens in every playthrough, but how it opens and who stands
  where changes.
- Counted below: 17 distinct missions, 36 versions, 53 in all. A player sees 10 per playthrough (about 1 in 5).

## The rule for every choice: two goods

No button is "the cruel one". Each side protects something real, makes some later missions easier and others
harder, and the people who argue for it are right about something.

| choice | one good | the other good |
| --- | --- | --- |
| p01 THE FAMILIES | save them: the people in front of you | march on: stop the raiders before they burn three more farms |
| b01 THE CLUTCH (as the Brood) | take it: the pack grows | leave it: the pack escapes whole (no person's morals: the Brood is an animal) |
| c01 THE BELLS | ring them: every house is warned | stay quiet: the escape isn't seen, the machine doesn't move first |
| c01 THE GATE | the people: lives now | the pattern: the drawings that may one day stop it |
| a01 THE PRESSES (new) | burn them: no word of the Assembly's survives | seize them for the Church: catechisms printed in Lyon, the city calmer |
| a02 THE LINE (new) | hold the river line: Fürth's houses stand | fall back to the barges: the guild's craftsmen and families live |
| a03 THE MAP | draw it: the Crown knows the danger's road | keep it back: the people near the plateau stay hidden |
| a04 THE BROKEN ONES | melt them (Ferrer): no one can be sure they're safe | keep them (Hollweg): studying them is how a stop-work gets built |
| a05 THE NIGHT (new) | rest for the wounded: more porters live, the pack closes in | push on: the convoy is safe by dawn, the porters worn out |
| a06 VARENNE | execute him: justice, his people safe from him | spare him: mercy, the chance that he changes (paid for later) |
| a07 THE BRIDGES (new) | hold the Sant'Angelo bridge: the Vatican quarter and its people | hold the Sisto bridge: Trastevere's poor |

## The slots

### The prologues: 3 missions (no earlier choices to read)

p01 The Leaf and the Fire, b01 Specimen One, c01 The Thirteenth Hour, as built. Their choices feed everything below.

### a01, the Crown (after p01): 2 distinct x 3 versions = 6

- A01a THE PRINTING HOUSES (Lyon; p01 families SAVED): as built. Tomasz is trusted; the Hollins families' letters
  open doors.
- A01b THE MARSEILLE DOCKS (p01 families LEFT): the raiders who got away are traced by sea to the port where the
  Assembly's guns land; Tomasz follows the money down the quays. New map (a port), the presses come later in
  Lyon as one burning house.
- Versions by c01 `saved` (few / some / many): Nuremberg's refugees in the city's suburbs, from none, to a crowd
  the Assembly stirs, to a quarter that helps the Watch.
- Choice: THE PRESSES (burn / seize).

### a02, the Clockmaker (after c01): 2 distinct x 4 versions = 8

- A02a THE FÜRTH LINE (c01 gate PATTERN): as built, the Heavy Works from the drawings.
- A02b THE REFUGEE ROAD (c01 gate PEOPLE): no line yet; the guild guards Nuremberg's people on the Regnitz road
  while the machine's first copies hunt them. A moving defence; the line is dug at the end.
- Versions by c01 `bells` (the Crown trusts the guild or watches it) x c01 `cut` (sorties on one bank or two).
- Choice: THE LINE (hold the river / fall back to the barges).

### a03, the Naturalist (after b01): 2 distinct x 3 versions = 6

- A03a THE LOST PLATEAU (b01 teles TOLD): as built, Valadares with Teles' soldiers.
- A03b THE SMUGGLERS' RIVER (b01 teles QUIET): the Crown doesn't know; Valadares hires river smugglers and climbs
  the plateau's back face by night. A quieter, sneaking mission on a new side of the same mountain.
- Versions by b01 `saved` (guides 0 / 1 / 2, each showing a path).
- Choice: THE MAP.

### a04, the Clockmaker (after a02): 2 distinct x 4 versions = 8

- A04a FATHER FERRER'S VISIT (a02 line HELD): as built, in Fürth.
- A04b THE BARGE WORKSHOPS (a02 FELL BACK): the guild works on barges moored at Bamberg; Ferrer comes aboard.
  Smaller, cramped, the river everywhere; the night chase goes along the banks.
- Versions by c01 `jakob` (alive / lost: who finds the stop-works taken out) x c01 `gate` (where the flaw comes from).
- Choice: THE BROKEN ONES.

### a05, the Naturalist (after a03): 2 distinct x 3 versions = 6

- A05a THE SPECIMENS (a03 map DRAWN): as built, the short way down.
- A05b THE LONG WAY DOWN (a03 map KEPT BACK): no road; the cage carts go round the mountain through the forest
  villages, who either hide them or don't. New map.
- Versions by b01 `clutch` (breeding stock / fresh start) and b01 `saved` (paddlers and canoes), cut to three.
- Choice: THE NIGHT (rest / push on).

### a06, the Crown (after a01): 2 distinct x 4 versions = 8

- A06a THE BARRICADES OF PARIS (a01 presses BURNED): as built.
- A06b THE PARIS PULPITS (a01 presses SEIZED): the Church's own printing reached the poor quarters first; fewer
  barricades, bigger crowds to win back (Tomasz preaches in the squares, the army keeps them safe), then the
  storming of the Hôtel de Ville.
- Versions by p01 `families` (the Virginia volunteers or not) x a01 city temper (calm / sullen).
- Choice: VARENNE.

### a07, Rome (needs a04, a05, a06): 2 distinct x 4 versions = 8

- A07a THE COUNCIL OF ROME (a04 broken KEPT): as built; the kept automata are the guild's demonstration and the night
  starts inside the exhibition hall.
- A07b THE PORTA PIA (a04 broken MELTED): no demonstration; the machine comes from outside, through the Porta Pia,
  with a batch Hollweg's men hid. The fire starts at the walls and spreads inward.
- Versions by a06 `varenne` (a small divided cell / the cell that burns Rome "for Varenne") x a03 `map` (the Crown
  knows the plateau's danger / is taken by surprise).
- Choice: THE BRIDGES (Sant'Angelo / Sisto).
- THE MARTYR (owner CONFIRMED 2026-12-10): Father Ferrer dies at the bridge, holding it so the last people reach
  Saint Peter's, between the machines and the beasts that both men made. Always, in every version (scripted).
  Remembered in Acts 2 and 3 (his breviary, a cause for sainthood, a church named after him). Tomasz takes over
  Ferrer's later tellings (the d02 mirror, d11, e17's report). Goa's death in Act 3 is now JAKOB's (see
  docs/campaign_act3_plan.md e17).

## Redemption seeds in Act 1

Redemption is each man's own free choice in Act 3; Act 1 only plants the graces he is offered. Each choice can add
one (kept as hidden marks, `grace_hollweg` and `grace_lindqvist`):

- Hollweg: the bells RUNG (he saw what silence costs), the broken ones MELTED (humbled before Ferrer), the people
  saved at the gate, Ferrer's martyrdom seen at Rome.
- Lindqvist: the clutch LEFT, the map KEPT BACK (Valadares protected someone instead of knowledge), the convoy RESTED
  for the porters, Ferrer's martyrdom seen at Rome.
- Neither mark decides alone: in Act 3 each man is offered grace and chooses. The marks only change how strong his
  moments of grace are.

## What it needs

- Engine (BUILT 0.38.469, tools/test_story_tree.gd): a slot's other distinct mission carries `"branch_of": "<the built
  mission>"` (Campaign.done_entry / is_done: its flags read under the built one's id, so "past": {"a01_presses.presses"}
  holds whichever branch was played, and a crossing's "needs" counts it); a mission's `"next"` (or a side's) may be a
  list `[{"if": {"flag": {name: value}}, "id"}, ..., {"id"}]` read against the choices just made; `"only_if"` (a
  condition decided before the match) shuts a branch unless it holds (a07 / a07b by a04's broken ones).
- The fixed ids of the seven new missions: a01b_marseille, a02b_refugee_road, a03b_smugglers, a04b_barges,
  a05b_long_way, a06b_pulpits, a07b_porta_pia. The wiring (the "next" lists of p01, b01, c01, a01-a06 and their
  branches, the storylines' lists, a07's only_if) is done when each is merged.
- Per distinct mission: a map (or a reused one), a mission file, a pilot (CLAUDE.md rule), a sim, tests, stills.
- Per version: a `version_data` block, lines, a pilot check that the version still wins.
- New choices in a01, a02, a05 and a07 need their flags added to the built missions.

## Order

1. DONE (0.38.468): the four new choices in the built missions and the both-goods wording of the old ones.
   - a01 THE PRESSES (flag `presses`: burned / seized; default and canon burned): after the great press, before the win.
   - a02 THE LINE (flag `line`: held / fell_back; default held): after the mill burns, before the win. The ending says
     which.
   - a05 THE NIGHT (flag `night`: rested / pushed; default pushed): at dawn when the carts would set off. Rested = the
     carts wait 40 s, everyone is healed, then 3 Raptors close in on the carts; pushed = they go at once (as before).
     Rested also sets the grace mark `grace_l_rest` = yes. The creatures' game takes the default at once.
   - a07 THE BRIDGES (flag `bridge`: sant_angelo / sisto; default sant_angelo): offered 4 s into Part 3. The King's
     last reserve (4 musketeers) and Father Ferrer go to that bridge's west foot. THE MARTYR: at dawn Tomasz says Ferrer
     held the bridge till the last were across and was found there; his unit is taken off and the flag `martyr` =
     ferrer; the ending names him (scripted, every version).
   - Reworded as two goods (texts in every language): p01 THE FAMILIES (both options name what they protect), c01 THE
     BELLS (quiet: the machine doesn't move first) and THE GATE (the drawings may one day stop it), a03 THE MAP (kept
     back: the mountain's people stay hidden), a06 VARENNE (executed: he never leads his people into the fire again;
     spared: the chance that he changes). b01 and a04 already read as two goods.
2. DONE (0.38.470): the 7 new distinct missions, each with its pilot, sim, test and build doc
   (docs/campaign_<id>_build.md): a01b_marseille, a02b_refugee_road, a03b_smugglers, a04b_barges, a05b_long_way,
   a06b_pulpits, a07b_porta_pia. Wiring: p01 -> a01b on families leave; b01 -> a03b on teles quiet (the canon, so a03
   is now reached only by older saves); c01 -> a02b on gate people; a01/a01b -> a06b on presses seized; a02/a02b -> a04b
   on line fell_back; a03/a03b -> a05b on map withheld; a04/a04b -> a07b on broken melted (a07 / a07b `only_if` on it).
   Every branch in its storylines (a07b in all three), a war map pin each; hubs, hotspots and talks read a branch as
   its slot (CampaignMenu.hub_now, sides_ok, flags_ok through Campaign.is_done / done_entry).
3. DONE (0.38.470): the versions in both missions of each slot (version_data, shown on the briefing): a01 by c01
   saved; a02 by c01 bells x cut; a03 by b01 saved; a04 by c01 jakob x gate (new: Greta Lanz); a05 by b01 clutch /
   saved; a06 by p01 families x a01 lyon; a07 by a06 varenne x a03 map.
4. Then the same plan for Act 2 (about 150) and Act 3 (about 300).
