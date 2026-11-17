class_name DialogueBox
extends CanvasLayer
## Bottom-of-screen dialogue with a typewriter effect. Tap, press USE or Jump to advance. Pauses the game while open.

signal opened

var _panel: PanelContainer
var _who: Label
var _text: Label
var _hint: Label
var _lines: Array = []
var _index: int = 0
var _chars: float = 0.0
var _done_cb: Callable
var _active: bool = false
var _time: float = 0.0


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.theme = UiKit.theme()
	UiKit.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -520
	_panel.offset_right = 520
	_panel.offset_top = -232
	_panel.offset_bottom = -28
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_who = UiKit.label("", 28, UiKit.GOLD, true)
	_text = UiKit.label("", 26)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(940, 84)
	_hint = UiKit.label("tap to continue", 18, UiKit.TEXT_DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(_who)
	box.add_child(_text)
	box.add_child(_hint)
	_panel.add_child(box)


func play(lines: Array, on_done: Callable = Callable()) -> void:
	if lines.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	_lines = lines
	_index = 0
	_done_cb = on_done
	_active = true
	visible = true
	get_tree().paused = true
	opened.emit()
	_show_line()


func _show_line() -> void:
	var line: Array = _lines[_index]
	_who.text = String(line[0])
	_text.text = String(line[1])
	_text.visible_characters = 0
	_chars = 0.0


func _process(delta: float) -> void:
	if not _active:
		return
	_time += delta
	if _text.visible_characters < _text.text.length():
		_chars += delta * 55.0
		var n := int(_chars)
		if n != _text.visible_characters:
			_text.visible_characters = n
			if n % 3 == 0:
				Sfx.play("talk", 0.15)
	_hint.modulate.a = 0.4 + 0.6 * absf(sin(_time * 3.0))


func _input(event: InputEvent) -> void:
	if not _active:
		return
	var press := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		press = true
	elif event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		press = true
	if press:
		get_viewport().set_input_as_handled()
		advance()


func advance() -> void:
	if not _active:
		return
	if _text.visible_characters < _text.text.length():
		_text.visible_characters = _text.text.length()
		return
	_index += 1
	if _index >= _lines.size():
		finish()
	else:
		_show_line()


func finish() -> void:
	_active = false
	visible = false
	get_tree().paused = false
	var cb := _done_cb
	_done_cb = Callable()
	if cb.is_valid():
		cb.call()
