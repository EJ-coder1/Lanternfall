class_name HollowKing
extends Boss
## Final boss. A floating, crowned shade: teleport slams, columns of void, shard rings and summoned allies.
## Three phases.

var _orbit: Node2D
var _crown: Node2D
var _summoned: Dictionary = {}


func _init() -> void:
	boss_id = "king"
	boss_name = "The Hollow King"
	kind = "king"
	max_hp = 620
	hp = 620
	contact_damage = 20
	shard_value = 220
	flying = true
	phase_marks = [0.66, 0.33]


func body_size() -> Vector2:
	return Vector2(80, 130)


func death_color() -> Color:
	return Color("d0a0ff")


func _hover_y() -> float:
	return floor_y - 150.0


func _on_phase(p: int) -> void:
	if _summoned.has(p):
		return
	_summoned[p] = true
	if p == 2:
		spawn_minion("husk", Vector2(arena_x0 + 160.0, floor_y - 4.0))
		spawn_minion("husk", Vector2(arena_x1 - 160.0, floor_y - 4.0))
	elif p == 3:
		spawn_minion("wisp", Vector2(arena_x0 + 200.0, floor_y - 150.0))
		spawn_minion("wisp", Vector2(arena_x1 - 200.0, floor_y - 150.0))


func _attack_cycle() -> void:
	await fly_to(Vector2(clamp_x(global_position.x), _hover_y()), 240.0, 1.2)
	await wait(1.2 if phase == 1 else (0.9 if phase == 2 else 0.6))
	match rng.randi_range(0, 2):
		0:
			await _teleport_slam()
		1:
			await _columns()
		2:
			await _ring()


func _fade(to_alpha: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(_visual, "modulate:a", to_alpha, dur)
	await wait(dur)


func _teleport_slam() -> void:
	Sfx.play("gate")
	intangible = true
	await _fade(0.0, 0.3)
	var tx := clamp_x(player_x())
	Fx.ring(get_parent(), Vector2(tx, floor_y - 40.0), Color("d0a0ff"), 120.0, 0.6)
	zone_at(Vector2(tx, floor_y - 44.0), Vector2(170, 88), 1.0, 0.3, 28, Color("c070ff"))
	global_position = Vector2(tx, floor_y - 330.0)
	await _fade(1.0, 0.4)
	intangible = false
	await wait(0.6)
	Sfx.play("lunge")
	global_position = Vector2(tx, floor_y - 130.0)
	Fx.shake(get_tree(), 8.0)
	await wait(0.9)


func _columns() -> void:
	var n := 4 if phase == 1 else (5 if phase == 2 else 7)
	var px := player_x()
	Sfx.play("enemy_windup")
	for i in n:
		var x := clamp_x(px + (i - n / 2) * 140.0 + rng.randf_range(-30.0, 30.0))
		zone_at(Vector2(x, floor_y - 330.0), Vector2(76, 700), 1.0 + i * 0.08, 0.35, 22, Color("a060ff"))
	await wait(2.0)


func _ring() -> void:
	var rings := 1 if phase == 1 else 2
	var n := 12 if phase < 3 else 16
	for r in rings:
		Sfx.play("projectile")
		Fx.ring(get_parent(), global_position, Color("d0a0ff"), 90.0, 0.35)
		for i in n:
			var a := TAU * float(i) / float(n) + (0.5 * TAU / float(n) if r == 1 else 0.0)
			var p := Projectile.new().setup(Vector2.from_angle(a) * 250.0, 12, Color("c880ff"), 8.0, 0.0, 2.8)
			get_parent().add_child(p)
			p.global_position = global_position
		await wait(0.7)
	await wait(0.6)


func _build_visual() -> void:
	Draw.glow(_visual, 170.0, Color(0.6, 0.3, 1.0, 0.25))
	Draw.poly(_visual, [Vector2(-34, -30), Vector2(34, -30), Vector2(58, 60), Vector2(40, 74), Vector2(26, 56), Vector2(10, 78), Vector2(-6, 58), Vector2(-24, 78), Vector2(-40, 58), Vector2(-60, 66)],
		Color("4a2c82"), Color("120a2a"), Color(0.03, 0.01, 0.08, 0.95), 2.4)
	Draw.poly(_visual, [Vector2(-8, -34), Vector2(-70, -4), Vector2(-96, 52), Vector2(-60, 40), Vector2(-40, 14)], Color("5a3a98").darkened(0.2), Color("160c32"), Color(0.03, 0.01, 0.08, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(8, -34), Vector2(70, -4), Vector2(96, 52), Vector2(60, 40), Vector2(40, 14)], Color("5a3a98").darkened(0.2), Color("160c32"), Color(0.03, 0.01, 0.08, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-22, -58), Vector2(22, -58), Vector2(30, -26), Vector2(-30, -26)], Color("7a58c0"), Color("2a1a54"), Color(0.03, 0.01, 0.08, 0.95), 2.2)
	Draw.poly(_visual, [Vector2(-3, -50), Vector2(3, -50), Vector2(3, -2), Vector2(-3, -2)], Color("ffe8a0"), Color("c080ff"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 36.0, Color(0.9, 0.7, 1.0, 0.5), Vector2(0, -26))
	Draw.poly(_visual, [Vector2(-17, -92), Vector2(17, -92), Vector2(19, -60), Vector2(0, -50), Vector2(-19, -60)], Color("1a1030"), Color("0a0618"), Color(0.5, 0.35, 0.8, 0.9), 2.0)
	for ex in [-8.0, 8.0]:
		Draw.glow(_visual, 14.0, Color(1.0, 0.85, 0.5, 0.9), Vector2(ex, -76))
		Draw.poly(_visual, [Vector2(ex - 3, -79), Vector2(ex + 3, -79), Vector2(ex + 2, -73), Vector2(ex - 2, -73)], Color("fffbe0"), Color("ffd070"), Color(0, 0, 0, 0), 0.0)
	_crown = Node2D.new()
	_crown.position = Vector2(0, -96)
	_visual.add_child(_crown)
	Draw.glow(_crown, 60.0, Color(1.0, 0.8, 0.4, 0.5), Vector2(0, -14))
	for i in 5:
		var cx := (float(i) - 2.0) * 9.0
		var h := 34.0 - absf(float(i) - 2.0) * 6.0
		Draw.poly(_crown, [Vector2(cx - 5, 0), Vector2(cx, -h), Vector2(cx + 5, 0)], Color("fff0b0"), Color("e0a030"), Color(0.25, 0.12, 0.02, 0.95), 1.6)
	Draw.poly(_crown, [Vector2(-24, 2), Vector2(24, 2), Vector2(24, 8), Vector2(-24, 8)], Color("f8d870"), Color("b88020"), Color(0.25, 0.12, 0.02, 0.95), 1.6)
	_orbit = Node2D.new()
	_visual.add_child(_orbit)
	for i in 5:
		var a := TAU * float(i) / 5.0
		var sh := Draw.poly(_orbit, [Vector2(0, -14), Vector2(6, 0), Vector2(0, 14), Vector2(-6, 0)], Color("e8d0ff"), Color("8a50e0"), Color(0.08, 0.02, 0.2, 0.95), 1.6)
		sh.position = Vector2(cos(a), sin(a)) * 100.0
		sh.rotation = a
	if GameState.quality == 0:
		_crown.add_child(Fx.make_light(Color(0.85, 0.6, 1.0), 400.0, 1.0))


func _animate(delta: float) -> void:
	_visual.scale.x = float(dir)
	_orbit.rotation += delta * (0.8 + 0.5 * float(phase))
	_crown.position.y = -96.0 + sin(_time * 2.4) * 4.0
	_visual.position.y = sin(_time * 1.3) * 7.0
