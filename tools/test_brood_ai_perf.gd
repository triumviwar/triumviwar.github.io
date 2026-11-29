extends SceneTree
## brood-ai-perf (docs/brood_ai_perf.md): the quick ways the Brood computer's spot searches now work give the same answers
## as the plain ways they replaced.
##   godot --headless --script res://tools/test_brood_ai_perf.gd [-- seed:7 cases:4000]
## 1. RootmawSpots.pick (the best set of Rootmaw spots a circle's width apart, now found bin by bin with the bound on the
##    best total) against the plain search over every set (the code it had before), on random spots, sorted or not.
## 2. BroodLayout._runs / _root_at (the pieces of open ground from each row's runs) against a flood block by block,
##    on random grids.

var fails := 0


func _initialize() -> void:
	var sd := 7
	var cases := 4000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed:"):
			sd = int(a.substr(5))
		elif a.begins_with("cases:"):
			cases = int(a.substr(6))
	_pick_test(sd, cases)
	_runs_test(sd, cases / 4)
	print("test_brood_ai_perf: %s (%d failure%s)" % ["ALL PASS" if fails == 0 else "FAILED", fails, "" if fails == 1 else "s"])
	quit(0 if fails == 0 else 1)


func _check(what: String, ok: bool) -> void:
	if not ok:
		fails += 1
		if fails <= 10:
			print("FAIL ", what)


# ------------------------------------------------------------------ 1. pick

func _pick_test(sd: int, cases: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var differ := 0
	for ci in cases:
		var npts := rng.randi_range(0, 260 if ci % 4 == 0 else 60)
		var span := rng.randi_range(4, 40)
		var cands: Array = []
		for k in npts:
			var p := Vector2(rng.randi_range(0, span) * 32 + 16, rng.randi_range(0, span) * 32 + 8)
			cands.append([p, rng.randf_range(-30.0, 40.0) if rng.randf() > 0.2 else float(rng.randi_range(0, 3))])
		if rng.randf() < 0.8:
			cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
		var fixed: Array = []
		for k in rng.randi_range(0, 3):
			fixed.append(Vector2(rng.randi_range(0, span) * 32, rng.randi_range(0, span) * 32))
		var n := rng.randi_range(1, 3)
		if _plain_pick(cands, n, fixed) != RootmawSpots.pick(cands, n, fixed):
			differ += 1
	_check("pick: %d of %d random cases differ from the plain search" % [differ, cases], differ == 0)
	print("pick: %d random cases, %d differ" % [cases, differ])


## RootmawSpots.pick as it was before brood-ai-perf: every set tried.
func _plain_pick(cands: Array, n: int, fixed: Array) -> Array:
	var apart := RootmawSpots.circle_r() * 2.0 * Defs.TILE
	var ok: Array = []
	for c in cands:
		if fixed.all(func(f: Vector2) -> bool: return f.distance_to(c[0]) >= apart):
			ok.append(c)
	var best := {"n": 0, "s": -INF, "set": []}
	_plain_dfs(ok, 0, [], 0.0, n, apart, best)
	var out: Array = []
	for i in best["set"]:
		out.append(ok[i][0])
	return out


func _plain_dfs(ok: Array, from: int, cur: Array, s: float, n: int, apart: float, best: Dictionary) -> void:
	if cur.size() > int(best["n"]) or (cur.size() == int(best["n"]) and s > float(best["s"])):
		best["n"] = cur.size()
		best["s"] = s
		best["set"] = cur.duplicate()
	if cur.size() >= n:
		return
	for i in range(from, ok.size()):
		var p: Vector2 = ok[i][0]
		var fits := true
		for j in cur:
			if (ok[j][0] as Vector2).distance_to(p) < apart:
				fits = false
				break
		if not fits:
			continue
		cur.append(i)
		_plain_dfs(ok, i + 1, cur, s + float(ok[i][1]), n, apart, best)
		cur.pop_back()


# ------------------------------------------------------------------ 2. the pieces of open ground

func _runs_test(sd: int, cases: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd + 1
	var differ := 0
	for ci in cases:
		var ww := rng.randi_range(1, 40)
		var wh := rng.randi_range(1, 40)
		var fill := rng.randf_range(0.3, 0.9)
		var grid := PackedByteArray()
		grid.resize(ww * wh)
		for j in ww * wh:
			grid[j] = 1 if rng.randf() < fill else 0
		var rr := BroodLayout._runs(grid, ww, wh)
		# two open blocks are in the same piece by the runs exactly when a flood from one reaches the other
		var piece := PackedInt32Array()
		piece.resize(ww * wh)
		for j in ww * wh:
			piece[j] = BroodLayout._root_at(rr, j, ww)
		var bad := false
		var seen := PackedInt32Array()
		seen.resize(ww * wh)
		seen.fill(-1)
		for s in ww * wh:
			if grid[s] == 0:
				if piece[s] != -1:
					bad = true
				continue
			if seen[s] >= 0:
				continue
			# flood
			var stack := [s]
			seen[s] = s
			var members: Array = []
			while not stack.is_empty():
				var j: int = stack.pop_back()
				members.append(j)
				var lx := j % ww
				for jj in [j - 1 if lx > 0 else -1, j + 1 if lx < ww - 1 else -1, j - ww, j + ww]:
					if jj < 0 or jj >= ww * wh or grid[jj] == 0 or seen[jj] >= 0:
						continue
					seen[jj] = s
					stack.append(jj)
			for j in members:
				if piece[j] != piece[s]:
					bad = true
			# and its number is its first run's: the first block of the piece row by row
			var first: int = members.min()
			if (rr[0] as PackedInt32Array)[piece[s]] != first:
				bad = true
		# pieces apart get different numbers
		var by_piece := {}
		for s in ww * wh:
			if grid[s] == 1:
				var key := piece[s]
				if by_piece.has(key) and int(by_piece[key]) != seen[s]:
					bad = true
				by_piece[key] = seen[s]
		if bad:
			differ += 1
	_check("pieces: %d of %d random grids differ from a flood" % [differ, cases], differ == 0)
	print("pieces: %d random grids, %d differ" % [cases, differ])
