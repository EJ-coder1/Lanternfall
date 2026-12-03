class_name PauseMenu
extends CanvasLayer
## Pause overlay: Resume, Gear, Quests, Settings, Save, World Map.

signal opened
signal open_gear
signal open_spells
signal open_quests

var _main: Control
var _settings: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.theme = UiKit.theme()
	UiKit.full_rect(root)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UiKit.full_rect(dim)
	root.add_child(dim)
	_main = _centered(root)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_main.get_child(0).add_child(v)
	var title := UiKit.label("Paused", 42, UiKit.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(_button("Resume", close))
	v.add_child(_button("Gear", func() -> void: open_gear.emit()))
	v.add_child(_button("Spells", func() -> void: open_spells.emit()))
	v.add_child(_button("Quests", func() -> void: open_quests.emit()))
	v.add_child(_button("Settings", func() -> void:
		_main.visible = false
		_settings.visible = true))
	v.add_child(_button("Save Game", _on_save))
	v.add_child(_button("World Map", _on_map))
	_settings = _centered(root)
	var sp := SettingsPanel.new()
	sp.closed.connect(func() -> void:
		_settings.visible = false
		_main.visible = true)
	_settings.get_child(0).add_child(sp)
	_settings.visible = false


func _centered(root: Control) -> CenterContainer:
	var c := CenterContainer.new()
	UiKit.full_rect(c)
	root.add_child(c)
	c.add_child(PanelContainer.new())
	return c


func _button(text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, Vector2(380, 62))
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		cb.call())
	return b


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var lvl := get_tree().get_first_node_in_group("level") as Level
		if lvl != null and lvl.ui_blocking():
			return
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	if GameState.level_done:
		return
	visible = true
	_main.visible = true
	_settings.visible = false
	get_tree().paused = true
	opened.emit()


func close() -> void:
	visible = false
	get_tree().paused = false


func _on_save() -> void:
	var ok := SaveSystem.save_game()
	GameState.toast.emit("Game saved." if ok else "Save failed.")
	close()


func _on_map() -> void:
	close()
	SaveSystem.save_game()
	get_tree().change_scene_to_file(GameState.MAP_PATH)
