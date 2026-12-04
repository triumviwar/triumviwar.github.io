# Localisation (English, Brazilian Portuguese, Spanish, Simplified Chinese; the list: scripts/lang/languages.gd)

The game text is written in English in the code. **The English string is the key**: `Loc.t("Some text")`
(scripts/loc.gd) returns it in the chosen language, or the English itself when there is no entry.
Godot's own controls (Label, Button, tooltips) translate by themselves through `LocTranslation`
(scripts/loc_translation.gd, registered with the TranslationServer), so most text needs no edit at all.
Text drawn by hand with `draw_string` must be wrapped: `draw_string(font, pos, Loc.t(text), ...)`.

## Where the translations live

- Authoring: `tools/i18n/*.txt`. One block per entry, blank line between blocks:

      > English text (\n for a line break)
      pt Texto em português
      es Texto en español

  Files: 01 menus, 02 HUD and game, 03 Defs (names, descriptions, research, factions), 04 misc, 05 help pages.
- Build: `python3 tools/i18n_build.py` writes `scripts/lang/lang_pt.gd` and `lang_es.gd` (generated, do not
  edit) and checks that `%s %d %f` placeholders match in all three languages. It also makes an UPPER-case twin
  of every short key, so names shown with `to_upper()` still translate.
- Patch notes: `tools/i18n/patch/notes.txt` (`version#item ;; pt ;; es`, items numbered in the order of
  `scripts/patch_notes.gd`), built by `python3 tools/i18n_patch_build.py` into `scripts/lang/patch_pt.gd` /
  `patch_es.gd`. English stays authoritative; a missing translation shows the English item.
- Voices: `assets/voice_pt/` and `assets/voice_es/` (Ogg Vorbis), made by
  `KOKORO_DIR=<models> python3 tools/audio/make_voices.py --lang pt|es` from the lines in
  `tools/audio/voice_lines.py`. `Sfx._find` looks in `assets/voice_<lang>/` first and falls back to the
  English `assets/voice/`, so a missing line plays in English. Creature calls and music are not spoken
  language and are shared.

## Patterns

A key with `%s`, `%d` or `%f` is also a pattern: the finished English text "Not enough gold." matches the
key "Not enough %s." and the captured piece is translated again if it has an entry. Long texts without a
direct entry are split on newlines and on " · ", "  ", ": " and " + " and translated piece by piece.

## Checks

- `godot --headless --script res://tools/test_i18n.gd`: both tables have the same keys, placeholders match,
  every Defs name / description, help paragraph and map description has a translation, and switching the
  language changes text (also through a Label).
- `tools/i18n_scan.py --missing` lists string literals in the scripts that look like player text but have
  no entry; `tools/i18n_dump.gd` prints the texts kept in data tables.
- `tools/shot_i18n.gd -- <outdir> <en|pt|es> [pc|mobile]` takes screenshots of the menus in a language, to
  look for text that no longer fits.

## Adding a language

Since 0.38.350 (more-languages; the full guide is docs/more_languages.md):

1. One line in `scripts/lang/languages.gd` (`Languages.LIST`: code, its own name, flag, Godot locale). Loc, Settings,
   the language picker (scripts/ui/lang_picker.gd) and the build tools all read that list.
2. Its translations in their own folder `tools/i18n/<code>/` (same file names as the base files, blocks
   `> English` / `<code> text`) and the patch notes in `tools/i18n/<code>/patch.txt` (`version#item ;; text`).
   pt and es stay inside the base files. Run `python3 tools/i18n_build.py` and `python3 tools/i18n_patch_build.py`
   (they write `scripts/lang/lang_<code>.gd` / `patch_<code>.gd`; a missing entry shows the English).
3. A flag: the painted `assets/ui/flags/<code>.png`, else one drawn in `scripts/ui/flags.gd` (a grey plate otherwise).
4. Chinese, Japanese or Korean: `python3 tools/make_cjk_font.py` rebuilds the font fallback for the characters used.
5. Run `tools/test_i18n.gd`, take screenshots, fix text that does not fit.

## Not translated on purpose

Match logs and AI/scout log text (developer tools), map names, music titles (proper names), the
developer-only screens. Translations were written by the AI and have not been reviewed by a native
speaker: expect small wording corrections.
