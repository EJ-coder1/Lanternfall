class_name Guard
extends Enemy
## Ashplate Guard: blocks sword hits from the front. Hit it from behind, use Flare, or break it with a heavy weapon.
## Its overhead slam is telegraphed with a red warning zone.

enum State { PATROL, CHASE, WINDUP, RECOVER }

const PATROL_SPEED := 42.0
const CHASE_SPEED := 72.0
const WINDUP_TIME := 0.75
const RECOVER_TIME := 0.9
const BREAK_KNOCKBACK := 400.0

var state: State = State.PATROL

var _arm: Node2D
var _shield: Node2D


func _init() -> void:
	kind = "guard"
	max_hp = 70
	contact_damage = 10
	shard_value = 10


func body_size() -> Vector2:
	return Vector2(40, 62)


func death_color() -> Color:
	return Color("ff9a56")


func _contact_active() -> bool:
	return state != State.RECOVER


func _filter_damage(amount: int, from_pos: Vector2, kb: float, source: String) -> int:
	if source == "flare" or (source == "finisher" and stagger_left > 0.0):
		return amount
	var from_front := (from_pos.x - global_position.x) * float(dir) >= 0.0
	if from_front and state != State.RECOVER:
		if kb >= BREAK_KNOCKBACK:
			Fx.ring(get_parent(), global_position + Vector2(dir * 20, -30), Color("ffd890"), 70.0, 0.25)
			return amount
		Sfx.play("shield_block", 0.05)
		Fx.burst(get_parent(), global_position + Vector2(dir * 26, -34), Color("ffe9a8"), 6, 160.0, 0.2, 2.5)
		velocity.x = -dir * 40.0
		return 0
	return amount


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
			velocity.x = dir * PATROL_SPEED
			if blocked_ahead() or absf(global_position.x - spawn.x) > patrol_distance:
				if (global_position.x - spawn.x) * dir > 0.0 or blocked_ahead():
					dir = -dir
			if pl and absf(dx) < 320.0 and absf(dy) < 100.0:
				_set_state(State.CHASE)
		State.CHASE:
			if pl == null or absf(dx) > 480.0:
				_set_state(State.PATROL)
			else:
				dir = 1 if dx > 0.0 else -1
				velocity.x = 0.0 if blocked_ahead() else dir * CHASE_SPEED
				if absf(dx) < 100.0 and absf(dy) < 70.0:
					_set_state(State.WINDUP)
					melee_zone(Vector2(66, -34), Vector2(110, 72), WINDUP_TIME, 0.2, 22)
					Sfx.play("enemy_windup", 0.05)
		State.WINDUP:
			velocity.x = 0.0
			if state_t >= WINDUP_TIME + 0.2:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity.x = 0.0
			if state_t >= RECOVER_TIME:
				_set_state(State.CHASE)


func _build_visual() -> void:
	Draw.poly(_visual, [Vector2(-9, 0), Vector2(-2, 0), Vector2(-3, -20), Vector2(-10, -20)], Color("5a4a48"), Color("2a1e1c"))
	Draw.poly(_visual, [Vector2(2, 0), Vector2(9, 0), Vector2(10, -20), Vector2(3, -20)], Color("6a5654"), Color("2a1e1c"))
	Draw.poly(_visual, [Vector2(-14, -20), Vector2(14, -20), Vector2(16, -44), Vector2(-16, -44)], Color("8a7872"), Color("3e302c"), Color(0.05, 0.02, 0.02, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-14, -34), Vector2(14, -34), Vector2(14, -30), Vector2(-14, -30)], Color("ff9a56"), Color("a84a20"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, [Vector2(-18, -42), Vector2(-4, -46), Vector2(-4, -36), Vector2(-16, -34)], Color("a89088"), Color("4a3834"))
	Draw.poly(_visual, [Vector2(-10, -64), Vector2(10, -64), Vector2(12, -46), Vector2(-12, -46)], Color("9a867e"), Color("46363a"), Color(0.05, 0.02, 0.02, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-3, -70), Vector2(3, -70), Vector2(2, -62), Vector2(-2, -62)], Color("c0402a"), Color("7a1c10"))
	Draw.poly(_visual, [Vector2(2, -58), Vector2(10, -58), Vector2(10, -54), Vector2(2, -54)], Color("ffb060"), Color("ff7a30"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_visual, 12.0, Color(1.0, 0.55, 0.2, 0.55), Vector2(7, -56))
	_shield = Node2D.new()
	_shield.position = Vector2(16, -32)
	_visual.add_child(_shield)
	Draw.poly(_shield, [Vector2(-4, -22), Vector2(10, -18), Vector2(10, 14), Vector2(-4, 22)], Color("9a8a86"), Color("4a3a38"), Color(0.05, 0.02, 0.02, 0.95), 2.2)
	Draw.poly(_shield, [Vector2(0, -12), Vector2(6, -10), Vector2(6, 8), Vector2(0, 12)], Color("ffb060"), Color("c0602a"), Color(0, 0, 0, 0), 0.0)
	_arm = Node2D.new()
	_arm.position = Vector2(-10, -40)
	_visual.add_child(_arm)
	Draw.poly(_arm, [Vector2(-3, 0), Vector2(3, 0), Vector2(3, 22), Vector2(-3, 22)], Color("7a6862"), Color("3a2c28"))
	Draw.poly(_arm, [Vector2(-4, 20), Vector2(4, 20), Vector2(5, 52), Vector2(-5, 52)], Color("5a4a48"), Color("2a1e1c"))
	Draw.poly(_arm, [Vector2(-10, 48), Vector2(10, 48), Vector2(10, 62), Vector2(-10, 62)], Color("8a7872"), Color("3e302c"), Color(0.05, 0.02, 0.02, 0.95), 1.8)


func _animate(delta: float) -> void:
	_visual.scale.x = float(dir)
	var arm := -0.67 + sin(_time * 4.0) * 0.08
	var shield := 0.0
	if state == State.WINDUP:
		arm = strike_pose(state_t, WINDUP_TIME, -0.67, -2.9, -1.52, -0.95)
		shield = -0.3
	elif state == State.RECOVER:
		arm = -0.95
		shield = 0.65
	turn_joint(_arm, arm, delta)
	turn_joint(_shield, shield, delta)
	_shield.position.y = lerpf(_shield.position.y, -22.0 if state == State.RECOVER else -32.0, 1.0 - exp(-13.0 * delta))
