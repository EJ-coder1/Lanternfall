class_name LanternPost
extends Area2D
## Checkpoint. First contact lights it, restores health and light, and saves the game.

@export var post_id: String = ""

var active: bool = false

var _flame: Node2D
var _glow: Polygon2D
var _light: PointLight2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(80, 140)
	cs.shape = rs
	cs.position = Vector2(0, -70)
	add_child(cs)
	body_entered.connect(_on_body_entered)
	_build_visual()
	if post_id in GameState.checkpoint_ids:
		_set_lit(true)


func _build_visual() -> void:
	Draw.poly(self, [Vector2(-16, 0), Vector2(16, 0), Vector2(10, -10), Vector2(-10, -10)], Color("5a5058"), Color("2a2428"), Color(0, 0, 0, 0.9), 1.6)
	Draw.poly(self, [Vector2(-4, -8), Vector2(4, -8), Vector2(3, -100), Vector2(-3, -100)], Color("6a5a4a"), Color("2e2218"), Color(0, 0, 0, 0.9), 1.6)
	Draw.poly(self, [Vector2(-16, -98), Vector2(16, -98), Vector2(13, -134), Vector2(-13, -134)], Color("3a3238"), Color("141014"), Color(0, 0, 0, 0.95), 2.0)
	_flame = Node2D.new()
	_flame.position = Vector2(0, -116)
	add_child(_flame)
	Draw.poly(_flame, [Vector2(-8, 14), Vector2(8, 14), Vector2(6, -2), Vector2(0, -16), Vector2(-6, -2)], Color("5a6064"), Color("3a4044"), Color(0, 0, 0, 0), 0.0)
	_glow = Draw.glow(self, 70.0, Color(1.0, 0.75, 0.3, 0.0), Vector2(0, -116))
	Draw.poly(self, [Vector2(-18, -136), Vector2(18, -136), Vector2(8, -146), Vector2(-8, -146)], Color("8a7a60"), Color("3a3020"), Color(0, 0, 0, 0.9), 1.6)
	_light = Fx.make_light(Color(1.0, 0.8, 0.5), 380.0, 0.0)
	_light.position = Vector2(0, -116)
	_light.add_to_group("dyn_light")
	add_child(_light)
	_light.enabled = GameState.quality == 0


func _set_lit(lit: bool) -> void:
	active = lit
	for c in _flame.get_children():
		c.queue_free()
	if lit:
		Draw.poly(_flame, [Vector2(-8, 14), Vector2(8, 14), Vector2(6, -2), Vector2(0, -18), Vector2(-6, -2)], Color("fff0b0"), Color("f09a30"), Color(0.3, 0.1, 0.0, 0.8), 1.2)
	else:
		Draw.poly(_flame, [Vector2(-8, 14), Vector2(8, 14), Vector2(6, -2), Vector2(0, -16), Vector2(-6, -2)], Color("5a6064"), Color("3a4044"), Color(0, 0, 0, 0), 0.0)
	_glow.color = Color(1.0, 0.75, 0.3, 0.85 if lit else 0.0)
	_light.energy = 1.0 if lit else 0.0


func _process(delta: float) -> void:
	if active:
		_t += delta
		_flame.scale = Vector2(1.0 + sin(_t * 9.0) * 0.07, 1.0 + sin(_t * 7.0 + 1.0) * 0.1)
		_light.energy = 1.0 + sin(_t * 6.0) * 0.06


func _on_body_entered(body: Node) -> void:
	if not (body is Player):
		return
	GameState.set_checkpoint(post_id, global_position + Vector2(0, -30))
	GameState.quest_event("post", post_id)
	if active:
		return
	_set_lit(true)
	GameState.set_health(GameState.max_health)
	GameState.set_mana(GameState.max_mana)
	var saved := SaveSystem.save_game()
	GameState.toast.emit("Lantern lit. Progress saved." if saved else "Lantern lit. (Save failed)")
	Sfx.play("checkpoint")
	Fx.ring(get_parent(), global_position + Vector2(0, -116), Color("ffd890"), 110.0, 0.5)
