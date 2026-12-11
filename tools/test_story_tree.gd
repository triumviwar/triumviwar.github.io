extends SceneTree
## THE STORY TREE's engine (docs/campaign_act1_tree.md): "branch_of" (a slot's other mission stands for the built one:
## its flags and its being done), "next" as a list by this mission's flags, and "only_if". Run headless:
##   godot --headless --path . -s tools/test_story_tree.gd

var fails := 0
const A := "res://campaign/missions/zz_tree_a.json"
const B := "res://campaign/missions/zz_tree_b.json"


func check(name: String, ok: bool, detail := "") -> void:
	print("CHECK %-70s %s %s" % [name, "ok" if ok else "FAIL", detail])
	if not ok:
		fails += 1


func _w(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _initialize() -> void:
	var keep := Campaign.progress()
	_w(A, {"id": "zz_tree_a", "title": "A", "next": {"crown": [{"if": {"flag": {"presses": "seized"}}, "id": "a06b_pulpits"}, {"id": "a06_barricades"}]}})
	_w(B, {"id": "zz_tree_b", "title": "B", "branch_of": "a01_presses", "only_if": {"past": {"p01_leaf.families": "leave"}}})
	check("next by flags: seized -> the other branch", Campaign.next_of("zz_tree_a", "crown", {"presses": "seized"}) == "a06b_pulpits")
	check("next by flags: burned -> the default (last, no if)", Campaign.next_of("zz_tree_a", "crown", {"presses": "burned"}) == "a06_barricades")
	check("next by flags: none -> the default", Campaign.next_of("zz_tree_a", "crown") == "a06_barricades")
	check("next by flags: another side -> nothing", Campaign.next_of("zz_tree_a", "rebels", {"presses": "seized"}) == "")
	var p := {"done": {"zz_tree_b": {"won_by": "crown", "flags": {"presses": "seized"}}}, "reached": []}
	Campaign.save_progress(p)
	check("branch_of: the branch stands for the built one (done)", Campaign.is_done("a01_presses"))
	check("branch_of: its flags read under the built one's id", str(Campaign.flag("a01_presses", "presses")) == "seized")
	check("branch_of: a past condition holds through it", Campaign.cond_before({"past": {"a01_presses.presses": "seized"}}, "", "normal"))
	check("only_if: shut while it does not hold", not Campaign.unlocked("zz_tree_b", {"done": {}, "reached": ["zz_tree_b"]}))
	var p2 := {"done": {"p01_leaf": {"flags": {"families": "leave"}}}, "reached": ["zz_tree_b"]}
	Campaign.save_progress(p2)
	check("only_if: open once it holds (the saved progress' flags)", Campaign.unlocked("zz_tree_b", p2))
	Campaign.save_progress(keep)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(A))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(B))
	print("%d FAILED" % fails if fails else "ALL PASSED")
	quit(1 if fails else 0)
