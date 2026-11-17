class_name ExitPortal
extends Area2D
## End of a region. Dormant until the boss is beaten (or always active in boss-free regions).

var portal_active: bool = false

var _ring: Node2D
var _core: Polygon2D
var _glow: Polygon2D
var _t: float = 0.0
var _fired: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(70, 130)
	cs.shape = rs
	cs.position = Vector2(0, -70)
	add_child(cs)
	body_entered.connect(_on_body)
	Draw.poly(self, [Vector2(-34, 0), Vector2(34, 0), Vector2(28, -12), Vector2(-28, -12)], Color("6a6470"), Color("2a2630"), Color(0, 0, 0, 0.95), 1.8)
	_glow = Draw.glow(self, 110.0, Color(0.9, 0.8, 1.0, 0.0), Vector2(0, -78))
	_ring = Node2D.new()
	_ring.position = Vector2(0, -78)
	add_child(_ring)
	Draw.poly(_ring, Draw.ellipse_pts(38, 62, 28), Color("7a7488"), Color("3a3446"), Color(0, 0, 0, 0.95), 2.4)
	_core = Draw.poly(_ring, Draw.ellipse_pts(28, 52, 28), Color(0.05, 0.04, 0.1), Color(0.1, 0.08, 0.2), Color(0, 0, 0, 0), 0.0)
	set_active(portal_active)


func set_active(on: bool) -> void:
	portal_active = on
	if on:
		_core.color = Color.WHITE
		_core.vertex_colors = PackedColorArray()
		_core.polygon = PackedVector2Array(Draw.ellipse_pts(28, 52, 28))
		var cols := PackedColorArray()
		for v: Vector2 in _core.polygon:
			cols.append(Color("fff3c9").lerp(Color("c090ff"), (v.y + 52.0) / 104.0))
		_core.vertex_colors = cols
		_glow.color = Color(0.9, 0.8, 1.0, 0.8)
	else:
		_glow.color = Color(0.9, 0.8, 1.0, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if portal_active:
		_ring.scale = Vector2.ONE * (1.0 + sin(_t * 3.0) * 0.03)
		_core.rotation = sin(_t * 1.5) * 0.04


func _on_body(body: Node) -> void:
	if _fired or not portal_active or not (body is Player):
		return
	_fired = true
	var level := get_parent() as Level
	if level:
		level.complete_level.call_deferred()
