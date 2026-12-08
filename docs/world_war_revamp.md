# THE WORLD WAR REVAMP (job world-war-revamp)

The owner, 2026-12-06: "I want a revamp of the world war game mode, similar to Total War, icons as well, to build
structures, something more detailed and better for a game."

This page says what Total War's campaign map has that ours did not, the plan in stages, what stage 1 (built now)
does with every number, how the computer wars came out, and the choices the owner should confirm.

## In short

SINCE 2026-12-08 (rules version 6, the section "Stage 1b and the owner's notes" at the end): the Brood's Mother and
Sires WALK THE MAP and its creatures hatch where they stand (a Sire may lead an army, and its creatures wait meanwhile);
a Clockwork region CUT OFF from Nuremberg and every Mainspring earns 40%, builds at half speed and raises no soldiers;
the panels and the map show THE RTS's OWN ICONS; and stage 1b's start lands (which evened out the one-on-one wars on
their own) are in. Two pairings are still off balance on the final rules (the numbers at the end). Older wars keep
their rules.

- Every region now has a SETTLEMENT (a village, a town, a city, a great city; the Brood's are swamps) with BUILDING
  SLOTS, one more than its size.
- Each side has its own BUILDING CHAINS: three tiers each (Farms, Estates, Great Estates...), built over seasons, one
  thing at a time in a region. The settlement itself grows too, for more slots, income and defence.
- The Brood has NO BUILDINGS: its chains are creatures that root (Rootmaws, Mound Turtles, rooted Tyrant and Venom
  Sires, egg beds, Mist Toads), and its settlement is the swamp. Same rules, its own fiction.
- SOLDIERS ARE RAISED ONLY WHERE A BUILDING RAISES THEM, one regiment a season per building (more at higher tiers).
  The second tiers raise new regiments: Dragoons, Mortars, Netters, Spring Ballistas, Tyrant and Venom Challengers.
- WALLS AND GUNS: walls add to a region's guard, and an army with guns (or Pendulums, Ballistas, Brutes) breaks part
  of them.
- MOVEMENT POINTS: an army has two marching steps a season through its own land. The map shows the reach of the
  chosen army, the steps to each region, and the route.
- The map draws ARMIES AS BANNERS (a pole, the side's flag and emblem, the strength on a plaque), every settlement as a
  badge with its size, and its buildings when zoomed in.
- New ICONS for every building, settlement and number (drawn in code for now; painted sheets to come, prompts below).
- A new REGION PANEL (the settlement, its numbers with icons, the slots, GROW, RAISE SOLDIERS), a BUILDING BROWSER
  (every chain by category, its ladder, cost, seasons, what it does, BUILD / UPGRADE / PULL DOWN), and a TURN SUMMARY.
- The computers build, raise and march with all of it.
- OLD WARS STILL LOAD AND PLAY ON THEIR OLD RULES (rules version 3 and older keep one building a region). Online,
  saving, FIGHT IT, auto-resolve, call off and retreat all work as before.

## What Total War's campaign map has, and what we had

| Total War's campaign layer | Our world war before | Now (stage 1) |
| --- | --- | --- |
| Settlements with a size (village to city) and building slots | One building a region, picked from 2-3 | Settlement tiers 1-4, tier + 1 slots |
| Building CHAINS with tiers, each tier needs a bigger settlement | One building, one level | 7-8 chains a side, three tiers each, the tier capped by the settlement |
| Construction takes turns, one at a time | Instant | 1-3 seasons, one at a time a region |
| Recruitment from buildings, slots per building, better units from higher tiers | Raise anything at the capital and muster buildings | Each regiment needs its building; one a season a building (2, 3 higher); new regiments at tier 2; cheaper at tier 3 |
| Army = a general's banner figure | A disc with a number | A banner with the side's flag and emblem, plaque, hero star, chevrons |
| Movement points, the reach drawn on the map, the path | One step a season, glowing neighbours | Two steps through your own land; each reachable region shows its cost; the route drawn |
| Walls and siege | A building's defence | Walls chains; siege units break up to half the walls |
| Public order with buildings | Unrest and calm buildings | Order chains, a bigger town keeps better order |
| Icons for everything | Letters | Code-drawn icons for every chain and number |
| An end-turn summary | A list of lines | A summary with icons (treasury, finished, being built, empty slots, restless, where you can raise) |
| Provinces (regions grouped, shared edicts) | none | stage 2 |
| Agents (priests, spies, assassins) | none | stage 3 |
| Technology tree | none | stage 3 |
| Diplomacy | none (the computers' coalition only) | stage 3 |
| Generals with skills and traits | Story heroes with one gift | stage 3 |
| Events with choices (dilemmas) | Four seasonal events | stage 2 |
| Army stances (forced march, raid, ambush), replenishment | Mending at buildings | stage 2 |
| Garrisons as real units in a siege battle | The guard as a number; FIGHT IT has the camp | stage 2 |
| Painted art, sounds on the map | The painted world sheets | stage 4 |

## The plan in stages

1. STAGE 1 (BUILT, this job): settlements and slots, the three-tier chains for each side, construction over seasons,
   recruitment from buildings with new regiments, walls and siege, movement points with the drawn reach and route,
   army banners, settlement badges and buildings on the map, code-drawn icons, the region panel, the building browser,
   the turn summary, the computers on all of it, old wars kept on their rules, translations (pt, es).
2. STAGE 2: provinces (regions grouped into 12-15 provinces with a shared order and one province building), events
   with choices (a plague, a council, a mutiny: two answers each), army stances (FORCED MARCH +1 step and losses,
   RAID: gold from a region next door, FORTIFY), garrisons as units placed in FIGHT IT (the walls on the battlefield
   as palisades), buildings DAMAGED on capture instead of pulled down (repair for a part of their price).
3. STAGE 3: a technology ladder per side (the Crown's Armoury researches, the Clockwork's drawings, the Brood's
   fathers), agents (a priest calms and converts, a spy sees and sabotages; the Brood's Mist Toad), generals with
   three skills each from a small tree (the story heroes keep their gift), simple diplomacy (a truce of a year,
   trade between two sides: no alliances that end a war).
4. STAGE 4: the painted icons and banners (prompts below), sounds for building, marching, the season's turn, the
   side's music on the map.

## Stage 1 in detail (every number is in `scripts/worldwar/ww_build.gd` WWBuild, and `ww_rules.gd` WWRules)

### Settlements

| tier | the Crown | the Clockwork | the Brood | income x | guard + | calm a season | slots |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Village | Clock Hamlet | Damp Ground | 1.0 | 0 | 0 | 2 |
| 2 | Town | Works Town | Swamp | 1.15 | 50 | 1 | 3 |
| 3 | City | Gear City | Deep Swamp | 1.3 | 150 | 2 | 4 |
| 4 | Great City | Great Mechanism | Brood Mire | 1.45 | 250 | 3 | 5 |

- Growing to tier 2 costs 300 gold and 1 season, to 3 600 and 2, to 4 1,000 and 3.
- How big a settlement may grow: a region of worth 1 to tier 2, worth 2 to tier 3, worth 3 and capitals to tier 4.
- When the war begins free regions are tier 1 (tier 2 if worth 3); a side's start regions tier 2 with one economy
  building; the capitals tier 3 with their first military buildings (below).
- A region taken, risen or left by a fallen side loses all its buildings and one tier.
- The Brood's swamp from tier 2 makes temperate land wet (the Clockwork rusts in it), as the old Swamp did.

### The chains (gold, seasons; what each tier does)

THE CROWN
| chain | tier 1 | tier 2 | tier 3 |
| --- | --- | --- | --- |
| Farms (economy) | Farms 150, 1: +25% income | Estates 350, 2: +50% | Great Estates 650, 3: +80% |
| Market (economy) | Market 200, 1: +15%, +15 gold | Trade Hall 400, 2: +30%, +30 | Royal Exchange 700, 3: +45%, +60 |
| Barracks (military) | Barracks 200, 1: Musketeers, 1 a season | Drill Yard 400, 2: 2 a season | Royal Barracks 700, 3: 3 a season, 15% cheaper |
| Horse Breeder (military) | Horse Breeder 200, 1: Horsemen | Stud Farm 400, 2: + Dragoons, 2 | Royal Stud 700, 3: 3, 15% cheaper |
| Foundry (military) | Foundry 250, 1: Field Cannons | Gun Foundry 450, 2: + Mortars, 2 | Royal Arsenal 750, 3: 3, 15% cheaper |
| Walls (defence) | Palisade 150, 1: +250, -3 unrest, a seat | Fort 400, 2: +550, -5, mends 10% | Star Fort 750, 3: +900, -7, mends 15% |
| Church (order) | Chapel 150, 1: -10 unrest, +5% | Church 350, 2: -18, +10%, mends 10% | Cathedral 700, 3: -28, +15%, mends 15% |
| Harbour (special, ports) | Quay 150, 1: +25 gold | Harbour 350, 2: +50, half the storms from here | Naval Yard 650, 3: +80, no storms |

THE CLOCKWORK
| chain | tier 1 | tier 2 | tier 3 |
| --- | --- | --- | --- |
| Cog Press (economy) | Cog Press 150, 1: +25% | Press Line 350, 2: +50% | Stamping Mill 650, 3: +80% |
| Trade Post (economy) | Trade Post 200, 1: +15% and +10% each one next to it | Counting House 400, 2: +30% | Guild Exchange 700, 3: +45% |
| Light Works (military) | Light Works 200, 1: Clock Soldiers, Springers | Assembly Line 400, 2: + Netters, 2 | Grand Works 700, 3: 3, 15% cheaper |
| Heavy Works (military) | Heavy Works 250, 1: Pendulums | Machine Hall 450, 2: + Spring Ballistas, 2 | Titan Forge 750, 3: 3, 15% cheaper |
| Bastion (defence) | Ratchet Turrets 150, 1: +250, a seat | Gear Bastion 400, 2: +550 | Clockwork Citadel 750, 3: +900 |
| Regulator (order) | Regulator 150, 1: -10, +100 | Escapement Hall 350, 2: -18, +200 | Grand Governor 700, 3: -28, +300 |
| Mainspring (special) | Mainspring 200, 1: mends 10%, no rust here | Spring Vault 400, 2: 15%, -10% upkeep here | Great Spring 700, 3: 20%, -20% |

THE BROOD (creatures that root; no buildings)
| chain | tier 1 | tier 2 | tier 3 |
| --- | --- | --- | --- |
| Rootmaw (economy; not in the cold) | Rootmaw 150, 1: +25% | Rootmaw Pair 350, 2: +50% | Rootmaw Grove 650, 3: +80% |
| Egg Bed (order) | Egg Bed 150, 1: -10, mends 10% | Clutch Field 350, 2: -18, 15% | Great Clutch 650, 3: -26, 20% |
| Tyrant Sire (military) | Rooted Tyrant Sire 200, 1: Raptors, Brutes | Old Tyrant 400, 2: + Tyrant Challengers, 2 | Tyrant Lair 700, 3: 3, 15% cheaper |
| Venom Sire (military) | Rooted Venom Sire 200, 1: Spitters | Old Venom 400, 2: + Venom Challengers, 2 | Venom Lair 700, 3: 3, 15% cheaper |
| Mound Turtle (defence) | Mound Turtle 150, 1: +250, a seat | Turtle Mound 400, 2: +550 | Turtle Shoal 750, 3: +900 |
| Mist Toads (special; wet, jungle, temperate) | Mist Toads 150, 1: the enemy can't see the strength of armies here, -4 | Fog Marsh 350, 2: -6, +200 | Endless Fog 650, 3: -8, +400 |

- A building's tier can't be higher than the settlement's (a Star Fort needs a City).
- A SEAT (walls, bastion, turtle): unrest in the regions around counts its distance from the nearest seat (as the
  old Fort, Works and Nest did).
- The capitals start with: the Crown Barracks, Horse Breeder, Foundry, Farms (its four slots full: Rome grows or pulls
  one down); the Clockwork Light Works, Heavy Works, Cog Press; the Brood a rooted Tyrant Sire, a rooted Venom Sire and
  a Rootmaw. So every side raises its first three regiments at its capital, as before.
- MENDING: an army at its capital (10%) or where a building mends gets back that share a season (the best one counts).

### The new regiments
| side | regiment | units | worth | raised by |
| --- | --- | --- | --- | --- |
| Crown | Dragoons | 3 Dragoons | 300 | Stud Farm |
| Crown | Mortars | 2 Mortars | 290 | Gun Foundry |
| Clockwork | Netters | 2 Netters | 250 | Assembly Line |
| Clockwork | Spring Ballistas | 2 Spring Ballistas | 300 | Machine Hall |
| Brood | Tyrant Challengers | 3 Tyrant Challengers | 300 | Old Tyrant |
| Brood | Venom Challengers | 2 Venom Challengers | 300 | Old Venom |

Each unit's worth is its skirmish gold price (the Dragoon's horse counted). They are real skirmish units: FIGHT IT
puts them on the field.

### Walls and siege
The DEFENCE from buildings is counted x (1 - 2 x the attacker's share of siege units), never under a quarter
(WWBuild.SIEGE_UNITS: Field Cannons, Mortars, Pendulums, Spring Ballistas, Brutes). An army with a fifth of its worth
in guns breaks 40% of the walls; three eighths or more breaks three quarters. The region's own guard, its size and a capital's guard
are not touched.

### The war's own numbers, changed with the settlements (rules version 4 only)
| rule | before | now | why |
| --- | --- | --- | --- |
| VS: the Brood against the Clockwork | x1.05 | x1.3 | the Clockwork won 21 of 24 one-on-one |
| VS: the Clockwork against the Crown | none | x1.15 | the Crown won 19-23 of 24 one-on-one |
| SEA_LOSS: the Brood at a sea crossing | 10% | 20% | it took Lisbon in two wars of three |
| UNREST_SIZE: unrest a season for each region past 6 | 0.5 | 1.5 | an order building in every region made the old brake do nothing |
| AI_BUILD_AT: the computer builds once its armies reach | 70% of what it wants | 55% | so it builds and grows its settlements |

### Movement points
- MOVE_POINTS 2 a season. A land step costs 1; a sea crossing costs 2 (it ends the march).
- An army walks on only through its own side's land with no enemy army in it; marching into another side's land or
  free land ends the march (a battle, or the region taken); so does calling it off.
- New soldiers march next season. A march through a region with an army of its own does not join it (only the end).
- The computers use both steps (an army that walked through its own land may go on).

### What the player sees
- THE MAP: each army a BANNER (its side's flag with its emblem: the Crown's crown, the Clockwork's gear, the Brood's
  reptile eye; the strength on a plaque below; a gold ring while it may still march; green dots for its steps left;
  the hero's star; veteran chevrons). Each settlement a small badge with its size (pips) beside the town; a gold ring
  while something is being built; zoomed in, its buildings. With an army chosen, every region it can reach shows a
  marker: green with the steps (your land), red "!" (a battle), blue (across the sea); the route to the region under
  the pointer (or chosen) is drawn as a dashed arrow.
- THE REGION PANEL: the settlement's badge and size, the region's name, what it is (capital, key region, port) and
  who holds it; its numbers with icons (income, unrest, defence, regiments a season, mending); its land; BUILDINGS
  (n of m slots): a tile per slot (the building with its tier, a ring while it is being built, empty "+", locked
  slots with the settlement size that opens them); "Being built: ..., n seasons left"; BUILD... and GROW TO <SIZE>;
  RAISE SOLDIERS: every regiment of the side, with its price here and which building raises it (or "needs a ...
  here"); the armies.
- THE BUILDING BROWSER (BUILD... or a tap on a slot): every chain of the side grouped ECONOMY, MILITARY, DEFENCE,
  ORDER, SPECIAL; each row its icon with tier pips, its ladder (built tiers ticked), the next tier's words, BUILD or
  UPGRADE with its price and seasons (or why not, in red), PULL DOWN (asks first) for one standing.
- THE TURN SUMMARY at the start of each of your turns, each line with its icon: the treasury (in, out), what was
  finished, what is still being built, regions with an empty slot and nothing being built, restless regions, how
  many regions can raise soldiers; then the turn's report and news as before.
- HELP has three new sections: SETTLEMENTS AND BUILDINGS, RAISING SOLDIERS, MARCHING.

Pictures (computer 1280x720 and a phone held sideways 1600x720, by `tools/shot_ww_revamp.gd`):
docs/shots/world_war_revamp/ `<pc|mobile>_1_turn_summary`, `_2_map_banners`, `_3_army_range`, `_4_region_panel`,
`_5_browser_crown`, `_6_summary_later`, `_7_zoomed_buildings`, `_8_panel_later`, `_9_panel_clockwork`,
`_10_browser_clockwork`, `_9_panel_brood`, `_10_browser_brood` (.jpg), `pc_11_icon_sheet.png` (every icon). The
base map looks blocky when zoomed in: that is the painted sheet itself, which the war-map-zoom job is making sharp.

### Old wars, online, saving, FIGHT IT
- RULES VERSION 4 (WWRules.RULES_VERSION). A war saved before keeps its version: WWRules.V3 turns SETTLEMENTS off and
  MOVE_POINTS to 1 for it, so it plays to its end on one building a region and one step a season, with the old panel.
  New wars are version 4. Tests check both.
- Online needs no new message: a build order is still {r, b} (b is now a chain or the settlement), a march {a, to}
  may name a region two steps away (the host walks the route), and PULL DOWN is a new order "raze".
- The war's file grows a little (each region: tier, slots, construction, raised this season).
- FIGHT IT and auto-resolve are unchanged, except the walls' share against siege units.

## The computers (scripts/worldwar/ww_ai.gd)
- Raises soldiers first up to 70% of what it wants (as before), then builds, then raises more.
- BUILDING, one construction at a time anywhere it has nothing under way, the best score: economy (by the region's
  worth and how well the side lives there), order where unrest passes 15 (strongly over 30), defence on a threatened
  frontier, a first military building at the front when it has few places to raise soldiers, the military buildings
  standing raised a tier (more from season 8: the new regiments), the special chain a little, GROW when the slots are
  full; less for the price; it keeps 100 gold.
- RAISING: the muster place under the most threat (as before), the regiment it lacks most against a wanted mix
  (the Crown about half Musketeers, a fifth guns, Horsemen, some Dragoons and Mortars; the Clockwork soldiers,
  Pendulums, Springers, Ballistas, Netters; the Brood Raptors, Spitters, Brutes, Challengers).
- MARCHING: as before, step by step; an army that walked through its own land may go on.

## The computer wars (tools/sim_world_war_tune.gd, tools/diag_world_war.gd)

`tools/study/ww_revamp.sh` runs 24 computer wars (Normal, take the capitals, 48 seasons, seeds 1000-1023, every battle
auto-resolved) in each of four setups, two at a time; `tools/diag_world_war.gd` shows each side's army, income, regions,
buildings and gold at season 24. Fewer wars than the tuning pass (100 a setup): this machine had two cores shared with
other jobs, a 24-war arm took about 25 minutes. With 24 wars a share is +-10 wins either way by luck alone. Every
SUMMARY line is in `docs/world_war_revamp/sims.txt`.

### The road (who won, of 24; the first numbers of the three-side war were 40 and 30 wars)

| arm | three sides Crown / Clockwork / Brood | Crown v Clockwork | Crown v Brood | Clockwork v Brood |
| --- | --- | --- | --- | --- |
| the old rules (rules version 3), same code | 12 / 5 / 7 (capitals fell in 20 of 24) | | | |
| first settlements (Rome tier 3, walls 300/700/1200) | 2 / 12 / 26 of 40 | | | |
| ... with one marching step (MOVE_POINTS 1) | 8 / 22 / 0 of 30 | | | |
| ... Rome a Great City with Farms and a Market | 2 / 7 / 21 of 30 | 19-5 | 9-15 | 19-5 |
| ... capitals raise 3 a season for every side | 1 / 5 / 18 | 23-1 | 8-16 | 21-3 |
| Rome back to tier 3; the Brood x1.1 v the Crown, x1.2 v the Clockwork, the Clockwork x1.15 v the Crown | 0 / 8 / 16 | 15-9 | 10-14 | 18-6 |
| ... walls 250/550/900, a settlement's guard 50/150/250, siege x2 down to a quarter | 0 / 5 / 19 | 15-9 | 9-15 | 16-8 |
| ... +1.5 unrest a region past 6 (was 0.5) | 3 / 10 / 11 | 14-10 | 16-8 | 19-5 |
| ... the Brood x1.15 v the Crown, x1.3 v the Clockwork, the Clockwork x1.1 v the Crown | 0 / 11 / 13 | 18-6 | 16-8 | 17-7 |
| ... the Brood x1.25 v the Crown, the Clockwork x1.15, the Brood's sea loss 20% | 2 / 11 / 11 | 14-10 | 13-11 | 20-4 |
| (tried) + Andalusia for the Crown in a three-side war, Mato Grosso and Minas for the Brood v the Clockwork | 1 / 11 / 12 | 14-10 | 13-11 | 23-1 |
| (tried) the rules now without the Clockwork's x1.15 v the Crown | 4 / 7 / 13 | | | |
| (tried) the rules now with +1.0 unrest a region | 3 / 11 / 10 | | | |
| ... the computers build sooner (at 55% of the army they want, was 70%) and raise their military chains to tier 2 from season 6: THE RULES NOW | 3 / 4 / 17 | 10-14 | 16-8 | 19-5 |

The arm before the last on a second seed set (2000-2023), three sides: the Crown 0, the Clockwork 10, the Brood 14
(regions held at the end 7.0 / 11.8 / 14.3; capitals fell 3): the same picture.

THE RULES NOW, 24 wars a setup: three sides the Crown 3, the Clockwork 4, the Brood 17 (regions held 8.8 / 10.4 /
14.1); the Crown v the Clockwork 10-14, the Crown v the Brood 16-8, the Clockwork v the Brood 19-5. The goal was 6-9 a
side in three-side wars and 10-14 in two-side ones: the Crown v the Clockwork is in, the other two are out, and the
three-side Brood is strong. The last change (the computers building more) was needed so they really use the
settlements (before it, a computer built 10-13 things in 16 seasons and never a second military tier); it moved the
three-side war toward the Brood, which was not measured again on top of it.

### Reading it
- THE SETTLEMENTS MADE WARS SLOWER AND SAFER. On the old rules capitals fell in 20 of 24 three-side wars; with the first
  settlements in 4 of 40. Walls, a bigger town and a region's own buildings defend it, and a side that builds can hold
  what it has. That is the Total War feel (sieges are a commitment), but it took away the old way the Crown won: by
  taking Nuremberg. Walls and the settlements' guard were cut and guns break more of the walls; capitals fall a little
  more again (8 in 24 in the last arms).
- MORE SLOTS MEANT CALM EVERYWHERE: with an order building beside every economy building, the old brake on a big empire
  (+0.5 unrest a season for each region past 6) did nothing; +1.5 brings it back (the biggest side's share of all held
  land is 0.45, was 0.49).
- THE THREE-SIDE CROWN IS WEAK: between the Clockwork (it takes Milan and Lyon) and the Brood (it lands at Lisbon and
  Andalusia) it ends with 6-8 regions and wins 1-4 wars of 24. Every two-side war with the Crown is fair. Nothing tried
  here fixed the three-side Crown without breaking a two-side war; it is the first thing for a stage 1b (choice 14).
- THE CLOCKWORK BEATS THE BROOD ONE ON ONE (20-4): the Clockwork's homeland is cold (the Brood can't take it) and worth
  more; making the Brood stronger against the Clockwork moved it little. Proposed: a different map start for that
  pairing, as the tuning pass did for the Crown v the Brood.
- NO RUNAWAY: with no last season (stopped at season 120) no side won any of 16 wars, on the rules now as on the arm
  before; the biggest side held about half of all held land on average (0.49; the Brood 15.9 regions, the Clockwork
  12.5, the Crown 7.3). But the Crown's capital fell in 6 of the 16: the same three-side weakness, given time.
- The computers do build (13-14 buildings a side by season 24), use their second tiers from season 8, raise the new
  regiments, and spend almost all their gold.

## Icons: the ChatGPT prompts for the painted sheets

(Since 2026-12-08 the panels and the map show the RTS's own card icons for every settlement, building, regiment and
Brood leader that has one: `WWIcons.RTS`. The sheets below are now needed only for what the match has no icon for: the
Crown's Market and Harbour, the Clockwork's Trade Post, the Brood's Egg Bed, and the panel signs.)

The code icons are stand-ins (clean, sharp at any size). For the final art, one request each; every request stands
alone (no more than 3 reference pictures each: attach `docs/shots/world_war_revamp/pc_11_icon_sheet.png` as the
layout reference, and the side's own art as named). Each sheet: a 4 x 3 grid of square icons, 256 px each, on a
plain dark background, no text.

1. THE CROWN'S BUILDINGS (references: the icon sheet; the main menu painting assets/menu/battle.jpg for the Crown's
   look):
   "A sheet of 12 square game icons in the style of an 18th-century oil painting with gold leaf borders, for a
   Catholic monarchy in a fantasy 1760s war, purple and gold heraldry. Row 1: a village of three houses, a walled
   town with a church tower, a city with domes, a great baroque capital city. Row 2: a wheat field with sheaves, a
   market stall with gold coins and scales, a barracks with crossed muskets, a horse breeder's stable with a
   horseshoe. Row 3: a gun foundry with a bronze cannon, a star fort seen from above, a stone church with a cross, a
   harbour with an anchor and a ship. Each icon on a rounded square tile, readable at 48 pixels, no text."
2. THE CLOCKWORK'S BUILDINGS (references: the icon sheet; assets/units art of the Clock Soldier and a Cog Press):
   "A sheet of 12 square game icons, brass and red enamel, engraved like a watchmaker's catalogue from 1770, for an
   army of clockwork machines. Row 1: a hamlet with a small clock tower, a works town with chimneys and gears, a gear
   city, a giant astronomical clock city. Row 2: a cog press stamping gears, a trade post with coins and a gear, a
   light works with a hammer and small gears, a heavy works with a huge gear and an anvil. Row 3: a turret with a
   ratchet gun, a citadel of gears, a pendulum regulator, a coiled mainspring. Rounded square tiles, readable at 48
   pixels, no text."
3. THE BROOD'S ROOTINGS (references: the icon sheet; the Brood Mother and Rootmaw art):
   "A sheet of 12 square game icons, naturalist's field-notes watercolour with ink lines, venom green and swamp
   brown, for a swarm of engineered reptile creatures that root into the ground (no buildings, only creatures). Row 1:
   damp ground with reeds, a swamp, a deep swamp with mist, a vast mire with a huge rooted reptile mother. Row 2: a
   rooted maw creature with roots and teeth, three leathery eggs in a nest, a rooted tyrant reptile sire with claws,
   a rooted venom sire with dripping fangs. Row 3: a mound turtle with a domed hexagonal shell, a pair of rooted
   maws, a toad breathing mist, a field of clutches. Rounded square tiles, readable at 48 pixels, no text, no insects."
4. THE BANNERS (references: the icon sheet's three emblems):
   "Three tall swallowtail war banners on wooden poles with gold finials, painted in oil, for a strategy map: a
   purple banner with a gold crown, a red banner with a brass gear, a green banner with a golden reptile eye. Each
   alone on a transparent background, the pole's foot at the bottom centre, 128 x 256 pixels."
5. THE PANEL SIGNS (references: the icon sheet):
   "A sheet of 16 small square UI icons in gold ink on dark leather: a gold coin, a coin with a green up arrow, a coin
   with a red down arrow, a flame (unrest), balance scales (order), a heater shield (defence), a regimental flag
   (raise soldiers), a red cross (mending), a hammer (building), an hourglass (time), a marching arrow, a padlock, a
   plus in an empty frame, a cannonball (siege), a 2x2 grid of slots, a laurel. 128 px each, no text."

## Claude's choices (for the owner to confirm)

1. SLOTS = SIZE + 1, SIZES 1-4, capped by the region's worth (worth 1 to a Town, worth 2 to a City, worth 3 and
   capitals to a Great City). Small regions stay small: where to grow is a choice.
2. THREE TIERS A CHAIN, built one after another, 1 / 2 / 3 seasons; ONE CONSTRUCTION AT A TIME A REGION; a building's
   tier never above the settlement's. Total War's rhythm, kept short (a war is 48 seasons).
3. THE BROOD'S CHAINS ARE CREATURES THAT ROOT (Rootmaws, Mound Turtles, rooted Sires, egg beds, Mist Toads), its
   settlement the Mother's swamp. Same rules as the others: the asymmetry is in what they do (no Market or Harbour;
   Mist Toads hide armies; egg beds mend and calm) and in the fiction.
4. EACH SIDE'S SPECIAL CHAIN: the Crown's Harbour (gold in ports, fewer storms), the Clockwork's Mainspring (mending,
   no rust, cheaper upkeep), the Brood's Mist Toads (the enemy can't see the strength of armies there).
5. RECRUITMENT FROM BUILDINGS, ONE REGIMENT A SEASON A BUILDING (2 at tier 2, 3 at tier 3, 15% cheaper at tier 3),
   and ONE NEW REGIMENT PER MILITARY CHAIN AT TIER 2 (Dragoons, Mortars, Netters, Spring Ballistas, Tyrant and Venom
   Challengers). In auto-resolve every unit counts by its worth only; their differences show in FIGHT IT.
6. THE CAPITALS START WITH THEIR MILITARY BUILDINGS (so the first turn plays as before): three regiments a season at
   Rome (Barracks, Horse Breeder, Foundry), two at Nuremberg and the Amazon, plus one economy building each. (A Great
   City Rome was tried for the three-side war and did not help; see the numbers.)
7. A REGION TAKEN LOSES ITS BUILDINGS AND ONE SIZE (Total War damages them instead; stage 2 could do that).
8. WALLS AND SIEGE: siege units break up to three quarters of the walls (by their share of the army). Guns get a job
   in auto-resolve without a full unit-type system. Walls and a settlement's size defend less than first built (the
   first numbers made capitals almost untakeable).
9. TWO MARCHING STEPS A SEASON through your own land (a sea crossing takes both; entering other land ends the march).
   It lets a side bring armies to a threatened front; it does not let armies run deep into enemy land.
10. THE TURN SUMMARY replaces the plain "Income ..." line with the treasury and the building news; the rest of the
    report and the news follow as before.
11. THE ICONS ARE DRAWN IN CODE for now (WWIcons): sharp at any zoom, no import; painted sheets later (prompts above).
    They are listed in docs/art_style_inconsistency.md as code-drawn art to redraw.
12. OLD WARS KEEP THEIR RULES (version 3 and older): no settlements, one step a season, the old panel.
13. NO NEW ONLINE MESSAGE: a two-step march is walked by the host; PULL DOWN is one new order kind.
14. THE WAR'S NUMBERS FOR RULES VERSION 4 (old wars keep theirs, WWRules.V3): the Brood x1.3 against the Clockwork
    (was 1.05), the Clockwork x1.15 against the Crown (new), the Brood loses a fifth at a sea crossing (was a tenth),
    +1.5 unrest a season in every region for each region past 6 (was 0.5), the computers build at 55% (was 70%). The
    Brood x1.25 against the Crown is unchanged.
15. THE BALANCE IS NOT FINISHED, and it is said plainly: in three-side computer wars the Brood wins most (17 of 24)
    and the Crown few (1-4 of 24 in every arm); one on one the Clockwork beats the Brood (19-5) and the Crown beats the
    Brood (16-8); the Crown v the Clockwork is fair. No runaway. Proposed as a STAGE 1B before stage 2, on a quieter
    machine with 100 wars an arm: the three-side Brood's free run of the Americas (the computers' coalition against
    the leader covering free land, or fewer free regions there), the Crown's Iberia and Milan (a Palisade from the
    start), a different start for the Clockwork v the Brood. A person playing a side changes all of this anyway.

## What is left
- Stage 2-4 above.
- The Mist Toads hide armies from players only (the computers see all, as they always have).
- The map's base drawing and zoom belong to the war-map-zoom job; the marks are a layer on top (WWMarks, a child of
  WWMap; WWMap.layered stops its own army discs and building letters).
- A human-played war was not measured: a player who builds and grows well will out-earn the computers.

## The owner's notes (2026-12-06, 20:57), as he gave them

1. **The Brood's leaders walk the map.** Every Sire (Tyrant, Venom, Storm and any other father, not only the Tyrant) and the Brood Mother are pieces on the map that march like armies; the Brood's new armies hatch where they stand, not from buildings.
   - Option (owner): a Sire can be sent off to command an attack, leading an army in the field; while it is away from the Mother, the creatures that Sire fathers can't be hatched (its line waits until it comes back), as in the RTS where a father must be near the Queen.
2. **The Clockwork needs a continuous connection.** Its regions only work properly (income, recruitment) while they are linked in an unbroken chain of Clockwork land, like its gear links in the RTS; a cut chain stalls the regions beyond the break.
3. **Use the RTS icons.** The World War UI should show the same unit and building icons as the real-time game (the command card's portraits and building icons), not new stand-ins.

## Stage 1b and the owner's notes (built 2026-12-08)

Two new rules versions. A war keeps the version it was started with, so nothing changes under a war already going.
- RULES VERSION 5 = STAGE 1B: the start lands below (WWRules.V4 keeps a version-4 war as it was).
- RULES VERSION 6 = THE OWNER'S NOTES: the Brood's leaders and the Clockwork's chain (WWRules.V5 keeps a version-5 war
  without them). New wars are version 6.

### Stage 1b: the start lands (measured with 100-war simulations before the notes were built)

On rules version 4, 100 wars a setup: three sides the Crown 12, the Clockwork 29, the Brood 59; the Crown v the
Clockwork 40-60; the Crown v the Brood 61-39; the Clockwork v the Brood 71-29. Tried in 48-war arms, one change at a
time, and kept:
| change | why | before -> after (48 wars) |
| --- | --- | --- |
| Three sides: the Crown also starts with RIO and VIRGINIA, each with a Palisade (START_THIRD, START_KIT) | the Crown, squeezed between the other two in Europe, gets a foothold in the Americas that also stands between the Brood and the free land it ran through | Crown / Clockwork / Brood 4 / 15 / 29 with Rio alone, 10 / 17 / 21 with both |
| The Crown v the Brood: the Brood also starts with RIO (START_TWO) | the Brood's corner of the Americas was too small against the Crown's Europe | 23-25 (was 61-39 on 100) |
| The Clockwork v the Brood: the absent Crown's homeland stands as strong free cities, x2.5 militia (ABSENT_GUARD, as the absent Clockwork's already did, x3) | the Clockwork walked through an empty Italy and France for free | 29-19 (was 71-29 on 100) |
Tried and not kept: Palisades at Lisbon and Milan (4 / 11 / 33), the Brood weaker everywhere (5 / 12 / 31), the Brood
stronger against the Crown one on one (x1.4: 28-20, x1.5: 18-30, too swingy), Rio and Minas for the Brood against the
Clockwork (12-36).

### The Brood's leaders (rules version 6)

- THE PIECES: the Brood Mother and the Tyrant and Venom Sires stand at the Amazon when the war begins; the Storm Sire
  is HATCHED at the Mother later (300 gold), and so is a Sire that was killed. One of each kind. On the map each is a
  disc with its RTS portrait beside the region's settlement, its size as pips, a gold ring while it may still walk;
  a Sire leading an army rides on the army's banner.
- THEY WALK: a free leader walks like an army (two steps a season), but only through the Brood's own land with no
  enemy army in it. WALK on its line in the region panel lights the regions it can reach and draws the route.
- THE BROOD HATCHES WHERE THEY STAND: no building raises the Brood's regiments any more; the Mother hatches Raptors,
  the Tyrant Sire Raptors and Brutes, the Venom Sire Spitters, the Storm Sire Storm Challengers (a new regiment, 2 for
  300). A leader hatches as many regiments a season as its size (1-3). GROW (400 gold, 2 seasons; then 700, 3): the
  second size brings the new kinds (Tyrant and Venom Challengers), the third 15% cheaper. The rooted Tyrant and Venom
  Sire chains are gone from the building browser in these wars; the Amazon starts with a Rootmaw and an Egg Bed.
- THE OWNER'S OPTION, A SIRE LEADS AN ARMY: on an army's box, "<SIRE> LEADS IT" (the Sire must stand in the army's
  region). The army fights at +15%; the Sire walks with it; its creatures can't be hatched anywhere while it leads
  (the panel says why: "Its Sire is away leading an army"). THE SIRE STAYS HERE takes it out again, only in the Brood's
  own land. The army destroyed = the Sire dies with it. The Mother never leads.
- DANGER: a Sire standing free adds 200 to its region's guard, but dies if the region falls. The Brood Mother's region
  IS the Brood's capital: she can walk (the capital goes with her), but the season she walks her capital's guard is
  not there (she has not rooted), and if her region falls the Brood is broken, as before.
- THE COMPUTER: hatches a missing Tyrant or Venom Sire at once (when it has 450 gold), the Storm Sire from season 14
  with 1,000 gold to spare; walks its Sires to the safe frontier region nearest the enemy where its armies gather;
  grows a leader only from season 10 with 800 gold to spare (its Rootmaws come first: growing them early starved its
  economy, 2.6 Rootmaws by season 24 against 4.5 on version 5); from season 8 sends a Sire to lead its biggest
  frontier army once it is worth 1,500 (only while another fighting Sire stays free to hatch), and takes it back when
  that army falls under 900. The Mother stays home. (WWAI.LEAD_AT / LEAD_LEAVE / LEAD_FROM / GROW_FROM / GROW_SPARE /
  STORM_FROM / STORM_SPARE; WWRules.LEADER_EXTRA, 0, would let a leader hatch more a season: tried for the Mother,
  +1 changed nothing.)

### The Clockwork's chain (rules version 6)

- A Clockwork region is LINKED while an unbroken chain of Clockwork land (land borders, not the sea) joins it to
  Nuremberg or to a region with a MAINSPRING (any tier: each is a source of its own).
- CUT OFF: its income x0.4, a construction there goes on only every other season, and no soldiers are raised there.
- SHOWN: a red broken-gear mark on the map over every cut region; the region panel says in red what is wrong and how to
  mend it ("Take back a region between, or build a Mainspring here"), a linked region says it runs in full; the
  RAISE SOLDIERS lines say "none while this region is cut off"; the turn summary lists the cut regions; the season's
  report says which regions are cut off.
- THE COMPUTER: builds a Mainspring first in a cut region; when it attacks it takes land that joins its chain by land
  (a region it could not link scores 2.5 less) and prefers a region that joins a cut piece back (+2).

### The RTS icons

`WWIcons.RTS` maps every world-war id to its command-card icon in the match (the same files and the same lookup as the
HUD: the faction's own folder first, then the shared icons, then the stand-ins and the Clockwork's code-drawn pieces),
tinted in the side's colour (TeamIcon). Settlements: Town Hall, Clocktower, Brood Mother. Buildings: Farm, Barracks,
Horse Breeder, Foundry, Wall, Church, Cog Press, Light Works, Heavy Works, Ratchet Turret, Regulator, Mainspring,
Rootmaw, Mound Turtle, Mist Toad. Regiments: their unit's portrait. Leaders: Brood Mother, Tyrannosaur,
Dilophosaurus, Pterodactyl. They show everywhere WWIcons draws: the region panel, the slots, the building browser,
the settlements and buildings on the map, the turn summary, the leader pieces. Ids with no RTS counterpart keep their
drawn glyph: the Crown's Market and Harbour, the Clockwork's Trade Post, the Brood's Egg Bed, and the panel signs
(gold, unrest, defence...).

### The computer wars on the final rules (rules version 6), 100 wars a setup, seeds 1000-1099

`tools/study/ww_revamp.sh` is the same measure; here run one game at a time (the machine was shared), every battle
auto-resolved, Normal computers, take the capitals, 48 seasons. Who won, of 100 (with 100 wars a share is about +-5
either way by luck alone):
| rules | three sides Crown / Clockwork / Brood | Crown v Clockwork | Crown v Brood | Clockwork v Brood |
| --- | --- | --- | --- | --- |
| version 4 (stage 1, before) | 12 / 29 / 59 | 40-60 | 61-39 | 71-29 |
| version 5 (stage 1b) | 20 / 26 / 54 | 40-60 | 51-49 | 50-50 |
| version 6, first computer | 17 / 37 / 46 | 36-64 | 55-45 | 73-27 |
| version 6, the Brood computer's Rootmaws first: THE RULES NOW | 11 / 41 / 48 | 36-64 | 52-48 | 69-31 |
| (tried) version 6, the Brood x1.45 against the Clockwork | 17 / 33 / 50 | | | 64-36 |
| (tried) version 6, the Mother hatches one more a season | | | | 73-27 |

How the new rules are used (version 6, the rules now): a Sire led an army in 8-11% of the Brood's turns (3% against
the Clockwork alone, whose armies stay home in the cold); no Sire was lost in battle in any war (the computer leads
only its biggest army, and its free Sires stand back from the front); the Clockwork had 0.3 regions cut off on a turn
on average in wars with the Crown, 0.7 against the Brood alone (it conquers across the sea there).

Reading it:
- STAGE 1B DID WHAT IT WAS FOR: the three-side Brood no longer runs away (59 -> 54 -> 48), the Crown v the Brood and
  the Clockwork v the Brood were even on version 5.
- THE WALKING SIRES COST THE BROOD AGAINST THE CLOCKWORK (50-50 -> 69-31). The Brood can't put a raising place in
  every region any more; its hatching follows two or three pieces, and against the Clockwork, whose cold homeland it
  can't take, it falls behind. Making it hatch more did nothing (it is short of gold, not of places); a stronger Brood
  in battle against the Clockwork helped a little and lifted it in the three-side war. NOT FIXED HERE (choice 25).
- THE THREE-SIDE CROWN is weak again (11 of 100): between the Clockwork, which now leads the three-side wars it used
  to lose, and the Brood. Its Rio and Virginia keep it alive (capitals fell 8 of 100) but it does not win. NOT FIXED
  HERE (choice 25).
- No runaway: the biggest side holds 0.43 of the held land in a three-side war, as before.

### Tests and pictures

- tools/test_world_war.gd: 31 new checks (leaders 20, chain 9, icons 2: the start, hatching where they stand, walking
  only in own land, leading +15% and the line waiting, saving a led army, a Sire falling with its army or its region,
  hatching a new one, growing, the Mother's walk moving the capital, a version-5 war without leaders; a cut region at
  40%, no soldiers, half-speed work, the summary, the computer's Mainspring, a Mainspring joining it back, a version-5
  war without the chain; every icon found). All pass. One check, "no skirmish CONTINUE save is left by the battle",
  fails while ANOTHER agent's game runs at the same moment: every Godot on this machine shares the user folder
  (Pocket RTS/autosave.json), so a skirmish test elsewhere writes the file the world war test looks for. Not a fault
  of the world war.
- NOT RUN: tools/test_online.sh ww (the online world war end to end) needs a host and a guest game at once, and this
  job ran only one game at a time on the shared machine. The new orders (a leader's walk, lead, leave, grow, hatch)
  go through the same host path as every other order (WWPage.remote_order); worth one run before release.
- Pictures, computer (1280x720) and phone held sideways (1600x720), by tools/shot_ww_revamp2.gd:
  docs/shots/world_war/revamp2/ `<pc|mobile>_1_brood_leaders_panel`, `_2_sire_walk_range`,
  `_3_sire_hatches_where_it_stands`, `_4_army_led_by_a_sire`, `_5_summary_cut_off`, `_6_cut_off_panel`,
  `_7_browser_rts_icons` (.jpg).

### Claude's choices (for the owner to confirm), the owner's notes

16. START LANDS (stage 1b): Rio and Virginia for the Crown with Palisades in a three-side war; Rio for the Brood
    against the Crown; the absent Crown's homeland guarded x2.5. Measured, one change at a time.
17. THE BROOD MOTHER WALKS TOO (the note says "the Sires and the Mother are pieces"), and her region is the capital.
    The computer keeps her home; a player who walks her risks the war on it.
18. A LEADER HATCHES AS MANY REGIMENTS A SEASON AS ITS SIZE (1-3), as a building's tiers did; GROW costs 400 / 700
    gold and 2 / 3 seasons; the Storm Sire and a killed Sire are hatched at the Mother for 300.
19. A SIRE LEADING AN ARMY: +15% strength (the creatures fight better with their father), its line waits, it dies
    with the army, it can leave the army only in the Brood's land. In FIGHT IT the Sire is not on the field (the army
    is exactly its units); it could be added later.
20. A FREE SIRE GUARDS ITS GROUND (+200) and dies if the region falls: walking it to the front is a real risk.
21. THE ROOTED SIRE CHAINS ARE GONE from the Brood's buildings in these wars (the Sires walk instead); the Brood keeps
    its Rootmaws, Egg Beds, Mound Turtles and Mist Toads, and the Amazon starts with an Egg Bed in the Sires' slots.
22. THE CHAIN IS BY LAND ONLY (a sea lane does not carry it) and A MAINSPRING IS A SOURCE OF ITS OWN, so an overseas
    Clockwork colony can work properly with one.
23. CUT OFF = 40% of the gold, half-speed work, no soldiers; its own guard, its walls and the armies in it are not
    touched (a cut region still defends itself).
24. THE ICONS: the RTS's card icons wherever there is one; the drawn glyphs stay for the few ids the match doesn't
    have (Market, Harbour, Trade Post, Egg Bed, the panel signs).
25. THE BALANCE IS LEFT WHERE THE TABLE SAYS, and said plainly: one on one the Clockwork beats the Brood 69-31 and the
    Crown 64-36; in three-side wars the Crown wins 11 of 100. Proposed next, one change at a time on 100 wars: a
    second start region for the Brood against the Clockwork alone (as the Crown's pairing got Rio), the Brood's Sires
    guarding more (they stand back too much to matter), and for the three-side Crown a Palisade at Lyon or Milan
    (tried in stage 1b at 48 wars without the leaders: no change) or a cheaper Crown recruit. A person playing a side
    changes all of this anyway.
