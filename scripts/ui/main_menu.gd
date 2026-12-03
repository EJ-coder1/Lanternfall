extends Control
## Main menu over a living scenery backdrop: Continue, New Game, Settings, Credits, Exit.

var _panels: Array[Control] = []
var _main_box: Control
var _settings_box: Control
var _credits_box: Control
var _licenses_box: Control
var _continue_btn: Button


func _ready() -> void:
	theme = UiKit.theme()
	UiKit.full_rect(self)
	var biome := BiomeDB.get_biome("wilds")
	Scenery.sky(self, biome, Vector2(get_viewport_rect().size.x * 0.88, 130))
	var world := Node2D.new()
	add_child(world)
	Scenery.parallax(world, biome, true)
	var amb := Scenery.ambient_particles(biome, GameState.quality)
	amb.position = Vector2(640, 380)
	amb.emission_rect_extents = Vector2(760, 380)
	amb.local_coords = true
	add_child(amb)
	_add_vignette()
	_build_main()
	_build_settings()
	_build_credits()
	_show(_main_box)
	Sfx.play_music("wilds")


func _add_vignette() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.75)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	var v := TextureRect.new()
	v.texture = t
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_SCALE
	UiKit.full_rect(v)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)


func _show(panel: Control) -> void:
	for p in _panels:
		p.visible = (p == panel)
	if panel == _main_box:
		_continue_btn.disabled = not SaveSystem.has_save()


func _centered() -> CenterContainer:
	var c := CenterContainer.new()
	UiKit.full_rect(c)
	add_child(c)
	_panels.append(c)
	return c


func _menu_button(text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, Vector2(400, 64))
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		cb.call())
	return b


func _build_main() -> void:
	var c := _centered()
	_main_box = c
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	var lantern := UiKit.icon_rect("ui_light", 84)
	lantern.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(lantern)
	var t := UiKit.label("LANTERNFALL", 92, UiKit.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.06, 0.95))
	t.add_theme_constant_override("outline_size", 14)
	v.add_child(t)
	var s := UiKit.label("Echoes of the Sunken Crown", 30, Color("cfe8e0"), true)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	s.add_theme_constant_override("outline_size", 8)
	v.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	v.add_child(gap)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 10)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(holder)
	_continue_btn = _menu_button("Continue", _on_continue)
	holder.add_child(_continue_btn)
	holder.add_child(_menu_button("New Game", _on_new_game))
	holder.add_child(_menu_button("Settings", func() -> void: _show(_settings_box)))
	holder.add_child(_menu_button("Credits", func() -> void: _show(_credits_box)))
	if not OS.has_feature("web"):
		holder.add_child(_menu_button("Exit", func() -> void: get_tree().quit()))


func _build_settings() -> void:
	var c := _centered()
	_settings_box = c
	var panel := PanelContainer.new()
	c.add_child(panel)
	var sp := SettingsPanel.new()
	sp.closed.connect(func() -> void: _show(_main_box))
	panel.add_child(sp)


func _build_credits() -> void:
	var c := _centered()
	_credits_box = c
	var panel := PanelContainer.new()
	c.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var t := UiKit.label("Credits", 40, UiKit.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var body := UiKit.label("Lanternfall · Batch 9\nAn original game by EJ.\n\nCode, art and audio: original, generated for this project.\nFonts: Cinzel and Nunito (SIL Open Font License).\nEngine: Godot (MIT License).", 24)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(720, 0)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)
	v.add_child(_menu_button("Licenses", _open_licenses))
	v.add_child(_menu_button("Back", func() -> void: _show(_main_box)))


func _open_licenses() -> void:
	if _licenses_box == null:
		_licenses_box = _centered()
		var panel := PanelContainer.new()
		_licenses_box.add_child(panel)
		var column := VBoxContainer.new()
		panel.add_child(column)
		column.add_child(UiKit.label("Licenses", 40, UiKit.GOLD, true))
		var scroll := TouchScroll.new()
		scroll.custom_minimum_size = Vector2(900, 350)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)
		var notices := PackedStringArray()
		for font_name in ["Cinzel", "Nunito"]:
			var path := "res://assets/fonts/OFL-%s.txt" % font_name
			notices.append(FileAccess.get_file_as_string(path))
		notices.append("Godot Engine\n" + Engine.get_license_text())
		var body := UiKit.label("\n\n".join(notices), 22)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(body)
		column.add_child(_menu_button("Back", func() -> void: _show(_credits_box)))
	_show(_licenses_box)


func _on_new_game() -> void:
	GameState.new_game()
	GameState.slides_mode = "intro"
	get_tree().change_scene_to_file(GameState.INTRO_PATH)


func _on_continue() -> void:
	if SaveSystem.load_game():
		get_tree().change_scene_to_file(GameState.MAP_PATH)
	else:
		_continue_btn.disabled = true
