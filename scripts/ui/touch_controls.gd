class_name TouchControls
extends Control
## On-screen controls with real multi-touch: move on the left; jump, slash, flare, dash on the right;
## a USE button appears only when something can be interacted with.

const MARGIN := 40.0

# id -> {pos, radius, action, label}
var _player: Player
var _cooldown_step := 0
var _can_afford := true
var _buttons: Dictionary = {}
var _down_fingers: Dictionary = {}
var _finger_button: Dictionary = {}
var _held: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout()
	get_viewport().size_changed.connect(_layout)
	GameState.interact_changed.connect(func(_a: bool) -> void: queue_redraw())
	GameState.spell_changed.connect(queue_redraw)
	visible = GameState.touch_visible()


func _layout() -> void:
	var s := get_viewport_rect().size
	var ins := UiKit.safe_insets(get_viewport())
	var l := MARGIN + ins.x
	var r := s.x - MARGIN - ins.z
	var b := s.y - MARGIN - ins.w
	_buttons = {
		"left": {"pos": Vector2(l + 70, b - 70), "radius": 62.0, "action": "move_left", "label": "<"},
		"right": {"pos": Vector2(l + 232, b - 70), "radius": 62.0, "action": "move_right", "label": ">"},
		"jump": {"pos": Vector2(r - 90, b - 90), "radius": 72.0, "action": "jump", "label": "JUMP"},
		"attack": {"pos": Vector2(r - 270, b - 70), "radius": 58.0, "action": "attack", "label": "SLASH"},
		"magic": {"pos": Vector2(r - 190, b - 230), "radius": 54.0, "action": "magic", "label": "FLARE"},
		"dash": {"pos": Vector2(r - 62, b - 250), "radius": 50.0, "action": "dash", "label": "DASH"},
		"spell": {"pos": Vector2(r - 402, b - 68), "radius": 54.0, "action": "cast_spell", "label": ""},
		"use": {"pos": Vector2(r - 372, b - 210), "radius": 54.0, "action": "interact", "label": "USE"},
	}
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null:
		return
	var id := GameState.selected_spell
	var data: Dictionary = SpellBook.DATA[id]
	var step := ceili(float(_player.spell_cooldowns.get(id, 0.0)) / float(data.cooldown) * 36.0)
	var affordable := GameState.mana >= float(data.light)
	if step != _cooldown_step or affordable != _can_afford:
		_cooldown_step = step
		_can_afford = affordable
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func _blocked() -> bool:
	if get_tree().paused:
		return true
	var lvl := get_tree().get_first_node_in_group("level")
	return lvl != null and lvl.has_method("ui_blocking") and lvl.ui_blocking()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if not visible or _blocked():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_down_fingers[t.index] = true
			_assign(t.index, _hit(t.position))
		else:
			_down_fingers.erase(t.index)
			_assign(t.index, "")
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _down_fingers.has(d.index):
			_assign(d.index, _hit(d.position))


func _hit(pos: Vector2) -> String:
	var best := ""
	var best_dist := INF
	for id in _buttons:
		if id == "use" and not GameState.interact_available:
			continue
		var b: Dictionary = _buttons[id]
		var dist := pos.distance_to(b["pos"])
		if dist <= float(b["radius"]) * 1.25 and dist < best_dist:
			best = id
			best_dist = dist
	return best


func _assign(finger: int, button_id: String) -> void:
	var current: String = _finger_button.get(finger, "")
	if current == button_id:
		return
	if current != "":
		_release(current)
	if button_id != "":
		_finger_button[finger] = button_id
		_press(button_id)
	else:
		_finger_button.erase(finger)
	queue_redraw()


func _press(id: String) -> void:
	_held[id] = int(_held.get(id, 0)) + 1
	if _held[id] == 1:
		Input.action_press(_buttons[id]["action"])


func _release(id: String) -> void:
	_held[id] = maxi(0, int(_held.get(id, 0)) - 1)
	if _held[id] == 0:
		Input.action_release(_buttons[id]["action"])


func _exit_tree() -> void:
	release_all()


func release_all() -> void:
	_down_fingers.clear()
	for id in _held:
		if int(_held[id]) > 0:
			Input.action_release(_buttons[id]["action"])
	_finger_button.clear()
	_held.clear()
	queue_redraw()


func _draw() -> void:
	var font := UiKit.title_font()
	for id in _buttons:
		if id == "use" and not GameState.interact_available:
			continue
		var b: Dictionary = _buttons[id]
		var pos: Vector2 = b["pos"]
		var r: float = b["radius"]
		var down := int(_held.get(id, 0)) > 0
		var tint := Color("f2b84b") if id == "use" else Color.WHITE
		if id == "spell":
			tint = SpellBook.DATA[GameState.selected_spell].color
			if not _can_afford:
				tint = tint.darkened(0.45)
		draw_circle(pos, r, Color(tint.r, tint.g, tint.b, 0.34 if down else 0.14))
		draw_arc(pos, r, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, 0.6), 3.0)
		draw_arc(pos, r - 7.0, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, 0.18), 2.0)
		var label: String = b["label"]
		if id == "spell":
			label = GameState.selected_spell.to_upper()
			if _cooldown_step > 0:
				draw_arc(pos, r - 3.0, -PI / 2, -PI / 2 + TAU * _cooldown_step / 36.0, 40, tint, 5.0)
		if label == "<":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-20, 0), pos + Vector2(14, -24), pos + Vector2(14, 24)]), Color(1, 1, 1, 0.85))
		elif label == ">":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(20, 0), pos + Vector2(-14, -24), pos + Vector2(-14, 24)]), Color(1, 1, 1, 0.85))
		else:
			var size := 24 if r > 56.0 else 18
			if label == "LIGHTNING":
				size = 16
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			draw_string(font, pos + Vector2(-w * 0.5, size * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.92))
