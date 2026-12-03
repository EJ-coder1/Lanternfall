class_name Fx
extends RefCounted
## One-shot effects: particle bursts, damage numbers, rings, screen shake, light helpers.

static var _light_tex: GradientTexture2D


static func light_texture() -> GradientTexture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_light_tex = t
	return _light_tex


static func make_light(color: Color, radius: float, energy: float = 1.0) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_texture()
	l.color = color
	l.energy = energy
	l.texture_scale = radius / 128.0
	l.enabled = GameState.quality == 0
	l.add_to_group("dyn_light")
	return l


static func burst(parent: Node, pos: Vector2, color: Color, count: int = 10, speed: float = 160.0,
		life: float = 0.4, size: float = 3.0, gravity: float = 300.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = mini(count, 6) if GameState.quality == 1 else count
	p.lifetime = life
	p.explosiveness = 0.95
	p.spread = 180.0
	p.direction = Vector2.UP
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	p.color = color
	p.z_index = 20
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true


static func ring(parent: Node, pos: Vector2, color: Color, radius: float = 60.0, dur: float = 0.3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	# Impact and reveal cues are gameplay feedback in both quality modes.
	var line := Line2D.new()
	line.points = PackedVector2Array(Draw.ellipse_pts(10, 10, 16 if GameState.quality == 1 else 24))
	line.closed = true
	line.width = 4.0
	line.default_color = color
	line.z_index = 20
	parent.add_child(line)
	line.global_position = pos
	var tw := line.create_tween().set_parallel(true)
	tw.tween_property(line, "scale", Vector2.ONE * (radius / 10.0), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(line, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(line.queue_free)


static func damage_number(parent: Node, pos: Vector2, amount: int, color: Color = Color.WHITE, big: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l := Label.new()
	l.text = str(amount)
	l.add_theme_font_override("font", UiKit.title_font())
	l.add_theme_font_size_override("font_size", 34 if big else 24)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 30
	parent.add_child(l)
	l.global_position = pos + Vector2(-12, -30)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


static func shake(tree: SceneTree, amount: float) -> void:
	if tree == null or not GameState.screen_shake:
		return
	var p := tree.get_first_node_in_group("player")
	if p != null and p.has_method("add_shake"):
		p.add_shake(amount)
