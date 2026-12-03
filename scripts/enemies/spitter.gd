class_name Spitter
extends Enemy
## Crystal Spitter: a rooted crystal that charges up, then fires a fan of shards.

const AIM_TIME := 0.55
const FIRE_COOLDOWN := 2.6

var charging: bool = false
var fire_cd: float = 1.2

var _core: Node2D


func _init() -> void:
	kind = "spitter"
	max_hp = 40
	contact_damage = 8
	shard_value = 6


func body_size() -> Vector2:
	return Vector2(40, 52)


func death_color() -> Color:
	return Color("8ad8ff")


func _think(delta: float) -> void:
	apply_gravity(delta)
	velocity.x = 0.0
	var pl := player()
	if pl:
		var dx := pl.global_position.x - global_position.x
		dir = 1 if dx > 0.0 else -1
		if not charging and absf(dx) < 580.0 and absf(pl.global_position.y - global_position.y) < 280.0:
			fire_cd -= delta
			if fire_cd <= 0.0:
				charging = true
				state_t = 0.0
				Sfx.play("enemy_windup", 0.1)
	if charging and state_t >= AIM_TIME:
		charging = false
		fire_cd = FIRE_COOLDOWN
		if pl:
			var base := ((pl.global_position + Vector2(0, -12)) - (global_position + Vector2(0, -34))).angle()
			for off in [-0.22, 0.0, 0.22]:
				shoot(Vector2(dir * 10, -34), Vector2.from_angle(base + off) * 310.0, 10, Color("7ad8ff"), 7.0)


func _build_visual() -> void:
	Draw.glow(_visual, 54.0, Color(0.4, 0.8, 1.0, 0.35), Vector2(0, -26))
	Draw.poly(_visual, [Vector2(-22, 0), Vector2(-14, -22), Vector2(-4, -6), Vector2(-6, 0)], Color("6a78e0"), Color("2a2c80"), Color(0.03, 0.04, 0.2, 0.95), 1.6)
	Draw.poly(_visual, [Vector2(22, 0), Vector2(14, -20), Vector2(5, -6), Vector2(8, 0)], Color("6a78e0"), Color("2a2c80"), Color(0.03, 0.04, 0.2, 0.95), 1.6)
	Draw.poly(_visual, [Vector2(-10, 0), Vector2(-7, -34), Vector2(0, -52), Vector2(7, -34), Vector2(10, 0)], Color("a8d8ff"), Color("4a68d8"), Color(0.03, 0.05, 0.25, 0.95), 2.0)
	Draw.poly(_visual, [Vector2(-3, -6), Vector2(0, -44), Vector2(3, -6)], Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 0.0)
	_core = Node2D.new()
	_core.position = Vector2(0, -26)
	_visual.add_child(_core)
	Draw.glow(_core, 16.0, Color(0.6, 0.95, 1.0, 0.8))
	Draw.poly(_core, Draw.ellipse_pts(5, 7, 10), Color("ffffff"), Color("8ad8ff"), Color(0, 0, 0, 0), 0.0)
	_core.add_child(Fx.make_light(Color(0.5, 0.85, 1.0), 200.0, 0.8))


func _animate(delta: float) -> void:
	var charge := smoothstep(0.0, AIM_TIME, state_t) if charging else 0.0
	var released := clampf(1.0 - (FIRE_COOLDOWN - fire_cd) / 0.18, 0.0, 1.0)
	var response := 1.0 - exp(-19.0 * delta)
	_core.scale = _core.scale.lerp(Vector2.ONE * (1.0 + charge * 1.55), response)
	_core.position.y = lerpf(_core.position.y, -26.0 - charge * 8.0, response)
	_visual.rotation = lerpf(_visual.rotation, dir * (charge * 0.10 - released * 0.15), response)
