class_name RimeMatriarch
extends Boss
## The bell guardian alternates tall icicles, low ripples and a sweeping flight.
## At half health the ice mantle unfolds and she can bury alternating lanes.

const ICE := Color("9fe5ec")
var _turn := 0
var _wings: Array[Node2D] = []


func _init() -> void:
	boss_id = "rime"
	boss_name = "The Rime Matriarch"
	kind = boss_id
	max_hp = 540
	contact_damage = 19
	shard_value = 170
	flying = true
	phase_marks = [0.5]


func body_size() -> Vector2:
	return Vector2(76, 92)


func death_color() -> Color:
	return ICE


func _attack_cycle() -> void:
	await fly_to(Vector2(clamp_x(player_x() - dir * 150), floor_y - 72), 290.0, 1.5)
	if dead:
		return
	match _turn % (4 if phase > 1 else 3):
		0: await _icicles()
		1: await _frost_wave()
		2: await _blizzard_dash()
		3: await _avalanche()
	_turn += 1
	await wait(0.9)


func _icicles() -> void:
	var origin := clamp_x(player_x(), 180)
	for dx in [-120, 0, 120]:
		zone_at(Vector2(origin + dx, floor_y - 100), Vector2(44, 200), 0.8 + absf(dx) / 600.0, 0.24, 18, ICE, RimeStrike.new())
	Sfx.play("enemy_windup")
	await wait(1.35)


func _frost_wave() -> void:
	face_player()
	var start := global_position.x
	for i in 8:
		var x := start + dir * (45.0 + 76.0 * i)
		if x > arena_x0 + 32.0 and x < arena_x1 - 32.0:
			zone_at(Vector2(x, floor_y - 18), Vector2(78, 36), 0.50 + i * 0.11, 0.22, 17, Color("a4c7ff"), RimeStrike.new(RimeStrike.Form.WAVE))
	await wait(1.6)


func _blizzard_dash() -> void:
	var left := global_position.x < (arena_x0 + arena_x1) * 0.5
	var start := (arena_x0 + 95.0) if left else (arena_x1 - 95.0)
	var end := (arena_x1 - 95.0) if left else (arena_x0 + 95.0)
	await fly_to(Vector2(start, floor_y - 52), 760.0, 2.0)
	if dead:
		return
	dir = 1 if left else -1
	var width := absf(end - start)
	zone_at(Vector2((start + end) * 0.5, floor_y - 36), Vector2(width, 58), 0.85, 0.18, 22, ICE)
	Sfx.play("enemy_windup")
	await wait(0.85)
	if dead:
		return
	Sfx.play("lunge")
	await fly_to(Vector2(end, floor_y - 52), 1800.0, 1.0)


func _avalanche() -> void:
	var width := (arena_x1 - arena_x0) / 7.0
	for i in 7:
		var x := arena_x0 + (i + 0.5) * width
		zone_at(Vector2(x, floor_y - 125), Vector2(width - 8, 250),
			1.05 if i % 2 == 0 else 1.85, 0.3, 24, Color("c7bfff"), RimeStrike.new(RimeStrike.Form.AVALANCHE))
	Sfx.play("boss_roar")
	await wait(2.4)


func _build_visual() -> void:
	for side in [-1, 1]:
		var wing := Node2D.new()
		wing.position = Vector2(side * 19,-18)
		_visual.add_child(wing)
		_wings.append(wing)
		Draw.poly(wing, [Vector2.ZERO, Vector2(side * 40, -23), Vector2(side * 29, 25), Vector2(side * 8, 56)], Color("99c8d0"), Color("354869"))
	Draw.poly(_visual, [Vector2(-22,-37), Vector2(21,-37), Vector2(31,1), Vector2(11,43), Vector2(0,61), Vector2(-23,38), Vector2(-34,5)], Color("e2f3ec"), Color("516981"))
	Draw.poly(_visual, [Vector2(-26,-31), Vector2(0,-43), Vector2(26,-31), Vector2(0,3)], Color("c5dede"), Color("496486"))
	add_mask(0, Vector2(0,-27), Vector2(57,68), "res://assets/bosses/rime_mask.png")
	Draw.poly(_visual, [Vector2(0,0),Vector2(7,12),Vector2(0,23),Vector2(-7,12)], Color("f4d7a0"),Color("a88b66"))


func _build_phase_forms() -> void:
	for i in _wings.size():
		var side := -1 if i == 0 else 1
		for j in 3:
			var wing := _wings[i]
			var ice := Draw.poly(wing, [Vector2(side * 8, j * 8), Vector2(side * (83 - j * 9), -60 + j * 36), Vector2(side * 24, 18 + j * 9)], Color("ecfff9"), Color("7394bc"))
			add_phase_node(2, ice)


func _animate(delta: float) -> void:
	var cast := casting_weight()
	_visual.scale = Vector2(dir * form_scale, form_scale)
	_visual.position.y = sin(_time * 2.2) * 3.0
	for i in _wings.size():
		var spread := sin(_time * 3.0) * 0.12 - cast * 0.52
		turn_joint(_wings[i], spread if i == 1 else -spread, delta)
