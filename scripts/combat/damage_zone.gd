class_name DamageZone
extends Area2D
## A telegraphed hit area: shows a warning, then hurts the player once. Used for boss slams and melee swings.

var zone_size: Vector2 = Vector2(80, 120)
var warn: float = 0.6
var active: float = 0.25
var damage: int = 20
var color: Color = Color(1.0, 0.3, 0.2)

var _t: float = 0.0


func setup(size: Vector2, warn_time: float, active_time: float, dmg: int, col: Color) -> DamageZone:
	zone_size = size
	warn = warn_time
	active = active_time
	damage = dmg
	color = col
	return self


func _ready() -> void:
	add_to_group("hazard")
	collision_layer = 0
	collision_mask = Layers.PLAYER
	z_index = 4
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = zone_size
	cs.shape = rs
	add_child(cs)


func _physics_process(delta: float) -> void:
	_t += delta
	if is_active():
		for body in get_overlapping_bodies():
			if body is Player:
				(body as Player).take_damage(damage, global_position)  # the player's i-frames stop repeat hits
	if _t >= warn + active:
		queue_free()
	queue_redraw()


func is_active() -> bool:
	return _t >= warn and _t < warn + active


func _draw() -> void:
	var r := Rect2(-zone_size * 0.5, zone_size)
	if _t < warn:
		var k := _t / warn
		var a := 0.12 + 0.22 * absf(sin(_t * 18.0))
		draw_rect(r, Color(color.r, color.g, color.b, a))
		draw_rect(r, Color(color.r, color.g, color.b, 0.55 + 0.4 * k), false, 3.0)
		var h := r.size.y * k
		draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, h), Color(color.r, color.g, color.b, 0.35))
	else:
		var f := 1.0 - (_t - warn) / maxf(active, 0.001)
		draw_rect(r, Color(1.0, 0.95, 0.8, 0.8 * f))
		draw_rect(r.grow(4.0), Color(color.r, color.g, color.b, 0.5 * f), false, 5.0)
