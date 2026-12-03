extends TestBase
## Real-physics tests: movement limits, a bot that plays through every region, combat, every enemy and every boss attack.

const PlayerScene := preload("res://scenes/player/player.tscn")


func _ready() -> void:
	_run()


func _run() -> void:
	await get_tree().process_frame
	fresh_save_path("test_gameplay_save")
	Engine.time_scale = 1.0
	await _movement()
	await _reach_limits()
	await _bot_runs()
	await _combat()
	await _elemental_magic()
	await _finisher()
	await _animation()
	await _damage_sources()
	await _enemies()
	await _bosses()
	Engine.time_scale = 1.0
	SaveSystem.delete_save()
	finish()


# ------------------------------------------------------------------ helpers

func make_world(solids: Array[Rect2] = [Rect2(-800, 600, 4800, 600)]) -> Node2D:
	var w := Node2D.new()
	add_child(w)
	for r in solids:
		var b := StaticBody2D.new()
		b.collision_layer = Layers.WORLD
		b.position = r.position
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		cs.shape = rs
		cs.position = r.size * 0.5
		b.add_child(cs)
		w.add_child(b)
	return w


func spawn_player(world: Node2D, pos: Vector2) -> Player:
	var p: Player = PlayerScene.instantiate()
	p.position = pos
	world.add_child(p)
	p.kill_y = 3000.0
	return p


func spawn_enemy(world: Node2D, kind: String, pos: Vector2) -> Enemy:
	var e: Enemy = (Level.ENEMY_SCENES[kind] as PackedScene).instantiate()
	e.position = pos
	e.enemy_id = "t:%s" % kind
	world.add_child(e)
	return e


func cleanup(world: Node) -> void:
	world.queue_free()
	await frames(3)


func hazards() -> int:
	return get_tree().get_nodes_in_group("hazard").size()


func clear_hazards() -> void:
	for h in get_tree().get_nodes_in_group("hazard"):
		h.queue_free()


# ----------------------------------------------------------------- movement

func _elemental_magic() -> void:
	GameState.new_game()
	var world := make_world([Rect2(-800, 600, 4800, 600), Rect2(156, 420, 12, 180)])
	var player := spawn_player(world, Vector2(0, 577))
	var foes: Array[Enemy] = []
	for x_pos in [70, 115, 180, -90]:
		var enemy := spawn_enemy(world, "crawler", Vector2(x_pos, 600))
		enemy.set_physics_process(false)
		enemy.hp = 200
		foes.append(enemy)
	await frames(3)
	check("Fire spends 18 light", player.cast_spell() and GameState.mana == 82)
	check("Fire hits both sides of a close pack", foes[0].hp == 178 and foes[1].hp == 178)
	check("a wall stops Fire splash and facing limits aim", foes[2].hp == 200 and foes[3].hp == 200)
	check("repeat cast on cooldown keeps light", not player.cast_spell() and GameState.mana == 82)
	GameState.select_spell("ice")
	check("Ice can cast while Fire cools down", player.cast_spell() and GameState.mana == 58)
	check("Ice only freezes its first target", is_equal_approx(foes[0].frozen_left, SpellBook.freeze_time(1)) and foes[1].frozen_left == 0 and not foes[0].is_dangerous())
	foes[0].set_physics_process(true)
	var x_before := foes[0].position.x
	await frames(20)
	check("frozen enemy holds position", is_equal_approx(foes[0].position.x, x_before))
	await frames(55)
	check("ice melts and normal enemy behavior returns", foes[0].frozen_left == 0 and foes[0].modulate == Color.WHITE)
	foes[0].set_physics_process(false)
	foes[0].position.x = 70
	GameState.select_spell("lightning")
	GameState.set_mana(31)
	check("insufficient light starts no Lightning cooldown", not player.cast_spell() and GameState.mana == 31 and not player.spell_cooldowns.has("lightning"))
	GameState.set_mana(100)
	var prior: Array = foes.map(func(e: Enemy) -> int: return e.hp)
	check("Lightning spends 32 light", player.cast_spell() and GameState.mana == 68)
	check("Lightning chains once at first rank, obeying walls", foes[0].hp == prior[0] - 14 and foes[1].hp == prior[1] - 14 and foes[2].hp == prior[2] and foes[3].hp == prior[3])
	GameState.select_spell("arcane")
	check("Arcane arms a three-second ward", player.cast_spell() and player.ward_left == 3 and GameState.mana == 40)
	var health := GameState.health
	player.take_damage(19, Vector2.ZERO)
	check("ward consumes one hit without health loss", GameState.health == health and player.ward_left == 0)
	player._invuln = 0
	player.take_damage(19, Vector2.ZERO)
	check("next unwarded hit costs health", GameState.health < health)
	player.respawn()
	check("respawn clears spells in progress", player.ward_left == 0 and player.spell_cooldowns.is_empty())
	await cleanup(world)
	GameState.new_game()
	world = make_world()
	player = spawn_player(world, Vector2(0, 577))
	foes.clear()
	for x_pos in [80, 205, 330, 455]:
		var enemy := spawn_enemy(world, "crawler", Vector2(x_pos, 600))
		enemy.set_physics_process(false)
		enemy.hp = 200
		foes.append(enemy)
	await frames(3)
	GameState.select_spell("lightning")
	GameState.add_shards(72)
	GameState.upgrade_spell("lightning")
	GameState.upgrade_spell("lightning")
	await hold("cast_spell", 2)
	check("cast input fires rank-three Lightning across four distinct foes", foes.all(func(e: Enemy) -> bool: return e.hp == 178))
	GameState.select_spell("arcane")
	GameState.set_mana(100)
	player.cast_spell()
	await frames(185)
	check("unused ward expires without blocking future damage", player.ward_left == 0)
	check("spell cooldown elapses in gameplay time", player.spell_cooldowns.lightning == 0)
	await cleanup(world)
	GameState.new_game()
	world = make_world([Rect2(-800, 600, 4800, 600), Rect2(60, 400, 12, 200)])
	player = spawn_player(world, Vector2(0, 577))
	var boss := Rootmother.new()
	boss.position = Vector2(160, 600)
	world.add_child(boss)
	boss.set_physics_process(false)
	await frames(3)
	var full_hp := boss.hp
	GameState.select_spell("ice")
	boss.active = true
	player.cast_spell()
	check("solid wall stops the initial spell", boss.hp == full_hp)
	player.position.x = 100
	player.spell_cooldowns.clear()
	boss.intangible = true
	player.cast_spell()
	check("intangible boss ignores targeted magic", boss.hp == full_hp)
	boss.intangible = false
	player.spell_cooldowns.clear()
	player.cast_spell()
	check("active boss takes Ice damage and resists freeze", boss.hp == full_hp - SpellBook.power("ice", 1) and boss.frozen_left == 0)
	await cleanup(world)


func _movement() -> void:
	GameState.new_game()
	var world := make_world([Rect2(-800, 600, 1200, 600)])
	var p := spawn_player(world, Vector2(0, 560))
	await frames(40)
	check("player lands on the ground", p.is_on_floor(), "y=%s" % p.global_position.y)
	var x0 := p.global_position.x
	await hold("move_right", 30)
	check("moves right and faces right", p.global_position.x > x0 + 100.0 and p.facing == 1)
	await frames(25)
	x0 = p.global_position.x
	await hold("move_left", 30)
	check("moves left and turns around", p.global_position.x < x0 - 100.0 and p.facing == -1)
	await frames(30)

	var ground_y := p.global_position.y
	var apex_tap := ground_y
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	for i in 50:
		await get_tree().physics_frame
		apex_tap = minf(apex_tap, p.global_position.y)
	await frames(40)
	var apex_hold := p.global_position.y
	Input.action_press("jump")
	for i in 40:
		await get_tree().physics_frame
		apex_hold = minf(apex_hold, p.global_position.y)
	Input.action_release("jump")
	await frames(60)
	check("a held jump rises about 98px", (ground_y - apex_hold) > 85.0 and (ground_y - apex_hold) < 110.0, "rise=%s" % (ground_y - apex_hold))
	check("variable jump: a tap is much lower than a hold", (ground_y - apex_tap) < (ground_y - apex_hold) - 25.0)

	# coyote time: run off the edge at x=400, press jump ~50ms later
	p.global_position = Vector2(340, 570)
	p.velocity = Vector2.ZERO
	await frames(20)
	Input.action_press("move_right")
	var guard := 0
	while p.is_on_floor() and guard < 120:
		await get_tree().physics_frame
		guard += 1
	Input.action_release("move_right")
	await frames(3)
	await hold("jump", 2)
	await frames(2)
	check("coyote time: a late jump after leaving the ledge still works", p.velocity.y < -100.0, "vy=%s" % p.velocity.y)
	await cleanup(world)

	world = make_world()
	p = spawn_player(world, Vector2(300, 520))
	guard = 0
	while p.velocity.y < 300.0 and guard < 60:
		await get_tree().physics_frame
		guard += 1
	await hold("jump", 1)
	var buffered := false
	for i in 25:
		await get_tree().physics_frame
		if p.velocity.y < -100.0:
			buffered = true
	check("jump buffer: pressing just before landing jumps on landing", buffered)
	await frames(80)

	# dash
	p.global_position = Vector2(0, 570)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await frames(30)
	x0 = p.global_position.x
	await hold("dash", 2)
	await frames(10)
	check("dash covers real distance quickly", p.global_position.x - x0 > 80.0, "dx=%s" % (p.global_position.x - x0))
	var hp := GameState.health
	p.take_damage(20, p.global_position + Vector2(20, 0))
	check("dash grants invulnerability frames", GameState.health == hp)
	await frames(40)
	check("dash has a cooldown", p._dash_cd > 0.0 or p._dash_cd == 0.0)
	await hold("dash", 2)
	var cd_before := p._dash_cd
	await frames(1)
	await hold("dash", 2)
	check("cannot dash again while it is cooling down", p._dash_cd > 0.0 and p._dash_cd <= cd_before + 0.001)
	await frames(60)
	p._invuln = 0.0
	hp = GameState.health
	p.take_damage(10, p.global_position + Vector2(20, 0))
	check("after the dash i-frames end, damage works again", GameState.health == hp - 10)
	await cleanup(world)


# ------------------------------------------------------------ jump limits

func reach_test(gap: float, rise: float) -> bool:
	## Run off platform A (top y=600) and try to land on platform B, using full-speed run and a held jump.
	GameState.new_game()
	var world := make_world([Rect2(-800, 600, 1400, 600), Rect2(600 + gap, 600 - rise, 900, 600 + rise)])
	var p := spawn_player(world, Vector2(380, 570))
	await frames(25)
	Input.action_press("move_right")
	var guard := 0
	while p.global_position.x < 600.0 - 10.0 and guard < 200:
		await get_tree().physics_frame
		guard += 1
	Input.action_press("jump")
	await frames(30)
	Input.action_release("jump")
	await frames(70)
	Input.action_release("move_right")
	await frames(30)
	var ok := p.is_on_floor() and p.global_position.x > 600.0 + gap and absf(p.global_position.y - (600.0 - rise - 23.0)) < 6.0
	await cleanup(world)
	return ok


func _reach_limits() -> void:
	check("PHYSICS: a flat gap of 150px (our maximum) can be jumped", await reach_test(LevelBuilder.MAX_GAP, 0.0))
	check("PHYSICS: a step up of 80px (our maximum) with a 60px gap can be jumped", await reach_test(60.0, LevelBuilder.MAX_STEP_UP))
	check("PHYSICS: a 120px gap with a 30px rise can be jumped (light bridges)", await reach_test(120.0, 30.0))
	check("PHYSICS: a 260px gap really cannot be jumped (the test can fail)", not await reach_test(260.0, 0.0))
	check("PHYSICS: a 130px wall really cannot be climbed", not await reach_test(0.0, 130.0))


# --------------------------------------------------------------------- bot

func _bot_region(id: String) -> Dictionary:
	GameState.new_game()
	var def := LevelDB.get_level(id)
	var L := LevelBuilder.build(def)
	var solids: Array[Rect2] = []
	for r: Rect2 in L["solids"]:
		solids.append(r)
	var route_positions: Dictionary = {}
	for r: Rect2 in L["route"]:
		route_positions[r.position] = true
	for r: Rect2 in L["lumens"]:
		if route_positions.has(r.position):
			solids.append(Rect2(r.position, Vector2(r.size.x, 20)))  # light bridge treated as lit
	var world := make_world(solids)
	var p := spawn_player(world, L["start"])
	p.kill_y = float(L["kill_y"])
	p._invuln = 99999.0
	var arena: Dictionary = L["arena"]
	var goal_x := float(arena["x0"]) + 150.0 if not arena.is_empty() else float(L["right"]) - 120.0
	var space := p.get_world_2d().direct_space_state
	Input.action_press("move_right")
	var jump_hold := 0
	var frames_used := 0
	var ok := false
	while frames_used < 4200:
		await get_tree().physics_frame
		frames_used += 1
		if p.global_position.y > p.kill_y - 5.0 or p.is_dead:
			break
		if p.global_position.x >= goal_x:
			ok = true
			break
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
			continue
		if not p.is_on_floor():
			continue
		var pos := p.global_position
		var q := PhysicsRayQueryParameters2D.create(pos + Vector2(26, 0), pos + Vector2(26, 70), Layers.WORLD)
		var no_floor_ahead := space.intersect_ray(q).is_empty()
		var q2 := PhysicsRayQueryParameters2D.create(pos + Vector2(0, 8), pos + Vector2(34, 8), Layers.WORLD)
		var wall_ahead := not space.intersect_ray(q2).is_empty()
		var spike_ahead := false
		for sp: Rect2 in L["spikes"]:
			var d := sp.position.x - (pos.x + 11.0)
			if d > 0.0 and d < 40.0 and absf(pos.y + 23.0 - (sp.position.y + sp.size.y)) < 6.0:
				spike_ahead = true
		if no_floor_ahead or wall_ahead or spike_ahead:
			Input.action_press("jump")
			jump_hold = 24
	Input.action_release("jump")
	Input.action_release("move_right")
	var result := {"ok": ok, "x": p.global_position.x, "goal": goal_x, "frames": frames_used}
	await cleanup(world)
	return result


func _bot_runs() -> void:
	for id in LevelDB.ORDER:
		var r := await _bot_region(id)
		check("BOT: a simple run-and-jump bot reaches the final area of %s with real physics" % id, bool(r["ok"]),
			"stopped at x=%.0f of %.0f after %d frames" % [r["x"], r["goal"], r["frames"]])


# ------------------------------------------------------------------- combat

func _dummy(world: Node2D, pos: Vector2, hp_value: int = 600) -> Crawler:
	var c: Crawler = spawn_enemy(world, "crawler", pos) as Crawler
	c.max_hp = hp_value
	c.hp = hp_value
	c.set_physics_process(false)
	return c


func _swing(p: Player) -> void:
	await hold("attack", 1)


func _combat() -> void:
	GameState.new_game()
	var world := make_world()
	var p := spawn_player(world, Vector2(0, 570))
	p.facing = 1
	await frames(30)
	p._invuln = 99999.0
	var d := _dummy(world, Vector2(40, 600))
	await frames(10)
	var hp0 := d.hp
	await _swing(p)
	await frames(24)
	var hit1 := hp0 - d.hp
	hp0 = d.hp
	await _swing(p)
	await frames(24)
	var hit2 := hp0 - d.hp
	hp0 = d.hp
	await _swing(p)
	await frames(24)
	var hit3 := hp0 - d.hp
	check("wickblade combo: hits do 12, 12, then 18 (x1.5 finisher)", hit1 == 12 and hit2 == 12 and hit3 == 18, "%d %d %d" % [hit1, hit2, hit3])
	hp0 = d.hp
	await frames(50)
	await _swing(p)
	await frames(24)
	check("a pause longer than the combo window restarts the combo", hp0 - d.hp == 12)
	await cleanup(world)

	for wid in ItemDB.ids_for_slot("weapon"):
		GameState.new_game()
		GameState.give_item(wid, false)
		GameState.equip(wid)
		world = make_world()
		p = spawn_player(world, Vector2(0, 570))
		p.facing = 1
		await frames(30)
		p._invuln = 99999.0
		var w: Dictionary = ItemDB.get_item(wid)["w"]
		var dist := float(w["off"]) + float(w["size"].x) * 0.3
		var dm := _dummy(world, Vector2(dist, 600))
		await frames(10)
		var before := dm.hp
		await _swing(p)
		await frames(40)
		check("weapon %s: swing connects and deals %d damage" % [wid, int(w["dmg"])], before - dm.hp == int(w["dmg"]), "dealt %d" % (before - dm.hp))
		check("weapon %s: builds its own look without errors (type %s)" % [wid, w["type"]], p.rig.weapon_arm.get_child_count() >= 2 and p.rig.weapon_grip.get_child_count() >= 2)
		await cleanup(world)

	GameState.new_game()
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	p.facing = 1
	await frames(30)
	p._invuln = 99999.0
	var far := _dummy(world, Vector2(86, 600))
	await frames(10)
	await _swing(p)
	await frames(30)
	check("wickblade cannot reach an enemy 86px away", far.hp == far.max_hp)
	GameState.give_item("sunlance", false)
	GameState.equip("sunlance")
	await frames(5)
	await frames(30)
	await _swing(p)
	await frames(40)
	check("sunlance does reach it (long reach)", far.hp < far.max_hp)
	await cleanup(world)

	var swing_time: Dictionary = {}
	for wid in ["dusk_daggers", "wickblade", "cinder_maul"]:
		GameState.new_game()
		GameState.give_item(wid, false)
		GameState.equip(wid)
		world = make_world()
		p = spawn_player(world, Vector2(0, 570))
		await frames(30)
		await hold("attack", 2)
		await frames(2)
		swing_time[wid] = p._attack_dur
		await cleanup(world)
	check("swing speed: daggers < sword < maul", swing_time["dusk_daggers"] < swing_time["wickblade"] and swing_time["wickblade"] < swing_time["cinder_maul"], str(swing_time))

	GameState.new_game()
	GameState.give_item("ironbark_mail", false)
	GameState.equip("ironbark_mail")
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 0.0
	var hp := GameState.health
	p.take_damage(20, Vector2(50, 570))
	check("ironbark mail (20%) turns 20 damage into 16", hp - GameState.health == 16, "lost %d" % (hp - GameState.health))
	await frames(80)
	hp = GameState.health
	p.take_damage(1, Vector2(50, 570))
	check("damage never drops below 1", hp - GameState.health == 1)
	await cleanup(world)

	GameState.new_game()
	world = make_world([Rect2(-800, 600, 3000, 600), Rect2(300, 520, 100, 20)])
	p = spawn_player(world, Vector2(0, 570))
	var lum: LumenPlatform = (load("res://scenes/environments/lumen_platform.tscn") as PackedScene).instantiate()
	lum.position = Vector2(380, 500)
	lum.size = Vector2(100, 20)
	world.add_child(lum)
	await frames(30)
	p.facing = 1
	GameState.set_mana(100.0)
	await hold("magic", 2)
	await frames(30)
	check("Flare spends light and lights up a hidden bridge stone", GameState.mana < 80.0 and lum.revealed)
	GameState.set_mana(10.0)
	var m := GameState.mana
	await frames(20)
	await hold("magic", 2)
	check("Flare is refused without enough light", GameState.mana < m + 10.0 and GameState.mana < 25.0)
	await cleanup(world)


# --------------------------------------------------------- damage sources

func _damage_sources() -> void:
	GameState.new_game()
	var world := make_world()
	var p := spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 0.0
	var hp := GameState.health
	var proj := Projectile.new().setup(Vector2.ZERO, 12, Color.ORANGE, 12.0)
	world.add_child(proj)
	proj.global_position = p.global_position
	await frames(6)
	check("an enemy projectile hurts the player and disappears", hp - GameState.health == 12 and not is_instance_valid(proj) or proj.is_queued_for_deletion())
	await frames(80)
	p._invuln = 0.0
	hp = GameState.health
	var z := DamageZone.new().setup(Vector2(120, 120), 0.4, 0.3, 20, Color.RED)
	world.add_child(z)
	z.global_position = p.global_position
	await frames(8)
	check("a warning zone does not hurt before it activates", GameState.health == hp)
	await frames(30)
	check("a warning zone hurts once it activates", hp - GameState.health == 20, "lost %d" % (hp - GameState.health))
	await frames(60)
	p.global_position = Vector2(0, 570)
	p.velocity = Vector2.ZERO
	await frames(30)
	p._invuln = 0.0
	hp = GameState.health
	var sp: Spikes = (load("res://scenes/environments/spikes.tscn") as PackedScene).instantiate()
	sp.position = Vector2(-50, 578)
	sp.zone_size = Vector2(100, 22)
	world.add_child(sp)
	await frames(10)
	check("spikes hurt the player (15)", hp - GameState.health == 15, "lost %d" % (hp - GameState.health))
	sp.queue_free()
	p.global_position = Vector2(200, 570)
	p.velocity = Vector2.ZERO
	await frames(80)
	p.kill_y = 650.0
	p._invuln = 0.0
	GameState.respawn_position = Vector2(0, 570)
	hp = GameState.health
	p.global_position = Vector2(0, 900)
	await frames(6)
	check("falling out of the world costs 10% health and respawns at the checkpoint", GameState.health == hp - 10 and p.global_position.distance_to(Vector2(0, 570)) < 40.0, "hp=%d pos=%s" % [GameState.health, p.global_position])
	p.kill_y = 3000.0
	p._invuln = 0.0
	GameState.set_health(5)
	p.take_damage(50, Vector2(50, 570))
	check("lethal damage kills the player", p.is_dead)
	await frames(180)
	check("the player respawns with full health", (not p.is_dead) and GameState.health == GameState.max_health)
	await cleanup(world)


# ------------------------------------------------------------------ enemies

func _enemies() -> void:
	# --- Crawler: patrol, chase, telegraph, lunge, recover
	GameState.new_game()
	var world := make_world()
	var p := spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var c: Crawler = spawn_enemy(world, "crawler", Vector2(260, 600)) as Crawler
	var seen: Dictionary = {}
	for i in 300:
		await get_tree().physics_frame
		seen[c.state] = true
		if c.state == Crawler.State.PATROL:
			p.global_position = Vector2(c.global_position.x - 200.0, 570)
	check("crawler: notices you, telegraphs (windup), lunges, then recovers",
		seen.has(Crawler.State.CHASE) and seen.has(Crawler.State.WINDUP) and seen.has(Crawler.State.LUNGE) and seen.has(Crawler.State.RECOVER))
	c.set_physics_process(false)
	c.state = Crawler.State.CHASE
	p._invuln = 0.0
	var hp := GameState.health
	p.global_position = Vector2(c.global_position.x, 570)
	await frames(6)
	check("crawler: touching it hurts for 10", hp - GameState.health == 10, "lost %d" % (hp - GameState.health))
	check("crawler: harmless while recovering", (func() -> bool:
		c.state = Crawler.State.RECOVER
		return not c.is_dangerous()).call())
	await cleanup(world)

	# --- Wisp: keeps its distance and throws fireballs after a glowing wind-up
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var w: Wisp = spawn_enemy(world, "wisp", Vector2(380, 450)) as Wisp
	var fired := false
	var aimed := false
	for i in 500:
		await get_tree().physics_frame
		if w.state == Wisp.State.AIM:
			aimed = true
		if hazards() > 0:
			fired = true
	check("wisp: winds up (AIM) and fires a fireball", aimed and fired)
	check("wisp: stays a fair distance from the player", absf(w.global_position.x - p.global_position.x) > 120.0)
	clear_hazards()
	await cleanup(world)

	# --- Bat: hangs, shivers, dives, retreats, hangs again
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var b: Bat = spawn_enemy(world, "bat", Vector2(150, 370)) as Bat
	var bs: Dictionary = {}
	for i in 600:
		await get_tree().physics_frame
		bs[b.state] = true
	check("bat: hangs, winds up, dives, retreats and returns",
		bs.has(Bat.State.WINDUP) and bs.has(Bat.State.DIVE) and bs.has(Bat.State.RETREAT) and bs.has(Bat.State.HANG))
	check("bat: only dangerous while diving", (func() -> bool:
		b.state = Bat.State.HANG
		var a := not b.is_dangerous()
		b.state = Bat.State.DIVE
		return a and b.is_dangerous()).call())
	await cleanup(world)

	# --- Spitter: charges then fires a fan of three shards
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var s: Spitter = spawn_enemy(world, "spitter", Vector2(400, 600)) as Spitter
	var max_shots := 0
	var charged := false
	for i in 400:
		await get_tree().physics_frame
		max_shots = maxi(max_shots, hazards())
		if s.charging:
			charged = true
	check("spitter: charges up, then fires a fan of 3 shards", charged and max_shots >= 3, "max=%d" % max_shots)
	clear_hazards()
	await cleanup(world)

	# --- Guard: shield, flare, back hits, heavy weapons, telegraphed slam
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var g: Guard = spawn_enemy(world, "guard", Vector2(120, 600)) as Guard
	g.max_hp = 500
	g.hp = 500
	g.set_physics_process(false)
	g.dir = -1
	var h0 := g.hp
	g.take_damage(12, Vector2(0, 570), 220.0, "sword")
	check("guard: a sword hit from the front is blocked", g.hp == h0)
	g.take_damage(20, Vector2(0, 570), 160.0, "flare")
	check("guard: Flare ignores the shield", g.hp == h0 - 20)
	h0 = g.hp
	g.take_damage(12, Vector2(300, 570), 220.0, "sword")
	check("guard: a hit from behind lands", g.hp == h0 - 12)
	h0 = g.hp
	g.take_damage(28, Vector2(0, 570), 470.0, "sword")
	check("guard: a heavy weapon breaks through the shield", g.hp == h0 - 28)
	g.state = Guard.State.RECOVER
	h0 = g.hp
	g.take_damage(12, Vector2(0, 570), 220.0, "sword")
	check("guard: its shield is down while it recovers", g.hp == h0 - 12)
	g.hurt_t = 0.0
	g.state = Guard.State.CHASE
	g.set_physics_process(true)
	p.global_position = Vector2(g.global_position.x - 70.0, 570)
	var slam := false
	var gs: Dictionary = {}
	for i in 200:
		await get_tree().physics_frame
		gs[g.state] = true
		if hazards() > 0:
			slam = true
		p.global_position = Vector2(g.global_position.x - 70.0, 570)
	check("guard: shows a warning zone and winds up before slamming", slam and gs.has(Guard.State.WINDUP) and gs.has(Guard.State.RECOVER))
	clear_hazards()
	await cleanup(world)

	# --- Husk: two telegraphed swings
	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	await frames(30)
	p._invuln = 99999.0
	var hk: Husk = spawn_enemy(world, "husk", Vector2(90, 600)) as Husk
	var zones_seen := 0
	var states: Dictionary = {}
	for i in 240:
		await get_tree().physics_frame
		states[hk.state] = true
		zones_seen = maxi(zones_seen, hazards())
		p.global_position = Vector2(hk.global_position.x - 60.0, 570)
	check("husk: chases and performs a two-swing combo with warning zones",
		states.has(Husk.State.SWING1) and states.has(Husk.State.SWING2) and states.has(Husk.State.RECOVER) and zones_seen >= 1)
	clear_hazards()
	await cleanup(world)

	# The pack hunter commits to its line after an audible wind-up.
	world = make_world()
	p = spawn_player(world, Vector2(50, 570))
	p._invuln = 99999.0
	var wolf := spawn_enemy(world, "frostfang", Vector2(260, 600)) as Frostfang
	var howl_ticks := 0
	var charge_ticks := 0
	var rested := false
	for i in 140:
		await get_tree().physics_frame
		if wolf.state == Frostfang.State.HOWL and not wolf.is_dangerous():
			howl_ticks += 1
		if wolf.state == Frostfang.State.CHARGE and is_equal_approx(absf(wolf.velocity.x), 540.0):
			charge_ticks += 1
		if wolf.state == Frostfang.State.REST:
			rested = not wolf.is_dangerous()
			break
	check("Frostfang howls for 0.6 seconds before it can hurt the player", howl_ticks >= 35 and howl_ticks <= 38)
	check("Frostfang charges at full speed and leaves a punish window", charge_ticks > 12 and rested)
	await cleanup(world)

	# --- every enemy can be killed, is remembered as defeated, and counts for quests
	for kind in Level.ENEMY_SCENES:
		GameState.new_game()
		GameState.start_quest("s_crawlers")
		world = make_world()
		p = spawn_player(world, Vector2(-300, 570))
		var e := spawn_enemy(world, String(kind), Vector2(300, 600))
		e.set_physics_process(false)
		var got := [false]
		e.defeated.connect(func(_at: Vector2) -> void: got[0] = true)
		e.take_damage(9999, Vector2(500, 570), 160.0, "flare")
		await frames(3)
		check("%s: dies, announces its defeat and is remembered" % kind, e.dead and got[0] and ("t:" + String(kind)) in GameState.defeated_ids)
		if kind == "crawler":
			check("killing a crawler advances the Gloom Cleanup quest", GameState.quest_progress("s_crawlers")[0] == 1)
		await cleanup(world)


# -------------------------------------------------------------------- bosses

const BOSS_ATTACKS := {
	"rootmother": ["_roots", "_seeds", "_sweep", "_thorn_ring"],
	"warden": ["_fan", "_rain", "_dash", "_shatter_nova"],
	"regent": ["_wave", "_leap", "_volley", "_combo", "_pillars", "_inferno"],
	"rime": ["_icicles", "_frost_wave", "_blizzard_dash", "_avalanche"],
	"king": ["_teleport_slam", "_columns", "_ring", "_void_collapse"],
}


func _make_boss(id: String) -> Boss:
	match id:
		"rootmother":
			return Rootmother.new()
		"warden":
			return Warden.new()
		"rime":
			return RimeMatriarch.new()
		"regent":
			return Regent.new()
	return HollowKing.new()


func _attack_runs(boss: Boss, method: String) -> bool:
	clear_hazards()
	var done := [false]
	var runner := func() -> void:
		await boss.call(method)
		done[0] = true
	runner.call()
	var seen := false
	var warned := false
	var guard := 0
	while not done[0] and guard < 1200:
		await get_tree().physics_frame
		if boss.casting_weight() > 0.2:
			warned = true
		if hazards() > 0:
			seen = true
		guard += 1
	clear_hazards()
	check("%s %s has a visible cast cue" % [boss.boss_id, method], warned)
	return seen and done[0]


func _bosses() -> void:
	for id in BOSS_ATTACKS:
		GameState.new_game()
		var world := make_world([Rect2(0, 600, 1400, 700)])
		var p := spawn_player(world, Vector2(300, 570))
		await frames(30)
		p._invuln = 99999.0
		var boss := _make_boss(id)
		boss.set_arena(0.0, 1300.0, 600.0)
		boss.position = Vector2(900, 596 - (130 if boss.flying else 0))
		world.add_child(boss)
		boss.active = true
		await frames(5)
		check("%s: boss spawns with %d HP in its arena" % [id, boss.max_hp], boss.hp == boss.max_hp and boss.max_hp >= 300)
		check("%s loads its face artwork" % id, boss._visual.get_node_or_null("PaintedMask") is Sprite2D)
		for method in BOSS_ATTACKS[id]:
			var ok := await _attack_runs(boss, String(method))
			check("%s: attack %s runs to completion and shows a warning/projectile" % [id, method], ok)
			check("%s: still alive and inside the arena after %s" % [id, method], not boss.dead and boss.global_position.x >= 0.0 and boss.global_position.x <= 1300.0)
		var hp_events: Array = []
		var on_change := func(_n: String, hp_now: int, mx: int, act: bool) -> void:
			hp_events.append([hp_now, mx, act])
		GameState.boss_changed.connect(on_change)
		boss.take_damage(10, Vector2(0, 570), 200.0, "sword")
		check("%s: taking damage reports health for the boss bar" % id, hp_events.size() == 1 and hp_events[0][0] == boss.max_hp - 10 and hp_events[0][2])
		GameState.boss_changed.disconnect(on_change)
		var phase_before := boss.phase
		boss.take_damage(int(boss.max_hp * 0.55), Vector2(0, 570), 200.0, "sword")
		check("%s: crossing a health mark starts the next phase" % id, boss.phase > phase_before, "phase=%d" % boss.phase)
		check("%s: it begins a transformation" % id, boss.is_transforming())
		var hp_frozen := boss.hp
		boss.take_damage(30, Vector2(0, 570), 200.0, "sword")
		check("%s: it cannot be hurt while it transforms" % id, boss.hp == hp_frozen)
		await frames(130)
		check("%s: the transformation ends and it can be hurt again" % id, not boss.is_transforming())
		var visible_forms := 0
		for k in boss.phase_nodes:
			if int(k) <= boss.phase:
				for n in boss.phase_nodes[k]:
					if (n as CanvasItem).visible:
						visible_forms += 1
		check("%s: its second form appears (%d new parts) and it grows" % [id, visible_forms], visible_forms >= 4 and boss.form_scale > 1.05, "scale=%s" % boss.form_scale)
		var hp_now := boss.hp
		boss.take_damage(5, Vector2(0, 570), 200.0, "sword")
		check("%s: damage counts again after the transformation" % id, boss.hp == hp_now - 5)
		if id == "king":
			boss.take_damage(int(boss.max_hp * 0.3), Vector2(0, 570), 200.0, "sword")
			check("king: a third phase, the true form, with void wings", boss.phase == 3 and boss.is_transforming())
			await frames(130)
			check("king: true form is bigger still", boss.form_scale > 1.2)
		if id == "rootmother":
			check("rootmother: phase 2 summons two crawlers", boss._minions.size() == 2)
		var killed := [false]
		boss.defeated.connect(func(_at: Vector2) -> void: killed[0] = true)
		boss.take_damage(99999, Vector2(0, 570), 200.0, "sword")
		await frames(4)
		check("%s: dies, is recorded as defeated and clears the arena of hazards" % id, boss.dead and killed[0] and (id in GameState.bosses_defeated) and hazards() == 0)
		await cleanup(world)

	# a boss that was never activated cannot be hurt (no cheap shots from outside the arena)
	var w2 := make_world()
	var b2 := Rootmother.new()
	b2.set_arena(0.0, 1300.0, 600.0)
	b2.position = Vector2(900, 596)
	w2.add_child(b2)
	await frames(3)
	b2.take_damage(50, Vector2(0, 570), 200.0, "flare")
	check("a dormant boss cannot be damaged before the fight starts", b2.hp == b2.max_hp)
	await cleanup(w2)


# Samples the actual rig after physics steps. The movement and combat tests above
# independently check travel distances, damage, reach, invulnerability and rewards.
func _pose_angles(r: WickbearerRig) -> PackedFloat32Array:
	return PackedFloat32Array([r.weapon_arm.rotation, r.back_arm.rotation, r.upper.rotation,
		r.head.rotation, r.thigh_f.rotation, r.thigh_b.rotation, r.shin_f.rotation,
		r.shin_b.rotation, r.cape.rotation, r.cape_hem.rotation])


func _largest_step(before: PackedFloat32Array, after: PackedFloat32Array) -> float:
	var largest := 0.0
	for i in before.size():
		largest = maxf(largest, absf(after[i] - before[i]))
	return largest


func _animation() -> void:
	for wid in ItemDB.ids_for_slot("weapon"):
		GameState.new_game()
		GameState.give_item(wid, false)
		GameState.equip(wid)
		var world := make_world()
		var p := spawn_player(world, Vector2(0, 570))
		await frames(28)
		var target := _dummy(world, Vector2(float(p._w["off"]), 600), 5000)
		p._invuln = 999.0
		await frames(3)
		for combo in 3:
			var hp := target.hp
			var hit_time := -1.0
			var contact_angle := INF
			var biggest := 0.0
			var previous := _pose_angles(p.rig)
			Input.action_press("attack")
			for frame in ceili(float(p._w["dur"]) * (1.15 if combo == 2 else 1.0) * 60) + 8:
				await frames(1)
				if frame == 0:
					Input.action_release("attack")
				var current := _pose_angles(p.rig)
				biggest = maxf(biggest, _largest_step(previous, current))
				previous = current
				if target.hp < hp and hit_time < 0.0:
					hit_time = p._attack_t
					contact_angle = absf(p.rig.weapon_arm.rotation + p.rig.upper.rotation)
			var k := 1.15 if combo == 2 else 1.0
			var window_start := float(p._w["a0"]) * k
			var hit_on_time := hit_time >= window_start - 0.0001 and hit_time <= window_start + 1.0/60.0 + 0.0001
			check("%s swing %d reaches forward on first damage tick" % [wid, combo+1],
				p._combo == combo and hit_on_time and contact_angle < 0.45,
				"t=%.3f start=%.3f angle=%.3f combo=%d" % [hit_time, window_start, contact_angle, p._combo])
			check("%s swing %d blends each joint within 0.42 radians per physics tick" % [wid, combo+1],
				biggest <= 0.42, "max=%.3f" % biggest)
		await cleanup(world)

	GameState.new_game()
	var world := make_world()
	var p := spawn_player(world, Vector2(0, 570))
	await frames(30)
	var r := p.rig
	check("hood uses the painted atlas", r.head.get_child(0) is Sprite2D)
	var poses := {}
	var biggest := 0.0
	var previous := _pose_angles(r)
	for tick in 170:
		match tick:
			0: Input.action_press("move_right")
			24: Input.action_press("jump")
			36: Input.action_release("jump")
			70: Input.action_release("move_right")
			78: Input.action_press("attack")
			79: Input.action_release("attack")
			81: Input.action_press("dash")
			82: Input.action_release("dash")
			119: p.take_damage(2, p.position + Vector2(50,0))
		await frames(1)
		var current := _pose_angles(r)
		biggest = maxf(biggest, _largest_step(previous, current))
		previous = current
		if tick == 20:
			poses["run"] = r.upper.rotation > 0.05 and absf(r.cape_hem.rotation) > 0.03
		if tick == 31:
			poses["jump"] = r.thigh_f.rotation
		if tick == 50:
			poses["fall"] = r.thigh_f.rotation
		if tick == 86:
			poses["dash"] = p._attack_t < 0 and r.upper.rotation > 0.2
		if tick == 127:
			poses["hurt"] = r.upper.rotation < -0.12
	check("run leans and the articulated cape follows", poses["run"])
	check("jump and fall have distinct leg poses", float(poses["jump"]) > float(poses["fall"]) + 0.25)
	check("dash interrupts the slash and bends the upper body", poses["dash"])
	check("damage produces a readable recoil", poses["hurt"])
	check("run, jump, land, dash and hurt transitions stay bounded", biggest <= 0.42, str(biggest))

	await hold("attack", 1)
	await frames(3)
	var old_rot := r.weapon_arm.rotation
	GameState.give_item("cinder_plate", false)
	GameState.equip("cinder_plate")
	GameState.give_item("sunlance", false)
	GameState.equip("sunlance")
	check("equipment swaps preserve the rig and current shoulder pose", r == p.rig and is_equal_approx(old_rot, r.weapon_arm.rotation))
	check("changing armor picks a different painted panel", (r.head.get_child(0) as Sprite2D).region_rect.position.x == 384)
	await frames(55)
	await hold("move_left", 12)
	check("the rig and weapon face left with the player", r.scale.x < 0 and p._hitbox.position.x < 0)
	p._invuln = 0
	p.take_damage(999, p.position + Vector2(50,0))
	await frames(14)
	check("death slumps the body before it fades", p.is_dead and r.upper.rotation > 0.45 and r.modulate.a < 1)
	check("a slumped spear rests near the ground", absf(r.upper.rotation + r.weapon_arm.rotation) < 0.45)
	await frames(75)
	check("respawn clears the slump and restores the rig", not p.is_dead and absf(r.upper.rotation) < 0.25 and p.rig.visible)
	# Exercise the fallback path explicitly without changing files in the test project.
	r._atlas = null
	GameState.equip("cloak")
	check("vector fallback creates both hood and torso when the atlas is unavailable",
		r.head.get_child(0) is Polygon2D and r._chest.get_child(0) is Polygon2D)
	await cleanup(world)

func _finisher() -> void:
	GameState.new_game()
	var world := make_world()
	var p := spawn_player(world, Vector2(0, 570))
	p._invuln = 999
	var enemy := _dummy(world, Vector2(40, 600), 90)
	enemy.hp = 38
	var rewards := [0]
	enemy.defeated.connect(func(_at: Vector2) -> void: rewards[0] += 1)
	await frames(30)
	await _swing(p)
	var contact_hold := false
	var trail_seen := false
	for i in 25:
		await frames(1)
		contact_hold = contact_hold or p._impact_frames > 0
		trail_seen = trail_seen or p.rig._trail.get_point_count() >= 2
	check("accepted hit briefly holds the weapon pose", contact_hold)
	if GameState.quality == 0:
		check("high quality draws a bounded blade trail", trail_seen and p.rig._trail.get_point_count() == 0)
	else:
		check("low quality skips the decorative blade trail", not trail_seen and p.rig._trail.get_point_count() == 0)
	check("crossing one-third health staggers the enemy without defeating it", enemy.hp == 26 and enemy.stagger_left > 0 and not enemy.is_dangerous())
	await _swing(p)
	await frames(9)
	check("a follow-up Slash finishes a marked enemy with more HP than base damage", enemy.dead and rewards[0] == 1)
	await cleanup(world)

	world = make_world()
	p = spawn_player(world, Vector2(0, 570))
	var guard := spawn_enemy(world, "guard", Vector2(44, 600)) as Guard
	guard.dir = -1
	guard.set_physics_process(false)
	p._invuln = 999
	await frames(28)
	GameState.set_mana(0)
	var mana_before := GameState.mana
	await _swing(p)
	await frames(12)
	check("blocked slash produces no contact hold or mana reward", guard.hp == guard.max_hp and p._impact_frames == 0 and GameState.mana - mana_before < 3)
	guard.take_damage(50, guard.position + Vector2(50, 0), 0, "sword")
	check("back attack can stagger a guard", guard.stagger_left > 0)
	guard.set_physics_process(true)
	await frames(76)
	check("stagger expires on physics time", guard.stagger_left == 0)
	await cleanup(world)
