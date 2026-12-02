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

Every Clocktower joined into one gear network makes every building in that network work 10 percent faster. Two Clocktowers linked: plus 10 percent. Three: plus 20 percent, the most.

What gets faster: cogs from the Cog Presses, Tension from the Mainsprings, training at the Works and the Aviary, research at the Escapement. Not supply, not the turret, not building or repairing: the same kinds the drive already speeds.

What does not change: the brass in a hall's ground, and the spring life of a Clocktower. The bonus makes the base draw on them sooner, never gives more of them. That is the quiet brake from design principle 2: no permanent free income, and the bonus lives in exposed buildings that a raid can cut.

The lore: a clock with two mainsprings geared together runs truer and stronger than two clocks side by side.

How it shows. The ghost says LINKED +10% when it would sit in a linked network, and JOINS 2 TOWERS +10% when it would join two networks into one. The building's card says "LINKED +10%: 2 Clocktowers in its gear network". The Clocktower's card explains the rule, also when it stands alone ("link this network to another Clocktower's ... and everything in it works 10% faster"). THE GEAR VIEW writes the bonus over each Clocktower, "+10% · 2 TOWERS LINKED", or "1 TOWER: LINK ANOTHER FOR +10%". And a linked network's rings turn 10 percent faster, so you can see the base hum.

The efficiency percent on a card stays the drive and the crew, as before. The link bonus is said beside it, so the two are not mixed up.

### Rule two: CLIFF SHAFTS, the owner's idea

A Clockwork building whose ring reaches the edge of a cliff carries a shaft site: an upright shaft with a gear at the top, biting the ring's rim from above, and a gear at the bottom, lying on the ground of the other level just past the cliff. It works both ways: from the plateau down, and from the foot of the cliff up.

The ghost shows it before you place the building. Green, with SHAFT LINKS in its verdict, when a building of yours already stands on the other level within reach of the bottom gear. Amber and half see-through, with a dashed outline where the bottom gear would sit and SHAFT WAITS in its verdict, when nothing is there yet.

When the building is finished, the shaft is built only if a building is there to receive it, as the owner asked. It is free and it is built at once. If a building appears later at the other end, the shaft is built the moment that building is finished. While the building at the other end is still a construction site, the shaft is shown rising, in scaffold, and links nothing yet.

A built shaft meshes the two buildings. Their networks become one. So the main and the natural can finally be one network, and with two Clocktowers in it, the whole base works 10 percent faster.

You may now place a building on the other level where its ring reaches a waiting shaft's bottom gear: it links through the shaft. The ghost says LINKS BY SHAFT. And a building whose own shaft would reach a linked building on the other level may be placed too, even if its ring touches nothing on its own level.

Kill either end and the shaft breaks. A snapped stump is drawn for 12 seconds with LINK BROKEN over it. The two networks fall apart and the bonus goes. A new building at either end builds the shaft again at once.

The reach: the cliff must start within the ring and the other level must be reached within 1.75 tiles of the ring's rim. In practice the building must stand right at the cliff edge, as the owner said. A ramp is not a cliff: no shaft goes along a ramp. A building has at most one shaft, the shortest crossing.

## 3. The computer

The Clockwork computer now links its bases (scripts/ai_cw_links.gd, AICwLinks). From 2:30, every 10 seconds, when it has two Clocktowers whose gear networks are apart, it looks for a spot where one Regulator would join them: by meshing both rings on one level, or through a cliff shaft. A Regulator costs 100 cogs and gives 10 supply it wants anyway. When no single Regulator can join them, it lays a stepping stone: a Regulator linked to one network that brings it a good step nearer the other. At most five in a match, never with enemies near the spot, never while its bank is held for a hall or its tech. It says so in the AI STORY and the match log ("lays a Regulator to join two Clocktowers' gear networks").

The switch `cwlinks:off` turns off the computer's linking alone.

## 4. The numbers

NUMBERS_HERE

## 5. Claude's choices for the owner to check

1. The bonus is per Clocktower, not per building. Per building would be a flat buff with no choice in it, since every building must link anyway. Per Clocktower makes the choice the owner asked for: join your bases or not.
2. Plus 10 percent a Clocktower, at most plus 20 percent. Small on purpose: the Clockwork already wins its share against the Brood and loses to the Crown (docs/winrate_2026_11_26.md), and a big economic bonus that grows with halls is a snowball (design principle 2).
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

- tools/test_gear_links.gd: a Clocktower at a cliff edge has a shaft site (its bottom gear on the low ground); with nothing below it waits; a Regulator below in reach links BY SHAFT and may be placed, where the old rule alone refused it; as a construction site the shaft is RISING and links nothing; finished, it is BUILT, the two levels are one network, no idler across the cliff, the lower ring turns; the Regulator killed breaks it (LINK BROKEN) and it waits again; a new building rebuilds it; two Clocktowers linked: a Cog Press works 10 percent faster (drive times tempo times 1.1), the card says LINKED +10%, the efficiency does not count it, the Clocktower's card explains it, supply and the Clocktower get no bonus, the linked Clocktower turns 10 percent faster, a ghost in the network says LINKED +10%; three Clocktowers +20 percent and no more; every shaft state draws; `gearlinks` off: no shafts, no bonus, the networks apart, the spot below refused again; from the low ground up the same.
- tools/test_gear_levels.gd now runs with the links off: it tests the level rule for rings alone.
- Pictures in docs/shots/clockwork_gear_links/, filmed by tools/shot_gear_links.gd on Ashford Crossing: ghost_shaft_waits, ghost_shaft_links, ghost_below_takes_waiting_shaft, shaft_waiting_port, shaft_rising, shaft_built, shaft_built_close, link_broken, gear_view_two_towers_linked, card_linked_press.
- The study: tools/study/clockwork_gear_links.py with tools/gear_links_trace.gd (every minute each Clockwork side's Clocktowers, networks, most linked, shafts, income), data in docs/clockwork_gear_links/data/.

TESTS_HERE

## 8. Where it lives in the code

- scripts/gear_links.gd, class GearLinks: the shaft site (site, from the height map, cached a match), reaches and ring_reaches, far_draw, bonus_for, and the stand-in drawing (draw_shaft).
- scripts/gear.gd, class GearNet: solve builds the shafts (_solve_shafts: built, rising, port, broken) and adds a built shaft as a mesh; towers_of counts each network's Clocktowers; link_bonus and towers_with; speed_mult multiplies the bonus; _spin turns a linked network faster and a ring hung through a shaft; candidate and shaft_link let a building link through a shaft; nets_joined, towers_joined and link_note for the ghost; _draw_shafts, _draw_ghost_shaft and _draw_top_links draw it.
- scripts/gear_econ.gd: the efficiency leaves the bonus out; card_text and card_info say it.
- scripts/defs.gd: Defs.gear_links and Defs.GEAR_LINK (step, max, teeth, reach, broken_t).
- scripts/main.gd and scripts/net/net_lobby.gd: the match's cfg "gear_links".
- scripts/ai_cw_links.gd, AICwLinks, called from AIClockwork._build_up.
