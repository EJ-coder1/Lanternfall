class_name Regent
extends Boss
## Boss of the Ashen Keep: a burning armored king. Ground waves you must jump, a leaping slam, fireball volleys,
## a sword combo up close, and fire pillars in the second phase.

var _sword: Node2D
var _flame: Node2D
var _swing: float = -1.0
var _swing_len: float = 0.5


func _init() -> void:
	boss_id = "regent"
	boss_name = "The Ash Regent"
	kind = "regent"
	max_hp = 460
	hp = 460
	contact_damage = 16
	shard_value = 140
	phase_marks = [0.5, 0.0]


func body_size() -> Vector2:
	return Vector2(72, 118)


func death_color() -> Color:
	return Color("ff9a4a")


func _attack_cycle() -> void:
	await wait(1.3 if phase == 1 else 0.8)
	face_player()
	var pl := player()
	var close := pl != null and absf(pl.global_position.x - global_position.x) < 190.0
	var pick := rng.randi_range(0, 4 if phase >= 2 else 3)
	if close and rng.randf() < 0.6:
		pick = 3
	match pick:
		0:
			await _wave()
		1:
			await _leap()
		2:
			await _volley()
		3:
			await _combo()
		4:
			await _inferno()
	if phase >= 2 and rng.randf() < 0.5:
		await _pillars()


func _wave() -> void:
	_swing = 0.0
	_swing_len = 0.8
	Sfx.play("enemy_windup")
	zone_at(global_position + Vector2(0, -20), Vector2(100, 44), 0.8, 0.12, 18, Color("ff7a3a"))
	await wait(0.8)
	Sfx.play("fire_whoosh")
	Fx.shake(get_tree(), 6.0)
	for sgn in [-1.0, 1.0]:
		var p := Projectile.new().setup(Vector2(330.0 * sgn, 0), 18, Color("ff7a3a"), 16.0, 0.0, 3.2)
		get_parent().add_child(p)
		p.global_position = Vector2(global_position.x + 40.0 * sgn, floor_y - 20.0)
	await wait(0.7)
	if phase >= 2:
		for sgn in [-1.0, 1.0]:
			var p2 := Projectile.new().setup(Vector2(380.0 * sgn, 0), 18, Color("ff7a3a"), 16.0, 0.0, 3.2)
			get_parent().add_child(p2)
			p2.global_position = Vector2(global_position.x + 40.0 * sgn, floor_y - 20.0)
		await wait(0.6)
	_swing = -1.0


func _leap() -> void:
	var tx := clamp_x(player_x())
	Sfx.play("enemy_windup")
	zone_at(Vector2(tx, floor_y - 32.0), Vector2(200, 64), 0.95, 0.28, 24, Color("ff5a2a"))
	await wait(0.25)
	dir = 1 if tx > global_position.x else -1
	velocity = Vector2((tx - global_position.x) / 0.9, -720.0)
	await wait(0.9)
	velocity.x = 0.0
	Fx.shake(get_tree(), 9.0)
	Fx.ring(get_parent(), Vector2(global_position.x, floor_y - 10.0), Color("ffaa60"), 130.0, 0.3)
	Sfx.play("gate")
	await wait(0.7)


func _volley() -> void:
	cue_cast(0.28)
	await wait(0.28)
	for i in 3:
		face_player()
		_swing = 0.0
		_swing_len = 0.3
		var tgt := Vector2(player_x() + rng.randf_range(-60.0, 60.0), floor_y - 30.0)
		fire_arc(global_position + Vector2(dir * 40, -90), tgt, 0.9, 380.0, 14, Color("ff8a3a"), 11.0)
		await wait(0.3 if phase == 1 else 0.22)
	_swing = -1.0
	await wait(0.12)


func _combo() -> void:
	face_player()
	_swing = 0.0
	_swing_len = 0.5
	zone_at(global_position + Vector2(dir * 80.0, -50.0), Vector2(150, 110), 0.5, 0.18, 20, Color("ff5a2a"))
	Sfx.play("enemy_windup")
	await wait(0.68)
	face_player()
	velocity.x = dir * 220.0
	_swing = 0.0
	_swing_len = 0.4
	zone_at(global_position + Vector2(dir * 90.0, -50.0), Vector2(170, 110), 0.4, 0.2, 22, Color("ff5a2a"))
	await wait(0.65)
	velocity.x = 0.0
	_swing = -1.0
	await wait(0.4)


func _pillars() -> void:
	var px := player_x()
	Sfx.play("fire_whoosh")
	for i in 5:
		var x := clamp_x(px + (i - 2) * 150.0)
		zone_at(Vector2(x, floor_y - 120.0), Vector2(84, 240), 0.7 + i * 0.12, 0.3, 20, Color("ff6a2a"))
	await wait(1.7)


func _build_visual() -> void:
	Draw.glow(_visual, 160.0, Color(1.0, 0.4, 0.15, 0.22), Vector2(0, -60))
	Draw.poly(_visual, [Vector2(-8, -96), Vector2(-52, -70), Vector2(-60, 0), Vector2(-24, -4), Vector2(-4, -50)], Color("8a2a24"), Color("3a0a0a"), Color(0.05, 0, 0, 0.95), 2.0)
	for lx in [-14.0, 14.0]:
		Draw.poly(_visual, [Vector2(lx - 11, 0), Vector2(lx + 11, 0), Vector2(lx + 9, -40), Vector2(lx - 9, -40)], Color("5a4a50"), Color("24181c"), Color(0.04, 0.02, 0.02, 0.95), 2.0)
		Draw.poly(_visual, [Vector2(lx - 13, 0), Vector2(lx + 15, 0), Vector2(lx + 15, -9), Vector2(lx - 13, -9)], Color("3a2c30"), Color("140c10"))
	Draw.poly(_visual, [Vector2(-26, -40), Vector2(26, -40), Vector2(30, -92), Vector2(-30, -92)], Color("7a6a72"), Color("2e2228"), Color(0.04, 0.02, 0.02, 0.95), 2.6)
	Draw.poly(_visual, [Vector2(-22, -66), Vector2(22, -66), Vector2(22, -60), Vector2(-22, -60)], Color("ffb060"), Color("e05a20"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 40.0, Color(1.0, 0.55, 0.2, 0.55), Vector2(0, -62))
	for sx in [-1.0, 1.0]:
		Draw.poly(_visual, [Vector2(sx * 18, -88), Vector2(sx * 44, -92), Vector2(sx * 54, -70), Vector2(sx * 30, -66)], Color("9a8a92"), Color("3a2c32"), Color(0.04, 0.02, 0.02, 0.95), 2.0)
		Draw.poly(_visual, [Vector2(sx * 40, -92), Vector2(sx * 50, -112), Vector2(sx * 54, -90)], Color("c0b0b8"), Color("5a4a50"), Color(0.04, 0.02, 0.02, 0.9), 1.6)
	Draw.poly(_visual, [Vector2(-14, -118), Vector2(14, -118), Vector2(16, -94), Vector2(-16, -94)], Color("8a7a82"), Color("34262c"), Color(0.04, 0.02, 0.02, 0.95), 2.2)
	Draw.poly(_visual, [Vector2(0, -108), Vector2(14, -108), Vector2(14, -102), Vector2(0, -102)], Color("fff0c0"), Color("ffb040"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 14.0, Color(1.0, 0.7, 0.3, 0.8), Vector2(8, -105))
	add_mask(2, Vector2(1, -106), Vector2(45, 43))
	_flame = Node2D.new()
	_flame.position = Vector2(0, -118)
	_visual.add_child(_flame)
	Draw.glow(_flame, 50.0, Color(1.0, 0.5, 0.2, 0.55), Vector2(0, -14))
	for i in 3:
		var fx := (float(i) - 1.0) * 10.0
		Draw.poly(_flame, [Vector2(fx - 6, 0), Vector2(fx, -28 - (1 - absi(i - 1)) * 10), Vector2(fx + 6, 0)], Color("ffe090"), Color("ff6a20"), Color(0, 0, 0, 0), 0.0)
	_sword = Node2D.new()
	_sword.position = Vector2(28, -74)
	_visual.add_child(_sword)
	Draw.poly(_sword, [Vector2(0, -4), Vector2(16, -4), Vector2(16, 4), Vector2(0, 4)], Color("5a4a50"), Color("24181c"))
	Draw.glow(_sword, 70.0, Color(1.0, 0.45, 0.15, 0.5), Vector2(60, 0))
	Draw.poly(_sword, [Vector2(14, -7), Vector2(96, -6), Vector2(112, 0), Vector2(96, 6), Vector2(14, 7)], Color("ffd890"), Color("e0501c"), Color(0.2, 0.02, 0, 0.95), 2.2)
	Draw.poly(_sword, [Vector2(12, -14), Vector2(20, -14), Vector2(20, 14), Vector2(12, 14)], Color("8a7a82"), Color("34262c"), Color(0.04, 0.02, 0.02, 0.95), 1.6)
	_flame.add_child(Fx.make_light(Color(1.0, 0.55, 0.25), 360.0, 1.0))


func _animate(delta: float) -> void:
	_visual.scale = Vector2(float(dir) * form_scale, form_scale)
	var cast := casting_weight()
	_flame.scale = Vector2(1.0 + sin(_time * 9.0) * 0.07, 1.0 + cast * 0.55 + cos(_time * 6.0) * 0.08)
	var angle := -0.5 - cast * 0.70 + sin(_time * 2.0) * 0.06
	if _swing >= 0.0:
		_swing += delta
		angle = strike_pose(_swing, _swing_len, -0.5, -1.9, 0.05, 0.6)
	turn_joint(_sword, angle, delta)


func _inferno() -> void:
	## Fire pillars race in from both walls toward the middle. Find the gaps.
	Sfx.play("fire_whoosh")
	for i in 4:
		var dx := float(i) * 140.0
		zone_at(Vector2(arena_x0 + 100.0 + dx, floor_y - 120.0), Vector2(84, 240), 0.7 + i * 0.2, 0.3, 22, Color("ff6a2a"))
		zone_at(Vector2(arena_x1 - 100.0 - dx, floor_y - 120.0), Vector2(84, 240), 0.7 + i * 0.2, 0.3, 22, Color("ff6a2a"))
	await wait(2.3)


func _build_phase_forms() -> void:
	## The armor splits and he ignites: huge aura, burning cape, glowing cracks, a tall flame crown and a blazing sword.
	add_phase_node(2, Draw.glow(_visual, 210.0, Color(1.0, 0.35, 0.1, 0.5), Vector2(0, -60)))
	for i in 5:
		var fx := -26.0 - i * 9.0
		var tongue := Draw.poly(_visual, [Vector2(fx, -20), Vector2(fx - 10, -84 - i * 12), Vector2(fx + 18, -34)], Color("ffd080"), Color("e0501c"), Color(0, 0, 0, 0), 0.0)
		tongue.z_index = -1
		add_phase_node(2, tongue)
	var cracks := Line2D.new()
	cracks.points = PackedVector2Array([Vector2(-18, -90), Vector2(-6, -76), Vector2(-14, -60), Vector2(2, -48), Vector2(-8, -40)])
	cracks.width = 4.0
	cracks.default_color = Color("ffe08a")
	_visual.add_child(cracks)
	add_phase_node(2, cracks)
	var plume := Node2D.new()
	plume.position = Vector2(0, -118)
	_visual.add_child(plume)
	for i in 5:
		var px := (float(i) - 2.0) * 9.0
		Draw.poly(plume, [Vector2(px - 6, 0), Vector2(px, -46 - (2 - absi(i - 2)) * 14), Vector2(px + 6, 0)], Color("fff0b0"), Color("ff5a1a"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(plume, 90.0, Color(1.0, 0.45, 0.15, 0.7), Vector2(0, -26))
	add_phase_node(2, plume)
	add_phase_node(2, Draw.glow(_visual, 16.0, Color(1.0, 0.15, 0.1, 1.0), Vector2(8, -105)))
	add_phase_node(2, Draw.glow(_sword, 120.0, Color(1.0, 0.4, 0.1, 0.75), Vector2(70, 0)))
