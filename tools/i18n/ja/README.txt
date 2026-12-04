Japanese (ja). One file per base file, same name, same folders (campaign/ too), blocks:
    > English text (exactly the key of the base file tools/i18n/<name>.txt)
    ja 日本語
Patch notes: patch.txt, one line per item: <version>#<item> ;; 日本語 (items numbered from 0 in the order of
scripts/patch_notes.gd). Names: tools/i18n/glossary_ja.txt. Build: python3 tools/i18n_build.py,
python3 tools/i18n_patch_build.py, then python3 tools/make_cjk_font.py. See docs/more_languages.md.
