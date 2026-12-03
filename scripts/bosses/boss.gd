class_name Boss
extends Enemy
## Base for the bosses: phases, arena limits, and an attack loop driven by physics ticks
## (so it freezes correctly when the game is paused and behaves the same on any device speed).

signal tick

const SCENES := {
	"crawler": preload("res://scenes/enemies/crawler.tscn"),
	"wisp": preload("res://scenes/enemies/wisp.tscn"),
	"husk": preload("res://scenes/enemies/husk.tscn"),
}

var boss_id: String = ""
var boss_name: String = ""
var phase: int = 1
var phase_marks: Array[float] = [0.66, 0.33]
var active: bool = false
var intangible: bool = false
var arena_x0: float = 0.0
var arena_x1: float = 1000.0
var floor_y: float = 600.0
var rng := RandomNumberGenerator.new()

const TRANSFORM_TIME := 1.5

var form_scale: float = 1.0
var form_scales: Dictionary = {1: 1.0, 2: 1.14, 3: 1.28}
var phase_nodes: Dictionary = {}  # phase -> nodes that appear when the boss reaches it

var _transform_t: float = 0.0
var _cast_start := -100.0
var _cast_warn := 0.0
var _clock: float = 0.0
var _goal_x: float = 0.0
var _goal_speed: float = 0.0
var _goal_active: bool = false
var _fly_goal: Vector2 = Vector2.ZERO
var _fly_speed: float = 0.0
var _fly_active: bool = false
var _minions: Array = []


func _ready() -> void:
	rng.seed = hash(boss_id) + 7
	super._ready()
	_bar.queue_free()
	_bar = Node2D.new()  # unused placeholder so the base class never touches a freed node
	add_child(_bar)
	_bar.visible = false
	_build_phase_forms()


func _build_phase_forms() -> void:
	pass


func add_phase_node(p: int, n: CanvasItem) -> void:
	var parent := n.get_parent()
	var pivot := Node2D.new()
	pivot.visible = false
	parent.add_child(pivot)
	parent.move_child(pivot, n.get_index())
	n.reparent(pivot, false)
	if not phase_nodes.has(p):
		phase_nodes[p] = []
	phase_nodes[p].append(pivot)


func is_transforming() -> bool:
	return _transform_t > 0.0


func set_arena(x0: float, x1: float, floor_at: float) -> void:
	arena_x0 = x0
	arena_x1 = x1
	floor_y = floor_at


func activate() -> void:
	if active or dead:
		return
	active = true
	Sfx.play("boss_roar")
	Fx.shake(get_tree(), 8.0)
	GameState.boss_changed.emit(boss_name, hp, max_hp, true)
	GameState.boss_phase.emit(1)
	_run()


func _run() -> void:
	await wait(1.4)
	while not dead:
		while _transform_t > 0.0 and not dead:
			await tick
		face_player()
		await _attack_cycle()


func _attack_cycle() -> void:
	await wait(1.0)


func _on_phase(_new_phase: int) -> void:
	pass


# ------------------------------------------------------------------ damage

func is_dangerous() -> bool:
	return active and not dead and not intangible


func take_damage(amount: int, from_pos: Vector2, kb: float = 200.0, source: String = "sword") -> void:
	if dead or not active or intangible or _transform_t > 0.0:
		return
	var dmg := _filter_damage(amount, from_pos, kb, source)
	if dmg <= 0:
		return
	hp -= dmg
	Fx.damage_number(get_parent(), global_position + Vector2(randf_range(-20, 20), -body_size().y), dmg, Color("ffe9a8"), true)
	_flash()
	GameState.boss_changed.emit(boss_name, maxi(hp, 0), max_hp, true)
	if hp <= 0:
		die()
		return
	var ratio := float(hp) / float(max_hp)
	var target := phase
	for i in phase_marks.size():
		if ratio <= phase_marks[i] and target == i + 1:
			target = i + 2
	if target != phase:
		phase = target
		_begin_transformation(phase)


func _begin_transformation(p: int) -> void:
	## The boss roars, cannot be hurt for a moment, and changes shape. Its attack loop waits for it to finish.
	_transform_t = TRANSFORM_TIME
	Sfx.play("boss_roar")
	Fx.shake(get_tree(), 12.0)
	var c := global_position + Vector2(0, 0 if flying else -body_size().y * 0.5)
	Fx.ring(get_parent(), c, Color.WHITE, 220.0, 0.7)
	Fx.burst(get_parent(), c, death_color(), 30, 300.0, 0.8, 5.0)
	for k in phase_nodes:
		if int(k) <= p:
			for n in phase_nodes[k]:
				if is_instance_valid(n) and not n.visible:
					n.visible = true
					n.modulate.a = 0.0
					create_tween().tween_property(n, "modulate:a", 1.0, 0.32)
	var tw := create_tween()
	tw.tween_property(self, "form_scale", float(form_scales.get(p, form_scales[3])), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	GameState.toast.emit("%s is enraged!" % boss_name)
	GameState.boss_phase.emit(p)
	_on_phase(p)


func die() -> void:
	if dead:
		return
	dead = true
	active = false
	velocity = Vector2.ZERO
	_body_area.remove_from_group("enemy_body")
	for h in get_tree().get_nodes_in_group("hazard"):
		h.queue_free()
	for m in _minions:
		if is_instance_valid(m) and m is Enemy and not (m as Enemy).dead:
			(m as Enemy).die()
	Sfx.play("boss_roar")
	Fx.shake(get_tree(), 16.0)
	var c := global_position + Vector2(0, 0 if flying else -body_size().y * 0.5)
	for i in 3:
		Fx.ring(get_parent(), c, death_color(), 120.0 + i * 70.0, 0.5 + i * 0.2)
	Fx.burst(get_parent(), c, death_color(), 40, 360.0, 0.9, 6.0)
	GameState.boss_changed.emit(boss_name, 0, max_hp, false)
	GameState.boss_defeated(boss_id)
	defeated.emit(global_position)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_visual, "modulate:a", 0.0, 1.2)
	tw.tween_property(_visual, "scale", Vector2(1.1, 0.7), 1.2)
	tw.chain().tween_callback(queue_free)


# -------------------------------------------------------------------- loop

func _think(delta: float) -> void:
	_clock += delta
	if not flying:
		apply_gravity(delta)
	if _transform_t > 0.0:
		_transform_t -= delta
		velocity.x = 0.0
		if flying:
			velocity.y = 0.0
		tick.emit()
		return
	if _goal_active:
		var dxg := _goal_x - global_position.x
		if absf(dxg) < 10.0:
			_goal_active = false
			velocity.x = 0.0
		else:
			dir = 1 if dxg > 0.0 else -1
			velocity.x = dir * _goal_speed
	if _fly_active:
		var to := _fly_goal - global_position
		if to.length() < 14.0:
			_fly_active = false
			velocity = Vector2.ZERO
		else:
			velocity = velocity.lerp(to.normalized() * _fly_speed, 0.25)
	global_position.x = clampf(global_position.x, arena_x0 + 50.0, arena_x1 - 50.0)
	tick.emit()


func wait(sec: float) -> void:
	var until := _clock + sec
	while _clock < until and not dead:
		await tick


func goto_x(x: float, speed: float, timeout: float = 3.0) -> void:
	_goal_x = clampf(x, arena_x0 + 60.0, arena_x1 - 60.0)
	_goal_speed = speed
	_goal_active = true
	var until := _clock + timeout
	while _goal_active and _clock < until and not dead:
		await tick
	_goal_active = false
	velocity.x = 0.0


func fly_to(p: Vector2, speed: float, timeout: float = 3.0) -> void:
	_fly_goal = p
	_fly_speed = speed
	_fly_active = true
	var until := _clock + timeout
	while _fly_active and _clock < until and not dead:
		await tick
	_fly_active = false
	velocity = Vector2.ZERO


func face_player() -> void:
	var pl := player()
	if pl:
		dir = 1 if pl.global_position.x > global_position.x else -1


func player_x() -> float:
	var pl := player()
	return pl.global_position.x if pl else (arena_x0 + arena_x1) * 0.5


func cue_cast(warning: float) -> void:
	# A volley may place multiple ground zones on one tick. Telegraph its first impact.
	if is_equal_approx(_clock, _cast_start):
		_cast_warn = minf(_cast_warn, warning)
	else:
		_cast_start = _clock
		_cast_warn = warning


func casting_weight() -> float:
	var elapsed := _clock - _cast_start
	if elapsed <= _cast_warn:
		return smoothstep(0, _cast_warn * 0.72, elapsed)
	return 1.0 - smoothstep(_cast_warn, _cast_warn + 0.25, elapsed)


func add_mask(column: int, center: Vector2, size: Vector2, path := "res://assets/bosses/ceremonial_masks.png") -> void:
	if not ResourceLoader.exists(path):
		return
	var mask := Sprite2D.new()
	mask.name = "PaintedMask"
	mask.texture = load(path) as Texture2D
	mask.region_enabled = true
	mask.region_rect = Rect2(column * 128, 0, 128, 160)
	mask.region_filter_clip_enabled = true
	mask.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mask.position = center
	mask.scale = size / Vector2(128, 160)
	_visual.add_child(mask)


func zone_at(world_pos: Vector2, size: Vector2, warn: float, active_t: float, dmg: int, col: Color, zone: DamageZone = null) -> DamageZone:
	cue_cast(warn)
	var z := zone if zone != null else DamageZone.new()
	z.setup(size, warn, active_t, dmg, col)
	get_parent().add_child(z)
	z.global_position = world_pos
	return z


func clamp_x(x: float, margin: float = 70.0) -> float:
	return clampf(x, arena_x0 + margin, arena_x1 - margin)


func fire_arc(from: Vector2, target: Vector2, flight: float, grav: float, dmg: int, col: Color, rad: float = 10.0) -> void:
	var v := Vector2((target.x - from.x) / flight, (target.y - from.y) / flight - 0.5 * grav * flight)
	var p := Projectile.new().setup(v, dmg, col, rad, grav, flight + 1.2)
	get_parent().add_child(p)
	p.global_position = from
	Sfx.play("projectile", 0.05)


func spawn_minion(kind_id: String, world_pos: Vector2) -> void:
	var m: Enemy = (SCENES[kind_id] as PackedScene).instantiate()
	m.position = world_pos
	get_parent().add_child.call_deferred(m)  # may be called from a physics callback
	_minions.append(m)
