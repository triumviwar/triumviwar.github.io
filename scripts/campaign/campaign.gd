class_name Campaign
extends RefCounted
## The campaign's data (docs/campaign_engine.md): the chapter list (campaign/campaign.json), the missions
## (campaign/missions/<id>.json), their maps (campaign/maps/<name>.json, the map editor's format, map id
## "campaign:<name>") and the player's progress (the campaign slot's own file, user://campaigns/<slot>/campaign.json:
## CAMPAIGN SLOTS, docs/campaign_slots.md). The running mission is MissionRun.

const DIR := "res://campaign"
## CAMPAIGN SLOTS (campaign-slots, the owner 2026-12-12: "you can't turn the Ironman off when you select it on, maybe we
## need a saving system for the campaign so we can have multiple campaigns up"): SLOTS campaigns side by side, each in
## its own folder user://campaigns/<n>/ with its progress (campaign.json: what was reached and won, the flags and
## choices, the difficulty, IRONMAN, the hub) and its missions' saves (missions/). The slot in use is kept in
## CURRENT_FILE; PROGRESS is always the file of the slot in use (tests and tools read and write it as before).
## The single campaign of older versions (user://campaign.json + user://missions/) is copied into slot 1 the first
## time (MIGRATED marks it done; the old files are left where they were).
const SLOTS := 6
const SLOT_ROOT := "user://campaigns/"
const CURRENT_FILE := "user://campaigns/current.txt"
const MIGRATED := "user://campaigns/migrated.txt"
const LEGACY := "user://campaign.json"
const LEGACY_MISSIONS := "user://missions/"
static var slot := _boot_slot()
static var PROGRESS := slot_file(slot)
const MODES := ["solo", "coop", "versus"]
const MODE_LABEL := {"solo": "SOLO", "coop": "CO-OP", "versus": "VERSUS"}
## A team's "control" per mode: "p1" (the first player: you in solo, the host online), "p2" (the friend online),
## "script" (the mission's triggers move it: no computer player), or "ai:<level>:<plan>" (the normal computer).

static var _cache := {}
## CAMPAIGN DIFFICULTY (act1-engine0, docs/act1_engine0.md): picked on the briefing, kept in the progress file. A mission
## reads it with the {"difficulty": ...} condition and through its "difficulty" multipliers: "clocks" (countdowns the
## player races: longer is easier) and "spawns" (how many units the sides no person plays get).
## BRUTAL (the owner 2026-11-28: "add brutal difficulty, on top of hard the ai cheats"): the mission plays as on HARD
## (its conditions, tables and own HARD numbers read "hard": Campaign.level), the clocks a little shorter and the foes a
## little more (BRUTAL_EXTRA over HARD's), and every computer foe cheats like the skirmish's BRUTAL AI (+50% income).
const DIFFICULTIES := ["easy", "normal", "hard", "brutal"]
const DIFF_LABEL := {"easy": "EASY", "normal": "NORMAL", "hard": "HARD", "brutal": "BRUTAL"}
const DIFF_DEFAULT := {"easy": {"clocks": 1.25, "spawns": 0.75}, "normal": {"clocks": 1.0, "spawns": 1.0},
	"hard": {"clocks": 0.85, "spawns": 1.25}}
const MISSION_LEVELS := ["easy", "normal", "hard"]      # (what a mission may name: BRUTAL plays as "hard")
const BRUTAL_EXTRA := {"clocks": 0.9, "spawns": 1.15}
const BRUTAL_INCOME := 1.5


## The level a mission's own rules read: BRUTAL plays as HARD (its extras come on top).
static func level(d: String) -> String:
	return "hard" if d == "brutal" else d


## Tests and the hub pictures (tools/shot_hub.gd): every storyline opens, so the Clockwork and Brood hubs can be
## looked at before their acts unlock. Never set by the game itself.
static var open_all := false


static func _json(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	var out: Dictionary = d if d is Dictionary else {}
	_cache[path] = out
	return out


static func index() -> Dictionary:
	return _json(DIR + "/campaign.json")


## The storylines (campaign.json "storylines"): each {id, title, about, missions: [ids in order], requires: a mission
## id that opens it ("" or none: open from the start)}. The campaign branches by storylines (e.g. after the prologue,
## one line per hero), and inside a storyline by each mission's "next" (who won).
static func storylines() -> Array:
	return index().get("storylines", [])


## Every mission id, storyline by storyline.
static func mission_ids() -> Array:
	var out: Array = []
	for sl in storylines():
		for id in sl.get("missions", []):
			if not out.has(String(id)):
				out.append(String(id))      # (a crossing, a07, is in all three lines: listed once)
	return out


static func storyline_of(id: String) -> Dictionary:
	for sl in storylines():
		if (sl.get("missions", []) as Array).has(id):
			return sl
	return {}


## Is this storyline open? (Its "requires" mission is done, or it has none.)
static func storyline_open(sl: Dictionary, p: Dictionary = {}) -> bool:
	if open_all:
		return true
	if p.is_empty():
		p = progress()
	var req := String(sl.get("requires", ""))
	return req == "" or (p["done"] as Dictionary).has(req)


## The storylines a finished mission opens (their "requires").
static func opens(id: String) -> Array:
	return storylines().filter(func(sl: Dictionary) -> bool: return String(sl.get("requires", "")) == id)


static func mission(id: String) -> Dictionary:
	var path := "%s/missions/%s.json" % [DIR, id]
	var m := _json(path)
	if m.has("steps") and not m.has("_expanded"):
		expand_steps(m)          # (a TUTORIAL lesson: its steps become lines, tasks and triggers: docs/tutorial.md)
	return m


## A lesson's STEPS (docs/tutorial.md) written out as the engine's own parts, once, in place: each step's lines
## (inline texts get ids "<step>_<n>"), its task (an objective of kind "manual" with "task": true, hidden until the
## step starts), and two triggers: "start_<step>" (after the step before it is done: says the lines, shows the task,
## points, runs its "do", and marks the camera, the counts and the noted actions so its wait is measured from here)
## and "done_<step>" (its "wait" holds: the task is ticked, the pointer goes, "then" runs). After the last step the
## lesson is won ("steps_end": "win", the default) or the match goes on to its normal end ("").
static func expand_steps(m: Dictionary) -> void:
	m["_expanded"] = true
	var side := String(m.get("tutorial_side", ""))
	if side == "":
		side = String((m.get("sides", [{}]) as Array)[0].get("id", ""))
	var teacher := String(m.get("teacher", "teacher"))
	if not m.has("lines"):
		m["lines"] = {}
	if not m.has("objectives"):
		m["objectives"] = []
	if not m.has("triggers"):
		m["triggers"] = []
	var steps: Array = m["steps"]
	var prev := ""
	for i in steps.size():
		var st: Dictionary = steps[i]
		var sid := String(st.get("id", "s%d" % i))
		var ids: Array = []
		var n := 0
		for ln in st.get("say", []):
			if ln is String and (m["lines"] as Dictionary).has(ln):
				ids.append(ln)
				continue
			n += 1
			var lid := "%s_%d" % [sid, n]
			var e := {"who": String(st.get("who", teacher))}
			if ln is Dictionary:
				e["text"] = String(ln.get("pc", ln.get("text", "")))
				if ln.has("phone"):
					e["phone"] = String(ln["phone"])
			else:
				e["text"] = String(ln)
			m["lines"][lid] = e
			ids.append(lid)
		var start_do: Array = [{"mark": true}]
		if not ids.is_empty():
			start_do.append({"say": ids})
		if st.has("task"):
			var tk: Variant = st["task"]
			var o := {"id": "task_" + sid, "side": side, "kind": "manual", "primary": false, "task": true, "hidden": true,
				"text": String(tk.get("pc", tk.get("text", ""))) if tk is Dictionary else String(tk)}
			if tk is Dictionary and tk.has("phone"):
				o["phone"] = String(tk["phone"])
			m["objectives"].append(o)
			start_do.append({"objective": {"id": "task_" + sid, "set": "active"}})
		start_do.append({"point": st.get("point", {})})
		start_do.append_array(st.get("do", []))
		var when: Dictionary = {"fired": "done_" + prev} if prev != "" else {"time": 0.5}
		m["triggers"].append({"id": "start_" + sid, "when": when, "delay": float(st.get("delay", 0.5 if prev == "" else 1.0)), "do": start_do, "step": sid})
		var wait: Variant = st.get("wait", {"talked": true})
		var done_do: Array = [{"point": {}}]
		if st.has("task"):
			done_do.append({"objective": {"id": "task_" + sid, "set": "done"}})
		done_do.append_array(st.get("then", []))
		m["triggers"].append({"id": "done_" + sid, "when": {"all": [{"fired": "start_" + sid}, wait]}, "delay": float(st.get("after", 0.6)), "do": done_do})
		prev = sid
	if prev != "" and String(m.get("steps_end", "win")) == "win":
		m["triggers"].append({"id": "lesson_won", "when": {"fired": "done_" + prev}, "delay": 1.5, "do": [{"win": side}]})


static func map_data(name: String) -> Dictionary:
	return _json("%s/maps/%s.json" % [DIR, name])


static func modes_of(m: Dictionary) -> Array:
	return (m.get("modes", ["solo"]) as Array).filter(func(x) -> bool: return MODES.has(String(x)))


static func side_ids(m: Dictionary) -> Array:
	return (m.get("sides", []) as Array).map(func(s: Dictionary) -> String: return String(s["id"]))


static func side_index(m: Dictionary, side_id: String) -> int:
	return side_ids(m).find(side_id)


static func side_name(m: Dictionary, side_id: String) -> String:
	for s in m.get("sides", []):
		if String(s["id"]) == side_id:
			return String(s.get("name", side_id))
	return side_id


static func control_of(team: Dictionary, mode: String, pick := "", m: Dictionary = {}) -> String:
	var c: Variant = team.get("control", "script")
	var out := String((c as Dictionary).get(mode, "script")) if c is Dictionary else String(c)
	# THE VERSUS PICK (a07): in versus the friend's seat (p2) goes to ONE of the mission's "versus_pick" sides; the
	# other picked sides' p2 teams are scripted. `pick` "" = the first of them.
	if mode == "versus" and out == "p2" and not m.is_empty() and not versus_picks(m).is_empty():
		var pk := pick if versus_picks(m).has(pick) else String(versus_picks(m)[0])
		if String(team.get("side", "")) != pk:
			return "script"
	return out


## THE VERSUS PICK (a07): the sides the versus friend (seat p2) may lead (mission "versus_pick": [side ids]); [] none.
static func versus_picks(m: Dictionary) -> Array:
	return (m.get("versus_pick", []) as Array).map(func(x) -> String: return String(x)).filter(func(x: String) -> bool: return side_ids(m).has(x))


## CAMPAIGN-ONLY FACTIONS (e.g. the human tribes, planned, design pending): a mission declares them in "factions":
## {"tribes": {"name": "...", "stand_in": "crown", "campaign_only": true}}; a team may then say "faction": "tribes".
## They never appear in the skirmish or online lobbies (those list Main.FACS / NetLobby.FACTIONS, playable factions
## only). Until the faction exists in Defs.FACTIONS (with "campaign_only": true) the match plays its "stand_in".
static func engine_faction(m: Dictionary, f: String) -> String:
	if Defs.FACTIONS.has(f):
		return f
	return String(m.get("factions", {}).get(f, {}).get("stand_in", "crown"))


## A VERSION'S OWN GROUND (Act 3's e01_brazil, docs/campaign_e01_build.md): mission "version_data": {version id:
## {"map": "campaign:<name>", "areas": {name: [x, y, w, h]}, "teams": {team id: {"faction", "colour", "camera"}}, any other
## mission key ("light", "weather"...)}}. The
## mission as its version plays it: that version's map, its areas over the mission's own (same names, other places: one
## script, two maps), its teams' faction / colour / camera. Picked with the version (MissionAct2.version_of), so the
## match setup, the briefing's map and MissionRun all read the same. No entry: the mission as it is.
static func version_data(m: Dictionary, ver: String) -> Dictionary:
	var vd: Variant = m.get("version_data", {})
	if ver == "" or not (vd is Dictionary) or not (vd as Dictionary).has(ver):
		return m
	var o: Dictionary = vd[ver]
	var out := m.duplicate()
	for k in o:
		if not ["areas", "teams"].has(String(k)):
			out[k] = o[k]          # (its map, its light, its weather...: the version's own)
	if o.get("areas") is Dictionary:
		var ar: Dictionary = (m.get("areas", {}) as Dictionary).duplicate()
		ar.merge(o["areas"], true)
		out["areas"] = ar
	if o.get("teams") is Dictionary:
		var ts: Array = []
		for tm in m.get("teams", []):
			var t: Dictionary = (tm as Dictionary).duplicate()
			if (o["teams"] as Dictionary).has(String(t.get("id", ""))):
				t.merge(o["teams"][String(t["id"])], true)
			ts.append(t)
		out["teams"] = ts
	return out


static func faction_known(m: Dictionary, f: String) -> bool:
	return Defs.FACTIONS.has(f) or Defs.FACTIONS.has(String(m.get("factions", {}).get(f, {}).get("stand_in", "")))


## THE SOLO SIDE PICK (act1-engine0): the sides a solo player may lead ("solo_sides": [side ids]; none: only the side
## of the solo "p1" team). The first is the mission's own default.
static func solo_sides(m: Dictionary) -> Array:
	var d := seat_side(m, "solo", "p1")
	var out: Array = []
	for sd in m.get("solo_sides", []):
		if side_ids(m).has(String(sd)) and not out.has(String(sd)):
			out.append(String(sd))
	out.erase(d)
	out.push_front(d)
	return out


## Who moves a team in a solo game where the player leads `side`. The mission's default side: its "solo" control. Another
## picked side: the team's "control" may say it outright ("solo:<side>": "p1" / "script" / "ai:..."); else the teams of
## that side a person plays in versus become yours, the default player's teams become their "foe" control ("script"
## if none), and every other team keeps its solo control.
static func solo_control(m: Dictionary, tm: Dictionary, side := "") -> String:
	var base := control_of(tm, "solo")
	if side == "" or side == seat_side(m, "solo", "p1"):
		return base
	var c: Variant = tm.get("control", "script")
	if c is Dictionary and (c as Dictionary).has("solo:" + side):
		return String(c["solo:" + side])
	if String(tm.get("side", "")) == side:
		return "p1" if control_of(tm, "versus") in ["p1", "p2"] else base
	if base == "p1":
		return String((c as Dictionary).get("foe", "script")) if c is Dictionary else "script"
	return base


## The side a solo player leads: `side` when the mission lets them pick it, else the default.
static func solo_side(m: Dictionary, side := "") -> String:
	return side if side != "" and solo_sides(m).has(side) else seat_side(m, "solo", "p1")


## The campaign's difficulty ("easy" / "normal" / "hard"), kept in the progress file.
static func difficulty() -> String:
	var d := String(progress().get("difficulty", "normal"))
	return d if DIFFICULTIES.has(d) else "normal"


## THE HEIR (act2-engine0; docs/campaign_act2_plan.md "THE FRAME"): who the King tells his story to, ONE setting for
## the whole campaign, campaign.json "heir": "unseen" (the listener never named: the King speaks to "you") or "named"
## (the prince, seen). Frame scenes and hub talks read it ({"heir": "named"} in a condition, "heir" on a talk entry).
const HEIRS := ["unseen", "named"]


static func heir() -> String:
	var h := String(index().get("heir", "unseen"))
	return h if HEIRS.has(h) else "unseen"


## An answer given in a hub talk's choice (the frame's question: "what would you choose?"), kept in the progress file.
static func hub_flag(name: String) -> Variant:
	return (progress().get("hub_flags", {}) as Dictionary).get(name, null)


# ------------------------------------------------------------------ act3-engine0 (docs/act3_engine0.md)

## The mission a condition decided before the match is asked for (THE NIGHT's ORDER needs it): set by
## MissionAct2.version_of and by the briefing; "" when nobody said.
static var asking := ""

## THE NIGHT's ORDER (campaign.json "nights": {group: [missions]}: the third crossing's three ports, played in any
## order): the first played FRESH, the second NORMAL, the last GROWN (owner question 10). The rank is how many of the
## group were won before this one; once won, the rank it was won at is kept (a replay plays the same night).
const NIGHT_RANKS := ["fresh", "normal", "grown"]


static func night_group(mid: String) -> Array:
	var ng: Dictionary = index().get("nights", {})
	for g in ng:
		if (ng[g] as Array).has(mid):
			return ng[g]
	return []


## 0 fresh .. the group's size - 1 grown (-1: not a night mission).
static func night_rank(mid: String) -> int:
	var grp := night_group(mid)
	if grp.is_empty():
		return -1
	var done: Dictionary = progress()["done"]
	if (done.get(mid, {}) as Dictionary).has("night_rank"):
		return int(done[mid]["night_rank"])
	var n := 0
	for o in grp:
		if String(o) != mid and done.has(String(o)):
			n += 1
	return n


static func night_word(mid: String) -> String:
	var r := night_rank(mid)
	var n := night_group(mid).size()
	if r < 0:
		return ""
	if r == 0:
		return "fresh"
	return "grown" if r >= n - 1 else "normal"


static func night_is(v: Variant, mid: String) -> bool:
	var want: Array = (v if v is Array else [v]).map(func(x) -> String: return String(x))
	return want.has(night_word(mid))


## THE LEDGER (campaign.json "ledger": {"marks": [{"id", "label", "if": a condition decided before the match}],
## "bands": {"strong": 10, "middle": 5}, "lines": {band: the King's words}}): one mark for each thing the player's
## campaign brought to Rome (docs/campaign_act3_plan.md "THE LEDGER"); the count's BAND (STRONG / MIDDLE / WEAK) sets
## how hard e20 is or how many are saved. Every mark is a real thing in the mission, never a hidden number.
const LEDGER_BANDS := ["strong", "middle", "weak"]


static func ledger_ids() -> Array:
	return (index().get("ledger", {}).get("marks", []) as Array).map(func(mk: Dictionary) -> String: return String(mk.get("id", "")))


## {"marks": [{"id", "label", "held"}], "count", "band", "line"} counted from the progress now.
static func ledger() -> Dictionary:
	var lg: Dictionary = index().get("ledger", {})
	var out: Array = []
	var n := 0
	for mk in lg.get("marks", []):
		var held := cond_before(mk.get("if", {}), "", difficulty())
		if held:
			n += 1
		out.append({"id": String(mk.get("id", "")), "label": String(mk.get("label", "")), "held": held})
	var b: Dictionary = lg.get("bands", {"strong": 10, "middle": 5})
	var band := "strong" if n >= int(b.get("strong", 10)) else ("middle" if n >= int(b.get("middle", 5)) else "weak")
	return {"marks": out, "count": n, "band": band, "line": String((lg.get("lines", {}) as Dictionary).get(band, ""))}


## {"ledger": {"band": "strong" (or a list), "mark": id, "at_least", "below"}} against a counted ledger.
static func ledger_holds(v: Variant, lg: Dictionary) -> bool:
	if not (v is Dictionary):
		return false
	var ok: bool = (not v.has("at_least") or int(lg["count"]) >= int(v["at_least"])) and (not v.has("below") or int(lg["count"]) < int(v["below"]))
	if v.has("band"):
		ok = ok and (v["band"] if v["band"] is Array else [v["band"]]).map(func(x) -> String: return String(x)).has(String(lg["band"]))
	if v.has("mark"):
		ok = ok and (lg["marks"] as Array).any(func(mk: Dictionary) -> bool: return String(mk["id"]) == String(v["mark"]) and bool(mk["held"]))
	return ok


## THE COLONIES (the war map's clock, build order step 2, keeps progress "colonies": {region: holder}): the share of
## them still the Crown's ({"colonies": {"share": 0.5}} holds at that share or more). No clock yet: no colonies, false.
static func colonies_share() -> float:
	var c: Variant = progress().get("colonies", null)
	if not (c is Dictionary) or (c as Dictionary).is_empty():
		return -1.0
	var n := 0
	for k in c:
		if String(c[k]) == "crown":
			n += 1
	return float(n) / float((c as Dictionary).size())


## THE ENDING (e20: Campaign.record keeps the mission's flag "ending"): "" until the campaign is finished.
const ENDINGS := ["rome_holds", "rome_falls", "hard_way"]


static func ending() -> String:
	return String(progress().get("ending", ""))


## THE CREDITS (campaign.json "credits": {"sections": [{"title", "names": [...]}], "last": {ending: line}, "end": line}).
static func credits() -> Dictionary:
	return index().get("credits", {})


static func set_hub_flag(name: String, value: Variant) -> void:
	var p := progress()
	if not (p.get("hub_flags") is Dictionary):
		p["hub_flags"] = {}
	p["hub_flags"][name] = value
	save_progress(p)


static func set_difficulty(d: String) -> void:
	if not DIFFICULTIES.has(d):
		return
	var p := progress()
	p["difficulty"] = d
	save_progress(p)


## IRONMAN (the owner 2026-11-21: "Campaign in Ironman mode you can't save load scam"): a campaign played with only the
## one save that goes on where you left it (MissionSave "auto"): no SAVE / LOAD SAVE, no checkpoints, a choice saved at
## once, a finished mission not played again and a mission begun not begun afresh. Once on it stays on for this campaign.
static func ironman() -> bool:
	return bool(progress().get("ironman", false))


## (Turns IRONMAN on for the slot in use; there is no way back. The player picks it when a campaign begins:
## new_campaign. Kept for the tests and tools that play an IRONMAN run on the slot in use.)
static func set_ironman() -> void:
	var p := progress()
	p["ironman"] = true
	save_progress(p)
	MissionSave.clear_kept()


## A mission's multipliers at a difficulty: {"clocks", "spawns"} (the mission's "difficulty": {level: {...}} over
## DIFF_DEFAULT).
static func diff_mult(m: Dictionary, lv: String) -> Dictionary:
	var base := level(lv)
	var out: Dictionary = (DIFF_DEFAULT.get(base, DIFF_DEFAULT["normal"]) as Dictionary).duplicate()
	var own: Variant = (m["difficulty"] as Dictionary).get(base, {}) if m.get("difficulty") is Dictionary else {}
	if own is Dictionary:
		for k in own:
			out[String(k)] = float(own[k])
	if lv == "brutal":
		for k in BRUTAL_EXTRA:
			out[k] = float(out.get(k, 1.0)) * float(BRUTAL_EXTRA[k])
	return out


## An objective's words before the match (the BRIEFING): its numbers are not known yet, so "{clock:<name>}" is the
## clock's length at this difficulty (its first "clock" action), a "(... {counter} ...)" aside goes, "{<counter>.of}" is
## its "of" and any other "{<counter>}" its start. (They showed raw, "Dawn in {clock:dawn}", playtest 2026-11-21.)
static func brief_text(m: Dictionary, txt: String) -> String:
	if txt.find("{") < 0:
		return txt
	var mult := float(diff_mult(m, difficulty()).get("clocks", 1.0))
	var re := RegEx.create_from_string("\\{clock:([a-z_0-9]+)\\}")
	for mt in re.search_all(txt):
		var secs := _first_clock(m, mt.get_string(1))
		var rep := "%d:%02d" % [int(secs * mult) / 60, int(secs * mult) % 60] if secs > 0.0 else "..."
		txt = txt.replace(mt.get_string(0), rep)
	var cs: Dictionary = m.get("counters", {})
	txt = RegEx.create_from_string("\\s*\\([^()]*\\{[a-z_0-9]+\\}[^()]*\\)").sub(txt, "", true)
	for cn in cs:
		var of: Variant = cs[cn].get("of", "")
		txt = txt.replace("{%s.of}" % cn, str(int(of)) if (of is float or of is int) else str(of))
		txt = txt.replace("{%s}" % cn, str(int(cs[cn].get("start", 0))))
	return txt


static func _first_clock(v: Variant, name: String) -> float:
	if v is Dictionary:
		var c: Variant = (v as Dictionary).get("clock", null)
		if c is Dictionary and String((c as Dictionary).get("name", "")) == name and (c as Dictionary).has("secs"):
			return float(c["secs"])
		for k in v:
			var f := _first_clock(v[k], name)
			if f > 0.0:
				return f
	elif v is Array:
		for x in v:
			var f := _first_clock(x, name)
			if f > 0.0:
				return f
	return 0.0


## The side a player seat plays in this mode ("p1" / "p2"): the side of its first team ("" none).
static func seat_side(m: Dictionary, mode: String, seat: String, pick := "") -> String:
	for tm in m.get("teams", []):
		if control_of(tm, mode, pick, m) == seat:
			return String(tm["side"])
	return ""


## The match setup Main.start takes: the map, one slot per team (who / faction / colour / side), and "campaign".
## `host_seat`: the seat this machine plays ("p1" normally; online versus the host may take "p2"). `online`: the
## other seat is a friend ("remote"); offline only "p1" teams are yours and a "p2" team falls back to its solo control.
## `side` (solo only): the side the player picked on the briefing (the SOLO SIDE PICK); "" the default.
static func make_cfg(id: String, mode: String, host_seat := "p1", online := false, side := "") -> Dictionary:
	var m := mission(id)
	var slots: Array = []
	if mode == "solo":
		side = solo_side(m, side)
	m = version_data(m, MissionAct2.version_of(m, side if mode == "solo" else ""))      # (e01_brazil: the version's map)
	for tm in m.get("teams", []):
		var ctl := solo_control(m, tm, side) if mode == "solo" else control_of(tm, mode, side, m)
		var slot := {"faction": engine_faction(m, String(tm.get("faction", "crown"))), "colour": int(tm.get("colour", Defs.COLOUR_RANDOM)),
			"side": maxi(0, side_index(m, String(tm["side"]))), "team_id": String(tm["id"])}
		if ctl == host_seat:
			slot["who"] = "you"
		elif ctl == "p1" or ctl == "p2":
			slot["who"] = "remote" if online else "script"
		elif ctl.begins_with("ai"):
			var p := ctl.split(":")
			slot["who"] = p[1] if p.size() > 1 and ["easy", "normal", "hard", "brutal"].has(p[1]) else "normal"
			slot["strategy"] = p[2] if p.size() > 2 else "balanced"
			# (campaign-fixes-1121: a computer foe may play stronger at the campaign's NORMAL / HARD: "ai_by_difficulty":
			# {"normal": "easy", "hard": "normal"}; the owner: the campaign has an AI level, chosen in the hub)
			var abd: Variant = tm.get("ai_by_difficulty", {})
			if abd is Dictionary and (abd as Dictionary).has(level(difficulty())):
				slot["who"] = String(abd[level(difficulty())])
			if difficulty() == "brutal":
				slot["cheat"] = BRUTAL_INCOME      # (BRUTAL: every computer foe cheats, +50% income)
		else:
			slot["who"] = "script"
		slots.append(slot)
	var camp := {"mission": id, "mode": mode, "seat": host_seat, "difficulty": difficulty()}
	if mode == "solo":
		camp["side"] = side
	elif mode == "versus" and not versus_picks(m).is_empty():
		camp["pick"] = side if versus_picks(m).has(side) else String(versus_picks(m)[0])      # (the friend's side: the versus pick)
	return {"map": String(m.get("map", "random")), "slots": slots, "campaign": camp}


# ------------------------------------------------------------------ campaign slots

static func slot_dir(n: int) -> String:
	return SLOT_ROOT + str(n) + "/"


static func slot_file(n: int) -> String:
	return slot_dir(n) + "campaign.json"


## The mission saves' folder of the slot in use (MissionSave).
static func missions_dir() -> String:
	return slot_dir(slot) + "missions/"


## (At the class's first use: the old single campaign copied into slot 1 once, then the slot last used.)
static func _boot_slot() -> int:
	migrate_legacy()
	var n := 1
	if FileAccess.file_exists(CURRENT_FILE):
		n = int(FileAccess.get_file_as_string(CURRENT_FILE).strip_edges())
	return clampi(n, 1, SLOTS)


## The single campaign of older versions into slot 1, once (nothing lost: an IRONMAN campaign stays IRONMAN; the old
## files stay where they were, so an older version of the game still finds them). True when something was copied.
static func migrate_legacy() -> bool:
	if FileAccess.file_exists(MIGRATED):
		return false
	DirAccess.make_dir_recursive_absolute(SLOT_ROOT)
	var copied := false
	if FileAccess.file_exists(LEGACY) and not FileAccess.file_exists(slot_file(1)):
		var txt := FileAccess.get_file_as_string(LEGACY)
		var d: Variant = JSON.parse_string(txt)
		if d is Dictionary:
			var p: Dictionary = d
			if not p.has("slot_made"):
				p["slot_made"] = int(FileAccess.get_modified_time(LEGACY))
			_write_json(slot_file(1), p)
			copied = true
	var da := DirAccess.open(LEGACY_MISSIONS)
	if da != null:
		DirAccess.make_dir_recursive_absolute(slot_dir(1) + "missions/")
		for f in da.get_files():
			if f.ends_with(".json") and not FileAccess.file_exists(slot_dir(1) + "missions/" + f):
				DirAccess.copy_absolute(LEGACY_MISSIONS + f, slot_dir(1) + "missions/" + f)
				copied = true
	var m := FileAccess.open(MIGRATED, FileAccess.WRITE)
	if m:
		m.store_string("from user://campaign.json at %s\n" % Time.get_datetime_string_from_system(true))
	return copied


## Use slot n from now on (its progress, its mission saves); remembered for the next start.
static func use_slot(n: int) -> void:
	slot = clampi(n, 1, SLOTS)
	PROGRESS = slot_file(slot)
	DirAccess.make_dir_recursive_absolute(SLOT_ROOT)
	var f := FileAccess.open(CURRENT_FILE, FileAccess.WRITE)
	if f:
		f.store_string(str(slot))
	MissionSave._has_cache.clear()


static func slot_used(n: int) -> bool:
	return FileAccess.file_exists(slot_file(n))


## A NEW CAMPAIGN in slot n (empty, or wiped first): IRONMAN chosen now and kept for the slot's whole life. The slot
## becomes the one in use.
static func new_campaign(n: int, iron: bool, diff := "normal") -> void:
	delete_slot(n)
	DirAccess.make_dir_recursive_absolute(slot_dir(n) + "missions/")
	_write_json(slot_file(n), {"reached": [], "done": {}, "difficulty": diff if DIFFICULTIES.has(diff) else "normal",
		"ironman": iron, "slot_made": int(Time.get_unix_time_from_system())})
	use_slot(n)


## Slot n wiped: its progress and every mission save. The slot in use stays the slot in use (empty now).
static func delete_slot(n: int) -> void:
	SaveGame.wait()
	var md := slot_dir(n) + "missions/"
	var da := DirAccess.open(md)
	if da != null:
		for f in da.get_files():
			DirAccess.remove_absolute(md + f)
		DirAccess.remove_absolute(md)
	if FileAccess.file_exists(slot_file(n)):
		DirAccess.remove_absolute(slot_file(n))
	DirAccess.remove_absolute(slot_dir(n))
	MissionSave._has_cache.clear()


## What the slot list shows of slot n: {"used", "won" (missions won), "last" (the last mission won's id, "" none),
## "line" (its storyline's title, else the first open one's), "ironman", "difficulty", "played" (unix time of the last
## change: the progress file or a mission save, 0 none)}.
static func slot_summary(n: int) -> Dictionary:
	var out := {"used": slot_used(n), "won": 0, "last": "", "line": "", "ironman": false, "difficulty": "normal", "played": 0}
	if not out["used"]:
		return out
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_file(n)))
	var p: Dictionary = d if d is Dictionary else {}
	var done: Dictionary = p.get("done", {}) if p.get("done") is Dictionary else {}
	out["won"] = done.size()
	out["ironman"] = bool(p.get("ironman", false))
	out["difficulty"] = String(p.get("difficulty", "normal"))
	var best := -1
	for k in done:
		var e: Variant = done[k]
		var sq := int((e as Dictionary).get("seq", 0)) if e is Dictionary else 0
		if sq > best:
			best = sq
			out["last"] = String(k)
	var sl: Dictionary = storyline_of(String(out["last"])) if out["last"] != "" else {}
	if sl.is_empty():
		for s in storylines():
			if bool(s.get("start", false)):
				sl = s
				break
	out["line"] = String(sl.get("title", ""))
	var t := int(FileAccess.get_modified_time(slot_file(n)))
	var md := slot_dir(n) + "missions/"
	var da := DirAccess.open(md)
	if da != null:
		for f in da.get_files():
			t = maxi(t, int(FileAccess.get_modified_time(md + f)))
	out["played"] = t
	return out


static func _write_json(path: String, p: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p, "\t"))


# ------------------------------------------------------------------ progress

static func progress() -> Dictionary:
	var f := FileAccess.open(PROGRESS, FileAccess.READ)
	if f == null:
		return {"reached": [], "done": {}}
	var d: Variant = JSON.parse_string(f.get_as_text())
	var p: Dictionary = d if d is Dictionary else {}
	if not p.has("reached"):
		p["reached"] = []
	if not p.has("done"):
		p["done"] = {}
	return p


static func save_progress(p: Dictionary) -> void:
	_write_json(PROGRESS, p)


## Open to play: the first mission of an open storyline, any mission a finished one led to, any mission already
## finished.
static func unlocked(id: String, p: Dictionary = {}) -> bool:
	if p.is_empty():
		p = progress()
	var sl := storyline_of(id)
	if sl.is_empty() and mission(id).has("branch_of"):
		sl = storyline_of(String(mission(id)["branch_of"]))      # (a branch not listed yet keeps its slot's crossing needs)
	if (p["done"] as Dictionary).has(id):
		return true
	# THE STORY TREE: "only_if": a condition decided before the match (cond_before: "past" flags...) that must hold for
	# this branch to open at all (a07b_porta_pia: only when a04's broken ones were melted)
	if mission(id).has("only_if") and not open_all and not cond_before(mission(id)["only_if"], "", difficulty()):
		return false
	# a CROSSING (a07: "needs": [missions]): open only once every one of them is finished, whichever led to it
	var needs: Array = mission(id).get("needs", []) if not sl.is_empty() else []
	if not needs.is_empty():
		if open_all:
			return true
		# (d10 / d11) "needs_if": [{"flag": "<mission>.<flag>", "is": value, "needs": [missions]}]: THE CROSSING's second
		# front is LOCKED until the first is won (owner question 9: the front not chosen waits)
		for nf in mission(id).get("needs_if", []):
			var pr := String(nf.get("flag", "")).split(".")
			var fv: Variant = ((p["done"] as Dictionary).get(pr[0], {}) as Dictionary).get("flags", {}).get(pr[1], null) if pr.size() == 2 else null
			if fv != null and str(fv) == str(nf.get("is", "")):
				needs = needs + (nf.get("needs", []) as Array)
		return needs.all(func(n) -> bool: return is_done(need_id(n), p) or not need_holds(n))
	if not sl.is_empty() and storyline_open(sl, p) and String((sl["missions"] as Array)[0]) == id:
		return true
	return (p["reached"] as Array).has(id)


## A crossing's "needs" entry: a mission id, or {"id", "if": a condition decided before the match} (d11: the second
## front of the diamond waits for the first only when the first was chosen first: {"past": {"d09_crossroads.first": ...}}).
static func need_id(n: Variant) -> String:
	return String(n.get("id", "")) if n is Dictionary else String(n)


static func need_holds(n: Variant) -> bool:
	return not (n is Dictionary) or not n.has("if") or cond_before(n["if"], "", difficulty())


## The mission after `id` when `side_id` won it ("" none: not written yet). "next" is {side: id} (the story's branch
## by who won) or one id for every outcome; without it, the next mission of the same storyline. ("" also when the
## story goes on in the storylines this mission opens: `opens`.)
## THE STORY TREE: a "next" (or a side's) may also be a list [{"if": {"flag": {name: value}}, "id"}, ..., {"id"}]: the
## first whose flags (this mission's choices, `flags`) hold, the last without "if" the default.
static func next_of(id: String, side_id: String, flags: Dictionary = {}) -> String:
	var m := mission(id)
	if m.has("next"):
		var n: Variant = m["next"]
		if n is Dictionary:
			n = (n as Dictionary).get(side_id, "")
		if n is Array:
			for br in n:
				var fl: Dictionary = (br as Dictionary).get("if", {}).get("flag", {})
				if fl.keys().all(func(k) -> bool: return str(flags.get(k, "")) == str(fl[k])):
					return String(br.get("id", ""))
			return ""
		return String(n)
	var ids: Array = storyline_of(id).get("missions", [])
	var i := ids.find(id)
	return String(ids[i + 1]) if i >= 0 and i + 1 < ids.size() else ""


## A mission ended: who won (the side id), in which mode, and which side this player played. A win for your side (or
## any end of a versus match: the story follows who won) unlocks the branch it leads to.
static func record(id: String, mode: String, winner_side: String, my_side: String, flags: Dictionary = {}) -> String:
	var p := progress()
	var counts := winner_side != "" and (winner_side == my_side or mode == "versus")
	var nxt := next_of(id, winner_side, flags) if counts else ""
	if counts:
		var done: Dictionary = p["done"]
		var e: Dictionary = done.get(id, {})
		e["won_by"] = winner_side
		e["mode"] = mode
		e["side"] = my_side      # (the side this player led: the Fürth Line's machine player keeps the Machine's City hub)
		e["played"] = int(e.get("played", 0)) + 1
		if not e.has("seq"):          # (act3-warmap: the order of the wins, for THE CLOCK)
			p["seq"] = int(p.get("seq", 0)) + 1
			e["seq"] = int(p["seq"])
		var nr := night_rank(id)          # (act3-engine0: THE NIGHT's ORDER kept as it was won, before this entry counts)
		if nr >= 0 and not e.has("night_rank"):
			e["night_rank"] = nr
		if not flags.is_empty():
			e["flags"] = flags.duplicate()      # (the story's choices, for the missions after it: flag())
		done[id] = e
		if String(flags.get("ending", "")) != "":
			p["ending"] = String(flags["ending"])      # (act3-engine0: the campaign's ending, for the credits and the hub)
		if nxt != "" and not (p["reached"] as Array).has(nxt):
			(p["reached"] as Array).append(nxt)
		var cols := WarMapData.colonies(p)          # (act3-warmap: THE CLOCK's colonies, for the ledger's last mark)
		if not cols.is_empty():
			p["colonies"] = cols
		save_progress(p)
	return nxt


## A flag a finished mission left (its choices: MissionRun.flags), or null. Later missions read it with the "past"
## condition, e.g. {"past": {"p01_leaf.families": "save"}}.
static func flag(mission_id: String, name: String) -> Variant:
	var e: Dictionary = done_entry(mission_id)
	return e.get("flags", {}).get(name, null)


## THE STORY TREE (docs/campaign_act1_tree.md): a slot's other DISTINCT mission names the built one it stands for with
## "branch_of" (a01b_marseille: "branch_of": "a01_presses"). The built one's done entry, else the done entry of a
## mission that is its branch: later missions read "a01_presses.presses" and a crossing's "needs" holds whichever
## branch was played.
static func done_entry(mission_id: String, p: Dictionary = {}) -> Dictionary:
	if p.is_empty():
		p = progress()
	var done: Dictionary = p["done"]
	if done.has(mission_id):
		return done[mission_id]
	for k in done:
		if String(mission(String(k)).get("branch_of", "")) == mission_id:
			return done[k]
	return {}


static func is_done(mission_id: String, p: Dictionary = {}) -> bool:
	# (an entry is done even when it holds nothing yet: {"done": {id: {}}}; done_entry alone can't tell that from none)
	if p.is_empty():
		p = progress()
	var done: Dictionary = p["done"]
	if done.has(mission_id):
		return true
	for k in done:
		if String(mission(String(k)).get("branch_of", "")) == mission_id:
			return true
	return false


## A mission's OPENING or ENDING (StillShow): its pages [{"still", "lines": [line ids]}] (the ending: for the side that
## won, `side`).
static func show_pages(m: Dictionary, which: String, side := "") -> Array:
	var v: Variant = m.get(which, [])
	if v is Dictionary:
		v = (v as Dictionary).get(side, [])
	return v if v is Array else []


## A mission's OPENING before its match exists: the pages with their conditional lines ({"id", "if"}) decided by what
## can be known from the menu: "past" (the flags of missions played before), "difficulty", "playing" (the side
## picked), and "all" / "any" / "not" of those. (MissionRun.pages_now does it for the shows during and after a match;
## the opening handed StillShow the raw {"id", "if"} dictionaries and its _ready stopped on them: a01, a05, a06 and a07
## opened on stills with no words and no buttons; playtest-campaign-clock.)
static func pages_before(pages: Array, side: String, diff := "") -> Array:
	if diff == "":
		diff = difficulty()
	var out: Array = []
	for pg in pages:
		var ids: Array = []
		for ln in pg.get("lines", []):
			if ln is Dictionary:
				if cond_before(ln.get("if", {}), side, diff):
					ids.append(String(ln.get("id", "")))
			else:
				ids.append(String(ln))
		if ids.is_empty() and not (pg.get("lines", []) as Array).is_empty():
			continue
		var c: Dictionary = (pg as Dictionary).duplicate()
		c["lines"] = ids
		out.append(c)
	return out


## A kept flag against the value asked: one value, or a list of values any of which will do (act3-engine0: the ledger's
## "some or many").
static func past_is(have: Variant, want: Variant) -> bool:
	if want is Array:
		return (want as Array).any(func(x) -> bool: return str(have) == str(x))
	return str(have) == str(want)


static func cond_before(c: Variant, side: String, diff: String) -> bool:
	if not (c is Dictionary):
		return false
	var ok := true
	for k in c:
		var v: Variant = c[k]
		match String(k):
			"all":
				for x in v:
					ok = ok and cond_before(x, side, diff)
			"any":
				var a := false
				for x in v:
					a = a or cond_before(x, side, diff)
				ok = ok and a
			"not":
				ok = ok and not cond_before(v, side, diff)
			"past":
				for fk in v:
					var pr := String(fk).split(".")
					ok = ok and pr.size() == 2 and past_is(flag(pr[0], pr[1]), v[fk])
			"night":
				ok = ok and night_is(v, asking)          # (act3-engine0: THE NIGHT's ORDER)
			"ledger":
				ok = ok and ledger_holds(v, ledger())     # (act3-engine0: THE LEDGER)
			"colonies":
				ok = ok and colonies_share() >= float(v.get("share", 0.5)) if v is Dictionary else false
			"won":
				ok = ok and (progress()["done"] as Dictionary).has(String(v))      # (act3-engine0: that mission won)
			"difficulty":
				ok = ok and (v if v is Array else [v]).map(func(x) -> String: return String(x)).has(level(diff))
			"playing":
				ok = ok and String(v) == side
			"heir":
				ok = ok and heir() == String(v)          # (act2-engine0: the King's listener, campaign.json "heir")
			"hub_flag":
				for fk in v:
					ok = ok and str(hub_flag(String(fk))) == str(v[fk])
			_:
				push_warning("Campaign.cond_before: '%s' can't be decided before the match (taken as false)" % k)
				ok = false
	return ok


# ------------------------------------------------------------------ text

## Every player-facing string of campaign.json: storylines, hubs (hotspots, talks), rooms.
static func index_strings() -> Array:
	var out: Array = [String(index().get("title", ""))]
	for sl in storylines():
		out.append_array([String(sl.get("title", "")), String(sl.get("about", ""))])
		var hub: Dictionary = sl.get("hub", {})
		out.append(String(hub.get("title", "")))
		out.append(String(hub.get("still", {}).get("caption", "")))
		for hs in hub.get("hotspots", []):
			out.append(String(hs.get("label", "")))
		for mid in hub.get("after", {}):
			var af: Dictionary = hub["after"][mid]
			out.append_array([String(af.get("title", "")), String(af.get("about", "")), String(af.get("still", {}).get("caption", ""))])
		for k in hub.get("talks", {}):
			var tk: Dictionary = hub["talks"][k]
			out.append(String(tk.get("name", "")))
			for e in tk.get("entries", []):
				for ln in e.get("lines", []):
					out.append(String(ln))
				for o in e.get("choice", {}).get("options", []):
					out.append(String(o.get("label", "")))          # (act2-engine0: the frame's answers)
					for ln in o.get("lines", []):
						out.append(String(ln))
	for mk in index().get("ledger", {}).get("marks", []):
		out.append(String(mk.get("label", "")))          # (act3-engine0: THE LEDGER's marks and the King's words)
	for bk in index().get("ledger", {}).get("lines", {}):
		out.append(String(index()["ledger"]["lines"][bk]))
	for sec in credits().get("sections", []):
		out.append(String(sec.get("title", "")))         # (act3-engine0: THE CREDITS' headings and last lines)
	for ek in credits().get("last", {}):
		out.append(String(credits()["last"][ek]))
	out.append(String(credits().get("end", "")))
	for k in index().get("rooms", {}):
		out.append_array([String(index()["rooms"][k].get("title", "")), String(index()["rooms"][k].get("text", ""))])
	return out.filter(func(s: String) -> bool: return s != "")


## Every player-facing string of a mission (the translation check: tools/test_campaign.gd).
static func strings_of(m: Dictionary) -> Array:
	var out: Array = [String(m.get("title", "")), String(m.get("summary", ""))]
	for s in m.get("sides", []):
		out.append(String(s.get("name", "")))
		if s.has("about"):
			out.append(String(s["about"]))
	for o in m.get("objectives", []):
		out.append(String(o.get("text", "")))
		out.append(String(o.get("phone", "")))
	for k in m.get("speakers", {}):
		out.append(String(m["speakers"][k].get("name", "")))
	for k in m.get("lines", {}):
		out.append(String(m["lines"][k].get("text", "")))
		out.append(String(m["lines"][k].get("phone", "")))
	for k in m.get("stills", {}):
		out.append(String(m["stills"][k].get("caption", "")))
	for k in m.get("briefing", {}):
		for t in m["briefing"][k].get("text", []):
			out.append(String(t))
	for k in m.get("debrief", {}):
		out.append(String(m["debrief"][k].get("title", "")))
		out.append(String(m["debrief"][k].get("text", "")))
		out.append(String(m["debrief"][k].get("banner", "")))
		for ti in m["debrief"][k].get("text_if", []):
			out.append(String(ti.get("text", "")))
	for tr in m.get("triggers", []):
		for a in tr.get("do", []):
			if a is Dictionary and a.has("deny") and a["deny"] is Dictionary:
				out.append(String(a["deny"].get("why", "")))          # (the refusal's words while the story holds it back)
			if a is Dictionary and a.has("choice"):
				out.append(String(a["choice"].get("title", "")))
				for o in a["choice"].get("options", []):
					out.append(String(o.get("label", "")))
					out.append(String(o.get("about", "")))
	if m.get("versions") is Dictionary:
		for vk in m["versions"].get("labels", {}):
			out.append(String(m["versions"]["labels"][vk]))      # (act2-engine0: the version said on the briefing)
	for x in m.get("learn", []):
		out.append(String(x))          # (a TUTORIAL lesson's list of what it teaches, and its words after a loss)
	out.append(String(m.get("lost", "")))
	return out.filter(func(s: String) -> bool: return s != "")


## What is wrong with a mission's data ([] = nothing): names that point nowhere, unknown kinds, conditions and actions.
## THE ROSTER LADDER (docs/campaign_roster_ladder.md): every piece of a faction a team's roster can name: its units,
## buildings and researches (Defs), and for the Brood the Mother's growth stages as "stage2" / "stage3" (her GROW).
static func roster_items(faction: String) -> Array:
	var out: Array = []
	for d in [Defs.UNITS, Defs.BUILDINGS, Defs.RESEARCH]:
		for k in d:
			if String(d[k].get("faction", "")) == faction:
				out.append(String(k))
	if faction == "brood":
		out.append_array(ROSTER_STAGES)
	return out


const ROSTER_STAGES := ["stage2", "stage3"]


## What a team may not build, train, research (or, the Brood, grow to) in this mission: with an ALLOW-LIST (the
## ladder: "roster": {"allow": [...]}) everything of its faction not on it, plus the roster's "deny" (the story's own
## refusals on top of the ladder). `m` gives the campaign-only factions' stand-ins.
static func roster_denied(m: Dictionary, tm: Dictionary) -> Array:
	var r: Dictionary = tm.get("roster", {})
	var out: Array = []
	if r.has("allow"):
		var allow: Array = (r["allow"] as Array).duplicate()
		# (act3-engine0: THE LADDER IN ANY ORDER: "if_won": {mission: [pieces]}: a rung of Act 3 the player has already
		# won elsewhere is in the kit too, whichever theatre came first)
		var done: Dictionary = progress()["done"]
		for mk in r.get("if_won", {}):
			if done.has(String(mk)):
				allow.append_array(r["if_won"][mk])
		for k in roster_items(engine_faction(m, String(tm.get("faction", "crown")))):
			if not allow.has(k):
				out.append(k)
	for k in r.get("deny", []):
		if not out.has(String(k)):
			out.append(String(k))
	return out


## A roster name the ladder may use: a unit, building or research, or a Brood growth stage.
static func roster_known(k: String) -> bool:
	return Defs.UNITS.has(k) or Defs.BUILDINGS.has(k) or Defs.RESEARCH.has(k) or ROSTER_STAGES.has(k)


static func problems(m: Dictionary) -> Array:
	var out: Array = []
	if m.is_empty():
		return ["the mission file is missing or not valid JSON"]
	var sides := side_ids(m)
	var teams: Array = (m.get("teams", []) as Array).map(func(t: Dictionary) -> String: return String(t["id"]))
	var areas: Dictionary = m.get("areas", {})
	var lines: Dictionary = m.get("lines", {})
	var objs: Array = (m.get("objectives", []) as Array).map(func(o: Dictionary) -> String: return String(o["id"]))
	var trig: Array = (m.get("triggers", []) as Array).map(func(t: Dictionary) -> String: return String(t.get("id", "")))
	var mp := String(m.get("map", ""))
	if mp.begins_with("campaign:") and map_data(mp.substr(9)).is_empty():
		out.append("map %s: no file campaign/maps/%s.json" % [mp, mp.substr(9)])
	elif not mp.begins_with("campaign:") and not MapData.NAMED.has(mp) and not MapGen.MAPS.has(mp):
		out.append("map %s: unknown" % mp)
	for tm in m.get("teams", []):
		if not sides.has(String(tm.get("side", ""))):
			out.append("team %s: unknown side %s" % [tm["id"], tm.get("side")])
		if not faction_known(m, String(tm.get("faction", "crown"))):
			out.append("team %s: unknown faction" % tm["id"])
		if tm.has("ai_foe") and not teams.has(String(tm["ai_foe"])):
			out.append("team %s: ai_foe names an unknown team %s" % [tm["id"], tm["ai_foe"]])
		for tk in tm.get("techs", []):
			if not Defs.RESEARCH.has(String(tk)):
				out.append("team %s: unknown research %s in techs" % [tm["id"], tk])
		if tm.has("camera") and not areas.has(String(tm["camera"])):
			out.append("team %s: unknown camera area %s" % [tm["id"], tm["camera"]])
		for md in modes_of(m):
			var c := control_of(tm, md)
			if not (c in ["p1", "p2", "script"] or c.begins_with("ai")):
				out.append("team %s: unknown control %s" % [tm["id"], c])
	for md in modes_of(m):
		if seat_side(m, md, "p1") == "":
			out.append("mode %s: no team for p1" % md)
		if md != "solo" and seat_side(m, md, "p2") == "":
			out.append("mode %s: no team for p2" % md)
	if m.has("modes") and (m["modes"] as Array).has("versus") and seat_side(m, "versus", "p1") == seat_side(m, "versus", "p2"):
		out.append("versus: p1 and p2 are on the same side")
	# a07: THE VERSUS PICK and a crossing's "needs"
	for sd in m.get("versus_pick", []):
		if not sides.has(String(sd)):
			out.append("versus_pick: unknown side %s" % sd)
		elif not (m.get("teams", []) as Array).any(func(tm: Dictionary) -> bool: return String(tm.get("side", "")) == String(sd) and control_of(tm, "versus") == "p2"):
			out.append("versus_pick: no p2 team on side %s" % sd)
	if m.has("torch_fire") and not (m["torch_fire"] is Dictionary and String(m["torch_fire"].get("tag", "")) != ""):
		out.append("torch_fire: needs the tag of the buildings a torch sets alight")
	for at in m.get("auto_tags", []):
		if not teams.has(String(at.get("team", ""))) or String(at.get("tag", "")) == "" or not Defs.UNITS.has(String(at.get("kind", ""))):
			out.append("auto_tags: needs a known team, a unit kind and a tag")
	# act2-engine0: TAKE A CART, GRANARIES, VERSIONS (docs/act2_engine0.md)
	for tc in m.get("take_carts", []):
		if String(tc.get("tag", "")) == "" or not sides.has(String(tc.get("by", ""))):
			out.append("take_carts: needs the carts' tag and \"by\" (a side)")
		if tc.has("to") and not teams.has(String(tc["to"])):
			out.append("take_carts: unknown team %s" % tc["to"])
		if tc.has("counter") and not (m.get("counters", {}) as Dictionary).has(String(tc["counter"])):
			out.append("take_carts: unknown counter %s" % tc["counter"])
	for gr in m.get("granaries", []):
		if String(gr.get("tag", "")) == "":
			out.append("granaries: needs a tag")
		if gr.has("counter") and not (m.get("counters", {}) as Dictionary).has(String(gr["counter"])):
			out.append("granaries: unknown counter %s" % gr["counter"])
	out.append_array(MissionAct3.problems(m, sides, teams, areas))      # (act3-engine0: the climate)
	var vids: Array = []
	if m.has("versions"):
		var vs: Variant = m["versions"]
		if not (vs is Dictionary) or String(vs.get("default", "")) == "":
			out.append("versions: needs a default")
		else:
			vids.append(String(vs["default"]))
			for pk in vs.get("pick", []):
				vids.append(String(pk.get("id", "")))
				_check_cond(pk.get("if", {}), "versions", out, sides, teams, areas, objs, trig)
			for lb in vs.get("labels", {}):
				if not vids.has(String(lb)):
					out.append("versions: a label for an unknown version %s" % lb)
	var vdat: Variant = m.get("version_data", {})
	if vdat is Dictionary:
		for vid in vdat:
			if not vids.has(String(vid)):
				out.append("version_data: unknown version %s" % vid)
			var o: Dictionary = vdat[vid] if vdat[vid] is Dictionary else {}
			var vmp := String(o.get("map", ""))
			if vmp.begins_with("campaign:") and map_data(vmp.substr(9)).is_empty():
				out.append("version_data %s: no file campaign/maps/%s.json" % [vid, vmp.substr(9)])
			for an in o.get("areas", {}):
				if not areas.has(String(an)):
					out.append("version_data %s: area %s is not one of the mission's areas" % [vid, an])
			for tid in o.get("teams", {}):
				if not teams.has(String(tid)):
					out.append("version_data %s: unknown team %s" % [vid, tid])
				elif not faction_known(m, String(o["teams"][tid].get("faction", "crown"))):
					out.append("version_data %s: team %s has an unknown faction" % [vid, tid])
	for vid in _versions_used(m):
		if not vids.has(vid):
			out.append("version %s: not one of the mission's \"versions\"" % vid)
	for n in m.get("needs", []):
		if mission(need_id(n)).is_empty() and not (n is Dictionary):      # (a conditional need may wait for a mission still planned: d10)
			out.append("needs: unknown mission %s" % n)
		if n is Dictionary:
			_check_cond(n.get("if", {}), "needs", out, sides, teams, areas, objs, trig)
	for nf in m.get("needs_if", []):
		if not (nf is Dictionary) or String(nf.get("flag", "")).split(".").size() != 2:
			out.append("needs_if: needs {\"flag\": \"<mission>.<flag>\", \"is\", \"needs\"}")
			continue      # (its missions may be planned, not built yet: d10 names d11, built on its own branch)
	# the SOLO SIDE PICK, the DIFFICULTY and the MIST (act1-engine0)
	for sd in m.get("solo_sides", []):
		if not sides.has(String(sd)):
			out.append("solo_sides: unknown side %s" % sd)
		elif not (m.get("teams", []) as Array).any(func(tm: Dictionary) -> bool: return String(tm.get("side", "")) == String(sd) and solo_control(m, tm, String(sd)) == "p1"):
			out.append("solo_sides: no team for the player on side %s" % sd)
	if m.has("difficulty"):
		if not (m["difficulty"] is Dictionary):
			out.append("difficulty: must be {level: {clocks, spawns}}")
		else:
			for lv in m["difficulty"]:
				if not MISSION_LEVELS.has(String(lv)):
					out.append("difficulty: unknown level %s (BRUTAL reads HARD's)" % lv)
				elif m["difficulty"][lv] is Dictionary:
					for k in m["difficulty"][lv]:
						if not String(k) in ["clocks", "spawns"]:
							out.append("difficulty %s: unknown multiplier %s" % [lv, k])
	if m.has("mist"):
		_check_mist(m["mist"], "mist", out, sides, teams)
	for list_key in ["units", "buildings"]:
		for it in m.get(list_key, []):
			if not teams.has(String(it.get("team", ""))):
				out.append("%s: unknown team %s" % [list_key, it.get("team")])
			var k := String(it.get("kind", ""))
			if (list_key == "units" and not Defs.UNITS.has(k)) or (list_key == "buildings" and not Defs.BUILDINGS.has(k)):
				out.append("%s: unknown kind %s" % [list_key, k])
			if it.get("at") is String and not areas.has(String(it["at"])):
				out.append("%s: unknown area %s" % [list_key, it["at"]])
			if it.has("as") and String(Rebels.role(String(it["as"])).get("kind", "")) != k:
				out.append("%s: role %s doesn't fit kind %s" % [list_key, it["as"], k])
			if it.has("if"):
				_check_cond(it["if"], list_key, out, sides, teams, areas, objs, trig)
			_check_placed(it, list_key, out, teams)
	for k in lines:
		var ln: Dictionary = lines[k]
		if not (m.get("speakers", {}) as Dictionary).has(String(ln.get("who", ""))):
			out.append("line %s: unknown speaker %s" % [k, ln.get("who")])
		if ln.has("to") and not sides.has(String(ln["to"])):
			out.append("line %s: unknown side %s" % [k, ln["to"]])
		if ln.has("still") and not (m.get("stills", {}) as Dictionary).has(String(ln["still"])):
			out.append("line %s: unknown still %s" % [k, ln["still"]])
	for which in ["opening", "ending"]:
		var all: Array = []
		if m.get(which) is Dictionary:
			for sd in m[which]:
				if not sides.has(String(sd)):
					out.append("%s: unknown side %s" % [which, sd])
				all.append_array(m[which][sd])
		elif m.get(which) is Array:
			all = m[which]
		for pg in all:
			if not (m.get("stills", {}) as Dictionary).has(String(pg.get("still", ""))):
				out.append("%s: unknown still %s" % [which, pg.get("still")])
			for lid in pg.get("lines", []):
				if lid is Dictionary:
					if not lines.has(String(lid.get("id", ""))):
						out.append("%s: unknown line %s" % [which, lid.get("id")])
					_check_cond(lid.get("if", {}), which, out, sides, teams, areas, objs, trig)
				elif not lines.has(String(lid)):
					out.append("%s: unknown line %s" % [which, lid])
	for o in m.get("objectives", []):
		if not sides.has(String(o.get("side", ""))):
			out.append("objective %s: unknown side" % o["id"])
		if not ["survive", "destroy", "protect", "reach", "manual", "countdown", "build", "capture"].has(String(o.get("kind", ""))):
			out.append("objective %s: unknown kind %s" % [o["id"], o.get("kind")])
		if o.has("area") and not areas.has(String(o["area"])):
			out.append("objective %s: unknown area" % o["id"])
		if String(o.get("kind", "")) == "capture" and String(o.get("tag", "")) == "":
			out.append("objective %s: a capture needs a tag" % o["id"])
		if o.has("by") and not sides.has(String(o["by"])):
			out.append("objective %s: unknown side %s" % [o["id"], o["by"]])
	for tr in m.get("triggers", []):
		_check_cond(tr.get("when", {}), "trigger %s" % tr.get("id", "?"), out, sides, teams, areas, objs, trig)
		for a in tr.get("do", []):
			_check_action(a, "trigger %s" % tr.get("id", "?"), out, m, sides, teams, areas, lines, objs)
	for k in m.get("briefing", {}):
		if not sides.has(String(k)):
			out.append("briefing: unknown side %s" % k)
	for k in m.get("debrief", {}):
		if not sides.has(String(k)):
			out.append("debrief: unknown side %s" % k)
		for ti in m["debrief"][k].get("text_if", []):
			_check_cond(ti.get("if", {}), "debrief %s" % k, out, sides, teams, areas, objs, trig)
	var counters: Dictionary = m.get("counters", {})
	for ex in m.get("exits", []):
		if not areas.has(String(ex.get("area", ""))):
			out.append("exit: unknown area %s" % ex.get("area"))
		if ex.has("counter") and not counters.has(String(ex["counter"])):
			out.append("exit: unknown counter %s" % ex["counter"])
		if ex.has("team") and not teams.has(String(ex["team"])):
			out.append("exit: unknown team %s" % ex["team"])
		if ex.get("max") is String and not counters.has(String(ex["max"])):
			out.append("exit: unknown max counter %s" % ex["max"])
		if ex.has("cargo_counter") and not counters.has(String(ex["cargo_counter"])):
			out.append("exit: unknown cargo counter %s" % ex["cargo_counter"])
	for tm in m.get("teams", []):
		for key in ["deny", "allow", "new"]:
			for k in tm.get("roster", {}).get(key, []):
				if not roster_known(String(k)):
					out.append("team %s: roster %s of unknown kind %s" % [tm["id"], key, k])
		for mk in tm.get("roster", {}).get("if_won", {}):
			for k in tm["roster"]["if_won"][mk]:
				if not roster_known(String(k)):
					out.append("team %s: roster if_won %s of unknown kind %s" % [tm["id"], mk, k])
		for k in tm.get("roster", {}).get("new", []):
			if tm.get("roster", {}).has("allow") and not (tm["roster"]["allow"] as Array).has(k):
				out.append("team %s: roster new %s is not on its allow-list" % [tm["id"], k])
	for o in m.get("objectives", []):
		if String(o.get("kind", "")) == "countdown" and String(o.get("clock", "")) == "":
			out.append("objective %s: a countdown needs a clock" % o["id"])
	return out


## Every {"version": ...} the mission's conditions name (act2-engine0), to check them against its "versions".
static func _versions_used(v: Variant) -> Array:
	var out: Array = []
	if v is Dictionary:
		for k in v:
			if String(k) == "version" and (v[k] is String or v[k] is Array):
				for x in (v[k] if v[k] is Array else [v[k]]):
					out.append(String(x))
			else:
				out.append_array(_versions_used(v[k]))
	elif v is Array:
		for x in v:
			out.append_array(_versions_used(x))
	return out


## a01's keys on a unit, a building, a spawn or a build: "tags" (a list), "near" (a tag), "disguise" ({"as": team}).
static func _check_placed(it: Dictionary, where: String, out: Array, teams: Array) -> void:
	if it.has("tags") and not (it["tags"] is Array):
		out.append("%s: tags must be a list" % where)
	if it.has("near") and String(it["near"]) == "":
		out.append("%s: near needs a tag" % where)
	if it.has("disguise"):
		if not (it["disguise"] is Dictionary) or not teams.has(String(it["disguise"].get("as", ""))):
			out.append("%s: disguise as an unknown team" % where)


static func _check_cond(c: Variant, where: String, out: Array, sides: Array, teams: Array, areas: Dictionary, objs: Array, trig: Array) -> void:
	if not (c is Dictionary) or (c as Dictionary).is_empty():
		out.append("%s: no condition" % where)
		return
	for k in c:
		match String(k):
			"time", "dead", "hurt", "flag", "past", "clock_out", "clock_left", "counter", "netted", "hp", "awake", "asleep", \
					"captured", "route_done", "unmasked", "disguised":
				pass
			# act2-engine0 (docs/act2_engine0.md)
			"loaded", "taken", "found", "loose", "broke", "turned", "fed":
				var q: Variant = c[k]
				if k == "loaded" and not (q is Dictionary):
					out.append("%s: loaded needs {\"tag\": carts}" % where)
				elif k == "fed" and not (q is Dictionary and teams.has(String(q.get("team", "")))):
					out.append("%s: fed needs a known team" % where)
				elif q is Dictionary and q.has("team") and k != "fed" and not teams.has(String(q["team"])):
					out.append("%s: unknown team %s" % [where, q["team"]])
			"researched":
				# (d01) {"researched": {"team", "tech"}}: a team's research done
				var q2: Variant = c[k]
				if not (q2 is Dictionary) or not teams.has(String(q2.get("team", ""))):
					out.append("%s: researched needs a known team" % where)
				else:
					for tk in (q2["tech"] if q2.get("tech") is Array else [q2.get("tech", "")]):
						if not Defs.RESEARCH.has(String(tk)):
							out.append("%s: researched: unknown research %s" % [where, tk])
			"brood_stage":
				# (d06) {"brood_stage": {"tag", "at_least": 3}}: a Brood Mother of the tag grown to that stage
				if not (c[k] is Dictionary and c[k].has("tag")):
					out.append("%s: brood_stage needs {\"tag\", \"at_least\"}" % where)
			"charted":
				# (d04) {"charted": {"area", "at_least"}}: THE UNMAPPED's share mapped
				if not (c[k] is Dictionary) or (c[k].has("area") and not areas.has(String(c[k]["area"]))):
					out.append("%s: charted needs a known area" % where)
			"lured", "sapped":
				if String(c[k]) == "":
					out.append("%s: %s needs a name" % [where, k])
			"ground":
				if not (c[k] is Dictionary and c[k].has("name")):
					out.append("%s: ground needs a name" % where)
			"version":
				pass       # (checked against the mission's "versions" in problems())
			"won_by":
				# (d10) {"won_by": {"<mission>": side}}: who won a mission played before
				if not (c[k] is Dictionary):
					out.append("%s: won_by needs {mission: side}" % where)
			"heir":
				if not HEIRS.has(String(c[k])):
					out.append("%s: unknown heir %s (unseen / named)" % [where, c[k]])
			"hub_flag":
				if not (c[k] is Dictionary):
					out.append("%s: hub_flag needs {name: value}" % where)
			"out":
				# (a07) {"out": side}: that side has lost (more than two sides: the match may go on without it)
				if not sides.has(String(c[k])):
					out.append("%s: unknown side %s" % [where, c[k]])
			"burning":
				# (a07) {"burning": {"tag", "at_least" / "below"}}: buildings of the tag on fire now
				if not (c[k] is Dictionary and c[k].has("tag")):
					out.append("%s: burning needs a tag" % where)
			"cargo":
				# (a05) {"cargo": {"tag": the carts' tag, "at_least" / "below"}}: living carts with a cage on them
				if not (c[k] is Dictionary and c[k].has("tag")):
					out.append("%s: cargo needs a tag" % where)
			# act1-engine0: the difficulty, who is played, STAY, NEAR, SEEN
			"difficulty":
				for lv in (c[k] if c[k] is Array else [c[k]]):
					if not MISSION_LEVELS.has(String(lv)):
						out.append("%s: unknown difficulty %s (BRUTAL reads HARD's)" % [where, lv])
			"playing":
				if not sides.has(String(c[k])):
					out.append("%s: unknown side %s" % [where, c[k]])
			"stay", "near", "seen":
				var q: Variant = c[k]
				if not (q is Dictionary):
					out.append("%s: %s needs {...}" % [where, k])
				else:
					if k == "stay" and not areas.has(String(q.get("area", ""))):
						out.append("%s: stay in unknown area %s" % [where, q.get("area")])
					for sk in ["side", "to_side", "by"]:
						if q.has(sk) and not sides.has(String(q[sk])):
							out.append("%s: unknown side %s" % [where, q[sk]])
					if q.has("team") and not teams.has(String(q["team"])):
						out.append("%s: unknown team %s" % [where, q["team"]])
			# the TUTORIAL's conditions (what the player did: docs/tutorial.md)
			"selected", "camera_moved", "zoomed", "more", "built", "rooted", "crew", "group", "did", "gear_view", \
					"placing", "order", "res", "talked":
				var q: Variant = c[k]
				if q is Dictionary and q.has("kind"):
					for kk in (q["kind"] if q["kind"] is Array else [q["kind"]]):
						if not (String(kk) in ["any", "army"] or Defs.UNITS.has(String(kk)) or Defs.BUILDINGS.has(String(kk))):
							out.append("%s: %s of unknown kind %s" % [where, k, kk])
			"all", "any":
				for s in c[k]:
					_check_cond(s, where, out, sides, teams, areas, objs, trig)
			"not":
				_check_cond(c[k], where, out, sides, teams, areas, objs, trig)
			"count":
				var q: Dictionary = c[k]
				if q.has("area") and not areas.has(String(q["area"])):
					out.append("%s: unknown area %s" % [where, q["area"]])
				if q.has("side") and not sides.has(String(q["side"])):
					out.append("%s: unknown side %s" % [where, q["side"]])
				if q.has("team") and not teams.has(String(q["team"])):
					out.append("%s: unknown team %s" % [where, q["team"]])
			"done", "failed":
				if not objs.has(String(c[k])):
					out.append("%s: unknown objective %s" % [where, c[k]])
			"fired":
				if not trig.has(String(c[k])):
					out.append("%s: unknown trigger %s" % [where, c[k]])
			_:
				var r3 := MissionAct3.check_cond(String(k), c[k], sides, teams)      # (act3-engine0)
				if not bool(r3[0]):
					out.append("%s: unknown condition %s" % [where, k])
				elif String(r3[1]) != "":
					out.append("%s: %s" % [where, r3[1]])


static func _check_action(a: Variant, where: String, out: Array, m: Dictionary, sides: Array, teams: Array, areas: Dictionary, lines: Dictionary, objs: Array) -> void:
	if not (a is Dictionary) or (a as Dictionary).size() != 1:
		out.append("%s: an action must be one {name: value}" % where)
		return
	var k := String((a as Dictionary).keys()[0])
	var v: Variant = a[k]
	match k:
		"say":
			for id in v:
				if not lines.has(String(id)):
					out.append("%s: unknown line %s" % [where, id])
		"spawn", "build":
			if not teams.has(String(v.get("team", ""))):
				out.append("%s: %s for unknown team" % [where, k])
			if v.has("if"):
				_check_cond(v["if"], where, out, sides, teams, areas, objs, (m.get("triggers", []) as Array).map(func(t: Dictionary) -> String: return String(t.get("id", ""))))
			_check_placed(v, where, out, teams)
			if k == "build":
				if not Defs.BUILDINGS.has(String(v.get("kind", ""))):
					out.append("%s: build of unknown kind %s" % [where, v.get("kind")])
				if v.get("at") is String and not areas.has(String(v["at"])):
					out.append("%s: unknown area %s" % [where, v["at"]])
				return
			if v.has("as") and String(Rebels.role(String(v["as"])).get("kind", "")) != String(v.get("kind", "")):
				out.append("%s: role %s doesn't fit kind %s" % [where, v["as"], v.get("kind")])
			if not Defs.UNITS.has(String(v.get("kind", ""))):
				out.append("%s: spawn of unknown kind %s" % [where, v.get("kind")])
			if v.get("at") is String and not areas.has(String(v["at"])):
				out.append("%s: unknown area %s" % [where, v["at"]])
		"order":
			if not ["attack", "move", "hold", "stop", "patrol", "hunt", "root", "uproot", "route", "follow", "heel", "track", "take"].has(String(v.get("do", ""))):
				out.append("%s: unknown order %s" % [where, v.get("do")])
			if String(v.get("do", "")) == "route":
				if (v.get("route", []) as Array).is_empty():
					out.append("%s: a route needs its waypoints" % where)
				for w in v.get("route", []):
					if not areas.has(String(w)):
						out.append("%s: route through unknown area %s" % [where, w])
			if String(v.get("do", "")) == "follow" and String(v.get("leader", "")) == "":
				out.append("%s: follow needs a leader tag" % where)
			if v.has("to") and not areas.has(String(v["to"])):
				out.append("%s: unknown area %s" % [where, v["to"]])
			for ti in v.get("to_if", []):
				if not areas.has(String(ti.get("to", ""))):
					out.append("%s: unknown area %s" % [where, ti.get("to")])
		"objective":
			if not objs.has(String(v.get("id", ""))):
				out.append("%s: unknown objective %s" % [where, v.get("id")])
		"unmask":
			if not (v is Dictionary and v.has("tag")):
				out.append("%s: unmask needs a tag" % where)
		"ping" when v is Dictionary and v.has("tag") and not v.has("area"):
			pass          # (a01: a ping at the first living thing with the tag)
		"reveal", "ping", "camera":
			if not areas.has(String(v.get("area", ""))):
				out.append("%s: unknown area %s" % [where, v.get("area")])
		"give":
			if not teams.has(String(v.get("team", ""))):
				out.append("%s: give to unknown team" % where)
		"win", "lose":
			if not sides.has(String(v)):
				out.append("%s: unknown side %s" % [where, v])
		"mark", "flag", "clock", "counter", "tally", "name":
			pass
		"cart":
			# (a05) {"cart": {"tag": the creatures, "cart": the carts' tag, "freed": counter, "freed_tag", "caged": counter}}
			if not (v is Dictionary and v.has("tag") and v.has("cart")):
				out.append("%s: cart needs a tag and a cart" % where)
			for ck in ["freed", "caged"]:
				if v is Dictionary and v.has(ck) and not (m.get("counters", {}) as Dictionary).has(String(v[ck])):
					out.append("%s: cart: unknown counter %s" % [where, v[ck]])
		"cage", "pin", "carry", "spare", "pace", "floor", "heal", "max_hp", "burn", "nest_free", "wind", "remove", "douse", "brood_stage", "retag", "root_now":
			if k == "wind" and v is Dictionary and (v.has("team") or v.has("side")):
				# (d07) a wind of a whole team or side
				if v.has("team") and not teams.has(String(v["team"])):
					out.append("%s: wind of unknown team %s" % [where, v["team"]])
			elif not (v is Dictionary and v.has("tag")):
				out.append("%s: %s needs a tag" % [where, k])
			elif k == "burn" and v.get("spread") is Dictionary and String(v["spread"].get("tag", "")) == "":
				out.append("%s: a spreading fire needs the tag it spreads to" % where)
			elif k == "burn" and v.has("douse_side") and not sides.has(String(v["douse_side"])):
				out.append("%s: burn: unknown douse side %s" % [where, v["douse_side"]])
		# ---- act2-engine0 (docs/act2_engine0.md)
		"load", "unload":
			if not (v is Dictionary and (v.has("cart") or v.has("tag"))):
				out.append("%s: %s needs the carts' tag" % [where, k])
			elif v.has("lost") and not (m.get("counters", {}) as Dictionary).has(String(v["lost"])):
				out.append("%s: load: unknown counter %s" % [where, v["lost"]])
		"hide", "tracks", "leash", "brake":
			if not (v is Dictionary) or not (v.has("tag") or v.has("team") or v.has("side") or v.has("name") or (k == "brake" and v.has("faction"))):
				out.append("%s: %s needs a tag, team or side" % [where, k])
			else:
				if v.has("team") and not teams.has(String(v["team"])):
					out.append("%s: %s of unknown team %s" % [where, k, v["team"]])
				for sk in ["side", "from", "for"]:
					if v.has(sk) and not sides.has(String(v[sk])):
						out.append("%s: %s: unknown side %s" % [where, k, v[sk]])
				if k == "hide" and not v.has("from") and bool(v.get("on", true)):
					out.append("%s: hide needs the side it hides from (\"from\")" % where)
				if k == "tracks" and not v.has("for") and bool(v.get("on", true)):
					out.append("%s: tracks need the side that reads them (\"for\")" % where)
				if k == "leash" and bool(v.get("on", true)):
					if String(v.get("lure", "")) == "":
						out.append("%s: a leash needs its lure tag" % where)
					if not ["wander", "hunt", "root", "to"].has(String(v.get("loose", "wander"))):
						out.append("%s: leash: unknown loose %s" % [where, v.get("loose")])
					if String(v.get("loose", "")) == "to" and not areas.has(String(v.get("to", ""))):
						out.append("%s: leash: loose to an unknown area %s" % [where, v.get("to")])
					var br: Variant = v.get("breaks", {})
					if br is Dictionary and not br.is_empty() and (String(br.get("near", "")) == "" or not (teams.has(String(br.get("to", ""))) or String(br.get("to", "")) == "near")):
						out.append("%s: leash breaks need \"near\" (a tag) and \"to\" (a team, or \"near\": the team of the one it came near)" % where)
				if k == "brake" and v.has("faction") and not Defs.FACTIONS.has(String(v["faction"])):
					out.append("%s: brake: unknown faction %s" % [where, v["faction"]])
		"lure_post":
			if not (v is Dictionary) or String(v.get("tag", "")) == "":
				out.append("%s: a lure post needs a tag" % where)
			elif not bool(v.get("remove", false)):
				if v.get("at") is String and not areas.has(String(v["at"])) and String(v["at"]) == "":
					out.append("%s: a lure post needs \"at\"" % where)
				elif not v.has("at"):
					out.append("%s: a lure post needs \"at\"" % where)
				if v.get("pull") is Dictionary and v["pull"].has("then") and not areas.has(String(v["pull"]["then"])):
					out.append("%s: lure post: pull then to an unknown area %s" % [where, v["pull"]["then"]])
		"spread_convert":
			if not (v is Dictionary) or String(v.get("name", v.get("tag", ""))) == "":
				out.append("%s: spread_convert needs a name or tag" % where)
			elif not bool(v.get("stop", false)) and (String(v.get("tag", "")) == "" or not teams.has(String(v.get("to", "")))):
				out.append("%s: spread_convert needs the buildings' tag and \"to\" (a team)" % where)
		"ground":
			if not (v is Dictionary) or String(v.get("name", v.get("from", ""))) == "":
				out.append("%s: ground needs a name or from" % where)
			elif not bool(v.get("stop", false)):
				if not ["swamp", "gear"].has(String(v.get("kind", "gear"))):
					out.append("%s: ground: unknown kind %s (swamp / gear)" % [where, v.get("kind")])
				if v.has("team") and not teams.has(String(v["team"])):
					out.append("%s: ground of unknown team %s" % [where, v["team"]])
				if not v.has("from") and not v.has("at"):
					out.append("%s: ground needs \"from\" (a tag) or \"at\"" % where)
		"sap":
			if not (v is Dictionary) or not v.has("tag") or not v.has("to"):
				out.append("%s: sap needs a tag and \"to\"" % where)
			elif v["to"] is String and not areas.has(String(v["to"])):
				out.append("%s: sap to unknown area %s" % [where, v["to"]])
		"cast":
			# (d10) {"cast": {"tag", "spell", "near_foe"}}: scripted Mist Toads lay their fog
			if not (v is Dictionary and v.has("tag")) or not ["fog", "miasma"].has(String(v.get("spell", "fog"))):
				out.append("%s: cast needs a tag and a spell (fog / miasma)" % where)
		"tech":
			# (d10) {"tech": {"team", "id"}}: researches done at once
			if not (v is Dictionary) or not teams.has(String(v.get("team", ""))):
				out.append("%s: tech needs a known team" % where)
			else:
				for tk in (v["id"] if v.get("id") is Array else [v.get("id", "")]):
					if not Defs.RESEARCH.has(String(tk)):
						out.append("%s: tech: unknown research %s" % [where, tk])
		"chart":
			# (d04) {"chart": {"side", "team", "known": [areas], "dark", "on"}}: THE FOG OF THE UNMAPPED
			if not (v is Dictionary):
				out.append("%s: chart needs a dictionary" % where)
			elif bool(v.get("on", true)):
				if not sides.has(String(v.get("side", ""))):
					out.append("%s: chart: unknown side %s" % [where, v.get("side")])
				if v.has("team") and not teams.has(String(v["team"])):
					out.append("%s: chart: unknown team %s" % [where, v["team"]])
				for ka in v.get("known", []):
					if not areas.has(String(ka)):
						out.append("%s: chart: unknown area %s" % [where, ka])
		"show":
			# (a07) {"show": {"pages": [{"still", "lines"}]}}: a MID-MATCH SHOW
			if not (v is Dictionary) or (v.get("pages", []) as Array).is_empty():
				out.append("%s: a show needs its pages" % where)
			else:
				for pg in v["pages"]:
					if not (m.get("stills", {}) as Dictionary).has(String(pg.get("still", ""))):
						out.append("%s: show: unknown still %s" % [where, pg.get("still")])
					for lid in pg.get("lines", []):
						var li := String(lid.get("id", "")) if lid is Dictionary else String(lid)
						if not lines.has(li):
							out.append("%s: show: unknown line %s" % [where, li])
		"convert":
			if not teams.has(String(v.get("to", ""))):
				out.append("%s: convert to unknown team %s" % [where, v.get("to")])
			if v.has("area") and not areas.has(String(v["area"])):
				out.append("%s: unknown area %s" % [where, v["area"]])
		"unlock", "deny":
			if not teams.has(String(v.get("team", ""))):
				out.append("%s: %s for unknown team" % [where, k])
			for kk in (v["kind"] if v.get("kind") is Array else [v.get("kind", "")]):
				if not roster_known(String(kk)):
					out.append("%s: %s of unknown kind %s" % [where, k, kk])
		"sound":
			var sn := String(v.get("name", ""))
			if not (ResourceLoader.exists("res://assets/audio/%s.wav" % sn) or ResourceLoader.exists("res://assets/audio/%s.ogg" % sn)):
				out.append("%s: unknown sound %s" % [where, sn])
			if v.has("area") and not areas.has(String(v["area"])):
				out.append("%s: unknown area %s" % [where, v["area"]])
		"sleep", "wake":
			if not (v is Dictionary) or not (v.has("tag") or v.has("team") or v.has("side") or v.has("name")):
				out.append("%s: %s needs a tag, team, side or name" % [where, k])
			elif v.has("team") and not teams.has(String(v["team"])):
				out.append("%s: %s of unknown team %s" % [where, k, v["team"]])
			elif (v.has("side") and not sides.has(String(v["side"]))) or (v.has("by") and not sides.has(String(v["by"]))):
				out.append("%s: %s with an unknown side" % [where, k])
		"mist":
			_check_mist(v, where, out, sides, teams)
		"weather":
			if not ["snow", "rain", "mist", ""].has(String(v)):
				out.append("%s: unknown weather %s" % [where, v])
		"hurt":
			if not (v is Dictionary and v.has("tag")):
				out.append("%s: hurt needs a tag" % where)
		"light":
			var to := String(v.get("to", "")) if v is Dictionary else String(v)
			if not MissionRun.LIGHTS.has(to):
				out.append("%s: unknown light %s" % [where, to])
		"choice":
			if not (v is Dictionary) or String(v.get("id", "")) == "" or (v.get("options", []) as Array).is_empty():
				out.append("%s: a choice needs an id and options" % where)
			elif v.has("line") and not lines.has(String(v["line"])):
				out.append("%s: choice line %s unknown" % [where, v["line"]])
			elif v.has("side") and not sides.has(String(v["side"])):
				out.append("%s: choice for unknown side %s" % [where, v["side"]])
			else:
				for o in v["options"]:
					for a2 in o.get("do", []):
						_check_action(a2, where + " (choice %s)" % o.get("id", "?"), out, m, sides, teams, areas, lines, objs)
		"point":
			if v is Dictionary and v.has("area") and not areas.has(String(v["area"])):
				out.append("%s: point at unknown area %s" % [where, v["area"]])
			if v is Dictionary and v.has("ui") and not ["minimap", "card", "hotbar", "top", "groups", "objectives"].has(String(v["ui"])):
				out.append("%s: point at unknown ui %s" % [where, v["ui"]])
			if v is Dictionary and v.has("kind") and not (Defs.UNITS.has(String(v["kind"])) or Defs.BUILDINGS.has(String(v["kind"]))):
				out.append("%s: point at unknown kind %s" % [where, v["kind"]])
		_:
			var r3 := MissionAct3.check_action(k, v, sides, teams, areas, m.get("counters", {}))      # (act3-engine0)
			if not bool(r3[0]):
				out.append("%s: unknown action %s" % [where, k])
			elif String(r3[1]) != "":
				out.append("%s: %s" % [where, r3[1]])


static func _check_mist(v: Variant, where: String, out: Array, sides: Array, teams: Array) -> void:
	if not (v is Dictionary) or not v.has("sight"):
		out.append("%s: mist needs {\"sight\": share}" % where)
		return
	if v.has("side") and not sides.has(String(v["side"])):
		out.append("%s: mist on unknown side %s" % [where, v["side"]])
	if v.has("team") and not teams.has(String(v["team"])):
		out.append("%s: mist on unknown team %s" % [where, v["team"]])
