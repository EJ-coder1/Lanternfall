class_name Level
extends Node2D
## One playable region. Built entirely from a LevelDB definition: ground, enemies, NPCs, chests, boss arena and exit.

const PlayerScene := preload("res://scenes/player/player.tscn")
const ENEMY_SCENES := {
	"frostfang": preload("res://scenes/enemies/frostfang.tscn"),
	"crawler": preload("res://scenes/enemies/crawler.tscn"),
	"wisp": preload("res://scenes/enemies/wisp.tscn"),
	"bat": preload("res://scenes/enemies/bat.tscn"),
	"spitter": preload("res://scenes/enemies/spitter.tscn"),
	"guard": preload("res://scenes/enemies/guard.tscn"),
	"husk": preload("res://scenes/enemies/husk.tscn"),
}
const ShardScene := preload("res://scenes/environments/shard.tscn")
const PostScene := preload("res://scenes/environments/lantern_post.tscn")
const LumenScene := preload("res://scenes/environments/lumen_platform.tscn")
const SignScene := preload("res://scenes/environments/hint_sign.tscn")
const NpcScene := preload("res://scenes/environments/npc.tscn")
const ChestScene := preload("res://scenes/environments/chest.tscn")
const ExitScene := preload("res://scenes/environments/exit_portal.tscn")
const SpikesScene := preload("res://scenes/environments/spikes.tscn")
const LampScene := preload("res://scenes/environments/lamp_pickup.tscn")
const HudScene := preload("res://scenes/ui/hud.tscn")
const TouchScene := preload("res://scenes/ui/touch_controls.tscn")
const PauseScene := preload("res://scenes/ui/pause_menu.tscn")
const DialogueScene := preload("res://scenes/ui/dialogue_box.tscn")
const MenuScene := preload("res://scenes/ui/menu_overlay.tscn")

var level_id: String = ""
var def: Dictionary = {}
var layout: Dictionary = {}
var biome: Dictionary = {}
var player: Player
var hud: Hud
var pause_menu: PauseMenu
var touch: TouchControls
var dialogue: DialogueBox
var menu_overlay: MenuOverlay
var enemies: Array[Enemy] = []
var boss: Boss = null
var exit_portal: ExitPortal
var fight_active: bool = false
var boss_done: bool = false
var completed: bool = false

var _canvas_mod: CanvasModulate
var _gate: StaticBody2D
var _gate_shape: CollisionShape2D
var _arena_trigger: Area2D
var _rng := RandomNumberGenerator.new()
var _lowfps: float = 0.0


func _ready() -> void:
	add_to_group("level")
	if level_id == "":
		level_id = GameState.current_level
	GameState.current_level = level_id
	def = LevelDB.get_level(level_id)
	layout = LevelBuilder.build(def)
	biome = BiomeDB.get_biome(String(def["biome"]))
	_rng.seed = hash(level_id)
	GameState.level_done = false
	if GameState.respawn_level != level_id:
		GameState.has_respawn = false
	if not GameState.has_respawn:
		GameState.respawn_position = layout["start"]
	boss_done = String(def.get("boss", "")) != "" and (String(def["boss"]) in GameState.bosses_defeated)

	_build_environment()
	_build_world()
	_spawn_entities()
	if level_id == "sky":
		var observatory := SkyTemple.new()
		add_child(observatory)
		observatory.build(layout["entities"], exit_portal)
	_spawn_player()
	_build_ui()
	Sfx.play_music(String(def["music"]))
	GameState.quest_event("reach", level_id)
	hud.show_title(String(def["name"]), String(def["sub"]))
	apply_quality()


# ---------------------------------------------------------------- environment

func _build_environment() -> void:
	Scenery.sky(self, biome)
	Scenery.parallax(self, biome)
	_canvas_mod = CanvasModulate.new()
	add_child(_canvas_mod)


func apply_quality() -> void:
	_lowfps = 0.0
	var q := GameState.quality
	var amb: Color = biome["ambient"]
	_canvas_mod.color = amb if q == 0 else amb.lerp(Color.WHITE, 0.6)
	Scenery.apply_quality(get_tree(), q)
	if player:
		player.set_quality(q)


func _process(delta: float) -> void:
	# If the game runs slowly on a weak phone, drop to the lighter look automatically.
	if DisplayServer.get_name() == "headless" or GameState.quality == 1 or get_tree().paused:
		return
	_track_fps(Engine.get_frames_per_second(), delta)


func _track_fps(fps: float, delta: float) -> void:
	if fps >= 38.0:
		_lowfps = 0.0
		return
	_lowfps += delta
	if _lowfps >= 6.0:
		_lowfps = 0.0
		GameState.quality = 1
		GameState.save_settings()
		apply_quality()
		GameState.toast.emit("Performance mode on. Change it in Settings.")


# ---------------------------------------------------------------------- world

func _build_world() -> void:
	for r: Rect2 in layout["solids"]:
		_add_solid(r)
	for r: Rect2 in layout["shelves"]:
		_add_solid(r, true)
	for r: Rect2 in layout["lumens"]:
		var l: LumenPlatform = LumenScene.instantiate()
		l.position = r.position
		l.size = r.size
		add_child(l)
	for r: Rect2 in layout["spikes"]:
		var sp: Spikes = SpikesScene.instantiate()
		sp.position = r.position
		sp.zone_size = r.size
		add_child(sp)
	for x in [-140.0, float(layout["right"])]:
		var wall := StaticBody2D.new()
		wall.collision_layer = Layers.WORLD
		wall.collision_mask = 0
		wall.position = Vector2(x, float(layout["top"]))
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(140, 3600)
		cs.shape = rs
		cs.position = rs.size * 0.5
		wall.add_child(cs)
		add_child(wall)
	_add_props()
	if not (layout["arena"] as Dictionary).is_empty():
		_build_arena()


func _add_solid(r: Rect2, timber_shelf: bool = false) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = r.position
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	cs.position = r.size * 0.5
	body.add_child(cs)
	if timber_shelf:
		cs.one_way_collision = true
		Scenery.timber_shelf(body, r.size)
	else:
		Scenery.solid_visual(body, r, biome, _rng)
	add_child(body)


func _add_props() -> void:
	var avoid: Array[float] = []
	for e: Dictionary in layout["entities"]:
		if String(e["type"]) in ["post", "npc", "chest", "exit", "sign", "lens", "wind_arch"]:
			avoid.append((e["pos"] as Vector2).x)
	var biome_id := String(def["biome"])
	var lights := 0
	for r: Rect2 in layout["solids"]:
		if r.size.y < 700.0:
			continue
		var x := r.position.x + 80.0 + _rng.randf_range(0.0, 80.0)
		while x < r.end.x - 60.0:
			var clear := true
			for a in avoid:
				if absf(a - x) < 70.0:
					clear = false
			for sp: Rect2 in layout["spikes"]:
				if x > sp.position.x - 40.0 and x < sp.end.x + 40.0:
					clear = false
			if clear:
				var prop := Scenery.make_prop(biome_id, _rng, lights % 2 == 0)
				prop.position = Vector2(x, r.position.y)
				add_child(prop)
				lights += 1
			x += _rng.randf_range(150.0, 280.0)


func _build_arena() -> void:
	var arena: Dictionary = layout["arena"]
	_gate = StaticBody2D.new()
	_gate.collision_layer = Layers.WORLD
	_gate.collision_mask = 0
	_gate.position = Vector2(float(arena["x0"]) + 20.0, float(arena["floor_y"]))
	_gate_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(36, 560)
	_gate_shape.shape = rs
	_gate_shape.position = Vector2(0, -280)
	_gate_shape.disabled = true
	_gate.add_child(_gate_shape)
	for i in 6:
		Draw.poly(_gate, [Vector2(-16 + i * 6, 0), Vector2(-13 + i * 6, 0), Vector2(-13 + i * 6, -560), Vector2(-16 + i * 6, -560)], Color("8a8a96"), Color("3a3a46"), Color(0, 0, 0, 0.9), 1.0)
	_gate.visible = false
	add_child(_gate)
	if not boss_done:
		_arena_trigger = Area2D.new()
		_arena_trigger.collision_layer = 0
		_arena_trigger.collision_mask = Layers.PLAYER
		_arena_trigger.position = Vector2(float(arena["trigger_x"]), float(arena["floor_y"]) - 250.0)
		var cs := CollisionShape2D.new()
		var trs := RectangleShape2D.new()
		trs.size = Vector2(40, 600)
		cs.shape = trs
		_arena_trigger.add_child(cs)
		_arena_trigger.body_entered.connect(_on_arena_enter)
		add_child(_arena_trigger)


# ------------------------------------------------------------------- entities

func _spawn_entities() -> void:
	for e: Dictionary in layout["entities"]:
		var pos: Vector2 = e["pos"]
		match String(e["type"]):
			"shard":
				if String(e["id"]) in GameState.collected_ids:
					continue
				var s: Shard = ShardScene.instantiate()
				s.shard_id = e["id"]
				s.position = pos
				add_child(s)
			"post":
				var post: LanternPost = PostScene.instantiate()
				post.post_id = e["id"]
				post.position = pos
				add_child(post)
			"npc":
				var n: Npc = NpcScene.instantiate()
				n.npc_id = e["npc"]
				n.position = pos
				add_child(n)
			"sign":
				var sg: HintSign = SignScene.instantiate()
				sg.position = pos
				sg.hint = e["text"]
				add_child(sg)
			"chest":
				var c: Chest = ChestScene.instantiate()
				c.chest_id = e["id"]
				c.loot = e["loot"]
				c.position = pos
				add_child(c)
			"lamp":
				if String(e["id"]) in GameState.collected_ids:
					continue
				var lp: LampPickup = LampScene.instantiate()
				lp.lamp_id = e["id"]
				lp.item_key = e["key"]
				lp.position = pos
				add_child(lp)
			"enemy":
				if String(e["id"]) in GameState.defeated_ids:
					continue
				var en: Enemy = (ENEMY_SCENES[e["kind"]] as PackedScene).instantiate()
				en.enemy_id = e["id"]
				en.position = pos
				en.patrol_distance = float(e["patrol"])
				en.defeated.connect(_on_enemy_defeated.bind(en))
				add_child(en)
				enemies.append(en)
			"exit":
				exit_portal = ExitScene.instantiate()
				exit_portal.position = pos
				exit_portal.portal_active = bool(e["active"]) or boss_done
				add_child(exit_portal)


func _spawn_player() -> void:
	player = PlayerScene.instantiate()
	player.position = GameState.respawn_position
	add_child(player)
	_set_camera_limits(0.0, float(layout["right"]))
	player.kill_y = float(layout["kill_y"])
	player.respawned.connect(_on_player_respawned)
	var amb := Scenery.ambient_particles(biome, GameState.quality)
	amb.position = Vector2(0, -60)
	player.add_child(amb)
	GameState.set_health(GameState.health)
	GameState.set_mana(GameState.mana)


func _set_camera_limits(left: float, right: float) -> void:
	player.camera.limit_left = int(left)
	player.camera.limit_right = int(right)
	player.camera.limit_top = int(layout["top"])
	player.camera.limit_bottom = int(layout["bottom"])


func _build_ui() -> void:
	hud = HudScene.instantiate()
	add_child(hud)
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 9
	touch_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(touch_layer)
	touch = TouchScene.instantiate()
	touch_layer.add_child(touch)
	pause_menu = PauseScene.instantiate()
	add_child(pause_menu)
	dialogue = DialogueScene.instantiate()
	add_child(dialogue)
	menu_overlay = MenuScene.instantiate()
	add_child(menu_overlay)
	hud.pause_pressed.connect(_on_pause_pressed)
	hud.clear_continue.connect(_after_clear)
	pause_menu.opened.connect(touch.release_all)
	pause_menu.open_gear.connect(func() -> void: menu_overlay.open_tab("gear"))
	pause_menu.open_spells.connect(func() -> void: menu_overlay.open_tab("spells"))
	pause_menu.open_quests.connect(func() -> void: menu_overlay.open_tab("quests"))
	dialogue.opened.connect(touch.release_all)
	menu_overlay.opened.connect(touch.release_all)


func ui_blocking() -> bool:
	return dialogue.visible or menu_overlay.visible or completed


func _on_pause_pressed() -> void:
	if not ui_blocking():
		pause_menu.toggle()


func show_dialogue(lines: Array, on_done: Callable = Callable()) -> void:
	dialogue.play(lines, on_done)


func open_shop(npc_name: String, stock: Array, smith: bool) -> void:
	menu_overlay.open_shop(npc_name, stock, smith)


# ----------------------------------------------------------------------- loot

func _on_enemy_defeated(at: Vector2, enemy: Enemy) -> void:
	if enemy is Boss:
		return
	var amount := maxi(1, int(round(float(enemy.shard_value) * GameState.charm_effect("shard_mult"))))
	var drop: Shard = ShardScene.instantiate()
	drop.shard_id = ""
	drop.amount = amount
	drop.position = at + Vector2(0, -24)
	add_child.call_deferred(drop)


# ----------------------------------------------------------------- boss fight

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


func _on_arena_enter(body: Node) -> void:
	if body is Player:
		start_boss_fight.call_deferred()  # never add physics objects inside a physics callback


func start_boss_fight() -> void:
	if fight_active or boss_done:
		return
	var arena: Dictionary = layout["arena"]
	# A trigger that re-arms right after a respawn can still "see" the old position: only start if the player is really inside.
	if player == null or player.is_dead or player.global_position.x < float(arena["x0"]):
		return
	fight_active = true
	if _arena_trigger:
		_arena_trigger.set_deferred("monitoring", false)
	_gate.visible = true
	_gate_shape.set_deferred("disabled", false)
	Sfx.play("gate")
	_set_camera_limits(float(arena["x0"]), float(arena["x1"]))
	boss = _make_boss(String(arena["boss"]))
	boss.set_arena(float(arena["x0"]), float(arena["x1"]), float(arena["floor_y"]))
	var bp: Vector2 = arena["boss_pos"]
	boss.position = Vector2(bp.x, bp.y - (130.0 if boss.flying else 0.0))
	boss.defeated.connect(_on_boss_defeated)
	add_child(boss)
	Sfx.play_music("boss")
	var lines := StoryDB.lines(String(arena["boss"]) + "_intro")
	if lines.is_empty():
		boss.activate()
	else:
		show_dialogue(lines, boss.activate)


func _on_boss_defeated(at: Vector2) -> void:
	fight_active = false
	boss_done = true
	_gate.visible = false
	_gate_shape.set_deferred("disabled", true)
	var pieces := 8
	for i in pieces:
		var drop: Shard = ShardScene.instantiate()
		drop.shard_id = ""
		drop.amount = maxi(1, boss.shard_value / pieces)
		drop.position = at + Vector2(-70 + i * 20, -60 - (i % 3) * 18)
		add_child.call_deferred(drop)
	if exit_portal:
		exit_portal.set_active(true)
	var timer := get_tree().create_timer(2.2, false)
	timer.timeout.connect(_after_boss_calm)


func _after_boss_calm() -> void:
	if completed:
		return
	Sfx.play_music(String(def["music"]))
	var lines := StoryDB.lines(String(def["boss"]) + "_end")
	if not lines.is_empty():
		show_dialogue(lines)


func _on_player_respawned() -> void:
	if fight_active:
		reset_boss_fight()


func reset_boss_fight() -> void:
	fight_active = false
	if boss != null and is_instance_valid(boss) and not boss.dead:
		for m in boss._minions:
			if is_instance_valid(m):
				m.queue_free()
		boss.queue_free()
	boss = null
	for h in get_tree().get_nodes_in_group("hazard"):
		h.queue_free()
	_gate.visible = false
	_gate_shape.set_deferred("disabled", true)
	if _arena_trigger:
		_arena_trigger.set_deferred("monitoring", true)
	_set_camera_limits(0.0, float(layout["right"]))
	Sfx.play_music(String(def["music"]))
	GameState.boss_changed.emit("", 0, 1, false)


# ---------------------------------------------------------------- completion

func complete_level() -> void:
	if completed:
		return
	completed = true
	GameState.level_done = true
	GameState.complete_level(level_id)
	GameState.level_completed.emit()
	SaveSystem.save_game()
	Sfx.play("level_clear")
	touch.release_all()
	hud.show_clear(String(def["name"]), GameState.shards, level_id == "sanctum")
	get_tree().paused = true


func _after_clear() -> void:
	get_tree().paused = false
	if level_id == "sanctum":
		GameState.slides_mode = "ending"
		get_tree().change_scene_to_file(GameState.INTRO_PATH)
	else:
		get_tree().change_scene_to_file(GameState.MAP_PATH)
