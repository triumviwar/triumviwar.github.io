# Campaign slots (job campaign-slots, 2026-12-12)

The owner: "you can't turn the Ironman off when you select it on, maybe we need a saving system for the campaign so we can
have multiple campaigns up".

## What was built

- **Six campaign slots** (`Campaign.SLOTS`). Each slot is a folder `user://campaigns/<n>/` holding its own
  `campaign.json` (what was reached and won, every mission's flags and choices, the difficulty, IRONMAN, the hub's
  flags) and `missions/` (each mission's "where you left it", SAVE and CHECKPOINT files). Nothing is shared between slots.
- **The slot in use**: `Campaign.slot`, remembered in `user://campaigns/current.txt`. `Campaign.PROGRESS` is now a static
  var that always names the slot in use's file, so every existing test and tool that reads or writes `Campaign.PROGRESS`
  works unchanged. `MissionSave.dir()` (was the const `DIR`) is `Campaign.missions_dir()`.
- **API** (scripts/campaign/campaign.gd, "campaign slots" section): `use_slot(n)`, `slot_used(n)`,
  `new_campaign(n, iron, diff)`, `delete_slot(n)`, `slot_summary(n)` ({used, won, last, line, ironman, difficulty,
  played}), `migrate_legacy()`, `slot_dir / slot_file / missions_dir`.
- **The CAMPAIGNS page** (`CampaignMenu.slots`, `Main.show_campaign_slots`): main menu PLAY > CAMPAIGN > PLAY ALONE and
  HOST WITH A FRIEND, and MULTIPLAYER's CAMPAIGN WITH A FRIEND, open on it. A card per slot (two columns on a computer,
  one on a phone, the list scrolls): CAMPAIGN n, a red lock + IRONMAN tag, "(last played)" on the slot in use;
  "Missions won: n · Last: <mission>", "<storyline> · <difficulty> · Played <date>"; CONTINUE (primary) and DELETE
  (the new `UiStyle.danger`: dark fill, red rim, red words; asked first through `Main.ask`). An empty slot has NEW
  CAMPAIGN, which unfolds in the card: the IRONMAN explanation and NORMAL / IRONMAN / CANCEL. BACK goes to the main menu.
- **The hub**: IRONMAN is a line, never a button: "IRONMAN: ON 🔒" (gold) or "IRONMAN: OFF" (grey), with "Chosen when
  this campaign began; it can't be changed. To play the other way, start another campaign." and a CAMPAIGNS button. The
  hub's BACK goes to the CAMPAIGNS page now (the page's BACK to the main menu).
- **Migration**: the first time the new version runs (`Campaign` class first used), `user://campaign.json` is copied to
  slot 1 and `user://missions/*.json` to slot 1's missions folder; `user://campaigns/migrated.txt` marks it done. An IRONMAN
  campaign stays IRONMAN (the file is copied as it is). The old files are left where they were.
- **Online co-op / versus**: the host's room is made from the slot in use (the host picked it on the CAMPAIGNS page
  before choosing the mission); the room code and NetLobby are unchanged. The guest's result is recorded, as before, in
  the guest's own slot in use.
- Texts in en/pt/es (tools/i18n/99_campaign_slots.txt), patch note 0.38.999#11.
- Test tools/test_campaign_slots.gd (36 checks: create, switch, summary, the hub's lock, the page, delete, migration).

## Claude's choices

1. **IRONMAN is chosen only when a campaign begins.** The hub no longer has the "IRONMAN: OFF" button that turned it on
   midway: a slot's IRONMAN never changes, either way (the owner's point of IRONMAN: it can't be undone; turning it on
   halfway through a campaign that loaded saves meant little). `Campaign.set_ironman()` stays for the tests and tools.
2. **Six slots**, fixed names "CAMPAIGN 1..6" (no typed names: a phone keyboard for one word was not worth it; the summary
   tells them apart).
3. **The old files are copied, not moved**: nothing can be lost if a copy fails, and an older version of the game still
   finds its campaign. They take a few hundred KB.
4. **The page opens from the main menu buttons, not from `Main.show_campaign()`**, which still opens the slot in use's
   hub directly (tests, tools, and the way back from a mission use it).
5. **NEW CAMPAIGN asks inside its own card** (NORMAL / IRONMAN / CANCEL) rather than a yes/no box, so neither choice is
   the "no" button.
6. **DELETE of the slot in use** leaves it the slot in use (empty); CONTINUE on another slot switches. A new campaign
   starts on NORMAL difficulty (chosen on the hub as before).
7. **"Last played" date** = the newest change of the slot's progress file or any of its mission saves, in the player's
   own time zone.
8. The crash page's "your mission was saved" line looks only at the slot in use.
