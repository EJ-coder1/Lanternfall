class_name Spikes
extends Area2D
## A row of floor spikes. Hurts on contact; jump over them.

var zone_size: Vector2 = Vector2(100, 22)
var damage: int = 15


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(zone_size.x - 6.0, zone_size.y - 8.0)
	cs.shape = rs
	cs.position = Vector2(zone_size.x * 0.5, zone_size.y * 0.5 + 2.0)
	add_child(cs)
	var n := int(zone_size.x / 18.0)
	var w := zone_size.x / float(n)
	for i in n:
		var x := float(i) * w
		Draw.poly(self, [Vector2(x + 1, zone_size.y), Vector2(x + w * 0.5, 0), Vector2(x + w - 1, zone_size.y)], Color("c8ccd6"), Color("5a5e6e"), Color(0.04, 0.04, 0.08, 0.95), 1.6)
	Draw.poly(self, [Vector2(0, zone_size.y - 3), Vector2(zone_size.x, zone_size.y - 3), Vector2(zone_size.x, zone_size.y + 2), Vector2(0, zone_size.y + 2)], Color("3a3e4c"), Color("1e202a"), Color(0, 0, 0, 0), 0.0)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player:
			(body as Player).take_damage(damage, global_position + zone_size * 0.5)
