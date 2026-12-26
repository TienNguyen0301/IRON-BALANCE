class_name UiKit
## Mau, chu va nut dung chung cho moi man hinh.

const INK := Color(0.105, 0.09, 0.10)
const IRON := Color(0.19, 0.17, 0.185)
const IRON_LIGHT := Color(0.29, 0.26, 0.275)
const BONE := Color(0.95, 0.91, 0.85)
const MUTED := Color(0.70, 0.66, 0.64)
const AMBER := Color(1.0, 0.70, 0.28)
const TEAL := Color(0.25, 0.85, 0.88)
const RED := Color(1.0, 0.36, 0.26)

static var _bold: FontVariation
static var _tex := {}                    ## giu tham chieu, neu khong tranh bi giai phong truoc khi ve


static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	return _bold


static func box(color: Color, radius := 22, border := 0, border_color := Color.BLACK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	return s


static func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		_tex[id] = load("res://assets/ui/%s" % (id + (".jpg" if id.begins_with("bg_") else ".png")))
	return _tex[id]


## Khung ve tay keo gian theo chin o; `edge` la be day goc trong tranh, `pad` la le noi dung.
static func art(id: String, edge: int, pad := 34, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(id)
	s.set_texture_margin_all(edge)
	s.set_content_margin_all(pad)
	s.modulate_color = tint
	return s


static func picture(id: String, dim := 0.0) -> Control:
	var r := TextureRect.new()
	r.texture = tex(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.self_modulate = Color.WHITE.darkened(dim)
	return r


static func icon(id: String, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func label(text: String, size: int, color := BONE, strong := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if strong:
		l.add_theme_font_override("font", bold())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 128)
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", 46)
	var id := "button_gold" if primary else "button_iron"
	var ink := INK if primary else BONE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(MUTED, 0.7))
	b.add_theme_stylebox_override("normal", art(id, 52, 30))
	b.add_theme_stylebox_override("hover", art(id, 52, 30, Color(1.08, 1.08, 1.08)))
	b.add_theme_stylebox_override("pressed", art(id, 52, 30, Color(0.75, 0.75, 0.75)))
	b.add_theme_stylebox_override("disabled", art("button_iron", 52, 30, Color(0.6, 0.6, 0.6)))
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		action.call())
	return b


static func star(canvas: CanvasItem, at: Vector2, radius: float, on: bool) -> void:
	canvas.draw_texture_rect(tex("icon_star" if on else "icon_star_empty"), Rect2(at - Vector2.ONE * radius * 1.15, Vector2.ONE * radius * 2.3), false, Color.WHITE if on else Color(1, 1, 1, 0.65))


## Khoang tranh tai tho / thanh he thong, tinh theo toa do giao dien.
static func safe_top(node: Node) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var win := DisplayServer.window_get_size()
	return DisplayServer.get_display_safe_area().position.y * node.get_viewport().get_visible_rect().size.y / maxf(win.y, 1.0)
