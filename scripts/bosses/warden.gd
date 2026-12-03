class_name Warden
extends Boss
## Boss of the Glimmerdeep Caverns. A floating crystal golem: shard fans, crystal rain, and a full-arena dash.

var _orbit: Node2D
var _core: Node2D
var _orbit2: Node2D


func _init() -> void:
	boss_id = "warden"
	boss_name = "The Crystal Warden"
	kind = "warden"
	max_hp = 380
	hp = 380
	contact_damage = 18
	shard_value = 110
	flying = true
	phase_marks = [0.5, 0.0]


func body_size() -> Vector2:
	return Vector2(90, 120)


func death_color() -> Color:
	return Color("8ad8ff")


func _hover_y() -> float:
	return floor_y - 130.0


func _attack_cycle() -> void:
	await fly_to(Vector2(clamp_x(global_position.x), _hover_y()), 260.0, 1.2)
	await wait(1.3 if phase == 1 else 0.8)
	match rng.randi_range(0, 3 if phase >= 2 else 2):
		3:
			await _shatter_nova()
		0:
			await _fan()
		1:
			await _rain()
		2:
			await _dash()


func _fan() -> void:
	var bursts := 1 if phase == 1 else 2
	for b in bursts:
		face_player()
		cue_cast(0.6)
		Sfx.play("enemy_windup")
		await wait(0.6)
		var pl := player()
		var base := ((pl.global_position + Vector2(0, -12) if pl else global_position + Vector2(dir * 300, 0)) - global_position).angle()
		var n := 5 if phase == 1 else 7
		for i in n:
			var off := (float(i) - float(n - 1) * 0.5) * 0.17
			var p := Projectile.new().setup(Vector2.from_angle(base + off) * 340.0, 14, Color("7ad8ff"), 8.0)
			get_parent().add_child(p)
			p.global_position = global_position
		Sfx.play("projectile")
		await wait(0.5)
	await wait(0.4)


func _rain() -> void:
	var n := 6 if phase == 1 else 9
	var warn := 0.95 if phase == 1 else 0.8
	Sfx.play("enemy_windup")
	var px := player_x()
	for i in n:
		var x := clamp_x(px + rng.randf_range(-420.0, 420.0)) if i > 1 else clamp_x(px + (i * 2 - 1) * 60.0)
		zone_at(Vector2(x, floor_y - 120.0), Vector2(70, 240), warn + i * 0.07, 0.3, 20, Color("7ad8ff"))
	await wait(warn + 1.1)


func _dash() -> void:
	var from_left := global_position.x > (arena_x0 + arena_x1) * 0.5
	var start_x := arena_x1 - 90.0 if from_left else arena_x0 + 90.0
	var end_x := arena_x0 + 90.0 if from_left else arena_x1 - 90.0
	await fly_to(Vector2(start_x, floor_y - 62.0), 520.0, 2.0)
	dir = -1 if from_left else 1
	Sfx.play("enemy_windup")
	var width := arena_x1 - arena_x0
	zone_at(Vector2((arena_x0 + arena_x1) * 0.5, floor_y - 62.0), Vector2(width, 72), 0.95, 0.35, 26, Color("9ae8ff"))
	await wait(0.95)
	Sfx.play("lunge")
	velocity = Vector2(signf(end_x - start_x) * (width - 180.0) / 0.35, 0.0)
	_fly_active = false
	await wait(0.35)
	velocity = Vector2.ZERO
	await wait(0.6)


func _build_visual() -> void:
	Draw.glow(_visual, 130.0, Color(0.4, 0.7, 1.0, 0.25))
	_orbit = Node2D.new()
	_visual.add_child(_orbit)
	for i in 4:
		var a := TAU * float(i) / 4.0
		var sh := Draw.poly(_orbit, [Vector2(0, -16), Vector2(7, 0), Vector2(0, 16), Vector2(-7, 0)], Color("d0f0ff"), Color("5a88e8"), Color(0.03, 0.05, 0.25, 0.95), 1.6)
		sh.position = Vector2(cos(a), sin(a)) * 84.0
		sh.rotation = a
	Draw.poly(_visual, [Vector2(-30, -20), Vector2(-62, -46), Vector2(-44, 4)], Color("7a98f0"), Color("2a3aa8"), Color(0.03, 0.05, 0.25, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(30, -20), Vector2(62, -46), Vector2(44, 4)], Color("7a98f0"), Color("2a3aa8"), Color(0.03, 0.05, 0.25, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(0, -64), Vector2(36, -32), Vector2(42, 18), Vector2(16, 60), Vector2(-16, 60), Vector2(-42, 18), Vector2(-36, -32)], Color("b0d4ff"), Color("3a4ad0"), Color(0.03, 0.05, 0.25, 0.95), 2.6)
	Draw.poly(_visual, [Vector2(0, -60), Vector2(-26, -26), Vector2(0, -8)], Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, [Vector2(0, -8), Vector2(30, -26), Vector2(34, 14), Vector2(0, 8)], Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.04), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, [Vector2(-14, 58), Vector2(0, 92), Vector2(14, 58)], Color("90b8ff"), Color("3040c0"), Color(0.03, 0.05, 0.25, 0.95), 1.8)
	add_mask(1, Vector2(0, -25), Vector2(62, 75))
	_core = Node2D.new()
	_core.position = Vector2(0, -2)
	_visual.add_child(_core)
	Draw.glow(_core, 44.0, Color(0.7, 0.95, 1.0, 0.85))
	Draw.poly(_core, [Vector2(0, -14), Vector2(10, 0), Vector2(0, 14), Vector2(-10, 0)], Color.WHITE, Color("8ad8ff"), Color(0, 0, 0, 0), 0.0)
	_core.add_child(Fx.make_light(Color(0.5, 0.8, 1.0), 380.0, 1.0))


func _animate(delta: float) -> void:
	_visual.scale = Vector2(float(dir) * form_scale, form_scale)
	var cast := casting_weight()
	_orbit.scale = Vector2.ONE * (1.0 - cast * 0.37)
	_orbit.rotation += delta * cast * 1.6
	_orbit.rotation += delta * (1.2 + (0.8 if phase > 1 else 0.0))
	if _orbit2:
		_orbit2.rotation -= delta * 1.9
	_core.scale = Vector2.ONE * (1.0 + cast * 0.55 + sin(_time * 4.0) * 0.12)
	_visual.position.y = sin(_time * 1.6) * 6.0


func _shatter_nova() -> void:
	await fly_to(Vector2((arena_x0 + arena_x1) * 0.5, _hover_y()), 380.0, 2.5)
	Sfx.play("enemy_windup")
	Fx.ring(get_parent(), global_position, Color("ff9ac0"), 150.0, 0.7)
	cue_cast(0.8)
	await wait(0.8)
	for r in 3:
		var n := 14
		for i in n:
			var a := TAU * float(i) / float(n) + float(r) * TAU / float(n) * 0.5
			var p := Projectile.new().setup(Vector2.from_angle(a) * 280.0, 14, Color("ff8ac8"), 8.0, 0.0, 3.0)
			get_parent().add_child(p)
			p.global_position = global_position
		Sfx.play("projectile")
		await wait(0.55)
	await wait(0.6)


func _build_phase_forms() -> void:
	## The shell shatters: glowing cracks, a spiky inner crown, a second ring of shards and a red-hot core.
	add_phase_node(2, Draw.glow(_visual, 100.0, Color(1.0, 0.4, 0.55, 0.8)))
	for off in [-12.0, 14.0]:
		var crack := Line2D.new()
		crack.points = PackedVector2Array([Vector2(off - 6, -58), Vector2(off + 4, -34), Vector2(off - 8, -12), Vector2(off + 6, 14), Vector2(off - 4, 40), Vector2(off + 2, 58)])
		crack.width = 3.0
		crack.default_color = Color(1.0, 0.85, 0.95, 0.95)
		_visual.add_child(crack)
		add_phase_node(2, crack)
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.2
		var tip := Vector2(cos(a), sin(a)) * 92.0
		var b1 := Vector2(cos(a - 0.2), sin(a - 0.2)) * 46.0
		var b2 := Vector2(cos(a + 0.2), sin(a + 0.2)) * 46.0
		add_phase_node(2, Draw.poly(_visual, [b1, tip, b2], Color("ffd0f0"), Color("e0509a"), Color(0.2, 0.02, 0.1, 0.9), 1.6))
	_orbit2 = Node2D.new()
	_visual.add_child(_orbit2)
	for i in 5:
		var a2 := TAU * float(i) / 5.0
		var sh := Draw.poly(_orbit2, [Vector2(0, -14), Vector2(7, 0), Vector2(0, 14), Vector2(-7, 0)], Color("ffe0f4"), Color("e060b0"), Color(0.2, 0.02, 0.12, 0.95), 1.6)
		sh.position = Vector2(cos(a2), sin(a2)) * 128.0
		sh.rotation = a2
	add_phase_node(2, _orbit2)
