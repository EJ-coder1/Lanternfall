extends Node
## Breaks down draw calls by category in one spot of the Wilds (run under xvfb with a real renderer).


func _ready() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _dc() -> int:
	await RenderingServer.frame_post_draw
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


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
