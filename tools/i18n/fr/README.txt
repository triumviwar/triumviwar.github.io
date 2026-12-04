French (fr). One file per base file, same name, same folders (campaign/ too), blocks:
    > English text (exactly the key of the base file tools/i18n/<name>.txt)
    fr Texte français
Patch notes: patch.txt, one line per item: <version>#<item> ;; texte (items numbered from 0 in the order of
scripts/patch_notes.gd). Names and writing rules: tools/i18n/glossary_fr.txt. Build: python3 tools/i18n_build.py,
python3 tools/i18n_patch_build.py. See docs/more_languages.md.
