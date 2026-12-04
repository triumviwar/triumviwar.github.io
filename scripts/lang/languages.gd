class_name Languages
## THE ONE LIST of the game's languages (more-languages, 0.38.350). Adding a language = its translation files
## (tools/i18n/<code>/, see docs/more_languages.md) + one line here. Loc, Settings, the language picker and the
## build tools (tools/i18n_build.py, tools/i18n_patch_build.py, tools/make_cjk_font.py) all read this list.
## code: the language code (scripts/lang/lang_<code>.gd); name: its own name, written in that language (never
## translated); flag: the flag (scripts/ui/flags.gd, assets/ui/flags/<flag>.png); locale: Godot's locale;
## plural_s (optional, default true): false for a language with no plural endings (zh, ja, ko): an English "s"/"es"
## the code fills into a "%s" ("%d problem%s") is dropped instead of shown.
## Keep the lines between the markers valid JSON (one entry a line): the Python tools json.loads them.

const LIST := [
# LANGUAGES-BEGIN
	{"code": "en", "name": "English", "flag": "en", "locale": "en"},
	{"code": "pt", "name": "Português", "flag": "pt", "locale": "pt_BR"},
	{"code": "es", "name": "Español", "flag": "es", "locale": "es_ES"},
	{"code": "zh", "name": "简体中文", "flag": "zh", "locale": "zh_CN", "plural_s": false},
	{"code": "ja", "name": "日本語", "flag": "ja", "locale": "ja_JP", "plural_s": false},
	{"code": "ko", "name": "한국어", "flag": "ko", "locale": "ko_KR", "plural_s": false},
	{"code": "ru", "name": "Русский", "flag": "ru", "locale": "ru_RU", "plural_s": false},
	{"code": "fr", "name": "Français", "flag": "fr", "locale": "fr_FR"},
	{"code": "de", "name": "Deutsch", "flag": "de", "locale": "de_DE", "plural_s": false},
	{"code": "it", "name": "Italiano", "flag": "it", "locale": "it_IT", "plural_s": false}
# LANGUAGES-END
]


static func codes() -> Array:
	return LIST.map(func(e: Dictionary) -> String: return e["code"])


static func entry(code: String) -> Dictionary:
	for e: Dictionary in LIST:
		if e["code"] == code:
			return e
	return {}


static func has(code: String) -> bool:
	return not entry(code).is_empty()


static func name_of(code: String) -> String:
	return entry(code).get("name", code)


static func flag_of(code: String) -> String:
	return entry(code).get("flag", code)


static func locale_of(code: String) -> String:
	return entry(code).get("locale", code)


## (false: an English plural ending filled into a "%s" is dropped, Loc._fill)
static func plural_s(code: String) -> bool:
	return entry(code).get("plural_s", true)
