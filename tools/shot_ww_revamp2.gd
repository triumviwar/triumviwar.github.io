extends SceneTree
## Pictures of THE OWNER'S NOTES in the world war (docs/world_war_revamp.md, rules version 6): the Brood's Mother and
## Sires on the map, a Sire's walking range, the Brood's region panel (THE MOTHER AND THE SIRES, HATCH CREATURES), an
## army led by a Sire, the Clockwork's region cut off from its chain (the panel and the broken-chain mark), the turn
## summary with it, and the RTS's own icons in the panels and the building browser. The war is "shot_revamp2", removed.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_ww_revamp2.gd -- <outdir> [pc|mobile] [lang]
var main
var out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	Settings.load_all()
	Settings.device = a[1] if a.size() > 1 else "pc"
	Settings.apply()
	if a.size() > 2:
		Loc.set_lang(a[2])
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _snap(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	await create_timer(0.5).timeout
	var dev := String(Settings.device)
	# THE BROOD played by a person: the Mother and the Sires at the Amazon
	var w := WWWar.make({"players": {"crown": "normal", "clockwork": "normal", "brood": "you"}, "seed": 4, "name": "shot_revamp2"})
	w.d["turn"] = (w.d["order"] as Array).find("brood")
	w.d["factions"]["brood"]["gold"] = 3000
	var p := WWPage.show_war(main, w, " ")
	await create_timer(0.6).timeout
	p._close_overlay()
	p._select("", "amazon")
	await create_timer(0.4).timeout
	p.map.focus("amazon", 5.0)
	await _snap("%s_1_brood_leaders_panel" % dev)
	# the Tyrant Sire walks: its range
	var ty := w.leader_by_kind("brood", "tyrant")
	p._select("", "amazon", String(ty["id"]))
	await create_timer(0.3).timeout
	p.map.selected_region = "new_granada"
	await _snap("%s_2_sire_walk_range" % dev, 0.8)
	# it walked to New Granada and hatches there; a Venom Sire leads the army at the Amazon
	w.leader_move(String(ty["id"]), "new_granada")
	w.recruit("new_granada", "brutes")
	var ve := w.leader_by_kind("brood", "venom")
	var home: Dictionary = w.armies_at("amazon", "brood")[0]
	w.lead(String(ve["id"]), String(home["id"]))
	p._select("", "new_granada")
	await create_timer(0.4).timeout
	p.map.focus("new_granada", 5.0)
	await _snap("%s_3_sire_hatches_where_it_stands" % dev)
	p._select("", "amazon")
	await create_timer(0.4).timeout
	p.map.focus("amazon", 5.0)
	await _snap("%s_4_army_led_by_a_sire" % dev)
	# THE CLOCKWORK played by a person: a region cut off from Nuremberg
	var w2 := WWWar.make({"players": {"crown": "normal", "clockwork": "you", "brood": "normal"}, "seed": 4, "name": "shot_revamp2"})
	w2.d["turn"] = (w2.d["order"] as Array).find("clockwork")
	for rid in ["hungary", "constantinople"]:
		w2.d["regions"][rid]["owner"] = "clockwork"
		w2.d["regions"][rid]["tier"] = 2
		w2.d["regions"][rid]["slots"] = [{"b": "light_works", "t": 1}, {"b": "cog_press", "t": 1}]
	for lost in ["vienna", "poland"]:
		w2.d["regions"][lost]["owner"] = "crown"          # (Vienna and Poland lost: the chain to Hungary is cut)
	w2._constructions("clockwork", [])
	p = WWPage.show_war(main, w2, " ")
	await create_timer(0.8).timeout
	await _snap("%s_5_summary_cut_off" % dev, 0.2)
	p._close_overlay()
	p._select("", "hungary")
	await create_timer(0.4).timeout
	p.map.focus("hungary", 5.0)
	await _snap("%s_6_cut_off_panel" % dev)
	p._open_browser("hungary")
	await _snap("%s_7_browser_rts_icons" % dev)
	p._close_overlay()
	WWWar.delete_war("shot_revamp2")
	quit()
