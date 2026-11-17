class_name Husk
extends Enemy
## Hollow Husk: an armored ghost soldier with a two-hit sword combo. Each swing shows a red warning zone first.

enum State { PATROL, CHASE, SWING1, SWING2, RECOVER }

const SWING_WARN := 0.38
const SWING2_WARN := 0.3
const SWING_ACTIVE := 0.16
const RECOVER_TIME := 0.8

var state: State = State.PATROL

var _sword: Node2D
var _core: Polygon2D


func _init() -> void:
	kind = "husk"
	max_hp = 50
	contact_damage = 8
	shard_value = 8


func body_size() -> Vector2:
	return Vector2(36, 62)


func death_color() -> Color:
	return Color("b080ff")


func _contact_active() -> bool:
	return state != State.RECOVER


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0


func _on_recover_from_hurt() -> void:
	_set_state(State.CHASE)


func _think(delta: float) -> void:
	apply_gravity(delta)
	var pl := player()
	var dx := 0.0
	var dy := 0.0
	if pl:
		dx = pl.global_position.x - global_position.x
		dy = pl.global_position.y - global_position.y
	match state:
		State.PATROL:
			velocity.x = dir * 50.0
			if blocked_ahead() or absf(global_position.x - spawn.x) > patrol_distance:
				if (global_position.x - spawn.x) * dir > 0.0 or blocked_ahead():
					dir = -dir
			if pl and absf(dx) < 340.0 and absf(dy) < 100.0:
				_set_state(State.CHASE)
		State.CHASE:
			if pl == null or absf(dx) > 520.0:
				_set_state(State.PATROL)
			else:
				dir = 1 if dx > 0.0 else -1
				velocity.x = 0.0 if blocked_ahead() else dir * 125.0
				if absf(dx) < 88.0 and absf(dy) < 70.0:
					_set_state(State.SWING1)
					melee_zone(Vector2(62, -34), Vector2(96, 70), SWING_WARN, SWING_ACTIVE, 16, Color("b070ff"))
					Sfx.play("enemy_windup", 0.1)
		State.SWING1:
			velocity.x = 0.0
			if state_t >= SWING_WARN + SWING_ACTIVE:
				_set_state(State.SWING2)
				if pl:
					dir = 1 if dx > 0.0 else -1
				melee_zone(Vector2(70, -30), Vector2(110, 80), SWING2_WARN, SWING_ACTIVE, 18, Color("b070ff"))
				velocity.x = dir * 150.0
		State.SWING2:
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			if state_t >= SWING2_WARN + SWING_ACTIVE:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity.x = 0.0
			if state_t >= RECOVER_TIME:
				_set_state(State.CHASE)


func _build_visual() -> void:
	Draw.glow(_visual, 54.0, Color(0.6, 0.35, 1.0, 0.28), Vector2(0, -32))
	Draw.poly(_visual, [Vector2(-9, 0), Vector2(-1, 0), Vector2(-2, -22), Vector2(-9, -22)], Color("4a3a68"), Color("20142e"))
	Draw.poly(_visual, [Vector2(1, 0), Vector2(9, 0), Vector2(9, -22), Vector2(2, -22)], Color("52427a"), Color("20142e"))
	Draw.poly(_visual, [Vector2(-13, -22), Vector2(13, -22), Vector2(15, -46), Vector2(-15, -46)], Color("6a5a98"), Color("2c1c44"), Color(0.04, 0.02, 0.08, 0.95), 2.0)
	_core = Draw.poly(_visual, Draw.ellipse_pts(6, 8, 12, Vector2(0, -34)), Color("f0d8ff"), Color("a060f0"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 20.0, Color(0.75, 0.45, 1.0, 0.7), Vector2(0, -34))
	Draw.poly(_visual, [Vector2(-8, -66), Vector2(8, -66), Vector2(10, -48), Vector2(-10, -48)], Color("5a4a88"), Color("241838"), Color(0.04, 0.02, 0.08, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-7, -72), Vector2(-3, -82), Vector2(0, -70)], Color("5a4a88"), Color("241838"), Color(0.04, 0.02, 0.08, 0.9), 1.2)
	Draw.poly(_visual, [Vector2(7, -72), Vector2(3, -82), Vector2(0, -70)], Color("5a4a88"), Color("241838"), Color(0.04, 0.02, 0.08, 0.9), 1.2)
	Draw.poly(_visual, [Vector2(2, -60), Vector2(8, -60), Vector2(8, -56), Vector2(2, -56)], Color("f4e0ff"), Color("c080ff"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 10.0, Color(0.8, 0.5, 1.0, 0.7), Vector2(5, -58))
	_sword = Node2D.new()
	_sword.position = Vector2(10, -38)
	_visual.add_child(_sword)
	Draw.poly(_sword, [Vector2(0, -3), Vector2(12, -3), Vector2(12, 3), Vector2(0, 3)], Color("4a3a68"), Color("20142e"))
	Draw.poly(_sword, [Vector2(10, -3), Vector2(58, -2), Vector2(66, 0), Vector2(58, 2), Vector2(10, 3)], Color("c0b0d8"), Color("6a5a88"), Color(0.04, 0.02, 0.08, 0.95), 1.6)
	Draw.glow(_sword, 30.0, Color(0.7, 0.4, 1.0, 0.35), Vector2(36, 0))
	if GameState.quality == 0:
		_visual.add_child(Fx.make_light(Color(0.7, 0.45, 1.0), 200.0, 0.7))


func _animate(_delta: float) -> void:
	_visual.scale.x = float(dir)
	_core.modulate = Color(1.3 + sin(_time * 4.0) * 0.3, 1.2, 1.5)
	match state:
		State.SWING1:
			var k := clampf(state_t / SWING_WARN, 0.0, 1.0)
			_sword.rotation = lerpf(-0.3, -2.3, k) if state_t < SWING_WARN else 0.9
		State.SWING2:
			var k2 := clampf(state_t / SWING2_WARN, 0.0, 1.0)
			_sword.rotation = lerpf(1.0, -1.6, k2) if state_t < SWING2_WARN else -0.4
		State.RECOVER:
			_sword.rotation = lerpf(_sword.rotation, 0.5, 0.2)
		_:
			_sword.rotation = lerpf(_sword.rotation, -0.2 + sin(_time * 3.0) * 0.08, 0.2)
