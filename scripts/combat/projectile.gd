class_name Projectile
extends Area2D
## A bolt fired by enemies and bosses. Hurts the player, bursts on the world.

var velocity: Vector2 = Vector2.ZERO
var damage: int = 10
var fall_accel: float = 0.0
var life: float = 3.0
var radius: float = 9.0
var color: Color = Color("ff8a4a")

var _age: float = 0.0
var _done: bool = false
var _visual: Node2D


func setup(vel: Vector2, dmg: int, col: Color, rad: float = 9.0, grav: float = 0.0, lifetime: float = 3.0) -> Projectile:
	velocity = vel
	damage = dmg
	color = col
	radius = rad
	fall_accel = grav
	life = lifetime
	return self


func _ready() -> void:
	add_to_group("hazard")
	collision_layer = 0
	collision_mask = Layers.PLAYER | Layers.WORLD
	z_index = 6
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)
	body_entered.connect(_on_body)
	_visual = Node2D.new()
	add_child(_visual)
	Draw.glow(_visual, radius * 3.0, Color(color.r, color.g, color.b, 0.55))
	Draw.poly(_visual, Draw.ellipse_pts(radius, radius, 14), color.lightened(0.5), color, color.darkened(0.5), 1.6)
	if GameState.quality == 0:
		_visual.add_child(Fx.make_light(color, radius * 14.0, 0.8))


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	velocity.y += fall_accel * delta
	global_position += velocity * delta
	_visual.rotation += delta * 8.0
	if _age >= life:
		_burst()


func _on_body(body: Node) -> void:
	if _done:
		return
	if body is Player:
		(body as Player).take_damage(damage, global_position - velocity.normalized() * 8.0)
	_burst()


func _burst() -> void:
	if _done:
		return
	_done = true
	Fx.burst(get_parent(), global_position, color, 8, 140.0, 0.35, 3.0)
	queue_free()
