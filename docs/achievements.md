# Achievements (job achievements, branch `achievements`)

The owner, 2026-11-29: "Keep all 29 achievements." The plan was docs/steam_achievements.md. This is what was built:
all 29, with the names and rules of the plan, hard, with no freebies.

## Where they live

- The code is scripts/achievements.gd (the list, the rules, the file, Steam, the banner) and scripts/ui/ach_badge.gd
  (a badge).
- What is earned, when, and the progress of the ones that add up over many games are kept in
  user://achievements.json. That file is apart from the saved matches and from the campaign's progress, so starting
  the campaign again, or deleting a save, never takes an achievement away.
- The page: the main menu, OFFLINE, ACHIEVEMENTS. Also Settings, OTHER, ACHIEVEMENTS (it says how many are earned).
  Each row shows the badge, the name, the rule, the progress (for example "3 of 9") and the date it was earned. A
  hidden one not earned yet shows "???" and a plain dark medal. A badge not earned yet is drawn in black and white.
- When one is earned: a banner slides down at the top of the screen for four seconds (its badge and its name) with a
  small bell chime (assets/audio/ui/achievement.wav, made in code). It shows once, ever.
- Texts in English, Portuguese and Spanish: tools/i18n/achievements.txt (then python3 tools/i18n_build.py).

## What counts as a real game

An achievement can only be earned in a real game where a person plays a side, against the computer or against
people. Never:
- while watching computers play each other (a demo, a study, a championship of computers);
- in a replay;
- in the map editor, or in the sandbox (the sandbox gives money and spawns units);
- as an online spectator, or on the dedicated match host;
- with any command-line switch on. The study and test tools pass switches that change the rules (like farmaw:2.0);
  any switch at all turns achievements off for that run. The only ones allowed are the ranked test sign-in
  (ranked_dev, dev_sid, dev_name), which change nothing in a match.

An online guest's game counts: it shows the host's real match.

A match that is continued (CONTINUE, or a phone that put the game away) keeps its counts: they are written to the
file every 20 seconds and picked up again when the same match is continued. If the counts were lost, the continued
match counts nothing (so a "never" achievement can't be earned by hiding the first half of a match).

## The 29, and the exact rule of each

Words used below:
- HARD computer: a computer on HARD or BRUTAL.
- A win: your side won the match (your allies' win is yours too).
- Skirmish: a match from the SKIRMISH page (or a tournament game you play), not a campaign mission and not a world
  war battle.

### The campaign

1. The Iron Crown. Every mission of the campaign won on HARD (or BRUTAL) while IRONMAN is on. The missions are every
   storyline's missions in campaign.json, not the lessons: 22 today. When new missions are added, they join the list,
   so the achievement waits for them. Each mission is remembered once won that way, even across a new campaign.
2. Every Road Taken. Every campaign picture seen (the same count as Settings, MAIN MENU PICTURE: today 107).
3. Between Two Fires, Twice. The Jungle Front won in its FRESH version and in its GROWN version, and the Siege of
   Concórdia won in its FRESH version and in its GROWN version. Four wins, kept across campaigns.
4. That Is Not How It Went. On HARD, win the Fürth Line as the Machine, or the Specimens as the creatures.
5. Not One Left Behind. On HARD, win the Thirteenth Hour with every townsman out of Nuremberg (the saved count equals
   all the townsfolk the mission brought in), with Jakob's drawings taken and Jakob alive.
6. Thirty Seconds at the Quay. On HARD, win the Barricades of Paris for the Crown with Varenne taken before he ever
   reached the quay (the trigger at_quay never fired) and Notre-Dame never set alight (no nd_fire trigger and no
   nd_hurt fired).
7. No Stone Thrown. Win the City of Gears for the guild with the valley's temper never above half its top (the
   highest the temper counter reached, times two, is at most temper_top), the night never boiled over (the trigger
   boil never fired) and the colonists not fought. The valley's people are spared in that mission, so no townsman can
   be struck; any struck counter a later version adds is checked too.
8. Walk Softly. Win the Specimens for the expedition with every young caged (cages: all), the eggs taken, and the nest
   never woken (the trigger softly_kept fired and woke_early never did).
9. Rome Holds. Win the last mission on HARD with the ending ROME HOLDS (the flag ending is rome_holds). The Rome
   mission is not built yet, so nobody can earn it until it is.

### Skirmish against the computer

10. Nine Thrones. A skirmish win, one against one with no allies, against a HARD computer playing the OPTIMAL plan.
    Each pair (your faction against its faction) is remembered; all nine pairs, mirrors included.
11. Two Against One. A skirmish win, you alone on your side, against exactly two computers, both HARD.
12. Not a Stone Lost. A skirmish win against HARD computers only, with no building of yours brought down by the
    enemy (pulling down your own does not count). For the Brood, who have no buildings, a rooted creature killed by
    the enemy counts as a building (the Brood Mother, a Rootmaw, a Mound Turtle, or any creature rooted at the time).
13. Kill the Queen. A skirmish win against HARD computers, one of them the Brood, where you killed a Brood Mother
    before 9:00 on the match clock (the last blow yours).
14. Surrender Accepted. A skirmish win against HARD computers where a HARD computer said gg and left before 10:00.
15. Greed Is Good. A skirmish win against HARD computers where, when your first army unit came out, you had four
    halls up. A hall is a finished Town Hall or Clocktower; for the Brood, the Brood Mother and each rooted Mound
    Turtle. An army unit is anything trained or hatched that is not a worker, a Rootmaw, a Mound Turtle, a horse or a
    gun crewman. A win with no army unit at all does not count.

### Feats inside a match

These count in skirmish, online and world war battles (not campaign missions), and the match must be won.

16. Canister! 40 enemies killed by your Field Cannons firing canister, in one match.
17. The Gun Line. Ten fights in one match where your guns were set before contact. The game counts a fight as the
    Crown computer's own coach does: a fight begins when an armed enemy you can see comes within 260 pixels of one of
    your soldiers (not a gun, not a rider); every gun of yours within 1,000 pixels of that place belongs to it. It
    counts when it had at least one gun, EVERY one of those guns was already unlimbered at that first contact, at
    least one of them fired in the fight's first 10 seconds, and it was a real fight (at least 60 worth of units
    killed and lost). A fight is over after 20 seconds with no contact there.
18. Play Them Home. A win where none of your musicians died in the whole match, and a musician of a FULL band
    (Drummer, Fifer and Piper together) played a solo in the last 60 seconds of the match.
19. The Hydra. 30 enemies killed in one match by your Brass Serpents while they had three heads.
20. Never Run Down. As the Clockwork, a win of at least 10 minutes against HARD computers or people, with no unit of
    yours ever at zero wind (Winders, who wind themselves, don't count).
21. The Old Man of the Forest. As the Brood, a win with a Tyrant Sire of yours alive at the end with 50 or more kills.
22. Nothing Wasted. As the Clockwork, 3,000 cogs paid to you by your Great Winders' sweeps, in one match.
23. Dry Powder. As the Crown, a win of at least 10 minutes against HARD computers or people, with no musket man of
    yours ever out of powder: none trained without shots, none run dry in a fight.

### World War

24. The World Is Ours. A three-side World War won by you alone (one person, the other two sides HARD computers) by
    taking capitals: the war ended with you the last side standing, and YOU took both enemy capitals. Once with each
    faction; the page counts 1, 2, 3 of 3.
25. Not One Capital. The same kind of war (three sides, you alone against two HARD computers) won any way, without
    ever losing one of the regions you started with (to a battle, a retreat or a rising). Wars started before this
    version don't know their starting regions, so only new wars count.

### Online

26. From the Losers' Bracket. An online double-elimination tournament of 8 or more entries, every one a person, that
    YOU won (the champion is your entry on this device) after losing a match on the way (a bye, a walkover or a
    skipped reset does not count as a loss).
27. Three Banners. Online wins where every enemy was a person and nobody dropped out (a dropped player is replaced by
    a computer): five wins with each faction.

### Hidden

28. The Last Stroke. Win the Thirteenth Hour with the mission's stroke trigger fired: when the countdown runs out,
    Hollweg is still at the west gate (the area gate_in), alive.
29. The King's Pipe. Win the mistaken side of every mission where the King says "that is not how it went": 15
    missions today, each listed in Achievements.KINGS with its side (for example the Fürth Line as the Machine, the
    Barricades of Paris as the Assembly, the Siege of Concórdia as the city). Any difficulty; kept across campaigns.

## Claude's choices (for the owner to confirm)

1. The King's Pipe (29): the plan says "finish the campaign with every one of the King's corrections heard: play
   every narrator's mistaken version". The game marks a correction only as a King's line in the losing side's
   ending, so the rule checkable is: win every one of those mistaken sides (15 today). The "finish the campaign"
   part is left out while the finale isn't built; it can be added (Campaign.ending() set) when it is.
2. Rome Holds (9) waits for the Rome mission: the rule reads its ending flag, rome_holds, which the engine already
   has. Until then nobody can earn it.
3. HARD means HARD or BRUTAL everywhere (BRUTAL is harder).
4. No Stone Thrown (7): the valley's people can't be struck in that mission (they are spared), so the rule rests on
   the temper and on the night not boiling over.
5. The Brood's buildings (12, 15): rooted creatures stand for buildings, and the Mother plus rooted Mound Turtles
   stand for halls.
6. Never Run Down (20) and Dry Powder (23) also ask for a win of at least 10 minutes against HARD computers or
   people, or they would be free against an easy computer in a short game.
7. Feats inside a match (16-23) don't count in campaign missions: the missions' sides are scripted.
8. Play Them Home (18): "a full band that never lost a man" is read as no musician of yours dying in the whole
   match, and the last fight as the last 60 seconds.
9. The World Is Ours (24) is one achievement that needs all three factions (the plan allowed one each or one for all
   three; one keeps the list at 29). Hot-seat wars don't count.
10. Any command-line switch turns achievements off (they are how the tools change the rules).
11. Online, the feats inside a match (16-23) and the campaign's achievements count on the HOST's game only: a
    guest's game only shows what the host sends, so its own counts are not whole. A guest's online win still counts
    for Three Banners.
12. Steam names are ACH_ and the id in capitals (below); they must be made the same in Steamworks.

## Steam

In the Steam build (GodotSteam present: the identity code already loads it), an unlock calls
Steam.setAchievement(name) then Steam.storeStats(). At every start, any unlock Steam doesn't have yet (earned
offline, or before the Steam build) is pushed. Without GodotSteam (web, phone, plain desktop) nothing changes.

The names to create in Steamworks (App Admin, Stats & Achievements): ACH_IRON_CROWN, ACH_EVERY_ROAD, ACH_TWO_FIRES,
ACH_NOT_HOW, ACH_NONE_LEFT, ACH_QUAY, ACH_NO_STONE, ACH_SOFTLY, ACH_ROME_HOLDS, ACH_NINE_THRONES, ACH_TWO_V_ONE,
ACH_NO_BUILDING, ACH_QUEEN, ACH_SURRENDER, ACH_GREED, ACH_CANISTER, ACH_GUN_LINE, ACH_BAND, ACH_HYDRA, ACH_WOUND,
ACH_OLD_MAN, ACH_WASTED, ACH_DRY_POWDER, ACH_WORLD_OURS, ACH_NO_CAPITAL, ACH_LOSERS, ACH_BANNERS, ACH_LAST_STROKE
(hidden), ACH_KINGS_PIPE (hidden). Their icons come from the importer (below).

## How to test

- godot --headless --script res://tools/test_achievements.gd prints PASS / FAIL lines, then "DONE  N failure(s)".
  It forces every rule and its near misses, checks that a demo, a replay, the sandbox and a command-line switch count
  nothing, plays a real skirmish to check the hooks (canister kills, the Brood Mother, a building lost), saves and
  loads the file, and opens the page on a computer and on a phone. It uses its own file, never the real one.
- xvfb-run -a -s "-screen 0 1920x1080x24" godot --script res://tools/shot_achievements.gd -- --resolution 1280x720
  makes the pictures in docs/shots/achievements/.
- To see the page by hand: OFFLINE, ACHIEVEMENTS.
- The click sweep (tools/qa/click_sweep.sh --quick) now also walks the ACHIEVEMENTS page. Its run on this branch:
  every part, about 3,000 presses, no ERROR, DEAD, STUCK or OFFSCREEN, no script error; the flags left (long music
  titles cut, a few covered or no-op buttons, the device page's missing BACK) were there before.
- The boot check (godot --headless --path . --quit-after 120) shows no script error.

## The badges

Now: a stand-in badge drawn in code for each one (a gold beaded rim round a painted disc in the achievement's colour:
purple for the Crown, red for the Clockwork, green for the Brood, gold for skirmish, blue for the World War,
sea-green for online, dark for the hidden ones; a short mark struck in the middle). Locked badges are shown in black
and white, darker.

To use the owner's pictures: save each one as art/achievements/<id>.png (the id is in brackets after each prompt
below), then run python3 tools/import_achievements.py, then open the project once in Godot. The importer cuts the
picture to a circle into assets/achievements/<id>.png (the game uses it in place of the stand-in, black and white
when locked) and writes Steam's 64 x 64 icons, coloured and black and white, into art/achievements/steam/.

### The ChatGPT prompts

Every prompt is standalone. The same style is written into each so they match. At most three reference images,
named from the repository; attach them with the prompt.

1. The Iron Crown (iron_crown). References: art/ui/faction_crown_512.png, campaign/portraits/king.png. Prompt: A
   small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
   black background, square picture. A heavy gold beaded rim. In the middle, struck in low relief and painted in
   oils: a royal crown forged of dark iron, riveted, with a thin purple velvet cap, resting on a closed book with an
   iron clasp. Visible brushwork, warm candle light from the top left. No text, no letters, no modern things.
2. Every Road Taken (every_road). References: assets/menu/battle.jpg, campaign/stills/p01_01.jpg. Prompt: A small
   round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
   background, square picture. A heavy gold beaded rim. In the middle, in low relief and painted in oils: a fan of
   small framed paintings hung on a wall, overlapping, each a tiny different scene, a road winding between them.
   Warm candle light from the top left, visible brushwork. No text, no letters.
3. Between Two Fires, Twice (two_fires). References: campaign/stills/d10_01.jpg, campaign/stills/d11_01.jpg. Prompt:
   A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
   black background, square picture. A heavy gold beaded rim. In the middle, painted in oils in low relief: a lone
   colonial musketeer in a purple coat standing between two fires, on the left a green jungle fire with reptile
   shapes in the smoke, on the right a red fire with brass gears in the smoke; two small marks of victory at his
   feet. Visible brushwork. No text, no letters.
4. That Is Not How It Went (not_how). References: campaign/portraits/king.png, campaign/portraits/machine.png,
   campaign/portraits/creatures.png. Prompt: A small round oil-painted medal badge in the style of a 17th to 18th
   century commemorative medal, on a plain near black background, square picture. A heavy gold beaded rim. In the
   middle, painted in oils: an old king's hand holding a smoking pipe, pointing at an open chronicle whose page is
   crossed out with a single line of red ink; behind the page, half hidden, a brass gear and a green reptile eye.
   Visible brushwork, candle light. No text, no letters.
5. Not One Left Behind (none_left). References: campaign/stills/c01_01.jpg, campaign/portraits/jakob.png. Prompt: A
   small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
   black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a snowy medieval
   German town gate at night, a line of townsfolk with lanterns walking out of it, a young apprentice in front
   clutching a roll of drawings to his chest; a red clock face glows over the town behind them. No text, no letters.
6. Thirty Seconds at the Quay (quay). References: campaign/stills/a06_01.jpg, campaign/portraits/varenne.png. Prompt:
   A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
   black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a stone river quay in
   old Paris at dusk, a small rowing boat pulling away empty, a man in green and black held by two soldiers in purple
   coats at the steps; the towers of a great cathedral standing unharmed behind. No text, no letters.
7. No Stone Thrown (no_stone). References: campaign/stills/d04_01.jpg, campaign/portraits/anselmo.png. Prompt: A
   small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
   black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a brass clockwork
   gate of a mining town in the highlands at night, a crowd of villagers with torches below it, and a single stone
   lying unthrown on the ground in the light between them. Calm night, visible brushwork. No text, no letters.
8. Walk Softly (softly). References: campaign/stills/a05_01.jpg, assets/units/brood_egg/idle_s.png. Prompt: A small round
   oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
   background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a jungle hollow at night
   lit by a lantern, a clutch of large green speckled reptile eggs being lifted in a cloth by careful hands, a huge
   sleeping reptile's closed eye at the edge of the light. No text, no letters.
9. Rome Holds (rome_holds). References: art/ui/faction_crown_512.png, assets/menu/battle.jpg. Prompt: A small round
   oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
   background, square picture. A heavy gold beaded rim. In the middle, painted in oils: the dome of Saint Peter's in
   Rome at dawn, a purple royal banner with a crown flying from the walls, smoke clearing below. Visible brushwork,
   golden light. No text, no letters.
10. Nine Thrones (nine_thrones). References: art/ui/faction_crown_512.png, art/ui/faction_clockwork_512.png,
    art/ui/faction_brood_512.png. Prompt: A small round oil-painted medal badge in the style of a 17th to 18th
    century commemorative medal, on a plain near black background, square picture. A heavy gold beaded rim. In the
    middle, painted in oils: nine small thrones set in a circle, three draped in purple with a crown, three of red
    lacquered brass with gears, three of green scaled stone with reptile spines. Visible brushwork. No text.
11. Two Against One (two_v_one). References: art/ui/faction_crown_512.png. Prompt: A small round oil-painted medal
    badge in the style of a 17th to 18th century commemorative medal, on a plain near black background, square
    picture. A heavy gold beaded rim. In the middle, painted in oils: one standard bearer holding his banner on a
    hill, two great dark armies pressing in from both sides below him. No text, no letters.
12. Not a Stone Lost (no_building). References: assets/menu/battle.jpg. Prompt: A small round oil-painted medal
    badge in the style of a 17th to 18th century commemorative medal, on a plain near black background, square
    picture. A heavy gold beaded rim. In the middle, painted in oils: a whole small fortified town hall with its
    walls perfectly intact, arrows and cannonballs lying spent on the ground around it. No text, no letters.
13. Kill the Queen (queen). References: assets/units/brood_mother/idle_e.png, art/ui/faction_brood_512.png. Prompt: A small
    round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a great green reptile
    mother fallen in her swamp, a sabre standing upright in the mud before her, a pocket watch beside it showing
    nine o'clock. No text, no letters.
14. Surrender Accepted (surrender). References: art/ui/faction_crown_512.png. Prompt: A small round oil-painted
    medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black background,
    square picture. A heavy gold beaded rim. In the middle, painted in oils: a white flag lowered over a broken
    enemy standard, a gloved hand reaching out to take it. No text, no letters.
15. Greed Is Good (greed). References: art/ui/faction_crown_512.png. Prompt: A small round oil-painted medal badge
    in the style of a 17th to 18th century commemorative medal, on a plain near black background, square picture.
    A heavy gold beaded rim. In the middle, painted in oils: four small colonial town halls on a green plain, a
    heap of gold coins in the middle, and not one soldier in sight. No text, no letters.
16. Canister! (canister). References: assets/units/cannon/idle_e.png, assets/menu/battle.jpg. Prompt: A small round
    oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a bronze field cannon
    firing canister, a wide cone of shot and white smoke bursting from its mouth. No text, no letters.
17. The Gun Line (gun_line). References: assets/units/cannon/idle_e.png, assets/units/mortar/idle_e.png. Prompt: A small round
    oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a row of unlimbered field
    guns set wheel to wheel behind a line of purple-coated musketeers, ready before the enemy arrives. No text.
18. Play Them Home (band). References: assets/units/band/idle_se.png, assets/units/band_fifer/idle_se.png, assets/units/band_piper/idle_se.png. Prompt:
    A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain
    near black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a drummer, a
    fifer and a piper in purple coats marching together, playing, a road home behind them at sunset. No text.
19. The Hydra (hydra). References: assets/units/brass_serpent/big_h.png, art/ui/faction_clockwork_512.png. Prompt: A small
    round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a three-headed serpent made
    of linked brass gears and red enamel, its three heads rearing up to strike. No text, no letters.
20. Never Run Down (wound). References: assets/units/clock_soldier/guard_walk_e.png, art/ui/faction_clockwork_512.png. Prompt: A
    small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
    black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a large brass
    wind-up key turning in the back of a red clockwork soldier, its spring drawn tight and shining. No text.
21. The Old Man of the Forest (old_man). References: assets/units/brood_mother/idle_e.png, art/ui/faction_brood_512.png.
    Prompt: A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a
    plain near black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: an old,
    scarred green tyrannosaur-like beast standing in a dark jungle, battle-worn but alive, roaring. No text.
22. Nothing Wasted (wasted). References: assets/units/great_winder/idle_e.png, art/ui/faction_clockwork_512.png. Prompt: A
    small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
    black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a great brass
    clockwork machine with brushes sweeping a pile of broken gears and wrecked clockwork parts into its hopper. No
    text, no letters.
23. Dry Powder (dry_powder). References: assets/units/powder_wagon/idle_e.png, art/ui/faction_crown_512.png. Prompt: A small
    round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a full powder horn and a
    small barrel of black powder, kept dry under a purple cloak in the rain. No text, no letters.
24. The World Is Ours (world_ours). References: campaign/warmap_art/painted_world.jpg, art/ui/faction_crown_512.png.
    Prompt: A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a
    plain near black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: an old
    globe in the style of an 18th century map, three banners (purple with a crown, red with a gear, green with a
    reptile eye) planted on it, two of them fallen. No text, no letters.
25. Not One Capital (no_capital). References: campaign/warmap_art/painted_world.jpg. Prompt: A small round
    oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black
    background, square picture. A heavy gold beaded rim. In the middle, painted in oils: a fortified city on a hill
    seen on an old parchment map, its walls whole, wax seals all unbroken around it. No text, no letters.
26. From the Losers' Bracket (losers). References: art/ui/game_icon_512.png. Prompt: A small round oil-painted
    medal badge in the style of a 17th to 18th century commemorative medal, on a plain near black background, square
    picture. A heavy gold beaded rim. In the middle, painted in oils: a tired knight climbing a long stone stair from
    a dark lower floor up to a golden trophy cup at the top. No text, no letters.
27. Three Banners (banners). References: art/ui/faction_crown_512.png, art/ui/faction_clockwork_512.png,
    art/ui/faction_brood_512.png. Prompt: A small round oil-painted medal badge in the style of a 17th to 18th
    century commemorative medal, on a plain near black background, square picture. A heavy gold beaded rim. In the
    middle, painted in oils: three banners crossed together, purple with a crown, red with a gear, green with a
    reptile eye, each with five small stars on its staff. No text, no letters.
28. The Last Stroke (last_stroke). References: campaign/stills/c01_01.jpg, campaign/portraits/hollweg.png. Prompt:
    A small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
    black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: an old clockmaker
    standing in a snowy city gate at night holding a lantern, a great clock face above him with both hands at the
    thirteenth mark. No text, no letters.
29. The King's Pipe (kings_pipe). References: campaign/portraits/king.png, campaign/stills/p01_01.jpg. Prompt: A
    small round oil-painted medal badge in the style of a 17th to 18th century commemorative medal, on a plain near
    black background, square picture. A heavy gold beaded rim. In the middle, painted in oils: an old king's long
    clay pipe resting on a closed chronicle, a thin curl of smoke rising, a small crown beside it. Candle light,
    visible brushwork. No text, no letters.
