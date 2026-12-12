extends SceneTree
## CAMPAIGN SLOTS (campaign-slots, docs/campaign_slots.md; the owner 2026-12-12: "you can't turn the Ironman off when you
## select it on, maybe we need a saving system for the campaign so we can have multiple campaigns up"):
##   - a NEW CAMPAIGN in a slot: its own progress file and mission saves folder, IRONMAN as chosen;
##   - switching slots switches the progress (flags, difficulty, done) and the mission saves;
##   - IRONMAN stays for the slot's life (the hub shows a locked line, no button); another slot plays without it;
##   - DELETE wipes the slot and its mission saves;
##   - the old single campaign (user://campaign.json + user://missions/) is copied into slot 1 once, IRONMAN kept;
##   - the CAMPAIGNS page lists every slot with CONTINUE / DELETE or NEW CAMPAIGN (NORMAL / IRONMAN).
##   godot --headless --fixed-fps 30 --path . -s tools/test_campaign_slots.gd
## Prints CHECK lines, then "campaign_slots: N failures"; exit code 1 on a failure. Puts the player's slots back.
var main: Node
var fails := 0
var _kept_slot := 1
var _kept_files := {}          # path -> text of every file the test may touch, restored at the end
const A := 5
const B := 6
const MID := "p01_leaf"


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-70s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


## Every file under a folder (paths), for keeping and putting back.
func _files_under(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		out.append(dir + f)
	for s in d.get_directories():
		out.append_array(_files_under(dir + s + "/"))
	return out


func _keep() -> void:
	_kept_slot = Campaign.slot
	for path in _files_under(Campaign.SLOT_ROOT) + [Campaign.LEGACY]:
		if FileAccess.file_exists(path):
			_kept_files[path] = FileAccess.get_file_as_string(path)
	for path in _files_under(Campaign.LEGACY_MISSIONS):
		_kept_files[path] = FileAccess.get_file_as_string(path)


func _wipe(dir: String) -> void:
	for path in _files_under(dir):
		DirAccess.remove_absolute(path)


func _restore() -> void:
	_wipe(Campaign.SLOT_ROOT)
	if FileAccess.file_exists(Campaign.LEGACY):
		DirAccess.remove_absolute(Campaign.LEGACY)
	for path in _kept_files:
		DirAccess.make_dir_recursive_absolute(String(path).get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(_kept_files[path])
		f.close()
	Campaign.slot = _kept_slot
	Campaign.PROGRESS = Campaign.slot_file(_kept_slot)


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://running.txt"))
	_keep()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _finish() -> void:
	_restore()
	print("campaign_slots: %d failures" % fails)
	quit(1 if fails > 0 else 0)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _run() -> void:
	await process_frame
	# ------------------------------------------------------------ create
	Campaign.new_campaign(A, false)
	check("new: the slot is in use", Campaign.slot == A and Campaign.PROGRESS == Campaign.slot_file(A))
	check("new: its progress file is written", Campaign.slot_used(A))
	check("new: NORMAL is not IRONMAN", not Campaign.ironman())
	check("new: the mission saves live in the slot's folder", MissionSave.path(MID).begins_with(Campaign.slot_dir(A) + "missions/"))
	Campaign.set_difficulty("hard")
	var p := Campaign.progress()
	p["done"][MID] = {"won_by": "crown", "seq": 1, "flags": {"families": "save"}}
	Campaign.save_progress(p)
	_write(MissionSave.path("a01_presses", "save"), "{}")
	Campaign.new_campaign(B, true)
	check("new: IRONMAN chosen at the start", Campaign.slot == B and Campaign.ironman())
	check("new: a fresh slot has nothing done", (Campaign.progress()["done"] as Dictionary).is_empty())
	check("new: a fresh slot has its own difficulty", Campaign.difficulty() == "normal")
	# ------------------------------------------------------------ switch
	check("switch: slot B does not see slot A's mission save", not FileAccess.file_exists(MissionSave.path("a01_presses", "save")))
	Campaign.use_slot(A)
	check("switch: slot A's progress back", Campaign.is_done(MID) and Campaign.flag(MID, "families") == "save")
	check("switch: slot A's difficulty back", Campaign.difficulty() == "hard")
	check("switch: slot A is still not IRONMAN", not Campaign.ironman())
	check("switch: slot A's mission save back", FileAccess.file_exists(MissionSave.path("a01_presses", "save")))
	check("switch: the slot in use is remembered", FileAccess.get_file_as_string(Campaign.CURRENT_FILE).strip_edges() == str(A))
	var sm := Campaign.slot_summary(A)
	check("summary: missions won, last mission, storyline", int(sm["won"]) == 1 and String(sm["last"]) == MID and String(sm["line"]) != "", str(sm))
	check("summary: date last played", int(sm["played"]) > 0 and CampaignMenu.slot_date(int(sm["played"])).length() == 16)
	check("summary: IRONMAN tag", bool(Campaign.slot_summary(B)["ironman"]) and not bool(sm["ironman"]))
	# ------------------------------------------------------------ the ironman lock on the hub
	Campaign.use_slot(B)
	main.show_campaign()
	await process_frame
	var hi: Node = main.menu.find_child("HubIronman", true, false)
	check("lock: the hub's IRONMAN is a locked line, not a button", hi is Label and (hi as Label).text.contains("🔒"))
	check("lock: the hub has CAMPAIGNS (the way to another slot)", main.menu.find_child("HubCampaigns", true, false) is Button)
	Campaign.use_slot(A)
	main.show_campaign()
	await process_frame
	hi = main.menu.find_child("HubIronman", true, false)
	check("lock: a NORMAL slot shows IRONMAN OFF as a line too (no turning it on midway)", hi is Label and not (hi as Label).text.contains("🔒"))
	check("lock: IRONMAN can't be turned off: slot B stays IRONMAN", bool(Campaign.slot_summary(B)["ironman"]))
	# ------------------------------------------------------------ the CAMPAIGNS page
	main.show_campaign_slots()
	await process_frame
	var all_cards := true
	for n in range(1, Campaign.SLOTS + 1):
		all_cards = all_cards and main.menu.find_child("Slot_%d" % n, true, false) != null
	check("page: a card for every slot", all_cards)
	check("page: a used slot has CONTINUE and DELETE", main.menu.find_child("SlotContinue_%d" % A, true, false) != null
		and main.menu.find_child("SlotDelete_%d" % A, true, false) != null)
	check("page: the IRONMAN slot is tagged", (main.menu.find_child("Slot_%d" % B, true, false) as Node).find_child("SlotIronman", true, false) != null)
	var empty := 0
	for n in range(1, Campaign.SLOTS + 1):
		if not Campaign.slot_used(n):
			empty = n
			break
	if empty > 0:
		var nb: Button = main.menu.find_child("SlotNew_%d" % empty, true, false)
		check("page: an empty slot has NEW CAMPAIGN", nb != null)
		if nb:
			nb.pressed.emit()
			await process_frame
			check("page: NEW CAMPAIGN asks NORMAL / IRONMAN", main.menu.find_child("SlotNormal_%d" % empty, true, false) != null
				and main.menu.find_child("SlotIron_%d" % empty, true, false) != null)
			var cb: Button = main.menu.find_child("SlotCancel_%d" % empty, true, false)
			if cb:
				cb.pressed.emit()
				await process_frame
			check("page: CANCEL leaves the slot empty", not Campaign.slot_used(empty))
	var cont: Button = main.menu.find_child("SlotContinue_%d" % B, true, false)
	if cont:
		cont.pressed.emit()
		await process_frame
	check("page: CONTINUE opens that slot's hub", Campaign.slot == B and main.menu.find_child("HubIronman", true, false) != null)
	# ------------------------------------------------------------ delete
	Campaign.use_slot(A)
	Campaign.delete_slot(A)
	check("delete: the slot is empty", not Campaign.slot_used(A))
	check("delete: its mission saves are gone", not FileAccess.file_exists(Campaign.slot_dir(A) + "missions/a01_presses_save.json"))
	check("delete: the other slot is untouched", Campaign.slot_used(B) and bool(Campaign.slot_summary(B)["ironman"]))
	Campaign.delete_slot(B)
	# ------------------------------------------------------------ migration
	_wipe(Campaign.SLOT_ROOT)
	_wipe(Campaign.LEGACY_MISSIONS)
	_write(Campaign.LEGACY, JSON.stringify({"reached": [MID], "done": {MID: {"won_by": "crown", "seq": 1}}, "ironman": true, "difficulty": "easy"}))
	_write(Campaign.LEGACY_MISSIONS + "a01_presses.json", "{\"old\": 1}")
	check("migration: copies the old campaign", Campaign.migrate_legacy())
	Campaign.use_slot(1)
	check("migration: slot 1 has the old progress", Campaign.is_done(MID) and Campaign.difficulty() == "easy")
	check("migration: an IRONMAN campaign stays IRONMAN", Campaign.ironman())
	check("migration: the old mission saves are in slot 1", FileAccess.get_file_as_string(Campaign.slot_dir(1) + "missions/a01_presses.json") == "{\"old\": 1}")
	check("migration: the old files are left where they were", FileAccess.file_exists(Campaign.LEGACY))
	var p1 := Campaign.progress()
	p1["difficulty"] = "hard"
	Campaign.save_progress(p1)
	check("migration: only once (a second run copies nothing)", not Campaign.migrate_legacy() and Campaign.difficulty() == "hard")
	_wipe(Campaign.LEGACY_MISSIONS)
	DirAccess.remove_absolute(Campaign.LEGACY)
	_finish()
