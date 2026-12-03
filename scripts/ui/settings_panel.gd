class_name SettingsPanel
extends VBoxContainer
## Volume, touch controls, graphics quality and screen shake. Shared by the main menu and the pause menu.

signal closed

const TOUCH_NAMES := ["Auto", "Always show", "Never show"]
const QUALITY_NAMES := ["High (lights)", "Low (faster)"]

var _touch_btn: Button
var _quality_btn: Button
var _shake_btn: Button


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	var title := UiKit.label("Settings", 40, UiKit.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	add_child(_slider_row("Music", GameState.music_volume, func(x: float) -> void:
		GameState.music_volume = x
		Sfx.apply_volumes()))
	add_child(_slider_row("Effects", GameState.sfx_volume, func(x: float) -> void:
		GameState.sfx_volume = x
		Sfx.apply_volumes()))
	_touch_btn = _cycle_row("Touch controls", TOUCH_NAMES[GameState.touch_mode], func() -> void:
		GameState.touch_mode = (GameState.touch_mode + 1) % 3
		_touch_btn.text = TOUCH_NAMES[GameState.touch_mode]
		var lvl := get_tree().get_first_node_in_group("level") as Level
		if lvl:
			lvl.touch.release_all()
			lvl.touch.visible = GameState.touch_visible())
	_quality_btn = _cycle_row("Graphics", QUALITY_NAMES[GameState.quality], func() -> void:
		GameState.quality = 1 - GameState.quality
		_quality_btn.text = QUALITY_NAMES[GameState.quality]
		var lvl := get_tree().get_first_node_in_group("level") as Level
		if lvl:
			lvl.apply_quality()
		else:
			Scenery.apply_quality(get_tree(), GameState.quality))
	_shake_btn = _cycle_row("Screen shake", "On" if GameState.screen_shake else "Off", func() -> void:
		GameState.screen_shake = not GameState.screen_shake
		_shake_btn.text = "On" if GameState.screen_shake else "Off")
	var back := UiKit.button("Back", Vector2(300, 64))
	back.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		GameState.save_settings()
		closed.emit())
	add_child(back)


func _slider_row(label_text: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var l := UiKit.label(label_text, 26)
	l.custom_minimum_size = Vector2(210, 0)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(360, 44)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	s.drag_ended.connect(func(_c: bool) -> void: Sfx.play("ui_click"))
	row.add_child(l)
	row.add_child(s)
	return row


func _cycle_row(label_text: String, value: String, on_press: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var l := UiKit.label(label_text, 26)
	l.custom_minimum_size = Vector2(210, 0)
	var b := UiKit.button(value, Vector2(360, 56))
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		on_press.call())
	row.add_child(l)
	row.add_child(b)
	add_child(row)
	return b
