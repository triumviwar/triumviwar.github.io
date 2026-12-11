class_name OccludedLook
extends Node2D
## UNITS HIDDEN BEHIND BIG SPRITES (the owner's playtest, 2026-10-30 19:13: a grub behind the Brood Mother can't be
## seen): as StarCraft 2 and Warcraft 3 do, a unit standing BEHIND a bigger picture that covers it (a building of any
## side, a rooted Brood creature, a big creature: the Mother, a father, a Pendulum...) is drawn again ON TOP as a
## SILHOUETTE: a flat translucent fill in its side's colour with a bright rim (SHADER), over the picture hiding it.
## Cheap for big battles: only YOUR units and the selected ones are looked at, only those whose picture overlaps a
## coverer's picture drawn in front of them (sorted lower on the screen), only on screen; the list is redone
## SCAN times a second (Game.occluded_layer, z 2: over the buildings and walkers, under the flyers and fog).
##
## ONLY WHEN REALLY HIDDEN (the owner's playtest, 2026-10-31: "any contact the unit has with a building triggers a
## shadow... the gears supposedly count, so mostly all of the Clockwork workers are showing the shadow"; 0.25.2,
## docs/bars_ghost_sil.md): a unit counts as hidden only where the coverer's picture is really drawn over it: it sorts
## behind it (its feet above the coverer's base line) and the coverer's OPAQUE pixels lie over at least COVER of the
## unit's own opaque pixels (both looked up in a 1-bit alpha mask of each texture, _mask, sampled on a SAMPLES grid).
## The ground (gear rings, floor plates, brass plates, decals) is never a coverer: only building and creature sprites
## are. And only the COVERED PART of the unit is drawn as a silhouette: each silhouette is a pooled Sprite2D whose
## shader keeps a pixel only where the coverer's own picture is opaque there (the mask_* uniforms). A coverer with no
## plain sprite (a rooted Brood creature: BroodRoot.body_rect) is a rect as before, and the whole unit shows.
##
## BUILDINGS BEHIND BUILDINGS (the owner, 2026-12-11: "When we have a structure behind a structure we need it
## highlighted like the units get"; docs/building_silhouettes.md): the same look for a building (or a rooted Brood
## creature) tucked behind a taller building or rooted creature drawn in front of it: a Farm or a Cottage behind a Town
## Hall shows its covered part as a silhouette in its side's colour over the hall, and a click there picks it
## (Game.entity_at asks building_at). Any building on show (yours, an ally's, an enemy's while you see it: an enemy's
## building out of sight is hidden by the fog and never looked at); not plans (ghost sites), walls or gates (one-tile
## pieces), nor a sliver: at least BCOVER of its picture covered. Looked for every BSCAN_EVERY scans (they don't walk).

const SCAN := 0.1                # s between two looks for hidden units (the silhouettes themselves follow every frame)
const BIG_R := 22.0              # a walking creature this big (radius) covers the units behind it
const FILL := 0.42               # the fill's opacity; the rim is drawn at RIM
const RIM := 0.95
const COVER := 0.3               # share of the unit's opaque pixels the coverer's opaque pixels must lie over
const SAMPLES := Vector2i(6, 8)  # the grid over the unit's frame where both masks are looked up
const FAR_ZOOM := 0.8           # (perf-late-game) the camera zoomed out farther than this: SCAN half as often
const MAX_SIL := 64              # silhouettes drawn at most (the pool)
const BCOVER := 0.15             # buildings: share of the building's opaque pixels the coverer must lie over
const BFILL := 0.45              # buildings: the fill's opacity (as a unit's 0.42: lighter hid it on a red roof)
const BSAMPLES := Vector2i(10, 10)   # buildings: the sample grid (bigger pictures)
const BSCAN_EVERY := 2           # buildings are looked for every this many unit scans
const MAX_BSIL := 24             # building silhouettes drawn at most
const SHADER := """
shader_type canvas_item;
uniform sampler2D mask_tex : filter_nearest;
uniform vec2 mask_x = vec2(0.0);
uniform vec2 mask_y = vec2(0.0);
uniform vec2 mask_o = vec2(0.0);
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float use_mask = 0.0;
varying vec4 tint;
varying vec2 wpos;
void vertex() {
	tint = COLOR;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float n = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float rim = step(0.5, a) * (1.0 - step(0.5, n));
	float m = 1.0;
	if (use_mask > 0.5) {
		vec2 muv = mask_x * wpos.x + mask_y * wpos.y + mask_o;
		bool inside = muv.x >= mask_rect.x && muv.y >= mask_rect.y && muv.x <= mask_rect.z && muv.y <= mask_rect.w;
		m = inside ? step(0.5, texture(mask_tex, muv).a) : 0.0;
	}
	COLOR = vec4(mix(tint.rgb, vec3(1.0), rim * 0.35), step(0.5, a) * mix(tint.a, %s, rim) * m);
}
"""

static var on := true          # (off: no silhouettes; the tests' before/after pictures)
static var on_buildings := true  # (off: no building silhouettes; the before pictures of docs/building_silhouettes.md)
static var _masks := {}        # Texture2D -> BitMap of its alpha (null: none to read: counted as opaque)
var game: Node = null
var hidden_units: Array = []     # the units drawn as silhouettes now (the tests read it)
var cover_of := {}               # Unit -> the Sprite2D covering it (null: a rect coverer, the whole unit shows)
var _t := 0.0
var _shader: Shader
var _pool: Array = []            # Sprite2D silhouettes (each with its own ShaderMaterial)
var hidden_buildings: Array = []  # the buildings (and rooted Brood creatures) drawn as silhouettes now (the tests read it)
var bcover_of := {}              # Entity -> the Sprite2D covering it
var _bpool: Array = []           # their silhouettes
var _bscan := 0                  # unit scans since the buildings were looked for
var _bnode: Node2D               # building silhouettes (drawn first: under the units' ones)
var _unode: Node2D               # unit silhouettes


func _ready() -> void:
	z_index = 2
	_shader = Shader.new()
	_shader.code = SHADER % str(RIM)
	_bnode = Node2D.new()
	add_child(_bnode)
	_unode = Node2D.new()
	add_child(_unode)


func _process(delta: float) -> void:
	var pt := Time.get_ticks_usec()
	_t -= delta
	if _t <= 0.0:
		# (perf-late-game: zoomed far out, where the units are small and every unit and building is in view, half as often)
		_t = SCAN * (2.0 if game != null and game.camera != null and game.camera.zoom.x < FAR_ZOOM else 1.0)
		if PerfMode.speed():
			_t *= 2.0             # (SPEED, a phone's default: the hidden units looked for 5 times a second; perf-phone)
		scan()
		Prof.add("silhouettes/scan", pt)
	_follow()
	Prof.add("silhouettes", pt)


## What covers a unit: [its picture's rect, the y it is sorted at, the coverer, its Sprite2D or null] for each building and
## big creature in view.
func _coverers(vr: Rect2) -> Array:
	var out: Array = []
	for b in game.buildings:
		if b.dead or not b.visible:
			continue
		var r: Rect2 = b.sprite_rect()
		if r.size.x > 1.0 and vr.intersects(r):
			var bs: Sprite2D = b.sprite if b.sprite != null and b.sprite.visible and b.sprite.texture != null else null
			out.append([_sprite_rect(bs) if bs != null else r, b.global_position.y, b, bs])
	for u in game.units:
		if u.dead or not u.visible or u.is_air() or u.sprite == null:
			continue
		var rooted: bool = u._k_nb and BroodRoot.has_fp(u)
		if not rooted and u.radius < BIG_R and u.kind != BroodNew.QUEEN:
			continue
		if u._k_nb:
			var r: Rect2 = BroodRoot.body_rect(u)
			if r.size.x > 1.0 and vr.intersects(r):
				out.append([r, BroodRoot.sort_y(u), u, null])
		else:
			var r2 := _sprite_rect(u.sprite)
			if r2.size.x > 1.0 and vr.intersects(r2):
				out.append([r2, u.position.y, u, u.sprite])
	return out


## Looks again for the units hidden behind a bigger picture.
func scan() -> void:
	_bscan -= 1
	if _bscan <= 0:
		_bscan = BSCAN_EVERY
		scan_buildings()
	hidden_units.clear()
	cover_of.clear()
	if game == null or not on:
		return
	var vr: Rect2 = game.view_rect.grow(64.0)
	var me: int = game.human
	if me < 0 and not game.selection.any(func(e) -> bool: return e is Unit):
		return                    # (perf-late-game: watching with no unit selected nobody is looked at: nothing to find)
	var cov := _coverers(vr)
	if cov.is_empty():
		return
	var best := {}               # Unit -> [share covered, coverer sprite]
	# (qa-perf, 0.33.8: the selection as a set, each sprite's mask facts read once a scan, and the 48 samples looked
	# up in one loop (_share): the same answers; in a 200-a-side musket battle with cannons the scan took up to 16 ms)
	var sel := {}
	for e in game.selection:
		sel[e] = true
	var preps := {}              # Sprite2D -> _prep (its rect, transform, frame, mask: they don't change during a scan)
	for c in cov:
		var cr: Rect2 = c[0]
		var cs: Sprite2D = c[3]
		var pc: Array = []
		if cs != null:
			pc = _prep(cs)
		for u in game.units_near(cr.get_center(), cr.size.length() * 0.5 + 40.0):
			if u == c[2] or u.dead or not u.visible or u.is_air() or u.sprite == null or not u.sprite.visible:
				continue
			if not (u.team == me or sel.has(u)):
				continue
			if u._k_nb and BroodRoot.has_fp(u):
				continue          # (rooted itself: a structure)
			if u.position.y >= float(c[1]):
				continue          # (in front of it: drawn over it already)
			var ur := _sprite_rect(u.sprite)
			if not ur.intersects(cr):
				continue
			var share := 0.0
			if cs == null:
				share = ur.intersection(cr).get_area() / maxf(ur.get_area(), 1.0)
				if share < 0.25:
					continue      # (barely touched: still seen)
			else:
				var us: Sprite2D = u.sprite
				if not preps.has(us):
					preps[us] = _prep(us)
				share = _share(preps[us], ur, pc, cr)
				if share < COVER:
					continue      # (the coverer's picture doesn't really lie over it: its empty corners, its edges)
			if not best.has(u) or share > float(best[u][0]):
				best[u] = [share, cs]
	for u in best:
		hidden_units.append(u)
		cover_of[u] = best[u][1]
		if hidden_units.size() >= MAX_SIL:
			break


## The share of sprite s's opaque pixels (on a SAMPLES grid over its frame) that sprite c's opaque pixels lie over.
## (Each sprite's rect, transform, frame and mask are read once for the 48 samples, not once a sample: opaque_at's own
## sums, the same answer. docs/perf_armies.md)
static func covered_share(s: Sprite2D, c: Sprite2D) -> float:
	var r := _sprite_rect(s)
	var cr := _sprite_rect(c)
	var ps := _prep(s)
	var pc := _prep(c)
	var mine := 0
	var hit := 0
	for j in SAMPLES.y:
		for i in SAMPLES.x:
			var p := r.position + Vector2((float(i) + 0.5) / float(SAMPLES.x) * r.size.x, (float(j) + 0.5) / float(SAMPLES.y) * r.size.y)
			if not _opq(ps, p):
				continue
			mine += 1
			if cr.has_point(p) and _opq(pc, p):
				hit += 1
	return float(hit) / float(mine) if mine > 0 else 0.0


## covered_share with both sprites' parts read already (_prep) and their rects given: the same samples, the same
## sums and the same answer, without a call per sample.
static func _share(ps: Array, r: Rect2, pc: Array, cr: Rect2, sm := SAMPLES) -> float:
	if ps.is_empty():
		return 0.0
	var dst: Rect2 = ps[0]
	var inv: Transform2D = ps[1]
	var fh: bool = ps[2]
	var fv: bool = ps[3]
	var bm: BitMap = ps[4]
	var src: Rect2 = ps[5]
	var bs: Vector2i = ps[6]
	var c_ok := not pc.is_empty()
	var cdst: Rect2 = pc[0] if c_ok else Rect2()
	var cinv: Transform2D = pc[1] if c_ok else Transform2D()
	var cfh: bool = pc[2] if c_ok else false
	var cfv: bool = pc[3] if c_ok else false
	var cbm: BitMap = pc[4] if c_ok else null
	var csrc: Rect2 = pc[5] if c_ok else Rect2()
	var cbs: Vector2i = pc[6] if c_ok else Vector2i.ZERO
	var mine := 0
	var hit := 0
	for j in sm.y:
		for i in sm.x:
			var p := r.position + Vector2((float(i) + 0.5) / float(sm.x) * r.size.x, (float(j) + 0.5) / float(sm.y) * r.size.y)
			# (_opq(ps, p))
			var lp: Vector2 = inv * p
			var u := (lp.x - dst.position.x) / dst.size.x
			var v := (lp.y - dst.position.y) / dst.size.y
			if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
				continue
			if bm != null:
				if fh:
					u = 1.0 - u
				if fv:
					v = 1.0 - v
				if not bm.get_bit(clampi(int(src.position.x + u * src.size.x), 0, bs.x - 1), clampi(int(src.position.y + v * src.size.y), 0, bs.y - 1)):
					continue
			mine += 1
			if not c_ok or not cr.has_point(p):
				continue
			# (_opq(pc, p))
			var lq: Vector2 = cinv * p
			var cu := (lq.x - cdst.position.x) / cdst.size.x
			var cv := (lq.y - cdst.position.y) / cdst.size.y
			if cu < 0.0 or cv < 0.0 or cu >= 1.0 or cv >= 1.0:
				continue
			if cbm != null:
				if cfh:
					cu = 1.0 - cu
				if cfv:
					cv = 1.0 - cv
				if not cbm.get_bit(clampi(int(csrc.position.x + cu * csrc.size.x), 0, cbs.x - 1), clampi(int(csrc.position.y + cv * csrc.size.y), 0, cbs.y - 1)):
					continue
			hit += 1
	return float(hit) / float(mine) if mine > 0 else 0.0


## What opaque_at reads of a sprite, read once: [its rect, its inverse transform, flip h, flip v, its mask, its frame].
static func _prep(s: Sprite2D) -> Array:
	var dst := s.get_rect()
	if dst.size.x <= 0.0 or dst.size.y <= 0.0:
		return []
	var bm: BitMap = _mask(s.texture)
	return [dst, s.get_global_transform().affine_inverse(), s.flip_h, s.flip_v, bm, _src_rect(s) if bm != null else Rect2(),
		bm.get_size() if bm != null else Vector2i.ZERO]


## opaque_at with the sprite's parts read once (_prep).
static func _opq(pr: Array, p: Vector2) -> bool:
	if pr.is_empty():
		return false
	var dst: Rect2 = pr[0]
	var lp: Vector2 = (pr[1] as Transform2D) * p
	var u := (lp.x - dst.position.x) / dst.size.x
	var v := (lp.y - dst.position.y) / dst.size.y
	if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
		return false
	if pr[2]:
		u = 1.0 - u
	if pr[3]:
		v = 1.0 - v
	var bm: BitMap = pr[4]
	if bm == null:
		return true
	var src: Rect2 = pr[5]
	var bs: Vector2i = pr[6]
	var x := clampi(int(src.position.x + u * src.size.x), 0, bs.x - 1)
	var y := clampi(int(src.position.y + v * src.size.y), 0, bs.y - 1)
	return bm.get_bit(x, y)


## Is sprite s drawn opaque at world point p (its current frame, through its 1-bit alpha mask)?
static func opaque_at(s: Sprite2D, p: Vector2) -> bool:
	var dst := s.get_rect()
	if dst.size.x <= 0.0 or dst.size.y <= 0.0:
		return false
	var lp := s.get_global_transform().affine_inverse() * p
	var u := (lp.x - dst.position.x) / dst.size.x
	var v := (lp.y - dst.position.y) / dst.size.y
	if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
		return false
	if s.flip_h:
		u = 1.0 - u
	if s.flip_v:
		v = 1.0 - v
	var bm: BitMap = _mask(s.texture)
	if bm == null:
		return true
	var src := _src_rect(s)
	var x := clampi(int(src.position.x + u * src.size.x), 0, bm.get_size().x - 1)
	var y := clampi(int(src.position.y + v * src.size.y), 0, bm.get_size().y - 1)
	return bm.get_bit(x, y)


## A texture's alpha as a BitMap (made once, kept).
static func _mask(t: Texture2D) -> BitMap:
	if t == null:
		return null
	if _masks.has(t):
		return _masks[t]
	if _masks.size() > 400:
		_masks.clear()
	var bm: BitMap = null
	var img := t.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		bm = BitMap.new()
		bm.create_from_image_alpha(img, 0.5)
	_masks[t] = bm
	return bm


## The y a building or a rooted Brood creature is drawn in order at (lower = in front), its sprite, its picture's rect.
func _structure(e: Node2D) -> Array:
	if e is Building:
		var b := e as Building
		var bs: Sprite2D = b.sprite
		if bs == null or bs.texture == null or not bs.visible:
			return []
		# (a Farm, a Mill: their parts sort on their own, the body at its sprite; the rest at the building's base point)
		var y: float = bs.global_position.y if b.y_sort_enabled else b.global_position.y
		return [y, bs, _sprite_rect(bs)]
	var u := e as Unit
	var us: Sprite2D = u.sprite
	if us == null or us.texture == null or not us.visible:
		return []
	return [BroodRoot.sort_y(u), us, _sprite_rect(us)]


## Looks again for the buildings (and rooted Brood creatures) hidden behind another one drawn in front of them.
func scan_buildings() -> void:
	hidden_buildings.clear()
	bcover_of.clear()
	if game == null or not on or not on_buildings:
		return
	var vr: Rect2 = game.view_rect.grow(64.0)
	var st: Array = []           # [entity, sort y, sprite, rect, may be hidden, covers]
	for b in game.buildings:
		if b.dead or not b.visible or b.ghost:
			continue
		var sb := _structure(b)
		if sb.is_empty() or not vr.intersects(sb[2]) or (sb[2] as Rect2).size.x < 2.0:
			continue
		var small: bool = b.size.x <= 1 and b.size.y <= 1     # (a palisade piece, a gate: neither hidden nor a coverer)
		if small:
			continue
		st.append([b, sb[0], sb[1], sb[2]])
	for u in game.units:
		if u.dead or not u.visible or not u._k_nb or not BroodRoot.has_fp(u):
			continue
		var su := _structure(u)
		if su.is_empty() or not vr.intersects(su[2]) or (su[2] as Rect2).size.x < 2.0:
			continue
		st.append([u, su[0], su[1], su[2]])
	if st.size() < 2:
		return
	var preps := {}
	var best := {}               # entity -> [share, coverer sprite]
	for a in st:                 # a: the one that may be hidden
		var ar: Rect2 = a[3]
		var ay: float = a[1]
		for c in st:             # c: drawn in front of it?
			if c == a or float(c[1]) <= ay + 0.5:
				continue
			var cr: Rect2 = c[3]
			if not ar.intersects(cr):
				continue
			var asp: Sprite2D = a[2]
			var csp: Sprite2D = c[2]
			if not preps.has(asp):
				preps[asp] = _prep(asp)
			if not preps.has(csp):
				preps[csp] = _prep(csp)
			var share := _share(preps[asp], ar, preps[csp], cr, BSAMPLES)
			if share < BCOVER:
				continue
			if not best.has(a[0]) or share > float(best[a[0]][0]):
				best[a[0]] = [share, csp]
	for e in best:
		hidden_buildings.append(e)
		bcover_of[e] = best[e][1]
		if hidden_buildings.size() >= MAX_BSIL:
			break


## The hidden building whose silhouette is drawn at world point p (its own picture and its coverer's both opaque
## there), or null: a click on the silhouette picks it (Game.entity_at).
func building_at(p: Vector2) -> Building:
	var best: Building = null
	var by := -INF
	for e in hidden_buildings:
		if not (e is Building) or not is_instance_valid(e) or e.dead or not e.visible:
			continue
		var s: Sprite2D = (e as Building).sprite
		var c = bcover_of.get(e)
		if s == null or s.texture == null or c == null or not is_instance_valid(c):
			continue
		if opaque_at(s, p) and opaque_at(c, p):
			var y: float = (e as Building).global_position.y
			if y > by:               # (of two silhouettes there, the one drawn in front)
				by = y
				best = e
	return best


func _copy_sil(sil: Sprite2D, s: Sprite2D, col: Color, c) -> void:
	sil.visible = true
	sil.texture = s.texture
	sil.centered = s.centered
	sil.offset = s.offset
	sil.flip_h = s.flip_h
	sil.flip_v = s.flip_v
	sil.region_enabled = s.region_enabled
	sil.region_rect = s.region_rect
	sil.hframes = maxi(1, s.hframes)
	sil.vframes = maxi(1, s.vframes)
	sil.frame = clampi(s.frame, 0, sil.hframes * sil.vframes - 1)
	sil.global_transform = s.get_global_transform()
	sil.self_modulate = col
	var m: ShaderMaterial = sil.material
	if c != null and is_instance_valid(c) and (c as Sprite2D).texture != null:
		_set_mask(m, c)
	else:
		m.set_shader_parameter("use_mask", 0.0)


## Each frame: the building silhouettes follow their pictures (a site rising, a mill turning) and their coverers'.
func _follow_buildings() -> void:
	var n := 0
	for e in hidden_buildings:
		if not is_instance_valid(e) or e.dead or not e.visible:
			continue
		var s: Sprite2D = e.sprite
		if s == null or s.texture == null or not s.visible:
			continue
		while _bpool.size() <= n:
			var sp := Sprite2D.new()
			var m := ShaderMaterial.new()
			m.shader = _shader
			sp.material = m
			(_bnode if _bnode != null else self).add_child(sp)
			_bpool.append(sp)
		var col: Color = e.cloth_colour()
		col.a = BFILL
		_copy_sil(_bpool[n], s, col, bcover_of.get(e))
		n += 1
	for i in range(n, _bpool.size()):
		(_bpool[i] as Sprite2D).visible = false


## Each frame: the pooled silhouettes follow their units' sprites (frame, flip, place) and their coverers' pictures.
func _follow() -> void:
	_follow_buildings()
	var n := 0
	for u in hidden_units:
		if not is_instance_valid(u) or u.dead:
			continue
		var s: Sprite2D = u.sprite
		if s == null or s.texture == null or not s.visible:
			continue
		var sil := _sil(n)
		n += 1
		sil.visible = true
		sil.texture = s.texture
		sil.centered = s.centered
		sil.offset = s.offset
		sil.flip_h = s.flip_h
		sil.flip_v = s.flip_v
		sil.region_enabled = s.region_enabled
		sil.region_rect = s.region_rect
		sil.hframes = maxi(1, s.hframes)
		sil.vframes = maxi(1, s.vframes)
		sil.frame = clampi(s.frame, 0, sil.hframes * sil.vframes - 1)
		sil.global_transform = s.get_global_transform()
		var col: Color = u.cloth_colour()
		col.a = FILL
		sil.self_modulate = col
		var m: ShaderMaterial = sil.material
		var c = cover_of.get(u)
		if c != null and is_instance_valid(c) and (c as Sprite2D).texture != null:
			_set_mask(m, c)
		else:
			m.set_shader_parameter("use_mask", 0.0)
	for i in range(n, _pool.size()):
		(_pool[i] as Sprite2D).visible = false


func _sil(i: int) -> Sprite2D:
	while _pool.size() <= i:
		var sp := Sprite2D.new()
		var m := ShaderMaterial.new()
		m.shader = _shader
		sp.material = m
		(_unode if _unode != null else self).add_child(sp)
		_pool.append(sp)
	return _pool[i]


## The mask uniforms: world point -> the coverer's texture UV (its frame, flip and place now), and its frame's UV rect.
static func _set_mask(m: ShaderMaterial, c: Sprite2D) -> void:
	var ts := c.texture.get_size()
	var dst := c.get_rect()
	var src := _src_rect(c)
	if dst.size.x <= 0.0 or dst.size.y <= 0.0 or ts.x <= 0.0 or ts.y <= 0.0:
		m.set_shader_parameter("use_mask", 0.0)
		return
	var ax := src.size.x / (dst.size.x * ts.x)
	var bx := (src.position.x - dst.position.x * src.size.x / dst.size.x) / ts.x
	if c.flip_h:
		ax = -ax
		bx = (src.position.x + src.size.x + dst.position.x * src.size.x / dst.size.x) / ts.x
	var ay := src.size.y / (dst.size.y * ts.y)
	var by := (src.position.y - dst.position.y * src.size.y / dst.size.y) / ts.y
	if c.flip_v:
		ay = -ay
		by = (src.position.y + src.size.y + dst.position.y * src.size.y / dst.size.y) / ts.y
	var xf := Transform2D(Vector2(ax, 0.0), Vector2(0.0, ay), Vector2(bx, by)) * c.get_global_transform().affine_inverse()
	m.set_shader_parameter("mask_tex", c.texture)
	m.set_shader_parameter("mask_x", xf.x)
	m.set_shader_parameter("mask_y", xf.y)
	m.set_shader_parameter("mask_o", xf.origin)
	m.set_shader_parameter("mask_rect", Vector4(src.position.x / ts.x, src.position.y / ts.y, src.end.x / ts.x, src.end.y / ts.y))
	m.set_shader_parameter("use_mask", 1.0)


## The frame of the sprite's texture it shows now (as Sprite2D picks it).
static func _src_rect(s: Sprite2D) -> Rect2:
	var base := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
	var fs := base.size / Vector2(maxi(1, s.hframes), maxi(1, s.vframes))
	return Rect2(base.position + Vector2(s.frame % maxi(1, s.hframes), s.frame / maxi(1, s.hframes)) * fs, fs)


## Where a sprite is drawn in the world.
static func _sprite_rect(s: Sprite2D) -> Rect2:
	if s == null:
		return Rect2()
	var r := s.get_rect()
	var xf := s.get_global_transform()
	var a: Vector2 = xf * r.position
	var b: Vector2 = xf * r.end
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
