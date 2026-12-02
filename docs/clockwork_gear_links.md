# Clockwork gear links: a base that wants to connect (job clockwork-gear-links, 2026-12-02)

The owner's words: "the Clockwork base, the gears should be incentivised to connect. High to low ground as well: when building any building at the edge of a cliff, the ghost shown before building it also shows a gear machine connecting up and down, like a straight axis with 2 gears. After the building is done this is not built unless there is already a building to receive the connection, high to low or low to high. As soon as a building shows up, the connection is built. The idea is that the whole Clockwork base should be incentivised to connect, improving something. I still think it is lacking somehow: it should feel interesting to build a Clockwork base, but intuitive and easy, and still a minigame."

The owner was away. Every choice below is Claude's, and each one says so. The match switch `gearlinks:off` turns all of it off.

## 1. The study: what linking does today, and why it does not feel rewarding

Read with docs/gear_rules.md, docs/gear_turn.md and docs/clockwork_gear_study.md.

What linking does today, plainly.

One. Every Clockwork building must link. Its ring must touch the connected field, or it is refused when placed. A building that loses its link stops dead and says UNLINKED. So linking is a rule you obey, not a prize you win.

Two. Farther is worse. A building one ring from a Clocktower or a Mainspring works at full speed. Two rings out it works at 90 percent, then 80, then 70. So a bigger field only ever costs you. Nothing grows when the field grows.

Three. Tension flows through the whole network since 0.25.0. A Heavy Works anywhere in the field is fed by a Mainspring anywhere in it. That is a convenience, and it is the only thing a big network gives. But every Clocktower brings its own Mainspring, so in practice each base feeds itself, and joining two bases adds almost nothing.

Four. Two levels never meet. The level rule says rings mesh only on the same ground level. The main base sits on its plateau and the natural sits below the cliff, on most maps. So the main and the natural are two separate fields for the whole game. There is no way at all to join them.

Five. What a player sees is mostly red. NO LINK, NO LINK: OTHER LEVEL, CLASH, TOO NEAR A TURRET, NEEDS MAINSPRING. The ghost tells you where you may not build. It never tells you that a spot is better than another, except a drop from 100 to 90 percent.

So the minigame is all fences and no prizes. Placing well only avoids losses. It never earns a gain you can see. That is why it feels lacking: the owner is right. In design-principle terms (docs/design_principles.md section 3), base building is meaningful when placement buys something: a trade-off you choose, not adjacency arithmetic you obey.

## 2. The design: two rules

Claude weighed five ideas.

- Buildings in one network share Tension, or work faster per linked building up to a cap. Per building is invisible: every building is linked anyway, so the bonus would just be a flat buff with no choice in it.
- A bigger network turns faster. Lovely to look at, but on its own it means nothing.
- The Mainspring or the Clocktower powers everything linked to it. That is already true for Tension.
- Broken links show plainly and cost. Yes: it gives raids a target and the defender a reason to guard.
- Chains between halls. Yes: this is the real choice. Expanding is the moment you decide where your base goes.

So the design is two rules, and the first one is meant to be read at a glance.

### Rule one: LINKED CLOCKTOWERS

Every Clocktower joined into one gear network makes every building in that network work 5 percent faster. Two Clocktowers linked: plus 5 percent. Three: plus 10 percent, the most. (Claude first built it at 10 and 20 percent; the games below showed that this turned the Clockwork against the Brood over, so the default is half. The two numbers are Defs.GEAR_LINK "step" and "max".)

What gets faster: cogs from the Cog Presses, Tension from the Mainsprings, training at the Works and the Aviary, research at the Escapement. Not supply, not the turret, not building or repairing: the same kinds the drive already speeds.

What does not change: the brass in a hall's ground, and the spring life of a Clocktower. The bonus makes the base draw on them sooner, never gives more of them. That is the quiet brake from design principle 2: no permanent free income, and the bonus lives in exposed buildings that a raid can cut.

The lore: a clock with two mainsprings geared together runs truer and stronger than two clocks side by side.

How it shows. The ghost says LINKED +5% when it would sit in a linked network, and JOINS 2 TOWERS +5% when it would join two networks into one. The building's card says "LINKED +5%: 2 Clocktowers in its gear network". The Clocktower's card explains the rule, also when it stands alone ("link this network to another Clocktower's ... and everything in it works 5% faster"). THE GEAR VIEW writes the bonus over each Clocktower, "+5% · 2 TOWERS LINKED", or "1 TOWER: LINK ANOTHER FOR +5%". And a linked network's rings turn faster by the same share, so you can see the base hum.

The efficiency percent on a card stays the drive and the crew, as before. The link bonus is said beside it, so the two are not mixed up.

### Rule two: CLIFF SHAFTS, the owner's idea

A Clockwork building whose ring reaches the edge of a cliff carries a shaft site: an upright shaft with a gear at the top, biting the ring's rim from above, and a gear at the bottom, lying on the ground of the other level just past the cliff. It works both ways: from the plateau down, and from the foot of the cliff up.

The ghost shows it before you place the building. Green, with SHAFT LINKS in its verdict, when a building of yours already stands on the other level within reach of the bottom gear. Amber and half see-through, with a dashed outline where the bottom gear would sit and SHAFT WAITS in its verdict, when nothing is there yet.

When the building is finished, the shaft is built only if a building is there to receive it, as the owner asked. It is free and it is built at once. If a building appears later at the other end, the shaft is built the moment that building is finished. While the building at the other end is still a construction site, the shaft is shown rising, in scaffold, and links nothing yet.

A built shaft meshes the two buildings. Their networks become one. So the main and the natural can finally be one network, and with two Clocktowers in it, the whole base works 5 percent faster.

You may now place a building on the other level where its ring reaches a waiting shaft's bottom gear: it links through the shaft. The ghost says LINKS BY SHAFT. And a building whose own shaft would reach a linked building on the other level may be placed too, even if its ring touches nothing on its own level.

Kill either end and the shaft breaks. A snapped stump is drawn for 12 seconds with LINK BROKEN over it. The two networks fall apart and the bonus goes. A new building at either end builds the shaft again at once.

The reach: the cliff must start within the ring and the other level must be reached within 1.75 tiles of the ring's rim. In practice the building must stand right at the cliff edge, as the owner said. A ramp is not a cliff: no shaft goes along a ramp. A building has at most one shaft, the shortest crossing.

## 3. The computer

The Clockwork computer now links its bases (scripts/ai_cw_links.gd, AICwLinks). From 2:30, every 10 seconds, when it has two Clocktowers whose gear networks are apart, it looks for a spot where one Regulator would join them: by meshing both rings on one level, or through a cliff shaft. A Regulator costs 100 cogs and gives 10 supply it wants anyway. When no single Regulator can join them, it lays a stepping stone: a Regulator linked to one network that brings it a good step nearer the other. At most five in a match, never with enemies near the spot, never while its bank is held for a hall or its tech. It says so in the AI STORY and the match log ("lays a Regulator to join two Clocktowers' gear networks").

The switch `cwlinks:off` turns off the computer's linking alone.

## 4. The numbers

How it was measured. Hard OPTIMAL against Hard OPTIMAL, to 20:00, on the parity maps, the same game list as the win-rate study of 2026-11-26 (game i is seed 1126001 + i). Games 0 to 2 put the Clockwork on spot A, games 6 and 7 on spot B; the mirror lost its game 2. The tool is tools/study/clockwork_gear_links.py, the data is in docs/clockwork_gear_links/data/. A game is "won" or "lost" when it ended before 20:00; else "led" or "trailed" when one side's income plus twice its army was 10 percent ahead at the bell. The paired g is the log of our score over theirs, the same game with the rule on minus off: above 0 is better for the Clockwork. The cogs a minute are over the two minutes before; at 16:00 they count only the games still going, so read them loosely.

The arms. "off": the game as before (`gearlinks:off`). "on": the first design, +10 percent a Clocktower, at most +20 (`gearlinkstep:0.1`). "half": +5, at most +10, now the default. "zero": the cliff shafts and the computer's linking, with no bonus at all (`gearlinkstep:0`).

The machine is slow (two cores; a Brood game to 20:00 takes half an hour), so these are few games: four or five a cell. Read them as a direction, not a verdict. 40 games in all; no script error in any of them.

### crown_clock

| arm | games | won | led | even | trailed | lost | won or led | cogs/min 8:00 | 12:00 | 16:00 | towers 12:00 | most linked 12:00 | 16:00 | shafts 16:00 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 5 | 0 | 0 | 1 | 3 | 1 | 0 | 2132 | 2781 | 2002 | 4.0 | 2.4 | 3.0 | 0.0 |
| on | 5 | 0 | 1 | 2 | 2 | 0 | 1 | 2132 | 2987 | 2440 | 4.2 | 3.8 | 4.6 | 4.2 |
| half | 4 | 0 | 0 | 0 | 4 | 0 | 0 | 2132 | 2939 | 2208 | 4.0 | 4.0 | 4.2 | 4.8 |

Paired (5 games): mean g on - off +0.57 (t 1.7), 4 better, 1 worse.

Paired (4 games): mean g half - off -0.07 (t -1.0), 0 better, 1 worse.

### clock_brood

| arm | games | won | led | even | trailed | lost | won or led | cogs/min 8:00 | 12:00 | 16:00 | towers 12:00 | most linked 12:00 | 16:00 | shafts 16:00 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 5 | 2 | 1 | 0 | 1 | 1 | 3 | 1613 | 2287 | 1832 | 3.8 | 1.4 | 2.7 | 0.0 |
| on | 5 | 4 | 0 | 0 | 1 | 0 | 4 | 1709 | 2889 | 2704 | 4.0 | 4.0 | 5.0 | 5.0 |
| half | 4 | 2 | 0 | 0 | 1 | 1 | 2 | 1635 | 2672 | 851 | 4.0 | 4.0 | 1.5 | 1.0 |
| zero | 4 | 1 | 0 | 0 | 2 | 1 | 1 | 1645 | 2497 | 1950 | 4.0 | 4.0 | 4.0 | 4.3 |

Paired (5 games): mean g on - off +1.69 (t 3.2), 5 better, 0 worse.

Paired (4 games): mean g half - off +0.29 (t 0.2), 3 better, 1 worse.

Paired (4 games): mean g zero - off -0.45 (t -0.6), 3 better, 1 worse.

### clock_mirror

| arm | games | won | led | even | trailed | lost | won or led | cogs/min 8:00 | 12:00 | 16:00 | towers 12:00 | most linked 12:00 | 16:00 | shafts 16:00 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| off | 4 | 1 | 2 | 0 | 0 | 1 | 3 | 1848 | 2407 | 2094 | 4.0 | 2.0 | 2.0 | 0.0 |
| on | 4 | 1 | 0 | 0 | 0 | 3 | 1 | 2058 | 2009 | 1643 | 3.2 | 2.5 | 2.5 | 3.5 |

Paired (4 games): mean g on - off -1.48 (t -1.8), 0 better, 3 worse.

What it says, plainly.

The computer links. With the rule on, by 12:00 it had about 4 Clocktowers, and on average 4 of them in one network (off: about 2). By 16:00 it had 4 or 5 shafts built. It joined its bases mostly ring to ring with Regulators, and through cliff shafts where a cliff lay between.

The first design, +10 and +20, was too strong against the Brood: the Clockwork's income at 12:00 rose by about a quarter (2,287 to 2,889 cogs a minute), and it beat the Brood outright in 4 of 5 games against 2 of 5. All five games went better for it (g +1.69, t 3.2). Against the Crown it helped a little (g +0.57, t 1.7, 4 better and 1 worse); the Crown still won or led every game but one.

The links alone are not what did it: with no bonus ("zero") the Clockwork did no better against the Brood than before (g -0.45, within the noise). The bonus did.

At +5 and +10 ("half"), the default now, nothing moved beyond the noise: against the Brood g +0.29 (t 0.2), against the Crown g -0.07. The income at 12:00 was still up (2,672 against 2,287 against the Brood; 2,939 against 2,781 against the Crown), from the bonus and the links, but the results stayed where they were.

The mirror: both sides have the rule, so it cannot favour either. Its four games leaned to spot B (side 0 lost 3 of 4 with the rule on, 1 of 4 off). That is the noise of four games and the spot, not the rule; worth a look in a bigger study.

What Claude recommends. Keep +5 and +10 as the default: a clear reward you can see, and fair. If the owner wants the Clockwork stronger against the Crown, raise it in steps and measure the Brood each time: at +10 and +20 the Brood was beaten.


## 5. Claude's choices for the owner to check

1. The bonus is per Clocktower, not per building. Per building would be a flat buff with no choice in it, since every building must link anyway. Per Clocktower makes the choice the owner asked for: join your bases or not.
2. Plus 5 percent a Clocktower, at most plus 10 percent. Claude built it at 10 and 20 first. Measured, that turned the Clockwork against the Brood over (section 4), and Clockwork against the Brood was about even before (docs/winrate_2026_11_26.md); a big economic bonus that grows with halls is also a snowball (design principle 2). At 5 and 10 the games showed no change beyond the noise against either faction. The owner may want more: the Crown still beats the Clockwork, and +10/+20 helped there.
3. The bonus speeds the work, not the ground: brass and spring life are spent sooner, not increased.
4. The shaft is free and part of its building. It cannot be targeted on its own: to break it, kill either end. A separate targetable shaft would need its own footprint on a cliff cell, where nothing may stand today.
5. One shaft a building, the shortest crossing.
6. The reach is 1.75 tiles past the ring's rim: the building must stand at the cliff's edge.
7. A ramp is not a cliff: no shaft along a ramp.
8. A building on the other level may be placed where it links only through a waiting shaft, so the natural can be built from the main's field without its own Clocktower first. The two Cog Presses per Clocktower rule still holds: a press belongs to its nearest Clocktower.
9. A broken shaft's stump stays 12 seconds.
10. The shaft's gears turn with the network; the receiver's ring turns at its rim speed the same way as its parent (no exact tooth phase across the shaft).
11. The computer links with Regulators only, at most five a match.
12. The rule is kept in the match's setup (cfg "gear_links"), like the turning gears: a saved match or replay from before it plays without it; online guests take the host's.

## 6. The art to paint

PAINTED 2026-12-02 (0.38.328): the gear and the shaft as PARTS instead of prompt 1's fixed strip (the shaft's length changes with the cliff, so a fixed picture can't fit): one ChatGPT sheet of four turning frames of the flat gear and one shaft lying flat (art/redraws/gear_links/link_parts_chatgpt.png, cut by tools/clockwork/import_link_parts.py into assets/gear/link_gear_0..3.png and link_shaft.png). GearLinks.draw_shaft draws them for built, rising and ghost shafts; the broken shaft (snapped stump in its bearing block with smoke and sparks, the cracked gear fallen beside it) and the waiting socket (an iron plate with a brass rim, four bolts and a square hole) are painted too (0.38.329: art/redraws/gear_links/link_broken_socket_chatgpt.png, tools/clockwork/import_link_broken.py -> link_stump, link_gear_fallen, link_socket).

Stand-in art is drawn in code (GearLinks.draw_shaft), listed in docs/art_style_inconsistency.md, "Cliff shafts and linked Clocktowers". The reference pictures are in docs/redraw_refs/gear_links/:

- ref_shaft_built.png: the code-drawn shaft built and turning, between a Regulator's ring on the plateau and the low ground below the cliff wall.
- ref_ghost_waits.png: the ghost of a building at the cliff edge with its shaft waiting.
- ref_broken.png: a broken shaft's stump and its fallen gear.
- ref_style_buildings.png: two of the painted Clockwork buildings (the Regulator and the Mainspring), for the style.

Each prompt below stands alone. Attach the pictures it names, at most three.

### Prompt 1: the built shaft (attach ref_shaft_built.png and ref_style_buildings.png)

"Paint a game sprite in the same hand-painted style as the attached Clockwork buildings: brass, dark iron and rivets, warm light from the upper left, a dark outline, three-quarter top-down view. The subject: an upright mechanical drive shaft that carries power down a rocky cliff face. At the top, a small bevel gear lies flat on the cliff's lip, about 50 pixels across, biting the teeth of a big ground gear ring from above. A polished brass shaft with iron collars and a bearing block at each end runs straight down the cliff face. At the foot of the cliff, a second flat gear about 70 pixels across lies on the ground. Transparent background. Make it as a vertical strip 128 pixels wide and 256 pixels tall, the top gear at the top, the bottom gear at the bottom, so the game can stretch the shaft between them. Then the same picture three more times with the gears turned a quarter tooth each, for a turning loop. No ground, no rocks, no buildings, only the shaft and its two gears."

### Prompt 2: the shaft rising in scaffold (attach ref_shaft_built.png and ref_style_buildings.png)

"Same style and size as a mechanical drive shaft down a cliff in the attached picture: a brass shaft with a small flat gear at the top and a larger flat gear at the bottom. Paint it half built: the bottom gear only an iron rim with no teeth yet, the shaft pale and unfinished, wrapped in a wooden scaffold of two poles with cross braces and a rope, one crate at its foot. Transparent background, 128 pixels wide and 256 pixels tall."

### Prompt 3: the broken shaft (attach ref_broken.png and ref_style_buildings.png)

"Same hand-painted Clockwork style as the attached buildings: brass, iron, rivets, warm upper-left light, three-quarter top-down view. Paint a snapped mechanical drive shaft: a short brass stump still standing in its bearing block with a jagged broken end, a few sparks and a wisp of smoke, and beside it a flat brass gear about 70 pixels across fallen on its side and cracked. Transparent background, 192 by 192 pixels. Nothing else in the picture."

### Prompt 4: the waiting socket (attach ref_ghost_waits.png and ref_style_buildings.png)

"Same Clockwork style as the attached buildings. Paint a round iron socket plate set into the ground, about 80 pixels across, seen from three-quarter top-down: a dark iron disc with a brass rim, a square hole for a shaft in the middle and four bolts, slightly dusty, the place where a gear will be fitted later. Transparent background, 128 by 128 pixels."

## 7. Tests and pictures

- tools/test_gear_links.gd: a Clocktower at a cliff edge has a shaft site (its bottom gear on the low ground); with nothing below it waits; a Regulator below in reach links BY SHAFT and may be placed, where the old rule alone refused it; as a construction site the shaft is RISING and links nothing; finished, it is BUILT, the two levels are one network, no idler across the cliff, the lower ring turns; the Regulator killed breaks it (LINK BROKEN) and it waits again; a new building rebuilds it; two Clocktowers linked: a Cog Press works faster by the step (drive times tempo times 1 plus the step), the card says LINKED +5%, the efficiency does not count it, the Clocktower's card explains it, supply and the Clocktower get no bonus, the linked Clocktower turns faster by the step, a ghost in the network says LINKED +5%; three Clocktowers twice the step, and no more than the most; every shaft state draws; `gearlinks` off: no shafts, no bonus, the networks apart, the spot below refused again; from the low ground up the same.
- tools/test_gear_levels.gd now runs with the links off: it tests the level rule for rings alone.
- Pictures in docs/shots/clockwork_gear_links/, filmed by tools/shot_gear_links.gd on Ashford Crossing: ghost_shaft_waits, ghost_shaft_links, ghost_below_takes_waiting_shaft, shaft_waiting_port, shaft_rising, shaft_built, shaft_built_close, link_broken, gear_view_two_towers_linked, card_linked_press.
- The study: tools/study/clockwork_gear_links.py with tools/gear_links_trace.gd (every minute each Clockwork side's Clocktowers, networks, most linked, shafts, income), data in docs/clockwork_gear_links/data/.

Run on the branch at the end (with the links on, the default):
- Pass: test_gear_links (new; it also has the computer find where one Regulator joins two Clocktowers' networks, through a cliff shaft, in about 50 ms, and checks that the Regulator joins them), test_gear_levels, test_gear_graph, test_gear_mesh, test_gear_placement, test_gear_press, test_gear_rules, test_gear_save, test_gear_unlinked, test_gear_econ, test_gear_ai, test_gear_winddown, test_gear_turn, test_cw_tier2, test_cw_tier3_ai, test_clockwork_eco, test_clockwork_home, test_clockwork_owls (failed once on its Owl sortie, passed on the rerun: known flaky), test_cw_written_openings, test_econ_limit_local, test_ratchet_turret, test_winder_escort, test_i18n, test_files.
- Fail the same with `gearlinks:off` (so not from this job): test_cw_ai ("the roster is on (Settings)"), test_brass_serpent (OPTIMAL makes no Brass Serpent against the Brood in 300 s; the serpent-buff job is on it). test_cw_heavy fails on main too (CLAUDE.md). The online checks of test_cw_tier3, test_great_winder and test_ballista fail here because this machine has no relay for the online loopback; nothing else in them failed.
- The game boots with no SCRIPT ERROR.

## 8. Where it lives in the code

- scripts/gear_links.gd, class GearLinks: the shaft site (site, from the height map, cached a match), reaches and ring_reaches, far_draw, bonus_for, and the stand-in drawing (draw_shaft).
- scripts/gear.gd, class GearNet: solve builds the shafts (_solve_shafts: built, rising, port, broken) and adds a built shaft as a mesh; towers_of counts each network's Clocktowers; link_bonus and towers_with; speed_mult multiplies the bonus; _spin turns a linked network faster and a ring hung through a shaft; candidate and shaft_link let a building link through a shaft; nets_joined, towers_joined and link_note for the ghost; _draw_shafts, _draw_ghost_shaft and _draw_top_links draw it.
- scripts/gear_econ.gd: the efficiency leaves the bonus out; card_text and card_info say it.
- scripts/defs.gd: Defs.gear_links and Defs.GEAR_LINK (step, max, teeth, reach, broken_t).
- scripts/main.gd and scripts/net/net_lobby.gd: the match's cfg "gear_links".
- scripts/ai_cw_links.gd, AICwLinks, called from AIClockwork._build_up.
