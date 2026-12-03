class_name TouchScroll
extends ScrollContainer
## A list that scrolls the way phones expect: drag anywhere on it (even over buttons), flick with the mouse wheel,
## or grab the wide scrollbar. While a drag is in progress `dragging` is true, so buttons can ignore the tap that ends it.

const DRAG_START := 14.0

var dragging: bool = false

var _inside: bool = false
var _accum: float = 0.0
var _mouse_down: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # we scroll ourselves; avoids the built-in handler scrolling twice
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar()


func _style_bar() -> void:
	var bar := get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(30, 0)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.07, 0.09, 0.9)
	track.set_corner_radius_all(12)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("a8802f")
	grab.set_corner_radius_all(12)
	grab.content_margin_top = 34.0
	grab.content_margin_bottom = 34.0
	var grab_hi := grab.duplicate() as StyleBoxFlat
	grab_hi.bg_color = Color("f2b84b")
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hi)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch_device := DisplayServer.is_touchscreen_available()
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_begin(get_global_rect().has_point(t.position))
		else:
			_end()
	elif event is InputEventScreenDrag and _inside:
		_drag((event as InputEventScreenDrag).relative.y)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and get_global_rect().has_point(mb.position):
			scroll_vertical -= 90
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and get_global_rect().has_point(mb.position):
			scroll_vertical += 90
		elif mb.button_index == MOUSE_BUTTON_LEFT and not touch_device:
			if mb.pressed:
				_begin(get_global_rect().has_point(mb.position))
				_mouse_down = _inside
			else:
				_mouse_down = false
				_end()
	elif event is InputEventMouseMotion and _mouse_down and _inside and not touch_device:
		_drag((event as InputEventMouseMotion).relative.y)


func _begin(inside: bool) -> void:
	_inside = inside
	_accum = 0.0
	dragging = false


func _drag(dy: float) -> void:
	_accum += absf(dy)
	if _accum >= DRAG_START:
		dragging = true
	if dragging:
		scroll_vertical = int(round(float(scroll_vertical) - dy))


func _end() -> void:
	_inside = false
	if dragging:
		# keep suppressing taps for a moment so the release that ends a drag does not press the button underneath
		get_tree().create_timer(0.15, true, false, true).timeout.connect(func() -> void: dragging = false)
