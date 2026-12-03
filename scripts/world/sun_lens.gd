class_name SunLens
extends Area2D
## A direct Flare hit reaches the brass lens. The pedestal is scenery.
signal struck(index: int)

const NAMES := ["Dawn", "Zenith", "Dusk"]
var order := 0
var lit := false
var _title: Label


func _ready() -> void:
	collision_layer = Layers.SUN_LENS
	collision_mask = 0
	monitoring = false
	z_index = 2
	var area := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	area.shape = circle
	area.position.y = -41.0
	add_child(area)
	_title = UiKit.label("", 16, UiKit.GOLD, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(-72, -101)
	_title.size = Vector2(144, 26)
	_title.add_theme_constant_override("outline_size", 4)
	_title.add_theme_color_override("font_outline_color", Color("162633"))
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	set_lit(lit)


func set_lit(value: bool) -> void:
	lit = value
	if _title:
		_title.text = NAMES[order] + (" • Lit" if lit else "")
	queue_redraw()


func _draw() -> void:
	var center := Vector2(0, -41)
	var brass := Color("c8a66a")
	var face := Color("ffdd89") if lit else Color("476674")
	draw_colored_polygon(PackedVector2Array([Vector2(-19,0),Vector2(-14,-7),Vector2(-5,-10),Vector2(-3,-28),Vector2(3,-28),Vector2(5,-10),Vector2(14,-7),Vector2(19,0)]), Color("655b50"))
	draw_arc(center, 29, 0.25, PI - 0.25, 24, brass, 4, true)
	draw_circle(center, 23, Color("293d4b"), true, -1, true)
	draw_arc(center, 22, 0, TAU, 40, brass, 3, true)
	draw_circle(center, 16, face, true, -1, true)
	# Rise, full sun and setting sun can also be distinguished without color.
	var glyph := Color("544225") if lit else Color("f6dfac")
	if order == 1:
		draw_circle(center, 6, glyph, false, 2, true)
		for i in 6:
			var axis := Vector2.from_angle(i * TAU / 6)
			draw_line(center + axis * 9, center + axis * 12, glyph, 2, true)
	else:
		var ang := PI if order == 0 else 0.0
		draw_arc(center, 8, ang, ang + PI, 16, glyph, 2, true)
		draw_line(center + Vector2(-12,0), center + Vector2(12,0), glyph, 2, true)
	for i in order + 1:
		draw_circle(Vector2((i - order * 0.5) * 7, -72), 2.5, brass)
