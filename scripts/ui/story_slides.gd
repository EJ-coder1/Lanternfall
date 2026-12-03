extends Control
## Story slides for the intro and the ending. Tap to advance, or skip.

var _slides: Array[String] = []
var _index: int = 0
var _label: Label
var _hint: Label
var _tween: Tween
var _ending: bool = false
var _t: float = 0.0
var _finished: bool = false


func _ready() -> void:
	theme = UiKit.theme()
	UiKit.full_rect(self)
	_ending = GameState.slides_mode == "ending"
	var biome := BiomeDB.get_biome("sanctum" if _ending else "wilds")
	Scenery.sky(self, biome, Vector2(get_viewport_rect().size.x * 0.88, 130))
	var amb := Scenery.ambient_particles(biome, GameState.quality)
	amb.position = Vector2(640, 380)
	amb.emission_rect_extents = Vector2(760, 380)
	amb.local_coords = true
	add_child(amb)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	UiKit.full_rect(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_slides = StoryDB.ENDING_SLIDES.duplicate() if _ending else StoryDB.INTRO_SLIDES.duplicate()
	var c := CenterContainer.new()
	UiKit.full_rect(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_label = UiKit.label("", 40, Color("f4efe0"), true)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(900, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 8)
	c.add_child(_label)
	_hint = UiKit.label("tap to continue", 22, UiKit.TEXT_DIM)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_top = -80
	_hint.offset_left = -100
	_hint.offset_right = 100
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	var skip := UiKit.button("Skip", Vector2(160, 56))
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -190
	skip.offset_right = -30
	skip.offset_top = 24
	skip.offset_bottom = 80
	skip.pressed.connect(_finish)
	add_child(skip)
	Sfx.play_music("sanctum" if _ending else "caverns")
	_show_slide()


func _process(delta: float) -> void:
	_t += delta
	_hint.modulate.a = 0.35 + 0.5 * absf(sin(_t * 2.5))


func _show_slide() -> void:
	_label.text = _slides[_index]
	_label.modulate.a = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.9)


func _input(event: InputEvent) -> void:
	if _finished:
		return
	var press := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		press = true
	elif event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		press = true
	if press:
		advance()


func advance() -> void:
	_index += 1
	if _index >= _slides.size():
		_finish()
	else:
		_show_slide()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _ending:
		GameState.flags["game_complete"] = true
		SaveSystem.save_game()
		_show_credits()
	else:
		GameState.current_level = "wilds"
		get_tree().change_scene_to_file(GameState.LEVEL_PATH)


func _show_credits() -> void:
	_finished = false
	_slides = ["The Ancient Sky Temple is open on the world map.\nThank you for playing Lanternfall.\nShards: %d    Quests completed: %d" % [GameState.shards, _done_quests()]]
	_index = 0
	_show_slide()
	_hint.text = "tap for main menu"
	set_process_input(false)
	var btn := UiKit.button("Main Menu", Vector2(360, 70))
	UiKit.gold_button(btn)
	btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btn.offset_left = -180
	btn.offset_right = 180
	btn.offset_top = -180
	btn.offset_bottom = -110
	btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(GameState.MENU_PATH))
	add_child(btn)


func _done_quests() -> int:
	var n := 0
	for id in GameState.quests:
		if GameState.quest_status(id) == "done":
			n += 1
	return n
