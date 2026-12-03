extends Node
## Global run state: health, gear, quests, progress, input map and settings. Autoload: GameState.

signal health_changed(current: int, maximum: int)
signal mana_changed(current: float, maximum: float)
signal shards_changed(total: int)
signal toast(text: String)
signal level_completed
signal enemy_killed(kind: String)
signal quests_changed
signal spell_changed
signal equipment_changed
signal boss_changed(boss_name: String, hp: int, max_hp: int, active: bool)
signal boss_phase(phase: int)
signal item_gained(id: String)
signal interact_changed(available: bool)

const SAVE_VERSION := 2
const BASE_HEALTH := 100
const BASE_MANA := 100.0
const LEVEL_PATH := "res://scenes/levels/level.tscn"
const MENU_PATH := "res://scenes/main_menu/main_menu.tscn"
const MAP_PATH := "res://scenes/world_map/world_map.tscn"
const INTRO_PATH := "res://scenes/story/story_slides.tscn"
const SETTINGS_PATH := "user://settings.cfg"

var health: int = BASE_HEALTH
var max_health: int = BASE_HEALTH
var mana: float = BASE_MANA
var max_mana: float = BASE_MANA
var shards: int = 0
var inventory: Array = ["wickblade", "cloak"]
var equipped: Dictionary = {"weapon": "wickblade", "armor": "cloak", "charm": ""}
var selected_spell := "fire"
var spell_ranks: Dictionary = {}
var weapon_levels: Dictionary = {}
var quests: Dictionary = {}
var flags: Dictionary = {}
var unlocked_levels: Array = ["wilds"]
var completed_levels: Array = []
var bosses_defeated: Array = []
var collected_ids: Array = []
var defeated_ids: Array = []
var checkpoint_ids: Array = []
var opened_chests: Array = []
var current_level: String = "wilds"
var respawn_level: String = ""
var respawn_position: Vector2 = Vector2.ZERO
var has_respawn: bool = false
var level_done: bool = false
var interact_available: bool = false
var slides_mode: String = "intro"

# Settings
var music_volume: float = 0.7
var sfx_volume: float = 0.9
var touch_mode: int = 0   # 0 auto, 1 always, 2 never
var quality: int = 0      # 0 high, 1 low
var screen_shake: bool = true


func _ready() -> void:
	_register_inputs()
	load_settings()
	recompute_stats()


# ------------------------------------------------------------------ new game

func new_game() -> void:
	inventory = ["wickblade", "cloak"]
	equipped = {"weapon": "wickblade", "armor": "cloak", "charm": ""}
	selected_spell = "fire"
	spell_ranks = {}
	weapon_levels = {}
	quests = {}
	flags = {}
	unlocked_levels = ["wilds"]
	completed_levels = []
	bosses_defeated = []
	collected_ids = []
	defeated_ids = []
	checkpoint_ids = []
	opened_chests = []
	shards = 0
	current_level = "wilds"
	respawn_level = ""
	respawn_position = Vector2.ZERO
	has_respawn = false
	level_done = false
	recompute_stats()
	health = max_health
	mana = max_mana
	_start_auto_quests(false)


# --------------------------------------------------------------------- stats

func recompute_stats() -> void:
	var hp := BASE_HEALTH
	var a := ItemDB.get_item(String(equipped.get("armor", "")))
	if a.has("a"):
		hp += int(a["a"]["hp"])
	var c := ItemDB.get_item(String(equipped.get("charm", "")))
	if c.has("c"):
		hp += int(c["c"].get("hp", 0))
	var ratio := float(health) / float(maxi(1, max_health))
	max_health = hp
	health = clampi(int(round(ratio * float(max_health))), 1, max_health) if health > 0 else 0
	max_mana = BASE_MANA


func defense() -> float:
	var a := ItemDB.get_item(String(equipped.get("armor", "")))
	return float(a["a"]["def"]) if a.has("a") else 0.0


func charm_effect(key: String, default_value: float = 1.0) -> float:
	var c := ItemDB.get_item(String(equipped.get("charm", "")))
	if c.has("c") and c["c"].has(key):
		return float(c["c"][key])
	return default_value


func is_item_equipped(id: String) -> bool:
	return id != "" and id in equipped.values()


func weapon_id() -> String:
	return String(equipped.get("weapon", "wickblade"))


func weapon_level(id: String) -> int:
	return int(weapon_levels.get(id, 0))


func weapon_stats() -> Dictionary:
	var id := weapon_id()
	var w: Dictionary = (ItemDB.get_item(id)["w"] as Dictionary).duplicate()
	w["dmg"] = ItemDB.weapon_damage(id, weapon_level(id))
	return w


func spell_rank(id: String) -> int:
	return int(spell_ranks.get(id, 1))


func select_spell(id: String) -> bool:
	if not SpellBook.DATA.has(id):
		return false
	selected_spell = id
	spell_changed.emit()
	return true


func upgrade_spell(id: String) -> bool:
	if not SpellBook.DATA.has(id):
		return false
	var rank := spell_rank(id)
	if rank >= SpellBook.MAX_RANK or shards < SpellBook.UPGRADE_COST[rank]:
		return false
	spell_ranks[id] = rank + 1
	spend_shards(SpellBook.UPGRADE_COST[rank])
	spell_changed.emit()
	return true


func flare_damage() -> int:
	return int(round(20.0 * charm_effect("flare_mult")))


func armor_look() -> Dictionary:
	return ItemDB.get_item(String(equipped.get("armor", "cloak")))["a"]


# -------------------------------------------------------------- health, light

func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	health_changed.emit(health, max_health)


func set_mana(value: float) -> void:
	mana = clampf(value, 0.0, max_mana)
	mana_changed.emit(mana, max_mana)


func set_interact(available: bool) -> void:
	if interact_available != available:
		interact_available = available
		interact_changed.emit(available)


# --------------------------------------------------------------------- shards

func collect_shard(id: String, amount: int = 1) -> bool:
	if id != "" and id in collected_ids:
		return false
	if id != "":
		collected_ids.append(id)
	add_shards(amount)
	quest_event("shards", "", amount)
	return true


func add_shards(amount: int) -> void:
	shards += amount
	shards_changed.emit(shards)


func spend_shards(amount: int) -> bool:
	if shards < amount:
		return false
	shards -= amount
	shards_changed.emit(shards)
	return true


func set_checkpoint(id: String, pos: Vector2) -> void:
	if not (id in checkpoint_ids):
		checkpoint_ids.append(id)
	respawn_position = pos
	respawn_level = current_level
	has_respawn = true


# ------------------------------------------------------------------ inventory

func has_item(id: String) -> bool:
	return id in inventory


func give_item(id: String, announce: bool = true) -> bool:
	if not ItemDB.has(id) or has_item(id):
		return false
	inventory.append(id)
	var slot := String(ItemDB.get_item(id)["slot"])
	var auto := false
	if slot == "charm" and String(equipped.get("charm", "")) == "":
		auto = true
	elif slot == "armor" and ItemDB.get_item(id).has("a"):
		var cur := ItemDB.get_item(String(equipped["armor"]))
		auto = float(ItemDB.get_item(id)["a"]["def"]) > float(cur["a"]["def"])
	if auto:
		equip(id)
	if announce:
		toast.emit("Obtained %s%s" % [ItemDB.get_item(id)["name"], " (equipped)" if auto else " (equip it in Gear)"])
	item_gained.emit(id)
	return true


func equip(id: String) -> bool:
	if not has_item(id):
		return false
	var slot := String(ItemDB.get_item(id)["slot"])
	equipped[slot] = id
	recompute_stats()
	equipment_changed.emit()
	health_changed.emit(health, max_health)
	return true


func unequip_charm() -> void:
	equipped["charm"] = ""
	recompute_stats()
	equipment_changed.emit()
	health_changed.emit(health, max_health)


func buy(id: String) -> bool:
	if has_item(id) or not ItemDB.has(id):
		return false
	var price: int = int(ItemDB.get_item(id)["price"])
	if not spend_shards(price):
		return false
	give_item(id, false)
	return true


func can_upgrade(id: String) -> bool:
	return has_item(id) and ItemDB.get_item(id).has("w") and weapon_level(id) < ItemDB.MAX_UPGRADE


func upgrade_weapon(id: String) -> bool:
	if not can_upgrade(id):
		return false
	if not spend_shards(ItemDB.upgrade_cost(id, weapon_level(id))):
		return false
	weapon_levels[id] = weapon_level(id) + 1
	equipment_changed.emit()
	return true


# --------------------------------------------------------------------- quests

func quest_status(id: String) -> String:
	if not quests.has(id):
		return ""
	return String(quests[id]["s"])


func quest_progress(id: String) -> Array:
	return quests[id]["p"] if quests.has(id) else []


func start_quest(id: String, announce: bool = true) -> bool:
	if not QuestDB.has(id) or quests.has(id):
		return false
	var zeros: Array = []
	for i in QuestDB.objective_count(id):
		zeros.append(0)
	quests[id] = {"s": "active", "p": zeros}
	# Catch up on goals that were already achieved before the quest began.
	var objs: Array = QuestDB.get_quest(id)["obj"]
	var prog: Array = quests[id]["p"]
	var all_done := true
	for i in objs.size():
		var o: Dictionary = objs[i]
		match String(o["k"]):
			"boss":
				if String(o["key"]) in bosses_defeated:
					prog[i] = int(o["n"])
			"kill":
				if o.has("region"):
					var layout := LevelBuilder.build(LevelDB.get_level(String(o["region"])))
					for e: Dictionary in layout["entities"]:
						if e.get("kind", "") == o["key"] and e["id"] in defeated_ids:
							prog[i] = mini(int(o["n"]), int(prog[i]) + 1)
			"post":
				if String(o["key"]) in checkpoint_ids:
					prog[i] = int(o["n"])
			"talk":
				if flags.has("talked_" + String(o["key"])):
					prog[i] = int(o["n"])
		if int(prog[i]) < int(o["n"]):
			all_done = false
	if announce:
		toast.emit("New quest: %s" % QuestDB.get_quest(id)["title"])
	quests_changed.emit()
	if all_done and not objs.is_empty():
		_complete_quest(id)
	return true


func _start_auto_quests(announce: bool) -> void:
	for id in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[id]
		if bool(q["auto"]) and not quests.has(id):
			var after := String(q["after"])
			if after == "" or quest_status(after) == "done":
				start_quest(id, announce)


func quest_event(kind: String, key: String = "", amount: int = 1) -> void:
	var finished: Array = []
	var changed := false
	for id in quests:
		if quests[id]["s"] != "active":
			continue
		var objs: Array = QuestDB.get_quest(id)["obj"]
		var prog: Array = quests[id]["p"]
		for i in objs.size():
			var o: Dictionary = objs[i]
			if String(o["k"]) != kind:
				continue
			if String(o["key"]) != "any" and String(o["key"]) != key:
				continue
			if int(prog[i]) < int(o["n"]):
				prog[i] = mini(int(o["n"]), int(prog[i]) + amount)
				changed = true
		var done := true
		for i in objs.size():
			if int(prog[i]) < int(objs[i]["n"]):
				done = false
		if done:
			finished.append(id)
	for id in finished:
		_complete_quest(id)
	if changed or not finished.is_empty():
		quests_changed.emit()


func _complete_quest(id: String) -> void:
	quests[id]["s"] = "done"
	var q: Dictionary = QuestDB.get_quest(id)
	var r: Dictionary = q["reward"]
	if r.has("shards"):
		add_shards(int(r["shards"]))
	for it in r.get("items", []):
		give_item(String(it), false)
	for lv in r.get("unlock", []):
		unlock_level(String(lv))
	toast.emit("Quest complete: %s" % q["title"])
	Sfx.play("quest_complete")
	_start_auto_quests(true)
	quests_changed.emit()


func active_quest_text() -> String:
	## One line for the HUD tracker: the first active main quest, else the first active side quest.
	var best := ""
	for pass_kind in ["main", "side"]:
		for id in QuestDB.QUESTS:
			if quest_status(id) == "active" and QuestDB.QUESTS[id]["kind"] == pass_kind:
				var objs: Array = QuestDB.QUESTS[id]["obj"]
				var prog: Array = quests[id]["p"]
				for i in objs.size():
					if int(prog[i]) < int(objs[i]["n"]):
						var n: int = int(objs[i]["n"])
						best = "%s%s" % [objs[i]["text"], (" (%d/%d)" % [prog[i], n]) if n > 1 else ""]
						break
				if best != "":
					return best
	return best


# ------------------------------------------------------------------- progress

func unlock_level(id: String) -> void:
	if id != "" and not (id in unlocked_levels):
		unlocked_levels.append(id)
		toast.emit("New region unlocked: %s" % LevelDB.get_level(id)["name"])


func complete_level(id: String) -> void:
	if not (id in completed_levels):
		completed_levels.append(id)
	unlock_level(String(LevelDB.get_level(id).get("unlock", "")))


func boss_defeated(id: String) -> void:
	if not (id in bosses_defeated):
		bosses_defeated.append(id)
	quest_event("boss", id)


func is_final_level_done() -> bool:
	return "sanctum" in completed_levels


func touch_visible() -> bool:
	match touch_mode:
		1:
			return true
		2:
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


# ----------------------------------------------------------------- save/load

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"health": health, "shards": shards,
		"inventory": inventory, "equipped": equipped, "weapon_levels": weapon_levels,
		"spell": selected_spell, "spell_ranks": spell_ranks.duplicate(),
		"quests": quests, "flags": flags,
		"unlocked_levels": unlocked_levels, "completed_levels": completed_levels, "bosses_defeated": bosses_defeated,
		"collected_ids": collected_ids, "defeated_ids": defeated_ids, "checkpoint_ids": checkpoint_ids,
		"opened_chests": opened_chests,
		"current_level": current_level, "respawn_level": respawn_level,
		"respawn": [respawn_position.x, respawn_position.y], "has_respawn": has_respawn,
	}


func from_dict(d: Dictionary) -> bool:
	var v := int(d.get("version", 0))
	if v != 1 and v != 2:
		return false
	if not d.has("shards") or not d.has("respawn"):
		return false
	var r: Variant = d["respawn"]
	if typeof(r) != TYPE_ARRAY or (r as Array).size() != 2:
		return false
	new_game()
	shards = maxi(0, int(d["shards"]))
	if v == 1:
		# Old single-level save: keep the shards, start the new adventure fresh.
		recompute_stats()
		health = max_health
		return true
	inventory = _strings(d.get("inventory", []), ["wickblade", "cloak"])
	for it in inventory.duplicate():
		if not ItemDB.has(it):
			inventory.erase(it)
	var eq: Variant = d.get("equipped", {})
	if typeof(eq) == TYPE_DICTIONARY:
		for slot in ["weapon", "armor", "charm"]:
			var id := String((eq as Dictionary).get(slot, ""))
			if id == "" or (has_item(id) and String(ItemDB.get_item(id)["slot"]) == slot):
				equipped[slot] = id
	if String(equipped["weapon"]) == "":
		equipped["weapon"] = "wickblade"
	if String(equipped["armor"]) == "":
		equipped["armor"] = "cloak"
	var wl: Variant = d.get("weapon_levels", {})
	if typeof(wl) == TYPE_DICTIONARY:
		for k in (wl as Dictionary):
			weapon_levels[String(k)] = clampi(int((wl as Dictionary)[k]), 0, ItemDB.MAX_UPGRADE)
	var saved_spell: Variant = d.get("spell", "fire")
	if saved_spell is String and SpellBook.DATA.has(saved_spell):
		selected_spell = saved_spell
	var ranks: Variant = d.get("spell_ranks", {})
	if ranks is Dictionary:
		for id in SpellBook.IDS:
			var value: Variant = ranks.get(id, 1)
			if value is int or value is float:
				spell_ranks[id] = clampi(int(value), 1, SpellBook.MAX_RANK)
	var qs: Variant = d.get("quests", {})
	if typeof(qs) == TYPE_DICTIONARY:
		quests = {}
		for id in (qs as Dictionary):
			if QuestDB.has(String(id)) and typeof(qs[id]) == TYPE_DICTIONARY:
				var prog: Array = []
				var raw: Array = (qs[id] as Dictionary).get("p", [])
				for i in QuestDB.objective_count(String(id)):
					prog.append(int(raw[i]) if i < raw.size() else 0)
				quests[String(id)] = {"s": String((qs[id] as Dictionary).get("s", "active")), "p": prog}
	var fl: Variant = d.get("flags", {})
	flags = (fl as Dictionary).duplicate() if typeof(fl) == TYPE_DICTIONARY else {}
	unlocked_levels = _strings(d.get("unlocked_levels", []), ["wilds"])
	# Pre-mountain saves already through the Keep retain their Crown access
	# and can visit the new pass without replaying the Regent.
	if "sanctum" in unlocked_levels and not "frost" in unlocked_levels:
		unlocked_levels.append("frost")
	completed_levels = _strings(d.get("completed_levels", []), [])
	if "sanctum" in completed_levels and not "sky" in unlocked_levels:
		unlocked_levels.append("sky")
	bosses_defeated = _strings(d.get("bosses_defeated", []), [])
	collected_ids = _strings(d.get("collected_ids", []), [])
	defeated_ids = _strings(d.get("defeated_ids", []), [])
	checkpoint_ids = _strings(d.get("checkpoint_ids", []), [])
	opened_chests = _strings(d.get("opened_chests", []), [])
	current_level = String(d.get("current_level", "wilds"))
	if not (current_level in LevelDB.ORDER):
		current_level = "wilds"
	respawn_level = String(d.get("respawn_level", ""))
	respawn_position = Vector2(float(r[0]), float(r[1]))
	has_respawn = bool(d.get("has_respawn", false))
	recompute_stats()
	health = max_health  # resume at full health
	mana = max_mana
	_start_auto_quests(false)
	return true


func _strings(v: Variant, fallback: Array) -> Array:
	if typeof(v) != TYPE_ARRAY:
		return fallback.duplicate()
	var out: Array = []
	for x in (v as Array):
		out.append(String(x))
	return out


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("controls", "touch_mode", touch_mode)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "shake", screen_shake)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	touch_mode = clampi(int(cfg.get_value("controls", "touch_mode", touch_mode)), 0, 2)
	quality = clampi(int(cfg.get_value("video", "quality", quality)), 0, 1)
	screen_shake = bool(cfg.get_value("video", "shake", screen_shake))


# ---------------------------------------------------------------- input map

func _register_inputs() -> void:
	_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("jump", [KEY_SPACE, KEY_W, KEY_UP], [JOY_BUTTON_A], [])
	_action("attack", [KEY_J, KEY_X], [JOY_BUTTON_X], [])
	_action("cast_spell", [KEY_F], [JOY_BUTTON_LEFT_SHOULDER], [])
	_action("magic", [KEY_K, KEY_C], [JOY_BUTTON_B], [])
	_action("dash", [KEY_SHIFT, KEY_L], [JOY_BUTTON_Y], [])
	_action("interact", [KEY_E, KEY_ENTER], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [])


func _action(action_name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name, 0.5)
	for k in keys:
		var ek := InputEventKey.new()
		ek.physical_keycode = k as Key
		InputMap.action_add_event(action_name, ek)
	for b in buttons:
		var eb := InputEventJoypadButton.new()
		eb.button_index = b as JoyButton
		InputMap.action_add_event(action_name, eb)
	for a in axes:
		var em := InputEventJoypadMotion.new()
		em.axis = a[0] as JoyAxis
		em.axis_value = a[1]
		InputMap.action_add_event(action_name, em)
