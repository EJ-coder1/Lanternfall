class_name LumenPlatform
extends StaticBody2D
## A platform of hardened light. Faintly outlined while dark, solid only while lit by a Flare.

const DARK_ALPHA := 0.16

@export var size: Vector2 = Vector2(100, 20)

var revealed: bool = false

var _timer: float = 0.0
var _shape: CollisionShape2D
var _fill: Node2D
var _glow: Polygon2D


func _ready() -> void:
	add_to_group("lumen")
	collision_layer = Layers.LUMEN
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	_shape.shape = rs
	_shape.position = size * 0.5
	_shape.disabled = true
	add_child(_shape)

	_fill = Node2D.new()
	add_child(_fill)
	Draw.poly(_fill, [Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x - 6, size.y), Vector2(6, size.y)], Color("b8f0ff"), Color("4aa8e0"), Color(0.8, 0.97, 1.0, 0.95), 2.0)
	Draw.poly(_fill, [Vector2(4, 2), Vector2(size.x - 4, 2), Vector2(size.x - 4, 6), Vector2(4, 6)], Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.3), Color(0, 0, 0, 0), 0.0)
	_glow = Draw.glow(_fill, size.x * 0.8, Color(0.5, 0.9, 1.0, 0.45), Vector2(size.x * 0.5, size.y * 0.5))
	_fill.modulate.a = DARK_ALPHA


func reveal(seconds: float) -> void:
	_timer = maxf(_timer, seconds)
	if revealed:
		return
	revealed = true
	_shape.set_deferred("disabled", false)
	Sfx.play("reveal")
	var tw := create_tween()
	tw.tween_property(_fill, "modulate:a", 1.0, 0.2)


func _process(delta: float) -> void:
	if not revealed:
		return
	_timer -= delta
	if _timer <= 0.0:
		revealed = false
		_shape.set_deferred("disabled", true)
		_fill.modulate.a = DARK_ALPHA
	elif _timer < 1.2:
		# warn the player before the platform fades
		_fill.modulate.a = 1.0 if int(_timer * 10.0) % 2 == 0 else 0.45


func distance_to_point(point: Vector2) -> float:
	var rect := Rect2(global_position, size)
	var cx := clampf(point.x, rect.position.x, rect.end.x)
	var cy := clampf(point.y, rect.position.y, rect.end.y)
	return Vector2(cx, cy).distance_to(point)
