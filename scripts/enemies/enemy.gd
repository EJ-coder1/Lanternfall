class_name Enemy
extends CharacterBody2D
## Base for every enemy: health, hurt/death, drops, quest hooks and shared helpers.
## Subclasses set their stats in _init() and override _think(), _build_visual() and _animate().

signal defeated(at: Vector2)

const GRAVITY := 1600.0

@export var enemy_id: String = ""
@export var patrol_distance: float = 110.0

var kind: String = "crawler"
var max_hp: int = 30
var hp: int = 30
var contact_damage: int = 10
var shard_value: int = 4
var flying: bool = false
var dead: bool = false
var dir: int = -1
var hurt_t: float = 0.0
var state_t: float = 0.0
var spawn: Vector2 = Vector2.ZERO

var _time: float = 0.0
var _visual: Node2D
var _body_area: Area2D
var _bar: Node2D
var _ray: RayCast2D
var _player: Player


func body_size() -> Vector2:
	return Vector2(38, 24)


func death_color() -> Color:
	return Color("c070ff")


func _ready() -> void:
	hp = max_hp
	spawn = global_position
	collision_layer = 0
	collision_mask = Layers.WORLD
	var size := body_size()
	var centre := Vector2(0, 0) if flying else Vector2(0, -size.y * 0.5)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	cs.shape = rs
	cs.position = centre
	add_child(cs)
	_body_area = Area2D.new()
	_body_area.collision_layer = Layers.ENEMY_BODY
	_body_area.collision_mask = 0
	_body_area.add_to_group("enemy_body")
	var acs := CollisionShape2D.new()
	var ars := RectangleShape2D.new()
	ars.size = size + Vector2(6, 6)
	acs.shape = ars
	acs.position = centre
	_body_area.add_child(acs)
	add_child(_body_area)
	_ray = RayCast2D.new()
	_ray.collision_mask = Layers.WORLD
	_ray.target_position = Vector2(0, 34)
	add_child(_ray)
	_visual = Node2D.new()
	add_child(_visual)
	_build_visual()
	_bar = Node2D.new()
	_bar.position = Vector2(0, centre.y - size.y * 0.5 - 16)
	_bar.z_index = 10
	_bar.visible = false
	_bar.draw.connect(_draw_bar)
	add_child(_bar)


func _draw_bar() -> void:
	var w := 44.0
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_bar.draw_rect(Rect2(-w * 0.5 - 1, -1, w + 2, 8), Color(0, 0, 0, 0.75))
	_bar.draw_rect(Rect2(-w * 0.5, 0, w * ratio, 6), Color("e8504a").lerp(Color("ff9a70"), 0.3))


# ------------------------------------------------------------------ hurt/die

func is_dangerous() -> bool:
	return not dead and hurt_t <= 0.0 and _contact_active()


func _contact_active() -> bool:
	return true


func _filter_damage(amount: int, _from_pos: Vector2, _kb: float, _source: String) -> int:
	return amount


func take_damage(amount: int, from_pos: Vector2, kb: float = 200.0, source: String = "sword") -> void:
	if dead:
		return
	var dmg := _filter_damage(amount, from_pos, kb, source)
	if dmg <= 0:
		return
	hp -= dmg
	_bar.visible = true
	_bar.queue_redraw()
	Fx.damage_number(get_parent(), global_position + Vector2(0, -body_size().y - 6), dmg, Color("ffe9a8"))
	_flash()
	if hp <= 0:
		die()
		return
	var push := signf(global_position.x - from_pos.x)
	if push == 0.0:
		push = 1.0
	_on_hurt(push, kb)


func _on_hurt(push: float, kb: float) -> void:
	velocity = Vector2(push * kb * 0.9, -kb * 0.45)
	if flying:
		velocity.y = -kb * 0.1
	hurt_t = 0.28


func _on_recover_from_hurt() -> void:
	state_t = 0.0


func _flash() -> void:
	_visual.modulate = Color(2.4, 2.4, 2.4)
	var tw := create_tween()
	tw.tween_property(_visual, "modulate", Color.WHITE, 0.2)


func die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2.ZERO
	_body_area.remove_from_group("enemy_body")
	_bar.visible = false
	Sfx.play("enemy_die", 0.05)
	Fx.burst(get_parent(), global_position + Vector2(0, 0 if flying else -body_size().y * 0.5), death_color(), 14, 230.0, 0.5, 4.0)
	if enemy_id != "" and not (enemy_id in GameState.defeated_ids):
		GameState.defeated_ids.append(enemy_id)
	GameState.enemy_killed.emit(kind)
	GameState.quest_event("kill", kind)
	defeated.emit(global_position)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_visual, "modulate:a", 0.0, 0.4)
	tw.tween_property(_visual, "scale", Vector2(1.3, 0.2), 0.4)
	tw.chain().tween_callback(queue_free)


# ------------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	if dead:
		return
	_time += delta
	state_t += delta
	if hurt_t > 0.0:
		hurt_t -= delta
		if not flying:
			velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		if flying:
			velocity.y = move_toward(velocity.y, 0.0, 600.0 * delta)
		if hurt_t <= 0.0:
			_on_recover_from_hurt()
	else:
		_think(delta)
	move_and_slide()
	_animate(delta)


func _think(_delta: float) -> void:
	pass


func _animate(_delta: float) -> void:
	_visual.scale.x = float(dir)


func _build_visual() -> void:
	pass


# ------------------------------------------------------------------ helpers

func player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null and not _player.is_dead:
		return _player
	return null


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)


func blocked_ahead() -> bool:
	_ray.position = Vector2(dir * 24, -6)
	_ray.force_raycast_update()
	return (is_on_floor() and not _ray.is_colliding()) or is_on_wall()


func shoot(offset: Vector2, vel: Vector2, dmg: int, col: Color, rad: float = 9.0, grav: float = 0.0) -> void:
	var p := Projectile.new().setup(vel, dmg, col, rad, grav)
	get_parent().add_child(p)
	p.global_position = global_position + offset
	Sfx.play("projectile", 0.05)


func melee_zone(offset: Vector2, size: Vector2, warn: float, active: float, dmg: int, col: Color = Color(1.0, 0.3, 0.2)) -> DamageZone:
	var z := DamageZone.new().setup(size, warn, active, dmg, col)
	get_parent().add_child(z)
	z.global_position = global_position + Vector2(offset.x * dir, offset.y)
	return z
