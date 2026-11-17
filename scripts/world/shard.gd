class_name Shard
extends Area2D
## Glimmer Shard: collectible currency. Tracked by id so a collected shard never comes back.

@export var shard_id: String = ""
@export var amount: int = 1

var _visual: Node2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	cs.shape = circle
	add_child(cs)
	body_entered.connect(_on_body_entered)
	_t = randf() * TAU
	_visual = Node2D.new()
	add_child(_visual)
	var s := 1.0 + 0.12 * float(mini(amount, 6))
	Draw.glow(_visual, 22.0 * s, Color(1.0, 0.75, 0.3, 0.45))
	Draw.poly(_visual, [Vector2(0, -11 * s), Vector2(8 * s, 0), Vector2(0, 11 * s), Vector2(-8 * s, 0)], Color("ffe9a0"), Color("e8a030"), Color(0.3, 0.15, 0.02, 0.95), 1.6)
	Draw.poly(_visual, [Vector2(0, -8 * s), Vector2(3.5 * s, -1), Vector2(0, 3 * s), Vector2(-3.5 * s, -1)], Color(1, 1, 1, 0.85), Color(1, 0.95, 0.8, 0.4), Color(0, 0, 0, 0), 0.0)


func _process(delta: float) -> void:
	_t += delta * 3.0
	_visual.position.y = sin(_t) * 3.0
	_visual.scale.x = 0.75 + 0.25 * absf(cos(_t * 0.7))


func _on_body_entered(body: Node) -> void:
	if not (body is Player):
		return
	if GameState.collect_shard(shard_id, amount):
		Sfx.play("pickup", 0.06)
		Fx.burst(get_parent(), global_position, Color("ffe9a0"), 5, 110.0, 0.3, 2.5, 0.0)
	queue_free()
