class_name Npc
extends Node2D
## A talkable character. Press USE nearby. Depending on role they tell the story, hand out quests or open a shop.

@export var npc_id: String = ""

var interact_radius: float = 120.0

var _marker: Node2D
var _t: float = 0.0
var _data: Dictionary = {}


func _ready() -> void:
	add_to_group("interactable")
	_data = StoryDB.npc(npc_id)
	_build_visual()


func can_interact() -> bool:
	return true


func interact(_player: Node) -> void:
	var level := get_parent() as Level
	if level == null or _data.is_empty():
		return
	var first := not GameState.flags.has("talked_" + npc_id)
	GameState.flags["talked_" + npc_id] = true
	GameState.quest_event("talk", npc_id)
	var lines: Array = _data["first"] if first else _data["again"]
	Sfx.play("talk")
	level.show_dialogue(lines, _after_dialogue.bind(level, first))


func _after_dialogue(level: Level, first: bool) -> void:
	if first:
		for key in ["quest", "quest2"]:
			if _data.has(key):
				GameState.start_quest(String(_data[key]))
	var role := String(_data.get("role", ""))
	if role == "shop" or role == "smith":
		level.open_shop(String(_data["name"]), _data["stock"], role == "smith")


func _has_offer() -> bool:
	for key in ["quest", "quest2"]:
		if _data.has(key) and GameState.quest_status(String(_data[key])) == "":
			return true
	return not GameState.flags.has("talked_" + npc_id)


func _process(delta: float) -> void:
	_t += delta
	if _marker:
		_marker.visible = _has_offer()
		_marker.position.y = -112.0 + sin(_t * 3.0) * 4.0


func _build_visual() -> void:
	var col: Color = _data.get("color", Color.WHITE)
	var dark := col.darkened(0.55)
	Draw.glow(self, 60.0, Color(col.r, col.g, col.b, 0.18), Vector2(0, -34))
	Draw.poly(self, [Vector2(-18, 0), Vector2(18, 0), Vector2(14, -34), Vector2(10, -52), Vector2(-10, -52), Vector2(-14, -34)], col.darkened(0.2), dark, Color(0.03, 0.03, 0.05, 0.95), 2.0)
	Draw.poly(self, [Vector2(-6, -50), Vector2(6, -50), Vector2(6, -12), Vector2(-6, -12)], col.lightened(0.15), col.darkened(0.2), Color(0, 0, 0, 0), 0.0)
	Draw.poly(self, [Vector2(-9, -72), Vector2(9, -72), Vector2(10, -54), Vector2(-10, -54)], Color("f0d0ac"), Color("c89c78"), Color(0.03, 0.03, 0.05, 0.95), 1.8)
	Draw.poly(self, [Vector2(-13, -70), Vector2(0, -82), Vector2(13, -70), Vector2(12, -58), Vector2(-12, -58)], col.darkened(0.25), dark, Color(0.03, 0.03, 0.05, 0.95), 1.8)
	Draw.poly(self, [Vector2(-5, -64), Vector2(5, -64), Vector2(4, -56), Vector2(-4, -56)], Color("f0d0ac"), Color("c89c78"), Color(0, 0, 0, 0), 0.0)
	match npc_id:
		"orla":
			Draw.poly(self, [Vector2(16, -70), Vector2(19, -70), Vector2(19, 0), Vector2(16, 0)], Color("7a5230"), Color("3e2814"))
			Draw.glow(self, 36.0, Color(1.0, 0.8, 0.4, 0.8), Vector2(18, -78))
			Draw.poly(self, Draw.ellipse_pts(6, 8, 10, Vector2(18, -78)), Color("fff1c0"), Color("f2b84b"), Color(0.3, 0.15, 0.02, 0.9), 1.4)
		"tam":
			Draw.poly(self, [Vector2(-11, -76), Vector2(11, -76), Vector2(12, -68), Vector2(-12, -68)], Color("e0b040"), Color("a07820"), Color(0.03, 0.03, 0.05, 0.95), 1.6)
			Draw.glow(self, 22.0, Color(0.6, 0.9, 1.0, 0.8), Vector2(10, -74))
		"dorrin":
			Draw.poly(self, [Vector2(-16, -44), Vector2(16, -44), Vector2(14, -8), Vector2(-14, -8)], Color("7a4a30"), Color("3a2418"), Color(0.03, 0.03, 0.05, 0.9), 1.6)
			Draw.poly(self, [Vector2(14, -50), Vector2(34, -48), Vector2(34, -36), Vector2(14, -38)], Color("8a8a96"), Color("3a3a46"), Color(0.03, 0.03, 0.05, 0.95), 1.6)
			Draw.glow(self, 28.0, Color(1.0, 0.5, 0.2, 0.6), Vector2(30, -42))
		"kael":
			Draw.poly(self, [Vector2(-18,-52), Vector2(-10,-58), Vector2(12,-56), Vector2(18,-43), Vector2(5,-47), Vector2(-7,-41)], Color("dce5dc"), Color("8395a1"))
			Draw.poly(self, [Vector2(17,-71),Vector2(22,-68),Vector2(23,-8),Vector2(17,0)], Color("9b7650"), Color("4f443d"))
			Draw.poly(self, [Vector2(16,-69),Vector2(22,-83),Vector2(28,-68)], Color("dae5df"), Color("788d9d"))
		"veyra":
			Draw.poly(self, [Vector2(-22, 0), Vector2(22, 0), Vector2(30, -10), Vector2(-30, -10)], col.darkened(0.3), dark, Color(0, 0, 0, 0), 0.0)
			Draw.glow(self, 40.0, Color(0.8, 0.6, 1.0, 0.6), Vector2(26, -80))
			Draw.poly(self, Draw.ellipse_pts(6, 6, 10, Vector2(26, -80)), Color("f4e8ff"), Color("b080ff"), Color(0.15, 0.05, 0.3, 0.9), 1.4)
	_marker = Node2D.new()
	_marker.position = Vector2(0, -112)
	_marker.z_index = 5
	add_child(_marker)
	Draw.glow(_marker, 22.0, Color(1.0, 0.8, 0.3, 0.7))
	Draw.poly(_marker, [Vector2(0, -10), Vector2(8, 0), Vector2(0, 10), Vector2(-8, 0)], Color("fff1c0"), Color("f2b84b"), Color(0.3, 0.15, 0.02, 0.95), 1.6)
