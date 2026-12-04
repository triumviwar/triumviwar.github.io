Simplified Chinese (zh). One file per base file, same name, same folders (campaign/ too), blocks:
    > English text (exactly the key of the base file tools/i18n/<name>.txt)
    zh 中文
Patch notes: patch.txt, one line per item: <version>#<item> ;; 中文 (items numbered from 0 in the order of
scripts/patch_notes.gd). Names: tools/i18n/glossary_zh.txt. Build: python3 tools/i18n_build.py,
python3 tools/i18n_patch_build.py, then python3 tools/make_cjk_font.py. See docs/more_languages.md.
