class_name ElementalCast
extends RefCounted

const REACH := 310.0
const BLAST_RADIUS := 72.0
const CHAIN_REACH := 165.0

static func aim_point(enemy: Enemy) -> Vector2:
	return enemy.global_position if enemy.flying else enemy.global_position - Vector2(0, enemy.body_size().y * 0.5)

static func obstruction(player: Player, start: Vector2, end: Vector2) -> Dictionary:
	var ray := PhysicsRayQueryParameters2D.create(start, end, Layers.WORLD)
	ray.hit_from_inside = true
	return player.get_world_2d().direct_space_state.intersect_ray(ray)

static func nearest(player: Player, foes: Array[Enemy], start: Vector2, reach: float, forward: bool) -> Enemy:
	var chosen: Enemy
	var best := reach * reach
	for enemy in foes:
		var point := aim_point(enemy)
		var offset := point - start
		var distance := offset.length_squared()
		if distance > best:
			continue
		if forward and (offset.x * player.facing < 0.0 or absf(offset.y) > 30.0 + absf(offset.x) * 0.4):
			continue
		if obstruction(player, start, point).is_empty():
			best = distance
			chosen = enemy
	return chosen

static func release(player: Player, id: String, rank: int) -> void:
	var color: Color = SpellBook.DATA[id].color
	var start := player.global_position - Vector2(0, 6)
	if id == "arcane":
		player.ward_left = SpellBook.ward_time(rank)
		player.queue_redraw()
		Fx.ring(player.get_parent(), start, color, 38.0)
		return
	var foes: Array[Enemy] = []
	for area in player.get_tree().get_nodes_in_group("enemy_body"):
		var enemy := area.get_parent() as Enemy
		if enemy == null or enemy.dead:
			continue
		if enemy is Boss and (not enemy.active or enemy.intangible or enemy.is_transforming()):
			continue
		foes.append(enemy)
	var target := nearest(player, foes, start, REACH, true)
	if target == null:
		var end := start + Vector2(player.facing * REACH, 0)
		var hit := obstruction(player, start, end)
		trail(player, start, hit.get("position", end), id)
		return
	var point := aim_point(target)
	trail(player, start, point, id)
	var damage := SpellBook.power(id, rank)
	var hp_before := target.hp
	target.take_damage(damage, start, 75.0, id)
	foes.erase(target)
	match id:
		"fire":
			Fx.ring(player.get_parent(), point, color, BLAST_RADIUS)
			for other in foes:
				var other_pos := aim_point(other)
				if point.distance_squared_to(other_pos) <= BLAST_RADIUS * BLAST_RADIUS and obstruction(player, point, other_pos).is_empty():
					other.take_damage(damage, point, 75.0, id)
		"ice":
			if target.hp < hp_before and not target.dead and not target is Boss:
				target.freeze(SpellBook.freeze_time(rank))
		"lightning":
			for jump in rank:
				var next := nearest(player, foes, point, CHAIN_REACH, false)
				if next == null:
					break
				var next_pos := aim_point(next)
				trail(player, point, next_pos, id)
				next.take_damage(damage, point, 40.0, id)
				foes.erase(next)
				point = next_pos

static func trail(player: Player, start: Vector2, end: Vector2, id: String) -> void:
	var line := Line2D.new()
	var span := end - start
	var side := span.normalized().orthogonal()
	line.add_point(Vector2.ZERO)
	if id == "lightning":
		for i in range(1, 8):
			line.add_point(span * (i / 8.0) + side * (9.0 if i % 2 == 0 else -7.0))
	elif id == "fire":
		line.add_point(span * 0.5 + side * 5.0)
	line.add_point(span)
	line.width = 3.0 if id == "lightning" else 6.0
	line.default_color = SpellBook.DATA[id].color
	line.z_index = 12
	player.get_parent().add_child(line)
	line.global_position = start
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.22)
	tw.tween_callback(line.queue_free)
	if id == "ice":
		for direction in [1, -1]:
			var shard := Line2D.new()
			shard.width = 2.0
			shard.default_color = Color("d6fcff")
			var tip := span.normalized()
			shard.points = PackedVector2Array([span - tip * 36.0 + side * direction * 7.0, span - tip * 20.0 + side * direction * 10.0, span])
			line.add_child(shard)
	Fx.burst(player.get_parent(), end, line.default_color, 4 if GameState.quality == 1 else 9, 110.0, 0.28)
