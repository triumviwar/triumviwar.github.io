extends SceneTree
## Reads a MIXED replay (docs/replay_mixed.md) without playing it: the computers' recorded decisions ("#o" a unit's new
## order, "#x" a death) between two times, optionally only those whose text holds a word (a unit kind, an id "[104,").
## And the buildings in the keyframe at a time. Used by clockwork-scout-chase (docs/clockwork_scout_chase.md) to see who
## ordered the Clock Soldiers after the grub.
##   godot --headless --script res://tools/replay_orders.gd -- file:<res:// or abs path> [t0:290] [t1:400] [has:grub] [key:300]
func _init() -> void:
	var path := ""
	var t0 := 0.0
	var t1 := 99999.0
	var want := ""
	var key_at := -1.0
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("file:"):
			path = s.substr(5)
		elif s.begins_with("t0:"):
			t0 = float(s.substr(3))
		elif s.begins_with("t1:"):
			t1 = float(s.substr(3))
		elif s.begins_with("has:"):
			want = s.substr(4)
		elif s.begins_with("key:"):
			key_at = float(s.substr(4))
	var d := ReplayFile.parse(FileAccess.get_file_as_bytes(path))
	if not bool(d.get("ok", false)):
		print("not a replay: ", path)
		quit(1)
		return
	var h: Dictionary = d["header"]
	print("names ", h.get("names"), "  version ", h.get("game_version"), "  map ", h.get("map_name"))
	print("cfg ", JSON.stringify(h.get("cfg", {})))
	print("keyframes %d, commands and decisions %d" % [(d["keys"] as Array).size(), (d["cmds"] as Array).size()])
	for e in d["cmds"]:
		var clk := float(e[0])
		if clk < t0 or clk > t1 or not (e[2] == "#o" or e[2] == "#x"):
			continue
		var s := JSON.stringify(e[3])
		if want != "" and not s.contains(want):
			continue
		print("%.1f %s %s" % [clk, e[2], s])
	if key_at >= 0.0:
		for k in d["keys"]:
			if float(k["t0"]) < key_at - 0.1:
				continue
			var kd := ReplayFile.unpack_key(k["data"])
			var sv: Dictionary = kd.get("save", {})
			print("keyframe at %.1f:" % float(k["t0"]))
			for b in sv.get("buildings", []):
				print("  building %s team %s cell %s built %s" % [b.get("k"), b.get("t"), b.get("c"), b.get("built")])
			break
	quit()
