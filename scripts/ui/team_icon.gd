class_name TeamIcon
## THE ICONS' TEAM COLOUR (job icons-team-colour, docs/icons_team_colour.md; the owner 2026-11-29: "make the icons
## adaptive"). A unit's or building's portrait (assets/icons/<kind>.png) is a painting whose team red is a SHADED red
## (a Musketeer's coat, a Raptor's crest), not the sprites' flat key red, so the team shader can't swap it. Beside each
## portrait tools/icons/team_mask.py writes a mask (assets/icons/team_mask/<kind>.png: how much of each pixel is the
## team's red); here those pixels are painted in a colour, keeping the painting's light and shade, once per icon and
## colour (a small ImageTexture kept in a cache: no shader, so it works the same on the web's Compatibility renderer and
## in the HUD's single canvas item). An icon with no mask (commands, researches, an icon with no team red) comes back as
## it is.
##
## Which colour: what shows ONE owner's thing takes that owner's team colour (Game.team_colour: colour-blind help
## included); what shows no owner (how-to-play pages, the tutorial, lists of a faction's units) takes the FACTION's
## colour (faction()).

const MASK_DIR := "res://assets/icons/team_mask/"
## The palette slot (Defs.PALETTE) that IS each faction's colour: the Crown purple, the Clockwork red, the Brood green.
## (Also a skirmish player's default colour when free: Main._resolve_colours.)
const FACTION_SLOT := {"crown": 4, "clockwork": 1, "brood": 2}

static var _cache := {}        # "path|colour" -> Texture2D
static var _masks := {}        # icon path -> PackedByteArray (one byte a pixel) or empty
static var made := 0           # (how many recoloured icons were made: tests)
static var on := true          # (false: every icon as painted, the old look; the pictures' "before")


## A faction's own colour as shown (colour-blind help applied): the colour of its palette slot.
static func faction(f: String) -> Color:
	var slot: int = FACTION_SLOT.get(Defs.base_faction(f) if f != "" else f, -1)
	return ColourAccess.team(slot) if slot >= 0 else Color.RED


## `base` with its team red painted `col` (`base` itself when it has no mask, or `col` is the key red).
static func tinted(base: Texture2D, col: Color) -> Texture2D:
	if base == null or not on:
		return base
	var path := base.resource_path
	if path == "" or not path.begins_with("res://assets/icons/") or col == Color.RED:
		return base      # (Color.RED: nobody's, as painted)
	var key := path + "|" + col.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var m := _mask(path)
	var out: Texture2D = base
	if not m.is_empty():
		var img := base.get_image()
		if img != null:
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			if img.get_width() * img.get_height() == m.size():
				recolour(img, m, col)
				out = ImageTexture.create_from_image(img)
				made += 1
	_cache[key] = out
	return out


## The portrait of faction `f`'s kind `name` in the faction's colour (no owner: pages, lists).
static func of_faction(base: Texture2D, f: String) -> Texture2D:
	return tinted(base, faction(f))


## Does this icon have team red at all (a mask)?
static func has_mask(base: Texture2D) -> bool:
	return base != null and not _mask(base.resource_path).is_empty()


static func _mask(path: String) -> PackedByteArray:
	if _masks.has(path):
		return _masks[path]
	var mb := PackedByteArray()
	if path.begins_with("res://assets/icons/") and path.get_base_dir() == "res://assets/icons":
		var mp := MASK_DIR + path.get_file()
		if ResourceLoader.exists(mp):
			var t: Texture2D = load(mp)
			var im := t.get_image() if t != null else null
			if im != null:
				im = im.duplicate()
				if im.is_compressed():
					im.decompress()
				im.convert(Image.FORMAT_L8)
				mb = im.get_data()
	_masks[path] = mb
	return mb


## The sum (keep in step with tools/icons/team_mask.py recolour()): the red's brightness kept, its hue the colour's,
## its paleness (a highlight) kept as white; a dark colour lifted a little so its key red reads as the colour.
static func recolour(img: Image, mask: PackedByteArray, col: Color) -> void:
	var d := img.get_data()
	var lift := clampf(1.0 / maxf(maxf(col.r, maxf(col.g, col.b)), 0.3), 1.0, 1.6)
	for i in mask.size():
		var wb := mask[i]
		if wb == 0:
			continue
		var w := wb / 255.0
		var o := i * 4
		var r := d[o] / 255.0
		var g := d[o + 1] / 255.0
		var b := d[o + 2] / 255.0
		var v := maxf(r, maxf(g, b))
		var mn := minf(r, minf(g, b))
		var s := (v - mn) / v if v > 0.0 else 0.0
		var vl := minf(v * lift, 1.0)
		var nr := clampf(col.r * vl * s + v * (1.0 - s), 0.0, 1.0)
		var ng := clampf(col.g * vl * s + v * (1.0 - s), 0.0, 1.0)
		var nb := clampf(col.b * vl * s + v * (1.0 - s), 0.0, 1.0)
		d[o] = int(round((r * (1.0 - w) + nr * w) * 255.0))
		d[o + 1] = int(round((g * (1.0 - w) + ng * w) * 255.0))
		d[o + 2] = int(round((b * (1.0 - w) + nb * w) * 255.0))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## (a setting changed: colour-blind help) the colours are in the keys, so nothing is stale; the cache is only emptied
## to keep it small.
static func changed() -> void:
	_cache.clear()
	_masks.clear()
