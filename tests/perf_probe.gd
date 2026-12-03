extends Node
## Breaks down draw calls by category in one spot of the Wilds (run under xvfb with a real renderer).


func _ready() -> void:
	# Real checkpoints can fire during a probe. Keep the player's save isolated.
	SaveSystem.path = "user://perf_probe_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	tree_exiting.connect(SaveSystem.delete_save)
	if "--regions" in OS.get_cmdline_user_args():
		_regions()
	else:
		_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _dc() -> int:
	await RenderingServer.frame_post_draw
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


# Deterministic render snapshots. The tree is paused while counting draw calls,
# so combat, camera smoothing and animation cannot shift between samples.
func _regions() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The region probe requires a display and an active renderer.")
		get_tree().quit(1)
		return
	GameState.touch_mode = 1
	print("PROFILE renderer=", RenderingServer.get_video_adapter_name(), " viewport=", get_viewport().get_visible_rect().size)
	for q in [0, 1]:
		for id in LevelDB.ORDER:
			GameState.new_game()
			GameState.quality = q
			seed(175)
			var region_scene := load(GameState.LEVEL_PATH) as PackedScene
			var start := Time.get_ticks_usec()
			var lv := region_scene.instantiate() as Level
			lv.level_id = id
			add_child(lv)
			var build_ms := (Time.get_ticks_usec() - start) / 1000.0
			lv.set_process(false)
			await _frames(6)
			await _sample(lv, "entry", build_ms)
			var arena: Dictionary = lv.layout["arena"]
			if not arena.is_empty():
				lv.player.position = Vector2(float(arena.boss_pos.x) - 160, float(arena.floor_y) - 28)
				lv.start_boss_fight()
				while lv.dialogue.visible:
					lv.dialogue.advance()
				await _frames(12)
				await _sample(lv, "boss", build_ms)
			else:
				for child in lv.get_children():
					if child is SkyTemple:
						lv.player.position = child.lenses.back().global_position - Vector2(65, 20)
				await _frames(12)
				await _sample(lv, "lens", build_ms)
			lv.queue_free()
			await _frames(4)
	print("PROFILE complete")
	get_tree().quit()


func _sample(lv: Level, location: String, build_ms: float) -> void:
	lv.player.camera.reset_smoothing()
	get_tree().paused = true
	for i in 4:
		await RenderingServer.frame_post_draw
	var samples: Array[int] = []
	for i in 12:
		samples.append(await _dc())
	samples.sort()
	var painting := lv.find_child("RegionalPainting", true, false) as TextureRect
	var music_count := 0
	for track in ["wilds", "caverns", "keep", "frost", "sanctum", "sky", "boss"]:
		if ResourceLoader.has_cached("res://assets/audio/music/%s.wav" % track):
			music_count += 1
	print("SAMPLE ", JSON.stringify({"region": lv.level_id, "location": location, "quality": GameState.quality,
		"draw_calls": samples[6], "scene_children": lv.get_child_count(true), "build_ms": snappedf(build_ms, 0.1),
		"texture_bytes": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)),
		"backdrop_pixels": painting.texture.get_width() * painting.texture.get_height(), "music_tracks_resident": music_count}))
	get_tree().paused = false


func _run() -> void:
	GameState.new_game()
	GameState.quality = 0
	var lv := (load(GameState.LEVEL_PATH) as PackedScene).instantiate() as Level
	lv.level_id = "wilds"
	add_child(lv)
	await _frames(30)
	lv.player.global_position = Vector2(1200, 400)
	lv.player.velocity = Vector2.ZERO
	await _frames(20)
	print("TOTAL ", await _dc())
	var cats := {
		"parallax": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is Parallax2D),
		"sky": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and (n as CanvasLayer).layer == -20),
		"hud+touch": func() -> Array: return [lv.hud, lv.touch.get_parent()],
		"shards": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is Shard),
		"enemies": func() -> Array: return lv.enemies.filter(func(e: Node) -> bool: return is_instance_valid(e)),
		"props": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is Node2D and n.get_class() == "Node2D" and (n as Node2D).z_index == -1),
		"ground": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is StaticBody2D),
		"world objects": func() -> Array: return lv.get_children().filter(func(n: Node) -> bool: return n is Npc or n is Chest or n is LanternPost or n is HintSign or n is LumenPlatform),
		"player": func() -> Array: return [lv.player],
	}
	var base := await _dc()
	for k in cats:
		var nodes: Array = cats[k].call()
		for n in nodes:
			if n is CanvasItem or n is CanvasLayer:
				n.visible = false
		var after := await _dc()
		print("%-14s items=%-3d saves %d draw calls" % [k, nodes.size(), base - after])
		for n in nodes:
			if is_instance_valid(n) and (n is CanvasItem or n is CanvasLayer):
				n.visible = true
	get_tree().quit()
