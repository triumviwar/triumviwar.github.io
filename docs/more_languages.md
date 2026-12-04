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

## Japanese (job lang-ja, 0.38.352)

**Japanese (`ja`, 日本語, locale `ja_JP`, no plural endings), complete**: all 8,523 unique texts (11,542 entries with
the upper-case twins: menus, HUD, Defs, help, editor, tutorial, campaign, war map) in `tools/i18n/ja/` and all 807
versions of the patch notes in `tools/i18n/ja/patch.txt`. Made like zh: the texts cut into 23 chunks and the patch
notes into 19 (about 25,000 English characters each), translated in parallel against one glossary
(`tools/i18n/glossary_ja.txt`), each chunk checked by machine (every text, placeholders in order, line breaks), merged.

Writing rules (in the glossary): buttons and labels short noun phrases; tooltips, help, tutorial and patch notes in
です・ます; the story in the speaker's voice (the King and the priests formal); full-width punctuation 、。「」, the
katakana middle dot in foreign names. The main names:

| | | | |
|---|---|---|---|
| The Crown | 王冠 | Musketeer | マスケット兵 |
| The Clockwork | 時計仕掛け | Field Cannon | 野戦砲 |
| The Brood | 巣群 | Town Hall | 市庁舎 |
| gold / powder / saltpetre | 金 / 火薬 / 硝石 | Clock Soldier | 時計兵 |
| cogs / brass / Tension | 歯車 / 真鍮 / 張力 | Winder | ねじ巻き |
| supply | 補給 | Clocktower / Mainspring | 時計塔 / 主ゼンマイ |
| food / spoils / swamp | 食料 / 屍肉 / 沼地 | Brood Mother / Queen | 巣母 / 女王 |
| Raptors / Spitters | ラプター / スピッター | Rootmaw | 根顎獣 |
| Sire / Challenger | 父獣 / 挑戦獣 | Prepared Charges | 早合 |
| the King | 国王（コンスタンティヌス4世） | Father Tomasz | トマシュ神父 |
| Meister Hollweg | ホルヴェーク親方 | Lindqvist / Valadares | リンドクヴィスト / ヴァラダレス |

**The font: Japanese glyph forms.** Many kanji are drawn differently in Japan and China (直 骨 角 今 ...); the SC font
would show them in the Chinese form. `tools/make_cjk_font.py` now also writes, for each language in its
`LOCAL_FACES` table (`ja` -> Noto Sans CJK JP), `assets/fonts/CJKFallback-ja-Regular.otf` / `-Bold.otf`: only the
characters of the Japanese translation whose glyph in the JP face differs from the SC face (about 980 kanji; kana are the same;
216 KB each). `UiStyle.set_cjk_lang` (called by `Loc.set_lang`) puts that file in front of the SC fallback while
Japanese is on and takes it out for every other language; all other characters fall through to the SC file, which has
the same glyph. The SC file grew to about 1.3 MB each (the kanji Japanese uses that Chinese did not). The Korean job
adds its line `"ko": "Noto Sans CJK KR"` to the same table; nothing else changes. Web: all four files are in `assets/`
(the art pack, cached by the browser; docs/web_load.md).

Pictures: `docs/shots/more_languages/ja_<pc|mobile>_*.jpg`.

Claude's choices for Japanese (for the owner to confirm):

1. **巣群 for the Brood** (kanji, read as "the nest swarm"), not a katakana "ブルード"; **時計仕掛け for the Clockwork**
   (the plain word for clockwork), **王冠 for the Crown**.
2. **Katakana for the creatures that have a natural loanword** (ラプター, スピッター, ブルート), kanji coinings for the
   rest (根顎獣, 父獣, 挑戦獣, 巣母), so a Sire's line reads as one family (暴君父獣 / 毒父獣 / 嵐父獣).
3. **早合 for Prepared Charges**: the real Japanese word for the period's paper cartridges.
4. **Difficulty 易しい / 普通 / 難しい**, the HOLD command 固守, the natural expansion 第2拠点.
5. Linnea is それ / その個体, never 彼女 (the owner: the Brood is an animal).
6. Patch notes translated fully, older versions included. The translation was made by AI and has **not been read by
   a native speaker**.

## Next

fr, de, ru, ja, ko, it come from other jobs: each adds its folder, one line in `languages.gd` and, if missing, its
flag picture. ja and ko: rerun `tools/make_cjk_font.py` (it already collects their characters) and set
`"plural_s": false`; Japanese and Korean need other faces than SC for some glyph shapes (a JP / KR Noto subset, a small
change in the script).

## Korean (job lang-ko, 0.38.352)

- **Korean (`ko`, 한국어, locale `ko_KR`, `"plural_s": false`), complete**: all 11,542 texts (`tools/i18n/ko/`, the same
  files and folders as the base) and all 807 versions of the patch notes (`tools/i18n/ko/patch.txt`). The 8,523 unique
  keys and 1,315 patch items were cut into 62 chunks, translated in parallel against one glossary,
  `tools/i18n/glossary_ko.txt` (its last section holds the terms the translators added on the way), each chunk checked
  by machine (every block, placeholders in order, `\n` breaks, no Hanja), then merged.
- **Style**: UI texts, tooltips, help and patch notes in the polite formal style (~합니다); buttons short nouns; the
  campaign's people speak naturally (the King and the old churchmen with calm dignity). After a `%s` the particle is
  written with both forms (`%s(을)를`, `%s(이)가`) since the filled word is unknown. Named campaign counters
  (`{saved}`, `{townsfolk}`...) are filled by name, so a few lines put the total first ("{townsfolk}명 중 {saved}명").
- **The font**: the Hangul gets its own pair of files, `assets/fonts/CJKFallbackKR-Regular.otf` / `-Bold.otf`
  (**Noto Sans CJK KR**, SIL OFL 1.1, credited in `assets/fonts/README.txt`), cut by `tools/make_cjk_font.py` to the
  1,181 syllables used: about 125 KB each, 250 KB together in the art pack. The script now keeps Hangul out of the SC
  files and writes it to the KR ones (Korean glyph shapes); `UiStyle._with_kr` puts them behind the SC fallback.
  `tools/i18n_build.py`'s font check reads both.
- **A fix on the way**: the PATCH NOTES page only looked up pt and es (`PatchNotes.items`), so the zh notes were built
  but never shown; any other language now loads `scripts/lang/patch_<code>.gd` (zh and ko show translated notes).
- Pictures: `docs/shots/more_languages/ko_<pc|mobile>_*.jpg` (menu, picker open, Settings, patch notes, a match, the
  Town Hall's card, a campaign still and dialogue; 1600x900 and 1560x720): no missing glyphs, nothing runs off.
- Checks: `tools/test_i18n.gd` PASS (ko 11,542 of 11,542, 807 of 807 patch versions, placeholders clean).

Claude's choices for Korean (for the owner to confirm):

1. **브루드 for the Brood**: transliterated, as Korean players already say it ("Brood War" = 브루드 워); a literal
   word (무리, 떼) read too vague on buttons. **왕관 / 태엽** for the Crown and the Clockwork.
2. **둥지어미** (nest-mother) for the Brood Mother, **뿌리아귀** for the Rootmaw, **아비** for Sire, **랩터** for
   Raptors (kept as the familiar word), **침뱉이** for Spitters.
3. **시청** for the Town Hall, **머스킷병** for the Musketeer, **태엽병 / 태엽공** for the Clock Soldier / Winder.
4. Map names and music titles were mostly left in Latin letters or transliterated where a translator met them; a native
   reader may want one rule for them.
5. As for zh, the translation is by AI and **not read by a native speaker**; a few minor names differ between chunks
   (e.g. the Commissary 감독관 / 병참관 in older lines).
## Russian (job lang-ru)

**Русский (`ru`), complete**: all 11,542 texts (8,523 unique keys and their upper-case twins: menus, HUD, Defs, help,
editor, tutorial, campaign, war map) and all 806 versions of the patch notes (1,315 items). Files in `tools/i18n/ru/`
(the base files' names and folders), patch notes in `tools/i18n/ru/patch.txt`, the glossary in
`tools/i18n/glossary_ru.txt`. Entry: `{"code": "ru", "name": "Русский", "flag": "ru", "locale": "ru_RU", "plural_s": false}`.

How: the unique keys cut into 26 chunks and the patch items into 21 (about 22,000 English characters each), numbered
`id<TAB>English`, translated in parallel against the one glossary, each checked by machine (every id, placeholders the
same and in order, the same number of `\n`, no dash the English lacks, CAPITALS kept), then merged into the base files'
layout (a key shared by several files is written once, in the first).

**Plurals.** Russian has three plural forms, so `"plural_s": false`: an English "s" the code fills into a `%s` after a
number is dropped, and every counted text is phrased so one form fits any number ("%d unit%s" -> «Юнитов: %d%s»).

**The font.** Alegreya Sans (body and bold) has Cyrillic. Cinzel (the titles) does not: `UiStyle._with_cyrillic` puts
`assets/fonts/CyrillicTitle-Bold.ttf` behind it, **Cormorant SC Bold** (SIL OFL 1.1, `assets/fonts/OFL-Cormorant.txt`,
credited in `assets/fonts/README.txt`), small caps like Cinzel's, cut to the Cyrillic block and № by
`tools/make_cyrillic_font.py` (79 KB, in the art pack on the web). Latin titles stay Cinzel.

Pictures: `docs/shots/more_languages/ru_<pc|mobile>_*.jpg`.

Found on the way: `PatchNotes.items` only read pt and es, so the PATCH NOTES page showed English in zh (and would have
in ru); it now reads `scripts/lang/patch_<code>.gd` for every other language (`Loc.lang_const`). Keys with edge spaces
("  (THIS VERSION)", "Now playing: ") keep them in ru. `tools/test_qa_settings_persist.gd`'s "language: three flags"
check is stale since the picker (fails on main too).

Claude's choices (for the owner to confirm):

1. **Корона / Заводные / Выводок** for the three sides («Заводные», "the wound-up ones", a plural noun like the
   Brood's units; «заводной» as an adjective).
2. **Ключник** for the Winder (the one with the key) and **Великий ключник** for the Great Winder.
3. **Хищники** for Raptors and **Самец** for Sire (Самец-тиран, Ядовитый самец, Грозовой самец; Претендент for
   Challenger): not dinosaur names (the Brood is engineered), and not «отец», which is the priests' title
   (отец Томаш, отец Феррер).
4. **Матка** for the Brood Mother, **Корнепасть** for the Rootmaw, **падаль** for spoils.
5. Gamer words where Russian players use them: **раш**, **тайминг**, **юнит**.
6. **No dashes**: Russian's usual «Это — ...» is written with a colon or reworded (the game's rule).
7. The translation was made by AI and has **not been read by a native speaker**; the campaign's English is a
   placeholder anyway. Voices stay English.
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
## German (job lang-de, 0.38.352)

German (`de`, "Deutsch", flag `de`, locale `de_DE`) is complete: all 11,542 texts and all 807 versions of the patch
notes, in `tools/i18n/de/` (one file per base file, same names) and `tools/i18n/de/patch.txt`. Made like zh: the 8,523
unique English texts (~570,000 characters) and 1,315 patch-note items (~460,000) cut into 47 chunks of ~22,000
characters, translated in parallel against one glossary (`tools/i18n/glossary_de.txt`), each chunk checked by
machine (every line, placeholders in order, line breaks, no dashes), then merged. German is about 15% longer than the
English. The painted flag `assets/ui/flags/de.png` was already there.

The main choices (full list in the glossary):

| | | | |
|---|---|---|---|
| The Crown | Die Krone | Musketeer / Field Cannon | Musketier / Feldkanone |
| The Clockwork | Das Uhrwerk | Town Hall / Barracks / Armoury | Rathaus / Kaserne / Zeughaus |
| The Brood | Die Brut | Clock Soldier / Winder | Uhrwerksoldat / Aufzieher |
| gold / powder / saltpetre | Gold / Pulver / Salpeter | Clocktower / Mainspring | Uhrturm / Zugfeder |
| cogs / brass / Tension | Zahnräder / Messing / Spannung | Light / Heavy Works | Leichtwerk / Schwerwerk |
| supply | Versorgung | Brood Mother / Queen | Brutmutter / Königin |
| food / spoils / swamp | Nahrung / Beute / Sumpf | Rootmaw | Wurzelschlund |
| Raptors / Spitters / Brute | Raptoren / Speier / Brecher | Sire / Challenger | Vater / Herausforderer |
| UNLIMBER / LIMBER | ABPROTZEN / AUFPROTZEN | the King | König Konstantin IV. |
| Father Tomasz | Pater Tomasz | Nuremberg / Fürth | Nürnberg / Fürth |

Claude's choices (for the owner to confirm):

1. **"du" for the player** in menus, help and the tutorial (modern German games mostly do); the story's people speak
   as fits them ("Eure Majestät", "Sie" between officers and strangers).
2. **Sire = Vater** (Tyrannenvater, Giftvater, Sturmvater), short for buttons; priests are always "Pater", so the two
   never meet. Challenger = Herausforderer (long: Tyrannen-Herausforderer).
3. **Brute = Brecher** and **Spitter = Speier** (not real animals: the Brood is engineered).
4. **Supply = Versorgung**, SUPPLY BLOCK = VERSORGUNG VOLL.
5. **Mainspring = Zugfeder** (the real watchmaker's word), Escapement = Hemmung, Regulator kept.
6. **Real artillery words**: abprotzen / aufprotzen, Kartätsche, Vollkugel, Granate.
7. **`"plural_s": false`** for German too: an English "s" filled into a `%s` ("%d horse%s") is dropped; the German texts
   write "Pferd(e)" style forms where the English used a filled plural.
8. A few long button texts were shortened by hand (KÄMPFEN for FIGHT IT, STAND LADEN for LOAD SAVE, BRIEFING kept);
   see the pictures `docs/shots/more_languages/de_*.jpg`.
9. Made by AI, **not read by a native speaker** yet; the campaign's English is a placeholder anyway.
## Italian (job lang-it, 0.38.352)

**Italian (`it`, Italiano, flag `it`, locale `it_IT`), complete**: all 11,542 texts (menus, HUD, Defs, help, editor,
tutorial, campaign, war map, world war, tournaments) in `tools/i18n/it/` and all 807 versions of the patch notes in
`tools/i18n/it/patch.txt`. Made like zh: the 8,523 unique keys and 1,315 patch items cut into 26 + 18 chunks,
translated in parallel against one glossary (`tools/i18n/glossary_it.txt`), each chunk checked by machine (every
text, placeholders in order, the same number of `\n`, no dashes added, no stray spaces), then merged. The painted
flag `assets/ui/flags/it.png` was already there.

`"plural_s": false` for Italian too: Italian plurals are not an added "s" ("%d soldier%s" -> "%d soldati%s"), so the
English ending the code fills in is dropped and the translation always shows the plural form.

Glossary choices (owner to confirm):

| | | | |
|---|---|---|---|
| The Crown | La Corona | Musketeer | Moschettiere |
| The Clockwork | Il Meccanismo | Labourer | Manovale |
| The Brood | La Covata | Town Hall | Municipio |
| gold / powder / saltpetre | oro / polvere da sparo / salnitro | Clock Soldier | Soldato a molla |
| cogs / brass / Tension | ingranaggi / ottone / Tensione | Winder | Caricatore |
| supply | rifornimenti | Clocktower / Mainspring | Torre dell'Orologio / Molla Motrice |
| food / spoils / swamp | cibo / spoglie / palude | Brood Mother / Queen | Madre della Covata / Regina |
| Raptors / Spitters | Raptor / Sputatori | Rootmaw | Fauceradice |
| Sire / Challenger | Sire / Sfidante | Tyrant Sire | Sire Tiranno |
| the King | il Re (Re Costantino IV) | Father Tomasz | Padre Tomasz |
| Meister Hollweg | Mastro Hollweg | Swift | Cuculo (like pt/es Cuco) |

Claude's choices:

1. **Il Meccanismo / La Covata**, like es/pt (Mecanismo, Nidada/Ninhada): short and readable on buttons.
2. **Sire kept as Sire** (Italian knows it as an old title), **Raptor** invariable, **Fauceradice** coined for Rootmaw.
3. Real Italian forms only where Italian really has them: Roma, il Tevere, San Pietro, Lione, Parigi, Norimberga,
   Lisbona, Re Costantino IV, fra Anselmo; Brazilian and German names stay (Concórdia, Óbidos, Fürth, Matteo Ruggieri).
4. Catholic terms the Italian way (la Messa, il Cardinale Decano, la Quaresima, l'Avvento, Padre for priests).
5. "tu" for the player; buttons in capitals and imperative (COSTRUISCI, ADDESTRA, TIENI, FERMA).
6. Map names and music titles stay English (as in pt/es).
7. AI translation, **not read by a native speaker**: expect wording fixes; some rare terms (old removed units, a few
   buttons such as AUTO REFIT = RIEQUIP. AUTO) were chosen by single translators and may vary slightly between texts.
8. Voices stay English.

Also fixed on the way: the PATCH NOTES page only knew pt and es (`PatchNotes.items`), so zh's translated notes were
never shown; every other language now reads `scripts/lang/patch_<code>.gd` (`Loc.lang_const`). Shortened after the
pictures: IDLE / ARMY = LIBERI / TRUPPE, + WORKER / - WORKER = + OPERAIO / - OPERAIO (they ran off their buttons).
Pictures: `docs/shots/more_languages/it_<pc|mobile>_*.jpg`. Known on main, not from this job: test_egg_tooltips
fails 12 checks with or without Italian.
