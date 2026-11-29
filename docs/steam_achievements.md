# Steam achievements, a plan (owner 2026-11-29)

The owner: "a list of interesting and hard to get Steam achievements. Not freebies, each reward is hard to get and
interesting." Nothing built yet: this is the list to choose from.

The rules for every one:
- No freebies: nothing for finishing the tutorial, a first win, or playing an hour.
- Each asks for skill, a choice or a deep knowledge of the game, never a grind of hours.
- Each can be checked by the game itself (a stat it already counts or can count), so none needs a human judge.
- Aim: each one earned by under 5% of players, a few by under 1%.
- The same list shows inside the game for the web and phone builds (no Steam there), kept in a file of its own.

## The campaign

1. **The Iron Crown.** Finish every mission of the campaign on HARD in IRONMAN.
2. **Every Road Taken.** See all the campaign's pictures. They hang on different choices, versions and sides, so
   it takes playing the branches both ways. (The MAIN MENU PICTURE page already counts them.)
3. **Between Two Fires, Twice.** Win the Siege of Concórdia and the Jungle Front in both their FRESH and GROWN
   versions, so the crossing has to be played both ways.
4. **That Is Not How It Went.** Win a mirror mission the King says never happened (the Fürth Line as the Machine, the
   Specimens as the creatures), on HARD.
5. **Not One Left Behind.** In the Thirteenth Hour, bring every townsman out of Nuremberg and Jakob's drawings with
   them, on HARD. The city still falls; the people don't.
6. **Thirty Seconds at the Quay.** In Paris, take Varenne before he reaches the boat, without burning Notre-Dame, on
   HARD.
7. **No Stone Thrown.** In the City of Gears, hold the night without striking a single townsman and with the
   valley's temper never past half.
8. **Walk Softly.** In the Specimens, cage every young creature and take the eggs without waking the nest once.
9. **Rome Holds.** Win the last mission by HOLDING ROME on HARD.

## Skirmish against the computer

10. **Nine Thrones.** Beat the HARD OPTIMAL computer with every faction against every faction: all nine matchups.
11. **Two Against One.** Win a 1 v 2 against two HARD computers.
12. **Not a Stone Lost.** Beat the HARD computer without losing a single building.
13. **Kill the Queen.** Beat a HARD Brood computer by killing its Brood Mother before 9:00.
14. **Surrender Accepted.** Make a HARD computer say gg and leave before 10:00.
15. **Greed Is Good.** Beat the HARD computer with four halls up before your first army unit is trained.

## Feats inside a match (any opponent, the match must be won)

16. **Canister!** Kill 40 enemies with canister shot in one match.
17. **The Gun Line.** Set your guns before contact in ten separate fights in one match.
18. **Play Them Home.** Win with a full band (Drummer, Fifer, Piper) that never lost a man, playing a solo in the
    last fight.
19. **The Hydra.** Link a three-headed Brass Serpent and kill 30 enemies with it in one match.
20. **Never Run Down.** Win as the Clockwork without a single unit running out of wind.
21. **The Old Man of the Forest.** As the Brood, have your Tyrant Sire kill 50 enemies in one match and live.
22. **Nothing Wasted.** As the Clockwork, sweep 3,000 cogs of wrecks with Great Winders in one match.
23. **Dry Powder.** As the Crown, win without a single musket man ever standing empty of powder.

## World War

24. **The World Is Ours.** Win a three-side World War on HARD by taking both enemy capitals, once with each
    faction (one achievement each, or one for all three).
25. **Not One Capital.** Win a three-side World War on HARD without ever losing a region you started with.

## Online

26. **From the Losers' Bracket.** Win a double-elimination tournament of 8 or more human players after losing a
    match on the way.
27. **Three Banners.** Win online against human players with all three factions, five wins each.

## Hidden (secret until earned)

28. **The Thirteenth Hour.** Stop the Perpetual before it strikes in the prologue (it cannot be done; the
    achievement is for holding it to the very last second of the countdown).
29. **The King's Pipe.** Finish the campaign with every one of the King's corrections heard: play every narrator's
    mistaken version.

## Building it (when the owner says)

A small job: a stats file (user://achievements.json) the game fills as it plays, an ACHIEVEMENTS page in the menu,
and GodotSteam's achievement calls in the Steam build only (the identity code already loads GodotSteam there).
Each achievement's icon would be a small oil-painted badge from ChatGPT (one prompt each, the owner's style), with a
black-and-white locked version made in code.
