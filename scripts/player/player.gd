class_name Player
extends CharacterBody2D
## The Wickbearer: movement, five weapon types, combo, dash, Flare magic, gear visuals, damage and respawn.

signal died
signal respawned

const FlareScene := preload("res://scenes/player/flare.tscn")

# --- Movement tuning
const RUN_SPEED := 270.0
const ACCEL := 2000.0
const DECEL := 2600.0
const AIR_ACCEL := 1500.0
const GRAVITY := 1600.0
const FALL_GRAVITY_MULT := 1.25
const MAX_FALL_SPEED := 950.0
const JUMP_VELOCITY := -560.0
const JUMP_CUT_MULT := 0.45
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.12
const DASH_SPEED := 640.0
const DASH_TIME := 0.18
const DASH_IFRAMES := 0.30
const DASH_COOLDOWN := 0.65

# --- Combat tuning
const ATTACK_COOLDOWN := 0.08
const COMBO_WINDOW := 0.40
const FLARE_COST := 25.0
const FLARE_COOLDOWN := 0.35
const MANA_REGEN := 9.0
const INVULN_TIME := 1.1
const HURT_STUN := 0.25

var facing: int = 1
var is_dead: bool = false
var camera: Camera2D
var kill_y: float = 1400.0

var _w: Dictionary = {}
var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _attack_t: float = -1.0
var _finisher_target: Enemy
var _impact_frames := 0
var _contact_this_tick := false
var _attack_dur: float = 0.3
var _attack_cd: float = 0.0
var _combo: int = 0
var _combo_t: float = 0.0
var spell_cooldowns: Dictionary = {}
var ward_left := 0.0
var _flare_cd: float = 0.0
var _invuln: float = 0.0
var _iframes: float = 0.0
var _stun: float = 0.0
var _dash_t: float = 0.0
var _dash_cd: float = 0.0
var _was_on_floor: bool = false
var _prev_vy: float = 0.0
var _hit_this_swing: Array = []
var _time: float = 0.0
var _sx: float = 1.0
var _sy: float = 1.0
var _shake: float = 0.0
var _cam_off: Vector2 = Vector2(0, -70)
var _hitbox: Area2D
var _hitbox_shape: CollisionShape2D
var _hurtbox: Area2D
var rig: WickbearerRig
var _death_tween: Tween


func _ready() -> void:
	add_to_group("player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.LUMEN
	floor_snap_length = 8.0
	z_index = 5
	var body_shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 11.0
	capsule.height = 46.0
	body_shape.shape = capsule
	add_child(body_shape)

	_hitbox = Area2D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = Layers.ENEMY_BODY
	_hitbox_shape = CollisionShape2D.new()
	_hitbox_shape.shape = RectangleShape2D.new()
	_hitbox.add_child(_hitbox_shape)
	add_child(_hitbox)
	_hurtbox = Area2D.new()
	_hurtbox.collision_layer = 0
	_hurtbox.collision_mask = Layers.ENEMY_BODY
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(20, 40)
	hs.shape = hr
	_hurtbox.add_child(hs)
	add_child(_hurtbox)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.offset = _cam_off
	camera.zoom = Vector2(1.3, 1.3)
	add_child(camera)

	rig = WickbearerRig.new()
	add_child(rig)
	refresh_gear()
	GameState.equipment_changed.connect(refresh_gear)


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func set_quality(q: int) -> void:
	if rig:
		rig.lantern.enabled = (q == 0)


# ------------------------------------------------------------------- gear

func refresh_gear() -> void:
	_w = GameState.weapon_stats()
	var size: Vector2 = _w["size"]
	(_hitbox_shape.shape as RectangleShape2D).size = size
	_hitbox.position = Vector2(float(_w["off"]) * facing, -4.0)
	rig.dress(String(GameState.equipped["armor"]), GameState.armor_look(), _w)


# ------------------------------------------------------------------ physics

func _physics_process(delta: float) -> void:
	if is_dead:
		rig.slump(delta)
		return
	_contact_this_tick = false
	_time += delta
	_tick_timers(delta)

	var on_floor := is_on_floor()
	var dir: float = Input.get_axis("move_left", "move_right")
	if _stun > 0.0:
		dir = 0.0

	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0 and _stun <= 0.0 and _dash_t <= 0.0:
		_start_dash(dir)

	if _dash_t > 0.0:
		velocity.x = facing * DASH_SPEED
		velocity.y = 0.0
	else:
		_run(dir, on_floor, delta)

	# Coyote time + jump buffering
	if on_floor:
		_coyote = COYOTE_TIME
	else:
		_coyote -= delta
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER_TIME
	else:
		_jump_buffer -= delta
	if _jump_buffer > 0.0 and _coyote > 0.0 and _stun <= 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote = 0.0
		_jump_buffer = 0.0
		_dash_t = 0.0
		_sx = 0.8
		_sy = 1.25
		Sfx.play("jump", 0.05)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT_MULT

	if Input.is_action_just_pressed("attack") and _attack_t < 0.0 and _attack_cd <= 0.0 and _stun <= 0.0:
		_start_attack()
	if Input.is_action_just_pressed("magic") and _flare_cd <= 0.0 and _stun <= 0.0:
		_cast_flare()
	if Input.is_action_just_pressed("cast_spell"):
		cast_spell()
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	_update_attack(delta)
	_scan_interactables()

	if GameState.mana < GameState.max_mana:
		GameState.set_mana(GameState.mana + MANA_REGEN * GameState.charm_effect("light_regen") * delta)

	_prev_vy = velocity.y
	move_and_slide()

	on_floor = is_on_floor()
	if on_floor and not _was_on_floor and _prev_vy > 220.0:
		_sx = 1.25
		_sy = 0.72
		Sfx.play("land", 0.05)
		Fx.burst(get_parent(), global_position + Vector2(0, 22), Color(0.8, 0.86, 0.82, 0.7), 6, 90.0, 0.3, 2.5, 60.0)
	_was_on_floor = on_floor

	_check_contact_damage()
	if global_position.y > kill_y:
		_fall_death()
	_animate(delta)


func _run(dir: float, on_floor: bool, delta: float) -> void:
	var speed := RUN_SPEED
	if _attack_t >= 0.0 and on_floor:
		speed *= float(_w["move"])
	var target := dir * speed
	var rate := ACCEL if on_floor else AIR_ACCEL
	if absf(dir) < 0.01:
		rate = DECEL if on_floor else AIR_ACCEL * 0.6
	if _stun <= 0.0:
		velocity.x = move_toward(velocity.x, target, rate * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if absf(dir) > 0.1 and _attack_t < 0.0 and _stun <= 0.0:
		facing = 1 if dir > 0.0 else -1
		_hitbox.position.x = float(_w["off"]) * facing
	if not on_floor:
		var g := GRAVITY
		if velocity.y > 0.0:
			g *= FALL_GRAVITY_MULT
		velocity.y = minf(velocity.y + g * delta, MAX_FALL_SPEED)


func _tick_timers(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	for id in spell_cooldowns:
		spell_cooldowns[id] = maxf(0.0, spell_cooldowns[id] - delta)
	if ward_left > 0.0:
		ward_left = maxf(0.0, ward_left - delta)
		queue_redraw()
	_invuln = maxf(0.0, _invuln - delta)
	_iframes = maxf(0.0, _iframes - delta)
	_stun = maxf(0.0, _stun - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_combo_t = maxf(0.0, _combo_t - delta)
	if _dash_t > 0.0:
		_dash_t = maxf(0.0, _dash_t - delta)
		if _dash_t == 0.0:
			velocity.x = clampf(velocity.x, -RUN_SPEED, RUN_SPEED)


# ------------------------------------------------------------------- dash

func _start_dash(dir: float) -> void:
	if absf(dir) > 0.1:
		facing = 1 if dir > 0.0 else -1
	_dash_t = DASH_TIME
	_dash_cd = DASH_COOLDOWN
	_iframes = DASH_IFRAMES
	_attack_t = -1.0
	Sfx.play("dash", 0.04)
	Fx.burst(get_parent(), global_position + Vector2(-facing * 14, 10), Color(0.85, 0.95, 1.0, 0.8), 8, 120.0, 0.3, 3.0, 0.0)


# ------------------------------------------------------------------- combat

func _start_attack() -> void:
	_combo = (_combo + 1) if (_combo_t > 0.0 and _combo < 2) else 0
	_attack_dur = float(_w["dur"]) * (1.15 if _combo == 2 else 1.0)
	_attack_t = 0.0
	_hit_this_swing.clear()
	_hitbox.position.x = float(_w["off"]) * facing
	Sfx.play("slash", 0.08)
	_finisher_target = null
	var nearest := INF
	for area in _hitbox.get_overlapping_areas():
		var foe := area.get_parent() as Enemy
		if foe and not foe.dead and foe.stagger_left > 0.0 and area.is_in_group("enemy_body"):
			var distance := global_position.distance_squared_to(area.global_position)
			if distance < nearest:
				nearest = distance
				_finisher_target = foe
	_impact_frames = 0
	rig.begin_swing()


func _update_attack(delta: float) -> void:
	if _attack_t < 0.0:
		return
	_attack_t += delta
	var k := _attack_dur / float(_w["dur"])
	if _attack_t >= float(_w["a0"]) * k and _attack_t <= float(_w["a1"]) * k:
		var dmg := int(round(float(_w["dmg"]) * (1.5 if _combo == 2 else 1.0)))
		var kb := float(_w["kb"]) * (1.4 if _combo == 2 else 1.0)
		for area in _hitbox.get_overlapping_areas():
			if area in _hit_this_swing or not area.is_in_group("enemy_body"):
				continue
			_hit_this_swing.append(area)
			var enemy := area.get_parent() as Enemy
			if enemy == null or enemy.dead:
				continue
			var finish := is_instance_valid(_finisher_target) and enemy == _finisher_target and enemy.stagger_left > 0
			var before := enemy.hp
			enemy.take_damage(enemy.hp if finish else dmg, global_position, kb, "finisher" if finish else "sword")
			if enemy.hp >= before:
				continue
			GameState.set_mana(GameState.mana + float(_w["gain"]))
			Sfx.play("hit", 0.06)
			var impact := (enemy._body_area.get_child(0) as CollisionShape2D).global_position
			Fx.burst(get_parent(), impact, Color("ffdb80") if finish else Color("fff1c0"), 5 if GameState.quality == 1 else 9)
			if finish:
				Fx.ring(get_parent(), impact, Color("ffdc83"), 45.0, 0.24)
			_contact_this_tick = true
			_impact_frames = 3 if finish else 1
			Fx.shake(get_tree(), 6.0 if finish else (4.0 if _combo == 2 else 2.0))
	if _attack_t >= _attack_dur:
		_attack_t = -1.0
		_attack_cd = ATTACK_COOLDOWN
		_combo_t = COMBO_WINDOW


func cast_spell() -> bool:
	var id := GameState.selected_spell
	var data: Dictionary = SpellBook.DATA[id]
	if is_dead or _stun > 0.0 or get_tree().paused or spell_cooldowns.get(id, 0.0) > 0.0:
		return false
	if GameState.mana < float(data.light):
		Sfx.play("deny")
		return false
	GameState.set_mana(GameState.mana - float(data.light))
	spell_cooldowns[id] = float(data.cooldown)
	ElementalCast.release(self, id, GameState.spell_rank(id))
	Sfx.play("flare")
	return true


func _draw() -> void:
	if ward_left > 0.0:
		var tint: Color = SpellBook.DATA.arcane.color
		draw_arc(Vector2.ZERO, 34.0, 0, TAU, 8, tint, 2.5, true)
		for i in 4:
			var angle := _time + PI * i / 2.0
			draw_arc(Vector2.ZERO, 38.0, angle, angle + 0.65, 8, tint, 3, true)


func _cast_flare() -> void:
	if GameState.mana < FLARE_COST:
		Sfx.play("deny")
		_flare_cd = 0.25
		return
	GameState.set_mana(GameState.mana - FLARE_COST)
	_flare_cd = FLARE_COOLDOWN
	var f: Flare = FlareScene.instantiate()
	f.direction = Vector2(facing, 0.0)
	f.global_position = global_position + Vector2(32.0 * facing, -8.0)
	get_parent().add_child(f)
	Sfx.play("flare")


func _check_contact_damage() -> void:
	if _invuln > 0.0 or _iframes > 0.0:
		return
	for area in _hurtbox.get_overlapping_areas():
		if not area.is_in_group("enemy_body"):
			continue
		var enemy := area.get_parent()
		if enemy.has_method("is_dangerous") and enemy.is_dangerous():
			take_damage(int(enemy.get("contact_damage")), area.global_position)
			return


func take_damage(amount: int, from_pos: Vector2) -> void:
	if is_dead or _invuln > 0.0 or _iframes > 0.0:
		return
	if ward_left > 0.0:
		ward_left = 0.0
		_invuln = INVULN_TIME
		queue_redraw()
		Fx.ring(get_parent(), global_position, SpellBook.DATA.arcane.color, 54.0)
		Sfx.play("shield_block")
		return
	var final := maxi(1, int(round(float(amount) * (1.0 - GameState.defense()))))
	GameState.set_health(GameState.health - final)
	_invuln = INVULN_TIME
	_stun = HURT_STUN
	_dash_t = 0.0
	var push := signf(global_position.x - from_pos.x)
	if push == 0.0:
		push = -float(facing)
	velocity = Vector2(push * 300.0, -320.0)
	_attack_t = -1.0
	_attack_cd = ATTACK_COOLDOWN
	_combo = 0
	Sfx.play("hurt")
	Fx.damage_number(get_parent(), global_position + Vector2(0, -20), final, Color("ff7a70"))
	Fx.burst(get_parent(), global_position, Color("ff6a5a"), 8, 170.0, 0.3, 3.0)
	Fx.shake(get_tree(), 7.0)
	if GameState.health <= 0:
		_die()


func _fall_death() -> void:
	if is_dead:
		return
	GameState.set_health(GameState.health - maxi(10, GameState.max_health / 10))
	Sfx.play("hurt")
	if GameState.health <= 0:
		_die()
	else:
		respawn(false)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	ward_left = 0.0
	queue_redraw()
	velocity = Vector2.ZERO
	Sfx.play("die")
	died.emit()
	_death_tween = create_tween()
	_death_tween.tween_property(rig, "modulate:a", 0.0, 0.7)
	_death_tween.tween_interval(0.5)
	_death_tween.tween_callback(respawn.bind(true))


func respawn(refill: bool = true) -> void:
	ward_left = 0.0
	spell_cooldowns.clear()
	queue_redraw()
	if _death_tween and _death_tween.is_valid():
		_death_tween.kill()
	if refill:
		GameState.set_health(GameState.max_health)
		GameState.set_mana(GameState.max_mana)
	global_position = GameState.respawn_position
	velocity = Vector2.ZERO
	is_dead = false
	_attack_t = -1.0
	_stun = 0.0
	_dash_t = 0.0
	_invuln = 1.5
	_sx = 1.0
	_sy = 1.0
	rig.reset_pose(facing)
	if camera:
		camera.reset_smoothing()
	respawned.emit()


# ---------------------------------------------------------------- interaction

func _scan_interactables() -> void:
	GameState.set_interact(_nearest_interactable() != null)


func _nearest_interactable() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("interactable"):
		var node := n as Node2D
		if node == null or not node.has_method("interact"):
			continue
		if node.has_method("can_interact") and not node.can_interact():
			continue
		var d := global_position.distance_to(node.global_position + Vector2(0, -20))
		if d <= float(node.get("interact_radius")) and d < best_d:
			best = node
			best_d = d
	return best


func _try_interact() -> void:
	var t := _nearest_interactable()
	if t != null:
		t.interact(self)


# ------------------------------------------------------------------ animation

func _animate(delta: float) -> void:
	if is_dead:
		return
	_sx = lerpf(_sx, 1.0, 12.0 * delta)
	_sy = lerpf(_sy, 1.0, 12.0 * delta)
	rig.pose(self, delta)
	if not _contact_this_tick and _impact_frames > 0:
		_impact_frames -= 1
	if _dash_t > 0.0:
		rig.modulate = Color(0.7, 0.9, 1.0, 0.55)
	elif _invuln > 0.0:
		rig.modulate = Color(1, 0.55, 0.55, 0.5 + 0.5 * absf(sin(_time * 30.0)))
	else:
		rig.modulate = Color.WHITE
	_cam_off.x = lerpf(_cam_off.x, facing * 70.0, 3.0 * delta)
	_shake = lerpf(_shake, 0.0, minf(1.0, 9.0 * delta))
	if camera:
		var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake if _shake > 0.15 else Vector2.ZERO
		camera.offset = _cam_off + jitter
