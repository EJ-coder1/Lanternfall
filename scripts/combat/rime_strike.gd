class_name RimeStrike
extends DamageZone
## The inherited warning rectangle marks the full impact. Ice advances through it
## just before impact, with separate silhouettes for floor and overhead attacks.

enum Form { ICICLE, WAVE, AVALANCHE }
var form: Form


func _init(strike_form: Form = Form.ICICLE) -> void:
	form = strike_form


func _draw() -> void:
	super._draw()
	var half := zone_size * 0.5
	var progress := clampf(_t / warn, 0.0, 1.0)
	var reach := 0.15 + 0.85 * smoothstep(0.68, 1.0, progress)
	var glow := color.lightened(0.4)
	glow.a = 0.4 + 0.6 * progress
	var shade := color.darkened(0.25)
	shade.a = glow.a
	var count := 1 if form == Form.ICICLE else 3
	var spacing := zone_size.x / count
	for i in count:
		var x := -half.x + (i + 0.5) * spacing
		var origin := half.y if form == Form.WAVE else -half.y
		var height := zone_size.y * reach
		if count > 1 and i == 1:
			height *= 0.78
		var tip := Vector2(x - spacing * 0.12, origin + (-height if form == Form.WAVE else height))
		var mid := Vector2(x, origin)
		draw_colored_polygon(PackedVector2Array([Vector2(x - spacing * 0.32, origin), mid, tip]), glow)
		draw_colored_polygon(PackedVector2Array([mid, Vector2(x + spacing * 0.34, origin), tip]), shade)
