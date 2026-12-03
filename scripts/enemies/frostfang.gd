class_name Frostfang
extends Enemy
## Locks its heading during the howl, leaving time to jump over its charge.

enum State { STALK, HOWL, CHARGE, REST }
const HOWL_TIME := 0.6
const CHARGE_SPEED := 540.0
var state := State.STALK
var _head: Node2D
var _legs: Array[Node2D] = []


func _init() -> void:
	kind = "frostfang"
	max_hp = 56
	contact_damage = 17
	shard_value = 9


func body_size() -> Vector2:
	return Vector2(48, 31)


func death_color() -> Color:
	return Color("bde3ec")


func _contact_active() -> bool:
	return state == State.CHARGE


func _change(next: State) -> void:
	state = next
	state_t = 0.0


func _on_recover_from_hurt() -> void:
	_change(State.REST)


func _think(delta: float) -> void:
	apply_gravity(delta)
	match state:
		State.STALK:
			var target := player()
			if target and absf(target.position.x - position.x) < 295.0 and absf(target.position.y - position.y) < 68.0 and is_on_floor():
				dir = 1 if target.position.x > position.x else -1
				velocity.x = 0.0
				Sfx.play("frostfang_howl")
				_change(State.HOWL)
			else:
				if blocked_ahead() or (position.x - spawn.x) * dir > patrol_distance:
					dir = -dir
				velocity.x = dir * 52.0
		State.HOWL:
			if state_t >= HOWL_TIME:
				Sfx.play("lunge")
				_change(State.CHARGE)
		State.CHARGE:
			if blocked_ahead() or state_t >= 0.46:
				velocity.x = 0.0
				_change(State.REST)
			else:
				velocity.x = dir * CHARGE_SPEED
		State.REST:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if state_t >= 0.85:
				_change(State.STALK)


func _build_visual() -> void:
	for x in [-18, -10, 10, 18]:
		var joint := Node2D.new()
		joint.position = Vector2(x, -17)
		_visual.add_child(joint)
		Draw.poly(joint, [Vector2(-4, 0), Vector2(4, 0), Vector2(0, 11), Vector2(5, 17), Vector2(-2, 17), Vector2(-6, 10)], Color("a7c8d2"), Color("334b65"))
		_legs.append(joint)
	Draw.poly(_visual, [Vector2(-19,-22),Vector2(-42,-37),Vector2(-35,-21),Vector2(-23,-13)], Color("e7f2e9"),Color("627d98"))
	Draw.poly(_visual, [Vector2(-24,-20),Vector2(-16,-31),Vector2(8,-29),Vector2(23,-40),Vector2(17,-16),Vector2(-9,-12)], Color("e4f2ec"),Color("647f98"))
	_head = Node2D.new()
	_head.position = Vector2(16,-30)
	_visual.add_child(_head)
	Draw.poly(_head, [Vector2(-5,-4),Vector2(-3,-17),Vector2(5,-9),Vector2(15,-6),Vector2(24,-5),Vector2(20,2),Vector2(6,5),Vector2(0,11)], Color("d4e7e5"), Color("648497"))
	Draw.poly(_head, [Vector2(9,-6),Vector2(15,-6),Vector2(11,-3)], Color("ffd68b"))
	Draw.poly(_head, [Vector2(14,2),Vector2(18,1),Vector2(15,8)], Color.WHITE)


func _animate(delta: float) -> void:
	var howl := smoothstep(0.0, 0.24, state_t) if state == State.HOWL else 0.0
	_visual.scale.x = dir
	turn_joint(_head, -0.92 * howl, delta)
	for i in _legs.size():
		var stride := sin(_time * (21.0 if state == State.CHARGE else 9.0) + i * 2.5)
		turn_joint(_legs[i], stride * minf(absf(velocity.x) / 135.0, 0.85), delta)
