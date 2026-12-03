class_name Hud
extends CanvasLayer
## In-game HUD: health and light bars, shards, quest tracker, boss bar, toasts, region title, clear panel.

signal pause_pressed
signal clear_continue

var _root: Control
var _canvas: Control
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _quest_box: PanelContainer
var _quest_label: Label
var _title_box: VBoxContainer
var _title_label: Label
var _sub_label: Label
var _title_tween: Tween
var _clear_layer: CenterContainer
var _clear_stats: Label
var _clear_title: Label
var _health: int = 100
var _max_health: int = 100
var _mana: float = 100.0
var _max_mana: float = 100.0
var _shards: int = 0
var _boss_active: bool = false
var _boss_name: String = ""
var _boss_hp: int = 1
var _boss_max: int = 1
var _boss_phase: int = 1
var _time: float = 0.0
var _bar_frame: StyleBoxFlat


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bar_frame = StyleBoxFlat.new()
	_bar_frame.bg_color = Color(0.03, 0.06, 0.08, 0.88)
	_bar_frame.border_color = Color("a8802f")
	_bar_frame.set_border_width_all(2)
	_bar_frame.set_corner_radius_all(8)
	_bar_frame.shadow_color = Color(0, 0, 0, 0.5)
	_bar_frame.shadow_size = 4

	_root = Control.new()
	_root.theme = UiKit.theme()
	UiKit.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var ins := UiKit.safe_insets(get_viewport())  # keep the HUD out from under camera cutouts
	_root.offset_left = ins.x
	_root.offset_top = ins.y
	_root.offset_right = -ins.z
	_root.offset_bottom = -ins.w

	_canvas = Control.new()
	UiKit.full_rect(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	_root.add_child(_canvas)

	var pause_btn := Button.new()
	pause_btn.icon = UiKit.icon("ui_pause")
	pause_btn.expand_icon = true
	pause_btn.custom_minimum_size = Vector2(76, 76)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -100
	pause_btn.offset_right = -24
	pause_btn.offset_top = 20
	pause_btn.offset_bottom = 96
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.add_theme_constant_override("icon_max_width", 40)
	pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	_root.add_child(pause_btn)

	_quest_box = PanelContainer.new()
	_quest_box.position = Vector2(24, 170)
	_quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qs := StyleBoxFlat.new()
	qs.bg_color = Color(0.03, 0.06, 0.08, 0.6)
	qs.set_corner_radius_all(10)
	qs.content_margin_left = 14
	qs.content_margin_right = 14
	qs.content_margin_top = 6
	qs.content_margin_bottom = 6
	_quest_box.add_theme_stylebox_override("panel", qs)
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	qrow.add_child(UiKit.icon_rect("ui_quest", 26))
	_quest_label = UiKit.label("", 20, Color("ffe9a8"))
	qrow.add_child(_quest_label)
	_quest_box.add_child(qrow)
	_root.add_child(_quest_box)

	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -330
	_toast_panel.offset_right = 330
	_toast_panel.offset_top = 112
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_label = UiKit.label("", 22)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)
	_root.add_child(_toast_panel)

	_title_box = VBoxContainer.new()
	_title_box.anchor_left = 0.5
	_title_box.anchor_right = 0.5
	_title_box.offset_left = -420
	_title_box.offset_right = 420
	_title_box.offset_top = 210
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.modulate.a = 0.0
	_title_label = UiKit.label("", 64, UiKit.GOLD, true)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_title_label.add_theme_constant_override("outline_size", 10)
	_sub_label = UiKit.label("", 28, Color("cfe8e0"), true)
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_sub_label.add_theme_constant_override("outline_size", 6)
	_title_box.add_child(_title_label)
	_title_box.add_child(_sub_label)
	_root.add_child(_title_box)

	_build_clear()

	_health = GameState.health
	_max_health = GameState.max_health
	_mana = GameState.mana
	_max_mana = GameState.max_mana
	_shards = GameState.shards
	GameState.health_changed.connect(_on_health)
	GameState.mana_changed.connect(_on_mana)
	GameState.shards_changed.connect(_on_shards)
	GameState.toast.connect(show_toast)
	GameState.quests_changed.connect(_refresh_quest)
	GameState.boss_changed.connect(_on_boss)
	GameState.boss_phase.connect(func(p: int) -> void:
		_boss_phase = p
		_canvas.queue_redraw())
	_refresh_quest()
	_canvas.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _health * 4 < _max_health:
		_canvas.queue_redraw()


func show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.6)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(_toast_panel.hide)


func show_title(title: String, sub: String) -> void:
	_title_label.text = title
	_sub_label.text = sub
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_property(_title_box, "modulate:a", 1.0, 0.7)
	_title_tween.tween_interval(2.0)
	_title_tween.tween_property(_title_box, "modulate:a", 0.0, 0.9)


func show_clear(region_name: String, shard_count: int, final: bool) -> void:
	_clear_title.text = "The Hollow King Falls" if final else "Region Cleared"
	_clear_stats.text = "%s\nGlimmer Shards: %d" % [region_name, shard_count]
	_clear_layer.visible = true


func _build_clear() -> void:
	_clear_layer = CenterContainer.new()
	UiKit.full_rect(_clear_layer)
	_clear_layer.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UiKit.full_rect(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	dim.visible = false
	_clear_layer.visibility_changed.connect(func() -> void: dim.visible = _clear_layer.visible)
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_clear_title = UiKit.label("Region Cleared", 46, UiKit.GOLD, true)
	_clear_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clear_stats = UiKit.label("", 28)
	_clear_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var btn := UiKit.button("Continue", Vector2(360, 70))
	UiKit.gold_button(btn)
	btn.pressed.connect(func() -> void:
		Sfx.play("ui_click")
		clear_continue.emit())
	box.add_child(_clear_title)
	box.add_child(_clear_stats)
	box.add_child(btn)
	panel.add_child(box)
	_clear_layer.add_child(panel)
	_root.add_child(_clear_layer)


func _refresh_quest() -> void:
	var t := GameState.active_quest_text()
	if GameState.current_level == "sky":
		var count := SkyTemple.progress()
		if count == SunLens.NAMES.size():
			t = "Return to the summit exit"
		else:
			t = "%d / 3  •  Light %s" % [count, SunLens.NAMES[count]]
	_quest_box.visible = t != ""
	_quest_label.text = t


func _on_health(current: int, maximum: int) -> void:
	_health = current
	_max_health = maximum
	_canvas.queue_redraw()


func _on_mana(current: float, maximum: float) -> void:
	_mana = current
	_max_mana = maximum
	_canvas.queue_redraw()


func _on_shards(total: int) -> void:
	_shards = total
	_canvas.queue_redraw()


func _on_boss(boss_name: String, hp: int, max_hp: int, active: bool) -> void:
	_boss_active = active
	_boss_name = boss_name
	_boss_hp = hp
	_boss_max = maxi(1, max_hp)
	if not active:
		_boss_phase = 1
	_canvas.queue_redraw()


func _bar(r: Rect2, ratio: float, c1: Color, c2: Color) -> void:
	_canvas.draw_style_box(_bar_frame, r)
	var inner := Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * clampf(ratio, 0.0, 1.0), r.size.y - 6))
	if inner.size.x > 0.0:
		_canvas.draw_rect(inner, c1)
		_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.45)), Color(c2.r, c2.g, c2.b, 0.55))


func _draw_hud() -> void:
	var font := UiKit.title_font()
	var low := _health * 4 < _max_health
	var pulse := 0.65 + 0.35 * absf(sin(_time * 6.0)) if low else 1.0
	_canvas.draw_texture_rect(UiKit.icon("ui_heart"), Rect2(22, 16, 54, 54), false, Color(1, 1, 1, pulse))
	_bar(Rect2(84, 26, 320, 30), float(_health) / float(maxi(1, _max_health)), Color("d8403c") if not low else Color("ff3a30"), Color("ff9a8a"))
	_canvas.draw_string(font, Vector2(98, 49), "%d / %d" % [_health, _max_health], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
	_canvas.draw_texture_rect(UiKit.icon("ui_light"), Rect2(28, 72, 44, 44), false)
	_bar(Rect2(84, 82, 250, 22), _mana / maxf(_max_mana, 1.0), Color("e8a830") if _mana >= 25.0 else Color("8a6a20"), Color("fff0b0"))
	var mark := 84.0 + 3.0 + (250.0 - 6.0) * (25.0 / maxf(_max_mana, 1.0))
	_canvas.draw_line(Vector2(mark, 84), Vector2(mark, 102), Color(1, 1, 1, 0.55), 1.5)
	_canvas.draw_texture_rect(UiKit.icon("ui_shard"), Rect2(28, 120, 46, 46), false)
	_canvas.draw_string(font, Vector2(84, 154), str(_shards), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("fff3c9"))
	if _boss_active:
		var w := 640.0
		var vs := _canvas.get_viewport_rect().size
		var x := (vs.x - w) * 0.5
		var c1 := Color("c8302c")
		var c2 := Color("ff9a70")
		var label := _boss_name
		if _boss_phase == 2:
			c1 = Color("e07a14")
			c2 = Color("ffd070")
			label += "  (enraged)"
		elif _boss_phase >= 3:
			c1 = Color("9a3cf0")
			c2 = Color("f0d0ff")
			label += "  (true form)"
		_canvas.draw_string(font, Vector2(x, 34), label, HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color("ffe9a8"))
		_bar(Rect2(x, 44, w, 26), float(_boss_hp) / float(_boss_max), c1, c2)
