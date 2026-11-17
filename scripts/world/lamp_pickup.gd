class_name LampPickup
extends Area2D
## A quest item lying in the world (such as Tam's lost lamps). Tracked by id.

@export var lamp_id: String = ""
@export var item_key: String = "miner_lamp"

var _visual: Node2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	cs.shape = circle
	add_child(cs)
	body_entered.connect(_on_body)
	_visual = Node2D.new()
	add_child(_visual)
	Draw.glow(_visual, 44.0, Color(0.6, 0.9, 1.0, 0.6))
	Draw.poly(_visual, [Vector2(-7, 8), Vector2(7, 8), Vector2(9, -4), Vector2(-9, -4)], Color("e0b040"), Color("8a6a18"), Color(0.15, 0.1, 0.02, 0.95), 1.6)
	Draw.poly(_visual, [Vector2(-5, -4), Vector2(5, -4), Vector2(4, -12), Vector2(-4, -12)], Color("d0f4ff"), Color("7ac8f0"), Color(0.05, 0.15, 0.25, 0.9), 1.4)
	Draw.poly(_visual, [Vector2(-4, -14), Vector2(4, -14), Vector2(0, -20)], Color("e0b040"), Color("8a6a18"), Color(0.15, 0.1, 0.02, 0.95), 1.2)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta * 2.6
	_visual.position.y = sin(_t) * 4.0


func _on_body(body: Node) -> void:
	if not (body is Player):
		return
	if lamp_id != "" and lamp_id in GameState.collected_ids:
		queue_free()
		return
	if lamp_id != "":
		GameState.collected_ids.append(lamp_id)
	GameState.quest_event("collect", item_key)
	GameState.toast.emit("Found a miner's lamp")
	Sfx.play("pickup")
	Fx.burst(get_parent(), global_position, Color("9ae8ff"), 10, 150.0, 0.5, 3.0, 0.0)
	queue_free()
