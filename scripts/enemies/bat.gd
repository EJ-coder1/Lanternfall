class_name Bat
extends Enemy
## Glimmer Bat: hangs still, shivers, then dives at where you were standing and flies back up.

enum State { HANG, WINDUP, DIVE, RETREAT }

const WINDUP_TIME := 0.45
const DIVE_SPEED := 430.0
const DIVE_TIME := 0.6
const RETREAT_SPEED := 240.0

var state: State = State.HANG
var cooldown: float = 0.6

var _wing_l: Node2D
var _wing_r: Node2D


func _init() -> void:
	kind = "bat"
	max_hp = 14
	contact_damage = 12
	shard_value = 3
	flying = true


func body_size() -> Vector2:
	return Vector2(28, 22)


func death_color() -> Color:
	return Color("8ad0ff")


func _contact_active() -> bool:
	return state == State.DIVE


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0
	if s == State.WINDUP:
		Sfx.play("enemy_windup", 0.1)


func _on_recover_from_hurt() -> void:
	_set_state(State.RETREAT)


func _think(delta: float) -> void:
	var pl := player()
	match state:
		State.HANG:
			velocity = velocity.lerp(Vector2.ZERO, 0.2)
			cooldown -= delta
			if pl and cooldown <= 0.0 and absf(pl.global_position.x - global_position.x) < 380.0 \
					and pl.global_position.y > global_position.y - 30.0 and global_position.distance_to(pl.global_position) < 560.0:
				_set_state(State.WINDUP)
		State.WINDUP:
			velocity = Vector2.ZERO
			if pl:
				dir = 1 if pl.global_position.x > global_position.x else -1
			if state_t >= WINDUP_TIME:
				var target := (pl.global_position if pl else global_position + Vector2(0, 200))
				velocity = (target - global_position).normalized() * DIVE_SPEED
				_set_state(State.DIVE)
				Sfx.play("lunge", 0.1)
		State.DIVE:
			if state_t >= DIVE_TIME or is_on_floor() or is_on_wall():
				_set_state(State.RETREAT)
		State.RETREAT:
			var to_home := spawn - global_position
			if to_home.length() < 14.0:
				global_position = spawn
				velocity = Vector2.ZERO
				cooldown = 1.4
				_set_state(State.HANG)
			else:
				velocity = to_home.normalized() * RETREAT_SPEED


func _build_visual() -> void:
	_wing_l = Node2D.new()
	_wing_r = Node2D.new()
	_visual.add_child(_wing_l)
	_visual.add_child(_wing_r)
	var wing := [Vector2(0, 0), Vector2(-24, -14), Vector2(-34, -2), Vector2(-26, 8), Vector2(-14, 4)]
	Draw.poly(_wing_l, wing, Color(0.55, 0.8, 1.0, 0.85), Color(0.25, 0.4, 0.8, 0.8), Color(0.05, 0.1, 0.3, 0.9), 1.5)
	var wing_r: Array = []
	for v: Vector2 in wing:
		wing_r.append(Vector2(-v.x, v.y))
	Draw.poly(_wing_r, wing_r, Color(0.55, 0.8, 1.0, 0.85), Color(0.25, 0.4, 0.8, 0.8), Color(0.05, 0.1, 0.3, 0.9), 1.5)
	Draw.poly(_visual, Draw.ellipse_pts(10, 12, 14), Color("4a5a9a"), Color("1e2850"), Color(0.02, 0.03, 0.1, 0.95), 1.8)
	Draw.poly(_visual, [Vector2(-8, -9), Vector2(-5, -20), Vector2(-1, -10)], Color("4a5a9a"), Color("1e2850"), Color(0.02, 0.03, 0.1, 0.9), 1.2)
	Draw.poly(_visual, [Vector2(8, -9), Vector2(5, -20), Vector2(1, -10)], Color("4a5a9a"), Color("1e2850"), Color(0.02, 0.03, 0.1, 0.9), 1.2)
	Draw.glow(_visual, 10.0, Color(0.5, 0.9, 1.0, 0.6), Vector2(-4, -3))
	Draw.glow(_visual, 10.0, Color(0.5, 0.9, 1.0, 0.6), Vector2(4, -3))
	Draw.poly(_visual, Draw.ellipse_pts(2, 2, 8, Vector2(-4, -3)), Color("e8fbff"), Color("8ad0ff"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, Draw.ellipse_pts(2, 2, 8, Vector2(4, -3)), Color("e8fbff"), Color("8ad0ff"), Color(0, 0, 0, 0), 0.0)
	var perch := Node2D.new()
	perch.position = spawn + Vector2(0, -34)
	perch.z_index = -1
	Draw.poly(perch, [Vector2(-18, -80), Vector2(18, -80), Vector2(6, 0), Vector2(-6, 0)], Color("3a4a8a"), Color("1a2250"), Color(0.02, 0.03, 0.1, 0.9), 1.5)
	get_parent().add_child.call_deferred(perch)


func _animate(delta: float) -> void:
	_visual.scale.x = float(dir)
	var flap := 0.0
	match state:
		State.HANG:
			flap = 1.25 + sin(_time * 3.0) * 0.05
		State.WINDUP:
			flap = 1.25 - 1.0 * (state_t / WINDUP_TIME) + sin(_time * 50.0) * 0.08
		State.DIVE:
			flap = -0.2
		State.RETREAT:
			flap = sin(_time * 22.0) * 0.8
	turn_joint(_wing_l, -flap, delta)
	turn_joint(_wing_r, flap, delta)
	var pitch := clampf(velocity.y / DIVE_SPEED, -0.8, 0.8) * float(dir)
	_visual.rotation = lerpf(_visual.rotation, pitch, 1.0 - exp(-12.0 * delta))
