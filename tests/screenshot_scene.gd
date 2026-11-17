extends Node
## Captures real rendered frames (needs a display, e.g. xvfb) for visual review.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1560x720 --fixed-fps 60 res://tests/screenshot_scene.tscn
## Output: /tmp/lanternfall_shots/*.png

const OUT := "/tmp/lanternfall_shots/"


func _ready() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + shot_name + ".png")
	print("saved ", shot_name, " ", img.get_size())


func _level(id: String) -> Level:
	var lv := (load(GameState.LEVEL_PATH) as PackedScene).instantiate() as Level
	lv.level_id = id
	add_child(lv)
	await _frames(40)
	return lv


func _drop(lv: Node) -> void:
	get_tree().paused = false
	lv.queue_free()
	await _frames(3)


func _boss_shot(id: String, shot_name: String, frames_after: int) -> void:
	GameState.new_game()
	var lv := await _level(id)
	var arena: Dictionary = lv.layout["arena"]
	var p := lv.player
	p._invuln = 99999.0
	p.global_position = Vector2(float(arena["trigger_x"]), float(arena["floor_y"]) - 30.0)
	await _frames(8)
	lv.dialogue.finish()
	await _frames(frames_after)
	await _shot(shot_name)
	await _drop(lv)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	GameState.new_game()
	GameState.touch_mode = 1

	var menu: Control = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(60)
	await _shot("01_menu")
	menu.queue_free()
	await _frames(3)

	GameState.unlock_level("caverns")
	GameState.complete_level("wilds")
	var map: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	add_child(map)
	await _frames(30)
	await _shot("02_map")
	map.queue_free()
	await _frames(3)

	GameState.new_game()
	var lv := await _level("wilds")
	lv.player.global_position = Vector2(420, 570)
	await _frames(70)
	await _shot("03_wilds_orla")
	lv.player.global_position = Vector2(1500, 570)
	await _frames(40)
	var c: Enemy = null
	for e in lv.enemies:
		if e.enemy_id.ends_with("e02") or e.kind == "crawler":
			c = e
			break
	await _shot("04_wilds_mid")
	lv.dialogue.play([["Orla", "You are awake. Good. The roots were not kind to the last traveler."]])
	await _frames(40)
	await _shot("05_dialogue")
	lv.dialogue.finish()
	GameState.add_shards(600)
	GameState.give_item("cinder_maul", false)
	GameState.give_item("ironbark_mail", false)
	GameState.give_item("ember_charm", false)
	lv.open_shop("Keeper Orla", ["leather_vest", "dusk_daggers", "lantern_charm", "vital_charm"], false)
	await _frames(10)
	await _shot("06_shop")
	lv.menu_overlay.open_tab("gear")
	await _frames(6)
	await _shot("07_gear")
	lv.menu_overlay.open_tab("quests")
	await _frames(6)
	await _shot("08_quests")
	lv.menu_overlay.close_overlay()
	await _drop(lv)

	for pair in [["caverns", 2400], ["keep", 2000], ["sanctum", 2000]]:
		GameState.new_game()
		var lv2 := await _level(String(pair[0]))
		lv2.player._invuln = 99999.0
		lv2.player.global_position = Vector2(float(pair[1]), 560)
		await _frames(90)
		await _shot("10_region_" + String(pair[0]))
		await _drop(lv2)

	await _boss_shot("wilds", "20_boss_rootmother", 150)
	await _boss_shot("caverns", "21_boss_warden", 200)
	await _boss_shot("keep", "22_boss_regent", 200)
	await _boss_shot("sanctum", "23_boss_king", 200)
	get_tree().quit(0)
