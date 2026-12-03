class_name WindArch
extends Node2D
## Two dormant wind arches link the Dusk balcony and the Zenith court.
var destination: WindArch
var awake := false
var interact_radius := 78.0
var _caption: Label


func _ready() -> void:
	_caption = UiKit.label("", 15, UiKit.TEXT, true)
	_caption.position = Vector2(-100,-139)
	_caption.size = Vector2(200,24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_constant_override("outline_size", 4)
	_caption.add_theme_color_override("font_outline_color", Color("182936"))
	add_child(_caption)
	set_awake(false)


func set_awake(on: bool) -> void:
	awake = on
	if on and not is_in_group("interactable"):
		add_to_group("interactable")
	elif not on and is_in_group("interactable"):
		remove_from_group("interactable")
	_caption.text = "USE • Ride the wind" if on else "Sleeping arch"
	queue_redraw()


func can_interact() -> bool:
	return awake and is_instance_valid(destination)


func interact(traveler: Node) -> void:
	if not can_interact() or not traveler is Player:
		return
	var p := traveler as Player
	p.global_position = destination.global_position + Vector2(0,-25)
	p.velocity = Vector2.ZERO
	p.camera.reset_smoothing()
	Sfx.play("reveal")


func _draw() -> void:
	var stone := Color("495c60")
	var metal := Color("bda16c")
	for side in [-1,1]:
		var x := float(side) * 35.0
		draw_rect(Rect2(x-5,-78,10,78),stone)
		draw_rect(Rect2(x-8,-8,16,8),metal)
		draw_rect(Rect2(x-7,-75,14,6),metal)
	draw_arc(Vector2(0,-78),35,PI,TAU,28,stone,10,true)
	draw_arc(Vector2(0,-78),29,PI,TAU,28,metal,2,true)
	var core := Color("78e5d7") if awake else Color("788c8d")
	draw_colored_polygon(PackedVector2Array([Vector2(0,-121),Vector2(7,-112),Vector2(0,-103),Vector2(-7,-112)]),core)
	if awake:
		for i in 3:
			var y := -45.0 - i * 12.0
			draw_polyline(PackedVector2Array([Vector2(-14,y+5),Vector2(0,y-2),Vector2(14,y+5)]),core,2,true)
