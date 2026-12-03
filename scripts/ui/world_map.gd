extends Control
## Region select. Beat a region's boss to unlock the next. Gear and quests are one tap away.

const BLURBS := {
	"wilds": "A moonlit forest choked by living roots. Something old feeds on the light.",
	"caverns": "Glass-bright tunnels under the hills. Crystal teeth and glowing wings.",
	"keep": "A fortress that never stopped burning. Its king still holds the throne.",
	"frost": "The pass bell hangs silent in the ice. Wolf tracks lead up to the belfry.",
	"sky": "An observatory above the clouds. Wake its three sun lenses.",
	"sanctum": "The Sunken Crown rises over a sea of dark. Everything ends here.",
}

var _cards: Array[Button] = []
var _selected: int = 0
var _info_name: Label
var _info_sub: Label
var _info_text: Label
var _info_boss: Label
var _enter: Button
var _overlay: MenuOverlay
var _shard_label: Label


func _ready() -> void:
	theme = UiKit.theme()
	UiKit.full_rect(self)
	var biome := BiomeDB.get_biome("wilds")
	Scenery.sky(self, biome, Vector2(get_viewport_rect().size.x * 0.88, 130))
	var world := Node2D.new()
	add_child(world)
	Scenery.parallax(world, biome, true)
	var shade := ColorRect.new()
	shade.color = Color(0, 0.03, 0.04, 0.55)
	UiKit.full_rect(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_build()
	Sfx.play_music("wilds")
	var start := 0
	for i in LevelDB.ORDER.size():
		var id := LevelDB.ORDER[i]
		if id in GameState.unlocked_levels and not (id in GameState.completed_levels):
			start = i
	if start == 0 and LevelDB.ORDER[0] in GameState.completed_levels:
		for i in LevelDB.ORDER.size():
			if LevelDB.ORDER[i] in GameState.unlocked_levels:
				start = i
	_select(start)


func _build() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 30
	top.offset_right = -30
	top.offset_top = 22
	top.offset_bottom = 90
	top.add_theme_constant_override("separation", 12)
	add_child(top)
	var menu := UiKit.button("Menu", Vector2(160, 58))
	menu.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		SaveSystem.save_game()
		get_tree().change_scene_to_file(GameState.MENU_PATH))
	top.add_child(menu)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(UiKit.icon_rect("ui_shard", 40))
	_shard_label = UiKit.label(str(GameState.shards), 30, Color("fff3c9"), true)
	top.add_child(_shard_label)
	var gear := UiKit.button("Gear", Vector2(160, 58))
	gear.pressed.connect(func() -> void: _overlay.open_tab("gear"))
	top.add_child(gear)
	var quests := UiKit.button("Quests", Vector2(160, 58))
	quests.pressed.connect(func() -> void: _overlay.open_tab("quests"))
	top.add_child(quests)

	var col := VBoxContainer.new()
	UiKit.full_rect(col)
	col.offset_top = 96
	col.offset_bottom = -24
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var heading := UiKit.label("Choose your road", 44, UiKit.GOLD, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(heading)
	var row_wrap := CenterContainer.new()
	col.add_child(row_wrap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row_wrap.add_child(row)
	var group := ButtonGroup.new()
	for i in LevelDB.ORDER.size():
		var id := LevelDB.ORDER[i]
		var def := LevelDB.get_level(id)
		var biome_def := BiomeDB.get_biome(String(def["biome"]))
		var card := Button.new()
		card.toggle_mode = true
		card.button_group = group
		card.custom_minimum_size = Vector2(192, 258)
		card.focus_mode = Control.FOCUS_NONE
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 14
		v.offset_right = -14
		v.offset_top = 14
		v.offset_bottom = -14
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 8)
		var preview := TextureRect.new()
		var image_path := "res://assets/ui/regions/%s.webp" % id
		if ResourceLoader.exists(image_path):
			preview.texture = load(image_path)
		else:
			var sky := GradientTexture2D.new()
			sky.gradient = Gradient.new()
			sky.gradient.colors = PackedColorArray([biome_def["sky_top"], biome_def["sky_bottom"]])
			sky.fill_to = Vector2.DOWN
			preview.texture = sky
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.custom_minimum_size = Vector2(0, 116)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var unlocked := id in GameState.unlocked_levels
		var cleared := id in GameState.completed_levels
		var badge := UiKit.icon_rect("ui_check" if cleared else (("ui_light" if id == "sky" else "ui_skull") if unlocked else "ui_lock"), 42)
		preview.add_child(badge)
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -48
		badge.offset_right = -6
		badge.offset_top = 6
		badge.offset_bottom = 48
		v.add_child(preview)
		var nm := UiKit.label(String(def["name"]), 22, UiKit.GOLD if unlocked else UiKit.TEXT_DIM, true)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.size_flags_vertical = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nm)
		var st := UiKit.label("Cleared" if cleared else ("Available" if unlocked else "Locked"), 20, UiKit.GREEN if cleared else (UiKit.TEXT if unlocked else UiKit.TEXT_DIM))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(st)
		card.add_child(v)
		card.pressed.connect(_select.bind(i))
		row.add_child(card)
		_cards.append(card)

	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grow)
	var info_wrap := CenterContainer.new()
	col.add_child(info_wrap)
	var info := PanelContainer.new()
	info.custom_minimum_size = Vector2(1080, 0)
	info_wrap.add_child(info)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	info.add_child(h)
	var v2 := VBoxContainer.new()
	v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_name = UiKit.label("", 34, UiKit.GOLD, true)
	_info_sub = UiKit.label("", 22, Color("cfe8e0"), true)
	_info_text = UiKit.label("", 22)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.custom_minimum_size = Vector2(700, 0)
	_info_boss = UiKit.label("", 22, Color("ff9a8a"))
	v2.add_child(_info_name)
	v2.add_child(_info_sub)
	v2.add_child(_info_text)
	v2.add_child(_info_boss)
	h.add_child(v2)
	_enter = UiKit.button("Enter", Vector2(260, 80))
	UiKit.gold_button(_enter)
	_enter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_enter.pressed.connect(_on_enter)
	h.add_child(_enter)

	_overlay = (load("res://scenes/ui/menu_overlay.tscn") as PackedScene).instantiate()
	add_child(_overlay)
	_overlay.closed.connect(func() -> void: _shard_label.text = str(GameState.shards))


func _select(i: int) -> void:
	_selected = i
	_cards[i].button_pressed = true
	var id := LevelDB.ORDER[i]
	var def := LevelDB.get_level(id)
	var unlocked := id in GameState.unlocked_levels
	_info_name.text = String(def["name"])
	_info_sub.text = String(def["sub"])
	_info_text.text = String(BLURBS.get(id, ""))
	if not unlocked and i > 0:
		var previous := LevelDB.get_level(LevelDB.ORDER[i - 1])
		_info_text.text = "Clear %s to unlock this road." % previous["name"]
	var boss_id := String(def.get("boss", ""))
	var boss_name := String(StoryDB.BOSS_NAMES.get(boss_id, boss_id))
	if id == "sky":
		_info_boss.text = "Observatory lenses lit: %d / 3" % SkyTemple.progress()
	else:
		_info_boss.text = "Guardian: %s%s" % [boss_name, "  (defeated)" if boss_id in GameState.bosses_defeated else ""]
	_enter.disabled = not unlocked
	_enter.text = "Enter" if unlocked else "Locked"
	Sfx.play("ui_click")


func _on_enter() -> void:
	var id := LevelDB.ORDER[_selected]
	if not (id in GameState.unlocked_levels):
		return
	Sfx.play("ui_click")
	GameState.current_level = id
	get_tree().change_scene_to_file(GameState.LEVEL_PATH)
