# More languages (job more-languages, 0.38.350)

The owner (2026-12-04 00:00): "Make more flags for more translations, at least Chinese. But other most popular
languages." And (00:05): "For the languages translations a box drop down selection menu in top right you select the flag".

What this job did:

1. **One list of languages**: `scripts/lang/languages.gd` (`Languages.LIST`). Loc, Settings (an unknown saved code
   falls back to English), the language picker and the build tools all read it.
2. **The language picker** (`scripts/ui/lang_picker.gd`, `LangPicker`): one box in the main menu's top-right corner
   (and in Settings > GAMEPLAY > LANGUAGE and on the first-run device page) showing the chosen language's flag, its
   own name and ▾. Tapping it opens the list of every language. Each row has the flag and the language's own name,
   and the chosen one is ticked. Picking a row switches at once. Esc, the gamepad's back button, or a click or tap
   outside closes it. With a keyboard or gamepad, the box takes focus and the open list starts on the chosen row; up
   and down move, accept picks. On a phone the rows are taller.
3. **Simplified Chinese (`zh`), complete**: all 11,542 texts (menus, HUD, Defs, help, editor, tutorial, campaign,
   war map) and all 805 versions of the patch notes.
4. **A CJK font fallback** (Noto Sans SC, cut down to the characters used) behind every game font.
5. Pictures in `docs/shots/more_languages/` (`zh_<pc|mobile>_*.jpg`: menu, picker open, Settings, patch notes, a match
   with a unit card and a tooltip, a campaign still, a mission's dialogue; 1600x900 and a phone held sideways,
   1560x720). Made with `tools/shot_more_languages.gd` (PNG; converted to JPEG for the repo) and
   `tools/shot_lang_picker.gd` (the picker alone).

## How to add a language now

1. One line in `scripts/lang/languages.gd`, between the `LANGUAGES-BEGIN` / `-END` markers (valid JSON, the Python
   tools read it):
   `{"code": "fr", "name": "Français", "flag": "fr", "locale": "fr_FR"}`. Add `"plural_s": false` for a language with
   no plural endings (ja, ko like zh): an English "s" the code fills into a `%s` ("%d problem%s") is then dropped.
2. Its translations in **its own folder** `tools/i18n/<code>/`, so jobs for different languages never touch the same
   file. Mirror the base files' names and folders (`tools/i18n/fr/03_defs.txt`, `tools/i18n/fr/campaign/d01_minas.txt`,
   ...); any `*.txt` there is read (except `README*`, `glossary*` and `patch.txt`). Blocks:

       > English text, exactly the key of the base file (\n for a line break)
       fr Texte en français

   An unknown key is an error; a missing one is counted and shows in English. Placeholders (`%s %d %.1f`) must be the
   same and **in the same order** (the game fills them left to right).
3. Patch notes: `tools/i18n/<code>/patch.txt`, one line per item, `<version>#<item> ;; text` (items counted from 0 in
   the order of `scripts/patch_notes.gd`).
4. Build: `python3 tools/i18n_build.py` and `python3 tools/i18n_patch_build.py` (they write
   `scripts/lang/lang_<code>.gd` / `patch_<code>.gd`), then `godot --headless --import` once for the new files.
5. A flag: the painted `assets/ui/flags/<flag>.png` when it exists, else the code-drawn one in `scripts/ui/flags.gd`
   (en, pt, es, zh drawn; any other code shows a grey plate with its letters until a picture is added).
6. Chinese, Japanese, Korean: `python3 tools/make_cjk_font.py` (below). `tools/i18n_build.py` warns when the font
   misses a character of the translations.
7. Check: `godot --headless --script res://tools/test_i18n.gd` (it reports each new language's coverage and checks
   its placeholders) and the pictures: `xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3
   --resolution 1600x900 --script res://tools/shot_more_languages.gd -- <outdir> pc <code>` (and `1560x720 ... mobile`).

pt and es stay inside the base files as before (`pt ...` / `es ...` lines; the build is strict for them).

How it was done for zh: the 9,834 unique texts were cut into 35 numbered chunks of about 30,000 English characters
and translated in parallel against one glossary, each chunk checked by machine (every block, placeholders in order,
line breaks), then merged into `tools/i18n/zh/`.

## The glossary

`tools/i18n/glossary_zh.txt`: every faction, unit, building, research, resource, command, mode, character and place
with its fixed Chinese name, and the writing rules (full-width punctuation, placeholders in order, short buttons,
"Triumviwar" kept in Latin letters). The main choices:

| | | | |
|---|---|---|---|
| The Crown | 王冠 | Musketeer | 火枪手 |
| The Clockwork | 发条 | Field Cannon | 野战炮 |
| The Brood | 巢群 | Town Hall | 市政厅 |
| gold / powder / saltpetre | 金币 / 火药 / 硝石 | Clock Soldier | 发条兵 |
| cogs / brass / Tension | 齿轮 / 黄铜 / 张力 | Winder | 上弦工 |
| supply | 补给 | Clocktower / Mainspring | 钟楼 / 主发条 |
| food / spoils / swamp | 食物 / 腐肉 / 沼泽 | Brood Mother / Queen | 巢母 / 巢后 |
| Raptors / Spitters | 迅猛兽 / 喷吐兽 | Rootmaw | 根颚兽 |
| Sire / Challenger | 父兽 / 挑战兽 | Tyrant Sire | 暴君父兽 |
| the King | 国王（君士坦丁四世） | Father Tomasz | 托马什神父 |
| Meister Hollweg | 霍尔韦格大师 | Lindqvist / Valadares | 林德奎斯特 / 瓦拉达雷斯 |

Terms the translators added that are not in the glossary (old or rare texts): idler cog 惰轮, Feeding Pit 进食坑,
biomass 生物质, Boiler 锅炉, SANDBOX 沙盒, the gear ghost's LINKS / NO LINK / CLASH 联动 / 未联动 / 冲突.

## The font

The game's fonts (Cinzel, Alegreya Sans) have no Chinese glyphs. `UiStyle._with_cjk` (scripts/ui/style.gd) adds
`assets/fonts/CJKFallback-Regular.otf` (behind the body and title fonts) and `CJKFallback-Bold.otf` (behind the bold
font) after the symbols fallback, so every Label, Button, tooltip and every `draw_string` with the theme fonts
(HUD, cards, war map, campaign dialogue) shows Chinese. They are **Noto Sans CJK SC** (SIL Open Font License 1.1,
`assets/fonts/OFL.txt`, credited in `assets/fonts/README.txt`), subset by `tools/make_cjk_font.py` to the characters
the CJK translations really use (2,571 for zh) plus CJK punctuation and full-width forms: about 920 KB each, 1.8 MB
together. They live in `assets/`, so on the web they are in the art pack (docs/web_load.md), downloaded once and kept
by the browser; a code-only update does not download them again. **Rerun the script after the translations change**
(the build warns). The source is the system's `fonts-noto-cjk` (`NOTO_CJK_DIR=<dir>` to point elsewhere).

## Other changes on the way

- The main menu's PLAY had the same key as the music player's / replay's PLAY ("TOCAR", "REPRODUCIR", "播放"): the
  menu's button now uses the key "PLAY THE GAME" in the other languages (JOGAR, JUGAR, 开始游戏).
- `tools/i18n/91_menu_scheme.txt` held "COPY LOG" twice with two Portuguese texts, so the build had stopped on main; the
  pt text is now one ("COPIAR REGISTRO").
- `Loc._fill` drops an English plural ending ("s"/"es") filled into a `%s` for languages marked `"plural_s": false`.
- The playtest tools that clicked a flag button now open the picker and click the row `Lang_<code>`.

## Claude's choices (for the owner to confirm)

1. **巢群 for the Brood** (literally "nest swarm"); 虫群 was avoided on purpose (it is StarCraft's Zerg in Chinese).
2. **王冠 / 发条** for the Crown and the Clockwork: short, literal, readable on small buttons.
3. **迅猛兽 for Raptors** (not 迅猛龙, "velociraptor"): the Brood is engineered, not real dinosaurs; likewise 父兽 for
   Sire and 挑战兽 for Challenger.
4. **Simplified Chinese only** (mainland), named 简体中文 in the list. Traditional Chinese (zh_TW) would be a separate
   entry later.
5. **Noto Sans SC as the fallback** for all three fonts (a sans-serif behind the serif Cinzel titles). A serif CJK font
   (Noto Serif SC) would match the titles better but adds another ~1 MB; say if wanted.
6. **The picker shows the language's own name** next to the flag, not only the flag: a flag is a country, not a
   language (Spanish, Portuguese and Chinese are spoken in many).
7. **Patch notes are translated fully**, older versions included (804 versions).
8. The translation was made by AI and has **not been read by a native speaker**: expect wording fixes, especially in
   the campaign's dialogue (whose English is a placeholder anyway).
9. Voices stay English (owner, 2026-11-29: text only).

## Next

fr, de, ru, ja, ko, it come from other jobs: each adds its folder, one line in `languages.gd` and, if missing, its
flag picture. ja and ko: rerun `tools/make_cjk_font.py` (it already collects their characters) and set
`"plural_s": false`; Japanese and Korean need other faces than SC for some glyph shapes (a JP / KR Noto subset, a small
change in the script).

## French (job lang-fr, 0.38.352)

French (`fr`, « Français », flag `fr`, locale `fr_FR`) is complete: all 11,542 texts (8,523 unique keys, cut into 23
chunks of ~25,000 English characters, the Spanish text beside each as a hint) and all 807 versions of the patch notes
(1,316 items, 19 chunks), translated in parallel against one glossary, each chunk checked by machine (every block,
placeholders in order, `\n` count, no dashes) and merged into `tools/i18n/fr/` (one file per base file, same names).
No new font is needed (Cinzel and Alegreya Sans have every French letter, Œ œ « » and the non-breaking space).

The glossary, `tools/i18n/glossary_fr.txt`, has every name and the writing rules: the player is addressed with
« vous »; no dashes in sentences; a non-breaking space before : ; ! ? and inside « »; CAPITALS stay capitals with
accents; buttons kept short. The main choices:

| | | | |
|---|---|---|---|
| The Crown | la Couronne | Musketeer | Mousquetaire |
| The Clockwork | l'Horlogerie | Field Cannon | Canon de campagne |
| The Brood | la Couvée | Town Hall | Hôtel de ville |
| gold / powder / saltpetre | or / poudre / salpêtre | Labourer | Ouvrier |
| cogs / brass / Tension | rouages / laiton / Tension | Clock Soldier | Soldat-horloge |
| supply | ravitaillement | Winder / Great Winder | Remonteur / Grand Remonteur |
| food / spoils / swamp | nourriture / dépouilles / marais | Clocktower / Mainspring | Beffroi / Grand Ressort |
| Brood Mother / Queen | Mère de la Couvée / la Reine | Netter / Springer | Rétiaire / Sauteur |
| Raptors / Spitters | Raptors / Cracheurs | Rootmaw | Gueule-racine |
| Sire / Challenger | Géniteur / Prétendant | Hatchlings | Vouivreaux |
| the King | le Roi (Constantin IV) | Father Tomasz | le père Tomasz |
| Meister Hollweg | Maître Hollweg | RANKED / UNRANKED | CLASSÉ / AMICAL |

Terms the translators coined (not in the glossary): swarm = essaim, forward Mother = Mère avancée, stock (Lindqvist's
breeding animals) = cheptel, pen = enclos, magazine = poudrière, pioneers = sapeurs, AI STORY = RÉCIT DE L'IA, GEAR VIEW =
VUE DES ENGRENAGES, SCATTER COGS = SEMER DES ROUAGES, FIGHT IT = LIVRER BATAILLE, CALL IT OFF = RENONCER, AUTO REFIT =
RÉÉQUIP. AUTO, MORPH TO OWL = EN HIBOU, bracket = tableau, seeding = têtes de série, "horse%s" with a plural `%s` =
"monture%s" (« cheval » cannot take a plural s). After the merge a few spellings that differed between chunks were made one
(RÉCIT DE L'IA, SEMER DES ROUAGES, ARMÉE ET STRUCTURES, CESSEZ LE FEU, EN HIBOU, Tertre de ponte, GRAND RESSORT REQUIS).

### Claude's choices (for the owner to confirm)

1. **L'Horlogerie** for the Clockwork (the clockmaker's trade; « les Rouages » or « les Automates » were the other
   candidates), **la Couvée** for the Brood (a brood, a clutch), **rouages** for cogs (the money).
2. **Beffroi** for the Clocktower (short on buttons; a belfry with a clock), **Grand Ressort** for the Mainspring.
3. **Rétiaire** for the Netter (the Roman net fighter) and **Prétendant** for the Challenger (it challenges the Sire);
   **Géniteur** for the Sire; **Vouivreaux** for the Hatchlings (young wyverns, from « vouivre »).
4. **Ouvrier** for the Labourer; « travailleur » for the generic worker.
5. **AMICAL** for UNRANKED (what French players call unranked games), **OPTIONS** for SETTINGS.
6. Names of people and places kept as in English unless French has a usual form (Lisbonne, Manille, le Tibre,
   le roi Constantin IV, frère Anselme).
7. Music titles stay in English.
8. Made by AI, **not read by a native speaker**: expect wording fixes, above all in the campaign (whose English is a
   placeholder anyway).

Checked: `tools/test_i18n.gd` PASS (fr 11,542 of 11,542, patch notes 807 of 807, placeholders clean); test_card_text,
test_menu_grid, test_egg_tooltips pass; test_settings_tabs (achievements) and test_qa_settings_persist fail the same
way without French. Pictures `docs/shots/more_languages/fr_<pc|mobile>_*.jpg`: nothing runs off a button, card or the
HUD at 1600x900 or on a phone held sideways (the long Settings labels and « + TRAVAILLEUR » fit).
