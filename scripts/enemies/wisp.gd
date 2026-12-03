class_name Wisp
extends Enemy
## Cinder Wisp: a floating flame that keeps its distance and throws fireballs (with a glowing wind-up).

enum State { HOVER, AIM }

const AIM_TIME := 0.55
const FIRE_COOLDOWN := 2.4

var state: State = State.HOVER
var fire_cd: float = 1.4

var _core: Polygon2D
var _tail: Node2D


func _init() -> void:
	kind = "wisp"
	max_hp = 20
	contact_damage = 8
	shard_value = 5
	flying = true


func body_size() -> Vector2:
	return Vector2(30, 30)


func death_color() -> Color:
	return Color("ff9a50")


func _think(delta: float) -> void:
	var pl := player()
	var target := Vector2(spawn.x, spawn.y + sin(_time * 1.7) * 16.0)
	if pl:
		var dx := pl.global_position.x - global_position.x
		if absf(dx) < 580.0 and absf(pl.global_position.y - global_position.y) < 420.0:
			dir = 1 if dx > 0.0 else -1
			target.x = clampf(pl.global_position.x - dir * 270.0, spawn.x - 340.0, spawn.x + 340.0)
			target.y = clampf(pl.global_position.y - 90.0, spawn.y - 50.0, spawn.y + 60.0) + sin(_time * 1.7) * 14.0
			if state == State.HOVER:
				fire_cd -= delta
				if fire_cd <= 0.0:
					state = State.AIM
					state_t = 0.0
					Sfx.play("fire_whoosh", 0.05)
	if state == State.AIM:
		target = global_position
		if state_t >= AIM_TIME:
			if pl:
				var aim := ((pl.global_position + Vector2(0, -10)) - global_position).normalized()
				shoot(Vector2(dir * 14, 0), aim * 270.0, 12, Color("ff7a3a"), 9.0)
			state = State.HOVER
			fire_cd = FIRE_COOLDOWN
	var desired := (target - global_position) * 2.0
	if desired.length() > 150.0:
		desired = desired.normalized() * 150.0
	velocity = velocity.lerp(desired, 0.08)


func _build_visual() -> void:
	Draw.glow(_visual, 46.0, Color(1.0, 0.5, 0.2, 0.5))
	_tail = Node2D.new()
	_visual.add_child(_tail)
	Draw.poly(_tail, [Vector2(-8, -6), Vector2(-34, 0), Vector2(-8, 6)], Color("ffb060"), Color("e04a20"), Color(0.3, 0.05, 0.02, 0.8), 1.4)
	Draw.poly(_tail, [Vector2(-6, -10), Vector2(-24, -14), Vector2(-10, -2)], Color("ff9a50"), Color("d03a18"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_tail, [Vector2(-6, 10), Vector2(-24, 14), Vector2(-10, 2)], Color("ff9a50"), Color("d03a18"), Color(0, 0, 0, 0), 0.0)
	_core = Draw.poly(_visual, Draw.ellipse_pts(13, 13, 16), Color("ffe4a0"), Color("f08030"), Color(0.35, 0.08, 0.02, 0.95), 1.8)
	Draw.poly(_visual, Draw.ellipse_pts(6, 6, 12, Vector2(2, -2)), Color("fffbe8"), Color("ffe8a0"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(_visual, [Vector2(3, -4), Vector2(8, -4), Vector2(8, 0), Vector2(3, 0)], Color("401008"), Color("401008"), Color(0, 0, 0, 0), 0.0)
	_visual.add_child(Fx.make_light(Color(1.0, 0.6, 0.3), 190.0, 0.9))


func _animate(delta: float) -> void:
	var charge := smoothstep(0.0, AIM_TIME, state_t) if state == State.AIM else 0.0
	var shot := clampf(1.0 - (FIRE_COOLDOWN - fire_cd) / 0.18, 0.0, 1.0)
	var response := 1.0 - exp(-18.0 * delta)
	var width := lerpf(absf(_visual.scale.x), 1.0 - charge * 0.18 + shot * 0.22, response)
	_visual.scale = Vector2(dir * width, lerpf(_visual.scale.y, 1.0 + charge * 0.37 - shot * 0.15, response))
	_tail.scale.x = 1.0 + sin(_time * 9.0) * 0.08 + shot * 0.4
	turn_joint(_tail, sin(_time * 6.0) * 0.12 - charge * 0.4, delta)
	_core.modulate = Color.WHITE.lerp(Color(1.8, 1.35, 1.0), charge)
