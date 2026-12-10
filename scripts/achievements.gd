class_name Achievements
extends RefCounted
## ACHIEVEMENTS (owner 2026-11-29 "Keep all 29 achievements"; the plan docs/steam_achievements.md, the build
## docs/achievements.md). 29 hard ones, no freebies. Kept in user://achievements.json, apart from the saves and the
## campaign's progress (a new campaign never takes them away). Same list in every build; the Steam build also tells
## Steam (GodotSteam: setAchievement + storeStats; unlocks made offline are pushed at the next start).
##
## Only REAL games count: a human player against a computer or a human. Never in a demo (computers only), a replay,
## the map editor, the sandbox, an online spectator's view, a study or test tool, or with any command-line switch on
## (they change the rules: tools pass them). The rules themselves are pure functions of a summary (judge_match,
## judge_mission, judge_ww, judge_tour) so tools/test_achievements.gd can force every situation.

const PATH := "user://achievements.json"
## (tests write elsewhere)
static var path := PATH
## (tests: the command line to judge instead of the real one; null = the real one)
static var test_args = null
## (tests: no banner, no sound)
static var quiet := false

static var _d: Dictionary = {}
static var _loaded := false
static var _steam_pushed := false

## Colours of the badges (the factions' own, owner 2026-11-04: Crown purple, Clockwork red, Brood green).
const COL := {"crown": Color("#7a3fb0"), "clockwork": Color("#b8362a"), "brood": Color("#4f8a2a"),
	"gold": Color("#a7802e"), "camp": Color("#6b4a2a"), "war": Color("#2f5d7a"), "online": Color("#2c6f6a"),
	"night": Color("#33304a")}

## The list, in the plan's order. glyph: what the stand-in badge shows; col: its colour; goal: a count shown as
## progress (0: none). Names and texts are English keys (translated in tools/i18n/achievements.txt).
const LIST := [
	{"id": "iron_crown", "name": "The Iron Crown", "glyph": "IRON", "col": "crown", "goal": 0,
		"text": "Finish every mission of the campaign on HARD in IRONMAN."},
	{"id": "every_road", "name": "Every Road Taken", "glyph": "ALL", "col": "camp", "goal": 0,
		"text": "See all the campaign's pictures. They hang on different choices, versions and sides."},
	{"id": "two_fires", "name": "Between Two Fires, Twice", "glyph": "II", "col": "camp", "goal": 4,
		"text": "Win the Siege of Concórdia and the Jungle Front in both their FRESH and GROWN versions."},
	{"id": "not_how", "name": "That Is Not How It Went", "glyph": "?!", "col": "clockwork", "goal": 0,
		"text": "Win a mirror mission the King says never happened (the Fürth Line as the Machine, the Specimens as the creatures), on HARD."},
	{"id": "none_left", "name": "Not One Left Behind", "glyph": "XIII", "col": "clockwork", "goal": 0,
		"text": "In the Thirteenth Hour, bring every townsman out of Nuremberg and Jakob's drawings with them, on HARD."},
	{"id": "quay", "name": "Thirty Seconds at the Quay", "glyph": "30", "col": "crown", "goal": 0,
		"text": "In Paris, take Varenne before he reaches the boat, without burning Notre-Dame, on HARD."},
	{"id": "no_stone", "name": "No Stone Thrown", "glyph": "1/2", "col": "clockwork", "goal": 0,
		"text": "In the City of Gears, hold the night without striking a single townsman and with the valley's temper never past half."},
	{"id": "softly", "name": "Walk Softly", "glyph": "Zz", "col": "brood", "goal": 0,
		"text": "In the Specimens, cage every young creature and take the eggs without waking the nest once."},
	{"id": "rome_holds", "name": "Rome Holds", "glyph": "SPQR", "col": "crown", "goal": 0,
		"text": "Win the last mission by HOLDING ROME on HARD."},
	{"id": "nine_thrones", "name": "Nine Thrones", "glyph": "IX", "col": "gold", "goal": 9,
		"text": "Beat the HARD OPTIMAL computer with every faction against every faction: all nine matchups."},
	{"id": "two_v_one", "name": "Two Against One", "glyph": "1:2", "col": "gold", "goal": 0,
		"text": "Win a 1 v 2 against two HARD computers."},
	{"id": "no_building", "name": "Not a Stone Lost", "glyph": "0", "col": "gold", "goal": 0,
		"text": "Beat the HARD computer without losing a single building."},
	{"id": "queen", "name": "Kill the Queen", "glyph": "9:00", "col": "brood", "goal": 0,
		"text": "Beat a HARD Brood computer by killing its Brood Mother before 9:00."},
	{"id": "surrender", "name": "Surrender Accepted", "glyph": "gg", "col": "gold", "goal": 0,
		"text": "Make a HARD computer say gg and leave before 10:00."},
	{"id": "greed", "name": "Greed Is Good", "glyph": "IV", "col": "gold", "goal": 0,
		"text": "Beat the HARD computer with four halls up before your first army unit is trained."},
	{"id": "canister", "name": "Canister!", "glyph": "40", "col": "crown", "goal": 0,
		"text": "Kill 40 enemies with canister shot in one match."},
	{"id": "gun_line", "name": "The Gun Line", "glyph": "X", "col": "crown", "goal": 0,
		"text": "Set your guns before contact in ten separate fights in one match."},
	{"id": "band", "name": "Play Them Home", "glyph": "DRUM", "col": "crown", "goal": 0,
		"text": "Win with a full band (Drummer, Fifer, Piper) that never lost a man, playing a solo in the last fight."},
	{"id": "hydra", "name": "The Hydra", "glyph": "III", "col": "clockwork", "goal": 0,
		"text": "Link a three-headed Brass Serpent and kill 30 enemies with it in one match."},
	{"id": "wound", "name": "Never Run Down", "glyph": "WIND", "col": "clockwork", "goal": 0,
		"text": "Win as the Clockwork without a single unit running out of wind."},
	{"id": "old_man", "name": "The Old Man of the Forest", "glyph": "50", "col": "brood", "goal": 0,
		"text": "As the Brood, have your Tyrant Sire kill 50 enemies in one match and live."},
	{"id": "wasted", "name": "Nothing Wasted", "glyph": "3000", "col": "clockwork", "goal": 0,
		"text": "As the Clockwork, sweep 3,000 cogs of wrecks with Great Winders in one match."},
	{"id": "dry_powder", "name": "Dry Powder", "glyph": "DRY", "col": "crown", "goal": 0,
		"text": "As the Crown, win without a single musket man ever standing empty of powder."},
	{"id": "world_ours", "name": "The World Is Ours", "glyph": "3", "col": "war", "goal": 3,
		"text": "Win a three-side World War on HARD by taking both enemy capitals, once with each faction."},
	{"id": "no_capital", "name": "Not One Capital", "glyph": "HOME", "col": "war", "goal": 0,
		"text": "Win a three-side World War on HARD without ever losing a region you started with."},
	{"id": "losers", "name": "From the Losers' Bracket", "glyph": "L", "col": "online", "goal": 0,
		"text": "Win a double-elimination tournament of 8 or more human players after losing a match on the way."},
	{"id": "banners", "name": "Three Banners", "glyph": "III", "col": "online", "goal": 15,
		"text": "Win online against human players with all three factions, five wins each."},
	{"id": "last_stroke", "name": "The Last Stroke", "glyph": "XIII", "col": "night", "goal": 0, "hidden": true,
		"text": "In the Thirteenth Hour, still be holding the west gate with Hollweg alive when the countdown reaches its very last second."},
	{"id": "kings_pipe", "name": "The King's Pipe", "glyph": "REX", "col": "night", "goal": 15, "hidden": true,
		"text": "Hear every one of the King's corrections: win every mission's mistaken version, the side the King says it did not go that way."},
]

## THE KING'S CORRECTIONS (29): the missions whose other side's ending has the King say "that is not how it went"
## (a line with who "king" in that side's ending), and that side. Read from the mission files when this was built.
const KINGS := {"a01_presses": ["assembly"], "a02_furth": ["machine"], "a03_plateau": ["nest"],
	"a05_specimens": ["creatures"], "a06_barricades": ["assembly"], "a07_council": ["creatures", "automata"],
	"d01_minas": ["conspiracy"], "d02_exodus": ["commissary"], "d04_concordia": ["valley"], "d05_aldeia": ["swarm"],
	"d08_rivers": ["swarm"], "d09_crossroads": ["creatures", "automata"], "d10_jungle": ["swarm"], "d11_siege": ["city"],
	"e01_brazil": ["fire"]}

const HARD := 2          # (Main.LEVELS: easy 0, normal 1, hard 2, brutal 3)
const TOUGH_CLOCK := 600.0     # (20, 23: a win of at least 10:00 against HARD computers or people)


static func entry(id: String) -> Dictionary:
	for e in LIST:
		if e["id"] == id:
			return e
	return {}


# ------------------------------------------------------------------ the file

static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_d = {"v": 1, "unlocked": {}, "prog": {}}
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var x: Variant = JSON.parse_string(f.get_as_text())
			if x is Dictionary:
				_d.merge(x, true)
	if not _d["unlocked"] is Dictionary:
		_d["unlocked"] = {}
	if not _d["prog"] is Dictionary:
		_d["prog"] = {}


static func _save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_d, "\t"))


## (tests) forget what was read and read `p` next time.
static func reset_for_test(p: String) -> void:
	path = p
	_loaded = false
	_d = {}
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


static func unlocked(id: String) -> bool:
	_load()
	return (_d["unlocked"] as Dictionary).has(id)


## When it was earned (unix seconds), 0 if not.
static func earned_at(id: String) -> int:
	_load()
	return int((_d["unlocked"] as Dictionary).get(id, 0))


static func earned_count() -> int:
	_load()
	return (_d["unlocked"] as Dictionary).size()


static func prog(key: String, default: Variant) -> Variant:
	_load()
	return _d["prog"].get(key, default)


static func _set_prog(key: String, v: Variant) -> void:
	_load()
	_d["prog"][key] = v
	_save()


## Add `item` to a progress list once (true when it was new).
static func _add_to(key: String, item: String) -> bool:
	var l: Array = prog(key, [])
	if l.has(item):
		return false
	l.append(item)
	l.sort()
	_set_prog(key, l)
	return true


## [have, goal] for the page, or [] when the achievement has no count.
static func progress(id: String) -> Array:
	match id:
		"iron_crown":
			var ids := campaign_ids()
			var n := 0
			var have: Array = prog("iron", [])
			for m in ids:
				if have.has(m):
					n += 1
			return [n, ids.size()]
		"every_road":
			return [StillGallery.seen_count(), StillGallery.all().size()]
		"two_fires":
			return [(prog("two_fires", []) as Array).size(), 4]
		"nine_thrones":
			return [(prog("nine", []) as Array).size(), 9]
		"world_ours":
			return [(prog("world", []) as Array).size(), 3]
		"banners":
			var b: Dictionary = prog("banners", {})
			var n := 0
			for f in ["crown", "clockwork", "brood"]:
				n += mini(5, int(b.get(f, 0)))
			return [n, 15]
		"kings_pipe":
			var n := 0
			for m in KINGS:
				for s in KINGS[m]:
					if (prog("kings", []) as Array).has(m + ":" + s):
						n += 1
						break
			return [n, KINGS.size()]
	return []


static func unlock(id: String) -> bool:
	_load()
	if entry(id).is_empty() or unlocked(id):
		return false
	_d["unlocked"][id] = int(Time.get_unix_time_from_system())
	_save()
	_steam_set(id)
	if not quiet:
		_announce(id)
	return true


# ------------------------------------------------------------------ Steam (the Steam build only)

## The Steam API name of an achievement (set the same in Steamworks: docs/achievements.md).
static func steam_name(id: String) -> String:
	return "ACH_" + id.to_upper()


static func _steam() -> Object:
	return Engine.get_singleton("Steam") if Engine.has_singleton("Steam") else null


static func _steam_set(id: String) -> void:
	var st := _steam()
	if st == null or not st.has_method("setAchievement"):
		return
	st.call("setAchievement", steam_name(id))
	if st.has_method("storeStats"):
		st.call("storeStats")


## At the game's start: every unlock made without Steam (offline, another build) is told to Steam now.
static func push_to_steam() -> void:
	if _steam_pushed:
		return
	_steam_pushed = true
	var st := _steam()
	if st == null or not st.has_method("setAchievement"):
		return
	_load()
	for id in _d["unlocked"]:
		var have := false
		if st.has_method("getAchievement"):
			var r: Variant = st.call("getAchievement", steam_name(id))
			have = bool(r.get("achieved", false)) if r is Dictionary else bool(r)
		if not have:
			st.call("setAchievement", steam_name(id))
	if st.has_method("storeStats"):
		st.call("storeStats")


# ------------------------------------------------------------------ the banner

static var _toasts: Array = []
static var _layer: CanvasLayer = null


static func _announce(id: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	Sfx.play_any(["ui/achievement", "ui/open_panel"])
	_toasts.append(id)
	if _toasts.size() == 1:
		_show_next.call_deferred()


static func _show_next() -> void:
	if _toasts.is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.layer = 120
		_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child(_layer)
	var id: String = _toasts[0]
	var e := entry(id)
	var p := PanelContainer.new()
	p.name = "AchievementBanner"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.055, 0.04, 0.94)
	sb.border_color = UiStyle.TRIM
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var badge := AchBadge.new()
	badge.id = id
	badge.custom_minimum_size = Vector2(64, 64)
	h.add_child(badge)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(UiStyle.text(Loc.t("ACHIEVEMENT EARNED"), 14, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiStyle.text(Loc.t(String(e.get("name", id))), 22, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cc.add_child(p)
	cc.position.y = -100.0
	var tw := cc.create_tween()
	tw.tween_property(cc, "position:y", 56.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(4.0)
	tw.tween_property(cc, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		cc.queue_free()
		_toasts.pop_front()
		_show_next())


# ------------------------------------------------------------------ is this a real game?

## A command-line switch is on (study and test tools pass them; they change the rules). The ranked DEV sign-in is
## allowed (a test server's identity, not a rule).
static func cheats() -> bool:
	var args: Array = test_args if test_args != null else Array(OS.get_cmdline_user_args())
	for a in args:
		var s := String(a)
		if s == "ranked_dev" or s.begins_with("dev_sid:") or s.begins_with("dev_name:"):
			continue
		return true
	return false


## The match counts at all: a person plays one side of it (no demo, replay, editor, sandbox, spectator, dedicated host,
## switches). An online guest's game (a puppet) counts: it shows the host's real match.
static func real_game(g) -> bool:
	if g == null or not is_instance_valid(g):
		return false
	if g.demo or g.replay != null or g.edit_mode or g.sandbox or g.net_watch or g.dedicated:
		return false
	if g.puppet and g.net == null:
		return false
	if g.mission != null and g.mission.watch_start:
		return false      # (campaign-watch: a mission begun with WATCH: the computer plays it)
	return not cheats()


## The match's tracker (a Dictionary on the game) or {} when this match doesn't count.
static func _tr(g) -> Dictionary:
	if g == null or not g.has_meta("ach"):
		return {}
	if g.get("mission") != null and g.mission.autopilot:
		return {}         # (campaign-watch: nothing the computer does while it has the side counts)
	return g.get_meta("ach")


## Main.start, once the computers are made: who plays, and the tracker. `kind`: "skirmish", "online", "ww", "mission".
static func match_started(g, cfg: Dictionary, slots: Array, kind: String) -> void:
	if not real_game(g):
		return
	var foes: Array = []
	var allies := 0
	for t in g.n_players():
		if t == g.human:
			continue
		var who := String(slots[t].get("who", "")) if t < slots.size() else ""
		var lvl := -1
		var plan := ""
		for ai in g.ais:
			if ai.team == t:
				lvl = ai.difficulty
				plan = ai.plan_key()
		var person := who == "you" or who == "remote"
		if g.hostile(t, g.human):
			foes.append({"t": t, "faction": g.faction_of(t), "level": lvl, "plan": plan, "human": person})
		elif g.allied(t, g.human):
			allies += 1
	var tr := {"kind": kind, "faction": g.faction_of(g.human), "foes": foes, "allies": allies,
		"key": "%s|%s|%s" % [str(cfg.get("seed", 0)), String(g.map_id), g.faction_of(g.human)],
		"bld_lost": 0, "canister": 0, "hydra": 0, "band_dead": 0, "solo_t": -1.0, "run_down": false, "dry": false,
		"swept": 0, "queen_t": -1.0, "halls_first": -1, "army_seen": false, "resigned": [], "gun_fights": 0,
		"cmax": {}, "resumed": cfg.has("resume"), "_t": 0.0}
	# a CONTINUED match (CONTINUE, a phone that put the game away) picks up the counts it had (kept in the file)
	if cfg.has("resume"):
		var kept: Dictionary = prog("live", {})
		if String(kept.get("key", "")) == tr["key"]:
			for k in kept:
				if tr.has(k) and k != "foes":
					tr[k] = kept[k]
			tr["resumed"] = false
	g.set_meta("ach", tr)


## Every tick of a counted match (Game._tick_game): the gun line's fights, a mission's counters at their highest,
## and the counts kept to the file every 20 s (a continued match goes on from them).
static func tick(g, delta: float) -> void:
	var tr := _tr(g)
	if tr.is_empty():
		return
	tr["_t"] = float(tr["_t"]) + delta
	if float(tr["_t"]) < 0.5:
		return
	tr["_t"] = 0.0
	if g.mission != null:
		for cn in g.mission.counters:
			tr["cmax"][cn] = maxi(int(tr["cmax"].get(cn, -999999)), int(g.mission.counters[cn]))
		return
	if String(tr["faction"]) == "crown":
		_gun_tick(g, tr)
	if fmod(g.clock, 20.0) < 0.55 and not bool(tr["resumed"]):
		var keep := tr.duplicate(true)
		keep.erase("fight")
		keep.erase("foes")
		keep.erase("_t")
		_set_prog("live", keep)


## THE GUN LINE (17): the Crown computer's own count of a fight (AICrownGuns), for the player. A fight begins when an
## armed enemy he can see comes within 260 px of one of his soldiers (not a gun or a rider); every gun of his within
## 1,000 px of that place is one of its guns. It counts when it had at least one gun, EVERY one of them was already
## SET (unlimbered) at that first contact, at least one fired in its first 10 s, and it was a real fight (60 or more
## of value killed and lost). It is over after 20 s with no contact there.
static func _gun_tick(g, tr: Dictionary) -> void:
	var team: int = g.human
	var army: Array = g.army(team)
	var hit := Vector2.INF
	for u in army:
		if u.dead or u.off_field or u.is_worker() or not u.has_attack() or u.is_air() or u.aboard != null:
			continue
		if AICrownLine.is_gun(u) or u.is_mounted():
			continue
		for o in g.units_near(u.position, AICrownGuns.CONTACT):
			if o.dead or o.off_field or not g.hostile(o.team, team) or o.is_worker() or not o.has_attack():
				continue
			if not g.is_visible_to(team, o.position):
				continue
			hit = (u.position + o.position) * 0.5
			break
		if hit != Vector2.INF:
			break
	var cur: Dictionary = tr.get("fight", {})
	if not cur.is_empty():
		if hit != Vector2.INF and hit.distance_to(cur["p"]) < AICrownGuns.SAME:
			cur["last"] = g.clock
		if g.clock - float(cur["last"]) > AICrownGuns.QUIET or (hit != Vector2.INF and hit.distance_to(cur["p"]) >= AICrownGuns.SAME):
			_gun_end(g, tr, cur)
			cur = {}
	if cur.is_empty() and hit != Vector2.INF:
		var guns: Array = []
		var set_n := 0
		for u in army:
			if u.dead or u.off_field or u.aboard != null or not AICrownLine.is_gun(u):
				continue
			if u.position.distance_to(hit) < AICrownGuns.NEAR_GUN:
				guns.append(u)
				if u.tesla_mode == "deployed":
					set_n += 1
		cur = {"t0": g.clock, "p": hit, "last": g.clock, "guns": guns, "set": set_n,
			"k0": float(g.stats[team]["value_killed"]), "l0": _lost_value(g, team)}
	tr["fight"] = cur


static func _lost_value(g, team: int) -> float:
	var v := 0.0
	for t in g.enemies_of(team):
		v += float(g.stats[t]["value_killed"])
	return v


static func _gun_end(g, tr: Dictionary, cur: Dictionary) -> void:
	var guns: Array = cur["guns"]
	if guns.is_empty() or int(cur["set"]) < guns.size():
		return
	var fired := false
	for gun in guns:
		if is_instance_valid(gun) and float(gun.fired_t) >= float(cur["t0"]) - 0.5 and float(gun.fired_t) <= float(cur["t0"]) + AICrownGuns.FIRST:
			fired = true
	var k: float = float(g.stats[g.human]["value_killed"]) - float(cur["k0"])
	var l: float = _lost_value(g, g.human) - float(cur["l0"])
	if fired and k + l >= 60.0:
		tr["gun_fights"] = int(tr["gun_fights"]) + 1


# ------------------------------------------------------------------ the hooks inside a match

## Game.on_unit_died: a unit died (`hitter`: the one that dealt the last blow).
static func unit_died(g, u, hitter) -> void:
	var tr := _tr(g)
	if tr.is_empty():
		return
	var me: int = g.human
	if u.team == me:
		if MarchingBand.is_musician(u):
			tr["band_dead"] = int(tr["band_dead"]) + 1
		if g.faction_of(me) == "brood" and g.hostile(u.team, u.last_hit_team) and (BroodNew.rooted(u) or u.kind in [BroodNew.QUEEN, BroodNew.MAW, BroodNew.TURTLE]):
			tr["bld_lost"] = int(tr["bld_lost"]) + 1       # (the Brood's buildings are its rooted creatures)
		return
	if not g.hostile(u.team, me):
		return
	if u.kind == BroodNew.QUEEN and float(tr["queen_t"]) < 0.0 and int(u.last_hit_team) == me:
		tr["queen_t"] = g.clock
	if hitter == null or not is_instance_valid(hitter) or not hitter is Unit or hitter.team != me:
		return
	if hitter.kind == "cannon" and hitter.mode == "canister":
		tr["canister"] = int(tr["canister"]) + 1
	elif hitter.kind == Defs.SERPENT_KIND and BrassSerpent.heads(hitter) >= 3:
		tr["hydra"] = int(tr["hydra"]) + 1


## A building of the player fell (Game, where bld_lost is counted).
static func building_lost(g, b) -> void:
	var tr := _tr(g)
	if not tr.is_empty() and b.team == g.human:
		tr["bld_lost"] = int(tr["bld_lost"]) + 1


## A unit was trained or hatched (Game.spawn_trained, BroodNew._hatch): GREED IS GOOD counts the halls standing
## when the player's first army unit comes out.
static func trained(g, u) -> void:
	var tr := _tr(g)
	if tr.is_empty() or u.team != g.human or bool(tr["army_seen"]) or g.clock < 1.0:
		return
	if u.is_worker() or u.kind in [BroodNew.QUEEN, BroodNew.MAW, BroodNew.TURTLE, "gun_crewman", "horse"]:
		return
	tr["army_seen"] = true
	tr["halls_first"] = halls_up(g, g.human)


## The halls a side has up: Town Halls / Clocktowers built; for the Brood (no buildings) the Brood Mother and every
## rooted Mound Turtle.
static func halls_up(g, t: int) -> int:
	if g.faction_of(t) == "brood":
		var n := 0
		for u in g.units:
			if u.team == t and not u.dead and (u.kind == BroodNew.QUEEN or (u.kind == BroodNew.TURTLE and BroodNew.rooted(u))):
				n += 1
		return n
	return g.halls_of(t).size()


## Unit (Clockwork wind): a unit of the player stands run down.
static func run_down(u) -> void:
	var tr := _tr(u.game)
	if not tr.is_empty() and u.team == u.game.human:
		tr["run_down"] = true


## Game.out_of_powder / arm_recruit: a musket man of the player stands empty of powder.
static func dry(g, u) -> void:
	var tr := _tr(g)
	if not tr.is_empty() and u.team == g.human:
		tr["dry"] = true


## GreatWinder.take: `n` cogs paid for a swept wreck.
static func swept(u, n: int) -> void:
	var tr := _tr(u.game)
	if not tr.is_empty() and u.team == u.game.human:
		tr["swept"] = int(tr["swept"]) + n


## MarchingBand.solo: a musician of the player plays a solo (counted only from a FULL band).
static func solo(u) -> void:
	var tr := _tr(u.game)
	if not tr.is_empty() and u.team == u.game.human and MarchingBand.in_band(u):
		tr["solo_t"] = u.game.clock


## AI._resign: a computer leaves after its gg.
static func resigned(g, ai) -> void:
	var tr := _tr(g)
	if not tr.is_empty():
		(tr["resigned"] as Array).append({"level": ai.difficulty, "clock": g.clock})


# ------------------------------------------------------------------ the end of a match

## Main._on_end, before anything else: the match's summary, judged.
static func match_end(g, winner: int) -> void:
	var tr := _tr(g)
	if tr.is_empty() or g.mission != null:
		return
	if tr.has("fight") and not (tr["fight"] as Dictionary).is_empty():
		_gun_end(g, tr, tr["fight"])
		tr["fight"] = {}
	var me: int = g.human
	var tyrant := 0
	for u in g.units:
		if u.team == me and not u.dead and u.kind == BroodNew.FATHER:
			tyrant = maxi(tyrant, int(u.kills))
	var s := tr.duplicate(true)
	s.erase("fight")
	s["won"] = winner >= 0 and g.allied(winner, me)
	s["clock"] = g.clock
	s["tyrant"] = tyrant
	s["dry"] = bool(tr["dry"]) or int(g.stats[me].get("dry_out", 0)) > 0
	s["lost_peers"] = g.net != null and g.net.get("lost_peers") is Dictionary and not (g.net.lost_peers as Dictionary).is_empty()
	s["live"] = real_game(g)
	s["puppet"] = g.puppet          # (an online guest only shows the host's match: its own counts are not whole)
	g.remove_meta("ach")
	_set_prog("live", {})
	record_match(s)


## Apply a match summary: progress and unlocks (tests call it with forged summaries).
static func record_match(s: Dictionary) -> Array:
	var got: Array = []
	if not bool(s.get("live", false)):
		return got
	var r := judge_match(s)
	if String(r.get("nine", "")) != "":
		_add_to("nine", r["nine"])
	if (prog("nine", []) as Array).size() >= 9 and unlock("nine_thrones"):
		got.append("nine_thrones")
	if String(r.get("banner", "")) != "":
		var b: Dictionary = prog("banners", {})
		b[r["banner"]] = int(b.get(r["banner"], 0)) + 1
		_set_prog("banners", b)
	var bn: Dictionary = prog("banners", {})
	if int(bn.get("crown", 0)) >= 5 and int(bn.get("clockwork", 0)) >= 5 and int(bn.get("brood", 0)) >= 5 and unlock("banners"):
		got.append("banners")
	for id in r["unlock"]:
		if unlock(id):
			got.append(id)
	return got


## THE RULES of a match (pure): {"unlock": [ids], "nine": "mine>theirs" or "", "banner": faction or ""}.
static func judge_match(s: Dictionary) -> Dictionary:
	var out := {"unlock": [], "nine": "", "banner": ""}
	if not bool(s.get("won", false)) or bool(s.get("resumed", false)):
		return out
	var kind := String(s.get("kind", ""))
	var fac := String(s.get("faction", ""))
	var foes: Array = s.get("foes", [])
	if foes.is_empty():
		return out
	var clock := float(s.get("clock", 0.0))
	var all_hard := true
	var all_people := true
	for f in foes:
		if bool(f["human"]) or int(f["level"]) < HARD:
			all_hard = false
		if not bool(f["human"]):
			all_people = false
	var u: Array = out["unlock"]
	var allies := int(s.get("allies", 0))
	if kind == "skirmish" and all_hard:
		if foes.size() == 1 and allies == 0 and String(foes[0]["plan"]) == "optimal":
			out["nine"] = fac + ">" + String(foes[0]["faction"])
		if foes.size() == 2 and allies == 0:
			u.append("two_v_one")
		if int(s.get("bld_lost", 1)) == 0:
			u.append("no_building")
		var qt := float(s.get("queen_t", -1.0))
		if qt >= 0.0 and qt < 540.0 and foes.any(func(f) -> bool: return String(f["faction"]) == "brood"):
			u.append("queen")
		for rz in s.get("resigned", []):
			if int(rz["level"]) >= HARD and float(rz["clock"]) < 600.0:
				u.append("surrender")
				break
		if int(s.get("halls_first", -1)) >= 4:
			u.append("greed")
	if kind == "online" and all_people and not bool(s.get("lost_peers", false)):
		out["banner"] = fac
	if kind in ["skirmish", "online", "ww"] and not bool(s.get("puppet", false)):
		var tough := all_hard or all_people
		if int(s.get("canister", 0)) >= 40:
			u.append("canister")
		if int(s.get("gun_fights", 0)) >= 10:
			u.append("gun_line")
		if int(s.get("band_dead", 1)) == 0 and float(s.get("solo_t", -1.0)) >= 0.0 and clock - float(s["solo_t"]) <= 60.0:
			u.append("band")
		if int(s.get("hydra", 0)) >= 30:
			u.append("hydra")
		if fac == "clockwork" and tough and clock >= TOUGH_CLOCK and not bool(s.get("run_down", true)):
			u.append("wound")
		if fac == "brood" and int(s.get("tyrant", 0)) >= 50:
			u.append("old_man")
		if fac == "clockwork" and int(s.get("swept", 0)) >= 3000:
			u.append("wasted")
		if fac == "crown" and tough and clock >= TOUGH_CLOCK and not bool(s.get("dry", true)):
			u.append("dry_powder")
	return out


# ------------------------------------------------------------------ the campaign

## The campaign's missions (every storyline's, not the lessons'): THE IRON CROWN wants them all.
static func campaign_ids() -> Array:
	var out: Array = []
	for m in Campaign.mission_ids():
		if not String(m).begins_with("t") and not out.has(m):
			out.append(m)
	return out


## CampaignMenu.mission_end, once the result is recorded.
static func mission_end(g, run, won: bool) -> void:
	if not real_game(g) or g.puppet or run == null or bool(run.data.get("tutorial", false)):
		return
	var tr := _tr(g)
	var cmax: Dictionary = tr.get("cmax", {}) if not tr.is_empty() else {}
	for cn in run.counters:
		cmax[cn] = maxi(int(cmax.get(cn, -999999)), int(run.counters[cn]))
	var m := {"id": run.id, "mode": run.mode, "side": run.my_side(), "won": won,
		"hard": run.difficulty == "hard" or run.brutal, "ironman": Campaign.ironman(),
		"flags": run.flags.duplicate(true), "counters": run.counters.duplicate(true), "cmax": cmax,
		"fired": run.fired.keys(), "default_side": String(run.data.get("default_side", "")), "live": true}
	g.remove_meta("ach")
	record_mission(m)


static func record_mission(m: Dictionary) -> Array:
	var got: Array = []
	if not bool(m.get("live", false)) or not bool(m.get("won", false)):
		return got
	var id := String(m["id"])
	var r := judge_mission(m)
	if bool(r.get("iron", false)):
		_add_to("iron", id)
	if String(r.get("fires", "")) != "":
		_add_to("two_fires", r["fires"])
	if String(r.get("king", "")) != "":
		_add_to("kings", r["king"])
	var ids := campaign_ids()
	var have: Array = prog("iron", [])
	if not ids.is_empty() and ids.all(func(x) -> bool: return have.has(x)) and unlock("iron_crown"):
		got.append("iron_crown")
	if (prog("two_fires", []) as Array).size() >= 4 and unlock("two_fires"):
		got.append("two_fires")
	if (progress("kings_pipe") as Array)[0] >= KINGS.size() and unlock("kings_pipe"):
		got.append("kings_pipe")
	for a in r["unlock"]:
		if unlock(a):
			got.append(a)
	return got


## THE RULES of a won campaign mission (pure): {"unlock": [ids], "iron": bool, "fires": "d10_jungle:fresh" or "",
## "king": "<mission>:<side>" or ""}. Flags, counters and the triggers fired are read as the mission files set them.
static func judge_mission(m: Dictionary) -> Dictionary:
	var out := {"unlock": [], "iron": false, "fires": "", "king": ""}
	if not bool(m.get("won", false)):
		return out
	var id := String(m["id"])
	var side := String(m.get("side", ""))
	var hard := bool(m.get("hard", false))
	var fl: Dictionary = m.get("flags", {})
	var cn: Dictionary = m.get("counters", {})
	var cmax: Dictionary = m.get("cmax", {})
	var fired: Array = m.get("fired", [])
	var u: Array = out["unlock"]
	out["iron"] = hard and bool(m.get("ironman", false))
	if id in ["d10_jungle", "d11_siege"] and String(fl.get("version", "")) in ["fresh", "grown"]:
		out["fires"] = id + ":" + String(fl["version"])
	if KINGS.has(id) and side in KINGS[id]:
		out["king"] = id + ":" + side
	match id:
		"a02_furth":
			if side == "machine" and hard:
				u.append("not_how")
		"a05_specimens":
			if side == "creatures" and hard:
				u.append("not_how")
			if side == "expedition" and String(fl.get("cages", "")) == "all" and String(fl.get("eggs", "")) == "taken" \
					and fired.has("softly_kept") and not fired.has("woke_early"):
				u.append("softly")
		"c01_thirteenth":
			if side == "guild":
				if hard and int(cn.get("townsfolk", 0)) > 0 and int(cn.get("saved", 0)) >= int(cn.get("townsfolk", 0)) \
						and String(fl.get("drawings", "")) == "taken" and String(fl.get("jakob", "")) == "alive":
					u.append("none_left")
				if fired.has("stroke"):
					u.append("last_stroke")
		"a06_barricades":
			if side == "crown" and hard and not fired.has("at_quay") and String(fl.get("varenne", "")) != "escaped" \
					and not fired.any(func(f) -> bool: return String(f).begins_with("nd_fire") or String(f) == "nd_hurt"):
				u.append("quay")
		"d04_concordia":
			var top := int(cn.get("temper_top", cmax.get("temper_top", 0)))
			if side == "guild" and top > 0 and String(fl.get("colonists", "")) != "fought" and not fired.has("boil") \
					and int(cmax.get("temper", cn.get("temper", 0))) * 2 <= top and int(cmax.get("struck", 0)) <= 0:
				u.append("no_stone")
	if String(fl.get("ending", "")) == "rome_holds" and hard:
		u.append("rome_holds")
	return out


## StillGallery.mark: every campaign picture seen?
static func check_stills() -> void:
	if cheats():
		return
	var n := StillGallery.all().size()
	if n > 0 and StillGallery.seen_count() >= n:
		unlock("every_road")


# ------------------------------------------------------------------ the World War

## WWWar.check_win, once a winner is set.
static func ww_over(w) -> void:
	if cheats():
		return
	record_ww(ww_summary(w))


static func ww_summary(w) -> Dictionary:
	var d: Dictionary = w.d
	var order: Array = d["order"]
	var humans: Array = []
	var hard := true
	for f in order:
		var who := String(d["factions"][f]["who"])
		if who == "you":
			humans.append(f)
		elif who != "hard":
			hard = false
	var left: Array = order.filter(func(f) -> bool: return not bool(d["factions"][f].get("out", false)))
	return {"sides": order.size(), "humans": humans, "hard": hard, "winner": String(d["winner"]),
		"by_capitals": left.size() == 1, "fell_by": d.get("fell_by", {}), "home_lost": d.get("home_lost", {}),
		"has_home": d.has("home"), "order": order, "live": true}


static func record_ww(s: Dictionary) -> Array:
	var got: Array = []
	if not bool(s.get("live", false)):
		return got
	var r := judge_ww(s)
	if String(r.get("world", "")) != "":
		_add_to("world", r["world"])
	if (prog("world", []) as Array).size() >= 3 and unlock("world_ours"):
		got.append("world_ours")
	for a in r["unlock"]:
		if unlock(a):
			got.append(a)
	return got


## THE RULES of a finished World War (pure): {"unlock": [ids], "world": faction or ""}.
static func judge_ww(s: Dictionary) -> Dictionary:
	var out := {"unlock": [], "world": ""}
	var win := String(s.get("winner", ""))
	var humans: Array = s.get("humans", [])
	if int(s.get("sides", 0)) != 3 or humans.size() != 1 or win != humans[0] or not bool(s.get("hard", false)):
		return out
	if bool(s.get("by_capitals", false)):
		var both := true
		for f in s.get("order", []):
			if f != win and String((s.get("fell_by", {}) as Dictionary).get(f, "")) != win:
				both = false
		if both:
			out["world"] = win
	if bool(s.get("has_home", false)) and not bool((s.get("home_lost", {}) as Dictionary).get(win, false)):
		(out["unlock"] as Array).append("no_capital")
	return out


# ------------------------------------------------------------------ tournaments

## TournamentPage._champion: a tournament is over. `me` the player's id on this device (-1 none).
static func tour_over(t, me: int) -> void:
	if cheats() or t == null:
		return
	var d: Dictionary = t.d
	var champ := int(d.get("champion", -1))
	var humans := 0
	var all_humans := true
	for p in t.players():
		if t.is_human(p):
			humans += 1
		else:
			all_humans = false
	var lost := false
	for mt in d.get("matches", []):
		if String(mt.get("state", "")) == "done" and not mt.get("skip", false) and not mt.get("bye", false) \
				and int(mt.get("loser", -1)) == champ and not mt.get("walkover", false):
			lost = true
	record_tour({"format": String(d.get("format", "")), "mode": String(d.get("mode", "")), "humans": humans,
		"all_humans": all_humans, "me": me, "champion": champ, "lost": lost, "live": true,
		"tid": String(d.get("id", ""))})


static func record_tour(s: Dictionary) -> Array:
	if not bool(s.get("live", false)):
		return []
	var r := judge_tour(s)
	var got: Array = []
	for a in r["unlock"]:
		if unlock(a):
			got.append(a)
	return got


## THE RULES of a finished tournament (pure).
static func judge_tour(s: Dictionary) -> Dictionary:
	var out := {"unlock": []}
	if String(s["format"]) == "double" and String(s["mode"]) == "online" and bool(s["all_humans"]) \
			and int(s["humans"]) >= 8 and int(s["me"]) >= 0 and int(s["me"]) == int(s["champion"]) and bool(s["lost"]):
		(out["unlock"] as Array).append("losers")
	return out
