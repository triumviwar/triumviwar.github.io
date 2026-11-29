class_name AchBadge
extends Control
## An achievement's badge (docs/achievements.md): the owner's painted medal when it is there
## (assets/achievements/<id>.png, put there by tools/import_achievements.py), else a stand-in drawn in code: a round
## oil-medal look, a gold beaded rim round a disc in the achievement's colour, its glyph struck in the middle.
## Locked: the same picture in black and white, darker (a shader, so the painted ones need no second file here).

var id := ""
## null: from the file (earned or not); true / false: forced (the banner shows it earned).
var locked: Variant = null
## A hidden achievement not earned yet: a plain "?" medal.
var secret := false

const DIR := "res://assets/achievements"
const GREY := """
shader_type canvas_item;
uniform float grey = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(l * 0.8), grey);
	COLOR = c;
}
"""
static var _shader: Shader = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GREY
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("grey", 1.0 if is_locked() else 0.0)
	material = m
	resized.connect(queue_redraw)


func is_locked() -> bool:
	return bool(locked) if locked != null else not Achievements.unlocked(id)


static func picture(aid: String) -> Texture2D:
	var p := DIR + "/" + aid + ".png"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var r := s * 0.5 - 1.0
	var tex := picture(id) if not secret else null
	if tex != null:
		draw_texture_rect(tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
		return
	var e := Achievements.entry(id)
	var col: Color = Achievements.COL.get(String(e.get("col", "gold")), Achievements.COL["gold"])
	if secret:
		col = Color(0.2, 0.18, 0.16)
	# the rim: dark edge, gold band with beads, a thin bright inner line
	draw_circle(c, r, Color(0.12, 0.08, 0.03))
	draw_circle(c, r * 0.95, Color("#b8902f"))
	draw_circle(c, r * 0.88, Color("#7a5a1c"))
	for i in 24:
		var a := TAU * i / 24.0
		draw_circle(c + Vector2.from_angle(a) * r * 0.915, maxf(1.0, r * 0.035), Color("#e8cd7a"))
	# the disc: the colour, shaded like a painted medal (light from the top left)
	var steps := 10
	for i in steps:
		var k := float(i) / steps
		var shade := col.darkened(0.45 * (1.0 - k)).lightened(0.25 * k * k)
		draw_circle(c - Vector2(r, r) * 0.12 * k, r * 0.82 * (1.0 - k * 0.55), shade)
	draw_arc(c, r * 0.82, 0.0, TAU, 48, Color(0.95, 0.85, 0.55, 0.8), maxf(1.0, r * 0.03), true)
	# the glyph, struck in gold with a dark shadow
	var g := "?" if secret else String(e.get("glyph", "?"))
	var f := UiStyle.title_font()
	var fs := int(r * (0.95 if g.length() <= 1 else (0.78 if g.length() == 2 else (0.6 if g.length() == 3 else 0.46))))
	var w := f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > r * 1.3:
		fs = int(fs * r * 1.3 / w)
		w = f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := c + Vector2(-w * 0.5, fs * 0.35)
	draw_string(f, base + Vector2(1.5, 2), g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.65))
	draw_string(f, base, g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f2d98a"))
