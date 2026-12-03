extends TestBase
## Integration tests through the real scenes: menu, intro, every region, NPCs, chests, checkpoints,
## a full boss fight, death during a boss fight, resuming a save, graphics quality and the ending.

const MENU := "res://scenes/main_menu/main_menu.tscn"


func _ready() -> void:
	_run()


func _run() -> void:
	await get_tree().process_frame
	fresh_save_path("test_flow_save")
	await _menu_to_game()
	await _every_region_loads()
	await _cache_shaft()
	await _bell_pass()
	await _meridian_walk()
	await _spell_controls()
	await _wilds_interactions()
	await _boss_fight_and_completion()
	await _death_resets_boss_fight()
	await _resume_from_save()
	await _quality_switch()
	await _ending()
	SaveSystem.delete_save()
	finish()


func _spell_controls() -> void:
	GameState.new_game()
	var previous_mode := GameState.touch_mode
	GameState.touch_mode = 1
	var lv := await load_level("wilds")
	lv.pause_menu.open()
	check("pause menu opens Spells directly", _press_buy(lv.pause_menu, "Spells") and lv.menu_overlay.visible and lv.menu_overlay._tab == "spells")
	var cards := lv.menu_overlay._content.get_child(0)
	check("Arcane equips while the region stays paused", _press_buy(cards.get_child(3), "Equip") and get_tree().paused)
	check("paused spell cannot spend light", not lv.player.cast_spell() and GameState.mana == GameState.max_mana)
	lv.menu_overlay.close_overlay()
	check("closing Spells returns to pause", lv.pause_menu.visible and get_tree().paused)
	lv.pause_menu.close()
	var finger := InputEventScreenTouch.new()
	finger.position = lv.touch._buttons.spell.pos
	finger.index = 4
	finger.pressed = true
	lv.touch._input(finger)
	await frames(2)
	finger.pressed = false
	lv.touch._input(finger)
	check("Arcane touch control raises a ward in the live region", lv.player.ward_left > 0.0 and GameState.mana < 75)
	finger.position = lv.touch._buttons.magic.pos
	finger.pressed = true
	lv.touch._input(finger)
	await frames(2)
	finger.pressed = false
	lv.touch._input(finger)
	check("Flare still fires with Arcane cooling down", lv.player._flare_cd > 0 and lv.player.ward_left > 0 and GameState.mana < 50)
	GameState.touch_mode = previous_mode
	await drop_level(lv)


func load_level(id: String) -> Level:
	var lv := (load(GameState.LEVEL_PATH) as PackedScene).instantiate() as Level
	lv.level_id = id
	add_child(lv)
	await frames(25)
	var levels := get_tree().get_nodes_in_group("level")
	check("only one region exists at a time (%s)" % id, levels.size() == 1, "found %d: %s" % [levels.size(), str(levels.map(func(n: Node) -> String: return String((n as Level).level_id)))])
	return lv


func drop_level(lv: Level) -> void:
	get_tree().paused = false
	lv.queue_free()
	await frames(3)


func talk_through(lv: Level) -> int:
	var n := 0
	while lv.dialogue.visible and n < 40:
		lv.dialogue.advance()
		n += 1
	return n


# ------------------------------------------------------------- menu -> game

func _menu_to_game() -> void:
	var menu: Control = load(MENU).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await frames(10)
	menu._on_new_game()
	await frames(10)
	var slides := get_tree().current_scene
	check("New Game opens the story slides", slides != null and slides.has_method("advance") and slides._slides.size() == StoryDB.INTRO_SLIDES.size())
	check("a new game starts with its two auto quests", GameState.quest_status("m_light") == "active")
	for i in StoryDB.INTRO_SLIDES.size():
		slides.advance()
	await frames(20)
	var lv := get_tree().current_scene as Level
	check("finishing the intro loads Emerald Wilds", lv != null and lv.level_id == "wilds" and GameState.current_level == "wilds")
	if lv != null:
		check("the level has HUD, touch controls, pause, dialogue and gear screens", lv.hud != null and lv.touch != null and lv.pause_menu != null and lv.dialogue != null and lv.menu_overlay != null)
		check("the player starts at the level start", lv.player.global_position.distance_to(lv.layout["start"]) < 60.0)
		lv.pause_menu.open()
		check("pause opens", get_tree().paused and lv.pause_menu.visible)
		lv.pause_menu.open_gear.emit()
		await frames(2)
		check("Gear opens from the pause menu on top of it", lv.menu_overlay.visible)
		lv.menu_overlay.close_overlay()
		check("closing Gear returns to the pause menu (still paused)", get_tree().paused and lv.pause_menu.visible)
		lv.pause_menu._on_map()
		await frames(20)
		var map := get_tree().current_scene
		check("pause > World Map goes to the map and unpauses", map != null and map.get("_cards") != null and not get_tree().paused)
	GameState.new_game()


# ------------------------------------------------------------ all regions

func _every_region_loads() -> void:
	for id in LevelDB.ORDER:
		GameState.new_game()
		var def := LevelDB.get_level(id)
		var L := LevelBuilder.build(def)
		var want_enemies := 0
		var want_npcs := 0
		var want_chests := 0
		for e: Dictionary in L["entities"]:
			match String(e["type"]):
				"enemy":
					want_enemies += 1
				"npc":
					want_npcs += 1
				"chest":
					want_chests += 1
		var lv := await load_level(id)
		var painting := lv.find_child("RegionalPainting", true, false) as TextureRect
		check("region %s displays its own illustrated skyline" % id,
			painting != null and painting.texture.resource_path.ends_with("/%s.webp" % id))
		check("region %s loads: player on the ground and alive" % id, lv.player.is_on_floor() and not lv.player.is_dead, "y=%s" % lv.player.global_position.y)
		check("region %s spawns all %d enemies, %d NPCs and %d chests" % [id, want_enemies, want_npcs, want_chests],
			lv.enemies.size() == want_enemies and get_tree().get_nodes_in_group("interactable").size() == want_npcs + want_chests,
			"enemies=%d interactables=%d" % [lv.enemies.size(), get_tree().get_nodes_in_group("interactable").size()])
		check("region %s has an locked exit before its objective is complete" % id, lv.exit_portal != null and not lv.exit_portal.portal_active)
		check("region %s plays its own music" % id, Sfx._current_music == String(def["music"]), Sfx._current_music)
		check("region %s camera is limited to the level" % id, lv.player.camera.limit_right == int(L["right"]))
		check("region %s has lights in High quality" % id, get_tree().get_nodes_in_group("dyn_light").size() >= 4)
		var music := Sfx._music.stream as AudioStreamWAV
		check("%s music loops over the whole recording" % id, music.loop_mode == AudioStreamWAV.LOOP_FORWARD and music.loop_begin == 0 and absi(music.loop_end - roundi(music.get_length() * music.mix_rate)) <= 1)
		var full_size := painting.texture.get_size()
		GameState.quality = 1
		lv.apply_quality()
		check("%s Low backdrop uses half width and height" % id, painting.texture.get_size() * 2 == full_size)
		check("%s Low keeps the complete regional painting" % id, painting.texture.resource_path.ends_with("/%s_low.webp" % id))
		GameState.quality = 0
		lv.apply_quality()
		check("%s High restores the full illustration" % id, painting.texture.get_size() == full_size)
		await drop_level(lv)


func _temple_lens(lv: Level, index: int) -> SunLens:
	for node in lv.get_children():
		if node is SkyTemple:
			for lens in node.lenses:
				if lens.order == index:
					return lens
	return null


func _fire_at_lens(lv: Level, lens: SunLens, height_offset := 0.0) -> void:
	lv.player.position = lens.global_position + Vector2(-110, -23 + height_offset)
	lv.player.facing = 1
	lv.player.velocity = Vector2.ZERO
	GameState.set_mana(GameState.max_mana)
	await frames(35)
	await hold("magic", 2)
	await frames(28)


func _meridian_walk() -> void:
	GameState.new_game()
	GameState.complete_level("sanctum")
	var layout := LevelBuilder.build(LevelDB.get_level("sky"))
	for e: Dictionary in layout["entities"]:
		if e["type"] == "enemy":
			GameState.defeated_ids.append(e["id"])
	var lv := await load_level("sky")
	var dawn := _temple_lens(lv, 0)
	var dusk := _temple_lens(lv, 2)
	var zenith := _temple_lens(lv, 1)
	if dawn == null or zenith == null or dusk == null:
		check("the temple contains three working lenses", false)
		await drop_level(lv)
		return
	var temple := dawn.get_parent() as SkyTemple
	await _fire_at_lens(lv, zenith)
	check("hitting Zenith first leaves the sequence and exit locked", SkyTemple.progress() == 0 and not lv.exit_portal.portal_active)
	await _fire_at_lens(lv, dawn)
	check("a direct Flare lights Dawn and saves the first step", SkyTemple.progress() == 1 and dawn.lit and SaveSystem.has_save())
	await _fire_at_lens(lv, dusk)
	check("Dusk cannot skip Zenith or erase Dawn", SkyTemple.progress() == 1 and not dusk.lit)
	check("the wind passage sleeps before Zenith", not temple.arches[0].can_interact())
	await _fire_at_lens(lv, zenith)
	check("lighting Zenith wakes both wind arches", SkyTemple.progress() == 2 and temple.arches[0].can_interact() and temple.arches[1].can_interact())
	await drop_level(lv)
	GameState.new_game()
	check("lens progress reloads midway through the puzzle", SaveSystem.load_game() and SkyTemple.progress() == 2)
	lv = await load_level("sky")
	dusk = _temple_lens(lv, 2)
	temple = dusk.get_parent() as SkyTemple
	var near := temple.arches[0]
	var far := temple.arches[1]
	lv.player.position = far.global_position + Vector2(0, -23)
	lv.player.velocity = Vector2.ZERO
	await frames(8)
	await hold("interact", 2)
	await frames(3)
	check("USE at the summit returns the player to the Dusk balcony", lv.player.position.distance_to(near.global_position) < 45.0)
	await _fire_at_lens(lv, dusk, 74.0)
	check("a floor-level bolt passes below the balcony lens", SkyTemple.progress() == 2)
	# Leave the arch on foot and use an ordinary jump to reach the balcony.
	lv.player.position = near.global_position + Vector2(52, -23)
	lv.player.velocity = Vector2.ZERO
	await frames(8)
	Input.action_press("move_right")
	await frames(15)
	await hold("jump", 30)
	Input.action_release("move_right")
	await frames(18)
	check("the Dusk balcony is reachable from the shortcut with movement and jump", lv.player.is_on_floor() and absf(lv.player.position.y + 23.0 - dusk.position.y) < 3.0 and lv.player.position.x < dusk.position.x)
	await hold("magic", 2)
	await frames(28)
	check("the third lens opens the summit exit and awards Dayglass", SkyTemple.progress() == 3 and lv.exit_portal.portal_active and GameState.has_item("dayglass"))
	await _fire_at_lens(lv, dusk)
	check("a second Flare cannot pay the reward again", GameState.inventory.count("dayglass") == 1)
	GameState.equip("dayglass")
	var bridge: LumenPlatform = get_tree().get_first_node_in_group("lumen") as LumenPlatform
	lv.player.position = bridge.position + Vector2(-80, -35)
	lv.player.facing = 1
	lv.player.velocity = Vector2.ZERO
	GameState.set_mana(GameState.max_mana)
	await hold("magic", 2)
	await frames(8)
	check("an equipped Dayglass Flare lights a real bridge for fourteen seconds", bridge.revealed and bridge._timer > 13.7 and bridge._timer <= 14.0)
	lv.player.position = near.global_position + Vector2(0, -23)
	await frames(10)
	await hold("interact", 2)
	await frames(3)
	check("the return arch carries the player to the summit", lv.player.position.distance_to(far.global_position) < 45.0)
	lv.player.position = lv.exit_portal.global_position + Vector2(0, -23)
	await frames(5)
	check("entering the unlocked portal records the temple clear", lv.completed and "sky" in GameState.completed_levels)
	await drop_level(lv)
	GameState.new_game()
	check("the reward, puzzle and shortcut survive a completed save", SaveSystem.load_game() and GameState.has_item("dayglass") and SkyTemple.progress() == 3 and "sky" in GameState.completed_levels)
	lv = await load_level("sky")
	temple = _temple_lens(lv, 0).get_parent() as SkyTemple
	check("return visits restore both arches and the open summit exit", temple.arches[0].can_interact() and temple.arches[1].can_interact() and lv.exit_portal.portal_active)
	await drop_level(lv)


func _bell_pass() -> void:
	GameState.new_game()
	GameState.unlock_level("frost")
	GameState.start_quest("m_rime")
	# Kael can be passed before talking. Wolves already defeated still count.
	GameState.defeated_ids = ["frost:e01", "frost:e02"]
	var lv := await load_level("frost")
	lv.player.position = Vector2(275, 570)
	await frames(12)
	await hold("interact", 2)
	check("Kael can be spoken to on the pass", lv.dialogue.visible)
	talk_through(lv)
	await frames(3)
	check("Kael credits wolves cleared before accepting his quest", GameState.quest_progress("s_wolves") == [2])
	var payout := GameState.shards
	for enemy in lv.enemies:
		if enemy.kind == "frostfang" and GameState.quest_status("s_wolves") == "active":
			enemy.take_damage(9999, lv.player.position)
	check("the wolf contract pays 120 shards", GameState.quest_status("s_wolves") == "done" and GameState.shards == payout + 120)
	var arena: Dictionary = lv.layout["arena"]
	lv.player.position = Vector2(arena["trigger_x"], float(arena["floor_y"]) - 23)
	await frames(8)
	talk_through(lv)
	await frames(3)
	check("the bell pass arena activates the Rime Matriarch", lv.boss is RimeMatriarch and lv.boss.active and lv.boss.hp == 540)
	if lv.boss is RimeMatriarch:
		lv.boss.take_damage(9999, lv.player.position)
		await frames(3)
		check("the bell pass exit opens and the Crown becomes available", lv.exit_portal.portal_active and "sanctum" in GameState.unlocked_levels)
	await drop_level(lv)


func _cache_shaft() -> void:
	GameState.new_game()
	# A returning player may already have cleared the approach and looted an old chest.
	GameState.defeated_ids = ["caverns:e01", "caverns:e02", "caverns:e03"]
	GameState.opened_chests = ["caverns:c01"]
	var lv := await load_level("caverns")
	var chest := _cache_chest(lv)
	check("Caverns adds a fresh cache to an existing progression state", chest != null and not chest.opened)
	if chest == null:
		await drop_level(lv)
		return
	var p := lv.player
	var floor_pos := chest.position
	# Start on the near bank, then use only normal movement, jump and USE.
	p.position = floor_pos + Vector2(-80, -240)
	p.velocity = Vector2.ZERO
	await frames(20)
	var before := GameState.shards
	Input.action_press("move_right")
	for i in 50:
		await get_tree().physics_frame
		if p.position.x >= floor_pos.x - 26.0:
			break
	Input.action_release("move_right")
	await frames(50)
	check("walking off the lip lands safely beside Tam's cache", p.is_on_floor() and absf(p.position.y + 23.0 - floor_pos.y) < 2.0, "player at %s" % p.position)
	check("the descent collects all three named shards", GameState.shards == before + 3)
	await hold("interact", 2)
	check("USE at the bottom awards the cache once", chest.opened and GameState.shards == before + 63)
	# The timber faces are passable from below. Holding right against the wall
	# and jumping three times should land on each shelf and then the far bank.
	Input.action_press("move_right")
	await frames(30)
	for rise in [70, 140, 210]:
		await hold("jump", 32)
		await frames(8)
		check("ordinary jump climbs to %d px above the cache floor" % rise,
			p.is_on_floor() and absf(p.position.y + 23.0 - (floor_pos.y - rise)) < 2.0,
			"player at %s" % p.position)
	Input.action_release("move_right")
	check("the climb rejoins the far bank", p.position.x > floor_pos.x + 88.0)
	var payout := GameState.shards
	check("cache progress saves", SaveSystem.save_game())
	await drop_level(lv)
	GameState.new_game()
	check("cache progress loads with the saved payout", SaveSystem.load_game() and GameState.shards == payout)
	lv = await load_level("caverns")
	chest = _cache_chest(lv)
	check("re-entering restores both old and new opened chests", chest != null and chest.opened and "caverns:c01" in GameState.opened_chests)
	var trail_count := 0
	for child in lv.get_children():
		if child is Shard and child.shard_id.begins_with("caverns:tam_cache:"):
			trail_count += 1
	check("collected cache shards no longer spawn", trail_count == 0)
	await drop_level(lv)


func _cache_chest(lv: Level) -> Chest:
	for child in lv.get_children():
		if child is Chest and child.chest_id == "caverns:tam_cache":
			return child
	return null


# -------------------------------------------------------- wilds interactions

func _wilds_interactions() -> void:
	GameState.new_game()
	var lv := await load_level("wilds")
	var p := lv.player
	p.global_position = Vector2(440, 570)
	p.velocity = Vector2.ZERO
	await frames(12)
	check("walking up to a person makes the USE prompt available", GameState.interact_available)
	await hold("interact", 2)
	await frames(2)
	check("pressing USE starts the conversation and pauses the game", lv.dialogue.visible and get_tree().paused)
	var lines := talk_through(lv)
	await frames(3)
	check("finishing it advances the 'speak with Orla' objective", GameState.quest_progress("m_light")[0] == 1 and lines >= 3)
	check("Orla hands out the Gloom Cleanup quest", GameState.quest_status("s_crawlers") == "active")
	check("Orla opens her shop afterwards", lv.menu_overlay.visible and lv.menu_overlay._tab == "shop")
	GameState.add_shards(400)
	var before := GameState.shards
	var buy := find_button(lv.menu_overlay, "Buy  150")
	check("the shop has a working Buy button for the Leather Vest", buy != null and not buy.disabled)
	if buy:
		buy.pressed.emit()
	check("buying spends shards and equips the better armor", GameState.shards == before - 150 and GameState.equipped["armor"] == "leather_vest")
	lv.menu_overlay.close_overlay()
	await frames(3)
	check("closing the shop unpauses the game", not get_tree().paused)
	await hold("interact", 2)
	await frames(2)
	talk_through(lv)
	await frames(3)
	check("talking again gives the short line, then the shop again", lv.menu_overlay.visible)
	lv.menu_overlay.close_overlay()
	await frames(2)

	var chest: Chest = null
	for n in lv.get_children():
		if n is Chest and (n as Chest).loot == "shards:40":
			chest = n
	check("a chest exists in the first region", chest != null)
	p.global_position = chest.global_position + Vector2(0, -30)
	p.velocity = Vector2.ZERO
	await frames(12)
	var s0 := GameState.shards
	await hold("interact", 2)
	await frames(3)
	check("USE opens the chest: loot, saved as opened, quest progress", chest.opened and GameState.shards == s0 + 40 and chest.chest_id in GameState.opened_chests and GameState.quest_progress("s_hunter")[0] == 1)
	await hold("interact", 2)
	await frames(3)
	check("an opened chest cannot be looted twice", GameState.shards == s0 + 40)

	var secret: Chest = null
	for n in lv.get_children():
		if n is Chest and (n as Chest).loot == "item:sunlance":
			secret = n
	check("the secret chest holds the Sunlance", secret != null)
	secret.interact(p)
	check("opening it gives the Sunlance", GameState.has_item("sunlance"))

	var post: LanternPost = null
	for n in lv.get_children():
		if n is LanternPost and (n as LanternPost).post_id == "wilds:cp1":
			post = n
	GameState.set_health(30)
	p.global_position = post.global_position + Vector2(0, -30)
	p.velocity = Vector2.ZERO
	await frames(10)
	check("a lantern post lights, heals fully, checkpoints and saves", post.active and GameState.health == GameState.max_health
		and GameState.respawn_position.distance_to(post.global_position + Vector2(0, -30)) < 2.0 and SaveSystem.has_save())
	check("lighting the first post completes the first main quest", GameState.quest_status("m_light") == "done" and GameState.quest_status("m_rootmother") == "active")
	await drop_level(lv)

	GameState.new_game()
	lv = await load_level("caverns")
	var lamp_spots: Array[Vector2] = []
	for n in lv.get_children():
		if n is LampPickup:
			lamp_spots.append((n as LampPickup).global_position)
	GameState.start_quest("s_lamps")
	for spot in lamp_spots:
		lv.player.global_position = spot
		lv.player.velocity = Vector2.ZERO
		await frames(8)
	var lamps := lamp_spots.size()
	check("caverns have 3 lamps to find, and picking them up completes the quest", lamps == 3 and GameState.quest_status("s_lamps") == "done")
	await drop_level(lv)


# -------------------------------------------------- boss fight + completion

func _boss_fight_and_completion() -> void:
	GameState.new_game()
	GameState.current_level = "wilds"
	GameState.quest_event("talk", "orla")
	GameState.quest_event("post", "wilds:cp1")
	var lv := await load_level("wilds")
	var p := lv.player
	var arena: Dictionary = lv.layout["arena"]
	p.global_position = Vector2(float(arena["x0"]) - 200.0, float(arena["floor_y"]) - 30.0)
	p.velocity = Vector2.ZERO
	await frames(8)
	check("before the trigger nothing has started", not lv.fight_active and lv.boss == null and not lv._gate.visible)
	p.global_position = Vector2(float(arena["trigger_x"]), float(arena["floor_y"]) - 30.0)
	await frames(8)
	check("crossing into the arena starts the fight: boss, gate, music", lv.fight_active and lv.boss != null and lv._gate.visible and Sfx._current_music == "boss")
	check("the camera locks to the arena", lv.player.camera.limit_left == int(arena["x0"]) and lv.player.camera.limit_right == int(arena["x1"]))
	check("the boss introduces itself in dialogue first (game paused)", lv.dialogue.visible and get_tree().paused and not lv.boss.active)
	talk_through(lv)
	await frames(5)
	check("after the dialogue the boss becomes active", lv.boss.active and not get_tree().paused)
	await frames(100)
	check("the boss fights on its own: it has begun attacking", get_tree().get_nodes_in_group("hazard").size() > 0 or lv.boss._clock > 1.4)
	for h in get_tree().get_nodes_in_group("hazard"):
		h.queue_free()
	var shards_before := GameState.shards
	var boss := lv.boss
	boss.take_damage(99999, p.global_position, 200.0, "sword")
	await frames(30)
	check("beating the boss: gate opens, exit unlocks, fight over", not lv.fight_active and lv.boss_done and not lv._gate.visible and lv.exit_portal.portal_active)
	check("the boss quest completes and unlocks the Glimmerdeep Caverns", GameState.quest_status("m_rootmother") == "done" and "caverns" in GameState.unlocked_levels and GameState.has_item("ironbark_mail"))
	var drops := 0
	for n in lv.get_children():
		if n is Shard:
			drops += 1
	check("the boss drops a shower of shards", drops >= 8)
	lv.player.global_position = lv.exit_portal.global_position + Vector2(0, -30)
	lv.player.velocity = Vector2.ZERO
	await frames(10)
	check("stepping into the open portal clears the region", lv.completed and "wilds" in GameState.completed_levels and get_tree().paused and lv.hud._clear_layer.visible,
		"completed=%s listed=%s paused=%s panel=%s dlg=%s" % [lv.completed, GameState.completed_levels, get_tree().paused, lv.hud._clear_layer.visible, lv.dialogue.visible])
	check("clearing a region saves the game", SaveSystem.has_save())
	lv._after_clear()
	await frames(20)
	var map := get_tree().current_scene
	check("Continue after the clear screen goes to the world map", map != null and map.get("_cards") != null and not get_tree().paused)
	await drop_level(lv)


# ----------------------------------------------- death resets a boss fight

func _death_resets_boss_fight() -> void:
	GameState.new_game()
	var lv := await load_level("caverns")
	var p := lv.player
	var arena: Dictionary = lv.layout["arena"]
	p.global_position = Vector2(float(arena["trigger_x"]), float(arena["floor_y"]) - 30.0)
	await frames(8)
	talk_through(lv)
	await frames(5)
	check("caverns: the Crystal Warden fight starts", lv.fight_active and is_instance_valid(lv.boss) and lv.boss is Warden and lv.boss.active,
		"fight=%s boss=%s paused=%s dlg=%s" % [lv.fight_active, lv.boss, get_tree().paused, lv.dialogue.visible])
	await frames(80)
	GameState.set_health(1)
	p._invuln = 0.0
	GameState.respawn_position = Vector2(float(arena["x0"]) - 300.0, float(arena["floor_y"]) - 30.0)
	p.take_damage(50, p.global_position + Vector2(40, 0))
	await frames(120)
	check("dying during a boss fight resets it: no boss, gate open, hazards cleared, trigger re-armed",
		not lv.fight_active and lv.boss == null and not lv._gate.visible and get_tree().get_nodes_in_group("hazard").size() == 0,
		"fight=%s boss=%s gate=%s hazards=%d dead=%s hp=%d" % [lv.fight_active, lv.boss, lv._gate.visible, get_tree().get_nodes_in_group("hazard").size(), p.is_dead, GameState.health])
	check("the player is back at the checkpoint with full health, camera unlocked", GameState.health == GameState.max_health and lv.player.camera.limit_left == 0,
		"hp=%d/%d limit=%d" % [GameState.health, GameState.max_health, lv.player.camera.limit_left])
	p.global_position = Vector2(float(arena["trigger_x"]), float(arena["floor_y"]) - 30.0)
	await frames(8)
	check("walking back in starts the fight again", lv.fight_active and lv.boss != null)
	talk_through(lv)
	await drop_level(lv)


# ------------------------------------------------------- resume from save

func _resume_from_save() -> void:
	GameState.new_game()
	var L := LevelBuilder.build(LevelDB.get_level("wilds"))
	var first_shard := ""
	var first_enemy := ""
	var cp2 := Vector2.ZERO
	var chest_id := ""
	for e: Dictionary in L["entities"]:
		if String(e["type"]) == "shard" and first_shard == "":
			first_shard = e["id"]
		if String(e["type"]) == "enemy" and first_enemy == "":
			first_enemy = e["id"]
		if String(e["type"]) == "post" and e["id"] == "wilds:cp2":
			cp2 = e["pos"]
		if String(e["type"]) == "chest" and chest_id == "":
			chest_id = e["id"]
	GameState.collected_ids = [first_shard]
	GameState.defeated_ids = [first_enemy]
	GameState.opened_chests = [chest_id]
	GameState.checkpoint_ids = ["wilds:cp1", "wilds:cp2"]
	GameState.set_checkpoint("wilds:cp2", cp2 + Vector2(0, -30))
	GameState.respawn_level = "wilds"
	GameState.add_shards(77)
	SaveSystem.save_game()
	GameState.new_game()
	check("the save loads", SaveSystem.load_game())
	var lv := await load_level("wilds")
	var shard_present := false
	for n in lv.get_children():
		if n is Shard and (n as Shard).shard_id == first_shard:
			shard_present = true
	check("a collected shard does not come back", not shard_present)
	var enemy_present := false
	for e in lv.enemies:
		if e.enemy_id == first_enemy:
			enemy_present = true
	check("a defeated enemy does not come back", not enemy_present)
	var chest_open := false
	var post_lit := false
	for n in lv.get_children():
		if n is Chest and (n as Chest).chest_id == chest_id:
			chest_open = (n as Chest).opened
		if n is LanternPost and (n as LanternPost).post_id == "wilds:cp2":
			post_lit = (n as LanternPost).active
	check("an opened chest stays open and a lit post stays lit", chest_open and post_lit)
	check("the player resumes at the saved lantern with the saved shards", lv.player.global_position.distance_to(cp2) < 80.0 and GameState.shards >= 77, str(lv.player.global_position))
	await drop_level(lv)


# ------------------------------------------------------------- quality

func _quality_switch() -> void:
	GameState.new_game()
	GameState.quality = 0
	var lv := await load_level("keep")
	var on := 0
	for l in get_tree().get_nodes_in_group("dyn_light"):
		if (l as Light2D).enabled:
			on += 1
	check("High quality: lights are on", on >= 4)
	var amb: Color = lv._canvas_mod.color
	GameState.quality = 1
	lv.apply_quality()
	var ambient := get_tree().get_first_node_in_group("ambient_particles") as CPUParticles2D
	check("switching to Low reduces the active ambient emitter", ambient.amount == 12)
	Fx.burst(lv, lv.player.position, Color.GOLD, 30)
	var burst := lv.get_child(-1) as CPUParticles2D
	check("large Low bursts are bounded", burst != null and burst.amount == 6)
	Fx.ring(lv, lv.player.position, Color.GOLD)
	var ring := lv.get_child(-1) as Line2D
	check("impact ring stays visible in Low", ring != null and ring.is_visible_in_tree() and ring.closed and ring.points.size() >= 16)
	var still_on := 0
	for l in get_tree().get_nodes_in_group("dyn_light"):
		if (l as Light2D).enabled:
			still_on += 1
	check("Low quality: every light is switched off", still_on == 0)
	check("Low quality: the scene is brightened to compensate for the missing lights", lv._canvas_mod.color.get_luminance() > amb.get_luminance())
	GameState.quality = 0
	lv.apply_quality()
	check("restoring High restores ambient density", ambient.amount == 36)
	check("switching back to High turns the lights on again", (get_tree().get_nodes_in_group("dyn_light")[0] as Light2D).enabled)
	var high_lights := get_tree().get_nodes_in_group("dyn_light").size()
	await drop_level(lv)
	GameState.quality = 1
	lv = await load_level("keep")
	check("Low entry loads a compact backdrop immediately", (lv.find_child("RegionalPainting", true, false) as TextureRect).texture.resource_path.ends_with("keep_low.webp"))
	var lights := get_tree().get_nodes_in_group("dyn_light")
	check("static lights stay disabled on Low entry", lights.all(func(n: Light2D) -> bool: return not n.enabled))
	GameState.quality = 0
	lv.apply_quality()
	check("High restores every persistent light after Low entry", lights.size() == high_lights and lights.all(func(n: Light2D) -> bool: return n.enabled))
	lv._track_fps(28, 4.0)
	lv._track_fps(60, 1.0)
	lv._track_fps(27, 4.0)
	check("separate frame-rate dips do not trigger Low", GameState.quality == 0)
	lv._track_fps(27, 2.0)
	check("six continuous slow seconds switch the live region to Low", GameState.quality == 1 and (lv.find_child("RegionalPainting", true, false) as TextureRect).texture.resource_path.ends_with("keep_low.webp"))
	GameState.quality = 0
	GameState.load_settings()
	check("automatic Low persists for the next session", GameState.quality == 1)
	GameState.quality = 0
	GameState.save_settings()
	await drop_level(lv)


# --------------------------------------------------------------- ending

func _ending() -> void:
	GameState.new_game()
	var lv := await load_level("sanctum")
	lv.complete_level()
	check("clearing the final region marks the game as finished", GameState.is_final_level_done() and lv.hud._clear_layer.visible)
	lv._after_clear()
	await frames(20)
	var slides := get_tree().current_scene
	check("the ending slides play after the final clear", GameState.slides_mode == "ending" and slides != null and slides._ending and slides._slides.size() == StoryDB.ENDING_SLIDES.size())
	if slides != null:
		for i in StoryDB.ENDING_SLIDES.size():
			slides.advance()
		await frames(5)
		check("then a thank-you card, and the game is flagged as completed and saved", bool(GameState.flags.get("game_complete", false)) and SaveSystem.has_save())
	await drop_level(lv)
	GameState.slides_mode = "intro"
