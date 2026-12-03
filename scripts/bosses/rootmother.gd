class_name Rootmother
extends Boss
## Boss of the Emerald Wilds. Slow and huge: erupting roots, lobbed seeds, a wide arm sweep, and summoned crawlers.

var _arm: Node2D
var _rear_arm: Node2D
var _heart: Node2D
var _swing: float = -1.0


func _init() -> void:
	boss_id = "rootmother"
	boss_name = "The Rootmother"
	kind = "rootmother"
	max_hp = 300
	hp = 300
	contact_damage = 14
	shard_value = 80
	phase_marks = [0.5, 0.0]


func body_size() -> Vector2:
	return Vector2(120, 150)


func death_color() -> Color:
	return Color("8aff9a")


func _on_phase(p: int) -> void:
	if p == 2:
		spawn_minion("crawler", Vector2(arena_x0 + 140.0, floor_y - 4.0))
		spawn_minion("crawler", Vector2(arena_x1 - 140.0, floor_y - 4.0))


func _attack_cycle() -> void:
	await wait(1.5 if phase == 1 else 0.9)
	match rng.randi_range(0, 3 if phase >= 2 else 2):
		3:
			await _thorn_ring()
		0:
			await _roots()
		1:
			await _seeds()
		2:
			await _sweep()


func _roots() -> void:
	var px := player_x()
	var xs: Array[float] = [px, px - 160.0, px + 160.0]
	if phase >= 2:
		xs.append_array([px - 320.0, px + 320.0])
	var warn := 1.0 if phase == 1 else 0.8
	Sfx.play("enemy_windup")
	for x in xs:
		zone_at(Vector2(clamp_x(x), floor_y - 90.0), Vector2(78, 180), warn, 0.3, 20, Color("7aff6a"))
	await wait(warn + 0.7)


func _seeds() -> void:
	cue_cast(0.28)
	await wait(0.28)
	var count := 5 if phase == 1 else 8
	for i in count:
		face_player()
		var target := Vector2(clamp_x(player_x() + rng.randf_range(-220.0, 220.0)), floor_y - 10.0)
		fire_arc(global_position + Vector2(dir * 30, -140), target, 1.1, 900.0, 12, Color("a8e84a"), 10.0)
		await wait(0.28)
	await wait(0.32)


func _sweep() -> void:
	var px := player_x()
	await goto_x(px - dir * 150.0, 90.0, 2.0)
	face_player()
	_swing = 0.0
	zone_at(global_position + Vector2(dir * 150.0, -50.0), Vector2(270, 110), 0.85, 0.28, 24, Color("ff6a3a"))
	Sfx.play("enemy_windup")
	await wait(1.4)
	_swing = -1.0


func _build_visual() -> void:
	Draw.glow(_visual, 150.0, Color(0.4, 1.0, 0.5, 0.18), Vector2(0, -80))
	for rx in [-50.0, -20.0, 22.0, 52.0]:
		Draw.poly(_visual, [Vector2(rx - 10, -30), Vector2(rx + 10, -30), Vector2(rx + sign(rx) * 34, 0), Vector2(rx + sign(rx) * 14, 2)], Color("5a3e2a"), Color("2a1a10"), Color(0.04, 0.02, 0.01, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-42, -26), Vector2(42, -26), Vector2(56, -112), Vector2(34, -166), Vector2(-34, -166), Vector2(-56, -112)], Color("8a6648"), Color("3a2616"), Color(0.04, 0.02, 0.01, 0.95), 2.6)
	for bx in [-30.0, -10.0, 14.0, 34.0]:
		Draw.poly(_visual, [Vector2(bx - 2, -40), Vector2(bx + 2, -40), Vector2(bx + 4, -140), Vector2(bx - 3, -140)], Color(0, 0, 0, 0.22), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0), 0.0)
	_heart = Node2D.new()
	_heart.position = Vector2(0, -88)
	_visual.add_child(_heart)
	Draw.glow(_heart, 50.0, Color(1.0, 0.8, 0.3, 0.7))
	Draw.poly(_heart, Draw.ellipse_pts(17, 20, 14), Color("fff0b0"), Color("f09a30"), Color("5a2a08"), 2.0)
	for mx in [-26.0, 10.0, 28.0]:
		Draw.poly(_visual, Draw.ellipse_pts(14, 6, 10, Vector2(mx, -150 + mx * 0.3)), Color("7ac060"), Color("3a8a40"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, [Vector2(-24, -150), Vector2(-14, -170), Vector2(-6, -150)], Color("6ab050"), Color("2a6a2c"), Color(0.02, 0.1, 0.02, 0.9), 1.6)
	Draw.poly(_visual, [Vector2(-8, -158), Vector2(0, -184), Vector2(8, -158)], Color("7ac060"), Color("2a6a2c"), Color(0.02, 0.1, 0.02, 0.9), 1.6)
	Draw.poly(_visual, [Vector2(6, -150), Vector2(14, -172), Vector2(24, -150)], Color("6ab050"), Color("2a6a2c"), Color(0.02, 0.1, 0.02, 0.9), 1.6)
	Draw.poly(_visual, [Vector2(6, -142), Vector2(22, -142), Vector2(22, -134), Vector2(6, -134)], Color("e8ff9a"), Color("9ae04a"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 18.0, Color(0.8, 1.0, 0.4, 0.7), Vector2(14, -138))
	add_mask(0, Vector2(0, -143), Vector2(75, 57))
	_arm = Node2D.new()
	_arm.position = Vector2(34, -128)
	_visual.add_child(_arm)
	Draw.poly(_arm, [Vector2(-8, -8), Vector2(60, -4), Vector2(112, 10), Vector2(104, 22), Vector2(56, 14), Vector2(-8, 12)], Color("7a5a3c"), Color("3a2616"), Color(0.04, 0.02, 0.01, 0.95), 2.2)
	Draw.poly(_arm, [Vector2(100, 8), Vector2(126, 0), Vector2(122, 14), Vector2(130, 26), Vector2(108, 24)], Color("8a6648"), Color("3a2616"), Color(0.04, 0.02, 0.01, 0.95), 1.8)
	_rear_arm = Node2D.new()
	_rear_arm.position = Vector2(-34, -126)
	_visual.add_child(_rear_arm)
	Draw.poly(_rear_arm, [Vector2(8, -8), Vector2(-52, -2), Vector2(-96, 20), Vector2(-88, 30), Vector2(-48, 14), Vector2(8, 12)], Color("6a4a32"), Color("2e1c10"), Color(0.04, 0.02, 0.01, 0.95), 2.2)
	_heart.add_child(Fx.make_light(Color(1.0, 0.85, 0.4), 320.0, 0.9))


func _animate(delta: float) -> void:
	_visual.scale = Vector2(float(dir) * form_scale, form_scale)
	var cast := casting_weight()
	_heart.scale = Vector2.ONE * (1.0 + sin(_time * 3.0) * 0.07 + cast * 0.25)
	var angle := sin(_time * 1.5) * 0.08 - cast * 0.60
	if _swing >= 0.0:
		_swing += delta
		angle = strike_pose(_swing, 0.85, 0.12, -1.2, 0.33, 0.66)
	turn_joint(_arm, angle, delta)
	turn_joint(_rear_arm, cast * 0.48 + sin(_time * 1.6) * 0.05, delta)


func _thorn_ring() -> void:
	Sfx.play("enemy_windup")
	cue_cast(0.6)
	Fx.ring(get_parent(), global_position + Vector2(0, -88), Color("ff6a4a"), 120.0, 0.6)
	await wait(0.6)
	for r in 2:
		var n := 14
		for i in n:
			var a := TAU * float(i) / float(n) + float(r) * 0.22
			var p := Projectile.new().setup(Vector2.from_angle(a) * (210.0 + r * 60.0), 12, Color("ff7a3a"), 8.0, 0.0, 2.4)
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(0, -88)
		Sfx.play("projectile")
		await wait(0.65)
	await wait(0.5)


func _build_phase_forms() -> void:
	## The Rootmother blooms: red aura, thorns, a flower crown and burning eyes.
	add_phase_node(2, Draw.glow(_visual, 190.0, Color(1.0, 0.25, 0.1, 0.4), Vector2(0, -90)))
	for sgn in [-1.0, 1.0]:
		for i in 3:
			var y := -112.0 + i * 22.0
			add_phase_node(2, Draw.poly(_visual, [Vector2(sgn * 44, y), Vector2(sgn * (72 + i * 6), y - 22), Vector2(sgn * 46, y + 14)],
				Color("d03a30"), Color("6a0a0a"), Color(0.1, 0, 0, 0.9), 1.6))
	for i in 7:
		var a := -PI * 0.5 + (float(i) - 3.0) * 0.42
		var tip := Vector2(cos(a), sin(a)) * 48.0 + Vector2(0, -176)
		var b1 := Vector2(cos(a - 0.24), sin(a - 0.24)) * 16.0 + Vector2(0, -170)
		var b2 := Vector2(cos(a + 0.24), sin(a + 0.24)) * 16.0 + Vector2(0, -170)
		add_phase_node(2, Draw.poly(_visual, [b1, tip, b2], Color("ffc0b0"), Color("d02a40"), Color(0.2, 0.0, 0.05, 0.9), 1.4))
	add_phase_node(2, Draw.glow(_visual, 26.0, Color(1.0, 0.2, 0.15, 0.95), Vector2(14, -138)))
	add_phase_node(2, Draw.glow(_visual, 80.0, Color(1.0, 0.3, 0.2, 0.7), Vector2(0, -88)))
