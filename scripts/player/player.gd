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
var _attack_dur: float = 0.3
var _attack_cd: float = 0.0
var _combo: int = 0
var _combo_t: float = 0.0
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
var _visual: Node2D
var _wpn_pivot: Node2D
var _leg_f: Node2D
var _shin_f: Node2D
var _leg_b: Node2D
var _shin_b: Node2D
var _torso: Node2D
var _head: Node2D
var _cape: Node2D
var _light: PointLight2D
var _blade_tween: Tween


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

	refresh_gear()
	GameState.equipment_changed.connect(refresh_gear)


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func set_quality(q: int) -> void:
	if _light:
		_light.enabled = (q == 0)


# ------------------------------------------------------------------- gear

func refresh_gear() -> void:
	_w = GameState.weapon_stats()
	var size: Vector2 = _w["size"]
	(_hitbox_shape.shape as RectangleShape2D).size = size
	_hitbox.position = Vector2(float(_w["off"]) * facing, -4.0)
	if _visual:
		_visual.queue_free()
	_build_visual()


# ------------------------------------------------------------------ physics

func _physics_process(delta: float) -> void:
	if is_dead:
		return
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
	if _blade_tween and _blade_tween.is_valid():
		_blade_tween.kill()
	var from_a := -100.0
	var to_a := 70.0
	if _combo == 1:
		from_a = 80.0
		to_a = -80.0
	var wtype := String(_w["type"])
	if wtype == "spear":
		from_a = -12.0
		to_a = 8.0
		_wpn_pivot.position.x = 4.0
	_wpn_pivot.rotation = deg_to_rad(from_a)
	_blade_tween = create_tween()
	_blade_tween.tween_property(_wpn_pivot, "rotation", deg_to_rad(to_a), _attack_dur * 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_blade_tween.tween_property(_wpn_pivot, "rotation", deg_to_rad(-25.0), _attack_dur * 0.45)
	if wtype == "spear":
		_blade_tween.parallel().tween_property(_wpn_pivot, "position:x", 24.0, _attack_dur * 0.3)
		_blade_tween.tween_property(_wpn_pivot, "position:x", 4.0, _attack_dur * 0.4)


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
			var enemy := area.get_parent()
			if enemy.has_method("take_damage"):
				enemy.take_damage(dmg, global_position, kb, "sword")
				GameState.set_mana(GameState.mana + float(_w["gain"]))
				Sfx.play("hit", 0.06)
				Fx.burst(get_parent(), area.global_position, Color("fff1c0"), 7, 190.0, 0.28, 3.0, 100.0)
				Fx.shake(get_tree(), 4.0 if _combo == 2 else 2.0)
	if _attack_t >= _attack_dur:
		_attack_t = -1.0
		_attack_cd = ATTACK_COOLDOWN
		_combo_t = COMBO_WINDOW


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
	velocity = Vector2.ZERO
	Sfx.play("die")
	died.emit()
	var tw := create_tween()
	tw.tween_property(_visual, "modulate:a", 0.0, 0.7)
	tw.tween_interval(0.5)
	tw.tween_callback(respawn.bind(true))


func respawn(refill: bool = true) -> void:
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
	_visual.modulate = Color.WHITE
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


# ------------------------------------------------------------------- visuals

func _build_visual() -> void:
	var look := GameState.armor_look()
	var body: Color = look["body"]
	var dark: Color = look["dark"]
	var trim: Color = look["trim"]
	_visual = Node2D.new()
	add_child(_visual)
	_cape = Node2D.new()
	_cape.position = Vector2(-5, -14)
	_visual.add_child(_cape)
	Draw.poly(_cape, [Vector2(0, -2), Vector2(-4, 2), Vector2(-26, 30), Vector2(-14, 38), Vector2(2, 30)], look["cape"], dark)
	_leg_b = _make_leg(Vector2(-4, 6), dark.darkened(0.25), true)
	_leg_f = _make_leg(Vector2(5, 6), dark, false)
	_torso = Node2D.new()
	_visual.add_child(_torso)
	Draw.poly(_torso, [Vector2(-9, -16), Vector2(9, -16), Vector2(10, -2), Vector2(8, 9), Vector2(-8, 9), Vector2(-10, -2)], body.lightened(0.15), dark)
	Draw.poly(_torso, [Vector2(-9, 3), Vector2(9, 3), Vector2(9, 7), Vector2(-9, 7)], trim.darkened(0.2), trim.darkened(0.45), Color(0, 0, 0, 0.9), 1.2)
	Draw.poly(_torso, [Vector2(-2, 2), Vector2(2, 2), Vector2(2, 8), Vector2(-2, 8)], trim, trim.darkened(0.2), Color(0, 0, 0, 0.9), 1.0)
	# hip lantern: the player's light source
	Draw.poly(_torso, [Vector2(-9, 8), Vector2(-4, 8), Vector2(-5, 14), Vector2(-8, 14)], Color("ffe9a8"), Color("f2b84b"), Color(0.2, 0.12, 0.02, 0.9), 1.2)
	Draw.glow(_torso, 22.0, Color(1.0, 0.8, 0.4, 0.5), Vector2(-6.5, 11))
	_light = Fx.make_light(Color(1.0, 0.86, 0.58), 420.0, 0.95)
	_light.position = Vector2(-6.5, 11)
	_light.enabled = (GameState.quality == 0)
	_torso.add_child(_light)
	if look["pauldron"]:
		Draw.poly(_torso, [Vector2(-1, -19), Vector2(9, -19), Vector2(12, -10), Vector2(2, -8)], body.lightened(0.3), dark.darkened(0.1))
	_head = Node2D.new()
	_visual.add_child(_head)
	Draw.poly(_head, [Vector2(-7, -33), Vector2(7, -33), Vector2(8, -22), Vector2(0, -17), Vector2(-8, -22)], Color("f2d2ae"), Color("d0a47e"))
	Draw.poly(_head, [Vector2(-11, -31), Vector2(-3, -39), Vector2(9, -34), Vector2(10, -27), Vector2(-3, -29), Vector2(-15, -18)], body.darkened(0.2), dark.darkened(0.2))
	Draw.poly(_head, [Vector2(3, -27), Vector2(6.5, -27), Vector2(6.5, -24.5), Vector2(3, -24.5)], Color("0b1a20"), Color("0b1a20"), Color(0, 0, 0, 0), 0.0)
	Draw.glow(_head, 7.0, Color(1.0, 0.9, 0.6, 0.35), Vector2(5, -26))
	if look["helm"]:
		Draw.poly(_head, [Vector2(-4, -37), Vector2(-9, -50), Vector2(0, -41)], trim, trim.darkened(0.4))
		Draw.poly(_head, [Vector2(4, -37), Vector2(9, -50), Vector2(1, -41)], trim, trim.darkened(0.4))
	# weapon arm and weapon
	_wpn_pivot = Node2D.new()
	_wpn_pivot.position = Vector2(5, -10)
	_visual.add_child(_wpn_pivot)
	Draw.poly(_wpn_pivot, [Vector2(0, -3.5), Vector2(14, -2.5), Vector2(14, 2.5), Vector2(0, 3.5)], body.darkened(0.1), dark)
	_build_weapon(_wpn_pivot, _w)
	_wpn_pivot.rotation = deg_to_rad(-25.0)


func _make_leg(hip: Vector2, color: Color, back: bool) -> Node2D:
	var thigh := Node2D.new()
	thigh.position = hip
	_visual.add_child(thigh)
	Draw.poly(thigh, [Vector2(-4, -1), Vector2(4, -1), Vector2(3.5, 10), Vector2(-3.5, 10)], color.lightened(0.1), color)
	var shin := Node2D.new()
	shin.position = Vector2(0, 10)
	thigh.add_child(shin)
	Draw.poly(shin, [Vector2(-3.4, 0), Vector2(3.4, 0), Vector2(3, 9), Vector2(-3, 9)], color, color.darkened(0.2))
	Draw.poly(shin, [Vector2(-3.5, 8), Vector2(7, 8), Vector2(7, 13), Vector2(-3.5, 13)], Color("2a1d14"), Color("140e0a"))
	if back:
		_shin_b = shin
	else:
		_shin_f = shin
	return thigh


func _build_weapon(parent: Node2D, w: Dictionary) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(14, 0)
	parent.add_child(holder)
	var c1: Color = w["c1"]
	var c2: Color = w["c2"]
	var ln: float = w["len"]
	var wd: float = w["wid"]
	var glow_c: Color = w["glow"]
	match String(w["type"]):
		"sword", "greatsword":
			Draw.glow(holder, ln * 0.7, Color(glow_c.r, glow_c.g, glow_c.b, 0.35), Vector2(ln * 0.5, 0))
			Draw.poly(holder, [Vector2(2, -wd * 0.5), Vector2(ln, -wd * 0.4), Vector2(ln + 9, 0), Vector2(ln, wd * 0.4), Vector2(2, wd * 0.5)], c1, c2)
			Draw.poly(holder, [Vector2(4, -0.8), Vector2(ln - 2, -0.6), Vector2(ln - 2, 0.6), Vector2(4, 0.8)], Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.5), Color(0, 0, 0, 0), 0.0)
			Draw.poly(holder, [Vector2(-1, -wd - 4), Vector2(3, -wd - 4), Vector2(3, wd + 4), Vector2(-1, wd + 4)], Color("f2b84b"), Color("a8802f"))
			Draw.poly(holder, [Vector2(-9, -2.5), Vector2(-1, -2.5), Vector2(-1, 2.5), Vector2(-9, 2.5)], Color("7a5230"), Color("3e2814"))
			Draw.glow(holder, 9.0, Color(1.0, 0.8, 0.4, 0.7), Vector2(-12, 0))
			Draw.poly(holder, Draw.ellipse_pts(3.5, 3.5, 10, Vector2(-12, 0)), Color("fff1c0"), Color("f2b84b"))
		"dagger":
			Draw.glow(holder, ln, Color(glow_c.r, glow_c.g, glow_c.b, 0.4), Vector2(ln * 0.5, 0))
			Draw.poly(holder, [Vector2(1, -wd * 0.5), Vector2(ln, -wd * 0.35), Vector2(ln + 7, 0), Vector2(ln, wd * 0.35), Vector2(1, wd * 0.5)], c1, c2)
			Draw.poly(holder, [Vector2(-1, -7), Vector2(2, -7), Vector2(2, 7), Vector2(-1, 7)], c2.lightened(0.2), c2.darkened(0.2))
			Draw.poly(holder, [Vector2(-7, -2), Vector2(-1, -2), Vector2(-1, 2), Vector2(-7, 2)], Color("4a3060"), Color("241430"))
		"spear":
			Draw.poly(holder, [Vector2(-18, -1.8), Vector2(ln - 14, -1.8), Vector2(ln - 14, 1.8), Vector2(-18, 1.8)], Color("9a6a3a"), Color("5a3a1c"))
			Draw.glow(holder, 28.0, Color(glow_c.r, glow_c.g, glow_c.b, 0.45), Vector2(ln - 4, 0))
			Draw.poly(holder, [Vector2(ln - 18, -2), Vector2(ln - 4, -9), Vector2(ln + 14, 0), Vector2(ln - 4, 9), Vector2(ln - 18, 2)], c1, c2)
			Draw.poly(holder, [Vector2(ln - 20, -4), Vector2(ln - 17, -4), Vector2(ln - 17, 4), Vector2(ln - 20, 4)], Color("f2b84b"), Color("a8802f"))
		"maul":
			Draw.poly(holder, [Vector2(-10, -2.5), Vector2(ln - 6, -2.5), Vector2(ln - 6, 2.5), Vector2(-10, 2.5)], Color("7a5230"), Color("3e2814"))
			Draw.glow(holder, 36.0, Color(glow_c.r, glow_c.g, glow_c.b, 0.5), Vector2(ln + 4, 0))
			Draw.poly(holder, [Vector2(ln - 8, -wd - 12), Vector2(ln + 22, -wd - 10), Vector2(ln + 22, wd + 10), Vector2(ln - 8, wd + 12)], Color("7a8490"), Color("3a424c"))
			Draw.poly(holder, [Vector2(ln - 4, -4), Vector2(ln + 18, -4), Vector2(ln + 18, 4), Vector2(ln - 4, 4)], c1, c2, Color(0, 0, 0, 0), 0.0)


# ------------------------------------------------------------------ animation

func _animate(delta: float) -> void:
	var on_floor := is_on_floor()
	var sr := clampf(absf(velocity.x) / RUN_SPEED, 0.0, 1.0)
	if _dash_t > 0.0:
		_leg_f.rotation = 1.0
		_leg_b.rotation = -1.0
		_shin_f.rotation = 0.2
		_shin_b.rotation = 0.2
	elif on_floor and sr > 0.1:
		var ph := _time * 13.0
		_leg_f.rotation = sin(ph) * 0.95 * sr
		_leg_b.rotation = -sin(ph) * 0.95 * sr
		_shin_f.rotation = maxf(0.0, -sin(ph + 0.9)) * 1.0 * sr
		_shin_b.rotation = maxf(0.0, sin(ph + 0.9)) * 1.0 * sr
		_torso.position.y = -absf(sin(ph)) * 1.8
		_head.position.y = _torso.position.y
	elif not on_floor:
		_leg_f.rotation = 0.7
		_leg_b.rotation = -0.4
		_shin_f.rotation = 0.6
		_shin_b.rotation = 0.9
		_torso.position.y = 0.0
		_head.position.y = 0.0
	else:
		for n: Node2D in [_leg_f, _leg_b, _shin_f, _shin_b]:
			n.rotation = lerpf(n.rotation, 0.0, 12.0 * delta)
		_torso.position.y = sin(_time * 3.0) * 0.8
		_head.position.y = _torso.position.y
	_cape.rotation = clampf(-velocity.y * 0.0009, -0.45, 0.45) + sin(_time * 7.0) * 0.07 * (0.3 + sr) - sr * 0.25
	if _attack_t < 0.0:
		_wpn_pivot.rotation = deg_to_rad(-25.0) + sin(_time * 3.0) * 0.04
	_sx = lerpf(_sx, 1.0, 12.0 * delta)
	_sy = lerpf(_sy, 1.0, 12.0 * delta)
	_visual.scale = Vector2(facing * _sx, _sy)
	if is_dead:
		return
	if _dash_t > 0.0:
		_visual.modulate = Color(0.7, 0.9, 1.0, 0.55)
	elif _invuln > 0.0:
		_visual.modulate = Color(1, 0.55, 0.55, 0.5 + 0.5 * absf(sin(_time * 30.0)))
	else:
		_visual.modulate = Color.WHITE
	_cam_off.x = lerpf(_cam_off.x, facing * 70.0, 3.0 * delta)
	_shake = lerpf(_shake, 0.0, minf(1.0, 9.0 * delta))
	if camera:
		var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake if _shake > 0.15 else Vector2.ZERO
		camera.offset = _cam_off + jitter
