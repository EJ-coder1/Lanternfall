class_name Chest
extends Node2D
## Treasure chest. Press USE nearby. Loot is "shards:N" or "item:id".

@export var chest_id: String = ""
@export var loot: String = "shards:40"

var interact_radius: float = 100.0
var opened: bool = false

var _lid: Node2D
var _marker: Node2D
var _t: float = 0.0


func _ready() -> void:
	opened = chest_id in GameState.opened_chests
	if not opened:
		add_to_group("interactable")
	_build_visual()
	if opened:
		_lid.rotation = -1.2


func can_interact() -> bool:
	return not opened


func interact(_player: Node) -> void:
	if opened:
		return
	opened = true
	remove_from_group("interactable")
	GameState.opened_chests.append(chest_id)
	var parts := loot.split(":")
	var kind := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	if kind == "shards":
		GameState.add_shards(int(arg))
		GameState.quest_event("shards", "", int(arg))
		GameState.toast.emit("Found %s shards" % arg)
	elif kind == "item":
		if not GameState.give_item(arg):
			var refund := int(ItemDB.get_item(arg)["price"]) / 2
			GameState.add_shards(refund)
			GameState.toast.emit("Found %d shards" % refund)
	GameState.quest_event("chest", "any")
	Sfx.play("chest_open")
	Fx.burst(get_parent(), global_position + Vector2(0, -24), Color("ffe9a0"), 14, 220.0, 0.6, 3.5)
	Fx.ring(get_parent(), global_position + Vector2(0, -24), Color("ffd890"), 80.0, 0.4)
	create_tween().tween_property(_lid, "rotation", -1.2, 0.25).set_trans(Tween.TRANS_BACK)
	_marker.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _marker and not opened:
		_marker.position.y = -58.0 + sin(_t * 3.0) * 3.0


func _build_visual() -> void:
	Draw.poly(self, [Vector2(-22, 0), Vector2(22, 0), Vector2(22, -22), Vector2(-22, -22)], Color("8a5a34"), Color("4a2c16"), Color(0.04, 0.02, 0.01, 0.95), 2.0)
	Draw.poly(self, [Vector2(-22, -10), Vector2(22, -10), Vector2(22, -6), Vector2(-22, -6)], Color("f2b84b"), Color("a8802f"), Color(0, 0, 0, 0), 0.0)
	Draw.poly(self, [Vector2(-4, -16), Vector2(4, -16), Vector2(4, -6), Vector2(-4, -6)], Color("f2b84b"), Color("a8802f"), Color(0.2, 0.1, 0.02, 0.9), 1.2)
	_lid = Node2D.new()
	_lid.position = Vector2(-22, -22)
	add_child(_lid)
	Draw.poly(_lid, [Vector2(0, 0), Vector2(44, 0), Vector2(44, -6), Vector2(36, -14), Vector2(8, -14), Vector2(0, -6)], Color("a06a3c"), Color("5a3418"), Color(0.04, 0.02, 0.01, 0.95), 2.0)
	Draw.poly(_lid, [Vector2(0, -8), Vector2(44, -8), Vector2(44, -4), Vector2(0, -4)], Color("f2b84b"), Color("a8802f"), Color(0, 0, 0, 0), 0.0)
	_marker = Node2D.new()
	_marker.position = Vector2(0, -58)
	add_child(_marker)
	Draw.glow(_marker, 18.0, Color(1.0, 0.8, 0.3, 0.7))
	Draw.poly(_marker, [Vector2(0, -8), Vector2(6, 0), Vector2(0, 8), Vector2(-6, 0)], Color("fff1c0"), Color("f2b84b"), Color(0.3, 0.15, 0.02, 0.95), 1.4)
	_marker.visible = not opened
