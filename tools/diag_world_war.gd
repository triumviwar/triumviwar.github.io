extends SceneTree
## THE WORLD WAR REVAMP (docs/world_war_revamp.md): computer wars to season 24, then each side's army, income, regions,
## buildings, gold and upkeep on average (a quick look at where the economy goes).
##   godot --headless --script res://tools/diag_world_war.gd -- wars=8 [rv=3] [tune=K:v]
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := String(a).split("=")
		if p.size() == 2: args[p[0]] = p[1]
	var n := int(args.get("wars", "6"))
	var tot := {}
	for i in n:
		var sides: Array = String(args.get("sides", "crown,clockwork,brood")).split(",")
		var pl := {}
		for f in WWRules.FACTIONS:
			pl[f] = "normal" if sides.has(f) else "off"
		var setup := {"players": pl, "seed": 1000 + i, "name": "sim"}
		if args.has("rv"): setup["rv"] = int(args["rv"])
		if args.has("tune"): setup["tune"] = args["tune"]
		var w := WWWar.make(setup)
		for s in 24 * sides.size():
			WWAI.play_turn(w)
			w.end_turn()
			if String(w.d["winner"]) != "": break
		for f in w.d["order"]:
			var av := 0
			for a in w.armies_of(f): av += w.army_value(a)
			var nb := 0
			var tiers := 0
			for rid in w.regions_of(f):
				nb += (w.d["regions"][rid].get("slots", []) as Array).size()
				tiers += w.tier(rid)
			var k: String = f
			for rid in w.regions_of(f):
				for sl in w.d["regions"][rid].get("slots", []):
					var ck: String = k + ":" + String(sl["b"])
					tot[ck] = int(tot.get(ck, 0)) + 1
			for a in w.armies_of(f):
				for u in a["units"]:
					var uk: String = k + ":u:" + String(u)
					tot[uk] = int(tot.get(uk, 0)) + int(WWRules.UNIT_VALUE.get(u, 0)) * int(a["units"][u])
			var t: Array = tot.get(k, [0, 0, 0, 0, 0, 0])
			t[0] += av; t[1] += w.income(f)[1]; t[2] += w.regions_of(f).size(); t[3] += nb; t[4] += w.gold(f); t[5] += w.upkeep(f)
			tot[k] = t
	for f in tot:
		if not (tot[f] is Array):
			print("  %s %.1f" % [f, float(tot[f]) / n])
			continue
		var t: Array = tot[f]
		print("%s army %d income %d regions %.1f buildings %.1f gold %d upkeep %d" % [f, t[0] / n, t[1] / n, float(t[2]) / n, float(t[3]) / n, t[4] / n, t[5] / n])
	quit()
