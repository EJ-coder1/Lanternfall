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
	await _wilds_interactions()
	await _boss_fight_and_completion()
	await _death_resets_boss_fight()
	await _resume_from_save()
	await _quality_switch()
	await _ending()
	SaveSystem.delete_save()
	finish()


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
		check("region %s loads: player on the ground and alive" % id, lv.player.is_on_floor() and not lv.player.is_dead, "y=%s" % lv.player.global_position.y)
		check("region %s spawns all %d enemies, %d NPCs and %d chests" % [id, want_enemies, want_npcs, want_chests],
			lv.enemies.size() == want_enemies and get_tree().get_nodes_in_group("interactable").size() == want_npcs + want_chests,
			"enemies=%d interactables=%d" % [lv.enemies.size(), get_tree().get_nodes_in_group("interactable").size()])
		check("region %s has an exit that is locked until the boss is beaten" % id, lv.exit_portal != null and not lv.exit_portal.portal_active)
		check("region %s plays its own music" % id, Sfx._current_music == String(def["music"]), Sfx._current_music)
		check("region %s camera is limited to the level" % id, lv.player.camera.limit_right == int(L["right"]))
		check("region %s has lights in High quality" % id, get_tree().get_nodes_in_group("dyn_light").size() >= 4)
		await drop_level(lv)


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
	var still_on := 0
	for l in get_tree().get_nodes_in_group("dyn_light"):
		if (l as Light2D).enabled:
			still_on += 1
	check("Low quality: every light is switched off", still_on == 0)
	check("Low quality: the scene is brightened to compensate for the missing lights", lv._canvas_mod.color.get_luminance() > amb.get_luminance())
	GameState.quality = 0
	lv.apply_quality()
	check("switching back to High turns the lights on again", (get_tree().get_nodes_in_group("dyn_light")[0] as Light2D).enabled)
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
