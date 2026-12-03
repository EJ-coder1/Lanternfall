class_name WickbearerRig
extends Node2D
## Visual joints are local to the right-facing character. Collision lives on Player.

const ATLAS_PATH := "res://assets/player/wickbearer.png"
const ARMOR_COLUMNS := {"cloak": 0, "leather_vest": 1, "ironbark_mail": 2, "cinder_plate": 3, "sunforged": 4}
const REST_ANGLE := -0.43633
const JOINT_SPEED := 24.0

var _trail: Line2D
var weapon_arm: Node2D
var weapon_grip: Node2D
var upper: Node2D
var head: Node2D
var back_arm: Node2D
var cape: Node2D
var cape_hem: Node2D
var thigh_f: Node2D
var thigh_b: Node2D
var shin_f: Node2D
var shin_b: Node2D
var lantern: PointLight2D
var _chest: Node2D
var _atlas: Texture2D
var _armor_id := ""
var _weapon_type := ""
var _stride := 0.0
var _swing_start_angle := REST_ANGLE
var _swing_start_x := 5.0


func _joint(parent: Node2D, joint_name: String, at: Vector2 = Vector2.ZERO) -> Node2D:
	var joint := Node2D.new()
	joint.name = joint_name
	joint.position = at
	parent.add_child(joint)
	return joint


func _ready() -> void:
	if ResourceLoader.exists(ATLAS_PATH):
		_atlas = load(ATLAS_PATH) as Texture2D
	_trail = Line2D.new()
	_trail.width = 3.2
	_trail.default_color = Color(1.0, 0.91, 0.66, 0.72)
	var taper := Curve.new()
	taper.add_point(Vector2(0, 0))
	taper.add_point(Vector2(1, 1))
	_trail.width_curve = taper
	add_child(_trail)
	cape = _joint(self, "Cape", Vector2(-5, -14))
	cape_hem = _joint(cape, "Hem", Vector2(-6, 15))
	thigh_b = _joint(self, "RearHip", Vector2(-4, 1))
	shin_b = _joint(thigh_b, "RearKnee", Vector2(0, 10))
	thigh_f = _joint(self, "FrontHip", Vector2(5, 1))
	shin_f = _joint(thigh_f, "FrontKnee", Vector2(0, 10))
	upper = _joint(self, "UpperBody")
	back_arm = _joint(upper, "RearShoulder", Vector2(-6, -12))
	_chest = _joint(upper, "Chest")
	head = _joint(upper, "Neck", Vector2(0, -16))
	weapon_arm = _joint(upper, "WeaponShoulder", Vector2(5, -10))
	weapon_grip = _joint(weapon_arm, "Grip", Vector2(14, 0))
	lantern = Fx.make_light(Color(1.0, 0.86, 0.58), 420.0, 0.95)
	lantern.position = Vector2(-6.5, 11)
	upper.add_child(lantern)
	reset_pose(1)


func reset_pose(direction: int) -> void:
	for joint: Node2D in [upper, head, back_arm, cape, cape_hem, thigh_f, thigh_b, shin_f, shin_b]:
		joint.rotation = 0.0
	upper.position = Vector2.ZERO
	cape.position.y = -14.0
	weapon_arm.position.x = 5.0
	weapon_arm.rotation = REST_ANGLE
	_trail.clear_points()
	_stride = 0.0
	position = Vector2.ZERO
	scale = Vector2(direction, 1)
	modulate = Color.WHITE


func _clear_art(joint: Node2D) -> void:
	# Only the art is replaced. Joint pose and child joints survive a gear swap.
	for child in joint.get_children():
		if child is Polygon2D or child is Sprite2D:
			joint.remove_child(child)
			child.queue_free()


func dress(armor_id: String, look: Dictionary, w: Dictionary) -> void:
	if _armor_id != armor_id:
		_armor_id = armor_id
		_dress_body(look)
	if _weapon_type != String(w["type"]):
		_weapon_type = String(w["type"])
		_clear_art(weapon_grip)
		_build_weapon(weapon_grip, w)
	lantern.enabled = GameState.quality == 0


func _part(parent: Node2D, row: int, center: Vector2, size: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = _atlas
	s.region_enabled = true
	s.region_rect = Rect2(int(ARMOR_COLUMNS[_armor_id]) * 128, row * 128, 128, 128)
	s.region_filter_clip_enabled = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = center
	s.scale = size / 128.0
	parent.add_child(s)


func _dress_body(look: Dictionary) -> void:
	for joint: Node2D in [cape, cape_hem, thigh_b, thigh_f, shin_b, shin_f, back_arm, _chest, head, weapon_arm]:
		_clear_art(joint)
	var body: Color = look["body"]
	var dark: Color = look["dark"]
	var trim: Color = look["trim"]
	var cloth: Color = look["cape"]
	Draw.poly(cape_hem, [Vector2(-5, -3),Vector2(7, -2),Vector2(6, 17),Vector2(-5, 23),Vector2(-18, 18)], cloth.darkened(0.10), dark)
	Draw.poly(cape_hem, [Vector2(-14, 17),Vector2(-5, 19),Vector2(4, 14),Vector2(-5, 22)], trim, cloth.darkened(0.22), Color.TRANSPARENT, 0)
	Draw.poly(cape, [Vector2(-1, -2),Vector2(4, 0),Vector2(2, 18),Vector2(-5, 21),Vector2(-14, 16)], cloth.lightened(0.10), cloth.darkened(0.27))
	_leg_art(thigh_b, shin_b, dark.darkened(0.25))
	_leg_art(thigh_f, shin_f, dark)
	Draw.poly(back_arm, [Vector2(-3, -2),Vector2(3, -2),Vector2(4, 7),Vector2(1, 14),Vector2(-4, 13),Vector2(-2, 5)], body.darkened(0.28), dark)
	Draw.poly(weapon_arm, [Vector2(0, -3.5),Vector2(14, -2.5),Vector2(14, 2.5),Vector2(0, 3.5)], body.darkened(0.1), dark)
	weapon_arm.move_child(weapon_grip, -1)
	if _atlas and ARMOR_COLUMNS.has(_armor_id):
		_part(_chest, 1, Vector2(0, -4), Vector2(27, 30))
		_part(head, 0, Vector2(-1, -11), Vector2(30, 30))
	else:
		_vector_armor(body, dark, trim)
	if look["pauldron"]:
		Draw.poly(_chest, [Vector2(-1, -18),Vector2(9, -17),Vector2(12, -10),Vector2(2, -9)], body.lightened(0.35), dark)
	if look["helm"]:
		Draw.poly(head, [Vector2(-5, -20),Vector2(-10, -32),Vector2(0, -24)], trim, trim.darkened(0.4))
		Draw.poly(head, [Vector2(4, -22),Vector2(9, -32),Vector2(2, -24)], trim, trim.darkened(0.4))
	Draw.poly(_chest, [Vector2(-10, 7),Vector2(-4, 7),Vector2(-4, 13),Vector2(-7, 16),Vector2(-10, 13)], Color("fff6c8"), Color("eda13a"))
	Draw.glow(_chest, 19, Color(1, 0.8, 0.4, 0.48), Vector2(-7, 11))


func _vector_armor(body: Color, dark: Color, trim: Color) -> void:
	Draw.poly(_chest, [Vector2(-9, -16),Vector2(9, -16),Vector2(10, -2),Vector2(8, 9),Vector2(-8, 9),Vector2(-10, -2)], body.lightened(0.15), dark)
	Draw.poly(_chest, Draw.rect_pts(-9, 3, 18, 4), trim.darkened(0.2), trim.darkened(0.45))
	Draw.poly(head, [Vector2(-7, -17),Vector2(7, -17),Vector2(8, -6),Vector2(0, -1),Vector2(-8, -6)], Color("f2d2ae"), Color("d0a47e"))
	Draw.poly(head, [Vector2(-11, -15),Vector2(-3, -23),Vector2(9, -18),Vector2(10, -11),Vector2(-3, -13),Vector2(-15, -2)], body.darkened(0.2), dark.darkened(0.2))
	Draw.poly(head, Draw.rect_pts(3, -11, 3.5, 2.5), Color("261b18"), Color("261b18"), Color.TRANSPARENT, 0)


func _leg_art(thigh: Node2D, shin: Node2D, color: Color) -> void:
	Draw.poly(thigh, [Vector2(-4, -1),Vector2(4, -1),Vector2(3.5, 10),Vector2(-3.5, 10)], color.lightened(0.1), color)
	Draw.poly(shin, [Vector2(-3.4, 0),Vector2(3.4, 0),Vector2(3, 9),Vector2(-3, 9)], color, color.darkened(0.2))
	Draw.poly(shin, [Vector2(-3.5, 8),Vector2(6, 8),Vector2(8, 12),Vector2(-3.5, 13)], Color("493526"), Color("201810"))


func _build_weapon(holder: Node2D, w: Dictionary) -> void:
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


func begin_swing() -> void:
	_trail.clear_points()
	_swing_start_angle = weapon_arm.rotation
	_swing_start_x = weapon_arm.position.x


func _turn(joint: Node2D, target: float, response: float, delta: float) -> void:
	var blended := lerpf(joint.rotation, target, 1.0 - exp(-response * delta))
	joint.rotation = move_toward(joint.rotation, blended, JOINT_SPEED * delta)


func _swing_target(time: float, w: Dictionary, combo: int) -> Vector2:
	# X is local arm rotation. Y is shoulder extension. Time is in base weapon seconds.
	var a0 := float(w["a0"])
	var a1 := float(w["a1"])
	var ready := Vector2(-1.32, 2)
	var contact := Vector2(-0.08, 8)
	var follow := Vector2(0.78, 9)
	if combo == 1:
		ready = Vector2(0.59, 3)
		follow = Vector2(-1.18, 9)
	elif combo == 2:
		ready = Vector2(-1.62, 1)
		follow = Vector2(1.04, 11)
	if _weapon_type == "dagger":
		ready.x *= 0.58
		follow.x *= 0.72
	if _weapon_type == "spear":
		ready = Vector2(-0.22 + combo * 0.08, 0)
		contact = Vector2(-0.05 + combo * 0.04, 14)
		follow = Vector2(contact.x, 19 + combo * 2)
	var windup_end := a0 * 0.40
	# Short weapons must be able to finish the wind-up and reach the contact pose
	# before the first damage tick, even with the angular speed limit.
	var available_turn := (a0 - windup_end) * JOINT_SPEED * 0.9
	ready.x = clampf(ready.x, contact.x - available_turn, contact.x + available_turn)
	var follow_time := lerpf(a0, a1, 0.82)
	if time < windup_end:
		return Vector2(_swing_start_angle, _swing_start_x).lerp(ready, smoothstep(0, windup_end, time))
	if time <= a0:
		return ready.lerp(contact, smoothstep(windup_end, a0, time))
	if time <= follow_time:
		return contact.lerp(follow, smoothstep(a0, follow_time, time))
	return follow.lerp(Vector2(REST_ANGLE, 5), smoothstep(follow_time, float(w["dur"]), time))


func pose(p: Player, delta: float) -> void:
	var speed := clampf(absf(p.velocity.x) / Player.RUN_SPEED, 0, 1)
	var floor_contact := p.is_on_floor()
	var breath := sin(p._time * 3)
	if floor_contact:
		_stride = fmod(_stride + absf(p.velocity.x) * delta * 0.055, TAU)
	var step := sin(_stride) * speed
	var front := -step * 0.92
	var rear := step * 0.92
	var front_knee := maxf(0, -step) * 0.95
	var rear_knee := maxf(0, step) * 0.95
	var lean := speed * 0.15
	var bob := breath * (1 - speed) * 0.6 - absf(step) * 1.8
	var arm := step * 0.78
	var weapon := Vector2(REST_ANGLE + breath * 0.024 + step * 0.10, 5)
	var landing := clampf((1.0 - p._sy) * 2.5, 0, 1)
	if not floor_contact:
		var falling := smoothstep(-170, 200, p.velocity.y)
		front = lerpf(0.85, -0.38, falling)
		rear = lerpf(-0.47, 0.38, falling)
		front_knee = lerpf(0.86, 0.20, falling)
		rear_knee = lerpf(0.42, 0.73, falling)
		arm = lerpf(0.32, -0.68, falling)
		lean = lerpf(0.10, -0.08, falling)
		bob = 0
	elif landing > 0:
		front -= landing * 0.60
		rear -= landing * 0.42
		front_knee += landing * 0.95
		rear_knee += landing * 0.74
		bob += landing * 2.3
	if p._dash_t > 0:
		front = 0.94
		rear = -1.00
		front_knee = 0.37
		rear_knee = 0.56
		lean = 0.42
		arm = 1.04
		weapon = Vector2(-0.17, 7)
	elif p._stun > 0:
		lean = -0.35
		arm = -0.90
		weapon = Vector2(-0.92, 3)
	if p._attack_t >= 0:
		var base_time := p._attack_t * float(p._w["dur"]) / p._attack_dur
		weapon = _swing_target(base_time, p._w, p._combo)
		var reach := (weapon.y - 5.0) / 10.0
		lean += reach * 0.17
		arm += reach * 0.44
	_turn(thigh_f, front, 23, delta)
	_turn(thigh_b, rear, 23, delta)
	_turn(shin_f, front_knee, 24, delta)
	_turn(shin_b, rear_knee, 24, delta)
	_turn(upper, lean, 18, delta)
	_turn(head, -upper.rotation * 0.62, 16, delta)
	_turn(back_arm, arm, 19, delta)
	upper.position.y = lerpf(upper.position.y, bob, 1.0 - exp(-20 * delta))
	cape.position.y = -14 + upper.position.y
	# The upper panel leads the lower panel when accelerating, landing or turning.
	var cloth_angle := speed * 0.53 - clampf(p.velocity.y / 1600.0, -0.36, 0.40)
	_turn(cape, cloth_angle + sin(p._time * 5.0) * 0.045, 13, delta)
	_turn(cape_hem, cape.rotation * 0.70 + sin(p._time * 5.0 - 0.55) * 0.06, 7, delta)
	if floor_contact:
		# The tip skims the ground at the end of a descending cut.
		var blade_reach := float(p._w["len"]) + 28.0
		var ground_angle := asin(clampf((30.0 - upper.position.y) / blade_reach, 0.0, 0.95))
		weapon.x = minf(weapon.x, ground_angle - upper.rotation)
	if p._attack_t < 0 or p._impact_frames == 0 or p._contact_this_tick:
		weapon_arm.rotation = move_toward(weapon_arm.rotation, weapon.x, JOINT_SPEED * delta)
		weapon_arm.position.x = move_toward(weapon_arm.position.x, weapon.y, 250.0 * delta)
	var swing_time := p._attack_t * float(p._w["dur"]) / p._attack_dur
	if GameState.quality == 0 and swing_time >= float(p._w["a0"]) * 0.55 and swing_time <= float(p._w["a1"]):
		var tip := weapon_grip.to_global(Vector2(float(p._w["len"]), 0))
		_trail.add_point(to_local(tip))
		if _trail.get_point_count() > 5:
			_trail.remove_point(0)
	elif _trail.get_point_count() > 0:
		_trail.clear_points()
	scale = Vector2(p.facing * p._sx, p._sy)
	position.y = (1.0 - p._sy) * 23 if floor_contact else 0.0


func slump(delta: float) -> void:
	_trail.clear_points()
	_turn(upper, 0.92, 6, delta)
	_turn(head, 0.40, 6, delta)
	var resting_angle := 0.20 if _weapon_type == "spear" else 0.32
	_turn(weapon_arm, resting_angle - upper.rotation, 12, delta)
	_turn(back_arm, -0.36, 7, delta)
	_turn(thigh_f, -0.76, 7, delta)
	_turn(thigh_b, -0.54, 7, delta)
	_turn(shin_f, 1.12, 8, delta)
	_turn(shin_b, 0.88, 8, delta)
	_turn(cape, -0.12, 6, delta)
	_turn(cape_hem, 0.12, 5, delta)
	upper.position.y = lerpf(upper.position.y, 6.0, 1.0 - exp(-7 * delta))
