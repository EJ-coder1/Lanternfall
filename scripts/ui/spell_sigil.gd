class_name SpellSigil
extends Control

var element := "fire"

func _ready() -> void:
	custom_minimum_size = Vector2(68, 68)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c: Color = SpellBook.DATA[element].color
	draw_set_transform(size * 0.5)
	draw_circle(Vector2.ZERO, 31, Color(c, 0.08))
	draw_arc(Vector2.ZERO, 30, 0, TAU, 48, Color(c, 0.55), 1.5, true)
	match element:
		"fire":
			draw_colored_polygon(PackedVector2Array([Vector2(2,-21),Vector2(6,-5),Vector2(13,-11),Vector2(16,1),Vector2(10,14),Vector2(1,20),Vector2(-12,13),Vector2(-16,2),Vector2(-9,-11),Vector2(-7,-2)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(1,-3),Vector2(7,9),Vector2(1,16),Vector2(-5,9)]),Color("#fff5cc"))
		"ice":
			for i in 6:
				var arm := Vector2.UP.rotated(i * PI / 3)
				draw_line(Vector2.ZERO, arm * 21, c, 2.5, true)
				for sign_i in [-1,1]:
					draw_line(arm * 10, arm * 15 + arm.orthogonal() * 5 * sign_i, c, 2, true)
		"lightning":
			draw_colored_polygon(PackedVector2Array([Vector2(6,-23),Vector2(-14,3),Vector2(-2,3),Vector2(-7,21),Vector2(15,-6),Vector2(3,-5)]),c)
		"arcane":
			draw_polyline(PackedVector2Array([Vector2(0,-21),Vector2(16,-12),Vector2(12,8),Vector2(0,20),Vector2(-12,8),Vector2(-16,-12),Vector2(0,-21)]),c,2.5,true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(5,0),Vector2(0,10),Vector2(-5,0)]),c)
