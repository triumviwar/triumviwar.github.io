class_name StillReports
## STILL REVIEW (job still-review, docs/still_review.md): the reports on the campaign's painted stills. One report a
## still, kept in user://still_reports/<still id>.json: its MARKS (a box, an oval or a lasso drawn round a problem, in
## the picture's own pixels), each with a KIND and a NOTE (what is wanted instead), whether the designer has REVIEWED
## the still, the date and the game version. Made by the STILL MARKER (StillMarker), opened from the designer's STILLS
## VIEWER (StillViewer) or from the small report icon on a still in the campaign (StillReportIcon).
## Nothing here is ever sent anywhere: the text is copied to the clipboard and the marked pictures are saved files.

const DIR := "user://still_reports"
const STILLS := "res://campaign/stills"

## The kinds of problem, in the order the marker lists them: [id, label shown].
const KINDS := [
	["limb", "EXTRA OR MISSING LIMB"],
	["hands", "WRONG HANDS OR FINGERS"],
	["face", "FACE"],
	["weapon", "EXTRA OR MISSING WEAPON"],
	["colour", "WRONG UNIFORM OR COLOUR"],
	["era", "WRONG ERA OR OBJECT"],
	["text", "TEXT OR LETTERING"],
	["creature", "CREATURE ANATOMY"],
	["scale", "PERSPECTIVE OR SCALE"],
	["other", "OTHER"],
]
## What a redraw request needs to know about a kind (English only: the report is written for Claude).
const KIND_HELP := {
	"colour": "the game's colours: the Crown purple, the Clockwork red and brass, the Brood venom green, the rebels (the Free Assembly) green and black",
	"era": "the world is a gunpowder age (muskets, cannon, clockwork), Catholic and monarchist, in the year 2767; nothing modern",
	"creature": "the Brood is reptilian first (dinosaurs, reptiles), some insect at most",
	"text": "pictures carry no text at all; any lettering is to go",
}

static var _missions := {}          # still id prefix ("a01") -> {"id", "title"}
static var _captions := {}          # still path -> caption
static var _scanned := false
## (tests) the folder reports are kept in; tests point it elsewhere so a designer's own reports are never touched.
static var dir := DIR


static func kind_label(k: String) -> String:
	for it in KINDS:
		if it[0] == k:
			return String(it[1])
	return "OTHER"


static func kind_index(k: String) -> int:
	for i in KINDS.size():
		if KINDS[i][0] == k:
			return i
	return KINDS.size() - 1


## The still's id: its file name without the extension ("a01_03").
static func id_of(path: String) -> String:
	return path.get_file().get_basename()


static func path_of(id: String) -> String:
	for p in StillGallery.all():
		if id_of(p) == id:
			return p
	return STILLS + "/" + id + ".jpg"


static func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("user://") else dir)


static func json_path(id: String) -> String:
	return dir + "/" + id + ".json"


static func png_path(id: String) -> String:
	return dir + "/" + id + "_marked.png"


static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "dev"))


## A new, empty report.
static func blank(id: String) -> Dictionary:
	return {"still": id, "path": path_of(id), "marks": [], "reviewed": false, "updated": "", "version": version(), "by": ""}


static func has(id: String) -> bool:
	return FileAccess.file_exists(json_path(id))


static func load_report(id: String) -> Dictionary:
	var r := blank(id)
	if not has(id):
		return r
	var f := FileAccess.open(json_path(id), FileAccess.READ)
	if f == null:
		return r
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in (d as Dictionary):
			r[k] = d[k]
	if not (r["marks"] is Array):
		r["marks"] = []
	return r


## Keeps the report (and the picture with its marks drawn, when it has marks). A report with no marks and not reviewed
## is removed instead (nothing left to say about the still).
static func save_report(r: Dictionary, by := "") -> void:
	_ensure_dir()
	var id := String(r.get("still", ""))
	if id == "":
		return
	renumber(r)
	if (r["marks"] as Array).is_empty() and not bool(r.get("reviewed", false)):
		DirAccess.remove_absolute(json_path(id))
		DirAccess.remove_absolute(png_path(id))
		return
	r["updated"] = Time.get_datetime_string_from_system()
	r["version"] = version()
	if by != "":
		r["by"] = by
	var f := FileAccess.open(json_path(id), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(r, "\t"))
	f.close()
	if not (r["marks"] as Array).is_empty():
		var img := marked_image(r)
		if img:
			img.save_png(png_path(id))
	else:
		DirAccess.remove_absolute(png_path(id))


## Marks numbered 1, 2, 3 ... in their order (after one is deleted).
static func renumber(r: Dictionary) -> void:
	var n := 1
	for m in r["marks"]:
		m["n"] = n
		n += 1


static func mark_count(id: String) -> int:
	if not has(id):
		return 0
	return (load_report(id)["marks"] as Array).size()


static func reviewed(id: String) -> bool:
	return has(id) and bool(load_report(id).get("reviewed", false))


## Every still id with a report kept, sorted.
static func all_ids() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for fn in DirAccess.get_files_at(dir):
		if fn.get_extension() == "json":
			out.append(fn.get_basename())
	out.sort()
	return out


# ------------------------------------------------------------------ what the still is

static func _scan() -> void:
	if _scanned:
		return
	_scanned = true
	for fn in DirAccess.get_files_at("res://campaign/missions"):
		fn = fn.trim_suffix(".remap")
		if fn.get_extension() != "json":
			continue
		var f := FileAccess.open("res://campaign/missions/" + fn, FileAccess.READ)
		if f == null:
			continue
		var d: Variant = JSON.parse_string(f.get_as_text())
		if not (d is Dictionary):
			continue
		var mid := String(d.get("id", fn.get_basename()))
		var pre := mid.get_slice("_", 0)
		if not _missions.has(pre):
			_missions[pre] = {"id": mid, "title": String(d.get("title", mid))}
		var stills: Variant = d.get("stills", {})
		if stills is Dictionary:
			for k in stills:
				var st: Variant = stills[k]
				if st is Dictionary and String(st.get("image", "")) != "":
					var img := String(st["image"])
					# (the still's own mission's caption first: p01_01 is reused by many missions)
					if not _captions.has(img) or id_of(img).begins_with(pre + "_"):
						_captions[img] = String(st.get("caption", ""))


## The mission a still belongs to (by its id's prefix): {"id", "title"} or {}.
static func mission_of(id: String) -> Dictionary:
	_scan()
	return _missions.get(id.get_slice("_", 0), {})


static func caption_of(id: String) -> String:
	_scan()
	return String(_captions.get(path_of(id), ""))


## The group a still is listed under in the viewer: "a01  The Printing Houses".
static func group_of(id: String) -> String:
	var pre := id.get_slice("_", 0)
	var m := mission_of(id)
	return pre.to_upper() + ("   " + Loc.t(String(m["title"])) if not m.is_empty() else "")


# ------------------------------------------------------------------ the marks' shapes

## A mark's box in picture pixels (the lasso's bounding box).
static func bounds(m: Dictionary) -> Rect2:
	if String(m.get("shape", "box")) == "lasso":
		var pts: Array = m.get("points", [])
		if pts.is_empty():
			return Rect2()
		var r := Rect2(Vector2(pts[0][0], pts[0][1]), Vector2.ZERO)
		for p in pts:
			r = r.expand(Vector2(p[0], p[1]))
		return r
	var a: Array = m.get("rect", [0, 0, 0, 0])
	return Rect2(a[0], a[1], a[2], a[3])


## The mark's outline as points (a box's four corners, an oval's ring, the lasso's own points), closed.
static func outline(m: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var shape := String(m.get("shape", "box"))
	if shape == "lasso":
		for p in m.get("points", []):
			pts.append(Vector2(p[0], p[1]))
	elif shape == "ellipse":
		var r := bounds(m)
		var c := r.get_center()
		for k in 48:
			var a := TAU * k / 48.0
			pts.append(c + Vector2(cos(a) * r.size.x * 0.5, sin(a) * r.size.y * 0.5))
	else:
		var r := bounds(m)
		pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	if pts.size() > 0:
		pts.append(pts[0])
	return pts


## Is picture point p on (inside) mark m?
static func hit(m: Dictionary, p: Vector2) -> bool:
	var shape := String(m.get("shape", "box"))
	if shape == "box":
		return bounds(m).grow(4.0).has_point(p)
	if shape == "ellipse":
		return _in_ellipse(bounds(m).grow(4.0), p)
	var ol := outline(m)
	if ol.size() < 4:
		return false
	return Geometry2D.is_point_in_polygon(p, ol)


static func _in_ellipse(r: Rect2, p: Vector2) -> bool:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return false
	var d := (p - r.get_center()) / (r.size * 0.5)
	return d.length_squared() <= 1.05


static func move_mark(m: Dictionary, by: Vector2) -> void:
	if String(m.get("shape", "box")) == "lasso":
		var out: Array = []
		for p in m.get("points", []):
			out.append([roundf(float(p[0]) + by.x), roundf(float(p[1]) + by.y)])
		m["points"] = out
	else:
		var a: Array = m.get("rect", [0, 0, 0, 0])
		m["rect"] = [roundf(float(a[0]) + by.x), roundf(float(a[1]) + by.y), a[2], a[3]]


## In words: where on the picture the mark is ("upper left", "middle", "lower right").
static func where_words(r: Rect2, pic: Vector2) -> String:
	if pic.x <= 0.0 or pic.y <= 0.0:
		return ""
	var c := r.get_center() / pic
	var v := "upper" if c.y < 0.34 else ("lower" if c.y > 0.66 else "middle")
	var h := "left" if c.x < 0.34 else ("right" if c.x > 0.66 else "centre")
	if v == "middle" and h == "centre":
		return "the middle"
	if v == "middle":
		return "the middle " + h
	return v + " " + h


# ------------------------------------------------------------------ the text report

static func picture_size(path: String) -> Vector2:
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		if t:
			return t.get_size()
	return Vector2.ZERO


## The report in plain English, ready to paste to Claude (who turns it into one ChatGPT redraw request a still, with
## the marked picture attached as the reference).
static func report_text(r: Dictionary) -> String:
	var id := String(r.get("still", ""))
	var path := String(r.get("path", path_of(id)))
	var size := picture_size(path)
	var lines: Array = []
	lines.append("STILL REPORT: %s" % id)
	lines.append("Picture: %s (%d x %d px)" % [path, int(size.x), int(size.y)])
	var m := mission_of(id)
	if not m.is_empty():
		lines.append("Mission: %s, \"%s\"" % [String(m["id"]), String(m["title"])])
	var cap := caption_of(id)
	if cap != "":
		lines.append("What it shows (the mission's caption): %s" % cap)
	lines.append("Game version %s, saved %s%s" % [String(r.get("version", version())), String(r.get("updated", "")),
		(", by the " + String(r["by"])) if String(r.get("by", "")) != "" else ""])
	lines.append("Marked picture: %s (attach it as the reference: the numbered outlines are the problems)" % ProjectSettings.globalize_path(png_path(id)))
	if bool(r.get("reviewed", false)):
		lines.append("Reviewed: yes")
	var marks: Array = r.get("marks", [])
	if marks.is_empty():
		lines.append("No problems marked.")
	else:
		lines.append("Problems marked (%d):" % marks.size())
	for mk in marks:
		var b := bounds(mk)
		var shape := String(mk.get("shape", "box"))
		var sname: String = {"box": "box", "ellipse": "oval", "lasso": "outline"}.get(shape, shape)
		var k := String(mk.get("kind", "other"))
		var s := "%d. %s, %s round x %d-%d, y %d-%d (%s)." % [int(mk.get("n", 0)), kind_label(k), sname, int(b.position.x),
			int(b.end.x), int(b.position.y), int(b.end.y), where_words(b, size)]
		var note := String(mk.get("note", "")).strip_edges()
		s += " Wanted: " + (note if note != "" else "(no note: fix what is wrong there)")
		if KIND_HELP.has(k):
			s += " [" + String(KIND_HELP[k]) + "]"
		lines.append(s)
	lines.append("Keep everything not marked exactly as it is (the same painting, style, light and framing).")
	return "\n".join(lines)


# ------------------------------------------------------------------ the marked picture

## The still with every mark drawn on it, numbered (drawn pixel by pixel: it works headless and in the web build).
static func marked_image(r: Dictionary) -> Image:
	var img := _picture(String(r.get("path", path_of(String(r.get("still", ""))))))
	if img == null:
		return null
	var w := maxi(3, img.get_width() / 300)
	var ink := Color("#ffd21a")
	for mk in r.get("marks", []):
		var ol := outline(mk)
		for i in ol.size() - 1:
			_line(img, ol[i], ol[i + 1], w + 2, Color(0, 0, 0))
		for i in ol.size() - 1:
			_line(img, ol[i], ol[i + 1], w, ink)
	for mk in r.get("marks", []):
		var b := bounds(mk)
		var rad := maxf(14.0, img.get_width() / 70.0)
		var c := b.position + Vector2(-rad * 0.6, -rad * 0.6)
		c.x = clampf(c.x, rad, img.get_width() - rad)
		c.y = clampf(c.y, rad, img.get_height() - rad)
		_disc(img, c, rad + 2.0, Color(0, 0, 0))
		_disc(img, c, rad, ink)
		_digits(img, str(int(mk.get("n", 0))), c, rad, Color(0.05, 0.04, 0.03))
	return img


static func _picture(path: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		if t:
			img = t.get_image()
	if img == null or img.is_empty():
		img = Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _line(img: Image, a: Vector2, b: Vector2, w: int, col: Color) -> void:
	var n := maxi(1, int(a.distance_to(b)))
	var half := w / 2
	var bound := Rect2i(0, 0, img.get_width(), img.get_height())
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var rr := Rect2i(int(p.x) - half, int(p.y) - half, w, w).intersection(bound)
		if rr.size.x > 0 and rr.size.y > 0:
			img.fill_rect(rr, col)


static func _disc(img: Image, c: Vector2, rad: float, col: Color) -> void:
	for y in range(int(c.y - rad), int(c.y + rad) + 1):
		if y < 0 or y >= img.get_height():
			continue
		var dx := sqrt(maxf(0.0, rad * rad - (y - c.y) * (y - c.y)))
		var x0 := maxi(0, int(c.x - dx))
		var x1 := mini(img.get_width() - 1, int(c.x + dx))
		if x1 >= x0:
			img.fill_rect(Rect2i(x0, y, x1 - x0 + 1, 1), col)


## A 3 x 5 pixel font for the mark numbers.
const DIGITS := {
	"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
}


static func _digits(img: Image, s: String, c: Vector2, rad: float, col: Color) -> void:
	var cell := maxi(1, int(rad * 1.2 / 5.0))
	var gap := cell
	var w := s.length() * 3 * cell + (s.length() - 1) * gap
	if w > rad * 1.6:
		cell = maxi(1, int(rad * 1.6 / (s.length() * 4)))
		gap = cell
		w = s.length() * 3 * cell + (s.length() - 1) * gap
	var x := int(c.x - w * 0.5)
	var y := int(c.y - 2.5 * cell)
	for ch in s:
		var rows: Array = DIGITS.get(ch, DIGITS["0"])
		for ry in 5:
			for rx in 3:
				if String(rows[ry])[rx] == "1":
					var rr := Rect2i(x + rx * cell, y + ry * cell, cell, cell).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
					if rr.size.x > 0 and rr.size.y > 0:
						img.fill_rect(rr, col)
		x += 3 * cell + gap


# ------------------------------------------------------------------ export all

## Every report and marked picture copied into one new folder (user://still_reports/export_<date>/) with one text of
## them all (all_reports.txt). Returns {"folder": globalized path, "text": the whole text, "count": reports}.
static func export_all() -> Dictionary:
	_ensure_dir()
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	var folder := dir + "/export_" + stamp
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder) if folder.begins_with("user://") else folder)
	var texts: Array = []
	var n := 0
	for id in all_ids():
		var r := load_report(id)
		if (r["marks"] as Array).is_empty():
			continue           # (a reviewed still with nothing wrong: nothing to send)
		n += 1
		var img := marked_image(r)
		if img:
			img.save_png(folder + "/" + String(id) + "_marked.png")
		var f := FileAccess.open(folder + "/" + String(id) + ".json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(r, "\t"))
			f.close()
		texts.append(report_text(r).replace(ProjectSettings.globalize_path(png_path(id)), String(id) + "_marked.png (in this folder)"))
	var head := "STILL REPORTS from Triumviwar %s, %s: %d still(s) with problems marked. One still a redraw request; attach each still's _marked.png.\n\n" % [version(), Time.get_datetime_string_from_system(), n]
	var all := head + "\n\n".join(texts)
	var f2 := FileAccess.open(folder + "/all_reports.txt", FileAccess.WRITE)
	if f2:
		f2.store_string(all)
		f2.close()
	return {"folder": ProjectSettings.globalize_path(folder), "text": all, "count": n}
