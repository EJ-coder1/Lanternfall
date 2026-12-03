class_name MenuOverlay
extends CanvasLayer
## Full-screen Gear / Quests / Shop screen. Opened from the pause menu, the world map, or by talking to a shopkeeper.

signal opened
signal closed

var _tab: String = "gear"
var _stock: Array = []
var _shop_name: String = ""
var _smith: bool = false
var _shop_enabled: bool = false
var _was_paused: bool = false
var _content: VBoxContainer
var _tab_buttons: Dictionary = {}
var _shard_label: Label
var _scroll: TouchScroll


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.theme = UiKit.theme()
	UiKit.full_rect(root)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	UiKit.full_rect(dim)
	root.add_child(dim)
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1120, 620)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	for t in [["gear", "Gear"], ["quests", "Quests"], ["spells", "Spells"], ["shop", "Shop"]]:
		var b := UiKit.button(t[1], Vector2(170, 56))
		b.toggle_mode = true
		b.pressed.connect(_on_tab.bind(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	head.add_child(tabs)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UiKit.icon_rect("ui_shard", 40))
	_shard_label = UiKit.label("0", 30, Color("fff3c9"), true)
	head.add_child(_shard_label)
	var close := UiKit.button("Close", Vector2(150, 56))
	close.pressed.connect(close_overlay)
	head.add_child(close)
	col.add_child(head)
	_scroll = TouchScroll.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(1060, 470)
	col.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	_scroll.add_child(_content)
	GameState.shards_changed.connect(func(_t: int) -> void:
		if visible:
			_rebuild())


func open_tab(tab: String) -> void:
	_show(tab)


func open_shop(npc_name: String, stock: Array, smith: bool) -> void:
	_stock = stock
	_shop_name = npc_name
	_smith = smith
	_shop_enabled = true
	_show("shop")


func _show(tab: String) -> void:
	if not visible:
		_was_paused = get_tree().paused
		get_tree().paused = true
		visible = true
		Sfx.play("ui_open")
		opened.emit()
	_tab = tab
	_rebuild()


func close_overlay() -> void:
	if not visible:
		return
	visible = false
	_shop_enabled = false
	get_tree().paused = _was_paused
	Sfx.play("ui_click")
	closed.emit()


func _on_tab(tab: String) -> void:
	Sfx.play("ui_click")
	_tab = tab
	_rebuild()


func _rebuild() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_shard_label.text = str(GameState.shards)
	_tab_buttons["shop"].visible = _shop_enabled
	if _tab == "shop" and not _shop_enabled:
		_tab = "gear"
	for k in _tab_buttons:
		(_tab_buttons[k] as Button).button_pressed = (k == _tab)
	match _tab:
		"gear":
			_build_gear()
		"quests":
			_build_quests()
		"spells":
			_build_spells()
		"shop":
			_build_shop()


# --------------------------------------------------------------------- gear

func _build_spells() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(grid)
	for id in SpellBook.IDS:
		var data: Dictionary = SpellBook.DATA[id]
		var rank := GameState.spell_rank(id)
		var tint: Color = data.color
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _flat(Color("112128"), tint if id == GameState.selected_spell else Color("415052")))
		grid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		card.add_child(col)
		var head := HBoxContainer.new()
		var sigil := SpellSigil.new()
		sigil.element = id
		head.add_child(sigil)
		var heading := VBoxContainer.new()
		head.add_child(heading)
		heading.add_child(UiKit.label("%s   %s" % [data.name, ["I", "II", "III"][rank - 1]], 29, tint, true))
		heading.add_child(UiKit.label("%d light   ·   %ss cooldown" % [data.light, str(data.cooldown)], 19, UiKit.TEXT_DIM))
		col.add_child(head)
		col.add_child(UiKit.label(SpellBook.effect(id, rank), 22, Color("eff5eb")))
		var next_text := "Fully upgraded"
		if rank < SpellBook.MAX_RANK:
			next_text = "Next   " + SpellBook.effect(id, rank + 1)
		col.add_child(UiKit.label(next_text, 18, UiKit.TEXT_DIM))
		var row := HBoxContainer.new()
		col.add_child(row)
		var selected: bool = GameState.selected_spell == id
		var equip := UiKit.button("Equipped" if selected else "Equip", Vector2(143, 52))
		equip.disabled = selected
		equip.pressed.connect(_equip_spell.bind(id))
		row.add_child(equip)
		var upgrade := UiKit.button("Max rank", Vector2(222, 52))
		upgrade.disabled = true
		if rank < SpellBook.MAX_RANK:
			var price: int = SpellBook.UPGRADE_COST[rank]
			upgrade.text = "Upgrade · %d shards" % price
			upgrade.disabled = GameState.shards < price
			upgrade.pressed.connect(_upgrade_spell.bind(id))
		row.add_child(upgrade)
	_content.add_child(UiKit.label("Cast with F, left bumper, or the spell’s touch button.", 19, Color("c7d7d1")))


func _equip_spell(id: String) -> void:
	if not _scroll.dragging and GameState.select_spell(id):
		Sfx.play("ui_click")
		_rebuild()


func _upgrade_spell(id: String) -> void:
	if not _scroll.dragging and GameState.upgrade_spell(id):
		Sfx.play("shop_buy")


func _build_gear() -> void:
	var eq := HBoxContainer.new()
	eq.add_theme_constant_override("separation", 14)
	for slot in ["weapon", "armor", "charm"]:
		eq.add_child(_slot_card(slot))
	_content.add_child(eq)
	var def_pct := int(round(GameState.defense() * 100.0))
	_content.add_child(UiKit.label("Health %d    Defense %d%%    Weapon damage %d    Flare damage %d" % [GameState.max_health, def_pct,
		int(GameState.weapon_stats()["dmg"]), GameState.flare_damage()], 22, UiKit.TEXT_DIM))
	for slot in ["weapon", "armor", "charm"]:
		var any := false
		for id in GameState.inventory:
			if ItemDB.get_item(id)["slot"] == slot:
				if not any:
					_content.add_child(UiKit.label(ItemDB.SLOT_PLURAL[slot], 28, UiKit.GOLD, true))
					any = true
				_content.add_child(_item_row(id, "equip"))


func _slot_card(slot: String) -> Control:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.1, 0.13, 0.9), UiKit.GOLD_DIM))
	var id := String(GameState.equipped.get(slot, ""))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var ic := UiKit.icon_rect(id if id != "" else "ui_lock", 64)
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_child(UiKit.label(ItemDB.SLOT_NAMES[slot], 18, UiKit.TEXT_DIM))
	if id == "":
		v.add_child(UiKit.label("Empty", 24, UiKit.TEXT_DIM, true))
	else:
		v.add_child(UiKit.label(String(ItemDB.get_item(id)["name"]), 22, ItemDB.rarity_color(id), true))
	h.add_child(v)
	pc.add_child(h)
	return pc


func _flat(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _item_row(id: String, mode: String) -> Control:
	var it := ItemDB.get_item(id)
	var pc := PanelContainer.new()
	var equipped := GameState.is_item_equipped(id)
	pc.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.11, 0.14, 0.92), ItemDB.rarity_color(id) if equipped else Color(0.2, 0.3, 0.34)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(UiKit.icon_rect(id, 64))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := String(it["name"])
	if it.has("w") and GameState.weapon_level(id) > 0:
		nm += "  +%d" % GameState.weapon_level(id)
	v.add_child(UiKit.label(nm, 24, ItemDB.rarity_color(id), true))
	var desc := UiKit.label("  |  ".join(PackedStringArray(ItemDB.stat_lines(id))), 18, UiKit.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(560, 0)
	v.add_child(desc)
	if it.has("desc") and not it.has("c"):
		var d2 := UiKit.label(String(it["desc"]), 18, Color("b8cfc8"))
		d2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d2.custom_minimum_size = Vector2(560, 0)
		v.add_child(d2)
	h.add_child(v)
	var btn := UiKit.button("", Vector2(210, 56))
	match mode:
		"equip":
			btn.text = "Equipped" if equipped else "Equip"
			btn.disabled = equipped
			btn.pressed.connect(func() -> void:
				if _scroll.dragging:
					return
				GameState.equip(id)
				Sfx.play("ui_click")
				_rebuild())
		"buy":
			var price := int(it["price"])
			if GameState.has_item(id):
				btn.text = "Owned"
				btn.disabled = true
			else:
				btn.text = "Buy  %d" % price
				btn.disabled = GameState.shards < price
				btn.pressed.connect(func() -> void:
					if _scroll.dragging:
						return
					if GameState.buy(id):
						Sfx.play("shop_buy")
						GameState.toast.emit("Bought %s" % it["name"])
					_rebuild())
		"upgrade":
			var lvl := GameState.weapon_level(id)
			if lvl >= ItemDB.MAX_UPGRADE:
				btn.text = "Max level"
				btn.disabled = true
			else:
				var cost := ItemDB.upgrade_cost(id, lvl)
				btn.text = "Upgrade  %d" % cost
				btn.disabled = GameState.shards < cost
				btn.pressed.connect(func() -> void:
					if _scroll.dragging:
						return
					if GameState.upgrade_weapon(id):
						Sfx.play("shop_buy")
					_rebuild())
	h.add_child(btn)
	pc.add_child(h)
	return pc


# ------------------------------------------------------------------- quests

func _build_quests() -> void:
	var any := false
	for kind in ["main", "side"]:
		var ids: Array = []
		for id in QuestDB.QUESTS:
			if QuestDB.QUESTS[id]["kind"] == kind and GameState.quest_status(id) != "":
				ids.append(id)
		if ids.is_empty():
			continue
		any = true
		_content.add_child(UiKit.label("Main Quests" if kind == "main" else "Side Quests", 28, UiKit.GOLD, true))
		for id in ids:
			_content.add_child(_quest_card(id))
	if not any:
		_content.add_child(UiKit.label("No quests yet. Talk to people you meet.", 24, UiKit.TEXT_DIM))


func _quest_card(id: String) -> Control:
	var q := QuestDB.get_quest(id)
	var done := GameState.quest_status(id) == "done"
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.11, 0.14, 0.92), UiKit.GREEN if done else UiKit.GOLD_DIM))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(UiKit.icon_rect("ui_check" if done else "ui_quest", 34))
	head.add_child(UiKit.label(String(q["title"]), 26, UiKit.GREEN if done else Color("ffe9a8"), true))
	v.add_child(head)
	var d := UiKit.label(String(q["desc"]), 20, Color("b8cfc8"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(980, 0)
	v.add_child(d)
	var prog := GameState.quest_progress(id)
	var objs: Array = q["obj"]
	for i in objs.size():
		var n := int(objs[i]["n"])
		var cur := mini(int(prog[i]), n)
		var line := "%s %s%s" % ["[x]" if cur >= n else "[ ]", objs[i]["text"], (" (%d/%d)" % [cur, n]) if n > 1 else ""]
		v.add_child(UiKit.label(line, 20, UiKit.GREEN if cur >= n else UiKit.TEXT))
	var r: Dictionary = q["reward"]
	var rw: Array = []
	if r.has("shards"):
		rw.append("%d shards" % int(r["shards"]))
	for it in r.get("items", []):
		rw.append(String(ItemDB.get_item(it)["name"]))
	for lv in r.get("unlock", []):
		rw.append("unlocks " + String(LevelDB.get_level(lv)["name"]))
	v.add_child(UiKit.label("Reward: " + ", ".join(PackedStringArray(rw)), 18, UiKit.TEXT_DIM))
	pc.add_child(v)
	return pc


# --------------------------------------------------------------------- shop

func _build_shop() -> void:
	_content.add_child(UiKit.label(_shop_name, 32, UiKit.GOLD, true))
	for id in _stock:
		_content.add_child(_item_row(String(id), "buy"))
	if _smith:
		_content.add_child(UiKit.label("Sharpen weapons", 28, UiKit.GOLD, true))
		var any := false
		for id in GameState.inventory:
			if ItemDB.get_item(id).has("w"):
				any = true
				_content.add_child(_item_row(String(id), "upgrade"))
		if not any:
			_content.add_child(UiKit.label("You carry no weapons to sharpen.", 22, UiKit.TEXT_DIM))
