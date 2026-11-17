class_name UiKit
extends RefCounted
## Shared UI look: fonts, textured theme, icon loading and small builders.

const GOLD := Color("f2b84b")
const GOLD_DIM := Color("a8802f")
const TEXT := Color("eef6f1")
const TEXT_DIM := Color("9fb5b0")
const RED := Color("e8504a")
const GREEN := Color("6fd08c")

static var _title: Font
static var _body: Font
static var _icons: Dictionary = {}
static var _theme: Theme


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/Cinzel.ttf") as Font if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else ThemeDB.fallback_font
	return _title


static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/fonts/Nunito.ttf") as Font if ResourceLoader.exists("res://assets/fonts/Nunito.ttf") else ThemeDB.fallback_font
	return _body


static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var path := "res://assets/icons/%s.png" % id
		_icons[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _icons[id]


static func _tex_box(path: String, margin: int, cx: int = 26, cy: int = 12) -> StyleBox:
	if not ResourceLoader.exists(path):
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color("12303a")
		flat.set_corner_radius_all(10)
		flat.set_border_width_all(3)
		flat.border_color = GOLD_DIM
		flat.content_margin_left = cx
		flat.content_margin_right = cx
		flat.content_margin_top = cy
		flat.content_margin_bottom = cy
		return flat
	var sb := StyleBoxTexture.new()
	sb.texture = load(path) as Texture2D
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = cx
	sb.content_margin_right = cx
	sb.content_margin_top = cy
	sb.content_margin_bottom = cy
	return sb


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 26
	t.set_color("font_color", "Label", TEXT)
	t.set_font("font", "Button", title_font())
	t.set_font_size("font_size", "Button", 26)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(0.46, 0.54, 0.54))
	t.set_stylebox("normal", "Button", _tex_box("res://assets/ui/button_normal.png", 36, 26, 12))
	t.set_stylebox("hover", "Button", _tex_box("res://assets/ui/button_hover.png", 36, 26, 12))
	t.set_stylebox("pressed", "Button", _tex_box("res://assets/ui/button_pressed.png", 36, 26, 12))
	t.set_stylebox("disabled", "Button", _tex_box("res://assets/ui/button_disabled.png", 36, 26, 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", _tex_box("res://assets/ui/panel.png", 44, 30, 26))
	t.set_stylebox("panel", "Panel", _tex_box("res://assets/ui/panel.png", 44, 30, 26))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.08, 0.1, 0.9)
	track.set_corner_radius_all(8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(8)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("fff3c9"), Color("f2b84b"), Color(0.95, 0.72, 0.29, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	knob.gradient = g
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.width = 44
	knob.height = 44
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_icon("grabber_disabled", "HSlider", knob)
	t.set_constant("separation", "VBoxContainer", 12)
	_theme = t
	return t


static func label(text: String, size: int = 26, color: Color = TEXT, title: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if title:
		l.add_theme_font_override("font", title_font())
	return l


static func button(text: String, min_size: Vector2 = Vector2(300, 64)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	return b


static func gold_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _tex_box("res://assets/ui/button_gold.png", 36, 26, 12))
	b.add_theme_stylebox_override("hover", _tex_box("res://assets/ui/button_hover.png", 36, 26, 12))
	b.add_theme_color_override("font_color", Color("ffe9a8"))


static func icon_rect(id: String, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(id)
	r.custom_minimum_size = Vector2(size, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func insets_from(safe: Rect2i, window: Vector2i, view: Vector2) -> Vector4:
	## Converts the phone's safe area (camera cutout, rounded corners) into screen-edge margins in UI units.
	## Returns left, top, right, bottom. Zero when the platform reports no safe area (desktop, headless).
	if window.x <= 0 or window.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var sx := view.x / float(window.x)
	var sy := view.y / float(window.y)
	var cap_x := view.x * 0.2
	var cap_y := view.y * 0.2
	return Vector4(
		clampf(maxf(0.0, float(safe.position.x)) * sx, 0.0, cap_x),
		clampf(maxf(0.0, float(safe.position.y)) * sy, 0.0, cap_y),
		clampf(maxf(0.0, float(window.x - safe.end.x)) * sx, 0.0, cap_x),
		clampf(maxf(0.0, float(window.y - safe.end.y)) * sy, 0.0, cap_y))


static func safe_insets(vp: Viewport) -> Vector4:
	return insets_from(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), vp.get_visible_rect().size)


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
