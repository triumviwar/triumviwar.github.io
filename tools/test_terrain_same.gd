extends SceneTree
## The cliff drawing (game.gd _render_ground) must never change the map itself: for every
## named map the height map, cliff cells, ramps and passability (solid) hash to the values
## recorded on main before the cliff work (re-recorded after the tree and rock thinning, which changes `solid`, for the bigger maps of 0.15.0, and for the ramp funnels of 0.15.2 and 0.15.3, and for the straight
## cliff edges beside the ramps of 0.15.4: docs/ramp_funnel.md, and for the map pool remake: docs/map_pool_remake.md;
## the six parity maps kept theirs).
##   godot --headless --script res://tools/test_terrain_same.gd           (checks)
##   godot --headless --script res://tools/test_terrain_same.gd -- record (prints a fresh table)
const HASHES := {
	"ashford_crossing": 11398611767819354,
	"kestrel_rise": 31980136670872705,
	"thornwood_maze": 13832497020945571,
	"redrock_canyon": 32300301303376083,
	"saltmarsh_isles": 40101683104860158,
	"glimmerdeep": 51540519794376706,
	"frostmere": 51652474832947100,
	"cinder_steps": 2240983781091551,
	"hollowfen": 60758310486730044,
	"amberfall_vale": 36706074788920109,
	"cornerhold": 34714677587735753,
	"baobab_kraal": 54443461120808526,
	"glacier_gate": 64347306031247568,
	"mangrove_reach": 18398930121054589,
	"twin_crowns": 57241338116203788,
	"jade_wilds": 27930802882630974,
	"shattered_coast": 41077817467434413,
	"ember_reach": 12610540732520404,
	"whitecap_pass": 37351218369187310,
	"malabar_rains": 45208698614773396,
	"kingsfield": 29192932344664255,
	"pinewall_marches": 43173758143456782,
	"kongo_highveld": 62384153602620597,
	"sundered_realm": 22130424894095145,
	"greenhold": 51164169690776328,
	"highmoor": 29792570675226723,
	"dune_sea": 30316965007391167,
	"frostfang": 3761057170305138,
	"twin_fords": 43165003112666733,
	"ashfall": 51766649943416449,
	"mirewood": 66410409799454828,
	"border_march": 7808045182836453,
	"red_coast": 40147936776044838,
}


func _initialize() -> void:
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(args: Array) -> void:
	var record := args.has("record")
	var fails := 0
	var ids: Array = MapData.NAMED.keys() + MapGen.MAPS.keys()
	for id in ids:
		var n := maxi(MapGen.max_players(id), 2)
		var g := Game.new()
		g.map_id = id
		g.demo = true
		g.rng.seed = 4242
		g.edit_mode = true
		var facs: Array = []
		var sides: Array = []
		for i in n:
			facs.append("crown")
			sides.append(0 if i < n / 2 else 1)
		g.factions = facs
		g.sides = sides
		root.add_child(g)
		await process_frame
		var buf := PackedByteArray()
		buf.append_array(g.height)
		buf.append_array(g.ramp)
		buf.append_array(g.cliff)
		buf.append_array(g.solid)
		var h := hash_bytes(buf)
		if record:
			print('\t"%s": %d,' % [id, h])
		else:
			var ok: bool = HASHES.get(id, -1) == h
			print(("PASS  " if ok else "FAIL  ") + "%s terrain hash %d" % [id, h])
			if not ok:
				fails += 1
		g.queue_free()
		await process_frame
	if not record:
		print("%d failures" % fails)
	quit(1 if fails > 0 else 0)


func hash_bytes(b: PackedByteArray) -> int:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(b)
	var d := c.finish()
	var v := 0
	for i in 7:
		v = (v << 8) | d[i]
	return v
