extends SceneTree
## (brood-finish, docs/brood_finish.md) Reads a MIXED replay's keyframes and prints, around a moment, what the Brood's army
## was doing: where its fighters stood, their orders and order points, and the enemy's buildings. No game is played.
##   godot --headless --script res://tools/brood_finish_replay.gd -- <replay.hfr> [from:<s>] [to:<s>] [team:<n>]


func _initialize() -> void:
	var path := "res://docs/shots/owner_2026_12_03/replay_2026-12-03_00-14-37.hfr"
	var t_from := 540.0
	var t_to := 620.0
	var team := 0
	var dump_keys := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from:"):
			t_from = float(a.substr(5))
		elif a.begins_with("to:"):
			t_to = float(a.substr(3))
		elif a.begins_with("team:"):
			team = int(a.substr(5))
		elif a == "keys":
			dump_keys = true
		else:
			path = a
	var d := ReplayFile.parse(FileAccess.get_file_as_bytes(path))
	print("ok=", d["ok"], " header=", JSON.stringify(d["header"]).left(1500))
	print("events ", (d["events"] as Array).size(), " keys ", (d["keys"] as Array).size(), " cmds ", (d["cmds"] as Array).size())
	for e in d["events"]:
		var s := str(e)
		if float(e[0]) >= t_from - 120 and float(e[0]) <= t_to + 60:
			print("EV ", s.left(200))
	for k in d["keys"]:
		if float(k["t0"]) < t_from or float(k["t0"]) > t_to:
			continue
		var kd := ReplayFile.unpack_key(k["data"])
		if dump_keys:
			print("KEY ", k["t0"], " fields ", kd.keys())
			for f in kd.keys():
				var v = kd[f]
				print("  ", f, ": ", (str(v[0]) if v is Array and not v.is_empty() else str(v)).left(600))
			dump_keys = false
		_summ(float(k["t0"]), kd, team)
		wave_check(float(k["t0"]), kd, team, Vector2(2816, 2496))
	quit(0)


func _summ(t: float, kd: Dictionary, team: int) -> void:
	var sv: Dictionary = kd.get("save", {})
	var units: Array = sv.get("units", [])
	var by := {}
	var pts := {}
	for u in units:
		if not (u is Dictionary) or int(u.get("t", -1)) != team:
			continue
		var k := String(u.get("k", "?"))
		var o = u.get("o", ["?", [0, 0], 0])
		var key := "%s/%s" % [k, String(o[0]) if o is Array else "?"]
		by[key] = int(by.get(key, 0)) + 1
		if o is Array and String(o[0]) in ["move", "amove", "hold", "attack"] and not k in ["grub", "rootmaw", "mound_turtle", "brood_queen"]:
			var op := Vector2(o[1][0], o[1][1]).snapped(Vector2(64, 64))
			var pk := "%s %s tgt%d" % [String(o[0]), str(op), int(o[2])]
			pts[pk] = int(pts.get(pk, 0)) + 1
	var pl: Array = sv.get("players", [])
	var info := ""
	for i in pl.size():
		info += " p%d gold=%s" % [i, str(pl[i].get("gold", "?"))]
	print("T %.0f team %d:%s\n   %s\n   orders: %s" % [t, team, info, by, pts])
	var bl := {}
	for b in sv.get("buildings", []):
		if int(b.get("t", -1)) != team:
			var k := "%s@%s" % [String(b["k"]), str(b["c"])]
			bl[k] = int(b.get("hp", 0))
	print("   foe buildings: ", bl)


## (the wave's goal check, as _nb_wave_tick reads it) for the units attack-moving to `goal`: their middle, its distance to
## the goal, the enemy fighters within 12 tiles of it, the enemy buildings within 9 tiles.
static func wave_check(t: float, kd: Dictionary, team: int, goal: Vector2) -> void:
	var sv: Dictionary = kd.get("save", {})
	var mid := Vector2.ZERO
	var n := 0
	for u in sv.get("units", []):
		if int(u.get("t", -1)) == team and u.get("o") is Array and String(u["o"][0]) == "amove" \
				and Vector2(u["o"][1][0], u["o"][1][1]).distance_to(goal) < 70.0:
			mid += SaveGame._to_v2(u["p"])
			n += 1
	if n == 0:
		return
	mid /= n
	var foes := {}
	var fv := 0
	for u in sv.get("units", []):
		if int(u.get("t", -1)) != team and int(u.get("t", -1)) >= 0 and SaveGame._to_v2(u["p"]).distance_to(mid) < 12.0 * 32.0:
			var k := String(u["k"])
			foes[k] = int(foes.get(k, 0)) + 1
	var bl := []
	for b in sv.get("buildings", []):
		if int(b.get("t", -1)) != team:
			var sz = Defs.BUILDINGS.get(String(b["k"]), {}).get("size", Vector2i(2, 2))
			var c := Vector2((float(b["c"][0]) + float(sz[0]) / 2.0) * 32.0, (float(b["c"][1]) + float(sz[1]) / 2.0) * 32.0)
			if c.distance_to(mid) < 12.0 * 32.0:
				bl.append("%s %.1ft" % [String(b["k"]), c.distance_to(mid) / 32.0])
	print("  WAVE n=%d mid=%s %.1f tiles from goal; foes within 12t: %s; foe buildings within 12t: %s" % [n, str(mid.round()), mid.distance_to(goal) / 32.0, foes, bl])
