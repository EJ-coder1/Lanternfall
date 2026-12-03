class_name Crawler
extends Enemy
## Gloomback Crawler: patrols, notices you, shudders (telegraph), lunges, then recovers (punish window).

enum State { PATROL, CHASE, WINDUP, LUNGE, RECOVER }

const PATROL_SPEED := 55.0
const CHASE_SPEED := 105.0
const LUNGE_SPEED := 360.0
const DETECT_RANGE := 280.0
const LOSE_RANGE := 440.0
const ATTACK_RANGE := 95.0
const WINDUP_TIME := 0.55
const LUNGE_TIME := 0.28
const RECOVER_TIME := 0.65

var state: State = State.PATROL

var _shell: Polygon2D
var _eyes: Node2D
var _legs: Array[Node2D] = []


func _init() -> void:
	kind = "crawler"
	max_hp = 30
	contact_damage = 10
	shard_value = 4


func _contact_active() -> bool:
	return state != State.RECOVER


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0
	if s == State.WINDUP:
		Sfx.play("enemy_windup")
	elif s == State.LUNGE:
		Sfx.play("lunge", 0.05)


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
			velocity.x = dir * PATROL_SPEED
			if blocked_ahead() or absf(global_position.x - spawn.x) > patrol_distance:
				if (global_position.x - spawn.x) * dir > 0.0 or blocked_ahead():
					dir = -dir
			if pl and absf(dx) < DETECT_RANGE and absf(dy) < 90.0:
				_set_state(State.CHASE)
		State.CHASE:
			if pl == null or absf(dx) > LOSE_RANGE:
				_set_state(State.PATROL)
			else:
				dir = 1 if dx > 0.0 else -1
				velocity.x = 0.0 if blocked_ahead() else dir * CHASE_SPEED
				if absf(dx) < ATTACK_RANGE and absf(dy) < 60.0:
					_set_state(State.WINDUP)
		State.WINDUP:
			velocity.x = 0.0
			if pl:
				dir = 1 if dx > 0.0 else -1
			if state_t >= WINDUP_TIME:
				_set_state(State.LUNGE)
		State.LUNGE:
			velocity.x = 0.0 if blocked_ahead() else dir * LUNGE_SPEED
			if state_t >= LUNGE_TIME:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if state_t >= RECOVER_TIME:
				_set_state(State.CHASE)


func _build_visual() -> void:
	for lx in [-13.0, -5.0, 4.0, 12.0]:
		var leg := Node2D.new()
		leg.position = Vector2(lx, -8)
		_visual.add_child(leg)
		Draw.poly(leg, [Vector2(-2, 0), Vector2(2, 0), Vector2(1.5, 9), Vector2(-1.5, 9)], Color("3a2a22"), Color("1a120e"), Color(0, 0, 0, 0.9), 1.2)
		_legs.append(leg)
	_shell = Draw.poly(_visual, Draw.dome_pts(22, 19), Color("7a4a68"), Color("3a1c30"), Color(0.05, 0.02, 0.05, 0.95), 2.0, Vector2(0, -6))
	Draw.poly(_visual, Draw.dome_pts(14, 11), Color("a86a90").lightened(0.1), Color("6b3d56"), Color(0, 0, 0, 0), 0.0, Vector2(-2, -7))
	for sx in [-14.0, -3.0, 9.0]:
		Draw.poly(_visual, [Vector2(sx - 4, -19), Vector2(sx, -28), Vector2(sx + 4, -19)], Color("b8f5dc"), Color("5cc4a0"), Color(0.05, 0.2, 0.15, 0.9), 1.2)
		Draw.glow(_visual, 10.0, Color(0.5, 1.0, 0.8, 0.4), Vector2(sx, -23))
	_eyes = Node2D.new()
	_eyes.position = Vector2(15, -12)
	_visual.add_child(_eyes)
	for ex in [0.0, 6.0]:
		Draw.poly(_eyes, [Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)], Color("ffd890"), Color("ffa030"), Color(0, 0, 0, 0), 0.0, Vector2(ex, 0))
	Draw.glow(_eyes, 11.0, Color(1.0, 0.6, 0.2, 0.55), Vector2(3, 0))


func _animate(delta: float) -> void:
	var speed := clampf(absf(velocity.x) / CHASE_SPEED, 0, 1)
	var crouch := smoothstep(0, WINDUP_TIME, state_t) if state == State.WINDUP else 0.0
	var reach := 1.0 if state == State.LUNGE else 0.0
	var response := 1.0 - exp(-19.0 * delta)
	var shape := Vector2(1.0 - crouch * 0.10 + reach * 0.19, 1.0 - crouch * 0.32 - reach * 0.10)
	_visual.scale = Vector2(float(dir) * lerpf(absf(_visual.scale.x), shape.x, response), lerpf(_visual.scale.y, shape.y, response))
	_visual.position.x = lerpf(_visual.position.x, dir * (reach * 3.0 - crouch * 3.0), response)
	for i in _legs.size():
		var stride := sin(_time * 12.0 + i * 1.6) * 0.6 * speed
		turn_joint(_legs[i], stride + (i - 1.5) * crouch * 0.28, delta)
	_eyes.modulate = Color.WHITE.lerp(Color(2.0, 1.1, 0.65), crouch)
