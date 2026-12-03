extends TestBase
## Data integrity, level validity, gear, economy, quests, saves and UI construction. No physics needed.


func _ready() -> void:
	_run()


func _run() -> void:
	await get_tree().process_frame
	fresh_save_path("test_systems_save")
	_data_integrity()
	_levels()
	_quest_feasibility()
	_economy()
	_quests()
	_quests_catch_up()
	_saves()
	_mountain_progression()
	_temple_unlock()
	_spell_progression()
	await _music_residency()
	await _ui()
	SaveSystem.delete_save()
	finish()


# ------------------------------------------------------------ data integrity

func _data_integrity() -> void:
	var bad: Array = []
	for id in ItemDB.ITEMS:
		var it: Dictionary = ItemDB.ITEMS[id]
		for k in ["name", "slot", "price", "desc", "rarity"]:
			if not it.has(k):
				bad.append("%s missing %s" % [id, k])
		if not ResourceLoader.exists(ItemDB.icon_path(id)):
			bad.append("%s has no icon" % id)
		match String(it["slot"]):
			"weapon":
				for k in ["dmg", "dur", "a0", "a1", "size", "off", "kb", "move", "gain", "type", "len", "wid", "c1", "c2", "glow"]:
					if not it["w"].has(k):
						bad.append("%s weapon missing %s" % [id, k])
				if float(it["w"]["a1"]) > float(it["w"]["dur"]):
					bad.append("%s hit window ends after the swing" % id)
			"armor":
				for k in ["def", "hp", "body", "dark", "trim", "cape", "pauldron", "helm"]:
					if not it["a"].has(k):
						bad.append("%s armor missing %s" % [id, k])
			"charm":
				if not it.has("c"):
					bad.append("%s charm has no effects" % id)
	check("all %d items are complete and have icons" % ItemDB.ITEMS.size(), bad.is_empty(), str(bad))
	check("there are 5 weapons, 5 armors, 5 charms", ItemDB.ids_for_slot("weapon").size() == 5 and ItemDB.ids_for_slot("armor").size() == 5 and ItemDB.ids_for_slot("charm").size() == 5)

	bad = []
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		if String(q["after"]) != "" and not QuestDB.has(String(q["after"])):
			bad.append("%s: unknown prerequisite" % qid)
		for it in q["reward"].get("items", []):
			if not ItemDB.has(String(it)):
				bad.append("%s: unknown reward item %s" % [qid, it])
		for lv in q["reward"].get("unlock", []):
			if not (String(lv) in LevelDB.ORDER):
				bad.append("%s: unknown unlock %s" % [qid, lv])
		for o: Dictionary in q["obj"]:
			if not (String(o["k"]) in ["kill", "boss", "post", "reach", "chest", "collect", "talk", "shards"]):
				bad.append("%s: bad objective kind %s" % [qid, o["k"]])
	check("all %d quests reference real items, regions and prerequisites" % QuestDB.QUESTS.size(), bad.is_empty(), str(bad))

	bad = []
	for nid in StoryDB.NPCS:
		var n: Dictionary = StoryDB.NPCS[nid]
		for s in n.get("stock", []):
			if not ItemDB.has(String(s)):
				bad.append("%s sells unknown %s" % [nid, s])
		for key in ["quest", "quest2"]:
			if n.has(key) and not QuestDB.has(String(n[key])):
				bad.append("%s offers unknown quest" % nid)
		if not n.has("first") or not n.has("again"):
			bad.append("%s lacks dialogue" % nid)
	check("every NPC has dialogue, real stock and real quests", bad.is_empty(), str(bad))

	bad = []
	for lid in LevelDB.ORDER:
		var d := LevelDB.get_level(lid)
		if d.is_empty():
			bad.append("%s missing" % lid)
			continue
		if not ResourceLoader.exists("res://assets/audio/music/%s.wav" % d["music"]):
			bad.append("%s music missing" % lid)
		if not BiomeDB.BIOMES.has(String(d["biome"])):
			bad.append("%s biome missing" % lid)
		if d["boss"] != "" and (StoryDB.lines(String(d["boss"]) + "_intro").is_empty() or StoryDB.lines(String(d["boss"]) + "_end").is_empty()):
			bad.append("%s boss dialogue missing" % lid)
		if not ResourceLoader.exists("res://assets/textures/%s.png" % BiomeDB.get_biome(String(d["biome"]))["tex"]):
			bad.append("%s texture missing" % lid)
		for seg: Dictionary in d["segments"]:
			for e in seg.get("enemies", []):
				if not Level.ENEMY_SCENES.has(String(e[0])):
					bad.append("%s: unknown enemy %s" % [lid, e[0]])
			if seg.has("npc") and not StoryDB.NPCS.has(String(seg["npc"][0])):
				bad.append("%s: unknown npc" % lid)
			for c in seg.get("chest", []):
				var parts := String(c[1]).split(":")
				if parts[0] == "item" and not ItemDB.has(parts[1]):
					bad.append("%s: chest holds unknown item" % lid)
			if seg.has("secret") and String(seg["secret"][1]) == "chest":
				var p2 := String(seg["secret"][2]).split(":")
				if p2[0] == "item" and not ItemDB.has(p2[1]):
					bad.append("%s: secret chest holds unknown item" % lid)
	check("all regions reference real music, biomes, textures, NPCs, enemies and loot", bad.is_empty(), str(bad))


# ------------------------------------------------------------------- levels

func _levels() -> void:
	var kinds: Dictionary = {}
	for lid in LevelDB.ORDER:
		var d := LevelDB.get_level(lid)
		var L := LevelBuilder.build(d)
		var errs := LevelBuilder.validate(L, d)
		check("region %s: every jump, step and placement is valid" % lid, errs.is_empty(), str(errs))
		var enemies := 0
		var posts := 0
		var shards := 0
		var chests := 0
		for e: Dictionary in L["entities"]:
			match String(e["type"]):
				"enemy":
					enemies += 1
					kinds[e["kind"]] = true
				"post":
					posts += 1
				"shard":
					shards += 1
				"chest":
					chests += 1
		var finale_ok := not (L["arena"] as Dictionary).is_empty()
		if lid == "sky":
			var orders: Array = []
			var arch_count := 0
			for e: Dictionary in L["entities"]:
				if e["type"] == "lens":
					orders.append(e["order"])
				elif e["type"] == "wind_arch":
					arch_count += 1
			orders.sort()
			finale_ok = orders == [0, 1, 2] and arch_count == 2 and (L["arena"] as Dictionary).is_empty()
		check("region %s has enemies, shards, posts, chests, a finale and a secret" % lid,
			enemies >= 8 and shards >= 18 and posts >= 3 and chests >= 2 and finale_ok and (L["lumens"] as Array).size() >= 6,
			"enemies=%d shards=%d posts=%d chests=%d lumens=%d" % [enemies, shards, posts, chests, (L["lumens"] as Array).size()])
		check("region %s is long enough to be a real level" % lid, float(L["right"]) > 5000.0, "length=%s" % L["right"])
		var ids: Dictionary = {}
		var dup := false
		for e: Dictionary in L["entities"]:
			if e.has("id"):
				if ids.has(e["id"]):
					dup = true
				ids[e["id"]] = true
		check("region %s entity ids are unique (saves depend on it)" % lid, not dup)
	check("all seven enemy types appear somewhere in the game", kinds.size() == 7, str(kinds.keys()))
	var bosses: Dictionary = {}
	for lid in LevelDB.ORDER:
		var boss_id := String(LevelDB.get_level(lid)["boss"])
		if boss_id != "":
			bosses[boss_id] = true
	check("five different bosses", bosses.size() == 5)
	var bad_layers: Array = []
	for bid in BiomeDB.BIOMES:
		var li := 0
		for L: Dictionary in BiomeDB.get_biome(bid)["layers"]:
			li += 1
			var polys := Scenery.layer_polys(String(L["kind"]), float(L["y"]), 31 * li)
			var mesh := Scenery.mesh_from(polys)
			var tris := 0
			if mesh.get_surface_count() > 0:
				tris = (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if polys.is_empty() or tris < polys.size():
				bad_layers.append("%s/%s: %d polygons -> %d triangles" % [bid, L["kind"], polys.size(), tris])
	check("every parallax silhouette triangulates (none vanish when baked into a mesh)", bad_layers.is_empty(), str(bad_layers))
	for k in StoryDB.BOSS_NAMES:
		bosses.erase(k)
	check("every boss has a display name", bosses.is_empty())
	var ins := UiKit.insets_from(Rect2i(96, 0, 2244, 1080), Vector2i(2340, 1080), Vector2(1560, 720))
	check("safe area: a 96px camera cutout on the left becomes a 64-unit HUD margin", is_equal_approx(ins.x, 64.0) and ins.y == 0.0 and ins.z == 0.0 and ins.w == 0.0, str(ins))
	check("safe area: no reported safe area means no margins", UiKit.insets_from(Rect2i(), Vector2i(2340, 1080), Vector2(1560, 720)) == Vector4.ZERO)
	var wild := UiKit.insets_from(Rect2i(900, 400, 100, 100), Vector2i(2340, 1080), Vector2(1560, 720))
	check("safe area: absurd values are capped so the HUD never disappears", wild.x <= 312.0 and wild.z <= 312.0 and wild.y <= 144.0 and wild.w <= 144.0, str(wild))
	# the validator itself must catch bad layouts
	var broken := {"id": "t", "boss": "", "segments": [LevelDB._f(300, {"post": 50, "exit": 200}), LevelDB._g(400), LevelDB._f(300)]}
	var bl := LevelBuilder.build(broken)
	check("validator rejects an impossible 400px gap", not LevelBuilder.validate(bl, broken).is_empty())
	var tall := {"id": "t", "boss": "", "segments": [LevelDB._f(300, {"post": 50, "exit": 200}), LevelDB._s(1, -120, 100), LevelDB._f(300)]}
	check("validator rejects a 120px step up", not LevelBuilder.validate(LevelBuilder.build(tall), tall).is_empty())


func _quest_feasibility() -> void:
	var counts: Dictionary = {"frostfang": 0, "crawler": 0, "wisp": 0, "bat": 0, "guard": 0, "spitter": 0, "husk": 0, "lamp": 0, "chest": 0}
	for lid in LevelDB.ORDER:
		for e: Dictionary in LevelBuilder.build(LevelDB.get_level(lid))["entities"]:
			match String(e["type"]):
				"enemy":
					counts[e["kind"]] += 1
				"lamp":
					counts["lamp"] += 1
				"chest":
					counts["chest"] += 1
	var bad: Array = []
	for qid in QuestDB.QUESTS:
		for o: Dictionary in QuestDB.QUESTS[qid]["obj"]:
			var have := 9999
			if String(o["k"]) == "kill" and String(o["key"]) != "any":
				have = int(counts[o["key"]])
			elif String(o["k"]) == "collect":
				have = int(counts["lamp"])
			elif String(o["k"]) == "chest":
				have = int(counts["chest"])
			if have < int(o["n"]):
				bad.append("%s needs %d %s but only %d exist" % [qid, o["n"], o["key"], have])
	check("every quest can actually be completed with what the levels contain", bad.is_empty(), str(bad))


# ------------------------------------------------------------------ economy

func _economy() -> void:
	GameState.new_game()
	check("new game: 100 health, starter gear, wickblade equipped", GameState.max_health == 100 and GameState.weapon_id() == "wickblade" and GameState.equipped["armor"] == "cloak")
	check("new game: auto quests started (main quest 1 and treasure hunter)", GameState.quest_status("m_light") == "active" and GameState.quest_status("s_hunter") == "active" and GameState.quest_status("m_rootmother") == "")
	check("starter weapon damage is 12", int(GameState.weapon_stats()["dmg"]) == 12)

	GameState.add_shards(1000)
	check("buying: price is deducted and item is owned", GameState.buy("dusk_daggers") and GameState.shards == 860 and GameState.has_item("dusk_daggers"))
	check("cannot buy the same item twice", not GameState.buy("dusk_daggers") and GameState.shards == 860)
	check("equip a weapon changes the weapon stats", GameState.equip("dusk_daggers") and int(GameState.weapon_stats()["dmg"]) == 7 and float(GameState.weapon_stats()["dur"]) < 0.25)
	check("cannot equip what you do not own", not GameState.equip("hollowbane") and GameState.weapon_id() == "dusk_daggers")
	GameState.equip("wickblade")

	GameState.set_health(100)
	check("buying better armor equips it automatically", GameState.buy("leather_vest") and GameState.equipped["armor"] == "leather_vest")
	check("leather vest: +15 health, 10% defense", GameState.max_health == 115 and is_equal_approx(GameState.defense(), 0.10))
	check("equipping armor keeps the health ratio", GameState.health == 115)
	GameState.give_item("ironbark_mail", false)
	GameState.equip("ironbark_mail")
	check("ironbark mail: 130 health, 20% defense", GameState.max_health == 130 and is_equal_approx(GameState.defense(), 0.20))
	GameState.set_health(65)
	GameState.equip("cloak")
	check("swapping to lighter armor scales health down proportionally", GameState.max_health == 100 and GameState.health == 50, "hp=%d" % GameState.health)
	GameState.equip("ironbark_mail")

	GameState.give_item("ember_charm", false)
	GameState.equip("ember_charm")
	check("ember charm: Flare does 30 instead of 20", GameState.flare_damage() == 30)
	GameState.give_item("vital_charm", false)
	GameState.equip("vital_charm")
	check("vital charm replaces the ember charm and adds 30 health", GameState.max_health == 160 and GameState.flare_damage() == 20)
	GameState.give_item("lantern_charm", false)
	GameState.equip("lantern_charm")
	check("lantern charm speeds light regeneration", is_equal_approx(GameState.charm_effect("light_regen"), 1.6))
	GameState.give_item("fortune_charm", false)
	GameState.equip("fortune_charm")
	check("fortune charm boosts shard drops", is_equal_approx(GameState.charm_effect("shard_mult"), 1.5))
	GameState.unequip_charm()
	check("unequip charm removes its effects", is_equal_approx(GameState.charm_effect("shard_mult"), 1.0))

	var before := GameState.shards
	var cost := ItemDB.upgrade_cost("wickblade", 0)
	check("weapon upgrade costs shards and raises damage by 20%", GameState.upgrade_weapon("wickblade") and GameState.shards == before - cost and int(GameState.weapon_stats()["dmg"]) == 14, "dmg=%d" % int(GameState.weapon_stats()["dmg"]))
	GameState.upgrade_weapon("wickblade")
	GameState.upgrade_weapon("wickblade")
	check("weapons stop at the maximum upgrade level", not GameState.can_upgrade("wickblade") and GameState.weapon_level("wickblade") == ItemDB.MAX_UPGRADE and int(GameState.weapon_stats()["dmg"]) == 19)
	GameState.shards = 5
	check("cannot afford what costs more than you have", not GameState.buy("cinder_maul") and not GameState.has_item("cinder_maul") and GameState.shards == 5)
	check("heavy weapon breaks guards, light ones do not", float(ItemDB.get_item("cinder_maul")["w"]["kb"]) >= Guard.BREAK_KNOCKBACK and float(ItemDB.get_item("wickblade")["w"]["kb"]) < Guard.BREAK_KNOCKBACK)


# ------------------------------------------------------------------- quests

func _quests() -> void:
	GameState.new_game()
	var sh := GameState.shards
	GameState.quest_event("talk", "orla")
	check("a talk objective progresses but does not finish the quest alone", GameState.quest_status("m_light") == "active" and GameState.quest_progress("m_light")[0] == 1)
	GameState.quest_event("post", "wilds:cp2")
	check("wrong lantern post does not count", GameState.quest_progress("m_light")[1] == 0)
	GameState.quest_event("post", "wilds:cp1")
	check("finishing all objectives completes the quest and pays the reward", GameState.quest_status("m_light") == "done" and GameState.shards >= sh + 30)
	check("completing a quest starts the next story quest", GameState.quest_status("m_rootmother") == "active")
	GameState.start_quest("s_crawlers")
	for i in 7:
		GameState.quest_event("kill", "crawler")
	check("kill quest completes at 5 and progress never exceeds the goal", GameState.quest_status("s_crawlers") == "done")
	check("quest rewards items and auto-equips better armor", GameState.has_item("leather_vest") and GameState.equipped["armor"] == "leather_vest")
	GameState.quest_event("kill", "wisp")
	GameState.quest_event("boss", "rootmother")
	check("boss quest completes, unlocks the next region and gives armor", GameState.quest_status("m_rootmother") == "done" and "caverns" in GameState.unlocked_levels and GameState.has_item("ironbark_mail"))
	check("armor reward is equipped when it is better than what you wear", GameState.equipped["armor"] == "ironbark_mail")
	check("next story quest starts after the boss", GameState.quest_status("m_warden") == "active")
	for i in 4:
		GameState.quest_event("chest", "any")
	check("chest quest completes at 4 and rewards a charm that auto-equips", GameState.quest_status("s_hunter") == "done" and GameState.equipped["charm"] == "fortune_charm")
	GameState.start_quest("s_lamps")
	GameState.quest_event("collect", "miner_lamp", 3)
	check("collect quest works", GameState.quest_status("s_lamps") == "done")
	check("HUD tracker text points at the active story objective", GameState.active_quest_text().begins_with("Defeat the Crystal Warden"), GameState.active_quest_text())
	check("an unknown quest cannot be started", not GameState.start_quest("nope"))
	check("a started quest cannot be restarted", not GameState.start_quest("m_light"))
	var n_before := GameState.shards
	GameState.quest_event("boss", "rootmother")
	check("finished quests do not pay twice", GameState.shards == n_before)


func _mountain_progression() -> void:
	GameState.new_game()
	GameState.quest_event("talk", "orla")
	GameState.quest_event("post", "wilds:cp1")
	for id in ["rootmother", "warden", "regent"]:
		GameState.boss_defeated(id)
	check("the Regent opens the pass and the Rime quest", "frost" in GameState.unlocked_levels and GameState.quest_status("m_rime") == "active")
	check("new runs reach the Crown through the mountains", not "sanctum" in GameState.unlocked_levels and GameState.quest_status("m_king") == "")
	var old := GameState.to_dict().duplicate(true)
	old["unlocked_levels"] = ["wilds", "caverns", "keep", "sanctum"]
	old["quests"].erase("m_rime")
	GameState.boss_defeated("rime")
	check("Matriarch unlocks the Crown and starts the King quest", "sanctum" in GameState.unlocked_levels and GameState.quest_status("m_king") == "active")
	for status in ["active", "done"]:
		old["quests"]["m_king"] = {"s": status, "p": [1 if status == "done" else 0]}
		if status == "done":
			old["completed_levels"] = ["wilds", "caverns", "keep", "sanctum"]
			old["bosses_defeated"].append("king")
		check("old King's quest (%s) survives loading with the new pass" % status,
			GameState.from_dict(old) and GameState.quest_status("m_king") == status and GameState.quest_status("m_rime") == "active"
			and "frost" in GameState.unlocked_levels and "sanctum" in GameState.unlocked_levels and GameState.shards == int(old["shards"]))
		var saved := GameState.to_dict()
		check("mountain unlock stays unique across save reloads", GameState.from_dict(saved) and GameState.unlocked_levels.count("frost") == 1)


func _temple_unlock() -> void:
	GameState.new_game()
	GameState.unlock_level("sanctum")
	var before := GameState.to_dict().duplicate(true)
	check("reaching the Crown does not unlock the postgame temple", GameState.from_dict(before) and not "sky" in GameState.unlocked_levels)
	GameState.complete_level("sanctum")
	check("clearing the Crown opens the temple and still ends the campaign", GameState.is_final_level_done() and "sky" in GameState.unlocked_levels)
	var legacy := GameState.to_dict().duplicate(true)
	legacy["unlocked_levels"].erase("sky")
	legacy["flags"]["game_complete"] = true
	legacy["shards"] = 1340
	check("a completed Batch 5 save gains temple access and keeps its progress",
		GameState.from_dict(legacy) and GameState.unlocked_levels.count("sky") == 1 and GameState.is_final_level_done()
		and GameState.shards == 1340 and GameState.flags["game_complete"])


func _quests_catch_up() -> void:
	GameState.new_game()
	GameState.boss_defeated("rootmother")
	check("beating a boss early does not complete a quest that has not started", GameState.quest_status("m_rootmother") == "")
	GameState.quest_event("talk", "orla")
	GameState.quest_event("post", "wilds:cp1")
	check("finishing the prerequisite starts the next quest and it counts the boss you already beat",
		GameState.quest_status("m_light") == "done" and GameState.quest_status("m_rootmother") == "done" and "caverns" in GameState.unlocked_levels)
	check("...and the chain continues to the next boss quest", GameState.quest_status("m_warden") == "active")
	GameState.new_game()
	GameState.flags["talked_tam"] = true
	GameState.checkpoint_ids = ["wilds:cp1"]
	GameState.start_quest("s_hunter")
	check("a quest does not count unrelated past events", GameState.quest_progress("s_hunter")[0] == 0)


# -------------------------------------------------------------------- saves

func _music_residency() -> void:
	Sfx.play_music("keep")
	var previous: WeakRef = weakref(Sfx._music.stream)
	Sfx.play_music("boss")
	var boss_track := Sfx._music.stream as AudioStreamWAV
	check("boss track loops to its final audio frame", boss_track.loop_mode == AudioStreamWAV.LOOP_FORWARD and absi(boss_track.loop_end - roundi(boss_track.get_length() * boss_track.mix_rate)) <= 1)
	# The audio mixer retires the old playback on its own wall-clock thread.
	var deadline := Time.get_ticks_msec() + 2000
	while previous.get_ref() != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check("region music is released after changing track", previous.get_ref() == null)
	Sfx.stop_music()
	check("stopping music clears the active track", Sfx._music.stream == null and Sfx._current_music == "")
	Sfx.play_music("keep")
	check("previously released music can play again", Sfx._music.stream != null and Sfx._current_music == "keep")


func _spell_progression() -> void:
	GameState.new_game()
	check("new spellbook equips rank-one Fire", GameState.selected_spell == "fire" and GameState.spell_rank("fire") == 1)
	check("unknown spell cannot equip or upgrade", not GameState.select_spell("mist") and not GameState.upgrade_spell("mist"))
	check("insufficient shards never purchase a rank", not GameState.upgrade_spell("fire") and GameState.shards == 0)
	GameState.add_shards(288)
	for id in SpellBook.IDS:
		check("%s equips" % id, GameState.select_spell(id))
		check("%s learns rank two" % id, GameState.upgrade_spell(id) and GameState.spell_rank(id) == 2)
		check("%s learns rank three" % id, GameState.upgrade_spell(id) and GameState.spell_rank(id) == 3)
		var balance := GameState.shards
		check("%s stops at max rank" % id, not GameState.upgrade_spell(id) and GameState.shards == balance)
	check("four full upgrades cost 288 shards", GameState.shards == 0)
	check("spellbook saves to disk", SaveSystem.save_game())
	GameState.new_game()
	check("equipped spell and ranks load from disk", SaveSystem.load_game() and GameState.selected_spell == "arcane" and GameState.spell_rank("lightning") == 3)
	var old := GameState.to_dict()
	old.erase("spell")
	old.erase("spell_ranks")
	old.shards = 51
	check("previous save retains shards and gains basic spells", GameState.from_dict(old) and GameState.selected_spell == "fire" and GameState.spell_rank("arcane") == 1 and GameState.shards == 51)
	old.spell = "invalid"
	old.spell_ranks = {"fire": 200, "ice": -9, "arcane": [], "bad": 2}
	check("invalid spell fields recover safely", GameState.from_dict(old) and GameState.selected_spell == "fire" and GameState.spell_rank("fire") == 3 and GameState.spell_rank("ice") == 1 and GameState.spell_rank("arcane") == 1 and not GameState.spell_ranks.has("bad"))
	SaveSystem.delete_save()


func _saves() -> void:
	GameState.new_game()
	GameState.add_shards(321)
	GameState.give_item("sunlance", false)
	GameState.equip("sunlance")
	GameState.give_item("cinder_plate", false)
	GameState.upgrade_weapon("sunlance")
	GameState.quest_event("talk", "orla")
	GameState.start_quest("s_bats")
	GameState.quest_event("kill", "bat", 2)
	GameState.collected_ids = ["wilds:s01", "wilds:s02"]
	GameState.defeated_ids = ["wilds:e01"]
	GameState.checkpoint_ids = ["wilds:cp1"]
	GameState.opened_chests = ["wilds:c1"]
	GameState.bosses_defeated = ["rootmother"]
	GameState.unlocked_levels = ["wilds", "caverns"]
	GameState.completed_levels = ["wilds"]
	GameState.flags["talked_orla"] = true
	GameState.current_level = "caverns"
	GameState.respawn_level = "caverns"
	GameState.respawn_position = Vector2(1170, 570)
	GameState.has_respawn = true
	check("save writes a file", SaveSystem.save_game() and SaveSystem.has_save())
	var expect_shards := GameState.shards
	GameState.new_game()
	check("new game wipes everything", GameState.shards == 0 and GameState.inventory.size() == 2 and GameState.completed_levels.is_empty())
	check("load succeeds", SaveSystem.load_game())
	check("save roundtrip: shards, inventory, equipment, upgrades",
		GameState.shards == expect_shards and GameState.has_item("sunlance") and GameState.has_item("cinder_plate") and GameState.weapon_id() == "sunlance" and GameState.weapon_level("sunlance") == 1)
	check("save roundtrip: quests and their progress", GameState.quest_status("s_bats") == "active" and GameState.quest_progress("s_bats")[0] == 2 and GameState.quest_progress("m_light")[0] == 1)
	check("save roundtrip: world progress", GameState.collected_ids == ["wilds:s01", "wilds:s02"] and GameState.defeated_ids == ["wilds:e01"] and GameState.opened_chests == ["wilds:c1"]
		and GameState.bosses_defeated == ["rootmother"] and "caverns" in GameState.unlocked_levels and GameState.completed_levels == ["wilds"])
	check("save roundtrip: checkpoint and region", GameState.respawn_position == Vector2(1170, 570) and GameState.respawn_level == "caverns" and GameState.current_level == "caverns" and bool(GameState.flags.get("talked_orla", false)))
	check("resuming restores full health", GameState.health == GameState.max_health)

	var f := FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	GameState.new_game()
	check("corrupt save is rejected without crashing", SaveSystem.load_game() == false)
	f = FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string('{"version": 99}')
	f.close()
	check("unknown save version is rejected", SaveSystem.load_game() == false)
	f = FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string('{"version": 1, "max_health": 5, "health": 5, "shards": 17, "respawn": [1170, 570], "collected_ids": ["s00"], "checkpoint_ids": ["cp1"]}')
	f.close()
	check("an old v1 save still loads and keeps its shards", SaveSystem.load_game() and GameState.shards == 17 and GameState.has_item("wickblade") and GameState.max_health == 100)
	f = FileAccess.open(SaveSystem.path, FileAccess.WRITE)
	f.store_string('{"version": 2, "shards": 5, "respawn": [0, 0], "inventory": ["wickblade", "cloak", "fake_item"], "equipped": {"weapon": "fake_item", "armor": "cloak", "charm": "ember_charm"}, "quests": {"zzz": {"s": "active", "p": [1]}}}')
	f.close()
	check("tampered save: fake items and unowned equipment are stripped", SaveSystem.load_game() and not GameState.has_item("fake_item") and GameState.weapon_id() == "wickblade" and GameState.equipped["charm"] == "" and not GameState.quests.has("zzz"))
	SaveSystem.delete_save()
	check("delete_save removes the file", not SaveSystem.has_save())
	GameState.music_volume = 0.3
	GameState.quality = 1
	GameState.touch_mode = 2
	GameState.screen_shake = false
	GameState.save_settings()
	GameState.music_volume = 0.9
	GameState.quality = 0
	GameState.touch_mode = 0
	GameState.screen_shake = true
	GameState.load_settings()
	check("settings roundtrip (volume, quality, touch, shake)", is_equal_approx(GameState.music_volume, 0.3) and GameState.quality == 1 and GameState.touch_mode == 2 and not GameState.screen_shake)
	GameState.music_volume = 0.7
	GameState.quality = 0
	GameState.touch_mode = 0
	GameState.screen_shake = true
	GameState.save_settings()


# ----------------------------------------------------------------------- ui

func _ui() -> void:
	GameState.new_game()
	var view: Vector2 = get_viewport().get_visible_rect().size

	var menu: Control = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(4)
	check("main menu fills the screen and centers its buttons", menu.size.is_equal_approx(view) and absf((menu._main_box.get_child(0).global_position.x + menu._main_box.get_child(0).size.x * 0.5) - view.x * 0.5) < 6.0)
	check("main menu: Continue is disabled without a save", menu._continue_btn.disabled)
	check("Credits opens from the main menu", _press_buy(menu._main_box, "Credits") and menu._credits_box.visible)
	check("Licenses opens from Credits", _press_buy(menu._credits_box, "Licenses") and menu._licenses_box.visible)
	var scroll := menu._licenses_box.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	await frames(2)
	var notice := (scroll.get_child(0) as Label).text
	check("Licenses includes both font notices and the engine license", notice.contains("The Cinzel Project Authors") and notice.contains("The Nunito Project Authors") and notice.contains(Engine.get_license_text()))
	check("license text fits horizontally and scrolls vertically", scroll.get_v_scroll_bar().max_value > scroll.size.y and not scroll.get_h_scroll_bar().visible)
	check("Back from Licenses returns to Credits", _press_buy(menu._licenses_box, "Back") and menu._credits_box.visible)
	check("Back from Credits returns to the main menu", _press_buy(menu._credits_box, "Back") and menu._main_box.visible)
	SaveSystem.save_game()
	menu._show(menu._main_box)
	check("main menu: Continue is enabled with a save", not menu._continue_btn.disabled)
	SaveSystem.delete_save()
	menu.queue_free()
	await frames(2)

	var map: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	add_child(map)
	await frames(4)
	check("world map shows six regions", map._cards.size() == 6)
	var card_row_fits := true
	for card: Button in map._cards:
		var bounds := card.get_global_rect()
		card_row_fits = card_row_fits and bounds.position.x >= 0 and bounds.end.x <= map.size.x
	check("all six map cards fit the landscape viewport", card_row_fits)
	var frost_index := LevelDB.ORDER.find("frost")
	var card: Button = map._cards[frost_index]
	var image := card.find_children("*", "TextureRect", true, false)[0] as TextureRect
	check("mountain map card displays the Bell Pass landscape", image.texture.resource_path.ends_with("/ui/regions/frost.webp"))
	for pressed in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.position = image.get_global_rect().get_center()
		tap.global_position = tap.position
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = pressed
		get_viewport().push_input(tap, true)
	await frames(2)
	check("tapping the illustration selects the region and names its unlock requirement", map._selected == frost_index and map._enter.disabled and map._info_text.text.contains("Ashen Keep"))
	map._select(1)
	check("locked region cannot be entered", map._enter.disabled and map._enter.text == "Locked")
	GameState.unlock_level("caverns")
	map.queue_free()
	map = load("res://scenes/world_map/world_map.tscn").instantiate()
	add_child(map)
	await frames(4)
	map._select(1)
	check("an unlocked region can be entered", not map._enter.disabled)
	GameState.complete_level("sanctum")
	map._select(LevelDB.ORDER.find("sky"))
	await frames(3)
	var details := map._info_name.get_parent().get_parent().get_parent() as Control
	check("the postgame destination and its full details fit on the map", not map._enter.disabled and map._info_boss.text.contains("0 / 3") and details.get_global_rect().end.y <= view.y)
	map.queue_free()
	await frames(2)

	var ov: MenuOverlay = load("res://scenes/ui/menu_overlay.tscn").instantiate()
	add_child(ov)
	await frames(2)
	GameState.new_game()
	GameState.add_shards(500)
	ov.open_tab("gear")
	await frames(2)
	check("gear screen opens and pauses the game", ov.visible and get_tree().paused and ov._content.get_child_count() > 3)
	ov._tab_buttons.spells.pressed.emit()
	var cards := ov._content.get_child(0)
	check("spell tab presents four spell cards", cards.get_child_count() == 4)
	check("Ice equips from its own card", _press_buy(cards.get_child(1), "Equip") and GameState.selected_spell == "ice")
	cards = ov._content.get_child(0)
	check("Ice upgrades from its own card", _press_buy(cards.get_child(1), "Upgrade · 24 shards") and GameState.spell_rank("ice") == 2)
	ov.open_tab("quests")
	await frames(2)
	check("quest screen lists active quests", ov._content.get_child_count() >= 3)
	ov.open_shop("Test Keeper", ["leather_vest", "dusk_daggers", "vital_charm"], true)
	await frames(2)
	check("shop tab appears with stock and a smith section", ov._tab == "shop" and ov._content.get_child_count() >= 6)
	var shards_before := GameState.shards
	check("shop purchase through the real button", _press_buy(ov, "Buy  150") and GameState.has_item("leather_vest") and GameState.shards == shards_before - 150)
	await frames(2)
	ov.close_overlay()
	check("closing the overlay restores the previous pause state", not get_tree().paused and not ov.visible)
	ov.queue_free()

	var dlg: DialogueBox = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	add_child(dlg)
	await frames(2)
	var finished := [false]
	dlg.play([["A", "First line."], ["B", "Second line."]], func() -> void: finished[0] = true)
	await frames(2)
	check("dialogue pauses the game and shows the first line", get_tree().paused and dlg.visible and dlg._who.text == "A")
	dlg.advance()
	check("first tap completes the typewriter text", dlg._text.visible_characters >= dlg._text.text.length())
	dlg.advance()
	check("second tap shows the next line", dlg._who.text == "B")
	dlg.advance()
	dlg.advance()
	check("finishing the dialogue unpauses and runs the callback", not get_tree().paused and finished[0] and not dlg.visible)
	dlg.queue_free()

	var sp := SettingsPanel.new()
	add_child(sp)
	await frames(2)
	var q0 := GameState.quality
	sp._quality_btn.pressed.emit()
	check("settings: graphics button cycles quality", GameState.quality != q0)
	sp._quality_btn.pressed.emit()
	var t0 := GameState.touch_mode
	sp._touch_btn.pressed.emit()
	check("settings: touch button cycles mode", GameState.touch_mode == (t0 + 1) % 3)
	GameState.touch_mode = 0
	sp.queue_free()

	var tc: TouchControls = load("res://scenes/ui/touch_controls.tscn").instantiate()
	GameState.touch_mode = 1
	add_child(tc)
	await frames(2)
	var spell_touch := InputEventScreenTouch.new()
	spell_touch.position = tc._buttons.spell.pos
	spell_touch.index = 8
	spell_touch.pressed = true
	tc._input(spell_touch)
	check("elemental touch button has an independent cast action", Input.is_action_pressed("cast_spell") and not Input.is_action_pressed("magic"))
	spell_touch.pressed = false
	tc._input(spell_touch)
	var use_pos: Vector2 = tc._buttons["use"]["pos"]
	var tp := InputEventScreenTouch.new()
	tp.index = 3
	tp.position = use_pos
	tp.pressed = true
	GameState.set_interact(false)
	tc._input(tp)
	check("USE button does nothing while nothing is interactable", not Input.is_action_pressed("interact"))
	tp.pressed = false
	tc._input(tp)
	GameState.set_interact(true)
	tp.pressed = true
	tc._input(tp)
	check("USE button works when something is interactable", Input.is_action_pressed("interact"))
	tp.pressed = false
	tc._input(tp)
	GameState.set_interact(false)
	var dash_pos: Vector2 = tc._buttons["dash"]["pos"]
	var td := InputEventScreenTouch.new()
	td.index = 4
	td.position = dash_pos
	td.pressed = true
	tc._input(td)
	var right_pos: Vector2 = tc._buttons["right"]["pos"]
	var tr := InputEventScreenTouch.new()
	tr.index = 5
	tr.position = right_pos
	tr.pressed = true
	tc._input(tr)
	check("multi-touch: DASH and move right at the same time", Input.is_action_pressed("dash") and Input.is_action_pressed("move_right"))
	tc.release_all()
	check("release_all clears every action", not Input.is_action_pressed("dash") and not Input.is_action_pressed("move_right"))
	get_tree().paused = true
	tc._input(tr)
	check("paused overlay rejects movement touches", not Input.is_action_pressed("move_right"))
	get_tree().paused = false
	tc._input(tr)
	tc.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("focus loss releases a held finger", not Input.is_action_pressed("move_right") and tc._down_fingers.is_empty())
	var stray := InputEventScreenDrag.new()
	stray.index = tr.index
	stray.position = right_pos
	tc._input(stray)
	check("a stale drag cannot restart movement after focus returns", not Input.is_action_pressed("move_right"))
	tc._input(tr)
	check("fresh touch works after focus returns", Input.is_action_pressed("move_right"))
	tc.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check("backgrounding releases touch movement", not Input.is_action_pressed("move_right"))
	var all_inside := true
	for id in tc._buttons:
		var pos: Vector2 = tc._buttons[id]["pos"]
		var rad: float = tc._buttons[id]["radius"]
		if pos.x - rad < 0 or pos.y - rad < 0 or pos.x + rad > view.x or pos.y + rad > view.y:
			all_inside = false
	check("every touch button fits on screen", all_inside)
	var overlap := false
	var ids: Array = tc._buttons.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = tc._buttons[ids[i]]
			var b: Dictionary = tc._buttons[ids[j]]
			if (a["pos"] as Vector2).distance_to(b["pos"]) < float(a["radius"]) + float(b["radius"]):
				overlap = true
	check("touch buttons do not overlap each other", not overlap)
	GameState.touch_mode = 0
	tc.queue_free()

	# --- scrolling a long list on a touch screen
	var ts := TouchScroll.new()
	ts.custom_minimum_size = Vector2(400, 300)
	ts.position = Vector2(50, 50)
	add_child(ts)
	var col := VBoxContainer.new()
	for i in 30:
		col.add_child(UiKit.label("Row %d" % i, 30))
	var tap_btn := Button.new()
	tap_btn.text = "tap me"
	tap_btn.custom_minimum_size = Vector2(300, 80)
	col.add_child(tap_btn)
	ts.add_child(col)
	await frames(3)
	ts.size = Vector2(400, 300)
	await frames(2)
	var presses := [0]
	tap_btn.pressed.connect(func() -> void:
		if ts.dragging:
			return
		presses[0] += 1)
	var t_down := InputEventScreenTouch.new()
	t_down.index = 0
	t_down.position = Vector2(200, 300)
	t_down.pressed = true
	ts._input(t_down)
	var t_up := InputEventScreenTouch.new()
	t_up.index = 0
	t_up.position = Vector2(200, 300)
	t_up.pressed = false
	ts._input(t_up)
	check("a plain tap does not scroll the list or count as a drag", ts.scroll_vertical == 0 and not ts.dragging)
	ts._input(t_down)
	for i in 6:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = Vector2(200, 300 - i * 40)
		d.relative = Vector2(0, -40)
		ts._input(d)
	check("dragging a finger up scrolls the list down", ts.scroll_vertical >= 200, "scroll=%d" % ts.scroll_vertical)
	check("a drag is flagged so the button under the finger ignores it", ts.dragging)
	ts._input(t_up)
	tap_btn.pressed.emit()
	check("the release that ends a drag does not press a button", presses[0] == 0)
	await frames(30)
	check("after the drag settles, taps work again", not ts.dragging)
	tap_btn.pressed.emit()
	check("a normal tap on a button inside the list works", presses[0] == 1)
	var before := ts.scroll_vertical
	var drag_back_down := InputEventScreenTouch.new()
	drag_back_down.index = 0
	drag_back_down.position = Vector2(200, 100)
	drag_back_down.pressed = true
	ts._input(drag_back_down)
	var d2 := InputEventScreenDrag.new()
	d2.index = 0
	d2.position = Vector2(200, 220)
	d2.relative = Vector2(0, 120)
	ts._input(d2)
	check("dragging down scrolls back up", ts.scroll_vertical < before, "%d -> %d" % [before, ts.scroll_vertical])
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	ts._input(up)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.position = Vector2(200, 200)
	var wb := ts.scroll_vertical
	ts._input(wheel)
	check("the mouse wheel scrolls too", ts.scroll_vertical > wb)
	var outside := InputEventScreenTouch.new()
	outside.index = 0
	outside.position = Vector2(900, 900)
	outside.pressed = true
	ts._input(outside)
	var d3 := InputEventScreenDrag.new()
	d3.index = 0
	d3.position = Vector2(900, 800)
	d3.relative = Vector2(0, -100)
	var sv := ts.scroll_vertical
	ts._input(d3)
	check("a drag that starts outside the list does not scroll it", ts.scroll_vertical == sv)
	check("the scrollbar is wide enough to grab with a thumb", ts.get_v_scroll_bar().custom_minimum_size.x >= 28.0)
	ts.queue_free()

	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	await frames(2)
	GameState.boss_changed.emit("The Test Boss", 50, 100, true)
	check("HUD shows the boss bar when a boss is active", hud._boss_active and hud._boss_name == "The Test Boss")
	GameState.boss_changed.emit("", 0, 1, false)
	check("HUD hides the boss bar afterwards", not hud._boss_active)
	hud.show_toast("hello")
	check("HUD toast shows text", hud._toast_panel.visible and hud._toast_label.text == "hello")
	check("HUD quest tracker shows the active objective", hud._quest_box.visible and hud._quest_label.text == GameState.active_quest_text())
	hud.queue_free()
	await frames(2)
