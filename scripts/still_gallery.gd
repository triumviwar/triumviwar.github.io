class_name StillGallery
## THE MENU PICTURE (owner 2026-11-29): Settings > DISPLAY > MAIN MENU PICTURE. The default is the battle painting
## (assets/menu/battle.jpg); a player may pick any campaign still (campaign/stills/*.jpg) he has already SEEN in the
## campaign (the ones not seen yet are blacked out: "PLAY THE CAMPAIGN"), or RANDOM: a new pick among the default and the
## seen stills each time the game starts. Seen stills are kept in their own file (user://stills_seen.json), apart from
## the campaign's progress, so starting the campaign again never takes them away. StillView.make marks a still as seen.

const SEEN_PATH := "user://stills_seen.json"
const DIR := "res://campaign/stills"
const DEFAULT := "res://assets/menu/battle.jpg"
## Settings.menu_picture: "" the default, "random", or a still's res:// path.
const RANDOM := "random"

static var _seen: Dictionary = {}
static var _loaded := false
static var _all: Array = []
static var _random_pick := ""          # (chosen once a session: the menu doesn't change picture between pages)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(SEEN_PATH):
		return
	var f := FileAccess.open(SEEN_PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in (d as Dictionary).get("seen", []):
			_seen[String(k)] = true


static func _save() -> void:
	var f := FileAccess.open(SEEN_PATH, FileAccess.WRITE)
	if f == null:
		return
	var keys: Array = _seen.keys()
	keys.sort()
	f.store_string(JSON.stringify({"seen": keys}))


## A still was shown to the player (in a mission's opening, dialogue or ending).
static func mark(path: String) -> void:
	if not path.begins_with(DIR + "/"):
		return
	_load()
	if _seen.has(path):
		return
	_seen[path] = true
	_save()
	Achievements.check_stills()      # (EVERY ROAD TAKEN)


static func seen(path: String) -> bool:
	_load()
	return _seen.has(path)


static func seen_count() -> int:
	var n := 0
	for p in all():
		if seen(p):
			n += 1
	return n


## Every campaign still, sorted by name (a01_01, a01_02 ... the mission's id first).
static func all() -> Array:
	if not _all.is_empty():
		return _all
	var names := {}
	for fn in DirAccess.get_files_at(DIR):
		# (an exported game lists "<name>.jpg.import" / ".remap" instead of the picture itself)
		var n := fn.trim_suffix(".import").trim_suffix(".remap")
		if n.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"]:
			names[n] = true
	var keys: Array = names.keys()
	keys.sort()
	for n in keys:
		_all.append(DIR + "/" + String(n))
	return _all


## The picture the menu shows now (a res:// path): the setting, when it is still allowed, else the default.
static func current() -> String:
	var s := Settings.menu_picture
	if s == RANDOM:
		if _random_pick == "":
			var pool: Array = [DEFAULT]
			for p in all():
				if seen(p):
					pool.append(p)
			_random_pick = String(pool[randi() % pool.size()])
		return _random_pick
	if s != "" and seen(s) and ResourceLoader.exists(s):
		return s
	return DEFAULT


## True while the default battle painting is shown (the menu's buttons keep clear of its cross only then).
static func is_default() -> bool:
	return current() == DEFAULT


## A short name for the setting's button.
static func label() -> String:
	var s := Settings.menu_picture
	if s == RANDOM:
		return Loc.t("RANDOM")
	if s == "" or not seen(s):
		return Loc.t("DEFAULT")
	return s.get_file().get_basename().to_upper()
