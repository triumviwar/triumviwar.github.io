extends RefCounted
## THE PAINTED WAR MAPS UP CLOSE (docs/war_map_zoom.md): draws a map's painted sheet on a canvas item of its own,
## behind its map (the campaign's WarMap, the World War's WWMap), with the painted-sheet shader
## (shaders/painted_sheet.gdshader: bicubic when zoomed in, a few taps when shrunk, a light sharpen and paper grain up
## close) and linear filtering. The map's own drawing (territory, seals, names, tokens) stays on the map's canvas item,
## untouched by the shader. Drawn in the same frame as the map (no lag while panning): the map calls draw() from its
## _draw().

const SHADER := "res://shaders/painted_sheet.gdshader"
static var _mat: ShaderMaterial
var _rid := RID()
var _bg := RID()                   # the background under the sheet (no shader)
## Off: the sheet is drawn plain (linear filtering only), as a test and for measuring.
static var shader_on := true


static func material() -> ShaderMaterial:
	if _mat == null and ResourceLoader.exists(SHADER):
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER)
	return _mat


## The layer under `host` (a CanvasItem): created once, clipped with it, drawn before it.
func _init(host: CanvasItem) -> void:
	_bg = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_bg, host.get_canvas_item())
	RenderingServer.canvas_item_set_draw_behind_parent(_bg, true)
	_rid = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_rid, host.get_canvas_item())
	RenderingServer.canvas_item_set_draw_behind_parent(_rid, true)
	RenderingServer.canvas_item_set_default_texture_filter(_rid, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR)
	RenderingServer.canvas_item_set_default_texture_repeat(_rid, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_DISABLED)
	var m := material()
	if m and shader_on:
		RenderingServer.canvas_item_set_material(_rid, m.get_rid())


## Clear and draw: the background (the whole control) and the sheet at `rect` (the host's local pixels).
func draw(size: Vector2, bg: Color, tex: Texture2D, rect: Rect2) -> void:
	RenderingServer.canvas_item_clear(_rid)
	RenderingServer.canvas_item_clear(_bg)
	RenderingServer.canvas_item_set_material(_rid, material().get_rid() if shader_on and material() else RID())
	if bg.a > 0.0:
		RenderingServer.canvas_item_add_rect(_bg, Rect2(Vector2.ZERO, size), bg)
	if tex:
		RenderingServer.canvas_item_add_texture_rect(_rid, rect, tex.get_rid())


## Nothing drawn (the map shows its drawn land instead).
func clear() -> void:
	if _rid.is_valid():
		RenderingServer.canvas_item_clear(_rid)
		RenderingServer.canvas_item_clear(_bg)


func free_rid() -> void:
	if _rid.is_valid():
		RenderingServer.free_rid(_rid)
		RenderingServer.free_rid(_bg)
		_rid = RID()
		_bg = RID()
